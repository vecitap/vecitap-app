-- Reverso de 20261128120000_motivo_transferencia_otro_dia.sql.
--
-- Vuelve el CHECK pago_tasa_manual_coherente y pago_convierte() a la lista de
-- tres motivos de 20261117120000. Hay que correrlo ANTES del rollback de
-- 20261117120000, cuya guarda exige el pago_convierte de esa migración.
--
-- ABORTA si hay algún pago con el motivo transferencia_otro_dia: el CHECK de
-- tres motivos no se podría volver a crear. Si hace falta volver atrás igual,
-- primero se decide qué hacer con esos pagos (por ejemplo, cambiarles el
-- motivo con ajustar_tasa_pago mientras su mes siga abierto).

begin;

do $guarda$
declare v text; n int;
begin
  select md5(replace(prosrc, chr(13), '')) into v from pg_proc where oid = 'public.pago_convierte()'::regprocedure;
  if v is distinct from 'b5d91bb4695e31f8a2e63826a0cae1ae' then
    raise exception 'ABORTADA: pago_convierte() no es la de 20261128120000 (md5=%). No se cambió nada.', v;
  end if;
  select count(*) into n from public.pagos where tasa_motivo = 'transferencia_otro_dia';
  if n > 0 then
    raise exception 'ABORTADA: hay % pagos con el motivo transferencia_otro_dia. Ver el encabezado de este archivo. No se cambió nada.', n;
  end if;
end
$guarda$;

alter table public.pagos
  drop constraint pago_tasa_manual_coherente,
  add constraint pago_tasa_manual_coherente check (
    (not tasa_manual and tasa_motivo is null and tasa_motivo_detalle is null
       and tasa_ajustada_por is null and tasa_ajustada_en is null)
    or (tasa_manual and moneda = 'VES'
        and tasa_motivo in ('noche_fin_de_semana', 'acuerdo_propietario', 'otro')
        and (tasa_motivo <> 'otro' or length(btrim(coalesce(tasa_motivo_detalle, ''))) > 0))
  );

comment on column public.pagos.tasa_motivo is
  'Motivo del cambio de tasa: noche_fin_de_semana, acuerdo_propietario u otro.';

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
         or new.tasa_motivo not in ('noche_fin_de_semana', 'acuerdo_propietario', 'otro') then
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

-- VERIFICACIÓN
-- select md5(replace(prosrc, chr(13), '')) from pg_proc where oid = 'public.pago_convierte()'::regprocedure;
--   → e6df1eea84091c8edd5e9ef49363c6d8
-- select position('transferencia_otro_dia' in pg_get_constraintdef(oid)) > 0
--   from pg_constraint where conname = 'pago_tasa_manual_coherente';   → f
