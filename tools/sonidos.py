#!/usr/bin/env python3
"""Genera los sonidos de las ruedas del mod de carros (requiere ffmpeg).

Son sintéticos y siempre salen iguales: ruido filtrado para el rodar y golpes metálicos para el traqueteo.
Cada uno dura algo más que el intervalo con el que se repiten, para que se unan sin cortes.
"""
import array, math, random, subprocess, sys, tempfile, wave
from pathlib import Path

import ln

HZ, DURA, FUNDIDO = 44100, 0.80, 0.10
SALIDA = ln.CARROS / "media/sound"


def filtrar(x, corte):
    """Paso bajo de un polo."""
    k, y, r = 1 - math.exp(-2 * math.pi * corte / HZ), 0.0, []
    for v in x:
        y += k * (v - y)
        r.append(y)
    return r


def normal(x, pico):
    m = max(abs(v) for v in x) or 1
    return [v * pico / m for v in x]


def rodar(azar, corte, temblor):
    n = int(HZ * DURA)
    grave = filtrar(filtrar([azar.uniform(-1, 1) for _ in range(n)], corte), corte)
    fase, vueltas = azar.uniform(0, 6.28), azar.uniform(7, 11)
    return normal([v * (1 - temblor + temblor * math.sin(2 * math.pi * vueltas * i / HZ + fase)) for i, v in enumerate(grave)], 1)


def golpes(azar, cuantos):
    n = int(HZ * DURA)
    r = [0.0] * n
    for k in range(cuantos):
        desde = int(n * (k + azar.uniform(0.1, 0.9)) / cuantos)
        base, fuerza = azar.uniform(900, 1500), azar.uniform(0.4, 1)
        # Parciales que no son múltiplos unos de otros: es lo que hace que suene a metal.
        partes = [(base * m, azar.uniform(0.3, 1), azar.uniform(18, 60)) for m in (1, 1.53, 2.31, 3.17, 4.42)]
        for i in range(desde, min(n, desde + int(HZ * 0.12))):
            t = (i - desde) / HZ
            r[i] += fuerza * sum(a * math.exp(-c * t) * math.sin(2 * math.pi * f * t) for f, a, c in partes)
    return normal(r, 1)


def guardar(nombre, x):
    f = int(HZ * FUNDIDO)
    x = [v * min(1, i / f, (len(x) - 1 - i) / f) for i, v in enumerate(x)]
    datos = array.array("h", (int(v * 32000) for v in normal(x, 0.85)))
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "s.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(HZ)
            w.writeframes(datos.tobytes())
        orden = ["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                 "-c:a", "libvorbis", "-q:a", "4", str(SALIDA / f"{nombre}.ogg")]
        if subprocess.run(orden).returncode:
            sys.exit(f"ffmpeg no pudo crear {nombre}")


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for i in (1, 2, 3):
        azar = random.Random(i)
        guardar(f"lnc_rodar_{i}", rodar(azar, 420, 0.35))
        fondo, metal = rodar(azar, 900, 0.5), golpes(azar, 7)
        guardar(f"lnc_traquetear_{i}", [0.55 * a + 0.6 * b for a, b in zip(fondo, metal)])
    print("Seis sonidos generados")


if __name__ == "__main__":
    main()
