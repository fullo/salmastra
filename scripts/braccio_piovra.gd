extends Node2D
## Il braccio della Piovra che regge un attrezzo: segmenti disposti lungo una curva dalla spalla alla
## presa, e in cima l'attrezzo. Chi lo usa muove `punta` (dove l'attrezzo colpisce) e `angolo`.
## Tutte le posizioni sono globali.

const Grafica := preload("res://scripts/piovra_grafica.gd")

var attrezzo := "maglio"  # maglio, ancora, sega, benna, gancio
var radice := Vector2.ZERO
var punta := Vector2.ZERO
var angolo := 0.0
var verso := -1.0  # da che parte sta l'attrezzo rispetto alla Piovra (nei disegni a sinistra)
var giri := 0.0  # la sega gira
var tinta := Color.WHITE


func _ready() -> void:
	z_index = -2
	add_to_group("boss_pezzo")


func _process(delta: float) -> void:
	delta = Partita.passo(delta)
	if attrezzo == "sega":
		giri += delta * 26.0
	queue_redraw()


func _locale(nome: String, quale: String) -> Vector2:
	var p: Vector2 = Grafica.punto(nome, quale)
	return Vector2(p.x * -verso, p.y).rotated(angolo)


## Il centro del disegno, ricavato dal punto che colpisce.
func centro_attrezzo() -> Vector2:
	return punta - (_locale("sega_manico", "perno") if attrezzo == "sega" else _locale(attrezzo, "punta"))


func presa() -> Vector2:
	return centro_attrezzo() + _locale("sega_manico" if attrezzo == "sega" else attrezzo, "presa")


func _draw() -> void:
	var a := presa()
	var fuori := Vector2(-verso, -0.15).rotated(angolo)
	var lungo := radice.distance_to(a)
	var p1 := radice + Vector2(verso * 0.15, -1.0) * (40.0 + lungo * 0.25)
	var p2 := a + fuori * (30.0 + lungo * 0.25)
	# lunghezza della curva, poi un segmento ogni tanto, dalla spalla (grosso) alla presa (sottile)
	var punti: Array[Vector2] = []
	for i in 33:
		punti.append(radice.bezier_interpolate(p1, p2, a, i / 32.0))
	var tot := 0.0
	for i in 32:
		tot += punti[i].distance_to(punti[i + 1])
	var fatto := 0.0
	var i := 0
	var s := 0.0  # quanto si è percorso fino a punti[i]
	while fatto < tot - 6.0:
		while i < 31 and s + punti[i].distance_to(punti[i + 1]) < fatto:
			s += punti[i].distance_to(punti[i + 1])
			i += 1
		var tratto := punti[i].distance_to(punti[i + 1])
		var p := punti[i].lerp(punti[i + 1], clampf((fatto - s) / maxf(tratto, 0.01), 0.0, 1.0))
		var d := (punti[i + 1] - punti[i]).angle()
		var q := clampf(fatto / tot, 0.0, 0.99)
		var tex: Texture2D = Grafica.immagine("segmento_%d" % (1 + int(q * 4.0)))
		var m := tex.get_size() * (0.92 - 0.12 * q)
		draw_set_transform(p, d, Vector2(1.0, -1.0 if cos(d) < 0.0 else 1.0))
		draw_texture_rect(tex, Rect2(-m * 0.5, m), false, tinta)
		fatto += m.x * 0.5
	var spec := Vector2(-verso, 1.0)
	if attrezzo == "sega":
		var disco: Texture2D = Grafica.immagine("sega_disco")
		draw_set_transform(punta, giri * verso)
		draw_texture(disco, -disco.get_size() * 0.5, tinta)
		_attrezzo(Grafica.immagine("sega_manico"), spec)
	else:
		_attrezzo(Grafica.immagine(attrezzo), spec)
	draw_set_transform(Vector2.ZERO)


func _attrezzo(tex: Texture2D, spec: Vector2) -> void:
	draw_set_transform(centro_attrezzo(), angolo, spec)
	draw_texture(tex, -tex.get_size() * 0.5, tinta)
