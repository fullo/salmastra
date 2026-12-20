shader_type spatial;
// Lamiera di bronzo ossidato: pannelli, file di rivetti, ruggine e riflessi caldi.

uniform vec3 bronzo : source_color = vec3(0.55, 0.34, 0.16);
uniform vec3 ruggine : source_color = vec3(0.45, 0.16, 0.08);
uniform vec3 verderame : source_color = vec3(0.22, 0.42, 0.38);
uniform float pannello = 1.2;
uniform float usura = 0.5;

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
	vec2 p = abs(wnor.x) > 0.6 ? wpos.zy : (abs(wnor.y) > 0.6 ? wpos.xz : wpos.xy);
	vec2 g = p / pannello;
	vec2 f = fract(g);
	float bordo = 1.0 - smoothstep(0.0, 0.04, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	vec2 r = fract(g * vec2(6.0, 1.0));
	float rivetto = 1.0 - smoothstep(0.05, 0.12, length(vec2(r.x - 0.5, (f.y - 0.06) * 6.0)));
	float n = noise(p * 1.7) * 0.7 + noise(p * 6.0) * 0.3;
	vec3 c = mix(bronzo, ruggine, smoothstep(0.55 - usura * 0.3, 0.8, n));
	c = mix(c, verderame, smoothstep(0.75, 0.9, noise(p * 0.8 + 7.0)) * usura);
	c *= 1.0 - bordo * 0.55;
	c += vec3(0.25, 0.18, 0.1) * rivetto;
	c = floor(c * 12.0 + 0.5) / 12.0;
	ALBEDO = c;
	METALLIC = 0.6 - smoothstep(0.5, 0.8, n) * 0.4;
	ROUGHNESS = 0.45 + n * 0.4;
}
