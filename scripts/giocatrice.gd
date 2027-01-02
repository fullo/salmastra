extends CharacterBody2D
## Nives Arcà, in 2D. Le misure sono in "unità" (U = 29 pixel, circa mezza Nives),
## così i valori restano leggibili: 7,5 unità al secondo, salto di 13,5 e così via.
## Due stati: in piedi (corre, salta, spara) e forma raccolta (rotola, sfonda, lascia mine).

const U := 29.0
const Proiettile := preload("res://scripts/proiettile.gd")
const Mina := preload("res://scripts/mina.gd")
const Disco := preload("res://scripts/disco.gd")
const Fascio := preload("res://scripts/fascio.gd")
const Valanga := preload("res://scripts/valanga.gd")
const Eco := preload("res://scripts/eco.gd")
const Folgore := preload("res://scripts/folgore.gd")
const Calamita := preload("res://scripts/calamita.gd")

# --- In piedi ---
@export var velocita_corsa := 7.5 * U
@export var accel_terra := 70.0 * U
@export var accel_aria := 40.0 * U
@export var velocita_salto := 13.5 * U
@export var taglio_salto := 0.45  # rilasciando il tasto in salita, il salto si accorcia
@export var gravita := 34.0 * U
@export var caduta_max := 24.0 * U
@export var velocita_balzo := 11.5 * U  # secondo salto dei propulsori, in 8 direzioni
## L'inerzia a terra (docs/gameplay/inerzia.md): chi corre o si rialza dal rotolamento si ferma un passo dopo, chi cammina si
## ferma lì, con accel_terra. "partenza" e "freno" in pixel/s²; da difficile in su il peso è quello realistico.
const INERZIA := {
	"leggera": {"partenza": 50.0 * U, "freno": 38.0 * U},
	"realistica": {"partenza": 32.0 * U, "freno": 21.0 * U},
}
const FRENO_GIRATA := 1.6  # spingendo dalla parte opposta si frena più forte che lasciando i tasti
const IN_CORSA := 0.8  # quota di velocita_corsa da cui lo slancio conta
@export var scivolata_max := 3.0 * U
@export var spinta_muro := 8.5 * U
@export var tempo_coyote := 0.1
@export var memoria_salto := 0.12
@export var cadenza := 0.11

# --- Sul vetro lucido (gruppo "vetro", bioma D): si parte e ci si ferma piano, e i pendii trascinano ---
@export var vetro_spinta := 17.0 * U
@export var vetro_freno := 9.0 * U
@export var vetro_pendio := 9.0 * U  # velocità di scivolata su un pendio verticale: conta il seno dell'angolo
@export var vetro_rotola_max := 23.0 * U

# --- Forma raccolta ---
@export var rotola_max := 18.0 * U
@export var rotola_tetto := 32.0 * U
@export var rotola_accel := 26.0 * U
@export var rotola_attrito := 5.0 * U
@export var pendenza_discesa := 1.25
@export var pendenza_salita := 0.55
@export var rimbalzo_soglia := 9.0 * U
@export var rimbalzo_resa := 0.8
@export var velocita_colpo := 30.0 * U
## Contro uno scudo la sfera rimbalza via (docs/gameplay/forma-raccolta.md): più forte arriva, più lontano torna.
@export var rimbalzo_scudo_min := 7.0 * U
@export var rimbalzo_scudo_max := 11.0 * U
@export var rimbalzo_scudo_resa := 0.6
@export var rimbalzo_scudo_salto := 5.0 * U
@export var rimbalzo_scudo_riparo := 0.5  # secondi in cui nemmeno l'onda dello scudo la ferisce
@export var mine_max := 3
## Quanto dura la forma raccolta (Francesco): 15 secondi, che stando in piedi tornano tutti in 5. Oltre il tempo la
## corazza toglie una casella di energia al secondo; quando ne resta una sola Nives deve rialzarsi, e non si
## raccoglie più finché la corazza non è di nuovo carica. Da sola non uccide mai. Vedi docs/gameplay/forma-raccolta.md.
@export var sfera_durata := 15.0
@export var sfera_ricarica := 5.0
@export var sfera_ogni := 1.0  # secondi fra una casella persa e la successiva
@export var sfera_preavviso := 3.0

var limite_caduta := 25.0 * U
const RAGGIO_SFERA := 16.0
const CENTRO_SFERA := 18.0  # la sfera disegnata è un po' più grande di quella che urta
const ALTEZZA := 56.0
const ALTEZZA_BASSA := 34.0  # da accovacciata
## Contro i boss i colpi tolgono metà: con l'energia dimezzata (Partita.ENERGIA_MAX) resta così lo stesso
## margine su cui gli scontri sono stati tarati, per avere il tempo di impararne le mosse (Francesco).
## Vale per i grandi boss e per il bioma A; quelli di fine livello dei biomi B-E hanno la loro `durezza`.
const DANNO_COI_BOSS := 0.5
## La levetta si legge dall'angolo, non dai due assi separati: il pollice non è mai perfettamente dritto.
const LEVETTA_MINIMA := 0.5  # sotto questa spinta (da 0 a 1) la levetta non mira e non accovaccia
const GIU_LARGO := 50.0  # gradi dalla verticale entro cui la levetta vale Giù (accovacciarsi, mina)
const MIRA_DRITTA := 28.0  # gradi da una parte e dall'altra delle quattro mire dritte; il resto è diagonale
const TOCCO_MINA := 0.16  # Giù + Sparo: un tocco posa la mina, tenendo premuto si spara da accovacciata
const SPINTA_ALTA := 0.8  # quota di velocita_balzo verso l'alto quando si preme solo avanti
const SALITA_LIBERA := 4.5 * U  # salendo più in fretta di così il secondo salto vince sul salto dal muro

var raccolta := false
var accovacciata := false
var velocita_rotola := 0.0
var _t_respinta := 0.0
var _respinta := 0.0  # velocità orizzontale del rimbalzo su uno scudo, da applicare al prossimo passo
var sfera_resta := sfera_durata  # secondi di forma raccolta ancora a disposizione
var sfera_bloccata := false  # tempo ed energia finiti: prima di raccogliersi la corazza deve ricaricarsi tutta
var verso := 1
var balzo_disponibile := true
var colpo_a_terra := false
var mira := Vector2.RIGHT  # in coordinate "logiche": y positiva = in alto
var punto_ripartenza := Vector2.ZERO
var colpi_subiti := 0
var bersagli_abbattuti := 0
var scivola := false
var sul_vetro := false  # l'ultimo appoggio era vetro lucido (il vento vi spinge molto di più)
var vento := 0.0  # spinta della tempesta, pixel/s² (negativa = verso sinistra)

var _coyote := 0.0
var _salto_in_memoria := 0.0
var _ricarica := 0.0
var _muro_dir := 0
var _muro_timer := 0.0
var _blocco_input := 0.0
var _invulnerabile := 0.0
var _mine: Array[Node] = []
var _t_balzo := 0.0
var _t_salto_muro := 0.0
var _t_trasforma := 0.0
var _t_sforzo := 0.0  # oltre il tempo: quanto manca alla prossima casella persa
var _da_ripremere := false  # rialzata a forza: il tasto ancora premuto non vale
var _sfera_avvisata := false
var _t_alzata := 0.0  # rialzarsi dalla sfera: la raccolta rigiocata al contrario
var _schiaccia := Vector2.ONE  # schiacciamento e allungamento allo stacco e all'atterraggio
var _in_piedi_a_terra := true
var _vy_prima := 0.0
var _respiro := 0.0
var _t_partenza := 0.0
var _t_atterra := 0.0
var _correva := false
var _slancio := false  # correva o rotolava: per fermarsi le serve un passo
var _frenava := false
var _gradino := 0.0  # pixel di un gradino appena salito: lo sprite lo recupera piano invece di scattare
var _t_impatto := 0.0
var _t_colpita := 0.0
var _mira_ferma := false
var _era_a_terra := true
var _t_posa := 0.0
var _salto_da_terra := false  # l'ultimo stacco è partito dal suolo (non da un muro)
var _accorciabile := false  # si sale per un salto da terra o dal muro: rilasciando il tasto si accorcia
var _sparo_prima := false
var _tocco := -1.0  # da quanto è premuto Sparo da accovacciata (-1: nessun tocco in attesa)

var _forma_piedi: CollisionShape2D
var _forma_sfera: CollisionShape2D
var _sprite: AnimatedSprite2D
var _misure := {}
var _fascio: Node2D
var _t_vittoria := 0.0  # da quanto alza il fucile, a livello superato
var _forma_ferma := 0  # fotogrammi, dopo uno spostamento di colpo, in cui non cambia forma (vedi _fine_caduta)
var _caduta := -1.0  # secondi da quando si accascia (-1: è in piedi)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8  # 8: sporgenze su cui si sta in piedi ma che non fermano gli spari
	floor_snap_length = 0.3 * U
	floor_max_angle = deg_to_rad(50)
	add_to_group("giocatrice")
	_forma_piedi = CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 11.0
	cap.height = ALTEZZA
	_forma_piedi.shape = cap
	_forma_piedi.position.y = -ALTEZZA * 0.5
	add_child(_forma_piedi)
	_forma_sfera = CollisionShape2D.new()
	var sf := CircleShape2D.new()
	sf.radius = RAGGIO_SFERA
	_forma_sfera.shape = sf
	_forma_sfera.position.y = -RAGGIO_SFERA
	_forma_sfera.disabled = true
	add_child(_forma_sfera)
	_fascio = Fascio.new()
	_fascio.nives = self
	add_child(_fascio)
	Partita.caduta.connect(_su_caduta)
	Partita.vita_persa.connect(_su_vita_persa)
	Partita.rialzata_sul_posto.connect(_su_rialzata)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _carica_animazioni()
	add_child(_sprite)
	_mostra("ferma")


## Costruisce le animazioni dalle strisce ritagliate da tools/ritaglia_sprite.py.
func _carica_animazioni() -> SpriteFrames:
	var testo := FileAccess.get_file_as_string("res://assets/nives/animazioni.json")
	_misure = JSON.parse_string(testo)
	var sf := SpriteFrames.new()
	for nome in _misure:
		var d: Dictionary = _misure[nome]
		var tex: Texture2D = load("res://assets/nives/%s.png" % nome)
		sf.add_animation(nome)
		sf.set_animation_speed(nome, d["fps"])
		sf.set_animation_loop(nome, d["ciclo"])
		for i in int(d["fotogrammi"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d["larghezza"], 0, d["larghezza"], d["altezza"])
			sf.add_frame(nome, at)
	return sf


func _physics_process(delta: float) -> void:
	if _caduta >= 0.0:
		_accasciati(delta)
		return
	var ix := Input.get_axis("sinistra", "destra")
	var iy := Input.get_axis("giu", "su")
	if _blocco_input > 0.0:
		ix = 0.0
		_blocco_input -= delta
	for t in ["_t_posa", "_ricarica", "_invulnerabile", "_salto_in_memoria", "_t_balzo", "_t_salto_muro", "_t_trasforma", "_t_impatto", "_t_colpita", "_t_alzata", "_t_partenza", "_t_atterra", "_t_respinta"]:
		set(t, get(t) - delta)
	if Input.is_action_just_pressed("salto"):
		_salto_in_memoria = memoria_salto
	if Input.is_action_just_pressed("cambia_arma"):
		Partita.cambia_arma()
	if Input.is_action_just_pressed("lampo"):
		lampo_del_faro()

	_consuma_sfera(delta)
	var vuole_rotolare := Input.is_action_pressed("rotola")
	if not vuole_rotolare:
		_da_ripremere = false
	if sfera_bloccata and Input.is_action_just_pressed("rotola"):
		Suoni.suona("tintinnio", -12.0, 0.6)
	vuole_rotolare = vuole_rotolare and not sfera_bloccata and not _da_ripremere
	if _forma_ferma > 0:
		_forma_ferma -= 1
	elif vuole_rotolare and not raccolta:
		_raccogli()
	elif not vuole_rotolare and raccolta and puo_alzarsi():
		_alzati()

	if is_on_floor():
		sul_vetro = _poggia_sul_vetro()
	if raccolta:
		_fisica_raccolta(delta, ix)
	else:
		_fisica_in_piedi(delta, ix, iy)

	_annota_posto(delta)
	if global_position.y > limite_caduta:
		# caduta nel vuoto: si perde una vita e si torna all'ultima lanterna
		if not Partita.precipita():
			riparti()  # partita già finita o fuori gioco: almeno non continua a cadere
	_fascio.attivo = not raccolta and _tocco < 0.0 and _tiene_la_torcia() and Partita.lanterna > 0.0 and _t_posa <= 0.0
	_scegli_animazione()


## La Torcia ha un tasto suo e si usa insieme all'arma in mano (Francesco, 2027-01-02). Sui telefoni si può anche
## impugnare dalle caselle in basso: allora la accende il fuoco.
func _tiene_la_torcia() -> bool:
	return Partita.porta(Partita.ARMA_FISSA) and Input.is_action_pressed("torcia") \
			or Partita.arma == Partita.ARMA_FISSA and Input.is_action_pressed("sparo")


# --- In piedi ----------------------------------------------------------------

func _fisica_in_piedi(delta: float, ix: float, iy: float) -> void:
	var a_terra := is_on_floor()
	# atterraggio: più forte la caduta, più si schiaccia
	if a_terra and not _in_piedi_a_terra and _vy_prima > 4.0 * U:
		var k := clampf(_vy_prima / (22.0 * U), 0.25, 1.0)
		_schiaccia = Vector2(1.0 + 0.2 * k, 1.0 - 0.2 * k)
		_t_atterra = 0.19
	_in_piedi_a_terra = a_terra
	_vy_prima = velocity.y
	var verso_prima := verso
	if a_terra:
		_coyote = tempo_coyote
		balzo_disponibile = true
	else:
		_coyote -= delta

	_mira_ferma = Input.is_action_pressed("mira_ferma") and a_terra
	# Giù da ferma: si accovaccia. Premendo Giù in corsa si continua a correre.
	var spinta := _spinta_comandi()
	if _blocco_input > 0.0:
		spinta.x = 0.0  # appena staccata dal muro i lati non contano
	var giu := a_terra and _spinge_giu(spinta) and not _mira_ferma and _salto_in_memoria <= 0.0
	_accovaccia(giu and (accovacciata or absf(ix) < 0.4))
	var obiettivo := 0.0 if _mira_ferma or accovacciata else ix * velocita_corsa
	# il vento della tempesta: in piedi frena (o spinge) la corsa
	obiettivo += vento * 0.4
	var accel := accel_terra if a_terra else accel_aria
	if a_terra and sul_vetro:
		obiettivo += get_floor_normal().x * vetro_pendio
		accel = vetro_spinta if absf(ix) > 0.3 and not _mira_ferma and not accovacciata else vetro_freno
	elif a_terra:
		accel = minf(accel, _presa(ix))  # minf: le lastre di ghiaccio abbassano accel_terra, e lì comandano loro
	velocity.x = move_toward(velocity.x, obiettivo, accel * delta)
	if absf(ix) > 0.3 and Comandi.mira_tocco.x == 0.0:
		verso = 1 if ix > 0 else -1
	if verso != verso_prima and a_terra:
		_schiaccia = Vector2(0.88, 1.04)  # girata: un attimo più stretta

	velocity.y += gravita * delta

	_muro_timer -= delta
	if not a_terra and is_on_wall():
		var n := get_wall_normal()
		if absf(n.x) > 0.7:
			_muro_dir = -1 if n.x > 0 else 1
			_muro_timer = 0.12
	if _muro_timer <= 0.0:
		_muro_dir = 0
	scivola = false
	if _muro_dir != 0 and not a_terra and signf(ix) == _muro_dir and velocity.y > scivolata_max:
		velocity.y = scivolata_max
		scivola = true

	if velocity.y >= 0.0:
		_accorciabile = false
	if _salto_in_memoria > 0.0 and not accovacciata:
		# Accanto a una parete il tasto può voler dire due cose. Mentre si sale di slancio da terra è
		# il secondo salto (per superare il bordo); quando lo slancio finisce, è il salto dal muro.
		var verso_il_bordo := _salto_da_terra and balzo_disponibile and velocity.y < -SALITA_LIBERA
		if _coyote > 0.0:
			velocity.y = -velocita_salto
			_salto_da_terra = true
			_accorciabile = true
			_schiaccia = Vector2(0.86, 1.14)
			Suoni.suona("salto", -8.0)
			_coyote = 0.0
			_salto_in_memoria = 0.0
		elif _muro_dir != 0 and not verso_il_bordo:
			velocity.y = -velocita_salto
			_salto_da_terra = false
			_accorciabile = true
			_schiaccia = Vector2(0.86, 1.14)
			velocity.x = -_muro_dir * spinta_muro
			Suoni.suona("salto", -8.0, 1.15)
			verso = -_muro_dir
			_muro_dir = 0
			_muro_timer = 0.0
			_blocco_input = 0.14
			_salto_in_memoria = 0.0
			_t_salto_muro = 0.25
		elif balzo_disponibile:
			var d := _direzione_8(ix, iy)
			if d == Vector2.ZERO:
				d = Vector2(0, 1)
			velocity = Vector2(d.x, -d.y) * velocita_balzo
			# in orizzontale il balzo spinge comunque in alto: il secondo salto si deve sempre sentire
			if d.y == 0.0:
				velocity.y = -velocita_balzo * SPINTA_ALTA
			_accorciabile = false
			balzo_disponibile = false
			_salto_in_memoria = 0.0
			_t_balzo = 0.25
			Suoni.suona("balzo", -6.0)

	# il balzo non si accorcia: anche un tocco breve vale per intero
	if Input.is_action_just_released("salto") and velocity.y < 0.0 and _accorciabile:
		_accorciabile = false
		velocity.y *= taglio_salto
	velocity.y = minf(velocity.y, caduta_max)

	# Mira in 8 direzioni. A terra, giù da solo non mira in basso (serve Mira ferma).
	mira = _mira_ad_angolo(spinta)
	if a_terra and mira.y < 0.0 and not _mira_ferma:
		mira = _direzione_8(mira.x, 0.0)
	if giu and absf(ix) <= 0.3:
		mira = Vector2.ZERO  # accovacciata, un po' di inclinazione all'indietro non la gira
	if Comandi.mira_tocco != Vector2.ZERO and not (a_terra and giu):
		mira = _mira_a_dito(Comandi.mira_tocco, ix, a_terra)
	if mira == Vector2.ZERO:
		mira = Vector2(verso, 0)
	if mira.x != 0.0:
		verso = 1 if mira.x > 0 else -1
	# Giù + Sparo a terra (senza Mira ferma): un tocco posa una mina davanti ai piedi, nel punto
	# preciso; tenendo premuto Nives spara da accovacciata.
	var posa := giu and not accovacciata
	var premuto := Input.is_action_pressed("sparo")
	if accovacciata and premuto and not _sparo_prima:
		_tocco = 0.0
	elif _tocco >= 0.0:
		_tocco += delta
		if not premuto:
			_tocco = -1.0
			_posa_mina()
		elif _tocco >= TOCCO_MINA:
			_tocco = -1.0
	if posa and premuto and not _sparo_prima:
		_posa_mina()
	elif not posa and _tocco < 0.0 and premuto and _ricarica <= 0.0 and _t_posa <= 0.0 and Partita.arma != "fascio":
		_spara()
	_sparo_prima = premuto
	if _t_posa > 0.0:
		velocity.x = 0.0

	var vx_prima := velocity.x
	move_and_slide()
	_scalino(vx_prima)


## Quanto in fretta cambia la velocità a terra, secondo lo slancio e la modalità.
func _presa(ix: float) -> float:
	var peso: Dictionary = INERZIA["realistica" if Partita.modalita != "normale" else "leggera"]
	var v := absf(velocity.x)
	var spinge := absf(ix) > 0.3
	var contro := spinge and v > 0.2 * U and signf(ix) != signf(velocity.x)
	if spinge and not contro:
		if v >= velocita_corsa * IN_CORSA:
			_slancio = true
		elif v < velocita_corsa * 0.5:
			_slancio = false  # è tornata al passo
	elif v < 0.2 * U:
		_slancio = false
	if _mira_ferma:
		return accel_terra  # puntare i piedi per mirare ferma subito, in ogni modalità
	if spinge and not contro:
		return peso["partenza"]
	var freno: float = peso["freno"] * (FRENO_GIRATA if contro else 1.0)
	if not _slancio or (Partita.modalita == "normale" and _orlo_in_frenata(v, freno)):
		return accel_terra
	return freno


## Frenando piano finirebbe oltre l'orlo? In normale lì punta i piedi: l'inerzia da sola non la butta di sotto.
func _orlo_in_frenata(v: float, freno: float) -> bool:
	var avanti := signf(velocity.x) * v * v / (2.0 * freno)
	return not _raggio_terra(global_position + Vector2(avanti, -0.5 * U), 1.2 * U)


## Il terreno sotto i piedi è vetro lucido? (gruppo "vetro": si può aggiungere e togliere durante il gioco)
## Conta anche una chiazza posata sopra la sabbia: gruppo "chiazza_vetro", meta "mezza" = mezza larghezza in pixel.
func _poggia_sul_vetro() -> bool:
	for c in get_tree().get_nodes_in_group("chiazza_vetro"):
		var d: Vector2 = global_position - c.global_position
		if absf(d.x) < c.get_meta("mezza", 0.0) and absf(d.y) < 12.0:
			return true
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -8), global_position + Vector2(0, 14), collision_mask)
	q.exclude = [get_rid()]
	var urto := get_world_2d().direct_space_state.intersect_ray(q)
	if urto.is_empty():
		return sul_vetro  # sull'orlo il raggio cade nel vuoto: vale l'ultimo appoggio
	return urto["collider"].is_in_group("vetro")


## Piccoli gradini (fino a un terzo di unità) si superano camminando, senza bisogno di saltare.
func _scalino(vx: float) -> void:
	if not is_on_floor() or not is_on_wall() or absf(vx) < 1.0:
		return
	var lato := signf(vx)
	for alto in [4.0, 8.0, 10.0]:
		var su := Vector2(0, -alto)
		if test_move(global_transform, su):
			return
		if not test_move(global_transform.translated(su), Vector2(lato * 3.0, 0)):
			global_position += su + Vector2(lato * 2.0, 0)
			_gradino += alto
			velocity.x = vx
			return


func _direzione_8(x: float, y: float) -> Vector2:
	var sx := 0.0 if absf(x) < 0.4 else signf(x)
	var sy := 0.0 if absf(y) < 0.4 else signf(y)
	return Vector2(sx, sy).normalized()


## Dove spingono i comandi (y in su), senza la zona morta dei singoli assi. Con i tasti ogni verso vale 1.
func _spinta_comandi() -> Vector2:
	return Vector2(Input.get_action_raw_strength("destra") - Input.get_action_raw_strength("sinistra"),
			Input.get_action_raw_strength("su") - Input.get_action_raw_strength("giu"))


func _spinge_giu(v: Vector2) -> bool:
	return v.length() >= LEVETTA_MINIMA and v.y < 0.0 and absf(v.x) <= -v.y * tan(deg_to_rad(GIU_LARGO))


## Una delle 8 direzioni secondo l'angolo della spinta, o zero se è troppo debole.
func _mira_ad_angolo(v: Vector2) -> Vector2:
	if v.length() < LEVETTA_MINIMA:
		return Vector2.ZERO
	var stretto := tan(deg_to_rad(MIRA_DRITTA))
	return Vector2(0.0 if absf(v.x) < absf(v.y) * stretto else signf(v.x),
			0.0 if absf(v.y) < absf(v.x) * stretto else signf(v.y)).normalized()


## Sul telefono si mira senza muoversi e si corre da una parte sparando dall'altra. Correndo a terra valgono le
## due mire che hanno il passo disegnato, avanti e in alto davanti, come con la tastiera; da ferma e in aria tutte e 8.
func _mira_a_dito(d: Vector2, ix: float, a_terra: bool) -> Vector2:
	if not a_terra or absf(ix) <= 0.3:
		return d
	return _direzione_8(d.x if d.x != 0.0 else ix, maxf(d.y, 0.0))


## Accovacciarsi abbassa davvero il corpo: i colpi alti passano sopra.
func _accovaccia(si: bool) -> void:
	if si == accovacciata or (not si and not puo_alzarsi()):
		return
	accovacciata = si
	var h := ALTEZZA_BASSA if si else ALTEZZA
	(_forma_piedi.shape as CapsuleShape2D).height = h
	_forma_piedi.position.y = -h * 0.5
	_schiaccia = Vector2(1.08, 0.9) if si else Vector2(0.94, 1.06)


func _posa_mina() -> void:
	if _lascia_mina(Vector2(verso * 0.6 * U, -8)):
		_t_posa = 0.3


const PASSI_TIRO := ["corsa_spara", "corsa_su"]

## Posa di tiro per la mira attuale: [animazione, fotogramma]. Il disegno e l'origine dei colpi
## usano la stessa, così i colpi escono sempre dalla bocca del fucile.
func _posa_di_tiro() -> Array:
	if accovacciata:
		return ["accovacciata", 0]
	var k := 0  # 0 avanti, 1 su-avanti, 2 su, 3 giù-avanti, 4 giù (come nella tavola delle mire)
	if mira.y > 0.1:
		k = 2 if mira.x == 0.0 else 1
	elif mira.y < -0.1:
		k = 4 if mira.x == 0.0 else 3
	if not is_on_floor():
		return ["aria", (0 if velocity.y < 0.0 else 5) + k]
	if absf(velocity.x) > 0.8 * U and not _mira_ferma and k < 2:
		return [PASSI_TIRO[k], _sprite.frame if _sprite.animation in PASSI_TIRO else 0]
	if k == 0:
		return ["spara", _sprite.frame if _sprite.animation == "spara" else 0]
	return ["mira", k]


## Bocca del fucile nella posa di tiro attuale (misurata da tools/componi_pose.py).
func bocca() -> Vector2:
	var posa := _posa_di_tiro()
	var b: Array = _misure[posa[0]]["bocche"][posa[1]]
	return global_position + Vector2(b[0] * verso, -b[1])


## Da dove nasce un colpo: la bocca del fucile, o un punto più vicino al petto se fra i due c'è
## già una parete o un nemico (altrimenti il colpo nascerebbe oltre).
func origine_colpo() -> Vector2:
	var petto := global_position + Vector2(0, -0.6 * U if accovacciata else -1.0 * U)
	var fine := bocca()
	var q := PhysicsRayQueryParameters2D.create(petto, fine, 1 | 4)
	q.collide_with_areas = true
	q.hit_from_inside = true
	q.exclude = [get_rid()]
	var urto := get_world_2d().direct_space_state.intersect_ray(q)
	if urto.is_empty():
		return fine
	return petto + (urto["position"] - petto).limit_length(maxf(0.0, petto.distance_to(urto["position"]) - 5.0))


func _spara() -> void:
	var dir := Vector2(mira.x, -mira.y)
	var livello: int = Partita.livello_arma(Partita.arma)
	var da := origine_colpo()
	Rumori.fai(global_position)
	if not _posa_di_tiro()[0] in ["spara", "corsa_spara"]:  # queste due hanno già la vampata disegnata
		Effetti.vampa(self, da - global_position, dir.angle())
	if Partita.arma != "fascio":
		Suoni.suona({"rosa": "sparo", "dischi": "disco", "eco": "eco", "folgore": "folgore", "calamita": "calamita"}.get(Partita.arma, "colpo_a_terra"), -12.0)
	match Partita.arma:
		"rosa":
			# Rosa di schegge: da uno a cinque colpi, uno per livello
			_ricarica = cadenza
			var schegge: Array = Partita.SCHEGGE_ROSA[livello - 1]
			for i in schegge.size():
				var p := Proiettile.new()
				p.direzione = dir.rotated(deg_to_rad(Partita.ANGOLI_ROSA[livello - 1][i]))
				p.forza = schegge[i]
				get_parent().add_child(p)
				p.global_position = da
		"dischi":
			# Dischi rimbalzanti: 1, 2 o 3 dischi che rimbalzano su pareti e soffitti
			_ricarica = 0.28
			for i in livello:
				var d := Disco.new()
				d.direzione = dir.rotated(deg_to_rad((i - (livello - 1) * 0.5) * 10.0))
				d.livello = livello
				get_parent().add_child(d)
				d.global_position = da
		"valanga":
			# Valanga: palle pesanti, una per livello, che cadono e rotolano lungo i pendii
			_ricarica = 0.55 - livello * 0.05
			for i in livello:
				var v := Valanga.new()
				v.direzione = dir.rotated(deg_to_rad((i - (livello - 1) * 0.5) * 14.0))
				v.livello = livello
				get_parent().add_child(v)
				v.global_position = da
		"eco":
			# Eco: un'onda corta e larga, che cresce mentre avanza
			_ricarica = 0.46 - livello * 0.04
			var e := Eco.new()
			e.direzione = dir
			e.livello = livello
			get_parent().add_child(e)
			e.global_position = da
		"folgore":
			# Folgore: un arco che scatta subito sul bersaglio più vicino nella mira e salta su altri 2, 3 o 4
			_ricarica = 0.44 - livello * 0.04
			var f := Folgore.new()
			f.livello = livello
			get_parent().add_child(f)
			f.scocca(da, dir)
		"calamita":
			# Calamita: una palla lenta che attira i colpi e i nemici leggeri, poi scoppia in schegge
			_ricarica = 0.95 - livello * 0.1
			var c := Calamita.new()
			c.direzione = dir
			c.livello = livello
			get_parent().add_child(c)
			c.global_position = da
		"fascio":
			pass  # la Torcia è continua, lo gestisce il suo nodo


## Lampo del faro: luce che ripulisce lo schermo da proiettili e nemici piccoli.
func lampo_del_faro() -> void:
	if not Partita.usa_lampo():
		return
	var cam := get_viewport().get_camera_2d()
	var centro := cam.get_screen_center_position() if cam else global_position
	var area := Rect2(centro - Vector2(330, 190), Vector2(660, 380))
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if area.has_point(b.global_position):
			b.colpisci(8)
	for p in get_tree().get_nodes_in_group("proiettile_nemico"):
		p.queue_free()
	Effetti.lampo_schermo(get_parent())
	Effetti.scuoti(0.8)
	Suoni.suona("lampo")


# --- Forma raccolta ------------------------------------------------------------

func _raccogli() -> void:
	Suoni.suona("raccolta", -8.0)
	raccolta = true
	accovacciata = false
	_tocco = -1.0
	(_forma_piedi.shape as CapsuleShape2D).height = ALTEZZA
	_forma_piedi.position.y = -ALTEZZA * 0.5
	colpo_a_terra = false
	_forma_piedi.disabled = true
	_forma_sfera.disabled = false
	velocita_rotola = velocity.x
	floor_stop_on_slope = false
	floor_snap_length = 0.6 * U
	_t_trasforma = 5.0 / 24.0


func _alzati() -> void:
	raccolta = false
	_respinta = 0.0
	colpo_a_terra = false
	_forma_piedi.disabled = false
	_forma_sfera.disabled = true
	velocity.x = clampf(velocity.x, -velocita_corsa * 1.3, velocita_corsa * 1.3)
	floor_stop_on_slope = true
	floor_snap_length = 0.3 * U
	_t_alzata = 5.0 / 24.0
	_slancio = absf(velocity.x) >= velocita_corsa * IN_CORSA


## Il tempo della forma raccolta: scende a sfera, torna in piedi.
func _consuma_sfera(delta: float) -> void:
	if not raccolta:
		sfera_resta = minf(sfera_resta + delta * sfera_durata / sfera_ricarica, sfera_durata)
		if sfera_resta >= sfera_durata:
			sfera_bloccata = false
		return
	if sfera_bloccata:
		return  # sotto una volta bassa: si rialza appena c'è posto, e intanto non perde altro
	var prima := sfera_resta
	sfera_resta = maxf(sfera_resta - delta, 0.0)
	if sfera_resta > 0.0:
		if sfera_resta <= sfera_preavviso and ceilf(sfera_resta) < ceilf(prima):
			Suoni.suona("tintinnio", -8.0, 0.8)
			if not _sfera_avvisata:
				_sfera_avvisata = true
				var hud: Variant = get_parent().get("hud")
				if hud != null:
					hud.suggerisci("La corazza non regge a lungo: rialzati, o perderai energia. In piedi si ricarica in 5 secondi.")
		return
	if prima > 0.0:
		_t_sforzo = 0.0
	_t_sforzo -= delta
	if _t_sforzo > 0.0:
		return
	_t_sforzo = sfera_ogni
	if Partita.sforzo():
		Suoni.suona("ferita", -8.0, 1.2)
		return
	sfera_bloccata = true
	_da_ripremere = true
	Suoni.suona("tintinnio", -4.0, 0.5)


func _ricarica_sfera() -> void:
	sfera_resta = sfera_durata
	sfera_bloccata = false


## C'è spazio per tornare in piedi? (nel cunicolo no)
func puo_alzarsi() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 10.0
	cap.height = ALTEZZA - 3.0
	q.shape = cap
	q.transform = Transform2D(0.0, global_position + Vector2(0, -ALTEZZA * 0.5 - 2.5))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _fisica_raccolta(delta: float, ix: float) -> void:
	var a_terra := is_on_floor()
	if _respinta != 0.0:
		a_terra = false  # si stacca da terra con un saltello
		_coyote = 0.0
		velocity = Vector2(_respinta, -rimbalzo_scudo_salto)
		_respinta = 0.0
	if a_terra:
		if colpo_a_terra:
			_atterraggio_colpo()
		balzo_disponibile = true
		var n := get_floor_normal()
		var t := Vector2(-n.y, n.x)  # tangente al suolo, verso destra
		if not _era_a_terra:
			velocita_rotola = velocity.dot(t)  # all'atterraggio si conserva la velocità lungo il suolo
		var spinta_pendenza := gravita * t.y
		var in_discesa := signf(spinta_pendenza) == signf(velocita_rotola) or absf(velocita_rotola) < 0.5 * U
		velocita_rotola += spinta_pendenza * (pendenza_discesa if in_discesa else pendenza_salita) * delta
		if absf(ix) > 0.3:
			if signf(ix) != signf(velocita_rotola) or absf(velocita_rotola) < (vetro_rotola_max if sul_vetro else rotola_max):
				velocita_rotola += ix * rotola_accel * delta
			verso = 1 if ix > 0 else -1
		else:
			velocita_rotola = move_toward(velocita_rotola, 0.0, rotola_attrito * (0.3 if sul_vetro else 1.0) * delta)
		# la sfera resiste al vento contrario e accelera col vento alle spalle
		var spinta_vento := vento * (0.9 if signf(vento) == signf(velocita_rotola) else 0.25)
		velocita_rotola += spinta_vento * delta
		velocita_rotola = clampf(velocita_rotola, -rotola_tetto, rotola_tetto)
		velocity = t * velocita_rotola
		_coyote = tempo_coyote
		if _salto_in_memoria > 0.0:
			# sull'orlo la tangente piega in giù: il salto non deve perdere forza
			velocity.y = minf(velocity.y, 0.0) - velocita_salto * 0.7
			_salto_in_memoria = 0.0
			_coyote = 0.0
	else:
		# anche la sfera ha un attimo di tolleranza dopo aver lasciato l'orlo
		_coyote -= delta
		if _salto_in_memoria > 0.0 and _coyote > 0.0:
			velocity.y = minf(velocity.y, 0.0) - velocita_salto * 0.7
			_salto_in_memoria = 0.0
			_coyote = 0.0
		velocity.y += gravita * delta
		velocity.y = minf(velocity.y, velocita_colpo if colpo_a_terra else caduta_max)
		if not colpo_a_terra:
			if absf(ix) > 0.3 and (signf(ix) != signf(velocity.x) or absf(velocity.x) < rotola_max):
				velocity.x += ix * rotola_accel * 0.5 * delta
			if Input.is_action_just_pressed("giu"):
				colpo_a_terra = true
				velocity = Vector2(0, velocita_colpo)
		velocita_rotola = velocity.x

	_era_a_terra = a_terra
	if Input.is_action_just_pressed("sparo"):
		_lascia_mina(Vector2(0, -8))

	var vx_prima := velocity.x
	move_and_slide()
	if is_on_wall():
		var nx := get_wall_normal().x
		if absf(nx) > 0.7 and signf(vx_prima) == -signf(nx):
			if absf(vx_prima) >= rimbalzo_soglia:
				velocita_rotola = -vx_prima * rimbalzo_resa
				velocity.x = velocita_rotola
			else:
				velocita_rotola = 0.0


func _atterraggio_colpo() -> void:
	colpo_a_terra = false
	_t_impatto = 0.2
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.is_in_group("fragile"):
			sfonda(c)
	onda_urto(global_position, 2.5 * U)
	Suoni.suona("colpo_a_terra", -3.0)
	Effetti.polvere(get_parent(), global_position)
	Effetti.scuoti(0.5)
	velocity.y = 0.0


func _lascia_mina(scarto: Vector2) -> bool:
	_mine = _mine.filter(func(m): return is_instance_valid(m))
	if _mine.size() >= mine_max:
		return false
	var m := Mina.new()
	get_parent().add_child(m)
	m.global_position = global_position + scarto
	_mine.append(m)
	Suoni.suona("posa_mina", -6.0)
	return true


# --- Danni, contatti, ripartenza ----------------------------------------------

## Danneggia bersagli e sfonda il sale incrinato entro un raggio (in pixel).
func onda_urto(centro: Vector2, raggio: float) -> void:
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if b.global_position.distance_to(centro) < raggio + 0.8 * U:
			if b.has_method("urto"):
				b.urto(5)
			else:
				b.colpisci(5)
	for f in get_tree().get_nodes_in_group("fragile"):
		if _distanza_da_blocco(f, centro) < raggio:
			sfonda(f)
	for f in get_tree().get_nodes_in_group("falsa"):
		if _distanza_da_blocco(f, centro) < raggio:
			f.rivela()


func _distanza_da_blocco(blocco: Node2D, p: Vector2) -> float:
	var forma: RectangleShape2D = blocco.get_child(0).shape
	var locale := blocco.global_transform.affine_inverse() * p
	var mezzo := forma.size * 0.5
	return (locale - locale.clamp(-mezzo, mezzo)).length()


func sfonda(blocco: Node) -> void:
	if blocco.is_in_group("fragile"):
		blocco.remove_from_group("fragile")
		Effetti.crollo(blocco.get_parent(), blocco)
		blocco.queue_free()


## Chiamata dai bersagli al contatto.
func tocca_nemico(nemico: Node2D) -> void:
	if raccolta:
		if nemico.has_method("para_la_sfera") and nemico.para_la_sfera():
			_rimbalza_sullo_scudo(nemico)
			return
		nemico.colpisci(10)  # immunità al contatto: in forma raccolta il danno lo subisce il nemico
		return
	if e_comune(nemico):
		ferisci(Partita.CASELLA, nemico.global_position, true)
		return
	ferisci(nemico.get("danno_contatto") if nemico.get("danno_contatto") != null else 15.0, nemico.global_position)


## Chi ha lo scudo respinge la sfera (Francesco, 2027-01-02): lui non perde energia e Nives nemmeno.
## Il colpo a terra invece passa: è la mossa che lo scudo lo strappa.
func _rimbalza_sullo_scudo(nemico: Node2D) -> void:
	if colpo_a_terra:
		return
	var lato := signf(global_position.x - nemico.global_position.x)
	if lato == 0.0:
		lato = -verso
	if _respinta != 0.0 or velocity.x * lato > U:
		return  # se ne sta già andando
	_respinta = lato * clampf(absf(velocity.x) * rimbalzo_scudo_resa, rimbalzo_scudo_min, rimbalzo_scudo_max)
	_t_respinta = rimbalzo_scudo_riparo
	_blocco_input = 0.25
	Suoni.suona("parata", -2.0, 0.8)
	Effetti.scintille(get_parent(), global_position + Vector2(-lato * RAGGIO_SFERA, -RAGGIO_SFERA), Color(1.0, 0.85, 0.55))


## I mostri comuni al contatto tolgono una casella intera di energia, sempre; i boss hanno la loro taratura.
func e_comune(nemico: Node2D) -> bool:
	return nemico.is_in_group("scudo") or (nemico.is_in_group("creatura") and nemico.get("sentinella") != true)


## Colpo subito da un nemico o da un proiettile: energia, spinta indietro, un attimo di invulnerabilità.
## `intero`: il danno non si dimezza nemmeno durante lo scontro con un boss.
func ferisci(quanto: float, da: Vector2, intero := false) -> void:
	if _invulnerabile > 0.0 or _t_respinta > 0.0:
		return
	_invulnerabile = 1.0
	_t_colpita = 0.3
	colpi_subiti += 1
	var lato := signf(global_position.x - da.x)
	if lato == 0.0:
		lato = -verso
	if raccolta:
		call_deferred("_alzati_se_puoi")
	velocity = Vector2(lato * 8.0 * U, -8.0 * U)
	_blocco_input = 0.25
	Suoni.suona("ferita", -4.0)
	Partita.danno(Partita.danno_mostro(quanto * (_quota_boss() if contro_un_boss() and not intero else 1.0)))


## C'è uno scontro col boss in corso? (è quando in basso compare la sua barra)
func contro_un_boss() -> bool:
	var hud: Variant = get_parent().get("hud")
	return hud != null and hud.get("boss") != null and is_instance_valid(hud.boss)


## Quota di danno dei colpi del boss in corso: la sua `durezza` se ne dichiara una, altrimenti metà.
func _quota_boss() -> float:
	var sua: Variant = get_parent().hud.boss.get("durezza")
	return sua if sua != null else DANNO_COI_BOSS


func _alzati_se_puoi() -> void:
	if puo_alzarsi():
		_alzati()


## Vita persa: il mondo si ferma (lo fa Partita) e si muove solo Nives, che si accascia.
func _su_caduta() -> void:
	_caduta = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fascio.attivo = false
	_schiaccia = Vector2.ONE
	_sprite.scale = Vector2.ONE
	_sprite.speed_scale = 1.0
	if Partita.causa == "vuoto":
		return
	Suoni.suona("caduta", -8.0, 0.7)


func _accasciati(delta: float) -> void:
	_sprite.visible = true
	_sprite.flip_h = verso < 0
	var su := Partita.quanto_si_e_rialzata()
	if su > 0.0:
		_rimettiti_in_piedi(su)
		return
	if Partita.causa == "vuoto":
		global_position.y += caduta_max * delta  # sparisce nel buio
		_mostra("caduta", 0)
		return
	velocity.y = minf(velocity.y + gravita * delta, caduta_max)
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * U * delta)
	move_and_slide()
	# in volo resta nella posa del colpo; dove non c'è spazio per stare in piedi è già in ginocchio
	if is_on_floor() or _caduta > 0.0:
		var prima := _posa_caduta()
		_caduta += delta * (1.0 if Partita.vite <= 0 else SVELTA)
		if raccolta and _caduta < POSA_IN_GINOCCHIO / FPS_CADUTA:
			_caduta = POSA_IN_GINOCCHIO / FPS_CADUTA
		if prima < POSA_IN_GINOCCHIO and _posa_caduta() >= POSA_IN_GINOCCHIO:
			Suoni.suona("colpo_a_terra", -12.0, 1.1)
		elif prima < POSA_DISTESA and _posa_caduta() >= POSA_DISTESA:
			Suoni.suona("colpo_a_terra", -8.0, 0.8)
	_mostra("caduta", _posa_caduta())


const FPS_CADUTA := 12.0
const SVELTA := 1.4  # quando restano altre vite la caduta è più rapida e si ferma in ginocchio
const POSE_CADUTA := 18
const POSA_IN_GINOCCHIO := 7
const POSA_BREVE := 11  # in ginocchio, la testa china e la visiera spenta
const POSA_DISTESA := 14

func _posa_caduta() -> int:
	return clampi(int(_caduta * FPS_CADUTA), 0, POSA_BREVE if Partita.vite > 0 else POSE_CADUTA - 1)


# --- Rialzarsi contro un boss -----------------------------------------------------
# Richiesta di Francesco: persa una vita contro un boss, Nives si rialza dov'è e continua; il boss non ricomincia.

const INVULNERABILE_RIALZATA := 3.0  # secondi (Francesco): il boss può esserle addosso
var _posti_sicuri: Array[Vector2] = []  # gli ultimi punti in cui poggiava bene i piedi, dal più vecchio
var _t_posto := 0.0
var _alzata := false


## Durante lo scontro, ogni quarto di secondo annota dove sta, se ha terreno sotto entrambi i piedi.
func _annota_posto(delta: float) -> void:
	if not contro_un_boss():
		_posti_sicuri.clear()  # fuori dall'arena non valgono: il cancello la chiude
		return
	_t_posto -= delta
	if _t_posto > 0.0 or raccolta or not is_on_floor() or not _terra_sotto(global_position):
		return
	_t_posto = 0.25
	_posti_sicuri.append(global_position)
	if _posti_sicuri.size() > 40:
		_posti_sicuri.pop_front()


## Terreno a contatto coi piedi, da un lato all'altro del corpo (anche su un pendio o accanto a una parete).
func _terra_sotto(p: Vector2) -> bool:
	for dx in [-0.6, 0.0, 0.6]:
		if not _raggio_terra(p + Vector2(dx * U, -U), 2.0 * U):
			return false
	return true


func _raggio_terra(da: Vector2, quanto: float) -> bool:
	var raggio := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, quanto), 1, [get_rid()])
	raggio.hit_from_inside = true
	return not get_world_2d().direct_space_state.intersect_ray(raggio).is_empty()


## L'ultimo punto annotato che ha ancora il terreno sotto (piattaforme e ponti possono essersene andati).
func _posto_sicuro() -> Vector2:
	for i in range(_posti_sicuri.size() - 1, -1, -1):
		if _terra_sotto(_posti_sicuri[i]):
			return _posti_sicuri[i]
	return Vector2.INF


func puo_rialzarsi_qui() -> bool:
	if not contro_un_boss():
		return false
	# colpita appena entrata, prima di aver annotato un punto: basta che sotto ci sia il terreno
	return _posto_sicuro() != Vector2.INF or (Partita.causa != "vuoto" and _raggio_terra(global_position + Vector2(0, -0.4 * U), 8.0 * U))


func _rimettiti_in_piedi(quanto: float) -> void:
	if not _alzata:
		_alzata = true
		velocity = Vector2.ZERO
		# caduta nel vuoto, o spinta dal colpo oltre un bordo
		if Partita.causa == "vuoto" or not _raggio_terra(global_position + Vector2(0, -0.4 * U), 2.0 * U):
			var p := _posto_sicuro()
			if p != Vector2.INF:
				global_position = p
		Suoni.suona("lanterna", -10.0, 1.2)
	_mostra("caduta", clampi(roundi(lerpf(POSA_BREVE, 3.0, quanto)), 3, POSA_BREVE))


func _su_rialzata() -> void:
	_fine_caduta()
	_invulnerabile = INVULNERABILE_RIALZATA
	get_parent().hud.avviso(tr("Nives si rialza. ") + (tr("Resta una vita.") if Partita.vite == 1 else tr("Restano %d vite.") % Partita.vite), 1.6)


func _su_vita_persa() -> void:
	# differito: la vita si perde spesso dentro un segnale di collisione
	riparti.call_deferred()
	_invulnerabile = 2.0


func _fine_caduta() -> void:
	_caduta = -1.0
	_alzata = false
	process_mode = Node.PROCESS_MODE_INHERIT
	_t_colpita = 0.0
	_blocco_input = 0.0
	_ricarica_sfera()
	# Il motore fisico sposta davvero il corpo solo al passo seguente: cambiare forma adesso la accenderebbe ancora
	# in fondo al baratro, che la conterebbe come una caduta nuova (Nives riprecipitava dalla lanterna attraverso il
	# pavimento). Se era raccolta si alza da sé appena la forma è di nuovo libera.
	_forma_ferma = 2
	colpo_a_terra = false


func riparti() -> void:
	_fine_caduta()
	Effetti.scossa = 0.0
	global_position = punto_ripartenza
	velocity = Vector2.ZERO
	velocita_rotola = 0.0


# --- Animazioni ----------------------------------------------------------------

const CORSE := ["corsa", "corsa_salita", "corsa_spara", "corsa_su"]  # due passi per ciclo, dall'appoggio al volo

func _mostra(nome: String, fotogramma := -1) -> void:
	if _sprite.animation != nome:
		# tra due corse il passo continua da dove era, anche quando le pose sono in numero diverso
		var passo: bool = _sprite.animation in CORSE and nome in CORSE
		var fase := (_sprite.frame + _sprite.frame_progress) / _sprite.sprite_frames.get_frame_count(_sprite.animation)
		_sprite.play(nome)
		if passo:
			var f := fase * _sprite.sprite_frames.get_frame_count(nome)
			_sprite.set_frame_and_progress(int(f), fmod(f, 1.0))
	if fotogramma >= 0:
		_sprite.pause()
		_sprite.frame = fotogramma
	elif not _sprite.is_playing():
		_sprite.play(nome)
	var d: Dictionary = _misure[nome]
	_sprite.position = Vector2(0, -CENTRO_SFERA) if d["sfera"] else Vector2(0, (d.get("sotto", 0) - d["altezza"] * 0.5) * _sprite.scale.y + roundf(_gradino))


func _scegli_animazione() -> void:
	# lo schiacciamento torna piano alla forma normale; da ferma, un respiro lento
	var dt := get_physics_process_delta_time()
	_schiaccia = _schiaccia.lerp(Vector2.ONE, minf(1.0, dt * 12.0))
	_respiro += dt
	var sc := _schiaccia
	_sprite.scale = Vector2.ONE if raccolta else sc
	_gradino = move_toward(_gradino, 0.0, dt * 90.0)
	_sprite.flip_h = verso < 0
	_sprite.speed_scale = 1.0
	_sprite.visible = not (_invulnerabile > 0.0 and int(_invulnerabile * 12.0) % 2 == 0)
	# la corazza lampeggia di rosso negli ultimi secondi della forma raccolta, e più in fretta oltre il tempo
	var rossa := raccolta and sfera_resta <= sfera_preavviso and fmod(_respiro, 0.4 if sfera_resta > 0.0 else 0.2) < (0.2 if sfera_resta > 0.0 else 0.1)
	_sprite.self_modulate = Color(1.0, 0.45, 0.35) if rossa else Color.WHITE
	if raccolta:
		if _t_trasforma > 0.0:
			_mostra("raccolta")
		elif _t_impatto > 0.0:
			_mostra("colpo", 2)
		elif colpo_a_terra:
			_mostra("colpo", 1)
		else:
			_mostra("rotola")
			_sprite.flip_h = velocity.x < 0.0
			_sprite.speed_scale = clampf(absf(velocity.x) / (9.0 * U), 0.0, 3.0)
		return
	var a_terra := is_on_floor()
	var sparando: bool = Input.is_action_pressed("sparo") or _fascio.attivo
	if _t_alzata > 0.0:
		_mostra("raccolta", clampi(int(_t_alzata / (5.0 / 24.0) * 5.0), 0, 4))
	elif _t_colpita > 0.0:
		_mostra("colpita", 0)
	elif _t_posa > 0.0:
		_mostra("lascia_mina")
	elif accovacciata:
		_mostra("accovacciata")
	elif Partita.stato == Partita.Stato.VINTO and a_terra and absf(velocity.x) < 0.8 * U and not sparando:
		# livello superato: tre pose di slancio, poi il fucile al cielo e il mantello al vento
		_t_vittoria += dt
		var f := int(_t_vittoria * _misure["vittoria"]["fps"])
		_mostra("vittoria", f if f < 3 else 3 + (f - 3) % (int(_misure["vittoria"]["fotogrammi"]) - 3))
	elif sparando and (not a_terra or mira.y != 0.0):
		var posa := _posa_di_tiro()
		_mostra(posa[0], -1 if posa[0] in PASSI_TIRO else posa[1])
	elif a_terra:
		var ix := Input.get_axis("sinistra", "destra")
		var corre := absf(velocity.x) > 0.8 * U
		if corre and not _correva:
			_t_partenza = 0.19
		_correva = corre
		# in salita: la normale del terreno punta contro il verso della corsa
		var salita := get_floor_normal().x * velocity.x < -0.15 * U
		# frena anche chi spinge dalla parte opposta: il corpo guarda ancora dove sta andando
		var contro := absf(ix) >= 0.3 and signf(ix) != signf(velocity.x)
		var frena := corre and (absf(ix) < 0.3 or contro) and absf(velocity.x) > (0.8 if _slancio else 2.0) * U and not sparando
		if frena and not _frenava and _slancio and not sul_vetro:
			Effetti.sbuffo(get_parent(), global_position + Vector2(signf(velocity.x) * 8.0, 0.0), signf(velocity.x))
		_frenava = frena
		if frena:
			_mostra("frenata")
			if contro:
				_sprite.flip_h = velocity.x < 0.0
		elif corre and _t_partenza > 0.0 and not sparando:
			_mostra("partenza")
		elif corre and not _mira_ferma:
			if mira.y > 0.1:
				_mostra("corsa_su")  # il fucile è già alzato prima del colpo
			else:
				_mostra("corsa_spara" if sparando else ("corsa_salita" if salita else "corsa"))
			# il passo segue la velocità: in salita o col vento contro le gambe rallentano
			_sprite.speed_scale = clampf(absf(velocity.x) / velocita_corsa, 0.55, 1.25)
		elif mira.y > 0.5 and mira.x == 0.0:
			_mostra("mira", 2)
		elif mira.y > 0.1:
			_mostra("mira", 1)
		elif mira.y < -0.5 and mira.x == 0.0:
			_mostra("mira", 4)
		elif mira.y < -0.1:
			_mostra("mira", 3)
		elif sparando:
			_mostra("spara")
		elif _mira_ferma:
			_mostra("mira", 0)
		elif _t_atterra > 0.0:
			_mostra("atterraggio")
		else:
			_mostra("ferma")
	else:
		if scivola:
			_mostra("muro")
		elif _t_balzo > 0.0:
			_mostra("balzo")
		elif _t_salto_muro > 0.0:
			_mostra("salto_muro")
		else:
			var k := 0 if velocity.y < -6.0 * U else (1 if velocity.y < 0.0 else (2 if velocity.y < 6.0 * U else 3))
			_mostra("salto", k)
