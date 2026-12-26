extends SceneTree
## Prove delle lanterne segrete (lanterna_segreta.gd): luce, premio, mostri, blocco.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_lanterne.gd

const U := 29.0
var falliti := 0
var liv
var nives
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()
	nives = liv.nives
	var alta = liv._lanterna(Vector2(-2, 7), "alta", "lampo")
	var murata = liv._lanterna_nel_blocco(Vector2(3, 0.75), "murata", "energia", "fragile", 1.5, "terra")
	var trappola = liv._lanterna_mostri(Vector2(10, 1.5), [[liv._mostro, "scarabeo", Vector2(12, 0), {}], [liv._mostro, "falena", Vector2(14, 4), {}]], "lampo")
	liv.registra_in_partita()
	_verifica("contano fra i segreti solo quelle col premio", Partita.segreti_totali == 2, Partita.segreti_totali)

	# senza Torcia non si accendono
	await _porta(-2)
	await _spara("su", 60)
	_verifica("la Rosa non accende la lanterna", not alta.accesa, alta.accesa)
	var aiuto: String = alta.AIUTO
	_verifica("senza Torcia il colpo fa comparire l'aiuto", liv.hud._consiglio.text == aiuto, liv.hud._consiglio.text)
	await _attendi(360)
	_verifica("l'aiuto sparisce da solo", liv.hud._consiglio.text != aiuto, liv.hud._consiglio.text)
	alta.colpisci(5)
	await _attendi(2)
	_verifica("l'aiuto non si ripete", liv.hud._consiglio.text != aiuto, liv.hud._consiglio.text)

	Partita.armi_possedute.append("fascio")
	Partita.arma = "fascio"
	var lampi: int = Partita.lampi
	await _spara("su", 50)
	_verifica("la Torcia accende la lanterna in alto", alta.accesa, alta.luce)
	await _attendi(90)
	_verifica("il premio vola da Nives", Partita.lampi == lampi + 1, Partita.lampi)
	_verifica("vale come segreto", Partita.segreti_livello.has("alta"), Partita.segreti_livello)

	# chi ha la Torcia non riceve l'aiuto
	liv.remove_meta("aiuto_lanterna")
	trappola.colpisci(5)
	await _attendi(2)
	_verifica("con la Torcia niente aiuto", liv.hud._consiglio.text != aiuto, liv.hud._consiglio.text)

	# nel blocco: la luce si ferma sul blocco, i colpi lo rompono, poi si accende
	Partita.lanterna = Partita.lanterna_max
	await _porta(-1)
	await _spara("destra_fermo", 60)
	_verifica("murata, la Torcia non la accende", not murata.accesa and murata.nascosta(), murata.luce)
	Partita.arma = "rosa"
	await _spara("destra_fermo", 150)
	_verifica("i colpi aprono il blocco", not murata.nascosta(), murata.nascosta())
	Partita.arma = "fascio"
	Partita.armi_da_assemblare = ["valanga"]
	Partita.lanterna = Partita.lanterna_max
	await _porta(-1)
	await _spara("destra_fermo", 60)
	_verifica("aperto il blocco si accende", murata.accesa, murata.luce)
	_verifica("dà il pezzo d'arma mancante", Partita.pezzi.get("valanga", 0) == 1, Partita.pezzi)

	# mostri
	Partita.lanterna = Partita.lanterna_max
	await _porta(4)
	lampi = Partita.lampi
	await _spara("destra_fermo", 60)
	_verifica("la terza si accende", trappola.accesa, trappola.luce)
	await _attendi(70)
	_verifica("compaiono i mostri", trappola._creati.size() == 2, trappola._creati.size())
	_verifica("il premio aspetta", Partita.lampi == lampi, Partita.lampi)
	for m in trappola._creati:
		m.colpisci(200)
	await _attendi(120)
	_verifica("battuti i mostri arriva il premio", Partita.lampi == lampi + 1, Partita.lampi)

	# ricominciando il livello le lanterne già scoperte restano accese, senza un secondo premio
	var di_nuovo = liv._lanterna(Vector2(-2, 7), "alta", "lampo")
	await _attendi(60)
	_verifica("già scoperta: accesa e senza premio", di_nuovo.accesa and Partita.lampi == lampi + 1, Partita.lampi)

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _porta(x: float) -> void:
	nives.global_position = Vector2(x * U, -4)
	nives.velocity = Vector2.ZERO
	nives.verso = 1
	await _attendi(20)


func _spara(dove: String, n: int) -> void:
	if dove == "su":
		Input.action_press("su")
	await _attendi(2)
	Input.action_press("sparo")
	await _attendi(n)
	Input.action_release("sparo")
	Input.action_release("su")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
