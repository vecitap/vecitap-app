-- Cambio 1, ronda 13: motivo nuevo para cambiar la tasa de un pago,
-- «La transferencia llegó otro día» (transferencia_otro_dia), pedido por Gustavo
-- el 18-nov: el banco acredita uno o dos días después.
--
-- Aplicada en vecitap-pruebas el 29-nov con psql: casos a–c OK, md5 de
-- pago_convierte b5d91bb4…, 0 funciones con «\r». Aplicada en vecitap-produccion el 29-nov.
-- Va DESPUÉS de 20261117120000_tasa_editable.sql (la guarda exige su
-- pago_convierte). Rollback:
-- supabase/rollbacks/20261128120000_motivo_transferencia_otro_dia_rollback.sql.
--
-- Lo único que cambia es la lista de motivos, en los dos lugares donde está:
-- el CHECK pago_tasa_manual_coherente y pago_convierte(). El cuerpo de la
-- función es el de 20261117120000 con un valor más en la lista; nada más.

begin;

do $guarda$
declare v text;
begin
  select md5(replace(prosrc, chr(13), '')) into v from pg_proc where oid = 'public.pago_convierte()'::regprocedure;
  if v is distinct from 'e6df1eea84091c8edd5e9ef49363c6d8' then
    raise exception 'ABORTADA: pago_convierte() no es la de 20261117120000 (md5=%). No se cambió nada.', v;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'pago_tasa_manual_coherente'
                  and conrelid = 'public.pagos'::regclass) then
    raise exception 'ABORTADA: falta el CHECK pago_tasa_manual_coherente (¿no está aplicada 20261117120000?). No se cambió nada.';
  end if;
end
$guarda$;

-- 1. El CHECK, con el motivo nuevo ─────────────────────────────────────────

alter table public.pagos
  drop constraint pago_tasa_manual_coherente,
  add constraint pago_tasa_manual_coherente check (
    (not tasa_manual and tasa_motivo is null and tasa_motivo_detalle is null
       and tasa_ajustada_por is null and tasa_ajustada_en is null)
    or (tasa_manual and moneda = 'VES'
        and tasa_motivo in ('noche_fin_de_semana', 'acuerdo_propietario', 'transferencia_otro_dia', 'otro')
        and (tasa_motivo <> 'otro' or length(btrim(coalesce(tasa_motivo_detalle, ''))) > 0))
  );

comment on column public.pagos.tasa_motivo is
  'Motivo del cambio de tasa: noche_fin_de_semana, acuerdo_propietario, transferencia_otro_dia u otro.';

-- 2. pago_convierte(), con el motivo nuevo ──────────────────────────────────

create or replace function public.pago_convierte() returns trigger
    language plpgsql
    security definer
    set search_path to 'public'
    as $function$
declare v_tasa numeric(18,6); v_cerca numeric(18,6); v_pide boolean;
begin
  -- Cambio 1: la tasa de un pago que ya entró en un cierre no se toca.
  if tg_op = 'UPDATE' and old.periodo_cierre_id is not null
     and (new.tasa_aplicada is distinct from old.tasa_aplicada
          or new.tasa_manual is distinct from old.tasa_manual) then
    raise exception 'Ese pago ya está dentro de un cierre: su tasa no se puede cambiar. Registre un ajuste.';
  end if;

  if new.moneda = 'USD' then
    new.tasa_aplicada := null;
    new.tasa_manual := false;
    new.tasa_motivo := null;
    new.tasa_motivo_detalle := null;
    new.tasa_ajustada_por := null;
    new.tasa_ajustada_en := null;
    new.monto_usd := round(new.monto, 4);
    return new;
  end if;

  if coalesce(new.tasa_manual, false) then
    -- ¿Se está pidiendo una tasa (nueva o distinta), o es la que el pago ya
    -- tenía y lo que cambió es otra cosa (el monto, la fecha)?
    v_pide := tg_op = 'INSERT'
           or not old.tasa_manual
           or new.tasa_aplicada is distinct from old.tasa_aplicada
           or new.tasa_motivo is distinct from old.tasa_motivo
           or new.tasa_motivo_detalle is distinct from old.tasa_motivo_detalle;

    if v_pide then
      if auth.uid() is null or not puede_operar(new.org_id) then
        raise exception 'Solo la administración puede cambiar la tasa de un pago.';
      end if;
      if new.tasa_aplicada is null or new.tasa_aplicada <= 0 then
        raise exception 'La tasa debe ser mayor que cero.';
      end if;
      if new.tasa_motivo is null
         or new.tasa_motivo not in ('noche_fin_de_semana', 'acuerdo_propietario', 'transferencia_otro_dia', 'otro') then
        raise exception 'Elija el motivo del cambio de tasa.';
      end if;
      new.tasa_motivo_detalle := nullif(btrim(new.tasa_motivo_detalle), '');
      if new.tasa_motivo = 'otro' and new.tasa_motivo_detalle is null then
        raise exception 'Escriba el motivo del cambio de tasa.';
      end if;

      -- La misma regla de completar_tasa contra errores de tipeo.
      select t.tasa into v_cerca
        from tasas_bcv t
       order by abs(t.fecha - new.fecha)
       limit 1;
      if v_cerca is not null and (new.tasa_aplicada < v_cerca / 2 or new.tasa_aplicada > v_cerca * 3) then
        raise exception 'Esa tasa no es creíble: la del BCV más cercana es %. Revise el número.', round(v_cerca, 2);
      end if;

      new.tasa_ajustada_por := auth.uid();
      new.tasa_ajustada_en := now();
    else
      new.tasa_ajustada_por := old.tasa_ajustada_por;
      new.tasa_ajustada_en := old.tasa_ajustada_en;
    end if;

    new.monto_usd := round(new.monto / new.tasa_aplicada, 4);
    return new;
  end if;

  -- Sin cambio de tasa: como siempre, la decide la fecha del pago.
  new.tasa_manual := false;
  new.tasa_motivo := null;
  new.tasa_motivo_detalle := null;
  new.tasa_ajustada_por := null;
  new.tasa_ajustada_en := null;

  v_tasa := tasa_del_dia(new.fecha);

  if v_tasa is null then
    raise exception 'No hay tasa del BCV cargada para el % ni antes. '
                    'Cárguela antes de registrar el pago.', new.fecha;
  end if;

  new.tasa_aplicada := v_tasa;
  new.monto_usd := round(new.monto / v_tasa, 4);
  return new;
end $function$;

commit;

-- ─────────────────────────────────────────────────────────────────────────
-- VERIFICACIÓN
-- ─────────────────────────────────────────────────────────────────────────
-- 1. La función:
--    select md5(replace(prosrc, chr(13), '')) from pg_proc
--     where oid = 'public.pago_convierte()'::regprocedure;
--    → b5d91bb4695e31f8a2e63826a0cae1ae
-- 2. El CHECK incluye el motivo nuevo:
--    select position('transferencia_otro_dia' in pg_get_constraintdef(oid)) > 0
--      from pg_constraint where conname = 'pago_tasa_manual_coherente';       → t
-- 3. Sin «\r»:
--    select count(*) from pg_proc where pronamespace = 'public'::regnamespace
--       and position(chr(13) in prosrc) > 0;                                 → 0
-- 4. Casos (en pruebas, dentro de un bloque que se deshace, como un
--    administrador de la organización de prueba):
--    a. Insertar un pago VES con tasa_manual, tasa creíble y motivo
--       'transferencia_otro_dia' → se guarda, con tasa_motivo = ese valor.
--    b. ajustar_tasa_pago(pago, tasa, 'transferencia_otro_dia') → cambia.
--    c. Un motivo que no está en la lista ('cualquiera') → «Elija el motivo…».
