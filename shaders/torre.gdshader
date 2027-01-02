shader_type canvas_item;
// Torre del faro vista di lato: un cilindro di mattoni, con la luce ferma.
// Mattoni, macchie, ombre e sale stanno fermi insieme: se i mattoni scorrono sotto le macchie e le ombre, sullo stesso
// muro si vedono due velocità e viene il mal di mare.
uniform vec2 misura = vec2(1200.0, 900.0);  // pixel del rettangolo
uniform vec4 chiaro : source_color = vec4(0.88, 0.7, 0.58, 1.0);
uniform vec4 medio : source_color = vec4(0.7, 0.52, 0.44, 1.0);
uniform vec4 scuro : source_color = vec4(0.4, 0.27, 0.25, 1.0);
uniform vec4 malta : source_color = vec4(0.26, 0.16, 0.15, 1.0);
uniform vec4 sale : source_color = vec4(0.9, 0.9, 0.88, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// conci grandi e consumati, coi colori del parapetto della terrazza; la torre sta dietro
	// al percorso, quindi è più scura del terreno su cui si cammina
	vec2 px = floor(UV * misura);
	float x = UV.x * 2.0 - 1.0;
	float ang = asin(clamp(x, -1.0, 1.0));
	float raggio = misura.x * 0.5;
	float u = ang * raggio;
	float alto = 18.0;
	float riga = floor(px.y / alto);
	float lungo = 34.0 + 14.0 * hash(vec2(riga, 1.0));
	float uu = u + hash(vec2(riga, 2.0)) * lungo;
	float idx = floor(uu / lungo);
	float bx = uu - idx * lungo;
	float by = mod(px.y, alto);
	float r = hash(vec2(idx, riga));
	float luce = sqrt(max(1.0 - x * x, 0.0)) * (0.7 + 0.3 * (1.0 - x));
	luce = floor(luce * 5.0) / 5.0;
	vec3 c = mix(medio.rgb, chiaro.rgb, r * 0.6);
	c = mix(c, chiaro.rgb, step(by, 2.0) * 0.5);              // spigolo alto illuminato
	c = mix(c, scuro.rgb, step(alto - 4.0, by) * 0.6);         // ombra sotto
	c *= 0.9 + 0.15 * noise(px / 6.0);                          // consumato
	c = mix(scuro.rgb, c, clamp(luce * 1.3, 0.0, 1.0));
	float spessore = mix(1.0, 2.0, sqrt(max(1.0 - x * x, 0.0)));
	if (by < 1.0 || bx < spessore) {
		c = malta.rgb;
	}
	// sale che cola dalle cornici, ogni 180 pixel
	float fascia = mod(px.y, 180.0);
	float cola = 4.0 + 18.0 * pow(noise(vec2(u / 7.0, floor(px.y / 180.0))), 3.0);
	if (fascia < cola) {
		c = mix(c, sale.rgb, (fascia < 5.0 ? 0.85 : 0.6) * (0.4 + 0.6 * luce));
	}
	c *= vec3(0.8, 0.74, 0.74);
	c = floor(c * 12.0 + 0.5) / 12.0;
	COLOR = vec4(c, 1.0);
}
