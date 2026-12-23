extends RefCounted
## Salvataggio della partita su disco (user://partita.cfg): lo stage raggiunto, l'ultima lanterna accesa
## e lo stato di Partita. Lo scrive e lo legge solo gioco.gd; le prove automatiche usano un file loro.

const VERSIONE := 1
static var percorso := "user://partita.cfg"


## `dati`: "scena", "nome" (del livello), "punto" (Vector2 della lanterna, o null se si riparte dall'inizio
## dello stage) e "partita" (vedi Partita.istantanea).
static func scrivi(dati: Dictionary) -> bool:
	var f := ConfigFile.new()
	f.set_value("salvataggio", "versione", VERSIONE)
	for k in dati:
		if dati[k] != null:
			f.set_value("salvataggio", k, dati[k])
	# prima su un file provvisorio: se il gioco si interrompe a metà, il salvataggio di prima resta intero
	var errore := f.save(percorso + ".tmp")
	if errore == OK:
		errore = DirAccess.rename_absolute(ProjectSettings.globalize_path(percorso + ".tmp"), ProjectSettings.globalize_path(percorso))
	if errore != OK:
		push_warning("Salvataggio non riuscito: %s" % error_string(errore))
	return errore == OK


## {} se non c'è un salvataggio, o se non si può usare.
static func leggi() -> Dictionary:
	var f := ConfigFile.new()
	if not FileAccess.file_exists(percorso) or f.load(percorso) != OK:
		return {}
	var scena = f.get_value("salvataggio", "scena", "")
	var partita = f.get_value("salvataggio", "partita", {})
	var punto = f.get_value("salvataggio", "punto", null) if f.has_section_key("salvataggio", "punto") else null
	if f.get_value("salvataggio", "versione", 0) != VERSIONE or not scena is String or not partita is Dictionary or partita.is_empty():
		return {}
	return {"scena": scena, "nome": str(f.get_value("salvataggio", "nome", "")), "punto": punto if punto is Vector2 else null, "partita": partita}


static func cancella() -> void:
	if FileAccess.file_exists(percorso):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(percorso))
