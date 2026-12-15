/* Cuisine : le livre de recettes du foyer. Les recettes que la famille fait vraiment, avec ce qu'elle en sait.
   Sans IA dans l'app : importer depuis un lien, écrire ou coller, adapter les quantités, ajouter les manquants aux
   courses, notes et avis du foyer, mode cuisine, partage en texte. Une photo passe par l'assistant IA de chacun,
   relié à Easy Home (MCP). Données fictives. */
Object.assign(SH, { kitchen: '<path class="i1" d="M34 92h132v54a34 34 0 0 1-34 34H68a34 34 0 0 1-34-34z"/><path class="i2" d="M22 74h156v18H22zM84 54h32v20H84z"/><path class="l2" d="M72 40q-12-12 0-24M100 40q-12-12 0-24M128 40q-12-12 0-24"/>' });
KNOWN.push([/gâteau|rougail|lentille|gratin|soupe|curry|\bcari\b|recette|crêpe|samoussa|salade/i, "kitchen"]);

const RTYPES = [["starter", "Entrée"], ["main", "Plat"], ["dessert", "Dessert"], ["snack", "Goûter"], ["apero", "Apéro"]];
const DIFF = ["Facile", "Moyen", "Difficile"], VOTE = ["Bof", "On aime", "On adore"];
const typeName = (k) => RTYPES.find((t) => t[0] === k)[1];
const I = (n, q, u = "", one = "") => ({ n, q, u, one });
let REC = [
  { n: "Rougail saucisses", c: "orange", type: "main", diff: 0, prep: 15, cook: 40, p: 4, by: "Alex", src: "Photo de la fiche de mamie",
    ing: [I("saucisses fumées", 6, "", "saucisse fumée"), I("tomates", 5, "", "tomate"), I("oignons", 2, "", "oignon"), I("ail", 3, "gousses"), I("piment", 1), I("curcuma", 1, "c. à café"), I("riz", 400, "g")],
    st: [["Fais bouillir {0} dix minutes, puis coupe-les en tronçons.", 10], ["Émince {2} et {3}, fais-les revenir avec les saucisses."], ["Ajoute {1} en morceaux, {5} et {4}. Laisse mijoter à couvert.", 20], ["Sers avec {6} cuit."]],
    votes: { Toi: 2, Camille: 2, Alex: 2 }, made: ["2026-12-02", "2026-11-18", "2026-10-30"], notes: [["Camille", "Pour les petits : le piment à part, dans un bol."], ["Toi", "Avec des saucisses de volaille, ça marche aussi."]] },
  { n: "Gratin de chouchou", c: "green", type: "main", diff: 1, prep: 20, cook: 40, p: 4, by: "Toi", veg: true, src: "Écrite par toi",
    ing: [I("chouchous", 3, "", "chouchou"), I("crème fraîche", 20, "cl"), I("gruyère râpé", 150, "g"), I("beurre", 30, "g"), I("muscade", 1, "pincée")],
    st: [["Épluche {0} sous l'eau (ils collent) et coupe-les en dés."], ["Cuis-les à l'eau bouillante salée.", 15], ["Égoutte, mélange avec {1} et {4}, verse dans un plat beurré avec {3}."], ["Couvre de {2} et enfourne à 200°.", 25]],
    votes: { Toi: 2, Camille: 1, Alex: 1 }, made: ["2026-10-07"], notes: [["Toi", "Sans crème : une béchamel légère au lait, ça fonctionne très bien."]] },
  { n: "Gâteau à la banane", c: "pink", type: "dessert", diff: 0, prep: 15, cook: 40, p: 6, by: "Foyer des voisins", ext: true, src: "Partagée par le foyer des voisins",
    ing: [I("bananes bien mûres", 4, "", "banane bien mûre"), I("œufs", 3, "", "œuf"), I("beurre", 100, "g"), I("sucre", 80, "g"), I("farine", 200, "g"), I("levure", 1, "sachet")],
    st: [["Préchauffe le four à 180°."], ["Écrase {0}, puis mélange avec {1}, {2} fondu et {3}."], ["Ajoute {4} et {5}."], ["Verse dans un moule beurré et enfourne.", 40]],
    votes: { Toi: 2, Alex: 2 }, made: ["2026-12-06", "2026-11-08"], notes: [["Alex", "Encore meilleur le lendemain."], ["Toi", "À l'airfryer : 160°, 35 min, dans un moule de 18 cm. Couvre d'aluminium à mi-cuisson."],
      ["Camille", "Sans beurre : 80 g d'huile neutre, il reste moelleux."]] },
  { n: "Lentilles au curcuma", c: "yellow", type: "main", diff: 0, prep: 10, cook: 30, p: 4, by: "Camille", veg: true, src: "Écrite par Camille",
    ing: [I("lentilles corail", 300, "g"), I("oignon", 1, "", "oignon"), I("curcuma", 1, "c. à café"), I("lait de coco", 20, "cl")],
    st: [["Rince {0}."], ["Fais revenir {1} émincé avec {2}."], ["Ajoute les lentilles et {3}, couvre d'eau et laisse cuire.", 25]],
    votes: { Camille: 2, Toi: 1, Alex: 0 }, made: ["2026-11-25"], notes: [] },
  { n: "Samoussas aux légumes", c: "sky", type: "apero", diff: 2, prep: 60, cook: 20, p: 6, by: "Camille", veg: true, src: "Lien d'un site de recettes",
    ing: [I("feuilles de brick", 10, "", "feuille de brick"), I("pommes de terre", 3, "", "pomme de terre"), I("petits pois", 150, "g"), I("oignon", 1, "", "oignon"), I("curry", 2, "c. à café")],
    st: [["Cuis {1} en dés.", 15], ["Fais revenir {3}, ajoute les pommes de terre, {2} et {4}."], ["Coupe {0} en deux, plie en triangles autour d'une cuillère de farce."], ["Dore au four à 200°.", 20]],
    votes: { Camille: 2, Toi: 2 }, made: ["2026-09-20"], notes: [] },
  { n: "Salade de carottes", c: "cream", type: "starter", diff: 0, prep: 15, cook: 0, p: 4, by: "Toi", veg: true, src: "Écrite par toi",
    ing: [I("carottes", 5, "", "carotte"), I("citron", 1), I("huile d'olive", 3, "c. à soupe"), I("persil", 1, "bouquet")],
    st: [["Râpe {0}."], ["Mélange avec le jus de {1} et {2}."], ["Parsème de {3} haché."]],
    votes: { Toi: 1, Camille: 1, Alex: 0 }, made: ["2026-12-08"], notes: [] },
  { n: "Crêpes", c: "lilac", type: "snack", diff: 0, prep: 10, cook: 20, p: 6, by: "Toi", veg: true, src: "Écrite par toi",
    ing: [I("farine", 250, "g"), I("œufs", 4, "", "œuf"), I("lait", 50, "cl"), I("beurre fondu", 50, "g")],
    st: [["Mélange {0} et {1}, puis verse {2} petit à petit."], ["Ajoute {3} et laisse reposer.", 60], ["Cuis à la poêle bien chaude, une minute de chaque côté."]],
    votes: { Toi: 2, Camille: 2, Alex: 2 }, made: ["2026-12-07"], notes: [] }
];

/* Quantités : les pièces s'arrondissent à la demi-unité (au-delà de 3, à l'unité), les poids à 5 g près */
const num = (x) => String(Math.round(x * 10) / 10).replace(".", ",");
function scaleQ(x, u) {
  if (!u) return x < 3 ? Math.max(.5, Math.round(x * 2) / 2) : Math.round(x);
  if (["g", "cl"].includes(u)) return x >= 50 ? Math.round(x / 5) * 5 : Math.round(x);
  return Math.max(.5, Math.round(x * 2) / 2);
}
const qtyOf = (it, ratio) => { const x = it.q * ratio, v = scaleQ(x, it.u); return { v, approx: Math.abs(v - x) > .01, txt: num(v) + (it.u ? " " + it.u : "") }; };
const nameOf2 = (it, v) => v <= 1 && it.one ? it.one : it.n;
const ofName = (n) => (/^[aeiouhéèœ]/i.test(n) ? "d'" : "de ") + n;
const inline = (it, ratio) => { const q1 = qtyOf(it, ratio); return it.u ? `${q1.txt} ${ofName(it.n)}` : `${num(q1.v)} ${nameOf2(it, q1.v)}`; };
const upf = (s) => s[0].toUpperCase() + s.slice(1);
const stepHtml = (s, ing, ratio) => esc(s[0]).replace(/\{(\d)\}/g, (m, j) => `<b class="qi">${esc(inline(ing[j], ratio))}</b>`);
const stepText = (s, ing, ratio) => s[0].replace(/\{(\d)\}/g, (m, j) => inline(ing[j], ratio));
const total = (r) => r.prep + r.cook, weeks = (d) => Math.round((dt(TODAY) - dt(d)) / 864e5 / 7);
const score = (r) => Object.values(r.votes).reduce((a, b) => a + b, 0) / Math.max(1, Object.keys(r.votes).length);
const lastMade = (r) => r.made[0], dshort = (d) => fmt(d, { day: "numeric", month: "short" });
const onList = (n) => SHOP.some((x) => !x.ok && x.n.toLowerCase() === n.toLowerCase());

/* « Qu'est-ce qu'on mange ? » : une recette que le foyer aime, pas faite depuis longtemps */
let KF = { q: "", type: "", quick: false, easy: false, veg: false, sort: "fav", idea: 0 };
const ideas = () => REC.filter((r) => r.made.length && score(r) >= 1.3 && ["main", "starter"].includes(r.type)).sort((a, b) => (lastMade(a) || "") < (lastMade(b) || "") ? -1 : 1);
const idea = () => { const l = ideas(); return l[KF.idea % l.length]; };
const ideaWhy = (r) => { const fans = Object.values(r.votes).filter((v) => v === 2).length; return `${fans > 1 ? `${fans} membres l'adorent` : "Le foyer l'aime bien"}, pas faite depuis ${plural(weeks(lastMade(r)), "semaine")}.`; };
const SORTS = [["fav", "Préférées du foyer"], ["old", "Pas faites depuis longtemps"], ["time", "Les plus rapides"], ["az", "De A à Z"]];
function shown2() {
  const q1 = KF.q.trim().toLowerCase(); let l = REC.filter((r) => (!KF.type || r.type === KF.type) && (!KF.quick || total(r) <= 30) && (!KF.easy || r.diff === 0) && (!KF.veg || r.veg) && (!q1 || r.n.toLowerCase().includes(q1) || r.ing.some((it) => it.n.includes(q1))));
  const by = { fav: (a, b) => score(b) - score(a), old: (a, b) => (lastMade(a) || "") < (lastMade(b) || "") ? -1 : 1, time: (a, b) => total(a) - total(b), az: (a, b) => a.n.localeCompare(b.n) }[KF.sort];
  return l.sort(by);
}
const card = (r) => { const fans = Object.values(r.votes).filter((v) => v === 2).length; return `<button class="rc ${r.c}" data-rec="${REC.indexOf(r)}">${raw(pic(r.n))}<b>${esc(r.n)}</b><small>${total(r)} min, ${DIFF[r.diff].toLowerCase()}</small><small>${fans ? `${fans} ${fans > 1 ? "adorent" : "adore"}` : "&nbsp;"}${r.notes.length ? ", " + plural(r.notes.length, "note") : ""}</small></button>`; };
const chip = (attrs, label, on) => `<button class="kc" ${attrs} aria-pressed="${on}">${label}</button>`;

function kitchenPage() {
  const id = idea(), l = shown2(), filtered = KF.q || KF.type || KF.quick || KF.easy || KF.veg;
  return tool("kitchen", '<button class="btn edit" data-v="recnew">+ Recette</button>', `<div class="kit">
    ${id ? `<section class="idea"><p class="ey">Qu'est-ce qu'on mange ce soir ?</p><div><b>${esc(id.n)}</b><p>${ideaWhy(id)}</p></div><div class="sv0"><button class="btn" data-rec="${REC.indexOf(id)}">Voir la recette</button><button class="btn o" data-idea>Une autre idée</button></div></section>` : ""}
    <div class="kf"><input class="sin" type="search" data-kq value="${esc(KF.q)}" placeholder="Chercher une recette, un ingrédient" aria-label="Chercher une recette">
      <div class="kchips" role="group" aria-label="Filtres">${chip('data-kt=""', "Tout", !KF.type)}${RTYPES.map(([k, n]) => chip(`data-kt="${k}"`, n, KF.type === k)).join("")}<span class="ksep"></span>${chip('data-kx="quick"', "30 min ou moins", KF.quick)}${chip('data-kx="easy"', "Facile", KF.easy)}${chip('data-kx="veg"', "Végétarien", KF.veg)}</div>
      <label class="ksort"><span>Trier par</span> ${sel("ks", SORTS, KF.sort).replace("<select", "<select class=\"sin\" data-ks")}</label></div>
    <section class="grp"><h3>Recettes <small>${l.length}${filtered ? ` sur ${REC.length}` : ""}</small></h3>${l.length ? `<div class="recs">${l.map(card).join("")}</div>` : `<p style="margin-top:8px">Aucune recette ne correspond.</p><div class="sv0"><button class="btn o" data-kall>Tout afficher</button></div>`}</section></div>`);
}
rubrique({ k: "kitchen", n: "Cuisine", c: "orange", size: "L", ajout: ["Une recette", "Depuis un lien, ou écrite", 'data-v="recnew"'],
  mini: () => ["ki", `<h2>Cuisine</h2><p class="s">Idée du soir : ${esc(idea()?.n || "à trouver")}</p>${art("kitchen")}`], page: kitchenPage });

/* Fiche recette : Ingrédients, Étapes, Notes (ce que le foyer en sait, et son avis), Infos */
function recSheet(o) {
  const r = REC[o.i]; if (!r) return side("", ""); const ratio = o.p / r.p, ing = r.ing, miss = [...o.miss].filter((j) => j < ing.length);
  const tags = (it, q1) => (onList(it.n) ? '<span class="tg2 inl">déjà dans les courses</span>' : "") + (q1.approx ? '<span class="tg2 ap">arrondi</span>' : "");
  const ingT = `<div class="ports"><button class="ck" data-por="-1" aria-label="Une personne de moins">−</button><b>${plural(o.p, "personne")}</b><button class="ck" data-por="1" aria-label="Une personne de plus">+</button></div><p class="hp">Coche ce qui te manque, puis ajoute-le aux courses.</p>
    <ul class="ingl">${ing.map((it, j) => { const q1 = qtyOf(it, ratio); return `<li><label><input type="checkbox" data-miss="${j}" ${o.miss.has(j) ? "checked" : ""}><span class="in"><span><b>${q1.txt}</b> ${esc(it.u ? ofName(it.n) : nameOf2(it, q1.v))}</span>${tags(it, q1)}</span></label></li>`; }).join("")}</ul>
    <div class="sv0"><button class="btn" data-recshop ${miss.length ? "" : "disabled"}>${miss.length ? `Ajouter ${plural(miss.length, "manquant")} aux courses` : "Ajouter aux courses"}</button><button class="btn o" data-recall>Tout ajouter</button></div>`;
  const stT = `<ol class="steps2">${r.st.map((s) => `<li><p>${stepHtml(s, ing, ratio)}</p>${s[1] ? `<span class="tmc">Minuteur : ${s[1]} min</span>` : ""}</li>`).join("")}</ol><div class="sv0"><button class="btn" data-cookgo>Cuisiner pas à pas</button></div>`;
  const me = r.votes.Toi, members = MEM.filter((m) => m.r !== "Invité").map((m) => m.n);
  const notT = `${r.notes.length ? `<ul class="rnotes">${r.notes.map(([a, t], k) => `<li><p>${esc(t)}</p><small>${esc(a)}</small>${a === "Toi" ? ib("trash", "Supprimer ta note", `data-notedel="${k}"`, "edit") : ""}</li>`).join("")}</ul>` : "<p>Pas encore de note. Une astuce, un ingrédient qui se remplace, ce que les enfants en pensent : note-le ici.</p>"}
    <form class="cform edit" data-sub="recnote"><input class="sin" name="t" data-rnote aria-label="Nouvelle note" placeholder="Ex. Sans piment, ça marche aussi"><button class="btn">Ajouter</button></form>
    <h4>L'avis du foyer</h4><ul class="votes">${members.map((n) => `<li><b>${n}</b><span class="${r.votes[n] === 2 ? "v2" : r.votes[n] === 0 ? "v0" : ""}">${r.votes[n] === undefined ? "Pas encore goûtée" : VOTE[r.votes[n]]}</span></li>`).join("")}</ul>
    <p class="lb2">Ton avis</p><div class="kchips">${[2, 1, 0].map((v) => chip(`data-vote="${v}"`, VOTE[v], me === v)).join("")}</div>
    <h4>Déjà faite</h4><p>${r.made.length ? `${plural(r.made.length, "fois", "fois")}, la dernière le ${fmt(lastMade(r), { day: "numeric", month: "long" })}.` : "Jamais encore."}</p><div class="sv0"><button class="btn o edit" data-made>On l'a faite aujourd'hui</button></div>`;
  const infT = `${ls([["Type", typeName(r.type)], ["Difficulté", DIFF[r.diff]], ["Préparation", `${r.prep} min`], ["Cuisson", r.cook ? `${r.cook} min` : "Aucune"], ["Pour", plural(r.p, "personne")], ["Source", esc(r.src)]])}
    <div class="sv0"><button class="btn o" data-v="share" data-arg="${o.i}">Partager</button></div>`;
  return sheetPg(r.n, `${typeName(r.type)}, ${r.ext ? "partagée par" : "de"} ${r.by}`, r.c, raw(pic(r.n)),
    `<div><b>${total(r)} min, ${DIFF[r.diff].toLowerCase()}</b><span>${r.made.length ? `Faite le ${dshort(lastMade(r))}` : "Jamais faite"}</span></div><button class="btn" data-cookgo>Cuisiner</button>`,
    dev === "desk" ? [["Ingrédients", ingT], ["Notes", notT], ["Étapes", stT], ["Infos", infT]] : [["Ingrédients", ingT], ["Étapes", stT], ["Notes", notT], ["Infos", infT]]).replace('class="pg sht"', 'class="pg sht rsh"');
}
VOLETS.rec = { del: (o) => `data-delrec="${o.i}"`, edit: (o) => REC[o.i] && `data-v="recipe" data-arg="${o.i}"`, html: recSheet };

/* Un détail ouvert depuis la fiche : un volet à droite sur ordinateur, la fiche reste visible derrière */
const overSheet = (panel) => `<div class="under" inert>${recSheet(sheet())}</div><div class="pnl">${panel}</div>`;
/* Mode cuisine : une étape à la fois, en grand, l'écran reste allumé. Sur ordinateur, les ingrédients restent à gauche. */
let TMR = [], tmid = 0;
const mmss = (ms) => { const s = Math.max(0, Math.ceil(ms / 1000)); return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; };
const tmrHtml = () => TMR.map((t) => `<span class="tmr" role="timer">${esc(t.label)} · <b data-tm="${t.id}">${mmss(t.end - Date.now())}</b></span>`).join("");
setInterval(() => { TMR.forEach((t) => { const e = $(`[data-tm="${t.id}"]`); if (e) e.textContent = mmss(t.end - Date.now()); }); const done = TMR.filter((t) => t.end <= Date.now()); if (done.length) { TMR = TMR.filter((t) => t.end > Date.now()); done.forEach((t) => toast(`Minuteur terminé : ${t.label}`)); if (OV.at(-1)?.type === "cook") paintOv(); } }, 1000);
VOLETS.cook = { html: (o) => {
  const r = REC[o.i], ratio = o.p / r.p, ing = r.ing, k = o.s, s = r.st[k], last = k === r.st.length - 1, phone = dev === "phone";
  const ingL = `<div class="cki"><h3>Ingrédients <small>pour ${o.p}</small></h3><ul>${ing.map((it, j) => { const q1 = qtyOf(it, ratio); return `<li><label><input type="checkbox" data-used="${j}" ${o.used.has(j) ? "checked" : ""}><span><b>${q1.txt}</b> ${esc(it.u ? ofName(it.n) : nameOf2(it, q1.v))}</span></label></li>`; }).join("")}</ul></div>`;
  return `<div class="pg cook2 ${r.c}"><div class="ckh"><p><span class="rn">${esc(r.n)} · </span>Étape ${k + 1} sur ${r.st.length}</p><span class="wake">Écran allumé</span>${tmrHtml()}<button class="x" data-close aria-label="Quitter le mode cuisine">✕</button></div>
    <div class="ckm">${!phone || o.showIng ? ingL : ""}<div class="cks"><h2>${stepHtml(s, ing, ratio)}</h2>${s[1] ? `<button class="btn tmb" data-timer="${s[1]}">Lancer le minuteur : ${s[1]} min</button>` : ""}${last ? "" : `<p class="nxt">Ensuite : ${esc(stepText(r.st[k + 1], ing, ratio))}</p>`}</div></div>
    <div class="ckb"><button class="btn o" data-cook="-1" ${k ? "" : "disabled"}>Précédente</button>${phone ? `<button class="btn o" data-cking aria-pressed="${!!o.showIng}">Ingrédients</button>` : ""}${last ? '<button class="btn" data-cookend>Terminé</button>' : '<button class="btn" data-cook="1">Suivante</button>'}</div></div>`;
} };

/* Nouvelle recette : depuis un lien (lu sans IA) ou écrite à la main. Une photo passe par l'assistant IA de chacun. */
VOLETS.recnew = { side: true, html: () => side("Nouvelle recette", `${line('data-imp="link"', "Depuis un lien", "Un site de recettes : l'app la lit toute seule", "", tileOf("yellow", "infos"))}${line('data-v="recipe"', "L'écrire ou la coller", "Un message, une note, ta mémoire", "", tileOf("lilac", "infos"))}
  <p class="note" style="margin-top:16px"><b>Une photo, la fiche de mamie ?</b> Envoie-la à ton assistant IA relié à Easy Home (Claude, ChatGPT, Le Chat…) en lui demandant de l'ajouter : il la lit et la range ici.</p>
  <p class="hp">Depuis un lien, tu relis la recette avant qu'elle soit enregistrée.</p>`) };
VOLETS.recimp = { form: true, side: true, html: () => formPg("recimp", "Depuis un lien", fr("Lien", inp("u", "https://recettes.example.com/cari-poulet", "https://…", 'type="url"'), "La plupart des sites décrivent leurs recettes dans un format que l'app lit directement."), "Lire la recette") };
VOLETS.recbusy = { side: true, html: () => side("Lecture de la recette", `<p role="status" class="busy"><b>Lecture en cours…</b> Quelques secondes, puis tu relis ce qui a été lu.</p>`) };
const IMPORT = { n: "Cari poulet", type: "main", diff: 0, prep: 20, cook: 45, p: 4, ing: "1 poulet en morceaux\n4 tomates\n2 oignons\n4 gousses d'ail\n? gingembre\n1 c. à café de curcuma\n2 branches de thym", st: "Fais dorer le poulet dans l'huile.\nAjoute les oignons, l'ail, le gingembre pilés et le curcuma.\nAjoute les tomates et le thym, laisse mijoter 40 min.\nSers avec du riz et un rougail tomate." };
VOLETS.recipe = { form: true, html: (o) => {
  const r = REC[o.arg], x = o.imp ? IMPORT : r, ingTxt = r ? r.ing.map((it) => `${num(it.q)} ${it.u ? it.u + " " + ofName(it.n) : it.n}`).join("\n") : x?.ing || "", stTxt = r ? r.st.map((s) => s[0].replace(/\{(\d)\}/g, (m, j) => r.ing[j].n) + (s[1] && !/\d+\s*min/.test(s[0]) ? ` (${s[1]} min)` : "")).join("\n") : x?.st || "";
  return formPg("recipe", r ? "Modifier la recette" : o.imp ? "Relis la recette" : "Nouvelle recette", (o.imp ? '<p class="note"><b>Lue sur le site.</b> Vérifie surtout ce qui est signalé, puis enregistre.</p>' : "")
    + fr("Nom", inp("n", x?.n, "Ex. Gratin de chouchou")) + frBox("Type", pills("type", RTYPES, x?.type || "main")) + frBox("Difficulté", pills("diff", DIFF.map((d, i) => [String(i), d]), String(x?.diff ?? 0)))
    + fr("Préparation", `<span class="ev">${inp("prep", x?.prep || 15, "", 'type="number" min="0"')}<span class="unit">minutes</span></span>`) + fr("Cuisson", `<span class="ev">${inp("cook", x?.cook ?? 30, "", 'type="number" min="0"')}<span class="unit">minutes</span></span>`)
    + fr("Pour combien", `<span class="ev">${inp("p", x?.p || 4, "", 'type="number" min="1"')}<span class="unit">personnes</span></span>`)
    + fr("Ingrédients", `<textarea name="ing" rows="7" placeholder="Un par ligne, ex. 3 oignons">${esc(ingTxt)}</textarea>`, o.imp ? '<span class="warn">À vérifier : le site ne donne pas la quantité de gingembre.</span>' : "Un par ligne, avec sa quantité : c'est ce qui permet d'adapter au nombre de personnes. Tu peux coller un texte reçu, puis le découper.")
    + fr("Étapes", `<textarea name="st" rows="6" placeholder="Une par ligne">${esc(stTxt)}</textarea>`, "Une par ligne. Une durée (« 20 min ») devient un minuteur.")
    + fr("Source", inp("src", r?.src || (o.imp ? "recettes.example.com" : ""), "Ex. La recette de mamie")), r ? "Enregistrer" : "Ajouter la recette");
} };

/* Partager : le texte de la recette, envoyé par le menu de partage du téléphone (WhatsApp, e-mail, SMS) */
const shareText = (r) => `${r.n} (pour ${plural(r.p, "personne")})\n\nIngrédients\n${r.ing.map((it) => "- " + inline(it, 1)).join("\n")}\n\nÉtapes\n${r.st.map((s, k) => `${k + 1}. ${stepText(s, r.ing, 1)}`).join("\n")}${r.notes.length ? `\n\nNotes\n${r.notes.map(([, t]) => "- " + t).join("\n")}` : ""}`;
VOLETS.share = { html: (o) => overSheet(side("Partager la recette", `<pre class="shtx">${esc(shareText(REC[o.arg]))}</pre><div class="sv0">${go1('data-say="Menu de partage : WhatsApp, e-mail, SMS…"', "Partager")}${go1('data-say="Texte copié"', "Copier le texte", "o")}</div><p class="hp">Le texte part tel quel : il se lit partout, même sans Easy Home.</p>`, esc(REC[o.arg].n))) };

/* Courses : on n'additionne pas. Ce qui y est déjà reste tel quel, et on le dit. */
const sheet = () => OV.find((x) => x.type === "rec");
function toShop(js) {
  const o = sheet(), r = REC[o.i], ratio = o.p / r.p, ok = js.filter((j) => j < r.ing.length); if (!ok.length) return;
  const add = ok.filter((j) => !onList(r.ing[j].n)), names = ok.filter((j) => onList(r.ing[j].n)).map((j) => r.ing[j].n), old = SHOP.map((x) => ({ ...x }));
  add.forEach((j) => addItem(upf(r.ing[j].n), "", qtyOf(r.ing[j], ratio).txt, true));
  const already = names.length ? `Déjà dans les courses : ${names.join(", ")}` : "";
  refresh(); if (!add.length) return toast(already);
  toast(`${plural(add.length, "ingrédient")} dans les courses${already ? `. ${already}` : ""}`, () => { SHOP = old; });
}
Object.assign(ACT, {
  rec: (v) => { tab = 0; push("rec", { i: +v, p: REC[v].p, miss: new Set() }); }, por: (v) => { const o = OV.at(-1); o.p = Math.max(1, o.p + +v); paintOv(); },
  recshop: () => { const o = OV.at(-1); toShop([...o.miss]); o.miss.clear(); paintOv(); }, recall: () => toShop(REC[sheet().i].ing.map((x, j) => j)),
  kt: (v) => { KF.type = v; paint(); }, kx: (v) => { KF[v] = !KF[v]; paint(); }, kall: () => { KF = { ...KF, q: "", type: "", quick: false, easy: false, veg: false }; paint(); }, idea: () => { KF.idea++; paint(); },
  vote: (v) => { const r = REC[OV.at(-1).i]; r.votes.Toi = +v; refresh(); toast("Avis enregistré"); },
  made: () => { const r = REC[OV.at(-1).i]; r.made.unshift(TODAY); refresh(); toast("Notée comme faite aujourd'hui", () => r.made.shift()); },
  notedel: (k) => { const r = REC[sheet().i], [x] = r.notes.splice(+k, 1); refresh(); toast("Note supprimée", () => r.notes.splice(+k, 0, x)); },
  cookgo: () => { const o = OV.at(-1); push("cook", { i: o.i, p: o.p, s: 0, used: new Set() }); }, cook: (v) => { const o = OV.at(-1); o.s += +v; paintOv(); }, cking: () => { const o = OV.at(-1); o.showIng = !o.showIng; paintOv(); },
  cookend: () => { const r = REC[OV.at(-1).i]; OV.pop(); r.made.unshift(TODAY); refresh(); paintOv(); toast("Bon appétit ! Notée comme faite aujourd'hui", () => r.made.shift()); },
  timer: (v) => { const o = OV.at(-1); TMR.push({ id: ++tmid, label: `Étape ${o.s + 1}`, end: Date.now() + v * 60000 }); paintOv(); },
  imp: () => { OV.pop(); push("recimp"); },
  delrec: (i) => ask(`Supprimer « ${REC[i].n} » ?`, "Supprimer", () => { REC.splice(i, 1); popSheet(); toast("Recette supprimée"); }, "Ses notes et les avis du foyer disparaissent aussi.")
});
document.addEventListener("input", (e) => { if (!e.target.matches("[data-kq]")) return; KF.q = e.target.value; paint(); const i = $("[data-kq]"); if (i) { i.focus(); i.setSelectionRange(KF.q.length, KF.q.length); } });
document.addEventListener("change", (e) => {
  const d = e.target.dataset || {}; if (d.ks !== undefined) { KF.sort = e.target.value; paint(); return; }
  const o = OV.at(-1); if (d.miss !== undefined) { e.target.checked ? o.miss.add(+d.miss) : o.miss.delete(+d.miss); paintOv(); } if (d.used !== undefined) { e.target.checked ? o.used.add(+d.used) : o.used.delete(+d.used); }
});
const parseIng = (x) => { const m = /^(\d+(?:[.,]\d+)?)?\s*(?:(kg|g|cl|l|c\. à café|c\. à soupe|gousses?|pincées?|sachets?|branches?|bouquets?)(?=\s|$))?\s*(?:de |d')?(.+)$/i.exec(x.replace(/^\?\s*/, "")); if (!m) return null; return I(m[3].trim(), m[1] ? +m[1].replace(",", ".") : 1, m[2] || ""); };
Object.assign(SUB, {
  recimp: () => { OV.pop(); push("recbusy"); setTimeout(() => { if (OV.at(-1)?.type !== "recbusy") return; OV.pop(); push("recipe", { imp: true }); }, 1600); },
  recnote: (f) => { const v = f.elements.t.value.trim(); if (!v) return; REC[sheet().i].notes.push(["Toi", v]); refresh(); $("[data-rnote]")?.focus(); },
  recipe: (f, o) => {
    if (!need(f, "n", "Donne un nom à la recette.")) return; const d = new FormData(f), ln = (k) => d.get(k).split("\n").map((x) => x.trim()).filter(Boolean), r = REC[o.arg];
    const v = { n: d.get("n").trim(), type: d.get("type"), diff: +d.get("diff"), prep: +d.get("prep") || 0, cook: +d.get("cook") || 0, p: +d.get("p") || 4, src: d.get("src") || "Écrite par toi", ing: ln("ing").map(parseIng).filter(Boolean), st: (ln("st").length ? ln("st") : ["À compléter."]).map((s) => { const m = /(\d+)\s*min/.exec(s), t = s.replace(/\s*\(\d+ min\)$/, ""); return m ? [t, +m[1]] : [t]; }) };
    if (r) Object.assign(r, v); else REC.push({ by: "Toi", c: ["yellow", "pink", "sky", "green", "lilac"][REC.length % 5], votes: {}, made: [], notes: [], veg: false, ...v });
    pop(); if (sheet()) sheet().miss.clear(); if (OV.at(-1)?.type === "recnew") OV.pop(); refresh(); if (!r) ACT.rec(REC.length - 1); toast("Recette enregistrée");
  }
});
