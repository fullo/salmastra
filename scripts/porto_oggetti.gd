class_name PortoOggetti
extends RefCounted
## Oggetti del porto arenato (livello 2): crosta di sale che cede, sfiati di salamoia,
## carrello delle saline sulle rotaie, travi basse, carico della gru, lanterna del molo
## con il ponte levatoio. Sono classi interne: livello2.gd le crea con i suoi costruttori.

const U := 29.0
const CreaturaPorto := preload("res://scripts/creatura_porto.gd")


## Vero se Nives sta in piedi (o rotola) sopra il corpo, entro mezza larghezza.
static func nives_sopra(n: Node2D, corpo: Node2D, mezza: float, quota_cima: float) -> bool:
	if n == null:
		return false
	var dx := absf(n.global_position.x - corpo.global_position.x)
	var dy: float = n.global_position.y - quota_cima
	return dx < mezza + 6.0 and dy > -6.0 and dy < 4.0 and n.is_on_floor()


## Crosta di sale sopra una vasca di evaporazione: regge un attimo, poi cede.
## Si aggiunge come figlia di un blocco (StaticBody2D) e lo comanda. Torna dopo qualche secondo.
class Crosta extends Node:
	var mezza := 0.0
	var cima := 0.0
	var _blocco: StaticBody2D
	var _t := -1.0
	var _assente := 0.0
	var _n: Node2D

	func _ready() -> void:
		_blocco = get_parent()
		_blocco.add_to_group("crosta")
		var forma: RectangleShape2D = _blocco.get_child(0).shape
		mezza = forma.size.x * 0.5
		cima = _blocco.global_position.y - forma.size.y * 0.5

	func _physics_process(delta: float) -> void:
		if _n == null:
			_n = _blocco.get_tree().get_first_node_in_group("giocatrice")
		if _assente > 0.0:
			_assente -= delta
			if _assente <= 0.0:
				# torna solo se Nives non è lì in mezzo
				if _n and absf(_n.global_position.x - _blocco.global_position.x) < mezza + 20.0 and absf(_n.global_position.y - cima) < 60.0:
					_assente = 0.5
					return
				_blocco.get_child(0).set_deferred("disabled", false)
				_blocco.visible = true
				_blocco.modulate = Color(1, 1, 1, 0)
				_blocco.create_tween().tween_property(_blocco, "modulate:a", 1.0, 0.4)
			return
		if _t < 0.0:
			if PortoOggetti.nives_sopra(_n, _blocco, mezza, cima):
				_t = 0.0
				Suoni.suona("parata", -14.0, 0.5)
			return
		_t += delta
		# trema sempre di più prima di cedere
		_blocco.get_child(1).position.x = sin(_t * 70.0) * _t * 3.0
		if _t > 0.45:
			_cedi()

	func _cedi() -> void:
		_t = -1.0
		_blocco.get_child(1).position.x = 0.0
		Effetti.crollo(_blocco.get_parent(), _blocco)
		Suoni.suona("colpo_a_terra", -10.0, 1.4)
		_blocco.get_child(0).set_deferred("disabled", true)
		_blocco.visible = false
		_assente = 4.0


## Sfiato di salamoia: gorgoglia, poi spara un getto di sale che lancia Nives in alto
## (molto più in alto se è raccolta a sfera).
class Sfiato extends Node2D:
	var periodo := 3.0
	var scarto := 0.0
	var altezza := 7.0  # in unità: fin dove arriva il getto
	var spinta := 16.0 * U
	var spinta_sfera := 21.0 * U
	var _t := 0.0
	var _sprite: AnimatedSprite2D
	var _getto: CPUParticles2D
	var _n: Node2D
	var _fase := ""
	var _lanciata := false  # un solo lancio per getto

	func _ready() -> void:
		process_physics_priority = 10  # dopo Nives: il lancio vale anche se lei era appena atterrata
		_t = scarto
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = CreaturaPorto.fotogrammi("oggetti")
		_sprite.play("soffione")
		_sprite.pause()
		_sprite.position.y = -8
		add_child(_sprite)
		_getto = CPUParticles2D.new()
		_getto.emitting = false
		_getto.amount = 60
		_getto.lifetime = 0.55
		_getto.direction = Vector2(0, -1)
		_getto.spread = 6.0
		_getto.gravity = Vector2(0, 300)
		_getto.initial_velocity_min = altezza * U * 1.6
		_getto.initial_velocity_max = altezza * U * 2.0
		_getto.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_getto.emission_rect_extents = Vector2(7, 2)
		_getto.scale_amount_min = 2.0
		_getto.scale_amount_max = 4.0
		_getto.color = Color(0.98, 0.92, 0.95, 0.85)
		_getto.position.y = -10
		add_child(_getto)

	func attivo() -> bool:
		return fmod(_t, periodo) > periodo - 0.8

	func _physics_process(delta: float) -> void:
		_t += delta
		var k := fmod(_t, periodo)
		var fase := "calmo"
		if k > periodo - 0.8:
			fase = "getto"
		elif k > periodo - 1.4:
			fase = "gorgoglio"
		if fase != _fase:
			_fase = fase
			_getto.emitting = fase == "getto"
			_lanciata = false
			_sprite.frame = {"calmo": 0, "gorgoglio": 1, "getto": 2}[fase]
			if _vicino():
				if fase == "gorgoglio":
					Suoni.suona("gorgoglio", -8.0)
				elif fase == "getto":
					Suoni.suona("soffione", -6.0)
		if fase == "gorgoglio":
			_sprite.position.y = -8 + (1.0 if int(_t * 20.0) % 2 == 0 else 0.0)
		if fase != "getto" or _lanciata:
			return
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		var d: Vector2 = _n.global_position - global_position
		if absf(d.x) < 0.9 * U and d.y < 0.3 * U and d.y > -altezza * U:
			var v: float = spinta_sfera if _n.raccolta else spinta
			_lanciata = true
			_n.velocity.y = -v
			_n.set("balzo_disponibile", true)
			if _n.raccolta:
				_n.set("colpo_a_terra", false)
			# un primo passo verso l'alto: così Nives si stacca subito dal suolo
			_n.move_and_slide()

	func _vicino() -> bool:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		return _n != null and _n.global_position.distance_to(global_position) < 14.0 * U


## Carrello delle saline: parte quando Nives ci sale sopra e corre lungo le rotaie
## fino al respingente in fondo. Se Nives torna indietro (per esempio a una lanterna),
## il carrello la aspetta di nuovo all'inizio.
class Carrello extends AnimatableBody2D:
	var rotaia: PackedVector2Array  # punti in pixel
	var velocita := 9.0 * U
	var stato := "fermo"  # fermo, corsa, arrivato
	var _dist := 0.0
	var _vel := 0.0
	var _lung := 0.0
	var _n: Node2D
	var _rumore := 0.0
	var _a_bordo := 99.0  # secondi da quando Nives ha lasciato il pianale
	var _scarto := 0.0  # dove stava Nives sul pianale (pixel, rispetto al centro)

	func _ready() -> void:
		process_physics_priority = 5  # dopo Nives, per tenerla a bordo nei salti
		sync_to_physics = true
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(58, 22)
		f.shape = r
		f.position.y = -18
		add_child(f)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = CreaturaPorto.fotogrammi("oggetti")
		s.play("carrello")
		s.position.y = -17
		add_child(s)
		for i in rotaia.size() - 1:
			_lung += rotaia[i].distance_to(rotaia[i + 1])
		global_position = rotaia[0]

	func cima() -> float:
		return global_position.y - 29.0

	func _punto(d: float) -> Vector2:
		for i in rotaia.size() - 1:
			var l := rotaia[i].distance_to(rotaia[i + 1])
			if d <= l:
				return rotaia[i].lerp(rotaia[i + 1], d / l)
			d -= l
		return rotaia[-1]

	func _physics_process(delta: float) -> void:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
			return
		match stato:
			"fermo":
				if PortoOggetti.nives_sopra(_n, self, 29.0, cima()):
					stato = "corsa"
					Suoni.suona("frenata", -10.0, 0.6)
			"corsa":
				_vel = move_toward(_vel, velocita, 6.0 * U * delta)
				var resta := _lung - _dist
				if resta < 3.0 * U:
					_vel = minf(_vel, maxf(resta / (3.0 * U), 0.15) * velocita)
				_dist = minf(_dist + _vel * delta, _lung)
				global_position = _punto(_dist)
				_tieni_a_bordo(delta)
				_rumore -= delta
				if _rumore <= 0.0:
					_rumore = 1.1
					Suoni.suona("carrello", -8.0)
				if _dist >= _lung:
					stato = "arrivato"
					_vel = 0.0
					Suoni.suona("frenata", -4.0)
					Effetti.scuoti(0.3)
			"arrivato":
				# Nives è tornata indietro: il carrello si rimette all'inizio delle rotaie
				if _n.global_position.x < rotaia[0].x + 2.0 * U and _n.global_position.distance_to(global_position) > 20.0 * U:
					rimetti()

	## Saltando (o se un colpo la sbalza) mentre il carrello corre, Nives resta sopra il pianale:
	## si muove insieme al carrello finché non riatterra.
	func _tieni_a_bordo(delta: float) -> void:
		if PortoOggetti.nives_sopra(_n, self, 29.0, cima()):
			_a_bordo = 0.0
			_scarto = clampf(_n.global_position.x - global_position.x, -20.0, 20.0)
			return
		_a_bordo += delta
		if _a_bordo < 1.6 and not _n.is_on_floor() and _n.global_position.y < cima() + 6.0 and _n.global_position.y > cima() - 6.0 * U:
			_n.global_position.x = global_position.x + _scarto
			_n.velocity.x = 0.0

	func rimetti() -> void:
		_a_bordo = 99.0
		stato = "fermo"
		_dist = 0.0
		_vel = 0.0
		global_position = rotaia[0]


## Trave bassa di traverso al canale: in piedi si sbatte la testa, a sfera ci si passa sotto.
class Trave extends Area2D:
	var larga := 1.0  # unità

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 2
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(larga * U, 0.7 * U)
		f.shape = r
		add_child(f)
		z_index = 1

	func _draw() -> void:
		var w := larga * U * 0.5
		draw_rect(Rect2(-w, -10, w * 2, 20), Color(0.25, 0.16, 0.12))
		draw_rect(Rect2(-w, -10, w * 2, 4), Color(0.48, 0.34, 0.24))
		draw_rect(Rect2(-w + 2, -6, w * 2 - 4, 12), Color(0.38, 0.25, 0.18))
		for x in [-w + 5, w - 9]:
			draw_rect(Rect2(x, -4, 4, 4), Color(0.42, 0.56, 0.5))  # chiodi di verderame
		# cartello di pericolo a strisce
		for i in 4:
			draw_rect(Rect2(-12 + i * 6, 2, 3, 6), Color(0.9, 0.7, 0.3) if i % 2 == 0 else Color(0.2, 0.12, 0.1))

	func _physics_process(_delta: float) -> void:
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta:
				b.ferisci(15.0, global_position + Vector2(8, 0))


## Carico appeso alla gru: una cassa larga su cui si sale, che va avanti e indietro
## sopra il fondo asciutto del porto.
class Carico extends AnimatableBody2D:
	var da := Vector2.ZERO  # pixel
	var a := Vector2.ZERO
	var periodo := 6.0
	var quota_braccio := 0.0  # pixel: da dove pende la catena
	var larga := 3.0  # unità
	var _t := 0.0

	func _ready() -> void:
		sync_to_physics = true
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(larga * U, 0.9 * U)
		f.shape = r
		f.position.y = 0.45 * U
		add_child(f)
		global_position = da

	func _physics_process(delta: float) -> void:
		_t += delta
		var k := 0.5 - 0.5 * cos(_t / periodo * TAU)
		global_position = da.lerp(a, k)
		queue_redraw()

	func _draw() -> void:
		var w := larga * U * 0.5
		var h := 0.9 * U
		var su := quota_braccio - global_position.y
		draw_line(Vector2(-w * 0.6, 0), Vector2(0, -26), Color(0.3, 0.26, 0.26), 2.0)
		draw_line(Vector2(w * 0.6, 0), Vector2(0, -26), Color(0.3, 0.26, 0.26), 2.0)
		draw_line(Vector2(0, -26), Vector2(0, su), Color(0.26, 0.22, 0.24), 3.0)
		draw_circle(Vector2(0, -26), 4.0, Color(0.42, 0.56, 0.5))
		draw_rect(Rect2(-w, 0, w * 2, h), Color(0.27, 0.18, 0.14))
		draw_rect(Rect2(-w + 2, 2, w * 2 - 4, h - 4), Color(0.45, 0.31, 0.22))
		for x in range(int(-w) + 10, int(w) - 4, 14):
			draw_line(Vector2(x, 2), Vector2(x, h - 2), Color(0.33, 0.22, 0.16), 2.0)
		draw_rect(Rect2(-w, 0, w * 2, 3), Color(0.6, 0.45, 0.3))


## Carrello del braccio della gru: scorre in cima e mostra da dove pende il carico (solo disegno).
class Gru extends Node2D:
	var base := Vector2.ZERO  # pixel, piede della torre
	var cima := 0.0  # pixel
	var da_x := 0.0
	var a_x := 0.0

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		var c := Color(0.32, 0.24, 0.26)
		var c2 := Color(0.42, 0.56, 0.5)
		var p := base - global_position
		var t := Vector2(p.x, cima - global_position.y)
		for s in [-8.0, 8.0]:
			draw_line(p + Vector2(s, 0), t + Vector2(s * 0.6, 0), c, 3.0)
		var y := p.y - 14.0
		while y > t.y + 10.0:
			draw_line(Vector2(p.x - 7, y), Vector2(p.x + 7, y - 12), c, 1.5)
			draw_line(Vector2(p.x + 7, y), Vector2(p.x - 7, y - 12), c, 1.5)
			y -= 14.0
		var x0 := minf(da_x, a_x) - global_position.x - 20.0
		var x1 := maxf(da_x, a_x) - global_position.x + 20.0
		draw_line(Vector2(minf(x0, t.x - 30), t.y), Vector2(maxf(x1, t.x + 30), t.y), c, 5.0)
		draw_line(Vector2(minf(x0, t.x - 30), t.y - 2), Vector2(maxf(x1, t.x + 30), t.y - 2), c2, 1.0)
		draw_line(Vector2(t.x, t.y - 26), Vector2(x0, t.y), c, 1.5)
		draw_line(Vector2(t.x, t.y - 26), Vector2(x1, t.y), c, 1.5)
		draw_line(Vector2(t.x, t.y), Vector2(t.x, t.y - 26), c, 3.0)


## Lanterna di segnalazione del molo: tenuta nel Fascio per un attimo si accende
## e abbassa il ponte levatoio collegato.
class LanternaMolo extends Node2D:
	signal accesa
	var luce := 0.0
	var acceso := false
	var _sprite: AnimatedSprite2D
	var _n: Node2D
	var _t := 0.0

	func _ready() -> void:
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = CreaturaPorto.fotogrammi("oggetti")
		_sprite.play("lanterna_spenta")
		_sprite.position.y = -26
		add_child(_sprite)

	func centro() -> Vector2:
		return global_position + Vector2(0, -41)

	## Il Fascio di Nives passa sulla lente?
	func nel_fascio() -> bool:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		var f: Node2D = _n.get("_fascio") if _n else null
		if f == null or not f.visible:
			return false
		var dir := Vector2.RIGHT.rotated(f.angolo)
		var v := centro() - f.global_position
		var lungo := v.dot(dir)
		return lungo > 0.0 and lungo < f.lunghezza + 10.0 and absf(v.cross(dir)) < 16.0

	func _physics_process(delta: float) -> void:
		_t += delta
		if acceso:
			_sprite.modulate = Color(1, 1, 1).lerp(Color(1.3, 1.2, 1.0), 0.5 + 0.5 * sin(_t * 3.0))
			return
		if nel_fascio():
			luce += delta
			_sprite.modulate = Color(1, 1, 1).lerp(Color(1.8, 1.5, 1.1), luce / 0.8)
			if luce >= 0.8:
				accendi()
		else:
			luce = maxf(luce - delta * 0.5, 0.0)
			_sprite.modulate = Color(1, 1, 1).lerp(Color(1.8, 1.5, 1.1), luce / 0.8)

	func accendi() -> void:
		if acceso:
			return
		acceso = true
		_sprite.play("lanterna_accesa")
		add_to_group("luce")
		set_meta("raggio", 70.0)
		Suoni.suona("prisma")
		Effetti.scintille(get_parent(), centro(), Color(1.0, 0.85, 0.5))
		accesa.emit()


## Ponte levatoio: alzato fa da muro, abbassato fa da passerella sul vuoto.
class Ponte extends StaticBody2D:
	var lungo := 6.0  # unità
	var abbassato := false

	func _ready() -> void:
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(lungo * U, 0.5 * U)
		f.shape = r
		f.position = Vector2(lungo * U * 0.5, 0.25 * U)
		add_child(f)
		rotation = -PI * 0.5  # alzato: il ponte sta in piedi sul cardine
		z_index = -1

	func _draw() -> void:
		var l := lungo * U
		var h := 0.5 * U
		draw_rect(Rect2(0, 0, l, h), Color(0.27, 0.18, 0.14))
		draw_rect(Rect2(1, 1, l - 2, h - 3), Color(0.47, 0.33, 0.23))
		for x in range(8, int(l) - 4, 12):
			draw_line(Vector2(x, 1), Vector2(x, h - 2), Color(0.34, 0.23, 0.17), 2.0)
		draw_rect(Rect2(0, 0, l, 2), Color(0.62, 0.47, 0.32))
		draw_circle(Vector2(4, h * 0.5), 4.0, Color(0.42, 0.56, 0.5))

	func abbassa() -> void:
		if abbassato:
			return
		abbassato = true
		Suoni.suona("cancello")
		var tw := create_tween()
		tw.tween_property(self, "rotation", 0.0, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): Effetti.scuoti(0.4))


## Segreto: un punto nascosto del livello. Ha un nome (id) e il premio che contiene;
## quando Nives ci arriva conta come scoperto. Tutti i segreti stanno nel gruppo "segreto",
## così il sistema comune dei segreti e delle armi può trovarli e collegarsi al segnale.
class Segreto extends Area2D:
	signal scoperto(id: String)
	var id := ""
	var premio := ""  # il premio che contiene (potenziamento di un'arma, vita...)
	var conta := true  # falso se il segreto è già contato da altro (per esempio una parete falsa)
	var trovato := false

	func _ready() -> void:
		add_to_group("segreto")
		collision_layer = 0
		collision_mask = 2
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(2.0 * U, 2.0 * U)
		f.shape = r
		f.position.y = -1.0 * U
		add_child(f)
		body_entered.connect(func(b):
			if b.is_in_group("giocatrice"):
				scopri())

	func scopri() -> void:
		if trovato:
			return
		trovato = true
		if conta:
			Partita.segreti_trovati += 1
			Partita.punti(1000)
			Suoni.suona("segreto")
			Effetti.testo(get_parent(), global_position + Vector2(0, -2.2 * U), "Segreto!", Color(0.8, 0.95, 1.0))
		scoperto.emit(id)


## Il fermo della catena che tiene alzato il ponte levatoio: chi non ha il Fascio
## lo spezza a colpi (Rosa, Dischi, una mina lanciata vicino) e il ponte cade giù.
class Fermo extends Area2D:
	signal spezzato
	var vita := 12
	var attivo := true
	var aggancio := Vector2.ZERO  # pixel, dove la catena è legata a terra
	var _lampo := 0.0

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0
		var f := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 9.0
		f.shape = c
		add_child(f)
		z_index = 1

	func _process(delta: float) -> void:
		_lampo = maxf(_lampo - delta * 6.0, 0.0)
		queue_redraw()

	func _draw() -> void:
		if not attivo:
			return
		var a := aggancio - global_position
		var n := int(a.length() / 7.0)
		for i in n:
			var p := a * (float(i) + 0.5) / n
			draw_arc(p, 3.0, 0, TAU, 8, Color(0.3, 0.26, 0.26), 2.0)
		var col := Color(0.42, 0.56, 0.5).lerp(Color(1, 1, 1), _lampo)
		draw_rect(Rect2(-7, -8, 14, 16), Color(0.2, 0.14, 0.12))
		draw_rect(Rect2(-5, -6, 10, 12), col)
		draw_arc(Vector2(0, -8), 5.0, PI, TAU, 8, Color(0.2, 0.14, 0.12), 3.0)
		# crepe che crescono coi colpi
		if vita < 8:
			draw_line(Vector2(-4, -4), Vector2(1, 2), Color(0.1, 0.06, 0.06), 1.0)
		if vita < 4:
			draw_line(Vector2(3, -5), Vector2(-1, 5), Color(0.1, 0.06, 0.06), 1.0)

	func colpisci(danno: int) -> void:
		if not attivo:
			return
		vita -= danno
		_lampo = 1.0
		Suoni.suona("parata", -6.0, 0.8)
		if vita <= 0:
			attivo = false
			remove_from_group("bersaglio")
			Suoni.suona("scudo")
			Effetti.scintille(get_parent(), global_position, Color(0.8, 0.9, 0.85))
			spezzato.emit()

	func urto(danno: int) -> void:
		colpisci(danno)
