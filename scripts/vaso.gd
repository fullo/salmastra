extends Area2D
## Vaso pesante: lo tocca solo una palla della Valanga, e lo rompe (Francesco, 2027-01-02). Gli altri colpi ci passano
## attraverso. Due forme, da LivelloBase:
## - _vaso(): un segreto. Non ferma Nives e, rotto, vale come uno scrigno.
## - _vaso_grande(): il passaggio obbligato verso il boss di fine bioma, sotto un arco di roccia. Vedi docs/armi-di-bioma.md.

const U := 29.0
const Premio := preload("res://scripts/premio.gd")
const Segreto := preload("res://scripts/segreto.gd")
const PICCOLO := preload("res://assets/montagna/oggetti/vaso.png")
const GRANDE := preload("res://assets/montagna/oggetti/vaso_grande.png")
const ARMA := "valanga"
const ID_GRANDE := "vaso_grande"  # in Partita.presi_livello: già rotto
const STRATO := 16  # strato di collisione dei vasi: lo guarda solo valanga.gd
const AVVISO := 6.0  # unità: da qui dice che cosa serve

var id := ""  # vuoto = vaso grande
var premio := "energia"
var rotto := false
var _avvisato := false
var _nives: Node2D
var _tex: Texture2D


func _ready() -> void:
	_tex = GRANDE if id == "" else PICCOLO
	add_to_group("vaso_obbligatorio" if id == "" else "vaso_segreto")
	collision_layer = STRATO
	collision_mask = 0
	z_index = 1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = _tex.get_size() - Vector2(8, 0)
	f.shape = r
	f.position.y = -r.size.y * 0.5
	add_child(f)
	if id == "":
		var muro := StaticBody2D.new()
		muro.collision_layer = 8  # ferma Nives ma non gli spari
		muro.collision_mask = 0
		muro.add_child(f.duplicate())
		add_child(muro)


func _process(_delta: float) -> void:
	if rotto:
		return
	if Partita.presi_livello.has(ID_GRANDE) if id == "" else Partita.segreti_livello.has(id):
		rotto = true  # partita ripresa: era già rotto
		queue_free()
		return
	if not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		return
	var d := global_position - _nives.global_position
	if absf(d.x) < AVVISO * U and absf(d.y) < 4.0 * U:
		if not _avvisato:
			_avvisato = true
			_di_che_cosa_serve()
	elif absf(d.x) > 2.0 * AVVISO * U:
		_avvisato = false


## Dei vasi non si spiega niente finché la Valanga non è completa (Francesco). Prima di allora quello segreto tace e quello
## grande dice solo che si deve tornare indietro.
func _di_che_cosa_serve() -> void:
	var hud: Variant = get_parent().get("hud")
	if hud == null:
		return
	if Partita.porta(ARMA):
		hud.suggerisci("Fai rotolare la Valanga contro il vaso: è la sola che lo rompe (Q cambia arma).")
	elif id == "":
		hud.suggerisci("Da qui non si passa ancora. Torna indietro: le lanterne spente brillano.", 9.0)


## Ci arriva solo la Valanga: è l'unica che guarda STRATO.
func colpisci(_danno: int) -> void:
	rompi()


func rompi() -> void:
	if rotto:
		return
	rotto = true
	Suoni.suona("schianto", -4.0, 1.3)
	Effetti.scuoti(0.4 if id == "" else 0.2)
	var alto := _tex.get_height()
	for i in 4:
		Effetti.esplosione(get_parent(), global_position + Vector2(0, -alto * (i + 0.5) / 4.0), Color(0.8, 0.5, 0.33), 0.6)
	Effetti.scintille(get_parent(), global_position + Vector2(0, -alto * 0.5), Color(0.9, 0.68, 0.46))
	if id == "":
		Partita.presi_livello[ID_GRANDE] = true
		Partita.da_salvare.emit()
		Suoni.suona("segreto")
	else:
		_dai_premio()
	queue_free()


func _dai_premio() -> void:
	var esito: Dictionary = Partita.scopri_segreto(id, premio)
	if esito.is_empty():
		return
	Suoni.suona("segreto")
	Effetti.testo(get_parent(), global_position + Vector2(0, -60), Segreto.annuncio(esito), Color(1.0, 0.92, 0.6))
	if esito.get("tipo") == "premio":
		var p := Premio.new()
		p.tipo = esito["premio"]
		p.position = position + Vector2(0, -20)
		p.segue = _nives  # il vaso si rompe da lontano: il premio la raggiunge
		get_parent().add_child.call_deferred(p)


func _draw() -> void:
	draw_texture(_tex, Vector2(-_tex.get_width() * 0.5, -_tex.get_height() + 1).round())
