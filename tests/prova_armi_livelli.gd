extends SceneTree
## Che cosa cambia, a ogni livello, in Torcia, Eco, Folgore e Calamita (docs/gameplay/armi.md).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_armi_livelli.gd

const U := 29.0
const Proiettile := preload("res://scripts/proiettile.gd")
const Disco := preload("res://scripts/disco.gd")
const Valanga := preload("res://scripts/valanga.gd")
const Eco := preload("res://scripts/eco.gd")
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://tests/sala_grotta.gd").new()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	nives.set_physics_process(false)
	nives.global_position = Vector2(0, -2)
	nives.mira = Vector2.RIGHT
	Partita.armi_possedute = Partita.ARMI.duplicate()
	var scheda: Dictionary = load("res://scripts/dati_armi.gd").scheda("rosa")
	_verifica("la scheda della Rosa dice le schegge vere", str(scheda["forza"]) == str(Partita.SCHEGGE_ROSA)
		and str(scheda["angoli"]).replace(".0", "") == str(Partita.ANGOLI_ROSA).replace(".0", "") and scheda["livelli"].size() == Partita.LIVELLI_ROSA)
	await _prova_gittate()
	await _prova_fascio()
	await _prova_eco()
	await _prova_folgore()
	await _prova_calamita()
	print("TUTTO BENE" if falliti == 0 else "FALLITI: %d" % falliti)
	quit(falliti)


## Gittate e rimbalzi decisi da Francesco: quanta strada fa davvero ogni colpo, confrontata con la scheda.
func _prova_gittate() -> void:
	var dati: Dictionary = load("res://scripts/dati_armi.gd").ARMI
	for l in [1, 2, 3]:
		Partita.livelli_armi["fascio"] = l
		Partita.arma = "fascio"
		nives._fascio.attivo = true
		await _attendi(3)
		var luce: float = nives._fascio.lunghezza / U
		nives._fascio.attivo = false
		_verifica("Torcia %d: gittata" % l, absf(luce - float(dati["fascio"]["gittata"][l - 1])) < 0.2, luce)
		for a in ["dischi", "valanga", "eco"]:
			var c: Node2D = {"dischi": Disco, "valanga": Valanga, "eco": Eco}[a].new()
			c.livello = l
			c.direzione = Vector2.RIGHT
			c.position = Vector2(0, -(1.3 if a == "valanga" else 4.0) * U)
			liv.add_child(c)
			var x := 0.0
			while is_instance_valid(c) and not c.is_queued_for_deletion():
				x = c.position.x / U
				await physics_frame
			_verifica("%s %d: gittata" % [a, l], absf(x - float(dati[a]["gittata"][l - 1].get_slice(" ", 0))) < 0.6, x)
		# i rimbalzi: in un corridoio basso, tirando in verticale
		var d := Disco.new()
		d.livello = l
		d.direzione = Vector2.UP
		d.position = Vector2(0, -1.0 * U)
		liv.add_child(d)
		d.durata = 99.0
		var giri := -1
		var verso := d.velocity.y
		while is_instance_valid(d) and not d.is_queued_for_deletion():
			if signf(d.velocity.y) != signf(verso):
				giri += 1
				verso = d.velocity.y
			await physics_frame
		_verifica("Dischi %d: %d rimbalzi" % [l, int(pow(2, l))], giri + 1 == int(pow(2, l)), giri + 1)
		Partita.livelli_armi["valanga"] = l
		Partita.arma = "valanga"
		nives._spara()
		_verifica("Valanga %d: %d palle" % [l, l], get_nodes_in_group("colpo_valanga").filter(func(v): return not v.is_queued_for_deletion()).size() == l)
		for v in get_nodes_in_group("colpo_valanga"):
			v.queue_free()


func _prova_fascio() -> void:
	Partita.arma = "fascio"
	var consumo := []
	var ricarica := []
	for l in [1, 2, 3]:
		Partita.livelli_armi["fascio"] = l
		var falsa = liv._falsa(4, 0, 5, 3)
		Partita.lanterna = 100.0
		nives._fascio.attivo = true
		await _attendi(60)
		consumo.append(100.0 - Partita.lanterna)
		nives._fascio.attivo = false
		var prima: float = Partita.lanterna
		await _attendi(30)
		ricarica.append((Partita.lanterna - prima) * 2.0)
		_verifica("Torcia %d: %s la parete falsa" % [l, "rivela" if l >= 2 else "non rivela"], (not is_instance_valid(falsa) or falsa._rivelata) == (l >= 2), l)
		if is_instance_valid(falsa):
			falsa.queue_free()
		await _attendi(2)
	_verifica("al livello III la Torcia dura il 25% in più", absf(consumo[0] / consumo[2] - 1.25) < 0.02 and is_equal_approx(consumo[0], consumo[1]), consumo)
	_verifica("e si ricarica più in fretta", ricarica[2] > ricarica[1] * 1.4 and is_equal_approx(ricarica[0], ricarica[1]), ricarica)


func _prova_eco() -> void:
	Partita.arma = "eco"
	for l in [1, 2]:
		Partita.livelli_armi["eco"] = l
		var c = _cristallo(Vector2(4, 0))
		await _attendi(2)
		nives._spara()
		await _attendi(40)
		_verifica("Eco %d: il cristallo allo scoperto suona" % l, c.acceso > 0.0, c.acceso)
		c.free()
		var muro = liv._falsa(2, 0, 3, 3)
		muro.remove_from_group("falsa")  # una parete vera e sottile
		c = _cristallo(Vector2(4, 0))
		await _attendi(2)
		nives._spara()
		await _attendi(40)
		_verifica("Eco %d: dietro la parete il cristallo %s" % [l, "suona" if l >= 2 else "tace"], (c.acceso > 0.0) == (l >= 2), c.acceso)
		c.free()
		muro.free()


func _prova_folgore() -> void:
	Partita.arma = "folgore"
	for l in [1, 2, 3]:
		Partita.livelli_armi["folgore"] = l
		var fila := []
		for i in 6:
			fila.append(_bersaglio(4.0 + i * 2.5))
		await _attendi(2)
		nives._spara()
		_verifica("Folgore %d: %d salti" % [l, l + 1], fila.filter(func(b): return b.danni > 0).size() == l + 2, fila.map(func(b): return b.danni))
		for b in fila:
			b.free()
		await _attendi(20)


func _prova_calamita() -> void:
	Partita.arma = "calamita"
	var attesi := [[3.0, 3.0, 3.0], [3.8, 4.0, 3.6], [4.9, 5.1, 4.2]]
	for l in [1, 2, 3]:
		Partita.livelli_armi["calamita"] = l
		nives.global_position = Vector2(0, -4 * U)  # in aria: le schegge non incontrano il terreno
		var da: Vector2 = nives.origine_colpo()
		nives._spara()
		await _attendi(30)
		var palla: Node2D = get_nodes_in_group("colpo_calamita")[0]
		var volo: float = palla.global_position.distance_to(da) / U
		var centro := palla.global_position
		var tira: float = palla.raggio() / U
		var lontano := 0.0
		for i in 70:
			await physics_frame
			for p in liv.get_children():
				if p.get_script() == Proiettile:
					lontano = maxf(lontano, p.global_position.distance_to(centro) / U)
		var a: Array = attesi[l - 1]
		_verifica("Calamita %d: gittata, attrazione, scoppio" % l, absf(volo - a[0]) < 0.25 and is_equal_approx(tira, a[1]) and absf(lontano - a[2]) < 0.5, [volo, tira, lontano])


func _cristallo(p: Vector2) -> Node2D:
	var c = load("res://scripts/grotta/cristallo.gd").new()
	c.position = Vector2(p.x * U, -p.y * U)
	liv.add_child(c)
	return c


class Finto extends Area2D:
	var danni := 0

	func colpisci(d: int) -> void:
		danni += d


func _bersaglio(x: float) -> Finto:
	var b := Finto.new()
	b.collision_layer = 4
	b.add_to_group("bersaglio")
	var f := CollisionShape2D.new()
	f.shape = CircleShape2D.new()
	b.add_child(f)
	b.position = Vector2(x * U, -1.3 * U)
	liv.add_child(b)
	return b


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	print(("ok   " if ok else "NO   ") + nome + ("" if ok else "  -> " + str(dato)))
	if not ok:
		falliti += 1
