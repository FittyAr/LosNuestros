#!/usr/bin/env python3
"""Genera la música de la rocola y el sonido de las recreativas (requiere numpy y ffmpeg).

Son composiciones propias hechas con síntesis; la pieza clásica es el Preludio en do mayor de Bach (BWV 846), de dominio
público. Cada tema dura un número exacto de compases y la cola del final suena al principio: así se repite sin corte.
"""
import subprocess, sys, tempfile, wave
from pathlib import Path

import numpy as np

import ln

HZ = 32000
SALIDA = ln.MOD / "media/sound"
AZAR = np.random.default_rng(1993)


def hz(nota):
    return 440.0 * 2 ** ((nota - 69) / 12)


def acorde(raiz, tipo="M"):
    return [raiz + i for i in {"M": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "M7": (0, 4, 7, 11), "5": (0, 7, 12)}[tipo]]


def bajo(x, corte):
    """Paso bajo suave, en frecuencia."""
    f = np.fft.rfft(x)
    w = np.fft.rfftfreq(len(x), 1 / HZ)
    return np.fft.irfft(f / (1 + (w / corte) ** 2), len(x))


def alto(x, corte):
    return x - bajo(x, corte)


def cae(n, seg):
    return np.exp(-np.arange(n) / HZ / seg)


def entra(x, ms=4):
    """Principio y final sin chasquido."""
    k = min(len(x) // 2, int(HZ * ms / 1000))
    x = x.copy()
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    return x


# Instrumentos: (nota, segundos) -> onda ---------------------------------------------------------------

def cuerda(nota, seg, brillo=0.5, aguante=0.996):
    """Cuerda pulsada (Karplus-Strong), por vueltas enteras."""
    p, n = max(2, int(round(HZ / hz(nota)))), int(HZ * seg)
    v = AZAR.uniform(-1, 1, p)
    v = v * brillo + np.roll(v, 1) * (1 - brillo)
    r = []
    for _ in range(n // p + 1):
        r.append(v)
        v = aguante * 0.5 * (v + np.roll(v, 1))
    return entra(np.concatenate(r)[:n])


def piano(nota, seg):
    n = int(HZ * seg)
    t, f = np.arange(n) / HZ, hz(nota)
    x = sum(a * np.sin(2 * np.pi * f * k * t * (1 + 0.0003 * k * k)) * cae(n, d) for k, a, d in ((1, 1, 0.9), (2, 0.5, 0.6), (3, 0.25, 0.4), (4, 0.14, 0.25), (6, 0.06, 0.12)) if f * k < HZ / 2.2)
    return entra(x, 3)


def electrico(nota, seg):
    """Piano eléctrico: una onda que modula a otra."""
    n = int(HZ * seg)
    t, f = np.arange(n) / HZ, hz(nota)
    return entra(np.sin(2 * np.pi * f * t + 1.4 * cae(n, 0.25) * np.sin(2 * np.pi * f * t)) * cae(n, 0.9) * (1 + 0.12 * np.sin(2 * np.pi * 5 * t)), 4)


def sierra(nota, seg, corte=2200, desafina=0.004):
    n = int(HZ * seg)
    t = np.arange(n) / HZ
    x = sum(sum(np.sin(2 * np.pi * hz(nota) * d * k * t) / k for k in range(1, 14) if hz(nota) * k < HZ / 2.3) for d in (1 - desafina, 1 + desafina))
    return entra(bajo(x, corte), 8)


def pulso(nota, seg, corte=3000):
    n = int(HZ * seg)
    t = np.arange(n) / HZ
    vibra = 0.12 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 4, 0, 1)
    x = sum(np.sin(k * (2 * np.pi * hz(nota) * t + vibra)) / k for k in range(1, 12, 2) if hz(nota) * k < HZ / 2.3)
    return entra(bajo(x, corte), 10)


def grave(nota, seg):
    n = int(HZ * seg)
    t = np.arange(n) / HZ
    return entra((np.sin(2 * np.pi * hz(nota) * t) + 0.35 * np.sin(4 * np.pi * hz(nota) * t) + 0.12 * np.sin(6 * np.pi * hz(nota) * t)) * cae(n, 0.8), 6)


def bombo():
    n = int(HZ * 0.28)
    t = np.arange(n) / HZ
    return entra(np.sin(2 * np.pi * (48 * t + 110 * 0.03 * (1 - np.exp(-t / 0.03)))) * cae(n, 0.09), 2)


def caja():
    n = int(HZ * 0.2)
    t = np.arange(n) / HZ
    return entra(alto(AZAR.uniform(-1, 1, n), 1200) * cae(n, 0.055) + 0.5 * np.sin(2 * np.pi * 190 * t) * cae(n, 0.04), 1)


def plato(seg=0.05):
    n = int(HZ * max(0.06, seg * 3))
    return entra(alto(AZAR.uniform(-1, 1, n), 7000) * cae(n, seg), 1)


# Mezcla ----------------------------------------------------------------------------------------------

class Tema:
    def __init__(self, ppm, compases, tiempos=4):
        self.pulso, self.tiempos = 60 / ppm, tiempos
        self.n = int(round(HZ * self.pulso * tiempos * compases))
        self.x = np.zeros(self.n)

    def pon(self, compas, tiempo, onda, vol):
        """Suma un sonido. Lo que pasa del final sigue por el principio."""
        i = int(round((compas * self.tiempos + tiempo) * self.pulso * HZ)) % self.n
        while len(onda):
            k = min(len(onda), self.n - i)
            self.x[i:i + k] += onda[:k] * vol
            onda, i = onda[k:], 0

    def melodia(self, inicio, notas, toca, vol):
        """notas: (nota o None, tiempos)…"""
        t = 0
        for nota, dura in notas:
            if nota:
                self.pon(inicio + t // self.tiempos, t % self.tiempos, toca(nota, dura * self.pulso * 0.95), vol)
            t += dura


def viejas():
    """Balada de los cincuenta: tresillos de piano sobre do, la menor, fa y sol."""
    t, vueltas = Tema(76, 8), [(48, "M"), (45, "m"), (41, "M"), (43, "7")]
    for c in range(8):
        raiz, tipo = vueltas[c % 4]
        for i in range(12):
            for n in acorde(raiz + 12, tipo)[:3]:
                t.pon(c, i / 3, piano(n, 0.5), 0.10 if i % 3 else 0.15)
        for b, n in ((0, raiz), (1.5, raiz), (2, raiz + 7), (3, raiz + 4 if tipo != "m" else raiz + 3)):
            t.pon(c, b, grave(n - 12, 0.7), 0.4)
        for b in range(4):
            t.pon(c, b, bombo() if b % 2 == 0 else caja(), 0.32 if b % 2 == 0 else 0.16)
            t.pon(c, b + 2 / 3, plato(), 0.06)
    t.melodia(0, [(76, 1.5), (74, .5), (72, 2), (72, 1), (69, 1), (72, 2), (69, 1), (72, 1), (77, 2), (74, 3), (None, 1),
                  (79, 1.5), (76, .5), (72, 2), (76, 1), (72, 1), (69, 2), (77, 1), (76, 1), (74, 1), (72, 1), (71, 2), (74, 2)], lambda n, s: pulso(n, s, 1600), 0.13)
    return t.x


def pop():
    """Pop de los ochenta con sintetizador."""
    t, vueltas = Tema(112, 16), [(53, "M"), (55, "M"), (52, "m"), (57, "m")]
    for c in range(16):
        raiz, tipo = vueltas[c % 4]
        for n in acorde(raiz, tipo):
            t.pon(c, 0, sierra(n, t.pulso * 3.9, 1100), 0.045)
        for i in range(8):
            t.pon(c, i / 2, grave(raiz - 12 - (12 if raiz > 54 else 0) + 12 * (i % 2), 0.24), 0.32)
            t.pon(c, i / 2 + 0.25, electrico(acorde(raiz + 12, tipo)[i % 3], 0.4), 0.09)
            t.pon(c, i / 2, plato(), 0.07)
        for b in range(4):
            t.pon(c, b, bombo() if b % 2 == 0 else caja(), 0.42 if b % 2 == 0 else 0.26)
    frase = [(72, 1), (74, .5), (76, 1.5), (74, 1), (74, 1), (71, .5), (67, 2.5), (71, 1), (72, .5), (74, 1.5), (71, 1), (72, 1.5), (69, 2.5)]
    alta = [(77, 1), (76, .5), (72, 1.5), (76, 1), (79, 1), (77, .5), (74, 2.5), (76, 1), (74, .5), (71, 1.5), (74, 1), (72, 4)]
    for c, f in ((0, frase), (4, frase), (8, alta), (12, alta)):
        t.melodia(c, f, pulso, 0.12)
    return t.x


def rock():
    """Rock de guitarras: quintas con distorsión."""
    t, g = Tema(128, 16), Tema(128, 16)
    vueltas = [(40, 40, 43, 45), (40, 40, 38, 45), (45, 45, 43, 40), (47, 45, 43, 38)]
    for c in range(16):
        raiz = vueltas[c // 4 % 4][c % 4]
        for i in range(8):
            largo = 0.5 if i in (3, 7) else 0.2
            for n in acorde(raiz, "5"):
                g.pon(c, i / 2, cuerda(n, largo, 0.8, 0.997), 0.5)
            t.pon(c, i / 2, grave(raiz - 12 if raiz > 40 else raiz, 0.22), 0.25)
            t.pon(c, i / 2, plato(0.03 if i % 4 else 0.12), 0.09)
        for b, s, v in ((0, bombo(), .5), (1, caja(), .34), (2, bombo(), .5), (2.5, bombo(), .4), (3, caja(), .34)):
            t.pon(c, b, s, v)
    solo = [(64, .5), (67, .5), (69, 1), (67, .5), (69, .5), (71, 1), (74, 1.5), (71, .5), (69, 2), (67, 1), (69, .5), (67, .5), (64, 2), (62, .5), (64, .5), (67, 1), (64, 2)]
    g.melodia(8, solo, lambda n, s: cuerda(n, s, 0.9, 0.9985), 0.7)
    g.melodia(12, [(n and n + (0 if i % 5 else 5), d) for i, (n, d) in enumerate(solo)], lambda n, s: cuerda(n, s, 0.9, 0.9985), 0.7)
    return t.x + bajo(np.tanh(g.x * 3), 3200) * 0.3


def country():
    """Country: bajo alterno y guitarra punteada."""
    t = Tema(108, 16)
    vueltas = [(43, "M")] * 2 + [(48, "M"), (43, "M"), (43, "M"), (50, "7"), (43, "M"), (50, "7")]
    for c in range(16):
        raiz, tipo = vueltas[c % 8]
        ac = acorde(raiz + 12, tipo)
        t.pon(c, 0, cuerda(raiz - (12 if raiz > 47 else 0), 0.6, 0.3), 0.55)
        t.pon(c, 2, cuerda(raiz - 5 - (12 if raiz > 52 else 0), 0.6, 0.3), 0.5)
        for b in (1, 3):
            for k, n in enumerate(ac):
                t.pon(c, b + k * 0.02, cuerda(n, 0.35, 0.6), 0.2)
        for i in range(8):
            t.pon(c, i / 2, caja(), 0.09 if i % 2 else 0.04)
            t.pon(c, i / 2 + 0.25, plato(0.02), 0.035)
            if c >= 8:
                t.pon(c, i / 2 + 0.25, cuerda(ac[(i * 2) % len(ac)] + 12, 0.5, 0.8), 0.2)
    frase = [(71, 1), (74, .5), (71, .5), (67, 1), (69, 1), (71, 1), (67, 3), (76, 1), (74, .5), (72, .5), (76, 2), (74, 1), (71, 3),
             (71, 1), (74, .5), (71, .5), (67, 1), (71, 1), (69, 1), (72, 1), (69, 2), (67, 1), (71, 1), (74, 2), (72, 1), (69, 1), (66, 2)]
    t.melodia(0, frase, lambda n, s: cuerda(n, s + 0.4, 0.7, 0.998), 0.42)
    t.melodia(8, frase, lambda n, s: cuerda(n, s + 0.4, 0.7, 0.998), 0.36)
    return t.x


def soul():
    """Soul: piano eléctrico, bajo con síncopa y viento suave."""
    t, vueltas = Tema(92, 12), [(50, "m7"), (55, "7"), (48, "M7"), (45, "m7")]
    for c in range(12):
        raiz, tipo = vueltas[c % 4]
        for b, v in ((0, .11), (1.5, .08), (2.75, .08)):
            for n in acorde(raiz + 12, tipo):
                t.pon(c, b, electrico(n, 0.9), v)
        for b, d in ((0, 0), (0.75, 0), (1.5, 7), (2, 12), (2.75, 10), (3.5, 7)):
            t.pon(c, b, grave(raiz - 12 + d - (0 if raiz < 52 else 12), 0.35), 0.38)
        for b, s, v in ((0, bombo(), .45), (1, caja(), .24), (1.75, bombo(), .3), (2.5, bombo(), .38), (3, caja(), .24)):
            t.pon(c, b, s, v)
        for i in range(8):
            t.pon(c, i / 2 + (0.08 if i % 2 else 0), plato(), 0.06)
    frase = [(None, 1), (77, .5), (76, .5), (74, 1.5), (72, .5), (74, 3), (None, 1), (76, .5), (79, 1), (76, .5), (74, 1), (72, 1), (69, 3), (None, 1)]
    for c in (0, 4, 8):
        t.melodia(c, frase, lambda n, s: pulso(n, s, 1300), 0.12)
    return t.x


def baile():
    """Eurodance: bombo a negras y acordes de sierra."""
    t, vueltas = Tema(128, 16), [(45, "m"), (41, "M"), (48, "M"), (43, "M")]
    for c in range(16):
        raiz, tipo = vueltas[c % 4]
        for b in range(4):
            t.pon(c, b, bombo(), 0.55)
            t.pon(c, b + 0.5, plato(0.07), 0.13)
            t.pon(c, b + 0.5, grave(raiz - 12, 0.2), 0.42)
            t.pon(c, b + 0.75, grave(raiz - 12, 0.12), 0.28)
            if b % 2:
                t.pon(c, b, caja(), 0.2)
        for b in (0, 0.75, 1.5, 2.5, 3.25):
            for n in acorde(raiz + 12, tipo):
                t.pon(c, b, sierra(n, 0.17, 2600, 0.007), 0.06)
        if c >= 8:
            for i in range(16):
                t.pon(c, i / 4, pulso(acorde(raiz + 24, tipo)[(i * 2) % 3] + (12 if i % 8 == 6 else 0), 0.1), 0.07)
    frase = [(76, .75), (76, .75), (74, .5), (72, 1), (74, 1), (72, .75), (72, .75), (69, .5), (72, 2), (76, .75), (76, .75), (79, .5), (76, 1), (74, 1), (74, .75), (71, .75), (74, .5), (71, 2)]
    for c in (0, 4, 8, 12):
        t.melodia(c, frase, pulso, 0.12)
    return t.x


def clasica():
    """Preludio en do mayor, BWV 846, primeros once compases."""
    compases = [(60, 64, 67, 72, 76), (60, 62, 69, 74, 77), (59, 62, 67, 74, 77), (60, 64, 67, 72, 76), (60, 64, 69, 76, 81), (60, 62, 66, 69, 74),
                (59, 62, 67, 74, 79), (59, 60, 64, 67, 72), (57, 60, 64, 67, 72), (50, 57, 62, 66, 72), (55, 59, 62, 67, 71)]
    t = Tema(66, len(compases))
    for c, notas in enumerate(compases):
        for mitad in (0, 2):
            for i, k in enumerate((0, 1, 2, 3, 4, 2, 3, 4)):
                t.pon(c, mitad + i / 4, piano(notas[k], 1.9 if k < 2 else 0.9), 0.24 if i == 0 else 0.17)
    return t.x


def recreativa():
    """Una partida: disparos, saltos y monedas sobre un bajo de chip."""
    t = Tema(150, 8)
    chip = lambda n, s: entra(np.sign(np.sin(2 * np.pi * hz(n) * np.arange(int(HZ * s)) / HZ)) * cae(int(HZ * s), s), 2)
    for c in range(8):
        for i in range(8):
            t.pon(c, i / 2, chip((40, 43, 45, 38)[c // 2] + 12 * (i % 2), 0.12), 0.1)
        for b in AZAR.choice(np.arange(0, 4, 0.5), 3, replace=False):
            n = int(HZ * 0.16)
            s = np.arange(n) / HZ
            baja = entra(np.sign(np.sin(2 * np.pi * (1500 * s - 3800 * s * s))) * cae(n, 0.08), 2)
            sube = entra(np.sign(np.sin(2 * np.pi * (300 * s + 1900 * s * s))) * cae(n, 0.1), 2)
            t.pon(c, b, baja if AZAR.random() < 0.6 else sube, 0.09)
        if c % 4 == 3:
            t.pon(c, 3, chip(83, 0.07), 0.12)
            t.pon(c, 3.2, chip(88, 0.3), 0.12)
            t.pon(c, 1, bajo(AZAR.uniform(-1, 1, int(HZ * 0.4)), 900) * cae(int(HZ * 0.4), 0.12), 0.5)
    return bajo(t.x, 4500)


TEMAS = {f.__name__: f for f in (viejas, pop, rock, country, soul, baile, clasica, recreativa)}


def guardar(nombre, x):
    x = x - x.mean()
    # Mismo volumen percibido en todos: se iguala la media y se redondean los picos.
    x = np.tanh(x * (0.14 / np.sqrt(np.mean(x * x))) * 1.1) * 0.92
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "s.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(HZ)
            w.writeframes((x * 32000).astype("<i2").tobytes())
        orden = ["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                 "-c:a", "libvorbis", "-q:a", "2", str(SALIDA / f"ln_{nombre}.ogg")]
        if subprocess.run(orden).returncode:
            sys.exit(f"ffmpeg no pudo crear {nombre}")
    return len(x) / HZ


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, hacer in TEMAS.items():
        print(f"{nombre}: {guardar(nombre, hacer()):.1f} s")


if __name__ == "__main__":
    main()
