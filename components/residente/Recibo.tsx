"use client";

import { useState } from "react";
import { Card } from "@/components/ui";
import { bs, formatoFecha, nf, usd } from "@/lib/formato";
import { favorQueQueda, lineasDeAtrasos, lineasDeCargos, tieneMulta } from "@/lib/recibo-papel";
import { bolivaresExactos } from "@/lib/residente/monto-exacto";
import type { RegistroRecibo } from "@/lib/residente/tipos";
import { leerDeudaMeses, lineaMesPendiente } from "@/lib/reparto";
import type { APagarHoy } from "@/lib/residente/a-pagar";
import type { Database, Json } from "@/types/supabase";

type Unidad = Database["public"]["Functions"]["mis_unidades"]["Returns"][number];

/** Portado de Recibo() en residente.html:725-862. */
export function Recibo({
  unidad,
  recibo,
  falla,
  soloUsd = false,
  hoy = null,
}: {
  unidad: Unidad;
  recibo: RegistroRecibo | null;
  falla: string | null;
  /** La organización cobra solo en dólares (ronda 7, bloque 4): sin bolívares. */
  soloUsd?: boolean;
  /** Lo que se debe hoy (ronda 9, A1). null = sin dato: se usa el total del recibo. */
  hoy?: APagarHoy | null;
}) {
  // Este estado va arriba de todo: un hook detrás de un return solo se
  // ejecuta a veces, y React tumba la pantalla entera cuando la cuenta le
  // cambia entre un dibujado y otro.
  const [abierto, setAbierto] = useState(false);

  if (falla) {
    return (
      <Card>
        <div style={{ color: "var(--rojo)", fontSize: 14, lineHeight: 1.6 }}>
          No se pudo traer su recibo. Muéstrele este mensaje a su administración:
          <div
            className="mono"
            style={{ marginTop: 8, fontSize: 12.5, color: "var(--tinta-2)", background: "var(--fondo)", padding: 10, borderRadius: 8 }}
          >
            {falla}
          </div>
        </div>
      </Card>
    );
  }

  if (!recibo) {
    return (
      <Card>
        <div style={{ color: "var(--tinta-2)", fontSize: 14, lineHeight: 1.6 }}>
          {unidad.recibo_numero ? (
            <>
              Su recibo <b className="mono">{unidad.recibo_numero}</b> de {unidad.recibo_periodo} existe, pero
              esta pantalla no logró traer el detalle. Avísele a su administración.
            </>
          ) : (
            <>
              Todavía no hay ningún recibo emitido para esta unidad. Aparece aquí en cuanto su administración
              cierre el mes.
            </>
          )}
        </div>
      </Card>
    );
  }

  const tasaViva = Number(recibo.tasaHoy?.valor) > 0;
  const tasaCandidata = tasaViva ? Number(recibo.tasaHoy!.valor) : Number(recibo.tasa_bcv);
  const tasaMostrada = tasaCandidata > 0 ? tasaCandidata : null;
  // Ronda 4 (caso 51): un recibo en 0 porque el saldo a favor cubrió todo
  // termina en lo que le queda a favor, no en "Total $ 0,00".
  const favor = favorQueQueda(recibo);
  // Ronda 9 (A1, caso 97): el recibo queda como se emitió, pero lo que se
  // paga hoy cuenta los pagos confirmados después.
  const debeHoy = hoy ? hoy.monto : favor > 0 ? 0 : Number(recibo.total);
  const cambioDesdeElRecibo = hoy !== null && favor === 0 && Math.abs(debeHoy - Number(recibo.total)) >= 0.005;

  const fila = (etiqueta: string, valor: number, fuerte = false, clave = etiqueta) => (
    <div
      key={clave}
      style={{
        display: "flex",
        justifyContent: "space-between",
        gap: 12,
        padding: "9px 0",
        borderBottom: "1px solid var(--linea)",
        fontWeight: fuerte ? 700 : 400,
      }}
    >
      <span style={{ color: fuerte ? "var(--tinta)" : "var(--tinta-2)" }}>{etiqueta}</span>
      <span className="mono">{usd(valor)}</span>
    </div>
  );

  return (
    <Card>
      <div
        style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: 12, marginBottom: 12, flexWrap: "wrap" }}
      >
        <div>
          <div style={{ fontSize: 12, color: "var(--tenue)" }}>Recibo</div>
          <div className="mono" style={{ fontSize: 16, fontWeight: 600 }}>
            {recibo.numero}
          </div>
        </div>
        {/* Se usa la tasa viva. Solo si la base no la dio se cae a la del
            recibo, y entonces se dice de cuándo es (index.html:1368-1384). */}
        {debeHoy > 0 ? (
          tasaMostrada !== null && !soloUsd ? (
            <div style={{ textAlign: "right" }}>
              <div style={{ fontSize: 12, color: "var(--tenue)" }}>Si paga hoy</div>
              <div className="mono" style={{ fontSize: 15, fontWeight: 600 }}>
                {/* Mismo redondeo que "Reportar un pago" (hacia arriba al céntimo). */}
                {bs(bolivaresExactos(debeHoy, tasaMostrada))}
              </div>
              <div style={{ fontSize: 11, color: "var(--tenue)" }}>
                {cambioDesdeElRecibo && <>debe hoy {usd(debeHoy)} · </>}
                tasa {nf(2).format(tasaMostrada)}
                {tasaViva ? " de hoy" : " del recibo"}
              </div>
            </div>
          ) : soloUsd && cambioDesdeElRecibo ? (
            <div style={{ textAlign: "right" }}>
              <div style={{ fontSize: 12, color: "var(--tenue)" }}>Debe hoy</div>
              <div className="mono" style={{ fontSize: 15, fontWeight: 600 }}>{usd(debeHoy)}</div>
            </div>
          ) : null
        ) : (
          hoy !== null &&
          favor === 0 && (
            <div style={{ textAlign: "right" }}>
              <div style={{ fontSize: 12, color: "var(--tenue)" }}>Hoy</div>
              <div style={{ fontSize: 15, fontWeight: 700, color: debeHoy < 0 ? "var(--a-favor)" : "var(--tinta)" }}>
                {debeHoy < 0 ? <span className="mono">A favor {usd(-debeHoy)}</span> : "Está al día"}
              </div>
              <div style={{ fontSize: 11, color: "var(--tenue)" }}>no tiene que pagar</div>
            </div>
          )
        )}
      </div>

      {recibo.conceptos.map((l) => fila(l.nombre, l.monto))}
      {lineasDeCargos(recibo).map((l, i) => fila(l.etiqueta, l.monto, false, `cargo-${i}`))}
      {Number(recibo.anterior) > 0 && fila("Saldo del mes anterior", recibo.anterior)}
      {/* Cambio 2 (ING3): de qué meses es ese saldo, como quedó al cerrar. */}
      {Number(recibo.anterior) > 0 &&
        (leerDeudaMeses(recibo.deuda_meses as Json) ?? []).map((x) => (
          <div key={`${x.anio ?? "a"}-${x.mes ?? ""}`} style={{ fontSize: 12.5, color: "var(--tinta-2)", padding: "4px 0 4px 10px" }}>
            {lineaMesPendiente(x)}
          </div>
        ))}
      {/* Caso 127: honorarios y servicio de meses anteriores, en su renglón. */}
      {lineasDeAtrasos(recibo).map((l) => fila(l.etiqueta, l.monto, false, `atraso-${l.etiqueta}`))}
      {Number(recibo.a_favor) > 0 && fila("A su favor", -recibo.a_favor)}
      {Number(recibo.mora) > 0 && fila("Intereses de mora", recibo.mora)}
      {Number(recibo.mora) > 0 && tieneMulta(recibo) && (
        <div style={{ fontSize: 12, color: "var(--tenue)", paddingBottom: 6 }}>Las multas no generan mora.</div>
      )}
      {favor > 0 ? (
        <>
          <div style={{ display: "flex", justifyContent: "space-between", gap: 12, padding: "9px 0 2px", fontWeight: 700, color: "var(--a-favor)" }}>
            <span>Saldo a favor</span>
            <span className="mono">{usd(favor)}</span>
          </div>
          <div style={{ fontSize: 13.5, color: "var(--a-favor)", fontWeight: 600, paddingBottom: 9, borderBottom: "1px solid var(--linea)" }}>
            Este mes no tiene que pagar
          </div>
        </>
      ) : (
        fila("Total del recibo", recibo.total, true)
      )}

      {/* Ronda 9 (A1): el recibo es del día en que se emitió; si después se
          confirmaron pagos, se dice qué queda hoy. */}
      {cambioDesdeElRecibo && hoy && (
        <div
          style={{
            marginTop: 12,
            padding: "10px 12px",
            borderRadius: 9,
            background: "var(--fondo)",
            border: "1px solid var(--linea)",
            fontSize: 13,
            lineHeight: 1.55,
          }}
        >
          {hoy.confirmadosDespues > 0 && (
            <>
              Después de este recibo, su administración confirmó pagos por{" "}
              <b className="mono">{usd(hoy.confirmadosDespues)}</b>.{" "}
            </>
          )}
          {debeHoy > 0 ? (
            <>
              Hoy debe <b className="mono">{usd(debeHoy)}</b>.
            </>
          ) : debeHoy < 0 ? (
            <b style={{ color: "var(--a-favor)" }}>Hoy no debe nada: tiene {usd(-debeHoy)} a favor.</b>
          ) : (
            <b>Hoy está al día: no tiene que pagar.</b>
          )}
        </div>
      )}
      {hoy && hoy.enRevision > 0 && (
        <div style={{ marginTop: 10, fontSize: 13, color: "var(--ambar)", fontWeight: 600, lineHeight: 1.5 }}>
          Tiene {usd(hoy.enRevision)} en pagos reportados que su administración todavía no confirma. Si ya pagó, no
          vuelva a pagar: se descuentan cuando los confirme.
        </div>
      )}

      {recibo.vence_el && favor === 0 && debeHoy > 0 && (
        <div
          style={{ marginTop: 12, padding: "10px 12px", borderRadius: 9, background: "var(--ambar-bg)", color: "var(--ambar)", fontSize: 13, fontWeight: 600 }}
        >
          Vence el {formatoFecha(recibo.vence_el)}
        </div>
      )}

      {/* En qué se fue la plata. Es lo primero que pregunta cualquiera que
          recibe un recibo de condominio. */}
      {recibo.detalle.length > 0 && (
        <div style={{ marginTop: 16, borderTop: "1px solid var(--linea)", paddingTop: 14 }}>
          <button
            type="button"
            onClick={() => setAbierto(!abierto)}
            style={{ background: "none", border: "none", padding: 0, cursor: "pointer", color: "var(--tinta)", fontSize: 14, fontWeight: 600, fontFamily: "inherit" }}
          >
            {abierto ? "Ocultar" : "Ver"} en qué se gastó este mes
          </button>

          {abierto && (
            <div style={{ marginTop: 12 }}>
              <div style={{ fontSize: 12.5, color: "var(--tenue)", lineHeight: 1.6, marginBottom: 12 }}>
                Su alícuota es {nf(4).format(recibo.alicuota)} %. La columna de la derecha es la parte que le
                toca de cada gasto.
              </div>
              {recibo.detalle.map((cat, i) => (
                <div key={i} style={{ marginBottom: 14 }}>
                  <div style={{ fontSize: 11.5, textTransform: "uppercase", letterSpacing: ".07em", color: "var(--tenue)", fontWeight: 700, marginBottom: 6 }}>
                    {cat.categoria}
                  </div>
                  {(cat.lineas || []).map((l, j) => (
                    <div
                      key={j}
                      style={{ display: "flex", justifyContent: "space-between", gap: 12, padding: "7px 0", borderBottom: "1px solid var(--linea)", fontSize: 13.5 }}
                    >
                      <span style={{ color: "var(--tinta-2)", flex: 1, minWidth: 0 }}>
                        {l.concepto}
                        {l.referencia && <span style={{ color: "var(--tenue)", fontSize: 12 }}> · {l.referencia}</span>}
                      </span>
                      <span className="mono" style={{ color: "var(--tenue)", fontSize: 12.5, whiteSpace: "nowrap" }}>
                        {usd(l.monto)}
                      </span>
                      <span className="mono" style={{ fontWeight: 600, whiteSpace: "nowrap" }}>
                        {usd(l.parte)}
                      </span>
                    </div>
                  ))}
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      <div style={{ marginTop: 16 }}>
        {/* Ronda 4 (caso 53): una dirección propia en la misma pestaña, con
            «Volver». Antes, una ventana en blanco sin salida. Es un enlace
            común y no <Link>: la ruta devuelve un documento entero, no una
            página del portal. */}
        <a href={`/mi/${unidad.unidad_id}/recibo/papel`} className="btn btn-secundario" style={{ width: "100%", textDecoration: "none" }}>
          Descargar o imprimir mi recibo
        </a>
        <div style={{ fontSize: 12, color: "var(--tenue)", marginTop: 6, lineHeight: 1.5 }}>
          Se abre listo para imprimir. En el mismo cuadro puede elegir «Guardar como PDF», y con «Volver»
          regresa aquí.
        </div>
      </div>

      {!soloUsd && (
      <p style={{ fontSize: 12.5, color: "var(--tenue)", lineHeight: 1.6, marginBottom: 0, marginTop: 14 }}>
        El monto en bolívares es referencial y cambia todos los días: su cuota está en dólares y se
        convierte con la tasa del Banco Central del día en que usted pague. Si paga mañana, el monto
        en bolívares será otro.
      </p>
      )}
    </Card>
  );
}
