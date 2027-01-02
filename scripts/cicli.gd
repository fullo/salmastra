class_name Cicli
## Animazioni che si ripetono senza ripartire di colpo.

# Strisce disegnate come una trasformazione (si accende, sale, si apre) e non come un ciclo: dall'ultimo fotogramma
# al primo saltavano. Qui l'ordine in cui si giocano, che si richiude.
const ORDINE := {
	"mostri/falena/attratta.png": [0, 1, 2, 3, 2, 1],  # s'illumina e si spegne
	"mostri3/medusa/deriva.png": [0, 1, 2, 3, 4, 5, 4, 3, 2, 1],  # sale e scende
	"citta/nemici/ragno/scende.png": [0, 1, 2, 3, 4, 5, 4, 3, 2, 1],
	"citta/nemici/topo/soffia.png": [0, 1, 2, 3, 4, 5, 5, 5],  # il soffio dura un po' più della striscia: resta rovente
	"b3/mostri/soffio/soffio.png": [0, 1, 2, 1],
	"b3/valanga/fronte.png": [1, 2, 3, 2],  # il primo è il doppio più alto
	"d3/mostri/libellula/sale.png": [0, 1, 2, 3, 4, 5, 4, 3, 2, 1],
	"deserto/formicaleone/formicaleone/disteso.png": [0, 1, 2, 3, 4, 5, 4, 3, 2, 1],  # chiude e riapre le mandibole
	"gipeto/gipeto/onda_terra.png": [0, 1, 2, 1],  # la polvere non svanisce mentre corre ancora
	"piovra/effetti/olio.png": [1, 2, 3, 2],  # la goccia non torna piccola in volo
}

static var _dissolvenza: Gradient


## Rimette in ordine i fotogrammi delle strisce elencate sopra; le altre restano come sono.
static func chiudi(sf: SpriteFrames) -> SpriteFrames:
	for anim in sf.get_animation_names():
		if sf.get_frame_count(anim) == 0:
			continue
		var t := sf.get_frame_texture(anim, 0) as AtlasTexture
		if t == null or t.atlas == null:
			continue
		var ordine: Array = ORDINE.get(t.atlas.resource_path.trim_prefix("res://assets/"), [])
		if ordine.is_empty():
			continue
		var tutti := []
		for i in sf.get_frame_count(anim):
			tutti.append(sf.get_frame_texture(anim, i))
		sf.clear(anim)
		for i in ordine:
			sf.add_frame(anim, tutti[i])
	return sf


## Per polvere, spore e sabbia nell'aria: ogni granello compare e svanisce piano, invece di spegnersi a mezz'aria.
static func dissolvenza() -> Gradient:
	if _dissolvenza == null:
		_dissolvenza = Gradient.new()
		_dissolvenza.offsets = PackedFloat32Array([0.0, 0.12, 0.75, 1.0])
		_dissolvenza.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return _dissolvenza
