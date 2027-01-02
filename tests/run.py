#!/usr/bin/env python3
"""Todas las pruebas: metadatos, textos, iconos, arquitectura y Lua 5.1."""
import json, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import ln as L

errores = []


def pide(ok, que):
    if not ok:
        errores.append(que)


def lee(p):
    return p.read_text(encoding="utf-8")


def sin_repetir(pares):
    claves = [k for k, _ in pares]
    pide(len(claves) == len(set(claves)), f"claves repetidas: {[k for k in claves if claves.count(k) > 1][:3]}")
    return dict(pares)


# Metadatos y versiones
info = dict(l.split("=", 1) for l in lee(L.MOD / "mod.info").splitlines() if "=" in l)
version = info["modversion"]
deps = L.dependencias()
pide(info["id"] == L.MOD_ID, "mod.info: id incorrecto")
pide(re.fullmatch(r"\d+\.\d+\.\d+", version), "mod.info: la versión debe ser X.Y.Z")
pide(f'LN.VERSION = "{version}"' in lee(L.LUA / "shared/LosNuestros/LN_Nucleo.lua"), "LN.VERSION no coincide con mod.info")
primera = re.search(r"(?m)^## \[?(\d+\.\d+\.\d+)", lee(ROOT / "CHANGELOG.md"))
pide(primera and primera[1] == version, "CHANGELOG.md no empieza por la versión de mod.info")
pide(set(info["require"].split(",")) == {"\\" + i for i, d in deps.items() if d["obligatorio"]}, "mod.info: require no coincide con LN_Dependencias.lua")
for i in deps:
    pide("\\" + i in info["loadModAfter"].split(","), f"mod.info: falta {i} en loadModAfter")
pide("\\Bandits2" in info.get("incompatible", ""), "mod.info: falta la incompatibilidad con Bandits2")
pide(any((L.MOD.parent / "common").iterdir()), "common/ vacía: git y Steam la perderían")
png = (L.ITEM / "preview.png").read_bytes()
pide(len(png) < 1024000 and png[16:24] in (b"\0\0\1\0" * 2, b"\0\0\2\0" * 2), "preview.png: debe medir 256 o 512 px y pesar menos de 1 MB")
for f in (info["poster"], info["icon"]):
    pide((L.MOD / f).is_file(), f"falta {f}")

ficha = lee(L.ITEM / "workshop.txt")
texto_ficha = "\n".join(l[12:] for l in ficha.splitlines() if l.startswith("description="))
pide(all(re.search(rf"(?m)^{k}=.+", ficha) for k in ("version", "title", "tags", "visibility")), "workshop.txt: falta un campo")
pide(len(texto_ficha.encode()) < 7900, "workshop.txt: Steam admite 8000 bytes de descripción")
pide(all(texto_ficha.count(f"[{t}]") == texto_ficha.count(f"[/{t}]") for t in ("h1", "h2", "b", "list")), "workshop.txt: etiqueta sin cerrar")

# Asignar sin «local» crea una variable global que ven todos los mods: casi siempre es un resto de otra versión del código.
if shutil.which("luac5.1"):
    for f in L.LUA.rglob("*.lua"):
        lista = subprocess.run(["luac5.1", "-l", "-p", str(f)], capture_output=True, text=True).stdout
        for v in set(re.findall(r"SETGLOBAL.*; (\w+)", lista)) - {"LN"}:
            pide(False, f"{f.name}: asigna la variable global {v}")

# Textos
textos = {}
for f in (L.TR / "ES").glob("*.json"):
    datos = json.loads(lee(f), object_pairs_hook=sin_repetir)
    textos.update(datos)
    for lang in L.COPIAS:
        copia = L.TR / lang / f.name
        pide(copia.is_file() and copia.read_bytes() == f.read_bytes(), f"{lang}/{f.name} no está al día: ejecuta tools/ln.py build")
REGIONAL = re.compile(r"\b(coge[rs]?|vosotros|vuestr[oa]s?|vos|ordenador|tenés|podés)\b", re.I)
for k, v in textos.items():
    pide(v.strip() and "\ufffd" not in v and not REGIONAL.search(v), f"texto por revisar: {k} = {v!r}")
    # El juego formatea los textos con huecos: un porcentaje suelto escribe una excepción en su registro.
    pide(not re.search(r"%\d", v) or not re.search(r"%(?![\d%])", v.replace("%%", "")), f"texto con un % suelto, escribe %%: {k} = {v!r}")

# Código
lua = {f: lee(f) for f in sorted(L.LUA.rglob("*.lua"))}
nombres = [f.name for f in lua]
pide(len(nombres) == len(set(nombres)), f"archivos con el mismo nombre, require solo cargaría uno: {sorted({n for n in nombres if nombres.count(n) > 1})}")
todo = "\n".join(lua.values())
sin_comentarios = lambda s: "\n".join(re.sub(r"--.*", "", l) for l in s.splitlines())
for f, s in lua.items():
    codigo = sin_comentarios(s)
    for n, linea in enumerate(codigo.splitlines(), 1):
        pide(linea.isascii(), f"{f.name}:{n}: carácter no ASCII fuera de un comentario")
    # La interfaz solo habla por LN.Canal: es lo que permitiría un multijugador.
    if "client" in f.parts:
        pide(not re.search(r"LastOnesStanding|FactionWar|LN\.(Puente|Ordenes|Estado|Comunidad|Tregua|Encuentros|Salidas|Busqueda|Base|Misiones|Viajes)\b|ModData|LN\.Config\.(fijar|restablecer)", codigo), f"{f.name}: la interfaz toca la lógica directamente")
        # Todo lo que añadimos a los menús lleva icono: LN_Menu.lua se lo pone. El desplegable de las radios no es un menú y no los admite.
        pide(f.name in ("LN_Menu.lua", "LN_CanalBase.lua") or ":addOption(" not in codigo, f"{f.name}: opción de menú sin icono; usa LN.UI.Menu.opcion")
    elif not f.name.startswith("LN_Puente") and f.name not in ("LN_Dependencias.lua", "LN_Contrato.lua"):
        pide(not re.search("LastOnesStanding|FactionWar", codigo), f"{f.name}: solo LN_Puente*.lua puede tocar los mods base")

ordenes = re.findall(r'\{ id = "(\w+)", seccion = "(\w+)"', lua[L.LUA / "shared/LosNuestros/LN_Catalogo.lua"])
secciones = re.findall(r'\{ id = "(\w+)", icono = "(\w+)" \}', lua[L.LUA / "shared/LosNuestros/LN_Catalogo.lua"])
pide(len(ordenes) > 40 and len(secciones) == 9, "no se pudo leer el catálogo")
for o, s in ordenes:
    pide(s in dict(secciones), f"orden {o}: sección {s} desconocida")
    for p in ("Orden_", "Ayuda_"):
        pide(f"IGUI_LosNuestros_{p}{o}" in textos, f"orden {o}: falta el texto {p}")

tratos = re.findall(r'(?m)^    \{ id = "(\w+)", en = \{(.*)\},$', lua[L.LUA / "shared/LosNuestros/LN_Tratos.lua"])
pide(len(tratos) > 25, "no se pudo leer LN_Tratos.lua")
for t, resto in tratos:
    for p in () if "orden = " in resto else ("Trato_", "TratoAyuda_"):
        pide(f"IGUI_LosNuestros_{p}{t}" in textos, f"trato {t}: falta el texto {p}")
logica = "\n".join(sin_comentarios(s) for f, s in lua.items() if "server" in f.parts)
encuentros = sin_comentarios(lua[L.LUA / "server/LosNuestros/LN_Encuentros.lua"])
impide = encuentros[encuentros.index("local IMPIDE"):encuentros.index("local function posibilidad")]
for m in set(re.findall(r'motivo = "(\w+)"', logica)) | set(re.findall(r'return "(\w+)"', impide)):
    pide(f"IGUI_LosNuestros_Motivo_{m}" in textos, f"falta el texto Motivo_{m}")
for a in set(re.findall(r'"(\w+)"', " ".join(re.findall(r'return (?:true|LN\.Tregua\.\w+\(.*?\)), (.*)', encuentros)))):
    pide(f"IGUI_LosNuestros_TratoAviso_{a}" in textos, f"falta el texto TratoAviso_{a}")
base = sin_comentarios(lua[L.LUA / "server/LosNuestros/LN_Base.lua"])
for m in re.findall(r'return nil, "(\w+)"', base) + ["saldran"]:
    pide(f"IGUI_LosNuestros_Reserva_{m}" in textos, f"falta el texto Reserva_{m}")
for v in set(re.findall(r'"(Voz_\w+)"', logica)):
    pide(v == "Voz_" or f"IGUI_LosNuestros_{v}" in textos, f"falta el texto {v}")
for v in re.findall(r'voz\(t\.portavoz, (.*?)\)', logica):
    for k in re.findall(r'"(\w+)"', v):
        pide(all(f"IGUI_LosNuestros_Voz_{k}_{n}" in textos for n in (1, 2, 3)), f"faltan las frases Voz_{k}")

# Iconos: todo lo que se dibuja tiene el suyo y no sobra ninguno.
config = lua[L.LUA / "shared/LosNuestros/LN_Config.lua"]
catalogo = lua[L.LUA / "shared/LosNuestros/LN_Catalogo.lua"]
propios = dict(re.findall(r'\{ id = "(\w+)", seccion = [^\n]*?icono = "(\w+)"', catalogo))
usados = {propios.get(o, o) for o, _ in ordenes} | {i for _, i in secciones} | set(re.findall(r'icono = "(\w+)"', config))
usados |= {(re.search(r'(?:icono|orden) = "(\w+)"', r) or [None, t])[1] for t, r in tratos}
categorias = re.findall(r'\{ id = "(\w+)", icono = "(\w+)", (?:fijo|clases|etiqueta)', lua[L.LUA / "shared/LosNuestros/LN_Categorias.lua"])
pide(len(categorias) > 12, "no se pudo leer LN_Categorias.lua")
usados |= {i for _, i in categorias}
for c, _ in categorias:
    for p in ("Categoria_", "CategoriaAyuda_"):
        pide(f"IGUI_LosNuestros_{p}{c}" in textos, f"categoría {c}: falta el texto {p}")
interfaz = "\n".join(sin_comentarios(s) for f, s in lua.items() if "client" in f.parts)
hay = {f.stem for f in (L.MOD / "media/ui/LosNuestros").glob("*.png")}
pide(usados <= hay, f"faltan iconos: {sorted(usados - hay)}")
vigilancia = sin_comentarios(lua[L.LUA / "server/LosNuestros/LN_Vigilancia.lua"])
vigilancia += sin_comentarios(lua[L.LUA / "server/LosNuestros/LN_PuenteCombate.lua"])
usados |= {i for i in hay if f'"{i}"' in interfaz + vigilancia}
pide(hay <= usados, f"iconos sin uso: {sorted(hay - usados)}")
for nombre in re.findall(r'(?:dibujarIcono|medidor)\(\w+, "(\w+)"|crearBoton\("(\w+)"|icono = "(\w+)"', interfaz):
    pide(next(filter(None, nombre)) in hay, f"icono inexistente: {nombre}")
for a, b in re.findall(r'(?:pon|necesidad)\("(\w+)"|return "(sin\w+)"', vigilancia):
    pide((a or b) in hay, f"icono de estado inexistente: {a or b}")
for c in re.findall(r'\{ id = "(\w+)" \}', lua[L.LUA / "shared/LosNuestros/LN_Conductas.lua"]):
    pide("conducta" + c in dict(ordenes), f"conducta {c}: falta su orden en el catálogo")

# Sonidos: cada uno declarado con su archivo, y ningún archivo de más
def sonidos_de(mod, archivo):
    s = dict(re.findall(r"sound (\w+)\s*\{(.*?)\n    \}", lee(mod / "media/scripts" / archivo), re.S))
    usa = {r.strip() for cuerpo in s.values() for r in re.findall(r"file = ([^,]+),", cuerpo)}
    son = {str(f.relative_to(mod)) for f in (mod / "media/sound").glob("*.ogg")}
    pide(usa == son, f"{archivo}: sonidos sin archivo o archivos sin uso: {sorted(usa ^ son)}")
    return s
propios = sonidos_de(L.MOD, "ln_sonidos.txt")
discos = lua[L.LUA / "shared/LosNuestros/LN_Discos.lua"]
generos = re.findall(r'"(\w+)"', re.search(r"Discos\.MUSICA = \{(.*?)\}", discos)[1])
pide({f"LN_Musica_{g}" for g in [*generos, "viejas"]} | {"LN_Recreativa"} == set(propios), "ln_sonidos.txt no cubre los géneros de LN_Discos.lua")

# El juego da formato a los textos de sandbox: un % suelto deja un error en su registro.
for k, v in textos.items():
    pide(not k.startswith("Sandbox_") or "%" not in v, f"% suelto en {k}")

# Sandbox: igual que LN_Config.lua
sandbox = lee(L.MOD / "media/sandbox-options.txt")
decl = {m[1]: m[2] for m in re.finditer(r"option LosNuestros\.(\w+)\s*\{(.*?)\}", sandbox, re.S)}
filas = re.findall(r'\{ id = "(\w+)", tipo = "(\w+)",(.*?)\}', config)
pide(set(decl) == {f[0] for f in filas}, "sandbox-options.txt y LN_Config.lua no declaran lo mismo")
for i, tipo, resto in filas:
    d = decl.get(i, "")
    valor = lambda k, t: (re.search(rf"\b{k} = (\w+)", t) or [None, None])[1]
    pide(valor("type", d) == tipo and valor("default", d) == valor("defecto", resto), f"sandbox {i}: tipo o valor por defecto distinto")
    pide((valor("min", d), valor("max", d), valor("numValues", d)) == (valor("min", resto), valor("max", resto), valor("opciones", resto)), f"sandbox {i}: límites distintos")
    claves = [f"Sandbox_LosNuestros_{i}", f"Sandbox_LosNuestros_{i}_tooltip"]
    claves += [f"Sandbox_LosNuestros_{i}_option{n}" for n in range(1, int(valor("opciones", resto) or 0) + 1)]
    for k in claves:
        pide(k in textos, f"falta el texto {k}")

# El mod de carros, que va en el mismo artículo
C = L.CARROS
info_c = dict(l.split("=", 1) for l in lee(C / "mod.info").splitlines() if "=" in l)
nucleo_c = lee(C / "media/lua/shared/LosNuestrosCarros/LNC_Nucleo.lua")
pide(info_c["id"] == L.CARROS_ID and info_c["require"] == "\\UnifiedCarts", "carros: id o require incorrectos")
pide(f'LNC.VERSION = "{info_c["modversion"]}"' in nucleo_c, "LNC.VERSION no coincide con su mod.info")
pide(deps[L.CARROS_ID]["probado"] == info_c["modversion"], "LN_Dependencias.lua: la versión probada de los carros no es la suya")
pide(any((C.parent / "common").iterdir()), "carros: common/ vacía")
for f in (info_c["poster"], info_c["icon"]):
    pide((C / f).is_file(), f"carros: falta {f}")
textos_c = {}
for f in (C / "media/lua/shared/Translate/ES").glob("*.json"):
    textos_c.update(json.loads(lee(f), object_pairs_hook=sin_repetir))
    for lang in L.COPIAS:
        copia = f.parent.parent / lang / f.name
        pide(copia.is_file() and copia.read_bytes() == f.read_bytes(), f"carros: {lang}/{f.name} no está al día: ejecuta tools/ln.py build")
for k, v in textos_c.items():
    pide(v.strip() and not REGIONAL.search(v), f"texto por revisar: {k} = {v!r}")
decl_c = {m[1]: m[2] for m in re.finditer(r"option LosNuestrosCarros\.(\w+)\s*\{(.*?)\}", lee(C / "media/sandbox-options.txt"), re.S)}
defecto_c = dict(re.findall(r"(\w+) = (\w+)", re.search(r"local DEFECTO = \{(.*?)\}", nucleo_c)[1]))
pide({k: re.search(r"default = (\w+)", d)[1] for k, d in decl_c.items()} == defecto_c, "carros: sandbox-options.txt y LNC.DEFECTO no declaran lo mismo")
for i in decl_c:
    for k in (f"Sandbox_LosNuestrosCarros_{i}", f"Sandbox_LosNuestrosCarros_{i}_tooltip"):
        pide(k in textos_c, f"falta el texto {k}")
lua_c = {f: lee(f) for f in sorted((C / "media/lua").rglob("*.lua"))}
sonidos = sonidos_de(C, "lnc_sonidos.txt")
for f, s in lua_c.items():
    codigo = sin_comentarios(s)
    pide(codigo.isascii(), f"{f.name}: carácter no ASCII fuera de un comentario")
    for n in re.findall(r'"(LNC_\w+)"', codigo):
        pide(n in sonidos, f"{f.name}: sonido {n} sin declarar")
# Solo su puente habla con los carros
for f, s in lua.items():
    pide(f.name == "LN_PuenteCarros.lua" or not re.search(r"\bLNC\b|UnifiedCarts\.", sin_comentarios(s)), f"{f.name}: solo LN_PuenteCarros.lua puede tocar los carros")

# Lua
motor = shutil.which("lua5.1") or shutil.which("luajit")
pide(motor, "falta lua5.1")
if motor:
    with ThreadPoolExecutor(4) as varios:
        compila = lambda f: subprocess.run([motor, "-e", f"assert(loadfile([[{f}]]))"], capture_output=True, text=True)
        for r in varios.map(compila, [*lua, *lua_c]):
            pide(r.returncode == 0, r.stderr.strip())
    with tempfile.TemporaryDirectory() as tmp:
        tabla = Path(tmp) / "textos.lua"
        cadena = lambda s: '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
        tabla.write_text("return {\n" + "".join(f"[{cadena(k)}]={cadena(v)},\n" for k, v in textos.items()) + "}", encoding="utf-8")
        args = [motor, str(ROOT / "tests/prueba.lua"), str(L.LUA), str(tabla), str(ROOT / "tests")]
        try:  # Con Steam se usa la lista real de NeatUI; en GitHub Actions, una simulada.
            neat = L.carpeta_mod(deps["NeatUI_Framework"]["taller"], "NeatUI_Framework")
            if neat:
                args.append(str(neat / "media/lua/client/neatui_framework"))
        except SystemExit:
            pass
        if len(sys.argv) > 1:  # tools/captura.py: archivo de trazos y página
            args += ([""] if len(args) == 5 else []) + sys.argv[1:]
        # La prueba de todos los planos es la más larga: va en tres procesos a la vez, cada uno con una parte de los acabados.
        partes = [1] if len(sys.argv) > 1 else [1, 2, 3]
        en_marcha = [subprocess.Popen([motor, "-e", f"PARTE={n}", *args[1:]], stdout=None if n == 1 else subprocess.PIPE, text=True) for n in partes]
        for n, p in zip(partes, en_marcha):
            salida = p.communicate()[0] or ""
            if p.returncode:
                print(salida, end="")
            pide(p.returncode == 0, "fallaron las pruebas de Lua")

print("\n".join(errores) or "Todo correcto")
sys.exit(1 if errores else 0)
