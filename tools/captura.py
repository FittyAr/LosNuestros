#!/usr/bin/env python3
"""Dibuja el panel en un PNG con datos de ejemplo, sin abrir el juego (requiere Pillow).

  python3 tools/captura.py salida.png [equipo|ordenes|inventario|base [estado|gente|cocina|reservas|lugares|obras|peligro|radio|comida]|busqueda [anadir|fuera]|ajustes [medidor|panel|gente|base…]|rol|hostil|tregua|calma|radio|mios|pestana|existencias|elegir|comunidad|formacion|aprenden|vecinos|conjuntos|diario|mudanza|relevo|obras|construir|marcar [guardia|muro|obra…]|avisos [barra]|fantasmas|camara]

Es una aproximación: sirve para revisar la composición, no la letra ni las texturas de NeatUI.
"""
import subprocess, sys, tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import ln

letra = ImageFont.truetype(str(next(Path("/usr/share/fonts").rglob("NotoSans-Regular.ttf"))), 14)
W, H = 1920, 1080


def main():
    salida, pagina = sys.argv[1], sys.argv[2:4]
    with tempfile.TemporaryDirectory() as tmp:
        trazos = Path(tmp) / "trazos.tsv"
        subprocess.run([sys.executable, str(ln.ROOT / "tests/run.py"), str(trazos), *pagina], check=True)
        lineas = [l.split("\t") for l in trazos.read_text(encoding="utf-8", errors="replace").splitlines()]
    img = Image.new("RGBA", (W, H), (74, 82, 66, 255))
    recortes, limites = [(0, 0, W, H)], None
    for t, *v in lineas:
        if t == "suelta":
            recortes.pop()
            continue
        x, y, w, h = (float(n or 0) for n in v[:4])
        if t == "recorta":
            a = recortes[-1]
            recortes.append((max(a[0], x), max(a[1], y), min(a[2], x + w), min(a[3], y + h)))
            continue
        r, g, b, a = (float(n) for n in v[4:8])
        color = tuple(round(255 * min(1, c)) for c in (r, g, b, a))
        capa = Image.new("RGBA", (W, H))
        d = ImageDraw.Draw(capa)
        if t == "nueve":
            limites = limites or (x - 20, y - 20, x + w + 20, y + h + 20)
            d.rounded_rectangle((x, y, x + w - 1, y + h - 1), 6, fill=color)
        elif t == "caja" and w > 0:
            d.rectangle((x, y, x + w - 1, y + h - 1), fill=color)
        elif t == "texto":
            d.text((x, y), v[8], font=letra, fill=color)
        elif t == "imagen" and "LosNuestros" in v[8]:
            ic = Image.open(ln.MOD / v[8]).resize((round(w), round(h)), Image.LANCZOS)
            tinte = Image.new("RGBA", ic.size, color)
            tinte.putalpha(ic.getchannel("A").point(lambda p: round(p * min(1, a))))
            capa.paste(tinte, (round(x), round(y)))
        c = tuple(round(n) for n in recortes[-1])
        if c[2] > c[0] and c[3] > c[1]:
            img.alpha_composite(capa.crop(c), c[:2])
    img.crop(tuple(round(n) for n in limites)).convert("RGB").save(salida)


if __name__ == "__main__":
    main()
