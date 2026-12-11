/* Courses : magasins, rayons, quantités, panier */
const AISLES = ["Fruits et légumes", "Boulangerie", "Frais", "Boucherie et poisson", "Épicerie", "Boissons", "Surgelés", "Hygiène", "Entretien", "Animaux"];
let STORES = ["Supermarché", "Jardinerie", "Pharmacie"], st = "", just = -1, sid = 0;
const art1 = (n, s = "", a = "", o = {}) => ({ id: sid++, n, s, a, q: "", who: "", ok: false, ...o });
let SHOP = [art1("Lait", "Supermarché", "Frais", { q: "2", who: "Camille" }), art1("Œufs", "Supermarché", "Frais"), art1("Riz", "Supermarché", "Épicerie", { q: "1 kg" }), art1("Café", "Supermarché", "Épicerie"),
  art1("Tomates", "Supermarché", "Fruits et légumes", { q: "6" }), art1("Terreau", "Jardinerie"), art1("Chlore", "Jardinerie", "", { who: "Alex" }), art1("Piles AA"), art1("Pain", "Supermarché", "Boulangerie", { ok: true })];
const BOUGHT = [["Lait", "Supermarché", "Frais"], ["Lardons", "Supermarché", "Boucherie et poisson"], ["Lentilles", "Supermarché", "Épicerie"], ["Beurre", "Supermarché", "Frais"], ["Bananes", "Supermarché", "Fruits et légumes"], ["Pain", "Supermarché", "Boulangerie"], ["Croquettes", "Supermarché", "Animaux"], ["Pansements", "Pharmacie", ""], ["Engrais", "Jardinerie", ""], ["Riz", "Supermarché", "Épicerie"], ["Saucisses fumées", "Supermarché", "Boucherie et poisson"], ["Oignons", "Supermarché", "Fruits et légumes"]];
const todo = () => SHOP.filter((x) => !x.ok || x.going), basket = () => SHOP.filter((x) => x.ok && !x.going);
let t4, dup = false;
/* « 3 avocats », « lait x2 », « 500 g de riz » remplissent la quantité */
function parseItem(v) {
  let m = v.match(/^(\d+(?:[.,]\d+)?(?:\s?(?:kg|g|l|cl|ml|paquets?|packs?|boîtes?|bouteilles?))?)\s+(?:de\s|d')?(.+)$/i); if (m) return [up(m[2]), m[1]];
  m = v.match(/^(.+?)\s+x\s?(\d+)$/i); return m ? [up(m[1]), m[2]] : [up(v), ""];
}
function addItem(v, store = st, q = "", quiet) {
  const [n, pq] = q ? [up(v), q] : parseItem(v), old = SHOP.find((x) => !x.ok && x.n.toLowerCase() === n.toLowerCase()); dup = !!old; if (old) { if (pq) old.q = pq; if (!quiet) flash(old); return old; }
  const k = BOUGHT.find((b) => b[0].toLowerCase() === n.toLowerCase()), x = art1(n, store || k?.[1] || "", k?.[2] || "", { q: pq }); SHOP.push(x); if (!quiet) flash(x); return x;
}
/* L'article ajouté reste sous le champ quelques secondes, avec ses magasins */
function flash(x) { just = x.id; clearTimeout(t4); t4 = setTimeout(() => { if (just !== x.id) return; just = -1; calm(); }, 9000); }
/* Redessine les courses, sauf pendant une saisie : on attend alors que le champ soit quitté */
const calm = () => { const a = document.activeElement; if (a?.matches?.(".ful input") && (a.value || a.dataset.qty)) setTimeout(calm, 800); else refresh(); };
const justBox = () => { const x = SHOP.find((y) => y.id === just); return x ? `<div class="jb" role="status"><p><b>${esc(x.n)}</b>${x.q ? `, ${esc(x.q)}` : ""} : ${dup ? "déjà dans la liste" : "ajouté"}. Où l'acheter ?</p><div class="chs">${STORES.map((s) => `<button class="sug" data-put="${x.id}|${esc(s)}" aria-pressed="${x.s === s}">${esc(s)}</button>`).join("")}</div></div>` : ""; };
function shopRow(x) {
  return `<div class="rw sh ${x.ok ? "dn2" : ""} ${just === x.id ? "just" : ""}"><button class="ck ${x.ok ? "on" : ""}" data-buy="${x.id}" aria-label="${x.ok ? "Décocher" : "Cocher"} « ${esc(x.n)} »">${x.ok ? "✓" : ""}</button><button class="go" data-item="${x.id}" aria-label="Modifier « ${esc(x.n)} »"><b>${esc(x.n)}</b>${x.who ? `<small>ajouté par ${x.who}</small>` : ""}</button>
    ${x.ok ? `<small>${esc(x.q)}</small>` : `<input class="qt" data-qty="${x.id}" value="${esc(x.q)}" placeholder="Qté" aria-label="Quantité de « ${esc(x.n)} »">`}<button class="rm" data-rmitem="${x.id}" aria-label="Retirer « ${esc(x.n)} » de la liste">✕</button></div>`;
}
function storeCol(s) {
  const l = todo().filter((x) => x.s === s), by = [...AISLES, ...new Set(l.map((x) => x.a).filter((a) => a && !AISLES.includes(a))), ""];
  return `<section class="grp sc"><h3>${esc(s || "N'importe où")} <small>${l.length || ""}</small></h3>${by.map((a) => { const r = l.filter((x) => x.a === a); return r.length ? (a || l.some((x) => x.a) ? `<h4>${esc(a || "Sans rayon")}</h4>` : "") + r.map(shopRow).join("") : ""; }).join("") || "<p>Rien à acheter ici.</p>"}
    ${dev === "desk" && !st ? `<form class="here" data-sub="shop" data-store="${esc(s)}"><input class="sin" aria-label="Ajouter chez ${esc(s || "n'importe où")}" placeholder="Ajouter ici" data-addin="${esc(s)}"></form>` : ""}</section>`;
}
const basketHtml = () => `${basket().map(shopRow).join("") || "<p>Le panier est vide.</p>"}${basket().length ? `<button class="btn o" style="margin-top:18px;width:100%" data-clear>Vider le panier</button>` : ""}`;
rubrique({ k: "courses", n: "Courses", c: "pink", size: "L", ajout: ["Un article à acheter", "La liste de courses", 'data-o="courses"'],
  mini: () => ["co", `<h2>Courses</h2>${todo().length ? `<div class="line">${todo().slice(-(dev === "phone" ? 4 : 6)).map((x) => `<span>${esc(x.n)}</span>`).join("")}</div>` : '<p class="s">Rien à acheter</p>' + art("courses")}`],
  page: () => { const list = st ? [st, ""] : [...STORES, ""], vis = list.filter((s) => todo().some((x) => x.s === s) || (dev === "desk" && !st)), b = basket().length;
    return `${head("courses", `${dev === "desk" ? '<button class="btn o" data-v="stores">Magasins</button>' : ""}${dev === "phone" ? `<button class="btn" data-v="basket" ${b ? "" : "hidden"}>Panier ${b}</button>` : ""}`)}<div class="tb crs">
      <nav class="stores" aria-label="Magasins">${["", ...STORES].map((s) => `<button class="sug" data-store="${esc(s)}" aria-pressed="${st === s}">${esc(s || "Tout")}</button>`).join("")}<button class="sug" data-v="store" aria-label="Nouveau magasin">+</button>${dev === "phone" ? '<button class="sug" data-v="stores">Gérer</button>' : ""}</nav>
      <div class="stick"><form class="addf" data-sub="shop"><input class="sin" data-addin="main" role="combobox" aria-expanded="false" aria-label="Ajouter un article" autocomplete="off" enterkeyhint="done" placeholder="${st ? `Ajouter chez ${esc(st)}…` : "Ajouter un article…"}"><button class="btn" aria-label="Ajouter">+</button></form><ul class="prop" hidden></ul>${justBox()}</div>${DEMO.offline ? '<p class="note">Pas de réseau : tes coches partiront à son retour.</p>' : ""}
      <div class="crsg"><div class="scs">${vis.map(storeCol).join("") || empty(st ? `Rien à acheter chez ${esc(st)}` : "Rien à acheter", "Tape un article ci-dessus : tout le foyer le voit aussitôt.")}</div>${dev === "desk" ? `<aside class="bkt"><h3>Dans le panier <small>${b || ""}</small></h3>${basketHtml()}</aside>` : ""}</div></div>`; } });
VOLETS.basket = { side: true, html: () => side("Dans le panier", basketHtml()) };
VOLETS.item = { form: true, side: true, html: (o) => { const x = SHOP.find((y) => y.id === o.id), al = [...new Set([...AISLES, ...SHOP.map((y) => y.a).filter(Boolean)])];
  return formPg("item", x.n, fr("Article", inp("n", x.n, "", "maxlength=80")) + fr("Quantité", inp("q", x.q, "2, 500 g, un gros…")) + frBox("Magasin", pills("s", [["", "N'importe où"], ...STORES.map((s) => [s, s])], x.s)) + frBox("Rayon", pills("a", [["", "Sans rayon"], ...al.map((a) => [a, a])], x.a)) + fr("Autre rayon", inp("a2", "", "Ex. Bébé")), "Enregistrer", { danger: `<button type="button" class="lk" data-rmitem="${x.id}">Retirer de la liste</button>` }); } };
VOLETS.stores = { side: true, html: () => side("Magasins", STORES.map((s) => line(`data-v="store" data-arg="${esc(s)}"`, s, plural(todo().filter((x) => x.s === s).length, "article") + " à acheter", "<span>Modifier</span>")).join("") + `<button class="btn" style="margin-top:20px" data-v="store">+ Ajouter un magasin</button>`) };
VOLETS.store = { form: true, side: true, html: (o) => formPg("store", o.arg ? `Modifier ${o.arg}` : "Nouveau magasin", fr("Nom", inp("n", o.arg || "", "Supermarché, pharmacie…")), o.arg ? "Enregistrer" : "Ajouter", { danger: o.arg ? `<button type="button" class="lk" data-delstore="${esc(o.arg)}">Supprimer ce magasin</button>` : "" }) };
Object.assign(ACT, {
  store: (v) => { st = v; just = -1; paint(); }, buy: (v) => { const x = SHOP.find((y) => y.id === +v); x.ok = !x.ok; x.going = x.ok; just = -1; refresh(); if (x.ok) { toast(DEMO.offline ? `${x.n} : envoyé au retour du réseau` : `${x.n} : dans le panier`, () => { x.ok = x.going = false; }); setTimeout(() => { x.going = false; calm(); }, 2000); } },
  item: (v) => push("item", { id: +v }), put: (v) => { const [i, s] = v.split("|"); SHOP.find((y) => y.id === +i).s = s; just = -1; paint(); },
  rmitem: (v) => { const i = SHOP.findIndex((y) => y.id === +v), x = SHOP[i]; SHOP.splice(i, 1); if (OV.at(-1)?.type === "item") OV.pop(); refresh(); paintOv(); toast(`« ${x.n} » retiré de la liste`, () => SHOP.splice(i, 0, x)); },
  clear: () => { const old = SHOP, n = basket().length; SHOP = todo(); if (OV.at(-1)?.type === "basket") OV.pop(); refresh(); paintOv(); toast(`Panier vidé (${n})`, () => { SHOP = old; }); },
  delstore: (v) => ask(`Supprimer « ${v} » ?`, "Supprimer", () => { STORES = STORES.filter((s) => s !== v); SHOP.forEach((x) => { if (x.s === v) x.s = ""; }); if (st === v) st = ""; OV.pop(); refresh(); paintOv(); toast("Magasin supprimé"); }, "Ses articles restent dans la liste, « N'importe où »."),
  prop: (v) => { addItem(v); paint(); $("[data-addin=main]").focus(); }
});
Object.assign(SUB, {
  shop: (f) => { const i = $("input", f), v = i.value.trim(); if (!v) return; addItem(v, f.dataset.store ?? st, "", f.dataset.store !== undefined); const k = i.dataset.addin; paint(); $(`[data-addin="${CSS.escape(k)}"]`)?.focus({ preventScroll: true }); },
  item: (f, o) => { if (!need(f, "n", "Donne un nom à l'article.")) return; const x = SHOP.find((y) => y.id === o.id), d = new FormData(f); Object.assign(x, { n: d.get("n").trim(), q: d.get("q").trim(), s: d.get("s"), a: d.get("a2").trim() || d.get("a") }); pop(); paint(); toast(`« ${x.n} » enregistré`); },
  store: (f, o) => { if (!need(f, "n", "Donne un nom au magasin.")) return; const v = f.elements.n.value.trim(); if (o.arg) { STORES = STORES.map((s) => s === o.arg ? v : s); SHOP.forEach((x) => { if (x.s === o.arg) x.s = v; }); } else STORES.push(v); st = o.arg ? st : v; pop(); refresh(); toast(`Magasin « ${v} » enregistré`); }
});
document.addEventListener("input", (e) => { if (e.target.dataset?.addin !== "main") return; const v = e.target.value.trim().toLowerCase(), l = v.length < 2 ? [] : BOUGHT.filter((b) => b[0].toLowerCase().includes(v)).slice(0, 5), u = $(".prop"); u.hidden = !l.length; e.target.setAttribute("aria-expanded", !!l.length);
  u.innerHTML = l.map(([n, s, a]) => `<li><button data-prop="${esc(n)}"><b>${esc(n)}</b><small>${todo().some((x) => x.n === n) ? "déjà dans la liste" : esc([s, a].filter(Boolean).join(", "))}</small></button></li>`).join(""); });
document.addEventListener("change", (e) => { if (e.target.dataset?.qty) SHOP.find((x) => x.id === +e.target.dataset.qty).q = e.target.value.trim(); });
