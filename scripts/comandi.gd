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
	"torcia": [KEY_I, KEY_F],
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

## Levetta sinistra e grilletto: [asse, verso]
const LEVETTA := {
	"sinistra": [JOY_AXIS_LEFT_X, -1.0],
	"destra": [JOY_AXIS_LEFT_X, 1.0],
	"su": [JOY_AXIS_LEFT_Y, -1.0],
	"giu": [JOY_AXIS_LEFT_Y, 1.0],
	"torcia": [JOY_AXIS_TRIGGER_LEFT, 1.0],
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


## Su un telefono si gioca con le dita: lo accende scripts/tocco/telefono.gd, che è anche `telefono`.
var tocco := false
var telefono: Node
var mira_tocco := Vector2.ZERO  # la direzione del pulsante di fuoco trascinato (y in su); zero: mira come sempre

## Come si dicono, senza tastiera, le istruzioni del gioco. Conta l'ordine: prima le frasi più lunghe.
const A_DITA := [
	["Spazio: avanti   ·   Esc: salta", "Tocca per andare avanti"],
	["Spazio: prosegui   ·   Esc: menu iniziale", "Tocca per proseguire"],
	["Spazio: prosegui", "Tocca per proseguire"],
	["Spazio: continua", "Tocca lo schermo: continua"],
	["Premi Spazio", "Tocca"],
	["Tieni premuto Spazio per saltare", "Tieni il dito sullo schermo per saltare la scena"],
	["più a lungo tieni Spazio", "più a lungo tieni il salto"],
	["spara con J. Tieni L per mirare da fermo in 8 direzioni.", "spara: trascinando il pulsante di fuoco miri in 8 direzioni."],
	["Tieni premuto K per raccoglierti", "Tocca il pulsante della sfera per raccoglierti"],
	["premi di nuovo Spazio", "tocca di nuovo il salto"],
	["tieni premuto K e rotola sotto il relitto. Lascia K per rialzarti", "tocca il pulsante della sfera e rotola sotto il relitto. Toccalo ancora per rialzarti"],
	["tieni premuto K e rotola", "tocca il pulsante della sfera e rotola"],
	["tieni Giù e dai un tocco a J, oppure J mentre sei a sfera", "leva in giù e un tocco al fuoco, oppure fuoco mentre sei a sfera"],
	["tieni Giù e dai un tocco a J", "tieni la leva in giù e dai un tocco al fuoco"],
	["(Q cambia arma)", "(si sceglie in basso)"],
	["tieni premuto I", "tieni premuto il pulsante con la lanterna"],
	[" (K)", ""],
	["premi Giù", "porta la leva in giù"],
	["premi Su", "porta la leva in su"],
]
## Le stesse, per i testi inglesi di assets/lingue/en.po.
const A_DITA_EN := [
	["Space: next   ·   Esc: skip", "Tap to continue"],
	["Space: continue   ·   Esc: main menu", "Tap to continue"],
	["Space: continue", "Tap to continue"],
	["Press Space", "Tap"],
	["Hold Space to skip", "Hold your finger on the screen to skip"],
	["hold Space longer", "hold the jump button longer"],
	["shoot with J. Hold L to stand still and aim in 8 directions.", "shoot: drag the fire button to aim in 8 directions."],
	["Hold K to curl", "Tap the ball button to curl"],
	["press Space again", "tap the jump button again"],
	["hold K and roll under the wreck. Release K to stand up", "tap the ball button and roll under the wreck. Tap it again to stand up"],
	["hold K and roll", "tap the ball button and roll"],
	["hold Down and tap J, or press J while you are a ball", "stick down and tap fire, or tap fire while you are a ball"],
	["hold Down and tap J", "hold the stick down and tap fire"],
	["(Q switches weapon)", "(pick it at the bottom)"],
	["hold I", "hold the lantern button"],
	[" (K)", ""],
	["press Down", "push the stick down"],
	["press Up", "push the stick up"],
]
const TASTI_A_DITA := {"A": "Leva a sinistra", "D": "Leva a destra", "S": "Leva in giù", "J": "Fuoco", "K": "Sfera", "Spazio": "Salto"}


## Le istruzioni nella lingua scelta; se nominano i tasti, riscritte per chi gioca con le dita.
func adatta(testo: String) -> String:
	testo = tr(testo)
	if tocco:
		for r in A_DITA_EN if TranslationServer.get_locale().begins_with("en") else A_DITA:
			testo = testo.replace(r[0], r[1])
	return testo


## Lo stesso per i tasti mostrati dall'ombra guida: «K + D», «D, poi J».
func adatta_tasti(tasti: String) -> String:
	if not tocco:
		return tr(tasti)
	var unione := ", poi " if ", poi " in tasti else " + "
	return tr(unione).join(Array(tasti.split(unione)).map(func(k): return tr(TASTI_A_DITA.get(k, k))))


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
