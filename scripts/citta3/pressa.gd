extends Node2D
## Pressa del Cantiere (bioma E, livello 3): trema, cala il maglio, resta giù un attimo e risale.
## Si passa sotto quando è su, meglio a sfera. Schiaccia anche i nemici.
## La posizione è il punto a terra al centro. `fase` sfasa le presse di una fila.

const U := 29.0
const TEX := "res://assets/e_3_cantiere/oggetti/"
const PREAVVISO := 0.65
const CALA := 0.09
const RESTA := 0.55
const RISALE := 0.7
const MEZZO := 31.0  # mezza larghezza del maglio
const BLOCCO := 39.0  # pixel dal suolo alla cima del maglio quando è giù
const DANNO := 24.0

var attesa := 1.5
var fase := 0.0
var luce := 85.0  # pixel liberi sotto il maglio quando è su
var schiacciate := 0

var _t := 0.0
var _giu := 0.0  # da 0 (su) a 1 (a terra)
var _battuta := false
var _telaio: Texture2D
var _maglio: Texture2D
var _stelo: Texture2D


func _ready() -> void:
	add_to_group("pressa")
	z_index = -1
	_telaio = load(TEX + "pressa_telaio.png")
	_maglio = load(TEX + "pressa_maglio.png")
	_stelo = load(TEX + "pressa_stelo.png")
	_t = fase


func ciclo() -> float:
	return attesa + PREAVVISO + CALA + RESTA + RISALE


## Secondi che mancano alla prossima battuta (0 mentre il maglio cala o sta giù).
func manca() -> float:
	return maxf(attesa + PREAVVISO - fmod(_t, ciclo()), 0.0)


func sicura() -> bool:
	return _giu < 0.15


func _physics_process(delta: float) -> void:
	_t += delta
	var c := fmod(_t, ciclo())
	var prima := _giu
	var q := c - attesa - PREAVVISO
	if q < 0.0:
		_giu = 0.0
		_battuta = false
	elif q < CALA:
		_giu = q / CALA
	elif q < CALA + RESTA:
		_giu = 1.0
		if not _battuta:
			_battuta = true
			_suona_se_vicina("schianto", -9.0)
			if _vicina(9.0):
				Effetti.scuoti(0.22)
				Effetti.polvere(get_parent(), global_position)
	else:
		_giu = 1.0 - smoothstep(0.0, 1.0, (q - CALA - RESTA) / RISALE)
	if _giu > 0.35 and _giu >= prima:
		_schiaccia()
	if _vicina(16.0):
		queue_redraw()


func _nives() -> CharacterBody2D:
	return get_tree().get_first_node_in_group("giocatrice")


func _vicina(quanto: float) -> bool:
	var n := _nives()
	return n != null and absf(n.global_position.x - global_position.x) < quanto * U and absf(n.global_position.y - global_position.y) < 12.0 * U


func _suona_se_vicina(nome: String, volume: float) -> void:
	if _vicina(12.0):
		Suoni.suona(nome, volume, 1.1)


## Chi è sotto il maglio: conta il bordo più basso del maglio contro la testa. Ferisce solo il
## blocco: chi ha i piedi più in alto è all'altezza dello stelo, che si attraversa senza danno.
func _schiaccia() -> void:
	var bordo := luce * (1.0 - _giu)
	var n := _nives()
	if n:
		var d := n.global_position - global_position
		var alta := 32.0 if n.raccolta else (34.0 if n.accovacciata else 56.0)
		var cima := minf(bordo + BLOCCO, luce)
		if absf(d.x) < MEZZO + 8.0 and d.y < 8.0 and -d.y < cima and -d.y + alta > bordo:
			n.ferisci(DANNO, global_position)
	for b in get_tree().get_nodes_in_group("creatura"):
		var d: Vector2 = b.global_position - global_position
		if absf(d.x) < MEZZO + 6.0 and d.y < 8.0 and -d.y < luce and b.get("attivo") == true:
			schiacciate += 1
			b.colpisci(20)


func _draw() -> void:
	var c := fmod(_t, ciclo())
	var trema := c > attesa and _giu == 0.0
	var sx := roundf(sin(_t * 70.0) * 1.5) if trema else 0.0
	var tw := float(_telaio.get_width())
	var th := float(_telaio.get_height())
	var mh := float(_maglio.get_height())
	var alto := -luce * (1.0 - _giu) - 8.0  # bordo basso del maglio (otto pixel più su: la base della pressa)
	alto = minf(alto, -7.0)
	var cima := alto - mh
	var su := -th + 72.0  # da dove esce lo stelo
	if cima > su:
		draw_texture_rect(_stelo, Rect2(sx - _stelo.get_width() * 0.5 - 2.0, su, _stelo.get_width(), cima - su + 2.0), false)
	draw_texture(_telaio, Vector2(roundf(-tw * 0.5) + sx, -th + 2.0))
	draw_texture(_maglio, Vector2(roundf(-_maglio.get_width() * 0.5) + sx, roundf(cima)))
	if trema:
		# la luce rossa di avviso a terra, larga quanto il maglio
		var k := (c - attesa) / PREAVVISO
		draw_rect(Rect2(-MEZZO - 4, -2, MEZZO * 2 + 8, 4), Color(1.0, 0.45, 0.25, 0.3 + 0.6 * k))
