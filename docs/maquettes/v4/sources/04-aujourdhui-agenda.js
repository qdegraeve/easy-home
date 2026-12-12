/* Morceaux communs */
const tile = (dom, title) => `<span class="tl k-${dom}">${raw(pic(title))}</span>`;
function itemRow(it) {
  return `<div class="rw">${tile(it.dom, it.title)}<button class="go" ${it.tasks.length > 1 ? 'data-fiches="1"' : `data-task="${it.tasks[0].id}"`}><b>${esc(it.title)}</b><small>${it.late || it.crit ? `<span class="lt">${it.late ? it.when : "À ne pas rater"}</span>, ` : ""}${esc(it.sub)}</small></button>
    <button class="mini2" data-postpone="${it.key}" aria-label="Reporter : ${esc(it.title)}">Reporter</button><button class="ck" data-done="${it.key}" aria-label="Fait : ${esc(it.title)}">✓</button></div>`;
}
const logRow = (l) => { const i = LOG.indexOf(l); return `<div class="rw ${l.k === "done" ? "dn2" : ""}">${tile(domOf(l.t), full(l.t))}<button class="go" data-task="${l.t.id}"><b>${esc(full(l.t))}</b><small>${l.k === "done" ? `Fait par ${l.who === "Toi" ? "toi" : l.who}` : "Manqué"}</small></button>${l.d === TODAY ? `<button class="mini2" data-undo="${i}">Annuler</button>` : ""}</div>`; };
const taskRow = (t, d, kind) => `<div class="rw">${tile(domOf(t), full(t))}<button class="go" data-task="${t.id}"><b>${esc(full(t))}</b><small>${[t.water ? "" : t.subj, kind === "probable" ? "Prévu si c'est fait à temps" : rhythm(t)].filter(Boolean).map(esc).join(", ")}</small></button><small>${d || ""}</small></div>`;
const grp = (t, rows) => rows.length ? `<section class="grp"><h3>${t}</h3>${rows.join("")}</section>` : "";
const chipHtml = (c) => `<span class="chip k-${c.dom} ${c.kind}">${esc(c.label)}</span>`;

/* Historique : les arrosages d'une personne le même jour tiennent en une ligne */
const histRows = (l) => { const out = [], g = {}; l.forEach((x) => { if (!x.t.water || x.k !== "done") return out.push(logRow(x)); if (g[x.who]) return; g[x.who] = 1; const w = l.filter((y) => y.t.water && y.k === "done" && y.who === x.who); out.push(w.length < 2 ? logRow(x) : `<div class="rw">${tile("plants", "Arroser")}<span class="go"><b>Arrosé : ${w.map((y) => esc(y.t.subj)).join(", ")}</b><small>Fait par ${x.who === "Toi" ? "toi" : x.who}</small></span></div>`); }); return out; };
/* Aujourd'hui */
function posterOf(it, isStamped, page) {
  return `${art2(it.title)}<p class="s ${it.late ? "stlate" : ""}">${it.when}</p><div class="box"><h3>${esc(it.title)}</h3></div>
    <button class="ok" ${isStamped || Date.now() < lock ? "disabled" : `data-done="${it.key}" data-from="poster"`}>C'est fait</button>
    ${page && !isStamped ? `<div class="acts2"><button class="mini2" data-postpone="${it.key}">Reporter</button>${it.tasks.length === 1 ? `<button class="mini2" data-task="${it.tasks[0].id}">Détails</button>` : ""}</div>` : ""}${isStamped ? `<div class="stamp ${fresh ? "new" : ""}">Fait</div>` : ""}`;
}
const allDone = () => !TASKS.length ? `${art("today")}<p class="s">Bienvenue</p><div class="box"><h3>Ajoute ta première tâche</h3></div><button class="ok" data-add>Ajouter</button>` : `${art("today")}<p class="s">Mercredi 9 déc.</p><div class="box"><h3>Rien à faire !</h3></div>`;
const reelItems = () => { const l = items(); if (stamped) l.splice(Math.min(stamped.i, l.length), 0, stamped.it); return l; };
const current = () => stamped ? stamped.it : items().find((x) => x.key === cur) || items()[0];
function todayFull() {
  const l = items(), rest = dev === "desk" && !stamped ? l.filter((x) => x !== l.find((y) => y.key === current()?.key)) : l, done = LOG.filter((x) => x.d === TODAY), m = entries(add(TODAY, 1), add(TODAY, 5)), r = reelItems();
  const seg = `<div class="seg ${dev === "phone" ? "sg2" : ""}"><button data-hist="" aria-pressed="${!hist}">À faire</button><button data-hist="1" aria-pressed="${hist}">Historique</button></div>`, head = `<div class="th yellow"><h2>Aujourd'hui</h2>${dev === "phone" ? "" : seg}${plus1('<button class="btn" data-form="{}">+ Tâche</button>')}</div>${dev === "phone" ? seg : ""}`;
  if (hist) { const seen = LOG.filter((x) => (full(x.t) + x.t.subj + x.who).toLowerCase().includes(q.toLowerCase())), days = [...new Set(seen.map((x) => x.d))].sort().reverse();
    return `${head}<div class="tb"><input class="sin" data-q aria-label="Chercher dans l'historique" placeholder="Chercher une tâche, une plante, quelqu'un" value="${esc(q)}"><div style="margin-top:20px">${days.map((d) => grp(up(short(d)), histRows(seen.filter((x) => x.d === d)))).join("") || "<p>Rien de ce nom.</p>"}</div></div>`; }
  const side = `<section class="grp"><h3>Les prochains jours</h3>${[1, 2, 3, 4, 5].map((i) => { const d = add(TODAY, i), c = chips(m[d]); return `<button class="nd" data-day="${d}"><b>${up(fmt(d, { weekday: "short", day: "numeric" }))}</b><span>${c.map(chipHtml).join("") || "Rien"}</span></button>`; }).join("")}</section>`;
  const reel = r.length ? r.map((it, i) => `<div class="td dots ${color(it.title)}" data-i="${i}"><div class="pips">${r.map((x, j) => `<i class="${i === j ? "c" : ""} ${stamped && x === stamped.it ? "k" : ""}"></i>`).join("")}</div>${posterOf(it, stamped && it === stamped.it, true)}</div>`).join("") : `<div class="td dots yellow">${allDone()}</div>`;
  return `${head}${banners()}<div class="reel">${dev === "phone" || !r.length ? reel : `<div class="td dots ${color(current().title)}">${posterOf(current(), !!stamped, true)}</div>`}</div>
    <div class="tb"><div class="cols"><div>${grp("En retard", rest.filter((x) => x.late).map(itemRow))}${grp(rest === l ? "Aujourd'hui" : "Aussi aujourd'hui", rest.filter((x) => !x.late).map(itemRow)) || (l.length ? "" : `<section class="grp"><h3>Tout est fait</h3><p>Plus rien à faire aujourd'hui.</p></section>`)}</div>
    <div>${grp("Fait aujourd'hui", done.map(logRow))}${side}${grp("Quand il le faut", TASKS.filter((t) => t.kind === "on_demand").map((t) => { const x = LOG.find((y) => y.t === t);
      return `<div class="rw">${tile(domOf(t), t.title)}<button class="go" data-task="${t.id}"><b>${esc(t.title)}</b><small>${x ? "Dernière fois : " + fmt(x.d, { day: "numeric", month: "short" }) : "Jamais fait"}</small></button><button class="ck" data-ondemand="${t.id}" aria-label="Fait : ${esc(t.title)}">✓</button></div>`; }))}</div></div></div>`;
}
/* Agenda */
function dayBody(d) {
  const e = entries(d, d)[d] || [], due = items().filter((it) => it.tasks.some((t) => t.next === d)), by = (k) => e.filter((x) => x.kind === k);
  const html = grp("À faire", due.map(itemRow)) + grp("Prévu", [...by("planned"), ...by("probable")].map((x) => taskRow(x.t, x.t.time || "", x.kind))) + grp("Fait", by("done").map((x) => logRow(x.log))) + grp("Manqué", by("missed").map((x) => logRow(x.log)));
  return (html || "<p>Rien ce jour-là.</p>") + dinner(d) + (d >= TODAY ? `<button class="btn o" style="margin-top:14px" data-form='{"on":"${d}"}'>+ Ajouter le ${short(d)}</button>` : "");
}
const dayTitle = (d) => `${up(fmt(d, { weekday: "long", day: "numeric", month: "long" }))}`;
function agendaFull() {
  const wk = ag.view === "week", first = ag.ref.slice(0, 8) + "01", end = add(addMonths(first, 1), -1), from = wk ? monday(ag.ref) : monday(first), to = wk ? add(from, 6) : add(monday(end), 6);
  const m = entries(from, to), days = []; for (let d = from; d <= to; d = add(d, 1)) days.push(d); const phone = dev === "phone", late = items().filter((x) => x.late).length;
  const cell = (d) => { const c = chips(m[d], wk && !phone), max = wk ? (phone ? 3 : 7) : 3, cls = `day ${d < TODAY ? "past" : ""} ${d === TODAY ? "tod" : ""} ${d === ag.sel ? "sel" : ""} ${!wk && d.slice(0, 7) !== ag.ref.slice(0, 7) ? "out" : ""}`;
    return `<button class="${cls}" data-day="${d}" ${d === TODAY ? 'aria-current="date"' : ""} aria-label="${dayTitle(d)}, ${c.map((x) => x.label).join(", ") || "rien"}"><span class="dn">${wk ? up(fmt(d, { weekday: "short", day: "numeric" })) : +d.slice(8)}</span>${!wk && phone
      ? `<span class="mks">${c.slice(0, 4).map((x) => `<i class="mk k-${x.dom} ${x.kind}"></i>`).join("")}</span>` : c.slice(0, max).map(chipHtml).join("") + (c.length > max ? `<span class="mr">+${c.length - max}</span>` : "")}</button>`; };
  const title = wk ? `${fmt(from, from.slice(0, 7) === to.slice(0, 7) ? { day: "numeric" } : { day: "numeric", month: "short" })} au ${fmt(to, { day: "numeric", month: "short" })}` : up(fmt(ag.ref, { month: "long", year: "numeric" }));
  const seg = `<div class="seg ${phone ? "sg2" : ""}" role="group" aria-label="Vues de l'agenda"><button data-agv="week" aria-pressed="${wk}">Semaine</button><button data-agv="month" aria-pressed="${!wk}">Mois</button></div>`;
  return `<div class="th"><h2>Agenda</h2>${late ? `<button class="btn red" data-late aria-label="${late} en retard">${phone && (small() ? innerWidth : 360) < 400 ? late : `${late} en retard`}</button>` : ""}${phone ? "" : seg}<button class="btn" aria-label="Ajouter une tâche" data-form='{"on":"${ag.sel || TODAY}"}'>+${phone ? "" : " Tâche"}</button></div>${phone ? seg : ""}
    <div class="tb"><div class="nav"><button class="ar" data-mv="-1" aria-label="${wk ? "Semaine précédente" : "Mois précédent"}">←</button><h3>${title}</h3><button class="ar" data-mv="1" aria-label="${wk ? "Semaine suivante" : "Mois suivant"}">→</button>${days.includes(TODAY) ? "" : '<button class="now" data-mv="0">Aujourd\'hui</button>'}</div>
    <div class="${wk ? "wk" : "mo"}">${wk ? "" : DAYS.map((x) => `<b>${phone ? x[0].toUpperCase() : up(x.slice(0, 3))}</b>`).join("")}${days.map(cell).join("")}</div>
    ${!wk && phone ? `<div class="below"><h3 class="dayh">${dayTitle(ag.sel || TODAY)}</h3>${dayBody(ag.sel || TODAY)}</div>` : ""}
    <div class="key" aria-hidden="true">${[["house", "Maison"], ["plants", "Plantes"], ["gear", "Équipements"]].map(([k, n]) => `<span class="k-${k}"><i></i>${n}</span>`).join("")}<span class="chip probable">Probable</span><span class="chip late">En retard</span><span class="chip done">Fait</span></div></div>`;
}

const banners = () => [DEMO.guest && "<b>Tu gardes la maison jusqu'au 20 décembre.</b> Lecture seule : tu vois ce qu'il y a à faire, le foyer s'en occupe.", DEMO.rain && "<b>Il a plu hier.</b> Cela compte comme un arrosage pour le bougainvillier.", DEMO.offline && "<b>Pas de réseau.</b> Ce que tu coches partira à son retour."].filter(Boolean).map((x) => `<p class="note" role="status">${x}</p>`).join("");
rubrique({ k: "today", n: "Aujourd'hui", c: "yellow", invite: true, page: todayFull, cls: () => "ft tool", mini: () => { const it = current(), n = items().length - (stamped ? 0 : 1);
  return ["td", (it ? posterOf(it, !!stamped) + `<p class="more">${n > 0 ? `Encore ${n} à faire` : "C'est la dernière"}</p>` : allDone()) + '<button class="plus" data-add aria-label="Ajouter">+</button>']; } });
rubrique({ k: "plants", n: "Plantes", c: "green", size: "L", pic: "plant", invite: true, ajout: ["Une plante", "Arrosage, photos, analyse", 'data-v="plant"'], page: () => plantsPage(), mini: () => ["pa", `<h2>Plantes</h2><p class="s">${thirst()}</p>${art("plant")}`] });
rubrique({ k: "agenda", n: "Agenda", c: "blue", size: "L", invite: true, page: agendaFull, mini: () => { const n = chips(entries(add(TODAY, 1), add(TODAY, 1))[add(TODAY, 1)]).length; return ["ag", `<h2>Agenda</h2><span class="n g">9</span><span class="n">9</span><p class="s">${n ? `Demain : ${plural(n, "tâche")}` : "Demain : rien"}</p>`]; } });
