extends StaticBody2D
## Blocco incrinato con dentro una lanterna segreta (vedi lanterna_segreta.gd). Cede ai colpi, così si
## può aprire anche se sta in alto, e come ogni blocco "fragile" alle mine e al colpo a terra.

const COLPI := 6
var _crepe := 0


func incrina(n := 1) -> void:
	if not is_in_group("fragile"):
		return
	_crepe += n
	modulate = Color.WHITE.darkened(0.35 * _crepe / COLPI)
	Suoni.suona("sgretola", -10.0, 1.4)
	if _crepe >= COLPI:
		remove_from_group("fragile")
		Suoni.suona("sgretola")
		Effetti.crollo(get_parent(), self)
		queue_free()
