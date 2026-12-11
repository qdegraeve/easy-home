/* Volets : jour, retards, fiche de tâche, formulaire, ajout */
const opts = (l, v) => l.map(([k, n]) => `<option value="${esc(k)}" ${k === v ? "selected" : ""}>${esc(n)}</option>`).join("");
const SUG = { house: [["Sortir les poubelles", "fixed", 1, "weeks"], ["Faire la poussière", "sliding", 2, "weeks"], ["Laver les vitres", "sliding", 3, "months"], ["Vider le lave-vaisselle", "on_demand"]],
  plants: [["Engrais", "sliding", 1, "months"], ["Tailler", "sliding", 6, "months"], ["Rempoter", "sliding", 2, "years"]], gear: [["Nettoyer le filtre", "sliding", 1, "months"], ["Révision", "fixed", 1, "years"]], pool: [["Mettre du chlore", "sliding", 7, "days"], ["Vérifier le pH", "sliding", 1, "weeks"]], pets: [["Vétérinaire", "fixed", 1, "years"], ["Vermifuge", "fixed", 3, "months"]] };
const sugs = (subj) => SUG[DOM[subj] || "plants"].map((s, i) => `<button type="button" class="sug" data-sug="${i}">${s[0]}</button>`).join("");
function formHtml(o) {
  const t = o.id !== undefined ? TASKS.find((x) => x.id === o.id) : { title: "", subj: o.subj || "", kind: "once", next: o.on || TODAY, n: 1, unit: "weeks", wd: [], instr: "" };
  const kinds = [["once", "Une fois"], ["sliding", "Régulièrement"], ["fixed", "Certains jours"], ["on_demand", "Quand il le faut"]];
  const times = [["", "Aucun"]]; for (let h = 6; h <= 22; h++) times.push([`${h} h`, `${h} h`], ...(h < 22 ? [[`${h} h 30`, `${h} h 30`]] : []));
  return `<div class="pg fm"><form data-sub="task" novalidate autocomplete="off"><div class="ti"><h2>${t.id === undefined ? "Nouvelle tâche" : "Modifier la tâche"}</h2><button type="button" class="x" data-close aria-label="Fermer">✕</button></div>
    <div class="fr"><label for="f-t">Tâche</label><div class="fld"><input id="f-t" name="title" maxlength="100" placeholder="Ex. Sortir la poubelle jaune" value="${esc(t.title)}"><p class="err" role="alert" hidden>Donne un nom à la tâche.</p>${t.id === undefined ? `<div class="chs sugs" style="margin-top:10px">${sugs(t.subj)}</div>` : ""}</div></div>
    <div class="fr"><label for="f-s">Pour</label><select id="f-s" name="subj"><option value="">La maison</option><optgroup label="Équipements">${opts(EQ.map((x) => [x, x]), t.subj)}</optgroup><optgroup label="Plantes">${opts(PL.map((x) => [x.n, x.n]), t.subj)}</optgroup></select></div>
    <div class="fr" role="radiogroup" aria-label="Quand ?"><span class="lb">Quand ?</span><div><div class="chs">${kinds.map(([k, n]) => `<label><input type="radio" name="kind" value="${k}" ${k === t.kind ? "checked" : ""}>${n}</label>`).join("")}</div><p class="hp kh"></p></div></div>
    <div class="fr dated"><label for="f-d" class="dl">Date</label><div><input id="f-d" type="date" name="on" value="${t.next || TODAY}"><p class="err de" role="alert" hidden>Choisis une date.</p></div></div>
    <div class="fr rep"><span class="lb">Tous les</span><div class="ev"><input type="number" name="n" min="1" value="${t.n}" aria-label="Nombre" inputmode="numeric"><select name="unit" aria-label="Unité">${opts([["days", "jours"], ["weeks", "semaines"], ["months", "mois"], ["years", "ans"]], t.unit)}</select></div></div>
    <div class="fx"><div class="fr wks" role="group" aria-label="Jours de la semaine"><span class="lb">Le</span><div><div class="chs wd">${DAYS.map((x, i) => `<label><input type="checkbox" name="wd" value="${i}" aria-label="${x}" ${t.wd.includes(i) ? "checked" : ""}>${x[0].toUpperCase()}</label>`).join("")}</div><p class="hp">Aucun jour coché : le jour de la date.</p></div></div></div>
    <p class="nx rep" aria-live="polite"></p>
    <div class="fr dated"><label for="f-r">Rappel</label><select id="f-r" class="rem" name="time">${opts(times, t.time || "")}</select></div>
    <div class="fr dated"><span class="lb">Importance</span><label class="crit"><input type="checkbox" name="crit" ${t.crit ? "checked" : ""}><span><b>À ne pas rater</b>En rouge, en tête de liste. Manquée dès le lendemain.</span></label></div>
    <div class="fr"><label for="f-i">Comment faire</label><textarea id="f-i" name="instr" rows="3" placeholder="Ex. Devant le portail, couvercle fermé.">${esc(t.instr)}</textarea></div>
    <div class="sv"><button type="button" class="btn o" data-close>Annuler</button><button class="btn">${t.id === undefined ? "Ajouter la tâche" : "Enregistrer"}</button></div></form><div class="pv" aria-hidden="true"></div></div>`;
}
function readForm() { const f = $(".fm form"), d = new FormData(f); return { title: d.get("title").trim(), subj: d.get("subj"), kind: d.get("kind"), next: d.get("kind") === "on_demand" ? null : d.get("on"), anchor: d.get("on"), n: Math.max(1, +d.get("n") || 1), unit: d.get("unit"), wd: d.getAll("wd").map(Number), time: d.get("time"), crit: !!d.get("crit"), instr: d.get("instr") }; }
function updateForm() {
  const f = $(".fm form"); if (!f) return; if (f.kind.value === "fixed" && f.unit.value === "days") f.unit.value = "weeks"; const t = readForm(), pv = $(".pv"), name = t.title || "Ta tâche";
  $(".kh").textContent = { once: "", sliding: "Compté à partir de la dernière fois où c'est fait.", fixed: "À dates fixes, même si c'est fait en retard.", on_demand: "Pas de date : tu notes quand tu le fais." }[t.kind];
  $(".dl").textContent = t.kind === "once" ? "Date" : "Prochaine fois le"; let d = t.next; const ok = d && d >= "2000"; if (ok && t.kind === "fixed" && t.unit === "weeks" && t.wd.length && !t.wd.includes(dow(d))) d = step(t, d);
  $(".nx").textContent = !ok ? "Choisis une date pour voir les prochaines fois." : t.kind === "sliding" ? `Prochaines fois, si c'est fait à temps : ${short(d)}, ${short(step(t, d))}` : `Prochaines fois : ${short(d)}, ${short(step(t, d))}, ${short(step(t, step(t, d)))}`;
  pv.className = "pv dots " + color(name); pv.innerHTML = `<p class="w">${t.kind === "on_demand" ? "Quand il le faut" : ok ? dueLabel(d) : ""}${t.time && t.next ? `, ${t.time}` : ""}</p><h3 lang="fr">${esc(name)}</h3>${raw(pic(name))}`;
}
function taskHtml(id) {
  const t = TASKS.find((x) => x.id === id); if (!t) return ""; const key = items().find((x) => x.tasks.includes(t)), done = LOG.find((l) => l.t === t && l.d === TODAY), last = LOG.filter((l) => l.t === t), n = full(t);
  return `<div class="pg"><div class="bh ${color(n)}"><button class="x" data-close aria-label="Fermer">✕</button><h2 lang="fr">${esc(n)}</h2><p>${esc([t.subj || "La maison", rhythm(t).toLowerCase()].join(", "))}</p>${raw(pic(n))}</div><div class="tb"><div class="tg"><div>
    <div class="when2">${done ? `<p><b>✓ Fait aujourd'hui</b></p><div class="go2"><button class="btn o" data-undo="${LOG.indexOf(done)}">Annuler</button></div>` : ""}${t.next ? `<p>${done ? "Prochaine fois : " : ""}<b class="${t.next < TODAY ? "lt" : ""}">${dueLabel(t.next)}${t.time ? ", " + t.time : ""}</b>${t.crit ? " (à ne pas rater)" : ""}</p>` : ""}
      ${!done && (t.next || t.kind === "on_demand") ? `<div class="go2"><button class="btn" data-one="${t.id}">✓ C'est fait</button>${t.next && t.next <= TODAY ? `<button class="btn o" data-later="${t.id}">Reporter à demain</button>` : ""}</div>` : ""}${t.time ? `<p>Rappel à ${t.time}</p>` : ""}${last.length ? `<p>Dernière fois : ${fmt(last[0].d, { day: "numeric", month: "long" })}</p>` : ""}</div>
    <section class="grp"><h3>Comment faire</h3>${t.instr ? `<p>${esc(t.instr)}</p>` : `<button class="lk" data-form='{"id":${t.id}}'>Ajouter des consignes</button>`}</section>
    <section class="grp"><h3>Photos</h3>${photosHtml("t" + t.id)}</section><section class="grp"><h3>À acheter pour cette tâche</h3><form class="addf" data-sub="tshop"><input class="sin" aria-label="Article" value="${esc(t.title)}"><button class="btn o">Ajouter</button></form></section></div>
    <div><section class="grp"><h3>Commentaires</h3>${comHtml("t" + t.id)}</section>${grp("Les dernières fois", last.slice(0, 5).map((l) => `<div class="rw" style="min-height:50px"><span class="go" style="flex:1">${up(short(l.d))}</span><b>${l.k === "done" ? `Fait, ${l.who === "Toi" ? "toi" : l.who}` : '<span class="lt">Manqué</span>'}</b></div>`))}
    <div class="go2" style="display:flex;gap:10px"><button class="btn o" data-form='{"id":${t.id}}'>Modifier</button><button class="btn o" data-del="${t.id}">Supprimer</button></div></div></div></div></div>`;
}

VOLETS.form = { form: true, html: formHtml, after: () => updateForm() };
VOLETS.task = { html: (o) => taskHtml(o.id) };
VOLETS.day = { side: true, html: (o) => side(dayTitle(o.d), dayBody(o.d), relative(o.d)) };
VOLETS.late = { side: true, html: () => side("En retard", items().filter((x) => x.late).map(itemRow).join("") || "<p>Plus rien en retard.</p>") };
VOLETS.add = { side: true, html: () => side("Que veux-tu ajouter ?", `<div class="adds"><button class="yellow" data-form="{}">Une tâche<small>Poubelles, ménage, entretien</small></button>${RUB.filter((r) => r.ajout).map((r) => `<button class="${r.c}" ${r.ajout[2]}>${r.ajout[0]}<small>${r.ajout[1]}</small></button>`).join("")}</div>`) };
const taskOf = (v) => TASKS.find((t) => t.id === +v);
Object.assign(ACT, {
  o: go, done: (v, b) => complete(v, b.dataset.from), undo: (v) => { settle(); undoLogs([LOG[v]]); refresh(); }, postpone: (v) => { const it = items().find((x) => x.key === v); if (it) later(it.tasks); },
  one: (v) => { settle(); const log = finish(taskOf(v)); refresh(); toast("C'est noté", () => undoLogs([log])); }, ondemand: (v) => ACT.one(v), later: (v) => later([taskOf(v)]), fiches: () => go("plants"),
  hist: (v) => { hist = !!v; paint(); $("[data-k=today] .ful").scrollTop = 0; }, agv: (v) => { ag.view = v; ag.sel = null; paint(); }, mv: (v) => { v = +v; ag.sel = null; ag.ref = !v ? TODAY : ag.view === "week" ? add(ag.ref, 7 * v) : addMonths(ag.ref.slice(0, 8) + "01", v); paint(); },
  day: (v) => { if (open === "agenda") { ag.sel = v; if (ag.view === "month" && dev === "phone") { if (v.slice(0, 7) !== ag.ref.slice(0, 7)) ag.ref = v; paint(); return; } paint(); } if (OV.at(-1)?.type === "day") OV.pop(); push("day", { d: v }); }, late: () => push("late"),
  task: (v) => push("task", { id: +v }), form: (v) => { if (OV.at(-1)?.type === "add") OV.pop(); push("form", JSON.parse(v)); }, add: () => push("add"), close: () => leave(), v: (v, b) => { if (OV.at(-1)?.type === "add") OV.pop(); push(v, { arg: b.dataset.arg }); }, no: () => unask(), yes: () => { unask(); YES(); }, say: (v) => toast(v),
  sug: (v) => { const f = $(".fm form"), [t, k, n, u] = SUG[DOM[f.elements.subj.value] || "plants"][v]; f.elements.title.value = t; f.kind.value = k; if (n) { f.n.value = n; f.unit.value = u; } $(".err", f).hidden = true; updateForm(); },
  del: (v) => ask(`Supprimer « ${full(taskOf(v))} » ?`, "Supprimer", () => { settle(); TASKS = TASKS.filter((t) => t.id !== +v); LOG = LOG.filter((l) => l.t.id !== +v); OV.pop(); refresh(); paintOv(); toast("Tâche supprimée"); }, "Son historique disparaît aussi.")
});
Object.assign(SUB, {
  task: (f, o) => { const t = readForm(), noT = !t.title, noD = t.kind !== "on_demand" && !t.next; $(".err", f).hidden = !noT; $(".fld", f).classList.toggle("bad", noT); $(".de", f).hidden = !noD; if (noT || noD) { (noT ? f.elements.title : f.elements.on).focus(); return; }
    if (t.next && t.kind === "fixed" && t.unit === "weeks" && t.wd.length && !t.wd.includes(dow(t.next))) t.next = step(t, t.next); if (o.id !== undefined) Object.assign(taskOf(o.id), t); else TASKS.push({ id: tid++, com: [], ...t }); settle(); pop(); refresh(); toast(o.id !== undefined ? "Tâche enregistrée" : t.next ? `Ajoutée : ${dueLabel(t.next).toLowerCase()}` : "Tâche ajoutée"); },
  tshop: (f) => { const v = $("input", f).value.trim(); if (v) { const x = addItem(v, "", "", true); paint(); toast(`« ${x.n} » est dans les courses`); } }
});
