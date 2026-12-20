shader_type spatial;
// Scogliere di sabbia compatta a grossi blocchi, con crepe scure,
// e crosta di sale bianca che copre la cima e cola giù dai bordi.

uniform vec3 col_chiaro : source_color = vec3(0.78, 0.58, 0.36);
uniform vec3 col_medio : source_color = vec3(0.62, 0.43, 0.26);
uniform vec3 col_scuro : source_color = vec3(0.40, 0.26, 0.16);
uniform vec3 col_crepa : source_color = vec3(0.20, 0.11, 0.08);
uniform vec3 col_sale : source_color = vec3(0.84, 0.83, 0.80);
uniform vec3 col_sale_ombra : source_color = vec3(0.66, 0.70, 0.80);
uniform float mezza_altezza = 1.0;   // metà altezza del blocco, per sapere dov'è la cima
uniform float crosta = 1.0;          // 0 = niente sale in cima (pareti interne)
uniform float cella = 0.8;           // grandezza dei blocchi di roccia
uniform float crepe = 0.0;           // 1 = sale incrinato, crepe viola luminose
uniform float livelli = 9.0;

varying vec3 lpos;
varying vec3 wpos;
varying vec3 lnor;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
	lnor = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// coordinate sulla faccia: fronte (xy), lato (zy), cima (xz)
	vec2 p = wpos.xy;
	if (abs(lnor.x) > 0.6) p = vec2(wpos.z, wpos.y);
	bool cima = lnor.y > 0.6;

	// blocchi sfalsati a file irregolari
	vec2 q = p / vec2(cella * 1.4, cella);
	float fila = floor(q.y);
	q.x += hash(vec2(fila, 3.0)) * 0.9;
	q += (vec2(noise(p * 1.3), noise(p * 1.3 + 5.0)) - 0.5) * 0.35;  // bordi irregolari
	vec2 id = floor(q);
	vec2 f = fract(q);
	float r = hash(id);
	vec3 c = mix(col_medio, col_chiaro, smoothstep(0.2, 0.9, r));
	c = mix(c, col_scuro, step(0.82, r) * 0.7);
	// luce dall'alto a sinistra dentro ogni blocco, ombra in basso a destra
	c *= 1.0 + 0.18 * (1.0 - f.y) - 0.22 * smoothstep(0.55, 1.0, f.x) * smoothstep(0.4, 0.0, f.y);
	float bordo = min(min(f.x, 1.0 - f.x) * 1.4, min(f.y, 1.0 - f.y));
	c = mix(col_crepa, c, smoothstep(0.015, 0.045, bordo));
	c *= 0.94 + 0.12 * hash(floor(p * 5.0));

	// crosta di sale: copre la cima e cola con gocce irregolari
	vec3 em = vec3(0.0);
	if (crosta > 0.5) {
		float x = abs(lnor.x) > 0.6 ? wpos.z : wpos.x;
		float goccia = 0.12 + 0.28 * pow(noise(vec2(x * 2.3, 1.0)), 2.0) + 0.35 * step(0.78, noise(vec2(x * 5.0, 7.0)));
		float dalla_cima = mezza_altezza - lpos.y;
		float sale = cima ? 1.0 : step(dalla_cima, goccia);
		float ombra_sale = cima ? 0.0 : step(goccia - 0.06, dalla_cima);
		vec3 s = mix(col_sale, col_sale_ombra, ombra_sale);
		if (cima) s = mix(col_sale * 0.92, col_chiaro, step(0.7, noise(p * 2.0)) * 0.4);
		c = mix(c, s, sale);
	}
	c = floor(c * livelli + 0.5) / livelli;

	if (crepe > 0.5 && !cima) {
		vec2 k2 = p * 1.6;
		float k = abs(sin(k2.x * 3.0 + noise(k2 * 2.0) * 5.0) * sin(k2.y * 4.0 + noise(p * 3.0) * 6.0));
		float linea = 1.0 - smoothstep(0.0, 0.07, k);
		c = mix(c, vec3(0.25, 0.08, 0.35), linea);
		em = vec3(0.7, 0.3, 1.0) * linea * 2.0;
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
