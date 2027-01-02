#!/usr/bin/env python3
"""Herramienta de mantenimiento de Los Nuestros.

  build      copia los textos en español a los idiomas aún sin traducir
  contrato   comprueba que los mods base instalados conservan lo que usamos
  novedades  dice qué cambió en los mods base desde la última revisión y qué arreglos nuestros sobran
             (--notas: también lo que publicaron; --detalle: cada función; --visto: da la revisión por hecha)
  install    copia el mod a la carpeta Zomboid/Workshop para probarlo

Solo usa la biblioteca estándar.
"""
import argparse, os, re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ITEM = ROOT / "workshop"
MOD_ID = "LosNuestros"
MOD = ITEM / "Contents/mods" / MOD_ID / "42.23"
LUA = MOD / "media/lua"
TR = LUA / "shared/Translate"
# El mod de carros va en el mismo artículo y funciona también sin el principal.
CARROS_ID = "LosNuestrosCarros"
CARROS = ITEM / "Contents/mods" / CARROS_ID / "42.23"
MODS = {MOD_ID: MOD, CARROS_ID: CARROS}
GAME = "108600"
# EN es el idioma de reserva del juego. Hasta que haya traducciones, lleva el español:
# mejor eso que mostrar claves.
COPIAS = ("EN",)
# Mods con contrato propio: tabla global -> (id, nombre corto que le dan en su código).
OPCIONALES = {"FactionWar": ("KnoxDominion", "FW"), "RiotAftermath": ("RiotAftermath", "RA"),
              "UnifiedCarts": ("UnifiedCarts", "UC"), "AttachmentsUI": ("AttachmentsUI", "BA"), "Gunsmith": ("Gunsmith1993", "G")}
# Mods de los que solo se aprovecha algo si están. No salen en LN_Dependencias: una versión rara suya no debe parar el mod.
APARTE = {"AttachmentsUI": dict(taller="3816324722", nombre="Attachments UI", minimo="", probado="1.0.11", obligatorio=False),
          "Gunsmith1993": dict(taller="3813655486", nombre="Gunsmith: The 1993 Arsenal", minimo="", probado="28 Dec 2026", obligatorio=False)}


def steam_libraries():
    roots = [Path.home() / ".local/share/Steam", Path.home() / ".steam/steam", Path("C:/Program Files (x86)/Steam")]
    found = []
    for r in roots:
        vdf = r / "steamapps/libraryfolders.vdf"
        if vdf.is_file():
            found += [Path(p.replace("\\\\", "/")) for p in re.findall(r'"path"\s+"([^"]+)"', vdf.read_text(errors="replace"))]
    return list(dict.fromkeys(found))


def workshop_dir():
    if os.environ.get("PZ_WORKSHOP"):
        return Path(os.environ["PZ_WORKSHOP"])
    for lib in steam_libraries():
        d = lib / "steamapps/workshop/content" / GAME
        if d.is_dir() and any(d.iterdir()):
            return d
    sys.exit("No encuentro el contenido del Workshop. Define PZ_WORKSHOP.")


def user_dir():
    if os.environ.get("PZ_USER_DIR"):
        return Path(os.environ["PZ_USER_DIR"])
    cands = [Path.home() / "Zomboid"]
    cands += [l / f"steamapps/compatdata/{GAME}/pfx/drive_c/users/steamuser/Zomboid" for l in steam_libraries()]
    cands = [c for c in cands if (c / "console.txt").is_file()]
    if not cands:
        sys.exit("No encuentro la carpeta Zomboid. Define PZ_USER_DIR.")
    return max(cands, key=lambda c: (c / "console.txt").stat().st_mtime)


def dependencias():
    """Lee LN_Dependencias.lua: {id: taller, minimo, obligatorio}. Sin taller: viene en el mismo artículo."""
    texto = (LUA / "shared/LosNuestros/LN_Dependencias.lua").read_text(encoding="utf-8")
    fila = r'\{ id = "([^"]+)", taller = "(\d*)", nombre = "([^"]+)", minimo = "([^"]+)", probado = "([^"]+)", obligatorio = (true|false)'
    return {m[1]: dict(taller=m[2], nombre=m[3], minimo=m[4], probado=m[5], obligatorio=m[6] == "true") for m in re.finditer(fila, texto)}


def carpeta_mod(taller, mod_id):
    """Carpeta de versión del mod original, buscada por id."""
    for info in sorted((workshop_dir() / taller / "mods").glob("*/42*/mod.info"), reverse=True):
        if re.search(rf"(?m)^id=\s*{re.escape(mod_id)}\s*$", info.read_text(encoding="utf-8", errors="replace")):
            return info.parent
    return None


def rutas_contrato():
    texto = (LUA / "shared/LosNuestros/LN_Contrato.lua").read_text(encoding="utf-8")
    cuerpo = texto[texto.index("LN.CONTRATO"):]
    carros = (CARROS / "media/lua/shared/LosNuestrosCarros/LNC_Nucleo.lua").read_text(encoding="utf-8")
    cuerpo += re.search(r"LNC\.CONTRATO = \{.*?\n\}", carros, re.S)[0]
    return sorted(set(re.findall(r'"([A-Za-z.]+)"', cuerpo)))


def definida(ruta, codigo):
    """¿Algún archivo define LastOnesStanding.<ruta>? Resuelve los alias locales de cada archivo."""
    raiz = next((r for r in OPCIONALES if ruta.startswith(r + ".")), "LastOnesStanding")
    *tabla, funcion = ruta.removeprefix(raiz + ".").split(".")
    for texto in codigo:
        if funcion not in texto:
            continue
        alias = {raiz, OPCIONALES[raiz][1] if raiz in OPCIONALES else "LOS"}
        for paso in tabla:
            nuevos = set()
            for a in alias:
                nuevos.add(f"{a}.{paso}")
                nuevos.update(re.findall(rf"(?m)^\s*{re.escape(a)}\.{paso}\s*=\s*([A-Za-z_]\w*)\s*$", texto))
                nuevos.update(re.findall(rf"(?m)^\s*{re.escape(a)}\.{paso}\s*=\s*{re.escape(a)}\.{paso}\s+or\s+([A-Za-z_]\w*)", texto))
                nuevos.update(re.findall(rf"(?m)^\s*local\s+(\w+)\s*=\s*{re.escape(a)}\.{paso}\b", texto))
            alias = nuevos
        for a in alias:
            e = re.escape(a)
            if re.search(rf"(?m)^\s*function\s+{e}\.{funcion}\s*\(|^\s*{e}\.{funcion}\s*(?:=\s*\S|,[^=\n]*=)", texto):
                return True
    return False


def cmd_build():
    for mod in MODS.values():
        tr = mod / "media/lua/shared/Translate"
        for origen in sorted((tr / "ES").glob("*.json")):
            for lang in COPIAS:
                (tr / lang).mkdir(parents=True, exist_ok=True)
                shutil.copyfile(origen, tr / lang / origen.name)
    print("Textos copiados a", ", ".join(COPIAS))


def cmd_contrato():
    codigo, instalados = [], set()
    for mod_id, d in {**dependencias(), **APARTE}.items():
        if not d["taller"]:
            continue
        carpeta = carpeta_mod(d["taller"], mod_id)
        if not carpeta:
            print(f"[{'!!' if d['obligatorio'] else '--'}] {d['nombre']}: no instalado")
            continue
        version = re.search(r"(?m)^modversion=(.*)$", (carpeta / "mod.info").read_text(encoding="utf-8", errors="replace"))
        print(f"[OK] {d['nombre']}: {version[1].strip() if version else '?'} (probado {d['probado']})")
        if mod_id.startswith("LastOnesStanding") or mod_id in [o[0] for o in OPCIONALES.values()]:
            instalados.add(mod_id)
            codigo += [f.read_text(encoding="utf-8", errors="replace") for f in (carpeta / "media/lua").rglob("*.lua")]
    rutas = [r for r in rutas_contrato() if r.split(".")[0] not in OPCIONALES or OPCIONALES[r.split(".")[0]][0] in instalados]
    faltan = [r for r in rutas if not definida(r, codigo)]
    for r in faltan:
        print(f"[!!] Falta {r}")
    import aridad
    print(f"{len(rutas) - len(faltan)} de {len(rutas)} funciones encontradas")
    cortas = aridad.cortas(codigo, {f.name: f.read_text(encoding="utf-8") for f in LUA.rglob("*.lua")})
    for c in cortas:
        print(f"[!!] {c}")
    return bool(faltan or cortas)


def cmd_novedades(op):
    import novedades
    mods = {i: (d["nombre"], d["taller"], carpeta_mod(d["taller"], i)) for i, d in {**dependencias(), **APARTE}.items() if d["taller"]}
    novedades.revisar({i: m for i, m in mods.items() if m[2]}, rutas_contrato(), op.notas, op.detalle, op.visto)


def juego_abierto():
    """El juego lee la lista de archivos al arrancar: cambiarlos entonces mezcla dos versiones."""
    for p in Path("/proc").glob("[0-9]*/cmdline"):
        try:
            if re.search(rb"ProjectZomboid(64|32)?(\.exe)?\0", p.read_bytes()):
                return True
        except OSError:
            pass
    return False


def cmd_install():
    if juego_abierto():
        sys.exit("Project Zomboid está abierto: ciérralo antes de instalar")
    destino = user_dir() / "Workshop" / MOD_ID
    contenido = destino / "Contents"
    if contenido.exists():
        # Solo se reemplaza lo que instaló esta herramienta.
        dentro = {p.name for p in (contenido / "mods").iterdir()} if (contenido / "mods").is_dir() else set()
        if MOD_ID not in dentro or not dentro <= set(MODS):
            sys.exit(f"{contenido} contiene otra cosa; no la toco")
        shutil.rmtree(contenido)
    destino.mkdir(parents=True, exist_ok=True)
    shutil.copytree(ITEM / "Contents", contenido)
    for f in ("workshop.txt", "preview.png"):
        if (ITEM / f).is_file():
            shutil.copyfile(ITEM / f, destino / f)
    print("Instalado en", destino)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("orden", choices=["build", "contrato", "novedades", "install"])
    for o in ("notas", "detalle", "visto"):
        ap.add_argument("--" + o, action="store_true")
    op = ap.parse_args()
    sys.exit((cmd_novedades(op) if op.orden == "novedades" else globals()["cmd_" + op.orden]()) or 0)
