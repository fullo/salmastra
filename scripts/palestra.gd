extends LivelloBase
## Zona di prova: un percorso a stazioni, ognuna dedicata a un movimento.
## La usano le prove automatiche (tests/prova_movimento.gd), quindi le misure non vanno cambiate.


func _costruisci() -> void:
	ricompaiono = true
	partenza = Vector2(-8, 0)
	_percorso()


func _percorso() -> void:
	# Stazione 1: corsa, salto, mira in 8 direzioni.
	_suolo(-15, 20, 0)
	_blocco(Vector2(-15.5, 5), Vector2(1, 14), "sale")
	_cartello(-6, "1. Corri, salta (tieni premuto per saltare più in alto), spara. Tieni Mira ferma per mirare in 8 direzioni da fermo.")
	_mostro("scarabeo", Vector2(6, 0))
	_mostro("falena", Vector2(11, 4.0))
	_mostro("falena", Vector2(2, 6.5))
	_mostro("falena", Vector2(16, 2.0))
	for i in 5:
		_mostro("rondine", Vector2(4 + i * 1.2, 8.5 + (i % 2) * 0.6))
	_salvataggio(Vector2(-11, 0))

	# Stazione 2: la duna. In forma raccolta si accelera in discesa.
	_rampa(Vector2(20, 0), Vector2(34, -6))
	_cartello(17, "2. Tieni premuto Rotola: in discesa la sfera accelera.")

	# Stazione 3: il cunicolo, alto meno di Nives in piedi. Si passa solo rotolando.
	_suolo(34, 58, -6)
	_blocco(Vector2(46, -1.35), Vector2(8, 6.7), "sale")
	_mostro("scarabeo", Vector2(38, -6))
	_cartello(37, "3. Il cunicolo: si passa solo in forma raccolta. Rotolando travolgi i nemici senza subire danno.")
	_salvataggio(Vector2(36, -6))

	# Stazione 4: rampa e fossato.
	_rampa(Vector2(58, -6), Vector2(62, -3.2))
	_salvataggio(Vector2(53, -6))
	_cartello(54, "4. Slancio: arriva sulla rampa a tutta velocità. Se cadi, riparti dall'ultima lanterna.")
	_suolo(74, 96, -3.2)

	# Stazione 5: il pozzo.
	_salvataggio(Vector2(78, -3.2))
	_blocco(Vector2(93, 5.0), Vector2(1, 12), "sale")
	_blocco(Vector2(97, 2.9), Vector2(2, 12.2), "sale")
	_cartello(84, "5. Nel pozzo: spingi contro il muro per scivolare, poi salta per rimbalzare sull'altro. In aria hai un secondo salto, orientabile in 8 direzioni.")

	# Stazione 6: colpo a terra.
	_blocco(Vector2(99.5, 8.5), Vector2(3, 1), "sale")
	_blocco(Vector2(108.25, 8.5), Vector2(8.5, 1), "sale")
	_blocco(Vector2(102.5, 8.5), Vector2(3, 1), "fragile")
	_salvataggio(Vector2(99.5, 9))
	_blocco(Vector2(112.5, 7.4), Vector2(1, 15.2), "sale")
	_cartello(98, "6. Colpo a terra: in aria e in forma raccolta premi Giù. Il sale incrinato si sfonda.")
	_mostro("cannoniere", Vector2(108, -3.2))
	_suolo(96, 113, -3.2)

	# Stazione 7: mine.
	_blocco(Vector2(112.5, -1.7), Vector2(1, 3), "fragile")
	_cartello(104, "7. In forma raccolta, Sparo lascia una mina: esplode dopo 2 secondi e apre il muro incrinato.")
	_suolo(113, 135, -3.2)
	_salvataggio(Vector2(116, -3.2))
	_blocco(Vector2(135.5, 3), Vector2(1, 16), "sale")
	_cartello(118, "Fine del percorso. Prova a rifarlo più in fretta.")
	_mostro("verme", Vector2(121, -3.2))
	_mostro("falena", Vector2(125, 1.5))
	_mostro("corazza", Vector2(130, -3.2))
	_mostro("scarabeo", Vector2(84, -3.2))


