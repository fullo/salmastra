extends SceneTree
## Persa una vita contro un boss Nives si rialza dov'è e il boss non ricomincia: nei venti stage.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_rialzata.gd
## STAGE=<nome della scena> ne prova uno solo.

const U := 29.0
const STAGE := ["livello1", "livello2", "livello3", "stage_boss_a", "b_livello1", "b_livello2", "b_livello3", "stage_boss_b",
	"c_livello1", "c_livello2", "c_livello3", "stage_boss_c", "d_livello1", "d_livello2", "d_livello3", "stage_boss_d",
	"e_livello1", "e_livello2", "e_livello3", "stage_boss_e"]
var Partita: Node
var falliti := 0


func _init() -> void:
	_vai.call_deferred()


func _vai() -> void:
	Partita = root.get_node("Partita")
	var uno := OS.get_environment("STAGE")
	for s in ([uno] if uno != "" else STAGE):
		await _stage(s)
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _stage(nome: String) -> void:
	Partita.nuova_partita()
	Partita.vite = 4
	var liv: Node2D = load("res://scenes/%s.tscn" % nome).instantiate()
	Partita.livello_corrente = "res://scenes/%s.tscn" % nome
	root.add_child(liv)
	await _attendi(5)
	var nives = liv.nives
	var c: Dictionary = liv.get_script().get_script_constant_map()
	var y: float = -liv.quota((c["ARENA_X0"] + 4.0) * U) / U if liv.has_method("quota") else c.get("ARENA_Y", c.get("ARENA_Y0", 0.0))
	nives.global_position = Vector2((c["ARENA_X0"] + 4.0) * U, -(y + 1.0) * U)
	nives.velocity = Vector2.ZERO
	for i in 600:
		if nives.contro_un_boss():
			break
		await physics_frame
		nives._invulnerabile = 1.0
	if not nives.contro_un_boss():
		_verifica(nome + ": lo scontro comincia", false, nives.global_position / U)
		liv.free()
		return
	for i in 240:
		await physics_frame
		nives._invulnerabile = 1.0
		if i > 60 and nives.is_on_floor() and not nives._posti_sicuri.is_empty():
			break
	var boss: Node2D = liv.hud.boss
	if boss == null:
		_verifica(nome + ": lo scontro continua", false, nives.global_position / U)
		liv.free()
		return
	var cadute := [0]
	var conta := func(): cadute[0] += 1
	Partita.vita_persa.connect(conta)
	if boss.get("vita") != null and boss.vita > 10:
		boss.vita -= 7
	for modo in ["energia", "vuoto"]:
		var prima := [boss.get("vita"), boss.get("fase"), boss.get("stato"), boss.global_position]
		var x: float = nives.global_position.x
		var vite: int = Partita.vite
		if modo == "energia":
			Partita.danno(500.0)
		else:
			Partita.precipita()
		_verifica("%s, %s: resta sul posto" % [nome, modo], Partita.sul_posto and paused, nives._posti_sicuri)
		var tempo := 0
		while Partita.stato == Partita.Stato.CADUTA and tempo < 400:
			tempo += 1
			await physics_frame
		var ora := [boss.get("vita"), boss.get("fase"), boss.get("stato"), boss.global_position] if is_instance_valid(boss) else []
		_verifica("%s, %s: il boss è com'era" % [nome, modo], liv.hud.boss == boss and cadute[0] == 0 and (ora == prima or tempo < 120 and ora.slice(0, 2) == prima.slice(0, 2)), [prima, ora])
		_verifica("%s, %s: una vita in meno, energia piena, in meno di due secondi" % [nome, modo], Partita.vite == vite - 1 and Partita.energia == Partita.ENERGIA_MAX and tempo < 120 and not paused, [Partita.vite, Partita.energia, tempo])
		_verifica("%s, %s: vicino a dov'era" % [nome, modo], absf(nives.global_position.x - x) < 6.0 * U, [x / U, nives.global_position / U])
		await _attendi(40)
		_verifica("%s, %s: in piedi e in gioco" % [nome, modo], Partita.vite == vite - 1 and Partita.in_gioco() and nives._sprite.animation != "caduta" and nives._invulnerabile > 0.0 and Partita.energia == Partita.ENERGIA_MAX, [Partita.vite, nives._sprite.animation, nives.global_position / U])
		await _attendi(30)
	# col boss sempre addosso: niente danni per tre secondi, poi sì
	if is_instance_valid(boss) and nives.contro_un_boss():
		Partita.vite = 3
		Partita.danno(500.0)
		while Partita.stato == Partita.Stato.CADUTA:
			await physics_frame
		var illesa := 0
		while Partita.energia == Partita.ENERGIA_MAX and illesa < 300:
			nives.ferisci(20.0, nives.global_position + Vector2(5, 0))
			await physics_frame
			illesa += 1
		_verifica(nome + ": tre secondi di invulnerabilità", absi(illesa - 180) <= 3, illesa)
	# l'ultima vita: caduta intera e fine della partita
	if is_instance_valid(boss) and nives.contro_un_boss():
		Partita.vite = 1
		Partita.danno(500.0)
		_verifica(nome + ": all'ultima vita non si rialza", not Partita.sul_posto and Partita._t_caduta > 2.0, Partita._t_caduta)
		while Partita.stato == Partita.Stato.CADUTA:
			await physics_frame
		_verifica(nome + ": la partita finisce", Partita.stato == Partita.Stato.FINE, Partita.stato)
	paused = false
	Partita.vita_persa.disconnect(conta)
	liv.queue_free()
	await _attendi(3)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
