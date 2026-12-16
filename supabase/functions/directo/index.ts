// Función `directo` (Supabase Edge Function, Deno).
// La lanza el temporizador cada minuto. Solo consulta API-Football cuando hay partidos en juego
// y respeta un intervalo mínimo y un tope diario para no pasarse del plan gratis (100/día).
import { createClient } from "jsr:@supabase/supabase-js@2";

const API = "https://v3.football.api-sports.io";
const KEY = Deno.env.get("APIFOOTBALL_KEY")!;
const MIN_GAP_S = Number(Deno.env.get("MIN_GAP_SECONDS") ?? "330"); // 5,5 min → ~90 consultas en 8 h
const DAILY_MAX = Number(Deno.env.get("DAILY_MAX") ?? "95");
const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

const LIVE = new Set(["1H", "HT", "2H", "ET", "BT", "P", "LIVE", "INT"]);
const FINAL = new Set(["FT", "AET", "PEN"]);
const OFF = new Set(["PST", "CANC", "ABD", "SUSP", "AWD", "WO"]);

const madrid = (d: Date) => d.toLocaleDateString("sv-SE", { timeZone: "Europe/Madrid" });

async function api(path: string) {
  const r = await fetch(API + path, { headers: { "x-apisports-key": KEY } });
  if (!r.ok) throw new Error(`API ${r.status}`);
  const j = await r.json();
  if (j.errors && Object.keys(j.errors).length) throw new Error(JSON.stringify(j.errors));
  return j.response as any[];
}

function fila(f: any) {
  const s = f.fixture.status.short as string;
  return {
    id: f.fixture.id,
    inicio: f.fixture.date,
    liga: f.league.name,
    local: f.teams.home.name,
    visitante: f.teams.away.name,
    goles_local: f.goals?.home ?? null,
    goles_visitante: f.goals?.away ?? null,
    estado: LIVE.has(s) ? "l" : FINAL.has(s) ? "f" : OFF.has(s) ? "x" : "p",
    minuto: f.fixture.status.elapsed ?? null,
    actualizado: new Date().toISOString(),
  };
}

Deno.serve(async () => {
  const ahora = new Date();
  const hoy = madrid(ahora);
  const { data: meta } = await sb.from("directo_meta").select("*").eq("id", 1).single();
  let llamadas = meta?.dia === hoy ? meta.llamadas : 0;
  let ultima = meta?.ultima ? new Date(meta.ultima) : null;
  const log: string[] = [];

  try {
    // 1) Una vez al día: calendario de hoy y mañana (solo España)
    if (meta?.dia !== hoy && llamadas + 2 <= DAILY_MAX) {
      for (const d of [hoy, madrid(new Date(+ahora + 864e5))]) {
        const fx = (await api(`/fixtures?date=${d}&timezone=Europe/Madrid`)).filter((f) => f.league.country === "Spain");
        llamadas++;
        if (fx.length) await sb.from("directo").upsert(fx.map(fila), { onConflict: "id" });
        log.push(`calendario ${d}: ${fx.length}`);
      }
      await sb.from("directo_meta").update({ dia: hoy, llamadas }).eq("id", 1);
    }

    // 2) Partidos que deberían estar en juego ahora
    const desde = new Date(+ahora - 4 * 3600e3).toISOString();
    const { data: vivos } = await sb.from("directo").select("id").in("estado", ["p", "l"])
      .lte("inicio", ahora.toISOString()).gte("inicio", desde).limit(20);
    if (!vivos?.length) return res({ ok: true, accion: "nada que seguir", llamadas, log });

    if (ultima && (+ahora - +ultima) / 1000 < MIN_GAP_S) return res({ ok: true, accion: "esperando", llamadas, log });
    if (llamadas + 1 > DAILY_MAX) return res({ ok: true, accion: "tope diario", llamadas, log });

    const fx = await api(`/fixtures?ids=${vivos.map((v) => v.id).join("-")}&timezone=Europe/Madrid`);
    llamadas++;
    if (fx.length) await sb.from("directo").upsert(fx.map(fila), { onConflict: "id" });
    await sb.from("directo_meta").update({ dia: hoy, llamadas, ultima: ahora.toISOString() }).eq("id", 1);
    log.push(`actualizados ${fx.length}`);
    return res({ ok: true, accion: "actualizado", llamadas, log });
  } catch (e) {
    return res({ ok: false, error: String(e), llamadas, log }, 500);
  }
});

const res = (b: unknown, status = 200) =>
  new Response(JSON.stringify(b), { status, headers: { "Content-Type": "application/json" } });
