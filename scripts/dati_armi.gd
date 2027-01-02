class_name DatiArmi
extends RefCounted
## Che cosa fanno le armi di Nives, livello per livello: è la fonte unica di docs/armi.md (tools/guida_armi.gd) e
## delle schede dentro il gioco. I valori veri stanno negli script delle armi: chi li cambia aggiorna anche queste
## righe e rilancia tests/prova_armi_livelli.gd e tools/guida_armi.gd.
##
## Per ogni arma: `cosa_fa` e `particolare` (al massimo 160 caratteri), poi un valore per livello in `gittata`, `danno`,
## `area` (al massimo 14 caratteri), `livelli` (che cosa cambia, al massimo 60), `tiri` al secondo, danno al secondo
## contro un mostro comune da vicino (`mostri`) e contro un boss che accetta un colpo alla volta (`boss`).
## Le distanze sono in unità: Nives è alta 2, lo schermo è largo 22.

const ARMI := {
	"rosa": {
		"cosa_fa": "Schegge dritte e veloci, una in più a ogni livello, che si aprono a ventaglio allontanandosi.",
		"particolare": "Rende di più da vicino. Debole contro i boss: undici su venti sentono un colpo solo di ogni raffica.",
		"forza": [[3], [2, 2], [1, 3, 1], [1, 2, 2, 1], [1, 2, 3, 2, 1]],
		"angoli": [[0], [-2, 2], [-12, 0, 12], [-12, -2, 2, 12], [-20, -10, 0, 10, 20]],
		"gittata": ["18", "18", "18", "18", "18"], "danno": ["3", "2 + 2", "3 + 2 da 1", "2 + 2 + 2 da 1", "3 + 2 + 2 + 2 da 1"],
		"area": ["1 scheggia", "2 schegge", "3 schegge", "4 schegge", "5 schegge"],
		"livelli": ["Una scheggia grossa, dritta", "Due schegge medie affiancate", "Una grossa al centro e due ai lati, a 12 gradi",
			"Due medie al centro e due ai lati, a 12 gradi", "Una grossa, due medie e due piccole, fino a 20 gradi"],
		"tiri": ["8,6", "8,6", "8,6", "8,6", "8,6"], "mostri": [26, 34, 43, 51, 77], "boss": [9, 9, 9, 9, 9]},
	"dischi": {
		"cosa_fa": "Dischi che rimbalzano su pareti, soffitti e pavimento, finché non colpiscono qualcuno.",
		"particolare": "Danno il meglio nei cunicoli e dietro gli angoli, dove un tiro dritto non arriva. Scudi e gusci chiusi li respingono.",
		"gittata": ["17", "23", "27"], "danno": ["2", "3", "4"], "area": ["1 disco", "2 dischi", "3 dischi"],
		"livelli": ["Un disco, 2 rimbalzi", "Due dischi più forti, 4 rimbalzi", "Tre dischi ancora più forti, 8 rimbalzi"],
		"tiri": ["3,5", "3,5", "3,5"], "mostri": [7, 21, 42], "boss": [7, 11, 14]},
	"fascio": {
		"cosa_fa": "Un raggio di luce continuo, da girare in ogni direzione tenendo premuto Sparo. Consuma la carica della lanterna.",
		"particolare": "Fa poco danno, ma da lontano è la sola che accende le lanterne segrete. Attira le falene. Alcuni mostri sono immuni alla luce.",
		"gittata": ["10", "15", "18"], "danno": ["continuo", "continuo", "continuo"], "area": ["raggio", "raggio", "raggio"],
		"livelli": ["Dura 4,5 secondi, si ricarica in 5,6", "Rivela le pareti false", "Dura 5,7 secondi, si ricarica in 3,7"],
		"tiri": ["continuo", "continuo", "continuo"], "mostri": [4, 5.5, 7], "boss": [4, 5.5, 7]},
	"valanga": {
		"cosa_fa": "Palle pesanti che cadono a terra e rotolano, travolgendo i nemici senza fermarsi.",
		"particolare": "Sfonda scudi e gusci. In discesa accelera, in salita torna indietro. Può ricolpire lo stesso nemico ogni 0,3 secondi.",
		"gittata": ["15 in piano", "18 in piano", "21 in piano"], "danno": ["2", "3", "4"], "area": ["1 palla", "2 palle", "3 palle"],
		"livelli": ["Una palla larga 0,7", "Due palle insieme, più grandi e più forti", "Tre palle insieme, ancora più forti"],
		"tiri": ["2", "2,2", "2,5"], "mostri": [4, 13, 30], "boss": [4, 7, 10]},
	"eco": {
		"cosa_fa": "Un'onda corta che si allarga e colpisce tutti quelli che attraversa, anche dietro le pareti sottili.",
		"particolare": "Attraversa scudi e gusci, rivela le pareti false, accende le lanterne segrete vicine. I cristalli che suonano fanno luce o piattaforme.",
		"gittata": ["6", "6", "8"], "danno": ["3", "4", "5"], "area": ["larga 2", "larga 2,4", "larga 2,8"],
		"livelli": ["Fa suonare i cristalli che tocca allo scoperto", "Risonanza: suonano anche i cristalli dietro le pareti", "Onda più lunga, più larga, più forte e più rapida"],
		"tiri": ["2,3", "2,6", "2,9"], "mostri": [7, 10, 14], "boss": [7, 10, 14]},
	"folgore": {
		"cosa_fa": "Un arco elettrico che si aggancia da solo al nemico più vicino nella mira e salta su quelli accanto.",
		"particolare": "Colpisce all'istante e a ogni salto perde 1 danno. Passa gli scudi di metallo, non i muri. Riaccende le folgoriti spente.",
		"gittata": ["6", "6,6", "7,2"], "danno": ["4", "5", "6"], "area": ["2 salti", "3 salti", "4 salti"],
		"livelli": ["Salta su altri 2 nemici, entro 4,5 l'uno dall'altro", "Salta su altri 3 nemici", "Salta su altri 4 nemici"],
		"tiri": ["2,5", "2,7", "3"], "mostri": [10, 14, 18], "boss": [10, 14, 18]},
	"calamita": {
		"cosa_fa": "Una palla di ferro che si ferma, attira i colpi nemici e li spegne, poi scoppia in schegge tutto intorno.",
		"particolare": "Più difesa che attacco: trascina i nemici leggeri, strappa gli scudi di metallo e piega le saracinesche.",
		"attira": [3.0, 4.0, 5.1], "gittata": ["3", "3,8", "4,9"], "danno": ["3 + schegge", "4 + schegge", "5 + schegge"], "area": ["scoppio 3", "scoppio 3,6", "scoppio 4,2"],
		"livelli": ["Attira entro 3, scoppia in 10 schegge", "Attira entro 4, scoppia in 12 schegge", "Attira entro 5,1, scoppia in 14 schegge"],
		"tiri": ["1,2", "1,3", "1,5"], "mostri": [8, 12, 15], "boss": [4, 5, 8]},
}


static func scheda(nome: String) -> Dictionary:
	return ARMI.get(nome, {})


# --- Armi contro mostri ------------------------------------------------------------------------------
## Quale arma conviene contro chi. Vale per tutto il gioco: i colpi delle armi passano da `colpisci`, qui sotto.
##   bioma       0 = mare prosciugato ... 4 = città riemersa: le armi che si trovano dopo non si consigliano
##   guscio      di che cosa è fatto ciò che lo ripara (scudo, corazza, tubo); mentre è chiuso (`guscio_chiuso()`):
##                 Dischi    rimbalzano via senza effetto
##                 Valanga   lo sfonda, come una mina
##                 Eco       lo attraversa e ferisce chi c'è dentro
##                 Folgore   passa se è di metallo, altrimenti è parata
##                 Calamita  lo strappa se è di metallo, altrimenti è parata
##                 Torcia    non fa niente, nemmeno al guscio (scelta di Francesco)
##                 Rosa      è parata, e dove il guscio cede ai colpi lo consuma
##   migliori    fanno il doppio del danno (contro i boss una volta e mezza)
##   inefficaci  fanno metà danno; la Torcia lo è contro ogni macchina, perché il metallo riflette la luce (Francesco)
##   immuni      non fanno niente: solo la luce della Torcia, contro chi vive di luce, la riflette, è cieco
##               o ha una scorza di sale (lo Scarabeo, scelta di Francesco)
##   ideale      l'unica da consigliare, col doppio del danno anche attraverso il guscio, pure se si trova solo più avanti
##               nel viaggio (scelta di Francesco: l'Eco per Geode e Chiocciola)
## Per i boss la scelta segue una misura: quanto danno fa ogni arma in un minuto a ogni fase, tirata dal giocatore
## automatico di tests/prova_armi_boss.gd. La Salamandra non ha un'arma migliore: il suo sacco si prende meglio con la Rosa.
## La Rosa non è mai fra le migliori contro un boss: è l'arma che c'è sempre, non quella che risolve.
## Per battere i mostri nessuna arma è obbligatoria: chi è riparato si batte anche con mine, colpo a terra o aspettando che si apra.
const CONTRO := {
	# mare prosciugato
	"scarabeo": {"bioma": 0, "guscio": "sale", "immuni": ["fascio"]},
	"falena": {"bioma": 0, "migliori": ["rosa"], "immuni": ["fascio"]},
	"cannoniere": {"bioma": 0, "migliori": ["dischi"], "immuni": ["fascio"]},
	"verme": {"bioma": 0, "migliori": ["rosa"], "inefficaci": ["dischi"]},
	"rondine": {"bioma": 0, "migliori": ["rosa"], "inefficaci": ["valanga"]},
	"corazza": {"bioma": 0, "guscio": "metallo", "inefficaci": ["fascio"]},
	"tessitore": {"bioma": 0, "migliori": ["dischi"], "inefficaci": ["fascio"]},
	"geode": {"bioma": 0, "guscio": "pietra", "ideale": "eco"},
	"velaio": {"bioma": 0, "migliori": ["dischi"], "inefficaci": ["fascio"]},
	"razza": {"bioma": 0, "migliori": ["rosa"], "inefficaci": ["dischi"]},
	"sentinella": {"bioma": 0, "guscio": "metallo", "inefficaci": ["fascio"]},
	"scolopendra": {"bioma": 0, "migliori": ["dischi"]},
	"manta": {"bioma": 0, "migliori": ["dischi"]},
	"paguro": {"bioma": 0, "migliori": ["dischi"]},
	# montagna
	"ariete": {"bioma": 1, "migliori": ["valanga"], "inefficaci": ["dischi"]},
	"riccio": {"bioma": 1, "guscio": "pietra"},
	"gracchio": {"bioma": 1, "migliori": ["rosa"], "inefficaci": ["valanga"]},
	"manutentore": {"bioma": 1, "migliori": ["dischi"], "inefficaci": ["fascio"]},
	"rocchetto": {"bioma": 1, "guscio": "metallo", "inefficaci": ["fascio"]},
	"slittone": {"bioma": 1, "guscio": "sale"},
	"mantice": {"bioma": 1, "migliori": ["rosa"], "inefficaci": ["dischi", "fascio"]},
	"pendente": {"bioma": 1, "migliori": ["dischi"], "inefficaci": ["fascio"]},
	"testuggine": {"bioma": 1, "migliori": ["dischi"], "inefficaci": ["rosa"]},
	"cabina_madre": {"bioma": 1, "migliori": ["valanga"], "inefficaci": ["fascio"]},
	"salamandra": {"bioma": 1, "inefficaci": ["fascio"]},
	"gipeto": {"bioma": 1, "migliori": ["dischi"], "inefficaci": ["fascio"]},
	# grotta
	"nottola": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["dischi"]},
	"grillo": {"bioma": 2, "migliori": ["valanga"], "immuni": ["fascio"]},
	"chiocciola": {"bioma": 2, "guscio": "pietra", "ideale": "eco"},
	"larva": {"bioma": 2, "migliori": ["rosa"], "inefficaci": ["valanga"]},
	"lepisma": {"bioma": 2, "guscio": "vetro"},
	"campana": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["rosa"]},
	"opilione": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["rosa", "dischi"]},
	"agarico": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["valanga"]},
	"cervo": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["rosa", "dischi"]},
	"talpa": {"bioma": 2, "migliori": ["eco"], "inefficaci": ["fascio"]},
	# deserto di vetro
	"stercorario": {"bioma": 3, "guscio": "vetro", "migliori": ["folgore"]},
	"locusta": {"bioma": 3, "migliori": ["eco"], "immuni": ["fascio"]},
	"geco": {"bioma": 3, "migliori": ["folgore"], "immuni": ["fascio"]},
	"istrice": {"bioma": 3, "migliori": ["folgore"], "inefficaci": ["rosa"]},
	"lucciola": {"bioma": 3, "migliori": ["rosa"], "inefficaci": ["folgore"]},
	"tarantola": {"bioma": 3, "guscio": "pietra"},
	"libellula": {"bioma": 3, "migliori": ["folgore"], "inefficaci": ["valanga"]},
	"rotolacampo": {"bioma": 3, "migliori": ["fascio"], "inefficaci": ["folgore"]},
	"formicaleone": {"bioma": 3, "migliori": ["folgore"], "inefficaci": ["rosa", "dischi"]},
	"scorpione": {"bioma": 3, "migliori": ["eco"], "inefficaci": ["folgore"]},
	"mantide": {"bioma": 3, "migliori": ["eco"], "inefficaci": ["rosa", "dischi"]},
	"vipera": {"bioma": 3, "migliori": ["folgore"], "inefficaci": ["fascio"]},
	# città riemersa
	"piccione": {"bioma": 4, "migliori": ["calamita"], "inefficaci": ["valanga", "fascio"]},
	"topo": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["rosa", "fascio"]},
	"ragno": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["valanga", "fascio"]},
	"gargolla": {"bioma": 4, "guscio": "pietra"},
	"anguilla": {"bioma": 4, "migliori": ["valanga"], "inefficaci": ["folgore"]},
	"patella": {"bioma": 4, "guscio": "metallo", "inefficaci": ["fascio"]},
	"cane": {"bioma": 4, "migliori": ["calamita"], "inefficaci": ["rosa", "fascio"]},
	"rana": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["dischi", "fascio"]},
	"battitore": {"bioma": 4, "migliori": ["eco"], "inefficaci": ["rosa", "dischi", "fascio"]},
	"siluro": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["fascio"]},
	"gru": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["rosa", "dischi", "fascio"]},
	"piovra": {"bioma": 4, "migliori": ["folgore"], "inefficaci": ["fascio"]},
}
## In quale bioma si trova ogni arma.
const BIOMA_ARMA := {"rosa": 0, "dischi": 0, "fascio": 0, "valanga": 1, "eco": 2, "folgore": 3, "calamita": 4}
const DOPPIO := 2.0
const DOPPIO_BOSS := 1.5
const META := 0.5

static var trapassa := false  # vero mentre arriva un colpo che attraversa il guscio


## Per l'enciclopedia: le armi da consigliare e quelle da evitare, fra quelle che a quel punto si possono avere.
static func contro(id: String) -> Dictionary:
	if not CONTRO.has(id):
		return {}
	var c: Dictionary = CONTRO[id]
	var migliori: Array = c.get("migliori", []).duplicate()
	var inefficaci: Array = c.get("inefficaci", []).duplicate()
	for a in c.get("immuni", []):
		inefficaci.append(a)
	if c.has("guscio"):
		inefficaci.append("dischi")
		if not "fascio" in inefficaci:
			inefficaci.append("fascio")
		for a in ["valanga", "eco"] + (["calamita", "folgore"] if c["guscio"] == "metallo" else []):
			if not a in migliori:
				migliori.append(a)
	if c.has("ideale"):
		return {"migliori": [c["ideale"]], "inefficaci": inefficaci, "immuni": c.get("immuni", [])}
	var disponibile := func(a: String) -> bool: return BIOMA_ARMA[a] <= c["bioma"]
	migliori = migliori.filter(disponibile)
	if migliori.is_empty() and c.has("guscio"):
		migliori = ["rosa"]  # nel mare prosciugato i gusci si consumano a schegge
	return {"migliori": migliori, "inefficaci": inefficaci.filter(disponibile), "immuni": c.get("immuni", [])}


## Il nome con cui un bersaglio compare in CONTRO; "" se non è un mostro (casse, cristalli, lanterne).
static func id_di(b: Object) -> String:
	if b.get("sentinella") == true:
		return "sentinella"
	if b.get("specie") is String:
		return b.specie
	var capo = b.get("boss")
	if capo == null:
		capo = b.get("padrone")
		return capo.specie if capo != null and capo.get("specie") is String else ""
	var nome: String = capo.get_script().resource_path.get_file().get_basename()
	return {"b3_salamandra": "salamandra", "c3_cervo": "cervo"}.get(nome, nome)


static func moltiplicatore(id: String, arma: String, boss := false) -> float:
	var c: Dictionary = CONTRO.get(id, {})
	if arma in c.get("migliori", []) or arma == c.get("ideale", ""):
		return DOPPIO_BOSS if boss else DOPPIO
	return META if arma in c.get("inefficaci", []) else 1.0


## Il colpo di un'arma di Nives. Ritorna false se è rimbalzato sul guscio: il Disco allora non si consuma.
static func colpisci(b: Object, danno: int, arma: String) -> bool:
	if b.has_method("colpita_da"):  # cose che rispondono a un'arma sola (vaso.gd)
		b.colpita_da(arma)
		return true
	if "boss" in b and not "specie" in b and not is_instance_valid(b.boss):
		return true  # pezzo rimasto in giro dopo che il suo boss è sparito (vita persa in quell'istante)
	var id := id_di(b)
	if b.has_method("guscio_chiuso") and b.guscio_chiuso():
		var metallo: bool = CONTRO.get(id, {}).get("guscio", "") == "metallo"
		if arma == "dischi":
			(Engine.get_main_loop() as SceneTree).root.get_node("Suoni").suona("parata", -8.0, 1.3)
			return false
		if arma == "fascio":
			(Engine.get_main_loop() as SceneTree).root.get_node("Suoni").suona("parata", -16.0, 1.6)
			return true
		if arma == "valanga" or arma == "calamita" and metallo:
			b.urto(danno)
			return true
		if arma == "eco" or arma == "folgore" and metallo:
			trapassa = true
			b.colpisci(int(danno * maxf(moltiplicatore(id, arma), 1.0)))
			trapassa = false
			return true
		b.colpisci(danno)
		return true
	if arma in CONTRO.get(id, {}).get("immuni", []):
		(Engine.get_main_loop() as SceneTree).root.get_node("Suoni").suona("parata", -16.0, 1.6)
		return true
	var quanto := danno * moltiplicatore(id, arma, b.get("boss") != null and not b.get("specie") is String)
	if quanto != danno:
		# il danno è intero: ciò che avanza si somma al colpo dopo sullo stesso bersaglio
		var chiave := StringName("resto_" + arma)
		quanto += b.get_meta(chiave, 0.0)
		b.set_meta(chiave, quanto - floorf(quanto))
	if quanto >= 1.0:
		b.colpisci(int(quanto))
	return true
