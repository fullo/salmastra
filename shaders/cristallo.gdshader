shader_type spatial;
// Cristallo viola: luce interna che pulsa e bordo luminoso visto di taglio.

uniform vec3 colore : source_color = vec3(0.55, 0.22, 0.95);
uniform float energia = 2.2;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulsa = 0.75 + 0.25 * sin(TIME * 2.0 + NODE_POSITION_WORLD.x * 0.7);
	ALBEDO = colore * 0.35;
	EMISSION = colore * (0.35 + fres * energia) * pulsa;
	ROUGHNESS = 0.15;
	METALLIC = 0.2;
}
