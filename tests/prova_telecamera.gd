extends SceneTree
## Nei salti l'inquadratura segue Nives solo in parte (docs/gameplay/telecamera.md).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_telecamera.gd
const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D

func _initialize():
	liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	await physics_frame
	nives = liv.nives
	nives.global_position = Vector2(257 * U, 3 * U - 2)
	liv.camera.global_position = nives.global_position + Vector2(0, -46)
	await _passi(60)
	var semplice := await _salto(false)
	var doppio := await _salto(true)
	_verifica("il salto semplice sposta poco l'inquadratura", semplice[1] > 25.0 and semplice[1] < semplice[0] * 0.65, semplice)
	_verifica("il doppio salto lascia guardare in alto", doppio[1] > 80.0 and doppio[1] < doppio[0] * 0.8, doppio)
	_verifica("atterrata, l'inquadratura torna al suo posto", absf(nives.global_position.y - 1.6 * U - liv.camera.global_position.y) <= 1.5, liv.camera.global_position.y)
	var continua := true
	for h in range(1, 400):
		var passo: float = liv.quanto_sale(h) - liv.quanto_sale(h - 1)
		continua = continua and passo > 0.0 and passo <= 1.001
	_verifica("la salita è continua, senza scatti", continua)
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)

## [quanto sale Nives, quanto sale l'inquadratura]
func _salto(doppio: bool) -> Array:
	var y0 := nives.global_position.y
	var c0: float = liv.camera.global_position.y
	var su := [0.0, 0.0]
	for i in 110:
		if i == 0 or (doppio and i == 23):
			Input.action_press("salto")
		elif i == 20 or i == 43:
			Input.action_release("salto")
		await _passi(1)
		su[0] = maxf(su[0], y0 - nives.global_position.y)
		su[1] = maxf(su[1], c0 - liv.camera.global_position.y)
	return su

func _passi(n: int) -> void:
	for i in n:
		await physics_frame
		for c in get_nodes_in_group("creatura"):
			c.queue_free()

func _verifica(nome: String, ok: bool, valore: Variant = "") -> void:
	print("%s  %s  [%s]" % ["ok    " if ok else "FALLITA", nome, valore])
	if not ok:
		falliti += 1
