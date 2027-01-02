extends Area2D
## Premi raccolti da Nives toccandoli: potenziamenti delle armi, energia, cariche del Lampo,
## vite, cristalli di sale (punti), frammenti della lente e olio per la lanterna.
## Le icone (assets/icone) le disegna tools/disegna_icone.py.

const U := 29.0

@export var tipo := "punti"
var _t := 0.0
var _vel := Vector2.ZERO
var _in_volo := false
var _quota := 0.0
var _chiave := ""
var _potenziata := ""  # l'arma che ha ricevuto il potenziamento (quella in mano, se Nives non ha con sé questa)
var certo := false  # potenzia la sua arma anche se Nives ne ha in mano un'altra
var almeno := 0  # porta l'arma almeno a questo livello
var ricco := false  # energia e punti al posto del potenziamento
var segue: Node2D  # premio delle lanterne segrete: vola da Nives, ovunque sia

const COLORI := {
	"rosa": Color(1.0, 0.55, 0.35), "fascio": Color(1.0, 0.92, 0.55), "dischi": Color(0.95, 0.65, 0.3),
	"valanga": Color(0.85, 0.72, 0.6), "eco": Color(0.86, 0.7, 1.0), "folgore": Color(1.0, 0.86, 0.5), "calamita": Color(0.86, 0.6, 0.42),
	"energia": Color(0.55, 0.8, 1.0), "lampo": Color(1.0, 0.98, 0.85), "vita": Color(1.0, 0.78, 0.3),
	"punti": Color(0.8, 0.65, 1.0), "lente": Color(0.7, 0.95, 1.0), "lanterna": Color(1.0, 0.7, 0.3), "mine": Color(1.0, 0.6, 0.4),
}
const PUNTI_RICCO := 1000  # al posto di un potenziamento che non serve più (Partita.sprecato)
const PUNTI := {"punti": 500, "lente": 2000, "vita": 1000}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group("premio")
	_chiave = Partita.chiave_preso(tipo, position)
	_cambia_se_sprecato()
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	f.shape = c
	add_child(f)
	body_entered.connect(_su_corpo)
	z_index = 1


func _cambia_se_sprecato() -> void:
	if Partita.sprecato(tipo):
		tipo = "energia"
		ricco = true


## Uscita da una cassa: un piccolo balzo, poi resta sospeso dove si ferma.
func lancia() -> void:
	_vel = Vector2(randf_range(-1.5, 1.5) * U, -7.0 * U)
	_in_volo = true
	_quota = position.y


func _physics_process(delta: float) -> void:
	_t += delta
	if is_instance_valid(segue):
		# parte piano e accelera, attraversando il terreno
		var meta := segue.global_position + Vector2(0, -28)
		global_position = global_position.move_toward(meta, minf(3.0 + 14.0 * _t, 24.0) * U * delta)
		if _t < 0.4:
			Vista.ridisegna(self)
			return
	if _in_volo:
		_vel.y += 30.0 * U * delta
		position += _vel * delta
		if _vel.y > 0.0 and position.y >= _quota - 0.4 * U:
			_in_volo = false
	Vista.ridisegna(self)
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if not corpo.is_in_group("giocatrice") or is_queued_for_deletion():
		return
	_cambia_se_sprecato()  # può essere arrivata al massimo intanto
	match tipo:
		"rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita":
			_potenziata = Partita.potenzia(tipo, certo, almeno)
		"energia":
			Partita.cura(25.0)
		"lampo":
			Partita.lampi = mini(Partita.lampi + 1, 5)
		"vita":
			Partita.vite += 1
		"lente":
			Partita.frammenti_lente += 1
			if Partita.frammenti_lente == 5:
				# lente ricomposta: la lanterna diventa più capiente e più luminosa
				Partita.lanterna_max += 50.0
				Partita.lanterna = Partita.lanterna_max
		"lanterna":
			Partita.lanterna_max += 25.0
			Partita.lanterna = Partita.lanterna_max
		"mine":
			corpo.mine_max += 2
	if tipo != "mine":  # le mine in più non si conservano: se si ricarica, il premio torna
		Partita.presi_livello[_chiave] = true
	Partita.punti(PUNTI_RICCO if ricco else PUNTI.get(tipo, 100))
	Suoni.suona("premio")
	Effetti.scintille(get_parent(), global_position, COLORI.get(tipo, Color.WHITE))
	Effetti.testo(get_parent(), global_position + Vector2(0, -12), _nome())
	queue_free()


func _nome() -> String:
	match tipo:
		"rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita":
			var vale: int = Partita.livello_arma(_potenziata)
			return tr(Partita.NOMI_ARMI[_potenziata]) + " " + Partita.ROMANI[vale] + (tr(": il V si apre in montagna") if vale < Partita.livelli_armi[_potenziata] else "")
		"energia": return tr("Energia") + ("  +%d" % PUNTI_RICCO if ricco else "")
		"lampo": return "Lampo +1"
		"vita": return "Vita +1"
		"lente": return tr("Frammento di lente %d/5") % Partita.frammenti_lente
		"lanterna": return "Lanterna più capiente"
		"mine": return "Mine a scaglia: due in più"
	return "+%d" % PUNTI.get(tipo, 100)


## Le icone restano in memoria: una texture che nessuno trattiene, disegnata, diventa un quadrato bianco.
static var _icone := {}


static func icona(nome: String) -> Texture2D:
	if not _icone.has(nome):
		_icone[nome] = load("res://assets/icone/%s.png" % nome)
	return _icone[nome]


## L'icona di un'arma, centrata nell'origine del disegno di `c` (la usano anche l'interfaccia, l'arsenale e
## l'Enciclopedia).
static func gemma(c: CanvasItem, tipo: String) -> void:
	c.draw_texture(icona(tipo), Vector2(-12, -12))


func _draw() -> void:
	var c: Color = COLORI.get(tipo, Color.WHITE)
	# alone che pulsa
	draw_circle(Vector2.ZERO, 14.0, Color(c.r, c.g, c.b, 0.18 + 0.08 * sin(_t * 6.0)))
	draw_texture(icona(tipo), Vector2(-12, -12 + roundf(sin(_t * 3.0) * 2.0)))
