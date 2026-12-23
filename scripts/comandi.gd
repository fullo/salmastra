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


## Comandi dei menu: rispondono sempre sia alla tastiera sia al joypad.
const MENU := {
	"menu_su": [[KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [JOY_AXIS_LEFT_Y, -1.0]],
	"menu_giu": [[KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [JOY_AXIS_LEFT_Y, 1.0]],
	"menu_sinistra": [[KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [JOY_AXIS_LEFT_X, -1.0]],
	"menu_destra": [[KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [JOY_AXIS_LEFT_X, 1.0]],
	"conferma": [[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_START], []],
	"indietro": [[KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B], []],
}


func _enter_tree() -> void:
	usa("entrambi")
	for azione in MENU:
		InputMap.add_action(azione, 0.5)
		_aggiungi(azione, MENU[azione][0], MENU[azione][1], MENU[azione][2])


## Sceglie con che cosa si gioca: "tastiera", "joypad" o "entrambi". La pausa risponde sempre a tutti e due.
func usa(modo: String) -> void:
	for azione in TASTI:
		if InputMap.has_action(azione):
			Input.action_release(azione)
			InputMap.action_erase_events(azione)
		else:
			InputMap.add_action(azione, 0.4)
		var tastiera: bool = modo != "joypad" or azione == "pausa"
		var joypad: bool = modo != "tastiera" or azione == "pausa"
		_aggiungi(azione, TASTI[azione] if tastiera else [], PULSANTI.get(azione, []) if joypad else [], LEVETTA.get(azione, []) if joypad else [])


func _aggiungi(azione: String, tasti: Array, pulsanti: Array, levetta: Array) -> void:
	for tasto in tasti:
		var ev := InputEventKey.new()
		ev.physical_keycode = tasto
		InputMap.action_add_event(azione, ev)
	for p in pulsanti:
		var ev := InputEventJoypadButton.new()
		ev.device = -1  # qualunque joypad
		ev.button_index = p
		InputMap.action_add_event(azione, ev)
	if not levetta.is_empty():
		var ev := InputEventJoypadMotion.new()
		ev.device = -1
		ev.axis = levetta[0]
		ev.axis_value = levetta[1]
		InputMap.action_add_event(azione, ev)
