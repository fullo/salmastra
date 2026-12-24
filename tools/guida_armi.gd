extends SceneTree
## Riscrive la guida alle armi (docs/armi.md e i dati di docs/armi/schema.html) da scripts/dati_armi.gd.
##   godot --headless --path . -s tools/guida_armi.gd
##   node tools/guida_armi.js      (rifà i disegni)

const Dati := preload("res://scripts/dati_armi.gd")
const ORDINE := ["rosa", "dischi", "fascio", "valanga", "eco", "folgore", "calamita"]
const ROMANI := ["I", "II", "III", "IV", "V"]
const RIGHE := [["Gittata", "gittata"], ["Danno per colpo", "danno"], ["Area", "area"], ["Tiri al secondo", "tiri"],
	["Danno al secondo, mostri", "mostri"], ["Danno al secondo, boss", "boss"], ["Effetto", "livelli"]]
const INIZIO := """# Le armi di Nives

Nives porta quattro armi alla volta e ne può trovare sette. La Rosa e i Dischi ci sono dall'inizio, le altre si
ricompongono coi pezzi nascosti nei segreti. Ogni arma si potenzia raccogliendo il suo premio mentre la si ha in mano.

- Le distanze sono in unità: Nives è alta 2, lo schermo è largo 22. I disegni sono tutti nella stessa scala.
- «Boss»: undici boss su venti accettano un colpo alla volta, quindi le raffiche che arrivano insieme contano come un
  colpo solo. Gli altri nove subiscono lo stesso danno dei mostri comuni.
- Il danno al secondo contro i mostri è misurato da vicino, con un solo nemico.
"""


func _initialize() -> void:
	await process_frame
	var nomi: Dictionary = root.get_node("/root/Partita").NOMI_ARMI
	var t := INIZIO
	for a in ORDINE:
		var d: Dictionary = Dati.scheda(a)
		t += "\n## %s\n\n%s %s\n\n![%s ai diversi livelli](armi/%s.png)\n\n" % [nomi[a], d["cosa_fa"], d["particolare"], nomi[a], a]
		var livelli: int = d["livelli"].size()
		t += "| | " + " | ".join(ROMANI.slice(0, livelli)) + " |\n|---" + "|---".repeat(livelli) + "|\n"
		for r in RIGHE:
			t += "| **%s** | " % r[0] + " | ".join(d[r[1]].map(_testo)) + " |\n"
	t += "\n---\n\nPagina scritta da `tools/guida_armi.gd` a partire da `scripts/dati_armi.gd`: si corregge lì.\n"
	_scrivi("res://docs/armi.md", t)
	var h := FileAccess.get_file_as_string("res://docs/armi/schema.html")
	var i := h.find("/*DATI*/") + 8
	_scrivi("res://docs/armi/schema.html", h.left(i) + JSON.stringify(Dati.ARMI, "", false) + h.substr(h.find("/*FINE*/")))
	quit()


func _testo(v) -> String:
	return str(v).trim_suffix(".0").replace(".", ",")


func _scrivi(percorso: String, testo: String) -> void:
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(testo)
	f.close()
