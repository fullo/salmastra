shader_type canvas_item;
// Il mantello di Nives nella schermata del titolo sventola: ogni punto si sposta di pixel interi, di più dove
// `quanto` (assets/apertura/titolo_mantello.png) è chiaro, cioè lontano dalla spalla.

uniform sampler2D quanto : filter_nearest;

void fragment() {
	vec2 misura = vec2(textureSize(TEXTURE, 0));
	vec2 p = floor(UV * misura);
	float f = texelFetch(quanto, ivec2(p), 0).r;
	vec2 d = vec2(sin(TIME * TAU * 1089.0 / 3600.0 - p.y * 0.05), sin(TIME * TAU * 1776.0 / 3600.0 - p.x * 0.075) + 0.4 * sin(TIME * TAU * 3037.0 / 3600.0 - p.x * 0.13));
	p += round(d * vec2(2.0, 4.0) * f);
	COLOR = texelFetch(TEXTURE, ivec2(clamp(p, vec2(0.0), misura - 1.0)), 0);
}
