shader_type canvas_item;
// Cielo con le nuvole che scorrono piano (tavole separate da tools/cieli_mossi.py). Al posto della texture del nodo
// c'è il cielo sgombro; le nuvole si spostano di pixel interi, dietro a ciò che in `davanti` è bianco.

uniform sampler2D sgombro : filter_nearest, repeat_enable;
uniform sampler2D nuvole : filter_nearest, repeat_enable;
uniform sampler2D davanti : filter_nearest, repeat_enable;
uniform float velocita = 3.0;  // pixel al secondo, verso sinistra
uniform bool stelle = false;   // invece di scorrere, le stelle palpitano

// la tinta del nodo si prende qui: in fragment COLOR contiene già anche la texture
varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec4 cielo = texture(sgombro, UV);
	vec2 misura = vec2(textureSize(nuvole, 0));
	vec4 n = texture(nuvole, UV + vec2(stelle ? 0.0 : floor(TIME * velocita) / misura.x, 0.0));
	float a = n.a * (1.0 - texture(davanti, UV).r);
	if (stelle) {
		float s = caso(floor(UV * misura / 4.0));  // tutti i pixel di una stella insieme
		a *= 0.55 + 0.45 * sin(TAU * (TIME * floor(570.0 + 1430.0 * s) / 3600.0 + s * 6.0));
	}
	COLOR = vec4(mix(cielo.rgb, n.rgb, a), cielo.a) * tinta;
}
