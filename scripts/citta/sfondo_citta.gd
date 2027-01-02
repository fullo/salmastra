class_name SfondoCitta
extends SfondoDeserto
## Sfondo del livello 1 del bioma E, dalle tavole approvate da Francesco (preparate da tools/prepara_citta.py):
## cielo al crepuscolo, tetti e cupole, balaustre in primo piano. Le altre tappe passano i loro `piani` e la
## loro `arena`, con lo stesso formato di SfondoDeserto.

func _init() -> void:
	piani = [
		[-10, "e_1_citta/fondali/cielo", 0.03, 0.02, -60.0],
		[-9, "e_1_citta/fondali/tetti", 0.18, 0.05, 60.0],
		[2, "e_1_citta/fondali/primo_piano", 1.05, 0.0, 290.0],
	]
	arena = "e_1_citta/fondali/arena"
