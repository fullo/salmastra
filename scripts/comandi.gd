extends Node
## Definisce i comandi da tastiera e da gamepad all'avvio,
## così non servono configurazioni a mano nell'editor.

const TASTI := {
	"sinistra": [KEY_A, KEY_LEFT],
	"destra": [KEY_D, KEY_RIGHT],
	"su": [KEY_W, KEY_UP],
	"giu": [KEY_S, KEY_DOWN],
	"salto": [KEY_SPACE],
	"sparo": [KEY_J, KEY_Z],
	"rotola": [KEY_K, KEY_SHIFT, KEY_X],
	"mira_ferma": [KEY_L, KEY_C],
	"ricomincia": [KEY_R],
	"cambia_arma": [KEY_Q, KEY_TAB],
	"lampo": [KEY_E, KEY_V],
	"pausa": [KEY_ESCAPE, KEY_P, KEY_ENTER],
}

const PULSANTI := {
	"salto": [JOY_BUTTON_A],
	"sparo": [JOY_BUTTON_X],
	"rotola": [JOY_BUTTON_B],
	"mira_ferma": [JOY_BUTTON_RIGHT_SHOULDER],
	"pausa": [JOY_BUTTON_START],
	"cambia_arma": [JOY_BUTTON_LEFT_SHOULDER],
	"lampo": [JOY_BUTTON_Y],
	"sinistra": [JOY_BUTTON_DPAD_LEFT],
	"destra": [JOY_BUTTON_DPAD_RIGHT],
	"su": [JOY_BUTTON_DPAD_UP],
	"giu": [JOY_BUTTON_DPAD_DOWN],
}

## Levetta sinistra: [asse, verso]
const LEVETTA := {
	"sinistra": [JOY_AXIS_LEFT_X, -1.0],
	"destra": [JOY_AXIS_LEFT_X, 1.0],
	"su": [JOY_AXIS_LEFT_Y, -1.0],
	"giu": [JOY_AXIS_LEFT_Y, 1.0],
}


func _enter_tree() -> void:
	for azione in TASTI:
		if not InputMap.has_action(azione):
			InputMap.add_action(azione, 0.4)
		for tasto in TASTI[azione]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tasto
			InputMap.action_add_event(azione, ev)
	for azione in PULSANTI:
		for p in PULSANTI[azione]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = p
			InputMap.action_add_event(azione, ev)
	for azione in LEVETTA:
		var ev := InputEventJoypadMotion.new()
		ev.axis = LEVETTA[azione][0]
		ev.axis_value = LEVETTA[azione][1]
		InputMap.action_add_event(azione, ev)
