shader_type canvas_item;
// Torre del faro vista di lato: un cilindro di mattoni che gira (giro, in radianti).
// Mentre Nives sale, la torre ruota: i mattoni scorrono e la luce resta fissa.
uniform float giro = 0.0;
uniform vec2 misura = vec2(1200.0, 900.0);  // pixel del rettangolo
uniform vec4 chiaro : source_color = vec4(0.78, 0.6, 0.5, 1.0);
uniform vec4 medio : source_color = vec4(0.6, 0.44, 0.38, 1.0);
uniform vec4 scuro : source_color = vec4(0.3, 0.19, 0.18, 1.0);
uniform vec4 malta : source_color = vec4(0.22, 0.13, 0.13, 1.0);
uniform vec4 sale : source_color = vec4(0.9, 0.86, 0.8, 1.0);

void fragment() {
	vec2 px = floor(UV * misura);
	float x = UV.x * 2.0 - 1.0;
	float ang = asin(clamp(x, -1.0, 1.0));
	float raggio = misura.x * 0.5;
	float u = (ang + giro) * raggio;
	float riga = floor(px.y / 10.0);
	float uu = u + mod(riga, 2.0) * 12.0;
	float bx = mod(uu, 24.0);
	float by = mod(px.y, 10.0);
	float luce = sqrt(max(1.0 - x * x, 0.0)) * (0.65 + 0.35 * (1.0 - x));
	luce = floor(luce * 5.0) / 5.0;
	vec3 c = mix(scuro.rgb, mix(medio.rgb, chiaro.rgb, clamp(luce * 1.4 - 0.4, 0.0, 1.0)), clamp(luce * 1.6, 0.0, 1.0));
	// malta tra i mattoni (più sottile ai bordi, dove la superficie scorcia)
	float spessore = mix(1.0, 3.0, sqrt(max(1.0 - x * x, 0.0)));
	if (by < 1.0 || bx < spessore) {
		c = malta.rgb * (0.6 + 0.6 * luce);
	}
	// fasce di sale incrostato
	float fascia = mod(px.y, 180.0);
	if (fascia < 6.0) {
		c = mix(c, sale.rgb, 0.7 * luce + 0.2);
	}
	COLOR = vec4(c, 1.0);
}
