/* Dates : le 9 décembre 2026 est « aujourd'hui » dans la maquette */
const TODAY = "2026-12-09", dt = (s) => new Date(s + "T12:00Z"), iso = (d) => d.toISOString().slice(0, 10);
const add = (s, n) => { const d = dt(s); d.setUTCDate(d.getUTCDate() + n); return iso(d); };
const addMonths = (s, n) => { const [y, m, d] = s.split("-").map(Number), last = new Date(Date.UTC(y, m - 1 + n + 1, 0)).getUTCDate();
  return iso(new Date(Date.UTC(y, m - 1 + n, Math.min(d, last), 12))); };
const diff = (a, b = TODAY) => Math.round((dt(a) - dt(b)) / 864e5), dow = (s) => (dt(s).getUTCDay() + 6) % 7;
const monday = (s) => add(s, -dow(s)), up = (s) => s[0].toUpperCase() + s.slice(1);
const fmt = (s, o) => new Intl.DateTimeFormat("fr-FR", { timeZone: "UTC", ...o }).format(dt(s));
const short = (s) => fmt(s, { weekday: "short", day: "numeric", month: "short" }), DAYS = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"];
const dueLabel = (d) => { const n = diff(d); return n < 0 ? `${-n} j de retard` : n === 0 ? "Aujourd'hui" : n === 1 ? "Demain"
  : n < 7 ? up(fmt(d, { weekday: "long" })) : "Le " + fmt(d, { day: "numeric", month: "short" }); };
const relative = (d) => { const n = diff(d); return { 0: "Aujourd'hui", 1: "Demain", "-1": "Hier" }[n] || (n > 0 ? `Dans ${n} jours` : `Il y a ${-n} jours`); };

/* Tâches (fictives) : genre once, sliding (régulièrement), fixed (certains jours), on_demand (quand il le faut) */
let tid = 0; const mk = (title, subj, kind, next, n = 1, unit = "weeks", o = {}) =>
  ({ id: tid++, title, subj, kind, next, anchor: next, n, unit, wd: [], com: [], instr: "", ...o });
let DOM = { "": "house", Piscine: "pool", Chat: "pets", "Clim du salon": "gear", Tondeuse: "gear", Voiture: "gear" };
const domOf = (t) => DOM[t.subj] || "plants", EQ = ["Piscine", "Clim du salon", "Tondeuse", "Voiture", "Chat"];
let TASKS = [
  mk("Sortir la poubelle jaune", "", "fixed", "2026-12-09", 2, "weeks", { time: "19 h", crit: true, wd: [2], instr: "Devant le portail, couvercle fermé.",
    com: [["Camille, 25 nov.", "Attention, ils passent plus tôt en ce moment."]] }),
  mk("Mettre du chlore", "Piscine", "sliding", "2026-12-07", 7, "days", { instr: "Deux galets dans le panier, pompe en marche." }),
  mk("Arroser", "Monstera", "sliding", "2026-12-09", 7, "days", { water: true }), mk("Arroser", "Basilic", "sliding", "2026-12-09", 2, "days", { water: true }),
  mk("Rendre la perceuse", "", "once", "2026-12-09"), mk("Pipette du chat", "Chat", "fixed", "2026-12-09", 1, "months"),
  mk("Nettoyer le filtre", "Clim du salon", "fixed", "2026-12-10", 1, "months"), mk("Arroser", "Ficus", "sliding", "2026-12-11", 9, "days", { water: true }),
  mk("Brumiser", "Monstera", "sliding", "2026-12-11", 14, "days"), mk("Tondre la pelouse", "", "sliding", "2026-12-12", 2, "weeks"),
  mk("Laver les vitres", "", "once", "2026-12-12"), mk("Arroser", "Orchidée", "sliding", "2026-12-14", 10, "days", { water: true }),
  mk("Sortir la poubelle verte", "", "fixed", "2026-12-14", 1, "weeks", { wd: [0], time: "19 h" }), mk("Laver le filtre", "Piscine", "fixed", "2026-12-15", 1, "weeks", { wd: [1] }),
  mk("Contrôle technique", "Voiture", "once", "2026-12-22", 1, "weeks", { crit: true }), mk("Vider le déshumidificateur", "", "on_demand", null),
  mk("Détartrer la cafetière", "", "on_demand", null)
];
let LOG = [[1, "2026-11-30", "done", "Alex"], [0, "2026-11-25", "done", "Camille"], [3, "2026-12-07", "done", "Camille"], [3, "2026-12-05", "done", "Alex"], [12, "2026-12-07", "done", "Alex"],
  [13, "2026-12-08", "done", "Camille"], [2, "2026-12-02", "done", "Alex"], [13, "2026-12-01", "missed", ""], [12, "2026-11-30", "done", "Alex"], [9, "2026-11-28", "done", "Camille"], [15, "2026-11-20", "done", "Alex"]]
  .map(([t, d, k, who]) => ({ t: TASKS[t], d, k, who }));
function step(t, from) {
  if (t.unit === "days") return add(from, t.n); if (t.unit === "months") return addMonths(from, t.n); if (t.unit === "years") return addMonths(from, 12 * t.n);
  if (t.kind !== "fixed" || !t.wd.length) return add(from, 7 * t.n);
  for (let i = 1; i <= 14 * t.n + 7; i++) { const d = add(from, i); if (t.wd.includes(dow(d)) && (diff(monday(d), monday(t.anchor)) / 7) % t.n === 0) return d; }
  return add(from, 7 * t.n);
}
function finish(t) {
  const log = { t, d: TODAY, k: "done", who: "Toi", prev: t.next }; LOG.unshift(log);
  if (t.kind === "once") t.next = null; else if (t.kind === "sliding") t.next = step(t, TODAY);
  else if (t.kind === "fixed") { let d = t.next; do d = step(t, d); while (d <= TODAY); t.next = d; }
  return log;
}
const undoLogs = (logs) => logs.forEach((l) => { l.t.next = l.prev; LOG = LOG.filter((x) => x !== l); });
const full = (t) => t.water ? `Arroser ${{ Ficus: "le ficus", Monstera: "le monstera", Bougainvillier: "le bougainvillier", Basilic: "le basilic", "Orchidée": "l'orchidée" }[t.subj] || t.subj}` : t.title;
const UN = { days: ["jour", "jours"], weeks: ["semaine", "semaines"], months: ["mois", "mois"], years: ["an", "ans"] };
function rhythm(t) {
  if (t.kind === "once") return "Une fois"; if (t.kind === "on_demand") return "Quand il le faut";
  const base = t.n === 1 ? `Chaque ${UN[t.unit][0]}` : `${t.unit === "weeks" ? "Toutes" : "Tous"} les ${t.n} ${UN[t.unit][1]}`;
  return base + (t.kind === "fixed" && t.unit === "weeks" && t.wd.length ? ", le " + [...t.wd].sort().map((d) => DAYS[d]).join(", ") : "");
}
/* Ce qu'il y a chaque jour : retard, à faire, prévu, probable (compté depuis la dernière fois), fait, manqué */
function entries(from, to) {
  const m = {}, put = (d, e) => { if (d >= from && d <= to) (m[d] ||= []).push(e); };
  TASKS.forEach((t) => {
    let d = t.next, i = 0; if (!d) return;
    while (d <= to && i < 90) { put(d, { t, kind: d < TODAY ? "late" : d === TODAY ? "due" : i && t.kind === "sliding" ? "probable" : "planned" });
      if (t.kind === "once") break; d = step(t, t.kind === "sliding" && d < TODAY ? TODAY : d); i++; }
  });
  LOG.forEach((l) => put(l.d, { t: l.t, kind: l.k, log: l })); return m;
}
const ORD = ["late", "due", "planned", "probable", "missed", "done"];
function chips(list = [], split) {
  const g = new Map(); list.forEach((e) => { const k = e.t.water && !split ? "w" + e.kind : e; if (!g.has(k)) g.set(k, []); g.get(k).push(e); });
  return [...g.values()].map((l) => ({ kind: l[0].kind, dom: domOf(l[0].t), label: !l[0].t.water ? l[0].t.title : split ? l[0].t.subj : l.length > 1 ? `Arroser ${l.length}` : full(l[0].t) }))
    .sort((a, b) => ORD.indexOf(a.kind) - ORD.indexOf(b.kind));
}
/* Ce qui est à faire : en retard, puis aujourd'hui ; les arrosages ensemble */
const PAL = ["yellow", "blue", "lilac"];
function items() {
  const l = TASKS.filter((t) => t.next && t.next <= TODAY).sort((a, b) => a.next < b.next ? -1 : a.next > b.next ? 1 : !!b.crit - !!a.crit);
  const w = l.filter((t) => t.water && t.next === TODAY), out = []; let seen = false;
  l.forEach((t) => { if (w.length > 1 && w.includes(t)) { if (seen) return; seen = true;
    out.push({ key: "w", title: `Arroser ${w.length} plantes`, sub: w.map((x) => x.subj).join(" et "), tasks: w, dom: "plants", when: "Aujourd'hui" }); }
  else out.push({ key: "t" + t.id, title: full(t), sub: [t.water ? "" : t.subj, rhythm(t)].filter(Boolean).join(", "), tasks: [t], dom: domOf(t),
    late: t.next < TODAY, when: t.next < TODAY ? dueLabel(t.next) : t.time ? `Ce soir, ${t.time}` : "Aujourd'hui", crit: t.crit }); });
  return out;
}
/* Dessins : un dictionnaire, et un motif calculé pour le reste */
const hash = (s) => { let h = 7; for (const c of s) h = (h * 31 + c.charCodeAt(0)) >>> 0; return h; };
const KNOWN = [[/poubelle|tri\b|verre/i, "bin"], [/piscine|chlore/i, "pool"], [/chat|croquette/i, "cat"], [/arros|brumis|plante|rempot|tailler|engrais/i, "plant"], [/course|achet/i, "courses"], [/filtre|répar|vidang|contrôle/i, "equip"]];
const color = (s) => PAL[hash(s) % 3];
function pic(s) {
  const k = KNOWN.find(([r]) => r.test(s)); if (k) return SH[k[1]];
  const h = hash(s), L = [
    () => [92, 66, 40, 16].map((r, i) => `<circle class="${i % 2 ? "i2" : "i1"}" cx="100" cy="100" r="${r}"/>`).join(""),
    () => { let o = ""; for (let i = 0; i < 9; i++) { const x = i % 3 * 66, y = Math.floor(i / 3) * 66, q = (h >> i) & 3;
      o += `<path class="${(h >> (i + 5)) & 1 ? "i1" : "i2"}" d="${[`M${x} ${y}h64a64 64 0 0 1-64 64z`, `M${x + 64} ${y}v64a64 64 0 0 1-64-64z`, `M${x + 64} ${y + 64}h-64a64 64 0 0 1 64-64z`, `M${x} ${y + 64}v-64a64 64 0 0 1 64 64z`][q]}"/>`; } return o; },
    () => `<circle class="i1" cx="100" cy="100" r="88"/>` + [50, 83, 116, 149].map((y) => `<path class="l2" d="M16 ${y}q21-24 42 0t42 0 42 0 42 0"/>`).join(""),
    () => [0, 1, 2, 3].map((i) => `<path class="${i % 2 ? "i2" : "i1"}" d="M${10 + i * 46} ${150 - i * 42}h42v${40 + i * 42}h-42z"/>`).join("")];
  return L[h % L.length]();
}
