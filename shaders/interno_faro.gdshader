shader_type canvas_item;
// Interno del faro (tavole di tools/interno_faro.py): la polvere entra da sinistra, attraversa tutto lo schermo ed esce
// a destra; i cristalli si accendono e si spengono piano, uno dopo l'altro. Tempi interi in un'ora, come nei cieli.

uniform sampler2D spento : filter_nearest;
uniform sampler2D polvere : filter_nearest, repeat_enable;

const float ORA = 3600.0;
const float GIRI = 150.0;  // 60 pixel al secondo sulla striscia di 1440

varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec4 sala = texture(TEXTURE, UV);
	vec4 s = texture(spento, UV);
	float k = 0.5 + 0.5 * sin(TAU * (TIME * 600.0 / ORA + UV.x * 1.7 + UV.y * 0.6));
	vec3 c = mix(sala.rgb, s.rgb, s.a * k);
	float largo = float(textureSize(polvere, 0).x);
	float x = (floor(UV.x * 640.0) + 0.5 - floor(fract(TIME * GIRI / ORA) * largo)) / largo;
	// si solleva e si abbassa di poco mentre passa
	float y = UV.y + floor(4.0 * sin(TAU * (TIME * 180.0 / ORA + x * 2.0))) / 360.0;
	vec4 p = texture(polvere, vec2(x, y));
	COLOR = vec4(mix(c, p.rgb, p.a), sala.a) * tinta;
}
