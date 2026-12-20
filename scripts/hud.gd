extends CanvasLayer
## Indicazioni a schermo: stato di Nives e comandi.

var nives: Node
var cartelli: Array = []
var _stato: Label
var _consiglio: Label


func _ready() -> void:
	_stato = Label.new()
	_stato.position = Vector2(8, 4)
	_stato.add_theme_font_size_override("font_size", 11)
	_stato.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	_stato.add_theme_constant_override("outline_size", 3)
	add_child(_stato)
	_consiglio = Label.new()
	_consiglio.anchor_left = 0.0
	_consiglio.anchor_right = 1.0
	_consiglio.offset_top = 36
	_consiglio.offset_left = 40
	_consiglio.offset_right = -40
	_consiglio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consiglio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_consiglio.add_theme_font_size_override("font_size", 10)
	_consiglio.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	_consiglio.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.1))
	_consiglio.add_theme_constant_override("outline_size", 3)
	add_child(_consiglio)
	var aiuto := Label.new()
	aiuto.text = "A/D corri  W/S mira  Spazio salta  J spara  S+J mina  K rotola  L mira ferma  R ricomincia"
	aiuto.anchor_top = 1.0
	aiuto.anchor_bottom = 1.0
	aiuto.offset_top = -18
	aiuto.offset_left = 6
	aiuto.add_theme_font_size_override("font_size", 10)
	aiuto.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	aiuto.add_theme_constant_override("outline_size", 3)
	add_child(aiuto)


func _process(_delta: float) -> void:
	if nives == null:
		return
	var testo := ""
	for c in cartelli:
		if nives.global_position.x >= c[0]:
			testo = c[1]
	_consiglio.text = testo
	var forma := "in piedi"
	if nives.raccolta:
		forma = "colpo a terra" if nives.colpo_a_terra else "forma raccolta"
	elif nives.scivola:
		forma = "scivolata sulla parete"
	_stato.text = "SALMASTRA  ·  %s  ·  vel %.0f\nabbattuti %d  colpi %d  fps %d" % [
		forma, absf(nives.velocity.x), nives.bersagli_abbattuti, nives.colpi_subiti, Engine.get_frames_per_second()]
