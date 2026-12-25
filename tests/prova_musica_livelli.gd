extends SceneTree
## La musica dei livelli non resta mai muta lungo la strada, e i blocchi del porto hanno tutti il loro riempimento:
##   godot --headless --path . --fixed-fps 60 -s tests/prova_musica_livelli.gd
const LIVELLI := ["livello1", "livello2", "livello3", "b_livello1", "b_livello2", "b_livello3", "c_livello1", "c_livello2",
	"c_livello3", "d_livello1", "d_livello2", "d_livello3", "e_livello1", "e_livello2", "e_livello3"]
const U := 29.0
var _ok := 0
var _errori := 0
var _suoni: Node
var _partita: Node


func _initialize() -> void:
	_suoni = root.get_node("Suoni")
	_partita = root.get_node("Partita")
	for nome in LIVELLI:
		var liv: Node = load("res://scenes/%s.tscn" % nome).instantiate()
		root.add_child(liv)
		_partita.nuova_partita()
		for i in 10:
			await physics_frame
		var tema: String = _suoni._brano
		_verifica("%s: tema all'inizio" % nome, tema != "" and not tema.ends_with("_boss"), tema)
		if nome == "livello1":
			await _torre(liv)
			tema = _suoni._brano
		if nome == "livello2":
			_blocchi(liv)
		liv.call("_inizia_sentinella" if liv.has_method("_inizia_sentinella") else "_inizia_boss")
		await physics_frame
		_verifica("%s: musica del boss" % nome, _suoni._brano.ends_with("_boss"), _suoni._brano)
		_partita.vita_persa.emit()
		for i in 3:
			await physics_frame
		_verifica("%s: dopo una vita persa il tema riprende" % nome, _suoni._brano == tema, _suoni._brano)
		liv.queue_free()
		_suoni.musica("")
		await process_frame
		await process_frame
	print("Musica nei livelli: %d prove superate, %d fallite" % [_ok, _errori])
	quit(1 if _errori > 0 else 0)


func _verifica(cosa: String, esito: bool, dettaglio: Variant = "") -> void:
	if esito:
		_ok += 1
	else:
		_errori += 1
	print("  %s %s %s" % ["ok " if esito else "NO ", cosa, dettaglio])


## Lungo la spirale e sul pianerottolo, saltando dove la musica si spegneva.
func _torre(liv: Node) -> void:
	var muta := []
	for p in [Vector2(660, -9), Vector2(690, -5), Vector2(670, 1), Vector2(690, 10), Vector2(680, 17), Vector2(676, 20.8),
			Vector2(668, 21), Vector2(660, 20), Vector2(676, 23.5), Vector2(684, 24)]:
		liv.nives.global_position = p * Vector2(U, -U)
		liv.nives.velocity = Vector2.ZERO
		for i in 3:
			await physics_frame
		if _suoni._brano != "torre":
			muta.append(p)
	_verifica("livello1: musica per tutta la torre", muta.is_empty(), muta)


## Ogni blocco pieno del porto si disegna davvero (un contorno sbagliato lo farebbe sparire).
func _blocchi(liv: Node) -> void:
	var vuoti := []
	for b in liv._blocchi:
		if is_instance_valid(b[0]):
			var poli: Polygon2D = b[0].get_child(1)
			if Geometry2D.triangulate_polygon(poli.polygon).is_empty():
				vuoti.append(b[0].position / U)
	_verifica("livello2: blocchi tutti pieni", vuoti.is_empty(), vuoti)
