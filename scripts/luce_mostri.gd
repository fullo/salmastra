class_name LuceMostri
extends RefCounted
## I mostri comuni sono più chiari dello sfondo, che ha la stessa tavolozza: così si vedono prima.
## Scelta di Francesco (2 gennaio 2027): sfondo com'era, mostri schiariti. Misure in docs/gameplay/leggibilita-mostri.md.
## Ogni creatura la chiede nel suo _ready. I boss non passano di qui. Il lampo del colpo subito sta sullo sprite
## e le dissolvenze toccano solo modulate.a, quindi la luce non cambia durante il gioco.

const LUCE := 1.35
## Chi si vede già bene, o schiarito si confonderebbe di più (tutta la montagna, che ha il cielo chiaro).
const COM_ERANO := ["corazza", "verme", "medusa", "razza",
	"ariete", "gracchio", "mantice", "manutentore", "pendente", "riccio", "rocchetto", "slittone",
	"chiocciola", "larva", "lepisma", "vescia", "istrice", "libellula"]


static func di(specie: String) -> float:
	return 1.0 if specie in COM_ERANO else LUCE


static func accendi(mostro: CanvasItem, specie: String) -> void:
	var k := di(specie)
	mostro.modulate = Color(k, k, k, mostro.modulate.a)
