class_name Preparazione
extends CanvasLayer
## Apre insieme al livello tutto ciò che altrimenti si aprirebbe a metà partita, fermando il gioco per un attimo la prima
## volta che si vede: le tavole del boss, dei colpi e degli scoppi, e i programmi della scheda video (shader), che si
## compilano al primo disegno (la prima bufera, la prima scintilla, il primo alone).
##   Preparazione.livello(self)  lo chiama LivelloBase; una tappa nuova aggiunge le sue cartelle in TAPPE.
## Si controlla con tests/prova_preparazione.gd: mentre si gioca non si deve aprire nessuna immagine nuova.

## Servono ovunque: mostri comuni a più biomi, colpi, armi, scoppi.
const COMUNI := ["icone", "apertura/scoppi", "nives", "mostri/effetti", "mostri/cannoniere", "montagna/nemici/sasso"]
const ARMI := ["grotta/oggetti/eco.png", "grotta/oggetti/eco_impatto.png", "montagna/oggetti/valanga_1.png",
	"citta/oggetti/calamita.png", "citta/nemici/bullone.png", "deserto/oggetti/arco.png", "deserto/oggetti/arco_impatto.png"]
const TAPPE := {
	"livello1": ["mostri/rondine", "mostri/corazza_senza_scudo", "mostri/sentinella", "mostri/sentinella_senza_scudo"],
	"livello2": ["mostri/rondine", "mostri/corazza_senza_scudo", "porto/scena", "porto/scolopendra"],
	"livello3": ["mostri/rondine", "mostri/corazza_senza_scudo", "mostri3/manta", "mostri3/fanale"],
	"stage_boss_a": ["mostri/paguro", "mostri/paguro/pezzi", "mostri/falena"],
	"b_livello1": ["montagna/testuggine", "montagna/oggetti"],
	"b_livello2": ["monte2/cabina_madre", "monte2/colpi_cabina", "monte2/scena"],
	"b_livello3": ["b3/terreno", "b3/valanga", "b3/salamandra", "b3/mostri/soffio"],
	"stage_boss_b": ["gipeto/arena", "gipeto/gipeto"],
	"c_livello1": ["grotta/opilione", "grotta/oggetti"],
	"c_livello2": ["grotta2/agarico", "grotta2/oggetti"],
	"c_livello3": ["c3/cervo", "c3/mostri/onda"],
	"stage_boss_c": ["talpa/arena", "talpa/talpa", "talpa/effetti"],
	"d_livello1": ["deserto/formicaleone", "deserto/formicaleone/formicaleone", "deserto/nemici/sfera", "deserto/oggetti"],
	"d_livello2": ["deserto/nemici/sfera", "vetro2/saetta", "vetro2/aculeo", "vetro2/scorpione", "deserto/oggetti"],
	"d_livello3": ["deserto/nemici/sfera", "d3/mantide", "d3/oggetti", "deserto/oggetti"],
	"stage_boss_d": ["vipera/arena", "vipera/vipera", "vipera/effetti"],
	"e_livello1": ["citta/battitore", "citta/oggetti", "citta/nemici/vapore"],
	"e_livello2": ["condotte/siluro", "condotte/sbuffo", "condotte/scintilla", "condotte/palla", "citta/terreno"],
	"e_livello3": ["e3/gru", "e3/oggetti", "citta/nemici/vapore"],
	"stage_boss_e": ["piovra/arena", "piovra/piovra", "piovra/attrezzi", "piovra/braccio", "piovra/effetti", "piovra/draga"],
}
const FOTOGRAMMI := 3  # quanti ne bastano perché la scheda video abbia visto tutto
const LETTERE := "0123456789 +/%:!?.,'·«»“”ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzàèéìòù"

static var _comuni: Array = []  # immagini tenute in memoria per tutta la partita
static var _di_tappa: Array = []  # quelle della tappa in corso: cambiando tappa si liberano
static var _tappa := ""
static var _luce: CanvasItemMaterial  # finché qualcuno lo trattiene, il suo programma non si ricompila

var _resta := FOTOGRAMMI
var _livello: Node


static func livello(l: Node) -> void:
	if _comuni.is_empty():
		for c in COMUNI:
			_comuni.append_array(_cartella(c))
		for f in ARMI:
			_comuni.append(load("res://assets/" + f))
	var nome := l.scene_file_path.get_file().get_basename()
	if nome != _tappa:
		_tappa = nome
		_di_tappa = []
		for c in TAPPE.get(nome, []):
			_di_tappa.append_array(_cartella(c))
	if DisplayServer.get_name() == "headless":
		return
	var p := Preparazione.new()
	p._livello = l
	l.add_child(p)


static func _cartella(c: String) -> Array:
	var esito := []
	var dove := "res://assets/%s/" % c
	for f in ResourceLoader.list_directory(dove):  # vale anche nel gioco esportato
		if f.ends_with(".png"):
			esito.append(load(dove + f))
	return esito


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # il primo livello si prepara dietro la schermata del titolo
	layer = -120  # dietro il cielo, che copre tutto
	_disegna.call_deferred()


func _process(_delta: float) -> void:
	_resta -= 1
	if _resta < 0:
		queue_free()


## Un esemplare minuscolo di ogni cosa che si disegna in modo diverso.
func _disegna() -> void:
	if _luce == null:
		_luce = CanvasItemMaterial.new()
		_luce.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var tela := Node2D.new()
	tela.draw.connect(_forme.bind(tela))
	add_child(tela)
	var chiara := Node2D.new()
	chiara.material = _luce
	chiara.draw.connect(_forme.bind(chiara))
	add_child(chiara)
	var granelli := CPUParticles2D.new()
	granelli.amount = 4
	granelli.preprocess = 0.5
	add_child(granelli)
	# gli shader del livello, anche quelli dei nodi che per ora non si vedono (il velo della bufera, il buio)
	# uno per materiale e non uno per shader: con tavole diverse la scheda video ne compila una variante diversa
	var visti := {}
	for n in _livello.find_children("*", "CanvasItem", true, false):
		var m := (n as CanvasItem).material as ShaderMaterial
		if m == null or m.shader == null or visti.has(m):
			continue
		visti[m] = true
		var r := ColorRect.new()
		r.size = Vector2(8, 8)
		r.material = m
		add_child(r)
		var poli := Polygon2D.new()
		poli.polygon = PackedVector2Array([Vector2.ZERO, Vector2(8, 0), Vector2(0, 8)])
		poli.material = m
		add_child(poli)
	for misura in [[8, 3], [10, 5], [16, 5]]:  # punti e premi, consigli, avvisi
		var l := Label.new()
		l.text = LETTERE
		l.add_theme_font_size_override("font_size", misura[0])
		if misura[0] > 8:
			Caratteri.titolo(l, misura[0])
		l.add_theme_constant_override("outline_size", misura[1])
		add_child(l)


func _forme(t: Node2D) -> void:
	t.draw_rect(Rect2(0, 0, 4, 4), Color.WHITE)
	t.draw_circle(Vector2(4, 4), 3.0, Color.WHITE)
	t.draw_line(Vector2.ZERO, Vector2(4, 4), Color.WHITE)
	t.draw_line(Vector2.ZERO, Vector2(4, 4), Color.WHITE, 3.0)
	t.draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(4, 0), Vector2(4, 4)]), Color.WHITE, 2.0)
	t.draw_arc(Vector2(4, 4), 3.0, 0.0, PI, 6, Color.WHITE, 1.0)
	for f in _comuni + _di_tappa:  # la prima volta che si disegnano passano alla scheda video
		t.draw_texture_rect(f, Rect2(0, 0, 4, 4), false)
