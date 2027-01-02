extends SceneTree
## Riscrive la guida alle armi (docs/gameplay/armi.md e i dati di docs/gameplay/armi/schema.html) da scripts/dati_armi.gd.
##   godot --headless --path . -s tools/guida_armi.gd
##   node tools/guida_armi.js      (rifà i disegni)

const Dati := preload("res://scripts/dati_armi.gd")
const ORDINE := ["rosa", "dischi", "fascio", "valanga", "eco", "folgore", "calamita"]
const ROMANI := ["I", "II", "III", "IV", "V"]
const RIGHE := [["Gittata", "gittata"], ["Danno per colpo", "danno"], ["Area", "area"], ["Tiri al secondo", "tiri"],
	["Danno al secondo, mostri", "mostri"], ["Danno al secondo, boss", "boss"], ["Effetto", "livelli"]]
const INIZIO := """# Le armi di Nives

Nives porta quattro armi alla volta e ne può trovare sei, più la Torcia, che ha un tasto suo. La Rosa e i Dischi ci sono dall'inizio, le altre si
ricompongono coi pezzi nascosti nei segreti. Ogni arma si potenzia raccogliendo il suo premio mentre la si ha in mano (la
Torcia sempre).

- Le distanze sono in unità: Nives è alta 2, lo schermo è largo 22. I disegni sono tutti nella stessa scala.
- «Boss»: undici boss su venti accettano un colpo alla volta, quindi le raffiche che arrivano insieme contano come un
  colpo solo. Gli altri nove subiscono lo stesso danno dei mostri comuni.
- La Rosa ha cinque livelli, le altre armi tre. Nel mare prosciugato la Rosa arriva al quarto; dalla montagna in poi
  vale sempre almeno il terzo.
- Il danno al secondo contro i mostri è misurato da vicino, con un solo nemico, senza i vantaggi e gli svantaggi della
  tabella in fondo.
"""
const RIPARI := """
## Quale arma contro quale mostro

L'arma adatta fa il doppio del danno, contro i boss una volta e mezza. Quella inadatta ne fa metà. Chi è segnato come
immune alla Torcia non sente affatto la luce. Le macchine ne sentono al massimo metà, perché il metallo la riflette. Le altre fanno il
danno normale. Contro chi ha un riparo conta solo il riparo: è adatta l'arma che lo supera o lo consuma, inadatta quella
che ci rimbalza sopra. Fanno eccezione il Geode e la Chiocciola lucerna: l'Eco li ferisce il doppio anche da chiusi. Il
Geode si incontra prima di trovare l'Eco: fino ad allora lo si colpisce quando si apre, o con una mina. Solo la Torcia è obbligatoria, per raggiungere i boss ([velo-d-ombra.md](velo-d-ombra.md)).

Alcuni mostri si riparano dietro uno scudo o chiudendosi in un guscio. Finché sono riparati:

| Arma | Che cosa succede |
|---|---|
| **Dischi** | Rimbalzano via senza effetto |
| **Valanga** | Sfonda il riparo, come una mina |
| **Eco** | Attraversa il riparo e ferisce chi c'è dentro |
| **Folgore** | Passa se il riparo è di metallo, altrimenti è parata |
| **Calamita** | Strappa il riparo se è di metallo, altrimenti è parata |
| **Torcia** | Non fa alcun danno, nemmeno al riparo |
| **Rosa** | È parata; certi ripari cedono dopo molti colpi |

Quando il mostro si scopre, ogni arma torna a ferirlo. Le tabelle consigliano solo armi che a quel punto del viaggio
si possono già avere, tranne che per il Geode. Con la Torcia contro un mostro immune si sente solo il suono della parata.
"""
const BIOMI := ["Il mare prosciugato", "La montagna", "La grotta", "Il deserto di vetro", "La città riemersa"]
const Bestiario := preload("res://scripts/schede/bestiario.gd")
const CORTI := {"rosa": "Rosa", "dischi": "Dischi", "fascio": "Torcia", "valanga": "Valanga", "eco": "Eco", "folgore": "Folgore",
	"calamita": "Calamita"}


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
	t += RIPARI
	var voci := {}
	for v in Bestiario.VOCI:
		voci[v["id"]] = v
	for b in BIOMI.size():
		t += "\n### %s\n\n| | Riparo | Adatte | Inadatte |\n|---|---|---|---|\n" % BIOMI[b]
		for id in Dati.CONTRO:
			if Dati.CONTRO[id]["bioma"] == b:
				var c: Dictionary = Dati.contro(id)
				t += "| **%s**%s | %s | %s | %s |\n" % [voci[id]["nome"], " (boss)" if voci[id].has("boss") else "",
					Dati.CONTRO[id].get("guscio", ""), _elenco(c["migliori"]), ", ".join(c["inefficaci"].map(func(a): return CORTI[a] + (" (immune)" if a in c["immuni"] else "")))]
	t += "\n---\n\nPagina scritta da `tools/guida_armi.gd` a partire da `scripts/dati_armi.gd`: si corregge lì.\n"
	_scrivi("res://docs/gameplay/armi.md", t)
	var h := FileAccess.get_file_as_string("res://docs/gameplay/armi/schema.html")
	var i := h.find("/*DATI*/") + 8
	_scrivi("res://docs/gameplay/armi/schema.html", h.left(i) + JSON.stringify(Dati.ARMI, "", false) + h.substr(h.find("/*FINE*/")))
	quit()


func _elenco(armi: Array) -> String:
	return ", ".join(armi.map(func(a): return CORTI[a]))


func _testo(v) -> String:
	return str(v).trim_suffix(".0").replace(".", ",")


func _scrivi(percorso: String, testo: String) -> void:
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(testo)
	f.close()
