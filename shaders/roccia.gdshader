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
uniform vec2 libero_fino = vec2(1e6);  // fin dove (pixel sotto la cima) il fianco sinistro/destro è libero
uniform vec3 margine = vec3(0.0);  // quanto il disegno può uscire: a sinistra, a destra, in alto (pixel)
uniform vec4 smusso = vec4(0.0);  // raggio degli angoli liberi: alto-sx, alto-dx, basso-dx, basso-sx (pixel)
uniform float mezza_altezza = 29.0;        // compatibilità: pareti di fondo
uniform float crosta = 1.0;
uniform float cella = 0.75;
uniform float crepe = 0.0;
uniform int stile = 0;
uniform float seme = 0.0;
uniform float livelli = 10.0;
uniform vec4 tinta : source_color = vec4(1.0);

// Tavole di Francesco (assets/a_1_salina/terreno): se usa_tavole, la cima e il riempimento
// vengono dalle sue texture invece che dal disegno procedurale.
uniform bool usa_tavole = false;
uniform bool piattaforma = false;
uniform bool locale = false;
uniform bool riempimento = false;
uniform vec4 linea_cima = vec4(0.0);  // riempimento: superficie della rampa (x0, y0, x1, y1) in pixel del mondo  // sotto le rampe: solo il riempimento, senza bordi né cima  // rampe: texture lungo il blocco ruotato
uniform sampler2D tex_cima : filter_nearest, repeat_enable;
uniform sampler2D tex_pieno : filter_nearest, repeat_enable;
uniform float cima_bordo = 2.0;   // righe della cima sopra il bordo della collisione
uniform float estremi = 14.0;     // piattaforme: pixel delle due estremità da non ripetere

uniform float onda = 0.0;         // strati: di quanti pixel salgono e scendono su lunga distanza (0: tavola ripetuta com'è)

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

// Il riempimento al punto q del mondo. La tavola si ripete ogni pochi blocchi: gli strati si piegano piano (onda) e
// la luce cambia a chiazze larghe, a gradini retinati, così l'occhio non trova la ripetizione.
vec3 colore_pieno(vec2 q) {
	vec2 tp = vec2(textureSize(tex_pieno, 0));
	vec2 u = q;
	if (onda > 0.0) {
		u.y += floor(onda * noise(vec2(q.x / 110.0, 3.0)) + 0.35 * onda * noise(vec2(q.x / 37.0, 5.0)));
		u.x += floor(3.0 * onda * noise(vec2(7.0, q.y / 70.0)));
	}
	float luce = 0.65 * noise(q / vec2(120.0, 84.0) + 31.0) + 0.35 * noise(q / vec2(43.0, 31.0) + 57.0);
	luce = floor(luce * 9.0 + mod(q.x + q.y, 2.0) * 0.5 + 0.25) / 9.0;
	return texelFetch(tex_pieno, ivec2(int(mod(u.x, tp.x)), int(mod(u.y, tp.y))), 0).rgb * mix(0.76, 1.16, luce);
}

// gobba della crosta sopra il bordo (pixel) alla colonna x
float gobba(float x) {
	return floor(2.5 * noise(vec2(x / 9.0, seme)) + 3.0 * step(0.62, noise(vec2(x / 23.0, seme + 3.0))));
}
// sporgenza del fianco (pixel) alla riga y
float sporgenza(float y, float m) {
	// piccole sporgenze e, più larghe, delle rientranze: il fianco non è mai una riga dritta
	return m <= 0.0 ? 0.0 : floor(m * (0.35 + 0.65 * noise(vec2(y / 7.0, seme + 11.0))) - 5.0 * noise(vec2(y / 26.0, seme + 17.0)));
}
// angolo consumato: quanto scende il profilo (pixel) a distanza x dal fianco, con raggio r
float calo(float x, float r) {
	if (r <= 0.0 || x >= r) return 0.0;
	float d = r - max(x, 0.0);
	return floor(r - sqrt(max(r * r - d * d, 0.0)));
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
	if (lp.y + (margine.z > 0.0 ? mezza.y : mezza_altezza) > (lp.x < 0.0 ? libero_fino.x : libero_fino.y)) mx = 0.0;
	float dal_top = lp.y + my;               // pixel sotto il bordo vero (negativo: sopra)
	float fuori = abs(lp.x) - mezza.x;        // pixel fuori dal fianco vero
	float g = crosta > 0.5 ? gobba(floor(wpos.x)) : 0.0;
	float sp = sporgenza(floor(wpos.y), mx);
	// gli angoli liberi sono smussati: il profilo scende verso il fianco (la crosta lo segue)
	float dentro = sp - fuori;
	float irr = 0.75 + 0.5 * noise(vec2(floor(wpos.x) / 5.0, seme + 23.0));
	float profilo = piattaforma || riempimento ? 0.0 : calo(dentro, (lp.x < 0.0 ? smusso.x : smusso.y) * irr);
	float dal_fondo = 2.0 * mezza.y - dal_top;
	float sotto_r = (lp.x < 0.0 ? smusso.w : smusso.z) * irr;
	if (!piattaforma && !riempimento && sotto_r > 0.0 && dal_fondo <= calo(dentro, sotto_r)) discard;
	bool bordo_fondo = !piattaforma && !riempimento && sotto_r > 0.0 && dal_fondo - 1.5 <= calo(dentro, sotto_r) && dentro < sotto_r;
	dal_top -= profilo;
	if (profilo > 0.0 && dal_top < -cima_bordo) discard;
	if (usa_tavole) {
		vec2 tc = vec2(textureSize(tex_cima, 0));
		if (piattaforma) {
			// tre parti: estremità sinistra, centro ripetuto, estremità destra
			float lx = lp.x + mezza.x;
			float w = 2.0 * mezza.x;
			float ux;
			if (lx < estremi) ux = lx;
			else if (lx > w - estremi) ux = tc.x - (w - lx);
			else ux = estremi + mod(lx - estremi, tc.x - 2.0 * estremi);
			float vy = dal_top + cima_bordo;
			if (vy < 0.0 || vy >= tc.y) discard;
			vec4 t = texelFetch(tex_cima, ivec2(int(ux), int(vy)), 0);
			if (t.a < 0.5) discard;
			COLOR = vec4(t.rgb * tinta.rgb, 1.0);
		} else if (riempimento) {
			vec2 yy = floor(wpos);
			float k = clamp((wpos.x - linea_cima.x) / max(linea_cima.z - linea_cima.x, 1.0), 0.0, 1.0);
			float sotto = wpos.y - mix(linea_cima.y, linea_cima.w, k);
			vec3 c = colore_pieno(yy);
			c *= mix(1.0, 0.62, smoothstep(2.5, 9.0, sotto / 29.0));
			COLOR = vec4(c * tinta.rgb, 1.0);
		} else {
			if (fuori > sp) discard;
			// rampe: sotto la superficie disegna solo una fascia; il resto lo copre il riempimento
			// verticale (così gli angoli del blocco ruotato non spuntano accanto ai blocchi piani)
			if (locale && dal_top > 58.0) discard;
			float xx = locale ? lp.x + 4096.0 : floor(wpos.x);
			float ry = dal_top + cima_bordo;
			if (crosta > 0.5 && ry < 0.0) discard;
			if (profilo > 0.0 && crosta < 0.5 && dal_top < 0.0) discard;
			vec2 yy = floor(wpos);  // il riempimento segue il mondo, come i blocchi piani e il riempimento delle rampe
			vec3 c = colore_pieno(yy);
			if (crosta > 0.5 && ry < tc.y) {
				vec4 t = texelFetch(tex_cima, ivec2(int(mod(xx, tc.x)), int(ry)), 0);
				// in fondo alla cima si passa al riempimento senza una riga: il confine sale e scende a chiazze e segue i
				// sassi, perché in ogni punto resta davanti il più chiaro dei due (le fessure scure cedono per prime)
				float fascia = min(18.0, tc.y * 0.45);
				float sfuma = clamp((ry - (tc.y - fascia)) / fascia, 0.0, 1.0);
				float soglia = 1.0;
				if (sfuma > 0.0) {
					vec2 pp = vec2(floor(xx), floor(ry));
					float mosso = 0.65 * noise(pp / vec2(11.0, 7.0) + 71.0) + 0.35 * noise(pp / vec2(4.0, 3.0) + 13.0);
					soglia = clamp(0.5 + 0.9 * (mosso - 0.5) + 0.7 * dot(t.rgb - c, vec3(0.3, 0.59, 0.11)), 0.02, 0.98);
				}
				if (t.a > 0.5 && sfuma < soglia) c = t.rgb;
				else if (ry < cima_bordo) discard;
			}
			c *= mix(1.0, 0.62, smoothstep(2.5, 9.0, dal_top / 29.0));
			if ((mx > 0.0 && fuori + 1.0 > sp) || bordo_fondo) c *= 0.45;   // contorno sul fianco libero
			COLOR = vec4(c * tinta.rgb, 1.0);
		}
	} else {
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
	bool bordo = bordo_fondo || (margine.z > 0.0 && dal_top - 1.0 < -g) || (mx > 0.0 && fuori + 1.0 > sp);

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
}
