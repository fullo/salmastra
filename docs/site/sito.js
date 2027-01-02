// Funzioni comuni: creature animate, schermate a tutto schermo, filmati, collegamenti per scaricare il gioco.
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const SITO = new URL(".", document.currentScript.src).href;  // la cartella dei file, uguale per tutte le lingue
const REPO = "fullo/salmastra", RILASCI = `https://github.com/${REPO}/releases`;
// L'ultima versione pubblicata, con il peso in MB: i pulsanti portano subito a questi file. Aggiornarla a ogni release.
const ULTIMA = "0.9.8", PESI = { macos: ["zip", 66], windows: ["zip", 56], linux: ["zip", 51], android: ["apk", 64] };
const FERMO = matchMedia("(prefers-reduced-motion: reduce)").matches;

function figura(id, scala = 2) {
  const [w, h, n, fps] = SPRITE[id];
  return `<span class="figura" role="presentation" style="--w:${w};--h:${h};--n:${n};--t:${(n / fps).toFixed(2)}s;--s:${scala};background-image:url(${SITO}sprite/${id}.webp)"></span>`;
}

function schermata([id, testo], extra = "") {
  return `<a class="foto ${extra}" href="${SITO}${DIRE.media}schermate/${id}.webp" data-foto><img src="${SITO}${DIRE.media}schermate/${id}.webp" width="640" height="360" loading="lazy" alt="${testo}"><span>${testo}</span></a>`;
}
function filmato([id, testo]) {
  return `<figure class="filmato"><video src="${SITO}${DIRE.media}video/${id}.mp4" poster="${SITO}${DIRE.media}video/${id}.jpg" width="1280" height="720" muted loop playsinline preload="none" ${FERMO ? "controls" : ""}></video><figcaption>${testo}</figcaption></figure>`;
}

// Le figure si muovono e i filmati girano solo mentre si vedono.
const vista = new IntersectionObserver(v => v.forEach(({ target: t, isIntersecting: si }) => {
  if (t.tagName !== "VIDEO") t.classList.toggle("muove", si);
  else if (FERMO) return;
  else if (si) t.play().catch(() => { t.controls = true; });
  else t.pause();
}), { rootMargin: "80px" });
const osserva = (r = document) => $$(".figura, video", r).forEach(e => vista.observe(e));

function galleria() {
  const d = document.createElement("dialog");
  d.className = "visore"; d.setAttribute("aria-label", DIRE.visore);
  d.innerHTML = `<img alt=""><p></p><button type="button" data-v="-1" aria-label="${DIRE.prima}">‹</button><button type="button" data-v="1" aria-label="${DIRE.dopo}">›</button><button type="button" data-v="0" aria-label="${DIRE.chiudi}">×</button>`;
  document.body.append(d);
  let tutte = [], k = 0;
  const mostra = () => { const a = tutte[k]; $("img", d).src = a.href; $("img", d).alt = $("p", d).textContent = $("span", a).textContent; };
  const passa = v => { k = (k + v + tutte.length) % tutte.length; mostra(); };
  document.addEventListener("click", e => {
    const a = e.target.closest("[data-foto]");
    if (!a) return;
    e.preventDefault(); tutte = $$("[data-foto]"); k = tutte.indexOf(a); mostra(); d.showModal();
  });
  d.addEventListener("click", e => { const v = e.target.dataset.v; if (v === "0" || e.target === d) d.close(); else if (v) passa(+v); });
  d.addEventListener("keydown", e => { if (e.key === "ArrowLeft") passa(-1); if (e.key === "ArrowRight") passa(1); });
}

function mioSistema() {
  const u = navigator.userAgent;
  return /Android/.test(u) ? "android" : /iPhone|iPad/.test(u) || (/Mac/.test(u) && navigator.maxTouchPoints > 1) ? null
    : /Mac/.test(u) ? "macos" : /Windows/.test(u) ? "windows" : /Linux/.test(u) ? "linux" : null;
}
const diretto = id => `${RILASCI}/download/${ULTIMA}/salmastra_${ULTIMA}_${id}.${PESI[id][0]}`;
// Se GitHub risponde e c'è una versione più recente di ULTIMA, i pulsanti passano a quella.
async function scarica() {
  const mio = mioSistema(), nome = SISTEMI.find(s => s.id === mio)?.nome;
  $$("[data-sistema]").forEach(a => a.classList.toggle("mio", a.dataset.sistema === mio));
  if (nome) $$("[data-mio]").forEach(a => { a.textContent = `${DIRE.scaricaPer} ${nome}`; });
  $$("[data-versione]").forEach(e => { e.textContent = `${DIRE.versione} ${ULTIMA}`; });
  try {
    const r = await fetch(`https://api.github.com/repos/${REPO}/releases?per_page=10`);
    if (!r.ok) return;
    const ultima = (await r.json()).find(x => !x.draft);
    if (!ultima) return;
    const { tag_name, assets } = ultima;
    $$("[data-versione]").forEach(e => { e.textContent = `${DIRE.versione} ${tag_name}`; });
    for (const s of SISTEMI) {
      const f = assets.find(x => x.name.includes(s.id));
      $$(`[data-sistema="${s.id}"]`).forEach(b => {
        if (f) $("a", b).href = f.browser_download_url;
        $("[data-peso]", b).textContent = f ? `${Math.round(f.size / 1e6)} MB` : `${DIRE.manca} ${tag_name}`;
      });
    }
  } catch { /* restano i file di ULTIMA */ }
}
const sistema = s => `<li data-sistema="${s.id}"><h3>${s.nome}</h3><p>${s.serve}</p><a class="tasto" href="${diretto(s.id)}">${DIRE.scaricaPer} ${s.nome}</a> <small data-peso>${PESI[s.id][1]} MB</small><p class="nota">${s.note}</p></li>`;
const avvia = () => { osserva(); galleria(); scarica(); };
