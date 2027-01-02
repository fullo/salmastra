shader_type canvas_item;
// Cielo della Salina (tavole di tools/cielo_salina.py): le strisce lontane scorrono piano, i cumuli più vicini un po'
// più in fretta, e intanto si sfilacciano e si rigonfiano. Nessun ciclo da far ripartire: le tavole si ripetono in
// orizzontale e tutti i tempi stanno un numero intero di volte nell'ora dopo cui Godot riporta TIME a zero.

uniform sampler2D nuvole : filter_nearest, repeat_enable;
uniform sampler2D cumuli : filter_nearest, repeat_enable;
uniform sampler2D davanti : filter_nearest, repeat_enable;  // rosso: la terra; verde: le stelle

const float ORA = 3600.0;
const float GIRI_NUVOLE = 17.0;  // giri in un'ora: 3 pixel al secondo su 640
const float GIRI_CUMULI = 16.0;  // 5,7 pixel al secondo su 1280

varying vec4 tinta;  // in fragment COLOR contiene già la texture

void vertex() {
	tinta = COLOR;
}

float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// quante volte all'ora, e da che punto comincia
float onda(float volte, float fase) { return sin(TAU * (TIME * volte / ORA + fase)); }

// Lo strato di nuvole a questo pixel: il colore e quanto copre. Nell'alfa della tavola c'è quanto il pixel è interno.
vec4 strato(sampler2D tavola, vec2 uv, float giri, float volte, float copre) {
	vec2 misura = vec2(textureSize(tavola, 0));
	float x = (floor(uv.x * 640.0) + 0.5 + floor(fract(TIME * giri / ORA) * misura.x)) / misura.x;
	vec4 n = texture(tavola, vec2(x, uv.y));
	// due onde lente di periodo diverso, sfasate da una nuvola all'altra e dall'alto al basso
	float soglia = 0.3 + 0.16 * onda(volte, x * 3.0 + uv.y * 2.0) + 0.12 * onda(volte * 1.5 + 1.0, x * 5.0 - uv.y * 4.0);
	return vec4(n.rgb, smoothstep(soglia - 0.1, soglia + 0.1, n.a) * copre * step(0.01, n.a));
}

void fragment() {
	vec4 cielo = texture(TEXTURE, UV);
	vec2 maschera = texture(davanti, UV).rg;
	float s = caso(floor(UV * vec2(640.0, 360.0) / 5.0));  // tutti i pixel di una stella insieme
	vec3 c = mix(cielo.rgb, vec3(0.95, 0.72, 0.55), maschera.g * (0.45 + 0.4 * onda(floor(500.0 + 900.0 * s), s)));
	vec4 n = strato(nuvole, UV, GIRI_NUVOLE, 60.0, 0.95);
	c = mix(c, n.rgb, n.a);
	n = strato(cumuli, UV, GIRI_CUMULI, 90.0, 0.92);
	c = mix(c, n.rgb, n.a);
	COLOR = vec4(mix(c, cielo.rgb, maschera.r), cielo.a) * tinta;
}
