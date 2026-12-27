{
  const passo = Math.min(3, Math.floor((innerWidth < 820 ? innerWidth - 60 : innerWidth * .4) / 196 * 4) / 4);  // due pose per riga
  $("#mosse").innerHTML = [["nives-corsa", "Corre"], ["nives-rotola", "Rotola a sfera"], ["nives-corsa_spara", "Spara correndo"], ["nives-vittoria", "Alza la lanterna"]]
    .map(([id, t]) => `<li>${figura(id, passo)}${t}</li>`).join("");
  $("#armi").innerHTML = ARMI.map(a => `<li><img class="pixel" src="sprite/icona-${a.id}.webp" width="24" height="24" alt=""><h4>${a.nome}</h4><p>${a.testo}</p></li>`).join("");
  $("#verme").innerHTML = figura("verme", innerWidth > 1500 ? 4 : 3);
  $("#tappe").innerHTML = TAPPE.map(([n, d]) => `<li>${n} <span>${d}</span></li>`).join("");
  $("#creature").innerHTML = CREATURE.map(c => `<article>${figura(c.id, 2)}<h4>${c.nome}</h4><p>${c.storia}</p></article>`).join("");
  $("#filmati").innerHTML = FILMATI.map(filmato).join("");
  $("#schermate").innerHTML = SCHERMATE.map(s => schermata(s, s[0] === "salina" ? "grande" : "")).join("");
  $("#sistemi").innerHTML = SISTEMI.map(sistema).join("");
  $("#comandi").innerHTML = COMANDI.map(([a, t, j]) => `<li><b>${a}</b><span>${t}</span><span>${j}</span></li>`).join("");
  avvia();

  // Sale nel vento e parallasse del titolo
  const c = $("#polvere"), g = c.getContext("2d"), testa = $("header");
  let grani = [];
  const misura = () => { c.width = innerWidth / 3; c.height = testa.clientHeight / 3; grani = Array.from({ length: innerWidth / 14 }, () => [Math.random() * c.width, Math.random() * c.height, .3 + Math.random()]); };
  misura(); addEventListener("resize", misura);
  c.style.imageRendering = "pixelated";
  const giro = () => {
    if (scrollY < testa.clientHeight) {
      testa.style.setProperty("--y", scrollY);
      g.clearRect(0, 0, c.width, c.height); g.fillStyle = "#fff3dc";
      for (const p of grani) { p[0] += p[2] * .55; p[1] += Math.sin(p[0] / 26) * .12; if (p[0] > c.width) p[0] = 0; g.globalAlpha = p[2] * .5; g.fillRect(p[0] | 0, p[1] | 0, p[2] > 1 ? 2 : 1, 1); }
    }
    requestAnimationFrame(giro);
  };
  if (!FERMO) giro();
}
