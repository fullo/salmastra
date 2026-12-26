class_name Vista
## Chi si anima ridisegnandosi a ogni fotogramma lo fa solo vicino allo schermo: in un livello gli scrigni, le casse e
## i premi sono decine, e quelli lontani costavano quanto quelli in vista.
##   Vista.ridisegna(self)        al posto di queue_redraw(), per ciò che cambia di continuo
##   Vista.ridisegna(self, 900)   se il disegno arriva lontano dall'origine del nodo (nastri, catene, cornici)
## Quando il nodo torna vicino si ridisegna da solo prima di entrare in vista. Solo per i nodi del livello, non per
## quelli su un CanvasLayer.

const SCHERMO := Vector2(640, 360)
static var _quando := -1
static var _centro := Vector2.ZERO


static func ridisegna(n: Node2D, oltre := 320.0) -> void:
	if vicina(n, oltre):
		n.queue_redraw()


## Il nodo è sullo schermo, o a meno di `oltre` pixel dal bordo?
static func vicina(n: Node2D, oltre := 320.0) -> bool:
	var ora := Engine.get_process_frames()
	if ora != _quando:  # il conto si fa una volta per fotogramma
		_quando = ora
		_centro = n.get_viewport().get_canvas_transform().affine_inverse() * (SCHERMO * 0.5)
	var d := (n.global_position - _centro).abs()
	return d.x < SCHERMO.x * 0.5 + oltre and d.y < SCHERMO.y * 0.5 + oltre
