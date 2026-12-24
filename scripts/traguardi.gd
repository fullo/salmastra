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


static func segna(modalita: String) -> void:
	var m := finite()
	if modalita in m:
		return
	m.append(modalita)
	var f := ConfigFile.new()
	f.set_value("traguardi", "finite", m)
	var errore := f.save(percorso)
	if errore != OK:
		push_warning("Traguardo non salvato: %s" % error_string(errore))
