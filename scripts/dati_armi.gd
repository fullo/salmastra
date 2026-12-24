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
		"cosa_fa": "Un ventaglio di schegge che si apre allontanandosi: più il nemico è vicino, più ne prende.",
		"particolare": "Ottima da vicino contro i mostri comuni. Debole contro i boss, che di una raffica sentono quasi sempre una scheggia sola.",
		"passo": [8, 8, 8], "gittata": ["18", "18", "18"], "danno": ["1", "1", "1"], "area": ["3 schegge", "5 schegge", "7 schegge"],
		"livelli": ["Ventaglio di 16 gradi", "Due schegge in più, ventaglio di 32 gradi", "Due schegge in più, ventaglio di 48 gradi"],
		"tiri": ["8,6", "8,6", "8,6"], "mostri": [26, 43, 60], "boss": [9, 9, 9]},
	"dischi": {
		"cosa_fa": "Dischi che rimbalzano fino a quattro volte su pareti, soffitti e pavimento, finché non colpiscono qualcuno.",
		"particolare": "Danno il meglio nei cunicoli e dietro gli angoli, dove un tiro dritto non arriva.",
		"gittata": ["27", "27", "27"], "danno": ["2", "3", "4"], "area": ["1 disco", "2 dischi", "3 dischi"],
		"livelli": ["Un disco solo", "Un disco in più, colpi più forti", "Un altro disco, colpi più forti"],
		"tiri": ["3,5", "3,5", "3,5"], "mostri": [7, 21, 42], "boss": [7, 11, 14]},
	"fascio": {
		"cosa_fa": "Un raggio di luce continuo, da girare in ogni direzione tenendo premuto Sparo. Consuma la carica della lanterna.",
		"particolare": "Fa poco danno, ma è la sola arma che accende le lanterne segrete. Attira le falene.",
		"gittata": ["15", "15", "15"], "danno": ["continuo", "continuo", "continuo"], "area": ["raggio", "raggio", "raggio"],
		"livelli": ["Dura 4,5 secondi, si ricarica in 5,6", "Rivela le pareti false", "Dura 5,7 secondi, si ricarica in 3,7"],
		"tiri": ["continuo", "continuo", "continuo"], "mostri": [4, 5.5, 7], "boss": [4, 5.5, 7]},
	"valanga": {
		"cosa_fa": "Una palla pesante che cade a terra e rotola, travolgendo i nemici senza fermarsi.",
		"particolare": "In discesa accelera e va più lontano, in salita torna indietro. Può ricolpire lo stesso nemico ogni 0,3 secondi.",
		"gittata": ["20 in piano", "20 in piano", "20 in piano"], "danno": ["2", "3", "4"], "area": ["1 palla", "1 palla", "2 palle"],
		"livelli": ["Una palla larga 0,7", "Palla più grande e più forte", "Due palle insieme, ancora più forti"],
		"tiri": ["2", "2,2", "2,5"], "mostri": [4, 7, 20], "boss": [4, 7, 10]},
	"eco": {
		"cosa_fa": "Un'onda corta che si allarga e colpisce tutti quelli che attraversa, anche dietro le pareti sottili.",
		"particolare": "Rivela le pareti false. I cristalli della grotta che suonano fanno luce, o diventano piattaforme.",
		"gittata": ["6", "6", "6"], "danno": ["3", "4", "5"], "area": ["larga 2", "larga 2,4", "larga 2,8"],
		"livelli": ["Fa suonare i cristalli che tocca allo scoperto", "Risonanza: suonano anche i cristalli dietro le pareti", "Onda più larga, più forte e più rapida"],
		"tiri": ["2,3", "2,6", "2,9"], "mostri": [7, 10, 14], "boss": [7, 10, 14]},
	"folgore": {
		"cosa_fa": "Un arco elettrico che si aggancia da solo al nemico più vicino nella mira e salta su quelli accanto.",
		"particolare": "Colpisce all'istante e a ogni salto perde 1 danno. Riaccende le folgoriti spente. Non attraversa i muri.",
		"gittata": ["6", "6,6", "7,2"], "danno": ["4", "5", "6"], "area": ["2 salti", "3 salti", "4 salti"],
		"livelli": ["Salta su altri 2 nemici, entro 4,5 l'uno dall'altro", "Salta su altri 3 nemici", "Salta su altri 4 nemici"],
		"tiri": ["2,5", "2,7", "3"], "mostri": [10, 14, 18], "boss": [10, 14, 18]},
	"calamita": {
		"cosa_fa": "Una palla di ferro che si ferma, attira i colpi nemici e li spegne, poi scoppia in schegge tutto intorno.",
		"particolare": "Più difesa che attacco: trascina anche i nemici leggeri e piega le saracinesche di metallo.",
		"attira": [3.0, 4.0, 5.1], "gittata": ["3", "3,8", "4,9"], "danno": ["3 + schegge", "4 + schegge", "5 + schegge"], "area": ["scoppio 3", "scoppio 3,6", "scoppio 4,2"],
		"livelli": ["Attira entro 3, scoppia in 10 schegge", "Attira entro 4, scoppia in 12 schegge", "Attira entro 5,1, scoppia in 14 schegge"],
		"tiri": ["1,2", "1,3", "1,5"], "mostri": [8, 12, 15], "boss": [4, 5, 8]},
}


static func scheda(nome: String) -> Dictionary:
	return ARMI.get(nome, {})
