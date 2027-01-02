class_name Sagoma
extends Node
## Disegno e zone dei mostri combaciano. Le zone sono riquadri scelti a mano: negli angoli escono dal disegno e
## lasciano fuori ali, zampe e spine. Qui si rimedia:
##   Sagoma.tocca(mostro, nives)   il contatto ferisce solo dove Nives tocca davvero qualcosa di disegnato, dentro
##                                 il riquadro di prima: il contatto può solo restringersi
##   Sagoma.segui(area, sprite, scoperto)   i colpi si fermano su tutto il disegno: all'area si aggiunge la figura
##                                 della posa in corso. Per i boss vale solo mentre nessun punto debole è scoperto,
##                                 così il corpo non gli fa da scudo più di prima
##   Sagoma.appoggia(sprite, pose) i piedi toccano terra anche dove la tavola ha righe vuote sotto
## Misure: tests/prova_sagome.gd. Testo per chi aggiunge mostri: docs/gameplay/zone-dei-mostri.md.

const MARGINE := 1  # pixel attorno al disegno che contano come toccati
const OPACO := 0.4
const FASCIA := 4

static var _maschere := {}  # texture -> BitMap allargata di MARGINE
static var _contorni := {}  # texture -> pezzi convessi
static var _vuote := {}  # texture -> righe vuote sotto i piedi

var _area: Area2D
var _sprite: AnimatedSprite2D
var _punto_debole := Callable()  # per i boss: il punto debole è scoperto?
var _forme := -1
var _tex: Texture2D
var _posa := Transform2D()
var _accese := true
var _toccata := false


# --- Contatto --------------------------------------------------------------------------

## `area` è la zona di contatto, quando non è il mostro stesso ma un suo pezzo che ferma anche i colpi.
static func tocca(mostro: Node, nives: Node2D, area: Area2D = null) -> bool:
	var disegni: Array = []
	_disegni(mostro, disegni)
	if disegni.is_empty():
		return true  # disegnato a mano libera: vale la sua zona
	var riquadri: Array = []
	if area == null:
		area = mostro as Area2D
	if area and not nives.raccolta:
		riquadri = area.get_children().filter(func(c): return c is CollisionShape2D and not c.disabled and c.shape is RectangleShape2D)
	var punti := _corpo(nives)
	for d in disegni:
		var tex := _immagine(d)
		if tex == null:
			continue
		var m := _maschera(tex, d is Sprite2D and d.hframes * d.vframes > 1)
		var dim := m.get_size()
		var inv: Transform2D = d.global_transform.affine_inverse()
		var campo := tex.get_size() if not d is Sprite2D else tex.get_size() / Vector2(d.hframes, d.vframes)
		var angolo: Vector2 = d.offset - (campo * 0.5 if d.centered else Vector2.ZERO)
		for p in punti:
			var q: Vector2 = inv * p - angolo
			if d.flip_h:
				q.x = campo.x - q.x
			if d.flip_v:
				q.y = campo.y - q.y
			if q.x < 0.0 or q.y < 0.0 or q.x >= campo.x or q.y >= campo.y:
				continue
			if d is Sprite2D:
				q += campo * Vector2(d.frame_coords)
			if int(q.x) < dim.x and int(q.y) < dim.y and m.get_bitv(Vector2i(q)) and _nei_riquadri(riquadri, p):
				return true
	return false


static func _nei_riquadri(riquadri: Array, p: Vector2) -> bool:
	if riquadri.is_empty():
		return true
	for c in riquadri:
		var q: Vector2 = c.global_transform.affine_inverse() * p
		var mezzo: Vector2 = c.shape.size * 0.5
		if absf(q.x) <= mezzo.x and absf(q.y) <= mezzo.y:
			return true
	return false


## Punti fitti dentro il corpo di Nives: la capsula in piedi o accovacciata, la sfera se è raccolta.
static func _corpo(nives: Node2D) -> PackedVector2Array:
	var alta := 56.0
	var raggio := 11.0
	for c in nives.get_children():
		if c is CollisionShape2D and not c.disabled:
			raggio = c.shape.radius
			alta = c.shape.height if c.shape is CapsuleShape2D else raggio * 2.0
			break
	var out := PackedVector2Array()
	var y := 1.0
	while y < alta:
		# mezza larghezza a questa quota
		var dal_bordo := minf(y, alta - y)
		var largo := raggio if dal_bordo >= raggio else sqrt(raggio * raggio - pow(raggio - dal_bordo, 2.0))
		for k in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			out.append(nives.global_position + Vector2(largo * k, -y))
		y += 3.0
	return out


static func _disegni(n: Node, out: Array) -> void:
	if n is CanvasItem and (not n.visible or n.modulate.a < 0.25):
		return
	if n is AnimatedSprite2D or n is Sprite2D:
		out.append(n)
	for c in n.get_children():
		_disegni(c, out)


static func _immagine(d: Node2D) -> Texture2D:
	if d is Sprite2D:
		return d.texture
	if d.sprite_frames == null or not d.sprite_frames.has_animation(d.animation):
		return null
	return d.sprite_frames.get_frame_texture(d.animation, d.frame)


static func _bitmap(tex: Texture2D) -> BitMap:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var m := BitMap.new()
	m.create_from_image_alpha(img, OPACO)
	return m


static func _maschera(tex: Texture2D, a_fotogrammi: bool) -> BitMap:
	if not _maschere.has(tex):
		var m: BitMap
		if a_fotogrammi:
			m = _bitmap(tex)
			m.grow_mask(MARGINE, Rect2i(Vector2i.ZERO, m.get_size()))
		else:
			m = BitMap.new()
			m.create(Vector2i(tex.get_size()))
			for f: ConvexPolygonShape2D in _contorno(tex):
				var r := Rect2i(Rect2(f.points[0], f.points[2] - f.points[0])).grow(MARGINE)
				m.set_bit_rect(r.intersection(Rect2i(Vector2i.ZERO, m.get_size())), true)
		_maschere[tex] = m
	return _maschere[tex]


# --- Colpi -----------------------------------------------------------------------------

static func segui(area: Area2D, sprite: AnimatedSprite2D = null, punto_debole_scoperto := Callable()) -> void:
	var s := Sagoma.new()
	s._area = area
	s._sprite = sprite
	s._punto_debole = punto_debole_scoperto
	area.add_child(s)


func _ready() -> void:
	_avvia.call_deferred()  # il mostro finisce prima di montarsi


func _avvia() -> void:
	if _sprite == null:
		_sprite = _area.get("_sprite")
	_forme = _area.create_shape_owner(self)
	# i contorni si calcolano al caricamento, non alla prima posa: niente scatti durante il gioco
	var sf := _sprite.sprite_frames
	for anim in sf.get_animation_names():
		for i in sf.get_frame_count(anim):
			_contorno(sf.get_frame_texture(anim, i))


func _physics_process(_delta: float) -> void:
	if _forme < 0 or not is_instance_valid(_sprite):
		return
	_aggiorna_forme()
	# all'inizio del tocco si avvisa il mostro anche se il suo _physics_process è fermo (lontano, in attesa)
	if _area.has_method("_su_corpo"):
		var ora := false
		if _area.monitoring and _area.has_overlapping_bodies():
			for b in _area.get_overlapping_bodies():
				if b.is_in_group("giocatrice") and tocca(_area, b):
					ora = true
					if not _toccata:
						_area._su_corpo(b)
		_toccata = ora


func _spente() -> bool:
	if not _sprite.is_visible_in_tree():
		return true
	for c in _area.get_children():
		if c is CollisionShape2D and c.disabled:
			return true
	return _punto_debole.is_valid() and _punto_debole.call()


func _aggiorna_forme() -> void:
	var accese := not _spente()
	if accese != _accese:
		_accese = accese
		_area.shape_owner_set_disabled(_forme, not accese)
	var tex := _immagine(_sprite)
	if not accese or tex == null:
		return
	# i pezzi partono dall'angolo in alto a sinistra della posa: qui si rimettono dove la posa è disegnata
	var campo := tex.get_size()
	var angolo := _sprite.offset - (campo * 0.5 if _sprite.centered else Vector2.ZERO)
	var specchio := Transform2D(Vector2(-1, 0) if _sprite.flip_h else Vector2(1, 0), Vector2(0, -1) if _sprite.flip_v else Vector2(0, 1),
		angolo + Vector2(campo.x if _sprite.flip_h else 0.0, campo.y if _sprite.flip_v else 0.0))
	var posa := _area.global_transform.affine_inverse() * _sprite.global_transform * specchio
	if not posa.is_equal_approx(_posa):
		_posa = posa
		_area.shape_owner_set_transform(_forme, posa)
	if tex != _tex:
		_tex = tex
		_area.shape_owner_clear_shapes(_forme)
		for f in _contorno(tex):
			_area.shape_owner_add_shape(_forme, f)


## Il disegno a fasce orizzontali: ogni fascia i suoi tratti pieni, e le fasce quasi uguali diventano un pezzo solo.
## Sbuffi di polvere, schegge e altre macchie staccate dal corpo non contano: non feriscono e non fermano i colpi.
static func _contorno(tex: Texture2D) -> Array:
	if not _contorni.has(tex):
		var m := _bitmap(tex)
		var dim := m.get_size()
		var pezzi: Array = []
		var aperti: Array = []  # [x0, x1, y0, macchia, ultima fascia]
		for tratti: Array in _corpo_intero(m) + [[]]:
			var y: int = tratti[0][2] if not tratti.is_empty() else dim.y
			var restano: Array = []
			for a in aperti:
				var segue: Array = tratti.filter(func(t): return t[2] == a[4] + FASCIA and absi(t[0] - a[0]) <= 2 and absi(t[1] - a[1]) <= 2)
				if segue.is_empty():
					pezzi.append(_fascia(a[0], a[1], a[2], mini(a[4] + FASCIA, dim.y)))
				else:
					tratti.erase(segue[0])
					a[4] = y
					restano.append(a)
			for t in tratti:
				restano.append([t[0], t[1], t[2], t[3], t[2]])
			aperti = restano
		_contorni[tex] = pezzi
	return _contorni[tex]


## I tratti pieni [x0, x1, y, macchia], fascia per fascia, tolte le macchie piccole.
static func _corpo_intero(m: BitMap) -> Array:
	var dim := m.get_size()
	var fasce: Array = []
	var capo: Array = []  # a quale macchia si è unita ogni macchia
	var sopra: Array = []
	for y in range(0, dim.y, FASCIA):
		var riga := mini(y + FASCIA / 2, dim.y - 1)
		var tratti: Array = []
		var x0 := -1
		for x in dim.x + 1:
			var pieno := x < dim.x and m.get_bit(x, riga)
			if pieno and x0 < 0:
				x0 = x
			elif not pieno and x0 >= 0:
				if x - x0 >= 3:
					var mia := capo.size()
					capo.append(mia)
					for s in sopra:
						if s[0] < x + 2 and s[1] > x0 - 2:
							capo[_capo(capo, s[3])] = mia
					tratti.append([x0, x, y, mia])
				x0 = -1
		fasce.append(tratti)
		sopra = tratti
	var aree := {}
	for tratti in fasce:
		for t in tratti:
			var c := _capo(capo, t[3])
			aree[c] = aree.get(c, 0) + t[1] - t[0]
	var massima: int = aree.values().max() if not aree.is_empty() else 0
	var out: Array = []
	for tratti in fasce:
		var tengo: Array = tratti.filter(func(t): return aree[_capo(capo, t[3])] * 5 >= massima)
		if not tengo.is_empty():
			out.append(tengo)
	return out


static func _capo(capo: Array, i: int) -> int:
	while capo[i] != i:
		i = capo[i]
	return i


static func _fascia(x0: int, x1: int, y0: int, y1: int) -> ConvexPolygonShape2D:
	var f := ConvexPolygonShape2D.new()
	f.points = PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
	return f


# --- Appoggio --------------------------------------------------------------------------

## Nelle pose elencate il punto più basso del disegno arriva a fondo riquadro: alcune tavole hanno qualche riga
## vuota sotto i piedi, e il mostro sembra camminare sollevato.
static func appoggia(sprite: AnimatedSprite2D, pose: Array) -> void:
	var fai := func():
		var vuote := 0
		if sprite.animation in pose:
			vuote = _righe_vuote(_immagine(sprite))
		sprite.offset.y = vuote
	sprite.frame_changed.connect(fai)
	sprite.animation_changed.connect(fai)


static func _righe_vuote(tex: Texture2D) -> int:
	if tex == null:
		return 0
	if not _vuote.has(tex):
		var m := _bitmap(tex)
		var dim := m.get_size()
		var y := dim.y - 1
		while y > 0 and m.get_true_bit_count() > 0:
			var n := 0
			for x in dim.x:
				n += int(m.get_bit(x, y))
			if n >= 3:
				break
			y -= 1
		_vuote[tex] = dim.y - 1 - y
	return _vuote[tex]
