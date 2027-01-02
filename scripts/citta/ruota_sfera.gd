extends Node2D
## Ruota a sfera (bioma E): ci si entra rotolando e la si fa girare correndo a sfera, in un verso o nell'altro.
## Finché gira, `carica` sale da 0 a 1 e il segnale `mossa(carica)` muove ponti, paratoie e contrappesi; quando
## ci si ferma il contrappeso la riporta giù piano. L'origine è a terra, sotto il perno.
##   fissa: arrivata in fondo si blocca e resta così (altrimenti ridiscende sempre).
##   resta: secondi in cui la carica piena regge prima di ridiscendere.
##   oltre: secondi in più da tenere girando dopo la carica piena; poi parte il segnale `oltre_giro` (segreti).
## Si esce saltando o alzandosi. A carica piena la ruota lascia andare Nives, salvo che aspetti `oltre`.

signal mossa(carica: float)
signal piena
signal oltre_giro

const U := 29.0
const RAGGIO := 50.0  # interno: dove corre la sfera

var tempo := 1.8  # secondi di corsa a piena velocità per riempire la carica
var discesa := 6.0  # secondi per tornare a zero
var fissa := false
var resta := 0.0
var oltre := 0.0

var carica := 0.0
var bloccata := false
var dentro := false
var _nives: CharacterBody2D
var _ruota: Sprite2D
var _riposo := 0.0  # appena uscita, la ruota non la riprende subito
var _tenuta := 0.0
var _extra := 0.0
var _oltre_fatto := false
var _scatto := 0.0


func _ready() -> void:
	add_to_group("ruota_sfera")
	process_physics_priority = 10  # dopo Nives: la rimette al centro quando si è già mossa
	_ruota = Sprite2D.new()
	_ruota.texture = load("res://assets/e_1_citta/oggetti/ruota.png")
	_ruota.position.y = -RAGGIO
	_ruota.z_index = -2
	add_child(_ruota)
	var telaio := Sprite2D.new()
	telaio.texture = load("res://assets/e_1_citta/oggetti/ruota_telaio.png")
	telaio.position.y = -RAGGIO + 30.0
	telaio.z_index = -3
	add_child(telaio)


func _physics_process(delta: float) -> void:
	_riposo -= delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	var d := _nives.global_position - global_position
	if not dentro:
		var arriva: bool = _nives.raccolta and absf(d.x) < 14.0 and absf(d.y) < 10.0 and _nives.velocity.y > -3.0 * U
		if arriva and _riposo <= 0.0 and not (bloccata and (oltre <= 0.0 or _oltre_fatto)):
			dentro = true
	# is_on_floor() a volte manca per un fotogramma: per uscire serve un salto vero
	elif not _nives.raccolta or _nives.velocity.y < -3.0 * U or absf(d.y) > 14.0:
		_esce()
	var giro := 0.0
	if dentro:
		_nives.global_position.x = global_position.x
		giro = _nives.velocita_rotola
		_scatto += absf(giro) * delta
		if _scatto > 1.6 * U:
			_scatto = 0.0
			Suoni.suona("ruota", -12.0, 0.8 + 0.5 * carica)
	_ruota.rotation -= (giro / RAGGIO if dentro else (0.0 if bloccata or carica <= 0.0 or _tenuta > 0.0 else -TAU * 0.5 / discesa)) * delta
	_carica(absf(giro), delta)


func _carica(velocita: float, delta: float) -> void:
	var prima := carica
	var spinta := velocita / (15.0 * U)
	if spinta > 0.25:
		if not bloccata:
			carica = minf(carica + minf(spinta, 1.0) * delta / tempo, 1.0)
		if carica >= 1.0:
			_tenuta = resta
			if prima < 1.0:
				piena.emit()
				Suoni.suona("cancello", -4.0)
				bloccata = fissa
			if oltre > 0.0 and not _oltre_fatto:
				_extra += delta
				if _extra >= oltre:
					_oltre_fatto = true
					oltre_giro.emit()
					Suoni.suona("segreto", -4.0)
					_libera()
			else:
				_libera()
	else:
		_extra = maxf(_extra - delta, 0.0)
		_tenuta -= delta
		if not bloccata and _tenuta <= 0.0:
			carica = maxf(carica - delta / discesa, 0.0)
	if carica != prima:
		mossa.emit(carica)


func _libera() -> void:
	if dentro:
		_esce()


func _esce() -> void:
	dentro = false
	_riposo = 0.6


## Quota (0-1) della corsa oltre il necessario: serve a chi vuole mostrare che sta succedendo qualcosa.
func quanto_oltre() -> float:
	return clampf(_extra / oltre, 0.0, 1.0) if oltre > 0.0 else 0.0
