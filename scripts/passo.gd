class_name Passo
extends Node
## Lega la cadenza di una camminata alla strada fatta davvero, così i piedi non scivolano sul terreno.
## Misura di quanto si sposta la creatura e regola la velocità dello sprite: chi rallenta muove piano le zampe,
## chi si ferma le tiene ferme, e nelle modalità dure la cadenza segue da sola la velocità.
##   Passo.lega(_sprite, "velaio")
## Serve solo per le animazioni in STRADA; nelle altre comanda la creatura. Non va usato con chi avanza a scatti
## pesati sul fotogramma (ariete, riccio, slittone, pendente, grillo, chiocciola, rocchetto, stercorario):
## lì è la strada che segue le zampe.

## Pixel percorsi in un ciclo dell'animazione, misurati sulle tavole: quanto arretra una zampa mentre poggia,
## diviso per la parte di ciclo in cui poggia.
const STRADA := {
	"corazza/camminata": 28.0,
	"corazza_senza_scudo/camminata": 20.0,
	"sentinella/camminata": 47.0,
	"sentinella_senza_scudo/camminata": 47.0,
	"velaio/camminata": 18.0,
	"istrice/cammina": 18.0,
	"vescia/cammina": 20.0,
	"cane/corsa": 110.0,
	"tarantola/corre": 14.0,
	"lepisma/corsa": 12.0,
	"ragno/cammina": 18.0,
	"gru/cammina": 90.0,
	"agarico/cammina": 44.0,
	"talpa/f3_carica": 150.0,
	"mantide/cammina": 37.0,
	"scorpione/cammina": 33.0,
	"gargolla/cammina": 17.0,
	"testuggine/cammina": 37.0,
}
## Fuori da questi limiti l'occhio non legge più un passo: troppo lento va a scatti, troppo svelto sfarfalla.
const FPS_MIN := 4.0
const FPS_MAX := 20.0
const FERMO := 4.0  # pixel al secondo

var chiave := ""
var _sprite: AnimatedSprite2D
var _prima := Vector2.INF
var _velocita := 0.0
var _regola := false


static func lega(sprite: AnimatedSprite2D, nome: String) -> Passo:
	var p := Passo.new()
	p.chiave = nome
	p._sprite = sprite
	sprite.add_child(p)
	return p


## Cadenza (fotogrammi al secondo) per una velocità in pixel al secondo.
static func cadenza(velocita: float, strada: float, fotogrammi: int) -> float:
	if velocita < FERMO:
		return 0.0
	return clampf(velocita / strada * fotogrammi, FPS_MIN, FPS_MAX)


func _physics_process(delta: float) -> void:
	var corpo := _sprite.get_parent() as Node2D
	var qui := corpo.global_position
	var fatta := 0.0 if _prima == Vector2.INF else qui.distance_to(_prima) / delta
	_prima = qui
	if fatta > 1500.0:
		return  # spostata di peso, non a passi
	_velocita = lerpf(_velocita, fatta, 0.35)
	var strada: float = STRADA.get(chiave + "/" + _sprite.animation, 0.0)
	if strada == 0.0:
		if _regola:
			_regola = false
			_sprite.speed_scale = Partita.ritmo
		return
	_regola = true
	var fps := _sprite.sprite_frames.get_animation_speed(_sprite.animation)
	_sprite.speed_scale = cadenza(_velocita, strada, _sprite.sprite_frames.get_frame_count(_sprite.animation)) / fps
