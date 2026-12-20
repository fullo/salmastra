shader_type sky;
// Cielo di Salmastra: gradiente a bande (come le tavolozze limitate dei giochi a 16 bit),
// sole basso e gonfio di polvere, qualche stella fredda in alto.

uniform vec3 alto : source_color = vec3(0.10, 0.04, 0.16);
uniform vec3 medio : source_color = vec3(0.50, 0.14, 0.22);
uniform vec3 basso : source_color = vec3(0.98, 0.46, 0.20);
uniform vec3 orizzonte : source_color = vec3(1.0, 0.78, 0.42);
uniform vec3 suolo : source_color = vec3(0.32, 0.16, 0.12);
uniform vec3 dir_sole = vec3(0.25, 0.07, -1.0);
uniform float bande = 26.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	float yq = floor(y * bande) / bande;  // gradiente a gradini
	vec3 c = mix(orizzonte, basso, smoothstep(0.0, 0.08, yq));
	c = mix(c, medio, smoothstep(0.06, 0.3, yq));
	c = mix(c, alto, smoothstep(0.25, 0.75, yq));

	vec3 s = normalize(dir_sole);
	float a = max(dot(d, s), 0.0);
	float disco = smoothstep(0.9975, 0.9985, a);
	// tagli orizzontali nella metà bassa del sole: polvere sospesa
	float taglio = step(0.5, fract((d.y - s.y) * 220.0)) * step(d.y, s.y);
	c = mix(c, vec3(1.0, 0.9, 0.65) * 3.0, disco * (1.0 - taglio * 0.85));
	c += vec3(1.0, 0.5, 0.2) * pow(a, 30.0) * 0.8 + vec3(1.0, 0.45, 0.25) * pow(a, 4.0) * 0.25;

	// stelle fredde in alto
	vec2 g = floor(vec2(atan(d.x, d.z), d.y) * vec2(180.0, 160.0));
	float st = step(0.996, hash(g)) * smoothstep(0.35, 0.7, y);
	c += vec3(0.7, 0.8, 1.0) * st * 1.5;

	if (y < 0.0) {
		c = mix(orizzonte * 0.8, suolo, smoothstep(0.0, -0.15, y));
	}
	COLOR = c;
}
