shader_type canvas_item;
// Passa dal quadro asciutto a quello bagnato facendo avanzare l'acqua lungo il suo corso.
// La mappa "corso" (tools/prepara_finale.py) dice quando l'acqua arriva in ogni punto:
// rosso e blu = distanza dalla sorgente, verde = qui c'è acqua.
uniform sampler2D dopo : filter_nearest;
uniform sampler2D corso : filter_nearest;
uniform float avanza = 0.0;    // 0 = tutto asciutto, 1 = l'acqua è arrivata in fondo
uniform float dissolvi = -1.0; // cambio del resto del quadro; -1 = segue anch'esso la mappa
uniform float tempo = 0.0;
uniform float lunghezza = 500.0; // pixel dalla sorgente alla fine
uniform float corrente = 1.0;    // 1 = scorre, 0 = acqua ferma con luccichii, -1 = non è acqua

varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

float caso(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

void fragment() {
	vec2 misura = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV * misura);
	vec4 c = texture(corso, UV);
	float d = (c.r * 65280.0 + c.b * 255.0) / 65535.0;
	bool acqua = c.g > 0.5;
	float fronte = avanza * 1.06 - 0.03;
	float arrivo = fronte - d + (caso(px) - 0.5) * 0.012;
	float k = step(0.0, arrivo);
	if (!acqua && dissolvi >= 0.0) k = dissolvi;
	vec2 uv = UV;
	if (acqua && corrente >= 0.0) {
		float onda = sin(px.y * 0.9 + tempo * 2.6) + sin(px.y * 0.37 - tempo * 1.7);
		vec2 spostato = UV + vec2(sign(onda) * step(1.1, abs(onda)) * TEXTURE_PIXEL_SIZE.x, 0.0);
		if (texture(corso, spostato).g > 0.5) uv = spostato;
	}
	vec3 bagnato = texture(dopo, uv).rgb;
	if (acqua && corrente > 0.0) {
		// striature che scendono lungo il corso
		float s = caso(vec2(floor(px.x / 3.0), floor(d * lunghezza / 5.0 - tempo * 9.0 * corrente)));
		bagnato += vec3(0.10, 0.13, 0.17) * step(0.86, s) - vec3(0.05, 0.04, 0.02) * step(s, 0.10);
	} else if (acqua && corrente == 0.0) {
		float s = caso(vec2(floor(px.x / 6.0) + floor(tempo * 2.5) * 17.0, px.y));
		bagnato += vec3(0.16, 0.17, 0.19) * step(0.988, s);
	}
	// la schiuma sul fronte che avanza
	if (acqua && corrente >= 0.0 && avanza < 1.0 && arrivo > 0.0 && arrivo * lunghezza < 5.0)
		bagnato = mix(bagnato, vec3(0.86, 0.92, 1.0), 0.75);
	COLOR = vec4(mix(texture(TEXTURE, UV).rgb, bagnato, k), 1.0) * tinta;
}
