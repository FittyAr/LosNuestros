#!/usr/bin/env python3
"""Genera los iconos, el póster y la vista previa (requiere Pillow y fontTools).

Los iconos salen de Material Design Icons (Apache 2.0), incluida en cualquier Nerd Font.
ICON_FONT indica otra ruta. art/iconos.json dice qué glifo usa cada icono del mod.
Si existe art/poster.png se usa como ilustración; si no, se dibuja un póster sencillo.
"""
import json, os, sys
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

import ln

ART = ln.ROOT / "art"
UI = ln.MOD / "media/ui/LosNuestros"
LADO = 64
VERDE, FONDO = (150, 196, 112), (24, 27, 23)


def fuente():
    if os.environ.get("ICON_FONT"):
        return os.environ["ICON_FONT"]
    for f in sorted(Path("/usr/share/fonts").rglob("*NerdFontPropo-Regular.ttf")):
        return str(f)
    sys.exit("No encuentro una Nerd Font. Define ICON_FONT.")


def glifos(ruta):
    return {n.removeprefix("md-"): c for c, n in TTFont(ruta).getBestCmap().items() if 0xF0000 <= c < 0xF2000}


def dibujar(ruta, codigo, lado, color):
    """El glifo centrado y ajustado al cuadro, con suavizado."""
    grande = lado * 4
    letra = ImageFont.truetype(ruta, grande)
    tapa = Image.new("L", (grande * 3, grande * 3))
    ImageDraw.Draw(tapa).text((grande, grande), chr(codigo), font=letra, fill=255)
    tapa = tapa.crop(tapa.getbbox())
    margen = lado - max(4, lado // 10)
    k = margen / max(tapa.size)
    tapa = tapa.resize((max(1, round(tapa.width * k)), max(1, round(tapa.height * k))), Image.LANCZOS)
    alfa = Image.new("L", (lado, lado))
    alfa.paste(tapa, ((lado - tapa.width) // 2, (lado - tapa.height) // 2))
    img = Image.new("RGBA", (lado, lado), color + (0,))
    img.putalpha(alfa)
    return img


def texto(img, y, s, tam, color, negrita=True):
    ruta = next(Path("/usr/share/fonts").rglob("NotoSans-Bold.ttf" if negrita else "NotoSans-Regular.ttf"))
    letra = ImageFont.truetype(str(ruta), tam)
    d = ImageDraw.Draw(img)
    d.text(((img.width - d.textlength(s, font=letra)) / 2, y), s, font=letra, fill=color)


def poster(ruta, g):
    propio = ART / "poster.png"
    if propio.is_file():
        return Image.open(propio).convert("RGB").resize((512, 512), Image.LANCZOS)
    img = Image.new("RGB", (512, 512), FONDO)
    grupo = dibujar(ruta, g["account_group"], 260, VERDE)
    img.paste(grupo, (126, 60), grupo)
    texto(img, 318, "LOS NUESTROS", 58, (235, 236, 230))
    for i, n in enumerate(("home", "magnify", "radio_handheld", "sword_cross")):
        ic = dibujar(ruta, g[n], 44, (150, 154, 144))
        img.paste(ic, (128 + i * 71, 424), ic)
    return img


def main():
    ruta = fuente()
    g = glifos(ruta)
    UI.mkdir(parents=True, exist_ok=True)
    iconos = json.loads((ART / "iconos.json").read_text(encoding="utf-8"))
    for nombre, glifo in iconos.items():
        if glifo not in g:
            sys.exit(f"{nombre}: la fuente no trae {glifo}")
        # Blancos: el juego los tiñe al dibujarlos.
        dibujar(ruta, g[glifo], LADO, (255, 255, 255)).save(UI / f"{nombre}.png", optimize=True)
    for viejo in UI.glob("*.png"):
        if viejo.stem not in iconos:
            viejo.unlink()
    p = poster(ruta, g)
    p.save(ln.MOD / "poster.png", optimize=True)
    p.save(ln.ITEM / "preview.png", optimize=True)
    icono = Image.new("RGB", (64, 64), FONDO)
    cara = dibujar(ruta, g["account_group"], 56, VERDE)
    icono.paste(cara, (4, 4), cara)
    icono.save(ln.MOD / "icon.png", optimize=True)
    # El mod de carros: mismo estilo, con su carro.
    p = Image.new("RGB", (512, 512), FONDO)
    carro = dibujar(ruta, g["cart"], 250, VERDE)
    p.paste(carro, (131, 60), carro)
    texto(p, 318, "LOS NUESTROS", 50, (235, 236, 230))
    texto(p, 388, "Carros", 44, VERDE)
    p.save(ln.CARROS / "poster.png", optimize=True)
    icono = Image.new("RGB", (64, 64), FONDO)
    carro = dibujar(ruta, g["cart"], 52, VERDE)
    icono.paste(carro, (6, 6), carro)
    icono.save(ln.CARROS / "icon.png", optimize=True)
    print(f"{len(iconos)} iconos, póster e icono generados")


if __name__ == "__main__":
    main()
