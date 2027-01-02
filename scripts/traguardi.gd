extends RefCounted
## Le modalità in cui il gioco è già stato finito (user://traguardi.cfg). Sta fuori dalla partita, che a gioco finito
## si cancella: finirlo una volta apre «difficile» e «inferno» per sempre. Lo usa solo gioco.gd.

static var percorso := "user://traguardi.cfg"


static func finite() -> Array:
	var f := ConfigFile.new()
	if not FileAccess.file_exists(percorso) or f.load(percorso) != OK:
		return []
	var m = f.get_value("traguardi", "finite", [])
	return m.filter(func(x): return x is String and Partita.MODALITA.has(x)) if m is Array else []


## Le armi con cui si è finito il gioco (Partita.eredita), {} se non ce ne sono: servono a chi ricomincia tenendole.
static func eredita() -> Dictionary:
	var f := ConfigFile.new()
	if not FileAccess.file_exists(percorso) or f.load(percorso) != OK:
		return {}
	var d = f.get_value("traguardi", "eredita", {})
	return d if d is Dictionary else {}


## Chi finisce di nuovo con meno armi, o più deboli, non perde quelle di prima.
static func lascia(nuova: Dictionary) -> void:
	var d := nuova.duplicate(true)
	var prima := eredita()
	for a in prima.get("armi_possedute", []):
		if not a in d["armi_possedute"]:
			d["armi_possedute"].append(a)
	for a in prima.get("livelli_armi", {}):
		d["livelli_armi"][a] = maxi(d["livelli_armi"].get(a, 1), prima["livelli_armi"][a])
	d["lanterna_max"] = maxf(d["lanterna_max"], prima.get("lanterna_max", 0.0))
	d["ripartenza"] = maxi(d["ripartenza"], prima.get("ripartenza", 0))
	_scrivi("eredita", d)


static func segna(modalita: String) -> void:
	var m := finite()
	if modalita in m:
		return
	m.append(modalita)
	_scrivi("finite", m)


static func _scrivi(nome: String, valore: Variant) -> void:
	var f := ConfigFile.new()
	f.load(percorso)  # se manca, si comincia da un file vuoto
	f.set_value("traguardi", nome, valore)
	var errore := f.save(percorso)
	if errore != OK:
		push_warning("Traguardo non salvato: %s" % error_string(errore))
