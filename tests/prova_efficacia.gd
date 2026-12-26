extends SceneTree
## Armi diverse, effetti diversi: le regole di DatiArmi.CONTRO sui mostri veri.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_efficacia.gd

const U := 29.0
## specie -> [script, stato da tenere per stare al riparo ("" = già riparato appena nato)]
const RIPARATI := {
	"corazza": ["mostro", ""], "scarabeo": ["mostro", "parata"], "geode": ["creatura_porto", "chiusa"],
	"slittone": ["b3_creatura", "scivolata"], "riccio": ["montagna/creatura_montagna", "palla"],
	"rocchetto": ["creatura_monte2", "carica"], "chiocciola": ["grotta/creatura_grotta", "chiusa"],
	"lepisma": ["c3_creatura", "riflesso"], "tarantola": ["vetro2/creatura_folgoriti", "chiusa"],
	"patella": ["condotte/creatura_condotte", "chiusa"], "gargolla": ["citta/creatura_citta", "statua"]}
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Dati: GDScript


func _initialize() -> void:
	await process_frame
	Dati = load("res://scripts/dati_armi.gd")
	liv = load("res://tests/sala_grotta.gd").new()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	nives.set_physics_process(false)
	nives.global_position = Vector2(0, -2)
	_prova_tabella()
	for s in RIPARATI:
		await _prova_riparo(s)
	await _prova_doppio_e_meta()
	await _prova_disco()
	var orfana = load("res://scripts/paguro.gd").Parte.new()
	liv.add_child(orfana)
	orfana.boss = Node.new()
	orfana.boss.free()
	_verifica("un pezzo di boss rimasto solo non ferma il gioco", Dati.colpisci(orfana, 1, "rosa"))
	print("TUTTO BENE" if falliti == 0 else "FALLITI: %d" % falliti)
	quit(falliti)


func _prova_tabella() -> void:
	var strane := []
	for id in Dati.CONTRO:
		var c: Dictionary = Dati.contro(id)
		for a in c["migliori"] + c["inefficaci"]:
			if not Dati.ARMI.has(a) or Dati.BIOMA_ARMA[a] > Dati.CONTRO[id]["bioma"] and a != Dati.CONTRO[id].get("ideale") or a in c["migliori"] and a in c["inefficaci"]:
				strane.append([id, a])
	_verifica("ogni consiglio parla di armi vere, già trovabili e senza contraddirsi", strane.is_empty(), strane)
	for id in ["geode", "chiocciola"]:
		_verifica("%s: l'arma ideale è l'Eco" % id, Dati.contro(id)["migliori"] == ["eco"], Dati.contro(id))
	var senza := []
	for id in Dati.CONTRO:
		if "rosa" in Dati.CONTRO[id].get("inefficaci", []) and "dischi" in Dati.CONTRO[id].get("inefficaci", []) and Dati.CONTRO[id]["bioma"] == 0:
			senza.append(id)
	var forti := []
	for v in load("res://scripts/schede/bestiario.gd").VOCI:
		if not Dati.CONTRO.has(v["id"]) and not v["id"] in ["medusa", "vescia"] or v.has("boss") and "rosa" in Dati.CONTRO[v["id"]].get("migliori", []):
			forti.append(v["id"])
	_verifica("ogni mostro dell'enciclopedia è in tabella e la Rosa non è la migliore contro nessun boss", forti.is_empty(), forti)
	_verifica("nel mare prosciugato una delle due armi di partenza basta sempre", senza.is_empty(), senza)


func _prova_riparo(s: String) -> void:
	var metallo: bool = Dati.CONTRO[s]["guscio"] == "metallo"
	for a in ["dischi", "rosa", "fascio", "eco", "folgore", "valanga", "calamita"]:
		var m := _mostro(s, RIPARATI[s][0])
		await process_frame
		m.set_process(false)
		m.set_physics_process(false)
		m.set("_nives", nives)
		var stato: String = RIPARATI[s][1]
		if stato != "":
			m.set("_stato" if "_stato" in m else "stato", stato)
		for v in {"_esposto": true, "verso": -1, "_dir": -1.0, "_tempo": 9.0}:
			if v in m:
				m.set(v, {"_esposto": true, "verso": -1, "_dir": -1.0, "_tempo": 9.0}[v])
		if not m.guscio_chiuso():
			_verifica("%s: è riparato" % s, false, stato)
			m.free()
			return
		m.vita = 50
		var consumato: bool = Dati.colpisci(m, 3, a)
		var ferito: bool = m.vita < 50
		var aperto: bool = not m.guscio_chiuso()
		match a:
			"dischi":
				_verifica("%s: il Disco rimbalza" % s, not consumato and not ferito and not aperto, [consumato, m.vita])
			"fascio":
				_verifica("%s: chiuso, la Torcia non fa niente" % s, not ferito and not aperto, m.vita)
			"rosa":
				_verifica("%s: la scheggia è parata" % s, consumato and not ferito, m.vita)
			"eco":
				_verifica("%s: l'Eco attraversa il riparo" % s, m.vita == (44 if s in ["geode", "chiocciola"] else 47) or s == "lepisma" and ferito, m.vita)
			"folgore":
				_verifica("%s: la Folgore %s" % [s, "passa nel metallo" if metallo else "è parata"], ferito == metallo, m.vita)
			"valanga":
				_verifica("%s: la Valanga lo sfonda" % s, ferito or aperto, m.vita)
			"calamita":
				_verifica("%s: la Calamita %s" % [s, "strappa il metallo" if metallo else "è parata"], (ferito or aperto) == metallo, m.vita)
		m.free()


func _prova_doppio_e_meta() -> void:
	var m := _mostro("ariete", "montagna/creatura_montagna")
	await process_frame
	m.set_physics_process(false)
	m.vita = 50
	Dati.colpisci(m, 3, "valanga")
	_verifica("l'arma migliore fa il doppio", m.vita == 44, m.vita)
	Dati.colpisci(m, 3, "dischi")
	Dati.colpisci(m, 3, "dischi")
	_verifica("l'arma inefficace fa metà, senza perdere i resti", m.vita == 41, m.vita)
	Dati.colpisci(m, 1, "rosa")
	_verifica("le altre fanno il danno normale", m.vita == 40, m.vita)
	m.free()
	for s in ["falena", "scarabeo"]:
		m = _mostro(s, "mostro")
		await process_frame
		m.set_physics_process(false)
		var vita: int = m.vita
		Dati.colpisci(m, 3, "fascio")
		_verifica("%s: allo scoperto, immune alla Torcia" % s, not m.guscio_chiuso() and m.vita == vita, m.vita)
		m.free()


## Un Disco vero contro la Corazza: torna indietro e non consuma lo scudo; alle spalle ferisce.
func _prova_disco() -> void:
	for davanti in [true, false]:
		var m := _mostro("corazza", "mostro", 5.0)
		await process_frame
		m.set_process(false)
		m.set_physics_process(false)
		m._dir = -1.0 if davanti else 1.0
		var vita: int = m.vita
		var d = load("res://scripts/disco.gd").new()
		liv.add_child(d)
		d.global_position = Vector2(1.5 * U, -1.2 * U)
		var indietro := false
		for i in 40:
			await physics_frame
			if is_instance_valid(d) and not d.is_queued_for_deletion():
				indietro = indietro or d.velocity.x < 0.0
		if davanti:
			_verifica("il Disco torna indietro dallo scudo della Corazza", indietro and m.vita == vita and m._colpi_parati == 0, [indietro, m.vita, m._colpi_parati])
		else:
			_verifica("alle spalle il Disco la ferisce", m.vita < vita and not indietro, [indietro, m.vita])
		m.free()
		if is_instance_valid(d):
			d.free()


func _mostro(s: String, script: String, x := 6.0) -> Node2D:
	var m: Node2D = load("res://scripts/%s.gd" % script).new()
	m.specie = s
	m.position = Vector2(x * U, 0)
	liv.add_child(m)
	return m


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	print(("ok   " if ok else "NO   ") + nome + ("" if ok else "  -> " + str(dato)))
	if not ok:
		falliti += 1
