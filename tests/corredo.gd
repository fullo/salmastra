extends RefCounted
## Le armi con cui un giocatore simulato arriva a uno scontro. Senza variabili d'ambiente non cambia nulla.
##   ARMI="rosa:4,dischi:2,eco:1"  armi possedute e loro livello (al massimo quattro)
##   ARMA=eco                      quella in mano (altrimenti la prima dell'elenco)

static func metti(partita: Node) -> void:
	var elenco := OS.get_environment("ARMI")
	if elenco == "":
		return
	partita.armi_possedute = []
	partita.messe_via = []
	for voce in elenco.split(","):
		var p: PackedStringArray = voce.split(":")
		partita.armi_possedute.append(p[0])
		partita.livelli_armi[p[0]] = int(p[1]) if p.size() > 1 else 1
	var in_mano := OS.get_environment("ARMA")
	var vite := OS.get_environment("VITE")
	if vite != "":
		partita.vite = int(vite)
	partita.arma = in_mano if in_mano in partita.armi_possedute else partita.armi_possedute[0]
	partita.cambiato.emit()
