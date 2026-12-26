shader_type canvas_item;
// Buio delle miniere: tutto scuro tranne l'alone della lanterna di Nives,
// il cono della Torcia e le luci del livello (lanterne, cristalli).
uniform float forza = 0.0;
uniform vec2 centro = vec2(320.0, 180.0);
uniform float raggio = 70.0;
uniform float fascio_on = 0.0;
uniform vec2 fascio_dir = vec2(1.0, 0.0);
uniform float fascio_lung = 300.0;
uniform vec4 luci[8];  // x, y, raggio, intensità (in pixel dello schermo)
uniform float velo = 0.94;  // quanto copre il buio pieno
uniform vec4 colore : source_color = vec4(0.04, 0.02, 0.06, 1.0);

float alone(vec2 p, vec2 c, float r) {
	float d = length(p - c) / r;
	return clamp(1.0 - d * d, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * vec2(640.0, 360.0);
	float luce = alone(p, centro, raggio);
	if (fascio_on > 0.5) {
		vec2 v = p - centro;
		float lungo = dot(v, fascio_dir);
		float largo = abs(dot(v, vec2(-fascio_dir.y, fascio_dir.x)));
		float apertura = 10.0 + lungo * 0.32;
		if (lungo > 0.0 && lungo < fascio_lung + 30.0) {
			float c = clamp(1.0 - largo / apertura, 0.0, 1.0) * clamp(1.0 - (lungo - fascio_lung) / 30.0, 0.0, 1.0);
			luce = max(luce, c);
		}
	}
	for (int i = 0; i < 8; i++) {
		luce = max(luce, alone(p, luci[i].xy, max(luci[i].z, 0.001)) * luci[i].w);
	}
	// gradini di luce, come una tavolozza ridotta
	luce = floor(luce * 4.0 + 0.5) / 4.0;
	COLOR = vec4(colore.rgb, forza * (1.0 - luce) * velo);
}
