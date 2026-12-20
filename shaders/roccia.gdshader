shader_type spatial;
// Terreno di sabbia e sale a strati, con crosta salina sulle superfici in alto.
// I colori sono quantizzati per un aspetto da tavolozza limitata.

uniform vec3 col_a : source_color = vec3(0.60, 0.33, 0.18);
uniform vec3 col_b : source_color = vec3(0.86, 0.56, 0.28);
uniform vec3 col_scuro : source_color = vec3(0.28, 0.12, 0.12);
uniform vec3 col_crosta : source_color = vec3(0.80, 0.64, 0.50);
uniform float scala_strati = 2.6;
uniform float crepe = 0.0;  // 1 = sale incrinato, con crepe che brillano di viola
uniform float livelli = 10.0;

varying vec3 wpos;
varying vec3 wnor;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wpos.xy;
	if (abs(wnor.y) > 0.6) p = wpos.xz * vec2(1.0, 3.0);
	else if (abs(wnor.x) > 0.6) p = wpos.zy;
	float n = noise(p * vec2(0.5, 1.8)) * 0.6 + noise(p * 3.5) * 0.4;
	float onda = noise(vec2(wpos.x * 0.12, 3.0)) * 3.0;
	float strati = sin((wpos.y + onda) * scala_strati + n * 2.0);
	vec3 c = mix(col_a, col_b, smoothstep(-0.4, 0.4, strati));
	float vena = smoothstep(0.88, 0.95, fract((wpos.y + onda) * 0.45 + n * 0.15));
	c = mix(c, col_scuro, vena * 0.75);
	// granelli
	c *= 0.93 + 0.14 * hash(floor(p * 6.0));

	float alto = smoothstep(0.55, 0.85, wnor.y);
	// la crosta scende un poco sul fronte, con bordo frastagliato
	vec3 em = vec3(0.0);
	c = mix(c, col_crosta * (0.9 + 0.1 * n), alto);
	c = floor(c * livelli + 0.5) / livelli;

	if (crepe > 0.5) {
		vec2 q = p * 1.6;
		float k = abs(sin(q.x * 3.0 + noise(q * 2.0) * 5.0) * sin(q.y * 4.0 + n * 6.0));
		float linea = 1.0 - smoothstep(0.0, 0.07, k);
		c = mix(c, vec3(0.25, 0.08, 0.35), linea);
		em = vec3(0.7, 0.3, 1.0) * linea * 2.5;
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = 0.95 - alto * 0.35;
	SPECULAR = 0.3;
}
