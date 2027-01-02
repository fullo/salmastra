extends Area2D
## Oggetto che una sola arma tocca, e rompe: il vaso della Valanga, il cristallo muto dell'Eco (Francesco, 2027-01-02). Gli
## altri colpi ci passano attraverso. Due forme, da LivelloBase:
## - _vaso(): un segreto. Non ferma Nives e, rotto, vale come uno scrigno.
## - _vaso_grande(): il passaggio obbligato verso il boss di fine bioma, sotto un arco di roccia. Vedi docs/gameplay/armi-di-bioma.md.

const U := 29.0
const Premio := preload("res://scripts/premio.gd")
const Segreto := preload("res://scripts/segreto.gd")
const SogliaArma := preload("res://scripts/soglia_arma.gd")
## Per ogni arma: i disegni piccolo e grande, lo strato di collisione (fra i colpi lo guarda solo quell'arma), il suono, i colori.
const FORME := {
	"valanga": {"piccolo": preload("res://assets/b_1_montagna/oggetti/vaso.png"), "grande": preload("res://assets/b_1_montagna/oggetti/vaso_grande.png"),
		"strato": 16, "suono": ["schianto", -4.0, 1.3], "scoppio": Color(0.8, 0.5, 0.33), "scintille": Color(0.9, 0.68, 0.46)},
	"eco": {"piccolo": preload("res://assets/c_1_grotta/oggetti/muto.png"), "grande": preload("res://assets/c_1_grotta/oggetti/muto_grande.png"),
		"strato": 32, "suono": ["cristallo", 0.0, 0.7], "scoppio": Color(0.55, 0.7, 0.86), "scintille": Color(0.8, 0.9, 1.0)},
}

var arma := "valanga"
var id := ""  # vuoto = vaso grande
var premio := "energia"
var rotto := false
var _soglia := SogliaArma.new()
var _tex: Texture2D


func _ready() -> void:
	_tex = FORME[arma]["grande" if id == "" else "piccolo"]
	_soglia.arma = arma
	_soglia.obbligatoria = id == ""
	add_to_group("vaso_obbligatorio" if id == "" else "vaso_segreto")
	collision_layer = FORME[arma]["strato"]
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
	if Partita.presi_livello.has(SogliaArma.ID) if id == "" else Partita.segreti_livello.has(id):
		rotto = true  # partita ripresa: era già rotto
		queue_free()
		return
	_soglia.guarda(self)


## Ci arriva solo la sua arma: è l'unica che guarda il suo strato.
func colpisci(_danno: int) -> void:
	rompi()


func rompi() -> void:
	if rotto:
		return
	rotto = true
	var f: Dictionary = FORME[arma]
	Suoni.suona(f["suono"][0], f["suono"][1], f["suono"][2])
	Effetti.scuoti(0.4 if id == "" else 0.2)
	var alto := _tex.get_height()
	for i in 4:
		Effetti.esplosione(get_parent(), global_position + Vector2(0, -alto * (i + 0.5) / 4.0), f["scoppio"], 0.6)
	Effetti.scintille(get_parent(), global_position + Vector2(0, -alto * 0.5), f["scintille"])
	if id == "":
		SogliaArma.aperta()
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
		p.segue = _soglia.nives  # il vaso si rompe da lontano: il premio la raggiunge
		get_parent().add_child.call_deferred(p)


func _draw() -> void:
	draw_texture(_tex, Vector2(-_tex.get_width() * 0.5, -_tex.get_height() + 1).round())
