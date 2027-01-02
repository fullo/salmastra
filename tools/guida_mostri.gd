extends SceneTree
## Riscrive la guida ai mostri: docs/gameplay/mostri.md, i ritratti in docs/gameplay/mostri/ e la pagina docs/gameplay/mostri/schema.html.
## Testi, punti ferita e presenze vengono da scripts/schede/bestiario.gd, le armi da scripts/dati_armi.gd.
##   godot --headless --path . -s tools/guida_mostri.gd

const Dati := preload("res://scripts/dati_armi.gd")
const Bestiario := preload("res://scripts/schede/bestiario.gd")
const USCITA := "res://docs/gameplay/mostri/"
const INIZIO := """# I mostri di Salmastra

Tutti i mostri e i boss, bioma per bioma. È la stessa scheda dell'enciclopedia di gioco, già completa.

- **Punti ferita**: quelli della modalità normale; in difficile sono doppi, nell'inferno tripli. I grandi boss ne hanno
  una riserva per ogni fase.
- **Armi adatte**: fanno il doppio del danno, contro i boss una volta e mezza. Contro chi ha un riparo sono quelle che lo
  superano o lo consumano. **Inadatte**: fanno metà danno, o niente finché il mostro è riparato. **Immune**: mai alcun
  danno.
- Che cosa fa ogni arma contro scudi e gusci sta nella [guida alle armi](armi.md#quale-arma-contro-quale-mostro).
"""
const STILE := """:root{color-scheme:dark;--bg:#2c1229;--pan:#3d1a37;--ink:#fff1e2;--dim:#dfbdb9;--hot:#ffa94d;--line:#6b3a5c}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 "Atkinson Hyperlegible",system-ui,sans-serif;overflow-x:clip}
.band{padding:clamp(24px,4vw,48px) max(16px,4vw)}.in{max-width:1180px;margin:auto}
h1,h2,h3{font-family:"Pixelify Sans","Atkinson Hyperlegible",sans-serif;line-height:1.08;margin:0;font-weight:600}
h1{font-size:clamp(32px,5vw,50px)}h2{font-size:30px;margin:36px 0 14px}h3{font-size:23px}
p{margin:10px 0;max-width:72ch}.dim{color:var(--dim)}
nav{display:flex;flex-wrap:wrap;gap:8px 20px;margin-top:16px}a{color:var(--hot)}
article{background:var(--pan);margin-bottom:14px;padding:16px;display:grid;grid-template-columns:240px minmax(0,1fr);gap:20px}
.rit{display:flex;align-items:center;justify-content:center;min-height:150px;background:linear-gradient(#5b2350,#a8435a 60%,#e9824f)}
.rit img{max-width:100%;max-height:190px;image-rendering:pixelated}
dl{display:flex;flex-wrap:wrap;gap:6px 28px;margin:10px 0 0}dt{color:var(--dim);font-size:14px}dd{margin:0;font-weight:700}
@media(max-width:680px){article{grid-template-columns:minmax(0,1fr)}}"""

var _nomi_armi: Dictionary


func _initialize() -> void:
	await process_frame
	_nomi_armi = root.get_node("/root/Partita").NOMI_ARMI
	var md := INIZIO
	var html := ""
	var indice := ""
	for b in Bestiario.BIOMI.size():
		var bioma: String = Bestiario.BIOMI[b]
		md += "\n## %s\n" % bioma
		html += "<h2 id=\"b%d\">%s</h2>" % [b, bioma]
		indice += "<a href=\"#b%d\">%s</a>" % [b, bioma]
		for v in Bestiario.del_bioma(b):
			var img := _ritratto(v)
			img.save_png(USCITA + v["id"] + ".png")
			var righe := _dati(v)
			md += "\n### %s\n\n![%s](mostri/%s.png)\n\n%s\n\n%s %s\n\n| | |\n|---|---|\n" % [v["nome"], v["nome"], v["id"], v["storia"], v["fa"], v["batte"]]
			html += "<article id=\"%s\"><div class=\"rit\"><img alt=\"%s\" src=\"data:image/png;base64,%s\"></div><div><h3>%s</h3><p class=\"dim\">%s</p><p>%s %s</p><dl>" % [
				v["id"], v["nome"].xml_escape(true), Marshalls.raw_to_base64(img.save_png_to_buffer()), v["nome"].xml_escape(), v["storia"].xml_escape(), v["fa"].xml_escape(), v["batte"].xml_escape()]
			for r in righe:
				md += "| **%s** | %s |\n" % r
				html += "<div><dt>%s</dt><dd>%s</dd></div>" % r
			html += "</dl></div></article>"
	md += "\n---\n\nPagina scritta da `tools/guida_mostri.gd` a partire da `scripts/schede/bestiario.gd` e `scripts/dati_armi.gd`: si corregge lì.\n"
	_scrivi("res://docs/gameplay/mostri.md", md)
	_scrivi(USCITA + "schema.html", """<!DOCTYPE html><html lang="it"><head><meta charset="utf-8"><title>I mostri di Salmastra</title>
<meta name="viewport" content="width=device-width,initial-scale=1">
<link href="https://fonts.googleapis.com/css2?family=Pixelify+Sans:wght@500;600&family=Atkinson+Hyperlegible:wght@400;700&display=swap" rel="stylesheet">
<style>
%s
</style></head><body><header class="band"><div class="in"><h1>I mostri di Salmastra</h1>
<p>Tutti i mostri e i boss, bioma per bioma, con le armi adatte e quelle inadatte.</p>
<p class="dim">Le armi adatte fanno il doppio del danno, contro i boss una volta e mezza; contro chi ha un riparo sono quelle che lo superano o lo consumano. Le inadatte fanno metà danno, o niente finché il mostro è riparato. I punti ferita sono quelli della modalità normale: in difficile sono doppi, nell'inferno tripli.</p>
<nav>%s</nav></div></header><main class="band" style="padding-top:0"><div class="in">%s</div></main></body></html>
""" % [STILE, indice, html])
	quit()


## Le righe della scheda: [voce, valore].
func _dati(v: Dictionary) -> Array:
	var righe := []
	if v.has("boss"):
		righe.append(["Tipo", "Boss di fine livello" if v["boss"] == 1 else "Grande boss"])
		righe.append(["Dove", _nome_stage(v["stage"])])
	else:
		var dove := []
		for s in Bestiario.ESEMPLARI[v["id"]]:
			dove.append("%s (%d)" % [_nome_stage(s), Bestiario.ESEMPLARI[v["id"]][s]])
		righe.append(["Stormi" if v["id"] == "rondine" else "Dove, e quanti", ", ".join(dove)])
	righe.append(["Punti ferita", " + ".join(Bestiario.energia(v).map(func(n): return str(int(n))))])
	var guscio: String = Dati.CONTRO.get(v["id"], {}).get("guscio", "")
	if guscio != "":
		righe.append(["Riparo", guscio])
	var c := Dati.contro(v["id"])
	var immuni: Array = c.get("immuni", [])
	for r in [["Armi adatte", c.get("migliori", [])], ["Armi inadatte", c.get("inefficaci", []).filter(func(a): return not a in immuni)], ["Immune a", immuni]]:
		if not r[1].is_empty():
			righe.append([r[0], ", ".join(r[1].map(func(a): return _nomi_armi[a].split(" ")[0]))])
	return righe


func _nome_stage(n: int) -> String:
	var scena: String = load("res://scripts/gioco.gd").ECOSISTEMI[n / 4][n % 4]
	return Bestiario.iniziale("res://scripts/%s.gd" % scena.get_file().get_basename(), "nome_livello")


## Il primo fotogramma del mostro, o il suo ritratto composto, senza bordi vuoti e ingrandito due volte.
func _ritratto(v: Dictionary) -> Image:
	var pezzi: Array = v["pezzi"] if v.has("pezzi") else [[v["ritratto"][0], Vector2.ZERO, false, v["ritratto"][1]]]
	var tele := []
	var ingombro := Rect2i()
	for p in pezzi:
		var striscia := Image.load_from_file("res://assets/" + p[0])
		striscia.convert(Image.FORMAT_RGBA8)
		var img := striscia.get_region(Rect2i(0, 0, striscia.get_width() / int(p[3]), striscia.get_height()))
		if p[2]:
			img.flip_x()
		var r := Rect2i(Vector2i(p[1]) - img.get_size() / 2, img.get_size())
		ingombro = r if tele.is_empty() else ingombro.merge(r)
		tele.append([img, r.position])
	var foglio := Image.create(ingombro.size.x, ingombro.size.y, false, Image.FORMAT_RGBA8)
	for t in tele:
		foglio.blend_rect(t[0], Rect2i(Vector2i.ZERO, t[0].get_size()), t[1] - ingombro.position)
	foglio = foglio.get_region(foglio.get_used_rect())
	foglio.resize(foglio.get_width() * 2, foglio.get_height() * 2, Image.INTERPOLATE_NEAREST)
	return foglio


func _scrivi(percorso: String, testo: String) -> void:
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(testo)
	f.close()
