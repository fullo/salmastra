extends RefCounted
## Gli strumenti di Salmastra: ogni funzione calcola una nota e ne restituisce i campioni (mono, SR al secondo).
## Sono gli stessi timbri di tools/genera_suoni.py (classe Brano), così i brani conservano il loro suono.
## Le chiama solo Motore, fuori dal filo principale; il gioco non aspetta mai una nota.

const SR := 22050


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Triangolo e un'ombra di quadra, smussati a 700 Hz.
static func basso(midi: float, durata: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var passo := hz(midi) / SR
	var a := exp(-TAU * 700.0 / SR)
	var b := 1.0 - a
	var coda := minf(0.06, durata * 0.3) * SR
	var attacco := 0.004 * SR
	var fase := 0.0
	var acc := 0.0
	for i in n:
		fase += passo
		if fase >= 1.0:
			fase -= 1.0
		acc = b * ((4.0 * absf(fase - 0.5) - 1.0) * 0.8 + (0.25 if fase < 0.5 else -0.25)) + a * acc
		y[i] = acc * minf(1.0, i / attacco) * minf(1.0, (n - i) / coda)
	return y


## La voce che canta: onda quadra col vibrato che entra a nota già partita.
static func guida(midi: float, durata: float, duty: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var passo := hz(midi) / SR
	var coda := minf(0.08, durata * 0.4) * SR
	var attacco := 0.006 * SR
	var smorza := exp(-1.0 / (0.3 * SR))
	var dec := 0.3
	var fase := 0.0
	var giro := TAU * 5.5 / SR
	for i in n:
		fase += passo * (1.0 + 0.006 * sin(giro * i) * clampf(i / (0.25 * SR) - 0.5, 0.0, 1.0))
		if fase >= 1.0:
			fase -= 1.0
		y[i] = (1.0 if fase < duty else -1.0) * minf(1.0, i / attacco) * minf(1.0, (n - i) / coda) * (0.7 + dec)
		dec *= smorza
	return y


## Tre seni quasi armonici che si spengono.
static func campana(midi: float, durata: float) -> PackedFloat32Array:
	var d := maxf(durata, 0.4)
	var n := int(SR * d)
	var y := PackedFloat32Array()
	y.resize(n)
	var w := TAU * hz(midi) / SR
	var smorza := exp(-1.0 / (d * 0.35 * SR))
	var dec := 1.0
	var attacco := 0.002 * SR
	var coda := 0.05 * SR
	for i in n:
		var t := w * (i + 1)
		y[i] = (sin(t) + 0.3 * sin(t * 2.01) + 0.15 * sin(t * 3.98)) * dec * minf(1.0, i / attacco) * minf(1.0, (n - i) / coda)
		dec *= smorza
	return y


## L'accordo tenuto: due denti di sega appena scordati per nota, smussati a 1100 Hz.
static func tappeto(note: Array, durata: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	for m in note:
		var p1 := hz(m) * 0.997 / SR
		var p2 := hz(m) * 1.003 / SR
		var f1 := 0.0
		var f2 := 0.0
		for i in n:
			f1 += p1
			if f1 >= 1.0:
				f1 -= 1.0
			f2 += p2
			if f2 >= 1.0:
				f2 -= 1.0
			y[i] += f1 + f2 - 1.0
	var a := exp(-TAU * 1100.0 / SR)
	var b := (1.0 - a) * 2.0 / maxi(note.size(), 1)
	var acc := 0.0
	var attacco := minf(0.3, durata * 0.3) * SR
	var coda := minf(0.4, durata * 0.3) * SR
	for i in n:
		acc = b * y[i] + a * acc
		y[i] = acc * minf(1.0, i / attacco) * minf(1.0, (n - i) / coda)
	return y


static func arpeggio(midi: float, durata: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var passo := hz(midi) / SR
	var smorza := exp(-1.0 / (0.09 * SR))
	var dec := 1.0
	var attacco := 0.002 * SR
	var coda := 0.02 * SR
	var fase := 0.0
	for i in n:
		fase += passo
		if fase >= 1.0:
			fase -= 1.0
		y[i] = (dec if fase < 0.125 else -dec) * minf(1.0, i / attacco) * minf(1.0, (n - i) / coda)
		dec *= smorza
	return y


## Colpo grave che scivola da f0 a f1 (la cassa: 140 -> 40 Hz).
static func cassa(f0 := 140.0, f1 := 40.0, durata := 0.18, tau := 0.07) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var w := TAU * f0 / SR
	var scivolo := pow(f1 / f0, 1.0 / (n - 1))
	var smorza := exp(-1.0 / (tau * SR))
	var dec := 1.0
	var fase := 0.0
	for i in n:
		fase += w
		w *= scivolo
		y[i] = sin(fase) * dec * minf(1.0, (n - i) / 60.0)
		dec *= smorza
	return y


static func rullante(caso: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(SR * 0.16)
	var y := PackedFloat32Array()
	y.resize(n)
	var a := exp(-TAU * 5000.0 / SR)
	var acc := 0.0
	var s1 := exp(-1.0 / (0.05 * SR))
	var d1 := 1.0
	for i in n:
		acc = (1.0 - a) * caso.randf_range(-1.0, 1.0) + a * acc
		y[i] = acc * d1
		d1 *= s1
	var pelle := cassa(240.0, 160.0, 0.1, 0.03)
	for i in pelle.size():
		y[i] += pelle[i] * 0.5
	return y


static func charleston(caso: RandomNumberGenerator, aperto: bool) -> PackedFloat32Array:
	var n := int(SR * (0.12 if aperto else 0.04))
	var y := PackedFloat32Array()
	y.resize(n)
	var a := exp(-TAU * 6000.0 / SR)
	var acc := 0.0
	var smorza := exp(-1.0 / ((0.05 if aperto else 0.012) * SR))
	var dec := 1.0
	for i in n:
		var r := caso.randf_range(-1.0, 1.0)
		acc = (1.0 - a) * r + a * acc
		y[i] = (r - acc) * dec
		dec *= smorza
	return y


## Raffica di rumore che si apre da 200 a 1600 Hz.
static func folata(caso: RandomNumberGenerator, durata: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var acc := 0.0
	var a := 0.0
	for i in n:
		if i & 31 == 0:
			a = exp(-TAU * 200.0 * pow(8.0, pow(float(i) / n, 0.6)) / SR)
		acc = (1.0 - a) * caso.randf_range(-1.0, 1.0) + a * acc
		y[i] = acc * minf(1.0, i / (0.6 * n)) * minf(1.0, (n - i) / (0.3 * n))
	return y


## Il vento che fischia intonato: rumore passato in un risonatore stretto sulla nota.
static func fischio(caso: RandomNumberGenerator, midi: float, durata: float) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var r := 0.9985
	var y1 := 0.0
	var y2 := 0.0
	var c := 0.0
	var picco := 0.0001
	var f := hz(midi)
	for i in n:
		if i & 63 == 0:
			c = 2.0 * r * cos(TAU * f * (1.0 + 0.012 * sin(float(i) / SR * 2.3)) / SR)
		var v := caso.randf_range(-0.02, 0.02) + c * y1 - r * r * y2
		y2 = y1
		y1 = v
		y[i] = v * (0.5 - 0.5 * cos(TAU * i / n))
		picco = maxf(picco, absf(y[i]))
	# il risonatore cambia forza da una volta all'altra: qui torna sempre alla stessa
	for i in n:
		y[i] /= picco
	return y


# --- Heavy metal: le versioni da boss ------------------------------------------------------------

## Chitarra elettrica distorta: ogni corda è una linea di ritardo pizzicata (Karplus-Strong), poi
## l'amplificatore la satura e la cassa toglie gli acuti. Si calcola al doppio della frequenza, perché la
## distorsione non lasci fischi estranei.
##   stoppata  il palmo sulle corde: colpo corto e scuro
##   vibrato   ampiezza in semitoni, per gli assoli
static func chitarra(caso: RandomNumberGenerator, note: Array, durata: float, stoppata := false, vibrato := 0.0, spinta := 14.0) -> PackedFloat32Array:
	var sr := SR * 2.0
	var n := int(sr * durata)
	var x := PackedFloat32Array()
	x.resize(n)
	var assolo := vibrato > 0.0
	var smorza := 0.5 if stoppata else (0.1 if assolo else 0.3)  # quanto la corda perde gli acuti a ogni giro
	var tenuta := 0.07 if stoppata else (8.0 if assolo else 3.0)
	for m in note:
		var f := hz(m)
		var periodo := sr / f - smorza
		var lungo := int(periodo * 1.05) + 4
		var corda := PackedFloat32Array()
		corda.resize(lungo)
		var liscio := 0.0
		var energia := 0.0
		for i in lungo:  # il plettro
			liscio += 0.35 * (caso.randf_range(-1.0, 1.0) - liscio)
			corda[i] = liscio + (0.8 * sin(TAU * i / periodo) if assolo else 0.0)
			energia += corda[i] * corda[i]
		energia = 0.35 / sqrt(energia / lungo)  # ogni pizzicata ha la stessa forza
		for i in lungo:
			corda[i] *= energia
		var resta := exp(-1.0 / (tenuta * f))
		var testa := 0
		var prima := 0.0
		var intero := int(periodo)
		var parte := periodo - intero
		for i in n:
			if vibrato > 0.0 and i & 31 == 0:
				var tempo := i / sr
				var p := periodo * (1.0 - 0.0578 * vibrato * sin(TAU * 5.6 * tempo) * clampf(tempo / 0.2 - 0.6, 0.0, 1.0))
				intero = int(p)
				parte = p - intero
			var a := testa - intero
			if a < 0:
				a += lungo
			var b := a - 1 if a > 0 else lungo - 1
			var v := corda[a] * (1.0 - parte) + corda[b] * parte
			corda[testa] = ((1.0 - smorza) * v + smorza * prima) * resta
			prima = v
			testa += 1
			if testa == lungo:
				testa = 0
			x[i] += v
	# amplificatore e cassa
	var y := PackedFloat32Array()
	y.resize(n / 2)
	var forza := spinta / sqrt(note.size())
	var basso_ := 0.0
	var kb := 1.0 - exp(-TAU * (120.0 if stoppata else 170.0) / sr)
	var ka := 1.0 - exp(-TAU * 4600.0 / sr)
	var kc := 1.0 - exp(-TAU * 75.0 / sr)
	var l1 := 0.0
	var l2 := 0.0
	var l3 := 0.0
	var l4 := 0.0
	var fondo := 0.0
	var coda := 0.012 * SR
	for i in n:
		basso_ += kb * (x[i] - basso_)
		var d := tanh((x[i] - basso_ * 0.6) * forza)
		l1 += ka * (d - l1)
		l2 += ka * (l1 - l2)
		l3 += ka * (l2 - l3)
		l4 += ka * (l3 - l4)
		fondo += kc * (l4 - fondo)
		if i & 1:
			var j := i >> 1
			y[j] = (l4 - fondo) * minf(1.0, (n / 2 - j) / coda)
	return y


## Cassa da metal: il colpo di petto e lo schiocco del battente.
static func cassa_dura(caso: RandomNumberGenerator) -> PackedFloat32Array:
	var y := cassa(165.0, 46.0, 0.16, 0.05)
	for i in 160:
		y[i] += caso.randf_range(-0.55, 0.55) * exp(-i / 45.0)
	return y


static func rullante_duro(caso: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(SR * 0.24)
	var y := PackedFloat32Array()
	y.resize(n)
	var corpo := cassa(260.0, 175.0, 0.16, 0.05)
	var acc := 0.0
	for i in n:
		acc += 0.8 * (caso.randf_range(-1.0, 1.0) - acc)
		y[i] = acc * (exp(-i / (0.03 * SR)) + 0.35 * exp(-i / (0.09 * SR))) * minf(1.0, (n - i) / 200.0)
	for i in corpo.size():
		y[i] = tanh((y[i] + corpo[i] * 0.8) * 1.5)
	return y


## Piatto che si apre e resta nell'aria.
static func piatto(caso: RandomNumberGenerator, durata := 1.4) -> PackedFloat32Array:
	var n := int(SR * durata)
	var y := PackedFloat32Array()
	y.resize(n)
	var a := 1.0 - exp(-TAU * 3500.0 / SR)
	var acc := 0.0
	for i in n:
		var r := caso.randf_range(-1.0, 1.0)
		acc += a * (r - acc)
		y[i] = (r - acc) * exp(-i / (0.32 * durata * SR)) * minf(1.0, (n - i) / 400.0)
	return y
