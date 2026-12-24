extends StaticBody2D
## Parete falsa: sembra sale come il resto, ma ogni tanto ha un riflesso diverso.
## Il Fascio della lanterna, dal livello II, la rivela subito; altrimenti la si sbriciola a colpi
## (si incrina un po' a ogni colpo) o con l'onda d'urto di una mina o di un colpo a terra.

const COLPI := 8
var _crepe := 0
var _scossa := 0.0

var _t := 0.0
var _rivelata := false


func _ready() -> void:
	add_to_group("falsa")
	_t = randf() * 5.0


func _process(delta: float) -> void:
	if _rivelata:
		return
	_t += delta
	_scossa = maxf(_scossa - delta, 0.0)
	# il riflesso diverso: un breve luccichio rosato ogni pochi secondi
	var k := maxf(0.0, sin(_t * 1.3) - 0.85) * 6.0
	var c := float(_crepe) / COLPI
	modulate = Color(1.0 + 0.25 * k, 1.0 + 0.1 * k, 1.0 + 0.3 * k).darkened(c * 0.35)
	if _scossa > 0.0:
		modulate = modulate.lightened(0.4)


## Un colpo d'arma: il sale falso si incrina e alla fine cede.
func incrina(n := 1) -> void:
	if _rivelata:
		return
	_crepe += n
	_scossa = 0.06
	if _crepe >= COLPI:
		rivela()


func rivela() -> void:
	if _rivelata:
		return
	_rivelata = true
	remove_from_group("falsa")
	Partita.punti(1000)
	Suoni.suona("segreto")
	Effetti.testo(get_parent(), global_position, "Passaggio segreto!", Color(0.8, 0.95, 1.0))
	for f in get_children():
		if f is CollisionShape2D:
			f.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(1.6, 1.6, 2.0, 0.0), 0.7)
	tw.tween_callback(queue_free)
