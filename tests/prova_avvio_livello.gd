extends SceneTree
## L'avvio con --livello, --da e --arma (docs/sviluppo/provare-un-livello.md).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_avvio_livello.gd

const U := 29.0
var falliti := 0


func _initialize() -> void:
	await process_frame
	var Gioco = load("res://scripts/gioco.gd")
	var Partita = root.get_node("/root/Partita")
	_verifica("senza il comando non cambia niente", Gioco.livello_richiesto(["--boss"]).is_empty(), "")
	for storto in ["--livello=", "--livello=z1", "--livello=b9", "--livello=b0", "--livello=b33"]:
		_verifica("%s non si capisce e non fa danni" % storto, Gioco.livello_richiesto([storto]).is_empty(), "")
	# la sigla accanto al punteggio è la stessa che vuole --livello
	var sbagliate := []
	for b in 5:
		for t in 4:
			var attesa: String = "%s-%d" % ["abcde"[b], t + 1]
			if Gioco.sigla(Gioco.livello_richiesto(["--livello=" + attesa.replace("-", "")])["scena"]) != attesa:
				sbagliate.append(attesa)
	_verifica("ogni tappa ha la sua sigla, da a-1 a e-4", sbagliate.is_empty(), sbagliate)
	_verifica("fuori dalla sequenza niente sigla", Gioco.sigla("res://scenes/palestra.tscn") == "", "")
	# [comandi, scena, x della lanterna o null, armi]
	for caso in [[["--livello=b3", "--da=538"], "b_livello3", 537.6, ["rosa", "dischi", "fascio"]],
			[["--livello=c3", "--da=494", "--arma"], "c_livello3", 493.0, ["rosa", "dischi", "fascio", "valanga", "eco"]],
			[["--livello=e3", "--da=532", "--arma"], "e_livello3", 531.0, ["rosa", "dischi", "fascio", "valanga", "eco", "folgore", "calamita"]],
			[["--livello=A1"], "livello1", null, ["rosa", "dischi"]]]:
		var gioco = load("res://scenes/main.tscn").instantiate()
		root.add_child(gioco)
		Gioco.da_provare = Gioco.livello_richiesto(caso[0])
		gioco._torna_al_primo()
		gioco._nuova_partita()
		for i in 5:
			await physics_frame
		var x: float = gioco.nives.global_position.x / U
		_verifica("%s: il livello e il punto giusti" % " ".join(caso[0]), gioco.scena_livello.get_file() == caso[1] + ".tscn" and (caso[2] == null or absf(x - caso[2]) < 1.0), [gioco.scena_livello, x])
		_verifica("  le armi dei biomi già passati, al massimo quattro con sé", Partita.armi_possedute == caso[3] and Partita.armi_portate().size() <= 4, [Partita.armi_possedute, Partita.messe_via])
		var scritta: Label = gioco.livello.hud.get_node("sigla")
		_verifica("  la sigla a schermo", scritta.text.replace("-", "") == caso[0][0].right(2).to_lower(), scritta.text)
		if "--arma" in caso[0]:
			_verifica("  l'arma del bioma in mano", Partita.arma == caso[3][-1] and Partita.porta(Partita.arma), Partita.arma)
		_verifica("  si gioca subito", Partita.in_gioco() and Partita.scelta_armi() == "", [Partita.stato, Partita.scelta_armi()])
		Gioco.da_provare = {}
		paused = false
		gioco.queue_free()
		await process_frame
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _verifica(nome: String, ok: bool, visto: Variant) -> void:
	print(("OK    " if ok else "NO    ") + nome + ("" if ok else "  [%s]" % [visto]))
	if not ok:
		falliti += 1
