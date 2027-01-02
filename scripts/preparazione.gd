class_name Preparazione
extends CanvasLayer
## Apre insieme al livello tutto ciò che altrimenti si aprirebbe a metà partita, fermando il gioco per un attimo la prima
## volta che si vede: le tavole del boss, dei colpi e degli scoppi, e i programmi della scheda video (shader), che si
## compilano al primo disegno (la prima bufera, la prima scintilla, il primo alone).
##   Preparazione.livello(self)  lo chiama LivelloBase; una tappa nuova aggiunge le sue cartelle in TAPPE.
## Si controlla con tests/prova_preparazione.gd: mentre si gioca non si deve aprire nessuna immagine nuova.

## Servono ovunque: mostri comuni a più biomi, colpi, armi, scoppi.
const COMUNI := ["icone", "apertura/scoppi", "nives", "a_1_salina/mostri/effetti", "a_1_salina/mostri/cannoniere", "b_1_montagna/nemici/sasso"]
const ARMI := ["c_1_grotta/oggetti/eco.png", "c_1_grotta/oggetti/eco_impatto.png", "b_1_montagna/oggetti/valanga_1.png",
	"e_1_citta/oggetti/calamita.png", "e_1_citta/nemici/bullone.png", "d_1_deserto/oggetti/arco.png", "d_1_deserto/oggetti/arco_impatto.png"]
const TAPPE := {
	"livello1": ["a_1_salina/mostri/rondine", "a_1_salina/mostri/corazza_senza_scudo", "a_1_salina/mostri/sentinella", "a_1_salina/mostri/sentinella_senza_scudo"],
	"livello2": ["a_1_salina/mostri/rondine", "a_1_salina/mostri/corazza_senza_scudo", "a_2_porto/scena", "a_2_porto/scolopendra"],
	"livello3": ["a_1_salina/mostri/rondine", "a_1_salina/mostri/corazza_senza_scudo", "a_3_tempesta/mostri/manta", "a_3_tempesta/mostri/fanale"],
	"stage_boss_a": ["a_4_faro/paguro", "a_4_faro/paguro/pezzi", "a_1_salina/mostri/falena"],
	"b_livello1": ["b_1_montagna/testuggine", "b_1_montagna/oggetti"],
	"b_livello2": ["b_2_monte/cabina_madre", "b_2_monte/colpi_cabina", "b_2_monte/scena"],
	"b_livello3": ["b_3_cresta/terreno", "b_3_cresta/valanga", "b_3_cresta/salamandra", "b_3_cresta/mostri/soffio"],
	"stage_boss_b": ["b_4_gipeto/arena", "b_4_gipeto/gipeto"],
	"c_livello1": ["c_1_grotta/opilione", "c_1_grotta/oggetti"],
	"c_livello2": ["c_2_bosco/agarico", "c_2_bosco/oggetti"],
	"c_livello3": ["c_3_geode/cervo", "c_3_geode/mostri/onda"],
	"stage_boss_c": ["c_4_talpa/arena", "c_4_talpa/talpa", "c_4_talpa/effetti"],
	"d_livello1": ["d_1_deserto/formicaleone", "d_1_deserto/formicaleone/formicaleone", "d_1_deserto/nemici/sfera", "d_1_deserto/oggetti"],
	"d_livello2": ["d_1_deserto/nemici/sfera", "d_2_fulmini/saetta", "d_2_fulmini/aculeo", "d_2_fulmini/scorpione", "d_1_deserto/oggetti"],
	"d_livello3": ["d_1_deserto/nemici/sfera", "d_3_cattedrale/mantide", "d_3_cattedrale/oggetti", "d_1_deserto/oggetti"],
	"stage_boss_d": ["d_4_vipera/arena", "d_4_vipera/vipera", "d_4_vipera/effetti"],
	"e_livello1": ["e_1_citta/battitore", "e_1_citta/oggetti", "e_1_citta/nemici/vapore"],
	"e_livello2": ["e_2_condotte/siluro", "e_2_condotte/sbuffo", "e_2_condotte/scintilla", "e_2_condotte/palla", "e_1_citta/terreno"],
	"e_livello3": ["e_3_cantiere/gru", "e_3_cantiere/oggetti", "e_1_citta/nemici/vapore"],
	"stage_boss_e": ["e_4_piovra/arena", "e_4_piovra/piovra", "e_4_piovra/attrezzi", "e_4_piovra/braccio", "e_4_piovra/effetti", "e_4_piovra/draga"],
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
