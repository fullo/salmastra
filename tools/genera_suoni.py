#!/usr/bin/env python3
"""Effetti sonori e musica originali di Salmastra, sintetizzati da zero.

    python3 tools/genera_suoni.py            # tutto
    python3 tools/genera_suoni.py effetti    # solo gli effetti
    python3 tools/genera_suoni.py musica     # solo i brani

Scrive assets/suoni/<nome>.wav (effetti, 22050 Hz mono 16 bit) e
assets/suoni/musica_<nome>.ogg (brani in loop, via ffmpeg/libvorbis).
Nessun campione esterno: solo oscillatori, rumore e inviluppi, con semi fissi
(lo stesso comando produce sempre gli stessi file).
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 22050
CARTELLA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "suoni")


# --- Mattoni ---------------------------------------------------------------------

def t_(durata):
    return np.arange(int(SR * durata)) / SR


def fase(freq, durata):
    """Fase integrata, così la frequenza può variare nel tempo (array o numero)."""
    n = int(SR * durata)
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,)) if np.ndim(freq) else np.full(n, float(freq))
    return 2 * np.pi * np.cumsum(f) / SR


def seno(freq, durata):
    return np.sin(fase(freq, durata))


def quadra(freq, durata, duty=0.5):
    ph = (fase(freq, durata) / (2 * np.pi)) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def triangolo(freq, durata):
    ph = (fase(freq, durata) / (2 * np.pi)) % 1.0
    return 4 * np.abs(ph - 0.5) - 1


def dente(freq, durata):
    ph = (fase(freq, durata) / (2 * np.pi)) % 1.0
    return 2 * ph - 1


def rumore(durata, seme=0):
    return np.random.default_rng(seme).uniform(-1, 1, int(SR * durata))


def passa_basso(x, taglio):
    """Filtro a un polo; il taglio può variare nel tempo."""
    taglio = np.broadcast_to(np.asarray(taglio, dtype=np.float64), x.shape)
    a = np.exp(-2 * np.pi * taglio / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a[i]) * x[i] + a[i] * acc
        y[i] = acc
    return y


def passa_basso_fisso(x, taglio):
    """Lo stesso filtro a un polo con taglio fisso, come convoluzione (molto più veloce)."""
    a = np.exp(-2 * np.pi * taglio / SR)
    lunghezza = max(8, int(np.ceil(np.log(1e-4) / np.log(a))))
    nucleo = (1 - a) * a ** np.arange(lunghezza)
    return np.convolve(x, nucleo)[: len(x)]


def inviluppo(n, attacco=0.005, rilascio=0.1, forma=1.0):
    durata = n / SR
    t = np.arange(n) / SR
    e = np.ones(n)
    if attacco > 0:
        e = np.minimum(e, t / attacco)
    coda = np.clip((durata - t) / max(rilascio, 1e-4), 0, 1)
    return e * coda ** forma


def decadimento(n, tau):
    return np.exp(-np.arange(n) / SR / tau)


def scivola(f0, f1, durata, curva=1.0):
    k = np.linspace(0, 1, int(SR * durata)) ** curva
    return f0 * (f1 / f0) ** k


def normalizza(x, picco=0.9):
    m = np.max(np.abs(x)) or 1.0
    return x / m * picco


def mescola(*parti):
    n = max(len(p) for p in parti)
    out = np.zeros(n)
    for p in parti:
        out[: len(p)] += p
    return out


def ritardo(x, secondi, ritorno=0.35, volte=4):
    d = int(SR * secondi)
    out = np.concatenate([x, np.zeros(d * volte)])
    for k in range(1, volte + 1):
        out[d * k: d * k + len(x)] += x * ritorno ** k
    return out


def salva_wav(nome, x):
    x = np.clip(x, -1, 1)
    dati = (x * 32000).astype(np.int16)
    with wave.open(os.path.join(CARTELLA, nome + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(dati.tobytes())


# --- Effetti ---------------------------------------------------------------------

def effetti():
    E = {}
    # Nives
    n = t_(0.16)
    E["salto"] = quadra(scivola(220, 520, 0.16), 0.16, 0.25) * decadimento(len(n), 0.07) * 0.5
    E["balzo"] = mescola(
        passa_basso_fisso(rumore(0.35, 1), 3000) * decadimento(int(SR * 0.35), 0.12),
        quadra(scivola(300, 900, 0.25), 0.25, 0.125) * decadimento(int(SR * 0.25), 0.1) * 0.4)
    E["sparo"] = mescola(
        quadra(scivola(1400, 300, 0.09), 0.09, 0.3) * decadimento(int(SR * 0.09), 0.03),
        rumore(0.06, 2) * decadimento(int(SR * 0.06), 0.015) * 0.6)
    E["disco"] = triangolo(scivola(500, 1200, 0.14), 0.14) * decadimento(int(SR * 0.14), 0.06)
    E["raccolta"] = mescola(
        rumore(0.12, 3) * decadimento(int(SR * 0.12), 0.03) * 0.5,
        quadra(scivola(600, 200, 0.12), 0.12, 0.5) * decadimento(int(SR * 0.12), 0.05) * 0.4)
    E["colpo_a_terra"] = mescola(
        seno(scivola(110, 35, 0.5), 0.5) * decadimento(int(SR * 0.5), 0.18),
        passa_basso_fisso(rumore(0.45, 4), 1200) * decadimento(int(SR * 0.45), 0.12) * 1.4)
    E["posa_mina"] = mescola(
        quadra(880, 0.05, 0.5) * 0.4, np.zeros(int(SR * 0.08)),
    )
    E["posa_mina"] = np.concatenate([quadra(880, 0.05) * 0.4, np.zeros(int(SR * 0.04)), quadra(1320, 0.05) * 0.4])
    E["esplosione"] = mescola(
        passa_basso(rumore(1.0, 5), scivola(4000, 200, 1.0)) * decadimento(int(SR * 1.0), 0.28) * 1.6,
        seno(scivola(90, 30, 0.8), 0.8) * decadimento(int(SR * 0.8), 0.25))
    E["ferita"] = mescola(
        dente(scivola(420, 140, 0.25), 0.25) * decadimento(int(SR * 0.25), 0.1) * 0.6,
        rumore(0.1, 6) * decadimento(int(SR * 0.1), 0.03) * 0.5)
    E["lampo"] = mescola(
        passa_basso(rumore(1.4, 7), scivola(9000, 600, 1.4)) * decadimento(int(SR * 1.4), 0.4),
        seno(scivola(1800, 900, 1.2), 1.2) * decadimento(int(SR * 1.2), 0.5) * 0.4)
    # oggetti
    E["premio"] = np.concatenate([quadra(f, 0.06, 0.25) * decadimento(int(SR * 0.06), 0.05) * 0.4 for f in (988, 1319, 1976)])
    E["tintinnio"] = ritardo(seno(2637, 0.25) * decadimento(int(SR * 0.25), 0.06) * 0.5 + seno(3951, 0.25) * decadimento(int(SR * 0.25), 0.04) * 0.3, 0.07, 0.35, 3)
    E["cassa"] = mescola(
        passa_basso_fisso(rumore(0.3, 8), 2500) * decadimento(int(SR * 0.3), 0.06) * 1.2,
        seno(scivola(200, 80, 0.2), 0.2) * decadimento(int(SR * 0.2), 0.07))
    E["lanterna"] = ritardo(np.concatenate([
        triangolo(f, 0.18) * decadimento(int(SR * 0.18), 0.12) * 0.5 for f in (523, 659, 784, 1047)]), 0.12, 0.3, 3)
    E["segreto"] = ritardo(np.concatenate([
        triangolo(f, 0.11) * decadimento(int(SR * 0.11), 0.09) * 0.5 for f in (587, 740, 880, 1175, 1480)]), 0.1, 0.35, 3)
    E["galleria"] = passa_basso(rumore(0.8, 9), scivola(300, 2500, 0.8)) * inviluppo(int(SR * 0.8), 0.2, 0.4) * 1.2
    E["caduta"] = triangolo(scivola(700, 90, 0.7), 0.7) * inviluppo(int(SR * 0.7), 0.01, 0.2) * 0.5
    # nemici
    E["abbattuto"] = mescola(
        passa_basso_fisso(rumore(0.35, 10), 3000) * decadimento(int(SR * 0.35), 0.08),
        quadra(scivola(500, 60, 0.3), 0.3, 0.5) * decadimento(int(SR * 0.3), 0.1) * 0.4)
    E["parata"] = mescola(
        seno(1760, 0.2) * decadimento(int(SR * 0.2), 0.05) * 0.5,
        seno(2490, 0.2) * decadimento(int(SR * 0.2), 0.03) * 0.4,
        rumore(0.03, 11) * 0.4)
    E["scudo"] = mescola(
        seno(scivola(900, 500, 0.5), 0.5) * decadimento(int(SR * 0.5), 0.2) * 0.6,
        passa_basso_fisso(rumore(0.4, 12), 5000) * decadimento(int(SR * 0.4), 0.1) * 0.8)
    E["sabbia"] = passa_basso(rumore(0.6, 13), 900) * inviluppo(int(SR * 0.6), 0.1, 0.3) * 2.5
    E["morso"] = mescola(
        passa_basso_fisso(rumore(0.25, 14), 700) * decadimento(int(SR * 0.25), 0.08) * 2.0,
        quadra(scivola(160, 60, 0.2), 0.2, 0.4) * decadimento(int(SR * 0.2), 0.07) * 0.5)
    E["sparo_nemico"] = mescola(
        seno(scivola(1200, 1800, 0.15), 0.15) * decadimento(int(SR * 0.15), 0.06) * 0.5,
        seno(scivola(1800, 2700, 0.15), 0.15) * decadimento(int(SR * 0.15), 0.04) * 0.3)
    E["stormo"] = mescola(*[
        np.concatenate([np.zeros(int(SR * 0.06 * k)),
                        quadra(scivola(1400 + 150 * k, 2200 + 100 * k, 0.08), 0.08, 0.2) * decadimento(int(SR * 0.08), 0.03) * 0.25])
        for k in range(6)])
    E["vento"] = passa_basso(rumore(1.6, 15), 600 + 500 * np.sin(np.linspace(0, np.pi, int(SR * 1.6)))) * inviluppo(int(SR * 1.6), 0.4, 0.8) * 2.4
    # vento continuo: 4 secondi che si chiudono su se stessi
    v = passa_basso(rumore(4.5, 16), 500 + 350 * np.sin(np.linspace(0, 6 * np.pi, int(SR * 4.5))) ** 2) * 2.2
    giunta = int(SR * 0.5)
    mix = np.linspace(0, 1, giunta)
    v[:giunta] = v[:giunta] * mix + v[-giunta:] * (1 - mix)
    E["vento_continuo"] = v[: int(SR * 4.0)]
    # boss
    E["scava"] = mescola(*[np.concatenate([np.zeros(int(SR * 0.16 * k)), passa_basso_fisso(rumore(0.14, 17 + k), 1500) * decadimento(int(SR * 0.14), 0.05)]) for k in range(5)])
    E["lente"] = ritardo(seno(scivola(400, 1600, 0.4), 0.4) * inviluppo(int(SR * 0.4), 0.05, 0.15) * 0.5, 0.09, 0.4, 3)
    E["chela"] = mescola(
        passa_basso(rumore(0.5, 18), scivola(400, 3000, 0.5)) * inviluppo(int(SR * 0.5), 0.05, 0.1) * 1.2,
        quadra(scivola(90, 140, 0.5), 0.5, 0.3) * inviluppo(int(SR * 0.5), 0.05, 0.1) * 0.25)
    E["schianto"] = mescola(
        seno(scivola(80, 28, 0.9), 0.9) * decadimento(int(SR * 0.9), 0.3) * 1.2,
        passa_basso(rumore(0.9, 19), scivola(2500, 150, 0.9)) * decadimento(int(SR * 0.9), 0.22) * 1.6)
    vib = 1 + 0.08 * np.sin(2 * np.pi * 7 * t_(1.4))
    E["ruggito"] = passa_basso(dente(scivola(95, 60, 1.4) * vib, 1.4) + 0.5 * dente(scivola(143, 88, 1.4) * vib, 1.4), 900) * inviluppo(int(SR * 1.4), 0.15, 0.5) * 0.9
    E["falene"] = mescola(*[
        quadra(scivola(f, f * 1.03, 1.0) * (1 + 0.03 * np.sin(2 * np.pi * (19 + i) * t_(1.0))), 1.0, 0.5) * inviluppo(int(SR * 1.0), 0.2, 0.4) * 0.08
        for i, f in enumerate((310, 347, 389, 412))])
    E["carica"] = mescola(
        seno(scivola(200, 1400, 2.0, 2.0), 2.0) * inviluppo(int(SR * 2.0), 0.1, 0.05) * 0.4,
        triangolo(scivola(300, 2100, 2.0, 2.0), 2.0) * inviluppo(int(SR * 2.0), 0.1, 0.05) * 0.2)
    E["raggio"] = mescola(
        dente(110 * (1 + 0.02 * np.sin(2 * np.pi * 30 * t_(1.0))), 1.0) * 0.3,
        passa_basso_fisso(rumore(1.0, 20), 4000) * 0.4,
        seno(880, 1.0) * 0.2) * inviluppo(int(SR * 1.0), 0.02, 0.3)
    E["colpo_boss"] = mescola(
        seno(scivola(300, 100, 0.15), 0.15) * decadimento(int(SR * 0.15), 0.05),
        rumore(0.05, 21) * decadimento(int(SR * 0.05), 0.015) * 0.6)
    # interfaccia
    E["pausa"] = np.concatenate([quadra(f, 0.07, 0.5) * decadimento(int(SR * 0.07), 0.05) * 0.3 for f in (1047, 784)])
    E["fine_partita"] = np.concatenate([
        triangolo(f, 0.32) * inviluppo(int(SR * 0.32), 0.01, 0.15) * 0.5 for f in (440, 415, 392, 330)] + [
        triangolo(262, 0.9) * inviluppo(int(SR * 0.9), 0.01, 0.6) * 0.5])
    E["vittoria"] = ritardo(np.concatenate([
        quadra(f, d, 0.25) * inviluppo(int(SR * d), 0.005, d * 0.6) * 0.35
        for f, d in ((523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.36), (988, 0.12), (1047, 0.6))]), 0.15, 0.3, 3)

    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x *= 0.22 / rms  # le onde quadre pure suonano più forti a parità di picco
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti:", len(E))


# --- Musica ------------------------------------------------------------------------

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
MODI = {
    "minore": [0, 2, 3, 5, 7, 8, 10],
    "dorico": [0, 2, 3, 5, 7, 9, 10],
    "frigio": [0, 1, 3, 5, 7, 8, 10],
    "armonico": [0, 2, 3, 5, 7, 8, 11],
    "maggiore": [0, 2, 4, 5, 7, 9, 11],
}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


class Brano:
    """Un brano a tracce: ogni nota è (inizio in battiti, durata in battiti, midi, volume)."""

    def __init__(self, bpm, battute, tonica, modo, seme):
        self.bpm = bpm
        self.battute = battute
        self.battito = 60.0 / bpm
        self.durata = battute * 4 * self.battito
        self.n = int(round(self.durata * SR))
        self.tonica = 48 + NOTE[tonica]
        self.scala = MODI[modo]
        self.rng = np.random.default_rng(seme)
        self.mix = np.zeros(self.n + SR * 2)

    def grado(self, g, ottava=0):
        o, i = divmod(g, 7)
        return self.tonica + 12 * (o + ottava) + self.scala[i]

    def accordo(self, g, ottava=0):
        return [self.grado(g, ottava), self.grado(g + 2, ottava), self.grado(g + 4, ottava)]

    def metti(self, inizio, x, vol):
        a = int(inizio * self.battito * SR)
        b = min(a + len(x), len(self.mix))
        self.mix[a:b] += x[: b - a] * vol

    # strumenti
    def basso(self, inizio, durata, midi, vol=0.5):
        d = durata * self.battito
        x = triangolo(hz(midi), d) * 0.8 + quadra(hz(midi), d, 0.5) * 0.25
        x = passa_basso_fisso(x, 700) * inviluppo(len(x), 0.004, min(0.06, d * 0.3))
        self.metti(inizio, x, vol)

    def guida(self, inizio, durata, midi, vol=0.25, duty=0.25, vibrato=True):
        d = durata * self.battito
        tt = t_(d)
        f = hz(midi) * (1 + (0.006 * np.sin(2 * np.pi * 5.5 * tt) * np.clip(tt / 0.25 - 0.5, 0, 1) if vibrato else 0))
        x = quadra(f, d, duty) * inviluppo(len(tt), 0.006, min(0.08, d * 0.4)) * (0.7 + 0.3 * decadimento(len(tt), 0.3))
        self.metti(inizio, x, vol)

    def campana(self, inizio, durata, midi, vol=0.2):
        d = max(durata * self.battito, 0.4)
        x = (seno(hz(midi), d) + 0.3 * seno(hz(midi) * 2.01, d) + 0.15 * seno(hz(midi) * 3.98, d)) * decadimento(int(SR * d), d * 0.35)
        self.metti(inizio, x * inviluppo(len(x), 0.002, 0.05), vol)

    def tappeto(self, inizio, durata, note, vol=0.12):
        d = durata * self.battito
        x = sum(dente(hz(m) * (1 + 0.003 * k), d) for k, m in enumerate(note) for k in (-1, 1))
        x = passa_basso_fisso(x, 1100) * inviluppo(int(SR * d), min(0.3, d * 0.3), min(0.4, d * 0.3))
        self.metti(inizio, x, vol / max(len(note), 1))

    def arpeggio(self, inizio, durata, midi, vol=0.12):
        d = durata * self.battito
        x = quadra(hz(midi), d, 0.125) * decadimento(int(SR * d), 0.09)
        self.metti(inizio, x * inviluppo(len(x), 0.002, 0.02), vol)

    def cassa(self, inizio, vol=0.7):
        x = seno(scivola(140, 40, 0.18), 0.18) * decadimento(int(SR * 0.18), 0.07)
        self.metti(inizio, x, vol)

    def rullante(self, inizio, vol=0.35):
        x = mescola(passa_basso_fisso(rumore(0.16, int(inizio * 97) % 1000), 5000) * decadimento(int(SR * 0.16), 0.05),
                    seno(scivola(240, 160, 0.1), 0.1) * decadimento(int(SR * 0.1), 0.03) * 0.5)
        self.metti(inizio, x, vol)

    def charleston(self, inizio, vol=0.08, aperto=False):
        x = rumore(0.12 if aperto else 0.04, int(inizio * 31) % 1000)
        x = x - passa_basso_fisso(x, 6000)
        x *= decadimento(len(x), 0.05 if aperto else 0.012)
        self.metti(inizio, x, vol)

    def melodia(self, giri, gradi_accordi, ottava=1, densita=0.6, strumento=None, vol=0.22, motivi=2):
        """Melodia per frasi: un motivo di 2 battute ripetuto con variazioni, sulle note dell'accordo."""
        strumento = strumento or self.guida
        rng = self.rng
        ritmi = [[1, 1, 0.5, 0.5, 1], [1.5, 0.5, 1, 1], [0.5, 0.5, 1, 0.5, 0.5, 1], [2, 1, 1], [1, 0.5, 0.5, 2]]
        frasi = []
        for _ in range(motivi):
            r = ritmi[rng.integers(len(ritmi))] + ritmi[rng.integers(len(ritmi))]
            passi = rng.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3], size=len(r))
            frasi.append((r, passi))
        battuta = 0
        for giro in range(giri):
            for j, g in enumerate(gradi_accordi):
                if j % 2 == 0:
                    r, passi = frasi[(j // 2) % len(frasi)]
                    pos = battuta * 4
                    cur = g + 4 * (j // 2 % 2 == 1)
                    for k, (dur, p) in enumerate(zip(r, passi)):
                        cur = int(np.clip(cur + p, g - 2, g + 9))
                        if giro % 2 == 1 and k == len(r) - 1:
                            cur = g  # chiude sulla fondamentale
                        if rng.random() < densita or k == 0:
                            strumento(pos, dur * 0.95, self.grado(cur, ottava), vol)
                        pos += dur
                battuta += 1

    def esporta(self, nome):
        # coda riverberata che rientra all'inizio: il loop non ha scatti
        x = self.mix
        coda = x[self.n:]
        corpo = x[: self.n].copy()
        corpo[: len(coda)] += coda
        corpo = ritardo(corpo, self.battito * 0.75, 0.22, 3)
        extra = corpo[self.n:]
        corpo = corpo[: self.n]
        corpo[: len(extra)] += extra
        corpo = normalizza(corpo, 0.8)
        with tempfile.TemporaryDirectory() as tmp:
            wav = os.path.join(tmp, "b.wav")
            with wave.open(wav, "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((np.clip(corpo, -1, 1) * 32000).astype(np.int16).tobytes())
            uscita = os.path.join(CARTELLA, "musica_%s.ogg" % nome)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", uscita], check=True)
        print("musica:", nome, "%.1f s" % self.durata)


def ritmo_batteria(b, battute, stile):
    for bt in range(battute):
        p = bt * 4
        if stile == "corsa":
            for k in (0, 1.5, 2.5):
                b.cassa(p + k)
            for k in (1, 3):
                b.rullante(p + k)
            for k in range(8):
                b.charleston(p + k * 0.5, aperto=(k == 7))
        elif stile == "lento":
            b.cassa(p)
            b.rullante(p + 2, 0.2)
            for k in range(4):
                b.charleston(p + k, 0.05)
        elif stile == "boss":
            for k in (0, 0.75, 1.5, 2, 2.75, 3.5):
                b.cassa(p + k, 0.8)
            for k in (1, 3):
                b.rullante(p + k, 0.4)
            if bt % 4 == 3:
                for k in (3.25, 3.5, 3.75):
                    b.rullante(p + k, 0.3)
            for k in range(16):
                b.charleston(p + k * 0.25, 0.05 if k % 2 else 0.09)
        elif stile == "marcia":
            for k in (0, 2):
                b.cassa(p + k)
            b.rullante(p + 3, 0.3)
            for k in range(8):
                b.charleston(p + k * 0.5, 0.06)


def musica():
    # Titolo: lento e ampio, re dorico
    b = Brano(84, 16, "D", "dorico", 11)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.5)
        b.basso(i * 4, 3.5, b.grado(g, -1), 0.4)
        for k in range(8):
            b.campana(i * 4 + k * 0.5, 0.5, b.accordo(g, 1)[k % 3] + (12 if k == 6 else 0), 0.06)
    b.melodia(1, giro * 2, 1, 0.5, b.campana, 0.22)
    b.esporta("titolo")

    # Salina dei relitti: avventura, la minore, corsa
    b = Brano(128, 16, "A", "minore", 21)
    giro = [0, 0, 5, 5, 2, 2, 6, 4]
    for i, g in enumerate(giro * 2):
        for k in range(8):
            b.basso(i * 4 + k * 0.5, 0.45, b.grado(g, -1) + (12 if k in (3, 6) else 0), 0.45)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.25)
    b.melodia(2, giro, 1, 0.8, b.guida, 0.2)
    ritmo_batteria(b, 16, "corsa")
    b.esporta("salina")

    # Miniere: buio, mi frigio, lento, gocce
    b = Brano(76, 12, "E", "frigio", 31)
    giro = [0, 0, 1, 0, 5, 4]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.45)
        b.basso(i * 4, 1, b.grado(g, -1), 0.5)
        b.basso(i * 4 + 2.5, 1, b.grado(g, -1), 0.35)
        if i % 2 == 1:
            b.campana(i * 4 + 1.75, 0.5, b.grado(g + 4, 2), 0.08)
            b.campana(i * 4 + 3.25, 0.5, b.grado(g + 2, 2), 0.06)
    b.melodia(1, giro * 2, 0, 0.4, b.campana, 0.16, motivi=1)
    ritmo_batteria(b, 12, "lento")
    b.esporta("miniera")

    # Dune del vento: veloce, fa# minore, arpeggi
    b = Brano(144, 16, "F#", "dorico", 41)
    giro = [0, 0, 6, 6, 5, 5, 4, 4]
    for i, g in enumerate(giro * 2):
        acc = b.accordo(g, 1)
        for k in range(16):
            b.arpeggio(i * 4 + k * 0.25, 0.25, acc[[0, 1, 2, 1][k % 4]] + (12 if k % 8 >= 4 else 0), 0.09)
        for k in (0, 0.75, 1.5, 2, 3, 3.5):
            b.basso(i * 4 + k, 0.4, b.grado(g, -1), 0.45)
    b.melodia(2, giro, 1, 0.7, b.guida, 0.17)
    ritmo_batteria(b, 16, "corsa")
    b.esporta("dune")

    # Torre del faro: tensione che sale, do minore armonico
    b = Brano(116, 16, "C", "armonico", 51)
    giro = [0, 0, 3, 3, 5, 5, 4, 4]
    for i, g in enumerate(giro * 2):
        acc = b.accordo(g, 1)
        for k in range(8):
            b.arpeggio(i * 4 + k * 0.5, 0.5, acc[k % 3] + 12 * (k // 3 % 2), 0.1)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.3)
        for k in (0, 1, 2, 3):
            b.basso(i * 4 + k, 0.8, b.grado(g, -1), 0.4)
    b.melodia(2, giro, 1, 0.55, b.guida, 0.17)
    ritmo_batteria(b, 16, "marcia")
    b.esporta("torre")

    # Boss: re minore armonico, veloce e pesante
    b = Brano(156, 16, "D", "armonico", 61)
    giro = [0, 0, 1, 1, 0, 0, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(16):
            b.basso(i * 4 + k * 0.25, 0.22, b.grado(g, -1) + (12 if k % 4 == 2 else 0), 0.42)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.3)
    b.melodia(2, giro, 1, 0.85, lambda p, d, m, v: b.guida(p, d, m, v, 0.5), 0.15)
    ritmo_batteria(b, 16, "boss")
    b.esporta("boss")

    # Vittoria: do maggiore, breve e luminosa
    b = Brano(100, 8, "C", "maggiore", 71)
    giro = [0, 3, 4, 0, 5, 3, 4, 0]
    for i, g in enumerate(giro):
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.35)
        b.basso(i * 4, 2, b.grado(g, -1), 0.4)
        b.basso(i * 4 + 2, 2, b.grado(g + 4, -1), 0.3)
        for k in range(8):
            b.campana(i * 4 + k * 0.5, 0.5, b.accordo(g, 1)[k % 3], 0.05)
    b.melodia(1, giro, 1, 0.75, b.guida, 0.18)
    ritmo_batteria(b, 8, "lento")
    b.esporta("vittoria")


# --- Livello 2: il porto arenato e le saline a terrazze ------------------------------------------------

def effetti_porto():
    E = {}
    # carrello sulle rotaie: sferragliare a colpi regolari (in loop mentre corre)
    colpi = np.zeros(int(SR * 1.2))
    for k in range(8):
        c = passa_basso_fisso(rumore(0.06, 40 + k), 2200) * decadimento(int(SR * 0.06), 0.02) * (1.0 if k % 2 == 0 else 0.6)
        a = int(SR * 0.15 * k)
        colpi[a:a + len(c)] += c
    E["carrello"] = mescola(colpi, passa_basso_fisso(rumore(1.2, 48), 300) * 0.8)
    E["frenata"] = mescola(
        seno(scivola(2400, 1800, 0.6), 0.6) * inviluppo(int(SR * 0.6), 0.02, 0.3) * 0.3,
        passa_basso_fisso(rumore(0.6, 49), 5000) * inviluppo(int(SR * 0.6), 0.02, 0.3) * 0.6)
    # soffione: un gorgoglio e poi il getto di sale
    E["soffione"] = mescola(
        passa_basso(rumore(0.9, 50), scivola(500, 6000, 0.9, 0.5)) * inviluppo(int(SR * 0.9), 0.05, 0.5) * 1.6,
        seno(scivola(70, 140, 0.9), 0.9) * decadimento(int(SR * 0.9), 0.4) * 0.5)
    E["gorgoglio"] = mescola(*[
        np.concatenate([np.zeros(int(SR * 0.09 * k)), seno(scivola(180 + 40 * k, 420 + 50 * k, 0.07), 0.07) * decadimento(int(SR * 0.07), 0.03) * 0.5])
        for k in range(5)])
    # prisma che si accende: accordo cristallino che sale
    E["prisma"] = ritardo(mescola(*[
        np.concatenate([np.zeros(int(SR * 0.08 * i)), seno(f, 0.9) * decadimento(int(SR * 0.9), 0.35) * 0.35])
        for i, f in enumerate((784, 988, 1175, 1568))]), 0.11, 0.35, 3)
    E["cancello"] = mescola(
        passa_basso(rumore(1.1, 51), 900) * inviluppo(int(SR * 1.1), 0.05, 0.3) * 2.0,
        seno(scivola(60, 45, 1.1), 1.1) * inviluppo(int(SR * 1.1), 0.05, 0.3) * 0.6)
    # tessitore: zampette che ticchettano
    E["tessitore"] = mescola(*[
        np.concatenate([np.zeros(int(SR * 0.035 * k)), quadra(2600 + 300 * (k % 3), 0.012, 0.3) * 0.3])
        for k in range(7)])
    E["filo"] = triangolo(scivola(1500, 400, 0.3), 0.3) * decadimento(int(SR * 0.3), 0.12) * 0.4
    # geode che si apre
    E["geode"] = mescola(
        passa_basso_fisso(rumore(0.3, 52), 1800) * decadimento(int(SR * 0.3), 0.08) * 1.2,
        seno(scivola(1200, 2400, 0.3), 0.3) * inviluppo(int(SR * 0.3), 0.1, 0.1) * 0.3)
    # Scolopendra: stridio di quarzo e passi a raffica
    vib = 1 + 0.05 * np.sin(2 * np.pi * 23 * t_(0.9))
    E["stridio"] = passa_basso(dente(scivola(700, 420, 0.9) * vib, 0.9) + 0.6 * dente(scivola(1050, 610, 0.9) * vib, 0.9), 3500) * inviluppo(int(SR * 0.9), 0.04, 0.4) * 0.6
    E["zampe"] = mescola(*[
        np.concatenate([np.zeros(int(SR * 0.05 * k)), passa_basso_fisso(rumore(0.03, 60 + k), 2500) * decadimento(int(SR * 0.03), 0.01) * 0.6])
        for k in range(12)])
    E["abbaglio"] = ritardo(seno(scivola(2000, 3000, 0.25), 0.25) * decadimento(int(SR * 0.25), 0.1) * 0.5, 0.06, 0.4, 3)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x *= 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti del porto:", len(E))


def musica_porto():
    # Porto arenato: si bemolle frigio, passo cadenzato, campane come gocce sui cristalli
    b = Brano(96, 16, "Bb", "dorico", 81)
    giro = [0, 0, 1, 1, 0, 0, 6, 5]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.35)
        for k in (0, 1.5, 2, 3.5):
            b.basso(i * 4 + k, 0.45, b.grado(g, -1), 0.45)
        acc = b.accordo(g, 1)
        for k in range(8):
            if (k + i) % 3 != 2:
                b.campana(i * 4 + k * 0.5, 0.5, acc[(k * 2) % 3] + (12 if k == 5 else 0), 0.05)
    b.melodia(2, giro, 1, 0.55, b.guida, 0.16)
    ritmo_batteria(b, 16, "marcia")
    b.esporta("porto")

    # Boss del porto (Scolopendra di Quarzo): sol minore armonico, terzine di basso incalzanti
    b = Brano(148, 16, "G", "armonico", 91)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(12):
            b.basso(i * 4 + k / 3.0, 0.3, b.grado(g, -1) + (7 if k % 3 == 2 else 0), 0.4)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.28)
        acc = b.accordo(g, 2)
        for k in range(4):
            b.campana(i * 4 + k + 0.5, 0.5, acc[k % 3], 0.05)
    b.melodia(2, giro, 1, 0.8, lambda p, d, m, v: b.guida(p, d, m, v, 0.125), 0.15)
    ritmo_batteria(b, 16, "boss")
    b.esporta("boss_porto")


if __name__ == "__main__":
    os.makedirs(CARTELLA, exist_ok=True)
    cosa = sys.argv[1] if len(sys.argv) > 1 else "tutto"
    if cosa in ("tutto", "effetti"):
        effetti()
    if cosa in ("tutto", "musica"):
        musica()
    if cosa in ("tutto", "porto"):
        effetti_porto()
        musica_porto()
