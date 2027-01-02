extends RefCounted
## Ciò che si legge avvicinandosi a un oggetto che risponde a una sola arma (vaso.gd, passaggio_arma.gd). Finché l'arma non è
## completa non si spiega niente (Francesco, 2027-01-02): i segreti tacciono, il passaggio obbligato dice solo di tornare indietro.

const U := 29.0
const ID := "vaso_grande"  # in Partita.presi_livello: il passaggio obbligato del livello è già aperto
const AVVISO := 6.0  # unità
const CHIUSO := "Da qui non si passa ancora. Torna indietro: le lanterne spente brillano."
const AIUTI := {
	"valanga": "Fai rotolare la Valanga contro il vaso: è la sola che lo rompe (Q cambia arma).",
	"eco": "Questo cristallo è muto: solo l'onda dell'Eco lo manda in frantumi (Q cambia arma).",
	"folgore": "La folgorite è spenta: riaccendila con la Folgore e la porta si aprirà (Q cambia arma).",
	"calamita": "Lancia la Calamita vicino alla saracinesca: è la sola che piega il ferro (Q cambia arma).",
}

var arma := ""
var obbligatoria := false
var nives: Node2D
var _detto := ""


func guarda(oggetto: Node2D) -> void:
	if not is_instance_valid(nives):
		nives = oggetto.get_tree().get_first_node_in_group("giocatrice")
		return
	var d := oggetto.global_position - nives.global_position
	if absf(d.x) < AVVISO * U and absf(d.y) < 4.0 * U:
		var hud: Variant = oggetto.get_parent().get("hud")
		var testo: String = AIUTI[arma] if Partita.porta(arma) else CHIUSO if obbligatoria else ""
		if testo != "" and testo != _detto and hud != null:
			_detto = testo
			hud.suggerisci(testo, 9.0 if testo == CHIUSO else 6.0)
	elif absf(d.x) > 2.0 * AVVISO * U:
		_detto = ""


## Il passaggio obbligato è stato aperto: resta così anche riprendendo la partita.
static func aperta() -> void:
	Partita.presi_livello[ID] = true
	Partita.da_salvare.emit()
	Suoni.suona("segreto")
