shader_type sky;
// Cielo di Salmastra al tramonto: da prugna in alto ad arancio e giallo pallido all'orizzonte,
// a bande con retinatura tra una banda e l'altra, sole grande e pallido.

uniform vec3 alto : source_color = vec3(0.24, 0.13, 0.27);
uniform vec3 medio : source_color = vec3(0.46, 0.20, 0.24);
uniform vec3 basso : source_color = vec3(0.80, 0.38, 0.18);
uniform vec3 orizzonte : source_color = vec3(0.96, 0.70, 0.40);
uniform vec3 suolo : source_color = vec3(0.55, 0.38, 0.24);
uniform vec3 dir_sole = vec3(-0.18, 0.06, -1.0);
uniform float bande = 14.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 gradiente(float y) {
	vec3 c = mix(orizzonte, basso, smoothstep(0.0, 0.1, y));
	c = mix(c, medio, smoothstep(0.08, 0.28, y));
	return mix(c, alto, smoothstep(0.22, 0.5, y));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	// bande: tra un gradino e l'altro una fascia a scacchiera (retino)
	float t = y * bande;
	float gradino = floor(t);
	float fr = fract(t);
	vec2 cellina = floor(SCREEN_UV * vec2(384.0, 216.0));
	float scacchi = mod(cellina.x + cellina.y, 2.0);
	float sopra = step(0.75, fr) * scacchi;
	vec3 c = gradiente((gradino + sopra) / bande);

	vec3 s = normalize(dir_sole);
	float a = max(dot(d, s), 0.0);
	float disco = smoothstep(0.9935, 0.9945, a);
	c = mix(c, vec3(1.0, 0.88, 0.62), disco);
	c += vec3(1.0, 0.6, 0.3) * pow(a, 60.0) * 0.25;

	if (y < 0.0) {
		c = mix(orizzonte * 0.85, suolo, smoothstep(0.0, -0.12, y));
	}
	COLOR = c;
}
