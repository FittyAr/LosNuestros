"""Qué ha cambiado en los mods base desde la última revisión, y a qué nos afecta.

El número de versión no basta: Enhanced publica varias veces al día sin tocarlo. Aquí se compara el código, función
a función, con la copia de la última revisión. Las copias quedan fuera del repositorio, en ~/.local/share/losnuestros.

tools/arreglos.json lista lo que rodeamos de otros mods: "senal" es el código que delata el defecto. Si ya no está,
seguramente lo corrigieron y el arreglo sobra: dos soluciones superpuestas se estorban.
"""
import datetime, html, json, re, shutil, urllib.request
from pathlib import Path

VISTOS = Path.home() / ".local/share/losnuestros/vistos"
ARREGLOS = Path(__file__).with_name("arreglos.json")
INICIO = re.compile(r"^(\s*)(?:local\s+)?function\s+([\w.:]+)\s*\(|^(\s*)(?:local\s+)?([\w.:]+)\s*=\s*function\s*\(")


def funciones(texto):
    """{ nombre: cuerpo } de un archivo de Lua. El final es el primer `end` con la misma sangría."""
    t, lineas = {}, texto.splitlines()
    for i, l in enumerate(lineas):
        m = INICIO.match(l)
        if not m:
            continue
        sangria, nombre = (m[1], m[2]) if m[2] else (m[3], m[4])
        fin = i
        if not re.search(r"\bend\b\s*[,)]?\s*$", l):
            fin = next((j for j in range(i + 1, len(lineas)) if re.match(rf"{sangria}end\b", lineas[j])), i)
        cuerpo = "\n".join(x.split("--")[0].strip() for x in lineas[i:fin + 1])
        t[nombre.replace(":", ".")] = t.get(nombre.replace(":", "."), "") + cuerpo
    return t


def leer(carpeta):
    base = carpeta / "media/lua"
    return {str(f.relative_to(base)): f.read_text(encoding="utf-8", errors="replace") for f in sorted(base.rglob("*.lua"))}


def notas(taller, desde):
    """Notas públicas del Workshop posteriores a una fecha."""
    url = f"https://steamcommunity.com/sharedfiles/filedetails/changelog/{taller}?l=english"
    try:
        with urllib.request.urlopen(url, timeout=20) as r:
            pagina = r.read().decode("utf-8", "replace")
    except OSError as e:
        return [f"(no se pudieron leer las notas: {e})"]
    t = []
    for m in re.finditer(r'<p id="(\d{9,})">(.*?)</p>', pagina, re.S):
        if int(m[1]) > desde:
            texto = html.unescape(re.sub(r"<[^>]+>", "", re.sub(r"<br\s*/?>|</li>|</div>", "\n", m[2])))
            fecha = datetime.datetime.fromtimestamp(int(m[1])).strftime("%d/%m %H:%M")
            t.append(f"· {fecha}\n" + "\n".join("    " + x.strip() for x in texto.splitlines() if x.strip()))
    return t


def publicada(taller, carpeta):
    """Fecha de publicación de la versión instalada, según Steam."""
    acf = carpeta.parents[5] / "appworkshop_108600.acf"
    m = re.search(rf'"{taller}"\s*\{{[^}}]*?"timeupdated"\s*"(\d+)"', acf.read_text(errors="replace")) if acf.is_file() else None
    return int(m[1]) if m else int(datetime.datetime.now().timestamp())


def comparar(antes, ahora):
    a, b = {}, {}
    for origen, destino in ((antes, a), (ahora, b)):
        for fichero, texto in origen.items():
            for nombre, cuerpo in funciones(texto).items():
                destino[(Path(fichero).stem, nombre)] = cuerpo
    return ([k for k in b if k not in a], [k for k in a if k not in b], [k for k in b if k in a and a[k] != b[k]])


def usadas(claves, rutas):
    """De esas funciones, las que usamos nosotros. Se compara por el final: cada archivo le da su nombre corto a la tabla."""
    finales = {}
    for r in rutas:
        finales.setdefault(r.split(".")[-1], []).append(r)
    t = set()
    for fichero, nombre in claves:
        partes = nombre.split(".")
        for r in finales.get(partes[-1], []) if len(partes) > 1 else []:
            tabla = r.split(".")[-2] if "." in r else ""
            # Tabla con su nombre, o el archivo que se llama como ella.
            if partes[-2] == tabla or tabla and tabla.lower() in fichero.lower():
                t.add(r)
    return sorted(t)


def revisar(mods, rutas, con_notas=False, detalle=False, visto=False):
    """mods: { id: (nombre, taller, carpeta) }. True si hay algo que mirar."""
    hay, codigo = False, {}
    for mod, (nombre, taller, carpeta) in mods.items():
        ahora, copia = leer(carpeta), VISTOS / mod
        codigo[mod] = "\n".join(ahora.values())
        info = copia / "info.json"
        if not info.is_file():
            print(f"[--] {nombre}: sin revisión anterior")
            hay, leidas = True, publicada(taller, carpeta)
        else:
            guardado = json.loads(info.read_text())
            desde, leidas = guardado["fecha"], guardado["publicada"]
            antes = leer(copia)
            if antes == ahora:
                print(f"[OK] {nombre}: sin cambios desde {datetime.datetime.fromtimestamp(desde):%d/%m/%Y %H:%M}")
            else:
                hay = True
                nuevas, fuera, distintas = comparar(antes, ahora)
                cambian = sorted(f for f in set(antes) | set(ahora) if antes.get(f) != ahora.get(f))
                print(f"[!!] {nombre}: {len(cambian)} archivos; funciones: {len(nuevas)} nuevas, {len(distintas)} cambiadas, {len(fuera)} quitadas")
                for titulo, lista in (("usamos y cambiaron", distintas), ("usamos y ya no están", fuera)):
                    u = usadas(lista, rutas)
                    if u:
                        print(f"     {titulo}: {', '.join(u)}")
                if set(ahora) - set(antes):
                    print(f"     archivos nuevos: {', '.join(sorted(set(ahora) - set(antes)))}")
                if detalle:
                    for titulo, lista in (("nuevas", nuevas), ("cambiadas", distintas), ("quitadas", fuera)):
                        for f, n in sorted(lista):
                            print(f"       {titulo[:-1]}: {f} · {n}")
        if con_notas:
            for n in notas(taller, leidas):
                print(n)
        if visto:
            if copia.exists():
                shutil.rmtree(copia)
            for f, texto in ahora.items():
                destino = copia / "media/lua" / f
                destino.parent.mkdir(parents=True, exist_ok=True)
                destino.write_text(texto, encoding="utf-8")
            info.write_text(json.dumps({"fecha": int(datetime.datetime.now().timestamp()), "publicada": publicada(taller, carpeta)}))
    for a in json.loads(ARREGLOS.read_text(encoding="utf-8")):
        if a["mod"] in codigo and not re.search(a["senal"], codigo[a["mod"]]):
            hay = True
            print(f"[??] Puede sobrar {a['donde']}: {a['porque']}")
    if visto:
        print("Revisión guardada en", VISTOS)
    return hay
