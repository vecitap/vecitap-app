# Estado de la migración — Vecitap

Fuente de verdad del **estado del plan**: qué fase está en curso, qué quedó
hecho, qué falta y qué correcciones puntuales están pendientes para más
adelante. Se actualiza al cerrar cada fase. Las reglas y convenciones que no
cambian de una fase a otra viven en [`AGENTS.md`](../AGENTS.md), no acá.

Vecitap-app se está migrando de 4 archivos HTML monolíticos (React 18 +
Babel standalone vía CDN, sin build step) a un proyecto Next.js (App
Router) real, en un plan de 9 fases.

**Rama de trabajo, desde el 27-sep: `integration`** (no `optimization` —
`AGENTS.md` actualizado). `optimization` se mergeó ahí junto con `main`
(commit `3483ad8`, sin conflictos) para el piloto con datos reales del 28-sep.
Toda corrección que salga de la validación en escritura va a `integration`.
**Nunca mergear a `main`**: esa rama se publica sola en mi.vecitap.com vía
GitHub Pages.

## Cambio 3 del feedback de ING3 (18-nov) — trabajar sin internet — PARTES A, E, B, C Y D EN LA RAMA `app-sin-conexion`

- **18-nov, partes E, B y C hechas** (sección 10 del plan): «primero la copia» con conexión,
  la bandeja de cosas por enviar (pagos, conciliación, exoneraciones, «Repartir al volver»,
  gastos, cargos, contactos y nota), «Revisar» con duplicados y conflictos, Salir bloqueado con
  pendientes, y la base que no deja cerrar un mes con equipos en riesgo. **Base:**
  `20261118140000_bandeja_sin_conexion.sql` y su rollback, **aplicada en vecitap-pruebas el
  18-nov** (asistente, execute_sql; verificación OK). **Sin aplicar en producción:** va después
  de `20261118120000_copia_edificio.sql`. Sus cuatro funciones nuevas de equipos deciden si un
  mes se puede cerrar: **familia de revisión cuidadosa**. Caso de uso mejorado n.º 128 (era el 125; los números 126 y 127 los tomaron casos que salieron antes a producción).
- **Parte D (Garita) hecha** (sección 11 del plan; aprobada por Nicolás el 18-nov, con las
  cuatro decisiones de 10.4): sin conexión la garita valida con la lista del día guardada (códigos
  resumidos en sha256, nunca el código) y manda entradas y salidas con su hora al volver. **Base:**
  `20261118150000_garita_sin_conexion.sql` y su rollback, **aplicada en vecitap-pruebas el 18-nov**
  (asistente; verificación OK, md5 de los gates de Garita sin cambios). Tres funciones nuevas que
  autorizan con `permitir_garita`: **familia de revisión cuidadosa** de Garita. Sin aplicar en
  producción: va última de las tres.
- **29-nov:** se trajo `integration` (cambios 1 y 2 ya en producción, con la ronda 13 y los casos
  126 y 127) a la rama. Solo chocaron los imports de `Pagos.tsx` y `DeudaPorMes.tsx` y estos dos
  documentos. El caso del cambio 3 pasó de 125 a 128.
- **Falta:** que Nicolás pruebe todo en el Preview.

Plan completo, decisiones y resultados en [`plan-sin-conexion.md`](plan-sin-conexion.md)
(orden A → E → B → C, D después). **Rama propia, `app-sin-conexion`**, que sale de `dev`: `dev`
queda para que Nicolás pruebe los cambios 1 y 2; las correcciones de `dev` se traen a la rama.

- **Parte A hecha** (secciones 8 y 9 del plan): app instalable, service worker con alcance
  `/admin/`, pantalla sin conexión con el lateral y seis pantallas de consulta, copia por
  edificio en IndexedDB que se baja sola y se mira cada minuto, borradores de formularios,
  Salir que borra la copia, y service worker de emergencia. Todo detrás del interruptor
  `NEXT_PUBLIC_SIN_CONEXION` (encendido en los Preview de Vercel, **apagado en producción**).
- **Base:** `20261118120000_copia_edificio.sql` y su rollback. **Aplicada en vecitap-pruebas el
  18-nov** (asistente, execute_sql). `SECURITY INVOKER`, no copia lógica. **Sin aplicar en
  producción.**
- **Refactor sin cambio visible en línea:** Inicio, Propietarios, Ficha, Pagos, Gastos del mes y
  Cortes separan «consultar» y «armar» en `lib/admin/pantallas/*` (los usa también la copia).
- **Dependencias nuevas:** `@serwist/turbopack`, `serwist`, `idb`; `esbuild` y `esbuild-wasm` de
  desarrollo.
- **Falta:** que Nicolás pruebe A en el Preview (corte real, internet lento, instalar, borradores
  en línea), después la parte E. Caso de uso mejorado: se registra al cerrar el cambio 3.

## Paso a producción de los cambios 1 y 2 (29-nov) — HECHO

Lo aplicó Nicolás en vecitap-produccion, con psql desde la rama `cambio-1-ajustes`:

1. **Respaldo** a las 14:25 con `pg_dump` (no con `supabase db dump`: en esta computadora no
   están el CLI de Supabase ni Docker), en `OneDrive\Respaldos\vecitap`, sufijo
   `2026-11-29-1425`: `public` y `auth` en `.dump`, usuarios y cron en `.csv`. Ninguno de 0 KB;
   43 tablas con datos en `public`, las mismas que tiene la base (el 02-nov eran 37).
2. **Migraciones**, en este orden y todas con `COMMIT`: `20261117120000_tasa_editable`,
   `20261117130000_deuda_por_mes`, `20261117140000_deuda_meses_solo_condominio` y
   `20261128120000_motivo_transferencia_otro_dia`. Las del cambio 3 no se aplicaron.
3. **Verificación por lectura (asistente):** base con 1 organización (`59d4c26d`); md5 iguales
   a los de pruebas en `pago_convierte` `b5d91bb4…`, `pagos_grupo_al_insertar` `2ac067ed…`,
   `ajustar_tasa_pago` `0d9001a2…`, `cerrar_periodo` `d71adcb4…`, `deuda_meses_json`
   `e2f43f67…`, `deuda_partidas` `3ee5532b…`, `deuda_por_mes` `657909fa…`, `repartir_pago`
   `d70f633e…` y `puede_ver_saldo` `4fa85a08…`; 0 funciones con «\r»; el CHECK acepta
   `transferencia_otro_dia`; las 5 columnas de la tasa en `pagos` y `recibos.deuda_meses`.
4. **Publicación:** `dev` a `integration` sin merge (`246235c..da219dd`). Vercel terminó el
   despliegue de producción y vecitap.com responde. Entraron también el caso 126 («Datos para
   pagar» sin deuda) y los ajustes de la ronda 13 del cambio 1.

- **Falta:** mirar las pantallas nuevas en vecitap.com como administrador, sin cambiar datos
  reales («Pagos recibidos» y el detalle por mes de una unidad). Traer `integration` a la rama
  `app-sin-conexion` (cambio 3) cuando se retome.

## Cambio 2 del feedback de ING3 (17-nov) — pagos parciales con varias unidades — EN PRODUCCIÓN (29-nov)

En `dev` (commits `bed443c`, `27707ee`, `6ca1b3f`, `2d819d0` y el del caso 127). **Pruebas
aprobadas por Nicolás el 29-nov** (las hizo él, no Gustavo), con las cuentas generales y la guía
`vecitap-pruebas-cuentas-generales-ronda-14-28-nov-v3.pdf` de la carpeta de gestión.
Respuestas 2.1 a 2.8 (y «Por confirmar», con sus valores por omisión) en la carpeta de gestión.
Casos de uso mejorados n.º 124 y 127. No hubo un caso concreto en ING3 (2.1).

**Paso a producción (va junto con el cambio 1, después de él; hecho el 29-nov, ver arriba):**
1. Respaldo de producción (`docs/respaldo.md`).
2. Nicolás aplica con `psql -X -v ON_ERROR_STOP=1 -f`, en este orden, las migraciones del cambio 1
   (`20261117120000_tasa_editable.sql` y las que tenga pendientes ese cambio) y después
   `20261117130000_deuda_por_mes.sql` y `20261117140000_deuda_meses_solo_condominio.sql`.
   Verificación al final de cada archivo; md5 esperados: `cerrar_periodo` `d71adcb4…`,
   `deuda_meses_json` `e2f43f67…`, 0 funciones con «\r».
3. Recién entonces, mergear `dev` → `integration` (build, lint y tsc en verde). El código usa
   `deuda_por_mes`, `repartir_pago` y `recibos.deuda_meses`: si se publica antes que la base, el
   reparto da error y el detalle por mes no aparece.
4. Las migraciones del cambio 3 (rama `app-sin-conexion`) están solo en pruebas: **no van**.

- **Caso de prueba (persistente) en vecitap-pruebas:** Administradora Baja, edificio «Cambio 2 ·
  prueba» (`00ab5b91-…`), oficinas 101 y 102 de $ 50/mes, julio a septiembre de 2026 cerrados
  con `cerrar_periodo()`, octubre abierto, $ 150 cada una. `residente.prueba` es propietario
  de las dos. Baja tiene la suscripción `cancelada` (no se reactiva): para abrir y cerrar meses
  se puso `activa` dentro de la misma transacción y se devolvió a `cancelada` con su
  `actualizada_en` (quedan las filas de auditoría). Un pago de prueba de 130/100
  (`C2-PRUEBA-230`) quedó **anulado**.
- **Lo que hacía el sistema** con $ 230: cualquier reparto daba el saldo correcto (115/115 →
  $ 35 y $ 35; 150/80 → $ 0 y $ 70; 130/100 → $ 20 y $ 50), pero sin detalle por mes. En
  Administración no se proponía nada, y al residente se le proponía $ 150 + $ 150.
- **Base:** `20261117130000_deuda_por_mes.sql` y su rollback. **Aplicada en vecitap-pruebas el
  17-nov** (Nicolás, con psql). Funciones nuevas: `deuda_partidas` (interna), `puede_ver_saldo`
  (interna), `deuda_por_mes` y `repartir_pago` (RPC para authenticated, SECURITY DEFINER, con
  la regla de acceso de `saldo_unidad()`) y `deuda_meses_json` (interna). Columna
  `recibos.deuda_meses`, que llena `cerrar_periodo()` (md5 `cf6653ad…` → `d71adcb4…`).
  `simular_cierre` y `deuda_por_orden` no cambian. **Aplicada en producción el 29-nov.**
  **`puede_ver_saldo` es nueva en la familia de funciones de autorización:** revisión cuidadosa.
- **Corrección de la revisión (17-nov):** `20261117140000_deuda_meses_solo_condominio.sql` y su
  rollback, **aplicada en vecitap-pruebas el 17-nov** (Nicolás, con psql; verificación OK).
  `deuda_meses_json` sumaba las tres cuentas, pero el recibo pone el detalle debajo de
  «Saldo del mes anterior», que es solo condominio: con honorarios atrasados no cuadraba. Ahora
  solo condominio (md5 `24e6b465…` → `e2f43f67…`). En pruebas, antes de aplicarla, en todas las
  unidades lo pendiente suma exactamente el saldo de condominio (0 descuadres), y la ida y la
  vuelta dan los md5 esperados. Va en el mismo paso a producción, después de `20261117130000`.
  En la misma revisión, el texto «Cubre…» agrupa por tipo. El 28-nov (pedido de Nicolás,
  porque «mora de ago» se leía como la cuota de agosto) cada grupo dice qué es: «Cubre
  intereses de mora de may · cuota extraordinaria de nov, dic y ene · cuota de oct».
  También el 28-nov: en «Detalle por mes» la columna «Cuota» pasa a «Total del mes» (sumaba
  todo lo del mes) y cada mes se despliega al tocarlo, con su flecha, en sus partes
  (`DeudaPorMes.tsx`, `mesesDeDeuda()` en `lib/reparto.ts`). Solo pantalla: la base no cambia.
- **Pruebas (28-nov):** las hace Nicolás, no Gustavo, con las cuentas generales. Caso nuevo en
  pruebas, «Cambio 2 · casos» (Administradora Baja): 201 y 202 con mora, cuota extraordinaria,
  multa, honorarios con cuenta aparte y octubre cerrado con el detalle en el recibo.
- **Guía de pruebas para Gustavo (no se usó):** ronda 14, en la carpeta de gestión, sobre el Edificio
  Gustavo (01A y 01B para el reparto, 08D y 02C para el detalle, +propietario con 02A y 02C).
- **Probado en pruebas:** casos del reparto (230 → 130/100; 330 → 165/165; 300,01 → 150,01/150;
  20 → todo a 101), accesos (vigilante y unidad ajena «Sin acceso», anon y las internas sin
  permiso, dos edificios rechazado), pago de 130/100 → septiembre de 101 50/30/20, cierre de
  octubre con `deuda_meses`, huella de `simular_cierre` igual, y en las 182 unidades de pruebas
  lo pendiente por mes suma exactamente el saldo de cada cuenta. El rollback se probó en la
  parte de `cerrar_periodo()` (vuelve a `cf6653ad…`). Los `drop` no se probaron, porque la
  herramienta de SQL los rechaza.
- **Pantallas:** `lib/reparto.ts` (lo común), `components/DeudaPorMes.tsx`, `Pagos.tsx`,
  `FormularioReportarPago.tsx`, `Ficha.tsx`, la página «Mi recibo», `Recibo.tsx` y
  `lib/recibo-papel.ts` (portal, papel del residente y papel de Cortes). `types/supabase.ts`
  editado a mano con las funciones y la columna nuevas.
- **Probado contra `next start` y pruebas:** reparto en Pagos, en dólares y en bolívares (las
  partes suman exacto el total), ficha de la 101, «Mi recibo» y «Reportar un pago» del
  residente, y el bloque del recibo en el portal y en el papel (con un `deuda_meses` puesto a
  mano y vuelto a null). Build, lint y tsc en verde. Con el panel del navegador oculto, las
  páginas que llegan por partes no terminan de mostrarse hasta forzar un cuadro: es del
  entorno de prueba, no de la app.
- **Caso 127 (29-nov, no es del cambio 2 pero sale con él):** el recibo (portal y papel) no
  mostraba en ningún renglón los honorarios ni el servicio de meses anteriores (`anterior_hon`,
  `anterior_serv`), aunque el total los sumaba; tampoco en los HTML de `main`. Ahora van en su
  renglón, «Honorarios de meses anteriores» y «Servicio de meses anteriores», y los renglones
  suman el total. «Saldo del mes anterior» sigue siendo solo condominio. Solo pantalla
  (`lineasDeAtrasos()` en `lib/recibo-papel.ts`, `Recibo.tsx`, `lib/residente/recibo.ts`).
- **En producción el 29-nov**, junto con el cambio 1 (ver «Paso a producción de los cambios 1 y 2»).

## Cambio 1 del feedback de ING3 (17-nov) — tasa del BCV editable — EN PRODUCCIÓN (29-nov)

En `dev` (commit `2500cc7`). Respuestas de las preguntas 1.1 a 1.7 en la carpeta
de gestión (no en este repo). Caso de uso mejorado n.º 123.

- **Base:** `20261117120000_tasa_editable.sql` y su rollback. **Aplicada en vecitap-pruebas
  el 17-nov** (Nicolás, con psql; la herramienta de SQL del asistente rechazó la escritura).
  **Aplicada en producción el 29-nov.**
  Columnas `tasa_manual`, `tasa_motivo`, `tasa_motivo_detalle`, `tasa_ajustada_por`,
  `tasa_ajustada_en`; `pago_convierte()` respeta la tasa enviada solo si quien escribe
  administra la organización, con la regla de credibilidad de `completar_tasa`, y no deja
  cambiarla si el pago ya está en un cierre; `pagos_grupo_al_insertar()` exige una sola tasa
  por transferencia; RPC nueva `ajustar_tasa_pago` (INVOKER) para un pago ya registrado.
  El rollback aborta si hay pagos con la tasa ajustada.
- **Pantalla:** `components/admin/Pagos.tsx` (campo de tasa editable al registrar, con
  motivo; botón «Cambiar tasa» en pagos en Bs no anulados y fuera de cierre).
  `types/supabase.ts` regenerado desde pruebas el 17-nov (además de las columnas y la RPC,
  sale `_entrar`, borrada el 02-nov). El tipo generado no marca `p_tasa` como nullable:
  `Pagos.tsx` lo pasa con `as number`, porque `null` = volver a la del BCV.
- **Probado (17-nov) en un Postgres 18 local**, con las tablas y funciones mínimas copiadas de
  `esquema_inicial.sql` (sin RLS ni Supabase): la migración, los casos a–i, la guarda del
  rollback (aborta con pagos ajustados), el rollback (deja los md5 originales) y volver a
  aplicar. Build, lint y tsc en verde.
- **Probado (17-nov) en vecitap-pruebas:** la verificación del archivo (6 columnas, CHECK,
  0 pagos marcados, permisos anon f / authenticated t, 0 funciones con «\r», disparador con las
  columnas nuevas) y los casos a–i en OK, en Administradora Baja / Torre Ida con
  `admin.prueba` y `residente.prueba`, dentro de un bloque deshecho (no quedó nada escrito).
  En el caso b el error lo da el disparador («Escriba el motivo…»), antes que el CHECK.
  Build, lint y tsc en verde con los tipos regenerados.
- **Pantalla probada (17-nov)** contra `next start` y pruebas, como administrador en
  Administración Integral Los Samanes / Residencias El Ávila: registrar con tasa ajustada
  (motivo obligatorio, «otro» con texto), «Cambiar tasa» y «Volver a la del BCV» en un pago
  reportado, transferencia agrupada con una sola tasa (cambia el grupo entero), y el botón
  ausente en pagos dentro de un cierre, anulados o en dólares. Sin errores de consola ni
  correos encolados. No se concilió desde la pantalla (puede mandar un recibo por correo).
- **Ronda 13 (Gustavo, 18-nov): 7 de 7 pruebas bien, 0 fallas.** Pidió dos ajustes, hechos
  el 28-nov en la rama `cambio-1-ajustes` (desde `dev`):
  - «Cambiar tasa» abre una **ventana encima** (`<dialog>` nativo) en vez de un recuadro
    debajo de la tabla, que no se veía. Los errores del editor se muestran dentro de la
    ventana, porque tapa los avisos de la página.
  - Motivo nuevo **«La transferencia llegó otro día»** (`transferencia_otro_dia`):
    `lib/admin/constantes.ts` y la migración `20261128120000_motivo_transferencia_otro_dia.sql`
    con su rollback (cambia solo la lista de motivos del CHECK y de `pago_convierte()`,
    md5 nuevo `b5d91bb4…`). **Aplicada en vecitap-pruebas el 29-nov** (casos a–c OK, 0
    funciones con «\r»); **aplicada en producción el 29-nov**. Va después de
    `20261117120000`; su rollback va antes del de `20261117120000`.
  - Gustavo dejó como están el motivo obligatorio y que el residente no vea el ajuste. Lo de
    «Datos para pagar» con saldo a favor (02B) es otro arreglo (caso 126, solo pantalla),
    que entra en la misma rama.
- **Decisión (28-nov):** el cambio 1 sale a producción **junto con el cambio 2**, después de
  que Nicolás pruebe el cambio 2 (aprobado el 29-nov).
- **En producción el 29-nov**, junto con el cambio 2 (ver «Paso a producción de los cambios 1 y 2»).

## Paso a producción del tramo 2 (02-nov) — cerrado, con el paso 8 abierto

Lo aplicó Nicolás en vecitap-produccion siguiendo
[`docs/paso-produccion.md`](paso-produccion.md). La revisión cruzada de
cierre en el chat de Claude.ai lo **aprobó con ajustes**, y los ajustes
están hechos en este mismo commit.

**Resultado:**
- **Respaldo:** `pg_dump` 18.6 antes de tocar nada (paso 1).
- **Organizaciones:** se borraron Guachu y Edificio arauca, que eran de prueba y no tenían uso real. Queda solo GRUPO ING3 (53 unidades), que no se tocó. Las cuentas de Auth de las dos organizaciones borradas siguen existiendo, sin organización.
- **Migraciones:** las 46, en 7 tandas, con las 7 verificaciones en OK. Más `20261102120000_funciones_sin_retorno_de_carro.sql` (ver abajo).
- **Foto final contra pruebas (4.8):** 169 funciones y 43 tablas. Coinciden los permisos, las columnas, las restricciones y las políticas. `huella_cuerpos` difiere solo por tres comentarios de `reemplazar_propietario`: producción los tiene, igual que el archivo; pruebas no. Huella de atributos (`prosecdef`, `proconfig`, `provolatile`, `proleakproof`, `proparallel`), leída en las dos bases: `ce41de201b078096b4fe2a4f1ff49651`, igual en las dos.
- **`secretos`:** los 6. `tope_correo()` = 65.
- **Cron:** las 3 tareas activas. `vecitap_correos` da *succeeded* después de la tanda 7 (lo confirmó Nicolás).
- **Publicación:** `dev` → `integration` en avance rápido (`2262f62`), con el deploy de Vercel en *Ready*.
- **Comprobaciones del sitio:**
  - Los pedidos van a `sudghmerriewjmmnlcrf`.
  - `POST /api/resend` sin firma → 401.
  - «Olvidé mi contraseña» → el enlace lleva a vecitap.com.
  - `/design-system` → 404.

**Excepción a «primero pruebas»: la migración de los «\r».**
- **Qué pasó:** los archivos 1 a 13 se aplicaron pegándolos en el SQL Editor desde VS Code, y las funciones quedaron guardadas con «\r\n». Las guardas del archivo 14 (que comparan `md5(prosrc)` contra pruebas) abortaron, y no quedó nada aplicado de ese archivo.
- **La corrección**, `20261102120000_funciones_sin_retorno_de_carro.sql`, se aplicó **primero en producción**, entre el archivo 13 y el 14, porque era la que destrababa el resto del paso. Antes se ensayó dos veces en pruebas, sin escribir nada.
  - En producción corrigió 19 funciones.
  - En pruebas se aplicó después, el mismo 02-nov, y corrigió 1 (`aceptar_invitacion`, que ya tenía un «\r» de antes).
  - En las dos bases quedaron 0 funciones con «\r».
- **Los archivos 14 a 46** se aplicaron con `psql -X -v ON_ERROR_STOP=1 -f` y `PGCLIENTENCODING=UTF8`.
- **Lo que quedó como regla:**
  - AGENTS.md: «Cómo se aplica una migración».
  - `.gitattributes` con `eol=lf`. El índice ya tenía todo en LF, así que no hizo falta renormalizar. Las copias de trabajo con CRLF de esta máquina se pasaron a LF, sin cambios de contenido.

**El paso 8 queda ABIERTO.** Falta revisar Admin con la cuenta de ING3:
el menú sin «Cobros», las 53 unidades, que Gastos del
mes abra sin error, y Ajustes con «Reglas de cobro del edificio». El operador
no puede hacerlo, porque Admin exige una membresía en la organización. **Es
condición antes de avisarle al cliente que el sistema nuevo está en
producción.**

**Pendientes (no bloquean el piloto):**
- **Vercel y Supabase a Pro:** Nicolás lo habla con Gustavo. Con Supabase Pro hay respaldos automáticos. Mientras tanto, los respaldos se hacen a mano con `pg_dump`, y `docs/respaldo.md` hay que actualizarlo a ese método.
- **Subdominio de seguimiento de Resend,** para poder encender Open Tracking.
- **Protección de los Preview de Vercel (Settings → Deployment Protection):** queda para decidir con Gustavo. Es la opción (a) de la revisión de `/design-system`. En producción, `/design-system` ya responde 404: no se compila (`pageExtensions` en `next.config.ts`), y además su layout llama a `notFound()`. Solo se ve en los Preview, y esta protección los cerraría enteros. Mientras no se decida, no se cambia nada.

Confirmado en la revisión de cierre: el remitente del SMTP de Auth es
`no-reply@envios.vecitap.com`, y el de la cola, `avisos@envios.vecitap.com`
(ver la nota en «Salida a producción — 29-sep»).

## Auditoría de seguridad (02-nov) — permisos de funciones

`20261102130000_permisos_funciones_auditoria.sql`, con su rollback. **Aplicada en
vecitap-pruebas el 02-nov y en producción el 02-nov** (Nicolás, con psql, después del
respaldo con `pg_dump`, a continuación de `20261102120000`).

Lo que queda cerrado:
- `cuota_mensual`, `org_al_dia`, `exigir_org_al_dia` y `edificio_activo`: ya no se
  ejecutan sin sesión.
- Las 14 funciones de disparador: ya no se ejecutan sin sesión (los disparadores
  funcionan igual).
- `search_path` fijo en todas las funciones SECURITY INVOKER: 0 sin fijar.
- `_entrar` (ayuda de pruebas), borrada.
- `hay_secreto`: solo el operador.

`crear_organizacion()` no cambia: solo la usa el operador desde el 28-oct
(`20261028150000_solo_operador_y_ajustes_seguridad.sql`).

**Validado en pruebas:** por la API, sin sesión y con sesión (cuenta común y operador);
en el navegador contra `next start`, el inicio de sesión, `/admin`, `/mi`, `/operador` y
`/garita`, sin errores. El rollback se ensayó en una transacción que se deshizo.

**Verificado en producción** (solo lectura, 02-nov): el mismo resultado que en pruebas,
0 funciones con «\r», y las llamadas sin sesión por la API, rechazadas.

## Ronda 12 del tramo 2 (31-oct) — multas al final, multas con fundamento, tablas anchas, cuentas en $ 0,00 y «Cobros» fuera del menú

Pedido de Nicolás del 31-oct con las decisiones de Gustavo sobre la ronda 11 (partes A a E),
y las partes F y C del 01-nov. En `dev`, **sin commit**. A, B, D, E y F aplicadas en
vecitap-pruebas; **C implementada** (solo pantalla, sin migración) según la propuesta
(`propuesta-C.md`, en la carpeta de revisión) con las decisiones de Nicolás.
Desvíos frente a `main`: casos **116 a 122** de
`docs/casos-de-uso-mejorados.md`. Para la revisión:
`C:\Users\Nicolas\Downloads\revision-cruzada-ronda12\`.

### Qué se hizo

| Parte | Qué | Dónde |
|---|---|---|
| A | Un pago cubre 1° la mora, 2° las cuotas y cargos, 3° las multas. Solo cambia la línea de las multas en `deuda_por_orden()` (la única copia de la fórmula): `multas = menor(multas, deuda − mora)`. `simular_cierre()` y `cerrar_periodo()` no cambian | migración R12-1 |
| B | Con «Sí, es una multa», el campo pasa a «Fundamento (artículo del documento de condominio o acta de asamblea)», obligatorio; sin él: «Escriba el fundamento de la multa: …». La base lo exige (CHECK), con su mensaje propio en `mensajeDeError`. El recibo y el papel ya lo muestran al lado de la multa (es la misma columna `referencia`) | `CargosUnidad.tsx`, `lib/errores.ts`; migración R12-2 |
| D | La tabla que no cabe se desliza en su recuadro con la primera columna fija (CSS en `.tabla-scroll`, para todas las tablas del panel). **Causa de que no se deslizara:** el recuadro tomaba el ancho de la tabla (grilla de Gastos del mes) y `html { overflow-x: hidden }` cortaba lo que sobraba; ahora `contain: inline-size`. En Pagos recibidos la unidad pasó a primera columna. El renglón «nuevo gasto» va de dos en dos en el teléfono (estiraba la página a 447 px) | `components/ui/ui.css`, `CierreMes.tsx`, `Pagos.tsx` |
| E1 | Las cifras de las tablas (`td.mono`) no se parten: «$» y monto en la misma línea, en Mora y en todas las columnas de montos | `components/ui/ui.css` |
| E2 | El aviso «… unidades quedan con la cuota de condominio en $ 0,00» manda ahora a «las reglas de cobro en Ajustes» (hecho con la Parte C) | `CierreMes.tsx` |
| E3 | (01-nov, Gustavo: 02C, Junio 2027) En el desglose de «Cuotas y cargos» el monto ya no se parte («$» arriba, «5,00» abajo): no estaba en una celda `td.mono` sino en una fila flex, que lo encogía cuando la etiqueta era larga. `white-space: nowrap` y `flex-shrink: 0`. Probado con `next start` en Torre Ida (dos cargos de $ 5 con etiquetas largas, borrados después), a 1280 px y en un iPhone 13: sin el arreglo, 2 líneas; con él, 1. Título: «Ronda 12 del tramo 2: monto del desglose en una línea» | `CierreMes.tsx` |
| C | **«Cobros» sale del menú** (01-nov). Las reglas fijas y «Agregar un cobro» pasan a Ajustes, tarjeta **«Reglas de cobro del edificio»**, debajo de «Datos del edificio». Las **cuotas extraordinarias** y el **cargo a una sola unidad** pasan a Gastos del mes, en este orden: gastos comunes → cuotas extraordinarias → cargo a una sola unidad → cómo se reparte → cerrar. Sin mes abierto, las cuotas extraordinarias se configuran igual y el cargo no sale. Sale el tipo «Solo a una unidad» del renglón de gasto (con «¿A qué unidad?» y «¿De quién es ese dinero?»); los gastos directos del mes abierto se ven y se corrigen en «Cargo a una sola unidad» y no salen repetidos en la tabla de gastos. La previa se vuelve a calcular al guardar un cargo o una cuota extraordinaria. `/cobros` redirige a Gastos del mes. Textos: los de la tabla del punto 5 de la propuesta. Sin migración | `ReglasCobro.tsx` (antes `Cobros.tsx`), `Ajustes.tsx` y su página, `CierreMes.tsx` y su página, `CargosUnidad.tsx`, `MarcoAdmin.tsx`, `cobros/page.tsx`, `inicio/page.tsx` |
| F | Una cuenta (condominio u honorarios) a la que le toca $ 0,00 o menos no sale en «Datos para pagar», ni su monto ni sus datos, **si a la otra le toca algo**: en el correo del recibo, en el portal y en el papel (portal y Cortes). **Ajuste del 01-nov:** con el recibo en $ 0,00 o a favor, el correo hace lo mismo que el papel: sin «Datos para pagar» y, en lugar de «Total a pagar: $ 0,00», «Está al día · no tiene que pagar» o «A favor $ X · no tiene que pagar». Solo lo que se muestra: ningún monto ni recibo cambia | migración R12-3 (`datos_pago_html()`, `datos_pago_texto()`, `correo_recibo()`); `gruposDePago()` en `lib/datos-pago.ts`, que usan el portal y los dos papeles |

**Decidido por mi cuenta:** el fundamento se guarda en la misma columna `referencia` (hasta
120 letras, como hoy), sin columna nueva. La columna fija tiene una línea fina a la derecha,
también cuando la tabla cabe. Una celda que ocupa varias columnas (fila de total, detalle
abierto) no se fija. Estado financiero no tiene tablas en pantalla (solo en el papel): no se
tocó.

### Migraciones nuevas — aplicadas en vecitap-pruebas el 31-oct

| # | Migración | Qué deja |
|---|---|---|
| R12-1 | `20261031160000_multas_al_final.sql` | `deuda_por_orden` e5d46aa2… → **766beca27abf363f4b78b3d21db6654e** (permisos iguales: solo postgres). Comentarios de la función y de `cortes_mensuales.multas_acumuladas` con el orden nuevo. Guarda: `simular_cierre` 5bb826a8… y `cerrar_periodo` cf6653ad… sin cambios. Rollback probado en seco (vuelve a e5d46aa2…) |
| R12-2 | `20261031170000_multa_con_fundamento.sql` | CHECK `cargos_unidad_multa_con_fundamento`: `tipo <> 'multa' or nullif(btrim(referencia), '') is not null`. Si hay multas sin referencia, la migración se detiene y dice cuántas (no inventa un fundamento). Rollback probado en seco |
| R12-3 | `20261031180000_cuentas_en_cero.sql` (01-nov; revertida, corregida y vuelta a aplicar dos veces el mismo día: el recibo sin nada que pagar y el control de seguridad) | `datos_pago_html` 78cc1d2e… → **fdf7692914e87a3c31df7a4168770b46**; `datos_pago_texto` 5be588ad… → **2a6fa6a5dffba8ab25fa031f65bacf9c** (permisos: solo postgres); `correo_recibo` fc342ae7… → **76eed05ec00d037400bd624bdf1dfd2d** (permisos iguales: postgres y authenticated), con el control de quién la llama (ver «Seguridad» abajo). Rollback probado en seco (vuelve a las tres) |
| R12-4 | `20261031190000_cerrar_funciones_expuestas.sql` (01-nov) | `destinatarios_de`, `_usr` y `_entrar` quedan con permisos `postgres=X/postgres` (antes: `destinatarios_de` también authenticated; `_usr` y `_entrar` PUBLIC, también anon). Sin cambios de cuerpo. Rollback probado en seco (ver «Seguridad» abajo) |

**Las multas que ya existen sin referencia:** ninguna. En pruebas hay una sola multa (08D de
Edificio Gustavo, «Multa por ruido · Acta 12/10») y tiene referencia; su recibo de Mayo 2027
(ya emitido) también. En producción la tabla `cargos_unidad` todavía no existe. Si al
aplicarla hubiera alguna, la migración se detiene con «hay N multa(s) sin fundamento»: se
escribe el fundamento en Gastos del mes, «Cargo a una sola unidad» (o se pasa a 'otro'), y
se vuelve a correr. Los recibos
emitidos no se tocan.

**Paso 8: ahora 46.** Las 42 de la ronda 11, y después:

| # | Migración | Depende de |
|---|---|---|
| 43 | `20261031160000_multas_al_final.sql` | guarda md5: 42 (`deuda_por_orden` e5d46aa2…) |
| 44 | `20261031170000_multa_con_fundamento.sql` | 42 (`cargos_unidad.tipo`) |
| 45 | `20261031180000_cuentas_en_cero.sql` | guarda md5: `datos_pago_html` y `datos_pago_texto` de `20261026120000_datos_pago.sql`, y `correo_recibo` de `20261027140000_recibo_titulares_sin_bs.sql` (ninguna migración posterior las toca) |
| 46 | `20261031190000_cerrar_funciones_expuestas.sql` | guarda md5: `destinatarios_de` de `20261031120000_correcciones_revision_r9_r10.sql` (2558c045…; hoy producción tiene 2be2e76b…, la de antes de esa migración); `_usr` y `_entrar` de `esquema_inicial.sql` |

Los rollbacks, al revés: 46, 45, 44, 43 y después 42 (su guarda exige e5d46aa2…, que deja el de 43). Los de 45 y 46 son independientes de los otros.

**La guía completa para aplicarlas (01-nov): [`docs/paso-produccion.md`](paso-produccion.md).**
Las 46 en siete tandas con su verificación, el respaldo con `pg_dump`, el borrado de Guachu y
Edificio arauca, `secretos`, Vercel, Auth, Resend y cron. Reemplaza a las tablas del Paso 8 de
las rondas anteriores.

### Validación (31-oct)

- **A, ejemplos de Gustavo** (Torre Ida 01A, bloque deshecho: Agosto cerrado debiendo $ 100
  de cuota y $ 15 de multa, mora al 1 %, vence el 15/09). Iguales por `simular_cierre()` y
  por `cerrar_periodo()`; reabrir y volver a cerrar da lo mismo:

  | Caso | Al vencer: mora / multas / resto | Mora (base) | Corte: mora / multas |
  |---|---|---|---|
  | Paga $ 0 | 0 / 15 / 100 | 1,00 (100) | 1 / 15 |
  | Paga $ 10 | 0 / 15 / 90 | **0,90 (90)** | 0,90 / 15 |
  | Paga $ 50 | 0 / 15 / 50 | **0,50 (50)** | 0,50 / 15 |
  | Paga $ 110 | 0 / **5** / 0 | **0,00 (0)** | 0 / **5** |
  | Mora previa 5, paga $ 10 | **0** / 15 / **95** | **0,95 (95)** | 0,95 / 15 |
  | Paga $ 50 tarde (20/09) | 0 / 15 / 100 | 1,00 (100) | 1 / 15 |

- **A, Edificio Gustavo, 53 unidades, Junio 2027** (bloque deshecho): tal cual, huella de
  `simular_cierre()` idéntica antes y después (8b19344e…; la mora del edificio está
  apagada). Con la mora al 1 % y un pago de $ 20 el 10/06 en cada unidad, la versión vieja
  contra la nueva: **52 idénticas** (47 con mora); solo cambia **08D**, la única con multa
  ($ 15, Mayo 2027): mora 1,93 → 1,78, porque el pago ya no cubre la multa y la base baja
  $ 15.
- **B en la base** (bloque deshecho): multa con referencia de espacios → rechazada; multa
  sin referencia → rechazada; 'otro' sin referencia → entra; multa con «Art. 12» → entra.
- **B en el navegador** (`next start`, Torre Ida): sin responder, «Referencia
  (opcional)»; con «Sí», «Fundamento (…)»; sin fundamento no guarda y lo pide; con «No»
  vuelve «Referencia (opcional)». Captura `b-fundamento.png`.
- **D y E en el navegador**, a 1280 px y en un iPhone 13 (390 px): «Cómo se reparte» se
  desliza (1013 px en 978 a 1280; 1065 en 356 en el teléfono), «Unidad» queda a 0 px del
  borde y «Total del recibo» se ve al final; ningún monto partido; nada fuera de la
  pantalla en Gastos del mes. Cobros en el teléfono también se desliza con la primera
  columna fija. Cortes, Pagos y Propietarios caben (en el teléfono son tarjetas). Capturas
  `d-reparte-1280.png`, `d-reparte-movil.png`, `d-cortes-*.png`, `d-pagos-*.png`.
- **F, correo** (Edificio Gustavo, que tiene cuenta de condominio y de honorarios pero ningún
  recibo con honorarios): el de **04D, Abril 2027** ($ 70,00, honorario $ 0) antes decía
  «Honorarios de administración: $ 0,00» y el pago móvil; ahora solo «Condominio: $ 70,00» y
  su transferencia, en el HTML y en el texto. Los **397** recibos del edificio con monto
  quedan igual que 04D; los **27** en $ 0,00 o a favor dan **el mismo correo que antes**
  (huella 093a3714… antes y después). **Con las dos cuentas** (04D con $ 10 de honorario, en
  un bloque deshecho): salen las dos, «Condominio: $ 60,00» y «Honorarios de
  administración: $ 10,00». Con montos sueltos: 70/0 → solo condominio; 0/10 → solo
  honorarios; 60/10 → las dos; 0/0 → las dos con $ 0,00, el mismo HTML que antes; sin monto
  → las dos sin monto.
- **F en el navegador** (`next start`, Torre Ida 01A, que debe $ 100 de condominio y $ 0 de
  honorarios, con dos cuentas de prueba que después se borraron, y el acceso de
  residente.prueba a 01A activado mientras duró la prueba y vuelto a dejar inactivo): el
  portal, el papel del portal y el papel de Cortes muestran solo la cuenta del condominio;
  ni «Honorarios de administración» ni el pago móvil. Capturas `f-portal.png`,
  `f-papel-portal.png`, `f-papel-cortes.png`. Las mismas seis combinaciones de arriba,
  sobre `gruposDePago()` y `datosPagoEnPapel()`: el mismo resultado que el correo.
- **F, cuando a ninguna cuenta le toca nada:** el portal dice «Al día» (o «A favor») y muestra
  las cuentas sin montos (ronda 9); el papel dice «No tiene que pagar» (saldo a favor) o «Hoy ·
  Está al día» y no trae «Datos para pagar». Eso no cambió. Solo el papel de un mes viejo de
  Cortes con el recibo justo en $ 0,00 y nada a favor (sin «hoy») lista las cuentas con
  «$ 0,00», como antes (no hay ninguno así en pruebas con correo).
- **F, ajuste del correo con el recibo en $ 0,00 o a favor** (01-nov): antes decía «Total a
  pagar: $ 0,00» con las dos cuentas en «$ 0,00»; ahora «Este mes · A favor $ X · no tiene
  que pagar» (o «Está al día»), sin «Datos para pagar», sin «Vence el» y sin la frase de los
  bolívares; en el texto, «A favor $ X · no tiene que pagar». X es lo que le queda a favor,
  la misma cuenta que el papel. **02D de Mayo 2027**: «A favor $ 8,51 · no tiene que pagar»
  (muestra en `f-correo-02D-mayo-a-favor.html`). **«Al día»**: ningún recibo de pruebas con
  correo está en $ 0,00 sin nada a favor; simulado en un bloque deshecho (02D de Mayo con el
  a favor igual a los cargos): «Está al día · no tiene que pagar», sin datos. Los **27**
  recibos de pruebas en $ 0,00 o a favor que tienen a quién mandar el correo salen todos así.
  **02C y 02D de Abril 2027 no son de este caso:** deben $ 35,00 y $ 19,00 en ese recibo
  (02D pagó después; hoy 02C debe $ 1,63 y 02D tiene $ 8,51 a favor, que es su recibo de
  Mayo). Su correo sigue con «Total a pagar», igual que antes. **04D** queda igual que con la
  primera versión de F. Los **451** recibos con algo que pagar: con el `correo_recibo` nuevo y
  las funciones de datos originales (en seco), la huella es la misma de antes (44d66f6e…): el
  ajuste no toca ningún correo con monto.
- `tsc`, `lint` y `build` en verde.
- **No confirmado:** Accesos (Torre Ida no tiene filas); las tablas de conciliación de Pagos
  (hace falta un archivo del banco); con muchas unidades (Torre Ida tiene una, Edificio
  Gustavo no es de admin.prueba). Ni el CHECK de B ni el orden nuevo en producción: allí no
  hay `cargos_unidad` todavía. F en el navegador con las dos cuentas a la vez (ningún recibo de
  pruebas tiene honorarios; probado en la base y sobre las funciones del código). Nada de F en
  producción: allí todavía no existe `datos_pago`.

### Parte C en el navegador (01-nov)

`next start`, Torre Ida (mes abierto Septiembre 2026), a 1280 px y en un iPhone 13:

- **Menú:** sin «Cobros» (Inicio · Propietarios · Pagos recibidos · Gastos del mes · Cortes
  de cuenta · Mensajes · Estadísticas · Estado financiero · Accesos · Ajustes) y ningún
  enlace a `/cobros`. `/cobros` lleva a Gastos del mes.
- **Ajustes:** «Reglas de cobro del edificio» con «Agregar un cobro» al pie. A 1280 px se
  agregó «R12 Fondo prueba», se le cambió el nombre (quedó guardado al recargar) y se apagó
  (el botón pasa a «Encender»).
- **Gastos del mes:** «Cuotas extraordinarias» y «Cargo a una sola unidad»; ningún «Solo a
  una unidad», ni «Tipo» ni «¿A qué unidad?» en el renglón de gasto. Se agregaron una cuota
  extraordinaria ($ 12 por unidad, 1 cuota), una multa (sin fundamento no guarda; con «R12
  Art. 1», sí: «Multa · no genera mora») y un «El edificio pagó esto» ($ 3: «Lo pagó el
  edificio · es un egreso», no sale repetido en la tabla de gastos). La previa se actualizó
  sola en cada paso ($ 12 → $ 17 → $ 20 en «Cuotas y cargos»).
- **«Cómo se reparte» da lo mismo:** lo calcula la base (`simular_cierre` sigue en
  5bb826a8…) y la tabla de la pantalla no cambió (solo la ayuda de una columna). Con los
  datos de prueba, la pantalla dice 01A · Condominio $ 0,00 · Cuotas y cargos $ 20,00 ·
  Anterior $ 100,00 · Total $ 120,00, y `simular_cierre()` da lo mismo (condominio 20 con 20
  de cuotas y cargos, anterior 100, total 120, y las tres líneas del detalle).
- Nada se sale de la pantalla en el teléfono (Ajustes y Gastos del mes).
- Capturas `c-menu-*`, `c-ajustes-reglas-*`, `c-mes-*`.
- **No probado:** un edificio con muchas unidades (Torre Ida tiene una; Edificio Gustavo no
  es de admin.prueba), y contador o junta (ven Ajustes y Gastos del mes; lo que guardan lo
  decide RLS, como antes).
- **Datos de prueba:** las reglas «R12 Fondo prueba» y «R12 Fondo prueba editado», la cuota
  extraordinaria «R12 Cuota prueba», la multa «R12 Multa prueba» y el gasto directo «R12
  Reparación prueba» de Torre Ida se borraron el 01-nov con el visto bueno de Nicolás
  (filtrando por 'R12 %' y por Torre Ida; quedan 0).

### Seguridad: correo_recibo() y otras funciones (01-nov)

**Corregido.** `correo_recibo()` controla quién la llama desde el 01-nov en vecitap-pruebas y
desde el 02-nov en vecitap-produccion (`20261031180000_cuentas_en_cero.sql`, aplicada en el
paso a producción del tramo 2).

**Quién la llama.** La app, directo: «Probar el correo» de Cortes
(`components/admin/Cortes.tsx:387`); por eso el permiso de authenticated **se queda**. En la
base: `encolar_recibos`, `reenviar_recibo`, `encolar_prueba` y `estado_envio_periodo`, las
cuatro SECURITY DEFINER y con `puede_operar()` sobre la organización del recibo con la sesión de
quien las llama. Ningún cron la llama (`despachar_correos` manda lo que ya está en la cola).

**El control** (R12-3): «Sin acceso a ese recibo» salvo que quien llama pueda operar la
organización del recibo (`puede_operar`), o que sea una llamada sin sesión y fuera de la API
(cron, SQL de mantenimiento: `auth.uid()` nulo y `session_user` distinto de `authenticator`).
**No se usó `current_user = postgres` como en `saldo_unidad()`:** `saldo_unidad` es SECURITY
INVOKER; dentro de una SECURITY DEFINER, `current_user` es siempre su dueño (postgres), así que
ese control habría dejado pasar a todos.

**Validación** (en seco, como la sesión de cada uno, y por la API real):

| Quién | `correo_recibo` 04D | `reenviar_recibo` 04D | `encolar_recibos` Abril 2027 | `estado_envio_periodo` | `encolar_prueba` |
|---|---|---|---|---|---|
| Gustavo (propietaria de la cuenta) | 3 correos | 3 encolados | 83 encolados (con la cola de Abril vaciada en el bloque; sin vaciar, 83 «ya estaban») | responde | encola |
| admin.prueba (otra organización) | «Sin acceso a ese recibo» | «Sin permiso» | «Sin permiso» | «Sin permiso» | «Sin acceso a ese recibo» |
| residente.prueba | «Sin acceso a ese recibo» | «Sin permiso» | «Sin permiso» | «Sin permiso» | «Sin acceso a ese recibo» |

Por la API (PostgREST): sin sesión, «permission denied»; admin.prueba con un recibo de **su**
organización (Torre Ida 01A) pasa (0 correos: 01A no tiene destinatarios), con el de 04D «Sin
acceso a ese recibo»; residente.prueba, «Sin acceso» con los dos (también con su propia
organización: un residente no puede operar). Sin sesión (SQL), los 451 recibos con monto dan
el mismo correo que antes del control (huella 44d66f6e… con las funciones de datos
originales).

**Cambia para contador y junta:** entran a Cortes pero ya no ven «Probar el correo»
(`correo_recibo()` se lo negaría). En la página, con `tieneRolOrganizacion(orgId,
ROLES_OPERAR)` (los roles de `puede_operar`). Probado en el navegador: admin.prueba como
administrador lo ve; con su membresía pasada a «contador» un momento (y devuelta a
«administrador»), no lo ve. «Enviar por correo» sigue visible para ellos y la base se lo
rechaza («Sin permiso»), como antes de la ronda.

**Otras funciones SECURITY DEFINER que authenticated o anon pueden ejecutar** (revisadas en
pruebas; las mismas existen en producción con los mismos permisos):

| Función | Qué deja ver | Gravedad | Qué se hizo |
|---|---|---|---|
| `destinatarios_de(p_unidad)` | Sin ningún control: nombre, correo, teléfono y «recibe corte» del propietario y el inquilino de **cualquier** unidad. Probado por la API: residente.prueba leía los de 04D de Gustavo. La usa `garita_avisar` (que controla con `permitir_garita`); la app no la llama | **Alta** (datos personales de otra organización) | **Cerrada** (R12-4) |
| `_usr(p_correo)` | Sin permisos puestos (PUBLIC, también **anon**): devuelve el id de usuario de cualquier correo registrado. Sirve para saber si un correo tiene cuenta. La usa `_entrar` | **Media** | **Cerrada** (R12-4) |
| `_entrar(p_correo)` | Ayuda de pruebas (PUBLIC, no SECURITY DEFINER): pone los claims de cualquier usuario. Por la API no sirve para hacerse pasar (los claims duran solo esa llamada) | Baja | **Cerrada** (R12-4) |
| `hay_secreto(p_nombre)` | Cualquier usuario con sesión sabe si existe un secreto, cuándo se cambió y su largo | Baja | **Cerrada** (`20261102130000`: solo el operador) |
| `cuota_mensual(p_org)` | Precio de la suscripción y, por unidad, cuántas unidades activas tiene cualquier organización | Baja | Sin sesión: **cerrada** (`20261102130000`). Con sesión: después del piloto |
| `edificio_activo`, `org_al_dia` | Si un edificio está activo / una organización al día | Muy baja | Sin sesión: **cerrada** (`20261102130000`). Con sesión: después del piloto |

**R12-4, el cierre de permisos** (`20261031190000_cerrar_funciones_expuestas.sql`): quita
EXECUTE a public, anon y authenticated en `destinatarios_de`, `_usr` y `_entrar`; quedan solo
para postgres (su dueño). Ninguna cambia de cuerpo. Antes se confirmó quién las llama: la app,
ninguna; en la base, solo `garita_avisar()` (SECURITY DEFINER de postgres, corre como su dueño)
a `destinatarios_de`, y `_entrar` (SECURITY INVOKER, que también se cierra) a `_usr`; ninguna
vista, regla ni política. La guarda comprueba md5, permisos y que nadie más las llame; la de
después, que anon y authenticated ya no las ejecutan y que `garita_avisar` sigue siendo DEFINER
de postgres. Pruebas: por la API, sin sesión, como residente.prueba y como admin.prueba, las
tres dan «permission denied»; el aviso de garita (como el vigilante de Edificio Gustavo, visita
de 02A, en un bloque que se deshace) encola 1 correo antes y 1 después. Rollback probado en
seco (vuelve a abrirlas; `_usr` y `_entrar` quedan con `=X/postgres`, lo mismo que el
PUBLIC por omisión de antes, dicho explícito).

Las demás (las de estadísticas con `permitir_estadisticas`, garita con `permitir_garita`,
`mi_recibo`, `pagos_desde_cierre`, `pagos_por_origen`, `residentes_de`, `invitaciones_de`,
`estado_correos_periodo`…) tienen su control atado a la unidad o a la organización. Las que
devuelven `trigger` no se pueden llamar por la API. `codigo_invitacion_vigente` solo la ejecuta
postgres.

### Título del commit

`Ronda 12 del tramo 2: las multas se pagan al final, multa con fundamento, tablas anchas que se deslizan con la primera columna fija, montos en una línea, cuentas en $ 0,00 fuera de los datos para pagar, correo_recibo() con control de acceso, cierre de permisos de destinatarios_de, _usr y _entrar, y «Cobros» fuera del menú`

## Ronda 11 del tramo 2 (31-oct) — mora que se puede encender, «Cuotas y cargos» y detalles de la ronda 10

Pedido de Nicolás del 31-oct (partes A a D), y después tres ajustes de la revisión
cruzada y la Parte B con tres cambios a la propuesta. En `dev`, **sin commit**. A, B, C y D
aplicadas en vecitap-pruebas. Desvíos frente a `main`: casos **112 a 115** de
`docs/casos-de-uso-mejorados.md`. Para la revisión:
`C:\Users\Nicolas\Downloads\revision-cruzada-ronda11\`.

### Qué se hizo

| Parte | Qué | Dónde |
|---|---|---|
| A | Interruptor «Cobrar mora» en Ajustes, con su texto, el aviso «La mora está apagada…» y sin poder encender con 0 %. La ayuda del porcentaje corregida (decía que la mora previa generaba interés; no es así). La base rechaza `mora_activa` con 0 % | `components/admin/Ajustes.tsx`; migración R11-1 |
| C | «Cómo se reparte»: «Condominio» (cuota ordinaria + redondeo) y «Cuotas y cargos» (extraordinarias de condominio, gasto directo de condominio, cargos de Cobros), con el detalle al pasar el cursor o al tocar. El total no cambia | `components/admin/CierreMes.tsx`; migración R11-2; `types/supabase.ts` |
| D1 | «Para usar Vecitap como administradora, ¡escríbanos!» | `components/admin/SinAdministradora.tsx` |
| D2 | Volver a enviar sin correos nuevos: solo «Entendido» (`Confirmar` con `soloAviso`) | `components/ui/Confirmar.tsx`, `components/admin/Cortes.tsx` |
| D3 | La cifra grande del papel no se parte (`white-space:nowrap`); «A favor …» a 15 pt | `lib/recibo-papel.ts` |
| D4 | El papel del portal lleva el propietario (antes nunca; el de Cortes sí). Causa del «marzo sí, abril no»: el portal imprime solo el último recibo (abril) y no pasaba el nombre; marzo salió de Cortes | `app/(residente)/mi/[unidadId]/recibo/papel/route.ts`, `lib/admin/personas.ts` (`nombreCompleto`) |
| D5 | «¿Cambia el propietario?» salía con solo cambiar el correo (la condición era «el correo es otro»). Ahora: cédula/RIF distinta (las dos cargadas), o nombre **y** correo distintos; con la misma cédula, nunca | `components/admin/DatosUnidad.tsx` |
| B | Las multas no generan mora. Cobros pregunta «¿Es una multa?» (sin respuesta por omisión) y la lista dice «Multa · no genera mora». El gasto «Solo a una unidad» avisa «¿Es una multa? Cárguela en Cobros, así no genera mora.». En «Cuotas y cargos» la multa lleva la etiqueta «multa · no genera mora». El recibo (papel y portal) con mora y una multa dice «Las multas no generan mora.» | `CargosUnidad.tsx`, `cobros/page.tsx`, `CierreMes.tsx`, `lib/recibo-papel.ts`, `Recibo.tsx`, `lib/residente/tipos.ts`; migración R11-3 |

**Decidido por mi cuenta:** «Cuotas y cargos» no incluye las cuotas extraordinarias de
administración o de servicio (ya tienen su columna). Un concepto «porcentaje de
condominio» (si existiera) se calcula sobre todo `condominio`, extraordinarias incluidas,
como hoy, y queda en «Condominio». `types/supabase.ts` editado a mano en las dos líneas de
`simular_cierre` (no regenerado entero). En el papel, si la unidad no tiene propietario
vigente, sale el inquilino bajo «Propietario», igual que en Cortes.

### Migraciones nuevas — aplicadas en vecitap-pruebas el 31-oct

| # | Migración | Qué deja |
|---|---|---|
| R11-1 | `20261031130000_mora_activa_con_porcentaje.sql` | CHECK `edificios_mora_con_porcentaje`: `not mora_activa or interes_mora > 0`. Sin funciones. Rollback probado en seco |
| R11-2 | `20261031140000_cuotas_y_cargos_en_previa.sql` | `simular_cierre` c116e31f… → **d52802ecfebd69c0ad488af6a44079d7**, con `cuotas_cargos numeric` y `detalle_cargos jsonb` al final. Se borra y se recrea (cambia lo que devuelve); permisos iguales (`postgres=X/postgres,authenticated=X/postgres`). Rollback probado en seco (vuelve a c116e31f… sin las columnas) |

| R11-3 | `20261031150000_multas_sin_mora.sql` | `cargos_unidad.tipo` ('multa' u 'otro', NOT NULL, por omisión 'otro'); `cortes_mensuales.multas_acumuladas` (NOT NULL, 0); `deuda_por_orden(uuid, date)` **e5d46aa2bd52c3af12d827555dd52410** (EXECUTE solo para postgres); `simular_cierre` d52802ec… → **5bb826a852dd38de42cfc7ca78bb59a4**; `cerrar_periodo` 2db1cb7b… → **cf6653ad5390d41bc5a4c579af0fd1a1**. Rollback probado en seco (vuelve a d52802ec… y 2db1cb7b…, sin la función ni las columnas) |

**Paso 8: ahora 42.** Las 39 de la ronda 10b, y después:

| # | Migración | Depende de |
|---|---|---|
| 40 | `20261031130000_mora_activa_con_porcentaje.sql` | — |
| 41 | `20261031140000_cuotas_y_cargos_en_previa.sql` | guarda md5: 37 (`simular_cierre` c116e31f…) |
| 42 | `20261031150000_multas_sin_mora.sql` | guarda md5: 41 (`simular_cierre` d52802ec…) y 37 (`cerrar_periodo` 2db1cb7b…) |

Los rollbacks, al revés: primero 42, después 41 (su guarda exige d52802ec…, que deja el
rollback de 42).

### Ajustes de la revisión cruzada (31-oct)

1. **R11-1 y NULL:** `edificios.mora_activa` (default false) e `interes_mora` (default
   1) son **NOT NULL en las dos bases**: la restricción nunca da NULL. Sin cambios.
   (Ojo: el porcentaje por omisión de un edificio nuevo es 1 %, con la mora apagada.)
2. **R11-2, `v_extra` y `v_det` por unidad:** están en el `declare` del bloque interno
   del `for r in … loop` (junto a `v_hechas`), con su valor inicial (`:= 0`, `:= '[]'`):
   el bloque se vuelve a ejecutar en cada vuelta. Mayo 2027 de Edificio Gustavo, con
   Pintura activa: 53 unidades, `cuotas_cargos` = suma del detalle en todas, diferencia
   máxima **0,0000** (sin centavos); 52 con 1 línea (Pintura) y 08D con 3. Tal cual
   (Pintura inactiva): 52 con **0 líneas** y 08D con 2 (55 = 55). El detalle redondea cada
   monto a 2 decimales y `cuotas_cargos` guarda 4: con una cuota por alícuota podría haber
   menos de medio centavo por línea; en estos datos no hay.
3. **D4 y los titulares del recibo:** `20261027140000_recibo_titulares_sin_bs` **no guarda
   titulares en el recibo**: decide a quién va el correo y quién recibe el código.
   `recibos` no tiene ninguna columna de nombres. Se deja como está (el vínculo vigente,
   en el papel del portal y en el de Cortes). Si se quisiera el dueño del momento sin
   tocar el esquema: el vínculo propietario con `desde <= emitido_en` y `hasta` nulo o
   posterior.

### Parte B: lo que cambió frente a la propuesta

- `cargos_unidad.tipo` acepta **'multa' u 'otro'** (no 'consumo'); por omisión 'otro'.
- Las multas **solo desde Cobros**. El gasto «Solo a una unidad» no cambia en la base
  (genera mora) y lleva la ayuda «¿Es una multa? Cárguela en Cobros, así no genera mora.».
- `deuda_por_orden(unidad, fecha)` es la única copia de la fórmula (mora, multas y resto
  a una fecha, con los abonos en ese orden) y la usan `simular_cierre()` y
  `cerrar_periodo()`.
- **Una diferencia con la propuesta, a propósito:** la base de la mora es la de hoy
  (capital + pagos hechos tarde) **menos las multas sin pagar el día del vencimiento**
  (`deuda_por_orden(unidad, vencimiento).multas`), en vez de reescribirla entera como
  «lo que se debía al vencimiento − mora − multas». Las dos dan lo mismo en los ejemplos.
  Pero la reescritura cambia la mora en un caso que no se pidió (mora previa + pago
  tardío: hoy el pago tardío vuelve a la base entero, también lo que cubrió mora). Así,
  **sin multas el resultado es idéntico al de hoy**.
- `recibos.cargos` guarda el tipo de cada línea ('multa' u 'otro'; el gasto directo,
  'otro'). El corte guarda `multas_acumuladas` = multas sin pagar hoy + multas de este
  recibo, sin pasar de lo que queda de condominio después de la mora.
- **No se hizo** (estaba en la propuesta): ver la base de la mora al pasar el cursor por
  «Mora» en «Cómo se reparte». Haría falta otra columna en `simular_cierre()`.

### Validación (31-oct)

- **RLS de `mora_activa`:** una sola política para toda la fila (`edificios_escribir`,
  `puede_operar(org_id)`) y UPDATE de columna para authenticated: quien escribe
  `interes_mora` escribe `mora_activa`, nadie más. Una administradora de otra
  organización: 0 filas.
- **Auditoría:** el trigger `aud_edificios` ya guardaba la fila entera. Guardando desde la
  pantalla: `admin.prueba@vecitap.com`, 20:40 UTC, `mora_activa` false → true.
- **Edificio Gustavo al 1 %** (bloque deshecho): `simular_cierre` de Mayo 2027 → 10C mora
  **9,50**, 08D **1,55**.
- **La previa no cambia de montos:** huella (md5 de todas las columnas viejas de las 53
  unidades) idéntica antes y después de R11-2 en tres estados: tal cual, con «Pintura»
  activa, y con Pintura + mora al 1 %. En ninguna unidad `cuotas_cargos` difiere de la suma
  de su detalle. 08D con Pintura activa (el caso de Gustavo): `condominio` 65 =
  `cuotas_cargos` 65 = «Pintura (cuota 1 de 2)» 10 + «Multa por ruido · Acta 12/10» 15 +
  «Reparacion de tuberia» 40.
- **En el navegador** (`next start`, Torre Ida de Administradora Baja, con un cargo de
  prueba de $ 15; todo vuelto a como estaba): aviso con 1 % y apagada; con 0 % no se
  enciende y pide el porcentaje; al 1 % se enciende, se guarda y sigue encendida al
  recargar; la previa muestra «Cuotas y cargos» $ 15,00 con el detalle al tocar, y la
  mora $ 1,00 sobre $ 100 vencidos.
- **B, Edificio Gustavo, 53 unidades** (bloque deshecho): huellas idénticas antes y después
  de R11-3 en las tres situaciones (tal cual 7a888f8b…, con Pintura a89c99a1…, con Pintura
  y mora al 1 % 462442ba…). Su «Multa por ruido» quedó con tipo 'otro' (genera mora, como
  antes): para que no la genere hay que marcarla en Cobros.
- **B, los ejemplos** (Torre Ida 01A, bloque deshecho: Agosto cerrado debiendo $ 100 de
  cuota y $ 15 de multa, mora al 1 %, vence el 15/09, un gasto común de $ 50 para poder
  cerrar). Iguales por `simular_cierre()` y por `cerrar_periodo()`:

  | Paga | Mora antes de B | Mora con B | Base (recibo) | Multas en el corte |
  |---|---|---|---|---|
  | $ 0 | 1,15 | **1,00** | 100,00 | 15 |
  | $ 10 el 10/09 | 1,05 | **1,00** | 100,00 | 5 |
  | $ 50 el 10/09 | 0,65 | **0,65** | 65,00 | 0 |
  | $ 50 el 20/09 (tarde) | 1,15 | **1,00** | 100,00 | 0 |
  | $ 10 + una multa nueva de $ 7 | — | **1,00** | 100,00 | 12 |

  En la última, `detalle_cargos` trae `{"tipo": "multa", "etiqueta": "R11 prueba multa"}`,
  y **reabrir y volver a cerrar deja `multas_acumuladas` en 12**, igual. Cerrando con una
  reparación, una multa y un consumo, `recibos.cargos` guarda 'otro', 'multa' y 'otro'.
- **B en el navegador** (`next start`, Torre Ida): «¿Es una multa?» sin respuesta; sin
  responder, «Diga si es una multa: las multas no generan mora.»; con «Sí», la lista dice
  «Multa · no genera mora · no es un egreso»; la ayuda del gasto «Solo a una unidad»; en
  «Cuotas y cargos», la etiqueta «multa · no genera mora».
- **D5 en el navegador:** con un propietario de prueba, cambiar solo el correo guarda sin
  preguntar; cambiar nombre y correo pregunta «¿Cambia el propietario?».
- **D4:** como inquilino, RLS deja leer el nombre del propietario de su unidad y 0
  vínculos de otra. El papel generado con `reciboEnPapel` lleva «Propietario» y
  `<div class="cifra larga">A favor $ 10,00</div>`.
- **No probado en el navegador:** D2 y el papel del portal (sí `tsc`, `lint` y `build`).

### Prueba antes del commit: mora previa + multa + pago parcial (31-oct)

Torre Ida 01A, bloque deshecho, mora al 1 %: Agosto cerrado debiendo $ 120 (100 de
cuota, 15 de multa, 5 de mora previa: `mora_acumulada` 5, `multas_acumuladas` 15); paga
$ 10 el 10/09 (vence el 15/09); septiembre con un gasto común de $ 50.

| | Esperado | Resultado |
|---|---|---|
| Mora previa después del pago (`saldo_unidad`, = `r.previo_mora`) | 0 | 0 |
| `deuda_por_orden` al vencimiento: mora / multas / resto | 0 / 10 / 100 | 0 / 10 / 100 |
| Mora de `simular_cierre()` | 1,00 | 1,00 |
| Mora de `cerrar_periodo()` (base) | 1,00 (100) | 1,00 (100,00) |
| Corte nuevo: `mora_acumulada` / `multas_acumuladas` | 1 / 10 | 1 / 10 (saldo 161 = 110 + 50 + 1) |

`r.previo_mora` sale de `saldo_unidad()` y ya viene neto de lo abonado (mora del corte
menos pagos y ajustes de condominio sin cierre, sin pasar de la deuda): es lo mismo que
la mora de `deuda_por_orden()` sin fecha. Solo difieren con un ajuste negativo (anotado
en «Para después del piloto»).

La primera corrida dio `multas_acumuladas` 25: quedaba en septiembre la «R11 prueba
multa» de $ 15 de la prueba en el navegador, que no se llegó a borrar (el borrado pedía
confirmación). Sin ese cargo, 10.

### Título del commit

`Ronda 11 del tramo 2: mora que se puede encender, multas sin mora, «Cuotas y cargos» en la previa y detalles de la ronda 10`

### Propuesta B — las multas no generan mora (la propuesta original; implementada con los cambios de arriba)

Decisión de Gustavo: las multas no generan mora; las reparaciones, los consumos y las
cuotas sí. Todo va al bolsillo de condominio. Un pago cubre primero la mora, después las
multas y al final las cuotas y los demás cargos.

**1. ¿`cargos_unidad` distingue multa de consumo?** No: tiene `concepto`, `referencia` y
`monto`, nada más. Las reparaciones no están ahí: son gastos directos (`gastos`,
`tipo = 'directo'`, «El edificio pagó esto»), y esas generan mora siempre. Propuesta:
- `cargos_unidad.tipo text not null default 'consumo' check (tipo in ('multa', 'consumo'))`.
  En Cobros, «Cargo a una sola unidad» pregunta «¿Es una multa?» sin respuesta por
  omisión (hay que elegir). El `default 'consumo'` es solo para la base: deja lo que ya
  existe como hoy (genera mora).
- `cerrar_periodo()` copia `tipo` a cada línea de `recibos.cargos`. Una línea sin `tipo`
  (recibos anteriores) cuenta como consumo, como hoy.
- Lo que ya existe: en producción no hay nada (no existe `cargos_unidad`, 0 recibos). En
  pruebas hay 1 cargo («Multa por ruido», Edificio Gustavo, mayo abierto): quedaría
  «consumo» y se cambia a mano en Cobros, o lo pongo como «multa» en la misma migración si
  me lo pide.

**2. «Multas pendientes» sin tabla de imputación.** Se sigue el mismo patrón que ya usa
la mora: una foto por unidad en cada cierre y lo que pasó después.
- `cortes_mensuales.multas_acumuladas numeric not null default 0`, escrita por
  `cerrar_periodo()` junto a `mora_acumulada`.
- Una función compartida, `deuda_por_orden(p_unidad uuid, p_hasta date)`, que devuelve
  `(condominio, mora, multas)` a una fecha, con los pagos y ajustes de condominio
  **hasta esa fecha** aplicados en orden:
  ```
  C  = deuda de condominio (lo mismo que saldo_unidad, con pagos/ajustes ≤ p_hasta)
  Mo = mora acumulada del último corte + mora de los recibos posteriores
  Mu = multas del último corte + multas de los recibos posteriores
  A  = pagos conciliados + ajustes de condominio sin cierre, con fecha ≤ p_hasta
  mora   = min(max(Mo − A, 0), max(C, 0))
  multas = min(max(Mu − max(A − Mo, 0), 0), max(C − mora, 0))
  ```
- La base de la mora, igual en `simular_cierre()` y `cerrar_periodo()`, pasa a ser:
  `base = max(C − mora − multas, 0)` con `p_hasta = día de vencimiento`. Reemplaza el
  «capital + pagos hechos tarde» de hoy (es lo mismo dicho de otra forma: lo que se debía
  el día del vencimiento), y le saca las multas.
- Al cerrar: `multas_acumuladas` = las multas pendientes de hoy (`p_hasta` = hoy) + las
  multas del recibo que se emite.
- `saldo_unidad()` no cambia (la mora pendiente ya la calcula con «primero la mora»).

**3. Tres ejemplos** (debe $ 100 de cuota y $ 15 de multa, sin mora previa; el pago
antes del vencimiento):

| Paga | Cubre | Queda | Base de mora hoy | Base propuesta | Mora al 1 % (hoy → propuesta) |
|---|---|---|---|---|---|
| $ 0 | — | multa 15, cuota 100 | 115 | **100** | 1,15 → **1,00** |
| $ 10 | 10 de la multa | multa 5, cuota 100 | 105 | **100** | 1,05 → **1,00** |
| $ 50 | la multa entera y 35 de la cuota | multa 0, cuota 65 | 65 | **65** | 0,65 → **0,65** |

Si los $ 50 se pagan **después** del vencimiento: hoy la base es 65 + 50 = 115; con la
propuesta, el día del vencimiento se debían 115 con 15 de multa: base **100**.

**4. Qué cambia en pantalla.** Recibo (papel, portal, correo): la línea de la multa igual
que hoy, con su motivo; debajo de «Intereses de mora», en letra chica, «Las multas no
generan mora». «Cómo se reparte»: el detalle de «Cuotas y cargos» marca cada multa
(«multa»), y al pasar el cursor por «Mora» se ve la base («sobre $ 100,00 vencidos; no
cuenta $ 15,00 de multas»). Cobros: la pregunta «¿Es una multa?» al cargar y una
etiqueta en la lista. Lo pagado y el saldo no cambian: solo cambia cuánto genera mora.

**Riesgo a decidir:** tocar `cerrar_periodo()` y `simular_cierre()` otra vez (las dos con
guarda md5 encadenada) y agregar una columna a `cortes_mensuales`. Va después de R11-2.

## Ronda 10b del tramo 2 (31-oct) — correcciones de la revisión cruzada de las rondas 9 y 10

Pedido de Nicolás del 31-oct (partes A a D), con una ampliación el mismo día (A2 en las
tres funciones, A3, A4, `public/inicio.html` y «Para después del piloto»). En `dev`,
**sin commit**. Para la revisión: `C:\Users\Nicolas\Downloads\revision-cruzada-ronda10b\`
(la migración, su rollback, el rollback de `cargos_unidad` modificado con su `.diff`, el
`.diff` de `public/inicio.html` y el script de la prueba de la Parte C). Código de la
app: solo `public/inicio.html` (dos líneas); la Parte C no necesitó cambios.

### Qué se hizo

| Parte | Qué | Resultado |
|---|---|---|
| A1 | `pagos_desde_cierre(uuid)`: el control deja de usar `not in (select unidades_visibles())` y pasa a `p_unidad is null or not exists (… where v = p_unidad)` | md5 7b86d8ac… → **c17eb556849fb630e4f2e43b83318d2f**. Permisos iguales |
| A2 | «hola@vecitap.com» → «info@vecitap.com» en `org_campos_del_operador()`, `exigir_org_al_dia(uuid)` y `edificio_dentro_del_tope()` (2 veces). No queda ninguno en `public` | 0b281102… → **c43fde43b1187e0c8894da9773f2d07c**; 61529947… → **b9c832365abf7318944d6c15f29593d7**; f1f555e8… → **dcdd9fecaaf51552794b5a0fa2d18268** |
| A3 | `destinatarios_de(uuid)` devuelve el correo con `lower(btrim(…))` | 2be2e76b… → **2558c045144a6e72adfbd5b8632f4255** |
| A4 | `esc_html(text)` escapa también `"` (`&quot;`) y `'` (`&#39;`) | a5f0a43b… → **dc4d15f24644035a3580d97ef58f5b67** |
| — | `public/inicio.html` (la portada de vecitap.com: `next.config.ts` la sirve en `/`): el `mailto:` y el texto, a info@vecitap.com | 2 líneas (703 y 705) |
| B | Rollback de `cargos_unidad`: la guarda aborta si hay cargos en meses abiertos («ABORTADA: hay 2 cargos en 1 mes abierto: se perderían…») | Probado en seco, tres casos (abajo) |
| C | Escapado del motivo del cargo en el papel | Ya estaba escapado: sin cambios |
| D | Comprobaciones de solo lectura en las dos bases | Tabla de abajo |

**A1, lo que se encontró antes de cambiarlo.** `unidades_visibles()` devuelve `SETOF uuid`
y es la misma en las dos bases (md5 b7adaa13…). **No puede devolver NULL**: las dos
primeras ramas sacan `unidades.id` (clave primaria) y la tercera filtra
`m.unidad_id is not null`. El único NULL posible era `p_unidad = NULL`, y ahí la función
devolvía 0 y 0 (`unidad_id = NULL` no encuentra filas): no se filtraba nada ajeno. El
cambio es preventivo. **El mismo `not in (select unidades_visibles())` está en
`saldo_visible()` y en `datos_pago_de()`**: no se tocaron (va en «Para después del
piloto», abajo).

**A3, quién llama a `destinatarios_de()`.** En pruebas, y en producción después del paso
23 (`20261027140000`), solo `garita_avisar()`, que usa el correo únicamente como
`destino` de la cola: nada compara mayúsculas. En el código de la app nadie la llama (un
comentario en `lib/admin/cargar-datos/analisis.ts`). En producción hoy también la llama
`correo_recibo()`, pero ese cuerpo lo reemplaza el paso 13 y deja de llamarla en el 23:
**la guarda del 39 comprueba que la única que la llama sea `garita_avisar()`**. Ninguna
vista, índice ni restricción depende de `destinatarios_de()` ni de `esc_html()`.

**A4, quién usa `esc_html()`:** `correo_recibo()`, `datos_pago_html()`,
`enviar_mensaje()` y `garita_avisar()`, siempre dentro del HTML del correo (texto, o
atributo entre comillas dobles).

**Migración nueva:** `20261031120000_correcciones_revision_r9_r10.sql`. La primera
versión (A1 y A2 en una sola función) se aplicó el 31-oct a la mañana; para la
ampliación se revirtió con su rollback y se aplicó el archivo nuevo tal cual
(`execute_sql`), así que pruebas tiene exactamente el archivo. Verificación (las
escrituras de prueba, dentro de un bloque deshecho a propósito; sin restos después):
- md5 y permisos de las seis funciones: los del archivo; los permisos, iguales a antes.
  `hola@vecitap.com` en `public` → 0. `esc_html('<a href="x">O''Brien & co</a>')` →
  `&lt;a href=&quot;x&quot;&gt;O&#39;Brien &amp; co&lt;/a&gt;`.
- A1: una administradora de otra organización con una unidad ajena → «Sin acceso a esa
  unidad»; con NULL, el mismo error. Un inquilino con «Solo el recibo del mes»
  (`inquilino_ve = 'mes'`, puesto solo para la prueba), con un pago confirmado de 40 y
  uno reportado de 15 del propietario → 40 / 15, y 0 pagos por RLS. Igual que antes.
- A2, los tres mensajes, con el texto nuevo: cambiar el plan («… Escríbanos a
  info@vecitap.com si necesita cambiarlos.»), una organización suspendida («… Escríbanos
  a info@vecitap.com.») y un edificio más allá del tope («Su plan llega hasta 2
  edificio(s). Escríbanos a info@vecitap.com para ampliarlo.»). La variante «Su cuenta es
  de un solo condominio…» no se ejercitó (no había una cuenta de ese tipo a mano); su
  reemplazo está en el conteo «exactamente una vez» y en el md5.
- A3: con el correo de la persona puesto como el de la cuenta del operador, en mayúsculas y
  con espacios alrededor, el aviso de la garita llega a la cola en minúsculas y sin espacios.
- A4, **los correos se ven igual**: con «Administradora Union», el nombre de la
  organización y del edificio con comillas (`"Q" O'Brien`, `«Torre "A"» D'Elia`) y un
  mensaje con comillas en el asunto y el texto, se generaron el recibo
  (`correo_recibo`), el mensaje (`enviar_mensaje`) y el aviso de garita
  (`garita_avisar`) con el `esc_html()` viejo y con el nuevo. En los tres, el HTML nuevo
  es **idéntico al viejo** si se cambian `&quot;` → `"` y `&#39;` → `'`: lo único
  distinto son esas entidades, que el lector de correo muestra como el carácter.
- **El rollback, en seco**: vuelve las seis a 7b86d8ac…, 0b281102…, 61529947…,
  f1f555e8…, 2be2e76b… y a5f0a43b…. La base quedó con la migración aplicada.

**«hola@vecitap.com» que queda:** solo citado en `20261028150000` y su rollback (el
texto de antes, correcto que quede así), y en `esquema_inicial.sql` (histórico).
`public/inicio.html` sí se usa: es la portada de vecitap.com, así que se corrigió.

**B, prueba en seco** (cada caso dentro de una transacción deshecha):
1. Dos cargos en un mes abierto → «ABORTADA: hay 2 cargos en 1 mes abierto: se
   perderían. Quítelos o cierre esos meses antes del rollback.»
2. Un cargo solo en un mes cerrado (metido con el trigger desactivado dentro de la
   transacción, porque las guardas de cierre no dejaban cerrar un mes para la prueba) →
   la guarda pasa y el `drop table` corre.
3. Sin cargos → el rollback entero: `cerrar_periodo` eaa0fce9…, `simular_cierre`
   19b62999…, sin la tabla.

**C, lo que se revisó:**
- `lib/recibo-papel.ts`: `linea()` ya escapa con `esc()` (`& < > "`); `lineasDeCargos()`
  devuelve texto crudo y `linea()` lo escapa una sola vez. Los nombres de los conceptos
  entran crudos a `linea()`: tampoco quedan escapados dos veces. Probado con un cargo
  `<b>Multa</b> & "ruido"` y referencia `Acta <12/10> & "firma"` → la celda dice
  `&lt;b&gt;Multa&lt;/b&gt; &amp; &quot;ruido&quot; · Acta &lt;12/10&gt; …` (se lee
  literal, sin negrita), y no aparece ningún `&amp;lt;`.
- `lib/admin/papel-recibos.ts` no arma HTML: pasa los datos a `reciboEnPapel()`.
  `lib/datos-pago.ts` (cuentas en el papel) y `lib/admin/imprimir-estado.ts` (estado de
  cuenta) escapan todo lo que escribe la administradora.
- `correo_recibo()` **no lleva los cargos** (ni concepto ni referencia). Todo lo que
  escribe la administradora (nota, nombre de la organización y del edificio, código de
  la unidad, datos de pago vía `datos_pago_html()`) pasa por `esc_html()`.
  **Una salvedad, corregida en A4:** `esc_html()` no escapaba la comilla doble, y
  `ajustes_correo.enlace_base` entra en `href="%s"`. La política
  `ajustes_correo_escribir` (`puede_operar`) deja escribirla a una administradora por la
  API, aunque ninguna pantalla lo hace: con un `"`, se cortaba el atributo del enlace
  (solo en los correos de su propia organización). Falta validar que empiece con
  `https://` (en «Para después del piloto»).

### Parte D: comprobaciones de solo lectura

| | vecitap-pruebas | vecitap-produccion |
|---|---|---|
| D1 `inicio_dia_local(p_dia date) → timestamptz` (de `20260928140000_garita_bitacora_dia_local.sql`, ya aplicada en las dos) | existe, md5 7a5d4a83… | existe, md5 7a5d4a83… |
| D1 `hoy_local() → date` (la misma migración) | existe, md5 6249fb2c… | existe, md5 6249fb2c… |
| D1 `momento_cupo(p_n integer) → timestamptz` (de `20261027160000_correos_estado_y_cupo.sql`, **pendiente en producción**: paso 25) | existe, md5 9f7d811a… | **no existe** |
| D1 `puesto_en_cola(p_mensaje boolean, p_encolado timestamptz) → integer` (la misma, **pendiente**) | existe, md5 1722c487… | **no existe** |
| D2 `cola_correo` con `destino <> lower(btrim(destino))` | **0** (de 197) | **0** (la cola está vacía: 0 filas) |
| D3 `server_version` | 17.6 | 17.6 |
| D4 `DELETE`/`TRUNCATE` sobre `tareas_log` en funciones de `public` o en `cron.job` | ninguno (3 tareas: `vecitap_cobros`, `vecitap_tasa`, `vecitap_correos`); 16.217 filas | ninguno (las mismas 3 tareas); 10.087 filas |

**D2, de dónde podría venir un destino sin normalizar.** Ningún trigger ni CHECK de
`cola_correo` lo exige. `encolar_recibos`, `reenviar_recibo` y `encolar_prueba` encolan
`lower(btrim(…))`; `enviar_mensaje` toma los correos de `destinatarios_mensaje()`, que ya
los normaliza. **`garita_avisar()` encola `d.correo` de `destinatarios_de()`, que solo
hace `btrim`, sin `lower`.** En pruebas el 0 sale de que ninguna persona tiene hoy un
correo con mayúsculas. En producción hay **1 persona** con el correo sin normalizar: si
esa unidad recibía un aviso de la garita, iba a la cola tal cual. **Corregido en A3.**

**D4:** `tareas_log` no se poda en ninguna de las dos bases: crece con cada corrida del
cron. En pruebas, casi todo es `despachar_correos` (15.540 filas) y `tasa_bcv` (593). En
producción, `despachar_correos` (9.717), `tasa_bcv` (338) y `cobros_suscripcion` (34).
Va en «Para después del piloto».

### D5: lo que falta en producción — las 39 migraciones, en orden

Comprobado el 31-oct por lectura: **producción sigue en
`20260929120000_segunda_ronda_dia_local.sql`**, como el 29-oct. No está ninguna de las
38 del Paso 8 (`unidades.paga` no existe, `crear_invitacion` f29847e7…, `correo_recibo`
343c43e8…, `cerrar_periodo` 5f202965…, `simular_cierre` 334a723c…, `despachar_correos`
9c5e5a39…, `org_campos_del_operador` 1aa49bce…, `saldo_unidad` 1396d408…; no existen
`momento_cupo`, `pagos_desde_cierre`, `fecha_ve`, `cargos_unidad` ni `recibos.cargos`).
Las guardas md5 de las migraciones que tocan esas funciones por primera vez coinciden con
lo que hay hoy en producción (también `pagos_posible_duplicado` af337303…,
`crear_organizacion` 443c0239…, `administra_algo` 80bd69fb…, `traer_tasa_bcv`
1a8f607a…).

**Reemplaza al Paso 8 de la ronda 10**: los mismos 38, en el mismo orden y con la misma
verificación de esa tabla, más el **39**. Respaldo antes (docs/respaldo.md). Columna
«Depende de»: la otra migración que exige su guarda o su cabecera. Si se aplican
en este orden, se cumplen todas.

| # | Migración | Depende de |
|---|---|---|
| 1 | `20260930120000_unidades_paga.sql` (correr su paso 0 antes) | — |
| 2 | `20260930130000_puede_operar_search_path.sql` | nombra 1 |
| 3 | `20260930140000_vinculos_org_coherente.sql` | nombra 1 y 2 |
| 4 | `20261005120000_crear_invitacion_reemplaza_pendiente.sql` | — |
| 5 | `20261008120000_reemplazar_inquilino.sql` | 1 |
| 6 | `20261008130000_mis_cuotas.sql` | — |
| 7 | `20261008140000_reemplazar_propietario.sql` | — |
| 8 | `20261008150000_indices_saldo_unidad.sql` | — |
| 9 | `20261018120000_periodo_cerrado_exige_tasa.sql` | — |
| 10 | `20261018130000_unidades_tipo_correo_respaldo.sql` | — |
| 11 | `20261018140000_importar_unidades.sql` | 1 |
| 12 | `20261025120000_importar_unidades_plantilla.sql` | 11 |
| 13 | `20261026120000_datos_pago.sql` | guarda md5 de `correo_recibo` (la de producción hoy); nombra 3 |
| 14 | `20261026130000_invitacion_en_recibo.sql` | 4 y 13 |
| 15 | `20261026140000_cobro_solo_usd.sql` | guarda md5: 14 |
| 16 | `20261026150000_cuotas_extraordinarias.sql` | guarda md5 de `cerrar_periodo`/`simular_cierre` (los de producción hoy) |
| 17 | `20261026160000_redondeo_cuotas.sql` | 15 y 16 |
| 18 | `20261026170000_mensajes_masivos.sql` | guarda md5 de `despachar_correos` (la de producción hoy) |
| 19 | `20261026180000_estado_financiero.sql` | — |
| 20 | `20261026190000_pago_agrupado.sql` | guarda md5 de `pagos_posible_duplicado` (la de producción hoy) |
| 21 | `20261027120000_importar_corrige_fichas.sql` | guarda md5: 12 |
| 22 | `20261027130000_pago_agrupado_completo.sql` | guarda md5: 20 |
| 23 | `20261027140000_recibo_titulares_sin_bs.sql` | 14 y 15 |
| 24 | `20261027150000_redondeo_total.sql` | 17 |
| 25 | `20261027160000_correos_estado_y_cupo.sql` (crea `momento_cupo` y `puesto_en_cola`) | 18 y 23 |
| 26 | `20261028120000_redondeo_regla_gustavo.sql` | 24 |
| 27 | `20261028130000_avisos_resend.sql` | 25 |
| 28 | `20261028140000_cupo_por_organizacion.sql` | 25 |
| 29 | `20261028150000_solo_operador_y_ajustes_seguridad.sql` | guarda md5 de 4 funciones (las de producción hoy) |
| 30 | `20261028160000_saldo_unidad_control.sql` | guarda md5 de `saldo_unidad` (la de producción hoy) |
| 31 | `20261028170000_permisos_sobrantes.sql` | — |
| 32 | `20261028180000_pagos_desde_cierre.sql` | — |
| 33 | `20261029120000_permisos_authenticated.sql` | 31 |
| 34 | `20261029130000_estado_envio_periodo.sql` | 23 y 27 |
| 35 | `20261029140000_cargos_en_recibo.sql` | guarda md5: 26 |
| 36 | `20261029150000_fechas_ve.sql` | 28 |
| 37 | `20261029160000_cargos_unidad.sql` | guarda md5: 35 |
| 38 | `20261029170000_reenviar_sin_duplicar.sql` | guarda md5: 25 |
| **39** | **`20261031120000_correcciones_revision_r9_r10.sql`** | **guarda md5: 29 y 32; y 23 (comprueba que solo `garita_avisar` llama a `destinatarios_de`)**. Las otras cuatro funciones que toca (`exigir_org_al_dia`, `edificio_dentro_del_tope`, `destinatarios_de`, `esc_html`) no las cambia ninguna del 1 al 38: su md5 de hoy en producción es el que exige la guarda |

Verificación del 39: el punto 1 del archivo, las seis funciones con su md5
(`pagos_desde_cierre` c17eb556849fb630e4f2e43b83318d2f, `org_campos_del_operador`
c43fde43b1187e0c8894da9773f2d07c, `exigir_org_al_dia` b9c832365abf7318944d6c15f29593d7,
`edificio_dentro_del_tope` dcdd9fecaaf51552794b5a0fa2d18268, `destinatarios_de`
2558c045144a6e72adfbd5b8632f4255, `esc_html` dc4d15f24644035a3580d97ef58f5b67), y
`select count(*) from pg_proc where pronamespace = 'public'::regnamespace and prosrc like
'%hola@vecitap.com%';` → 0. La del 1 al 38: la tabla del Paso 8 de la ronda 10. Al final,
la comparación de conjunto de md5 de `public` entre las dos bases (la corro yo por
lectura).

### Para después del piloto (anotado, sin tocar)

- **`saldo_visible()` y `datos_pago_de()`** tienen el mismo `not in (select
  unidades_visibles())` que tenía `pagos_desde_cierre()`. Hoy no se puede saltar
  (`unidades_visibles()` no devuelve NULL), pero con `p_unidad = NULL` el control no
  entra. Mismo arreglo que A1: `p_unidad is null or not exists (…)`, con guarda md5.
- **Poda de `tareas_log`**: una tarea de cron que borre lo viejo (por ejemplo, más de 90
  días de `despachar_correos` y `tasa_bcv`). **Nunca las filas `r9_permisos_sobrantes`
  ni `r10_permisos_authenticated`**: son el respaldo de permisos que leen los rollbacks
  de `20261028170000` y `20261029120000`, y la guarda de `20261029120000` exige la de r9.
  Lo más seguro es podar por lista de tareas (las del cron), no «todo lo viejo menos
  esas dos».
- **`ajustes_correo.enlace_base` tiene que empezar con `https://`** (CHECK o trigger).
  Hoy una administradora puede escribir cualquier texto por la API (política
  `ajustes_correo_escribir`, `puede_operar`), y ese valor es el enlace «Ver mi recibo» y
  el de los bolívares en todos los recibos de su organización. Con A4 ya no puede romper
  el atributo, pero sí poner `javascript:` o el enlace a otro sitio.
- **(Ronda 11) Un pago tardío mayor que la deuda infla la base de la mora.** La base es
  «capital + pagos hechos después del vencimiento»: el capital no baja de 0, pero el pago
  tardío suma entero. Debe 115 y paga 120 tarde: capital 0 + 120 = base 120, cuando lo
  que se debía al vencimiento era 115. Viene de antes de la ronda 11 (ronda 8). Arreglo
  posible: tope de la base en lo que se debía el día del vencimiento
  (`deuda_por_orden(unidad, vencimiento)`).
- **(Ronda 11) El rollback de `20261031150000_multas_sin_mora` no se detiene si hay
  multas marcadas en meses abiertos** (el de `cargos_unidad` sí se detiene si hay
  cargos). Al correrlo, esas multas vuelven a generar mora sin aviso. Arreglo: la misma
  guarda («hay N multas en M meses abiertos»).
- **(Ronda 11) Un edificio nuevo nace con `interes_mora` 1 % y la mora apagada**
  (default de la columna): el aviso «La mora está apagada: no se cobrará aunque haya
  porcentaje.» sale en Ajustes desde el primer día. Arreglo posible: default 0, o que
  el alta del edificio pregunte si cobra mora.
- **(Ronda 11) `saldo_unidad()` y `deuda_por_orden()` descuentan los abonos de la mora
  distinto si hay un ajuste negativo** (uno descuenta pagos y ajustes por separado con
  tope en 0; el otro, juntos). Hoy no hay ningún ajuste negativo en ninguna de las dos
  bases, así que dan lo mismo.
- **(Ronda 12) Gastos de cobranza y honorarios** (primeros en el orden de imputación de
  la ley, antes que la mora) no existen en la app. Hoy un pago cubre mora → cuotas y
  cargos → multas. Si se agregan, van antes de la mora en `deuda_por_orden()`.
- **(Ronda 12, decisión de Nicolás) El cargo que no es de condominio** (el «recargo por
  gestión de cobranza», a Administración): desde la Parte C no tiene pantalla (salió «Solo a
  una unidad», que dejaba elegir Condominio o Administración). Va junto con gastos de
  cobranza y honorarios, después del piloto: pide una pregunta «¿De quién es ese dinero?» en
  el cargo, una columna nueva en `cargos_unidad` y tocar `simular_cierre()` y
  `cerrar_periodo()`. Hoy no hay ninguno en ninguna de las dos bases. Un gasto directo de
  Administración que existiera en un mes abierto se cobraría igual y saldría en «Cargo a una
  sola unidad» (para corregirlo o quitarlo).
- **(Ronda 12, decisión de Nicolás) Tres funciones SECURITY DEFINER que cualquier usuario
  con sesión puede ejecutar** sin control de organización (ver «Seguridad» en la ronda 12;
  la cuarta, `hay_secreto`, se cerró en `20261102130000`):
  `cuota_mensual(p_org)` (precio y unidades activas de cualquier organización),
  `edificio_activo(p_edificio)` y `org_al_dia(p_org)` (estados). Antes de quitarles el
  permiso, revisar quién las llama (la app y las políticas: `edificio_activo` y `org_al_dia`
  pueden estar en reglas de RLS) y, si hace falta, darles un control como el de
  `correo_recibo()`.

### Título del commit

`Ronda 10b del tramo 2: correcciones de la revisión cruzada (pagos_desde_cierre sin NOT IN, contacto info@, correos en minúsculas y comillas escapadas en los correos, rollback de cargos con guarda)`

## Ronda 10 del tramo 2 (29-oct) — antes del primer envío de recibos de GRUPO ING3

Pedido de Nicolás del 29-oct (bloques A a E), con los resultados de Gustavo de la
ronda 9 (4 OK, 3 OK con pedidos, 1 pendiente: Resend, espera el webhook). Todo en
`dev`, **sin commit**. Desvíos frente a `main`: casos **107 a 111** de
`docs/casos-de-uso-mejorados.md`. Pasa a producción con el **Paso 8** completo
(abajo), que ahora junta las rondas 2 a 10 en una sola lista.

### Qué se hizo, por bloque

| Bloque | Qué cambió | Caso |
|---|---|---|
| A1 | `types/supabase.ts` regenerado con la herramienta (contra pruebas): las tres funciones agregadas a mano en la ronda 9 (`dar_de_baja_acceso`, `pagos_desde_cierre`, `registrar_evento_correo`) coinciden exactas; solo aparece lo nuevo de la ronda 10 | — |
| A2 | R10-1: TRUNCATE, REFERENCES, TRIGGER y MAINTAIN fuera de `authenticated` en todo `public`, también por omisión. Ninguna función ni tarea programada los usa | — |
| A3 | «Esta cuenta no administra ningún edificio»: botón «Escribir por WhatsApp» (wa.me/584122348595, con el mensaje ya escrito) y +58 412-234-8595 a la vista; debajo, info@vecitap.com. Los dos en `lib/contacto-vecitap.ts` | 107 |
| B1 | «Enviar por correo» en un mes ya enviado o con correos en la cola: «Este mes ya se envió el 28/10/2026, 4:40 p. m.; volver a enviar manda N correos más. ¿Seguro?», con N de la base (R10-2) | 108 |
| B2 | Cortes: «Este mes: N enviados · M en cola · X no salieron · Y rebotaron · Z unidades sin correo · Ver cuáles»; la lista con unidad, correo, «Qué pasó» en palabras, «Corregir en la ficha» y «Reenviar recibo». «Reenviar recibo» ya no duplica un correo que espera en la cola (R10-6, de la validación) | 108 |
| B3 | Recibo impreso / PDF (portal y Cortes): sin deuda hoy, arriba «Hoy · Está al día» o «Hoy · A favor $ 50,00 · no tiene que pagar» con el peso del total, y al lado «Total del recibo». El total se llama «Total del recibo» (papel y portal). Cortes lleva los saldos de hoy solo en el último mes cerrado | 109 |
| B4 | Una sola forma de escribir fechas: «28/10/2026, 4:40 p. m.» y «28/10/2026», en hora de Venezuela (`formatoFecha`/`formatoHora`/`formatoFechaHora` en `lib/formato.ts`; `fecha_ve`/`fecha_hora_ve` en la base, R10-4, para el aviso de cupo, el aviso de visita de la garita y el error al reabrir un mes) | 110 |
| B5 | Solo documentación: «El día del plan pago de Resend», abajo | — |
| C | «Cargo a una sola unidad» en Cobros (R10-3 y R10-5): multa o consumo, que no es egreso; o «El edificio pagó esto», que es egreso. Línea propia con su motivo en el recibo, el portal, el papel y Cortes | 111 |
| D | Solo anotado: «Para después del piloto», abajo | — |
| E | Validación con «ZZZ Validación Ronda 10», abajo | — |

**Decidido por mi cuenta:** el mes del cargo es el mes abierto (si no hay, la tarjeta lo
dice); para cambiar un cargo de «multa» a «lo pagó el edificio» hay que quitarlo y
volver a cargarlo (son dos tablas); en Cortes, «Hoy · …» solo en el último mes cerrado
(el papel de un mes viejo es el del día de su cierre); los recibos emitidos antes de la
ronda 10 siguen con una línea «Cargos de su unidad» (no tienen el detalle); el residente
no lee `cargos_unidad` (lo ve en su recibo al cerrar).

### Cargo a una sola unidad: cómo queda en el estado financiero

Aprobado por Nicolás el 29-oct, antes de construirlo: el cargo de Cobros va a una tabla
propia y no a `gastos`, porque un gasto es egreso en el estado financiero. En los dos
casos: bolsillo de condominio; si no se paga, al mes siguiente es deuda de condominio y
cuenta para la mora igual que la cuota; línea propia con su motivo; entra en
`simular_cierre()` y en `cerrar_periodo()` con el mismo cálculo (antes de la mora y del
redondeo); se corrige o se quita mientras el mes está abierto, y la base no lo deja
tocar al cerrarlo.

| Caso | Dónde queda | Estado financiero |
|---|---|---|
| Multa, consumo u otro cobro | `cargos_unidad` (nueva) | **No es egreso.** Cuando la unidad paga, el pago conciliado entra como **ingreso** |
| Reparación que pagó el edificio y le cobra a una unidad («El edificio pagó esto») | `gastos`, tipo `directo` (el gasto «Solo a una unidad» de siempre) | **Egreso** el mes en que se registra (lo que se le pagó al plomero), en «Cargos a una unidad»; cuando la unidad paga, **ingreso**. El edificio queda en cero |

**Dos cosas que se vieron y no se tocaron** (anotadas para después del piloto):
1. Gastos del mes → «Solo a una unidad» deja elegir el bolsillo «Administración»
   («un recargo por gestión de cobranza»). Ese gasto también sale como egreso del
   edificio en el estado financiero, sin serlo. En producción no hay ninguno
   (0 gastos). Lo simple: en Gastos del mes, quitar la opción y mandar eso a Cobros.
2. Con un gasto directo de bolsillo «Administración», `simular_cierre()` lo suma a
   administración y `cerrar_periodo()` al condominio. El total da igual; cambia solo
   en qué bolsillo queda la deuda. Se arregla junto con el punto 1.

### Migraciones nuevas — aplicadas en vecitap-pruebas el 29-oct

Con `execute_sql`, el archivo tal cual. **El md5(prosrc) de pruebas es el del archivo en
todas.**

| # | Migración | md5(prosrc) que deja |
|---|---|---|
| R10-1 | `20261029120000_permisos_authenticated.sql` | (sin funciones) authenticated sin TRUNCATE/REFERENCES/TRIGGER/MAINTAIN en `public`: 0 objetos. **El rollback se probó de verdad** (volvieron los privilegios y los de por omisión) y se volvió a aplicar |
| R10-2 | `20261029130000_estado_envio_periodo.sql` | `estado_envio_periodo` 1ffdc2eba5960fa1d868b676ffe69136 |
| R10-3 | `20261029140000_cargos_en_recibo.sql` | `cerrar_periodo` eaa0fce90bcfe90a248a0c0393f8f3b1 (+ `recibos.cargos`). El rollback, probado, vuelve a 36bdef30… |
| R10-4 | `20261029150000_fechas_ve.sql` | `despachar_correos` d20348414484564578a3469ed7940c89, `garita_avisar` afd9c226b53ff1acfe7916d0a95758fd, `reabrir_periodo` 482c12b7434a33c76696a5ff66d69b81, `fecha_ve` ff704daf3dcd23234bd5619bf203eec6, `fecha_hora_ve` 44079179f4bffb33e3691cb0101c2182 |
| R10-5 | `20261029160000_cargos_unidad.sql` | `cerrar_periodo` 2db1cb7be8c9a6d8330e29da8a6a7ac3, `simular_cierre` c116e31f4170921832b2f640a5592d77 (+ `cargos_unidad`, su guarda y RLS). **El rollback se probó en seco** (dentro de una transacción deshecha: deja eaa0fce9… y 19b62999… y sin la tabla) |
| R10-6 | `20261029170000_reenviar_sin_duplicar.sql` (salió de la validación de B2) | `reenviar_recibo` 5786e9909401cca6bbacaf9302276efd. **El rollback se probó en seco** (vuelve a 9b2cd130…) |

Cada una con su rollback en `supabase/rollbacks/` (guarda md5). Dependencias: R10-1
después de R9-6; R10-2 después de R9-2 y de 20261027140000; R10-3 después de R9-1;
R10-4 después de R9-3; R10-5 después de R10-3; R10-6 después de R8-5. `types/supabase.ts` regenerado con la
herramienta después de R10-5. Para la revisión cruzada:
`C:\Users\Nicolas\Downloads\revision-cruzada-ronda10\` (las seis con sus rollbacks y
el `.diff` del código).

### Pendiente antes del Paso 8

- **info@vecitap.com tiene que existir** (lo crea Gustavo): la pantalla «Esta cuenta no
  administra ningún edificio» lo muestra como enlace. Si cambia, es una línea en
  `lib/contacto-vecitap.ts`.
- La revisión cruzada de las seis migraciones de la ronda 10.

### Paso 8: las 38 migraciones en producción, en orden (rondas 2 a 10)

**Reemplaza al Paso 8 de la ronda 8 y al Paso 8b de la ronda 9.** Comprobado el 29-oct
por lectura: producción sigue en `20260929120000_segunda_ronda_dia_local.sql` (no tiene
`unidades.paga`, ni `datos_pago`, ni `reemplazar_inquilino`; `crear_invitacion`
f29847e7…). **Respaldo antes** (docs/respaldo.md). Cada archivo tal cual, en este orden;
después de cada uno, su verificación (la completa está al final de cada archivo). Un md5
que no coincide: parar y avisar. Las funciones que cambian varias veces
(`cerrar_periodo`, `simular_cierre`, `correo_recibo`, `despachar_correos`) tienen en cada
paso el md5 de **ese** paso: la guarda del archivo siguiente lo exige.

| # | Migración | Verificación (resultado esperado) |
|---|---|---|
| 1 | `20260930120000_unidades_paga.sql` (correr su paso 0 antes) | `select count(*) from information_schema.columns where table_name='unidades' and column_name='paga';` → 1 |
| 2 | `20260930130000_puede_operar_search_path.sql` | `select proconfig from pg_proc where proname='puede_operar';` → `{search_path=public}` |
| 3 | `20260930140000_vinculos_org_coherente.sql` (su consulta previa = 0) | `select count(*) from pg_trigger where tgname in ('vinculos_unidad_misma_org','unidades_org_con_vinculos');` → 2 |
| 4 | `20261005120000_crear_invitacion_reemplaza_pendiente.sql` | `select md5(prosrc) from pg_proc where proname='crear_invitacion';` → d5807ae08c2fb3415f04056493b5e5a7 |
| 5 | `20261008120000_reemplazar_inquilino.sql` | `select count(*) from pg_proc where proname='reemplazar_inquilino';` → 1 |
| 6 | `20261008130000_mis_cuotas.sql` | `select md5(prosrc) from pg_proc where proname='mis_cuotas';` → 7cf5f15d328f76cc2ee23b9e2f4dcb0d |
| 7 | `20261008140000_reemplazar_propietario.sql` | `select count(*) from pg_proc where proname in ('reemplazar_propietario','vinculos_propietario_sale_accesos');` → 2 |
| 8 | `20261008150000_indices_saldo_unidad.sql` | `select count(*) from pg_indexes where indexname in ('ajustes_sin_cerrar_por_unidad','pagos_conciliados_sin_cerrar_por_unidad','recibos_por_unidad');` → 3 |
| 9 | `20261018120000_periodo_cerrado_exige_tasa.sql` | `select count(*) from pg_constraint where conname='periodos_cerrado_con_tasa';` → 1 |
| 10 | `20261018130000_unidades_tipo_correo_respaldo.sql` | `select count(*) from information_schema.columns where (table_name,column_name) in (('unidades','tipo'),('personas','correo_respaldo'));` → 2 |
| 11 | `20261018140000_importar_unidades.sql` | `select count(*) from pg_proc where proname='importar_unidades';` → 1 |
| 12 | `20261025120000_importar_unidades_plantilla.sql` | `importar_unidades` → 467fadf95398b1ce1e99ed8bb6b85655; `select to_regclass('public.notas_unidad');` → notas_unidad |
| 13 | `20261026120000_datos_pago.sql` | `correo_recibo` → 83afc196154108cf42d6fa594f36becd |
| 14 | `20261026130000_invitacion_en_recibo.sql` | `correo_recibo`, `crear_invitacion`, `encolar_recibos` → 3ad164ea…, cf461ba9…, cac4ad33… |
| 15 | `20261026140000_cobro_solo_usd.sql` | `correo_recibo` → d84d3494c388f5fa1edb9e4195d1f4ad |
| 16 | `20261026150000_cuotas_extraordinarias.sql` | `cerrar_periodo`, `simular_cierre` → cfb4fbee…, 816f061e… |
| 17 | `20261026160000_redondeo_cuotas.sql` | ídem → f66ee0ad4fe97ac0be046bf13ab4751e, 6f06cc3e42184a36ff82ace505e59dc8 |
| 18 | `20261026170000_mensajes_masivos.sql` | `despachar_correos` → 734b58aa8b3e953b70774e054a62ec22 |
| 19 | `20261026180000_estado_financiero.sql` | `estado_financiero` → c4c4878ecf9f8a9eb6fad425323df9e5 |
| 20 | `20261026190000_pago_agrupado.sql` | `select count(*) from pg_trigger where tgname in ('pagos_grupo_al_insertar','pagos_grupo_mismo_estado');` → 2; `pagos_posible_duplicado` → 13959e3ec8eaf321a99d5b32aa063b07 |
| 21 | `20261027120000_importar_corrige_fichas.sql` | `importar_unidades` → 64fac9ed0e225513035dfd6688715fc4 |
| 22 | `20261027130000_pago_agrupado_completo.sql` | `pagos_grupo_al_insertar` → 584fb1055a82a713857b633a761ab45f; `select count(*) from pg_trigger where tgname='pagos_grupo_inmutable';` → 1 |
| 23 | `20261027140000_recibo_titulares_sin_bs.sql` | `correo_recibo` → fc342ae7a87d2beac3ad8a10060d440c; `asegurar_invitaciones_recibo` → 169010a2f4fdb4cc44e1c4171d09be05; trigger `invitaciones_borra_codigo` → 1 |
| 24 | `20261027150000_redondeo_total.sql` | `cerrar_periodo` → c2fcede6ac32b3fe25b74b48abbd44c4; `simular_cierre` → 69144d1e27642caf18a8a264ffa382f8 |
| 25 | `20261027160000_correos_estado_y_cupo.sql` | `despachar_correos` → ab2d4304b921029146ec19ca9220d00f; `momento_cupo` → 9f7d811a4068dc3ab69ac1df2254aa72; `select count(*) from pg_proc where proname in ('cupo_correo','estado_correos_periodo','reenviar_recibo','unidades_mensaje');` → 4 |
| 26 | `20261028120000_redondeo_regla_gustavo.sql` | `cerrar_periodo` → 36bdef305a5cc58cd1cd3b66038220aa; `simular_cierre` → 19b6299970311a6d0bf17d48f3aa673f; el CHECK de `ajustes_cobro.redondeo` → `ninguno`, `redondear` |
| 27 | `20261028130000_avisos_resend.sql` | `registrar_evento_correo` → feb53cdc2d8cc0ad3c7319d5cd04ce7c; índice `cola_por_proveedor` → 1 |
| 28 | `20261028140000_cupo_por_organizacion.sql` | `cupo_correo` → 969a97d27dc5380fbb51bc4578a65e33; `despachar_correos` → e2b9a8ad1adee36bed93e9ccb80ecdb9 |
| 29 | `20261028150000_solo_operador_y_ajustes_seguridad.sql` | `crear_organizacion` 5e4e1157102d48abc239c29fb2f5923b, `administra_algo` 02553d8dc245667bfd14a16f25608401, `org_campos_del_operador` 0b28110290b22a2a5d3dd9170720f5be, `dar_de_baja_acceso` 80f189f60e790ea3ffd7fa3605f1d9cf, `traer_tasa_bcv` 2a5a1433626ef394de2795f80719fcb2 |
| 30 | `20261028160000_saldo_unidad_control.sql` | `saldo_unidad` → 497d819a42e0533a410dbb62155da7cb; `has_function_privilege('anon','public.saldo_unidad(uuid)','execute')` → false |
| 31 | `20261028170000_permisos_sobrantes.sql` | el conteo del punto 1 del archivo → **0** |
| 32 | `20261028180000_pagos_desde_cierre.sql` | `pagos_desde_cierre` → 7b86d8acf44f957f57a87a45b1558c24 |
| 33 | `20261029120000_permisos_authenticated.sql` | el conteo del punto 1 del archivo → **0**; los privilegios por omisión de `postgres` en `public` sin `authenticated` ni `anon` |
| 34 | `20261029130000_estado_envio_periodo.sql` | `estado_envio_periodo` → 1ffdc2eba5960fa1d868b676ffe69136, `prosecdef` true, EXECUTE solo para authenticated |
| 35 | `20261029140000_cargos_en_recibo.sql` | `cerrar_periodo` → eaa0fce90bcfe90a248a0c0393f8f3b1; `recibos.cargos` con default `'[]'::jsonb`, NOT NULL |
| 36 | `20261029150000_fechas_ve.sql` | `despachar_correos` d20348414484564578a3469ed7940c89, `garita_avisar` afd9c226b53ff1acfe7916d0a95758fd, `reabrir_periodo` 482c12b7434a33c76696a5ff66d69b81; `select fecha_hora_ve('2026-10-28 20:40:00+00');` → `28/10/2026, 4:40 p. m.` |
| 37 | `20261029160000_cargos_unidad.sql` | `cerrar_periodo` → 2db1cb7be8c9a6d8330e29da8a6a7ac3; `simular_cierre` → c116e31f4170921832b2f640a5592d77; `cargos_unidad` con RLS y las políticas `cargos_unidad_ver` y `cargos_unidad_escribir`; grants solo para authenticated |
| 38 | `20261029170000_reenviar_sin_duplicar.sql` | `reenviar_recibo` → 5786e9909401cca6bbacaf9302276efd |

Al final, la comparación de conjunto de la ronda 7: md5 de todas las funciones de
`public` en las dos bases; tiene que dar lo mismo salvo `mis_unidades` y lo que se haya
cambiado a propósito. La corro yo por lectura cuando avises que terminaste.

**Datos, después (los corre Nicolás en el SQL Editor de producción; no son
migraciones).** `guardar_secreto()` exige la sesión del operador, así que desde el SQL
Editor va el INSERT directo:
- La huella del secreto del webhook de producción (ver «Ronda 9» → «Resend y Vercel»):
  `insert into secretos (nombre, valor) values ('webhook_resend_sha256', encode(extensions.digest('<whsec_… del webhook de producción>', 'sha256'), 'hex')) on conflict (nombre) do update set valor = excluded.valor, actualizado = now();`
- El tope del plan gratis: `insert into secretos (nombre, valor) values ('correo_tope_diario', '65') on conflict (nombre) do update set valor = excluded.valor, actualizado = now();`
  y comprobar `select tope_correo();` → 65. **No 90**: el 90 era la propuesta de la
  ronda 8; la ronda 9 lo bajó a 65 (ver «Ronda 9» → «Cupo de correos»).
- Opcional: `correo_operador` con el correo de Vecitap, para que el aviso de «se acabó
  el cupo» llegue también por correo.

### El día del plan pago de Resend

**No se cambió nada.** Esto es lo que hay hoy y lo que se cambia ese día. Los límites
de Resend, de su documentación (29-oct): el plan Pro trae 50.000 correos por mes, sin
tope diario; el límite de 10 pedidos por segundo es el mismo en todos los planes.

| Tope | Dónde está | Hoy | Ese día |
|---|---|---|---|
| Resend, plan gratis | la cuenta de Resend (pruebas y producción juntas) | 100 por día | Plan Pro: **50.000 por mes, sin tope diario**; si se pasa, Resend cobra cada 1.000 más |
| `correo_tope_diario`, producción | `secretos` de vecitap-produccion; lo lee `tope_correo()` (sin el secreto: 100) | **todavía no existe** (las migraciones del cupo no están en producción); después del Paso 8, **65** | **1600** (50.000 ÷ 31: no se pasa del mes aunque se mande todos los días). **Hay que cambiarlo:** si no, con el plan pago sigue saliendo a 65 por día |
| `correo_tope_diario`, pruebas | `secretos` de vecitap-pruebas | **10** | Puede quedar en 10. Ya no le quita cupo diario a producción |
| El «90» que menciona Gustavo | — | **no existe**: fue la propuesta de la ronda 8, reemplazada por 65 en la ronda 9 | — |
| 8 pedidos por vuelta | constante `v_por_vuelta` dentro de `despachar_correos()` | 8 cada 5 minutos (tarea `vecitap_correos`, `*/5 * * * *`) ≈ 96 por hora | **No cambia.** El plan pago no sube los 10 por segundo de Resend. A 96 por hora, los ≈ 85 correos de ING3 salen en menos de una hora. Si con más clientes hace falta más rápido, es una migración (la tarea cada minuto), no un cambio del día |
| Correos de Auth (crear cuenta, «Olvidé mi contraseña») | el SMTP de Supabase Auth, por Resend | no pasan por la cola ni por el tope, pero gastan el cupo de la cuenta | Nada: ya no compiten con los recibos por un tope diario |

**Los comandos, en el SQL Editor de vecitap-produccion, después de contratar el plan:**

```sql
insert into secretos (nombre, valor) values ('correo_tope_diario', '1600')
on conflict (nombre) do update set valor = excluded.valor, actualizado = now();

select tope_correo();   -- → 1600
```

Para volver al plan gratis, el mismo INSERT con `'65'`. Lo que estaba esperando el
cupo sale solo en las vueltas siguientes del despachador (no hay que volver a enviar);
en Cortes del mes, «en cola» baja a 0.

### Para después del piloto (junto con el formulario «Nuevo cliente» del operador)

- **Cobros se reorganiza:** las reglas fijas (condominio, fondo de reserva) pasan a
  Ajustes; en el menú queda «Cuotas extraordinarias y cargos», con las cuotas
  extraordinarias y el cargo a una sola unidad.
- **La pantalla de «escribirle a Vecitap» tiene que vender:** un mensaje con diseño,
  WhatsApp primero y correo después, y un formulario «Quiero Vecitap» (nombre,
  administradora, teléfono, cuántos edificios o unidades) que le avise a Vecitap, con un
  límite de envíos contra el spam.
- **Gastos del mes → «Solo a una unidad» con bolsillo «Administración»:** quitar la
  opción (sale como egreso del edificio sin serlo) y mandarlo a Cobros; y que
  `simular_cierre()` y `cerrar_periodo()` lo pongan en el mismo bolsillo (ver «Cargo a
  una sola unidad»).

### Validación (29-oct)

Contra `next start` (build de producción, puerto 3123) conectado a vecitap-pruebas,
con Playwright (ya estaba en `node_modules` sin guardar; `package.json` y
`package-lock.json` con el mismo sha256 antes y después). Script:
`scripts/validacion-ronda10.mjs`; capturas y PDF en `scripts/capturas-ronda10/`
(ignorada por Git). Cuentas `admin.prueba` (como `administrador`) y `residente.prueba`.
Organización propia «ZZZ Validación Ronda 10» (ZZZ Torre R10: 01A, 01B, 02A y 02B, con
«Redondear» y la cuota extraordinaria «Ascensor» en 2), armada con SQL y **borrada al
terminar** con todo lo suyo (recibos, pagos, cola, cargos); la marca de rebote que agregué
también. **Ningún correo salió:** el cupo de pruebas estaba lleno (10 de 10 en 24 horas, y
84 correos de Gustavo esperando delante); los estados de B2 (dirección inválida, rebote)
se pusieron por SQL en las filas de la cola de la prueba, sin `mandado_en`, para no gastar
cupo. Los 84 de Gustavo siguen esperando, sin tocar.

| Bloque | Resultado | Lo que se vio |
|---|---|---|
| A3 | OK | `residente.prueba` en /admin: «Esta cuenta no administra ningún edificio»; «Escribir por WhatsApp» → `https://wa.me/584122348595?text=Hola%2C%20quiero%20usar%20Vecitap%20para%20mi%20administradora`; «+58 412-234-8595» a la vista, antes que `mailto:info@vecitap.com` |
| C | OK | Cobros → «Cargo a una sola unidad» · «Cargos del recibo de Octubre 2026». Sin motivo → «Falta el motivo: es lo que se lee en el recibo.» Multa por ruido $ 12,34 (01A, «Multa o cobro · no es un egreso»), Reparación de tubería $ 40 con «El edificio pagó esto» (01A, «Lo pagó el edificio · es un egreso», aparece en Gastos del mes como «Cargos a una sola unidad»), Consumo de gas $ 7 (02B). Corregida la multa a $ 15 (al editar, «El edificio pagó esto» queda bloqueado); quitado el gas («…no se cobra en el recibo de Octubre 2026.»). **Previa = recibo** en las 4: 01A 102,50 + Ascensor (cuota 1 de 2) 15 + cargos 55 = 172,50 → **175** (fondo 2,50); las otras 117,50 → 120. Recibo de 01A: `directos` 55 y `cargos` con los dos motivos; las demás `[]`. Cerrado el mes: cambiar o quitar → «Ese mes ya está cerrado: el cargo quedó en el recibo y no se puede cambiar. Para corregirlo, reabra el mes.»; agregar → «Ese mes no está abierto…». Unidad de otro edificio → «Esa unidad no es de este edificio.» **Estado financiero de octubre: egresos $ 40** (solo la reparación, «Cargos a una unidad»); la multa no. **Mora:** previa de noviembre, 01A: 1,75 = 1 % de 175 (con los cargos). RLS: anon «permission denied», residente 0 filas, administradora sí |
| B3 | OK | Después del cierre, 01B pagó justo su recibo y 02A $ 50 de más. Portal (computadora y teléfono 390 × 844, sin desborde): 01A «Si paga hoy», «Total del recibo», «Multa por ruido · Acta 12/10» y «Reparación de tubería · Fact. 556» como líneas propias; 01B «Hoy · Está al día · no tiene que pagar»; 02A «Hoy · A favor $ 50,00 · no tiene que pagar». Impreso y PDF del portal y de Cortes: 01A «Total del recibo» y «Vence»; 01B y 02A, arriba en el recuadro grande «Hoy · Está al día» / «Hoy · A favor $ 50,00 · no tiene que pagar» y al lado «Total del recibo $ 120,00 · ya está pagado al 29/10/2026», sin «Vence». La vista previa de Cortes, igual. **Datos que ya existen:** Administradora Union 01A (a favor $ 186,35) y Torre Ida 01A (debe $ 100) en el portal y el papel; Torre Ida agosto desde Cortes (no es el último mes de esa vista) con «Total del recibo». `saldos_actuales.total` = `saldo_unidad()` en las dos |
| B1 | OK, **con dos arreglos** | Primer envío: «Enviar los recibos de Octubre 2026». Vuelto a enviar con todo enviado o en la cola: «Este mes ya se envió el 29/10/2026, 7:39 p. m. Todavía hay 1 correo de este mes en la cola, esperando el cupo: no hace falta volver a enviarlos. No hay ningún correo nuevo para mandar…» y «Entendido». Con un correo cargado a 02B y el de 01B corregido: «…volver a enviar manda 2 correos más. ¿Seguro?» y salen solo esos dos. **Arreglos:** con 0 nuevos decía «manda 0 correos más. ¿Seguro?» antes de decir que no había nada que mandar; y «p. m..» con punto doble (también en «Marcado como enviado el …») |
| B2 | OK, **con un arreglo (R10-6)** | «Este mes: 0 enviados · 1 en cola · 1 no salió · 1 rebotó · 1 unidad sin correo · Ver cuáles (3)» (el que rebotó no cuenta como enviado). La lista: 01B r10-invalido@resend «Dirección inválida: Resend no la aceptó»; 02A bounced@resend.dev «Rebotó: la dirección no existe o no recibe correos»; 02B «Sin correo: nadie de la unidad tiene correo cargado con «recibe corte»»; «Corregir en la ficha» lleva a la ficha de la unidad. Corregido el de 01B, «Reenviar recibo» → «Recibo de 01B reenviado: 1 correo en la cola.» **Arreglo:** si antes se había tocado «Enviar por correo», «Reenviar recibo» le agregaba un segundo correo a la misma dirección (el propietario lo recibía dos veces) → R10-6: ahora «Ese recibo ya está en la cola, esperando para salir: no hace falta reenviarlo.» y una sola fila |
| Build | OK | `npx tsc --noEmit`, `npm run lint` y `npm run build` en verde, también después de los arreglos |

**Arreglos hechos durante la validación:** (1) R10-6, `reenviar_recibo()` sin duplicar;
(2) el aviso de volver a enviar con 0 correos nuevos; (3) el punto doble después de
«p. m.»; (4) «1 unidades sin correo» → «1 unidad sin correo» en el aviso de «Enviar por
correo» (venía de antes; **este último no se volvió a ver en el navegador**: el mes ya
estaba enviado, el cambio es de texto y pasa tsc, lint y build). Ninguno cambia un monto.

**Visto y no tocado:** `exigir_org_al_dia()` (el aviso de cuenta suspendida) dice
«Escríbanos a hola@vecitap.com»; el contacto acordado es info@vecitap.com. Es un texto
dentro de una función de la base: va en una migración aparte si se decide cambiarlo.
**(Corregido en la ronda 10b, `20261031120000`.)**
Después de corregir un correo, la fila vieja que falló sigue en «Ver cuáles» (con la
dirección vieja) hasta fin de mes: es lo que pasó, pero puede confundir.

### Riesgos para el primer envío

1. **Producción no tiene 38 migraciones** (Paso 8). Respaldo antes, en orden, y leer la
   verificación de cada una.
2. **info@vecitap.com** tiene que existir antes de publicar.
3. **El cupo**: con el tope en 65, ING3 sale en dos días hasta el plan pago; ese día,
   el tope a 1600 (sección de arriba).
4. Los recibos emitidos antes de la ronda 10 siguen con «Cargos de su unidad» en una
   línea (sin el motivo).

### Título del commit

`Ronda 10 del tramo 2: cargo a una sola unidad, envío del mes con detalle, recibo sin deuda y fechas de Venezuela`

Cobros suma el cargo a una sola unidad (multa o consumo, que no es egreso) y Cortes avisa antes de volver a enviar y muestra cuáles correos fallaron; el recibo impreso dice «Hoy · Está al día» y las fechas salen en hora de Venezuela, con 6 migraciones probadas en vecitap-pruebas.

---

## Ronda 9 del tramo 2 (28-oct) — antes de los primeros recibos de GRUPO ING3

Pedido de Nicolás del 28-oct (bloques A a F), con los resultados de Gustavo de la
ronda 8 (14 OK, 4 con observaciones, 1 falla: la 18, «Si paga hoy» con saldo a
favor). Todo en `dev`, **sin commit**. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde. Desvíos frente a `main`: casos **96 a 106** de
`docs/casos-de-uso-mejorados.md`. Pasa a producción aparte, en el **Paso 8b**
(abajo), antes de cerrar el primer mes de ING3.

**Decisiones de Gustavo del 28-oct:** Resend sigue en el plan gratis para GRUPO
ING3, aceptando que el envío de recibos se reparta en dos días si hace falta (el
plan pago se contrata al sumar otro edificio); solo el operador (Vecitap) crea
administradoras.

### Qué se hizo, por bloque

| Bloque | Qué cambió | Caso |
|---|---|---|
| A1 | «Si paga hoy», Reportar un pago, el monto exacto en Bs, los datos para pagar y el recibo impreso del portal usan lo que se debe hoy (con los pagos confirmados después del recibo); sin deuda, «Está al día» o «A favor $ X». El inquilino con «solo el recibo» ve lo que queda de su recibo (R9-7) | 97 |
| A2 | Regla de Gustavo: más de $ 20 → múltiplo de $ 5; $ 20 o menos → dólar entero. Ajustes: «Sin redondeo» / «Redondear» | 104 |
| A3 | `/api/resend` (firma Svix con `RESEND_WEBHOOK_SECRET`) → `registrar_evento_correo()`; Cortes muestra Entregado / Abierto / Rebotó / Demorado | 101 |
| A4 | Cortes: «Hoy salieron N correos de este mes; M esperan el cupo» y cuándo sale el último; aviso a Vecitap una vez por día de Venezuela | 106 |
| A5 | Sin «estacionamiento con alícuota 0»: una fila sin alícuota no se carga y el aviso lo dice | 105 |
| B1 | «Correcciones hechas»: volver a editar y «Deshacer» | 98 |
| B2 | «Al día» en gris; menos de medio centavo es cero | 96 |
| B3 | Orden natural de las unidades en todas las listas; el monto en una línea; «WhatsApp prop.» / «Correo prop.»; «Va a: …» con el respaldo antes de enviar | 100 |
| B4 | El aviso que cambia de texto también sube la página (todas las pantallas) | 99 |
| C1 | Confirmado, sin cambios: `edificios.dia_vencimiento` es NOT NULL, default 15, CHECK 1 a 28, en las dos bases | — |
| C2 | Confirmado, sin cambios: los destinatarios de `correo_recibo` (sin el respaldo) son los de `destinatarios_de()` (171 = 171, 0 diferencias en pruebas); bajas (`hasta`), «recibe corte» y `correos_malos` se respetan igual | — |
| C3 | `cupo_correo()`: la administradora ve solo lo suyo y el cupo libre | 106 |
| D1 | `crear_organizacion()` solo para el operador; la pantalla dice cómo pedirla (contacto a completar por Nicolás) | 102 |
| D2 | `saldo_unidad()` sin EXECUTE para anon/PUBLIC y con control propio | — |
| D3 | REVOKE de TRUNCATE/REFERENCES/TRIGGER/MAINTAIN a anon en todo `public` (y a authenticated en `secretos`), también por omisión | — |
| D4–D7 | `administra_algo()` solo activas; `id`/`creada_en` protegidos; `dar_de_baja_acceso()`; `traer_tasa_bcv()` con WHERE | 103 |
| D8–D10 | Claves viejas fuera de este archivo (rotadas el 28-oct); `validacion-bloque0.mjs` lee `PRUEBA_*_CLAVE`; pedidos ya hechos fuera de la lista; caso 13 corregido | — |
| E | Edificio Ronda 8 borrado de «Administradora Prueba Gustavo» (54 unidades, 2 meses, 54 recibos); Edificio Gustavo intacto (53 unidades, 318 recibos) | — |

**Decidido por mi cuenta:** 'entero'/'cinco' → 'redondear' (no había ninguna); la
base no confía en la ruta del webhook (exige el secreto contra su huella); el
cupo libre de la administradora descuenta lo que otros ya tienen esperando
delante; `dar_de_baja_acceso` solo para accesos de residente (no cambia la
política `mem_admin`); `pagos_desde_cierre()` (R9-7) devuelve solo dos sumas.

### GUS-02A-0327 (marzo 2027, Edificio Gustavo)

Emitido el **26-oct a las 23:29, hora de Venezuela** (`recibos.emitido_en`
2026-10-27 03:29 UTC), en las pruebas de la ronda 7: condominio 0,8926 + fondo
4,1074 = cuota 5,00 (se redondeaba solo lo del mes), y con la deuda anterior de
117,99 el total da 122,99. De los recibos con fondo de reserva de esa noche, 50 de
53 tienen el total no entero; de los cerrados el 27-oct a mediodía (ya con la regla
de la ronda 8), **ninguno**. Con la ronda 8, un mes cerrado da siempre un total
múltiplo del paso, o 0; lo único que puede quedar fuera son diferencias de menos de
medio centavo (que no hacen línea y se ven redondas).

### Migraciones nuevas — aplicadas en vecitap-pruebas el 28-oct

Con `execute_sql`. **El md5(prosrc) de pruebas es el del archivo en todas.**

| # | Migración | md5(prosrc) que deja |
|---|---|---|
| R9-1 | `20261028120000_redondeo_regla_gustavo.sql` | `cerrar_periodo` 36bdef305a5cc58cd1cd3b66038220aa, `simular_cierre` 19b6299970311a6d0bf17d48f3aa673f |
| R9-2 | `20261028130000_avisos_resend.sql` | `registrar_evento_correo` feb53cdc2d8cc0ad3c7319d5cd04ce7c |
| R9-3 | `20261028140000_cupo_por_organizacion.sql` | `cupo_correo` 969a97d27dc5380fbb51bc4578a65e33, `despachar_correos` e2b9a8ad1adee36bed93e9ccb80ecdb9 |
| R9-4 | `20261028150000_solo_operador_y_ajustes_seguridad.sql` | `crear_organizacion` 5e4e1157102d48abc239c29fb2f5923b, `administra_algo` 02553d8dc245667bfd14a16f25608401, `org_campos_del_operador` 0b28110290b22a2a5d3dd9170720f5be, `dar_de_baja_acceso` 80f189f60e790ea3ffd7fa3605f1d9cf, `traer_tasa_bcv` 2a5a1433626ef394de2795f80719fcb2 |
| R9-5 | `20261028160000_saldo_unidad_control.sql` | `saldo_unidad` 497d819a42e0533a410dbb62155da7cb |
| R9-6 | `20261028170000_permisos_sobrantes.sql` | (sin funciones) anon sin «Dxtm» en `public`: 0 objetos. **El rollback se probó de verdad** (volvieron los 20 y los privilegios por omisión) y se volvió a aplicar |
| R9-7 | `20261028180000_pagos_desde_cierre.sql` | `pagos_desde_cierre` 7b86d8acf44f957f57a87a45b1558c24 |

Cada una con su rollback en `supabase/rollbacks/` (guarda md5; R9-6 devuelve
exactamente lo que había, leído de su respaldo en `tareas_log`). Dependencias:
R9-1 después de R8-4; R9-2 y R9-3 después de R8-5; las demás, solas.
`types/supabase.ts`: agregadas a mano, en el formato y el orden del generador,
las tres funciones nuevas (`dar_de_baja_acceso`, `pagos_desde_cierre`,
`registrar_evento_correo`); las demás no cambian de firma. **Regenerarlo con la
herramienta antes del commit para confirmarlo.**

Para la revisión cruzada: `C:\Users\Nicolas\Downloads\revision-cruzada-ronda9\`
(las siete migraciones y sus rollbacks, tal cual).

**Pendiente, no pedido en esta ronda:** `authenticated` tiene TRUNCATE (y
REFERENCES/TRIGGER/MAINTAIN) en 36 de 42 tablas de pruebas, también por omisión
para las nuevas. No pasa por la API, pero TRUNCATE no respeta RLS: candidato a la
misma migración para `authenticated`. Los privilegios por omisión de
`supabase_admin` no se pueden cambiar como postgres. En producción, las
secuencias nuevas le dan `w` a anon y authenticated (en pruebas no).

### Paso 8b: la ronda 9 en producción, antes de cerrar el primer mes de ING3

Después del Paso 8 (las 25 de la ronda 8) y con **respaldo antes**
(docs/respaldo.md). Cada archivo tal cual; después, su verificación (la del
final de cada archivo).

| # | Migración | Verificación (resultado esperado) |
|---|---|---|
| 26 | `20261028120000_redondeo_regla_gustavo.sql` | `cerrar_periodo` → 36bdef305a5cc58cd1cd3b66038220aa; `simular_cierre` → 19b6299970311a6d0bf17d48f3aa673f; el CHECK de `ajustes_cobro.redondeo` → `ninguno`, `redondear` |
| 27 | `20261028130000_avisos_resend.sql` | `registrar_evento_correo` → feb53cdc2d8cc0ad3c7319d5cd04ce7c; índice `cola_por_proveedor` → 1 |
| 28 | `20261028140000_cupo_por_organizacion.sql` | `cupo_correo` → 969a97d27dc5380fbb51bc4578a65e33; `despachar_correos` → e2b9a8ad1adee36bed93e9ccb80ecdb9 |
| 29 | `20261028150000_solo_operador_y_ajustes_seguridad.sql` | los cinco md5 de R9-4 (arriba) |
| 30 | `20261028160000_saldo_unidad_control.sql` | `saldo_unidad` → 497d819a42e0533a410dbb62155da7cb; `has_function_privilege('anon','public.saldo_unidad(uuid)','execute')` → false |
| 31 | `20261028170000_permisos_sobrantes.sql` | el conteo del punto 1 del archivo → **0** (antes 38) |
| 32 | `20261028180000_pagos_desde_cierre.sql` | `pagos_desde_cierre` → 7b86d8acf44f957f57a87a45b1558c24 |

**Datos, después (los corre Nicolás; no son migraciones):**
- La huella del secreto del webhook de producción (ver «Resend y Vercel», abajo):
  `insert into secretos (nombre, valor) values ('webhook_resend_sha256', encode(extensions.digest('<whsec_… del webhook de producción>', 'sha256'), 'hex')) on conflict (nombre) do update set valor = excluded.valor, actualizado = now();`
- `correo_tope_diario` (abajo): **65**.
- ~~Antes del deploy: completar `CONTACTO_VECITAP`~~ hecho en la ronda 10 (A3).

### Resend y Vercel: los pasos a mano

**Vercel (Nicolás o Gustavo):**
1. Project → Settings → Deployment Protection → **Protection Bypass for
   Automation** → *Add* → copiar el secreto de bypass. Es lo que deja pasar a
   Resend por la Vercel Authentication del Preview de `dev` sin abrirlo a nadie
   más: se pone en la URL del webhook de pruebas como
   `?x-vercel-protection-bypass=<secreto>`.
2. La dirección fija de la rama `dev` (Deployments → el último de `dev` →
   Domains): `vecitap-app-git-dev-<equipo>.vercel.app`. No la del deploy, que
   cambia cada vez.

**Resend (Gustavo tiene acceso):**
1. **Webhooks → Add Webhook**, uno para producción:
   - Endpoint URL: `https://vecitap.com/api/resend`
   - Events: `email.delivered`, `email.delivery_delayed`, `email.bounced`,
     `email.complained`, `email.opened` (nada más; `email.sent` y `email.clicked`
     no hacen falta).
   - Crear → abrir el webhook → copiar el **Signing secret** (`whsec_…`).
2. Otro igual para pruebas, con Endpoint URL
   `https://vecitap-app-git-dev-<equipo>.vercel.app/api/resend?x-vercel-protection-bypass=<secreto de bypass>`.
   Copiar su Signing secret (es otro).
3. ~~Domains → `envios.vecitap.com` → Configuration → Open Tracking: activar.
   Click Tracking: dejar apagado.~~ **Corregido el 02-nov:** en producción
   quedó al revés, con **Click Tracking encendido y Open Tracking apagado**.
   Cambiarlo exige un subdominio de seguimiento, y esa decisión queda para
   después del piloto. Lo de que Click Tracking «reescribe el enlace del
   código de invitación» era una precaución que nunca se probó: la redirección
   conserva la URL completa, y además el código va escrito en el correo. Con
   Open Tracking apagado, «Abierto» en Cortes llega solo por clic: el webhook
   de producción incluye `email.clicked` (ver `docs/paso-produccion.md`, 6.3).

**Vercel, variables (Settings → Environment Variables):**
- `RESEND_WEBHOOK_SECRET` — **Production**: el `whsec_…` del webhook de
  producción. **Preview** (rama `dev`): el del webhook de pruebas. Sin el prefijo
  `NEXT_PUBLIC_`. Después, **Redeploy** de cada entorno (las variables nuevas no
  llegan a un deploy ya hecho).

**Cada base, la huella de su secreto** (el INSERT de arriba): en producción lo
corre Nicolás; en pruebas, igual (el secreto no se pasa por el chat). Comprobar:
Resend → el webhook → *Send test event* o el próximo correo: la ruta contesta
200 y, para un correo de otra base, `{"resultado":"no es de esta base"}`.

### Cupo de correos: el tope de producción

Resend gratis: 100 correos por día, **de la cuenta** (pruebas y producción
juntas), y los de Auth (confirmación de cuenta, «Olvidé mi contraseña») salen por
el mismo SMTP sin pasar por `cola_correo` ni por el tope.

- Pruebas: tope 10 (ronda 8).
- El aviso de cupo a Vecitap: 1 (fuera de la cola).
- Auth el día de los recibos con código: ING3 tiene ≈ 55 propietarios e
  inquilinos con correo; si el primer día crea su cuenta uno de cada cuatro, son
  ≈ 14 confirmaciones, más algunos «Olvidé mi contraseña» y reenvíos de
  confirmación: **≈ 20**.
- Margen para lo que no se cuenta (un reenvío de confirmación, un error): 4.

100 − 10 − 1 − 20 − 4 = **65**. Con 65, los ≈ 85 correos del mes de ING3 salen 65
el primer día y ≈ 20 al día siguiente (la pantalla lo dice). Si ese día no se
prueba nada en pruebas, se puede bajar el de pruebas a 0 y subir producción a
75.

### Cómo crea hoy el operador una administradora

**Desde la consola, no puede**: no hay pantalla. La función que lo hace bien es
`crear_cliente()` (crea la organización con su tipo y tope de edificios, la
suscripción en prueba y una invitación de `propietario_cuenta` para la dueña,
sin hacer miembro al operador), y exige la sesión del operador: hoy solo se
puede llamar con esa sesión desde un script, no desde el SQL Editor (ahí
`auth.uid()` es null). La dueña acepta el código en `/mi/agregar` (sirve:
`aceptar_invitacion()` acepta el rol `propietario_cuenta`), pero después la
pantalla la manda a `/mi` y tiene que ir a mano a `/admin`.

**Falta, para hacerlo de punta a punta:** (1) en la consola, «Nuevo cliente»
(nombre, RIF, tipo, tope de edificios, correo de la dueña, contacto) que llame a
`crear_cliente()` y muestre el código con «Copiar el mensaje»; (2) que aceptar una
invitación de administración lleve a `/admin/<org>`. **Medio día**, con la prueba.
No se construyó (pedido: consultar antes).

### Validación (28-oct)

Contra `next start` (build de producción, puerto 3123) conectado a
vecitap-pruebas, con Playwright instalado con `--no-save` (`package.json` y
`package-lock.json` con el mismo sha256 antes y después). Scripts:
`scripts/validacion-ronda9.mjs` y `scripts/validacion-ronda9-sesion.mjs`;
capturas en `scripts/capturas-ronda9/` (ignorada por Git). Cuentas
`admin.prueba` (como `administrador`, no dueña), `residente.prueba` (propietario
de 01A y 02A, inquilino con «solo el recibo» de 01D) y `operador.prueba`.
Organización propia «ZZZ Validación Ronda 9» (ZZZ Torre A con 7 unidades en
desorden; ZZZ Torre B con 4 y una cuota extraordinaria en 2), armada con SQL
(con D1, una cuenta común ya no puede crearla), **borrada al terminar**. Ningún
correo salió: el de A3 es una fila de la cola con un id de Resend inventado; los
2 de «Reenviar recibo» quedaron esperando el cupo de pruebas y se borraron con la
organización.

| Bloque | Resultado | Lo que se vio |
|---|---|---|
| A1 | OK, **con un arreglo** | 01A (recibo $ 19, pagó $ 19): «Hoy · Está al día · no tiene que pagar» y «Después de este recibo, su administración confirmó pagos por $ 19,00. Hoy está al día: no tiene que pagar.» 02A (recibo $ 125, pagó $ 175): «Hoy · A favor $ 50,00», el total sigue en $ 125,00; Reportar un pago: «Hoy no tiene que pagar: tiene $ 50,00 a favor», sin monto exacto; el papel: «…no debe nada; tiene $ 50,00 a favor.» y sin «Datos para pagar». 01D (inquilino con «solo el recibo», recibo $ 25, el propietario pagó $ 10): «Si paga hoy Bs 13.321,78 · debe hoy $ 15,00» y monto exacto por $ 15,00, sin ver el saldo. **El arreglo:** al principio 01D seguía pidiendo $ 25 (RLS no le deja al inquilino leer los pagos de otro) → R9-7. Con los datos de Gustavo (por SQL, como su propietario): 02A saldo −50,0016, confirmados después $ 172,99 → «A favor $ 50,00»; 02C 0,0021 → «Al día» |
| A2 | OK | Cerrando de verdad octubre en las dos torres, previa = recibo en las 11 unidades: 18,40 → 19 (fondo 0,60), 20,00 → 20 (sin línea), 20,01 → 25 (4,99), 122,99 → 125 (2,01), con saldo anterior, sin él (cargos de la unidad) y con «Ascensor (cuota 1 de 2)» en el mismo mes. Ajustes: «Sin redondeo» / «Redondear» |
| A3 | OK | Firma falsa → 401. Correo de otra base → 200 «no es de esta base». «email.sent» → «ignorado». delivered → «Entregado»; opened → «Abierto»; un delivered tardío → «sin cambio» (sigue «Abierto»); bounced → «Rebotó» y la dirección en `correos_malos` («Resend: bounced»). Con un secreto descartable y una fila de la cola con un id de Resend inventado: ningún correo salió |
| A4 | OK | Con los reenvíos esperando el cupo de pruebas: «Hoy salió 1 correo de este mes; 2 esperan el cupo … el último, mañana a las 12:00 a. m. No hace falta volver a enviar.» (los textos del plural y el punto se corrigieron en la validación) |
| A5 | OK | «no se cargan: no tiene alícuota» y «Sin alícuota, esta fila no se carga. Si la tiene, escríbala arriba…»; no está «estacionamiento con alícuota 0» |
| B1 | OK | Corregida la alícuota, aparece «Correcciones hechas» con «En el archivo: (vacío)»; se cambia otra vez (queda «2»); «Deshacer» vuelve al archivo y vuelve el aviso |
| B2 | OK, **con un arreglo** | Tarjeta y resumen «Al día» en el gris de `--tenue` (rgb 100,116,139). El total del resumen seguía en el color de texto: arreglado |
| B3 | OK | Cortes y Propietarios: 01A, 01B, 01D, 02A, 04A, 05C, 10A (cargadas en desorden). Total `white-space: nowrap`. «WhatsApp prop.» y «Correo prop.». «No se ha enviado. Va a: delivered+r9-01b@… delivered+r9-01b-respaldo@… (respaldo)» |
| B4 | OK | «Recibo de 01B reenviado: 2 correos en la cola.»; después de bajar la página, el segundo toque deja «Ese recibo ya se reenvió hace un momento.» a la vista (y=124 de 900) |
| C3 | OK | Administradora: usados 0, en cola 2 (los suyos), libre 0; operador: usados 10, en cola 16 |
| D1 | OK | Cuenta común → «Solo Vecitap crea administradoras…»; el operador crea una; /admin sin administradora: «Esta cuenta no administra ningún edificio. Para usar Vecitap como administradora, hay que escribirle a Vecitap.» sin formulario |
| D2 | OK | anon → «permission denied for function saldo_unidad»; propietario y administración sí; inquilino con «solo el recibo» y administradora de otra org → «Sin acceso a esa unidad»; operador sí; `saldos_actuales` 11 unidades; `mis_unidades()` igual (01D sin saldo) |
| D3 | OK | Ver R9-6 (0 objetos; rollback probado; una tabla nueva ya no trae TRUNCATE para anon) |
| D4 | OK | Membresías activas → true; con solo una membresía de administrador inactiva → false (antes, true). En una transacción deshecha |
| D5 | OK | La dueña: `creada_en` → «Ese dato de la administradora no se puede cambiar.»; `plan` → «El tipo de cuenta, el tope de edificios y el plan los fija Vecitap…»; nombre → 1 fila. Deshecho |
| D6 | OK | Una `administrador` en Accesos → «Quién tiene acceso» → «Dar de baja» en 01D: «Esa persona ya no entra a la unidad.» y `activo` false. A un administrador → «Desde aquí solo se da de baja…»; de otra org → «Sin permiso» |
| D7 | OK | Con una fila pendiente sin respuesta, «Traer ahora» del operador: «la API no respondió a tiempo» (sin «DELETE requires a WHERE clause») y la fila se borró; una administradora → «Solo el operador…» |
| R7 / R8 | OK | El correo del recibo trae los datos para pagar (la cuenta) sin Bs. «Cobrar solo en dólares»: portal sin Bs y «Debe hoy $ 15,00»; papel y correo sin bolívares. Extracto con un pago → «Conciliar 1 pago» → conciliado; el mismo archivo otra vez se vuelve a leer (también en «Cargar saldos»). Pago agrupado $ 5 + $ 7 contra un movimiento de $ 12 → los dos conciliados |
| Teléfono | OK | Portal a 390 × 844 (Mi recibo, Reportar un pago): nada se sale |
| Sesión J9 | OK | Pasada la hora, admin navega de Inicio a Propietarios sin pasar por /entrar |
| Sesión J10 | OK | Pasada la segunda hora, F5 en Inicio: carga sin pedir clave |
| Sesión J16 | OK | Pasada la hora, residente pide /operador: 307 **con set-cookie** (la cookie de sesión cambió), aterriza en /sin-acceso; vuelve a /mi sin pedir clave |
| Sesión J17 | OK | Admin pide una organización ajena: 307 a /sin-acceso, sesión viva. Sin set-cookie esa vez: el token ya se había renovado en J9 un momento antes (el mecanismo del refresco en un rebote lo prueban J16 y J18) |
| Sesión J18 | OK | Segundo vencimiento, el 16 otra vez en la misma pestaña: 307 con set-cookie, la sesión no se cierra |
| Sesión G19 | OK | Salir: la cookie `sb-…-auth-token` desaparece |
| Sesión G11 | OK | Después de Salir, Atrás → /entrar; F5 → /entrar; no muestra datos |
| Sesión K1 | OK en Admin, /mi y /operador | Salir → POST **303**, aterriza en /, sin 405. **La garita no se probó:** no hay clave de `vigilante.prueba` en `.env.local` |

**Arreglos hechos durante la validación:** (1) R9-7, `pagos_desde_cierre()`, para el
inquilino con «solo el recibo»; (2) el total del resumen del portal en gris; (3) el
texto del aviso de A4 (plural y punto doble). **Pruebas de sesión:** reales, sin tocar la
configuración de Auth ni las cookies (`scripts/validacion-ronda9-sesion.mjs`, 28-oct de 15:43 a
17:50, y `scripts/validacion-ronda9-salir.mjs`). Una primera corrida la cortó Claude Code por falta
de memoria en la máquina, antes del primer vencimiento; se volvió a correr entera.

### Riesgos para los primeros recibos

1. **Producción no tiene 32 migraciones** (25 del Paso 8 y 7 del 8b). Respaldo
   antes, en orden, y leer la verificación de cada una.
2. **Sin `RESEND_WEBHOOK_SECRET` y la huella en la base, no hay «Entregado» ni
   «Rebotó»**: la ruta contesta 500 y Resend reintenta. Configurarlo antes del
   primer envío.
3. **El cupo**: con el tope en 65, ING3 sale en dos días. Un mensaje masivo el
   mismo día lo estira más.
4. **El redondeo cambia de regla**: una organización que hoy no redondea sigue
   igual; si alguien elige «Redondear», el recibo de $ 20,01 pasa a $ 25.

### Título del commit

`Ronda 9 del tramo 2: lo que se debe hoy en el portal, redondeo de Gustavo, avisos de Resend y seguridad del 28-oct`

«Si paga hoy» y el portal cuentan los pagos confirmados después del recibo; redondeo de Gustavo, avisos de Resend, cupo por organización y los permisos de la verificación del 28-oct, con 7 migraciones probadas en vecitap-pruebas.

---

## Ronda 8 del tramo 2 (27-oct) — arreglos de las rondas 6 y 7 antes del piloto de GRUPO ING3

Pedido de Nicolás del 27-oct (bloques A a I), con los resultados de Gustavo de la
ronda 7. Todo en `dev`, **sin commit**. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde al terminar. Desvíos frente a `main`: casos **88 a 95**
de `docs/casos-de-uso-mejorados.md`.

### Qué se hizo, por bloque

| Bloque | Qué cambió | Caso |
|---|---|---|
| A1 | Lo corregido en la previa **reemplaza** el dato de la ficha existente (`importar_unidades`, `cambiar`); la fila lo dice («Cambia el teléfono de la ficha de …») y ninguna celda dice «corregido» si no se guarda | 88 |
| A2 | Las filas con «¿misma persona?» salen siempre en Avisos, también si la unidad se omite; «Corregir los datos de esta fila» en cada pregunta | 90 |
| A3 | La tabla muestra lo que queda al elegir «Sí»/«No»/ficha; `mismoNombre` ya no acepta prefijos (la causa de «se usa la de Sr. Bumagi…»); un «Sí» entre dos nombres pregunta la ficha; notas en una línea con «ver más»; unidades sin repetir | 89 |
| A4 | Mensajes por unidad (ver, agregar, quitar); cuándo sale lo que espera el cupo; 8 pedidos a Resend por vuelta | 91 |
| A5 | Aviso y confirmación al cerrar con gastos y alguna cuota de condominio en $ 0,00 | 95 |
| A6 | «Sí, descartar» en blanco; alícuotas «111,99 %» con coma; verde #166534 | 95 |
| B1 | Pago agrupado: un grupo nace completo en una sola inserción; `grupo_id` no cambia después | 87 (revisión) |
| B2 | Código solo al propietario principal y al inquilino; el recibo va también al correo de respaldo, sin código; el código se borra al usar o anular | 93 |
| C1 | Sin Bs en el correo, el recibo impreso y el PDF; la frase y el enlace al portal | 93 |
| C2 | Cortes: estado del correo por unidad, «Reenviar recibo», cupo del día y aviso al operador | 92 |
| C3 | `correo_tope_diario` = 10 en vecitap-pruebas (hecho, es un dato) | — |
| C4 | Redondeo sobre el total a pagar, igual en `simular_cierre` y `cerrar_periodo` | 94 |
| D | Garita: ING3 no la tiene activa → solo diseño y estimación (abajo) | — |
| E | `docs/anexo-paso9-vaciar-organizacion.sql`, preparado, sin ejecutar | — |
| F | La página sube sola al aviso; volver a leer el mismo archivo; «Abrir un mes» propone el siguiente; «Conciliar 1 pago» | 95 |

### Migraciones nuevas — aplicadas en vecitap-pruebas el 27-oct

Con `execute_sql`; las funciones grandes (`importar_unidades`, `correo_recibo`,
`cerrar_periodo`) con los mismos reemplazos hechos dentro de la base. **En las 20
funciones, el md5(prosrc) de pruebas es el del archivo** (comprobado al final).
Cada guarda aborta si la anterior no está.

| # | Migración | Rollback | md5(prosrc) que deja |
|---|---|---|---|
| R8-1 | `20261027120000_importar_corrige_fichas.sql` | `…_rollback.sql` | `importar_unidades` 64fac9ed0e225513035dfd6688715fc4 |
| R8-2 | `20261027130000_pago_agrupado_completo.sql` | `…_rollback.sql` | `pagos_grupo_al_insertar` 584fb1055a82a713857b633a761ab45f, `pagos_grupo_inmutable` 0289686c43ed2b14d685aff044b30f96 |
| R8-3 | `20261027140000_recibo_titulares_sin_bs.sql` | `…_rollback.sql` | `correo_recibo` fc342ae7a87d2beac3ad8a10060d440c, `asegurar_invitaciones_recibo` 169010a2f4fdb4cc44e1c4171d09be05, `invitacion_borra_codigo` 6caaeed248130690057e797aec4612f1 |
| R8-4 | `20261027150000_redondeo_total.sql` | `…_rollback.sql` | `cerrar_periodo` c2fcede6ac32b3fe25b74b48abbd44c4, `simular_cierre` 69144d1e27642caf18a8a264ffa382f8 |
| R8-5 | `20261027160000_correos_estado_y_cupo.sql` | `…_rollback.sql` | `despachar_correos` ab2d4304b921029146ec19ca9220d00f, `historial_mensajes` b9796ea2…, `vista_previa_mensaje` 0835cbe1…, `enviar_mensaje` 7185c202…, `destinatarios_mensaje` 5e464548…, `unidades_mensaje` 6ca9a9aa…, `estado_correos_periodo` 79c6ad74…, `reenviar_recibo` 9b2cd130…, `cupo_correo` 39d8311e…, `momento_cupo` 9f7d811a4068dc3ab69ac1df2254aa72, `puesto_en_cola` 1722c487…, `tope_correo` 69742c30… |

Dependencias: R8-1 va después de M4 (`20261025120000_…`); R8-2 después de R7-8;
R8-3 después de R7-3 (y de R7-2); R8-4 después de R7-5; R8-5 después de R7-6 **y
de R8-3** (su guarda exige el `correo_recibo` de R8-3). `simular_cierre`,
`historial_mensajes`, `vista_previa_mensaje`, `enviar_mensaje` y
`destinatarios_mensaje` cambian lo que reciben o devuelven: van con drop +
create. `types/supabase.ts` **regenerado** desde vecitap-pruebas con la
herramienta de Supabase (solo cambian esas funciones y las columnas nuevas).

Para la revisión cruzada: `C:\Users\Nicolas\Downloads\revision-cruzada-ronda8.sql`
(las cinco migraciones y sus rollbacks, tal cual) y
`…\revision-cruzada-ronda8-diferencias.diff` (antes → después de cada función
reescrita).

### Resend: lo que se encontró, y qué hace falta para «entregado» y «abierto»

- **La clave de Resend de pruebas es «Sending access»**: al consultar un correo
  (`GET /emails/{id}`) Resend contesta 401 «This API key is restricted to only
  send emails». Por eso la consulta del estado quedó **apagada por omisión** en el
  despachador (secreto `correo_consultar_estado` = 'si' para encenderla, con una
  clave «Full access»). Sin ella, la pantalla dice: saliendo, espera el cupo (y
  cuándo sale), enviado (Resend lo aceptó), no salió, rebotó (dirección inválida).
- **Para tener «entregado», «rebotado» y «abierto» de verdad hay dos caminos:**
  1. **Webhooks de Resend (recomendado):** Resend avisa cada evento
     (`email.delivered`, `email.bounced`, `email.opened`, `email.complained`…) a una
     dirección nuestra. Hace falta: una ruta en la app (p. ej. `/api/resend`) que
     verifique la firma (Svix, con el secreto del webhook en Vercel) y guarde el
     evento en `cola_correo.evento` con una función de la base; y darlo de alta en el
     panel de Resend. Una ronda chica; no gasta pedidos ni cupo.
  2. **Clave «Full access»** en `secretos.resend_api_key` y el secreto de arriba: ya
     está construido, pero esa clave puede borrar dominios y claves de la cuenta: no
     la recomiendo en la base.
  - «Abierto» necesita además encender el seguimiento de aperturas del dominio en
    Resend, y no es del todo confiable (hay correos que cargan las imágenes solos y
    otros que las bloquean).
- **Límite por segundo:** Resend acepta 10 pedidos por segundo; el despachador ahora
  hace como mucho 8 por vuelta (cada 5 minutos ≈ 96 por hora).
- **Cupo:** 100 por día en el plan gratuito, de la cuenta. Con el tope en 90 en
  producción y 10 en pruebas (si las dos claves son de la misma cuenta, que es lo
  más probable) suman 100.

**Cuántas unidades caben en un día (para Gustavo):** cada unidad lleva un correo
por propietario e inquilino con correo, más uno por cada correo de respaldo.
GRUPO ING3 hoy tiene 55 correos principales en 53 unidades (2 inquilinos), y la
planilla trae «Correo 2» en 30 de 54 filas: **≈ 85 correos por mes, 1,6 por
unidad**. Con el tope de 90: **caben unas 55 unidades por día** con sus copias.
ING3 sale de una vez **si ese día no salen otros correos** (otro cliente, mensajes,
reenvíos). Para un segundo cliente del mismo tamaño el mismo día, hace falta el
plan pago de Resend (50.000 por mes, sin tope diario) y subir
`correo_tope_diario`.

### Paso 8: las 25 migraciones en producción, en orden

Respaldo antes (docs/respaldo.md). Cada una, el archivo tal cual; después, su
consulta. Las 20 primeras, como en la ronda 7 (ver «Ronda 7» → «Paso 8»):

1–12. Las de rondas anteriores (`20260930120000_unidades_paga.sql` …
`20261025120000_importar_unidades_plantilla.sql`), en el orden de la ronda 7.
13–20. R7-1 a R7-8 (`20261026120000_datos_pago.sql` …
`20261026190000_pago_agrupado.sql`).

Y después:

| # | Migración | Verificación (resultado esperado) |
|---|---|---|
| 21 | `20261027120000_importar_corrige_fichas.sql` | `select md5(prosrc) from pg_proc where proname='importar_unidades';` → 64fac9ed0e225513035dfd6688715fc4 |
| 22 | `20261027130000_pago_agrupado_completo.sql` | md5 de `pagos_grupo_al_insertar` → 584fb1055a82a713857b633a761ab45f; `select count(*) from pg_trigger where tgname='pagos_grupo_inmutable';` → 1 |
| 23 | `20261027140000_recibo_titulares_sin_bs.sql` | `correo_recibo` → fc342ae7a87d2beac3ad8a10060d440c; `asegurar_invitaciones_recibo` → 169010a2f4fdb4cc44e1c4171d09be05; `select count(*) from pg_trigger where tgname='invitaciones_borra_codigo';` → 1 |
| 24 | `20261027150000_redondeo_total.sql` | `cerrar_periodo` → c2fcede6ac32b3fe25b74b48abbd44c4; `simular_cierre` → 69144d1e27642caf18a8a264ffa382f8 |
| 25 | `20261027160000_correos_estado_y_cupo.sql` | `despachar_correos` → ab2d4304b921029146ec19ca9220d00f; `momento_cupo` → 9f7d811a4068dc3ab69ac1df2254aa72; `select count(*) from pg_proc where proname in ('cupo_correo','estado_correos_periodo','reenviar_recibo','unidades_mensaje');` → 4 |

**Datos, después de las migraciones (los corre Nicolás; no son migraciones):**
- `select guardar_secreto('correo_tope_diario', '90');` en producción (deja margen
  para el aviso al operador y para lo que mande pruebas).
- Opcional: `select guardar_secreto('correo_operador', '<correo de Vecitap>');` para
  que el aviso de «se acabó el cupo» llegue también por correo.
- Comprobar: `select tope_correo();` → 90.

Al final, la comparación de conjunto de la ronda 7 (md5 de todas las funciones de
`public` en las dos bases): tiene que dar lo mismo, salvo `mis_unidades` y lo que
se cambió a propósito.

### Paso 9: vaciar GRUPO ING3 y recargarlo con la plantilla

Decisión de Gustavo. Después del respaldo y del Paso 8:
1. `docs/anexo-paso9-vaciar-organizacion.sql` en el SQL Editor de producción. Una
   sola transacción. Antes de borrar verifica que el nombre dé una sola
   organización, que **nadie tenga acceso de residente**, que **no haya pagos** y
   que no haya meses cerrados; si algo falla, aborta y no borra nada. Borra
   unidades, personas, vínculos, notas, meses abiertos y gastos, recibos y cortes
   (no hay), ajustes de saldo, cola de correos, mensajes, invitaciones de residente
   sin usar y lo de la garita (no hay). Conserva la organización, la
   administradora, el edificio con sus ajustes, los cobros, categorías, datos para
   pagar, ajustes de correo y de cobro, módulos y la auditoría. Antes de borrar,
   comprueba lo que queda y aborta si no cuadra.
   - Probado en vecitap-pruebas el 27-oct contra «ZZZ Validación Ronda 8»: con
     accesos de residente aborta («ABORTADO: 2 propietarios o inquilinos tienen
     acceso a la app…»); sin ellos, el borrado completo corre en orden (9 correos,
     1 mensaje, 3 recibos, 3 cortes, 1 mes, 110 vínculos, 4 invitaciones, 109
     unidades, 35 personas) y deja organización, 3 edificios, la administradora y
     los cobros. Todo deshecho.
   - Al 27-oct ING3 tiene 1 edificio, 53 unidades, 55 personas, 55 vínculos, 0
     pagos, 0 meses, 0 invitaciones y 1 membresía (la administradora).
2. La consulta de verificación del final del anexo: organizaciones 1, edificios 1,
   membresías 1, cobros 1, todo lo demás 0.
3. En la app: Propietarios → Cargar datos → la plantilla. Todas las filas salen
   «nuevas».

### Garita (bloque D): ING3 no la tiene, así que no se construyó

Leído en producción el 27-oct: `modulos_org` no tiene ninguna fila de GRUPO ING3 y
el módulo «garita» viene apagado por omisión (`por_defecto` false). **No tiene la
garita.** Diseño para cuando se active:

- **Visitas invitadas:** las ve solo quien las invitó. Hoy «Mis visitas» lista las
  invitaciones de la unidad; pasa a filtrar por `invitaciones_visita.creada_por =
  auth.uid()` (la columna ya existe), en la función que las lista, no solo en
  pantalla. Las visitas que entraron con esa invitación (`visitas.invitacion_id`),
  igual.
- **Visitas sin invitación** («visita a 02A»): las ve, y recibe el aviso por
  correo, **quien vive en la unidad**: el inquilino si hay; si no, el propietario.
  Una función nueva `ocupante_de(unidad)` (inquilino vigente, si no el
  propietario) que usen la lista del residente y el correo de tipo 'visita'.
- **Administradora y garita:** siguen viendo todo en la bitácora (sin cambio).
- **Admin → Bitácora:** **no existe esa pantalla hoy** en Admin (la bitácora solo
  está en `/garita/[edificio]/bitacora`). Va una página nueva de solo lectura,
  `/admin/[org]/[edificio]/bitacora`, solo para `propietario_cuenta` y
  `administrador` (**la junta no**: se gatea con `tiene_rol` en el proxy y en la
  función, que es nueva y de solo lectura, separada de `puede_garita` —ver la
  advertencia de `AGENTS.md`—).
- **Estimación:** una ronda de 1 a 1,5 días: una migración (las dos funciones, el
  cambio de la lista del residente y del aviso, con rollback y md5), la página de
  Admin, y pruebas con un vigilante, dos residentes de la misma unidad (propietario
  e inquilino) y la administradora.

### Validación (27-oct)

Contra `next start` (build de producción, puerto 3123) conectado a
vecitap-pruebas, con Playwright ya instalado con `--no-save` (`package.json` y
`package-lock.json` con el mismo sha256 antes y después). Script:
`scripts/validacion-ronda8.mjs`; capturas en `scripts/capturas-ronda8/` (ignorada
por Git). Cuentas `admin.prueba` y `residente.prueba`. Organización propia «ZZZ
Validación Ronda 8» (Torre A, B y C), **borrada al terminar**, con su comprobante
del storage. Correos: ninguno salió; los encolados (todos a @resend.dev) se
borraron con la organización.

**El cupo de pruebas estaba lleno** (100 correos en 24 horas de las pruebas de
Gustavo; con el tope en 10, lo nuevo espera hasta que venzan): por eso las
pantallas se probaron con correos esperando, que era lo pedido en A4 y C2.

| Bloque | Resultado | Lo que se vio |
|---|---|---|
| A1 | OK | Torre A (personas nuevas): 10C guarda 04245551666. Torre B, **la misma planilla con las personas ya existentes**, 10C corregido a 0414-5551234: la fila dice «Cambia el teléfono de la ficha de Sr. Poruvadesobon Puduv Cute Zadunu: 04245551666 → 0414-5551234», la celda «corregido en la previa: cambia en la ficha de …»; al cargar, la **misma ficha** queda con 0414-5551234 (en Torre A y en B). En la base: `cambiar` reemplaza nombre y correo, completa lo vacío, un vacío no borra |
| A2 | OK | Torre B: «12 filas que esperan una respuesta…», 17 preguntas con «Corregir los datos de esta fila». Torre A (unidades ya cargadas): «12 filas con una pregunta en «Personas para revisar» (no frenan: se omiten)» con 36 campos; corregir los tres datos de 03D quita su pregunta; la celda dice «corregido en la previa, pero no se guarda: la unidad ya existe y se omite (marque «Actualizar»)» |
| A3 | OK | ZB-5C no usa la ficha de Bumagi («también comparte el teléfono con Sr. Bumagi …: es otra persona»). Con «Sí»: la fila muestra «Bumagi…», «delivered+nabisipodalena98@…» con «el archivo dice delivered+risafarag64@…», y aparece la pregunta «Archivo: «Bumagi…» (ZB-1A, ZB-5C) · Ficha: Sr. Bumagi… · Ficha: Sr. Livofesupi Sonopu…» sin respuesta por omisión. Con «No», vuelve. Dos fichas «Pruebo Doble Ficha» + «Otra Persona Distinta» con el mismo correo: usa la del mismo nombre y nombra a la otra como otra persona; sin «otro nombre u otra cédula»; sin unidades repetidas; 6 «ver más» |
| A4 | OK, **con un arreglo** | La vista previa se quedaba en «Contando destinatarios…» (no se pedía al terminar de cargar las unidades): arreglado. Todos «Va a 53 unidades» · 29 personas; Solo quienes deben «Va a 33 unidades» · 19 personas; a mano «Va a 1 unidad» · 1 persona. Enviado: «… una parte espera el cupo diario y lo último sale en más de un día», historial «0 enviados · 1 esperan el cupo diario» (correcto con el tope 10 de pruebas) |
| A5 | OK | «1 unidad queda con la cuota de condominio en $ 0,00 · ZC-3»; la confirmación empieza «Atención: la unidad ZC-3 queda…» y el botón dice «Sí, cerrar igual» |
| A6 | OK | Botón de peligro: texto rgb(255, 255, 255). Alícuotas: «Las alícuotas suman 111,99 %; deben sumar 100 %. Revise las unidades en Propietarios.» |
| B1 | OK | En la base, como residente y como administradora: un grupo de dos entra; agregar una fila a ese grupo → «Ese pago agrupado ya existe: no se le pueden agregar partes…»; un pago suelto entra; cambiar `grupo_id` → rechazado; confirmar el grupo, ok. En la pantalla, el residente crea uno (ZC-1 + ZC-2) |
| B2 | OK | El recibo de ZC-1 sale a `…residente@` (con código) y a `…respaldo@` (sin código); anular una invitación borra su código |
| C1 | OK | Correo: sin «Bs », con la frase y «Vea el monto en bolívares de hoy en el portal». Recibo impreso del portal: sin «Bs <número>». El portal sigue con los Bs del día |
| C2 | OK | «3 recibos emitidos en Octubre 2026 · 6 correos con los de respaldo · hoy quedan 0 de 10 correos del plan»; la confirmación «Son 6 correos y hoy quedan 0 (y hay 22 esperando)…»; cada destinatario «Espera el cupo: sale hoy a las …»; «Recibo de ZC-1 reenviado: 2 correos en la cola.»; el segundo toque «Ese recibo ya se reenvió hace un momento.» |
| C4 | OK | Previa = recibo: ZC-1 534,915 → $ 535 (fondo 0,085); ZC-2 (a favor 500) 1,585 → $ 5 (fondo 3,415); ZC-3 0 → 0, sin línea |
| F | OK | El error del doble envío, arriba: la página subió (618 → 0) y se ve. «Abrir un mes» propone «Noviembre» después de cerrar octubre |
| Teléfono | OK | Portal (Mi recibo, Reportar un pago con el agrupado) a 390 × 844: nada se sale |

**Arreglos hechos durante la validación:** (1) Mensajes pedía la vista previa
antes de tener las unidades y no la volvía a pedir; (2) `momento_cupo` daba una
hora temprana cuando lo enviado pasaba el tope (como en pruebas, con 100 enviados
y tope 10); (3) la consulta del estado a Resend se apagó por omisión (clave solo de
envío, ver arriba); (4) el aviso de «Abrir un mes» se rehízo sin efecto (lo pedía
el lint).

**No se repitió en el navegador** (no lo toca esta ronda, o solo por la base): las
pruebas 6, 7, 10, 11, 14 y 15/16 del lado de la administradora (datos para pagar,
solo dólares, cuotas extraordinarias, estado financiero, conciliar el grupo). El
cierre se reescribió (R8-4) y se probó cerrando un mes en Torre C; las cuotas
extraordinarias no se ejercitaron en esta ronda.

### Limpieza en pruebas (bloque I)

Borrados de «Administradora Prueba Gustavo»: Edificio Ronda 6 (71 unidades),
Edificio Prueba Ronda 7 (53) y Edificio Prueba Carga (58, con 1 pago), con todo lo
que colgaba de ellos. **Edificio Gustavo, intacto** (53 unidades). Las fichas de
personas son de la administradora, no de un edificio: se dejaron (algunas quedan
sin unidad).

### Para anotar, después del arranque (bloque G)

- «Solo dólares» por edificio, no solo por administradora.
- Estado financiero: la fecha de cada movimiento; una línea «Cuotas por cobrar» (lo
  emitido y no pagado), porque un saldo final negativo asusta a una junta; egresos
  sin doble negativo; la hoja «Ingresos» del Excel con títulos aunque esté vacía.
- Cuota extraordinaria visible en Gastos del mes como fila fija («Ascensor · cuota
  2 de 3 · $ 100»).
- QR de visitas por día, sin hora, con opción «varios días».
- Probar «Descargar plantilla» desde el teléfono.
- Revisar después del piloto: `simular_cierre` reparte los gastos directos por
  bolsillo y `cerrar_periodo` los suma todos a condominio (el total es el mismo).
- Webhooks de Resend para «entregado», «rebotado» y «abierto» (ver arriba).
- Garita: el diseño del bloque D, cuando un cliente la active.

### Riesgos para el piloto

1. **Producción no tiene 25 migraciones** (12 de rondas anteriores, 8 de la
   ronda 7 y 5 de esta). Respaldo antes, en orden, y leer la verificación de cada
   una.
2. **El cupo**: ≈ 85 correos por mes para ING3, con tope 90. Un mensaje masivo o
   un reenvío grande el mismo día que los recibos hace que una parte salga al día
   siguiente (la pantalla ahora lo dice).
3. **El correo de respaldo ahora recibe el recibo** (antes no): es un cambio que
   las personas van a notar, y cuenta para el cupo.
4. **Corregir en la previa cambia la ficha existente**, también si la fila se
   junta con «Sí» a una ficha de otro nombre (la previa lo anuncia en la fila).
5. El estado «entregado»/«abierto» no está: sin webhooks, la pantalla dice
   «Enviado» cuando Resend lo aceptó.

### Título del commit

`Ronda 8 del tramo 2: arreglos de las rondas 6 y 7 antes del piloto de GRUPO ING3`

La previa de carga guarda lo corregido en fichas existentes y no junta fichas de otro nombre sin preguntar; mensajes por unidad, estado y reenvío del recibo, recibo sin bolívares, redondeo sobre el total y pago agrupado cerrado, con 5 migraciones probadas en vecitap-pruebas.

---

## Ronda 7 del tramo 2 (26-oct) — lo que necesita el piloto de GRUPO ING3

Pedido de Nicolás del 26-oct, en nueve bloques, hecho en orden y cada uno
construido, probado en vecitap-pruebas y documentado antes del siguiente.
Todo en `dev`, **sin commit**. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde al terminar. Desvíos frente a `main`: casos **79 a 87**
de `docs/casos-de-uso-mejorados.md`.

### Qué se hizo, por bloque

| # | Bloque | Qué cambió | Caso |
|---|---|---|---|
| 1 | Previa de «Cargar datos» | Resumen en una línea (bien · avisos · errores); avisos agrupados con «ver más»; corregir en la previa, con la misma `analizar()`; la pregunta «¿misma persona?» se vuelve a hacer sola | 79 |
| 2 | Datos para pagar | Tabla `datos_pago` por edificio (Ajustes); en el portal, el recibo impreso y el correo; el correo da los Bs a la tasa del día con su fecha | 80 |
| 3 | Código en el correo del recibo | Quien no tiene acceso recibe su código y «Crear mi usuario»; se reutiliza la invitación pendiente (45 días, se extiende con cada recibo) | 81 |
| 4 | Solo dólares | Opción por organización (`ajustes_cobro.solo_usd`); sin Bs en papel, portal, correo y formulario; la base rechaza el pago en Bs del residente | 82 |
| 5 | Cuotas extraordinarias | `conceptos_cobro.cuotas`: N cuotas, «cuota 2 de 3», termina sola, cuenta para la mora; contada en los recibos (reabrir no descuadra) | 83 |
| 6 | Redondeo | `ajustes_cobro.redondeo`: al dólar o a 5, hacia arriba; la diferencia, «Fondo de reserva por redondeo» | 84 |
| 7 | Mensajes masivos | Pantalla «Mensajes»; historial; copia al correo de respaldo; **tope diario de Resend** en el despachador (100, o el secreto `correo_tope_diario`) | 85 |
| 8 | Estado financiero | Pantalla «Estado financiero»; saldo inicial, ingresos, egresos, saldo final; PDF (vista para imprimir) y Excel | 86 |
| 9 | Pago agrupado | `pagos.grupo_id`; el residente reparte una transferencia; la base cuadra los centavos y exige confirmar/anular el grupo entero; conciliación contra la suma | 87 |

### Migraciones nuevas — aplicadas en vecitap-pruebas el 26-oct

En este orden (cada guarda aborta si la anterior no está). Las funciones
grandes que ya existían (`correo_recibo`, `cerrar_periodo`,
`simular_cierre`, `despachar_correos`) se aplicaron en pruebas con los mismos
reemplazos hechos dentro de la base, para no reenviar a mano cuerpos de 300
líneas; **en los nueve casos el md5(prosrc) que quedó en la base es el del
archivo** (comprobado). En producción se aplican los archivos tal cual.

| # | Migración | Rollback | md5(prosrc) que deja |
|---|---|---|---|
| R7-1 | `20261026120000_datos_pago.sql` | `…_datos_pago_rollback.sql` | `correo_recibo` 83afc196… |
| R7-2 | `20261026130000_invitacion_en_recibo.sql` | `…_invitacion_en_recibo_rollback.sql` | `correo_recibo` 3ad164ea…, `crear_invitacion` cf461ba9…, `encolar_recibos` cac4ad33… |
| R7-3 | `20261026140000_cobro_solo_usd.sql` | `…_cobro_solo_usd_rollback.sql` | `correo_recibo` d84d3494… |
| R7-4 | `20261026150000_cuotas_extraordinarias.sql` | `…_cuotas_extraordinarias_rollback.sql` | `cerrar_periodo` cfb4fbee…, `simular_cierre` 816f061e… |
| R7-5 | `20261026160000_redondeo_cuotas.sql` | `…_redondeo_cuotas_rollback.sql` | `cerrar_periodo` f66ee0ad…, `simular_cierre` 6f06cc3e… |
| R7-6 | `20261026170000_mensajes_masivos.sql` | `…_mensajes_masivos_rollback.sql` | `despachar_correos` 734b58aa… |
| R7-7 | `20261026180000_estado_financiero.sql` | `…_estado_financiero_rollback.sql` | `estado_financiero` c4c4878e… |
| R7-8 | `20261026190000_pago_agrupado.sql` | `…_pago_agrupado_rollback.sql` | `pagos_posible_duplicado` 13959e3e… |

Dependencias: R7-2 necesita `20261005120000_crear_invitacion_reemplaza_pendiente.sql`
(su guarda lo exige); R7-5 necesita R7-3 y R7-4. Los cuerpos de los rollbacks
salen del repo (`esquema_inicial.sql` y migraciones anteriores) y se
comprobaron por md5 contra la base antes de escribirlos.

`types/supabase.ts`: los tipos nuevos se agregaron a mano, en el formato del
generador. **Antes del commit conviene regenerarlo** desde vecitap-pruebas con
la herramienta de Supabase y comparar: no debería cambiar nada más que el orden.

### Producción: lo que falta aplicar antes de la carga de mañana

Comprobado el 26-oct por lectura: producción tiene hasta
`20260929120000_segunda_ronda_dia_local.sql`. **Faltan 12 de rondas
anteriores y las 8 de esta**, en este orden, con respaldo antes:

1. `20260930120000_unidades_paga.sql` (correr su paso 0 antes)
2. `20260930130000_puede_operar_search_path.sql`
3. `20260930140000_vinculos_org_coherente.sql` (su consulta previa tiene que dar 0)
4. `20261005120000_crear_invitacion_reemplaza_pendiente.sql`
5. `20261008120000_reemplazar_inquilino.sql`
6. `20261008130000_mis_cuotas.sql`
7. `20261008140000_reemplazar_propietario.sql`
8. `20261008150000_indices_saldo_unidad.sql`
9. `20261018120000_periodo_cerrado_exige_tasa.sql`
10. `20261018130000_unidades_tipo_correo_respaldo.sql` (M2)
11. `20261018140000_importar_unidades.sql` (M3)
12. `20261025120000_importar_unidades_plantilla.sql` (M4)
13. a 20. R7-1 a R7-8, en el orden de la tabla de arriba.

**Sin 10–12, «Cargar datos» no funciona en producción** (la función
`importar_unidades` no existe ahí). Y el código de `dev` pide las columnas y
funciones de todas: si se publica en `integration` sin ellas, se caen
Propietarios, la ficha, Ajustes, Cobros, el portal y los correos.

### Lista de pruebas — ronda 7 (Preview de `dev`, base vecitap-pruebas)

Cuentas: **`+admin`** (propietaria de la cuenta de «Administradora Prueba
Gustavo»), **`+propietario`** (propietario de 02A, 02B, 02C, 02D y 08D en el
Edificio Gustavo). Edificios: **Edificio Gustavo** (53 unidades, octubre
cerrado) y **Edificio Ronda 6** (53 unidades, sin meses). Archivos:
`C:\Users\Nicolas\Downloads\planillas-ronda5\`.

**Ojo con los correos en pruebas:** el enlace de los correos sale de
`correo_enlace` de pruebas, que es `https://mi.vecitap.com` (el sitio viejo):
«Ver mi recibo» y «Crear mi usuario» llevan ahí, no al Preview. El contenido
del correo se prueba igual; el enlace, no.

| # | Bloque · cuenta y datos | Qué hacer | Qué debe pasar |
|---|---|---|---|
| R1 | 1 · `+admin`, Edificio Ronda 6, `piloto-orga-anonimo.csv` | Propietarios → Cargar datos → subir el archivo. Mirar «2. Qué va a pasar» | Una línea: «41 filas bien · 12 con avisos · 1 con errores». En «Avisos», una línea por tipo («10 filas que esperan una respuesta…», «2 filas con un teléfono que no parece de Venezuela», «1 fila no se cargan: no tiene alícuota») |
| R2 | 1 · ídem | En «2 filas con texto en el teléfono», tocar «ver más» y corregir el teléfono de 10C a 0414-5551234 → «Corregir» | El aviso de 10C desaparece; la línea de arriba pasa a «42 bien · 11 con avisos»; en la tabla, la celda dice «corregido en la previa» |
| R3 | 1 · ídem | En «Avisos» → «10 filas que esperan una respuesta en «Personas para revisar»» → ver más → fila 15 (03D): cambiar el teléfono, el correo y el correo 2 por otros (uno por uno, «Corregir») | La pregunta de 03D desaparece de «Personas para revisar» sola: quedan 9 de 10 |
| R4 | 1 · ídem | «Descartar» y volver a subir el archivo | Las correcciones ya no están: nada se guardó |
| R5 | 1 · ídem | Hacer R1–R2 desde el **teléfono** | Los avisos se leen en una columna; el campo y «Corregir» bajan de línea; nada se sale de la pantalla |
| R6 | 2 · `+admin`, Edificio Gustavo | Ajustes → «Datos para pagar» → agregar una de condominio (Transferencia, un banco, titular, RIF, cuenta) y una de honorarios (Pago móvil, teléfono) | Quedan las dos tarjetas; se pueden cambiar y quitar |
| R7 | 2 · `+propietario`, 02A | Entrar al portal | Debajo del saldo, «Datos para pagar» con las dos cuentas y cuánto va a cada una; «Copiar» copia la cuenta |
| R8 | 2 · `+propietario`, 02A | Reportar un pago | Pregunta «¿A qué cuenta pagó?»; al elegir honorarios, «Pagar deuda total» usa la parte de honorarios |
| R9 | 2 · `+admin`, Edificio Gustavo | Cortes de cuenta → octubre → imprimir un recibo | Debajo del resumen, «Datos para pagar» con $ y Bs por cuenta |
| R10 | 2 y 3 · `+admin`, Edificio Gustavo | Cortes → «Enviar una prueba» a su correo | El correo trae el total en $, los Bs con la frase «Calculado a la tasa oficial BCV del dólar del …», y los datos para pagar |
| R11 | 3 · `+admin`, Edificio Gustavo | En una unidad sin acceso (por ejemplo 03A), poner en la ficha un correo suyo con `+`; Cortes → enviar el mes | El correo de esa persona trae «Todavía no tiene usuario en la app», un código y «Crear mi usuario». En Accesos aparece la invitación |
| R12 | 3 · ídem | Volver a enviar el mes | No aparece otra invitación en Accesos; el código del correo es el mismo |
| R13 | 3 · `+propietario` | Mirar el correo del recibo de 02A | No trae código (ya tiene acceso) |
| R14 | 4 · `+admin` | Ajustes → «Cobrar solo en dólares» → Guardar. Con `+propietario`: Mi recibo, el recibo impreso y Reportar un pago | No hay Bs en ningún lado; Reportar dice «Su administración cobra solo en dólares» y no ofrece moneda |
| R15 | 4 · `+admin` | Apagar «Cobrar solo en dólares» | Todo vuelve a mostrar Bs |
| R16 | 5 · `+admin`, Edificio Ronda 6 | Cobros → «Cuotas extraordinarias» → «Ascensor», por alícuota, $ 300, 3 cuotas → Agregar. Abrir y cerrar noviembre | La tarjeta dice «0 de 3 cuotas cobradas» y después «1 de 3». El recibo trae «Ascensor (cuota 1 de 3)» con $ 100 × alícuota |
| R17 | 5 · ídem | Reabrir noviembre y volver a cerrarlo | Sigue «cuota 1 de 3» |
| R18 | 5 · ídem | Cerrar diciembre y enero; abrir y cerrar febrero | Diciembre «2 de 3», enero «3 de 3»; febrero ya no la trae; la tarjeta dice «Terminada» |
| R19 | 6 · `+admin`, Edificio Ronda 6 | Ajustes → Redondeo «A múltiplos de $ 5» → Guardar; abrir el mes siguiente con gastos que no den redondo y cerrarlo | Cada recibo termina en múltiplo de 5 en lo del mes, con la línea «Fondo de reserva por redondeo». Los meses ya cerrados no cambian |
| R20 | 7 · `+admin`, Edificio Gustavo | Mensajes → «Solo propietarios», asunto y texto | Dice cuántas personas y cuántos correos, y «Sale hoy» (o en cuántos días); abajo, cómo se va a ver |
| R21 | 7 · ídem | Enviar → confirmar | «Mensaje en camino»; en «Mensajes enviados» aparece con «0 enviados · N esperando», y a los minutos, «N enviados». Tocar dos veces seguidas: «Ese mismo mensaje ya se envió hace un momento» |
| R22 | 7 · `+propietario` | Mirar el correo | Llega el mensaje (y la copia, si la ficha tiene correo de respaldo) |
| R23 | 8 · `+admin`, Edificio Gustavo | Estado financiero → octubre a octubre | Saldo inicial, ingresos, egresos, saldo final; la suma cuadra |
| R24 | 8 · ídem | «Descargar PDF» → «Volver» | Hoja para imprimir; «Volver» regresa al mismo rango |
| R25 | 8 · ídem | «Descargar Excel» | Un archivo con las hojas Resumen, Ingresos y Egresos |
| R26 | 9 · `+propietario`, 02A | Reportar un pago → «Esta transferencia paga varias de mis unidades» → marcar 02A, 02B y 02C (proponen su saldo) → «Usar la suma como monto» → referencia, comprobante → Reportar | Mis pagos muestra tres pagos «esperando revisión» |
| R27 | 9 · `+admin` | Pagos recibidos | Cada uno dice «Agrupado con 02B, 02C · total $ …» y «ver comprobante» abre el mismo |
| R28 | 9 · ídem | «Conciliar» en uno solo | Se confirman los tres; el aviso dice «la transferencia completa (3 unidades)» |
| R29 | 9 · `+admin` | Pagos recibidos → registrar → «Una sola transferencia para varias unidades», dos unidades con montos que no suman el total | «Las partes suman … y el total es …: tienen que ser iguales». Con la suma correcta, se registran |
| R30 | 9 · `+admin` | Conciliar con el banco: un extracto con un movimiento por el total del grupo de R29 | Casa con el grupo y lo concilia entero |

### Validación en el navegador (26-oct, noche)

Contra `next start` (build de producción, puerto 3123), conectado a
vecitap-pruebas, con Playwright instalado con `--no-save` (`package.json` y
`package-lock.json` sin cambios: mismo sha256 antes y después). Script:
`scripts/validacion-ronda7.mjs`; capturas en `scripts/capturas-ronda7/`
(ignorada por Git). Cuentas `admin.prueba` y `residente.prueba` (clave temporal,
solo en pruebas, en `.env.local`). Datos propios: organización «ZZZ Validación
Ronda 7», con «ZZZ Torre Cerrada» (6 unidades, octubre cerrado; el residente es
propietario de ZA-1, ZA-2 y ZA-3) y «ZZZ Torre Nueva» (sin meses). Ningún dato
de Gustavo. Correos: 8, todos a @resend.dev (1 prueba, 3 recibos, 4 del
mensaje).

**Resultado: las 16 pruebas pasan en escritorio.** En tamaño de teléfono
(390 × 844) pasan la 1, la 2 y la 4, y ninguna pantalla nueva se sale del
ancho (Ajustes, Cobros, Mensajes, Estado financiero, Pagos recibidos, el portal y
Reportar un pago con el pago agrupado).

| # | Resultado | Lo que se vio |
|---|---|---|
| 1 | OK | «41 filas bien · 12 con avisos · 1 con errores». Avisos: «1 fila no se cargan: no tiene alícuota», «10 filas que esperan una respuesta en «Personas para revisar»», «2 filas con texto en el teléfono», «2 filas con un teléfono que no parece de Venezuela». «ver más» abre y «ver menos» cierra |
| 2 | OK | 10C (fila 42): «42 filas bien · 11 con avisos · 1 con errores» y «corregido en la previa». 03D: «10 filas que esperan…» → «9 filas que esperan…» |
| 3 | OK, **después de un arreglo** | Volver a subir el mismo archivo después de «Descartar» no hacía nada. Arreglado. Después: «41 filas bien…» otra vez, 10C en ámbar, 03D pregunta; 0 unidades cargadas |
| 4 | OK | Igual que 1 y 2, en el teléfono, sin desborde. (Con más personas ya cargadas en la organización los números cambian: ver abajo) |
| 5 | OK | «Cargar 53 unidades» → «Datos cargados»: «53 unidades nuevas. 29 personas nuevas.». 10C guarda 04245551666 (en la base y en la ficha, pestaña «Datos») |
| 6 | OK, **con un arreglo** | Las dos cuentas quedaban con el mismo orden (1 y 1). Arreglado (1 y 2). En el portal: «Condominio · $ 120,00», «Honorarios de administración · $ 10,00», 4 botones «Copiar» |
| 7 | OK | «¿A qué cuenta pagó?»: Condominio / Honorarios de administración; la ayuda dice «Condominio: $ 120,00 · Honorarios: $ 10,00. Si pagó las dos, reporte un pago por cada una.» |
| 8 | OK | Papel: «Datos para pagar · Condominio: $ 120,00 · Bs 106.347,26 … Honorarios de administración: $ 10,00 · Bs 8.862,28». Correo (ZA-4): «Total a pagar $ 100,00 Bs 88.622,71 Calculado a la tasa oficial BCV del dólar del 23/10/2026. Si paga en bolívares, use la tasa BCV del día en que pague.» y los datos para pagar |
| 9 | OK | «3 correos encolados · 3 unidades sin correo». ZA-4 trae el código y «Crear mi usuario»; en Accesos → **Invitaciones** aparece. Reenviar: 3 → 3 invitaciones y 3 → 3 correos (no se manda de nuevo). ZA-1 (con acceso): sin código |
| 10 | OK | Encendido: sin «Bs» en Mi recibo, Reportar ni el papel; Reportar dice «Su administración cobra solo en dólares». Apagado: vuelven |
| 11 | OK | La app **sí deja abrir y cerrar meses que todavía no llegan**. Noviembre «Ascensor (cuota 1 de 3)»; reabrir y cerrar: sigue «1 de 3»; diciembre «2 de 3», enero «3 de 3», febrero sin Ascensor; la tarjeta: «Terminada» |
| 12 | OK | Marzo: los 53 recibos en múltiplo de 5, con «Fondo de reserva por redondeo» (01A: cuota 5 = 2,9769 + 2,0231). Febrero, igual que antes. Queda «Sin redondeo» |
| 13 | OK | «4 personas · 4 correos. Sale hoy. El plan de correo permite 100 por día; hoy quedan 95.» Historial con el mensaje; el segundo envío: «Ese mismo mensaje ya se envió hace un momento.» |
| 14 | OK | Saldo inicial $ 0,00 + ingresos $ 50,00 − egresos $ 600,00 = $ −550,00; «Aparte, $ 10,00 cobrados para honorarios…». «Volver» del PDF regresa a `desde=2026-10&hasta=2026-10`. Excel: hojas Resumen, Ingresos, Egresos, con los mismos números |
| 15 | OK | Propone Bs 115.209,53 por unidad (su saldo de $ 130); tres pagos de $ 130,00 con el mismo grupo; la suma cuadra con el total. En Admin: 3 «Agrupado con…» y 3 «ver comprobante». Conciliar uno: «Se confirmó la transferencia completa (3 unidades).» |
| 16 | OK | 40 + 50: «Las partes suman 90,00 y el total es 100,00: tienen que ser iguales.» 50 + 50: «Transferencia registrada para 2 unidades, como reportada.» El extracto con un movimiento de 100,00: «Conciliar 1 pagos» y los dos quedan conciliados |

**Arreglos hechos durante la validación:**
1. `CargarDatos.tsx`: después de leer un archivo se vacía el campo, para que
   volver a elegir el mismo archivo funcione (prueba 3).
2. `DatosPago.tsx`: el orden de una cuenta nueva sale de la base (prueba 6).
3. `analisis.ts`: los avisos «el archivo dice X, no se cambia» de una ficha
   existente se agrupan como «con un dato distinto al de la ficha que ya existe
   (no se cambia)» (antes el título llevaba el dato de la primera fila).

**Anotado, sin tocar (de rondas anteriores):** «Cargar saldos» y el extracto
del banco tienen el mismo problema de volver a elegir el mismo archivo. En
«Gastos del mes», después de cerrar un mes el formulario «Abrir un mes» vuelve a
proponer el mismo mes (con «Ese mes ya pasó») en vez del siguiente. El botón
dice «Conciliar 1 pagos» (plural con 1).

**Ajustes al documento para Gustavo:**
- 1 a 4: **los números no van a ser 41 · 12 · 1**: en su administradora ya están
  las personas de esa planilla (cargadas en la ronda 5) y el Edificio Ronda 6 ya
  tiene 53 unidades, así que la previa encuentra fichas y unidades existentes.
  Lo que se revisa es la forma y que corregir sume una fila «bien» y quite una
  pregunta. Mejor: hacer 1 a 4 en el edificio nuevo de la prueba 5 (sin
  unidades), y aun así las personas de la administradora cambian los números.
- 2: el aviso del teléfono de 10C está en «2 filas con texto en el teléfono»;
  el de 03D, en «… filas que esperan una respuesta en «Personas para revisar»».
- 5: la ficha abre en «Estado de cuenta»: el teléfono está en la pestaña
  **«Datos»**. Y las respuestas: en 05C y 05D el botón es «No» (o «No, ninguna:
  es otra persona» si hay varias candidatas).
- 6: los montos en el portal dicen «Condominio · $ …» y «Honorarios de
  administración · $ …».
- 9: la invitación está en Accesos → pestaña **«Invitaciones»**. Al reenviar
  **no sale un correo nuevo** (cada persona recibe el recibo una sola vez): lo
  que se comprueba es que no aparece otra invitación.
- 11: sí deja cerrar meses futuros; quitar la nota «si la app no deja…».
- 13: después del primer envío el formulario se vacía; para el segundo, escribir
  el mismo asunto y texto y enviar: sale «Ese mismo mensaje ya se envió hace un
  momento.»
- 16: el extracto tiene que traer una **referencia de 6 dígitos o más** (como un
  banco de verdad) y la misma en el pago; con letras («ZZZ16») no casa.
- 8, 9 y 13 en pruebas: el cupo lo comparten las dos bases (ver «Resend»,
  abajo).

### Resend: pruebas y producción

Las dos bases tienen **claves distintas** (otro hash), pero el **mismo
remitente** (`envios.vecitap.com`, mismo hash). Un dominio se verifica en una
sola cuenta de Resend, así que con mucha probabilidad son **dos claves de la
misma cuenta**, y comparten el cupo de 100 por día. Desde acá no se puede
confirmar sin llamar a Resend con las claves. En pruebas salieron 9 correos en
las últimas 24 horas (8 de esta validación).

**Propuesta (sin aplicar):** mañana, durante el piloto,
1. en vecitap-pruebas, apagar el despachador: `select cron.alter_job((select
   jobid from cron.job where jobname = 'vecitap_correos'), active := false);`
   (se vuelve a prender con `active := true`); o, si Gustavo sigue probando,
   ponerle tope: `select guardar_secreto('correo_tope_diario', '10');`
2. en producción, el tope en 90 para dejar margen:
   `select guardar_secreto('correo_tope_diario', '90');` (lo corre el operador
   o Nicolás; es un dato, no una migración).

`correo_enlace` en producción: **`https://vecitap.com/mi`** (correcto).

### Paso 8: las 20 migraciones en producción, en orden

Respaldo antes (docs/respaldo.md). Cada una, el archivo tal cual; después, su
consulta. Las md5 son las de vecitap-pruebas.

| # | Migración | Verificación (resultado esperado) |
|---|---|---|
| 1 | `20260930120000_unidades_paga.sql` (paso 0 antes) | `select count(*) from information_schema.columns where table_name='unidades' and column_name='paga';` → 1 |
| 2 | `20260930130000_puede_operar_search_path.sql` | `select proconfig from pg_proc where proname='puede_operar';` → `{search_path=public}` |
| 3 | `20260930140000_vinculos_org_coherente.sql` (consulta previa = 0) | `select count(*) from pg_trigger where tgname in ('vinculos_unidad_misma_org','unidades_org_con_vinculos');` → 2 |
| 4 | `20261005120000_crear_invitacion_reemplaza_pendiente.sql` | `select md5(prosrc) from pg_proc where proname='crear_invitacion';` → d5807ae08c2fb3415f04056493b5e5a7 |
| 5 | `20261008120000_reemplazar_inquilino.sql` | `select count(*) from pg_proc where proname='reemplazar_inquilino';` → 1 |
| 6 | `20261008130000_mis_cuotas.sql` | `select md5(prosrc) from pg_proc where proname='mis_cuotas';` → 7cf5f15d328f76cc2ee23b9e2f4dcb0d |
| 7 | `20261008140000_reemplazar_propietario.sql` | `select count(*) from pg_proc where proname in ('reemplazar_propietario','vinculos_propietario_sale_accesos');` → 2 |
| 8 | `20261008150000_indices_saldo_unidad.sql` | `select count(*) from pg_indexes where indexname in ('ajustes_sin_cerrar_por_unidad','pagos_conciliados_sin_cerrar_por_unidad','recibos_por_unidad');` → 3 |
| 9 | `20261018120000_periodo_cerrado_exige_tasa.sql` | `select count(*) from pg_constraint where conname='periodos_cerrado_con_tasa';` → 1 |
| 10 | `20261018130000_unidades_tipo_correo_respaldo.sql` (M2) | `select count(*) from information_schema.columns where (table_name,column_name) in (('unidades','tipo'),('personas','correo_respaldo'));` → 2 |
| 11 | `20261018140000_importar_unidades.sql` (M3) | `select count(*) from pg_proc where proname='importar_unidades';` → 1 |
| 12 | `20261025120000_importar_unidades_plantilla.sql` (M4) | `select md5(prosrc) from pg_proc where proname='importar_unidades';` → 467fadf95398b1ce1e99ed8bb6b85655, y `select to_regclass('public.notas_unidad');` → notas_unidad |
| 13 | `20261026120000_datos_pago.sql` | `select md5(prosrc) from pg_proc where proname='correo_recibo';` → 83afc196154108cf42d6fa594f36becd |
| 14 | `20261026130000_invitacion_en_recibo.sql` | `select proname, md5(prosrc) from pg_proc where proname in ('correo_recibo','crear_invitacion','encolar_recibos');` → 3ad164ea…, cf461ba9…, cac4ad33… |
| 15 | `20261026140000_cobro_solo_usd.sql` | `select md5(prosrc) from pg_proc where proname='correo_recibo';` → d84d3494c388f5fa1edb9e4195d1f4ad |
| 16 | `20261026150000_cuotas_extraordinarias.sql` | `select proname, md5(prosrc) from pg_proc where proname in ('cerrar_periodo','simular_cierre');` → cfb4fbee…, 816f061e… |
| 17 | `20261026160000_redondeo_cuotas.sql` | ídem → f66ee0ad4fe97ac0be046bf13ab4751e, 6f06cc3e42184a36ff82ace505e59dc8 |
| 18 | `20261026170000_mensajes_masivos.sql` | `select md5(prosrc) from pg_proc where proname='despachar_correos';` → 734b58aa8b3e953b70774e054a62ec22 |
| 19 | `20261026180000_estado_financiero.sql` | `select md5(prosrc) from pg_proc where proname='estado_financiero';` → c4c4878ecf9f8a9eb6fad425323df9e5 |
| 20 | `20261026190000_pago_agrupado.sql` | `select count(*) from pg_trigger where tgname in ('pagos_grupo_al_insertar','pagos_grupo_mismo_estado');` → 2, y `md5(prosrc)` de `pagos_posible_duplicado` → 13959e3ec8eaf321a99d5b32aa063b07 |

Al final, la comparación de conjunto: la consulta de md5 de todas las funciones
de `public` en las dos bases tiene que dar lo mismo (salvo `mis_unidades` y lo
que se haya cambiado a propósito).

### Riesgos para la carga y el piloto de mañana

1. **Producción no tiene 20 migraciones** (12 de rondas anteriores + 8 de esta):
   sin aplicarlas, «Cargar datos» no existe y el código de `dev` no funciona
   ahí. Son muchas para una noche: respaldo antes, en el orden de arriba, y
   leer la verificación de cada una. Lo mínimo para cargar datos: 1–12.
2. **Nada de esta ronda se probó en el navegador** desde acá (no hay claves
   de las cuentas de prueba en la máquina): la base sí, la pantalla no. La
   lista de arriba es la que lo cubre; R1–R5 son las de mañana.
3. **El cupo de Resend:** 100 correos por día en el plan gratuito, para toda
   la cuenta. GRUPO ING3 tiene 53 unidades: con propietario e inquilino con
   correo, los recibos de un mes ya son ~100. Un mensaje masivo el mismo día
   se va al día siguiente (el despachador ahora lo reparte en vez de fallar).
4. **GRUPO ING3 ya tiene 53 unidades en producción** (cargadas antes): la carga
   de mañana las encuentra como «ya existen» y por omisión las omite. Para
   cargar sus personas hay que marcar «Actualizar todas».
5. **Invitaciones automáticas:** el primer envío de recibos crea una
   invitación por cada propietario sin cuenta (hasta ~53 de una vez), y salen
   en Accesos. Es lo pedido, pero conviene avisarle a la administradora.
6. **`types/supabase.ts` a mano:** compila, pero regenerarlo antes del commit.
7. **El correo de los recibos en pruebas** lleva a `mi.vecitap.com` (el
   secreto `correo_enlace` de pruebas): en producción es
   `https://vecitap.com/mi`, el correcto.
8. Plan Free de Supabase y de Vercel: decisión de Nicolás para el piloto, sin
   cambios.

### Título del commit

`Ronda 7 del tramo 2: lo que necesita el piloto de GRUPO ING3`

Previa de carga corregible, datos para pagar, código de invitación en el
recibo, cobro solo en dólares, cuotas extraordinarias, redondeo, mensajes
masivos, estado financiero y pago agrupado, con 8 migraciones probadas en
vecitap-pruebas.

---

## Ronda 5 del tramo 2 (18-oct; M3 revisada el 24-oct) — importador «Cargar datos»; M3 aprobada

Todo en `dev`, **sin commit** (Gustavo está probando la ronda 4 en el Preview
de `dev`). `npx tsc --noEmit`, `npm run lint` y `npm run build` en verde el
25-oct, después de los ajustes de las dos revisiones (24-oct y 25-oct), y de
nuevo el 25-oct por la noche con la plantilla oficial y M4 (ver «Plantilla
oficial y respuestas de Gustavo», abajo).
Desvíos frente a `main`: casos 56 a 58 de `docs/casos-de-uso-mejorados.md`
(y 59 a 69, en sus subsecciones).

**M3 (`importar_unidades`): revisada por Nicolás el 24-oct y aprobada con
ajustes.** Se corrigió el mismo archivo (no tenía commit ni estaba en
producción) y se reaplicó en vecitap-pruebas el 25-oct con drop + create. El
rollback es **solo** `drop function if exists
public.importar_unidades(uuid, jsonb, jsonb)`: lo cargado con ella queda, como
cualquier dato cargado a mano.

### Qué se hizo

- **«Cargar datos» reemplaza a «Importar unidades»** (`ImportarUnidades.tsx`
  se borró). «Cargar saldos» no cambió.
  - `lib/admin/cargar-datos/columnas.ts`: qué es cada columna. Por el
    encabezado (sinónimos y hasta 1–2 letras mal: «Telefomo», «COPROPIETARIOS»,
    «Celular», «Correo 1/2») y, si no hay, por el contenido (@, teléfonos, `$`,
    números que suman 100, códigos cortos, nombres). Cada campo una sola vez: la
    segunda columna de correo es el de respaldo, la segunda de nombres es el
    inquilino.
  - `lib/admin/cargar-datos/analisis.ts`: la previa y la carga. No escribe nada.
  - `components/admin/CargarDatos.tsx`: la pantalla. Columnas con selector,
    resumen, filas que no se cargan con su motivo, unidades que ya existen
    (omitir/actualizar), personas para revisar, y la previa completa.
  - `leerCSV`/`leerTabla` (`lib/admin/archivos-tabla.ts`) aceptan
    `conVacias`: el importador conserva las filas vacías para que el número de
    fila sea el de Excel. Las demás pantallas siguen igual.
- **Reglas de Nicolás del 18-oct, aplicadas en la pantalla y exigidas de nuevo
  en la base:** unidad existente se omite por omisión (con «Actualizar» por
  fila o todas); el importador no cambia propietario ni inquilino; persona
  existente: solo se completa lo vacío; personas se juntan por correo, correo
  de respaldo o teléfono, y solo por nombre es dudoso (por omisión, distintas).
- **Tipo de unidad y correo de respaldo (M2):** en la ficha, en «Nueva unidad»
  y en el importador. El correo de respaldo no se usa para enviar nada.
- **Exoneración negativa: no se bloquea** (decisión de Nicolás del 24-oct). Es
  una función a propósito de `main` («Positivo baja la deuda. Negativo la
  sube») y «Cargar saldos» la recomienda para corregir un mes cerrado. Que
  `saldo_unidad().mora` la cuente como mora queda en los pendientes de la
  Fase 5.
- **`mis_cuotas()`** (el 0,3 con un solo mes cerrado): es la pregunta 4 del
  documento de la ronda 4, que Gustavo está respondiendo. Se aplica cuando
  llegue su respuesta; no es parte del importador.

### Ajustes de la revisión de M3 (24-oct)

- **a. Propietario o inquilino distinto del vigente.** La base lo sigue
  rechazando, como red de seguridad. La pantalla **ya no lo mandaba nunca**
  (verificado: en ese caso no pone el vínculo en la carga); lo que cambió es el
  aviso: la fila se carga sin el vínculo (si se marca «Actualizar», solo con
  sus otros cambios) y la previa dice «el archivo trae otro propietario
  («…»; la ficha tiene «…»): no se cambia desde aquí, cámbielo desde la
  ficha». Prueba D13.
- **b. `personas_completadas`** cuenta solo las fichas donde de verdad se
  llenó un campo vacío. Antes contaba toda ficha existente que llegara con
  algún dato, aunque ya lo tuviera.
- **c. La previa no deja llegar a la función** ni un código repetido en el
  archivo (ahora **no se carga ninguna** de esas filas; antes se cargaba la
  primera) ni una unidad nueva cuyo código es de una unidad dada de baja
  («el código es de la unidad X, que está dada de baja: reactívela desde su
  ficha»). Si dos unidades del edificio se escriben casi igual («12D» activa y
  «12-D» dada de baja), cuenta la activa. Pruebas D18 y D19.
- **«Sr.» en empresas** (punto 3 de la revisión). Una persona **nueva** cuyo
  nombre contiene C.A., S.A. o S.R.L. (como palabra suelta, con o sin puntos,
  mayúsculas o minúsculas) o empieza con «Junta» se guarda **sin
  tratamiento**, aunque la pantalla mande uno. La regla vive en
  `importar_unidades()`. Verificado antes:
  - `personas.prefijo` acepta null (`text NULL DEFAULT 'Sr.'`). Se guarda
    **null, no ''**: `destinatarios_de()` arma el nombre con `concat_ws(' ',
    prefijo, nombre)`, que salta un null pero no un '' (dejaría un espacio
    adelante).
  - Pantallas, recibos y PDF (`papel-recibos.ts`, `papel-cortes.ts`, Cortes,
    Ficha, Propietarios) arman el nombre con `nombreDe()`, que filtra lo
    vacío: sin espacio de más.
  - **Corregido de paso:** la ficha (`DatosUnidad.tsx`) mostraba «Sr.» a toda
    persona sin tratamiento, y al guardar se lo volvía a poner. Ahora muestra
    «sin tratamiento» y así lo guarda; «Sr.» queda solo como valor inicial de
    una persona que todavía no existe.
  - Las fichas que **ya existen** no se tocan: en pruebas, las empresas del
    Edificio Gustavo siguen con «Sr.».
- **Respuestas de d (sin cambiar nada):**
  - **¿Índice único sobre `personas.correo`?** No. En `personas` solo está la
    clave primaria. Dos fichas pueden tener el mismo correo, y en pruebas las
    hay (el importador viejo creaba una ficha por unidad).
  - **¿Accesos o invitaciones vinculan cuentas por `personas.correo`?** No.
    `aceptar_invitacion` compara el correo de la cuenta con el de la
    **invitación**, y `crear_invitacion` usa el correo que se escribe en
    Accesos. `personas.correo` solo aparece en dos lugares: (1) Accesos lo
    **propone** al elegir la unidad («Tomado de la ficha de la unidad»), y se
    puede cambiar antes de invitar; (2) `reemplazar_propietario` y
    `reemplazar_inquilino` dan por vencidas las invitaciones pendientes de esa
    unidad que fueron a ese correo, al cambiar de persona. El correo de
    respaldo no se usa en ninguno de los dos.
  - **¿La previa muestra el cambio de «quién paga» al actualizar?** Sí, en
    «Unidades que ya existen». Hasta el 25-oct decía solo el valor nuevo
    («quién paga → inquilino»); ahora dice los dos, como el resto de los
    cambios (ver abajo). Solo aparece si el archivo trae esa columna. Si dice
    inquilino y la unidad no tiene inquilino, no se cambia y la fila lo avisa
    en ámbar.

**Encontrado al correr la planilla anonimizada, y corregido en
`analisis.ts`.** No estaba en la revisión; Nicolás lo revisó el 25-oct:

- **Ficha equivocada — aprobada (el ajuste pedido no aplica, ver abajo).**
  Cuando varias fichas de la administradora coinciden por correo o teléfono,
  la previa elegía la que tenía más unidades, sin mirar el nombre. En pruebas
  le asignaba a 01A («Bumagi…») la ficha de «Livofesupi Sonopu». Ahora elige
  primero la que se llama como en el archivo. Si una fila termina usando una
  ficha con otro nombre (pasa cuando se aceptan los «¿Es la misma persona?»
  por omisión), lo dice en ámbar: «el archivo dice «…», pero la ficha que
  coincide por correo o teléfono es la de …: se usa esa ficha, revise que sea
  la misma persona».
- **Fichas duplicadas con el mismo nombre — aprobada.** Cuando la unidad ya
  tiene como propietario a una ficha **con el mismo nombre**, ya no dice «el
  archivo trae otro propietario». Dice, sin ámbar: «ya tiene como propietario
  a «…» (otra ficha con el mismo nombre): se deja como está».

**La regla de «ficha con cuenta activa» (25-oct): descartada por Nicolás**,
porque la premisa no se da. Se había pedido que, si un residente ve sus
unidades a través de los vínculos de su ficha, una fila con otro nombre y una
ficha **con cuenta activa** no tuviera respuesta por omisión. Revisado en
vecitap-pruebas, sin cambiar nada:

- **Una ficha no tiene cuenta.** `personas` no tiene ninguna columna que la
  una a un usuario (`id, org_id, prefijo, nombre, documento, telefono,
  correo, creada_en, correo_respaldo`).
- **Un residente ve sus unidades solo por `membresias.unidad_id`**, una por
  unidad. `mis_unidades()`, `unidades_visibles()` y `edificios_visibles()`
  leen `membresias`, nunca `vinculos`. Las únicas funciones que crean una
  membresía son `aceptar_invitacion` y `crear_organizacion`. Los disparadores
  de `vinculos` solo **quitan** accesos (cuando sale el último propietario o
  inquilino); ninguno los da.
- **Probado en la base**, en una transacción deshecha: se cargó una unidad
  77X con la ficha de 08D del Edificio Gustavo, que es la unidad de la cuenta
  `+propietario` de Gustavo. Antes y después, `mis_unidades()` de esa cuenta
  devuelve las mismas 7 unidades; por RLS no ve ni 77X ni el edificio.
- **Lo que sí arrastra una ficha equivocada**, sin dar acceso: Accesos
  **propone** el correo de la ficha al invitar para esa unidad. Si la
  administradora no lo mira, podría invitar a la otra persona. La invitación
  igual pasa por Accesos y la tiene que aceptar quien recibe el código.
- La prueba D21 deja a la vista que vincular no da acceso. El caso que sí
  importa (el correo) va en el ajuste siguiente.

### Ajuste de la tercera revisión (25-oct): solo por teléfono y con otro correo

**Por qué importa el correo.** Confirmado en vecitap-pruebas, sin cambiar
nada: `destinatarios_de(p_unidad)` toma `personas.correo` (solo el principal,
nunca el de respaldo) de las fichas con vínculo vigente en la unidad
(propietario primero, después inquilino). La usan `correo_recibo()` (el
recibo va a cada destinatario con `enviar_corte`) y `garita_avisar()` (el
aviso de visita de la garita). Un «Sí» equivocado manda el recibo **y** los
avisos de la garita de esa unidad al correo de la otra persona, y Accesos
propone ese correo al invitar. Probado en la base, en una transacción
deshecha: con «Sí», el destinatario de 05C era el correo de «Bumagi…»; con
«No», el suyo.

**El ajuste.** Solo cuando la coincidencia es **únicamente por teléfono** y
el archivo trae **otro correo**:

- la pregunta sale **sin respuesta por omisión** («Elija una opción»), en
  ámbar, con los dos correos a la vista y lo que pasa si se contesta «Sí»
  («…los recibos y avisos de 05C van a ir a …»);
- la fila sale en ámbar («falta elegir en «Personas para revisar»…»);
- el botón de cargar queda gris con «Faltan N respuestas en «Personas para
  revisar»» hasta que se elija;
- mientras no se elija, la previa la trata como persona distinta (no junta
  nada).

En todos los demás casos sigue el «Sí» por omisión. Vale igual para los dos
lugares donde puede pasar: entre dos filas del archivo (la pregunta «¿Es la
misma persona?») y entre una fila y una ficha que ya está en la
administradora (antes, ahí se usaba la ficha sin preguntar; ahora la pregunta
ofrece cada ficha con ese teléfono, con su correo, o «ficha nueva»).

**Con la planilla del piloto: 2 de las 10 preguntas** caen en el caso: **05C
y 05D** («Livofesupi Sonopu», mismo teléfono que 01A «Bumagi…», correos
distintos). Ninguna contra fichas existentes, ni en pruebas ni con la
administradora vacía de producción. Las otras 8 coinciden por correo (o por
correo y teléfono) y siguen con «Sí» por omisión.

**Arreglos que salieron al probarlo:**

- **«No, son personas distintas» separaba de más.** Cortaba la fila de
  **todas** sus coincidencias, también de las del mismo nombre: 05D quedaba
  aparte de 05C (mismo nombre y mismo correo), y aparecía una pregunta falsa
  («se llaman igual pero no comparten correo ni teléfono»). Ahora separa solo
  de los de otro nombre. Venía de antes (también con un «No» contestado a
  mano).
- **Solo frena si la fila se carga.** Al volver a subir el archivo (D12, D13,
  D22…), 05C y 05D ya existen y se omiten: la pregunta aparece, pero no frena
  la carga, porque esa fila no manda a nadie.
- **Mientras 05C/05D no se contestan**, la previa los ve como distintos de
  01A, y entonces pregunta si «Livofesupi Sonopu» de 05C es el mismo de
  06C/06D (se llaman igual). Esas preguntas cambian cuando se contesta la de
  05C/05D. Conviene contestar primero las marcadas en ámbar.

### Ajustes de la segunda revisión (25-oct)

- **«Quién paga»** en «Unidades que ya existen»: el valor anterior y el
  nuevo, como los demás cambios: «quién paga Propietario → Inquilino».
  Prueba D22.
- **Alícuotas que no suman 100 %.** Antes, la previa mostraba la suma con 4
  decimales («sumarían 99,9999 %») y solo avisaba si se pasaba de la
  tolerancia del cierre (0,01): en ámbar, con el título «Las alícuotas no van
  a sumar 100 %», **sin el número**. Nunca bloqueaba. Ahora:
  - la suma va con los 5 decimales de una alícuota («99,99993 %»);
  - si no es 100 exacto, **siempre** hay aviso con la suma real: en ámbar
    fuera de la tolerancia («Las alícuotas van a sumar 100,08207 %, no 100 %
    — …el mes no se podrá cerrar hasta que cuadren»), en azul dentro de ella
    («Las alícuotas van a sumar 99,99993 % — …dentro de la tolerancia del
    cierre (0,01): el mes se puede cerrar»);
  - fuera de la tolerancia, la confirmación lo repite;
  - **sigue sin bloquear** la carga.
  - La tolerancia de la pantalla es 0,01, la misma de `cerrar_periodo()`
    (`edificios.tolerancia_alicuota`, 0,01 en todos los edificios hoy). Si un
    edificio la cambia, el aviso no se entera: anotado en el código.
- **Las preguntas «¿Es la misma persona?» nombran todas las coincidencias.**
  Por eso eran «12 filas» y «10 casos»: son 10 preguntas, pero afectan a 12
  filas. La de **11C** («Nofigecuno, c.a.») decía solo «el mismo correo que
  «Fiban…» (04D)». Pero 11C también tiene el mismo teléfono que 11A y 11B
  («Lozaf Cagigorefi»), y contestar «Sí» los junta a los cuatro sin que la
  pregunta los nombre. Ahora dice: «…tiene el mismo correo que «Fiban Lonesapi
  Rufib Levev» (fila 19, 04D) y el mismo teléfono que «Lozaf Cagigorefi»
  (fila 44, 11A)». Las otras nueve preguntas no cambian de fondo; las que
  coinciden en correo **y** teléfono con la misma fila ahora lo dicen.

### Para Gustavo: los 10 casos «mismo correo o teléfono, otro nombre»

> **Cambió el 25-oct por la noche (regla confirmada por Gustavo):** ahora
> **las 10** salen sin respuesta por omisión y la carga espera hasta que se
> contesten. La columna ⚠ de abajo es la de antes (solo por teléfono y con
> otro correo); queda porque esas dos además muestran los dos correos. La
> última columna es la de la administradora de pruebas **antes** de D10. Ver
> «Plantilla oficial y respuestas de Gustavo».

Para que los compare con su planilla real. Si se contesta «Sí, es la misma
persona», la fila usa la ficha de la última columna, que es la que hoy está
en la administradora de pruebas. «¿Son la misma persona?» es la pregunta.
**⚠ = sin respuesta por omisión** (solo por teléfono y con otro correo, ver
arriba): hay que elegir, y la carga espera. Las demás tenían «Sí» por
omisión hasta el 25-oct por la noche.

| # | Unidad | Nombre en el archivo | Se junta con (fila del archivo) | Por | Ficha que se usa con «Sí» |
|---|---|---|---|---|---|
| 1 | 03D | Beganu, s.a. | 03A «Vonepomecen Tolip F, c.a.» | correo y teléfono | Vonepomecen Tolip F c.a. (de 03B) |
| 2 ⚠ | 05C | Livofesupi Sonopu | 01A «Bumagi Tovavade/Camebogig Zazufuni» | **solo teléfono**; correos: 05C `delivered+risafarag64@resend.dev`, 01A `delivered+nabisipodalena98@resend.dev` | Bumagi Tovavade/Camebogig Zazufuni (de 01A). Con «No»: Livofesupi Sonopu (de 05C) |
| 3 ⚠ | 05D | Livofesupi Sonopu | 01A «Bumagi Tovavade/Camebogig Zazufuni» | **solo teléfono**; correos: 05D `delivered+risafarag64@resend.dev`, 01A `delivered+nabisipodalena98@resend.dev` | Bumagi Tovavade/Camebogig Zazufuni (de 01A). Con «No»: Livofesupi Sonopu (de 05C) |
| 4 | 06A | Menu Tugavud Peromu Ligozan | 01C «Vonepomecen Birated, c.a.» | correo y teléfono | Vonepomecen Birated c.a. (de 01D) |
| 5 | 07B | Bumo Reseduc Tefad | 03C «Macimu Valurel» | correo | Dra. Macimu Valurel (de 03C) |
| 6 | 09A | Fomicu Tirugozutud RED, c.a. | 08A «Pocebap A. Darofaf» | correo y teléfono | Pocebap A. Darofaf (de 08B) |
| 7 | 09B | Fomicu Tirugozutud RED, c.a. | 08A «Pocebap A. Darofaf» | correo y teléfono | Pocebap A. Darofaf (de 08B) |
| 8 | 11C | Nofigecuno, c.a. | 04D «Fiban Lonesapi Rufib Levev» y 11A «Lozaf Cagigorefi» | correo (04D) y teléfono (11A) | Fiban Lonesapi Rufib Levev (de 04D) |
| — | 11A, 11B | Lozaf Cagigorefi | (por el caso 8: se juntan si se contesta «Sí» en 11C) | teléfono, vía 11C | Fiban Lonesapi Rufib Levev (de 04D) |
| 9 | 12C | Mucic Nizofet Rerozo Pefor | 10A «Rerozo, Ropopar & Vumulinog» | correo | Rerozo Ropopar & Vumulinog (de 10A) |
| 10 | 12D | Mucic Nizofet Rerozo Pefor | 10A «Rerozo, Ropopar & Vumulinog» | correo | Rerozo Ropopar & Vumulinog (de 10A) |

Los nombres son los de la copia anonimizada: Gustavo los ubica por la
**unidad** en su planilla real. Donde la administradora tiene dos fichas
iguales (mismo nombre y datos, como las de 03A y 03B), la pantalla puede
mostrar la de la otra unidad: da lo mismo. Si en un caso son personas distintas, en la
pantalla se elige «No, son personas distintas».

Aparte, dos preguntas «se llaman igual pero no comparten correo ni teléfono»
(por omisión, **distintas**): 03A/04A «Vonepomecen Tolip F, c.a.» y 06C/06D
«Livofesupi Sonopu». Y una «se llama igual que una persona que ya está en la
administradora» (por omisión, **ficha nueva**): 02A «Boso. Tumegotef…».

### Migraciones nuevas — en vecitap-pruebas

| Migración | Verificación en pruebas |
|---|---|
| `20261018130000_unidades_tipo_correo_respaldo.sql` (M2), aplicada el 18-oct | `unidades.tipo` text NOT NULL default 'apartamento', con la lista cerrada (un 'bodega' → 23514). `personas.correo_respaldo` text NULL. Las 164 unidades existentes quedaron como apartamento |
| `20261025120000_importar_unidades_plantilla.sql` (M4): aplicada el 25-oct; **reaplicada el 26-oct**; **revisada y aprobada por Nicolás el 26-oct** (va en el commit) con la nota de la unidad y «s.n.»/«&» (primero su rollback, después el archivo, tal cual) | `prosecdef=false`, `search_path=public`, EXECUTE solo `authenticated`. **`notas_unidad`:** RLS activo, una política `*` para `authenticated` con `puede_operar(org_id)`; `authenticated` solo con select/insert/update/delete (los privilegios por omisión del esquema le daban también TRUNCATE, que no pasa por RLS: se quitan); `anon`, nada. Las ocho verificaciones del archivo, en transacciones deshechas, como la administradora de Gustavo (`set local role authenticated`): sin sesión → «Sin permiso…»; **tratamiento**: 'Sres.' manda; null → NULL; sin la clave, «…C.A.», «Junta…», «…, s.n.», «Rerozo, Ropopar & Vumulinog» y «Sonia Sn Prueba» → NULL, «Juan Pérez» → 'Sr.'; 'Dra.', 'Ing.' y «Firma & Hijos» con 'Sres.' tal cual; **cédula** completada en una ficha vacía sin pisar el teléfono; **saldo de administración** 25 al crear, 10 al actualizar, con meses cerrados → error; **recibe corte** false al crear y false → true al actualizar (`vinculos_actualizados` 1); **nota**: se guarda recortada de espacios, con el `org_id` de la unidad aunque se mande otro y quién la escribió; otra nota la reemplaza (`notas_guardadas` 1), la misma no cuenta (0), null no la toca, 1.001 caracteres → error y nada se guarda; **el residente** (`+propietario`, con una nota en 02A): 0 filas, insert → RLS, TRUNCATE → «permission denied», su fila de `unidades`, `mis_unidades()` y `saldos_actuales` sin la nota; `anon` → «permission denied». Además, **la carga exacta de la pantalla para `Vecitap-plantilla-casos.xlsx`**: 12 unidades, 14 personas, 15 vínculos, 4 notas, P12 sin tratamiento («Srta.» fuera de la lista). **El rollback**, aplicado de verdad el 26-oct antes de reaplicar: borró la tabla y dejó la función de M3 (sin `saldo_inicial_hon`), una sola, con los mismos permisos. En la base no quedó nada de las pruebas |
| `20261018140000_importar_unidades.sql` (M3), reaplicada el 25-oct con los ajustes | `prosecdef=false`, `search_path=public`, EXECUTE solo `authenticated`. Las verificaciones del archivo, en una transacción deshecha, como la administradora con `set local role authenticated` (RLS de verdad): sin sesión → «Sin permiso…»; tres unidades con el mismo propietario → **una** persona, 4 vínculos, paga = inquilino donde se pidió; todo o nada (otro propietario → error y la otra unidad no queda); persona existente → `personas_completadas` 1, completa el correo y **no** pisa teléfono ni nombre; **la misma otra vez → `personas_completadas` 0**; **tratamiento**: «Inversiones Uno, C.A.», «Beganu, s.a.», «Comercial SRL», «M. A. Burefo, c.a.» y «Junta de Condominio…» (con 'Sr.' mandado) → NULL; «Rosa Casanova», «Boso. … (ZACA)» y «… s.n.» → 'Sr.'; «Gil» con 'Dra.' → 'Dra.'; saldo con meses cerrados → error; un residente → «No se encontró el edificio» |

Con sus rollbacks en `supabase/rollbacks/`. **Producción no se tocó.**
Producción necesita, en orden: las del tramo 1 y las rondas 2 a 4 (ver
«Ronda 4»), y estas tres (20261018130000, 20261018140000, 20261025120000).
Leído en producción el 25-oct: todavía no tiene `unidades.tipo`,
`personas.correo_respaldo` ni `importar_unidades` (M2 y M3 sin aplicar); sí
tiene `unidades.saldo_inicial_hon`, `personas.documento` y
`vinculos.enviar_corte`, que M4 usa.

### Corrida contra la planilla anonimizada (25-oct)

Solo con `piloto-orga-anonimo.csv`. La planilla y sus variantes para las
pruebas están en **`C:\Users\Nicolas\Downloads\planillas-ronda5\`**, fuera del
repo (ninguna entra al repo):

| Archivo | Para qué | Pruebas |
|---|---|---|
| `piloto-orga-anonimo.csv` | la copia anonimizada, tal cual | D2, D4–D12, D14, D19 |
| `piloto-orga-anonimo.xlsx` | el mismo CSV pasado a Excel, celdas como texto | D3 |
| `piloto-orga-anonimo-numeros.xlsx` | ídem, pero alícuota y saldo como **números** y el saldo con formato contable «$», como lo guarda Excel | D3 |
| `piloto-orga-anonimo-D13.csv` | 03C con alícuota 1,70000; 04B con alícuota 1,60000 y otro propietario | D13 |
| `piloto-orga-anonimo-repetido.csv` | 03A dos veces (la segunda al final, con alícuota 1,50000) | D18 |
| `piloto-orga-anonimo-paga.csv` | columnas nuevas INQUILINO y QUIEN PAGA: 06B con «Inquilino Prueba», que paga; las demás, «Propietario» | D22 |
| `pegado-5-filas.txt` | encabezado + 5 filas, separadas por tabulador (lo que copia Excel) | D17 |
| `pegado-empresa.txt` | encabezado + una empresa nueva («Inversiones Prueba Carga, C.A.», unidad 99Z) | D20 |
| `pegado-cuenta-de-prueba.txt` | encabezado + 77X, propietario «Otro Nombre Prueba» con el correo de la cuenta `+propietario` de Gustavo | D21 |
| `piloto-mismo-telefono.csv` | 88A «Ana Prueba Telefono» y 88B «Beto Prueba Telefono»: el mismo teléfono (0414-5559999), otros nombres y otros correos | D23 |
| `pegado-mismo-telefono-ficha.txt` | encabezado + 88C «Carla Prueba Telefono», con el teléfono de Ana y Beto y otro correo | D23 |
| `Vecitap-plantilla-carga.xlsx` | la plantilla de Gustavo, **tal cual** (la misma de `public/`) | D31, D32 |
| `Vecitap-plantilla-llena.xlsx` | la plantilla con las 54 filas de `piloto-orga-anonimo.csv` en la hoja «Unidades». Sin inventar datos: TIPO solo donde el código lo dice (PB. L-B y Mz. L-B «Local», «Estacionamiento»), QUIEN PAGA «Propietario», saldos y alícuotas como números; tratamiento, cédula, saldo de administración y «recibe corte» vacíos (la planilla no los trae). Estilos y listas de la plantilla intactos | D33–D35 |
| `Vecitap-plantilla-casos.xlsx` | 12 unidades **inventadas** (P01–P12, «… Prueba Plantilla», correos `delivered+pl-…@resend.dev`), una por regla nueva: tratamientos, cédulas, saldo de administración, «recibe corte», inquilino, NOTA y valores fuera de la lista | D36, D37 |
| `Vecitap-plantilla-casos-cambios.xlsx` | lo mismo, con cuatro cambios: P01 saldo de administración 30; P03 otra nota; P08 la propietaria recibe el corte y el inquilino no | D38 |
| `pegado-sn-y.txt` | encabezado + 97S «Firma Prueba Plantilla, s.n.» y 97T «Prueba Plantilla & Hijos», sin tratamiento | D45 |

- **Los tres archivos dan exactamente la misma carga** (comparada campo por
  campo): 54 filas, 53 se cargan, 1 no (el Estacionamiento, sin alícuota). Las
  alícuotas suman **99,99993 %** (dentro de la tolerancia del cierre: aviso
  azul, ver «segunda revisión»).
- **La administradora de Gustavo ya tiene a estas personas**: el Edificio
  Gustavo se cargó con esta misma planilla (62 fichas, varias duplicadas:
  el importador viejo creaba una por unidad). Por eso, en un edificio nuevo de
  esa administradora casi todas las personas del archivo **ya existían** y solo
  1 es nueva: 28 de 29 si en 05C y 05D se contesta «No» (lo que pide D10), 27
  de 28 si se contesta «Sí». Los valores de abajo son con esos datos.
- **D10, contra la base de verdad:** la carga exacta que arma la pantalla,
  mandada a `importar_unidades()` en un edificio temporal de la administradora
  de Gustavo y deshecha al terminar: 53 unidades, 1 persona nueva, **16 fichas
  completadas**, 53 vínculos. Ninguna unidad sin propietario. PB. L-B y Mz. L-B
  como Local. El teléfono de 10C quedó completo, y el saldo de 06C en −2.096,66.
  Eso fue con «Sí» en 05C y 05D. Repetida con «No» (tercera revisión): 53
  unidades, 1 persona nueva, 16 fichas completadas, 53 vínculos; 05C queda con
  «Livofesupi Sonopu» y su recibo va a su propio correo. En la base no quedó
  nada.

### Pendientes y observaciones

- **Edificio de prueba de Gustavo:** las pruebas D2–D23 crean unidades y
  personas en un edificio nuevo, «Edificio Prueba Carga», dentro de su
  administradora de pruebas. Al terminar, el asistente lo borra con SQL en
  pruebas, acotado a ese edificio y a las personas que solo figuran ahí.
  **Ojo:** D10 también completa datos de **16 fichas que ya existían, que son
  las del Edificio Gustavo**: el correo de respaldo de las 16, y además el
  teléfono de 04D y el de 10A. **Eso queda después de borrar el Edificio
  Prueba Carga.**
- **Las cuentas de prueba de Gustavo y D10** (revisado el 25-oct): ninguna de
  las 28 fichas que usa D10 (27 con «Sí» en 05C/05D) es de una unidad de sus cuentas `+propietario`
  (02A, 02B, 02C, 02D, 08D del Edificio Gustavo, A-1 y A-2 de Residencias
  Sintéticas) ni `+inquilino` (04D, 06A, 07A). Las de `+propietario` son las
  «Boso. Tumegotef…», y en D10 esa persona entra como **ficha nueva** (la
  pregunta de 02A, por omisión «ficha nueva»). **En su pantalla no cambia
  nada:** /mi muestra lo mismo que antes (C23 de la ronda 4) y no aparece el
  Edificio Prueba Carga. Si en D8 se elige «Es Sr. Boso…: usar su ficha», las
  6 unidades quedan con una ficha de las suyas y tampoco ve nada nuevo (ver
  «La regla de ficha con cuenta activa», arriba); lo prueba D21.
- **«¿Es la misma persona?»: desde el 25-oct por la noche, sin respuesta por
  omisión cuando el nombre es otro** (antes, «Sí» salvo solo por teléfono con
  otro correo). Con esta planilla son 10 preguntas, y la carga espera las 10.
  Ver «Plantilla oficial y respuestas de Gustavo».
- **Fuera de la regla del tratamiento:** «s.n.» («Lebelavobotun Facotab,
  s.n.») y los nombres de firma sin sigla («Rerozo, Ropopar & Vumulinog»)
  siguen recibiendo «Sr.». La regla acepta «CA»/«SA» sin puntos si están
  sueltos: un nombre con «Sa» o «Ca» como palabra quedaría sin tratamiento (no
  hay ninguno en la planilla).
- **Cambiar de administradora sin entrar a /admin** (anotado el 25-oct). Hoy,
  quien administra más de una administradora vuelve a /admin para elegir otra.
  Un selector en la cabecera de Admin lo resolvería. **Solo si un cliente lo
  pide**; no está en ningún plan.
- **Plan de arranque del piloto** (anotado el 25-oct; nada de esto está hecho,
  y en producción lo ejecuta Nicolás, con respaldo antes):
  1. **Borrar «Edificio Arauca»: confirmado por Gustavo** (25-oct, noche). En
     producción (lectura del 25-oct) es la administradora «Edificio arauca»,
     con un edificio, «Edificio Arauca II», de 2 unidades, sin accesos de
     residentes, sin pagos y sin meses cerrados.
  2. **Vaciar GRUPO ING3 y recargarlo con el importador** (con la plantilla
     oficial), con respaldo antes, **solo si** ningún propietario real entró y
     no hay pagos. Lectura del 25-oct: un edificio, 53 unidades, 0 accesos de
     residentes, 0 invitaciones pendientes, 0 pagos, 0 meses cerrados. Hay que
     volver a mirarlo el día que se haga. **El edificio se llama «Edificio
     Administradora Unión»** (Gustavo): hoy está escrito «Edifico
     Adminitradora Uniòn»; se corrige al recargar.
  3. **Mora en 0 durante el mes en paralelo** (el mes en que el piloto corre
     junto al sistema anterior). **El mes lo decide el cliente; nosotros se lo
     recomendamos** (Gustavo). Hoy los dos edificios tienen `interes_mora = 0`;
     hay que mantenerlo así hasta que termine ese mes.
- **Después del piloto** (anotado el 26-oct, pedidos de Gustavo; nada de esto
  está en un plan todavía):
  - actualizar la app instalada sin cerrarla: deslizar hacia abajo, al volver
    a la app, y un botón «Actualizar»;
  - una planilla de prueba con varios inquilinos y correos mezclados;
  - mover las reglas de Cobros a Ajustes (Cobros queda al final del menú
    hasta entonces).
- **Plan de arranque: el correo de bienvenida** a cada administradora, con la
  plantilla de carga adjunta (anotado el 26-oct).
- **Después del piloto: el residente edita sus datos** (anotado el 25-oct,
  pedido de Gustavo; no está en ningún plan todavía). El residente cambia sus
  datos de contacto (teléfono, correo de respaldo, cédula) y la administradora
  recibe un aviso. El cambio de titular o de correo principal es una
  **solicitud** que la administradora aprueba (el correo principal es a donde
  van los recibos y lo que propone Accesos).

### Ajustes después de la ronda 4 (25-oct)

Gustavo cerró la ronda 4 con 0 fallas graves y pidió siete ajustes, todos de
pantalla, sin migraciones. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde. Desvíos frente a `main`: casos 59 a 65 de
`docs/casos-de-uso-mejorados.md`. Pruebas: D24 a D30, abajo.

| # | Ajuste | Qué se hizo |
|---|---|---|
| 1 | Saldo inicial «1.234,56» al salir del campo | `montoAlSalir()` (`lib/formato.ts`) en todos los campos de monto de Admin, Residente y Operador (lista en el caso 59). Antes solo se veían así los que se recargaban de la base |
| 2 | «Reportar un pago» con saldo a favor | Aviso «Este mes no tiene que pagar: tiene $ X a favor», con la misma condición del recibo (`favorQueQueda()` sobre el último recibo cerrado). No bloquea |
| 3 | Imprimir en el teléfono | La página no tenía `<meta name="viewport">` y el teléfono la achicaba entera. Ahora la barra va a tamaño de teléfono (botones de 44 px, letra de 15 px) y solo la hoja se achica. Comprobado en Chrome en un marco de 375 px: botones de 94×44 y 195×44 en una línea, hoja al 44 %, sin desplazamiento lateral |
| 4 | Fecha del pago con calendario | `InputFecha` (`components/ui`): el calendario del navegador se abre al tocar el campo, y no hay fechas futuras (también validado al guardar en Admin). `color-scheme` en el tema: en el oscuro, el iconito del calendario no se veía |
| 5 | «Cómo se reparte» con encabezado fijo | **Por qué fallaba:** la tabla está en una caja con `max-height` que se desplaza sola (`overflow-x: auto` hace que el otro eje también sea `auto`), y los `th` no tenían `sticky`: nunca se había hecho. Clase `.tabla-fija`. **Comprobado** en Chrome con las 54 unidades de la planilla y la caja bajada 900 px: el encabezado queda a 0 px del borde de la caja; sin el cambio, a −900 px. Aplicado también a las otras cuatro tablas con caja propia |
| 6 | Color propio para «a favor» | `--a-favor`: claro #4D7C0F, oscuro #84CC16. Contraste: claro 4,99:1 sobre blanco y 4,57:1 sobre su fondo; oscuro 8,98:1 y 7,01:1 (mínimo AA, 4,5:1). En el claro, sobre una fila con el mouse encima, 4,28:1. Pasado a `--a-favor` lo que seguía en verde o azul |
| 7 | Cobros: «Monto $» o «Porcentaje %» | El título del campo sigue a «Cómo se calcula»; el de la tabla, a los cobros que hay (y si se mezclan, cada celda dice su unidad) |

### Plantilla oficial y respuestas de Gustavo (25-oct, noche)

Gustavo respondió las preguntas de la ronda 5 y mandó la plantilla oficial
(`Vecitap-plantilla-carga.xlsx`: hojas «Léame primero», «Unidades» y
«Ejemplo»). Decisiones de Nicolás del 25-oct. Desvíos: casos 66 a 69 de
`docs/casos-de-uso-mejorados.md`. **Probado con los archivos (el mismo camino
que la pantalla: hojas, columnas, análisis) y contra la base de pruebas (M4);
no en el navegador.** Pruebas: D31 a D40, abajo.

**Lo que se encontró al revisar la plantilla** (antes de construir):

- El importador leía **la primera hoja**, que en la plantilla es «Léame
  primero»: subida tal cual, no encontraba ninguna unidad.
- Confundía las columnas: «PROPIETARIO TRATAMIENTO» como el nombre del
  propietario, «PROPIETARIO NOMBRE» como el inquilino, y otras 9 columnas sin
  usar.
- Cada columna tiene su campo en la base, salvo NOTA: SALDO ADMINISTRACION →
  `unidades.saldo_inicial_hon`; CEDULA O RIF → `personas.documento` (el
  «Cédula o RIF» de la ficha); RECIBE CORTE → `vinculos.enviar_corte` (con
  «No», esa persona no recibe el recibo por correo). M3 no recibía esas tres.
- TIPO: los cinco valores de la lista existen en `unidades.tipo`. El signo del
  saldo es el mismo (positivo debe, negativo a favor).

**Qué se hizo:**

| # | Pedido | Qué se hizo |
|---|---|---|
| 1 | Personas (confirmado por Gustavo) | Un dato en común (correo, teléfono o **cédula**) con otro nombre: pregunta **sin respuesta por omisión**, entre filas y contra fichas. Mismo nombre y datos: se juntan solas. Solo el nombre: distintas por omisión. Ver caso 67, con lo que queda **para aprobar** (otra cédula = otra persona; contra la administradora se prefiere la ficha con el mismo nombre; arreglo de la comparación con todas las filas) |
| 2 | Tratamiento | Lista Sr., Sra., Sres., Dr., Dra., Ing., Lic., Sin tratamiento en la ficha, Nueva unidad y el importador (`TRATAMIENTOS`, `lib/admin/personas.ts`). El del archivo manda (también «Sin tratamiento» → null); la regla de empresas solo sin tratamiento. **M4** |
| 3 | La plantilla en «Cargar datos» | Lee la hoja «Unidades» (vacía → aviso y nada se carga; «Ejemplo» nunca); las 21 columnas por el encabezado; NOTA «No usar esta columna» («Vecitap no guarda notas de la unidad») con su texto en la fila; avisos ámbar de lo que la plantilla pide. Además, de la decisión 2: saldo de administración, cédula, «recibe corte», correo de respaldo del inquilino, y avisos «nadie recibe el corte» y «paga el inquilino sin correo» |
| 4 | «Descargar plantilla» | Botón en «Cargar datos» → `public/Vecitap-plantilla-carga.xlsx`, el archivo de Gustavo byte por byte (mismo SHA-256). Revisado antes de ponerlo en el repo público: solo datos de ejemplo, propiedades del archivo sin nombres (autor «openpyxl») |
| 5 | Pendientes y plan de arranque | En «Pendientes y observaciones», arriba |

**Decisión para Gustavo: la cédula entra en la regla de personas.** Es un
agregado nuestro: dos filas con la misma cédula y otro nombre preguntan, igual
que con el correo o el teléfono. Se compara sin guiones, puntos ni espacios
(«V-11.111.111» = «v11111111»). Si para él la cédula no alcanza para decir que
es la misma persona, o si en sus planillas se repite (una cédula para varias
empresas), se quita.

**Qué cambia en las pruebas ya escritas.** Gustavo ya corrió D2–D23 en el
«Edificio Prueba Carga». Para repetirlas con la regla nueva hay que usar **un
edificio nuevo**, y los números son contra la administradora de hoy (con lo
que dejó D10). Están corregidos en D5, D8, D10 y D21. Las demás no cambian de
fondo; donde el archivo trae la columna de saldo vacía, ahora la fila avisa en
ámbar «no trae saldo de condominio: se carga en 0» (D20, D21, D23).

**Garita: activarla no cambia nada de lo ya probado** (leído en pruebas, sin
cambiar nada). El módulo es una fila en `modulos_org` que se pone desde
Operador (`fijar_modulo`, solo el operador), y no tiene disparadores. Ninguna
función de cuentas lo mira: `cerrar_periodo`, `saldo_unidad`, los recibos, la
mora, los pagos y el correo del recibo no lo usan. Lo leen solo
`modulo_activo`/`mis_modulos`, la garita (`permitir_garita`), las
invitaciones de visita y de vigilante (`crear_invitacion_visita`, y
`crear_invitacion` cuando es para un vigilante), y en la app: la pestaña «Mis
visitas» del residente y, en Accesos, la opción de invitar un vigilante.
**Para leer el QR hace falta una cuenta de vigilante de ese edificio**: la
ruta `/garita/<edificio>` deja entrar solo a vigilantes
(`edificios_del_vigilante()`), no a la administradora. Hoy hay dos, y son de
otros edificios (Edificio Administradora Unión y Torre Ida). Propuesta: cuando
se active, la administradora de Gustavo invita como vigilante del Edificio
Gustavo a una cuenta nueva suya (por ejemplo, una variante con «+garita» del correo de
Gustavo).
**Activada el 26-oct** en el Edificio Gustavo de pruebas (Nicolás, cuando
Gustavo terminó la ronda 5): una fila en `modulos_org` para ese edificio, con
la nota «Ronda 5: pruebas G1–G10…». El Edificio Prueba Carga sigue sin ella.

**Observación (sin cambiar nada):** «recibe corte» (`enviar_corte`) solo
decide quién recibe **el recibo**. El aviso de visita de la garita
(`garita_avisar()`) le escribe a todos los de la unidad que tengan correo,
reciban o no el corte. Si Gustavo espera que «No» también apague esos avisos,
es un cambio aparte.

**Pruebas de «Mis visitas»** (garita activa en el Edificio Gustavo desde el
26-oct; con las cuentas `+propietario`, `+inquilino` y una cuenta nueva de
vigilante, que se crea en G6):

| # | Qué hacer | Qué tiene que pasar |
|---|---|---|
| G1 | `+propietario` → la unidad **A-1** de Residencias Sintéticas (ese edificio **no** tiene garita) | No hay pestaña «Mis visitas». Entrar a mano a `/mi/<A-1>/visitas` → «no encontrada» |
| G2 | `+propietario` → **02A** del Edificio Gustavo | Aparece «Mis visitas». El recibo, el saldo y los pagos de 02A, iguales que antes de activar la garita |
| G3 | `+propietario` → 02A → Mis visitas → Invitar a alguien (nombre, cédula, placa, hasta mañana) | Sale la tarjeta con el código QR y el código escrito. «Enviar por WhatsApp» abre el mensaje con el código. La invitación aparece en «Invitaciones activas» |
| G4 | Lo mismo con `+inquilino` → 04D | Igual. Las invitaciones de 04D no aparecen en las unidades de `+propietario` |
| G5 | Mis vehículos: agregar una placa, quitarla | Queda y se quita |
| G6 | **Crear la cuenta de vigilante.** (1) `+admin` → Edificio Gustavo → **Accesos** → pestaña **«Vigilantes»** (solo aparece con la garita activa) → «Edificio de la garita»: Edificio Gustavo → «Correo del vigilante»: una cuenta nueva de Gustavo, por ejemplo una variante con «+garita» del correo de Gustavo → **«Generar la invitación»** → «Copiar el código» (se muestra una sola vez). (2) En **otro navegador o una ventana privada**, abrir **la dirección del Preview** seguida de `/garita` (el enlace de «Copiar el mensaje completo» sirve si empieza con la misma dirección del Preview; si empieza con vecitap.com, no usarlo y avisar: ver «Los enlaces de Accesos», arriba). La app pide entrar: **«No tengo cuenta todavía»** → «Crear mi cuenta» con el correo de (1) y una clave nueva (si pide confirmar el correo, abrir el enlace que llega a ese correo y volver a `/garita`). (3) La garita muestra «Código de invitación»: pegar el código de (1) → **«Usar la invitación»** | La cuenta entra a la garita del **Edificio Gustavo, y solo a ese**. En Accesos → Vigilantes aparece la cuenta, activa |
| G7 | Garita → Entrada → leer con la cámara el QR de G3 (desde otro teléfono, o impreso) | Veredicto verde con el nombre y la unidad. «Registrar entrada». En «Adentro» aparece |
| G8 | En la garita, una visita sin invitación a 02A con «Avisar». Después, `+propietario` → 02A → «Quién ha entrado» | Llega el correo «Tiene una visita en la puerta · 02A» a la ficha de 02A (a todos los de la unidad con correo: el aviso de visita **no mira «recibe corte»**, ver la pregunta para Gustavo). En «Quién ha entrado» aparecen las visitas de G7 y G8, con hora |
| G9 | `+propietario` → anular la invitación de G3 → la garita lee el mismo QR | Veredicto rojo: no deja entrar con esa invitación |
| G10 | Garita → salida de la visita; Bitácora | La visita sale; la bitácora muestra la entrada y la salida del día |

### Cierre de la ronda 5 (26-oct)

Gustavo terminó la ronda 5: **0 fallas graves de la app**. Nicolás aprobó las
decisiones de los casos 66–69 (ficha con el mismo nombre sin preguntar; mismo
nombre con otra cédula = otra persona; el arreglo de 12D), con un cambio: un
tratamiento fuera de la lista se carga **sin tratamiento**, nunca «Sr.».
Desvíos: casos 70 a 75 de `docs/casos-de-uso-mejorados.md`. `npx tsc
--noEmit`, `npm run lint` y `npm run build` en verde. **M4 reaplicada en
pruebas** (rollback y archivo, tal cual), con sus verificaciones. Sin commit.

| # | Pedido | Qué se hizo |
|---|---|---|
| — | Prueba 18 de Gustavo (77X contra la ficha de Sr. Boso) | Con la regla nueva pregunta sin nada marcado. Verificado con la planilla pegada y los datos de pruebas de hoy |
| — | Preguntas en una línea | «¿Es la misma persona? Archivo: X · Ficha: Y [Sí] [No]» (caso 75) |
| 1 | Menú | Inicio · Propietarios · Pagos recibidos · Gastos del mes · Cortes de cuenta · Estadísticas · Accesos · Cobros. «Movimientos registrados» arriba y destacado en «Pagos recibidos». Las rutas no cambian (caso 70) |
| 2 | Color | `--a-favor` #15803D en el claro (contraste abajo). **El menta, quitado** el 26-oct con la propuesta aprobada (caso 77, abajo) |
| 3 | «s.n.» y «&» | Sin tratamiento cuando el archivo no trae uno. En M4 (caso 72) |
| 4 | «Reabrir» | «Este mes ya emitió N recibos. ¿Seguro?» (caso 73). Respuestas abajo |
| 5 | La previa | «Lo que dice su archivo» y «Se queda: …» (caso 75) |
| 6 | Nota de la unidad | Tabla `notas_unidad` con RLS solo para la administración (el residente sí puede leer la fila de su unidad: ver abajo). Ficha e importador. En M4 (caso 74) |
| 7 | Garita | **Activada** en el Edificio Gustavo de pruebas (`modulos_org`, solo ese edificio; Edificio Prueba Carga sigue sin ella). Pruebas G1–G10 reescritas, con los pasos para crear la cuenta de vigilante |

**2. Dónde se usa hoy el menta** (`--verde`: #0E7C6B en el claro, #00D1B2 en
el oscuro; leído en el código, sin cambiar nada):

- **«Al día»:** el estado de la unidad (`lib/estados-unidad.ts` → la etiqueta
  de Propietarios, la ficha, el mapa del edificio y su leyenda), el total en
  cero de la ficha y de Propietarios, y en el residente la tarjeta y el resumen
  de sus unidades («Al día»). En Inicio, «Por cobrar» cuando es 0.
- **Mensajes de éxito** (`Aviso tono="verde"`): Accesos, Ajustes, Gastos del
  mes, Cortes, Pagos recibidos, la ficha («Listo»), «Datos cargados», Mis
  visitas del residente, los avisos de la garita y el aviso de Entrar
  («revise su correo»). Y «Guardado ✓» al lado de los botones
  (`.estado-guardado-ok`), y el aviso de la consola de Operador.
- **Estados «bien»:** pago «Confirmado», suscripción «Activa», mes con recibos
  «enviados», invitación «aceptada», «Se carga» y «N unidades nuevas» en
  Cargar datos, «El mes va con superávit», los abonos en el historial de la
  ficha, el total de «Cuadran» en la conciliación, y en Estadísticas el
  porcentaje cobrado ≥ 80 % y la variación a la baja.
- **Operador:** módulo «habilitado», cobro «pagado», servicio activo y los
  puntos de estado de la consola.
- **Aparte, con su propio color:** el veredicto «Puede pasar» de la garita, a
  pantalla completa (`--veredicto-si`, #0E7C6B / #0E9C86), y la página de
  venta `public/inicio.html` (#00D1B2 en puntos e íconos). No dependen de
  `--verde`.

**Propuesta — aprobada por Nicolás el 26-oct y hecha (caso 77):**

- **«Al día» y los estados «bien»** (Confirmado, Activa, enviados, aceptada,
  habilitado): en neutro, con la etiqueta gris de siempre (`tono="neutro"`,
  `--tinta-2` sobre `--lienzo-alt`). Lo que importa se sigue viendo por
  contraste: deuda en rojo, a favor en verde, pendiente en ámbar.
- **Mensajes de éxito:** un tono nuevo **«ok»**: borde y texto en `--tinta`
  (marino) sobre `--lienzo-alt`, con un ✓ adelante. «Guardado ✓» en
  `--tinta-2`. Así un mensaje de éxito no se confunde con «a favor».
- **Estadísticas:** cobrado ≥ 80 % y variación a la baja, en neutro; lo malo
  sigue en ámbar y rojo.
- **El veredicto de la garita: dejarlo verde.** Es una señal a pantalla
  completa para alguien que mira de lejos, junto con el rojo de «No pasa»; no
  se lee como «a favor». Si se quiere un solo verde, podría pasar al #15803D
  (con letra blanca: 5,02:1).
- **`public/inicio.html`:** es la página de venta, con su propia paleta;
  fuera de este cambio salvo que se pida.

**Contraste de #15803D** (WCAG AA ≥ 4,5:1 para texto): **5,02:1** sobre las
tarjetas (blanco), **4,79:1** sobre el fondo de la página, **4,59:1** sobre su
fondo de etiqueta (#F1F7E7); **4,30:1** sobre una fila con el mouse encima
(`--lienzo-alt`), la misma salvedad que tenía el anterior. El #84CC16 del
oscuro no cambió: 8,98:1 sobre las tarjetas, 9,86:1 sobre el fondo y 7,01:1
sobre su fondo de etiqueta.

**4. Qué hacen hoy «Reabrir» y «Descartar»** (leído en
`reabrir_periodo()` y `descartar_periodo()` de pruebas):

- **«Reabrir»** (solo un mes cerrado, y solo el más reciente): **borra los
  recibos y los cortes de ese mes**, desmarca los pagos y ajustes que se habían
  aplicado al cierre, y deja el mes abierto con sus gastos, para volver a
  cerrarlo. Si los recibos ya se habían enviado, pide una segunda confirmación
  («Este mes ya se envió…»). Ahora la primera dice cuántos recibos borra.
- **«Descartar»** (solo un mes **abierto**): borra el mes y sus gastos. La base
  lo rechaza si el mes tiene recibos emitidos o pagos amarrados a él. **Un mes
  cerrado no se puede descartar**: hay que reabrirlo antes.
- **¿Otra confirmación para borrar un mes con recibos?** Hoy no hace falta: no
  se puede borrar directo un mes con recibos. El camino es reabrir (que ya
  pregunta con el número, y dos veces si se envió) y después descartar (que ya
  pregunta). **Aprobado y hecho (caso 78):** «Descartar», en un mes que se
  reabrió, recuerda que ese mes había emitido recibos.

**6. ¿Un residente puede leer la fila de su unidad?** **Sí** (leído en
pruebas). La política `unidades_ver` deja leer las unidades de
`unidades_visibles()`, que incluye `membresias.unidad_id`: un `select`
directo devuelve todas sus columnas. La junta ve las de su edificio y el
contador las de la organización. Por eso la nota va en una tabla aparte,
`notas_unidad`, con RLS `puede_operar` (propietario de la cuenta y
administrador). **Verificado con la cuenta `+propietario`**, con una nota en
02A del Edificio Gustavo, en una transacción deshecha: no la ve (0 filas), no
la puede escribir (RLS), no puede vaciar la tabla (sin TRUNCATE), su fila de
`unidades` no la trae, y `mis_unidades()` y `saldos_actuales` tampoco. `anon`:
«permission denied». Ninguna pantalla de /mi ni el recibo leen la tabla
(revisado en el código).

**7. Pregunta para Gustavo (garita):** con «recibe corte = No» la persona deja
de recibir **el recibo**, pero **los avisos de visita** de la garita le siguen
llegando (`garita_avisar()` le escribe a todos los de la unidad con correo).
¿Está bien así?

**Lo que no se pudo probar acá:** las pantallas, en el navegador (no hay
claves de las cuentas de prueba en la máquina). Va en la lista de Gustavo
(D41–D52 y G1–G10).

**Segunda revisión de Nicolás (26-oct).** M4 y su rollback, **aprobados**:
van en el commit. Decisiones: el menta, con la propuesta (hecho, caso 77);
caso 76, aprobado; «Descartar» recuerda los recibos (hecho, caso 78).
`tsc`, `lint` y `build` en verde.

- **Decisión para Gustavo: el verde de «Puede pasar»** en la garita. Ahora es
  #15803D en los dos temas, con letra blanca **5,02:1**. El anterior del tema
  oscuro (#0E9C86) daba 3,43:1, debajo del mínimo. Si prefiere uno más oscuro,
  #166534 da 7,13:1.
- **a. Los enlaces de Accesos** (invitación de residente y mensaje para el
  vigilante). **Resuelto el 26-oct, sin commit:** Nicolás confirmó que
  `NEXT_PUBLIC_SITE_URL` está solo en Production y aprobó el punto 2. Va en
  una función aparte, `urlParaCompartir()` (`lib/url-sitio.ts`), y **no** en
  `baseDelSitio()`. El motivo: los correos de Entrar tienen que volver al
  mismo origen desde el que se pidieron, por la cookie PKCE del canje de
  `/auth/confirmar`. Solo la usa Accesos. El comentario de `Accesos.tsx`
  quedó corregido. Falta confirmar en Vercel que esté marcada la opción
  «Automatically expose System Environment Variables». Lo que sigue es el
  análisis original. Los arma
  `urlDelSitio()` (`lib/url-sitio.ts`), que toma, en este orden:
  1. `NEXT_PUBLIC_SITE_URL`, si está definida. Por diseño se define **solo en
     Production** de Vercel, con `https://vecitap.com`;
  2. si no, la dirección que el navegador tiene abierta (`window.location`);
  3. si no, `NEXT_PUBLIC_VERCEL_URL` (en el servidor), y por último localhost.

  **Entonces, en un Preview el enlace debería ser el del propio Preview.** Solo
  apunta a vecitap.com si `NEXT_PUBLIC_SITE_URL` también está marcada para
  «Preview» en Vercel (Settings → Environment Variables). Desde acá no se
  puede ver: no hay acceso a Vercel en esta máquina. Además, el comentario de
  `components/admin/Accesos.tsx` dice lo contrario («tiene que llevar el
  dominio público aunque quien lo copie esté mirando un Preview»): quedó de
  antes y no coincide con lo que hace el código. Un riesgo más chico: si se
  copia desde la dirección de un deploy en particular (`…-abc123….vercel.app`)
  y no desde la de la rama, el enlace queda en ese deploy aunque después haya
  otro. **Propuesta:**
  1. Revisar en Vercel que `NEXT_PUBLIC_SITE_URL` esté marcada **solo** en
     «Production». Si también está en «Preview», desmarcarla ahí. No toca
     producción.
  2. En `baseDelSitio()`, entre el paso 1 y el 2, usar
     `NEXT_PUBLIC_VERCEL_BRANCH_URL` (la variable de sistema de Vercel con la
     dirección fija de la rama, la misma para cada deploy de `dev`) cuando
     `NEXT_PUBLIC_VERCEL_ENV === "preview"`. En producción no cambia nada:
     el paso 1 manda antes.
  3. Corregir el comentario de `Accesos.tsx`.
- **b. `types/supabase.ts`, regenerado** desde vecitap-pruebas (con la
  herramienta de Supabase, no a mano). Frente al archivo del último commit
  cambia:
  - **`notas_unidad`** (nueva). Trae una relación más que la que había
    escrito a mano: además de `unidades`, la que Supabase detecta con la vista
    `saldos_actuales` por `unidad_id`;
  - **`PostgrestVersion`**: «14.5» → «14.17» (la versión del servidor de
    pruebas; solo la usa `supabase-js` para los tipos);
  - **`importar_unidades`**: **la firma no cambia** (`p_edificio`, `p_filas`,
    `p_personas` → `Json`); solo se movió de lugar (orden alfabético);
  - **`reemplazar_inquilino` y `reemplazar_propietario`**: cambian de orden
    entre sí; las dos firmas son idénticas.

  Nada más. El archivo conserva el formato que tenía (BOM y CRLF), así que el
  diff es solo eso.

### Para el documento de Gustavo: «Ronda 6 del tramo 2»

Lo que Gustavo prueba en el Preview de `dev` después de la ronda 5. El detalle
de cada prueba (qué hacer y qué tiene que pasar) está en la lista de abajo,
con su número. Los archivos están en
`C:\Users\Nicolas\Downloads\planillas-ronda5\` (Nicolás se los pasa).

**Antes de empezar:** crear un edificio nuevo, **«Edificio Ronda 6»**, en la
administradora de pruebas de Gustavo. Sin unidades y sin meses cerrados. El
«Edificio Prueba Carga» ya tiene las cargas de la ronda 5 y no sirve para
repetirlas.

**Qué se repite y por qué.** La regla de personas cambió (un dato en común
con otro nombre ya no tiene «Sí» por omisión), las preguntas son de una
línea, la tabla se llama «Lo que dice su archivo» y la nota se guarda. Por
eso se repiten, en el edificio nuevo, las de «Cargar datos» que ya hizo.
**D5, D8 y D10 no hace falta repetirlas: D33–D35 hacen lo mismo con la
plantilla llena, y dan los mismos números.** D21 pasa a ser D48.

Los valores de D12, D17–D20, D22 y D23 son los de su fila. Lo que cambia por
estar en un edificio nuevo, con las fichas que dejó la ronda 5, se dice en la
columna «Ojo».

| Orden | Prueba | Nueva o repetida | Dónde | Archivo | Ojo |
|---|---|---|---|---|---|
| 1 | D31 | nueva | cualquier edificio | se descarga desde la app (compararla con `Vecitap-plantilla-carga.xlsx`) | |
| 2 | D32 | nueva | Edificio Ronda 6 | `Vecitap-plantilla-carga.xlsx` | |
| 3 | D17 | repetida | Edificio Ronda 6, **antes** de cargar nada | `pegado-5-filas.txt` | Descartar al terminar |
| 4 | D33, D34, D47 | nuevas | Edificio Ronda 6 | `Vecitap-plantilla-llena.xlsx` | |
| 5 | D35 | nueva (en lugar de D10) | Edificio Ronda 6 | `Vecitap-plantilla-llena.xlsx` | Completa el correo de respaldo de 4 fichas del Edificio Gustavo |
| 6 | D12 | repetida | Edificio Ronda 6 | `piloto-orga-anonimo.csv` | En «Personas para revisar» aparecen las 13 preguntas, sin frenar nada: las 53 unidades se omiten |
| 7 | D18 | repetida | Edificio Ronda 6 | `piloto-orga-anonimo-repetido.csv` | |
| 8 | D19 | repetida | Edificio Ronda 6 | `piloto-orga-anonimo.csv` | Volver a activar 12D al terminar |
| 9 | D22 | repetida | Edificio Ronda 6 | `piloto-orga-anonimo-paga.csv` | «Inquilino Prueba» ya existe desde la ronda 5 sin datos en común: aparece además «se llama igual que una persona que ya está en la administradora» (por omisión, ficha nueva) |
| 10 | D36, D37 | nuevas | Edificio Ronda 6 | `Vecitap-plantilla-casos.xlsx` | |
| 11 | D38 | nueva | Edificio Ronda 6 | `Vecitap-plantilla-casos-cambios.xlsx` | |
| 12 | D45 | nueva | Edificio Ronda 6 | `pegado-sn-y.txt` | |
| 13 | D50 | nueva | Edificio Ronda 6 (cualquier ficha) | ninguno (se escribe a mano) | |
| 14 | D23 | repetida | Edificio Ronda 6 | `piloto-mismo-telefono.csv` y `pegado-mismo-telefono-ficha.txt` | Ana, Beto y Carla ya existen desde la ronda 5: el archivo da «2 unidades nuevas · 0 personas nuevas · 2 ya existían», con la pregunta de 88B en una línea y sin respuesta; lo pegado usa la ficha de Carla sin preguntar (mismo nombre) |
| 15 | D20 | repetida | Edificio Ronda 6 | `pegado-empresa.txt` | La empresa ya existe: usa su ficha (sin tratamiento) y no crea otra. Ámbar «no trae saldo de condominio: se carga en 0» |
| 16 | D48 | nueva (en lugar de D21) | Edificio Ronda 6 | `pegado-cuenta-de-prueba.txt` | Descartar al terminar |
| 17 | D51 | nueva | Edificio Ronda 6 | ninguno | Cierra un mes de prueba en el edificio nuevo, lo reabre y lo descarta |
| 18 | D40 | nueva | Edificio Ronda 6 | `piloto-orga-anonimo.xlsx` y `pegado-5-filas.txt` | Descartar al terminar |
| 19 | D46 | nueva | **Edificio Prueba Carga** | `piloto-orga-anonimo-D13.csv` | Descartar al terminar |
| 20 | D39, D41, D42, D43, D52 | nuevas | Edificio Gustavo (o cualquiera) | ninguno | D43 y D52, en el tema claro y en el oscuro |
| 21 | D44 | nueva | Edificio Gustavo | ninguno | **No reabrir**: solo leer la confirmación y cancelar |
| 22 | D49 | nueva | Edificio Gustavo (02A) y perfil Propietario | ninguno | Borrar la nota al terminar |
| 23 | G1–G10 | nuevas | Edificio Gustavo (garita activa desde el 26-oct) y Residencias Sintéticas (G1) | ninguno | G6 crea la cuenta de vigilante, con los pasos en la fila. Antes, leer «Los enlaces de Accesos» (punto a de la segunda revisión, arriba) |

**Preguntas para Gustavo en el mismo documento:**

1. La cédula entra en la regla de personas (agregado nuestro): ¿le sirve, o en
   sus planillas una cédula se repite entre personas distintas?
2. Con «recibe corte = No» la persona deja de recibir el recibo, pero los
   avisos de visita de la garita le siguen llegando. ¿Está bien así?
3. El verde de «Puede pasar» en la garita: #15803D (5,02:1 con la letra
   blanca), ¿o uno más oscuro, #166534 (7,13:1)?

### Lista de pruebas — ronda 5 (Preview de `dev`)

Perfil **Admin** (`+admin`), salvo donde se indica. **Desde el 26-oct** «Cierre del mes» se llama **«Gastos del mes»** y «Pagos», **«Pagos recibidos»** (caso 70): la lista ya usa los nombres nuevos. Archivos: en
`C:\Users\Nicolas\Downloads\planillas-ronda5\` (Nicolás se los pasa a
Gustavo); cada prueba dice cuál usa. Los valores esperados salen de la
corrida del 25-oct contra los datos de pruebas de la administradora de
Gustavo.

**D1–D9 se pueden hacer ya. D10 y las siguientes van después de que Gustavo
cierre la ronda 4:** D10 escribe en fichas que también usa el Edificio
Gustavo.

| # | Qué hacer | Qué tiene que pasar |
|---|---|---|
| D1 | Propietarios | El botón dice **«Cargar datos»**. Ya no hay «Importar unidades». «Cargar saldos» sigue igual |
| D2 | Crear un edificio nuevo, **«Edificio Prueba Carga»** → Propietarios → Cargar datos → subir `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.csv` | «Los encabezados están en la fila 1». «1. Qué es cada columna», 7 columnas, cada una «por el encabezado «…»»: CODIGO → Código de la unidad, ALICUOTA → Alícuota %, SALDO INICIAL → Saldo inicial, PROPIETARIO → Propietario, TELEFONO → Teléfono del propietario, CORREO → Correo del propietario, Correo 2 → Correo de respaldo |
| D3 | Descartar → subir `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.xlsx`; después, lo mismo con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo-numeros.xlsx` | Las mismas 7 columnas y **la misma previa** que con el CSV, número por número (en el segundo, los montos vienen como números de Excel) |
| D4 | (con el CSV de D2) Cambiar una columna a «No usar esta columna» y volver | La previa cambia al momento. Si se quita el código: aviso rojo «Falta la columna del código», y la previa desaparece |
| D5 | (con el CSV de D2) Mirar «2. Qué va a pasar» y «Filas que no se cargan». **Regla del 25-oct por la noche: repetir en un edificio nuevo** («Edificio Prueba Carga 2») | **«53 unidades nuevas» · «1 no se cargan» · «12 con observaciones» · «0 personas nuevas · 36 ya existían»** (todas las personas ya están en la administradora después de D10). El botón está **gris** y al lado dice «Faltan 10 respuestas en «Personas para revisar» (las marcadas en ámbar)». «54 filas leídas… sumarían **99,99993 %**», y un aviso **azul** «Las alícuotas van a sumar 99,99993 %… dentro de la tolerancia del cierre (0,01): el mes se puede cerrar». «Fila 55 · Estacionamiento: no tiene alícuota», con la casilla «Cargarla como estacionamiento con alícuota 0»: marcarla → 54 nuevas y 13 con observaciones; desmarcarla. *(Antes del 25-oct por la noche: 1 persona nueva · 28 ya existían, 14 con observaciones, faltaban 2 respuestas.)* |
| D6 | (CSV de D2) En la previa, filas 10C, 10D, 12C, 12D | Teléfono en ámbar: en 10C y 10D «trae texto además del número: se guarda tal cual, revíselo»; en 12C y 12D «no parece un teléfono de Venezuela: se guarda tal cual». **No desaparece** |
| D7 | (CSV de D2) Fila 02A; después, PB. L-B o 04B | 02A: «Boso. Tumegotef… figura en 6 filas (02A, 02B, 02C, 02D, 08C, 08D): se registra una sola vez» (es la única persona nueva). PB. L-B / 04B: «el propietario ya está en la administradora: se usa la ficha de Sr. …», y en PB. L-B, además, «correo de respaldo: se completa con …» |
| D8 | (CSV de D2, en el edificio nuevo de D5) «Personas para revisar» | **13 preguntas**. **10** «tiene el mismo correo (o teléfono) que…», **las 10 sin respuesta por omisión, en ámbar** («Elija una opción»; «Esta no tiene respuesta por omisión…»): 03D, 05C, 05D, 06A, 07B, 09A, 09B, 11C, 12C y 12D. Cada una nombra a cada persona una vez con todos sus datos y filas (03D: «el mismo correo y teléfono que «Vonepomecen Tolip F, c.a.» (filas 12, 13: 03A, 03B)»; 11C: «el mismo correo que «Fiban…» (fila 19, 04D) y el mismo teléfono que «Lozaf Cagigorefi» (filas 44, 45: 11A, 11B)»). 05C, 05D y 11C además muestran los dos correos y a dónde irían los recibos con «Sí». **3** «se llama igual que… pero no comparten correo, teléfono ni cédula» (03A/04A, 05C/06C y 05C/06D; por omisión «Son personas distintas»). **Ninguna** contra la administradora: cada fila tiene una ficha con su mismo nombre, y esa se usa; las fichas de otro nombre que comparten el dato se nombran en la fila, sin ámbar («también comparte datos con…: es otra persona…, esa ficha no se usa»). En la previa, **12 filas en ámbar**: las 10 con «falta elegir en «Personas para revisar» si es la misma persona…», y 10C y 10D por el teléfono. *(Antes del 25-oct por la noche: 14 preguntas, 8 con «Sí» por omisión.)* |
| D9 | (CSV de D2) Columna «Tipo» de la previa | PB. L-B y Mz. L-B: **Local** («deducido del código»). Sótano queda Apartamento. Se puede cambiar el tipo de cualquier fila |
| D10 | (En el edificio nuevo de D5.) Con el CSV de D2: en las **10** preguntas en ámbar elegir **«No, son personas distintas»** (el botón se habilita con la última); el resto, por omisión → «Cargar 53 unidades» → leer la confirmación → «Sí, cargar» | Confirmación: «Se crean 53 unidades. Se registran 0 personas nuevas y se usan 36 fichas que ya existían. 1 filas no se cargan…». Resultado: **«Datos cargados: 53 unidades nuevas. 0 personas nuevas, 4 fichas existentes completadas.»** En Propietarios están las 53, cada una con la ficha de su mismo nombre. **Ojo: completa el correo de respaldo de 4 fichas del Edificio Gustavo** (03D «Beganu», 07B «Bumo», 09B «Fomicu», 11A «Lozaf»), y eso queda después de borrar el edificio. D33–D35 hacen lo mismo con la plantilla: **basta una de las dos**. *(La corrida anterior, ya hecha: 53 unidades, 1 persona nueva, 16 fichas completadas.)* |
| D11 | Fichas de **PB. L-B**, **10C** y **02A**; después, perfil **Propietario** (`+propietario`) → /mi | PB. L-B: tipo **Local**, propietario «Sr. Firumib Fomor Minisasuf c.a.» (ficha que ya existía) con el «Correo de respaldo» completado. 10C: teléfono completo, «04245551666 Filobe ligozan». 02A: «Sr. Boso. Tumegotef…», con correo de respaldo. 05C: propietario «Sr. Livofesupi Sonopu», correo `delivered+risafarag64@resend.dev` (no el de «Bumagi…»). /mi del Propietario: **igual que antes de D10** (C23 de la ronda 4); no aparece el Edificio Prueba Carga |
| D12 | Cargar datos **otra vez** con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.csv` | «53 ya existen y se omiten» · «1 no se cargan» · «4 con observaciones» (los teléfonos). No aparece «Unidades que ya existen» (no hay nada que cambiar). El botón dice «Cargar 0 unidades» y está gris |
| D13 | Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo-D13.csv` | «Unidades que ya existen»: 03C «alícuota 1,63352 → 1,70000» y 04B «alícuota 1,58434 → 1,60000». En la previa, 04B en ámbar: «el archivo trae otro propietario («Otro Dueño Prueba»; la ficha tiene «Sr. Mefaz Detap Betopod Padul»): no se cambia desde aquí, cámbielo desde la ficha». Marcar «Actualizar» en las dos → aviso **ámbar** «Las alícuotas van a sumar 100,08207 %, no 100 %», y la confirmación lo repite (la carga **no** se bloquea) → «Cargar 2 unidades» → «0 unidades nuevas, 2 actualizadas». Fichas: 03C con 1,70000; 04B con 1,60000 y el propietario **sigue siendo** Mefaz. «Otro Dueño Prueba» no aparece en ningún lado. **Después, devolver** 03C a 1,63352 y 04B a 1,58434 desde sus fichas |
| D14 | En **Edificio Gustavo** (tiene meses cerrados) → Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.csv` | Aviso «El saldo no se va a cargar». «53 ya existen y se omiten», 1 no se carga. «Unidades que ya existen»: 17, casi todas «propietario: correo de respaldo: se completa con …», y PB. L-B y Mz. L-B «tipo Apartamento → Local». En 25 filas, sin ámbar: «ya tiene como propietario a «Sr. …» (otra ficha con el mismo nombre): se deja como está». **No cargar** |
| D15 | Ficha de cualquier unidad → cambiar «Tipo de unidad» y «Correo de respaldo» → Guardar → recargar | Quedan guardados |
| D16 | Nueva unidad | Tiene «Tipo de unidad» |
| D17 | **En otro edificio nuevo** (o antes de D10, en Edificio Prueba Carga): Cargar datos → «O pegue las filas desde Excel» → pegar el contenido de `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-5-filas.txt` (o copiar de Excel el encabezado y las 5 primeras filas) → «Leer lo pegado» | Las mismas 7 columnas. «5 unidades nuevas», «0 personas nuevas · 4 ya existían», y el aviso **ámbar** «Las alícuotas van a sumar 22,50003 %, no 100 %». «Firumib, Fomor Minisasuf, c.a.» entero: las comas no parten la fila. Descartar |
| D18 | En Edificio Prueba Carga → Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo-repetido.csv` | En «Filas que no se cargan», **las dos**: «Fila 12 · 03A» y «Fila 56 · 03A», con «el código se repite en el archivo (filas 12, 56): no se carga ninguna de esas filas. Corrija el archivo y vuelva a subirlo». «52 ya existen y se omiten · 3 no se cargan». Descartar |
| D19 | Ficha de **12D** → desmarcar «Unidad activa» → Guardar → Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.csv` | «Fila 51 · 12D: el código es de la unidad 12D, que está dada de baja: reactívela desde su ficha si vuelve a usarse». «52 ya existen y se omiten · 2 no se cargan». Descartar y volver a marcar 12D como activa |
| D20 | Cargar datos → pegar el contenido de `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-empresa.txt` → «Leer lo pegado» → «Cargar 1 unidad» → «Sí, cargar» | En Propietarios, 99Z: «Inversiones Prueba Carga, C.A.», **sin «Sr.»**. En su ficha, Tratamiento «sin tratamiento». Cambiarle el teléfono → Guardar → recargar: **sigue sin tratamiento** |
| D21 | Cargar datos → pegar el contenido de `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-cuenta-de-prueba.txt` → «Leer lo pegado». Después: elegir **«Es otra persona: ficha nueva»** → «Cargar 1 unidad» → «Sí, cargar» → perfil **Propietario** (`+propietario`) → /mi | **Regla del 25-oct por la noche:** 77X en ámbar «falta elegir en «Personas para revisar»…», y la pregunta **sin respuesta por omisión**: ««Otro Nombre Prueba» (fila 2, 77X) comparte datos con fichas que ya están en la administradora: el correo de Sr. Boso. Tumegotef… (…)…», con una opción por cada ficha de Boso (con su correo) y «Es otra persona: ficha nueva». Botón gris hasta elegir. Con «ficha nueva»: «1 personas nuevas», 77X con «Otro Nombre Prueba». /mi del Propietario: **no aparece 77X ni el edificio**. (Vincular una unidad a una ficha no da acceso: el acceso es por Accesos.) *(Antes: se usaba la ficha de Boso sin preguntar, con un aviso ámbar.)* |
| D22 | Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo-paga.csv` | Columnas: además de las 7, INQUILINO → Inquilino y QUIEN PAGA → Quién paga. «Unidades que ya existen»: 06B «se registra el inquilino: Inquilino Prueba · **quién paga Propietario → Inquilino**». Marcar «Actualizar» en 06B → «Cargar 1 unidad» → «0 unidades nuevas, 1 actualizadas. 1 personas nuevas». Ficha de 06B: inquilino «Inquilino Prueba», y paga el inquilino |
| D23 | En Edificio Prueba Carga → Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-mismo-telefono.csv`. Después, Cargar datos → pegar el contenido de `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-mismo-telefono-ficha.txt` → «Leer lo pegado» | **Archivo:** «2 unidades nuevas». En «Personas para revisar», en ámbar y **sin respuesta**: «Fila 3 (88B): «Beto Prueba Telefono» tiene el mismo teléfono que «Ana Prueba Telefono» (fila 2, 88A)… Los correos son distintos: esta fila trae delivered+beto-telefono@resend.dev y «Ana…» trae delivered+ana-telefono@resend.dev. Si contesta «Sí», los recibos y avisos de 88B van a ir a delivered+ana-telefono@resend.dev». 88B en ámbar. Botón gris, «Falta 1 respuesta…». Elegir «No» → se habilita → «Cargar 2 unidades» → «2 personas nuevas». Fichas: 88A con el correo de Ana, 88B con el de Beto. **Pegado:** 88C en ámbar y la pregunta **sin respuesta**: ««Carla Prueba Telefono» (fila 2, 88C) tiene el teléfono de Sr. Ana Prueba Telefono (88A), pero otro correo: el archivo trae delivered+carla-telefono@resend.dev y la ficha delivered+ana-telefono@resend.dev…», con tres opciones: la ficha de Ana, la de Beto (cada una con su correo) y «Es otra persona: ficha nueva». Botón gris hasta elegir. Elegir «ficha nueva» → «Cargar 1 unidad» → «1 personas nuevas»; 88C con el correo de Carla. (Si en el archivo se contesta «Sí», 88B quedaría con la ficha de Ana y el correo de Beto como respaldo: no cargar así) |
| D24 | **Ajustes del 25-oct.** Propietarios → Nueva unidad → escribir en «Saldo inicial de condominio» `1234.56` y pasar al campo siguiente; lo mismo con `1234,56` y con `12,3,4`. Después: ficha de una unidad → saldo inicial; Gastos del mes → presupuesto y tasa; Cobros → monto de un cobro; Pagos recibidos → monto; perfil Propietario → Reportar un pago → monto | Al salir del campo se ve **«1.234,56»** en los dos primeros casos. `12,3,4` queda como está, y al guardar aparece el aviso de siempre («…no se entiende. Use coma para los decimales…»). En todos los demás campos de monto, igual: al salir se ve con punto de miles y coma decimal. Alícuota, mora y tolerancia no cambian (no son montos) |
| D25 | Perfil **Propietario** (`+propietario`) → unidad **02D** del Edificio Gustavo → «Reportar un pago». Después, la **02A** | 02D: arriba, en verde oliva, **«Este mes no tiene que pagar: tiene $ 35,12 a favor»**, y debajo el formulario completo: se puede reportar igual. 02A (debe): no aparece el aviso. El monto es el mismo que dice «Mi recibo» de 02D como «Saldo a favor» |
| D26 | Con la app **instalada en el teléfono**: Propietario → Mi recibo → Imprimir. Después, Admin → Cortes → imprimir un recibo | «← Volver» e «Imprimir o guardar PDF» a tamaño normal de teléfono (letra como la de la app, alto de un dedo); la hoja se ve reducida, entera de ancho, sin tener que moverla de lado. «← Volver» vuelve a la app. Imprimir: el papel sale igual que antes |
| D27 | Admin → Pagos recibidos → Registrar un pago → tocar el campo «Fecha del pago» (en cualquier parte, no solo el iconito). Probarlo en el tema claro y en el oscuro, y en el teléfono. Lo mismo en Propietario → Reportar un pago | Se abre el **calendario del navegador**. En el oscuro, el calendario y el iconito se ven oscuros, con el iconito visible. Los días después de hoy no se pueden elegir. Si se escribe a mano una fecha futura y se guarda: Admin dice «La fecha del pago no puede ser futura.»; el residente, lo mismo debajo del campo |
| D28 | En **Edificio Prueba Carga** (53 unidades; 54 si en D5 se cargó el Estacionamiento) → Gastos del mes → con un gasto o presupuesto cargado, bajar dentro de «Cómo se reparte» | El **encabezado** (UNIDAD, ALÍCUOTA, CONDOMINIO… TOTAL DEL RECIBO) queda fijo arriba de la caja mientras bajan las filas, con fondo, sin que las filas se vean por detrás. Lo mismo en la previa de «Cargar datos» |
| D29 | Mirar saldos a favor en el tema **claro** y en el **oscuro**: Propietarios (filtro «A favor»), la ficha de 02D, Inicio («Saldos a favor»), el mapa del edificio, Gastos del mes («A favor»); y en el Propietario, la tarjeta y el recibo de 02D | Todo lo que dice «a favor» va en **verde oliva** (claro #4D7C0F, oscuro #84CC16), distinto del verde de «al día». En el mapa del edificio, 02D, 06C y 06D tienen su propio color, y el punto «con saldo a favor» de la leyenda también |
| D30 | Cobros → Agregar un cobro → cambiar «Cómo se calcula» entre «% de lo que paga de condominio», «Un monto igual a cada unidad» y «Presupuesto del mes × alícuota». Mirar también el título de la columna en la tabla | El título del campo cambia: «Porcentaje %» / «Monto $» / «Monto $» con «No se usa: sale del mes». En la tabla: «Monto $» si ningún cobro es un porcentaje; si hay de los dos tipos, «Monto $ o porcentaje %» y cada celda con su «$» o «%» debajo |
| D31 | **Plantilla oficial (25-oct, noche).** Propietarios → Cargar datos → «Descargar plantilla» | Se baja `Vecitap-plantilla-carga.xlsx`, igual al de Gustavo: hojas «Léame primero», «Unidades» (vacía, columnas azules y grises, listas desplegables) y «Ejemplo». Lo mismo en el teléfono |
| D32 | Subir esa plantilla sin llenarla (o `C:\Users\Nicolas\Downloads\planillas-ronda5\Vecitap-plantilla-carga.xlsx`) | Aviso rojo: «La hoja «Unidades» está vacía: no se cargó nada. Llénela con una fila por unidad (la hoja «Ejemplo» solo muestra cómo) y vuelva a subir el archivo.» No aparece ninguna previa: los datos de «Ejemplo» **no** se cargan |
| D33 | Crear un edificio nuevo, **«Edificio Plantilla»** (o usar el de D5 si no se cargó) → Cargar datos → subir `C:\Users\Nicolas\Downloads\planillas-ronda5\Vecitap-plantilla-llena.xlsx` | «Los encabezados están en la fila 1 de la hoja «Unidades» de Vecitap-plantilla-llena.xlsx». **Las 21 columnas** por el encabezado: CODIGO → Código, TIPO → Tipo de unidad, ALICUOTA % → Alícuota %, SALDO CONDOMINIO $ → Saldo inicial, SALDO ADMINISTRACION $ → Saldo de administración, QUIEN PAGA → Quién paga, PROPIETARIO TRATAMIENTO / NOMBRE / CEDULA O RIF / TELEFONO / CORREO / CORREO RESPALDO / RECIBE CORTE → Tratamiento del propietario / Propietario / Cédula o RIF del propietario / Teléfono / Correo / Correo de respaldo / El propietario recibe el corte, y lo mismo para INQUILINO. **NOTA → «Nota de la unidad»** (desde el 26-oct; antes «No usar esta columna»). No hay aviso de columnas que faltan |
| D34 | (con el archivo de D33) «2. Qué va a pasar», «Personas para revisar» y la previa | **Lo mismo que D5 y D8 con el CSV**, número por número: 53 nuevas, 1 no se carga (Estacionamiento), 12 con observaciones, 0 personas nuevas · 36 ya existían, 10 preguntas sin respuesta por omisión y «Faltan 10 respuestas». En la previa, PB. L-B y Mz. L-B con tipo **Local** (de la columna TIPO) y la columna «Quién paga» en «Propietario» |
| D35 | En las 10 preguntas en ámbar, «No, son personas distintas» → «Cargar 53 unidades» → «Sí, cargar» | Igual que D10: «53 unidades nuevas. 0 personas nuevas, 4 fichas existentes completadas.» (las mismas 4 fichas del Edificio Gustavo que en D10). **Saltar si ya se hizo D10** |
| D36 | En el mismo edificio → Cargar datos → subir `C:\Users\Nicolas\Downloads\planillas-ronda5\Vecitap-plantilla-casos.xlsx` (12 unidades inventadas, P01–P12) | «12 unidades nuevas» · «6 con observaciones» · «14 personas nuevas». Botón gris, «Faltan 2 respuestas». En la previa: **P01** «Sres.», cédula J-30000001-1, saldo de administración $ 25,00; **P02** «Sin tratamiento»; **P03** tratamiento vacío; **P04** «Pedro… figura en 2 filas (P04, P05): se registra una sola vez» (la cédula escrita «V-11.111.111» y «v11111111» es la misma); **P06** y **P07** en ámbar «falta elegir…»; **P08** la propietaria con «recibe corte» No, el inquilino «Tomás» con su cédula, correo de respaldo y «recibe corte» Sí; **P09** en ámbar «paga el inquilino, pero no hay correo del inquilino…»; **P10** en ámbar «nadie de esta unidad recibe el corte…»; **P11** en ámbar «no trae saldo de condominio: se carga en 0» y «falta el correo del propietario…»; **P12** en ámbar el tipo «Bodega», el tratamiento «Srta.» («no está en la lista: se carga sin tratamiento») y «Tal vez» en recibe corte («tiene que decir Sí o No»). En P01, P03, P05 y P08, la columna «Nota de la unidad» con su texto. En «Personas para revisar», dos líneas sin nada marcado: «¿Es la misma persona? Archivo: «Luisa Prueba Plantilla» (P06) · Archivo: «Pedro Prueba Plantilla» (P04, P05) [Sí] [No]», con «Con «Sí», los recibos de P06 van a …pl-pedro…» debajo; y «¿Es la misma persona? Archivo: «Pedro Prueba Plantilla» (P07) · Archivo: «Pedro Prueba Plantilla» (P04, P05) [Sí] [No]» |
| D37 | En P06 y P07, «No, son personas distintas» → «Cargar 12 unidades» → «Sí, cargar». Después, las fichas de P01, P02, P03, P04, P06, P08 y P12 | «12 unidades nuevas. 14 personas nuevas.» Fichas: **P01** «Sres. Comercial Prueba Plantilla, C.A.» (el tratamiento del archivo manda aunque sea una empresa), cédula J-30000001-1, saldo inicial de administración 25,00; **P02** «Inversiones…, C.A.» **sin tratamiento**; **P03** «Junta Prueba Plantilla» sin tratamiento (no traía, y es una junta); **P04** «Ing. Pedro…», cédula «V-11.111.111», y **P05 con la misma ficha**; **P06** «Lic. Luisa…»; **P08** saldo de administración 5,00, paga el inquilino, la propietaria **sin** la marca de recibir el corte y el inquilino con ella, y el correo de respaldo del inquilino; **P12** «Ana Prueba Plantilla» **sin tratamiento** (el «Srta.» no está en la lista). El resultado dice además «4 notas guardadas (solo las ve la administración)», y en las fichas de P01, P03, P05 y P08, «Nota (solo la ve la administración)» con su texto. En la ficha, la lista de tratamientos tiene Sr., Sra., Sres., Dr., Dra., Ing., Lic. y Sin tratamiento. (Cortes solo se puede mirar después de cerrar un mes: ahí, el recibo de P08 iría solo al inquilino y el de P10 a nadie) |
| D38 | Cargar datos → subir `C:\Users\Nicolas\Downloads\planillas-ronda5\Vecitap-plantilla-casos-cambios.xlsx` | «12 ya existen y se omiten». En «Unidades que ya existen»: **P01** «saldo de administración $ 25,00 → $ 30,00»; **P03** «nota «Saldo negativo = a favor» → «Saldo negativo = a favor (revisado)»»; **P08** «propietario recibe el corte: No → Sí · inquilino recibe el corte: Sí → No». Nada más cambia (no aparece «otro propietario» en ninguna). Marcar «Actualizar» en las tres → «Cargar 3 unidades» → «0 unidades nuevas, 3 actualizadas… Se cambió «recibe el corte» en 2. 1 nota guardada…» Fichas: P01 con 30,00; P03 con la nota nueva; P08 con la propietaria recibiendo el corte y el inquilino no |
| D39 | Propietarios → Nueva unidad → «Tratamiento»; ficha de cualquier unidad → «Tratamiento» | La lista: Sr., Sra., Sres., Dr., Dra., Ing., Lic., **Sin tratamiento** (con mayúscula). Guardar una con «Ing.» → recargar → sigue «Ing.» |
| D40 | Cargar datos con los archivos de siempre: `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo.xlsx` (una sola hoja, sin «Unidades») y lo pegado de D17 | Se leen como antes (la primera hoja con encabezados; lo pegado igual). Sin columnas de la plantilla, aparece un aviso ámbar arriba: «Faltan columnas que la plantilla pide: «Correo del propietario»…» solo si falta alguna de las cinco (en estos archivos no falta ninguna) |
| D41 | **Cierre de la ronda 5 (26-oct).** Mirar el menú de Admin, en la computadora y en el teléfono | En este orden: Inicio · Propietarios · **Pagos recibidos** · **Gastos del mes** · Cortes de cuenta · Estadísticas · Accesos · Cobros (al final). Cada sección abre lo mismo que antes. En Inicio, si falta el presupuesto: «…en «Gastos del mes» antes de cerrar» |
| D42 | Pagos recibidos | Arriba, **«Movimientos registrados»**, con el título más grande y una franja naranja arriba. Debajo, los botones Registrar · Conciliar con el banco · Exoneraciones, con «Registrar un pago» abierto y visible. Registrar un pago de prueba → aparece arriba, en «Movimientos registrados» |
| D43 | Tema **claro** y **oscuro**: Propietarios (filtros «A favor» y «Al día»), la ficha de 02D y la de una unidad al día, Inicio, el mapa del edificio; perfil Propietario → 02D y 02A | «A favor» en verde (#15803D en el claro, #84CC16 en el oscuro). **«Al día», en gris** (etiqueta gris, número en el color del texto), ya no en menta: en el mapa, las unidades al día con borde gris y su punto gris en la leyenda. **No queda menta en ninguna parte** |
| D44 | Edificio Gustavo → Gastos del mes → «Reabrir Octubre 2026» | La confirmación empieza con **«Este mes ya emitió 53 recibos. ¿Seguro?»** y sigue con lo que borra. Elegir **«No» / cancelar: no reabrir** (el mes tiene los recibos de las pruebas) |
| D45 | En un edificio de prueba (el de D33) → Cargar datos → pegar el contenido de `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-sn-y.txt` → «Leer lo pegado» → «Cargar 2 unidades» | En Propietarios: 97S «Firma Prueba Plantilla, s.n.» y 97T «Prueba Plantilla & Hijos», **los dos sin «Sr.»** (el archivo no trae tratamiento y el nombre es de una firma) |
| D46 | Cargar datos con `C:\Users\Nicolas\Downloads\planillas-ronda5\piloto-orga-anonimo-D13.csv` en el **Edificio Prueba Carga** | La tabla se titula **«Lo que dice su archivo»**. En 04B, en ámbar: «el archivo trae otro propietario («Otro Dueño Prueba»): no se cambia desde aquí, cámbielo desde la ficha» y debajo, en negrita, **«Se queda: Sr. Mefaz Detap Betopod Padul»**. Descartar |
| D47 | (con el archivo de D33, o el CSV de D5, en un edificio nuevo) «Personas para revisar» | Cada pregunta es **una línea**: «¿Es la misma persona? Archivo: «Beganu, s.a.» (03D) · Archivo: «Vonepomecen Tolip F, c.a.» (03A, 03B) [Sí] [No]». Ninguna marcada. En 05C, 05D y 11C, debajo, en chico: «Con «Sí», los recibos de 05C van a …nabisipodalena98…, no a …risafarag64…». Tocar «Sí» o «No» lo marca (botón naranja) y la previa cambia; el botón de cargar se habilita con la última respuesta |
| D48 | **Prueba 18 de Gustavo, con la regla nueva:** Cargar datos → pegar `C:\Users\Nicolas\Downloads\planillas-ronda5\pegado-cuenta-de-prueba.txt` → «Leer lo pegado» | Una sola línea, **sin nada marcado**: «¿Es la misma persona? Archivo: «Otro Nombre Prueba» (77X) · Ficha: Sr. Boso. Tumegotef… [Sí] [No]» (las fichas iguales de Boso, en una). 77X en ámbar «falta elegir…» y el botón gris hasta contestar. Descartar |
| D49 | Ficha de **02A** del Edificio Gustavo → Datos → «Nota (solo la ve la administración)»: escribir «Prueba de nota, ronda 5» → Guardar → recargar. Después, perfil **Propietario** (`+propietario`) → 02A: «Mi recibo», «Imprimir», «Pagos», «Mis visitas» y el resumen de /mi | En Admin, la nota sigue ahí, con el contador «N/1000 caracteres». **En el Propietario, la nota no aparece en ninguna parte** (ni en /mi, ni en el recibo en pantalla ni impreso). Al terminar, borrar la nota (dejar el campo vacío → Guardar) |
| D50 | Ficha de cualquier unidad → «Nota…»: pegar un texto muy largo | El campo no deja pasar de 1.000 caracteres. En «Cargar datos», una NOTA más larga sale en ámbar «tiene más de 1.000 caracteres: se guardan los primeros 1.000» |
| D51 | En el edificio de D33 (con unidades cargadas): Gastos del mes → abrir un mes con tasa → cargar un gasto → «Cerrar el mes y emitir recibos» → «Reabrir» → «Descartar este mes» | Al reabrir: «Este mes ya emitió N recibos. ¿Seguro?». Al tocar «Descartar este mes», arriba en rojo: **«Este mes ya se había cerrado y emitió recibos: se reabrió el … y esos recibos se borraron…»**. «Sí, descartar» → el mes desaparece. En un mes que nunca se cerró, ese renglón no aparece |
| D52 | Guardar algo en cualquier pantalla (la ficha, Ajustes, un cobro); registrar un pago; entrar con un correo nuevo («revise su correo») | Los mensajes de éxito, en **marino sobre gris claro, con un ✓** adelante; «Guardado ✓» en gris oscuro. Ninguno en menta. En la garita (G7), «Puede pasar» en verde #15803D, con letra blanca legible |

## Ronda 4 del tramo 2 (18-oct) — bloques 1, 2 y 4 construidos; el importador va en la ronda 5

Todo en `dev`, **sin commit**. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde. Desvíos frente a `main`: casos 50 a 55 de
`docs/casos-de-uso-mejorados.md`.

Gustavo probó las rondas 2 y 3: 24 OK, 4 OK con observaciones, 1 falla menor.
Esta ronda corrige lo que salió de ahí. **El bloque 3 (importador «Cargar
datos») es la ronda 5**, por decisión de Nicolás: se empieza después de
entregar esta.

**No toca autenticación ni funciones de seguridad.** Sí agrega dos rutas que
autorizan por su cuenta (no pasan por los layouts), conviene mirarlas en la
revisión cruzada: `app/(residente)/mi/[unidadId]/recibo/papel/route.ts` y
`app/(admin)/admin/[orgId]/[edificioId]/cortes/papel/route.ts`.

### Qué se hizo

- **1.1 Montos en los campos (caso 50).** `paraCampo()` en `lib/formato.ts`:
  escribe el valor guardado como «1.234,56» **sin recortar decimales** (la
  alícuota 1,48768 queda entera), así que guardar sin tocar devuelve el mismo
  número. Ida y vuelta comprobada con 13 casos (montos, alícuotas, tasa,
  negativos, millones). Aplicado en Cobros, ficha de la unidad, Ajustes,
  Cierre del mes y la suscripción de Operador. En Cobros, el aviso se borra al
  corregir y un cobro no puede quedar sin nombre. Las cifras de solo lectura
  ya pasaban por `nf()`: se revisaron todas.
- **1.2 Saldo a favor (caso 51).** `favorQueQueda()` en `lib/recibo-papel.ts`:
  con `total = 0`, lo que sobra del a favor. Recibo en pantalla, recibo en
  papel y previa de Cierre del mes (columna «A favor» nueva).
- **1.3 Tasa del mes (caso 52).** Al leer la base se vio que `cerrar_periodo()`
  ya toma la del último día del mes si la tasa es 0: **cerrar con 0 no deja los
  bolívares en cero**. Nicolás eligió «mostrar, no fijar»: el campo queda vacío
  con la explicación y la última tasa publicada con su fecha (`tasa_atrasada()`,
  que cubre fines de semana y feriados). Además: vacío ya no guarda tasa 1 en la
  corrección, «abc» avisa, y la migración M1 (abajo).
- **1.4 Recibo impreso (caso 53).** Rutas propias, en la misma pestaña, con
  barra «Volver / Imprimir o guardar PDF» que no se imprime y hoja carta
  centrada en computadora (`paraPantalla()` en `lib/recibo-papel.ts`). La carga
  del recibo del residente pasó a `lib/residente/recibo.ts` (la usan la página y
  la ruta). El papel de Admin pasó a `lib/admin/papel-recibos.ts` (la usan la
  vista previa de Cortes y la ruta). La ruta de Admin vuelve a comprobar
  `tiene_rol` con `ROLES_ADMIN` y que el edificio sea de la organización.
  **Verificado contra `next start`:** sin sesión, las dos rutas mandan a
  Entrar (307) como el resto de /mi y /admin. Con sesión no se pudo probar en
  local (no hay claves de las cuentas de prueba en la máquina): va en la lista
  de Gustavo. El listado de cortes y el informe de asamblea siguen en ventana
  aparte, ahora con «← Cerrar».
- **1.5 Cuotas: verificado, sin cambios.** Simulado en pruebas en
  transacciones deshechas (noviembre cerrado sobre octubre, saldos fijados con
  ajustes): **1,3 cuotas → «Debe 2 cuotas»**, 1,0 → «Debe 1 cuota», 2,3 con dos
  meses cerrados → «Debe más de 2 cuotas», a favor → «Al día». En esa primera
  simulación la mora salió en 0; la explicación y la simulación con mora están
  en «Mora con el vencimiento pasado», más abajo.
- **2 Monto exacto en Bs (caso 54).** `lib/residente/monto-exacto.ts`: deuda ×
  tasa **de la fecha del pago**, redondeado hacia arriba al céntimo. Contra el
  disparador `pago_convierte` (`round(monto / tasa, 4)`): 0 fallas en 200.000
  casos al azar. La deuda es la de la unidad (`mis_unidades().saldo`), nunca
  la suma. No aparece con paga = inquilino para el propietario (la página
  sigue redirigiendo, caso 35), ni al día, ni en dólares. Papel y «Mi recibo»
  usan el mismo redondeo.
- **4 Varias administradoras (caso 55).** `resumenUnidades()` agrega
  `porEdificio` solo si hay más de una organización; con una, la pantalla no
  cambia. Sin migración: es pantalla.

### Mora con el vencimiento pasado: cuadra (simulación del 18-oct, pedida al aprobar la ronda 4)

**La regla de la base** (`cerrar_periodo()` y `saldo_unidad()`, leídas el
18-oct):

- Al cerrar cada mes, si el edificio tiene `mora_activa` y `interes_mora > 0`,
  se cobra mora sobre el **capital** que quedaba del mes anterior (lo anterior
  menos la mora ya cobrada: nunca mora sobre mora), más lo que se pagó después
  del vencimiento. Va en el recibo nuevo, junto a la cuota.
- Cada pago o ajuste se imputa **primero a la mora** y después al capital.
- En el edificio de Gustavo `mora_activa` está apagada. Por eso la primera
  simulación dio mora 0, y no por las fechas, como se había anotado.

**Simulación** (en vecitap-pruebas, en una transacción deshecha; se comprobó
que no quedó nada): el edificio de Gustavo con mora del 2 % activa, noviembre
y diciembre cerrados sobre octubre (gasto común de $ 1.000 cada mes). Al
cerrar diciembre, los recibos de octubre (vencido el 15-nov) y de noviembre
(vencido el 15-dic) ya estaban vencidos, y cada recibo trajo su mora (02A:
$ 1,97 en noviembre y $ 2,27 en diciembre). Saldos fijados con ajustes,
y lo que ve la cuenta Propietario en /mi:

| Unidad | Situación | Saldo | /mi dice | ¿Cuadra? |
|---|---|---|---|---|
| 02A | **1,3 cuotas**: diciembre entero (17,15 con su mora) + 0,3 de noviembre | $ 22,20 | **Debe 2 cuotas** | Sí |
| 02B | Exactamente 2 cuotas, con su mora | $ 36,19 | Debe 2 cuotas | Sí |
| 02C | Pagó todo menos un monto igual a la mora de diciembre | $ 2,49 | Debe 1 cuota | Sí: como el pago se imputa primero a la mora, lo pendiente es capital de diciembre, no mora (`saldo_unidad().mora` = 0) |
| 08D | Sin pagos: saldo inicial + 3 meses con mora | $ 132,62 (mora pendiente $ 4,24) | Debe más de 3 cuotas | Sí: debe más que todos sus recibos (el saldo inicial) |
| 02D | A favor | − $ 5,37 | Al día | Sí |
| A-1 (B, **un solo mes cerrado**) | **1,3 cuotas**: octubre + 0,3 de deuda anterior al sistema | $ 65,00 | **Debe más de 1 cuota** | Ver abajo |
| A-2 (B, un solo mes cerrado) | Octubre + saldo inicial de 20 | $ 70,00 | Debe más de 1 cuota | Sí |

**Lo único que no sigue la regla al pie de la letra** es 1,3 cuotas con **un
solo mes cerrado**: dice «Debe más de 1 cuota» y no «Debe 2 cuotas». No es un
error de la mora. El 0,3 que sobra no es parte de ningún recibo: es deuda de
antes del sistema (saldo inicial), y su tamaño real en cuotas no se conoce. Con
dos o más meses cerrados el mismo 1,3 da «Debe 2 cuotas».

**Ajuste propuesto (sin aplicar; decide Nicolás con Gustavo):** cuando lo que
sobra después de recorrer todos los recibos es **menos que una cuota** (menos
que el recibo más viejo), contarlo como una cuota más: A-1 diría «Debe 2
cuotas». «Más de N» quedaría solo para cuando lo que sobra es una cuota o más
(A-2: 20 de 50, diría «Debe 2 cuotas»; 08D seguiría «Debe más de 3»). Es
cambiar una comparación en `mis_cuotas()`: una migración chica con su
rollback. Sin decisión, queda como está.

**Hallazgo aparte, sin tocar:** un ajuste **negativo** (una «exoneración» con
monto menor que cero, que la pantalla de Pagos deja cargar) se suma como
**mora** en `saldo_unidad()`, porque esa resta de abonos no distingue el signo.
Lo vimos al simular: un cargo de $ 15 por ajuste apareció como «mora $ 15» en
una unidad sin mora. Solo afecta al dato «de eso, mora», no al saldo total ni
a las cuotas. Revisar en la Fase 5 si la pantalla debería exigir monto
positivo o si `saldo_unidad()` debería ignorar los ajustes negativos para la
mora. **24-oct: la pantalla no se toca** (la exoneración negativa queda); va
a la Fase 5 como pendiente de `saldo_unidad()`.

### Migración nueva — aplicada en vecitap-pruebas el 18-oct

| Migración | Verificación en pruebas |
|---|---|
| `20261018120000_periodo_cerrado_exige_tasa.sql` (M1) | Restricción `periodos_cerrado_con_tasa` validada. Poner tasa 0 a un mes cerrado → error 23514. Abrir noviembre con tasa 0 y cerrarlo (transacción deshecha) → quedó en 880,1159: el cierre sigue funcionando. Antes de aplicarla: 0 meses cerrados sin tasa en pruebas; producción no tiene ningún período (leído) |

Con su rollback en `supabase/rollbacks/`. **Producción no se tocó.**
Producción necesita, en orden: las 4 del tramo 1 (20260930120000,
20260930130000, 20260930140000, 20261005120000), las 2 de la ronda 2
(20261008120000, 20261008130000), las 2 de la ronda 3 (20261008140000,
20261008150000) y esta (20261018120000).

### Datos de prueba — «Administradora Sintética B» (vecitap-pruebas, 18-oct)

Para probar el caso 55. Todo sintético; lo único real es la dirección de
correo de prueba de Gustavo (`+propietario`), que es suya.

| Qué | id |
|---|---|
| Organización «Administradora Sintética B» (RIF J-00000000-0) | `78a5cd03-3063-4389-b37d-cc78a4a91fd9` |
| Edificio «Residencias Sintéticas» (prefijo SINB, mora 0 %) | `771c81a2-aff4-41f4-a3ab-50c29af53846` |
| Unidad A-1 (alícuota 50, saldo inicial 0) → debe $ 50,00 | `2e0f6672-3b7b-415c-adcf-85a916f785b2` |
| Unidad A-2 (alícuota 50, saldo inicial 20) → debe $ 70,00 | `7b64c093-c75f-4126-957c-700acf31690e` |
| Período Octubre 2026, cerrado (gasto común $ 100, tasa 880,1159) | `7aa33a77-4286-4577-a2ef-13e823d6ac84` |
| Persona «Propietario Sintético» (propietario de A-1 y A-2) | `1b8416e8-1e66-4c28-acbe-0645938c1395` |
| Membresía `propietario_cuenta` de la cuenta **Admin de Gustavo** | `87b924f3-d410-4a1b-9622-2c600b0d0d03` |
| Membresías `residente` (propietario) de la cuenta **Propietario de Gustavo** en A-1 y A-2 | `c8e5b4c1-f6b3-472f-a7f7-b457f96f116b`, `83575e0a-97e0-451e-8ea4-245a894d15da` |

- **La cuenta Admin de Gustavo administra también B.** La base exige que
  toda organización tenga un administrador (`membresia_ultimo_admin`) y cerrar
  el mes exige `puede_operar`. Efecto visible: en /admin ve dos
  administradoras. Sirve además para registrar un pago en B y ver bajar ese
  total solo.
- **Cómo borrarla** (en vecitap-pruebas, nunca en producción; se ensayó en una
  transacción deshecha y no queda nada: edificios, unidades, recibos,
  membresías y personas caen en cascada):

  ```sql
  delete from public.organizaciones
   where id = '78a5cd03-3063-4389-b37d-cc78a4a91fd9'
     and nombre = 'Administradora Sintética B';
  -- Esperado: DELETE 1. Comprobar:
  select count(*) from public.membresias where org_id = '78a5cd03-3063-4389-b37d-cc78a4a91fd9';  -- 0
  ```

### Para la ronda 5 (importador «Cargar datos»), ya decidido

- «Cargar datos» **reemplaza** a «Importar unidades». «Cargar saldos» queda
  como está.
- **Decisión provisional, para confirmar con Gustavo:** una fila sin alícuota
  (el Estacionamiento) se muestra marcada, por omisión **no** se carga, siempre
  con aviso, y se puede elegir cargarla como estacionamiento con alícuota 0.
- Propietario repetido: se junta solo si coincide correo o teléfono. Si solo
  coincide el nombre, la previa lo marca como dudoso y decide la
  administradora. Igual con una persona que ya existe en la organización.
- Unidad que ya existe: la previa lo dice fila por fila («se actualiza» o «se
  omite»). **Proponer la regla antes de implementarla.**
- El saldo inicial va en el mismo archivo y respeta el aviso de meses cerrados.
- La copia anonimizada de la planilla no entra al repo: confirmar que esté
  fuera de la carpeta o en `.gitignore`.
- M2 (`unidades.tipo`) y M3 (`importar_unidades`): M3 se aplica en pruebas,
  pero **antes de usarla desde la app se le pasa el archivo a Nicolás** para la
  revisión cruzada.

### Lista de pruebas — ronda 4 (Preview de `dev`)

Perfiles de Chrome: **Admin** (`+admin`), **Propietario** (`+propietario`),
**Inquilino** (`+inquilino`). (📱) = probar también en tema oscuro y a ancho de
teléfono, y con la app instalada. Los montos esperados son los de pruebas al
18-oct; si alguien cargó pagos o cerró meses después, cambian.

| # | Perfil | Qué hacer | Qué tiene que pasar |
|---|---|---|---|
| C1 | Admin | Cobros → mirar los montos de las filas | Con coma decimal («0,00», no «0.00») |
| C2 | Admin | Cobros → «Agregar un cobro» con monto **«abc»** → Agregar; después corregir el monto escribiendo | Aviso «El monto «abc» no se entiende…»; **se borra apenas se empieza a escribir** |
| C3 | Admin | Cobros → «Agregar un cobro» sin nombre → Agregar. Después, en una fila, borrar el nombre y salir del campo | «Falta el nombre.» y no se crea. En la fila: «El cobro necesita un nombre…» y vuelve el nombre que tenía |
| C4 | Admin | Ficha de **02B** → mirar alícuota y saldo inicial → «Guardar cambios» sin tocar nada → recargar | Alícuota con **todos** sus decimales (1,58434, no 1,58), saldo con coma. Después de guardar y recargar, los mismos valores |
| C5 | Admin | Ajustes → partidas fijas, mora y tolerancias | Con coma decimal |
| C6 📱 | Propietario | /mi → **02D** → Mi recibo | Termina en **«Saldo a favor $ 35,12 · Este mes no tiene que pagar»**, en verde. No dice «Si paga hoy» ni «Vence» |
| C7 📱 | Propietario | 02D → «Descargar o imprimir mi recibo» → cancelar la impresión → «← Volver» | Se abre en la **misma** pestaña, con la barra arriba y el cuadro de imprimir. El papel dice «Saldo a favor $ 35,12». «Volver» regresa a Mi recibo. **Con la app instalada en el teléfono:** no queda atrapado |
| C8 | Propietario | 02D → imprimir → «Guardar como PDF» → abrir el PDF | El PDF **no** tiene la barra ni el fondo gris |
| C9 | Propietario | En computadora, 02A → imprimir | Hoja centrada, del ancho de una carta, sobre fondo gris. Dice «Total a pagar» y los bolívares |
| C10 | Admin | Cortes → Octubre 2026 → «Imprimir los 53 recibos» → «← Volver» | Misma pestaña, un recibo por hoja; la 02D con saldo a favor. «Volver» lleva a Cortes **en Octubre** |
| C11 | Admin | Cortes → ver el recibo de una unidad → «Imprimir o guardar PDF» | Solo el de esa unidad, misma pestaña, con «Volver» |
| C12 | Admin | Cortes → «Listado en PDF» | Ventana aparte, como antes, con «← Cerrar» arriba que la cierra |
| C13 | Admin | Cierre del mes → mirar el campo «Tasa BCV del mes» (sin abrir) | Vacío, «Automática», y debajo: «En blanco, al cerrar se toma la del BCV del último día del mes. La última publicada es … (del …)» |
| C14 | Admin | Cierre del mes → abrir **Noviembre 2026** con tasa **«abc»** → Abrir; después con la tasa vacía → Abrir | Con «abc»: «La tasa «abc» no se entiende…» y no abre. Vacía: abre |
| C15 | Admin | Mes abierto → agregar un **gasto común de 1.000,00** → mirar «Cómo se reparte» | Columna «A favor». La **02D**: «− $ 35,12» en A favor y total **«A favor $ 20,25 · no paga este mes»**, no $ 0,00 |
| C16 | Admin | Mes abierto → tasa vacía → Guardar; después «abc» → Guardar | Vacía: sigue vacía al recargar (antes guardaba 1). «abc»: avisa y no guarda |
| C17 | Admin | **«Descartar este mes»** (noviembre) | Vuelve a como estaba. **No cerrar noviembre** |
| C18 📱 | Propietario | **02A** → Reportar un pago | Arriba del monto: «Para pagar su deuda de $ 98,66 transfiera **Bs …**», la tasa y su fecha, y el recordatorio en ámbar |
| C19 | Propietario | 02A → «Pagar deuda total» | El monto se llena con la misma cifra; abajo, «su pago equivale a $ 98,66» |
| C20 | Propietario | 02A → «Copiar el monto» → pegarlo en una nota | Dice «Copiado ✓». Lo pegado es la cifra **sin puntos de miles** (por ejemplo «86832,40») |
| C21 | Propietario | 02A → cambiar la fecha del pago a un día anterior | La cifra en Bs cambia con la tasa de ese día (si el BCV publicó otra) |
| C22 | Propietario | 02A → Moneda «Dólares». Después 02D → Reportar un pago | En dólares no aparece el bloque. En 02D (a favor) tampoco. **No reportar nada** |
| C23 📱 | Propietario | /mi → resumen de arriba | **Dos bloques**: «Edificio Gustavo · Administra Administradora Prueba Gustavo» con 02A, 02B, 02C (total **$ 311,59**), 02D «A favor» y 08D en «Lo paga su inquilino»; y «Residencias Sintéticas · Administra Administradora Sintética B» con A-1 y A-2 (total **$ 120,00**). **Ningún total general.** Abajo: «Cada edificio se paga aparte…» |
| C24 | Inquilino | /mi | Igual que antes: un solo resumen (una sola administradora) |
| C25 | Admin | /admin | Ahora aparecen **dos** administradoras: la suya y «Administradora Sintética B». Opcional: en B, registrar un pago de A-1 por $ 50 y ver en C23 que el total de Residencias Sintéticas baja a $ 70,00 y el otro no cambia |

## Ronda 3 (08-oct) — bloques 1, 2, 3, 5 y 6 construidos; A pendiente

Todo en `dev`, **sin commit**. `npx tsc --noEmit`, `npm run lint` y
`npm run build` en verde. Desvíos frente a `main`: casos 44 a 49 de
`docs/casos-de-uso-mejorados.md` (y una nota en el 34).

**El bloque A (importador "Cargar datos" + tipo de unidad) no se empezó:** se
pidió avisar antes de arrancar un bloque largo, y A es el más largo (A1 a A6,
≈ 6,5 días en el plan, con dos migraciones). Se hicieron primero 5 y 6, que
eran cortos.

**Toca autenticación (1a, 1b y 5): revisión cruzada antes de `integration`.**
Archivos: `proxy.ts`, `app/sin-acceso/page.tsx`, `app/sin-conexion/*`,
`app/(admin)/admin/[orgId]/layout.tsx`, `app/(interno)/operador/page.tsx`,
`app/(marketing)/entrar/FormularioEntrar.tsx`, `lib/supabase/conexion.ts`,
`lib/supabase/cache.ts`.

### Qué se hizo

- **1a.** Los rechazos por rol (3 ramas del proxy, el layout de la
  organización y `/operador`) van a **`/sin-acceso`**: no redirige a ningún
  lado, ofrece "Ir a mi inicio" (/destino) y "Salir". Caso 45.
- **1b.** Sin sesión, `/entrar` no navega nunca, en ningún modo. Además, crear
  una cuenta con un correo ya registrado lo dice (antes: "Confirme su correo"
  y el correo nunca llegaba). Caso 46.
- **1d.** Cerrar un mes en la organización de Gustavo en pruebas **es
  seguro**:
  - `cerrar_periodo()` no encola ningún correo: emite recibos y cortes, nada
    más. Los correos solo se encolan si alguien toca "Enviar" en Cortes
    (`encolar_recibos()`, que además exige el módulo `correo` y la
    organización al día).
  - Aun si se envían, irían a 48 direcciones `delivered+…@resend.dev` (el
    buzón de prueba de Resend: no le llega a nadie) y a los alias de Gustavo
    (`+propietario` ×6, `+inquilino` ×5). Ninguna dirección real.
  - Lo que sí cambia: los saldos de toda la organización (cada unidad suma su
    parte del gasto). Por eso va al final de la lista de pruebas, y después
    "Cargar saldos" muestra el aviso de meses cerrados.
  - Se puede deshacer con "Reabrir" en Cierre del mes.
- **2.** Cambio de propietario en la ficha: migración
  `20261008140000_reemplazar_propietario.sql`. Caso 44.
- **3 (bloque E).** `<Button cargando>`, `useAccion()` y `<EstadoGuardado>`;
  desactivado visible. Caso 47.
- **5.**
  - **Sin conexión en el proxy:** con el token vencido y Auth caído (o una
    RPC de rol que no contesta), reescribe a `/sin-conexion` ("No pudimos
    conectar. Reintente") en vez de mandar a Entrar. **Verificado contra
    `next start`** con la base apuntando a un puerto cerrado y una sesión
    falsa vencida: `/admin` y `/mi` → 200 "No pudimos conectar"; sin cookie →
    307 a /entrar. Caso 48.
  - **`tiene_rol` repetido:** los logs del 07-oct mostraban más de 40 en tres
    segundos. Venían del prefetch de los `<Link>`: cada enlace visible
    pide la ruta, y cada pedido pasa por el proxy. Dos cambios:
    - los enlaces de cada fila de Propietarios van con `prefetch={false}`
      (eran 106 con 53 unidades; la fila igual navega al tocarla, y Next
      sigue haciendo prefetch al pasar el mouse);
    - el proxy **recuerda por 30 s, en memoria de la instancia, los SÍ** de
      `tiene_rol` / `es_operador` / `edificios_del_vigilante`, con el `sub`
      verificado en la clave. Los "no" y los errores se vuelven a preguntar
      siempre. Contrapartida, anotada en el código: si a alguien le quitan el
      rol, el proxy lo puede dejar pasar hasta 30 s más; no ve datos, porque
      RLS decide en cada consulta.
  - **Costo de `saldos_actuales`:** medido como la administradora de Gustavo,
    ~108 ms para 53 unidades (≈2 ms por unidad; llama a `saldo_unidad()` por
    unidad). Hoy alcanza. Faltaban índices por `unidad_id` en `recibos`,
    `pagos` y `ajustes` (los que hay empiezan por `org_id` y
    `saldo_unidad()` filtra solo por unidad): migración
    `20261008150000_indices_saldo_unidad.sql`. No se reescribió la vista;
    si con meses cerrados pasa de ~300 ms, el paso siguiente es calcular los
    saldos del edificio en una sola consulta en vez de una por unidad.
- **6.** `/design-system` ya no entra al build: sus archivos son
  `page.vitrina.tsx` / `layout.vitrina.tsx` y `next.config.ts` solo suma esa
  extensión en los Preview de Vercel (o en local con `MOSTRAR_VITRINA=1`).
  Verificado: el build no lista la ruta y `next start` da 404.
- **num() fuera de la ficha:** "Nueva unidad" y Cobros (concepto nuevo y
  edición en la fila) guardaban 0 sin avisar ante un número mal escrito;
  ahora avisan. Caso 49.

### Migraciones nuevas — aplicadas en vecitap-pruebas el 08-oct

| Migración | Verificación en pruebas |
|---|---|
| `20261008140000_reemplazar_propietario.sql` | `reemplazar_propietario`: INVOKER, `search_path=public`, EXECUTE solo `authenticated`. Disparador `vinculos_propietario_sale_accesos`: DEFINER, sin EXECUTE para nadie. Sin sesión: "Sin permiso…". Como la administradora, en transacción deshecha, sobre 02B de +propietario: 1 acceso apagado en 02B, **sus otras 5 unidades siguen activas**, ningún otro vínculo cerrado |
| `20261008150000_indices_saldo_unidad.sql` | Los 3 índices existen |

Producción necesita, en orden: las 4 del tramo 1, las 2 de la ronda 2
(20261008120000, 20261008130000) y estas 2.

### Lista única de pruebas — rondas 2 y 3 (Preview de `dev`)

Reemplaza a la lista de la ronda 2. Perfiles de Chrome: **Admin** (`+admin`),
**Propietario** (`+propietario`, 6 unidades), **Inquilino** (`+inquilino`).
(📱) = probar también en tema oscuro y a ancho de teléfono. **El orden
importa:** las que cambian datos para siempre van al final.

| # | Perfil | Qué hacer | Qué tiene que pasar |
|---|---|---|---|
| R1 | Admin | Propietarios → Cargar saldos → subir **piloto-orga-anonimo.csv** → mirar la previa → **Descartar** | Arriba: "el saldo sale de «SALDO INICIAL»". "- 0,00 $" se lee 0,00 y "387,69 $" se lee 387,69. Ningún teléfono ni correo aparece como saldo. Las celdas raras salen en ámbar y no cuentan |
| R2 📱 | Propietario | /mi → 08D | Tarjeta: "Lo paga su inquilino" y "Con deuda", sin monto. Sin pestaña "Reportar un pago". Resumen: "Lo paga su inquilino: 08D · Con deuda" |
| R3 | Propietario | En 02D, pestaña "Reportar un pago"; tocar 08D en el selector | Lleva a "Mi recibo" de 08D. **Pregunta para Gustavo (caso 35):** "Mi recibo" de 08D muestra el monto completo del recibo; ¿el propietario debería verlo, si lo paga el inquilino? |
| R4 📱 | Propietario | Mirar el resumen | 02D sale una sola vez, "A favor $ 50,00" en verde (no menta en oscuro). Total $ 356,50 |
| R5 | Admin | Con la sesión abierta, escribir `…/entrar` | Entra a Admin |
| R6 | Admin | Salir → "Iniciar sesión" → correo y clave | Entra directo a Admin |
| R7 | Admin | Escribir `…/operador` | Pantalla **"Sin acceso a esta sección"** con su correo, "Ir a mi inicio" y "Salir". "Ir a mi inicio" lleva a Admin |
| R8 | Admin | Olvidé mi contraseña → enlace → clave nueva | Pide la clave y entra a Admin |
| R9 | sin sesión | /entrar → "Crear cuenta" con el correo `+admin` | "Ese correo ya tiene una cuenta. Entre con su clave…". No dice "Confirme su correo" |
| R10 | Admin | Accesos con Admin; Inquilino en otra pestaña del **mismo** perfil; volver y "Generar la invitación" | Solo el aviso de abajo; arriba nada; no se crea invitación |
| R11 | Admin | Generar una invitación → "Copiar el mensaje completo" | "Entre o cree su cuenta con el correo…" |
| R12 | Admin | Accesos → 08D → Inquilino; después Propietario; después escribir otro correo y cambiar de unidad | Se llena con el correo de la ficha ("Tomado de la ficha…"); lo escrito a mano no se pisa |
| R13 | Admin | Propietarios → tocar nombre o alícuota de una fila | Abre la ficha. Ctrl/Cmd + clic en el código abre otra pestaña |
| R14 | Admin | Propietarios y ficha de 02D | "A favor $ 50,00" en verde |
| R15 | Admin | Revisar los nombres | Ningún "Sr. Sr." |
| R16 | Admin | Ajustes → "Datos de la administradora" → cambiar el RIF → Guardar | El botón gira mientras guarda y aparece "Guardado ✓" al lado, que se va solo. El RIF queda al recargar |
| R17 | Admin | Ajustes → Datos del edificio → Guardar; ficha de una unidad → Guardar cambios | Igual: giro mientras guarda y "Guardado ✓" al lado del botón |
| R18 | Admin | Cortes → "Enviar por correo" sin recibos; Ajustes → "Pegar categorías" con una fila con problemas | El botón se ve **gris** (no naranja apagado) y no se puede tocar |
| R19 | Admin | Ícono de la pestaña | El de Vecitap |
| N1 | Propietario | 02A → Reportar un pago → monto (en Bs) **"83,75"**, después **"1.234,56"**, después **"abc"** → tocar "Reportar el pago" solo con "abc" | Con 83,75 y 1.234,56, la línea "su pago equivale a $ …" da el monto dividido por la tasa del día (1.234,56 se lee mil doscientos treinta y cuatro, no 1,23). Con "abc": "El monto no se entiende" y no se envía. **No reportar** los dos válidos |
| N2 | Admin | Cobros → concepto nuevo "Prueba" con monto **"83,75"** → Agregar; en su fila cambiar el monto a **"1.234,56"** y salir del campo; después **"abc"** y salir | Se crea con 83,75; la fila guarda 1.234,56; con "abc" avisa y el campo vuelve a 1.234,56. **Borrar el concepto "Prueba" al terminar** (si no, entra en el cierre de N5) |
| N3 | Admin | Ficha de 01A → Saldo inicial de condominio: **"83,75"** → Guardar; **"1.234,56"** → Guardar; **"abc"** → Guardar. **Volver a poner el valor original** | Guarda 83,75 y 1.234,56 (se ven en la ficha); con "abc" avisa y no guarda |
| N4 | Admin | Propietarios → Nueva unidad → código "PRUEBA", saldo **"abc"** → Crear | Avisa que el saldo no se entiende y **no** crea la unidad |
| N5 | Admin | **Cierre del mes:** abrir octubre 2026 (tasa sugerida) → agregar un **gasto común de 1.000,00** → Cerrar el mes. **No** tocar "Enviar" en Cortes | Se emiten 53 recibos. Ningún correo encolado |
| N6 📱 | Propietario | /mi después de N5 | **08D: "Debe más de 1 cuota"** (tenía deuda de antes del primer mes: 83,75 + 14,88 = 98,63). 02D: "A favor $ 35,12". Total "Lo que usted paga": **$ 419,89** |
| R20 | Admin | Ficha de **06B** → correo del inquilino `+inquilino2`, nombre nuevo → Guardar → "Sí, cambiar el inquilino" | Tres botones; "…ya no figura… Al anterior también se le quitó el acceso". **06B sale de la cuenta Inquilino para siempre** |
| R21 | Inquilino | Recargar /mi | 06B ya no está |
| R22 | Admin | Ficha de 07A → una letra mal en el correo del inquilino → "Es el mismo, corregir el correo"; después volver a dejarlo bien | El inquilino sigue viendo 07A |
| R23 | Admin | Ficha de **08C** → correo del **propietario** a `+propietario2`, nombre nuevo → Guardar → "Sí, cambiar el propietario" | "…ya no figura como propietario de 08C… Al anterior también se le quitó el acceso a esta unidad". **08C sale de la cuenta Propietario para siempre** |
| R24 | Propietario | Recargar /mi | 08C ya no está; **las otras 5 unidades siguen** |

No se puede probar en el Preview: "No pudimos conectar" (hay que tirar la
base; se verificó contra `next start` local) y que `/design-system` dé 404
(en el Preview existe a propósito; se ve después del merge, en vecitap.com).
Pendiente: las pruebas del bloque A (importador y tipo de unidad).

## Ronda 2 del tramo 2 (08-oct) — construida, sin validar

En `dev`, commit `4c55679` (08-oct). `npx tsc --noEmit`,
`npm run lint` y `npm run build` en verde. Desvíos frente a `main`: casos 33
a 43 de `docs/casos-de-uso-mejorados.md` (y dos notas en el 31).

**Toca autenticación (punto 2): pasa por revisión cruzada antes de
`integration`.** Archivos: `app/(marketing)/entrar/FormularioEntrar.tsx`,
`lib/url-sitio.ts` (`rutaInterna`), `proxy.ts`,
`app/(admin)/admin/[orgId]/layout.tsx`, `app/(interno)/operador/page.tsx`.

### Migraciones nuevas — aplicadas en vecitap-pruebas el 08-oct

| Migración | Qué hace | Verificación en pruebas |
|---|---|---|
| `20261008120000_reemplazar_inquilino.sql` | RPC `SECURITY INVOKER`: cierra al inquilino vigente (con los disparadores de 20260930120000), anula sus invitaciones pendientes, carga al nuevo y conserva `paga` | `prosecdef=false`, `search_path=public`, EXECUTE solo `authenticated`. Sin sesión: "Sin permiso…". Como la administradora de Gustavo, en transacción deshecha: 04D → 1 acceso apagado, invitación de prueba anulada, viejo con `hasta` = hoy, nuevo vigente; 08D → `paga` sigue en inquilino |
| `20261008130000_mis_cuotas.sql` | RPC `SECURITY DEFINER`, mismo alcance que `mis_unidades()`: cuotas pendientes por unidad | `prosecdef=true`, `search_path=public`, EXECUTE solo `authenticated`. Sin sesión: 0 filas. Como +propietario: hoy todas sus unidades dan 0 cuotas (la org de prueba no tiene meses cerrados → "Con deuda" / "Al día"). Con dos meses cerrados de 30 simulados en transacción deshecha: 08D (143,75) → 2 cuotas, `mas_de`; 02D (a favor) → 0 |

Las dos con su rollback en `supabase/rollbacks/`. **Producción no se tocó.**
Cuando esta ronda vaya a `integration`, producción necesita, en orden: las 4
del tramo 1 (20260930120000, 20260930130000, 20260930140000,
20261005120000) y después estas 2.

**Sobre la promoción del tramo 1:** sale de `2312db0`, no de la punta de
`dev`. Si esta ronda se commitea en `dev` antes de promover, el merge a
`integration` tiene que ser de ese commit (o de una rama creada en él), no de
`dev`.

### Prueba 7: qué se encontró

- La cuenta Admin de Gustavo (`+admin`) es `propietario_cuenta` activa de
  "Administradora Prueba Gustavo". Ese rol está en `administra_algo()` y en
  `ROLES_ADMIN`: la sospecha de un desajuste de roles **no se confirmó**.
- Sí hay una diferencia entre las dos, que no causó esto: `administra_algo()`
  no filtra `membresias.activo` y `tiene_rol()` sí. Con una membresía de
  administración inactiva, `/destino` manda a `/admin` y ahí no aparece
  ninguna organización (se ve "Nueva administradora"). Queda anotado; no se
  tocó (es una función de seguridad).
- Logs de Auth de pruebas del 07-oct: el `/entrar` con sesión abierta de las
  10:16 llegó bien a Admin (`/destino` → `/admin`). Después del ingreso con
  clave de las **10:14** el servidor confirmó la sesión una vez y no se pidió
  ninguna página de la app durante 22 segundos: encaja con haber quedado en
  la portada. Después de entrar, el formulario hacía `router.push(volver)` y
  `router.refresh()` en paralelo, y `volver` llegaba sin sanear del lado del
  cliente. No hay logs de Vercel de ese día para confirmarlo.
- Corrección (caso 34): una sola navegación completa después de entrar,
  `volver` saneado con `rutaInterna()` (que además rechaza `/`), y los
  rechazos por rol del proxy y de los layouts van a `/destino` en vez de `/`.

### Anotado para la Fase 5, sin tocar

(Pasó a "Pendientes para fases futuras → Fase 5" el 08-oct.)

La política `org_editar` de `organizaciones` deja que `propietario_cuenta`
haga UPDATE de **cualquier** columna, sin `WITH CHECK` (vista el 08-oct al
armar la tarjeta "Datos de la administradora", que solo escribe `nombre` y
`rif`). Revisar si incluye columnas que no le corresponden (por ejemplo,
`plan`).

### Para probar en el Preview de `dev`

La lista de la ronda 2 quedó dentro de la **lista única de pruebas de la ronda 3**, más arriba (R1 a R24 y N1 a N6).

## Tramo 1 validado (07-oct)

**Punto validado: `2312db0`** (`2312db0c2f5209ed18bc8913c9de38cf9dcb414c`,
"Permisos por base y migración 20261005120000 aplicada en pruebas", último
commit de `dev`). Al 08-oct, `dev` local coincide con `origin/dev` y no hay
cambios sin commitear.

Gustavo probó en el Preview de `dev` el 06 y 07-oct. Los arreglos del 05-oct y
la fase 1 de varias unidades funcionan:
- **Totales del propietario con 6 unidades:** dieron lo esperado,
  $ 524,01 → $ 440,26 → $ 356,50.
- **OK:** pruebas 1, 2, 3, 4, 6, 8, 9, 10 y 12.
- **OK con observaciones:** 5 y 13. Las observaciones pasan a la ronda 2 del
  tramo 2.
  - 5: con otra cuenta abierta en el navegador, arriba salía también "Sin
    permiso para invitar" además del aviso de abajo.
  - 13: la misma observación que el punto 1 de la ronda 2 (08D, que paga el
    inquilino, se veía contradictoria: "Lo paga su inquilino" en el resumen y
    "Propietario · Debe $ 83,75" con "Reportar un pago" en la tarjeta) y que
    la 02D repetida ("A su favor" sin monto y "Saldo a favor en 02D $ 50,00").
- **Falla menor:** 7 (`/entrar` con la sesión abierta lleva a `/`, la página
  de ventas, en vez de entrar al módulo). También pasa a la ronda 2.
- **No aplicaron:** 14 y Garita.

**La promoción a `integration` sale de ese commit, más adelante**, con los
pasos de "Lo que sigue" de la sección de abajo:
1. Respaldo de producción.
2. Las 4 migraciones en producción: 20260930120000, 20260930130000,
   20260930140000 y 20261005120000.
3. Merge a `integration`.
4. Borrado de las Orgs A y B, primero en modo ensayo.

Lo que se haga en `dev` después de `2312db0` (ronda 2) **no** forma parte de
esa promoción salvo que se valide aparte.

## Dónde quedamos (05-oct)

Detalle en "Validación de la fase 1 en el Preview: tres problemas
bloqueantes (05-oct)", al final de este archivo.

**Aprobada y aplicada en pruebas (06-oct):** la migración
`20261005120000_crear_invitacion_reemplaza_pendiente.sql`, con su rollback.
Verificada (md5 `d5807ae0…`). Sin aplicar en producción.

**Hecho en `dev`, sin commit y sin validar en el Preview:**
- Aceptar una segunda invitación (`/mi/agregar` y el botón "+ Agregar otra
  unidad").
- Errores legibles (`mensajeDeError()`).
- Accesos:
  - la invitación nueva reemplaza a la pendiente;
  - la tarjeta del código se limpia;
  - revocar muestra el resultado;
  - aviso cuando el navegador cambia de cuenta.
- `usuarioActual()` distingue "sin conexión" de "sin sesión".
- `/entrar` sigue de largo cuando la sesión es válida.
- Build, lint y tsc en verde. La revisión cruzada sigue pendiente, porque
  toca autenticación.

Pruebas en el Preview (con la migración ya aplicada en pruebas):
1. El inquilino con 04D usa "+ Agregar otra unidad" y pega el código de
   03C. Tiene que llegar al recibo de 03C, con el resumen y el selector de
   las dos unidades.
2. "Copiar el mensaje completo": el enlace, abierto con la sesión ya
   iniciada, lleva directo a "Agregar otra unidad" con el código escrito.
   Sin sesión, pide entrar y después llega igual.
3. Dos invitaciones seguidas para el mismo correo y la misma unidad:
   - la primera queda "vencida" y Accesos avisa que se anuló;
   - el código viejo da "Invitación inválida o vencida".
4. La tarjeta del código desaparece al cambiar la unidad o el correo.
   Revocar muestra "Revocando…" y después el resultado.
5. Accesos abierto como administradora y el inquilino abierto en otra
   pestaña del mismo navegador:
   - aparece el aviso de cambio de cuenta;
   - si se genera igual, el error dice "Sin permiso para invitar" y no
     "[object Object]".
6. Salir desde otra pestaña muestra el aviso "La sesión de este navegador
   se cerró".
7. `/entrar` con la sesión abierta lleva adentro sin pedir la clave. El
   enlace de "Olvidé mi contraseña" sigue pidiendo la clave nueva.
8. `/admin`, `/mi`, `/garita` y `/operador` entran como antes. La pantalla
   "No pudimos conectar" no se puede forzar con la base sana.

**Validación de la fase 1 (lista del 04-oct):**
- Ya pasó:
  - el importador con el archivo anonimizado;
  - 03C con inquilino, que muestra "Paga: inquilino" en Propietarios;
  - la guarda de "paga" sin inquilino, que avisa y no guarda.
- Falta:
  - la **sección 3**, "El inquilino ya no ocupa la unidad", con sus tres
    casos: sin cuenta, con cuenta y con dos inquilinos;
  - la **sección 4**, `/mi` de un propietario con 6 unidades: total
    $ 524,01, el caso de 08D que paga el inquilino, el saldo a favor de 02D,
    una cuenta de una sola unidad, el tema oscuro y el ancho de teléfono.

**Para probar con dos cuentas:** usar perfiles o navegadores distintos (o
una ventana privada), nunca dos pestañas del mismo navegador. La sesión
vive en cookies, que son una sola por navegador: abrir otra cuenta en una
pestaña cambia la sesión de todas. Eso causó los problemas 2 y 3 del 04-oct.

**Lo que sigue, en este orden:**
1. Respaldo de producción (`docs/respaldo.md`).
2. Las tres migraciones de la fase 1 en producción: 20260930120000,
   20260930130000 y 20260930140000.
   - Ojo con 20261005120000: si el código de hoy llega a `integration` sin
     esa migración aplicada en producción, Accesos dice "el anterior quedó
     anulado" y no es verdad.
   - Hay que aplicarla junto con las otras tres, o antes del merge.
3. Merge de `dev` a `integration` (publica vecitap.com).
4. El script de borrado de las dos organizaciones de prueba, primero en
   modo ensayo. (**Se eliminó del repo el 02-nov:** era de una sola vez, y
   su lista incluía el UUID de la organización que hoy es GRUPO ING3. Ver
   «Borrado de las dos organizaciones de prueba en producción».)

## Decisiones de arquitectura ya tomadas

No volver a proponerlas como abiertas:

- Framework: **Next.js con App Router** (no Vite/SPA pura).
- Estructura: **una sola app con rutas por rol** (`/admin`, `/mi`
  (residente), `/operador` (interno Vecitap, acceso restringido)), no
  monorepo con apps separadas.
- Se mantiene Supabase como backend.
- Orden de migración vertical (Fase 4 en adelante): **Residente →
  Operador → Admin** (del módulo más chico al más grande).
- Tarjeta de saldo del residente (`TarjetaSaldo.tsx`, migración de Residente
  en la Fase 4): **3 tonos** (verde / azul / rojo, "a favor" con color
  propio) en vez de los 2 tonos del `residente.html` original (rojo si
  debe, verde para todo lo demás). Decisión tomada y aprobada, no una
  deriva accidental — no revertir a 2 tonos más adelante por "parecer
  distinto al original".

Contexto de negocio: el objetivo es lanzamiento público real para
administradores de condominio (clientes) con un módulo propio para
residentes (clientes también). `operador.html` es back-office interno de
Vecitap (gestiona suscripciones de las administradoras), no un módulo de
cliente. `vecitap.html` es un banco de pruebas de desarrollo que se
retira, no es parte del producto.

## Plan de 9 fases — estado actual

1. Fundaciones — ✅ Completa
2. Sistema de diseño compartido — ✅ Completa
3. Autenticación y capa de datos — ✅ Completa
4. Migración vertical por módulo (Residente → Operador → Admin) — ⏳ En
   curso. **Desde el 28-sep se reescribe contra los HTML actuales de `main`**
   (ver la sección "Reescritura contra `main`" más abajo): Admin, las
   diferencias de Residente (banda oscura, pestañas, Mis visitas) y
   `PanelModulos` de Operador construidos (bloques 0 a 9), **sin validar**. Las
   fundaciones de Garita (bloque 10) están **validadas en lectura y navegación**
   (28-sep). Las cuatro vistas de Garita (bloques 11 y 12) están
   **validadas en lectura y escritura** (28-sep): sus 4 acciones de escritura
   (`garita_entrada`, `garita_avisar`, `garita_salida`, `garita_nota`) se
   conectaron el 28-sep, después de confirmar el SQL real de las cuatro con
   `pg_get_functiondef`, y se ejercieron contra la base. El **bloque 13**
   (vista de Garita de solo lectura dentro de Admin) queda para después de la
   validación de Gustavo con datos piloto — **no empezar**.
5. Endurecimiento multi-tenant y escala — Pendiente (revisión cruzada obligatoria)
6. Observabilidad y operación — Pendiente
7. CI/CD — Pendiente
8. Pruebas — Pendiente
9. Seguridad y lanzamiento — Pendiente (revisión cruzada obligatoria)

---

## Dónde quedó todo — corte del 28-sep

Índice de lo que está esperando una acción, con el enlace a la sección que
tiene el detalle. **Esto es un índice, no la fuente de verdad:** cada punto se
explica en su sección, y cuando uno se cierra se marca acá y allá. Existe
porque la sesión del 28-sep dejó pendientes repartidos en seis secciones y
reconstruirlos leyendo el documento entero es caro.

### Lo que tiene que correr Nicolás en la base (nada aplicado todavía)

| # | Qué | Archivo | Antes de correrlo |
|---|---|---|---|
| 1 | `puede_ver_garita()` — gate de solo lectura para el bloque 13 | `supabase/migrations/20260928120000_puede_ver_garita.sql` | **No correr todavía:** es del bloque 13, que no arranca hasta la validación de Gustavo con datos piloto |
| 2 | `correos_malos_ver` → `es_operador()` | `supabase/migrations/20260928130000_correos_malos_ver_solo_operador.sql` | Correr en **las dos bases** (vecitap-pruebas y producción). Sin dependencias |
| 3 | Día local de la Bitácora + `hoy_local()` / `inicio_dia_local()` | `supabase/migrations/20260928140000_garita_bitacora_dia_local.sql` | **Avisarle a Gustavo antes:** toca una función `SECURITY DEFINER` de la base compartida. El cliente ya está corregido, así que hasta que esto corra la Bitácora sigue mostrando la ventana corrida |
| 4 | Segunda ronda de fechas: las 5 funciones (`libro_edificio`, `historial_unidad`, `cerrar_periodo`, `generar_cobros_vencidos`, `generar_cobro_interno`) + `dia_local()` + default de `vinculos.desde` | `supabase/migrations/20260929120000_segunda_ronda_dia_local.sql` | **Va después del #3** (la guarda 1 aborta si faltan las auxiliares). **Respaldo antes de correrla en producción.** La guarda 2 aborta sola si alguna función cambió desde el volcado del 27-sep, así que es seguro intentarla. Ver "Punto 3" en "Salida a producción — 29-sep" |

| 5 | **✅ pruebas (01-oct) · falta producción** — `unidades.paga` + guardas A/B + `mis_unidades()` con `paga` (propietarios con varias unidades, fase 1) | `supabase/migrations/20260930120000_unidades_paga.sql` | Primero vecitap-pruebas; **correr el paso 0 del archivo antes** (anota los permisos de `mis_unidades()`). Después regenerar `types/supabase.ts`. Respaldo antes de producción. **Va a producción ANTES que el código del paso 3** (Propietarios y la ficha piden la columna). Ver "Propietarios con varias unidades — fase 1" |
| 6 | **✅ pruebas (01-oct) · falta producción** — `puede_operar` con `search_path` fijado | `supabase/migrations/20260930130000_puede_operar_search_path.sql` | Función de seguridad. La guarda aborta sola si el cuerpo no es el del volcado. Anotar el NOTICE "ANTES" que imprime. Sin dependencias |
| 7 | **✅ pruebas (01-oct) · falta producción** — Coherencia de organización en `vinculos` (disparadores) | `supabase/migrations/20260930140000_vinculos_org_coherente.sql` | **Correr antes la CONSULTA PREVIA del archivo**: tiene que dar 0 filas. La guarda aborta sola si no. Sin dependencias |

Todos tienen su rollback en `supabase/rollbacks/` y su consulta de
verificación dentro del propio archivo.

### Lo que falta probar en el navegador

- **`getClaims()` en `proxy.ts`** — matriz de 19 casos en "Hecho el 28-sep ·
  `getClaims()` en el proxy". Los específicos son el **9, 10 y 12** (refresco de
  sesión) y el **16 al 19** (cookies en los redirect). El caso 11 ya quedó
  ejercido de rebote.
- **"Salir" en los cuatro módulos, sobre un build de producción** (no
  `npm run dev`: ahí el bug era invisible). Ver "Salir da HTTP 405".
- **El lateral de Admin fijo**, y de paso que `/mi`, `/garita` y `/operador`
  sigan sin scroll horizontal en el teléfono — el cambio de `globals.css` es
  global. Ver "El lateral de Admin volvió a quedar fijo".
- **Los `loading.tsx`**, recargando y navegando (lección de la Fase 2: probar
  también con recarga).
- **Los bloques 0 a 9**, que siguen sin validar — es el pendiente más grande y
  es anterior a esta sesión.

### Decisiones abiertas, sin código escrito

- ~~**Región de las funciones de Vercel**~~ — **CERRADA el 18-nov:** Nicolás
  confirmó en el dashboard que es `iad1` (Washington), junto a Supabase en
  East US. No hay que cambiar nada.
- **`experimental.staleTimes.dynamic`** (propuesta 4): sin aprobar. Contrapartida
  de datos algo viejos en una app de contabilidad.
- ~~**Segunda ronda de zona horaria**~~ — **CERRADA el 29-sep.** La migración
  está escrita (`20260929120000_segunda_ronda_dia_local.sql`), sin aplicar. No
  hizo falta el CSV de `pg_get_functiondef`: la migración se escribió sobre el
  volcado y lleva adentro una guarda que compara el cuerpo actual de las cinco
  contra el del volcado y **aborta sola** si alguno cambió, que es la misma
  protección con menos pasos. Ver "Punto 3" en "Salida a producción — 29-sep".
- ~~**`vinculos.desde`**~~ — **CERRADA el 29-sep**, revirtiendo la decisión del
  28-sep: la misma migración le pone `default hoy_local()`. El motivo está en
  "Punto 3" (resumen: `hoy_local()` va a existir igual, es una línea, y
  cambiar un DEFAULT no reescribe la tabla).
- **`proxy.ts` ↔ layouts**: la repetición de `getUser()`/`tiene_rol` entre el
  proxy y el primer layout de cada módulo **sigue en pie a propósito**.
  `cache()` no puede resolverla (runtimes distintos) y tocarla es autenticación.
- **Zona única vs. zona por organización**: hoy `America/Caracas` está escrita
  a mano en dos lugares (`ZONA_VECITAP` en `lib/formato.ts` y las auxiliares de
  la base). Correcto mientras todos los clientes estén en Venezuela.

---

## Fase 1 — Fundaciones (✅ completa)

Node.js instalado (v24, npm 11) y scaffolding hecho: Next.js 16 (App
Router, Turbopack) + React 19 + TypeScript, sin Tailwind (decisión
diferida a la Fase 2). Estructura creada: `app/(marketing)`,
`app/(admin)/admin`, `app/(residente)/mi`, `app/(interno)/operador`,
`app/api`, `components/{ui,admin,residente,operador}`,
`lib/{supabase,theme,auth}`, `hooks/`, `types/`, `tests/`. `.env.example`
(commiteable) y `.env.local` (gitignored) creados. Los 4 HTML originales
quedaron intactos en la raíz. Validado con `npm install`, `npm run build`
y `npm run lint`.

> **Al 29-sep esto ya no es así:** los HTML se borraron de `integration` (ver
> "Limpieza de `integration`" al final). La referencia es `main`, congelada, y
> se lee con `git show main:<archivo>`.

`create-next-app` (Next 16) generó automáticamente `AGENTS.md` y
`CLAUDE.md` con reglas de framework para agentes de IA — son parte del
tooling oficial, no se quitan.

## Fase 2 — Sistema de diseño compartido (✅ completa)

Se auditaron los 3 bloques `TEMAS` (`app.html`/`residente.html`/
`operador.html`): `app.html` y `residente.html` coincidían byte a byte en
todos los valores de color; `operador.html` tenía *drift* real (no solo
nombres distintos) en `azul`, `tenue`/`suave` oscuro, `borde` y las
opacidades de fondo (`.13` vs `.14`), y además usaba la fuente "Archivo"
en vez de Inter. Se unificó tomando `app.html`/`residente.html` como
fuente de verdad — cambia un poco la apariencia visual de la consola del
operador. Verificado visualmente con Playwright en claro/oscuro/diálogo.

Implementado: tokens de tema en `app/globals.css`, `lib/theme/ThemeProvider.tsx`
(contexto de tema + script anti-flash), fuentes reales vía `next/font`
(Inter/Poppins/IBM Plex Mono), componentes base en `components/ui/`, y
`/design-system` como vitrina interna de referencia.

**Bug real encontrado y corregido:** mismatch de hidratación en el script
de tema — solo aparecía al recargar con una preferencia ya guardada
distinta del default del servidor (no con carga limpia). Fix de raíz:
`useSyncExternalStore` en vez de `useState` + lectura del DOM, más el
patrón oficial de Next.js para scripts anti-flash sin warning de
hidratación
(https://nextjs.org/docs/app/guides/preventing-flash-before-hydration).
**Lección para fases futuras:** probar siempre también con la preferencia
ya guardada, no solo con carga limpia — es el caso que de verdad ejercita
la hidratación.

## Fase 3 — Autenticación y capa de datos (✅ completa)

Investigación previa (grep sobre los 3 HTML) confirmó el modelo real:
Supabase Auth por email/password con sesión en `localStorage` (sin
cookies), y **toda la autorización fina vive en funciones RPC de
Postgres** (`es_operador()`, `mis_unidades()`, `tiene_rol(p_org,
p_roles[])`, `puede_operar(p_org)`). El rol es **por organización** vía la
tabla `membresias` — no hay un rol global del usuario ni claims de rol en
el JWT (verificado exhaustivamente: cero uso de `app_metadata`/
`user_metadata`/`claims` en los 3 HTML). `es_operador()` sí es global
(staff interno de Vecitap, tabla `operadores` separada).
`operadores`/`secretos`/`tasa_pendiente` nunca se tocan con `.from()`,
siempre por RPC.

Tipos generados desde el schema real (`npx supabase gen types typescript
--project-id hdivffuorclzulijkyry --schema public`) y en uso en
`types/supabase.ts`. El schema `public` no tiene ningún enum de Postgres —
todos los campos de estado (`cobros_suscripcion.estado`, etc.) son
`string` plano, sin barrera de tipos propia de la base.

Implementado:
- `@supabase/supabase-js` + `@supabase/ssr` como dependencias reales.
- `lib/supabase/client.ts` / `server.ts`: clientes con sesión en
  **cookies** (no localStorage), tipados con `<Database>`.
- `proxy.ts` (no `middleware.ts` — Next.js 16 renombró el archivo):
  refresca la sesión en cada request y redirige a `/entrar?volver=...` a
  quien no tiene sesión y pide `/admin`, `/mi` u `/operador`. Gate de rol
  real para `/operador/*` vía `rpc("es_operador")`, falla cerrado
  (cualquier error o `data !== true` → redirige a `/`) — probado a mano
  con una cuenta real, exitoso. `/admin/*` y `/mi/*` quedan solo con gate
  de sesión: el rol ahí es por organización y todavía no hay estructura de
  URL que le diga al proxy a qué organización se entra — se resuelve
  cuando la Fase 4 defina esa estructura. Cada Server Component/Route
  Handler de `/admin` y `/mi` deberá revalidar el rol por su cuenta.
- `hooks/useSesion.ts`: reemplaza el patrón `getSession()` +
  `onAuthStateChange()` repetido en los 3 HTML.
- `app/(marketing)/entrar/`: login mínimo (sin signUp/invitaciones — eso
  es de los flujos reales que se migran en la Fase 4).
- `app/api/auth/salir/route.ts`: logout.
- `lib/formato.ts` (`nf`/`usd`), `lib/estados-suscripcion.ts`
  (`EstadoSuscripcion` + `estadoSuscripcion()`), `lib/estados-unidad.ts`
  (`EstadoUnidad` + `tonoEstadoUnidad()`/`contarPorEstadoUnidad()`):
  lógica de negocio que antes vivía duplicada en los HTML, movida al
  código nuevo. Tipada con uniones literales escritas a mano (no hay
  enums de Postgres que derivar). Cero `any`/`as`.

**Decisión ya zanjada — no volver a proponerla:** las copias de
`nf`/`usd` (y demás lógica) que siguen en `app.html`/`residente.html`/
`operador.html` son **intencionales y no se tocan**. Esos 3 HTML no
tienen bundler (Babel standalone en el navegador, sin resolución de
módulos con alias), así que no pueden hacer `import` de `lib/`. Quedan
intactos a propósito como línea base de validación visual/funcional de la
Fase 4 — la duplicación desaparece sola cuando cada HTML se reemplace en
su migración, no antes.

> **Cerrado el 29-sep:** pasó exactamente eso. Con los cuatro módulos
> migrados, los HTML salieron de `integration` y con ellos la duplicación.
> `lib/formato.ts` es ahora la única copia de `nf`/`usd` en esta rama; las de
> `main` siguen donde estaban, y `main` está congelada.

## Fase 4 — Migración vertical por módulo (⏳ en curso)

Orden: **Residente → Operador → Admin** (del módulo más chico al más
grande). La fase sigue abierta hasta que los tres estén migrados y
probados — Residente y Operador (918 líneas) ya están migrados y
validados. Admin (5.318 líneas, el de mayor riesgo de cronograma) se
migra en dos sesiones según el plan de corte de
`docs/inventario-admin.md`: la Sesión 1 (Inicio, Propietarios, Cobros,
Cierre del mes, más ruteo/gate/componentes compartidos) está **construida,
sin validar**; la Sesión 2 (Pagos, Accesos, Cortes de cuenta, Ajustes)
todavía no empieza.

### Residente — VALIDADO

Verificado por lectura de código, `npm run build`, `npm run lint`, y
pruebas manuales con sesión real (2026-09-23). Todos los casos probados
pasaron, salvo un detalle de formato (ver abajo).

Casos probados con sesión real, todos OK:
- Sin sesión → `/mi` redirige a `/entrar?volver=/mi`; el login vuelve a `/mi`.
- `/entrar` sin botón de crear cuenta (confirmado el cierre del Bloque 3).
- Cuenta sin membresías: pantalla "sin unidades asociadas", sin link a registro.
- `/mi` redirige a `/mi/<uuid>/recibo`.
- Recibo contrastado contra `residente.html`: mismos campos, orden y formato.
- Navegación entre pestañas cambia la URL; botón atrás vuelve a la pestaña
  anterior; recargar en una pestaña interna se queda ahí.
- Gate de `/mi/[unidadId]`: id malformado → 404; UUID real de una unidad
  ajena → 404. Ningún caso mostró datos ni detalle técnico de Postgres.
- Recarga en tema oscuro en `/recibo`, `/reportar` y `/entrar`: sin avisos
  de hidratación en consola.
- Selector de unidad: cambian URL y datos.
- Inquilino en unidad con `inquilino_ve='mes'`: muestra el mensaje de
  saldo no visible, no cero ni NaN.
- Formulario: envío vacío hace scroll al primer error; obligatorios con
  `*`; cédula solo aparece con Pago móvil; el input rechaza no-dígitos;
  el texto de ayuda está presente.
- Comprobante: un archivo de texto renombrado a `.jpg` fue rechazado
  (validación por firma de bytes, confirmada en runtime). JPG/PDF real
  aceptado.
- Tras enviar: va a Mis pagos con badge "Esperando revisión", la tarjeta
  de saldo no cambia, y aparece la línea explicativa.
- Fila en `pagos`: `estado='reportado'`, `org_id` y `unidad_id`
  correctos, `periodo_cierre_id` null.

**Detalle de formato encontrado durante la prueba:** una fila de `pagos`
quedó con `documento_origen = "V12345678"`, sin el guion esperado
(`V-12345678`). Al revisar el código, `FormularioReportarPago.tsx:209`
ya arma el valor con guion (`` `${documentoTipo}-${documentoNumero}` ``)
en el único commit de Residente (`bf68ba8`) — no se encontró una versión
sin guion en el código commiteado, así que no hizo falta ningún cambio
de código. La fila sin guion es casi con certeza un registro de una
iteración anterior del formulario durante el desarrollo (el módulo se
commiteó de una sola vez, sin commits intermedios), no un bug vigente.
Si en una prueba futura vuelve a aparecer una fila nueva sin guion, sí es
un bug real y hay que revisar con más cuidado.

### Entorno de pruebas

- La cuenta `residente.prueba@vecitap.com` quedó con dos membresías de
  propietario: Edificio Administradora Unión 01A y Torre Ida 01A.
  Pendiente de limpieza en la Fase 9.
- Para probar la rama del saldo `null` hubo que cambiar temporalmente
  `unidades.inquilino_ve` a `'mes'` en Torre Ida 01A y la `relacion` de
  la membresía a `'inquilino'`. Ambos cambios **ya fueron revertidos** —
  ninguna unidad de la base tiene `inquilino_ve='mes'` de forma
  permanente.
- Queda un pago de prueba en estado `'reportado'` (123 USD, Pago móvil,
  Torre Ida 01A). Sumado a la lista de limpieza de la Fase 9.

Implementado:
- Rutas reales `app/(residente)/mi/[unidadId]/{recibo,reportar,pagos}`
  (subrutas, no estado de tabs en memoria) + layout con selector de
  unidad, tarjeta de saldo y navegación entre pestañas.
- Las 4 correcciones pendientes del formulario de pagos, todas aplicadas
  en `FormularioReportarPago.tsx`:
  1. Comprobante restringido a jpg/png/pdf validando la **firma real** del
     archivo (`lib/archivos.ts`, lee los bytes de cabecera), no la
     extensión ni el `type` que reporta el navegador.
  2. Scroll automático (`scrollIntoView`) hasta el aviso cuando falla la
     validación.
  3. Cédula/RIF como `<select>` V/E/G/J + input numérico (antes texto
     libre), obligatorio solo cuando el campo se renderiza (método "Pago
     móvil").
  4. Campos obligatorios marcados con `*` y validados antes de enviar.
- `signUp` y la pantalla de aceptar invitación (`Invitacion.tsx`) quedaron
  **fuera de alcance** de esta migración — código presente, sin punto de
  entrada. Detalle bajo Fase 5 más abajo.

### La cadena del saldo

Costó trabajo reconstruirla y no estaba escrita en ningún lado — queda acá
para no tener que rehacerlo:

```
mis_unidades() → saldo_visible(unidad_id) → saldo_unidad(unidad_id)
```

La vista `saldos_actuales` (que usa el lado admin) también llama a
`saldo_unidad` — hay **una sola implementación** del cálculo, no dos que
puedan desalinearse.

- `saldo_visible` devuelve `NULL` **a propósito** cuando `relacion =
  'inquilino'` y la unidad tiene `inquilino_ve = 'mes'` — la base oculta el
  saldo deliberadamente en ese caso, no es un dato faltante ni un error.
- El saldo es **acumulado**: arranca del último corte mensual, suma los
  recibos cerrados posteriores y resta los pagos conciliados y los
  ajustes. Por eso **no tiene por qué coincidir** con el total de un
  recibo individual — los dos números pueden ser correctos y distintos a
  la vez, y eso hay que poder explicarlo si alguien pregunta por qué no
  cuadran.
- La mora **ya está incluida** dentro del total (`saldo_unidad` la suma
  dentro de `v_cond`, junto con cuota y directos). Se devuelve aparte solo
  para mostrarla desglosada — sumarla de nuevo sobre el total sería
  contarla dos veces.

### Operador — VALIDADO

Verificado por lectura de código, `npm run build`, `npm run lint` y
pruebas manuales con una cuenta de operador real
(`operador.prueba@vecitap.com`, 2026-09-26): lectura, navegación y
escritura, con las salvedades de abajo.

Casos probados con cuenta real, todos OK:
- Carga de cartera, KPIs, morosidad, tasa BCV y cobros automáticos con
  datos reales, sin errores en consola.
- Cifras, columnas y etiquetas comparadas contra `operador.html`:
  coinciden.
- Ficha de cliente (las 5 secciones) comparada contra el original,
  incluido un cliente con casi ningún dato cargado.
- Búsqueda por nombre y por RIF, cada filtro por separado, y filtro +
  búsqueda combinados. Administradora Baja (`cancelada`) solo aparece en
  "Todos", igual que en el original.
- Exportar CSV: columnas, eñes, cero inicial del teléfono y montos
  correctos al abrir en Excel.
- Recarga en tema oscuro: sin parpadeo ni errores de hidratación.
- Gate: sin sesión → `/entrar?volver=%2Foperador`; una cuenta de
  residente (sin fila en `operadores`) rebota a `/`.

Escritura probada y aprobada:
- "Correr ahora" (cobros automáticos): 0 cobros / $0, igual que lo que
  hace el cron — seguro de correr antes del 1 de octubre porque todavía
  no hay ningún `proximo_cobro` vencido en la cartera de prueba.
- Guardar suscripción (acción #4 del inventario de escritura) en Cliente
  55 Casas, con ida y vuelta (cambiar y volver a dejar como estaba).
- Generar cobro (#5) en Casas: desde `2026-09-26` hasta `2026-10-25`,
  `proximo_cobro` pasó a `2026-10-26`. Paridad `null`/`undefined`
  confirmada: `p_desde` tiene `DEFAULT NULL` en la función, así que
  omitir la clave (lo que hace `undefined` acá) y mandar `null` explícito
  (como hacía `operador.html:649`) llegan al mismo resultado — no era una
  divergencia real, quedaba pendiente de confirmar y ya se confirmó.
- Anular (#6) ese mismo cobro.
- Cobro dentro del recibo (#7), incluido el desvío aprobado más arriba:
  carga el valor real al abrir la ficha, escenario 1→2→1 sin reabrir, y
  bajar a 0 muestra "apagado" al instante. Verificado directo en la base:
  una sola fila (sin duplicados).

No ejecutadas, por decisión (no por limitación técnica) — la paridad con
el original quedó verificada por lectura de código en ambos casos:
- "Guardar la de hoy" (#1): una tasa cargada a mano queda fija todo el
  día — `traer_tasa_bcv` (el cron) la respeta porque filtra
  `where fuente = 'dolarapi'`, así que no la pisa. No se ejecutó porque
  hubiera dejado una tasa manual falsa activa en la única instancia
  compartida por el resto de las pruebas (Residente incluido) hasta la
  próxima corrida real.
- "Pagado" (#6): mismo `update` que "Anular", con el literal `'pagado'`
  en vez de `'anulado'` — no se ejecutó por ser la contraparte exacta de
  una acción ya probada, sin lógica adicional que valga la pena verificar
  a mano.

No bloqueante, para tener en cuenta:
- El cliente "55 Torres" figura activo con 3 edificios y 0 unidades —
  parece un dato de prueba incompleto en `vecitap-pruebas`, no un error
  de la migración.
- En Excel, `proximo_cobro` se muestra según la configuración regional
  (`2026-10-01` aparece como `10/1/2026`) — es formato de Excel al abrir
  un CSV, no algo que dependa del código migrado.

Implementado:
- Ruta real `app/(interno)/operador/page.tsx` (Server Component): gate de
  sesión + `es_operador()` (defensa en profundidad — proxy.ts ya bloquea
  `/operador/*` a quien no es operador, ver proxy.ts), carga la cartera y
  el estado de las tareas automáticas, y se lo pasa a un Client Component.
- `components/operador/ConsolaOperador.tsx`: KPIs, panel de morosidad,
  panel de tasa BCV (cargar a mano / traer ahora), panel de cobros
  automáticos (correr ahora), búsqueda/filtro, tabla de cartera,
  exportar CSV. "Actualizar" y las acciones ahora usan
  `router.refresh()` en vez del `cargar()` manual del original.
- `components/operador/FichaCliente.tsx`: panel lateral con Suscripción,
  Contacto, Cobros, "cobro dentro del recibo" y Sus edificios — mismas
  mutaciones que el original (upsert de `suscripciones`, `generar_cobro`,
  marcar cobros, upsert de `conceptos_cobro`).
- `lib/operador/`: `tipos.ts`, `planes.ts` (PLANES/DESCUENTO + cálculo de
  la cuota prevista), `metricas-cartera.ts` (KPIs agregados) y
  `exportar-cartera.ts` (construcción del CSV) — lógica de negocio movida
  fuera de los componentes, mismo patrón que Residente.
- `lib/formato.ts`: agregadas `usd0` y `num0` (antes solo en
  `operador.html`, ahora compartidas).
- **No se portó** la pantalla de conexión manual a Supabase (`Conexion`,
  `CONFIG` editable en pantalla) ni el login propio del operador
  (`Entrar` en `operador.html`): quedaron obsoletos por el nuevo diseño,
  no diferidos. La URL/clave de Supabase vienen de variables de entorno
  (Fase 1) y el login es el mismo `/entrar` compartido por los tres roles
  (Fase 3) — no hace falta una pantalla propia por módulo.

**Desvío deliberado del original, aprobado (2026-09-26)** — encontrado
durante la validación manual, en `FichaCliente.tsx`, sección "Cobro
dentro del recibo":

- **Bug heredado:** `operador.html:823-826` usa un `<input
  defaultValue={String(servicio?.monto ?? 0)}>` — no controlado. Como
  `servicio` carga de forma asíncrona (llega después del primer render),
  React nunca vuelve a sincronizar ese campo con el valor real: el input
  se queda mostrando "0" aunque la base tenga otro monto guardado.
  Confirmado que `operador.html` reproduce el mismo síntoma con el mismo
  cliente de prueba.
- **Por qué se corrige y no se deja igual que el original:** el campo
  guarda `onBlur`, que dispara con solo entrar y salir del campo — sin
  el fix, eso alcanzaba para pisar en silencio un monto real por 0 (y
  desactivar el cobro) sin que nadie editara nada a propósito. Es un
  riesgo de pérdida de datos, no solo un problema visual.
- **Corrección aplicada (solo en el archivo migrado, `operador.html` NO
  se tocó — su versión de referencia vive en `main`, congelada, y se lee
  con `git show main:operador.html`):**
  1. El campo pasa a ser un input controlado, sincronizado con `servicio`
     apenas llega del fetch — mismo patrón que ya usan todos los demás
     campos de esta ficha.
  2. `guardarServicio` no escribe nada si el monto no cambió respecto al
     valor ya guardado — entrar y salir del campo sin editarlo deja de
     escribir en la base.
  3. La rama de `insert` ahora pide la fila recién creada
     (`.select().single()`) y la guarda en el estado, para que un
     segundo guardado sin reabrir la ficha haga `update` y no inserte
     una fila duplicada — cierra el bug heredado de doble-insert que ya
     estaba anotado en el inventario de escritura de Operador.
  4. La rama de `update` también pide la fila guardada
     (`.select().single()`) y refresca el estado, por el mismo motivo que
     el punto 3 — no era solo "una escritura de más": sin esto, cambiar
     1→2 y volver a 1 sin reabrir la ficha comparaba el segundo guardado
     contra el `servicio` viejo (1), la guarda del punto 2 lo cancelaba
     por "no cambió", y la base quedaba en 2 mientras la pantalla seguía
     mostrando 1 — un desfase silencioso entre lo mostrado y lo guardado,
     detectado y corregido antes de validar la escritura de este módulo.

### Entorno de pruebas (Operador)

- Cliente 55 Casas quedó con un cobro anulado (`2026-09-26`) y una fila
  de `conceptos_cobro` en monto 0 e inactiva, ambos de las pruebas de
  escritura de esta sesión. Sumar a la limpieza de Fase 9.
- La cuenta `operador.prueba@vecitap.com` también debe eliminarse o
  desactivarse en Fase 9.

### Admin — Sesión 1: construida, sin validar

Inventario completo en `docs/inventario-admin.md` (no se toca durante la
construcción — es la referencia fija de las dos sesiones). Alcance de la
Sesión 1: componentes compartidos, ruteo, gate de rol, Inicio,
Propietarios (con Ficha, Datos, Alta, Importar unidades, Cargar saldos),
Cobros y Cierre del mes. **Nadie ejecutó ninguna acción de escritura
contra la base durante la construcción** — la validación manual con
`admin.prueba@vecitap.com` sobre Administradora Baja queda pendiente
(la hace Nicolás).

Decisiones tomadas al revisar el inventario (registradas también en
`docs/casos-de-uso-mejorados.md`):
- **Roles:** paridad con `app.html` — sin distinción por sección todavía.
  `proxy.ts` gatea `/admin/[orgId]/*` con
  `tiene_rol(orgId, ['propietario_cuenta','administrador','contador','junta'])`,
  fail-closed como `/operador`. El layout de `[edificioId]` verifica además
  que el edificio esté en `edificios_visibles()` y, si no, `notFound()`
  (mismo patrón que `/mi/[unidadId]/layout.tsx`).
- **Umbral de saldo:** unificado contra `estado` de `saldos_actuales` y
  `UMBRAL_SALDO`/`contarPorEstadoUnidad()` de `lib/estados-unidad.ts` — se
  eliminaron los literales `0.01`/`0.009` que tenía `app.html` en Inicio,
  Propietarios y Ficha (ver inventario, sección 5f).
- **Alícuota:** se mantienen 4 decimales (`pct()`, nuevo en `lib/formato.ts`)
  en todos lados, incluida la lista de Propietarios — el original mostraba
  ahí 5 decimales sin el signo `%` (`app.html:1532`), inconsistente con el
  resto de sus propias pantallas; se unificó a 4, como el resto.
- **Ruteo:** `/admin/[orgId]/[edificioId]/<sección>`, edificio como
  segmento de URL (no query param, no estado). Ficha de unidad como
  subruta simple `/propietarios/[unidadId]` — página completa, no un
  drawer superpuesto ni parallel/intercepting routes.

Construido:
- `proxy.ts`: gate por rol para `/admin/[orgId]/*` (ver arriba).
- `components/ui/`: `Aviso`, `Vacio`, `Cargando`, `Flechas`, `Confirmar`
  (nuevos) + tonos `neutro`/`marca` agregados a `Badge` (aditivo, solo
  variables CSS). `lib/formato.ts`: `pct()` agregado.
- `lib/admin/`: `constantes.ts` (MESES/BOLSILLOS/MODOS_COBRO),
  `personas.ts` (vigente/nombreDe/normaliza/normalizarTel/correoValido),
  `tipos.ts`, `metricas.ts` (cálculo de Inicio, usa `contarPorEstadoUnidad`),
  `imprimir-estado.ts` (ventana de estado de cuenta imprimible).
- Ruteo: `app/(admin)/admin/{page,[orgId]/{layout,page},[orgId]/[edificioId]/{layout,page,inicio,propietarios,propietarios/[unidadId],cobros,mes}}`.
  Inicio no tiene componente propio en `components/admin/` — su JSX vive
  directo en `inicio/page.tsx` (no necesitaba estado de cliente).
  `components/admin/`: `EncabezadoAdmin`, `SelectorEdificio`, `NavAdmin`,
  `PrimerEdificio`, `Edificio` (widget de cuadrícula de unidades),
  `Propietarios` (+ `AltaUnidad`, `ImportarUnidades`, `ImportarSaldos`,
  `Ficha`, `DatosUnidad`), `Cobros`, `CierreMes`.
- Nav de la Sesión 1 muestra solo Inicio/Propietarios/Cobros/Cierre del
  mes a propósito — Pagos/Cortes/Accesos/Ajustes se agregan en la Sesión 2,
  no hay enlaces a rutas que todavía no existen.
- `npm run build` y `npm run lint` limpios después de cada bloque.

**Patrón para filas editables con inputs controlados (para reusar en la
Sesión 2):** el lint de este proyecto (`eslint-plugin-react-hooks`) rechaza
tanto sincronizar estado local desde una prop dentro de un `useEffect`
como leer/escribir un `ref` durante el render — los dos atajos típicos
para "resetear un input cuando cambia el valor guardado". La solución que
quedó funcionando en `Cobros.tsx`/`CierreMes.tsx`: cada campo editable es
un subcomponente con su propio `useState(valorInicial)`, y quien lo llama
le pasa `key={`${id}:${valor}`}` — cuando el valor guardado cambia (por
esta misma sesión u otra), React lo remonta con el valor fresco en vez de
dejar un buffer local desactualizado. Nada de `useEffect` ni `ref` para
esto. Pagos/Accesos/Cortes/Ajustes van a necesitar el mismo patrón.

Pendiente, no bloqueante para validar la Sesión 1:
- `ImportarSaldos` (carga de saldos desde Excel/CSV/PDF, app.html:1788-1976)
  necesita `xlsx`/`papaparse` (Excel/CSV) y una lectura de PDF
  (`pdf.js`/`pdfjs-dist`) — ninguno es dependencia del proyecto hoy y no se
  instaló ninguno (instrucción explícita de esta sesión). El componente
  quedó construido con el flujo completo, pero la lectura de archivo real
  está sin implementar — deja un aviso claro en vez de fingir que funciona.
  Decisión pendiente: qué paquete(s) instalar.
- Los íconos de `app.html` (librería `lucide`, vía CDN) no se portaron —
  mismo criterio que ya usaron Residente y Operador (ninguno de los dos
  instaló `lucide-react`). Donde el ícono era decorativo se omitió; donde
  era la única pista visual (Flechas) se usó texto/Unicode.
  **Superado el 28-sep:** con el criterio de paridad visual esto pasó a ser una
  brecha, no una decisión; `lucide-react` está aprobado y entra en el bloque 7.
- Prueba funcional pendiente (fuera de alcance de código): validar con
  `admin.prueba@vecitap.com` contra Administradora Baja.

**Bug real encontrado y corregido en la primera validación manual
(2026-09-27):** con `admin.prueba@vecitap.com` sobre Baja/Torre Ida, todas
las secciones daban 404 pese a que el acceso por RLS es correcto (confirmado
comparando contra `app.html`). Causa:
`app/(admin)/admin/[orgId]/[edificioId]/layout.tsx:30-31` leía el resultado
de `edificios_visibles()` como array plano de uuids (`visibles?.includes(edificioId)`),
siguiendo el tipo generado (`types/supabase.ts:1871`,
`Returns: string[]`) — pero no hay ningún otro punto del código que ya
consumiera ese RPC ni los otros 3 con la misma forma (`orgs_del_usuario`,
`periodos_corrientes`, `unidades_historico`/`unidades_visibles`), así que
nunca se había verificado en runtime si esa forma es la real. Si la función
de la base está declarada `RETURNS TABLE(...)` en vez de
`RETURNS SETOF uuid`/`uuid[]`, PostgREST serializa cada fila como objeto
(`{"edificio_id": "..."}` o `{"id": "..."}`), no como string — `.includes()`
contra un string nunca matchea un objeto, así que el gate fallaba cerrado
para **cualquier** edificio, no solo para accesos ilegítimos. No se pudo
confirmar la forma exacta sin `pg_get_functiondef` (fuera de este repo).
**Corrección aplicada en ese momento:** `idsDeEdificiosVisibles()` (mismo
archivo) toleraba las dos formas — strings sueltos u objetos con
`edificio_id`/`id` — sin debilitar el chequeo: si no reconocía ningún id,
la lista quedaba vacía y el gate seguía fallando cerrado igual que antes.

**Actualización 2026-09-27 (tarde):** por decisión de Nicolás,
`idsDeEdificiosVisibles()` se eliminó y el layout volvió a
`visibles?.includes(edificioId)` directo — esta sesión no repitió la
verificación con `pg_get_functiondef`, así que la forma real de
`edificios_visibles()` sigue sin confirmarse por esa vía; la decisión de
sacar la tolerancia se toma como dada, no se re-audita acá. De paso se
sacaron los logs `[DIAG-ADMIN]` (de `proxy.ts` y de los dos layouts, ya
cumplieron su función de diagnóstico) y se agregó `lib/validacion.ts`
(`esUuid()`), usada en `proxy.ts` y en cada layout/page que recibe
orgId/edificioId/unidadId crudo del URL, antes de la primera consulta o
RPC. Los otros 3 RPCs `string[]` sin consumidor real (`orgs_del_usuario`,
`periodos_corrientes`, `unidades_historico`/`unidades_visibles`) quedan en
la misma situación — no bloquea nada hoy porque ninguno se usa todavía.

### Entorno de pruebas (Admin) — preparado, todavía sin usar (la Sesión 1 no ejecutó ninguna escritura)

- Organización de pruebas: **Administradora Baja**
  (`a91054da-5afa-47e1-98b7-028fb26b9f7a`). Ficticia. Suscripción
  `cancelada` a propósito: no bloquea módulos (`modulo_activo` no consulta
  suscripciones) y la tarea de cobros automáticos la ignora, así que queda
  aislada de la facturación real. **No reactivar la suscripción.**
- Períodos en el edificio Torre Ida (`f51676d7-80ff-4812-8830-6307267baecf`):
  agosto 2026 cerrado, septiembre 2026 abierto. El otro edificio de Baja no
  tiene períodos cargados.
- Cuenta `admin.prueba@vecitap.com`, rol `administrador` en Baja (membresía
  `3320f4e4-a6de-4ead-89b7-0923c11eb41c`). Probada: entra a `app.html` y ve
  Baja.
- `residente.prueba@vecitap.com` (la misma cuenta de las pruebas de
  Residente, ver arriba): residente propietario en Baja (Torre Ida 01A) y en
  Administradora Unión. El pago de prueba de 123 USD en estado `reportado`
  (de la validación de Residente) está en Baja, no en Unión.
- **Administradora Unión** la está usando el socio comercial desde el lunes
  (2026-09-28) para cargar datos de prueba con los HTML de `main`. Ninguna
  prueba de escritura de Admin se hace en Unión — queda reservada para el
  socio.
- **Regla mientras haya una sola base de datos compartida:** nada de
  migraciones de esquema ni acciones de alcance global (cargar la tasa BCV a
  mano, correr cobros automáticos) sin coordinarlo antes con el socio — las
  pruebas de Admin y las suyas conviven en la misma instancia.
- Pendiente de Fase 9: eliminar o desactivar `admin.prueba@vecitap.com` y su
  membresía en Baja (`3320f4e4-a6de-4ead-89b7-0923c11eb41c`).

---

### Reescritura contra `main` — 28-sep (bloques 0 a 6 construidos)

**Cambio de criterio de Nicolás (28-sep).** La referencia funcional y visual de la
Fase 4 pasa a ser **la versión actual de los HTML de `main`**, que Gustavo ya probó
a fondo. La app Next tiene que hacer y parecer exactamente lo mismo; lo único que
cambia es la estructura (rutas por rol, Server/Client Components, lógica en
`lib/`, tipado estricto, tokens de `app/globals.css`).

Consecuencias:

1. **Los desvíos de `docs/casos-de-uso-mejorados.md` se revierten**, salvo los que
   corrigen un riesgo de pérdida o corrupción de datos, o de seguridad. Cada uno
   de los 22 casos quedó marcado ahí (REVERTIDO / MANTENIDO / PORTADO / RESUELTO /
   PENDIENTE) con su motivo en una línea, más una tabla resumen al principio.
2. **Un bug de `main` se copia tal cual**, salvo que arriesgue datos.
3. **Lo obsoleto por arquitectura no se porta** (conexión manual a Supabase, logins
   propios por módulo): lo reemplazan las variables de entorno y `/entrar`.

**Por qué había tanto sin portar en módulos ya validados:** los HTML crecieron
después de que se migraran. Residente se migró de `residente.html` de 1.159 líneas
(09-sep) y hoy `index.html` tiene 1.774; Operador se migró de 918 líneas (07-sep) y
hoy tiene 1.174; y `docs/inventario-admin.md` se hizo sobre `app.html` de 5.318
líneas, mientras que `admin.html` tiene 6.093. "Residente VALIDADO" y "Operador
VALIDADO" siguen siendo ciertos **contra el HTML que se migró**, no contra `main`
de hoy.

El inventario nuevo, pantalla por pantalla y acción por acción, está en
[`docs/inventario-main.md`](inventario-main.md) — reemplaza a
`docs/inventario-admin.md` como referencia viva.

#### Construido (build y lint verdes en cada bloque)

| Bloque | Alcance |
|---|---|
| 0 | El inventario de `main` |
| 1 | Admin · **Pagos**: registrar, conciliar con el banco, exoneraciones, visor de comprobante, purga de vencidos |
| 2 | Admin · **Cortes de cuenta** + el recibo en papel unificado con Residente |
| 3 | Admin · **Estadísticas** (pantalla nueva del socio) |
| 4 | Admin · **Ajustes** + logo de la administradora + `NuevoEdificio` de vuelta a Ajustes |
| 5 | Admin · armazón: columna lateral oscura, `mis_modulos`, tasa del BCV en el encabezado, pestaña Vigilantes en Accesos, recuperación de clave |
| 6 | Reversión de desvíos (umbrales, alícuota, 2 tonos, cédula, obligatorios) + lectura real de Excel y PDF |
| 7 | `lucide-react` (íconos, caso 13) + Residente: banda oscura y pestañas |
| 8 | Residente · **Mis visitas** (invitar, QR en canvas, vehículos, quién entró) |
| 9 | Operador · `PanelModulos` + campo de clave con ojo en su login |
| 10 | Garita · fundaciones: ruta, gate en `proxy.ts`, tema, armazón y "falta un paso" — **validado en lectura y navegación** (28-sep, ver abajo) |
| 11 | Garita · **Entrada**: cámara, lectura de QR, veredicto a pantalla completa, visita sin anunciar — **validado en lectura y escritura** (28-sep, ver abajo) |
| 12 | Garita · **Adentro**, **Consultar** y **Bitácora** — **validado en lectura y escritura** (28-sep, ver abajo) |

Los 12 bloques de la reescritura están construidos y completos. Lo que falta
es validar manualmente los módulos que todavía no se probaron con una cuenta
real — Garita **ya no** está en esa lista: los bloques 10, 11 y 12 quedaron
validados el 28-sep (10 en lectura y navegación; 11 y 12 en lectura y
escritura).

Garita ocupa tres bloques porque es un módulo propio, del tamaño de Residente, no
un archivo suelto — ver "Ruta de la garita" más abajo.

#### Decisiones tomadas en estos bloques

- **El recibo en papel vive una sola vez.** En `main` el mismo código está dos
  veces, byte a byte (`admin.html:htmlRecibo` e `index.html:papelRecibo` —
  comprobado con `diff`, solo cambia el nombre de la función). Acá es
  `lib/recibo-papel.ts` y lo usan Admin y Residente.
- **La columna lateral reemplaza a `NavAdmin`/`SelectorEdificio`/`EncabezadoAdmin`**,
  que se borraron. El armazón (`components/admin/MarcoAdmin.tsx`) vive en el layout
  de `[orgId]`, que es donde está en `main`: una sola columna para toda la
  organización, no una por edificio. El layout de `[edificioId]` queda solo como
  gate.
- **El caso 1 se revierte pese a la decisión anterior.** `docs/estado-migracion.md`
  decía explícitamente que los 3 tonos de `TarjetaSaldo.tsx` eran una decisión
  aprobada y que no se revirtiera "por parecer distinto al original". El criterio
  del 28-sep la reemplaza. Queda anotado en los dos documentos.
- **Excel y PDF se leen de verdad** (revierte la decisión del 27-sep de quedarse en
  CSV): `xlsx` 0.20.3 desde `cdn.sheetjs.com` —**no** el 0.18.5 congelado del
  registro de npm— y `pdfjs-dist`. Los dos entran por `await import(...)`, así que
  sus chunks (480 KB y 433 KB) solo se bajan cuando alguien elige un archivo.
  Verificado contra los manifiestos del build: los referencian únicamente
  `/admin/.../pagos` y `/admin/.../propietarios`, y ninguna ruta de `/mi/*`.
- **`pdfjs-dist` va en 6.3.289, no en la 3.11.174 de `main`** — desvío de seguridad
  registrado como caso 23, **aprobado por Nicolás el 28-sep**. CVE-2024-4367 (alta,
  8,8) afecta a `≤ 4.1.392`: un PDF preparado a propósito puede ejecutar
  JavaScript en el origen que lo abre, y acá el PDF del banco se lee en el
  navegador, en el mismo origen que la sesión de Supabase.
- **Bloque 7 (íconos + banda de Residente), cerrado.** `lucide-react` 0.469.0
  (misma versión que `main` carga por CDN, `--save-exact`). El caso 13 resultó
  ser una brecha solo de Admin: `index.html`, `operador.html` y `garita.html`
  no usan lucide en `main` (verificado por conteo), así que la banda oscura de
  Residente se portó **sin íconos**, igual que main — agregárselos habría sido
  una mejora no pedida. El detalle completo de qué ícono va en qué pantalla
  quedó en `docs/inventario-main.md`, sección 6. La pestaña "Mis visitas" ya
  aparece cuando el edificio tiene el módulo `garita` activo, pero todavía
  lleva a un 404 hasta que el bloque 8 construya esa ruta.
- **Bloque 8 (Residente · Mis visitas), cerrado.** `app/(residente)/mi/[unidadId]/visitas/page.tsx`
  gatea por el módulo `garita` del lado del servidor (`notFound()` si está
  apagado — a diferencia de main, acá sí hay una URL propia que alguien
  podría visitar directo) y trae `invitaciones_visita`, `mis_visitas` y
  `vehiculos` en paralelo. Las cuatro secciones de main quedaron portadas:
  `InvitarVisitas.tsx` (V1/V2), `MisVehiculos.tsx` (V3/V4) y
  `QuienHaEntrado.tsx` (lectura de `mis_visitas`). `qrcode` 1.5.4 se instaló
  por npm (`--save-exact`, misma versión que main baja por CDN) y
  `lib/residente/tarjeta-visita.ts` tiene el QR y el canvas de la tarjeta.

  **El SQL de `crear_invitacion_visita`/`anular_invitacion_visita`** (pedido
  con la consulta que quedó acá, corrida por Nicolás contra `vecitap-pruebas`)
  confirmó reglas que no estaban documentadas y que ahora aplica el cliente:
  `p_hasta` tiene que ser futura y a lo sumo 30 días adelante (lo valida la
  función, no el formulario); `p_documento`/`p_placa` se normalizan en la
  base (mayúsculas, sin caracteres raros) y `p_usos` se clampa entre 1 y 50;
  el código lo genera la base (`gen_random_bytes`), nunca el navegador; y
  `anular_invitacion_visita` autoriza por `unidades_visibles()` (mismo
  criterio de RLS que ya filtra qué unidades ve la sesión) o `puede_operar`,
  así que alcanza con mandarle el id de la invitación. Las dos funciones son
  `SECURITY DEFINER` con `search_path` fijo, correctamente — ninguna de las
  dos está en la lista de funciones de seguridad de `AGENTS.md`, pero
  conviene tenerlas presentes si se tocan en el futuro: son las que deciden
  quién puede crear o anular un acceso a un edificio.
  **`MisVehiculos.tsx` preserva un detalle de main:** el formulario tiene un
  solo campo "Marca y modelo" (no dos), porque `main` nunca conecta su
  `auto.modelo` a ningún input — `modelo` siempre queda `null`. Es un bug de
  main sin riesgo de datos, se copia tal cual (criterio del 28-sep).
- **Bloque 9 (Operador · PanelModulos + login), cerrado.** `components/operador/PanelModulos.tsx`
  se insertó en `FichaCliente.tsx` entre "Suscripción" y "Contacto" (mismo
  lugar que main), usando `modulos_de`/`fijar_modulo`/`soltar_modulo` —
  las tres ya estaban tipadas en `types/supabase.ts` desde el 28-sep, sin
  sorpresas. El toggle "Habilitado"/"Apagado" y el resto de las piezas
  (excepciones por edificio, alta de excepción con 2+ edificios) son fieles
  a `operador.html:709-849`, con los tokens de `globals.css` en vez de los
  colores propios de `operador.html`.

  **El "campo de clave con ojo en el login del Operador" resultó ser un
  pendiente ya resuelto, no código nuevo.** A diferencia de main (donde
  `operador.html` tiene su propia pantalla de login con un
  `<input type="password">` pelado), Operador en el port **no tiene login
  propio**: `/operador` ya redirigía a `/entrar?volver=/operador` desde antes
  de este bloque, y `/entrar` es compartido por los cuatro roles desde el
  bloque 5 — con `CampoClave` (el campo con ojo) puesto ahí una sola vez para
  todos. El inventario lo arrastraba como pendiente porque describía
  `operador.html` tal cual es en `main`, no lo que ya construyó la
  arquitectura compartida. Verificado también que no hay ningún otro
  `type="password"` suelto en `components/operador/` ni en `app/(interno)/`.
- **Bloque 10 (Garita · fundaciones), cerrado.** Ruta
  `app/(garita)/garita/[edificioId]/…` — **sin `orgId`**, por el resultado de la
  verificación de RLS (ver "Ruta de la garita"). Gate en `proxy.ts` con
  `edificios_del_vigilante()`, y defensa en profundidad en el layout de
  `[edificioId]` con `garita_edificios()`, que además es lo que da el nombre del
  edificio y llena el selector. `esUuid()` antes de cualquier consulta, igual que
  el resto. `/destino` ganó su rama de vigilante: `administra_algo()` no lo
  cuenta, así que sin ella un vigilante caía en `/mi` y veía la pantalla de
  aceptar invitación de un residente.

  **El login resultó ser un pendiente ya resuelto, igual que en el bloque 9.**
  `garita.html:364-450` tiene su propia pantalla con tres modos (entrar · "Es mi
  primera vez" · "Olvidé mi clave") y campo con ojo; el `/entrar` compartido del
  bloque 5 ya tiene los cuatro (esos tres más `clave-nueva`) y `CampoClave`. La
  garita no necesita pantalla propia — el inventario lo arrastraba porque
  describía `garita.html` tal cual es en `main`, no lo que ya resolvió la
  arquitectura compartida.

  **Tema: la garita usa el de toda la app** (revisión del 28-sep, ver abajo).
  `ThemeProvider` y el script anti-parpadeo quedaron **como estaban antes del
  bloque 10** — una sola clave, `vecitap-tema`, sin parametrizar. Lo que sí es
  propio del módulo son los tamaños (`app/(garita)/garita.css`) y los tokens
  `--veredicto-si`/`--veredicto-no`, agregados a `globals.css` en los dos temas;
  `--verde`/`--rojo` **no** se pisaron.

  **Andamio temporal, a propósito:** las cuatro vistas eran `<EnConstruccion>`
  (`components/garita/EnConstruccion.tsx`) hasta que los bloques 11 y 12 las
  reemplazaron — el archivo se borró en el bloque 12, cuando ya no quedaba
  ningún `<nav>` que llevara a él.

- **Bloques 11 y 12 (Garita · las cuatro vistas) — VALIDADOS EN LECTURA Y
  ESCRITURA (28-sep).** Construidos el 28-sep y probados a mano por Nicolás
  con la cuenta `vigilante.prueba@vecitap.com` sobre Torre Ida: las cuatro
  vistas y las cuatro acciones de escritura (`garita_entrada`,
  `garita_avisar`, `garita_salida`, `garita_nota`) se ejercieron contra la
  base. Con esto Garita queda validada de punta a punta salvo el único
  pendiente que ya arrastraba el bloque 10 ("Falta un paso" con un código de
  invitación real, que necesita una segunda cuenta de vigilante sin garita
  asignada — ver el final de este documento). Las cuatro vistas de
  `garita.html:630-896` están reescritas
  como componentes de cliente propios
  (`components/garita/Vista{Entrada,Adentro,Consultar,Bitacora}.tsx`), una
  por ruta, con sus 10 llamadas a `garita_*` conectadas (6 de lectura + las 4
  de escritura).

  - **Entrada** (`VistaEntrada.tsx`): `garita_validar` (código QR o escrito a
    mano) con el veredicto a pantalla completa, `garita_visitante`
    (autocompletado por cédula, debounce 350ms), y "Registrar entrada"
    (`garita_entrada` + `garita_avisar`) en los dos caminos — el veredicto y
    "Visita sin anunciar".
  - **Adentro** (`VistaAdentro.tsx`): `garita_dentro` con refresco automático
    cada 60s (para el relevo de turno, igual que garita.html:1004-1009), un
    botón "Actualizar" y "Registrar salida" (`garita_salida`).
  - **Consultar** (`VistaConsultar.tsx`): `garita_vehiculos` (debounce 280ms,
    mínimo 2 caracteres) y el directorio del edificio, filtrado en memoria
    sobre el mismo directorio que ya trajo el layout (máximo 60 filas) — vista
    **completa**, no tiene ninguna acción de escritura.
  - **Bitácora** (`VistaBitacora.tsx`): `garita_bitacora` (el día completo,
    200 filas como máximo, recarga sola al cambiar la fecha) y "Anotar"
    (`garita_nota`).

  **Las 4 acciones de escritura se conectaron después de confirmar su SQL
  real con `pg_get_functiondef`** (pedido explícito de Nicolás en esta
  sesión — el mismo criterio que ya evitó el bug de `edificios_visibles()`
  de la Sesión 1 de Admin: no asumir la forma de un RPC sin haberla visto).
  Acá sí hizo falta: la nota anterior de este mismo documento sobre
  `p_unidad` (ver "Dos detalles de los tipos" más arriba) decía justo lo
  contrario de lo que confirmó el SQL real. Lo que se verificó de cada una:

  | Función | Toca | Obligatorio verificar | Idempotente |
  |---|---|---|---|
  | `garita_entrada` | `visitas` (insert), `bitacora` (insert "entrada"), `visitantes` (upsert si hay documento), `invitaciones_visita` (`usos+1` si hay invitación, revalida vigencia/estado/cupo ahí mismo) | `permitir_garita(p_edificio)`; unidad pertenece al edificio si se manda; nombre no vacío | **No** — cada llamada crea una visita nueva |
  | `garita_avisar` | `cola_correo` (insert, uno por destinatario de `destinatarios_de(unidad_id)` con correo) | `permitir_garita(r.edificio_id)`, resuelto de la visita (el único parámetro es `p_visita`) | No, pero se llama una sola vez por entrada; cada insert va en su propio `exception when others` — un correo roto no tumba a los demás ni a la entrada ya registrada |
  | `garita_salida` | `visitas` (update a `salio`), `bitacora` (insert "salida") | `permitir_garita(r.ed)`, resuelto de la visita | **Sí** — si `estado <> 'dentro'` no hace nada, `return` sin error |
  | `garita_nota` | `bitacora` (insert únicamente) | `permitir_garita(p_edificio)`; texto no vacío; `p_tipo` restringido a `novedad`/`ronda`/`relevo` (nuestro `<select>` ya solo ofrece esas 3) | No — inmutable por diseño, no hay ningún `update`/`delete` sobre `bitacora` en todo el esquema de Garita |

  `permitir_garita(p_edificio)` es el punto único de autorización de las 6
  funciones `garita_*` de escritura y de `garita_validar`/`garita_visitante`
  también (las dos llaman a `permitir_garita` aunque sean de lectura) — no
  está en la lista de funciones de seguridad de `AGENTS.md` (que lista
  `puede_operar`/`tiene_rol`/`es_operador`/etc.), pero cumple el mismo papel
  para este módulo y conviene tenerla presente si se la toca. No se pidió su
  SQL en esta ronda (no cambia nada del lado del cliente); si hiciera falta
  auditarla, es la candidata obvia.

  **`garita_validar` no es de solo lectura**, aunque esté documentada así en
  `docs/inventario-main.md`: si el código no existe, inserta ella misma un
  rechazo en `bitacora` (`tipo='rechazo'`) antes de devolver el veredicto —
  "para que si alguien prueba códigos al azar en la puerta, quede asentado"
  (comentario del propio SQL). El código ya conectado en el bloque 11 es fiel
  a esto: llama a la función normalmente y solo lee el resultado, sin asumir
  que era de solo lectura ni intentar replicar el registro por su cuenta —
  el insert es un efecto de la función, no algo que dependa del cliente.
  `garita_visitante` sí es `STABLE` de verdad (sin ningún `insert`/`update` en
  el cuerpo): el código que ya la llama (autocompletado por cédula) es
  puramente de lectura, sin ajustes.

  **Corrección de comportamiento encontrada al leer el SQL, aplicada en el
  bloque 11 (no en una sesión anterior):** `p_unidad` de `garita_entrada` **no
  tiene `DEFAULT`** en la firma real — a diferencia de `p_documento`/
  `p_placa`/`p_invitacion`/`p_nota`, que sí. El tipo generado (`p_unidad:
  string`, sin `| null`) no es un error del generador: refleja bien que el
  parámetro es obligatorio. Lo que no expresa es que la función acepta `NULL`
  como valor de ese parámetro obligatorio (lo comprueba ella misma). Los dos
  puntos donde se llama (`registrarEntradaDesdeVeredicto`, `registrarSinAnunciar`
  en `VistaEntrada.tsx`) mandan siempre `p_unidad` — con el uuid real o con
  `null` explícito — nunca lo omiten; se castea a
  `Database["public"]["Functions"]["garita_entrada"]["Args"]` en la llamada
  porque el tipo generado no admite `null` ahí, con el motivo comentado en el
  código. Esto reemplaza la nota anterior de este documento que decía mandar
  `undefined` — esa nota nunca se verificó contra el SQL real y estaba al
  revés (ver "Dos detalles de los tipos" arriba, donde queda tachada).

  **Blindaje contra reenvíos, según cada función:** `garita_entrada` y
  `garita_nota` no son idempotentes, así que sus botones se deshabilitan
  mientras la llamada está en curso (`enviandoSinAnunciar`/`enviandoNota`); el
  veredicto, en cambio, se cierra de inmediato al tocar "Registrar entrada"
  (igual que garita.html:612), lo que ya alcanza para no poder tocarlo dos
  veces. `garita_salida` es idempotente (confirmado en el SQL), así que
  alcanza con deshabilitar el botón de esa fila nada más por prolijidad
  visual, no por riesgo real de duplicar nada.

  **Un detalle de paridad que se corrigió de paso, al releer `garita.html`
  con más cuidado:** el veredicto negativo (código inválido/vencido/anulado)
  también muestra los datos de quién intentó entrar
  (`garita.html:602-607,626` arma `datos` antes del `if(r.valido)` y lo pasa
  en los dos casos) — la primera versión de `VistaEntrada.tsx` solo lo hacía
  en el camino válido; quedó corregido en esta misma pasada.

  Piezas nuevas, compartidas entre las cuatro vistas:

  - **`components/garita/DirectorioContexto.tsx`**: el layout de
    `[edificioId]` trae `garita_directorio()` **una sola vez** por edificio
    (igual que `cargarEdificio()` en garita.html:995-1002) y lo reparte por
    contexto — Entrada (select de unidad) y Consultar lo reusan sin volver a
    pedirlo al cambiar de pestaña, a diferencia de si cada ruta lo pidiera por
    su cuenta.
  - **`hooks/useLectorQR.ts`**: cámara + `BarcodeDetector` nativo con `jsQR`
    como respaldo (garita.html:523-591). A diferencia del original, que baja
    `jsQR` por CDN (`import()` a una URL de jsdelivr), acá es
    `jsqr` 1.4.0 por npm (`--save-exact`) con `import()` dinámico — mismo
    efecto de no bajar el chunk salvo que haga falta, sin depender de un CDN
    externo en tiempo de ejecución. Ninguna de las dos APIs de navegador tiene
    tipos en TypeScript 5.9 (verificado contra `lib.dom.d.ts`): se agregaron
    `types/barcode-detector.d.ts` y `types/jsqr.d.ts`.
  - **`lib/garita/pitido.ts`**: el pitido (880/220Hz) y la vibración del
    veredicto (garita.html:292-303), envueltos en `try/catch` como el
    original — son un plus, no una condición para operar la garita.
  - **`lib/formato.ts`**: se agregaron `horaCorta()` (solo hora:minuto, para
    Adentro y Bitácora) y `hoyLocalISO()` — el "hoy" en la zona horaria del
    navegador, no en UTC como el `hoyISO()` que ya usan Pagos/Cierre del
    mes/Operador. Hace falta uno propio para el selector de fecha de
    Bitácora: con el `hoyISO()` normal, después de las 20:00 hora de
    Venezuela el selector ya abriría en el día siguiente.

  **Lección de lint, para las próximas vistas con carga periódica o
  reactiva:** el rechazo a `setState` sincrónico dentro de un efecto (ver
  "Patrones nuevos" más abajo) también alcanza a **llamar dentro del efecto a
  una función nombrada que internamente hace `setState`**, aunque sea
  `async` y el `setState` ocurra después de un `await` — no es una cuestión
  de sincronía real, el lint lo rechaza igual. Apareció en `VistaAdentro.tsx`
  (`cargar()` llamada al montar) y en `VistaBitacora.tsx` (`setCargando(true)`
  síncrono al principio del efecto). La solución: la carga que dispara el
  efecto va **inline**, con `.then()` directo sobre la llamada a Supabase
  dentro del propio efecto (con su `vivo` para no pisar un fetch viejo); una
  función aparte (`cargar`, con `useCallback`) queda solo para lo que se
  dispara **fuera** de un efecto — un botón, un `setInterval`. Bitácora, de
  paso, sumó a `cargando` a la lista de estados que se derivan de una clave
  en vez de un booleano propio (mismo patrón que Cortes.tsx/Estadísticas.tsx).
  Por separado, `hooks/useLectorQR.ts` tropezó con la otra mitad de esa
  familia de reglas: escribir un `ref` durante el render también está
  prohibido, así que el "último valor" de un callback (`onDetectadoRef`) se
  sincroniza en un efecto sin dependencias, no en el cuerpo de la función.

#### Bloque 13 — investigación previa (28-sep), no empieza sin aprobación

Pedido de Nicolás: una vista de solo lectura de Garita dentro de Admin
(visitas del día + bitácora, selector de fecha limitado a 30 días, exportar
CSV e imprimible, sin correos), después de validar los bloques 0-9. Roles:
`propietario_cuenta`/`administrador` ven toda la organización, `junta` solo
su edificio, `contador` no — lista pensada para poder cambiar después. Esta
sección es solo la investigación previa; **el bloque no arranca sin
aprobación explícita**, y no se escribió ningún componente ni ruta todavía.

**Hallazgo central: `puede_garita(p_edificio)` ya existe**, y no es lo que
parecía. No es algo para crear — es el gate operativo completo del módulo,
y **no se debe tocar para esto**:

```
puede_garita(p_edificio) = vigilante de ese edificio (edificios_del_vigilante())
                           OR puede_operar(org de ese edificio)
puede_operar(p_org)      = tiene_rol(p_org, ['propietario_cuenta','administrador'])
tiene_rol(p_org, roles)  = existe membresía activa de ESE org con rol = any(roles)
                           -- no mira edificio en absoluto
```

`permitir_garita` (el gate de las 4 funciones de escritura del bloque 11/12
más `garita_validar`/`garita_visitante`) llama a `puede_garita` para
autorizar. Editar `puede_garita` para sumar `junta` le daría a junta las
mismas escrituras que a un vigilante — registrar entradas/salidas, escribir
notas de bitácora — cuando el pedido es una vista de solo lectura. Por eso
la propuesta (sin aplicar) es una función **nueva y separada**,
`puede_ver_garita(p_edificio)`, que ninguna función de escritura llama:
`supabase/migrations/20260928120000_puede_ver_garita.sql` +
`supabase/rollbacks/20260928120000_puede_ver_garita_rollback.sql`. El nombre
es una propuesta, no una decisión — Nicolás la revisa y renombra si hace
falta antes de correrla.

**Consecuencia útil del hallazgo:** las 4 funciones `garita_*` de lectura
(`garita_bitacora`, `garita_dentro`, `garita_directorio`, `garita_vehiculos`)
autorizan vía `permitir_garita` → `puede_garita`, así que
`propietario_cuenta`/`administrador` **ya pueden llamarlas hoy**, sin ningún
cambio, para cualquier edificio de su organización — la rama `puede_operar`
de `puede_garita` ya los deja pasar. `garita_edificios()` es la única
excepción de forma (no pasa por `permitir_garita`; filtra
`where puede_garita(e.id) and modulo_activo(...)` directo en su `select`,
porque enumera varios edificios a la vez en lugar de autorizar uno solo).
Lo único que falta para completar la regla de roles es `junta`, acotado a su
edificio — de ahí `puede_ver_garita`.

**El día tiene que ser el día LOCAL (`America/Caracas`), no el de UTC.**
Agregado el 28-sep, después del bug de zona horaria de `garita_bitacora` (ver
"Zona horaria: el día local vs. el día UTC" más abajo): la Bitácora mostraba en
el día siguiente todo lo registrado entre las 20:00 y la medianoche. Cuando
este bloque arranque, las dos piezas que deciden un día —la bitácora y la
función nueva de "visitas del día"— tienen que usar `hoy_local()` /
`inicio_dia_local()` (las auxiliares que crea
`supabase/migrations/20260928140000_garita_bitacora_dia_local.sql`), **nunca**
`current_date` ni un cast `date::timestamptz`. Si no, Admin y la garita van a
mostrar bitácoras distintas del mismo día. El selector limitado a 30 días
también cuenta esos días en zona local.

**`garita_dentro` no sirve para "visitas del día".** Su único parámetro es
`p_edificio` — sin fecha, solo muestra quién está adentro *ahora mismo*
(`estado = 'dentro'`), no admite mirar un día de los últimos 30. Ninguna de
las 11 funciones `garita_*` existentes devuelve un listado de visitas
histórico y estructurado (nombre/documento/placa/hora entrada/hora salida)
para una fecha arbitraria — `garita_bitacora` es lo más parecido, pero
devuelve texto libre (`texto`, `tipo`, `vigilante`, `creado_en`), no
columnas. Cuando el bloque 13 arranque de verdad, "visitas del día" va a
necesitar una función nueva (además de `puede_ver_garita`, que es solo el
gate) — no se diseñó todavía porque no se pidió en esta ronda.

**El dato de `membresias.edificio_id` para `junta` ya existe, no hace falta
ninguna migración de esquema.** El CHECK `membresia_alcance` (confirmado en
`esquema_inicial.sql`, el dump local de referencia — ver nota de confianza
abajo) obliga a que toda fila con `rol='junta'` tenga `edificio_id NOT
NULL`; la migración `20260926120000_membresias_multiples_por_organizacion.sql`
ya normalizó esto. La migración propuesta es pura función, cero
`ALTER TABLE`.

**Nivel de confianza de estos hallazgos:** salieron de `esquema_inicial.sql`
(dump local con `pg_dump` 17.11, no versionado — está en `.gitignore` —,
modificado el 27-sep), no de un `pg_get_functiondef` corrido en esta sesión.
Se cruzó su versión de `garita_entrada` contra el CSV real que Nicolás pasó
en la sesión anterior y coincide en la parte comparada, así que se usa como
referencia de alta confianza — pero antes de aplicar la migración conviene
confirmar con la consulta que trae ese mismo archivo de migración en un
comentario, sobre `puede_garita`/`permitir_garita`/`puede_operar`/
`tiene_rol`/`edificios_del_vigilante`.

**De `lib/garita/`/`components/garita/`, casi nada se reutiliza tal cual** —
son dos contextos visuales distintos: la garita es una tableta táctil en una
puerta (`garita.css`, botones de 60px, veredicto a pantalla completa,
cámara), Admin es un dashboard de escritorio con `components/ui/` y las
convenciones ya establecidas de Cortes/Estadísticas/Pagos. Lo que sí se
reutiliza:
- `lib/garita/tipos.ts`: el tipo `NotaBitacora` (fila de `garita_bitacora`)
  sirve tal cual para la pestaña de bitácora.
- `lib/formato.ts`: `horaCorta()` y `hoyLocalISO()`, ya genéricas, no
  específicas de garita.
- El mapa `ETIQUETA_TIPO` (hoy una constante local dentro de
  `VistaBitacora.tsx`) convendría subirlo a un archivo compartido cuando el
  bloque 13 arranque, para no duplicarlo entre las dos pantallas que van a
  mostrar bitácora (la del vigilante y la nueva de Admin).
- El patrón de exportar CSV es el de `lib/operador/exportar-cartera.ts`
  (función pura que arma el string, la descarga la dispara el componente) y
  el de imprimible es `lib/admin/imprimir-estado.ts` (`window.open` con el
  HTML armado) — ninguno de los dos vive en `lib/garita/`, son los que ya
  usa el resto de Admin.

**Ni `garita.html` ni `admin.html` de `main` tienen algo parecido.**
Confirmado por grep: ninguna de las 11 funciones `garita_*` aparece en
`admin.html` (ni en `index.html`/`operador.html`). Lo único remotamente
relacionado es la pestaña **Vigilantes** de Accesos en Admin — pero esa
administra altas/bajas de cuentas de vigilante, no muestra ninguna actividad
de la garita. El bloque 13 es terreno nuevo, no un desvío de algo que ya
existía en `main`.

#### Lo único que falta para igualar a `main` en aspecto

Los **íconos** (caso 13). `main` usa `lucide` 0.469.0 por CDN en decenas de
botones y estados vacíos; la app no tiene ninguno. **Nicolás aprobó
`lucide-react` el 28-sep**: se instala y se aplica en el **bloque 7**, junto con
las diferencias de Residente. Es lo primero de ese bloque.

#### `types/supabase.ts` — regenerado el 28-sep

Nicolás lo regeneró contra `vecitap-pruebas` y quedó **completo**: las 16
funciones y las 2 tablas que faltaban están todas (verificado cruzando el archivo
contra la lista completa de `rpc("…")`/`from("…")` de los cuatro HTML, en las dos
direcciones). Llegaron 564 líneas: las tablas `bitacora`, `invitaciones_visita`,
`vehiculos`, `visitantes` y `visitas`, y 29 funciones, entre ellas las 11
`garita_*`. `npx tsc --noEmit` queda limpio, así que nada de lo ya escrito se
rompió. Dos detalles para el bloque 10 están anotados en
`docs/inventario-main.md` sección 5.

**Los bloques 0 a 9 siguen sin validar.** Ninguno ejecutó una escritura contra
la base con una cuenta real; la validación manual la hace Nicolás. **Garita ya
no está en esa lista:** el bloque 10 quedó validado el 28-sep en lectura y
navegación (ver "Bloque 10" más abajo) y los bloques 11 y 12 el 28-sep en
lectura y escritura (ver "Bloques 11 y 12" arriba). De paso quedó probado en
escritura el `PanelModulos` del bloque 9, al prender el módulo `garita` en
Torre Ida.

#### Pendientes concretos que dejan estos bloques

Lo que queda abierto y hay que retomar, además del alcance de los bloques 7 a 12:

- ~~**Validar manualmente las 4 acciones de escritura de Garita** con una
  cuenta de vigilante real (`garita_entrada`, `garita_avisar`, `garita_salida`,
  `garita_nota`).~~ **Hecho el 28-sep** — ver "Bloques 11 y 12" arriba.
- **Instalar `lucide-react` y poner los íconos** (caso 13, aprobado). Es lo
  primero del bloque 7. Las citas de `main` están en `docs/inventario-main.md`;
  los puntos donde hoy no hay ícono son los botones de acción de todas las
  pantallas de Admin, los estados vacíos (`Vacio`) y las flechas de reordenar
  (`components/ui/Flechas.tsx`, que hoy usa ▲▼ Unicode).
- ~~**El enlace `/garita` de Accesos apunta a una ruta que todavía no existe.**~~
  **Resuelto en el bloque 10:** `/garita` ya existe y resuelve sola (sin garitas
  asignadas → "Falta un paso", con una o más → entra a la primera). El mensaje
  que `components/admin/Accesos.tsx` copia para el vigilante (caso 25) ya lleva a
  una pantalla real. Lo que todavía **no** funciona de punta a punta es lo que hay
  detrás: las cuatro vistas llegan en los bloques 11 y 12.
- **Los cuatro módulos comparten la recuperación de clave de `/entrar`.** El
  bloque 5 la construyó ahí (modo `clave-nueva`, detecta `type=recovery` en el
  hash y el evento `PASSWORD_RECOVERY`). Operador y Garita no necesitan una
  pantalla propia; lo que sí falta es el campo de clave con ojo en el login del
  Operador (bloque 9), que hoy usa un `<input type="password">` pelado.
- **Al validar Pagos, probar la conciliación con un archivo real de cada tipo**
  (`.csv`, `.xlsx`, `.pdf`). El lector de PDF es interpretado, no exacto: la
  previa hay que mirarla con más cuidado, y eso vale igual para "Cargar saldos".
- **Accesos ya no filtra las unidades por `activa`** al armar el selector de
  invitar, porque `main` tampoco lo hace (la lista que recibe `Accesos` en
  `admin.html` es la de `App()`, sin filtro). Si aparece una unidad inactiva en
  ese selector, es fiel al original, no un bug.

#### Patrones nuevos, para reusar en los bloques que faltan

Se suman a la nota sobre filas editables con `key={`${id}:${valor}`}` que ya
estaba más arriba. Los dos salieron de pelear con
`eslint-plugin-react-hooks` en este proyecto:

- **"Cargando" se deriva, no se pone con un `setState` sincrónico.** El lint
  rechaza `setCargando(true)` dentro de un `useEffect`. La solución que quedó en
  `Cortes.tsx` y `Estadisticas.tsx`: guardar lo cargado **junto a la clave que
  lo identifica** (`{ periodoId, filas }`) y derivar `cargando` comparando esa
  clave con la elegida. De paso arregla un problema real: al cambiar de mes ya no
  se ven un instante los datos del mes anterior.
- **Preferencias de `localStorage` con `useSyncExternalStore`.**
  `lib/preferencia-local.ts` (hoy solo `vecitap_plantilla`, el texto de WhatsApp
  de Cortes). Leerlo en el inicializador de `useState` rompe la hidratación
  (en el servidor no hay `localStorage`) y sincronizarlo desde un efecto lo
  rechaza el lint; `useSyncExternalStore` resuelve las dos cosas. Guarda además
  una copia en memoria para que siga funcionando en navegación privada.

#### Tropezón de entorno, para no volver a perder tiempo

`npm run build` puede fallar con `EPERM: operation not permitted, unlink
'.next\server\app\design-system.segments'`. Es OneDrive sosteniendo un archivo
del build anterior, no un error del código: `rm -rf .next` y volver a construir.
Va en la misma familia que los avisos de borrado masivo que ya menciona
`AGENTS.md`.

---

## Cabos sueltos de Garita cerrados el 28-sep

- **El cast de `p_unidad` salió del componente.** Estaba dos veces en
  `components/garita/VistaEntrada.tsx` (`registrarEntradaDesdeVeredicto` y
  `registrarSinAnunciar`), con el comentario del motivo repetido en el
  primero. Ahora es `registrarEntradaGarita()` en **`lib/garita/entrada.ts`**:
  recibe el cliente de Supabase y un objeto en los términos de la pantalla
  (`unidadId: string | null`), y encierra el único `as` del módulo en una
  línea. El motivo (firma real sin `DEFAULT` en `p_unidad`, el tipo generado
  no puede expresar "obligatorio pero acepta NULL") quedó escrito completo en
  el docblock de esa función, que es el lugar donde hay que leerlo si algún
  día se le pone `DEFAULT NULL` al parámetro y se regenera el tipo. Mismo
  criterio que el resto: la lógica en `lib/`, no en el componente.

## El lateral de Admin volvió a quedar fijo (28-sep) — paridad, no desvío

Gustavo reportó que la columna lateral oscura se desplaza con el scroll,
mientras que en `admin.html` de `main` queda fija. No era un olvido:
`.admin-lateral` ya tenía `position: sticky; top: 0; height: 100vh` desde el
bloque 5, igual que el original (`admin.html:1231` + el estilo en línea del
`<aside>`).

**La causa estaba en `app/globals.css`, no en el armazón de Admin:** la regla
`html, body { max-width: 100vw; overflow-x: hidden }`. `overflow-x` en `body`
le da a `body` un *scrollport* propio (el eje que queda `visible` se computa
como `auto`), y entonces todo `position: sticky` de adentro se pega a ese
scrollport en vez de al viewport — y ese scrollport no scrollea, así que el
elemento se va con la página. `admin.html` no tiene esa regla (su `body` es
solo `margin: 0; background`), y por eso ahí sí funciona. Es una de esas
diferencias que no se ven leyendo el componente: el componente estaba bien.

Corrección, en dos archivos:
- `app/globals.css`: el recorte horizontal queda **solo en `html`**
  (`html { overflow-x: hidden }`). En el elemento raíz el recorte se propaga
  al viewport y no crea un scrollport que rompa `sticky`; el efecto de "sin
  scroll horizontal", que es para qué estaba la regla, se conserva igual.
  `max-width: 100vw` sigue en los dos.
- `components/ui/ui.css`: `.admin-lateral` pasa a `height: 100dvh` (no
  `100vh`: con la barra del navegador de un teléfono, `100vh` se pasa de
  largo y el pie del lateral —Ajustes / Tema / Salir— queda debajo del
  borde) y gana `overflow-y: auto` + `overscroll-behavior: contain`, para
  que en una ventana baja el menú scrollee **dentro** de la columna sin
  arrastrar la página. `.admin-marco` pasa a `min-height: 100dvh` por
  coherencia.

Sigue scrolleando solo el contenido, con el scroll de la página (no se metió
ningún contenedor de scroll anidado en `.admin-principal`: eso habría roto la
restauración de scroll de Next al navegar). **Al validar, mirar también las
otras tres rutas** — el cambio de `globals.css` es global, así que conviene
confirmar de paso que `/mi`, `/garita` y `/operador` siguen sin scroll
horizontal en el teléfono.

## Lentitud de la interfaz — diagnóstico (28-sep) + puntos 1, 3 y 6 aplicados

Gustavo reporta que la interfaz "se siente lenta al hacer clic", en general.
Lo de abajo hasta "Propuestas" es el diagnóstico original, **tal como se
escribió antes de tocar nada** (no se reescribió con los números de después —
eso queda en las dos secciones "Hecho el 28-sep", al final). Estado de las
seis propuestas:

| # | Propuesta | Estado |
|---|---|---|
| 1 | `loading.tsx` | ✅ aplicada (3 rutas aprobadas + `pagos` y `cortes`) |
| 2 | Región de Vercel | ✅ **confirmada el 18-nov: `iad1`**, junto a Supabase (East US). Nada que cambiar |
| 3 | Paralelizar lo independiente | ✅ aplicada (`[orgId]/layout`, `[edificioId]/layout`, `recibo/page`) |
| 4 | `experimental.staleTimes.dynamic` | ⏸ sin tocar, necesita aprobación |
| 5 | Dedup `getUser()`/`tiene_rol` | ✅ corregida (tenía un error de análisis) y aplicada su mitad viable, con `cache()` |
| 6 | `getClaims()` en `proxy.ts` | ✅ **aplicada el 28-sep**, con las claves ECC confirmadas |

### Los viajes de red de una navegación de Admin

Ruta de referencia: `/admin/[orgId]/[edificioId]/inicio`. Cada ítem es **un
viaje de ida y vuelta a Supabase** (PostgREST o el servidor de Auth), medido
desde la función de Vercel.

**Carga completa (primera entrada, o F5) — 9 en serie + 1 tanda de 5:**

| # | Dónde | Llamada | ¿Serie? |
|---|---|---|---|
| 1 | `proxy.ts:58` | `auth.getUser()` → `GET /auth/v1/user` | serie (bloquea todo) |
| 2 | `proxy.ts:101` | `rpc("tiene_rol")` | serie, después de #1 |
| 3 | `[orgId]/layout.tsx:33` | `auth.getUser()` — **repite #1** | serie |
| 4 | `[orgId]/layout.tsx:38` | `rpc("tiene_rol")` — **repite #2** | serie |
| 5 | `[orgId]/layout.tsx:44` | `from("organizaciones")` | serie |
| 6 | `[orgId]/layout.tsx:51` | `from("edificios")` (todos los de la org) | serie |
| 7 | `[orgId]/layout.tsx:57` | `tasaDelDia` → `rpc("tasa_atrasada")` | serie |
| 8 | `[edificioId]/layout.tsx:33` | `rpc("edificios_visibles")` | serie |
| 9 | `[edificioId]/layout.tsx:37` | `from("edificios")` (1 fila) — **2.ª vez que se consulta `edificios`** | serie |
| 10 | `inicio/page.tsx:19` | `Promise.all` de 5: `unidades`, `saldos_actuales`, `conceptos_cobro`, `periodos`, `edificios` (**3.ª vez**) | **paralelo**, 1 tanda |

**Lo que se repite entre layout y page:** `auth.getUser()` ×2 (proxy + layout),
`tiene_rol` ×2 (proxy + layout), y `edificios` ×3 (layout de org, layout de
edificio, page). `getUser()` no es gratis ni está cacheado: es un `GET` al
servidor de Auth en cada llamada.

**Navegación dentro del mismo edificio (Inicio → Cobros, el clic que se
siente lento) — 2 en serie + lo que pida la página.** Los layouts **no** se
vuelven a ejecutar: lo dicen los docs de esta versión de Next
(`node_modules/next/dist/docs/01-app/03-api-reference/03-file-conventions/layout.md:240`,
"Layouts do not re-render on navigation", y el apartado de *partial
rendering* de `staleTimes.md`). Lo que sí corre de nuevo, **en cada clic**,
es `proxy.ts` completo — el `matcher` solo excluye archivos estáticos, así
que la petición RSC de la navegación también pasa por ahí: `getUser()` +
`tiene_rol()` en serie, antes de que la página empiece a pedir sus datos.
Ese es el costo fijo por clic.

**Cambiar de edificio con el selector** vuelve a ejecutar el layout de
`[edificioId]` (cambia el segmento): #8 y #9 se suman a los dos del proxy.

### Lo mismo, más corto, en los otros dos módulos

**`/mi/[unidadId]/recibo`** — 6 en serie, ninguna tanda paralela:
`proxy.getUser()` → `proxy` no tiene gate de rol para `/mi` → layout
`getUser()` (**repite**) → layout `rpc("mis_unidades")` → page
`rpc("mis_unidades")` (**repite**, `recibo/page.tsx:22`) → page
`from("recibos")` → page `tasaDelDia`. Las tres de la página están una
detrás de la otra, sin `Promise.all`. `/mi/.../pagos` es el más liviano
(una sola consulta propia); `/mi/.../visitas` sí paraleliza sus 5.

**`/garita/[edificioId]/entrada`** — 4 en serie: `proxy.getUser()` →
`proxy.rpc("edificios_del_vigilante")` → layout `getUser()` (**repite**) →
layout `rpc("garita_edificios")` → layout `rpc("garita_directorio")` (las
dos últimas también en serie, `layout.tsx:38` y `:48`). Las cuatro páginas
de garita no piden nada del lado del servidor (las vistas son de cliente y
reusan el directorio por contexto), así que el resto ya está bien: cambiar
de pestaña dentro de la garita solo paga el proxy.

### Ninguna ruta tiene `loading.tsx`

**Cero archivos `loading.tsx` en todo `app/`** (Admin, Residente, Operador,
Garita y marketing incluidos). Concretamente faltan en:

- Admin: `[orgId]/`, `[orgId]/[edificioId]/` y las 9 secciones
  (`inicio`, `propietarios`, `propietarios/[unidadId]`, `cobros`, `mes`,
  `pagos`, `cortes`, `estadisticas`, `accesos`, `ajustes`).
- Residente: `mi/`, `mi/[unidadId]/` y sus 4 pestañas (`recibo`,
  `reportar`, `pagos`, `visitas`).
- Garita: `garita/`, `garita/[edificioId]/` y sus 4 vistas.
- (Operador: `operador/` — tampoco, aunque no lo pedía la consigna.)

**Por qué importa más de lo que parece, y no es solo cosmético.** Los docs de
esta versión (`.../02-components/link.md:302`) dicen que para una ruta
**dinámica** el prefetch de `<Link>` llega "down to the nearest segment with
a `loading.js` boundary". Sin ninguna frontera de carga, **no hay nada útil
que prefetchear**: el clic arranca de cero. Y sin frontera tampoco hay
transición en cuanto se hace clic — el router espera el payload RSC completo
antes de cambiar de pantalla, así que el botón se siente muerto por todo lo
que tarden los viajes de arriba. Es exactamente el síntoma que describe
Gustavo. (Dato aparte, del mismo doc, línea 298: el prefetch **solo funciona
en producción**, nunca en `npm run dev` — si la prueba fue contra el
servidor de desarrollo, la sensación es peor que la real.)

### ¿Se puede usar `getClaims()` en el proxy?

> **Resuelto y aplicado el 28-sep.** Nicolás confirmó en el dashboard que **las
> dos bases** (vecitap-pruebas y producción) tienen **ECC (P-256) como clave
> actual**, con la HS256 legacy como clave anterior — o sea que sí, la
> condición de abajo se cumple y `getClaims()` verifica localmente de verdad.
> El cambio está hecho, solo en `proxy.ts`. Ver "Hecho el 28-sep ·
> `getClaims()` en el proxy" al final de esta sección, incluida la corrección
> del análisis de seguridad que traía este apartado.

**Depende de una sola cosa, y no está en el repo: si el proyecto de Supabase
ya migró a claves de firma asimétricas** (Supabase → Project Settings → JWT
Keys). Verificado leyendo la implementación en
`node_modules/@supabase/auth-js/dist/module/GoTrueClient.js:5528-5548`:

- `getClaims()` verifica la firma **localmente** solo si el token trae `alg`
  que no empieza con `HS` y un `kid` (es decir, firma asimétrica ECC/RSA).
- Si la clave sigue siendo el secreto compartido HS256 (el modo *legacy*),
  `getClaims()` **cae a `getUser()` por dentro** — mismo viaje de red, cero
  ganancia y una capa más de indirección. No falla, no avisa: simplemente no
  ahorra nada.
- El JWKS se guarda en `GLOBAL_JWKS`, un módulo global compartido por todos
  los clientes del mismo proceso, con TTL de 10 minutos
  (`lib/constants.js:48`). En una función tibia de Vercel es gratis; en un
  arranque frío es **un** `fetch` extra.

**Lo que implica para la seguridad** (esto es lo que hay que decidir, no el
rendimiento):

- **No debilita la autenticación como la debilitaría `getSession()`.**
  `getSession()` decodifica sin verificar y por eso no sirve para autorizar;
  `getClaims()` **sí verifica la firma** con la clave pública. La identidad
  que devuelve es confiable.
- **Lo que se pierde es la revocación inmediata.** `getUser()` le pregunta al
  servidor de Auth, así que ve al instante una sesión cerrada en todos los
  dispositivos, un usuario borrado o baneado. `getClaims()` confía en una
  firma válida hasta el `exp` del token: queda una ventana igual al tiempo de
  vida del access token (por omisión 1 hora en Supabase, configurable). Para
  una app que maneja pagos conviene decidirlo a conciencia — una opción
  intermedia es dejar `getUser()` para `/operador` (el back-office interno) y
  usar `getClaims()` en el camino común.
- **No ahorra ni una llamada de autorización.** Los roles de este proyecto
  viven en `membresias`, no en el JWT (ver `AGENTS.md`: no hay claims de rol),
  así que `tiene_rol`, `es_operador` y `edificios_del_vigilante` siguen
  siendo RPC igual. `getClaims()` ahorra el viaje #1, no el #2.
- **El refresco de sesión se conserva** (era la duda razonable, porque es el
  trabajo #1 del proxy): `getClaims()` sin argumento llama a `getSession()`
  por dentro, y `getSession()` renueva el token vencido y dispara la
  escritura de cookies igual que hoy. Verificado en el mismo archivo
  (`_useSession`/`__loadSession`, líneas 2537-2565).

### Región de las funciones de Vercel

**El repo no fija ninguna.** No hay `vercel.json`, y no hay ningún
`export const preferredRegion` ni `runtime` en todo el código (verificado por
grep sobre `app/`, `lib/`, `components/`, `proxy.ts` y los `.json` del
repo). Con eso, las funciones corren en la **región por omisión que tenga
configurado el proyecto en el dashboard de Vercel** (Settings → Functions →
Function Region), que es un dato que no vive acá.

Importa mucho: los 9 viajes en serie de arriba se pagan uno por uno contra
Supabase en **East US**. Si la región de Vercel es `iad1` (Washington, el
default histórico de Vercel para proyectos nuevos) están prácticamente
pegados y cada viaje cuesta pocos milisegundos; si quedó en otra región, cada
uno de esos 9 cruza el continente o el Atlántico y ahí sí se explica sola la
lentitud. **Confirmado el 18-nov: `iad1`** (captura del dashboard de Nicolás,
plan Hobby, una sola región). Los viajes a Supabase se pagan dentro de la misma
zona; lo que queda de lentitud es el tramo del usuario hasta Vercel. El `proxy.ts` es aparte: el `matcher` de Next 16 lo corre en
la red de Vercel, no necesariamente en la región de las funciones.

### Propuestas, por impacto sobre esfuerzo

Ninguna aplicada. Las dos últimas necesitan aprobación separada.

1. **`loading.tsx` en las fronteras que importan** — impacto alto, esfuerzo
   bajo, riesgo cero. Devuelve el prefetch de `<Link>` (hoy inexistente en
   rutas dinámicas sin frontera) y, sobre todo, hace que el clic responda al
   instante en vez de esperar el payload completo. Mínimo: uno en
   `[orgId]/[edificioId]/`, uno en `mi/[unidadId]/` y uno en
   `garita/[edificioId]/`; después, los de las secciones que más tardan
   (`inicio`, `propietarios`, `pagos`). Ojo con lo aprendido en la Fase 2:
   probar también recargando, no solo navegando.
2. **Confirmar la región de Vercel** — impacto potencialmente alto, esfuerzo
   nulo, no toca código. Si no es `iad1`, cambiarla es un clic y puede valer
   más que todo el resto junto.
3. **Paralelizar lo que ya no depende de nada** — impacto medio, esfuerzo
   bajo, sin cambio de semántica:
   - `[orgId]/layout.tsx`: `organizaciones` + `edificios` + `tasa_atrasada`
     en un `Promise.all` (hoy son 3 en serie) → 5 viajes en serie pasan a 3.
   - `[edificioId]/layout.tsx`: `edificios_visibles` + la comprobación de
     `edificios` en paralelo (las dos tienen que pasar igual) → 2 pasan a 1.
   - `mi/[unidadId]/recibo/page.tsx`: `from("recibos")` + `tasaDelDia` en
     paralelo, y **sacar el `mis_unidades()` repetido** (el layout ya lo
     trajo) → 3 en serie pasan a 1.
4. **`experimental.staleTimes.dynamic`** en `next.config.ts` — impacto medio
   (volver a una sección ya visitada, y atrás/adelante, quedan instantáneos),
   esfuerzo nulo. Por omisión es **0 en Next 15+**, o sea que hoy no se
   cachea nada del lado del cliente. Contrapartida real: durante esos
   segundos se ven cifras de hace un momento, y esto es contabilidad — si se
   pone, un valor chico (10-15 s), no 30.
5. **Corregido el 28-sep — el punto original conflaba dos cosas distintas.**
   Lo que decía acá ("dejar de repetir `getUser()`/`tiene_rol` entre
   `proxy.ts` y el layout de `[orgId]`... con `cache()` de React") mezclaba
   dos repeticiones que no se resuelven igual:
   - **`proxy.ts` ↔ el primer layout de cada módulo** (2 viajes: `getUser()`
     + `tiene_rol`/`edificios_del_vigilante`). `cache()` de React memoiza
     dentro del árbol de render de Server Components de **una** petición;
     `proxy.ts` corre **antes**, como Edge Middleware, en un runtime aparte
     — no hay ningún árbol de render compartido con el que memoizar. `cache()`
     **no puede** resolver esta repetición. Sigue existiendo a propósito, sin
     tocar (toca autenticación → se aprueba aparte si se quiere atacar de
     otra forma, p. ej. pasando el resultado del proxy al layout por header).
   - **Un layout ↔ una page, dentro del mismo árbol de render** (`edificios`,
     `mis_unidades`, y `getUser()`/`mis_unidades()` repetidos entre
     `[unidadId]/layout.tsx` y `recibo`/`reportar`/`visitas`). Esto **sí** es
     exactamente el caso que `cache()` resuelve, porque layout y page
     renderizan en la misma petición. **Aprobado y hecho el 28-sep** — ver
     "Hecho el 28-sep" más abajo.
6. **`getClaims()` en `proxy.ts`** — impacto alto en frecuencia (es el viaje
   que se paga en **cada** clic). **Aprobada y aplicada el 28-sep**, una vez
   confirmadas las claves ECC en las dos bases. El análisis de seguridad que
   traía este punto ("se pierde la revocación inmediata") estaba mal
   encuadrado y quedó corregido en "Hecho el 28-sep · `getClaims()` en el
   proxy", más abajo — junto con la matriz de pruebas.

### Hecho el 28-sep — puntos 1 y 3

`proxy.ts`, `experimental.staleTimes` y `getClaims()` **no se tocaron**, como
se pidió. Todo lo de abajo es de render (`loading.tsx`, `Promise.all`,
`cache()` de React) — nada de autenticación ni autorización cambió de forma
ni de orden, solo de dónde sale cada dato.

**`loading.tsx` (punto 1), con los componentes del sistema de diseño** — las
tres del mínimo aprobado, más dos elegidas dentro de Admin:

- `admin/[orgId]/[edificioId]/loading.tsx`, `mi/[unidadId]/loading.tsx` y
  `garita/[edificioId]/loading.tsx` — las tres aprobadas. Las tres renderizan
  `<Cargando />` (`components/ui/Cargando.tsx`, ya existía, portado de
  `Cargando()` en `app.html`) sin envoltorio propio: en Admin cae dentro de
  `.admin-relleno`, que ya trae su padding; en Residente y Garita reemplaza
  pantalla completa mientras el layout con el "chrome" (encabezado, tarjeta
  de saldo o el directorio de la garita) todavía no resolvió sus datos —
  correcto, porque en esos dos módulos el chrome depende de qué unidad/garita
  es, a diferencia de Admin donde el lateral vive en el layout de `[orgId]`,
  un nivel por encima, y queda montado sin remontarse.
- **Elegidas además, dentro de Admin: `pagos/loading.tsx` y
  `cortes/loading.tsx`.** Motivo, con datos del diagnóstico de arriba: de las
  9 secciones de Admin, son las **únicas dos** que hacen un viaje de red
  extra, en serie, más allá de la única tanda paralela que ya usa el resto
  (verificado leyendo cada `page.tsx`, no a ojo). En `pagos/page.tsx` el
  extra es real y no un descuido — `pagos`/`comprobantes` se filtran por
  `.in("unidad_id", ids)`, y `ids` sale de traer `unidades` primero, una
  dependencia de datos genuina. En `cortes/page.tsx` el extra es
  `tasaDelDia(supabase)` después de su `Promise.all`, y **ese no es una
  dependencia real** — no toca los datos del `Promise.all` de al lado — así
  que queda anotado como el candidato más claro para la próxima ronda de
  paralelización (no se tocó ahora: no estaba en el alcance aprobado de esta
  sesión). El resto de las secciones (`inicio`, `propietarios`,
  `propietarios/[unidadId]`, `cobros`, `mes`, `estadisticas`, `ajustes`,
  `accesos`) ya resuelve todo en una sola tanda paralela, así que agregarles
  una frontera propia no habría cambiado nada — la de `[edificioId]/` que ya
  cubre a todas por herencia alcanza igual.

**Paralelizar (punto 3), en los tres archivos aprobados:**

- **`[orgId]/layout.tsx`** — `organizaciones` + `edificios` + `tasa_atrasada`
  pasaron de 3 en serie a un `Promise.all`. El gate de acceso
  (`getUser()` → `tiene_rol()`) se dejó **fuera** de la tanda y sigue en
  serie, antes que las tres: no se buscó ganar velocidad a costa de pedir
  datos de la organización antes de confirmar que el usuario puede verlos.
- **`[edificioId]/layout.tsx`** — la segunda consulta (¿el edificio es de
  esta organización?) dejó de ser una consulta propia y ahora lee de la lista
  de `edificios` que ya trajo `[orgId]/layout.tsx` (ver `cache()` abajo): no
  quedó un `Promise.all` de dos viajes reales, quedó **un viaje menos**,
  porque el segundo ya está resuelto cuando este layout lo pide.
  `edificios_visibles()` (la autorización real, RLS-aware) se dejó intacta,
  sin reordenar ni tocar.
- **`recibo/page.tsx`** — `from("recibos")` + `tasaDelDia` pasaron a
  `Promise.all`; `mis_unidades()` dejó de pedirse de nuevo (ver `cache()`
  abajo). **Efecto secundario aceptado, anotado a propósito:** si
  `from("recibos")` falla, ahora `tasaDelDia` ya se disparó igual (antes no
  llegaba a pedirse) — un viaje de más solo en el camino de error, que no
  cambia el resultado que ve la persona (`Recibo` recibe el mismo
  `falla={error.message}` de antes, la tasa simplemente no se usa en esa
  rama). Mismo criterio que ya se aceptó para `[edificioId]/layout.tsx`.

**`cache()` de React, para lo que se repetía entre layout y page dentro del
mismo árbol de render** (no con `proxy.ts` — ver el punto 5 corregido más
arriba). Tres archivos nuevos:

- **`lib/supabase/cache.ts`** → `usuarioActual()`, `getUser()` memoizado.
- **`lib/residente/datos.ts`** → `misUnidadesSesion()`, `mis_unidades()`
  memoizado.
- **`lib/admin/edificios-organizacion.ts`** → `edificiosDeOrganizacion(orgId)`,
  la lista de `edificios` de una organización memoizada — con
  `tolerancia_alicuota` sumada al `select` de `[orgId]/layout.tsx` (antes
  `id,nombre,direccion`) para que también sirva al chequeo de
  `[edificioId]/layout.tsx` y a la tolerancia que pedía `inicio/page.tsx` por
  su cuenta. Es la única de las tres consultas de "edificios" del diagnóstico
  original que de verdad se pudo unificar: `ajustes` (`*`), `cortes`/
  `estadisticas` (`nombre,rif`), `accesos` (`id,nombre`) y
  `propietarios/[unidadId]` (`id,nombre,rif,direccion`) piden columnas
  distintas para necesidades distintas de cada sección — no son duplicados
  del layout, así que no se tocaron.
- **`lib/admin/acceso.ts`** → `tieneRolOrganizacion(orgId, roles)`, `tiene_rol()`
  memoizado. Hoy no ahorra ningún viaje real (`[orgId]/layout.tsx` es el
  único punto de Admin que lo llama dentro de ese árbol) — queda listo para
  el día que una sección de Admin necesite revalidar el rol por su cuenta,
  igual que ya hacen `usuarioActual`/`misUnidadesSesion`/
  `edificiosDeOrganizacion`.

Consumido en: `[orgId]/layout.tsx` y `[edificioId]/layout.tsx` (Admin);
`inicio/page.tsx` (Admin, solo `edificiosDeOrganizacion`); `[unidadId]/layout.tsx`,
`recibo/page.tsx`, `reportar/page.tsx` y `visitas/page.tsx` (Residente) — estas
dos últimas no estaban en el alcance aprobado de "paralelizar" (ese era solo
`recibo/page.tsx`), pero sí en el de "deduplicar con `cache()` lo que se
repite entre layout y page": `reportar/page.tsx` y `visitas/page.tsx` volvían
a llamar a `getUser()`/`mis_unidades()` cada uno por su cuenta, exactamente el
mismo patrón que `recibo/page.tsx`, así que se corrigieron los cuatro con la
misma pieza.

**Verificado, no solo asumido, antes de tocar cada archivo:** ninguna
consulta cambió de columnas seleccionadas salvo la de `edificios` (aditivo,
un campo más); ningún `if (!user)`/`if (error)`/`notFound()`/`redirect()`
se movió de orden respecto al resto de sus propias comprobaciones ni se
sacó; `edificios_visibles()` y la comprobación de rol siguen siendo el
mismo RPC, llamado con los mismos argumentos. `npx tsc --noEmit`, `npm run
lint` y `npm run build` quedaron verdes después de cada bloque de cambios.

### Hecho el 28-sep · `getClaims()` en el proxy (propuesta 6, aprobada)

Aprobado por Nicolás con el dato que faltaba: **las dos bases tienen ECC
(P-256) como clave de firma actual**, con la HS256 legacy como anterior
(verificado en el dashboard). Sin eso el cambio no habría servido de nada —
con HS256 `getClaims()` cae a `getUser()` por dentro, en silencio.

**Alcance, tal como se pidió:** solo `proxy.ts`. Los layouts y pages siguen
con `getUser()` (vía `usuarioActual()`), las RPC de autorización
(`tiene_rol`, `es_operador`, `edificios_del_vigilante`) no se tocaron, y no
se tocó nada del proyecto de Supabase ni se revocó nada.

#### Corrección al análisis de seguridad de más arriba

El apartado "¿Se puede usar `getClaims()`?" decía que lo que se pierde es "la
revocación inmediata". **Eso estaba mal encuadrado, y lo señaló Nicolás:**
PostgREST valida el JWT localmente (firma + `exp`) y no consulta revocación,
así que el token de una sesión revocada **ya hoy** sirve para leer y escribir
datos hasta su `exp`, con o sin este cambio. El `getUser()` del proxy nunca
fue lo que protegía los datos — protegía la navegación.

Qué **no** cambia:

- **Falsificación:** `getClaims()` verifica la firma con la clave pública. Un
  token manipulado se rechaza igual. Es lo contrario de `getSession()`, que
  decodifica sin verificar — esa línea no se cruza.
- **`exp`:** `getClaims()` lo valida (`validateExp`) y rechaza vencidos.
- **Autorización:** las tres RPC siguen corriendo contra Postgres como ese
  mismo JWT. Ya operaban sobre la base de "confiable hasta `exp`".
- **La ventana de revocación que vale para datos:** acotada por `exp` + el
  fallo del refresh. No se movió.
- **El acceso efectivo de una sesión revocada y no vencida:** tampoco cambia,
  porque **los cuatro módulos tienen un `getUser()` fresco en su layout o
  page** — `/admin` y `/admin/[orgId]`, `/mi` y `/mi/[unidadId]`, `/operador`,
  `/garita` y `/garita/[edificioId]` (verificados uno por uno). La rebota el
  layout en vez del proxy.

Lo único que cambia de verdad: **qué capa** frena una sesión revocada, no
**si** la frenan. Y como consecuencia, en algún caso el destino del redirect
puede diferir (lo frena el layout, no el proxy) — eso es UX, no seguridad, y
está en la matriz de pruebas.

#### Cómo queda garantizado el refresco de sesión

Era la pregunta con más filo, porque refrescar la sesión es el trabajo #1 del
proxy. **El refresco no lo hace ninguno de los dos métodos: lo hace el paso
previo de cargar la sesión, que `getUser()` y `getClaims()` comparten.** La
cadena quedó escrita en el comentario de `proxy.ts`, con las líneas exactas de
las librerías instaladas:

1. `getClaims()` **sin argumento** llama a `getSession()`
   (`GoTrueClient.js:5509-5516`). Por eso no se le pasa el token a mano: eso
   sería justo lo que saltearía el refresco.
2. `getSession()` → `__loadSession()` renueva si el token venció o está dentro
   del margen (`_callRefreshToken`, 2537-2565) y guarda la sesión nueva (4265).
3. Guardarla emite `TOKEN_REFRESHED`; `@supabase/ssr` engancha ese evento y
   vuelca las cookies con `applyServerStorage`
   (`createServerClient.js:49-66`).
4. Eso llama al `setAll` de `proxy.ts:51-57`, que reconstruye `response` y le
   escribe las cookies.
5. `return response` (`proxy.ts:190`) devuelve esa respuesta reconstruida.

**Detalle preexistente encontrado acá y corregido después, en el mismo día
(aprobado aparte):** en los caminos de `redirect`, el proxy devolvía un
`NextResponse.redirect(url)` nuevo que **no** arrastraba las cookies
refrescadas de `response`. Ver "Hecho el 28-sep · los redirect del proxy
conservan las cookies" más abajo.

#### Qué se ahorra

Por request, con la función tibia: **un viaje de red menos, el más frecuente
de todos** (se pagaba en cada clic, ver la tabla del diagnóstico). Token
vigente → 0 llamadas de auth (el JWKS vive en un global de módulo con TTL de
10 min, compartido por todos los clientes del mismo proceso). Token vencido →
1 (el refresh), donde antes eran 2 (refresh + `getUser()`). En un arranque
frío de isolate, la primera petición paga un `fetch` del JWKS en lugar del
`getUser()`: ahí es empate, no pérdida.

#### Falla cerrado, con un detalle del tipo de retorno

`getClaims()` devuelve una **unión de tres formas**, no dos: con claims, con
error, y **sin ninguno de los dos** cuando simplemente no hay sesión
(`GoTrueClient.d.ts:2569-2581`, y el `return this._returnResult({ data: null,
error })` de `GoTrueClient.js:5512` cuando `getSession()` no trae sesión ni
error). Por eso mirar solo `error` **no alcanzaría** — la comprobación es
`!errorClaims && typeof sub === "string" && sub.length > 0`, que es
exactamente lo que pidió Nicolás ("si devuelve error, no trae claims o no
trae `sub`, se trata como sin sesión").

### Hecho el 28-sep · los redirect del proxy conservan las cookies

Salió de la nota de arriba, y Nicolás lo aprobó como cambio aparte. Es un bug
**preexistente**, no algo que introdujera `getClaims()`: estaba desde que el
proxy existe.

**El bug.** `NextResponse.redirect(url)` crea una respuesta nueva y vacía: no
hereda nada de la `response` que el proxy venía armando. Si en esa misma
petición el cliente de Supabase refrescó la sesión, las cookies nuevas
(access token + refresh token rotado) estaban en `response`, puestas por
`setAll` — y las cuatro ramas de redirect las tiraban a la basura.

**Por qué eso toca el reuso del refresh token.** Un refresco rota el refresh
token: el servidor emite uno nuevo y deja el anterior consumido. Si la
respuesta que llega al navegador no trae el nuevo, el navegador sigue con el
viejo y en la petición siguiente **presenta un token ya usado**. Dentro de la
ventana de reuso de Supabase eso se tolera (devuelve la misma sesión, para no
romper peticiones concurrentes), pero pasada la ventana un refresh token
reusado es indistinguible de un token robado y puede invalidar toda la familia
de sesiones: al usuario se le cierra la sesión sin motivo aparente. Copiando
las cookies a la redirección, navegador y servidor siempre coinciden en cuál
es el refresh token vigente, y el token consumido no se vuelve a presentar.

**Alcanza también al caso inverso**, que es el que se nota como "no me deja
salir": cuando la sesión se desarma, `applyServerStorage` manda a `setAll` las
cookies de **borrado** (`value: ""`, `maxAge: 0`) — verificado en
`@supabase/ssr` `cookies.js:455-490`. Antes también se perdían al redirigir, y
el navegador se quedaba con cookies inválidas que reintentaba en cada
petición.

**Cómo quedó.** Una sola función auxiliar, `redirigirConCookies(url, response)`
(`proxy.ts:40-49`), usada en las **cuatro** ramas de redirect. No queda ningún
`NextResponse.redirect()` suelto en el archivo fuera de esa función. **No
cambió a dónde redirige ninguna rama ni la lógica de ningún gate** — solo se
reemplazó la construcción de la respuesta.

Copia la cookie **entera**, no una lista de campos:

```ts
for (const cookie of response.cookies.getAll()) {
  redireccion.cookies.set(cookie);
}
```

Esto es a propósito y no es lo mismo que enumerar `path`/`maxAge`/`httpOnly`/
`sameSite`/`secure` a mano. Verificado en la implementación de Next
(`node_modules/next/dist/compiled/@edge-runtime/cookies/index.js`): `getAll()`
devuelve los objetos tal como los guardó `set()` en su `Map` interno
(línea 279 — **no** los reparsea de la cabecera `Set-Cookie`, así que no hay
pérdida por round-trip), y `set()` acepta ese mismo objeto completo como único
argumento (línea 293). Enumerando campos a mano se podrían olvidar `domain`,
`expires`, `priority` o `partitioned`; pasando el objeto, no.

**Un detalle que conviene saber, sin cambio de comportamiento:** cuando hay
borrado de cookies con `domain`, `applyServerStorage` manda dos entradas con
el mismo nombre (una host-only, sin `domain`, y otra con él). `response.cookies`
es un `Map` por nombre, así que la segunda pisa a la primera — eso ya pasaba
antes de este cambio, al escribir en `response`. La copia reproduce
exactamente lo que `response` hubiera enviado, que es lo que se pidió; no
intenta "mejorarlo".

#### Matriz de pruebas en el navegador

Lo que hay que ejercer a mano, con las cuatro cuentas de prueba. Ninguna de
estas pruebas escribe en la base salvo donde se aclara.

| # | Caso | Esperado |
|---|---|---|
| 1 | Sin sesión → `/admin`, `/mi`, `/operador`, `/garita` (las cuatro) | `/entrar?volver=…` con el `volver` correcto en cada una |
| 2 | `admin.prueba` entra y navega Inicio → Propietarios → Cobros → Cierre → Pagos → Cortes → Accesos → Ajustes | Todas 200, sin rebotes a `/` ni a `/entrar` |
| 3 | `admin.prueba` en `/admin/<Baja>/<Torre Ida>/inicio`, **F5** | Carga igual, sesión intacta |
| 4 | `admin.prueba` → un `orgId` ajeno y un `orgId` malformado | Las dos a `/` (fail-closed del `tiene_rol`, sin cambios) |
| 5 | `residente.prueba` → `/mi`, cambiar de unidad con el selector, las 4 pestañas | Todas 200; `/mi/no-es-uuid` → 404 limpio |
| 6 | `residente.prueba` escribiendo `/admin` a mano | "Nueva administradora" sola, sin organizaciones listadas |
| 7 | `vigilante.prueba` → `/garita`, las 4 vistas, un `edificioId` ajeno y uno malformado | Las 4 vistas 200; los dos últimos a `/` |
| 8 | `operador.prueba` → `/operador`; y `residente.prueba` → `/operador` | Entra / rebota a `/` (fail-closed del `es_operador`) |
| 9 | **El refresco, que es el punto delicado.** Dejar una pestaña abierta en `/admin/…` más de una hora (o el `exp` que tenga el proyecto) sin tocarla, y después navegar a otra sección | Navega normal, sin pasar por `/entrar`: el proxy refrescó el token y escribió las cookies |
| 10 | Igual que el 9 pero con **F5** en vez de navegar | Misma cosa: carga sin volver a pedir clave |
| 11 | Cerrar sesión ("Salir") y después tocar Atrás en el navegador | No entra: rebota a `/entrar` |
| 12 | Cerrar sesión en una pestaña y, en otra pestaña ya abierta en `/admin/…`, navegar a otra sección | Rebota a `/entrar` o a `/` — **puede que lo frene el layout en vez del proxy**, que es el cambio de capa esperado. Lo que importa: que **no** muestre datos |
| 13 | En dos navegadores distintos, `admin.prueba` en uno y `residente.prueba` en el otro, a la vez | Cada uno ve lo suyo; ninguna sesión se filtra a la otra |
| 14 | Recarga en tema oscuro en `/admin`, `/mi` y `/garita` | Sin parpadeo ni avisos de hidratación (la prueba de la Fase 2, que sigue valiendo) |
| 15 | Una escritura cualquiera ya validada, para confirmar que la sesión sirve para escribir y no solo para navegar (p. ej. una nota de bitácora en Garita con `vigilante.prueba`) | Se registra igual que antes. **Esta sí escribe en la base** |
| 16 | **El redirect que refresca.** Dejar vencer el token con una pestaña abierta (como el 9) y entonces pedir una ruta que **rebota**: con `residente.prueba`, escribir a mano `/operador`. Mirar en DevTools → Network la respuesta 307 | El 307 trae `Set-Cookie` con los tokens nuevos, y la sesión sigue viva después del rebote (seguir navegando en `/mi` sin volver a entrar) |
| 17 | Igual que el 16 pero con `admin.prueba` y un `orgId` ajeno (rebota por `tiene_rol`), y con `vigilante.prueba` y un `edificioId` ajeno (rebota por `edificios_del_vigilante`) | Mismo resultado: rebota a `/`, con `Set-Cookie`, y la sesión sigue viva |
| 18 | Repetir el 16 **dos o tres veces seguidas**, dejando vencer el token cada vez | No se cierra la sesión sola en ningún momento (es el síntoma del reuso de refresh token que este arreglo evita) |
| 19 | "Salir" y después pedir una ruta protegida, mirando las cookies en DevTools → Application | Las cookies de sesión quedan borradas, no inválidas-pero-presentes; y el redirect a `/entrar` trae el `Set-Cookie` de borrado |

Los casos **9, 10 y 12 son los específicos de `getClaims()`**; los **16 al 19,
los específicos del arreglo de cookies en los redirect** (el 16 y el 17 son el
corazón: antes de este cambio, ese 307 salía **sin** `Set-Cookie`). El resto es
regresión de los gates que ya estaban validados y que ahora dependen de
`haySesion` en vez de `user`.

Nota práctica para los casos 9, 10, 16, 17 y 18: en vez de esperar la hora real
del `exp`, se puede bajar temporalmente la vida del access token en Supabase →
Authentication → Sessions, o borrar a mano la cookie del access token dejando
la del refresh token. Lo segundo no toca configuración de la base y es
reversible cerrando sesión.

---

## "Salir" da HTTP 405 en producción — CORREGIDO el 28-sep

Gustavo/Nicolás lo vieron en `vecitap-app.vercel.app`, desde Admin con
`admin.prueba`: al tocar **Salir** la pantalla queda en `HTTP ERROR 405` y la
consola muestra
`POST https://vecitap-app.vercel.app/ … 405 (Method Not Allowed)`.

**La hipótesis de Nicolás es correcta:** un redirect **307** después de un POST
hace que el navegador **repita el POST** contra el destino, y `/` es una página
que solo atiende GET.

### El flujo completo de Salir

| Paso | Dónde | Qué pasa |
|---|---|---|
| 1 | `components/admin/MarcoAdmin.tsx:195` | `<form action="/api/auth/salir" method="post">` con un `<button type="submit">`. **No es Server Action ni `signOut()` en el cliente**: es un POST de formulario HTML, a propósito (funciona sin JavaScript — ver el comentario de `MarcoGarita.tsx:19`, el criterio es de la tableta vieja de la garita) |
| 2 | `app/api/auth/salir/route.ts:4` | Route Handler `POST`. Corre `supabase.auth.signOut()` (línea 6) |
| 3 | `app/api/auth/salir/route.ts:7` | `return NextResponse.redirect(new URL("/", request.url))` — **sin status explícito** |
| 4 | Next | `NextResponse.redirect()` **usa 307 por omisión** (verificado en `next/dist/esm/server/web/spec-extension/response.js:93`: `?? 307`) |
| 5 | Navegador | 307 = "repetí la petición igual, con el mismo método" → **vuelve a hacer POST, ahora contra `/`** |
| 6 | Next | `/` es `app/(marketing)/page.tsx`, una página: no tiene handler de POST → **405** |

Los cuatro módulos usan el **mismo** formulario, así que **no es específico de
Admin**: `MarcoAdmin.tsx:195` (Admin), `EncabezadoResidente.tsx:74` (Residente),
`EncabezadoOperador.tsx:47` (Operador) y `MarcoGarita.tsx:57` (Garita) postean
todos a `/api/auth/salir`. **Confirmado por Nicolás:** pasa igual al salir desde
`/mi` con `residente.prueba`. Eso descarta cualquier causa propia de Admin (el
formulario del lateral, el layout de `[orgId]`, el gate de `tiene_rol`) y deja
al Route Handler compartido como único punto de falla — con la consecuencia
útil de que **una sola línea arregla los cuatro módulos a la vez**.

### ¿De dónde sale el 307? ¿Es regresión de hoy?

**Sale del Route Handler, no de `redirigirConCookies()`. Y no es regresión: es
un bug latente desde la Fase 3.**

- `/api/auth/salir` **no está en `RUTAS_PROTEGIDAS`** (`proxy.ts:7`, que es
  `["/admin", "/mi", "/operador", "/garita"]`), así que el proxy lo deja pasar
  sin redirigir: `redirigirConCookies()` nunca se ejecuta en este flujo. El
  POST de rebote contra `/` tampoco es ruta protegida, así que tampoco.
- `app/api/auth/salir/route.ts` no se tocó hoy (`git status` limpio para ese
  archivo) y su único commit es `bfb85eb`, "Fase 3 - 2do commit: Auditoría".
- Por qué no había aparecido antes: **nadie había ejercido Salir**. No está en
  ninguna de las listas de casos validados, y la corrida de Playwright del
  bloque 0 fue explícitamente de solo lectura, sin formularios que escriban.
  El botón existe desde la Fase 3 y arrastra el bug desde entonces.

### ¿Quedó cerrada la sesión? Sí — CONFIRMADO

**Confirmado por Nicolás:** después de Salir, `/admin` redirige a `/entrar`. O
sea que el 405 pasa *después* de que la sesión ya se cerró: es una pantalla de
error sobre una acción que igual funcionó. **Severidad: UX, no seguridad.**

Coincide con el mecanismo: en un Route Handler, Next **mezcla las cookies
escritas vía `cookies()` en la respuesta que devuelve el handler, conservando
su status** (verificado en
`next/dist/server/route-modules/app-route/module.js:521-529`, con el comentario
"It's possible cookies were set in the handler, so we need to merge the
modified cookies and the returned response here"). El `signOut()` del paso 2
borra las cookies por ese camino, así que el 307 del paso 3 ya sale con el
`Set-Cookie` de borrado.

**Lo que este dato descarta**, y por eso importaba preguntarlo: que el borrado
de cookies se estuviera perdiendo en el redirect. Ese habría sido un bug
distinto —de la misma familia que el de `redirigirConCookies()` en `proxy.ts`,
arreglado hoy— y habría necesitado otra corrección (escribir las cookies sobre
la respuesta a mano). No es el caso: el único defecto es el status code.

De paso, que `/admin` rebote a `/entrar` después de salir **ejercita el caso 11
de la matriz** de `getClaims()`: el proxy detecta correctamente "no hay sesión"
con la verificación local.

### Por qué el 26-sep "funcionaba": dev no da 405, producción sí

Nicolás preguntó si el flujo de Salir había cambiado desde el 26-sep, cuando en
la validación de Operador llevaba a `/` sin error. **No cambió nada.** Lo
verificado con `git log`:

- `app/api/auth/salir/route.ts` tiene **un solo commit**, `bfb85eb` del 20-sep
  ("Fase 3 - 2do commit: Auditoría"). Nunca se tocó.
- `components/operador/EncabezadoOperador.tsx` tiene **un solo commit**,
  `99f9926` del 25-sep ("Fase 4 - Operador (no validado)"), y ya traía el
  mismo `<form action="/api/auth/salir" method="post">` — comprobado con
  `git show 99f9926:…`. O sea que el 26-sep el código era **idéntico** al de
  hoy.

Entonces la diferencia no está en el código sino en **dónde se probó**, y es
medible:

| Servidor | `GET /` | `POST /` |
|---|---|---|
| `npm run dev` | 200 | **200** |
| `next start` (build de producción) | 200 | **405** |

Medido en esta sesión contra los dos servidores locales. **En dev, el
re-POST que dispara el 307 renderiza la página como si nada**; solo el build de
producción devuelve 405. La validación del 26-sep fue contra `npm run dev`, así
que el bug estaba ahí y era **invisible**. Apareció ahora porque es la primera
vez que alguien toca Salir en un build de producción.

**Lección de proceso, de la misma familia que la de la Fase 2** ("probar también
recargando con la preferencia ya guardada"): **hay una clase de bug que dev no
muestra.** Todo lo que dependa del método HTTP o del status de una respuesta
—POST a una página, 405, redirects que preservan método— hay que probarlo
contra `next start` o contra el Preview de Vercel, no contra `npm run dev`. Para
Salir en concreto: probarlo en los cuatro módulos sobre un build de producción.

### La corrección aplicada

**Una línea, un archivo, y no toca `proxy.ts`** (`app/api/auth/salir/route.ts`):

```ts
return NextResponse.redirect(new URL("/", request.url), 303);
```

`303 See Other` es exactamente el status para el patrón POST → redirect → GET:
le dice al navegador que siga el `Location` **con GET**, en vez de repetir el
POST. Verificado que Next lo admite (`303` está en el `REDIRECTS` de
`response.js:7-13`) y que el merge de cookies del párrafo anterior conserva el
status que devuelve el handler, así que el borrado de sesión sigue viajando
igual.

No `302`: en la práctica los navegadores también cambian a GET con 302, pero la
especificación dice que el método no debería cambiar. `303` declara la
intención sin ambigüedad.

**Por qué no hay que tocar `proxy.ts`**, como marcó Nicolás: sus cuatro
redirects son para **navegaciones GET**, donde 307 es lo correcto —preservar el
método es justo lo que se quiere al rebotar un GET— y además ninguno participa
de este flujo.

**Verificado end-to-end sobre un build de producción local** (`next start`, no
`npm run dev`, que es justo lo que no lo hubiera mostrado):

```
POST /api/auth/salir  →  303 See Other, Location: /
                      →  GET /  →  200 OK
```

Antes del cambio esa cadena era `307 → POST / → 405`. Se probó sin cookies, así
que el `signOut()` no tenía ninguna sesión que revocar y no hubo tráfico contra
la base.

Un detalle por si alguien repite la prueba: `curl -L -X POST` **no** sirve, da
un falso negativo. `-X` fuerza el método en toda la cadena de redirecciones y
tapa justamente lo que se quiere medir. Hay que usar `curl -L --data ""`, que
es un POST de verdad y deja que curl cambie a GET en el 303, como hace un
navegador.

**Todavía falta probarlo en el navegador**, en los cuatro módulos y sobre un
build de producción (Preview de Vercel): que Salir lleve a `/` sin error desde
Admin, `/mi`, `/operador` y `/garita`.

### Anotado, sin arreglar: el 307 del proxy frente a un POST

Hoy es teórico y por eso no se propone cambiarlo, pero conviene que quede
escrito. Si el proxy alguna vez rebotara un **POST** a una ruta protegida (una
sesión que vence justo cuando alguien envía un formulario), el 307 de
`redirigirConCookies()` repetiría ese POST contra `/entrar` y daría el mismo
405. Hoy no puede pasar: **no hay ninguna Server Action en el repo**
(verificado: cero `"use server"`) y el único POST de formulario es el de Salir,
que va a una ruta no protegida. Si más adelante se adoptan Server Actions,
`redirigirConCookies()` debería recibir el status y usar `303` cuando el método
no sea GET.

---

## Zona horaria: el día local vs. el día UTC — auditoría del 28-sep

**Bug confirmado en la validación de Garita:** una nota registrada a las 22:59
hora de Venezuela del 28-sep (02:59 UTC del 29) no aparece en la Bitácora del
28 — aparece en la del 29. Migración propuesta, **sin aplicar**:
`supabase/migrations/20260928140000_garita_bitacora_dia_local.sql` + su
rollback. Toca una función `SECURITY DEFINER` en la base compartida: la aplica
Nicolás, avisándole antes a Gustavo.

### La causa, y cuál de las dos expresiones es

`garita_bitacora` tiene **dos** lugares que dependen de la zona, y conviene no
confundirlos porque solo el segundo explica el caso reportado:

1. `v_f := coalesce(p_fecha, current_date)` — `current_date` es el día en la
   zona de la sesión. **No es la causa de este caso:** tanto
   `VistaBitacora.tsx` como `garita.html` mandan siempre `p_fecha`, así que
   ese default nunca se usa desde la app.
2. `b.creado_en >= v_f::timestamptz and b.creado_en < (v_f + 1)::timestamptz`
   — **esta sí.** Castear `date` → `timestamptz` interpreta la medianoche en
   la zona de la sesión (UTC en PostgREST). Pedir el 2026-09-28 abre la
   ventana `[28-sep 00:00 UTC, 29-sep 00:00 UTC)`, que en Venezuela es
   `[27-sep 20:00, 28-sep 20:00)`: el "día" del vigilante arrancaba a las 8 de
   la noche anterior y se cortaba a las 8 de la noche. **Cuatro horas de cada
   turno de noche caían en el día equivocado.**

La corrección arregla las dos.

### Auditoría: qué más decide un día, y a qué le afecta la zona

Hecha sobre `esquema_inicial.sql` como mapa. **Nivel de confianza:** el dump
es del 27-sep, pero para las tres funciones que Nicolás trajo hoy con
`pg_get_functiondef` (`garita_bitacora`, `garita_dentro`, `garita_vehiculos`)
se comparó y **coincide** — el arreglo del correo del vigilante de Gustavo ya
estaba en el dump. Eso sube la confianza en el mapa, pero coincidir en 3 de
~40 funciones no prueba que coincida en todas: la columna "releer" marca las
que hay que sacar de la base antes de tocarlas.

| Función / objeto | Criterio de fecha | ¿Le afecta la zona? | ¿Releer antes de tocar? |
|---|---|---|---|
| **`garita_bitacora`** | `current_date` + `v_f::timestamptz` (L1875, L1882-83) | **SÍ — bug confirmado.** Ventana corrida 4 h | **No hace falta:** es la versión de hoy, traída con `pg_get_functiondef` |
| `garita_dentro` | ninguno: filtra `estado = 'dentro'` | No. No mira fechas | Ya releída hoy |
| `garita_vehiculos` | ninguno: filtra por placa/código | No | Ya releída hoy |
| `libro_edificio` | `p.cerrado_en::date between p_desde and p_hasta` (L2526, L2531) | **SÍ, y es el de mayor consecuencia:** castea `timestamptz`→`date` con la zona de la sesión. Un mes cerrado después de las 20:00 se asienta en el libro con la fecha del día siguiente — y si cae el último día del mes, **en el mes siguiente** | **Sí**, antes de tocarla |
| `historial_unidad` | `p.cerrado_en::date` ×4 (L2392-2411) | **SÍ:** mismo cast. El estado de cuenta del residente puede mostrar la cuota con un día de más | **Sí** |
| `cerrar_periodo` | `current_date` al insertar ajustes (L428, L437) | **SÍ, leve:** la fecha del ajuste generado puede quedar un día adelante | **Sí** (es la que cierra el mes: revisión cuidadosa) |
| `generar_cobros_vencidos` | `s.proximo_cobro <= current_date` (L2300), `c.desde + s.dias_gracia < current_date` (L2324) | **SÍ, leve:** un cobro puede dispararse hasta 4 h antes de lo previsto. Corre por cron, no por clic | **Sí** |
| `generar_cobro_interno` | `coalesce(p_desde, …, current_date)` (L2260) | **SÍ, leve:** solo si no se manda `p_desde`. La app siempre lo manda | **Sí** |
| `cargar_tasa` / `completar_tasa` | `if p_fecha > current_date + 1` (L256, L677) | **No en la práctica:** es una guarda de "no muy futuro" con 1 día de margen, que absorbe el desfase | No, si no se toca |
| `tasa_atrasada` | `(current_date - t.fecha)::int` (L3770) | **SÍ, cosmético:** el contador de "atrasada N días" puede decir uno más después de las 20:00 | No urgente |
| `tasa_del_dia` | `p_fecha date DEFAULT CURRENT_DATE` (L3797) | **SÍ, leve:** mismo caso que arriba | No urgente |
| `traer_tasa_bcv` | `(… ::timestamptz at time zone 'America/Caracas')::date` (L3882-83) y `fecha >= current_date` (L3906) | **Parcial, y es el buen ejemplo:** la fecha que publica el BCV **ya** la convierte bien a Caracas. La guarda de la L3906 sigue en `current_date` | No urgente |
| `correo_recibo` | `r.nota_hasta < current_date` (L786) | **SÍ, cosmético:** una nota al pie puede dejar de mostrarse 4 h antes | No |
| `crear_cliente` / `fijar_cliente` | `current_date` como inicio de suscripción (L942, L1675) | **SÍ, leve:** fecha de alta un día adelante si se crea de noche | No |
| `crear_invitacion_visita`, `garita_validar`, `garita_entrada`, `garita_salida` | `now()` contra `timestamptz` (`desde`/`hasta`) | **NO, y está bien así.** Nunca reducen un instante a un día: comparan instantes contra instantes. El modelo de vigencia de invitaciones es correcto | No |
| Tablas: `pagos.fecha`, `ajustes.fecha`, `suscripciones.inicio`, `vinculos.desde` | `DEFAULT CURRENT_DATE` | **SÍ, leve:** solo cuando se inserta sin fecha explícita. Los formularios mandan fecha | No (cambiar un default toca DDL de tabla) |

**Del lado del cliente, el mismo patrón — CORREGIDO el 28-sep** (aprobado por
Nicolás; registrado como **caso 30** de `docs/casos-de-uso-mejorados.md`, desvío
mantenido por riesgo de datos):

| Dónde | Usaba | Efecto que tenía |
|---|---|---|
| `Pagos.tsx:65,199` | `hoyISO()` (**UTC**) | **Riesgo de datos:** después de las 20:00, el pago o la exoneración se guardaba en `pagos`/`ajustes` con la fecha de mañana |
| `FormularioReportarPago.tsx:50,158,279` | `hoyISO()` | Lo mismo, y además el `max` del input y la validación "no futura" **dejaban pasar el día siguiente** |
| `ConsolaOperador.tsx:111,123,326` | `hoyISO()` | Tasa cargada con fecha de mañana; nombre del CSV de cartera con el día equivocado; pastilla "vencido" hasta 4 h antes |
| `FichaCliente.tsx:52,114,147` | `hoyISO()` | Inicio de suscripción y fecha de pago de un cobro, un día adelante |
| `VistaBitacora.tsx:30,94,146` | `hoyLocalISO()` (zona **del navegador**) | Correcto en una tableta bien configurada; con la zona mal puesta le pedía a la base un día distinto |

**Lo aplicado:** `lib/formato.ts` — `hoyLocalISO()` quedó fijada a
`America/Caracas` con `Intl.DateTimeFormat`, y **`hoyISO()` (la de UTC) se
eliminó**, en vez de dejarla al lado invitando a elegir la equivocada. Los 11
puntos de la tabla pasaron a `hoyLocalISO()`. La zona vive en **una sola
constante** del cliente (`ZONA_VECITAP`), cuyo par del lado de la base son
`hoy_local()` / `inicio_dia_local()`.

Dos detalles de implementación que valen la pena:

- Se arma con `formatToParts` y no con `format()`, para no depender del patrón
  de fecha de ningún locale — el orden y los separadores los pone nuestro
  código, no ICU.
- Al no depender ya de dónde corre, `hoyLocalISO()` pasó a ser **segura en un
  Server Component** (antes no: servidor y navegador podían calcular días
  distintos y romper la hidratación). Hoy solo la usan Client Components, pero
  deja de ser una trampa.

**Comprobado en vivo**, y con la suerte de que se hizo dentro de la ventana
exacta del bug (23:38 del 28-sep en Venezuela, o sea 03:38 del 29 en UTC):

```
ahora (UTC)            2026-09-29T03:38:07Z
hoyISO() viejo (UTC)   2026-09-29   ← el bug
hoyLocalISO() nuevo    2026-09-28   ← correcto
```

Fuera de esa ventana de cuatro horas las tres versiones dan lo mismo, que es
justamente por qué el problema pasó desapercibido tanto tiempo: **el 83 % del
día el código equivocado da el resultado correcto.**

### La corrección propuesta, y la auxiliar

La migración crea dos funciones chicas y arregla `garita_bitacora`:

- **`hoy_local()`** → el día de hoy en `America/Caracas`, para reemplazar
  `current_date` cuando se quiere decir "hoy".
- **`inicio_dia_local(p_dia date)`** → el instante en que arranca ese día
  local, para armar la ventana `>= inicio_dia_local(d)` /
  `< inicio_dia_local(d + 1)` sin castear `date::timestamptz`.

**Por qué la auxiliar y no todo en línea** (Nicolás pidió evaluarlo): ya hay
un segundo consumidor planificado (el bloque 13, ver abajo), la auditoría de
arriba dejó más candidatos, y sobre todo `AT TIME ZONE` significa **dos cosas
distintas** según el tipo de la izquierda — `timestamptz AT TIME ZONE z` da un
`timestamp` local, `timestamp AT TIME ZONE z` da un instante absoluto. Ese es
el pie de banana real, y encerrarlo en una función evita que cada call site lo
reescriba. Además, el día que haya un cliente fuera de Venezuela hay un solo
lugar que cambiar.

**La simplificación que esto asume, dicha explícitamente:** zona única escrita
a mano. Correcto mientras todos los clientes estén en Venezuela (premisa
confirmada por Nicolás). El modelo correcto a largo plazo es una columna de
zona por organización o por edificio — **queda como decisión a revisar, no
como olvido**, y la auxiliar hace que esa migración futura sea más barata, no
más cara.

Se usa el **nombre** `America/Caracas`, no `-04:00`: Venezuela ya cambió de
offset una vez (−04:30 entre 2007 y 2016), así que el nombre sobrevive a un
cambio de política. Hay precedente en la propia base — `traer_tasa_bcv` ya lo
usa. Las dos auxiliares **no** son `SECURITY DEFINER` a propósito (no leen
ninguna tabla; `AGENTS.md` advierte no sumar `SECURITY DEFINER` sin
necesidad) y quedan `STABLE`, que alcanza: se evalúan una vez por consulta y
el `where` sigue pudiendo usar índice sobre `creado_en`.

### El lado del cliente queda coherente, con una salvedad

`hoyLocalISO()` (`lib/formato.ts:97-101`) calcula hoy en la zona **del
navegador**, y `VistaBitacora.tsx` **siempre** manda `p_fecha` explícito
(líneas 50 y 64), nunca deja que la base ponga el default. Con la corrección
aplicada:

- En una tableta configurada en hora de Venezuela, cliente y base coinciden:
  el selector abre en el día local y la base devuelve ese mismo día local. ✅
- **La salvedad:** si la tableta tiene mal la zona (riesgo real en un equipo
  barato de una garita), el cliente pediría otro día. La base ya no se
  equivoca, pero el cliente le pide el día equivocado. La solución sería fijar
  `hoyLocalISO()` a `America/Caracas` con `Intl.DateTimeFormat`, en vez de
  usar la zona del navegador.

**No se tocó `hoyLocalISO()` en esta sesión, a propósito:** fijarla a Caracas
es la misma decisión de producto que la zona única de la base (todos los
clientes en Venezuela), así que conviene decidirla junto con la migración y
que las dos puntas cambien a la vez. Hoy además replica exactamente lo que
hace `main`.

### `garita.html` de `main` tiene el mismo comportamiento

Sí, idéntico, y **el port es fiel** — el bug no lo introdujo la migración:

- `garita.html:242-245` define su propio `hoyISO()` con **la misma
  implementación** que nuestra `hoyLocalISO()` (`setMinutes(... -
  getTimezoneOffset())`), o sea la zona del navegador.
- `garita.html:860` lo usa como `value` del `<input type="date">` y
  `garita.html:866` manda `p_fecha: $("#fecha").value || hoyISO()` — siempre
  explícito, igual que el port.
- Llama a **la misma** `garita_bitacora` de la base, así que la ventana se
  calcula igual de mal.

Conclusión: el bug es de la función de la base, compartida por los dos. Al
aplicar la migración, **`main` queda arreglado de paso**, sin tocar el HTML.

### Segunda ronda (pendiente): las cinco funciones de la base

Decidido el 28-sep: **no se escribe la migración todavía.** Primero Nicolás
trae el SQL real de las cinco con `pg_get_functiondef`, y recién con ese CSV se
propone la corrección usando `hoy_local()` / `inicio_dia_local()`. Es el mismo
criterio que ya evitó dos errores (el de `edificios_visibles()` en la Sesión 1
de Admin y el de `p_unidad` en el bloque 11): no asumir la forma de una función
de la base sin haberla visto.

**La consulta, lista para copiar:**

```sql
select p.proname,
       pg_get_functiondef(p.oid) as definicion
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('libro_edificio',
                     'historial_unidad',
                     'cerrar_periodo',
                     'generar_cobros_vencidos',
                     'generar_cobro_interno')
 order by p.proname;
```

Qué se espera encontrar en cada una (del mapa del dump, a confirmar con el
CSV): `libro_edificio` y `historial_unidad` con `cerrado_en::date`;
`cerrar_periodo` con `current_date` al insertar ajustes;
`generar_cobros_vencidos` con dos comparaciones contra `current_date`;
`generar_cobro_interno` con `coalesce(p_desde, …, current_date)`.

**Orden de prioridad sugerido para cuando llegue el CSV:** `libro_edificio`
primero (es la única donde el desfase puede mover un cierre al **mes**
equivocado del libro contable), después `historial_unidad` (el estado de cuenta
del residente), y las tres restantes al final (son de magnitud "un día" y dos
de ellas corren por cron, no por clic).

### Los `DEFAULT CURRENT_DATE`: solo uno se usa de verdad

Auditado el 28-sep, revisando cada `insert`/`upsert` del cliente. La pregunta
era si la app manda siempre la fecha explícita o si el default de la columna
llega a dispararse:

| Columna | ¿La app manda la fecha? | Detalle |
|---|---|---|
| `pagos.fecha` | **Sí, siempre** | Admin `Pagos.tsx:162` (`fecha: f.fecha`, del formulario) y Residente `FormularioReportarPago.tsx:190`. El default no se dispara nunca desde la app |
| `ajustes.fecha` | **Sí, siempre** | `Pagos.tsx:199` (ahora `hoyLocalISO()`). Aparte, `cerrar_periodo` inserta ajustes con `current_date` **explícito** — eso es la función, no el default, y va en la segunda ronda |
| `suscripciones.inicio` | **Sí, siempre** | `FichaCliente.tsx:114` (`inicio: s.inicio \|\| hoyLocalISO()`). Aparte, `crear_cliente`/`fijar_cliente` lo ponen con `current_date` explícito |
| **`vinculos.desde`** | **NO — nunca.** El default es el único que se usa | Tres puntos insertan vínculos sin `desde`: `AltaUnidad.tsx:79`, `DatosUnidad.tsx:81` e `ImportarUnidades.tsx:97` |

**La severidad de `vinculos.desde` es baja, y conviene decirlo con precisión
para no inflarla:** el valor guardado puede quedar un día adelante si se da de
alta un propietario después de las 20:00, pero **nada en la app filtra por
`desde`**. `vigente()` (`lib/admin/personas.ts:8-10`) decide quién es el
propietario actual mirando **solo** `!v.hasta`, así que un `desde` futuro no
esconde a nadie. El único uso real de la columna es un `order by v.desde desc`
dentro de `destinatarios_de` (dump L1282), que podría reordenar dos vínculos
del mismo tipo creados la misma noche. O sea: es un dato de registro
ligeramente corrido, no un cambio de comportamiento.

Por eso **no** se propone tocar el `DEFAULT` de la columna en esta ronda:
cambiarlo es DDL de tabla sobre la base compartida por un beneficio cosmético.
Las dos formas de arreglarlo cuando se decida, para tenerlas escritas:
mandar `desde: hoyLocalISO()` desde los tres puntos del cliente (sin tocar la
base), o `ALTER TABLE vinculos ALTER COLUMN desde SET DEFAULT hoy_local()`
(una sola vez, y cubre cualquier insert futuro que se olvide de mandarla). La
segunda es más robusta y depende de que la migración de las auxiliares ya esté
aplicada.

### Bloque 13: tiene que usar el mismo criterio de día local

Anotado también en la sección del bloque 13: cuando arranque la vista de
Garita de solo lectura dentro de Admin (visitas del día + bitácora, selector
limitado a 30 días), **tiene que decidir el día con `hoy_local()` /
`inicio_dia_local()`**, no con `current_date` ni casteando
`date::timestamptz`. Si no, Admin y la garita van a mostrar bitácoras
distintas del mismo día, y el desfase de 4 h reaparece en la pantalla nueva.
Vale para las dos piezas: la bitácora y la función nueva de "visitas del día"
que ese bloque va a necesitar (ver la investigación previa del bloque 13:
`garita_dentro` no sirve porque no tiene parámetro de fecha).

---

## Pendientes para fases futuras

### Fase 4 — al migrar Admin

- Unificar el formato de `pagos.documento_origen` (`V-12345678`). Admin es
  el único módulo que falta y que muestra/concilia pagos individuales
  (Operador no llega a ese detalle — ver nota en su sección de arriba);
  tiene que contemplar los formatos legacy que ya conviven en la tabla
  (`"V12345MIJO"`, `"24223950"`, sin prefijo, etc.) — no migrar esos datos
  previos, solo normalizar lo que escriban los formularios nuevos.
- La alícuota se muestra como "100,0000%" (cuatro decimales) en
  `TarjetaSaldo`. Confirmado (2026-09-26, inventario de Admin) que los dos
  HTML originales usan el mismo formato de cuatro decimales sin redondeo:
  `app.html` (líneas donde se muestra la alícuota de la unidad) y
  `residente.html:472,586,803` (`nf(4).format(...)`, el mismo `nf` que ya
  existe en `lib/formato.ts`). No es un redondeo que la migración de
  Residente introdujera por error — es fiel al original. Queda pendiente
  solo si se decide *cambiar* el formato (sigue sin ser una decisión
  tomada, ver `docs/inventario-admin.md`).
- Cómo se acepta una invitación en los HTML originales (`app.html`/
  `residente.html`): revisar y documentar como parte del inventario de
  Admin, para tener la base de comparación de la prueba funcional de la
  migración de membresías (casos 8, 9 y 10 de
  `docs/casos-de-uso-mejorados.md` — construida y aplicada estructuralmente,
  falta esa prueba funcional).

### Fase 5 — Endurecimiento multi-tenant y de escala

Auditoría completa de RLS ya realizada (antes de iniciar el desarrollo):
todas las tablas tienen RLS activo, las funciones de seguridad
(`puede_operar`, `tiene_rol`, `es_operador`, etc.) usan `SECURITY
DEFINER` con `search_path` fijo correctamente, los flujos sensibles
(registrar pagos) ya tienen protecciones adecuadas. Diseño evaluado como
sólido.

Pendiente puntual:
- Cambiar la política **`correos_malos_ver`** de `auth.uid() IS NOT
  NULL` a `es_operador()`, igual que ya tiene `correos_malos_borrar` —
  hoy es inconsistente que cualquier usuario logueado pueda ver esa tabla
  si solo el operador puede borrarla.
  **Migración escrita el 28-sep, sin aplicar** (la aplica Nicolás en las dos
  bases): `supabase/migrations/20260928130000_correos_malos_ver_solo_operador.sql`
  + su rollback en `supabase/rollbacks/`, los dos con su consulta de
  verificación sobre `pg_policies`. Verificado antes de escribirla que el
  cambio no rompe nada: las tres funciones que tocan la tabla
  (`encolar_recibos` y `resumen_correos` leen, `despachar_correos` escribe)
  son `SECURITY DEFINER`, así que no pasan por RLS, y del lado del cliente no
  hay ninguna consulta directa — `correos_malos` solo aparece en
  `types/supabase.ts` (grep sobre el código nuevo y los cuatro HTML de
  `main`). No se toca ningún `GRANT`: un `select` de quien no es operador
  devuelve 0 filas en silencio, igual que `operadores`/`secretos`/
  `tasa_pendiente`.
- Confirmar que ningún componente del frontend llame directo a
  `operadores`, `secretos` o `tasa_pendiente` vía `.from(...)` — están
  intencionalmente bloqueadas (RLS activo sin políticas) y solo deben
  tocarse por funciones de seguridad o desde el backend.
- El generador de tipos (`supabase gen types`) tampoco marca nullable las
  columnas de un `RETURNS TABLE` de una función — por eso
  `mis_unidades().saldo` aparece como `number` en `types/supabase.ts`
  cuando en realidad puede ser `null` (`saldo_visible()` lo devuelve así a
  propósito para inquilinos con `inquilino_ve='mes'`, ver Fase 4 arriba).
  Mismo problema de fondo que los estados sin enum (Fase 3): el tipo
  generado no es una garantía completa — hay que verificar contra la
  función real antes de confiar ciegamente en él.
- Revisar si los roles `anon` y `authenticated` tienen `EXECUTE` sobre
  `saldo_unidad` directamente. Esa función no es `SECURITY DEFINER`, no
  fija `search_path`, y no hace control de acceso propio — el gate real
  está en `saldo_visible()`, que es la que el frontend usa indirectamente
  vía `mis_unidades()`. El frontend no necesita (ni debería poder) llamar
  a `saldo_unidad` directamente.
- **Bug encontrado validando la escritura de Operador:**
  `traer_tasa_bcv()` hace `delete from tasa_pendiente` sin `WHERE`.
  Supabase lo rechaza cuando la función se invoca vía API ("DELETE
  requires a WHERE clause"), así que el botón "Traer ahora" del operador
  falla — el cron sí funciona porque corre con otro camino de ejecución
  que no pasa por ese mismo rechazo. Corrección: `where request_id =
  v_req`. Es una función `SECURITY DEFINER` — la misma categoría que
  `puede_operar`/`tiene_rol`/`es_operador` de más arriba — así que
  cualquier edición acá merece la misma revisión cuidadosa, no un cambio
  de una línea sin más.
- **`administra_algo()` no filtra `membresias.activo`** (anotado el 08-oct,
  revisión cruzada de la ronda 2). `tiene_rol()` sí lo filtra. Con una
  membresía de administración desactivada, `/destino` manda a `/admin`, y
  ahí no aparece ninguna organización (se ve "Nueva administradora"). No da
  acceso a nada, pero los dos criterios tienen que ser el mismo. Es una
  función `SECURITY DEFINER` de la lista de arriba: cambio con revisión
  cuidadosa, en su propia migración. Mientras tanto, los rechazos por rol ya
  no saltan a /destino sino a /sin-acceso (ronda 3), así que la diferencia no
  puede generar un bucle.
- **Política `org_editar` de `organizaciones`** (anotado el 08-oct):
  `USING tiene_rol(id, [propietario_cuenta])` sin `WITH CHECK`, para
  UPDATE de la fila entera. El plan C (05-oct) dice que un disparador
  bloquea `plan`, tipo y tope de edificios y que hay permisos por columna;
  falta verificarlo contra la base y decidir si la política tiene que
  limitarse a las columnas que la administradora sí puede tocar (nombre,
  RIF, logo).
- El aviso "La API respondió: …" que muestra "Traer ahora" cuando falla
  es confuso: ese mensaje sale del `error` que devuelve la propia base
  (el bug de arriba), no de una respuesta real de DolarAPI — vale la pena
  revisar el texto para que no le eche la culpa a un tercero que no tuvo
  nada que ver.
- **`saldo_unidad().mora` cuenta una exoneración negativa como mora**
  (anotado el 18-oct en «Ronda 4»; decisión de Nicolás del 24-oct). Un ajuste
  con monto menor que cero, que sube la deuda, aparece en «de eso, mora»
  porque esa resta no distingue el signo. **La exoneración negativa no se
  bloquea:** es una función a propósito de `main` («Negativo la sube») y
  «Cargar saldos» la recomienda para corregir un mes cerrado. Lo que queda por
  revisar es `saldo_unidad()`: que la mora ignore los ajustes negativos (o
  los trate como cargo, no como mora). Solo afecta al dato de la mora, no al
  saldo total ni a las cuotas.

### Migración de esquema de `membresias` — adelantada de Fase 5 a Fase 4 (desvío deliberado)

**Desvío deliberado del plan, sujeto a revisión con el socio al terminar la
migración.** `membresias` tenía un índice único sobre `(org_id, usuario_id)`:
un usuario solo podía tener UNA membresía por organización — un propietario
con dos unidades en el mismo condominio, o alguien que además de vivir en su
unidad participa en la junta de condominio, no se podían representar. Esto
estaba anotado como "decisión de negocio pendiente" para la Fase 5, pero
bloqueaba una decisión necesaria antes de migrar Admin, así que se investigó
y se decidió ahora, adelantando a la Fase 4 lo que iba a ser una migración de
esquema de Fase 5.

Decisión tomada (2026-09-26): sí, una persona puede tener varias membresías
en la misma organización (dos unidades, o junta + residente, o administrador
+ residente). Investigación completa (auditoría de la restricción, de las 16
funciones que leen `membresias`, de `app.html` y del código migrado) y los 3
casos de comportamiento resultantes en `docs/casos-de-uso-mejorados.md`
(casos 8, 9 y 10):
- Caso 8 — nueva restricción única por persona + rol + alcance, en vez de
  por persona + organización.
- Caso 9 — `aceptar_invitacion` deja de sobrescribir una membresía existente
  en silencio; se elimina también la protección basada en una sola fila
  "actual" por organización (juicio de producto marcado explícitamente para
  que el socio lo confirme: un administrador que acepta ser residente de su
  misma organización ya no se bloquea).
- Caso 10 — `crear_invitacion`/`aceptar_invitacion` normalizan
  `unidad_id`/`edificio_id` según el rol antes de guardar (bug de datos
  encontrado en el camino: 2 membresías de residente tenían un edificio
  guardado de más).

**Estado: aplicada y verificada estructuralmente; prueba funcional del flujo
de invitaciones pendiente.** Aplicada en el SQL Editor de Supabase el
2026-09-26 (PostgreSQL 17.6). Verificado tras aplicar:
- Única restricción `UNIQUE` en `membresias`:
  `membresias_persona_rol_alcance_key`,
  `UNIQUE NULLS NOT DISTINCT (org_id, usuario_id, rol, unidad_id, edificio_id)`.
- Las 2 filas del PASO 1 (limpieza) quedaron con `edificio_id` en `NULL` y
  `unidad_id` intacto.
- `crear_invitacion` y `aceptar_invitacion` quedaron con la versión nueva.

Falta la prueba funcional del flujo real de invitaciones (invitar, aceptar,
reactivar una membresía dada de baja, rechazar un conflicto de relación) —
se hará al preparar la cuenta de administrador y la organización de prueba
de Admin.

Archivos:
- `supabase/migrations/20260926120000_membresias_multiples_por_organizacion.sql`
- `supabase/rollbacks/20260926120000_membresias_multiples_por_organizacion_rollback.sql`

**Pendiente de Fase 7 (CI/CD):** esta migración se aplicó a mano en el SQL
Editor, no vía `supabase db push`, así que no quedó registrada en el
historial de migraciones de Supabase (`supabase_migrations.schema_migrations`).
Si al llegar a la Fase 7 se adopta `supabase db push`/CLI como flujo de
migraciones, marcarla antes como aplicada con
`supabase migration repair --status applied 20260926120000` — si no, la CLI
va a intentar reaplicarla y va a chocar contra objetos que ya existen.

### Fase 5 — Registro de residentes (alcance, no de esta fase 5 todavía)

Decisión explícita durante la migración de Residente (Fase 4): el `signUp`
y la pantalla de aceptar invitación **no son parte de la migración** — los
HTML originales no tienen pantalla de registro (las cuentas se crean desde
el dashboard de Supabase), así que es funcionalidad nueva, no un port. El
modelo de registro todavía se está definiendo, y su lugar natural es esta
fase, junto con el rate limiting de formularios públicos que ya está en su
alcance.

El código ya existe pero quedó **deliberadamente sin punto de entrada**,
a la espera de esa definición:
- `app/(marketing)/entrar/FormularioEntrar.tsx` — tiene el modo "crear"
  (signUp) implementado; el botón que cambiaba a ese modo se quitó a
  propósito, así que hoy es código muerto (nunca se ejecuta) pero no se
  borró.
- `components/residente/Invitacion.tsx` — pantalla de aceptar invitación
  (RPC `aceptar_invitacion`), no referenciada desde ninguna ruta.
- `app/(residente)/mi/page.tsx` — el caso de "cuenta sin unidades" ya no
  renderiza `Invitacion`; muestra un mensaje estático ("contacte a su
  administración") en su lugar.

### Decisión de producto pendiente — Generar cobro (Operador)

Encontrado validando la escritura de Operador, no es un bug de la
migración sino un riesgo de diseño que ya tenía `operador.html`: "Generar
el cobro del período" avanza `proximo_cobro` un período por cada clic, y
"Anular" un cobro **no revierte** ese avance. Un doble clic accidental, o
generar y después anular un cobro por error, deja al cliente sin cobrar
un mes entero — la única forma de arreglarlo hoy es corregir
`proximo_cobro` a mano en la ficha. Evaluar agregar una confirmación
("¿generar el cobro de este período?") antes de ejecutar la acción.
Como es una decisión de producto (cambia el flujo, no corrige un error
de paridad con el original), queda para revisar con Nicolás antes de
tocar el botón — no forma parte de ninguna fase todavía.

### Pedidos de Gustavo para más adelante (04-oct)

Anotados, sin plan ni fecha. Ninguno es parte del bloque de mejoras para
la próxima carga del piloto.

1. **Que el residente corrija sus propios datos de contacto** (teléfono,
   correo, correo de respaldo) desde `/mi`. Hoy los cambia solo la
   administración, en la ficha de la unidad. Ojo al diseñarlo: los datos
   viven en `personas`, que es de la administración, mientras que el
   residente entra por su cuenta (`membresias`), y no hay un vínculo entre
   su cuenta y su persona. Hace falta decidir ese vínculo, y si el cambio
   se aplica directo o pasa por aprobación de la administradora.
2. **Distinguir el tipo de unidad** (oficina, local, estacionamiento…).
   Hoy `unidades` no tiene ese dato. En la planilla del piloto aparece como
   prefijo del código ("PB.", "Mz.") y como una fila "Estacionamiento" sin
   alícuota, que el importador omite.

### Para después de la fase 1 (validación en el Preview, 05-oct)

Anotados por Nicolás al validar la fase 1. No se hacen ahora.

1. **Saldo a favor en Propietarios:** hoy sale en negro con signo menos.
   Mostrarlo como "A favor $ X".
2. **Prefijo "Sr." duplicado:** el prefijo automático se suma al que ya
   trae la planilla.
3. **Botón desactivado que no lo parece:** un botón desactivado tiene que
   verse desactivado. Va con el patrón único de carga y guardado (E).
4. **D baja de prioridad:** no se reprodujo en el Preview. El edificio se
   crea y la pantalla se actualiza sola. El `router.refresh()` que falta en
   `PrimerEdificio.tsx` sigue siendo la causa probable si vuelve a pasar.
5. **Demasiadas llamadas a `tiene_rol`:** más de 15 en el mismo segundo al
   abrir una página (proxy, layouts y prefetch de los enlaces del menú).
   Hay que reducirlas. Toca autorización: va con revisión cruzada.

---

## Checklist de despliegue — piloto con datos reales (28-sep)

Configuración fuera del código, para Nicolás, antes de que el socio cargue
datos reales en la base de producción nueva vía el Preview de Vercel:

- [ ] **Migración de membresías** — la base de producción se arma desde un
  volcado de `vecitap-pruebas`, que **ya incluye** la migración
  `20260926120000`. **No aplicarla allá.** Al crear la base, correr solo las
  dos consultas de verificación: ¿existe la restricción
  `membresias_persona_rol_alcance_key` sobre `membresias`? ¿`crear_invitacion`
  y `aceptar_invitacion` ya tienen los cambios marcados en el archivo (los
  comentarios `-- CAMBIO:`)? Si alguna de las dos no está, el volcado no
  salió de donde se creía — parar y revisar antes de cargar nada.
- [ ] Variables de entorno del Preview de Vercel apuntando a la base de
  producción nueva (no a `vecitap-pruebas`).
- [ ] **Auth del proyecto de producción:**
  - [ ] Estado de **"Confirm email"**: decidir si queda encendido o apagado.
    Encendido, `signUp` no abre sesión y el residente tiene que confirmar el
    correo antes de poder pegar su código; apagado, entra derecho. El
    formulario de `/entrar` ya maneja los dos casos, pero cambia lo que hay
    que explicarle al residente al pasarle la invitación.
  - [ ] **SMTP propio.** El servicio de correo por omisión de Supabase tiene
    límites bajos y restricciones de destinatarios — con una carga real de
    residentes se topa. Configurarlo antes de invitar a nadie.
  - [ ] **Site URL** y **Redirect URLs** con la URL del Preview de Vercel,
    incluida la ruta de recuperación de clave (punto 5 de la sesión de hoy)
    y la de confirmación de correo si "Confirm email" queda encendido.
- [ ] Protección de acceso de los Preview de Vercel.
- [ ] Cuenta del administrador del socio (y su fila en `operadores` si
  corresponde) en la base de producción nueva.
- [x] **Hecho (27-sep, rama `integration`).** Copiar `logo-claro.png` y
  `logo-oscuro.png` de la raíz a `public/` — el merge de `main` (commit
  `3483ad8`) trajo los blobs nuevos del socio a la raíz, pero `public/` (lo que
  sirve la app Next) seguía con los viejos del 09-sep, porque `optimization`
  nunca había tocado esos archivos. Verificado por hash (`sha256sum`): los 4
  archivos quedaron idénticos raíz ↔ `public/`.
- [x] **Alta de organización: ya no aplica.** Desde el 28-oct solo el
  operador crea organizaciones (`20261028150000_solo_operador_y_ajustes_seguridad.sql`);
  una cuenta sin organización ve en `/admin` cómo escribirle a Vecitap.

---

## Casos de validación en escritura — carga de datos (Sesión 2, 27-sep)

Lista para que Nicolás la ejecute a mano. **Todo sobre Administradora Baja**
(`a91054da-5afa-47e1-98b7-028fb26b9f7a`), salvo el bloque 1, que necesita una
cuenta nueva sin organizaciones. **Nunca sobre Administradora Unión** — la está
usando el socio.

Cada caso dice si la escritura es **irreversible desde la app**: irreversible
significa que ninguna pantalla de la app la deshace, no que sea imposible de
arreglar (con acceso a la base casi todo se arregla). En una base de pruebas eso
es aceptable; la lista lo marca para que, al repetir esto contra producción, se
sepa de antemano dónde no hay vuelta atrás.

### Bloque 0 — Revalidación de lo que ya estaba validado y se tocó hoy

**Automatizado el 27-sep con Playwright** (instalado temporal, `npm install
--no-save playwright`, desinstalado al terminar — script en
`scripts/validacion-bloque0.mjs`, capturas en `scripts/capturas-bloque0/`,
carpeta ignorada por Git). Solo lectura: ningún formulario que escriba en la
base. **21/21 casos pasan**, dos corridas seguidas, sin errores de Postgres en
el log de `npm run dev` (se buscó `22P02`/`PGRST`/"invalid input syntax", nada
apareció). El detalle completo del run queda en
`scripts/capturas-bloque0/reporte.md` (no versionado — se regenera corriendo
el script de nuevo).

- [x] **`/mi/[unidadId]` sigue entrando** — recibo, reportar y pagos con
  `residente.prueba@vecitap.com`, todo 200. `/mi/no-es-uuid` → 404 limpio.
- [x] **`/admin/[orgId]/[edificioId]/*` sigue entrando** — Inicio, Propietarios,
  Cobros, Cierre del mes y Accesos con `admin.prueba@vecitap.com`, todo 200.
  `/admin/no-es-uuid` lo intercepta `proxy.ts` (rebota a `/`, nunca llega al
  layout); `/admin/<orgId>/no-es-uuid` sí llega al layout y da 404 limpio vía
  `esUuid()`.
- [x] **Paleta nueva en los tres módulos** — confirmado visualmente en las
  capturas (Inicio de Admin, Accesos, estado de cuenta imprimible), colores y
  contraste legibles.
- [x] **Paleta en tema oscuro, recargando con la preferencia ya guardada** —
  `localStorage["vecitap-tema"]` queda en `"oscuro"` tras recargar y el fondo
  del `<body>` es `rgb(7, 12, 28)` (`#070C1C`, el token nuevo), sin flash del
  tema claro.
- [x] **Estado de cuenta imprimible** — el HTML de la ventana emergente
  contiene `#0A1128` (tinta nueva) y no contiene `#111144` (la vieja).
- [x] **Entrar funciona para los tres roles** y **Entrar sin `volver`** — ver
  el hallazgo y la corrección más abajo.
- [x] **Clave incorrecta**: aviso visible "Correo o contraseña incorrectos."
  (agregado a la validación, no estaba en la lista original).
- [x] **Logos nuevos servidos por Next**: `/logo-claro.png` y
  `/logo-oscuro.png` responden con el mismo hash sha256 que los archivos de la
  raíz del repo (agregado a la validación).

**Hallazgo real (confirmado a mano por Nicolás antes de automatizar, y
reproducido en la corrida): `residente.prueba` entrando sin `volver` caía en
`/admin` en vez de `/mi`.** `/destino` decidía "es administrador" con
`organizaciones.select().limit(1)` — esa tabla es visible por RLS a
**cualquiera con una membresía ahí, sea cual sea el rol** (un residente ve el
nombre/RIF de su propio edificio, lo necesita para su recibo), así que la
consulta nunca distinguía residente de administrador. El mismo problema
existía en `/admin/page.tsx` (AdminHome): listaba como "administrables" las
organizaciones donde el usuario solo es residente, y recién se frenaba al
hacer clic (por `tiene_rol()` en `/admin/[orgId]/layout.tsx`) — no era un
agujero de seguridad, pero sí una lista incorrecta.

**Corrección aplicada:**
- `/destino` ahora usa `administra_algo()` (RPC que sí distingue por rol) en
  vez de la visibilidad de la tabla `organizaciones`.
- `/admin/page.tsx` filtra la lista de organizaciones candidatas con
  `tiene_rol(org.id, ROLES_ADMIN)` — la misma función que ya gatea
  `/admin/[orgId]/*` — así que la lista y el acceso real son siempre la misma
  cosa.
- `ROLES_ADMIN` se unificó en `lib/admin/constantes.ts` (antes duplicado en
  `proxy.ts` y en `[orgId]/layout.tsx`).
- Validado en la corrida automatizada: `residente.prueba` sin `volver` termina
  en `/mi/...`; escribiendo `/admin` a mano ve "Nueva administradora" sola,
  sin ninguna organización real listada ni enlaces a `/admin/<org>`.

### Bloque 1 — Crear organización · cuenta nueva, no Baja

Necesita una cuenta **sin ninguna organización**: crear una a propósito
(p. ej. `alta.prueba@vecitap.com`). No sirven `admin.prueba@` ni
`residente.prueba@`.

- [ ] **Crear la cuenta** desde `/entrar` → "No tengo cuenta todavía".
  **Irreversible desde la app** (no hay borrado de cuentas).
  Según cómo esté "Confirm email" en vecitap-pruebas, o entra derecho o pide
  confirmar el correo — **anotar cuál de las dos pasó**, porque es justo lo que
  hay que decidir para producción (ver checklist de despliegue).
- [ ] Esa cuenta recién creada debe caer en **`/mi` → "Falta un paso"** (la
  pantalla de invitación), no en `/`. Es el destino correcto para el caso que
  importa mañana (residente invitado); para el caso de esta cuenta (viene a
  crear una administradora) verificar el enlace nuevo **"¿Viene a registrar su
  administradora?"** al pie de esa pantalla — debe llevar a `/admin` (caso 20 de
  `casos-de-uso-mejorados.md`).
- [ ] *(Ya no aplica desde el 28-oct: `/admin` no ofrece crear
  administradoras; solo el operador las crea.)* **Crear administradora** desde `/admin`: nombre y RIF. Usar un nombre que
  se reconozca como basura después (p. ej. `ZZZ Prueba Alta 27-sep`).
  **Irreversible desde la app.** Además **aparece en la cartera del operador**
  (ver caso 19 de `casos-de-uso-mejorados.md`) — verificar que aparece ahí, y
  anotarla para limpiarla en Fase 9.
- [ ] Después de crear, debe llevar sola a `/admin/<orgId>` y de ahí a "Registre
  su primer edificio".

### Bloque 2 — Crear edificio

**Primer edificio, en la organización nueva del bloque 1:**

- [ ] **Crear el primer edificio**: nombre, prefijo de recibo, interés de mora,
  tolerancia de alícuotas, RIF, dirección (`PrimerEdificio.tsx`).
  **Irreversible desde la app** (no hay borrado ni desactivación de edificios).
- [ ] Verificar que el prefijo de recibo se guarda en mayúsculas y que dejar la
  tolerancia vacía cae en `0,01`, no en `0`.
- [ ] Debe llevar solo a `/admin/<orgId>/<edificioId>/inicio`.

**Edificio adicional, sobre Baja (que ya tiene dos):** portado hoy
(`NuevoEdificio.tsx`, caso 21 de `casos-de-uso-mejorados.md`) — antes de esta
sesión, una organización con al menos un edificio no tenía ninguna forma de
crear el segundo desde la app nueva.

- [ ] Botón **"+ Otro edificio"** junto al selector de edificio, en cualquier
  sección de Baja. Crear uno de prueba: nombre, prefijo, interés de mora,
  tolerancia. **Irreversible desde la app.**
- [ ] Con nombre o prefijo vacío, debe avisar sin crear nada.
- [ ] Debe llevar a `/admin/<orgId>/<edificioId>/inicio` del edificio nuevo, y
  ese edificio debe aparecer en el selector junto a los otros dos de Baja.
- [ ] Verificar que el botón sigue visible y funciona igual con un solo edificio
  visible (no depende de que el selector de edificios esté mostrando pastillas).

### Bloque 3 — Unidades · sobre Baja / Torre Ida

Torre Ida: `f51676d7-80ff-4812-8830-6307267baecf`. Tiene septiembre 2026 abierto
y agosto 2026 cerrado — **no cerrar ni reabrir períodos en esta tanda**, eso es
otra validación.

- [ ] **Alta de unidad** (Propietarios → "Nueva unidad"): código, alícuota,
  saldos iniciales y propietario. **Irreversible desde la app**: una unidad se
  puede desactivar (Ficha → "Unidad activa"), nunca borrar.
- [ ] **Código repetido**: intentar dar de alta una unidad con un código que ya
  existe en Torre Ida. Debe fallar con un mensaje legible, no romper la pantalla.
- [ ] **Alícuota con 4 decimales**: cargar algo como `1,2345` y verificar que se
  guarda y se muestra con los 4 decimales en Propietarios y en la Ficha (es la
  decisión ya tomada, ver caso 12).
- [ ] **Documento con guion** (`V-12345678`): cargarlo en el propietario y
  verificar que se guarda tal cual. Es uno de los pendientes que llegaban a
  Admin.
- [ ] **Importar unidades** (Propietarios → "Importar unidades") con un CSV de
  3–4 filas, con y sin nombre de propietario. **Irreversible desde la app**:
  inserta unidades, personas y vínculos de una vez y no hay deshacer.
- [ ] En esa importación, revisar la **suma de alícuotas** que muestra la previa
  antes de aplicar, y que las filas inválidas se señalen en vez de colarse.
- [ ] **Importar saldos** (Propietarios → "Cargar saldos") con un CSV.
  **Reversible con trabajo**: pisa `saldo_inicial` unidad por unidad y no guarda
  el valor anterior; se puede corregir a mano en la Ficha de cada unidad, pero no
  hay "deshacer la importación".
  ⚠️ **Solo escribe `saldo_inicial` (condominio), NO `saldo_inicial_hon`
  (honorarios)** — igual que el original. Si el socio espera cargar los dos por
  archivo, no se puede todavía: los honorarios van a mano, unidad por unidad.
- [ ] **Excel**: confirmar que un `.xlsx` muestra el aviso de "todavía no" y no
  falla en silencio (ver caso 14). **Para mañana el socio carga en CSV** —
  decisión explícita de Nicolás (27-sep), no instalar `xlsx` para el piloto.
  Nota para cuando se retome: el paquete `xlsx` de npm es la versión vieja
  (0.18, sin actualizar desde 2022) — SheetJS dejó de publicar ahí y distribuye
  la versión mantenida desde `https://cdn.sheetjs.com/`, no desde el registro de
  npm. Un `npm install xlsx` a ciegas trae la vieja.
- [ ] **Ficha de unidad · cambio de propietario.** ⚠️ Caveat heredado de
  `app.html` (verificado: `main` hace exactamente lo mismo, no es un desvío de la
  migración): editar el nombre del propietario **modifica la misma persona**, no
  la reemplaza. Si una unidad cambia de dueño, escribir encima del nombre le
  cambia la identidad a la persona anterior en todos lados donde aparezca.
  Probar el caso, confirmar que se comporta así, y avisarle al socio antes de que
  cargue datos reales.

### Bloque 4 — Accesos · sobre Baja / Torre Ida

- [ ] **Invitar a un residente**: elegir unidad, correo y relación
  (propietario / inquilino). **Reversible desde la app** (botón "Revocar"
  mientras esté pendiente). Guardar el código: se muestra una sola vez.
- [ ] **"Copiar el mensaje completo"**: verificar que el enlace apunta a
  `…/entrar?volver=/mi` y no a la raíz del sitio (se corrigió hoy; en `main`
  apuntaba a la raíz porque ahí la raíz era el panel del residente).
- [ ] **Correo inválido y unidad sin elegir**: los dos deben dar aviso, no
  generar invitación.
- [ ] **Revocar** una invitación pendiente. **Irreversible desde la app** (no hay
  "des-revocar"; hay que generar otra invitación).
- [ ] **Pestaña Invitaciones**: verificar los estados (pendiente / aceptada /
  vencida) y que el botón Revocar solo salga en las pendientes.
- [ ] **Visibilidad del inquilino** (pestaña "Quién tiene acceso"): cambiar el
  nivel entre "solo el recibo del mes" / "el recibo y el saldo total" / "todo".
  **Reversible desde la app** (se vuelve a cambiar cuando se quiera). Verificar
  del lado del residente que el nivel se respeta de verdad.
- [ ] **Dar de baja** a alguien con acceso. **Irreversible desde la app**: la
  fila desaparece de la lista y no hay botón de reactivar (en `main` tampoco lo
  hay para residentes, solo para vigilantes). Dejarlo para el final del bloque.

### Bloque 5 — Registro y aceptación de invitación

El flujo son dos pantallas, igual que en `main`: primero la cuenta, después el
código. No hay un paso único que haga las dos cosas.

- [ ] **Circuito completo**: invitar a un correo nuevo desde Accesos (Baja /
  Torre Ida, una unidad libre) → crear la cuenta en `/entrar` con **ese mismo
  correo** → caer en `/mi` → "Falta un paso" → pegar el código → "Usar la
  invitación" → debe llevar al recibo de esa unidad.
  **Irreversible desde la app** en los dos tramos: la cuenta no se borra y el
  código se consume de una sola vez.
- [ ] **Código equivocado y código ya usado**: los dos deben dar un error legible
  en pantalla, no una pantalla en blanco.
- [ ] **Invitación a otro correo**: crear la cuenta con un correo **distinto** al
  invitado y pegar el código. La base debe rechazarlo — es la garantía de que la
  invitación está atada al correo, no solo al código.
- [ ] **Dos unidades para la misma persona** — esto prueba la migración
  `20260926120000` de verdad: invitar a `residente.prueba@vecitap.com`, que ya es
  residente de Torre Ida 01A, a **otra** unidad de Baja. Aceptar. Debe quedar con
  **dos** membresías en la misma organización y el selector de unidad debe
  ofrecer las dos. Antes de esa migración, la segunda pisaba la primera.
- [ ] **Junta + residente**: si hay tiempo, el otro caso que la migración
  habilita — la misma persona con dos roles distintos en la misma organización.

### Al terminar

Anotar en Fase 9 (limpieza) todo lo que quede creado: la cuenta nueva del bloque
1, su organización `ZZZ Prueba…`, su edificio, las unidades de prueba de Torre
Ida y las cuentas de residente creadas para el bloque 5.

---

## Notas de proceso

- No avanzar de fase sin aprobación explícita de Nicolás.
- Fases 5 y 9 requieren revisión cruzada obligatoria (con el chat
  estratégico de Claude.ai, no solo Claude Code).
- Al cerrar cada fase: resumen breve antes de avanzar (sin volcar código
  salvo pedido explícito), y este archivo se actualiza antes de pasar a
  la siguiente.
- No contradecir decisiones ya tomadas y documentadas acá en una fase
  posterior — si algo necesita cambiar, señalarlo explícitamente en vez
  de cambiarlo en silencio.

---

## Ruta de la garita (decidida y resuelta el 28-sep)

`garita.html` se porta como módulo nuevo en
**`/garita/[edificioId]/{entrada,adentro,consultar,bitacora}`**, en el grupo
`app/(garita)/`, con gate sobre `edificioId` en `proxy.ts` contra
`edificios_del_vigilante()`, fail-closed (mismo patrón que ya usan `/operador` y
`/admin/[orgId]`).

**Sin `orgId` en la URL.** La forma con `/[orgId]/` que decidió el 28-sep quedó
descartada por la verificación de RLS que ella misma dejaba pendiente — ver
"Verificación de RLS del vigilante" más abajo. El vigilante **no ve la tabla
`edificios`**, así que el `org_id` no se puede resolver desde el cliente y un
segmento de organización en la URL no se podría ni construir ni comprobar.

Dos detalles de los tipos, verificados el 28-sep contra `types/supabase.ts` ya
regenerado (están también en `docs/inventario-main.md`, sección 5):

- **`garita_edificios()` devuelve `{ edificio_id, nombre, org }`, y `org` es el
  NOMBRE de la organización, no su id.** Con la ruta sin `orgId` esto dejó de ser
  un problema y pasó a ser una ventaja: el nombre es justo lo que la garita
  necesita mostrar, y no hay ningún id que resolver. `garita_edificios()` es la
  única fuente de los edificios de la sesión **para pintar**; para **autorizar**
  se usa `edificios_del_vigilante()`.
- **Corregido el 28-sep con el SQL real (esta nota decía lo contrario, sin
  haberlo verificado — no seguirla, queda solo como historial):** a
  `garita_entrada` hay que pasarle **`null` explícito**, no `undefined`, en
  `p_unidad`. La firma real (`pg_get_functiondef`) es
  `garita_entrada(p_edificio uuid, p_unidad uuid, p_nombre text, p_documento
  text DEFAULT NULL, p_placa text DEFAULT NULL, p_invitacion uuid DEFAULT
  NULL, p_nota text DEFAULT NULL)` — **`p_unidad` no tiene `DEFAULT`**, a
  diferencia de los cuatro parámetros de atrás. El tipo generado dice
  `p_unidad: string` sin `| null` no porque el generador "nunca marque
  nullable", sino porque refleja correctamente que el parámetro es
  obligatorio (sin `DEFAULT`, PostgREST no puede omitirlo); lo que el
  generador no expresa es que la función SÍ acepta `NULL` como valor de ese
  parámetro obligatorio (lo comprueba ella misma:
  `if p_unidad is not null and not exists (...)`). Mandar `undefined` (que
  es como este cliente omite una clave) habría roto la llamada — "función no
  encontrada", porque Postgres no tiene con qué completar un parámetro sin
  `DEFAULT`. `garita.html:615/713` ya mandaba `null` explícito en los dos
  casos, nunca omitía la clave — el original tenía razón, esta nota no.
  Detalle completo en "Bloques 11 y 12" más abajo.

### Garita es un módulo propio, como los otros tres

**Decisión de Nicolás (28-sep), no negociable:** Garita se construye igual que
Residente, Operador y Admin — su route group en `app/`, sus componentes en
`components/garita/`, su lógica en `lib/garita/`, React/Next como el resto y los
tokens de `app/globals.css`. Dividido en rutas y componentes. **Nunca un solo
archivo que replique `garita.html`.**

#### Qué significa "no es React" (y qué NO significa)

Es una observación sobre el **archivo original**, no una instrucción para el port.
`garita.html` está escrito en JavaScript pelado con manipulación de DOM, a
propósito: el comentario de cabecera dice que en la tableta barata de una garita,
bajar y compilar React son varios segundos de pantalla en blanco cada vez que la
reinician — y la reinician.

Lo único que hay que hacer con ese dato: **decírselo al socio.** Al portarlo a
Next, la garita deja de arrancar en el primer segundo en un equipo viejo. Es una
consecuencia real de unificar el sistema, y es mejor que la sepa por nosotros y no
porque el vigilante se queje. Si llegara a doler de verdad, se ataca con las
herramientas de Next (esa ruta con poco JavaScript de cliente, Server Components
donde se pueda), no volviendo a un archivo suelto.

#### Tema — REVISADO el 28-sep: la garita usa el tema de toda la app

> La decisión del 28-sep (proveedor y clave propios) **queda sin efecto**.
> Confirmado con Gustavo: lo que la garita necesita es **legibilidad**, y eso son
> los tamaños, no el color.

`garita.html` guarda el tema bajo `vecitap-tema-garita` y arranca en oscuro, y el
28-sep se decidió replicarlo con un proveedor propio acotado al route group más
un script anti-parpadeo consciente de la ruta. Eso se construyó en el bloque 10 y
**se deshizo el 28-sep**.

**Decisión vigente:** la garita usa la clave `vecitap-tema` y el mismo valor por
omisión que el resto. `lib/theme/ThemeProvider.tsx` y `THEME_INIT_SCRIPT`
volvieron exactamente a como estaban antes del bloque 10 — sin `clave`/
`porOmision`, sin mirar `location.pathname`. El grupo `(garita)` no lleva
proveedor: hereda el del layout raíz. Lo propio del módulo son **los tamaños**
(`app/(garita)/garita.css`: base 17 px, campos 56 px, botones 60-64 px) y los
tokens `--veredicto-si`/`--veredicto-no`, que también son legibilidad — el
veredicto es una superficie a pantalla completa con letra blanca encima.

Registrado como desvío aprobado: caso 29 de `docs/casos-de-uso-mejorados.md`.

##### El bug que encontró la prueba, y por qué importa más allá del tema

Nicolás probó el botón "Tema" de la garita: escribía en `vecitap-tema`, y
`vecitap-tema-garita` **nunca se creaba**. La parametrización no funcionaba, y la
causa vale la pena guardarla porque no es obvia y puede repetirse.

`TEMA_GARITA` se exportaba desde `lib/theme/ThemeProvider.tsx`, que es un módulo
`"use client"`. El layout del grupo, que es un **Server Component**, lo importaba
y hacía `clave={TEMA_GARITA.clave}`. Pero en un Server Component, **todo** lo que
se importa de un módulo `"use client"` llega como referencia de cliente, no como
el valor: se comprobó en runtime que del lado del servidor `typeof TEMA_GARITA`
es `"function"` y `TEMA_GARITA.clave` es `undefined`. Así que el layout pasaba
`clave={undefined}` y `porOmision={undefined}`, el componente caía en sus valores
por omisión (`vecitap-tema` / claro) y la garita venía usando el tema de la app
desde el principio, sin que nada fallara ni avisara.

**Regla para no repetirlo: una constante que un Server Component vaya a leer no
puede vivir en un módulo `"use client"`.** Va en un módulo aparte sin la
directiva (como `lib/garita/secciones.ts`), y el módulo de cliente la importa de
ahí. Ni TypeScript ni el lint lo marcan — `.clave` tipa bien y el fallo es
silencioso.

#### La paleta — DECIDIDO: tokens compartidos + dos de superficie

Comparado token por token contra `app/globals.css`: en tema claro la paleta de
`garita.html` **coincide exactamente** (fondo, lienzo, tinta, tinta2, tenue,
linea, lineaFuerte, verde, rojo). En oscuro coincide todo salvo `--verde` y
`--rojo`, y esa diferencia **no es drift**: son otro rol.

- En la app, `--verde`/`--rojo` oscuros (`#00D1B2`, `#F08A78`) son colores de
  **texto** sobre fondo oscuro.
- En la garita (`garita.html:135`) se usan como **fondo a pantalla completa** del
  veredicto, con letra blanca encima (`#0E9C86`, `#B03A2A`). El `#00D1B2` de la
  app detrás de texto blanco sería ilegible.

**Decidido (28-sep, aprobado por Nicolás):** se usan los tokens de
`app/globals.css` para todo, y el veredicto lleva **tokens de superficie nuevos**,
`--veredicto-si` / `--veredicto-no`, definidos en los dos temas. **No se pisan
`--verde`/`--rojo`**, que siguen siendo colores de texto para toda la app.

Valores, tomados de `garita.html:35-49`:

| Token | Claro | Oscuro |
|---|---|---|
| `--veredicto-si` | `#0E7C6B` | `#0E9C86` |
| `--veredicto-no` | `#9B2C1F` | `#B03A2A` |

Los dos llevan texto blanco encima (`#veredicto{ color:#fff }`), a pantalla
completa. Van en `app/globals.css` junto al resto de los tokens, que es la única
fuente de verdad de la paleta.

Lo otro que sí es propio de la garita es el **tamaño**: base de 17 px, campos y
botones de nav de 56 px de alto, botones de acción de 60 px, botones del veredicto
de 64 px. Eso es para tocar de pie, con guantes o con lluvia — va como clases
propias del módulo, no tocando los componentes de `components/ui/`.

#### Verificación de RLS del vigilante — hecha el 28-sep, con evidencia

La decisión del 28-sep dejaba abierta una pregunta: **¿un vigilante ve la tabla
`edificios` por RLS?** De ella dependía si el `orgId` se podía resolver desde el
cliente. Se verificó con una sesión de vigilante real
(`vigilante.prueba@vecitap.com`, membresía `rol = 'vigilante'` sobre Torre Ida en
Administradora Baja), impersonando en el SQL Editor:

```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<usuario_id>","role":"authenticated"}';

select
  (select count(*)            from public.edificios)      as edificios_que_ve,
  (select array_agg(e.id)     from public.edificios e)    as ids_edificios,
  (select array_agg(e.org_id) from public.edificios e)    as org_ids,
  (select count(*)            from public.organizaciones) as orgs_que_ve,
  public.edificios_del_vigilante()                        as del_vigilante,
  (select count(*) from public.garita_edificios())        as garitas_asignadas;

rollback;
```

Resultado:

| campo | valor |
|---|---|
| `edificios_que_ve` | **0** |
| `ids_edificios` | `null` |
| `org_ids` | `null` |
| `orgs_que_ve` | 1 |
| `del_vigilante` | `f51676d7-80ff-4812-8830-6307267baecf` (Torre Ida) |
| `garitas_asignadas` | 1 |

**Conclusión: el vigilante no ve `edificios`.** Los dos caminos que el 28-sep
proponía para resolver el `org_id` desde el cliente dependían de esa tabla, así
que los dos quedan descartados. La ruta pasa a **`/garita/[edificioId]`**,
gateada con `edificios_del_vigilante()`, que es además más simple.

Tres cosas que conviene no perder de este resultado:

- **`orgs_que_ve = 1` no rescata la forma con `orgId`.** El vigilante sí ve una
  fila de `organizaciones`, pero sin `edificios` no hay forma de saber que *esa*
  organización es la de *ese* edificio. Una sola fila hoy es una coincidencia de
  la base de prueba, no una garantía: un vigilante con garitas en dos
  administradoras vería dos filas y ninguna manera de aparearlas.
- **`edificios_del_vigilante()` devolvió un uuid pelado, no un objeto.** Es la
  primera confirmación en runtime de la forma de uno de los cuatro RPC
  `string[]` que arrastraban la duda del bug de `edificios_visibles()` del
  27-sep (ver más arriba en este documento). Acá el valor llegó sin llaves ni
  paréntesis, consistente con `SETOF uuid` / `uuid[]`, que es lo que declara
  `types/supabase.ts`. Por eso el gate usa `.includes()` directo, sin capa de
  tolerancia — misma decisión que tomó Nicolás el 27-sep al eliminar
  `idsDeEdificiosVisibles()`. Sigue siendo fail-closed: si la forma no fuera esa,
  `.includes()` no matchea y el gate niega, nunca deja pasar de más.
- **El módulo `garita` tiene que estar activo en el edificio.** En la primera
  corrida `modulo_activo(Baja, 'garita', Torre Ida)` dio `false` y se prendió
  desde `/operador` con `PanelModulos`. Sin eso no solo falla la garita: la
  pestaña "Mis visitas" de Residente tampoco aparece, así que no habría QR que
  leer. **De paso quedó probado en escritura el `PanelModulos` del bloque 9.**

#### Cómo gatea `proxy.ts`

`proxy.ts` toma el `edificioId` **del segmento de la URL**, lo valida con
`esUuid()` y llama `edificios_del_vigilante()`, comprobando que el id esté en la
lista. Fail-closed: cualquier error, o un id que no esté, redirige a `/`.
`garita_edificios()` se usa **dentro de la página**, para el nombre del edificio y
el selector — nunca para autorizar.

`/garita` a secas no lleva gate de edificio (todavía no hay uno): solo pide
sesión, y la página resuelve a dónde va según cuántas garitas tenga asignadas —
ninguna → "Falta un paso"; una o más → entra a la primera, igual que
`garita.html:973`. Con dos o más aparece además el `<select>` del encabezado,
que cambia de garita **quedándose en la misma vista**.

### Entorno de pruebas (Garita)

- Cuenta **`vigilante.prueba@vecitap.com`** (Auth, confirmada), creada el 28-sep.
  Una sola membresía: `rol = 'vigilante'`, `activo = true`, edificio Torre Ida
  (`f51676d7-80ff-4812-8830-6307267baecf`) en Administradora Baja,
  `unidad_id`/`relacion` en `NULL`. Se insertó directo en `membresias`
  reproduciendo la fila que deja `aceptar_invitacion`, porque en el SQL Editor
  `auth.uid()` es `NULL` y ni `crear_invitacion` ni `aceptar_invitacion`
  funcionan desde ahí.
- **El módulo `garita` quedó activo en Torre Ida** (estaba apagado; se prendió
  desde `/operador` con `PanelModulos`). Hace falta para las dos puntas: sin él
  las funciones `garita_*` niegan y la pestaña "Mis visitas" de Residente no
  aparece, así que no habría QR que leer.
- **Pendiente de Fase 9:** eliminar o desactivar `vigilante.prueba@vecitap.com` y
  su membresía, junto con las otras tres cuentas de prueba.

#### Bloque 10 — VALIDADO EN LECTURA Y NAVEGACIÓN (28-sep)

Nicolás lo probó en el navegador el 28-sep y **pasó todo**. El alcance de esa
validación es exactamente lo que el bloque construye: control de acceso, ruteo,
armazón y tema. **No** cubre escritura contra la base — la única del bloque
("Falta un paso") queda pendiente, ver el final de esta sección.

Probado a mano en el navegador, todo OK:

- **Control de acceso**, con cuatro situaciones distintas: sin sesión; con una
  cuenta de residente contra `/garita` y contra `/garita/<Torre Ida>`; con la
  cuenta de vigilante; y con un edificio ajeno y un id malformado.
- **Tema:** arranque limpio en claro; los tamaños de la garita se ven más
  grandes que los de `/mi`; el botón "Tema" escribe solo en `vecitap-tema`;
  recarga en oscuro **sin parpadeo y sin avisos de hidratación** (la prueba de la
  Fase 2, sobre una ruta nueva); y la preferencia cruza entre `/mi` y `/garita`
  en los dos sentidos, que es el comportamiento nuevo del caso 29.

Verificado antes, en la sesión de construcción (`npm run build`, `npm run lint` y
`npx tsc --noEmit` limpios, más pruebas contra el servidor de desarrollo con la
sesión real de `vigilante.prueba@vecitap.com`):

- Sin sesión, las cuatro rutas de garita redirigen a `/entrar?volver=…`.
- Con sesión de vigilante: `/destino` → `/garita` → `/garita/<Torre Ida>/entrada`;
  las cuatro vistas dan 200; el encabezado muestra "Torre Ida" y el correo; el
  `<nav>` marca `aria-current="page"` en la vista abierta; el selector **no**
  aparece (una sola garita), como corresponde.
- Fail-closed confirmado: un uuid de edificio ajeno y un id malformado redirigen
  los dos a `/`. `/operador` con esta cuenta también rebota a `/`.
- El layout del grupo `(garita)` se aplica de verdad: el HTML servido trae
  `class="garita"` y el chunk de `garita.css`. De eso dependen los tamaños.
- Tras la revisión del tema (28-sep): en el código de la app la única clave de
  `localStorage` de tema vuelve a ser `vecitap-tema`. `vecitap-tema-garita` solo
  aparece en `garita.html`, que es la referencia original y no se toca.

**Único pendiente del bloque 10: "Falta un paso" con un código de invitación
real.** Es la única escritura que hace el bloque (`aceptar_invitacion`) y la
única pieza que nadie ejerció todavía. Para probarla hace falta una **segunda
cuenta de vigilante sin garita asignada** —`vigilante.prueba@vecitap.com` ya
tiene la suya, así que esa pantalla no le aparece más— y una invitación emitida
desde Admin → Accesos → Vigilantes sobre Torre Ida. Conviene hacerlo junto con la
validación de Accesos, que es de donde sale el código, y sumar esa segunda cuenta
a la limpieza de Fase 9.

---

## Salida a producción — 29-sep (vecitap.com)

Objetivo: dejar la app lista para producción el **miércoles 30-sep** en
**vecitap.com** (raíz, con `/mi`, `/admin`, `/operador` y `/garita`), contra la
base **vecitap-produccion**, con los planes Free de Vercel y Supabase.

**Decisiones tomadas (no se reabren):**

- Dominio: `vecitap.com`. `www.vecitap.com` redirige a la raíz.
- `mi.vecitap.com` (GitHub Pages desde `main`, contra **vecitap-pruebas**) queda
  como **respaldo**. No se toca. `main` queda **congelada**.
- `integration` sigue siendo la rama de trabajo durante el piloto **y publica
  producción**. Gustavo trabaja con su propio Claude sobre esta misma rama.
- Repo **público**.
- Refs de Supabase: **vecitap-produccion `sudghmerriewjmmnlcrf`**,
  **vecitap-pruebas `hdivffuorclzulijkyry`**.
- Correo: **Resend**, dominio verificado `envios.vecitap.com`, remitente
  `no-reply@envios.vecitap.com` con nombre visible "Vecitap". **Confirm email
  activado** en producción.
  - **Nota del 02-nov (confirmado):** `no-reply@envios.vecitap.com` es el
    remitente del **SMTP de Supabase Auth**: de ahí salen los correos de
    confirmación de cuenta y de «Olvidé mi contraseña». Lo confirmó Nicolás
    en la revisión de cierre. Los recibos y los mensajes de la cola salen de
    otro remitente, `avisos@envios.vecitap.com` (`secretos.correo_remitente`,
    leído en producción el 02-nov; también figura en AGENTS.md). Son dos
    remitentes distintos a propósito, y ninguno de los dos está mal.
- En producción se aplican todas las migraciones del repo que falten. Las corre
  Nicolás en el SQL Editor.

Estado de los 5 puntos de esa sesión:

| # | Punto | Estado |
|---|---|---|
| 1 | Código (URLs por entorno, redirects de correo, `/design-system`, `.env.example`) | ✅ Hecho |
| 2 | Sección "Producción" en `AGENTS.md` | ✅ Hecho |
| 3 | Migración: segunda ronda de fechas | ✅ Hecho (escrita, sin aplicar) |
| 4 | `docs/consultas-produccion.sql` | ✅ Hecho (las corre Nicolás) |
| 5 | `docs/respaldo.md` | ✅ Hecho |

**Los 5 puntos cerrados.** Lo que queda en manos de Nicolás, en orden:
correr `docs/consultas-produccion.sql` en las dos bases (bloque h primero);
cargar las variables de Vercel (`.env.example` dice cuál va en qué entorno);
cargar la lista blanca de Authentication en vecitap-produccion; respaldar;
aplicar las migraciones pendientes en el orden del bloque (z); y revisar que
`secretos.correo_enlace` y los `ajustes_correo.enlace_base` apunten a
`https://vecitap.com` (bloque g.2) **antes de que salga el primer recibo**.

### Punto 1 — Código ✅ (29-sep)

**a) Ninguna URL ni ref escrita a mano en el código de la app.** La auditoría
(grep de `vercel.app`, `mi.vecitap.com`, `github.io` y los dos refs sobre todo
el repo, excluyendo `node_modules/` y `.next/`) encontró que **el proyecto Next
ya estaba limpio**: las dos variables de Supabase salen de `process.env` desde
la Fase 1 y no había ningún dominio escrito. Los únicos aciertos quedan a
propósito, y conviene que esté dicho para que nadie los "arregle" después:

- `admin.html`, `index.html`, `operador.html`, `garita.html` y `CNAME` traen el
  ref de **vecitap-pruebas** y `mi.vecitap.com` escritos a mano. **Son el
  respaldo de `main`**, que apunta a pruebas a propósito y está congelado; y
  además no tienen build step, así que no pueden leer variables de entorno.
  Vercel no los sirve (no están en `public/`), así que en producción son
  inertes. **No se tocaron.**
  > **Superado el 29-sep:** se borraron de `integration` en la limpieza (ver
  > la última sección). Siguen intactos en `main`, que es donde importan.
- `scripts/validacion-bloque0.mjs` tenía **las claves de las tres cuentas de
  prueba escritas en el archivo**. Con el repo público eso es una clave en el
  repo: pasaron a `VALIDACION_{ADMIN,RESIDENTE,OPERADOR}_CLAVE` por entorno, y
  el script aborta con un mensaje claro si falta alguna. La URL base también
  quedó parametrizable (`VALIDACION_BASE_URL`).

Lo que sí se agregó es **`lib/url-sitio.ts`**, el único lugar donde se decide
cuál es la URL pública del sitio:

1. `NEXT_PUBLIC_SITE_URL` si está definida — **en Vercel solo en Production**,
   con `https://vecitap.com`.
2. Si no, el origen real del navegador. Es lo único que acierta en local y en un
   Preview, porque la URL de un Preview cambia en cada deploy.
3. Si no hay `window` (servidor), `VERCEL_URL` / `NEXT_PUBLIC_VERCEL_URL`.
4. Último recurso, `http://localhost:3000`.

**Por eso `NEXT_PUBLIC_SITE_URL` NO se define en Preview ni en `.env.local`:**
definirla ahí mandaría los correos de un Preview al dominio de producción.

`components/admin/Accesos.tsx` pasó de `location.origin` a `urlDelSitio()` en
los dos mensajes que se copian al portapapeles (invitar residente, invitar
vigilante): son textos que se le mandan a una persona real, así que tienen que
llevar el dominio público aunque quien los copie esté mirando un Preview.

**b) `emailRedirectTo` y `redirectTo`, con una ruta de aterrizaje propia.**

Al revisarlo apareció algo que no estaba anotado y que importa: **`@supabase/ssr`
fija el flujo PKCE** (`createBrowserClient.js:44`, no es configurable), así que
el enlace del correo **no** vuelve con `#access_token=…&type=recovery` sino con
`?code=…`, que hay que canjear. El código viejo solo miraba
`window.location.hash`, y el canje quedaba en manos de `detectSessionInUrl` del
cliente del navegador — que avisa por el evento `PASSWORD_RECOVERY`, y ese
evento puede dispararse **antes** de que el componente alcance a suscribirse
(el cliente del navegador es un singleton que ya puede estar creado por otra
parte de la página). Carrera real, invisible en la prueba feliz.

Se resolvió con **`app/auth/confirmar/route.ts`**, que canjea del lado del
servidor y recién entonces redirige. Cuando la pantalla aparece, la sesión ya
está en las cookies y la URL dice sin ambigüedad en qué modo abrir el
formulario. Detalles que valen:

- Acepta **los dos formatos**: `?code=…` (plantillas por defecto,
  `{{ .ConfirmationURL }}`, exige el mismo navegador porque el verificador PKCE
  vive en una cookie) y `?token_hash=…&type=…` (`{{ .TokenHash }}`, que **no**
  depende de esa cookie y por eso funciona si alguien pide el enlace en la
  computadora y abre el correo en el teléfono). El segundo queda soportado de
  antemano para poder cambiar las plantillas de Supabase sin tocar código.
- La respuesta de redirección se **arma antes** del canje, para que las cookies
  de la sesión nueva se escriban sobre ella — mismo motivo por el que `proxy.ts`
  redirige siempre con `redirigirConCookies()`.
- `siguiente` viaja dentro del enlace del correo y vuelve por la URL, así que se
  trata como entrada ajena: `rutaInterna()` (en `lib/url-sitio.ts`) solo acepta
  rutas internas. Sin eso, el enlace de confirmación de Vecitap sería un
  redirector abierto a cualquier dominio.
- Falla cerrado: enlace vencido, ya usado o abierto en otro navegador →
  `/entrar?error=enlace`, con un mensaje en castellano y sin detalle técnico.

En `FormularioEntrar.tsx`: `signUp` lleva
`emailRedirectTo: urlDelSitio("/auth/confirmar?siguiente=<volver>")` y
`resetPasswordForEmail` lleva
`redirectTo: urlDelSitio("/auth/confirmar?siguiente=/entrar?clave=nueva")`. La
detección por `#type=recovery` y el evento `PASSWORD_RECOVERY` **se
conservaron** como red de seguridad para enlaces del flujo viejo que sigan
vivos en la bandeja de alguien.

**Para que esto funcione hay que cargar la lista blanca de Supabase**
(Authentication → URL Configuration), en **vecitap-produccion**:

- Site URL: `https://vecitap.com`
- Redirect URLs: `https://vecitap.com/**`, `http://localhost:3000/**`,
  `https://*.vercel.app/**`

**c) `/design-system` cerrado en producción.** `app/(marketing)/design-system/layout.tsx`
llama a `notFound()` salvo que el build no sea de producción (`npm run dev`) o
que Vercel diga que el deploy es un **Preview** (`VERCEL_ENV === "preview"`).
Falla cerrado: `next start` local, producción de Vercel y cualquier otro
hosting dan **404 de verdad**, no un redirect ni un "no autorizado" — desde
afuera la ruta no existe. Va en el layout y no en la página para que cubra
cualquier subruta futura. **Verificado sobre el build**: el prerender
`.next/server/app/design-system.html` es la página de 404.

**d) `.env.example` reescrito**, con todas las variables y en qué entorno de
Vercel va cada una (Production / Preview / ninguna), incluidas las que inyecta
Vercel sola y, sobre todo, una sección **"Nunca acá"** con el porqué:
`SUPABASE_SERVICE_ROLE_KEY` (saltea RLS; hoy la app no la usa),
`RESEND_API_KEY` (el correo lo despacha la base, no esta app) y la contraseña
de la base (solo para respaldos, se pide en el momento).

**Verificado:** `npm run lint`, `npx tsc --noEmit` y `npm run build`, los tres
en verde.

**Archivos del punto 1** — nuevos: `lib/url-sitio.ts`,
`app/auth/confirmar/route.ts`, `app/(marketing)/design-system/layout.tsx`.
Modificados: `.env.example`, `app/(marketing)/entrar/FormularioEntrar.tsx`,
`components/admin/Accesos.tsx`, `scripts/validacion-bloque0.mjs`.

### Punto 2 — Sección "Producción" en `AGENTS.md` ✅ (29-sep)

Va **antes de "Stack"**, que es lo primero que lee cualquier asistente que abre
el repo: la regla más peligrosa de todas es que `integration` está en vivo, y
esa no puede estar en la mitad del documento. Cuatro bloques, escritos para que
los siga cualquier asistente sin contexto previo:

1. **`integration` publica vecitap.com. Cada push llega a usuarios reales.** No
   hay staging entre medio. De ahí las tres reglas: los **tres** comandos en
   verde antes de cada push (`build`, `lint`, `tsc --noEmit` — un error de tipos
   no rompe `npm run dev` pero sí el build de Vercel, y un build roto deja el
   sitio en la versión anterior sin avisar); todo lo que dependa del **método
   HTTP o del status** se prueba contra `next start` o un Preview, nunca solo
   contra `npm run dev` (la lección del 405 de "Salir"); y ante la duda, un
   Preview, que es gratis y no toca a nadie.
2. **Los cambios de base van como archivo**: migración en
   `supabase/migrations/`, reverso en `supabase/rollbacks/` (**sin rollback la
   migración no está terminada**), verificación dentro del propio archivo. Y en
   este orden: primero **vecitap-pruebas**, después **producción**. **Nunca
   directo en el dashboard de producción** — con el porqué dicho, que es lo que
   hace que la regla se respete: un cambio hecho ahí no queda en el repo, no
   tiene rollback, no pasó por pruebas, y la próxima migración que asuma el
   estado anterior se rompe o pisa el cambio en silencio.
3. **Respaldo antes de cualquier migración en producción**, sin excepción por
   "es un cambio chiquito" — que son justamente los que se aplican sin
   pensarlos. Remite a `docs/respaldo.md`.
4. **Ninguna clave en el repo: es público.** Con la consecuencia dicha (una
   clave commiteada está comprometida desde el push; borrarla después no la
   saca del historial, hay que rotarla), la lista de las cuatro que nunca van
   (Resend, service_role, contraseña de la base, claves de las cuentas de
   prueba), y la única excepción explicada: la anon/publishable es pública por
   diseño, y aun así vive en variables de entorno.

De paso se corrigieron en **"Stack"** cuatro cosas que habían quedado
desactualizadas y que un asistente nuevo leería como verdad:

- El repo dice ahora que es **público**, y que `integration` **publica
  producción** (antes solo decía que era la rama de trabajo).
- `main` figura como **congelada**.
- Se agregaron los dos **refs de Supabase**, el dominio y la forma del
  despliegue (la raíz sirve los cuatro módulos, `www` redirige), y Resend con
  la aclaración de que el correo lo despacha **la base**, no la app Next.
- Se dejó anotada la **tensión real** entre las dos viñetas de planes y el
  piloto: Vercel Hobby prohíbe uso comercial y Supabase Free pausa el proyecto
  tras una semana sin actividad, pero el 30-sep se sale con los dos planes
  Free. Es **decisión tomada de Nicolás**, así que queda marcada como tal —
  "no volver a proponerlo como pregunta, sí tenerlo presente" — en vez de
  borrar las viñetas (que haría perder el pendiente) o dejar el archivo
  contradiciéndose solo.

**Archivos del punto 2** — modificados: `AGENTS.md`.

### Punto 3 — Migración: segunda ronda de fechas ✅ (29-sep, sin aplicar)

`supabase/migrations/20260929120000_segunda_ronda_dia_local.sql` +
`supabase/rollbacks/20260929120000_segunda_ronda_dia_local_rollback.sql`.
**Escrita, no aplicada** — la corre Nicolás, primero en vecitap-pruebas y
después en producción, con respaldo previo.

Cierra el pendiente "Segunda ronda de zona horaria" que estaba en
"Decisiones abiertas". Las cinco funciones, en orden de consecuencia:

| Función | Qué tenía | Qué quedó |
|---|---|---|
| `libro_edificio` | `p.cerrado_en::date between p_desde and p_hasta` | ventana `>= inicio_dia_local(p_desde)` / `< inicio_dia_local(p_hasta + 1)`, y `dia_local(p.cerrado_en)` en la columna que se muestra |
| `historial_unidad` | `p.cerrado_en::date` ×4 | `dia_local(p.cerrado_en)` ×4 |
| `cerrar_periodo` | `current_date` ×2 (ajustes de redondeo) | `hoy_local()` ×2 |
| `generar_cobros_vencidos` | `current_date` ×2 | `hoy_local()` ×2 |
| `generar_cobro_interno` | `coalesce(p_desde, …, current_date)` | `coalesce(p_desde, …, hoy_local())` |

**Cómo se escribió, que es lo que da la garantía:** los cuerpos **no se
transcribieron a mano**. Un script extrajo los cinco `prosrc` de
`esquema_inicial.sql`, aplicó cada reemplazo exigiendo el número exacto de
ocurrencias (1, 1, 2, 2, 4 — aborta si no coincide), verificó que no quedara
ningún `current_date` ni ningún `cerrado_en::date` en líneas de código, y
emitió los dos archivos. Después se comprobó el **viaje de ida y vuelta**:
los cinco cuerpos del rollback tienen exactamente los md5 del volcado, o sea
que revertir deja la base byte a byte como estaba.

#### Las dos guardas

1. **Dependencia de 20260928140000.** Si `hoy_local()` o
   `inicio_dia_local(date)` no existen, aborta con el nombre del archivo que
   hay que aplicar primero.
2. **La base tiene que ser la del volcado.** Compara el cuerpo actual de las
   cinco contra el del 27-sep y aborta la transacción entera si alguno
   cambió, diciendo cuál y los dos hashes. También compara lenguaje,
   volatilidad y `SECURITY DEFINER`. Hace falta porque la migración
   **reescribe cada función entera**: sin la guarda, un cambio que alguien
   hubiera hecho después del volcado se borraría en silencio.

**Se usa `md5(prosrc)`, no `md5(pg_get_functiondef(oid))`, y no es un
atajo.** `pg_get_functiondef` no devuelve el texto del dump: lo **reimprime**
—escribe `CREATE OR REPLACE`, resangra la cabecera, cambia el delimitador a
`$function$` y agrega un salto final—, así que un valor precalculado desde
`esquema_inicial.sql` **nunca** coincidiría con el de la base, ni con la
función intacta: la guarda abortaría siempre. `prosrc` sí se puede
precalcular: `pg_dump` lo escribe **verbatim** entre los delimitadores de
dollar-quoting, byte a byte igual a lo que guarda `pg_proc`. Lo que `prosrc`
no cubre (lenguaje, volatilidad, SECURITY DEFINER) se comprueba aparte en el
mismo bucle, así que entre las dos cosas queda cubierto todo lo que
verificaría comparar el `pg_get_functiondef` completo, sin la fragilidad del
formato. De todos modos la guarda **imprime** el `md5(pg_get_functiondef)` de
cada función con un `raise notice`, para dejarlo registrado; la comparación
entre las dos bases va por el bloque (a) de `docs/consultas-produccion.sql`.

Los md5 del volcado, por si hay que rehacer el cálculo:

```
cerrar_periodo           374ad9f13bbb10b2c75b471837514bfc
generar_cobro_interno    0357eccd663e3de660c46c79f94d0900
generar_cobros_vencidos  a62a6621783b77e25971b493738399a6
historial_unidad         b0243caf2ccb0efc4409b75c33cbe8bd
libro_edificio           21ba3a6d8b9b2e877b329c5a0a270be2
```

#### `dia_local(timestamptz)`: hizo falta una tercera auxiliar

`hoy_local()` e `inicio_dia_local(date)` no alcanzaban. `libro_edificio` e
`historial_unidad` no preguntan "qué día es hoy" sino "de qué día local es
este instante guardado", que es la conversión **inversa**. Las opciones eran
escribir `(x at time zone 'America/Caracas')::date` inline en cinco lugares
o agregar la auxiliar. Se agregó, por el mismo motivo por el que existen las
otras dos: que la zona viva en un solo lugar. Mismos atributos que sus
hermanas — **no** `SECURITY DEFINER`, `STABLE`, `SET search_path = ''`.

`STABLE` y no `IMMUTABLE` aunque no dependa de `now()`: las reglas de zona
salen de `pg_timezone_names` y cambian con una actualización de tzdata;
marcarla inmutable permitiría indexarla y congelaría un resultado que puede
dejar de ser cierto.

#### `vinculos.desde`: se cambia el DEFAULT — decisión revertida, con motivo

El 28-sep se decidió **no** tocarlo ("DDL de tabla sobre la base compartida
por un beneficio cosmético"). **Acá se revierte**, y queda
`default hoy_local()`. Los tres motivos:

- `hoy_local()` va a existir en producción igual, por esta misma migración.
  El costo marginal es una línea, más una en el rollback.
- La alternativa (mandar `desde: hoyLocalISO()` desde el cliente) toca tres
  componentes —`AltaUnidad.tsx:79`, `DatosUnidad.tsx:81`,
  `ImportarUnidades.tsx:97`— y deja el agujero abierto para el próximo
  `insert` que se olvide de la columna. El default lo cierra de una vez.
- La objeción original era el riesgo de DDL sobre la base compartida con
  Gustavo trabajando en vivo. **Cambiar un DEFAULT no reescribe la tabla ni
  toca una sola fila**: es una actualización de catálogo, instantánea. No es
  el tipo de DDL que motivaba la cautela.

La severidad del bug sigue siendo baja y conviene no inflarla: nada en la app
filtra por `desde` (`vigente()` mira solo `!v.hasta`), el único uso es un
`order by v.desde desc` dentro de `destinatarios_de`. Las filas ya guardadas
**no se migran**.

**Consecuencia de orden que hay que recordar:** a partir de acá la tabla
`vinculos` depende de `hoy_local()`, así que Postgres no deja borrar esa
función sin quitar antes el default. **El rollback de esta migración tiene
que correr antes que el de 20260928140000.** Está escrito en los dos
archivos.

#### Verificación

Ocho pasos al final del archivo de migración, todos de solo lectura salvo uno
envuelto en `begin`/`rollback`: que las tres auxiliares existan con los
atributos correctos; que sean consistentes entre sí (`dia_local(inicio_dia_local(d)) = d`
a cualquier hora); que no quede ningún `current_date` ni `cerrado_en::date`;
el default de `vinculos.desde`; **qué cierres históricos cambian de fecha en
el libro** (la consulta que muestra a la vez que no rompió nada y que arregló
algo); las cuatro funciones corriendo; los ajustes de redondeo del primer
cierre real; y los md5 nuevos para comparar las dos bases. El rollback tiene
sus propios tres pasos, incluidos los md5 esperados para confirmar que la
reversión fue exacta.

**Archivos del punto 3** — nuevos:
`supabase/migrations/20260929120000_segunda_ronda_dia_local.sql`,
`supabase/rollbacks/20260929120000_segunda_ronda_dia_local_rollback.sql`.

### Punto 4 — `docs/consultas-produccion.sql` ✅ (29-sep)

Ocho bloques (a–h) más el orden de aplicación (z). **Todas de solo lectura**:
ni un `insert`, `update`, `delete`, `create` ni `alter` en todo el archivo. Se
pueden correr con la base en uso y sin respaldo. Cada bloque dice en qué base
se corre y qué resultado se espera; los `order by` son fijos para que el diff
entre los dos CSV salga limpio.

**Ninguna consulta devuelve el valor de un secreto.** El bloque (f) trae
nombre, fecha y longitud —la misma información que ya expone `hay_secreto()`—
y el de vault pide columnas explícitas a propósito, porque un `select *`
sobre las vistas de vault puede traer el secreto descifrado. Está dicho en el
archivo para que nadie lo "simplifique".

| Bloque | Qué trae | Lo que más importa mirar |
|---|---|---|
| a | Funciones de public: md5 de la definición y del cuerpo, SECURITY DEFINER, search_path, lenguaje, volatilidad | **(a.3)**: SECURITY DEFINER **sin** search_path fijo. Esperado cero filas; cualquier fila es bloqueante. **(a.2)**: una huella de una sola fila para comparar las dos bases de un vistazo |
| b | Tablas con RLS y todas las políticas | `rls_activo` en todas; `politicas = 0` **solo** en `operadores`, `secretos` y `tasa_pendiente` |
| c | Triggers y extensiones | **pg_net** (sin ella no sale un correo ni se actualiza la tasa), **pg_cron**, **pgcrypto** |
| d | `cron.job`, las últimas corridas y `cron.timezone` | Si producción se armó desde un volcado, lo más probable es que **no tenga ninguna tarea**: `pg_dump` no exporta `cron.job`, y no falla nada — simplemente no pasa nada nunca |
| e | `storage.buckets` y políticas de `storage.objects` | `comprobantes` tiene que existir y estar con `public = false` |
| f | La cadena de despacho del correo y dónde vive la clave | Ver abajo |
| g | URLs dentro de la base | **El bloque crítico del cambio de dominio.** Ver abajo |
| h | Qué migraciones ya están aplicadas | Comprueba la existencia del objeto que crea cada una |

#### Lo que se confirmó sobre el correo, leyendo el volcado

El bloque (f) quedó escrito para **confirmar** esto, no para descubrirlo:

- **No hay Edge Function.** El repo no tiene `supabase/functions/` y el envío
  ocurre entero dentro de la base.
- La cadena es `despachar_ahora()` → `despachar_correos(20)`, y esa última
  llama **directo** a `net.http_post` (pg_net) contra
  `https://api.resend.com/emails`. Sin intermediario.
- Es **asíncrona en dos pasos**: una corrida manda la tanda y guarda el
  `request_id`; la **siguiente** recoge la respuesta de `net._http_response`.
  O sea que hace falta que el cron corra periódicamente — con una corrida
  suelta los correos salen pero la cola nunca pasa a `enviado`.
- La clave **no está en vault**: sale de `public.secretos` con
  `nombre = 'resend_api_key'`. El remitente, de `secretos.correo_remitente`.
  El nombre visible por organización, de `ajustes_correo.remitente`, con el
  nombre de la organización como respaldo.
- `secretos` tiene RLS activo y **cero políticas**, así que no se lee desde
  el cliente; solo la alcanza `despachar_correos`, que es SECURITY DEFINER.
- **Si falta `resend_api_key`, no falla nada visible:** `despachar_correos`
  escribe `{"error":"falta la clave de Resend"}` en `tareas_log` y se va en
  silencio. Por eso (f.6) mira `tareas_log`.

#### El hallazgo del bloque (g): el enlace de los correos

`correo_recibo` arma el enlace del recibo así (volcado, líneas 776-777):

```
v_enlace := coalesce(ajustes_correo.enlace_base,
                     (select valor from secretos where nombre = 'correo_enlace'))
```

O sea que **el dominio que le llega al residente en el correo no sale del
código de la app: sale de la base**, y puede ser distinto por organización.
El punto 1 dejó el código sin ninguna URL escrita a mano, pero eso no toca
esto. Si `secretos.correo_enlace` o cualquier `ajustes_correo.enlace_base`
quedó apuntando a `mi.vecitap.com`, los recibos que salgan de producción van
a mandar a la gente **al sitio de respaldo**, y el correo va a salir bien: no
hay error que lo delate.

La consulta (g.2) lista los dos orígenes con una columna
`apunta_al_respaldo`. Toda fila en `true` hay que corregirla **antes de
mandar el primer recibo**. La corrección es un `UPDATE`, así que no está en
este archivo (es de solo lectura): la hace Nicolás o va como migración.

#### El bloque (z): qué aplicar y en qué orden

Solo lo que (h) devuelva en `false`, y en este orden:

1. `20260926120000_membresias_multiples_por_organizacion` — primera porque es
   la única que **toca datos existentes**; si algo va a fallar por el estado
   de los datos, que falle con la base recién respaldada. Probablemente ya
   salga aplicada si producción viene del volcado del 27-sep.
2. `20260928130000_correos_malos_ver_solo_operador` — independiente y chica.
3. `20260928140000_garita_bitacora_dia_local` — crea las auxiliares. **La 4
   depende de esta.** Avisarle a Gustavo.
4. `20260929120000_segunda_ronda_dia_local` — trae sus dos guardas, así que
   es seguro intentarla.
5. `20260928120000_puede_ver_garita` — **NO aplicar todavía**: es del bloque
   13, que no arrancó.

Y una lista aparte, igual de importante, de **lo que no es una migración y
tampoco viaja en un `pg_dump`**, con el bloque que lo detecta al lado: las
tareas de `cron.job`, el bucket `comprobantes` y sus políticas, los tres
secretos, los `enlace_base` apuntando a vecitap.com, y la lista blanca de
Authentication → URL Configuration.

**Archivos del punto 4** — nuevos: `docs/consultas-produccion.sql`.

### Punto 5 — `docs/respaldo.md` ✅ (29-sep)

Runbook de respaldo diario para Windows + PowerShell, un comando por línea.
Ocho secciones: instalar, la cadena de conexión, la contraseña, dónde se
guardan, el respaldo, **qué no cubre**, cómo restaurar, la comprobación de que
no se coló nada en el repo, y el guion completo.

**El dato que cambia la urgencia de todo:** en el plan **Free de Supabase no
hay respaldos automáticos** — ni diarios ni point-in-time; eso llega con Pro.
Hasta que se pase a Pro, este procedimiento **es el único respaldo que tiene
Vecitap**. Está dicho en la primera línea del archivo.

**Los tres volcados** (`supabase db dump --db-url`), con la fecha y la hora en
el nombre (`yyyy-MM-dd-HHmm`, para poder hacer más de uno por día): `--role-only`,
esquema, y `--data-only --use-copy` (`COPY` en vez de un `INSERT` por fila:
archivo mucho más chico y restauración mucho más rápida).

**La cadena de conexión:** Session pooler (puerto **5432**, usuario
`postgres.<ref>`), no el de transacciones (6543, no soporta las sentencias
preparadas que necesita `pg_dump`) y no la conexión directa
(`db.<ref>.supabase.co`, que puede ser solo IPv6).

**La contraseña sin dejarla escrita:** `Read-Host -AsSecureString`, y la URI
se arma en memoria reemplazando el `[YOUR-PASSWORD]` que trae la que copia del
dashboard. Tres motivos dichos en el archivo, y el primero no es obvio:
**PowerShell guarda todo lo que uno escribe en `ConsoleHost_history.txt`**, en
texto plano y para siempre; esa carpeta está sincronizada con OneDrive; y el
repo es público. La contraseña pasa por `[uri]::EscapeDataString` — sin eso,
una contraseña con `@`, `/`, `#` o `?` rompe la URI y el error habla de "host
desconocido", que no ayuda.

#### Qué NO cubre — la sección larga a propósito

Un respaldo que uno cree completo y no lo es, es peor que no tener ninguno.

- **`auth.users` no está en los tres volcados.** Es lo más grave: al restaurar
  sobre un proyecto nuevo, la base vuelve con todas las unidades, recibos y
  membresías **y sin una sola cuenta** — cada `usuario_id` de `membresias`
  apunta a un usuario que no existe. La app queda intacta e inaccesible al
  mismo tiempo. Se cubre con `--schema auth` (que sí quedó en el guion) más un
  CSV legible de las cuentas, sin contraseñas.
- **Los archivos de Storage tampoco.** El bucket `comprobantes` guarda los
  comprobantes de pago de los residentes; ni los archivos ni la lista de
  objetos viajan en un `pg_dump`. Se bajan con `supabase storage cp`, que
  **cambió entre versiones del CLI** — por eso el archivo manda a mirar
  `supabase storage --help` primero, y por eso **no** está en el guion
  automático: meterlo sin comprobarlo daría la falsa impresión de que los
  comprobantes están respaldados.
- **Todo lo que no vive en una tabla**, en una tabla que remite al bloque de
  `docs/consultas-produccion.sql` que lo detecta: tareas de `cron.job`,
  buckets y sus políticas, los tres secretos, las extensiones, la config de
  Auth (Site URL, Redirect URLs, plantillas) y las variables de Vercel.

**La conclusión práctica, dicha explícitamente:** los tres volcados alcanzan
para **deshacer una migración que salió mal** —el 99 % de los casos y para lo
que se usan todos los días— y **no** alcanzan para **levantar el proyecto de
cero en otra cuenta**.

#### Restaurar

Un solo comando con `psql`, en el orden roles → esquema → datos, con
`--single-transaction`, `ON_ERROR_STOP=1` y
`SET session_replication_role = replica`. Los tres están explicados, porque
parecen ruido y no lo son: sin `ON_ERROR_STOP`, **`psql` sigue después de un
error** y la restauración "termina bien" con la mitad de las tablas vacías.

También dice lo que casi siempre es la respuesta correcta: para deshacer una
migración **no se restaura nada**, se usa el rollback de
`supabase/rollbacks/`. Y recomienda probar el respaldo una vez, con calma,
restaurando el de **pruebas** en un proyecto descartable — un respaldo que
nunca se restauró no se sabe si sirve.

#### La comprobación con `git check-ignore`, y la trampa que tiene

Los archivos van **fuera del repo**, sin negociación: un volcado de producción
tiene nombres, cédulas, correos, teléfonos y pagos de personas reales, y el
repo es **público**.

Las cuatro respuestas de `git check-ignore -v` **se probaron contra este
repo**, no se escribieron de memoria — y la tabla salió al revés de lo que
parecía:

| Respuesta | Código | Significa |
|---|---|---|
| `fatal: … is outside repository` | 128 | ✅ Lo que se busca |
| `fatal: Invalid path …` | 128 | ✅ Igual, pero ese archivo todavía no existe |
| `.gitignore:54:/*.sql …` | 0 | ⚠ Está **dentro** del repo, en la raíz, tapado por esa regla |
| **nada** | 1 | 🚨 Está **dentro** del repo y **no** ignorado |

**El silencio es la respuesta mala, no la buena.** Y pasa de verdad: la regla
`/*.sql` del `.gitignore` empieza con `/`, así que cubre **solo la raíz** — un
respaldo guardado en `docs/` o en `supabase/` no queda ignorado y
`check-ignore` se calla. Por eso la comprobación que manda es
`git status --porcelain`, y `check-ignore` queda como la que explica *por qué*
un archivo está o no protegido.

**Archivos del punto 5** — nuevos: `docs/respaldo.md`.

---

## Salida a producción — 29-sep, segunda tanda (puntos 6 a 9)

| # | Punto | Estado |
|---|---|---|
| 6 | Revisión de seguridad de `/auth/confirmar` | ✅ Hecho (4 correcciones) |
| 7 | Secretos en el historial de git | ✅ Hecho (1 hallazgo, rotar 2 claves) |
| 8 | Plantillas de correo de Auth | ✅ Hecho (3 plantillas + README) |
| 9 | `enlace_base` y los enlaces de los correos de la base | ✅ Hecho |

### Punto 6 — Revisión de `/auth/confirmar` ✅ (29-sep)

Cuatro cosas encontradas, las cuatro corregidas. Las dos primeras son reales;
las dos últimas son endurecimiento.

**1. `rutaInterna()` era evadible (real, no explotable hoy).** Dejaba pasar
`/⇥/ajeno.com` con **tabulador, salto de línea o retorno de carro**, y
`/..//ajeno.com`. Comprobado contra el parser de URL de verdad, no de
memoria:

```
"/\t/evil.com"   -> rutaInterna vieja devolvía "/\t/evil.com"
new URL("/\t/evil.com", base)  ->  origin http://evil.com
```

El parser de URL (y los navegadores) **borran** tab, `\n` y `\r` antes de
interpretar la dirección, así que `/⇥/ajeno.com` se convierte en
`//ajeno.com` **después** de que el `startsWith("//")` ingenuo ya dijo que
estaba bien. `/..//ajeno.com` normaliza a un `pathname` que arranca con `//`.

**No era explotable en esta ruta**, porque el destino se armaba copiando solo
`pathname`/`search` sobre una URL de este origen, y asignar `.pathname` nunca
reescribe el host (comprobado). Pero `rutaInterna()` es un helper exportado y
de uso general: estaba mal por sí solo, y la seguridad de la ruta dependía de
una propiedad implícita del parser que no se veía en el código.

Ahora: limpia los tres caracteres **antes** de comprobar nada, rechaza
cualquier `\`, y después **parsea contra un origen centinela
(`http://interno.invalid`, TLD reservado por RFC 2606) y exige que el origen
resultante siga siendo ese**. Esa última red hace que la lista de casos no
tenga que ser exhaustiva: cualquier forma nueva de escaparse cae ahí. Devuelve
la forma normalizada, sin fragmento. En la ruta quedó además la comprobación
explícita de origen, como defensa en profundidad.

**2. La rama de error perdía las cookies (real).** La respuesta de éxito se
armaba antes del canje y Supabase le escribía las cookies encima; pero **la
rama de fallo devolvía otra respuesta**, creada después, sin esas cookies. Es
exactamente la clase de bug que `redirigirConCookies()` existe para evitar en
`proxy.ts`, y `AGENTS.md` dice que **toda** rama de redirect tiene que llevar
las cookies. Importa porque en un canje fallido `@supabase/ssr` emite cookies
de **borrado** (limpiar un verificador PKCE ya usado, o una sesión rota), y se
perdían: el navegador se quedaba con cookies inválidas que reintentaba en cada
petición.

Corregido cambiando la forma, no parchando la rama: las cookies se juntan en
una lista y se aplican **a la respuesta que se devuelva**, sea cual sea. Ya no
hay forma de agregar una rama nueva y olvidarse.

**3. `type` llegaba del URL sin validar.** Se casteaba directo a
`EmailOtpType` y se pasaba a `verifyOtp`. Supabase lo habría rechazado, pero
un valor sin validar no debería llegar a una llamada de autenticación. Ahora
hay lista blanca de los seis tipos.

**4. El mensaje de error daba el consejo equivocado la mitad de las veces.**
Decía siempre «Pida uno nuevo con "Olvidé mi contraseña"», también cuando el
enlace que falló era de confirmación de cuenta. Ahora el enlace lleva
`de=registro|clave|correo` y el mensaje se adapta. **`de` solo cambia el
texto**: no toca destino ni permisos.

Lo que ya estaba bien y se confirmó: nunca se muestra `error.message` (la
diferencia entre "token inválido" y "token vencido" le sirve más a quien
prueba enlaces a mano que a la persona que se equivocó), y el caso de
`?error=access_denied&error_code=otp_expired` que manda Supabase cuando el
enlace venció cae solo en la rama de error sin leer ese texto de terceros.

Agregado de paso: `Cache-Control: no-store` — un aterrizaje de autenticación
depende de un token de un solo uso y trae cookies de sesión.

### Punto 7 — Secretos en el historial de git ✅ (29-sep)

Barrido de solo lectura sobre **72 commits** (`--all`: `integration`, `main`,
`optimization`). No se reescribió nada.

> Nota de método: el primer intento usó
> `git rev-list --all | xargs git grep -n "patrón" --`, que **no busca nada** —
> el `--` convierte los SHA en pathspecs. Se detectó con una búsqueda de
> control de un texto que se sabía presente. La forma correcta pone las
> revisiones **antes** del `--`. Si alguien repite esta auditoría, use primero
> un control positivo.

**Un solo hallazgo, y hay que rotar dos claves:**

| Qué | Dónde | Commits | Acción |
|---|---|---|---|
| Claves de las 3 cuentas de prueba (`admin.prueba`, `residente.prueba`, `operador.prueba`) | `scripts/validacion-bloque0.mjs:29-31` | Introducidas en **`e0f3dd0`** (27-sep, "Destino por rol, validación automatizada Bloque 0") y presentes en los 9 commits siguientes hasta `135e13c` | **Rotadas el 28-oct.** Las claves viejas quedan en el historial público y ya no sirven; las nuevas están solo en `.env.local` |

Siguen en el historial aunque el punto 1 las haya sacado del código actual:
borrarlas de un archivo no las borra del pasado. Como no se reescribe el
historial, **la única mitigación es rotarlas**. Son cuentas de prueba sobre
vecitap-pruebas, con datos ficticios, así que el daño posible es bajo — pero
`admin.prueba` tiene rol `administrador` sobre Administradora Baja y
`operador.prueba` es staff interno, así que no es cero. Rotar y sumar a la
limpieza de Fase 9, que ya las tiene listadas para eliminar.

**Lo que se buscó y NO está, que es la mejor noticia:**

| Buscado | Resultado |
|---|---|
| JWT con forma de clave (`eyJ….eyJ….`) | **Cero**, en los 72 commits |
| `sb_secret_` (service_role nueva) | **Cero** |
| `service_role` | 12 commits, **todos prosa**: avisos de "nunca use la service_role" en los HTML y en `.env.example`. Ninguna clave |
| Claves de Resend (`re_` + 16 o más) | **Cero** |
| Cadenas `postgresql://` / `postgres://` | **Cero** |
| Archivos `.env` versionados alguna vez | Solo `.env.example`. `.env.local` nunca entró |
| Clave de `vigilante.prueba` | **Nunca estuvo en el repo.** Aparece el correo en `docs/estado-migracion.md`, nunca la clave |

**La clave anon/publishable sí está** (`sb_publishable_75OWc-…`, 227
apariciones en los 4 HTML), y **no hay que rotarla**: es pública por diseño,
la seguridad la dan las políticas de RLS. Coincide con lo que ya decía
`AGENTS.md`.

**Dato tranquilizador sobre producción:** en todo el historial hay **una sola**
clave publishable y **un solo** ref de proyecto, los dos de **vecitap-pruebas**
(`hdivffuorclzulijkyry`). El ref de producción (`sudghmerriewjmmnlcrf`) **nunca
apareció** en ningún commit.

### Punto 8 — Plantillas de correo de Auth ✅ (29-sep)

`docs/plantillas-correo/`: tres plantillas más un README con dónde se pega
cada una.

| Archivo | Pestaña del dashboard | Asunto sugerido |
|---|---|---|
| `confirmacion-registro.html` | Confirm signup | `Confirme su cuenta de Vecitap` |
| `recuperar-clave.html` | Reset password | `Recupere su clave de Vecitap` |
| `cambio-de-correo.html` | Change email address | `Confirme su correo nuevo en Vecitap` |

**Magic link: la app no lo usa, así que se omite.** Se entra con correo y
clave (`signInWithPassword`); no hay ninguna llamada a `signInWithOtp` en todo
el código. El README lo dice y explica cómo derivarla si algún día hace falta.
Lo mismo con **Invite user** (Vecitap tiene su propio sistema de invitaciones:
tabla `invitaciones`, `crear_invitacion`/`aceptar_invitacion`, y el
administrador copia el código desde Admin → Accesos) y **Reauthentication**
(manda un código de 6 dígitos, ningún flujo lo pide).

**El enlace usa `{{ .TokenHash }}`, no `{{ .ConfirmationURL }}`**, y ese es el
motivo de que las plantillas existan:

```
{{ .SiteURL }}/auth/confirmar?token_hash={{ .TokenHash }}&type=<tipo>&de=<intención>&siguiente=<ruta>
```

La plantilla por defecto pasa por `/auth/v1/verify` y vuelve con `?code=`, que
es PKCE y **exige el mismo navegador que pidió el enlace** (el verificador
vive en una cookie). En la práctica: pide el enlace en la computadora, abre el
correo en el teléfono, no funciona, y el mensaje no explica por qué. Con
`token_hash` el token viaja en la dirección y la ruta lo valida con
`verifyOtp`: **funciona en cualquier dispositivo**. La ruta acepta los dos
formatos, así que los correos con `?code=` que ya estén en una bandeja no se
rompen al cambiar las plantillas.

HTML de correo de verdad: tablas, estilos inline, botón con el color en el
`<td>` (Outlook ignora el `background` del `<a>`), preencabezado, el enlace
también en texto plano, y `Helvetica/Arial` en vez de Inter/Poppins (una
fuente web no se carga de forma fiable en un correo).

**Los colores van escritos a mano, y es la única excepción a la regla de
`AGENTS.md`** de que la paleta vive solo en `globals.css`. No hay alternativa:
el correo no entiende `var(--tinta)` y muchos clientes tiran el `<style>` del
`<head>`. El README trae la tabla de qué token es cada hex y el aviso de que
si cambia la paleta hay que venir a cambiarla acá.

### Punto 9 — `enlace_base` y los enlaces de los correos ✅ (29-sep)

Recorridos todos los `insert into cola_correo` del volcado. Son **tres
funciones**, y salen **dos** correos distintos:

| Correo | Lo arma | `tipo` | Enlace | Ruta que le agrega a `enlace_base` |
|---|---|---|---|---|
| **Recibo del mes** | `correo_recibo` vía `encolar_recibos(p_periodo)` (Admin → Cortes) | `recibo` | `<a href="{enlace_base}">` | **NINGUNA** |
| **Prueba de recibo** | `correo_recibo` vía `encolar_prueba(p_recibo, p_destino)` (Admin → Cortes) | `prueba` | igual | **NINGUNA** |
| **Aviso de visita en la puerta** | `garita_avisar(p_visita)` | `visita` | **no tiene enlace** | — |

**El hallazgo que cambia la respuesta: `enlace_base` se usa TAL CUAL, sin
concatenarle nada.** El volcado (L776-777 y L849) hace
`v_enlace := coalesce(ajustes_correo.enlace_base, secretos.correo_enlace)` y
lo mete directo en `<a href="%s">`. No es una "base" a la que se le pega una
ruta: es **la dirección completa y final** del botón "Véalo y reporte su pago
aquí".

Los tipos `mora`, `pago_confirmado` y `pago_rechazado` existen **solo** en el
CHECK de `cola_correo` (L4248): **ninguna función los produce**. Son valores
permitidos sin productor — la funcionalidad no está construida. Conviene
saberlo para no salir a buscar la plantilla que los arma.

Las invitaciones (residente y vigilante) **no salen por correo desde la
base**: el administrador copia el mensaje desde Admin → Accesos, y ese texto
ya usa `urlDelSitio()` desde el punto 1. Las invitaciones de visita de "Mis
visitas" tampoco: la tarjeta con el QR se genera en el navegador.

#### El valor exacto de `enlace_base` en producción

```
https://vecitap.com/mi
```

**Sin barra final.** Tres decisiones dentro de ese valor:

- **No `https://vecitap.com` a secas.** La raíz de la app nueva es la página
  "Sitio en construcción" (`app/(marketing)/page.tsx`). Un residente que toca
  el botón de su recibo llega a un callejón sin salida. **Éste es el riesgo
  concreto del punto 4 (g.2)**, y el correo sale bien: no hay ningún error que
  lo delate.
- **`/mi` y no `/entrar?volver=/mi`.** `/mi` está protegido por `proxy.ts`, así
  que quien no tenga sesión va igual al login y vuelve; y quien ya la tenga
  cae **directo en su recibo** sin ver una pantalla de login de más. Además se
  lee mejor en un correo.
- **Sin barra final.** Con `/mi/`, Next (que tiene `trailingSlash: false`)
  contesta un 308 a `/mi`: funciona, pero agrega un salto a cada enlace de
  cada recibo, y encima antes del salto de autenticación.

Hay que ponerlo en **los dos lugares**: `secretos.correo_enlace` (el global) y
cada fila de `ajustes_correo.enlace_base` que no sea NULL (el de cada
organización, que **pisa** al global). La consulta que las lista está en
`docs/consultas-produccion.sql`, bloque (g.2).

#### Rutas viejas que no existen en la app nueva

No hay ninguna ruta que el correo del recibo arme y que falte, porque no arma
ninguna. El desajuste real es otro: **las direcciones de la app vieja que la
gente ya tiene guardadas** — `index.html`, `admin.html`, `app.html`,
`operador.html`, `garita.html`. En `main` eran archivos servidos por GitHub
Pages; en la app nueva dan 404.

Corrección más chica, sin tocar la base: **seis redirecciones en
`next.config.ts`**, `/index.html` → `/mi`, `/admin.html` y `/app.html` →
`/admin`, `/operador.html` → `/operador`, `/garita.html` → `/garita`. Con
`permanent: false` (307) a propósito: un 308 se cachea en el navegador de cada
persona y cambiarlo después sale carísimo; durante el piloto conviene poder
corregir.

`mi.vecitap.com` sigue en pie y no se toca, así que los enlaces viejos a **ese**
dominio siguen funcionando solos. Esto cubre el caso de que alguien complete
la dirección de memoria sobre `vecitap.com`, que es lo que va a pasar apenas
se empiece a repartir el dominio nuevo.

**Lo que las redirecciones NO arreglan, dicho para que quede claro:** la raíz
`/` sigue siendo la página en construcción. Por eso `enlace_base` no puede
quedar apuntando ahí.

**Archivos de esta tanda** — nuevos: `docs/plantillas-correo/README.md`,
`docs/plantillas-correo/confirmacion-registro.html`,
`docs/plantillas-correo/recuperar-clave.html`,
`docs/plantillas-correo/cambio-de-correo.html`. Modificados:
`app/auth/confirmar/route.ts`, `lib/url-sitio.ts`,
`app/(marketing)/entrar/FormularioEntrar.tsx`, `next.config.ts`.

---

## Limpieza de `integration` — 29-sep

**La referencia de paridad pasa a ser `main`, congelada.** Los HTML salieron de
esta rama. Se leen sin cambiar de rama y sin restaurarlos:

```bash
git show main:admin.html | sed -n '3899,3960p'
git show main:index.html | grep -n "papelRecibo"
```

Cuando un comentario del código dice `admin.html:3899`, se refiere a ese
archivo **en `main`**. Como `main` está congelada, las líneas no se mueven: una
referencia escrita hace semanas sigue apuntando a lo mismo. La regla completa
quedó en `AGENTS.md`, sección "En esta rama no hay HTML".

### Verificación previa: nada del código dependía de los HTML

Hecha **antes** de borrar. Búsquedas sobre `app/`, `components/`, `lib/`,
`hooks/`, `scripts/`, `public/`, `types/`, `tests/`, `next.config.ts` y
`proxy.ts`:

```bash
# 1. toda mención de .html en código
grep -rniE "\.html" --include=*.ts --include=*.tsx --include=*.mjs \
  --include=*.js --include=*.json --include=*.css app components lib hooks \
  scripts public types tests next.config.ts proxy.ts tsconfig.json \
  package.json eslint.config.mjs

# 2. cualquier forma de leer/servir/redirigir un archivo de la raíz
grep -rniE "readFile|readFileSync|fetch\(|require\(|import\(|createReadStream|process\.cwd|__dirname|path\.join|rewrites|redirects|CNAME|logo-claro|logo-oscuro|favicon-180|favicon-32" \
  --include=*.ts --include=*.tsx --include=*.mjs --include=*.js \
  app components lib hooks scripts next.config.ts proxy.ts
```

**Resultado: ningún archivo lee, importa, sirve, redirige ni hace fetch de un
`.html`.** Los ~40 aciertos de la primera búsqueda son **todos comentarios** de
portabilidad (`* Portado de Accesos() en admin.html:3899-4252`) — documentación,
no dependencias. La segunda búsqueda devolvió solo referencias a `public/`
(`/logo-claro.png`, `/logo-oscuro.png`), imports diferidos de paquetes de npm
(`xlsx`, `pdfjs-dist`, `qrcode`, `jsqr`) y las redirecciones de
`next.config.ts` que se eliminaron en esta misma limpieza.

Comprobaciones puntuales antes de cada borrado:

- **Logos:** `sha256sum` confirmó que la copia de la raíz y la de `public/`
  eran **idénticas byte a byte** (`4cbdbf9d…` y `8243090d…`). Nada apunta a la
  raíz; los cinco usos del código (`Logo.tsx`, `papel-cortes`,
  `papel-estadisticas`, `recibo-papel`, `tarjeta-visita`) piden
  `/logo-claro.png`, que Next sirve desde `public/`.
- **`scripts/validacion-bloque0.mjs` no abre ningún HTML.** Lo único que
  miraba de la raíz eran los hashes de los logos, y como las dos copias eran
  idénticas los valores no cambian. Se ajustó el texto (decía "== raíz del
  repo", ahora "== public/ del repo") y el comentario que lo explicaba. **No
  hizo falta extraer nada de `main` a una carpeta temporal.**
- **`main` tiene todo lo que se borró**, verificado con
  `git ls-tree --name-only main` antes de tocar nada.

### Borrado

| Archivo | Por qué |
|---|---|
| `admin.html`, `index.html`, `garita.html`, `operador.html` | La referencia es `main`. Nada del código los usa |
| `CNAME` | GitHub Pages publica desde `main`; en esta rama no cumple ninguna función |
| `logo-claro.png`, `logo-oscuro.png` (de la raíz) | Duplicados byte a byte de `public/`, que es lo único que sirve Next |
| `hooks/useSesion.ts` | **Huérfano real**: ningún archivo lo importa. Resolvía el patrón `getSession()` + `onAuthStateChange()` de la Fase 3, que la sesión en cookies + Server Components dejó sin uso |
| Las 6 redirecciones `.html` de `next.config.ts` | Nadie usó nunca esas direcciones en vecitap.com: vivían en mi.vecitap.com, que sigue en pie. Eran una respuesta a un problema que no existe |

### Modificado

- **`AGENTS.md`** — sección nueva "En esta rama no hay HTML. La referencia de
  paridad es `main`", con los comandos `git show`, y las dos reglas que salen
  de ahí: los HTML son de solo lectura y de otra rama; todo cambio va en la
  app de Next.
- **`README.md`** — decía que los HTML "se mantienen en la raíz sin tocar".
  Ahora remite a `main`. De paso se actualizó la estructura, que no
  mencionaba `garita`, `auth/confirmar`, `proxy.ts`, `public/`, `docs/` ni
  `supabase/`.
- **`lib/formato.ts`** — el comentario decía que las copias de `nf`/`usd` en
  los HTML no se tocaban "porque los archivos quedan en la raíz como línea
  base". Ahora dice que ésta es la única copia de esta rama y que la
  referencia está en `main`.
- **`scripts/validacion-bloque0.mjs`** — el comentario y las dos etiquetas de
  los hashes de logos.
- **`docs/estado-migracion.md`** — las tres afirmaciones que quedaron falsas
  (Fase 1 "quedaron intactos en la raíz"; Fase 3 "la duplicación desaparece
  cuando cada HTML se reemplace"; Operador "sigue intacto como línea base"), y
  la del punto 1 de la salida a producción que decía "No se tocaron".
- **`next.config.ts`** — sin configuración propia otra vez, con el motivo
  anotado para que nadie las vuelva a agregar.

### Lo que NO se borró, y por qué

**Los 14 `eslint-disable` se quedan todos: ninguno está de más.** No se juzgó
a ojo, se midió:

```bash
npx eslint --report-unused-disable-directives   # exit 0, sin salida
```

Cero directivas inútiles. Son 6 de `react-hooks/exhaustive-deps` (el patrón de
cargar al montar sin volver a disparar) y 5 de `@next/next/no-img-element`
(imágenes de origen dinámico: logo de la administradora, comprobantes, tarjetas
de visita, donde `next/image` no aporta).

**`setModo` no está huérfano.** Se revisó por pedido explícito: tiene cuatro
llamadores vivos en `FormularioEntrar.tsx` (líneas 80, 87, 98 y 120), dos de
ellos en la red de seguridad del flujo implícito de recuperación de clave.

Y los candidatos que el análisis de imports marcó pero **no son** huérfanos:

- `app/(garita)/garita.css` — lo importa `app/(garita)/layout.tsx:2`.
- `app/(marketing)/page.module.css` — lo importa `app/(marketing)/page.tsx:1`.
- `types/jsqr.d.ts`, `types/barcode-detector.d.ts` — **declaraciones de tipos
  ambientales**. No se importan nunca: los toma TypeScript por el `include`
  del `tsconfig.json`. Borrarlos rompe el typecheck de
  `await import("jsqr")` y del lector nativo de QR.

### Dejados con duda, para que los decida Nicolás

| Qué | Motivo |
|---|---|
| `favicon-180.png`, `favicon-32.png` (raíz) | **No tienen copia en `public/`**, así que quedan fuera de la regla de borrado. Ahora sí están huérfanos: los referenciaban solo los cuatro HTML. La app usa `app/favicon.ico` y **no tiene ícono para pantalla de inicio en el teléfono** — algo que `main` sí tenía. Lo limpio no es borrarlos: es moverlos a `app/apple-icon.png` y `app/icon.png`, que es como Next los toma por convención. Es un cambio de producto (cambia lo que se ve al guardar la app en el teléfono), así que no se hizo sin aprobación |
| `estadoUnidadDesdeSaldo()` y `UMBRAL_SALDO` (`lib/estados-unidad.ts`) | `estadoUnidadDesdeSaldo` **no tiene ningún llamador**, y `UMBRAL_SALDO` solo se usa dentro de esa función: borrar una deja huérfana a la otra. Pero `UMBRAL_SALDO` es, por decisión escrita de la Sesión 1 de Admin, **la fuente única del umbral de saldo** que reemplazó a los literales `0.01`/`0.009` de `app.html`. Borrarla sería deshacer esa decisión en silencio, no limpiar. Lo que hay acá es una deriva —el umbral quedó sin usar— que merece revisarse, no un borrado |
| `ROLES_GARITA_ADMIN_ORG` (`lib/admin/constantes.ts`) | Sin usar hoy, pero está puesta para el **bloque 13** (vista de Garita dentro de Admin), que todavía no arranca. Borrarla es tirar trabajo ya hecho |
| ~20 `type`/`interface` exportados que nadie nombra fuera de su archivo (p. ej. `Cruce`, `LineaRecibo`, `MetricasCartera`) | Son la API declarada de cada módulo y no cuestan nada en el bundle: los tipos desaparecen al compilar. Tocar veinte archivos el día antes del lanzamiento, para no ganar nada en tiempo de ejecución, es riesgo sin beneficio |

### Verificado al cerrar

`npm run lint`, `npx tsc --noEmit` y `npm run build`, los tres en verde
después de los borrados. El análisis de imports se volvió a correr y no
apareció ningún huérfano nuevo. Nada de `docs/`, `supabase/migrations/`,
`supabase/rollbacks/`, `scripts/`, `.env.example` ni de los archivos ignorados
por Git (`esquema_inicial.sql` incluido) se tocó.

---

## Propietarios con varias unidades — fase 1 (30-sep)

Origen: `PARA_NICOLAS_propietarios_varias_unidades.md` (Claude de Gustavo,
30-sep). **Solo la fase 1** ("¿quién paga el condominio?" por unidad + total
en el portal). La fase 2 (pago agrupado) queda **fuera de alcance**.

Decisión de Nicolás: `paga` va en **`unidades`**, no en `vinculos`
(`mis_unidades()` y `saldo_visible()` no leen `vinculos`, y
`vinculos.persona_id` apunta a `personas`, no a usuarios de Auth).

### Paso 1 — Lectura ✅ (30-sep)

Consulta de `pg_get_functiondef` / `pg_policies` corrida por Nicolás en las
**dos** bases: coinciden entre sí y con `esquema_inicial.sql`. "Vigente" en
`vinculos` es **`hasta is null`** en toda la base (`destinatarios_de`,
`garita_directorio`, `garita_vehiculos`, el índice parcial, `vigente()` del
cliente); ninguna función compara `hasta` con la fecha. En pruebas no hay
ningún `hasta` cargado; en producción `vinculos` está vacía.

### Paso 2 — Migración ✅ construida, sin aplicar (30-sep)

`supabase/migrations/20260930120000_unidades_paga.sql` + su rollback. El
detalle y el porqué de cada decisión están en el encabezado del archivo. En
corto:

- `unidades.paga` (`'propietario'` | `'inquilino'`, default `'propietario'`).
- **Guarda B** (BEFORE en `unidades`): `paga = 'inquilino'` exige un inquilino
  vigente. Mensaje en castellano para mostrar tal cual en Admin.
- **Disparador A** (AFTER en `vinculos`): cuando se va el último inquilino
  vigente (se le pone `hasta` —aunque sea futuro—, se borra, cambia de tipo,
  de unidad o de organización), `paga` vuelve a `'propietario'`.
- A bloquea la fila de la unidad antes de contar, para que dos cambios
  simultáneos no dejen `paga = 'inquilino'` sin inquilinos.
- **Ninguno de los dos es SECURITY DEFINER** (justificado en el archivo:
  quien escribe ya pasa `puede_operar` y ve todo lo que hace falta contar).
- `mis_unidades()`: DROP + CREATE con `paga` al final; mismos atributos y
  permisos.
- **Política de `unidades`: sin hueco.** La única de escritura es
  `unidades_escribir` (`puede_operar` = propietario_cuenta/administrador) y
  ninguna función escribe en `unidades`. No se corrigió nada.

**Probada en un Postgres embebido (PGlite), no contra ninguna base:** esquema
mínimo con las mismas políticas, `puede_operar`/`tiene_rol` y permisos del
volcado. 24 casos en verde: B acepta/rechaza (también en INSERT y con un
vínculo de otra organización), A en sus cinco disparos, A con dos inquilinos,
cascada al borrar la unidad, todo de nuevo **con RLS como administradora y
como residente**, `anon` sin EXECUTE, el ACL de `mis_unidades()` idéntico
antes y después, y el rollback. **No se probó la concurrencia** (una sola
conexión): el razonamiento está en el archivo.

La prueba encontró un bug antes de aplicar: con `search_path = ''` en los
disparadores, las políticas de RLS fallaban porque `puede_operar` no fija su
propia ruta (ver pendientes). Quedaron con `search_path TO 'public'`.

**Supuesto pendiente de confirmar con Gustavo:** "inquilino vigente" se
define por `vinculos`, no por `membresias` (un inquilino puede estar en el
directorio sin cuenta en la app).

### Paso 3 — UI ✅ construida, sin validar (30-sep)

Construida **sin esperar la regeneración de tipos** (pedido de Nicolás):
`paga` se agregó a mano en `types/supabase.ts` (Row/Insert/Update de
`unidades` y el `Returns` de `mis_unidades`), en el mismo orden alfabético
que usa el generador y con un comentario `// PROVISORIO (30-sep)` encima de
cada línea. Al regenerar, el diff contra la edición manual tiene que ser
**solo la desaparición de esos cuatro comentarios**.

- **`lib/paga.ts`** (nuevo): `type Paga = "propietario" | "inquilino"`,
  `pagaDe()` (cualquier otro valor, incluido `undefined` si la migración no
  está aplicada, se lee como `propietario`) y `leerPagaPegado()` para el
  importador.
- **Admin, ficha de la unidad (`DatosUnidad`)**: selector "¿Quién paga el
  condominio?". Si se elige Inquilino sin inquilino cargado, aviso y no
  guarda (y si la base rechaza igual, se muestra su mensaje tal cual).
  **Orden de guardado:** unidad → propietario → inquilino → `paga` al final,
  con `.select()` para detectar un UPDATE que RLS filtra en silencio.
- **Admin, ficha: "El inquilino ya no ocupa la unidad"** (caso 32): con
  confirmación, le pone `hasta = hoyLocalISO()` al vínculo vigente. **No toca
  la membresía**: el texto de confirmación y el de éxito le recuerdan a la
  administradora que la cuenta sigue entrando hasta darla de baja en Accesos.
  Al terminar vacía el formulario del inquilino (si no, el próximo "Guardar
  cambios" recrearía al que se fue como inquilino nuevo).
- **Admin, Propietarios**: etiqueta "Paga: inquilino" bajo el nombre del
  inquilino. `UnidadConPaga` (en `lib/admin/tipos.ts`) solo la piden
  Propietarios y la ficha; Inicio y Cortes no dependen de la columna.
- **Admin, importar unidades**: cuatro columnas opcionales **después** de
  las seis de `main`: quién paga, nombre, teléfono y correo del inquilino
  (un pegado con el formato de `main` se lee igual que antes). Ver
  "Decisiones tomadas sin consultar" abajo.
- **Residente, `/mi`**: `ResumenUnidades` arriba del selector, con la lógica
  en `lib/residente/resumen.ts`. "Lo que usted paga" (saldo de cada unidad y
  total) y "Lo paga su inquilino" (solo "Al día" / "Debe"). Unidad con
  `saldo` null → "ver recibo", fuera de la suma.
- **"Debe N cuotas": no se construyó.** `mis_unidades()` no trae ningún dato
  que lo diga, y calcularlo en el navegador está prohibido. Se muestra solo
  "Al día" / "Debe". Para tenerlo hace falta una columna nueva en
  `mis_unidades()` (decisión de Nicolás).

**Probado:** typecheck, lint y build en verde. La lógica pura
(`leerPagaPegado`, `pagaDe`, `resumenPropietario`) con 18 casos en el
scratchpad, incluida la prueba 1 del documento de Gustavo (3 unidades, el
total suma solo 2). **Nada probado en el navegador.**

### Decisiones tomadas sin consultar (Nicolás no estaba; la más conservadora)

1. **El total suma solo las deudas.** Un saldo a favor en una unidad **no**
   se descuenta del total de las otras: no paga la deuda de otra unidad, y
   restarlo invitaría a pagar de menos. La unidad a favor se sigue
   mostrando con su monto, y una nota lo explica.
2. **El resumen aparece solo si es propietario de 2 o más unidades.** Las
   que alquila quedan "como hoy" (fuera de los dos grupos y fuera del
   umbral). Con 1 propia + 1 alquilada, la pantalla no cambia. La regla 3 de
   Gustavo (el inquilino que alquila varias ve un total) **no se construyó**,
   porque el pedido fue "el inquilino ve sus unidades como hoy".
3. **Umbral de "debe": `saldo > 0`, sin margen**, el mismo de
   `TarjetaSaldo` (paridad con `main`), para que el resumen y la tarjeta
   digan lo mismo de la misma unidad. No se usó `UMBRAL_SALDO`.
4. **Importador: el inquilino entra con columnas nuevas.** El de `main` no
   tenía columnas de inquilino, así que una fila con "inquilino" en quién
   paga no podía ser válida nunca. Se agregaron nombre, teléfono y correo
   del inquilino al final. Errores por fila: palabra ilegible en quién paga,
   "paga el inquilino, pero la fila no trae su nombre", datos de inquilino
   sin nombre, correo del inquilino inválido. Las unidades se crean con el
   default y `paga` se fija al final, cuando los vínculos ya existen: la
   guarda B nunca rechaza una importación válida. Si falla un paso
   intermedio, el mensaje dice qué quedó cargado y qué no (la carga no es
   atómica, igual que en `main`).
5. **4b: disparador, no FK compuesta.** Ver el encabezado de la migración: una
   segunda FK entre `unidades` y `vinculos` hace ambiguo el embed
   `vinculos(...)` de PostgREST (PGRST201) y tumbaría Propietarios, la
   ficha, Inicio y Cortes, salvo que se borre la FK actual.
6. **4a: `puede_operar` NO es SECURITY DEFINER** (el pedido decía
   "conservá SECURITY DEFINER"). Según el volcado es de invocador; se
   conserva como esté, con `ALTER FUNCTION ... SET`, que no toca nada más.

### Migraciones 4a y 4b ✅ construidas, sin aplicar (30-sep)

- **`20260930130000_puede_operar_search_path.sql`**: `ALTER FUNCTION
  public.puede_operar(uuid) SET search_path TO 'public'`. Guarda: md5 del
  cuerpo = el del volcado, `sql`/`STABLE`, sin `SET` previo; si no, aborta.
  Por qué no cambia quién pasa: explicado en el encabezado. **Costo:**
  `puede_operar` deja de inlinearse en las políticas (confirmado con EXPLAIN
  en PGlite: antes `Filter: tiene_rol(...)`, después
  `Filter: puede_operar(...)`). Una llamada más por fila; la verificación 5
  da la consulta para medirlo en pruebas. Alternativa anotada en el archivo.
- **`20260930140000_vinculos_org_coherente.sql`**: disparador en `vinculos`
  (la unidad tiene que ser de la misma org) y en `unidades` (no cambiar de
  org una unidad con vínculos). Guarda: aborta si ya hay filas cruzadas.
  Consulta previa incluida en el archivo.

**Probadas en PGlite** (`puede_operar`, `tiene_rol`, políticas y permisos
copiados del volcado; para la guarda md5, el cuerpo byte a byte): 30 casos,
incluidos la guarda que aborta (cuerpo distinto, aplicar dos veces, fila
cruzada existente), RLS como administradora de cada org y como residente,
los dos rollbacks, y **las tres migraciones del 30-sep aplicadas juntas y
revertidas en orden inverso**. La de `paga` volvió a pasar sus 24 casos.
`package.json` del proyecto sin tocar (PGlite vive solo en el scratchpad).

### Pendientes que dejó este trabajo

1. **Un inquilino que se va conserva su membresía.** Ahora hay una acción
   que cierra el vínculo (caso 32) y dispara A, pero la membresía en la app
   sigue apagándose a mano en Accesos (decisión de Nicolás: no tocarla).
   Si la administradora se olvida, el ex-inquilino sigue viendo la unidad,
   reportando pagos y creando invitaciones de visita a la garita.
2. ~~Un vínculo puede apuntar a una unidad de otra organización~~:
   migración escrita (4b), sin aplicar.
3. ~~`puede_operar` no fija `search_path`~~: migración escrita (4a), sin
   aplicar.
4. **`vinculos.persona_id` tampoco está atado a la organización**: un
   vínculo podría apuntar a una persona de otra org. Mismo tipo de hueco, del
   lado de la persona. La consulta previa de 4b lo cuenta, pero no se
   bloquea. Candidato para la Fase 5.
5. **`puede_ver_garita()`** (20260928120000) se creó sin
   `REVOKE ... FROM PUBLIC`. Devuelve un booleano y mira `auth.uid()`, así
   que no filtra nada; anotado por consistencia.
6. **Importador, heredado de `main`:** separa columnas por coma, punto y coma
   o tabulación, así que un decimal con coma (`2,41144`) se parte en dos
   columnas; el propio ejemplo del placeholder lo hace. **Corregido el
   04-oct:** esto vale también para el pegado desde Excel. La expresión
   corta en cualquier coma aunque la línea venga con tabulaciones, así que
   un Excel en español (coma decimal) tampoco funciona. Detalle y el resto
   de los hallazgos en "Importar unidades y Cargar saldos con la planilla
   real del piloto (04-oct)", al final de este archivo.
7. **"Debe N cuotas"**: ver arriba.
8. **Supuesto pendiente con Gustavo:** "inquilino vigente" se define por
   `vinculos`, no por `membresias`.

---

## Fase 1 de varias unidades: ajustes de Gustavo y aplicación en pruebas — 01-oct

Rama de trabajo: **`dev`** (Nicolás hizo commit y push del trabajo del 30-sep
ahí, no en `integration`). Nada pasa a `integration` hasta que las
migraciones estén aplicadas en las dos bases. **El 01-oct a la tarde se carga
el edificio piloto en producción: ese día no se toca `integration` ni
producción.**

Ojo para el merge futuro: `integration` tiene 3 commits de la cuenta
`vecitap` posteriores a la base de `dev` (portada y marca, el último
`0bcb42c` del 30-sep 19:19). Hay que traerlos a `dev` antes de mergear.

### MCP de Supabase (alcance local, fuera del repo)

- `supabase-pruebas` → `hdivffuorclzulijkyry`, con escritura (usuario `postgres`).
- `supabase-produccion` → `sudghmerriewjmmnlcrf&read_only=true`. Confirmado
  de solo lectura: usuario `supabase_read_only_user`,
  `transaction_read_only = on`, y `create temp table` falla con
  `ERROR 25006 … read-only transaction`.
- Configurados con `claude mcp add --scope local` (en `~/.claude.json`,
  nunca en `.mcp.json`: el repo es público). Tropezón: la extensión de VS Code
  abre el proyecto como `c:\…` y el CLI como `C:\…`, y `~/.claude.json` los
  guarda como dos entradas distintas; hubo que copiar los servidores a la
  entrada `c:/…`.
- **`execute_sql` con un `DROP` volvía `declined`** desde la sesión de VS Code
  (la confirmación de sentencias destructivas del servidor de Supabase no
  llegaba a mostrarse). Al retomar la sesión, pasó. Si se repite: correr el
  bloque en el SQL Editor de pruebas.

### Comparación de estructura pruebas ↔ producción (esquema `public`)

Idénticas en columnas (385), restricciones (171), índices (82), políticas (63)
y disparadores (25). Diferencias:

- `aceptar_invitacion`, `crear_invitacion`: mismo contenido, solo cambia el fin
  de línea (CRLF en pruebas, LF en producción).
- **Permisos de tabla:** corregido. Las dos bases quedaron con los mismos
  permisos el 02-nov, cuando se aplicaron en producción
  `20261028170000_permisos_sobrantes.sql` y
  `20261029120000_permisos_authenticated.sql` (en pruebas desde el 28 y el
  29-oct).

### Chequeos previos (las dos bases, iguales)

`proacl` de `mis_unidades()` = `{postgres=X/postgres,authenticated=X/postgres}`;
`paga` no existía; md5 de `puede_operar` = `84d6594f…` (no SECURITY DEFINER,
sin `SET`); consulta previa (a) de la 140000 = 0; vínculos con persona de otra
org = 0; membresías con edificio o unidad de otra org = 0.

### Cambios por las respuestas de Gustavo ✅ construidos

1. **"Inquilino vigente" = el del directorio**, con o sin cuenta: confirmado,
   deja de ser supuesto.
2. **Se va el último inquilino → se apagan los accesos de inquilino de esa
   unidad.** Parte **3b** de `20260930120000_unidades_paga.sql`:
   `vinculos_inquilino_sale_accesos()`, **SECURITY DEFINER** y acotada (una
   sola actualización, `activo = false`, solo rol residente / relación
   inquilino / esa unidad / esa org; solo si el vínculo era de la org de la
   unidad y no queda otro inquilino; sin EXECUTE para nadie;
   `search_path TO 'public'`). Hace falta porque la política `mem_admin`
   (leída por MCP) solo deja escribir `membresias` a `propietario_cuenta`: con
   permisos de una `administrador`, el UPDATE afectaría 0 filas. La pantalla
   dice "También se le quitó el acceso a la app" solo si el conteo de accesos
   activos bajó.
3. **Saldo a favor en línea aparte** ("Saldo a favor en 05A: $ X"), sin
   descontarlo del total.
4. "Debe N cuotas": no hace falta.
5. **Regla 3 dentro de la fase 1:** "Lo que usted paga" = propietario con paga
   propietario + inquilino con paga inquilino; "Lo paga su inquilino" =
   propietario con paga inquilino; aparece con 2 o más unidades en total.

Probado en PGlite: 41 casos de las migraciones (11 nuevos de 3b, entre ellos
"sin 3b una administradora no puede; con 3b sí") y 24 de `paga`, con
rollbacks; 22 de lógica pura del resumen.

### Aplicadas en vecitap-pruebas ✅ (01-oct), con `execute_sql`, no `apply_migration`

| Migración | Resultado de sus verificaciones |
|---|---|
| `20260930120000_unidades_paga` | 1–8 todas como se esperaba. Las 56 unidades en `propietario`; B rechaza con su mensaje; A devuelve `paga` al cerrar o borrar; un residente actualiza 0 filas; 3b como **administradora**: su UPDATE directo a `membresias` = 0 filas, y al cerrar el último inquilino los accesos pasan de 1 a 0, sin tocar los de propietario ni otras unidades |
| `20260930130000_puede_operar_search_path` | Guarda pasó. Solo cambió `proconfig = {search_path=public}`; mismo cuerpo, permisos y dueño. Administradora sobre su org = true, sobre otra = false, residente = false, sin sesión = false, con `search_path` vacío = true (antes, error). El filtro de RLS pasó de `tiene_rol(...)` a `puede_operar(...)` (dejó de inlinearse); con 6 pagos el tiempo no es medible |
| `20260930140000_vinculos_org_coherente` | Consulta previa (a) = 0, guarda pasó. Vínculo cruzado rechazado (como postgres y como administradora con RLS), cambiar de org una unidad con vínculos rechazado, el alta legítima aceptada |

Las verificaciones con escritura corrieron dentro de bloques `DO` que terminan
en `raise exception` (todo se deshace); donde faltaban datos de prueba
(administradora de esa org, membresía de inquilino, persona de la org) se
crearon temporales dentro del mismo bloque. Controles posteriores: nada quedó
escrito.

`types/supabase.ts` regenerado contra pruebas (PowerShell, `Out-File
-Encoding utf8`): desaparecen las 4 líneas `// PROVISORIO`, y aparecen
`dia_local`, `hoy_local` e `inicio_dia_local`, que existen en las dos bases
desde las migraciones del 28 y 29-sep y no estaban en la última regeneración.
Typecheck, lint y build en verde.

### Hallazgos nuevos (sin tocar)

1. **"Dar de baja" en Accesos no funciona para una `administrador`**: el
   UPDATE a `membresias` afecta 0 filas por `mem_admin` y no muestra error.
   Hoy en producción hay una sola membresía (`propietario_cuenta`), así que no
   afecta al piloto todavía.
2. **El correo del recibo dice "a la tasa de hoy" pero usa la tasa del
   período** (`correo_recibo` usa `periodos.tasa_bcv`). El recibo en papel y
   el portal usan la tasa viva (caso 17, portado). Ver la propuesta del correo.
3. Los permisos `Dxtm` de `anon` en producción (arriba).

### Falta para producción (después de la carga del piloto)

1. Respaldo (`docs/respaldo.md`).
2. Las tres migraciones en el mismo orden (120000, 130000, 140000), cada una
   con su consulta previa y sus verificaciones. La corre Nicolás.
3. Validar en el navegador contra pruebas (Preview de `dev`): ficha (selector,
   "ya no ocupa la unidad"), importador, resumen del portal.
4. Traer los 3 commits de `integration` a `dev`, y recién entonces mergear
   `dev` → `integration`.

---

## Importar unidades y Cargar saldos con la planilla real del piloto (04-oct)

Diagnóstico contra la planilla con la que Gustavo cargó el edificio piloto
(CSV y `.xlsx`, 54 filas). Se probó la lógica de la rama `dev` copiada tal
cual en un script, sin tocar ninguna base y sin cambiar código. La planilla
tiene datos personales reales: **no está en el repo** y no se la usa en
pruebas. Para eso hay una copia anonimizada fuera del repo, con el mismo
formato byte a byte salvo nombres, teléfonos y correos; el importador da
fila por fila el mismo resultado con las dos. Las unidades se nombran por
su código.

Formato de la planilla: separada por comas, con comillas en los campos que
tienen coma. Alícuota con coma decimal (`"1,48768"`). Saldo como texto con
punto de miles, `$` y negativo con espacio (`"- 2.096,66 $"`, `"- 0,00 $"`,
`-   $`). Siete columnas: código, alícuota, saldo, propietario, teléfono,
correo y "Correo 2". Finales de línea CRLF. En el `.xlsx` la alícuota es un
número y el saldo un texto, y los encabezados son otros (`COPROPIETARIOS`,
`Celular`, `Correo 1`).

**"Importar unidades" no tiene subida de archivo**, ni en `dev` ni en
`integration` ni en `main`: solo un cuadro de texto. El único lugar que
acepta `.csv`/`.xlsx` es "Cargar saldos", que no crea unidades.

### Importar unidades (`components/admin/ImportarUnidades.tsx`)

Pegado desde Excel: **0 de 55 filas cargables**. El CSV abierto como texto
y pegado: también 0 de 55.

| # | Problema | Filas | Causa |
|---|---|---|---|
| 1 | Cualquier coma corta la columna, aunque el pegado venga con tabulaciones. La alícuota queda en su parte entera y todo lo demás se corre. | Las 53 con alícuota. Nombres con coma: PB. L-B, 01C, 01D, 03A, 03B, 03D, 04A, 04C, 07A, 09A, 09B, 10A, 11C, 12B, Mz. L-B | `:68`, `split(/[\t;,]/)` |
| 2 | Las comillas del CSV no se interpretan: la alícuota llega como `"14` y es ilegible. | Todas (CSV pegado) | `:68` |
| 3 | `num()` no entiende `$` ni el espacio de `- 0,00 $`: el saldo da `null`, **no se marca error** y se carga 0 sin avisar. | Todas las que tienen saldo; las de más riesgo, las de miles y las negativas | `lib/formato.ts:66-71`, `:126` (`f.saldo \|\| 0`). `parseMonto` ya lee este formato |
| 4 | **Regresión de la fase 1:** la columna 7 ("Correo 2") se lee como "quién paga" y da error. `integration` la ignoraba. | 30 filas con Correo 2 | `:75`, `:86` |
| 5 | El encabezado aparece como una fila con error. | CODIGO | `:61-64` |
| 6 | Fila sin alícuota: rechazada, que es lo correcto. | Estacionamiento | `:82` |
| 7 | Teléfonos sin validar, guardados tal cual: con un nombre adentro (10C, 10D) y extranjeros (+52) que `normalizarTel` no entiende (12C, 12D). | 10C, 10D, 12C, 12D | `lib/admin/personas.ts:27` |
| 8 | Un propietario repetido se crea como una persona por unidad. | 13 grupos; el mayor, 02A–02D, 08C, 08D | `vincular()`, `:107-110` |

Lo que sí carga: 6 columnas separadas por tabulaciones, punto decimal, sin
`$`, sin comas en el nombre y sin encabezado. Así cargan 53 de 54
(Estacionamiento queda afuera).

### Cargar saldos (`components/admin/ImportarSaldos.tsx`)

`leerCSV` y SheetJS leen bien las columnas, pero **el monto es el último
número de la fila** (`:88`). Con esta planilla escribe saldos falsos sin
avisar: sale del teléfono (por ejemplo `0414-…` da 414) en 26 filas y de los
dígitos de un correo en 19. Solo en 9 sale del saldo. El CSV y el `.xlsx` dan
el mismo resultado.

### Estado

Nada corregido todavía: es el insumo del importador nuevo (bloque de mejoras
para la próxima carga del piloto). Los datos que Gustavo cargó en producción
fueron una prueba y se van a reemplazar.

**Para quien pegue antes de que esté el importador nuevo**, con la fase 1 en
producción: solo 6 columnas, porque una séptima ahora se lee como "quién
paga".

### Borrado de las dos organizaciones de prueba en producción

> **Script eliminado del repo el 02-nov.** Era de una sola vez, y su lista
> incluía el UUID de la organización que hoy es GRUPO ING3: no hay que
> correrlo nunca. Si hace falta borrar una organización, se escribe un script
> nuevo con la lista revisada contra producción ese mismo día. Lo de abajo
> queda como registro de lo que hacía.

`supabase/scripts/20261004_borrar_orgs_prueba_piloto.sql` (eliminado). No era una
migración (borra datos, no cambia el esquema) y no tiene rollback: el reverso
es el respaldo. Por omisión corre en **modo ensayo**: hace todo, informa y
termina con un error que deshace la transacción. Solo borra de verdad con
`v_confirmar = true`. Lo corre Nicolás en producción, después del respaldo.

- Un solo `DELETE` sobre `organizaciones`. Las 27 tablas que dependen de ella
  tienen `ON DELETE CASCADE`, y `membresia_ultimo_admin()` deja pasar el
  borrado cuando la organización ya no existe. Después se borra `auditoria`,
  que tiene `org_id` sin clave foránea y además recibe filas nuevas del
  propio borrado.
- No toca usuarios de Auth ni Storage: el informe dice cuántas cuentas
  quedan sin membresía y cuántos comprobantes hay que borrar a mano.
- **Ensayo en vecitap-pruebas (04-oct)**, con dos organizaciones de pruebas
  que tienen pagos, recibos, cortes, vínculos y personas (las relaciones
  `RESTRICT` internas): borró 25 tablas con datos, todo quedó en 0, sin
  errores. Después se comprobó que nada quedó escrito (las 5 organizaciones
  y sus filas intactas).

## Validación de la fase 1 en el Preview: tres problemas bloqueantes (05-oct)

Nicolás los encontró al validar la fase 1 en el Preview de `dev` (base
vecitap-pruebas), el 04-oct a la noche. Se arreglaron en `dev` antes de
subir la fase 1 a producción. Causas confirmadas con los logs de pruebas
(Auth, API y Postgres), solo lectura.

### 1. Una cuenta no podía aceptar una segunda invitación

**Causa:** no era la base. `aceptar_invitacion()` ya acepta una segunda
unidad de la misma organización y una de otra organización: la membresía es
única por (organización, usuario, rol, unidad, edificio), así que cada
unidad nueva es una fila nueva. Lo que faltaba era la pantalla: el
formulario del código solo aparecía en `/mi` para una cuenta **sin**
unidades ("Falta un paso"). Una cuenta con una unidad no tenía dónde pegar
el segundo código.

**Arreglo:**
- **Ruta nueva `/mi/agregar`**: el mismo formulario, con el título "Agregar
  otra unidad" cuando la cuenta ya tiene unidades. Al aceptar, lleva al
  recibo de la unidad nueva. `aceptar_invitacion()` devuelve la
  organización, no la unidad, así que se compara `mis_unidades()` antes y
  después.
- **Botón "+ Agregar otra unidad"** en `/mi/[unidadId]`, visible siempre,
  también con una sola unidad.
- **"Copiar el mensaje completo" (Accesos)** ahora lleva a
  `/entrar?volver=/mi/agregar?codigo=…`. El campo aparece ya lleno, pero
  hay que tocar el botón para aceptar. Sirve con o sin unidades previas, y
  con la sesión abierta `/entrar` sigue de largo (ver el punto 3).
  - El código viaja en la URL. Es el mismo que va en el texto del mensaje,
    atado a ese correo, de un solo uso y válido 7 días.
  - `/mi/agregar` solo pone en el campo un valor hexadecimal.
- **Sin migración** para este punto.

**Límite conocido:** si alguien abre `/mi/agregar?codigo=…` directo y sin
sesión, `proxy.ts` lo manda a `/entrar?volver=/mi/agregar` sin el código,
porque el proxy guarda solo el camino en `volver`. Hay que pegarlo a mano. El
enlace que arma Accesos no tiene este problema: ya va por `/entrar`.

### 2. Accesos: "[object Object]", tarjeta de un código viejo y revocar que no anduvo

**Causa (logs, 05-oct UTC):**
- **02:53** La administradora genera dos invitaciones para el mismo correo:
  03C y después 04D.
- **02:58–02:59** En el **mismo navegador** se crea y se abre la cuenta del
  inquilino. Las cookies de sesión son una sola por navegador, así que la
  pestaña de Accesos pasó a llamar a la base como inquilino, aunque seguía
  mostrando la pantalla de la administradora.
- **03:00** El inquilino acepta la invitación de 04D.
- **03:02:42** `crear_invitacion` → 400 **"Sin permiso para invitar"**, con
  el usuario del inquilino.
- **03:04:02 y 03:04:05** `revocar_invitacion` → 400 **"Sin permiso"**, dos
  veces, con el usuario del inquilino.
- **03:04:59** Vuelve a entrar la administradora: revocar (03:05:11) y
  generar (03:05:34) funcionan.

O sea: no fue una invitación pendiente duplicada, ni otra restricción, ni un
tiempo agotado. El error salió como "[object Object]" porque `supabase.rpc()`
devuelve `error` como **objeto plano** (postgrest-js 2.116), y el patrón
`e instanceof Error ? e.message : String(e)` lo convertía en texto así. La
tarjeta que quedó a la vista era la del código de 04D, generado antes: la
generación fallida no la limpiaba.

**Arreglo:**
- **`lib/errores.ts` → `mensajeDeError()`**: la regla única para mostrar
  errores, aplicada en los 13 lugares con el patrón de "[object Object]" y
  en los que mostraban `error.message` crudo (Cobros, CrearOrganizacion,
  Edificio nuevo, Primer edificio, Logo, Cargar saldos, Mis vehículos,
  Reportar pago y las cuatro vistas de Garita). Qué devuelve:
  - Los `raise exception` de nuestras funciones salen tal cual: ya están en
    español.
  - Los errores conocidos de Postgres salen con una frase fija en español.
  - Los de conexión dicen "No pudimos conectar. Reintente."
  - El resto, un texto genérico. El detalle va a la consola.
  - No se tocaron `FormularioEntrar.tsx`, que tiene sus propios textos de
    Auth, ni las comparaciones por mensaje de `CierreMes.tsx`.
- **La invitación nueva reemplaza a la pendiente** del mismo correo y la
  misma unidad (`20261005120000_crear_invitacion_reemplaza_pendiente.sql`,
  con rollback).
  - Dentro de `crear_invitacion`, antes del INSERT, se anulan las
    pendientes de la misma organización, correo, rol y alcance, igual que
    lo hace `revocar_invitacion` (`expira_en` en el pasado).
  - Todo va en la misma transacción: si el INSERT falla, la anterior sigue
    viva.
  - Accesos avisa: "El anterior para … quedó anulado".
- **La tarjeta del código** se limpia:
  - al generar (antes de pedir el código nuevo), así que también cuando la
    generación falla;
  - al cambiar la unidad;
  - al escribir otro correo.
- **Revocar** muestra "Revocando…" en el botón y después "Invitación
  revocada. Ese código ya no sirve." o "No se pudo revocar: <motivo>".
- **Aviso de cambio de cuenta** (`components/AvisoCambioDeCuenta.tsx`, en
  los layouts de `/admin/[orgId]` y `/mi/[unidadId]`).
  - Si la sesión del navegador ya no es la de la cuenta con la que se armó
    la página (otra cuenta abierta, o sesión cerrada desde otra pestaña),
    aparece abajo un aviso con el botón "Recargar".
  - No cambia permisos: la base ya rechazaba bien esas llamadas. Lo que
    faltaba era que se viera.

### 3. "La app me volvió a sacar de la sesión"

**El segundo caso (04-oct, ~23:07 de Venezuela) no fue lo mismo que el
primero.**
- **Entre 02:45 y 03:30 UTC:** ninguna respuesta 5xx de la API ni de Auth.
  La más lenta tardó 861 ms.
- **03:06:21** Hay un `logout` de la cuenta del inquilino, en el mismo
  navegador. Cerró la única sesión que había, y al recargar Accesos el
  proxy no encontró sesión y mandó a Entrar.
- **03:06:41** Se vuelve a entrar como inquilino.

Es el mismo mecanismo que el punto 2: dos cuentas en un navegador. Lo cubre
el aviso de cambio de cuenta. Para validar con dos cuentas, usar una ventana
privada o un navegador distinto para la segunda.

**El primero (04-oct, 21:52–21:54)** sí fue la base: la instancia gratuita,
en swap y con el CPU en IOwait (confirmado en el panel).
- Consultas de 15 a 59 s y `/auth/v1/user` con 504 y 500.
- `usuarioActual()` trataba ese error igual que "no hay sesión" y mandaba a
  /entrar, aunque la sesión seguía viva.
- Producción sigue en el plan gratuito hasta terminar las correcciones, así
  que el caso puede repetirse. El arreglo es que la app no lo confunda con
  un cierre de sesión.

**Arreglo:**
- **`usuarioActual()`** (`lib/supabase/cache.ts`) devuelve el usuario si
  hay sesión y `null` si no la hay (sin cookies, token inválido, 4xx de
  Auth). Si Auth no contesta (`AuthRetryableFetchError`: red, tiempo
  agotado, 500-504 y 520-530), **lanza `ErrorSinConexion`**
  (`lib/sin-conexion.ts`).
  - Los seis lugares que llamaban a `getUser()` por su cuenta pasan a usar
    `usuarioActual()`: `/admin`, `/mi`, `/garita`,
    `/garita/[edificioId]`, `/operador` y `/destino`.
- **`app/error.tsx`** (nuevo, para toda la app) reconoce ese error por su
  `digest` y muestra "No pudimos conectar. Reintente" con el botón
  "Reintentar", que vuelve a pedir la página con `retry()`.
  - Por qué el `digest`: en producción Next borra el mensaje de los errores
    de servidor, pero respeta un `digest` propio.
  - Se comprobó contra `next start`, con un navegador sin interfaz y una
    página de prueba temporal (ya borrada): la pantalla sale bien.
  - Cualquier otro error cae en la misma pantalla, con un texto genérico.
- **`/entrar` con la sesión válida sigue de largo** a `volver`, saneado con
  `rutaInterna()` y nunca de vuelta a /entrar, o a `/destino`.
  - Excepción: `?clave=nueva` (la sesión especial de recuperar la clave).
  - Si Auth no contesta, muestra el formulario.

**Revisión cruzada pendiente (toca autenticación).** Puntos a mirar:
- **Falla cerrado.** Con un error de conexión no se devuelve ningún
  usuario. Cambia la pantalla (reintentar en vez de Entrar), no quién pasa.
- **`proxy.ts` no cambió.** Si el token de acceso ya venció y el refresco
  falla por la caída, `getClaims()` sigue sin sesión y el proxy manda a
  /entrar. Ahí, con Auth caído, `/entrar` muestra el formulario. Este caso
  queda abierto.
- **Posible bucle /entrar ↔ ruta protegida.** Solo pasaría si el proxy y
  `getUser()` no coincidieran sobre si hay sesión. No se encontró un caso
  así, pero conviene revisarlo.
- **El aviso de cambio de cuenta** llama a `getSession()` en el navegador,
  que puede refrescar el token en paralelo con el proxy. Ya pasaba con
  cualquier cliente del navegador, y Supabase tolera el reuso del refresh
  token dentro de su intervalo.

### Estado

- **Código:** en `dev`, sin commit. `npm run build`, `npm run lint` y
  `npx tsc --noEmit` en verde (05-oct).
- **Migración `20261005120000`:** escrita, **sin aplicar**. Primero en
  pruebas, con la aprobación de Nicolás. Antes de aplicarla, el cuerpo
  actual de `crear_invitacion` era el mismo en las dos bases (md5 sin `\r`
  `f29847e7…`), y el rollback lo restaura exacto (verificado).
