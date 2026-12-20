shader_type canvas_item;
// Cielo al tramonto a bande, con retino a scacchiera tra una banda e l'altra, e sole grande e pallido.

uniform vec3 alto : source_color = vec3(0.30, 0.17, 0.30);
uniform vec3 medio : source_color = vec3(0.55, 0.25, 0.30);
uniform vec3 basso : source_color = vec3(0.86, 0.44, 0.24);
uniform vec3 orizzonte : source_color = vec3(0.99, 0.74, 0.44);
uniform vec2 sole = vec2(0.33, 0.55);
uniform float raggio = 0.11;
uniform float linea_orizzonte = 0.68;
uniform float bande = 16.0;

vec3 gradiente(float h) {
	vec3 c = mix(orizzonte, basso, smoothstep(0.0, 0.18, h));
	c = mix(c, medio, smoothstep(0.15, 0.5, h));
	return mix(c, alto, smoothstep(0.45, 0.95, h));
}

void fragment() {
	float h = clamp((linea_orizzonte - UV.y) / linea_orizzonte, 0.0, 1.0);
	float t = h * bande;
	float fr = fract(t);
	vec2 cell = floor(FRAGCOORD.xy);
	float scacchi = mod(cell.x + cell.y, 2.0);
	vec3 c = gradiente((floor(t) + step(0.72, fr) * scacchi) / bande);
	vec2 d = (UV - sole) * vec2(16.0 / 9.0, 1.0);
	float r = length(d);
	c = mix(c, c + vec3(0.12, 0.08, 0.04), step(r, raggio * 1.45) * scacchi);
	c = mix(c, vec3(1.0, 0.9, 0.68), step(r, raggio));
	// sotto l'orizzonte: il sole scompare dietro le dune
	COLOR = vec4(c, 1.0);
}
