shader_type canvas_item;
// Terreno di Salmastra, sui colori dei fondali di Francesco.
// stile 0: roccia a colonne (come le rupi dell'immagine di riferimento), stile 1: scafo di relitto
// (assi e lamiere con verderame e chiodi), stile 2: conci di pietra del faro.
// Il poligono è più grande della collisione di `margine` (pixel): così la crosta di sale
// può gonfiarsi sopra il bordo e i fianchi possono sporgere, irregolari, invece di finire dritti.

uniform vec3 col_chiaro : source_color = vec3(0.85, 0.68, 0.50);
uniform vec3 col_medio : source_color = vec3(0.68, 0.50, 0.36);
uniform vec3 col_scuro : source_color = vec3(0.48, 0.33, 0.24);
uniform vec3 col_crepa : source_color = vec3(0.24, 0.15, 0.12);
uniform vec3 col_sale : source_color = vec3(0.93, 0.92, 0.88);
uniform vec3 col_sale_ombra : source_color = vec3(0.68, 0.71, 0.82);
uniform vec3 col_verde : source_color = vec3(0.40, 0.58, 0.50);
uniform vec2 mezza = vec2(10000.0, 29.0);  // mezza larghezza e mezza altezza della collisione, in pixel
uniform vec3 margine = vec3(0.0);  // quanto il disegno può uscire: a sinistra, a destra, in alto (pixel)
uniform float mezza_altezza = 29.0;        // compatibilità: pareti di fondo
uniform float crosta = 1.0;
uniform float cella = 0.75;
uniform float crepe = 0.0;
uniform int stile = 0;
uniform float seme = 0.0;
uniform float livelli = 10.0;
uniform vec4 tinta : source_color = vec4(1.0);

varying vec2 lpos;
varying vec2 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// gobba della crosta sopra il bordo (pixel) alla colonna x
float gobba(float x) {
	return floor(2.5 * noise(vec2(x / 9.0, seme)) + 3.0 * step(0.62, noise(vec2(x / 23.0, seme + 3.0))));
}
// sporgenza del fianco (pixel) alla riga y
float sporgenza(float y, float m) {
	return floor(m * (0.35 + 0.65 * noise(vec2(y / 7.0, seme + 11.0))));
}
// lunghezza della colatura di sale (pixel) alla colonna x
float colatura(float x) {
	// crosta spessa e qualche colatura larga che si assottiglia in punta
	float base = 4.0 + 4.0 * noise(vec2(x / 13.0, seme + 1.0)) + 3.0 * step(0.7, noise(vec2(x / 5.0, seme + 2.0)));
	float cel = floor(x / 9.0);
	float h = hash(vec2(cel, seme + 5.0));
	float centro = cel * 9.0 + 2.0 + 5.0 * hash(vec2(cel, seme + 6.0));
	float larga = 1.5 + 2.5 * hash(vec2(cel, seme + 8.0));
	float lunga = step(0.62, h) * (5.0 + 13.0 * hash(vec2(cel, seme + 9.0)));
	float d = abs(x + 0.5 - centro) / larga;   // 0 al centro della colatura, 1 sul suo bordo
	return base + max(0.0, lunga * (1.0 - d * d));
}

float col_seme(float x) { return floor(x / 9.0) * 0.37; }

vec3 roccia(vec2 p, out float linea) {
	// colonne di larghezza diversa che ondeggiano un po', spezzate a quote diverse
	float w = cella * 1.5;
	float xq = p.x / w + (noise(vec2(p.y * 0.45, seme + col_seme(p.x))) - 0.5) * 0.5;
	float col = floor(xq);
	float fx = fract(xq);
	float hc = hash(vec2(col, seme));
	float yq = p.y / (cella * (1.4 + 1.2 * hc)) + hc * 3.0;
	float fila = floor(yq);
	float fy = fract(yq);
	float r = hash(vec2(col, fila) + seme);
	vec3 c = mix(col_medio, col_chiaro, smoothstep(0.2, 1.0, r) * 0.65);
	c = mix(c, col_chiaro, smoothstep(0.3, 0.0, fx) * 0.75);   // faccia illuminata a sinistra
	c = mix(c, col_scuro, smoothstep(0.6, 1.0, fx) * 0.85);    // ombra a destra
	c = mix(c, col_scuro, smoothstep(0.7, 1.0, fy) * 0.55);    // sotto ogni masso
	c = mix(c, col_chiaro, smoothstep(0.12, 0.0, fy) * 0.4);
	// alcune colonne si fondono con la vicina: niente fessura
	float fessura = step(0.45, hash(vec2(col, 7.0 + seme)));
	linea = max((step(fx, 0.03) + step(0.985, fx)) * fessura, step(0.965, fy) * step(0.55, r));
	return c;
}

vec3 scafo(vec2 p, out float linea) {
	float h = 0.36;
	float fila = floor(p.y / h);
	float fy = fract(p.y / h);
	float lung = 1.6 + 1.6 * hash(vec2(fila, seme));
	float qx = p.x / lung + hash(vec2(fila, seme + 2.0));
	float fx = fract(qx);
	float r = hash(vec2(floor(qx), fila));
	vec3 legno = mix(col_medio, col_chiaro, r * 0.5);
	vec3 c = mix(legno, col_scuro, smoothstep(0.55, 1.0, fy) * 0.7);
	c = mix(c, col_chiaro * 1.1, step(fy, 0.14) * 0.5);
	// chiazze di verderame
	float v = noise(p * 1.5 + seme);
	c = mix(c, col_verde, smoothstep(0.62, 0.8, v) * 0.75);
	// chiodi
	float chiodo = step(length(vec2(fract(p.x * 2.0) - 0.5, fy - 0.5) * vec2(1.0, 1.4)), 0.12) * step(0.5, hash(vec2(fila, 9.0)));
	c = mix(c, col_chiaro * 1.15, chiodo);
	linea = max(step(0.93, fy), step(fx, 0.035) * step(0.15, fy));
	return c;
}

vec3 conci(vec2 p, out float linea) {
	vec2 q = p / vec2(cella * 2.0, cella * 1.1);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 f = fract(q);
	float r = hash(floor(q) + seme);
	vec3 c = mix(col_medio, col_chiaro, r * 0.6);
	c = mix(c, col_chiaro, smoothstep(0.18, 0.0, f.y) * 0.7);
	c = mix(c, col_scuro, smoothstep(0.7, 1.0, f.y) * 0.7);
	c = mix(c, col_scuro, smoothstep(0.85, 1.0, f.x) * 0.5);
	linea = max(step(0.94, f.y), step(f.x, 0.025));
	return c;
}

void fragment() {
	vec2 lp = floor(lpos);
	vec2 p = floor(wpos) / 29.0 * vec2(1.0, -1.0);
	float my = margine.z > 0.0 ? mezza.y : mezza_altezza;
	float mx = lp.x < 0.0 ? margine.x : margine.y;
	float dal_top = lp.y + my;               // pixel sotto il bordo vero (negativo: sopra)
	float fuori = abs(lp.x) - mezza.x;        // pixel fuori dal fianco vero
	float g = crosta > 0.5 ? gobba(floor(wpos.x)) : 0.0;
	float sp = sporgenza(floor(wpos.y), mx);
	if (margine.z > 0.0 && dal_top < -g) discard;
	if (fuori > sp) discard;

	float linea = 0.0;
	vec3 c;
	if (stile == 1) c = scafo(p, linea);
	else if (stile == 2) c = conci(p, linea);
	else c = roccia(p, linea);
	c = mix(c, col_crepa, linea);
	c *= 0.95 + 0.1 * hash(floor(p * 9.0));
	// più scuro andando in basso
	c *= mix(1.0, 0.6, smoothstep(1.5, 8.0, dal_top / 29.0));

	// contorno scuro sul profilo (alto e fianchi), come nei disegni di Francesco
	bool bordo = (margine.z > 0.0 && dal_top - 1.0 < -g) || (mx > 0.0 && fuori + 1.0 > sp);

	if (crosta > 0.5) {
		float x = floor(wpos.x);
		float gc = colatura(x);
		// sui fianchi la crosta cola più in basso
		if (mx > 0.0 && fuori > -3.0) gc = max(gc, 4.0 + 10.0 * noise(vec2(floor(wpos.y) / 50.0 + seme, x)));
		float sale = step(dal_top, gc);
		if (sale > 0.5) {
			vec3 s = col_sale;
			s = mix(s, col_sale_ombra, step(gc - 2.0, dal_top));          // punta della colatura in ombra
			s = mix(s, col_sale_ombra, step(0.5, fuori) * 0.6);            // fianco in ombra
			s = mix(s, vec3(1.0), step(dal_top, -g + 1.0));                // filo di luce in cima
			c = s;
			if (bordo) c = col_sale_ombra * 0.55;
		} else {
			c = mix(c, c * 0.6, step(dal_top, gc + 2.0));                  // ombra sotto la crosta
			if (bordo) c = col_crepa;
		}
	} else if (bordo) {
		c = col_crepa;
	}
	c = floor(c * livelli + 0.5) / livelli;
	if (crepe > 0.5) {
		vec2 k2 = p * 1.6;
		float k = abs(sin(k2.x * 3.0 + noise(k2 * 2.0) * 5.0) * sin(k2.y * 4.0 + noise(p * 3.0) * 6.0));
		float l = 1.0 - smoothstep(0.0, 0.08, k);
		c = mix(c, col_crepa * 0.8, l);
	}
	COLOR = vec4(c * tinta.rgb, 1.0);
}
