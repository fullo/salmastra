shader_type canvas_item;
// Scogliere di sabbia compatta a grossi blocchi con crepe scure,
// e crosta di sale bianca sulla cima che cola giù dal bordo.
// Le coordinate sono in "unità" del gioco (29 pixel), arrotondate al pixel.

uniform vec3 col_chiaro : source_color = vec3(0.80, 0.60, 0.38);
uniform vec3 col_medio : source_color = vec3(0.64, 0.45, 0.28);
uniform vec3 col_scuro : source_color = vec3(0.44, 0.29, 0.18);
uniform vec3 col_crepa : source_color = vec3(0.22, 0.12, 0.09);
uniform vec3 col_sale : source_color = vec3(0.92, 0.91, 0.87);
uniform vec3 col_sale_ombra : source_color = vec3(0.70, 0.73, 0.82);
uniform float mezza_altezza = 29.0;  // in pixel: dov'è la cima nel sistema locale
uniform float crosta = 1.0;
uniform float cella = 0.75;
uniform float crepe = 0.0;
uniform float livelli = 9.0;
uniform vec4 tinta : source_color = vec4(1.0);  // per le pareti di fondo, più scure

varying vec2 lpos;
varying vec2 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 lp = floor(lpos);
	vec2 p = floor(wpos) / 29.0 * vec2(1.0, -1.0);

	vec2 q = p / vec2(cella * 1.4, cella);
	float fila = floor(q.y);
	q.x += hash(vec2(fila, 3.0)) * 0.9;
	q += (vec2(noise(p * 1.3), noise(p * 1.3 + 5.0)) - 0.5) * 0.35;
	vec2 id = floor(q);
	vec2 f = fract(q);
	float r = hash(id);
	vec3 c = mix(col_medio, col_chiaro, smoothstep(0.2, 0.9, r));
	c = mix(c, col_scuro, step(0.82, r) * 0.7);
	// luce dall'alto a sinistra in ogni blocco
	c *= 1.0 + 0.2 * f.y - 0.22 * smoothstep(0.6, 1.0, f.x) * smoothstep(0.5, 0.0, f.y);
	float bordo = min(min(f.x, 1.0 - f.x) * 1.4, min(f.y, 1.0 - f.y));
	c = mix(col_crepa, c, smoothstep(0.02, 0.06, bordo));
	c *= 0.94 + 0.12 * hash(floor(p * 7.0));
	// più scuro andando in basso
	float prof = (lp.y + mezza_altezza) / 29.0;
	c *= mix(1.0, 0.55, smoothstep(1.5, 8.0, prof));

	vec3 em = vec3(0.0);
	if (crosta > 0.5) {
		float x = p.x;
		float goccia = 0.16 + 0.22 * pow(noise(vec2(x * 2.3, 1.0)), 2.0) + 0.38 * step(0.78, noise(vec2(x * 5.0, 7.0))) * step(0.5, fract(x * 3.0 + 0.2));
		float dalla_cima = (lp.y + mezza_altezza) / 29.0;
		float sale = step(dalla_cima, goccia);
		vec3 s = mix(col_sale, col_sale_ombra, step(goccia - 0.07, dalla_cima));
		s = mix(s, vec3(1.0), step(dalla_cima, 0.04));  // filo di luce sul bordo
		c = mix(c, s, sale);
		// ombra sotto la crosta
		c = mix(c, c * 0.65, step(goccia, dalla_cima) * step(dalla_cima, goccia + 0.07));
	}
	c = floor(c * livelli + 0.5) / livelli;
	if (crepe > 0.5) {
		vec2 k2 = p * 1.6;
		float k = abs(sin(k2.x * 3.0 + noise(k2 * 2.0) * 5.0) * sin(k2.y * 4.0 + noise(p * 3.0) * 6.0));
		float linea = 1.0 - smoothstep(0.0, 0.08, k);
		c = mix(c, vec3(0.85, 0.6, 1.0), linea);
	}
	COLOR = vec4(c * tinta.rgb, 1.0);
}
