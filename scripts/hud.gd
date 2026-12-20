extends CanvasLayer
## Indicazioni a schermo: stato di Nives e comandi.

var nives: Node
var _stato: Label


func _ready() -> void:
	_stato = Label.new()
	_stato.position = Vector2(16, 12)
	_stato.add_theme_font_size_override("font_size", 18)
	_stato.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	_stato.add_theme_constant_override("outline_size", 6)
	add_child(_stato)
	var aiuto := Label.new()
	aiuto.text = "A/D o frecce: corri   W/S: mira   Spazio: salta (in aria: balzo)\nJ: spara (in forma raccolta: mina)   K o Maiusc: tieni premuto per rotolare\nL: mira ferma   R: ricomincia dall'ultima lanterna   (funziona anche il gamepad)"
	aiuto.anchor_top = 1.0
	aiuto.anchor_bottom = 1.0
	aiuto.offset_top = -86
	aiuto.offset_left = 16
	aiuto.add_theme_font_size_override("font_size", 16)
	aiuto.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	aiuto.add_theme_constant_override("outline_size", 6)
	add_child(aiuto)


func _process(_delta: float) -> void:
	if nives == null:
		return
	var forma := "in piedi"
	if nives.raccolta:
		forma = "colpo a terra" if nives.colpo_a_terra else "forma raccolta"
	elif nives.scivola:
		forma = "scivolata sulla parete"
	_stato.text = "Salmastra · prototipo di movimento\nNives: %s   velocità %.1f\nbersagli abbattuti %d   colpi subiti %d   FPS %d" % [
		forma, absf(nives.velocity.x), nives.bersagli_abbattuti, nives.colpi_subiti, Engine.get_frames_per_second()]
