/* Socle : outils communs, mur, volets. Une rubrique se déclare avec rubrique({...}), un volet avec VOLETS.nom. */
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = (t = "") => String(t).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const raw = (x, c = "") => `<svg class="${c}" viewBox="0 0 200 200" aria-hidden="true">${x}</svg>`, svg = (k, c) => raw(SH[k] || pic(k), c);
const art = (k) => svg(k, "a g") + svg(k, "a"), art2 = (s) => raw(pic(s), "a g") + raw(pic(s), "a");
const small = () => innerWidth < (matchMedia("(pointer: coarse)").matches ? 900 : 600), plural = (n, s, p = s + "s") => `${n} ${n > 1 ? p : s}`;
let dev = small() ? "phone" : "desk", open = "", was = "", night = false, t1, t2, t3;
let cur = "", stamped = null, fresh = false, hist = false, q = "", ag = { view: "week", ref: TODAY, sel: null }, OV = [];
const DEMO = { rain: false, offline: false, guest: false };
const RUB = [], VOLETS = {}, ACT = {}, SUB = {}, MUR = { order: [], size: {}, hidden: new Set() };
/* k clé, n nom, c couleur, size L ou M, mini() affiche, page() écran, cls() classe de l'écran, ajout [nom, détail, bouton] pour
   le menu « Que veux-tu ajouter ? », invite si un invité peut la voir. Une rubrique nouvelle se range avant Réglages. */
function rubrique(r) { RUB.push(r); const i = MUR.order.indexOf("settings"); MUR.order.splice(i < 0 ? MUR.order.length : i, 0, r.k); MUR.size[r.k] = r.size || "M"; }
const rub = (k) => RUB.find((r) => r.k === k), nameOf = (k) => rub(k).n, shown = () => MUR.order.filter((k) => !MUR.hidden.has(k) && !(DEMO.guest && !rub(k).invite)).map(rub);

/* Morceaux de page */
const ls = (a) => `<ul class="ls">${a.map(([x, y = ""]) => `<li><div><span>${x}</span><span>${y}</span></div></li>`).join("")}</ul>`;
const plus1 = (h) => dev === "phone" ? h.replace(/>\+ ([^<]+)</g, ' aria-label="Ajouter : $1">+<') : h;
const head = (k, btns = "") => `<div class="th"><h2>${nameOf(k)}</h2>${plus1(btns)}</div>`;
const tool = (k, btns, body) => `${head(k, btns)}<div class="tb">${body}</div>`;
const line = (attrs, title, sub = "", right = "", pre = "") => `<div class="rw">${pre}<button class="go" ${attrs}><b>${esc(title)}</b>${sub ? `<small>${sub}</small>` : ""}</button>${right}</div>`;
const tileOf = (c, s) => `<span class="tl ${c}" style="--c:var(--pb)">${SH[s] ? svg(s) : raw(pic(s))}</span>`;
const pgHead = (t, sub = "") => `<div class="dh"><div><h2>${esc(t)}</h2>${sub ? `<p>${sub}</p>` : ""}</div><button class="x" data-close aria-label="Fermer">✕</button></div>`;
const side = (t, body, sub) => `<div class="pg"><div class="tb">${pgHead(t, sub)}${body}</div></div>`;
const poster = (t, sub, color, pict, body) => `<div class="pg"><div class="bh ${color}"><button class="x" data-close aria-label="Fermer">✕</button><h2 lang="fr">${esc(t)}</h2><p>${esc(sub)}</p>${raw(pict)}</div><div class="tb">${body}</div></div>`;
let fid = 0; const fr = (label, ctl, hint = "") => { const id = "c" + fid++; return `<div class="fr"><label for="${id}">${label}</label><div>${ctl.replace(/<(input|select|textarea)/, `<$1 id="${id}"`)}${hint ? `<p class="hp">${hint}</p>` : ""}</div></div>`; };
const inp = (name, v = "", ph = "", more = "") => `<input name="${name}" value="${esc(v)}" placeholder="${esc(ph)}" ${more}>`;
const sel = (name, list, v) => `<select name="${name}">${list.map(([k, n]) => `<option value="${esc(k)}" ${k === v ? "selected" : ""}>${esc(n)}</option>`).join("")}</select>`;
const pills = (name, list, v) => `<div class="chs">${list.map(([k, n]) => `<label><input type="radio" name="${name}" value="${esc(k)}" ${k === v ? "checked" : ""}>${esc(n)}</label>`).join("")}</div>`;
const tick = (name, on, label, hint = "", v = "1") => `<label class="crit"><input type="checkbox" name="${name}" value="${esc(v)}" ${on ? "checked" : ""}><span><b>${label}</b>${hint}</span></label>`;
const frBox = (label, body) => `<div class="fr" role="group" aria-label="${label}"><span class="lb">${label}</span><div>${body}</div></div>`;
const formPg = (sub, title, body, ok, o = {}) => `<div class="pg fm one"><form data-sub="${sub}" novalidate autocomplete="off"><div class="ti"><h2>${esc(title)}</h2><button type="button" class="x" data-close aria-label="Fermer">✕</button></div>${body}${o.danger || ""}<div class="sv"><button type="button" class="btn o" data-close>Annuler</button><button class="btn">${ok}</button></div></form></div>`;
const need = (f, name, text) => f.elements[name].value.trim() ? true : fail(f, name, text);
const isMail = (f) => /^\S+@\S+\.\S+$/.test(f.elements.m.value.trim()) ? true : fail(f, "m", "Vérifie l'adresse e-mail.");
const fail = (f, name, text) => { const i = f.elements[name][0] || f.elements[name]; let e = i.parentNode.querySelector(".err"); if (!e) { e = document.createElement("p"); e.className = "err"; e.setAttribute("role", "alert"); i.after(e); } e.textContent = text; i.parentNode.classList.add("bad"); i.focus(); return false; };
const empty = (t, b, btn = "") => `<div class="emp"><h3>${t}</h3><p>${b}</p>${btn}</div>`;
const go1 = (attrs, t, o = "") => `<button class="btn ${o}" ${attrs}>${t}</button>`;

/* Le mur : 8 colonnes sur ordinateur, 4 sur téléphone. Les affiches se rangent dans l'ordre, et celles qui bordent un
   trou s'étirent : n'importe quel nombre de rubriques remplit le mur. Au-delà de l'écran, le mur défile. */
function wall(w, h) {
  const cols = dev === "desk" ? 8 : 4, grid = [], out = {}, at = (x, y) => grid[y]?.[x], set = (x, y, v) => { (grid[y] ||= [])[x] = v; };
  const free = (x, y, cw, ch) => { for (let j = y; j < y + ch; j++) for (let i = x; i < x + cw; i++) if (i >= cols || at(i, j)) return false; return true; };
  shown().forEach(({ k }) => { const [cw, ch] = k === "today" ? [4, 3] : MUR.size[k] === "L" ? [2, 2] : [2, 1];
    for (let y = 0; ; y++) { let x = 0; while (x < cols && !free(x, y, cw, ch)) x++; if (x >= cols) continue; out[k] = [x, y, cw, ch]; for (let j = y; j < y + ch; j++) for (let i = x; i < x + cw; i++) set(i, j, k); break; } });
  const rows = grid.length; Object.entries(out).reverse().forEach(([k, b]) => {
    while (free(b[0] + b[2], b[1], 1, b[3])) { for (let j = 0; j < b[3]; j++) set(b[0] + b[2], b[1] + j, k); b[2]++; }
    while (b[0] > 0 && free(b[0] - 1, b[1], 1, b[3])) { b[0]--; b[2]++; for (let j = 0; j < b[3]; j++) set(b[0], b[1] + j, k); }
    while (b[1] + b[3] < rows && free(b[0], b[1] + b[3], b[2], 1)) { for (let i = 0; i < b[2]; i++) set(b[0] + i, b[1] + b[3], k); b[3]++; } });
  const u = Math.max(dev === "desk" ? 155 : 98, h / rows), cw = w / cols; return Object.fromEntries(Object.entries(out).map(([k, b]) => [k, [b[0] * cw, b[1] * u, b[2] * cw, b[3] * u]]));
}
const W = $(".W");
function tiles() { $(".wl0").innerHTML = shown().map(({ k, n, c, pic: p }) => `<section class="T ${c}" data-k="${k}"><div class="mini dots"></div><div class="ful"></div><div class="ico">${svg(p || k)}<b>${n}</b><button class="hit" style="position:absolute;inset:0" data-o="${k}" aria-label="${n}"></button></div></section>`).join(""); }
function build() {
  W.innerHTML = `<div class="wl0"></div><button class="see" data-o="" aria-label="Retour au mur" title="Retour au mur"><i>${"<s></s>".repeat(9)}</i></button><div class="hr" aria-current="page" hidden></div><div class="ov" role="dialog" hidden></div><div class="cf" hidden></div><div class="tst" role="status" hidden></div>`; tiles();
}
function place() {
  const phone = dev === "phone", fs = small(), w = phone ? (fs ? innerWidth : 360) : 1280, h = phone ? (fs ? innerHeight : 740) : 800, st = $("#st"); st.className = dev + (DEMO.guest ? " ro" : "");
  document.body.classList.toggle("full", fs); $$("[data-d]").forEach((b) => b.setAttribute("aria-pressed", b.dataset.d === dev)); W.style.width = w + "px"; W.style.height = h + "px";
  const k = phone ? 1 : Math.min(1, st.clientWidth / w), f = $(".fitb"); f.style.width = w * k + "px"; f.style.height = h * k + "px"; W.style.transform = k < 1 ? `scale(${k})` : "none";
  W.classList.toggle("wall", !open); W.classList.toggle("fold", !!open); W.classList.remove("set"); const L = wall(w, h), list = shown().map((r) => r.k), rail = list.length > 13 ? [...list.filter((x) => x !== "settings").slice(0, 12), "settings"] : list, u = (h - 72) / rail.length;
  $$(".T", W).forEach((e) => { const c = e.dataset.k, on = c === open; let a = L[c]; e.classList.toggle("on", on); e.classList.toggle("was", c === was && !open);
    if (on) a = phone ? [0, 0, w, h] : [84, 0, 1196, 800]; else if (open && !phone) { const i = rail.indexOf(c); a = i < 0 ? [-90, 72, 84, u] : [0, 72 + u * i, 84, u + .5]; } ["left", "top", "width", "height"].forEach((p, j) => { e.style[p] = a[j] + "px"; });
    $(".mini", e).inert = !!open; $(".ful", e).inert = !on; $(".ico", e).inert = !open || on || phone; });
  const hr = $(".hr", W), or = open && rub(open); hr.hidden = !open || phone || !rail.includes(open); if (or) { hr.className = "hr " + or.c; hr.style.cssText = `top:${72 + u * rail.indexOf(open)}px;height:${u}px`; hr.innerHTML = svg(or.pic || or.k) + `<b>${or.n}</b>`; }
  $(".see").inert = !open; clearTimeout(t2); t2 = setTimeout(() => { W.classList.add("set"); fitTitles(); if (open === "today") slide(); }, 650);
}
function fitTitles() { $$(".td").forEach((e) => { const b = $(".box", e), h = $("h3", e); if (!b || !b.clientWidth) return; let s = 150; do h.style.fontSize = s + "px"; while ((h.offsetHeight > b.clientHeight || h.scrollWidth > b.clientWidth + 1) && (s -= 2) > 20); }); }
function paint(next) {
  const a = document.activeElement, key = a?.dataset && Object.entries(a.dataset)[0], inQ = a?.matches?.("[data-q]") ? a.selectionStart : null, typed = a?.dataset?.addin !== undefined ? a.value : "";
  shown().forEach((r) => { const e = $(`.T[data-k=${r.k}]`), m = $(".mini", e), f = $(".ful", e), [cls, html] = r.mini();
    m.className = `mini dots w-${r.k} ${cls} ${next && r.k === "today" ? "next" : ""}`; m.innerHTML = html + `<button class="hit" data-o="${r.k}" aria-label="${r.n}"></button>`;
    const y = f.scrollTop, l = $(".reel", f)?.scrollLeft || 0, sx = $(".stores", f)?.scrollLeft || 0; f.className = "ful " + (r.cls?.() ?? "tool"); f.innerHTML = r.page(); f.scrollTop = y; if ($(".reel", f)) $(".reel", f).scrollLeft = l; if ($(".stores", f)) $(".stores", f).scrollLeft = sx;
    if (r.k === "today") { const it = current(); e.className = `T ${it && !open ? color(it.title) : "yellow"} ${open === "today" ? "on" : ""} ${was === "today" && !open ? "was" : ""}`; } });
  fitTitles(); if (inQ !== null) { const i = $("[data-q]"); if (i) { i.focus(); i.setSelectionRange(inQ, inQ); } } else if (key && !document.contains(a)) { const f = $$(`[data-${key[0].replace(/[A-Z]/g, (c) => "-" + c.toLowerCase())}="${CSS.escape(key[1])}"]`).find((x) => x.offsetParent && !x.closest("[inert]")); if (f) { f.focus({ preventScroll: true }); if (typed) f.value = typed; } }
}
/* Icônes que tout le monde reconnaît, sans texte à l'écran ; le nom reste lu par les lecteurs d'écran et au survol.
   edit(o) et del(o) d'un volet : attributs du crayon et de la corbeille, posés en bas de l'affiche ou de la photo. */
const ICONS = { edit: "M4 20l1-5L16 4l4 4L9 19zM13 7l4 4", trash: "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5", star: "M12 3l2.7 5.8 6.3.8-4.600 4.400 1.200 6.200L12 17.200 6.400 20.200l1.200-6.200L3 9.600l6.300-.8z", eye: "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z", off: "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6zM4 3l16 18", copy: "M9 9h11v11H9zM5 15H4V4h11v1", phone: "M5 4h4l2 5-2.500 1.500a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z", cal: "M4 5h16v15H4zM4 10h16M8 3v4M16 3v4" };
const PENCIL = `<svg class="pen" viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS.edit}"/></svg>`;
const ib = (icon, label, attrs, cls = "") => `<button type="button" class="ib ${cls}" ${attrs} aria-label="${esc(label)}" title="${esc(label)}"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="${ICONS[icon]}"/></svg></button>`;
/* Volets : side (sur le côté), full (toute la page), form (jamais redessiné pendant la saisie) */
function paintOv(enter) {
  const e = $(".ov"), o = OV[OV.length - 1], v = o && VOLETS[o.type]; const loose = o?.type === "day" && dev === "desk"; e.hidden = !o; W.classList.toggle("dayo", loose); $(".wl0").inert = !!o && !loose; $(".see").inert = (!!o && !loose) || !open; if (!o) { e.innerHTML = ""; e._o = null; return; }
  if (v.form && e._o === o) return; const y = e._o === o ? $(".pg", e)?.scrollTop || 0 : 0, a = document.activeElement, key = e.contains(a) && Object.entries(a.dataset)[0]; e._o = o; e.className = `ov ${v.side ? "side" : "full"} ${enter ? "in" : ""}`; e.innerHTML = v.html(o); if ($(".pg", e)) $(".pg", e).scrollTop = y; if (v.after) v.after(o); const h = $("h2", e); e.setAttribute("aria-label", h ? h.textContent : ""); if ($(".pg .x", e)) e.insertAdjacentHTML("beforeend", `<div class="bar"><b>${h ? esc(h.textContent) : ""}</b><button class="x" data-close aria-label="Fermer">✕</button></div>`); if (v.edit && v.edit(o) && $(".bh", e)) $(".bh", e).insertAdjacentHTML("beforeend", `<div class="ibs edit">${ib("edit", "Modifier", v.edit(o))}${ib("trash", "Supprimer", v.del(o))}</div>`); if ($(".bar", e)) $(".bar", e).classList.toggle("sc", y > 60);
  if (enter) { const f = $(v.form && dev === "desk" ? "form input:not([type=radio],[type=checkbox],[type=file])" : ".bar .x", e) || (v.form ? null : $("button", e)); if (f) f.focus({ preventScroll: true }); } else if (key) $(`[data-${key[0].replace(/[A-Z]/g, (c) => "-" + c.toLowerCase())}="${CSS.escape(key[1])}"]`, e)?.focus({ preventScroll: true });
}
const focusOn = (d) => { const f = d && $$(`[data-${d[0].replace(/[A-Z]/g, (c) => "-" + c.toLowerCase())}="${CSS.escape(d[1])}"]`).find((x) => x.offsetParent && !x.closest("[inert]")); if (f) f.focus({ preventScroll: true }); };
const push = (type, o = {}) => { const a = document.activeElement; OV.push({ type, from: a?.dataset && Object.entries(a.dataset)[0], ...o }); paintOv(true); };
const pop = () => { const o = OV.pop(); if (o?.type === "day" && dev === "desk") { ag.sel = null; paint(); } paintOv(false); focusOn(o?.from); };
const popSheet = () => { if (VOLETS[OV.at(-1)?.type]?.form) OV.pop(); OV.pop(); refresh(); paintOv(); };
const leave = () => { if (OV.at(-1)?.dirty) ask("Abandonner la saisie ?", "Abandonner", pop, "Ce que tu as tapé sera perdu."); else pop(); };
const refresh = (next) => { paint(next); if (OV.length) paintOv(false); };
function toast(t, undo) { const e = $(".tst"); run.on = false; clearTimeout(t3); e.hidden = false; e.innerHTML = `<span>${esc(t)}</span>${undo ? "<button>Annuler</button>" : ""}`; if (undo) $("button", e).onclick = () => { e.hidden = true; undo(); refresh(); }; t3 = setTimeout(() => { e.hidden = true; }, undo ? 7000 : 4000); }
const unask = () => { const e = $(".cf"); if (e.hidden) return; e.hidden = true; $$(".wl0, .see, .ov", W).forEach((x) => { x.inert = x._in; }); if (document.contains(e._from)) e._from.focus({ preventScroll: true }); };
let YES = null, lock = 0, run = { on: false }; function ask(t, ok, fn, body = "") { const e = $(".cf"); YES = fn; e._from = document.activeElement; e.hidden = false; $$(".wl0, .see, .ov", W).forEach((x) => { x._in = x.inert; x.inert = true; }); e.innerHTML = `<div role="alertdialog" aria-label="${esc(t)}"><h2>${esc(t)}</h2>${body ? `<p style="margin-top:10px">${body}</p>` : ""}<div class="sv"><button class="btn o" data-no>Revenir</button><button class="btn red" data-yes>${ok}</button></div></div>`; $("[data-no]").focus(); }
function go(k) {
  const sc = $(".wl0"); if (sc.scrollTop && !open) { W.classList.add("still"); $$(".T").forEach((e) => { e.style.top = parseFloat(e.style.top) - sc.scrollTop + "px"; }); sc.scrollTop = 0; void W.offsetWidth; W.classList.remove("still"); }
  seen.clear(); was = open; open = k; OV = []; paintOv(); paint(); place(); if (k) $(`[data-k=${k}] .ful`).scrollTop = 0; const f = k ? $(".see") : $(`[data-k=${was || "today"}] .mini .hit`); if (f) f.focus({ preventScroll: true });
}
const reel = () => $("[data-k=today] .reel"), slide = () => { const r = reel(), i = reelItems().findIndex((x) => x.key === cur); if (r && dev === "phone" && i > 0) r.scrollTo({ left: i * r.clientWidth, behavior: "instant" }); };
function settle() { clearTimeout(t1); stamped = null; fresh = false; }
function complete(key, from) {
  settle(); const l = items(), i = l.findIndex((x) => x.key === key); if (i < 0 || (from && Date.now() < lock)) return; const it = l[i], logs = it.tasks.map(finish); cur = (l[i + 1] || l[0]).key;
  if (from) { stamped = { it, i, logs }; fresh = true; refresh(); fresh = false; lock = Date.now() + 1400; t1 = setTimeout(() => { settle(); refresh(true); setTimeout(refresh, 450); }, 1000); } else refresh();
  /* Plusieurs validations de suite : le message les cumule, et Annuler les reprend toutes */
  if ($(".tst").hidden || !run.on) run = { n: 0, logs: [], key }; run.n++; run.logs.push(...logs); const r = run;
  toast(r.n > 1 ? `${r.n} tâches faites` : `Fait : ${it.title}`, () => { settle(); undoLogs([...r.logs].reverse()); cur = r.key; }); run.on = true;
}
function later(ts) { settle(); const prev = ts.map((t) => [t, t.next]); ts.forEach((t) => { t.next = add(TODAY, 1); }); refresh(); toast("Reporté à demain", () => prev.forEach(([t, d]) => { t.next = d; })); }
let tab = 0;
