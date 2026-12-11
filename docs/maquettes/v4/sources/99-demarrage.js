/* Démarrage */
document.addEventListener("click", (e) => { const b = e.target.closest("button"); if (!b || b.disabled) return; const x = Object.entries(b.dataset).find(([k]) => ACT[k]); if (x) ACT[x[0]](x[1], b); });
document.addEventListener("submit", (e) => { e.preventDefault(); SUB[e.target.dataset.sub]?.(e.target, OV.at(-1)); });
document.addEventListener("input", (e) => { if (e.target.matches("[data-q]")) { q = e.target.value; paint(); } else if (e.target.closest("[data-sub=task]")) { if (e.target.name === "title") { $(".fld .err").hidden = true; $(".fld").classList.remove("bad"); } if (e.target.name === "subj") { const s = $(".sugs"); if (s) s.innerHTML = sugs(e.target.value); } updateForm(); } });
document.addEventListener("scroll", (e) => { const x = e.target; if (!x.classList) return; if (x.classList.contains("reel")) { if (dev === "phone" && open === "today" && W.classList.contains("set") && !stamped) { const it = reelItems()[Math.round(x.scrollLeft / x.clientWidth)]; if (it) cur = it.key; } return; }
  if (x.classList.contains("pg") && $(".bar")) $(".bar").classList.toggle("sc", x.scrollTop > 60); }, true);
addEventListener("keydown", (e) => { if (e.key !== "Escape") return; if (!$(".cf").hidden) unask(); else if (OV.length) leave(); else if (open) go(""); });
document.addEventListener("pointerdown", (e) => { const o = OV.at(-1); if (dev === "desk" && o?.type === "day" && W.contains(e.target) && !e.target.closest("button, .ov, .tst, .cf")) pop(); });
document.addEventListener("input", (e) => { if (e.target.closest(".ov form.x0, .ov .fm")) OV.at(-1).dirty = true; });
let lw = innerWidth; addEventListener("resize", () => { if (small() !== lw < 600) { dev = small() ? "phone" : "desk"; open = ""; OV = []; paintOv(); } if (lw !== innerWidth || !small()) { lw = innerWidth; place(); paint(); } });
MUR.order = ["today", "plants", "agenda", "equip", "house", "courses", "kitchen", "infos", "settings"];
cur = items()[0].key; build(); place(); paint(); if (document.fonts) document.fonts.ready.then(fitTitles);
