class_name Rumori
## I rumori della grotta: le creature cieche (Grillo cieco, Talpa della Stella) sentono solo questi.
## Fanno rumore gli spari, le mine, i cristalli che risuonano e le stalattiti che si schiantano.
## Correre e rotolare non ne fanno: chi non spara non viene sentito.

static var ultimo := Vector2.ZERO
static var _quando := -1000000  # in fotogrammi di fisica, così la pausa e le prove restano coerenti


static func fai(pos: Vector2) -> void:
	ultimo = pos
	_quando = Engine.get_physics_frames()


## Posizione dell'ultimo rumore, se è entro `raggio` pixel da `da` e più recente di `secondi`; altrimenti null.
static func recente(da: Vector2, raggio: float, secondi := 1.0) -> Variant:
	if Engine.get_physics_frames() - _quando > secondi * Engine.physics_ticks_per_second:
		return null
	return ultimo if da.distance_to(ultimo) <= raggio else null
