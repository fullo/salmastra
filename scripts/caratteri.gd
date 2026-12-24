class_name Caratteri
## Il carattere a pixel dei titoli (Jersey, licenza OFL in assets/caratteri/OFL.txt). Solo per scritte grandi: sotto i
## 16 punti si legge meglio il carattere normale. Le misure sono quelle in cui ogni punto del disegno cade su un pixel.

const GRANDE := preload("res://assets/caratteri/Jersey20-Regular.ttf")
const MEDIO := preload("res://assets/caratteri/Jersey10-Regular.ttf")
const DIM_GRANDE := 34
const DIM_MEDIO := 19


## Se la scritta è un titolo le dà il carattere a pixel, altrimenti la lascia com'è.
static func titolo(l: Label, dim: int) -> void:
	if dim < 16:
		return
	l.add_theme_font_override("font", GRANDE if dim > 28 else MEDIO)
	l.add_theme_font_size_override("font_size", DIM_GRANDE if dim > 28 else DIM_MEDIO)
