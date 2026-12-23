shader_type canvas_item;
// La duna che crolla: dall'alto in basso il disegno si sfalda in sabbia che cola e lascia vedere
// il fondale dietro (la città riemersa).

uniform float crollo = 0.0;  // 0 intera, 1 crollata
uniform vec4 sabbia : source_color = vec4(0.86, 0.6, 0.42, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, 3.0)), hash(vec2(i + 1.0, 3.0)), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 misura = 1.0 / TEXTURE_PIXEL_SIZE;
	// ogni colonna di pixel frana con un ritardo suo; il centro della duna cede per primo
	float ritardo = 0.16 * rumore(px.x / 23.0) + 0.07 * hash(vec2(px.x, 1.0)) + 0.25 * abs(UV.x - 0.5);
	float fronte = crollo * 1.5 - ritardo;
	float sopra = fronte - UV.y;
	if (crollo > 0.0 && sopra > 0.0) {
		// dietro il fronte restano fili di sabbia che cadono, sempre più radi
		float grano = hash(vec2(px.x, floor(px.y - crollo * misura.y * 2.5)));
		if (sopra > 0.22 || grano < 0.35 + sopra * 3.0) discard;
		COLOR = sabbia * vec4(vec3(0.75 + 0.35 * grano), 1.0);
	} else {
		float giu = crollo > 0.0 ? max(0.0, 0.12 + sopra) * 0.5 : 0.0;
		COLOR = texture(TEXTURE, vec2(UV.x, max(UV.y - giu, 0.0)));
	}
}
