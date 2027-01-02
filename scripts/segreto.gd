extends Area2D
## Segreto: uno scrigno di bordo nascosto, con un filo di luce che sale (si vede da lontano
## solo se si guarda nel punto giusto). Toccandolo si apre e Partita decide cosa dà:
## un pezzo dell'arma da assemblare, se ne manca ancora uno, altrimenti il premio dello scrigno.

const U := 29.0
const Premio := preload("res://scripts/premio.gd")

@export var id := ""
@export var premio := "rosa"  # premio dello scrigno quando non mancano pezzi di armi
@export var sempre_premio := false  # dà il suo premio anche se mancano pezzi d'arma
var aperto := false
var _t := 0.0
var _t_aperto := 0.0


func _ready() -> void:
	add_to_group("segreto")
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 22)
	f.shape = r
	f.position.y = -11
	add_child(f)
	body_entered.connect(_su_corpo)
	z_index = 1
	_t = randf() * 3.0


func _process(delta: float) -> void:
	_t += delta
	if aperto:
		_t_aperto += delta
	Vista.ridisegna(self)
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if aperto or not corpo.is_in_group("giocatrice"):
		return
	aperto = true
	var esito: Dictionary = Partita.scopri_segreto(id, premio, sempre_premio)
	Suoni.suona("segreto")
	Effetti.scintille(get_parent(), global_position + Vector2(0, -14), Color(1.0, 0.9, 0.55))
	var testo := annuncio(esito)
	if esito.get("tipo") == "premio":
		var p := Premio.new()
		p.tipo = esito["premio"]
		p.certo = sempre_premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	Effetti.testo(get_parent(), global_position + Vector2(0, -34), testo, Color(1.0, 0.92, 0.6))


## Scritta per un segreto appena scoperto (la usano anche le lanterne segrete).
static func annuncio(esito: Dictionary) -> String:
	var testo := Partita.tr("Segreto %d/%d") % [Partita.segreti_livello.size(), Partita.segreti_totali]
	if esito.get("tipo") == "pezzo":
		var nome: String = Partita.tr(Partita.NOMI_ARMI[esito["arma"]])
		if esito["completa"]:
			testo += Partita.tr("\n%s: arma completa!") % nome
			if esito["arma"] == Partita.ARMA_FISSA:
				testo += "\n" + Comandi.adatta("Mira e tieni premuto I per fare luce.")
			Suoni.suona("premio")
		else:
			testo += Partita.tr("\nPezzo %s %d/%d") % [Partita.tr(Partita.DI_ARMI[esito["arma"]]), esito["n"], esito["di"]]
	return testo


func _draw() -> void:
	var k := 0.5 + 0.5 * sin(_t * 2.4)
	if not aperto:
		# filo di luce che sale: il segnale che qui c'è qualcosa
		for i in 6:
			var a := (0.16 - i * 0.025) * (0.6 + 0.4 * k)
			draw_rect(Rect2(-3 - i, -90, 6 + i * 2, 76), Color(1.0, 0.85, 0.45, a))
	# lo scrigno disegnato da Francesco: chiuso, coperchio che si alza, luce, vuoto
	var posa := 0
	if aperto:
		posa = mini(1 + int(_t_aperto * 8.0), 3) if _t_aperto < 0.9 else 3
		if _t_aperto > 0.25 and _t_aperto < 0.9:
			posa = 2
	Scenario.disegna(self, "scrigno", posa, Vector2(0, 1))
