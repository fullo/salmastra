shader_type canvas_item;
// Un quadro a pixel che scorre piano senza scatti: i pixel restano netti, ma i loro bordi si spostano anche di
// frazioni di pixel. Serve texture_filter lineare sul nodo e lo schermo disegnato alla sua misura vera (apertura.gd).

// la tinta del nodo si prende qui: in fragment COLOR contiene già anche la texture
varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 bordo = floor(p + 0.5);
	p = bordo + clamp((p - bordo) / max(fwidth(p), vec2(0.0001)), -0.5, 0.5);
	COLOR = texture(TEXTURE, p * TEXTURE_PIXEL_SIZE) * tinta;
}
