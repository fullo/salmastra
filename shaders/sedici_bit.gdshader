shader_type canvas_item;
// Filtro finale "16 bit": contorni scuri, tavolozza limitata e retinatura ordinata (Bayer 4x4).
// Il gioco è già disegnato a 480x270 e ingrandito a pixel interi.

uniform sampler2D schermo : hint_screen_texture, filter_nearest;
uniform float livelli = 7.0;        // gradini per canale di colore
uniform float retino = 0.85;        // forza della retinatura
uniform float contorno = 0.55;      // quanto scuriscono i bordi
uniform float soglia_bordo = 0.09;
uniform vec3 ombra : source_color = vec3(0.16, 0.05, 0.14);  // colore dei contorni

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

const float BAYER[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	float l = lum(c);
	float lr = lum(texture(schermo, SCREEN_UV + vec2(px.x, 0.0)).rgb);
	float lu = lum(texture(schermo, SCREEN_UV + vec2(0.0, -px.y)).rgb);
	float bordo = smoothstep(soglia_bordo, soglia_bordo * 2.0, max(abs(l - lr), abs(l - lu)));
	c = mix(c, ombra, bordo * contorno);

	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	float b = BAYER[p.y * 4 + p.x] / 16.0 - 0.47;
	c += b * retino / livelli;
	c = floor(c * livelli + 0.5) / livelli;
	COLOR = vec4(c, 1.0);
}
