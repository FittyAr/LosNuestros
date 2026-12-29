#!/usr/bin/env python3
"""Publica workshop/ en Steam Workshop con la sesión abierta del cliente de Steam (Linux).

Sin --confirmar solo ensaya: conecta y muestra lo que enviaría. Envía lo mismo que el
menú Workshop del juego. STEAM_API indica otra ruta de libsteam_api.so.
"""
import argparse, ctypes as C, os, subprocess, sys, time
from pathlib import Path

import ln as L

APP = 108600
SHEET = L.ITEM / "workshop.txt"
VISIBILITY = {"public": 0, "friendsOnly": 1, "private": 2, "unlisted": 3}


class Created(C.Structure):  # CreateItemResult_t
    _layout_, _pack_, _fields_, ID = "ms", 4, [("result", C.c_int), ("item", C.c_uint64), ("legal", C.c_bool)], 3403


class Submitted(C.Structure):  # SubmitItemUpdateResult_t
    _layout_, _pack_, _fields_, ID = "ms", 4, [("result", C.c_int), ("legal", C.c_bool), ("item", C.c_uint64)], 3404


class Linked(C.Structure):  # AddUGCDependencyResult_t
    _layout_, _pack_, _fields_, ID = "ms", 4, [("result", C.c_int), ("item", C.c_uint64), ("child", C.c_uint64)], 3412


class Strings(C.Structure):  # SteamParamStringArray_t
    _layout_, _pack_, _fields_ = "ms", 4, [("items", C.POINTER(C.c_char_p)), ("count", C.c_int32)]


def read_sheet():
    d = {"id": "", "description": []}
    for line in SHEET.read_text(encoding="utf-8").splitlines():
        k, _, v = line.partition("=")
        d["description"].append(v) if k == "description" else d.update({k: v})
    d["description"] = "\n".join(d["description"])
    return d


class Steam:
    def __init__(self):
        lib = os.environ.get("STEAM_API") or next(iter(L.workshop_dir().parents[2].glob("common/*/libsteam_api.so")), None)
        if not lib:
            sys.exit("No encuentro libsteam_api.so de 64 bits; indica su ruta en STEAM_API")
        os.environ.update(SteamAppId=str(APP), SteamGameId=str(APP))
        self.api = C.CDLL(str(lib))
        err = C.create_string_buffer(1024)
        if self.fn("SteamAPI_InitFlat", C.c_int, C.c_char_p)(err):
            sys.exit("Steam no responde: " + err.value.decode(errors="replace"))
        self.ugc = self.fn("SteamAPI_SteamUGC_v021", C.c_void_p)()
        self.utils = self.fn("SteamAPI_SteamUtils_v011", C.c_void_p)()
        user = self.fn("SteamAPI_SteamUser_v023", C.c_void_p)()
        if not self.fn("SteamAPI_ISteamUser_BLoggedOn", C.c_bool, C.c_void_p)(user):
            sys.exit("Steam no tiene la sesión iniciada")
        if self.fn("SteamAPI_ISteamUtils_GetAppID", C.c_uint32, C.c_void_p)(self.utils) != APP:
            sys.exit("Steam no reconoce la aplicación")

    def fn(self, name, res, *args):
        f = getattr(self.api, name)
        f.restype, f.argtypes = res, args
        return f

    def call(self, name, *typed):
        """Llama a un método de ISteamUGC; typed son pares (tipo, valor)."""
        types = [t for t, _ in typed]
        return self.fn("SteamAPI_ISteamUGC_" + name, self.returns.get(name, C.c_bool), C.c_void_p, *types)(
            self.ugc, *[v for _, v in typed])

    returns = dict.fromkeys(("CreateItem", "StartItemUpdate", "SubmitItemUpdate", "AddDependency"), C.c_uint64)

    def wait(self, call, kind, seconds=180):
        failed, out, end = C.c_bool(), kind(), time.time() + seconds
        done = self.fn("SteamAPI_ISteamUtils_IsAPICallCompleted", C.c_bool, C.c_void_p, C.c_uint64, C.POINTER(C.c_bool))
        get = self.fn("SteamAPI_ISteamUtils_GetAPICallResult", C.c_bool, C.c_void_p, C.c_uint64, C.c_void_p,
                      C.c_int, C.c_int, C.POINTER(C.c_bool))
        while not done(self.utils, call, C.byref(failed)):
            if time.time() > end:
                sys.exit(f"{kind.__name__}: sin respuesta; comprueba Steam antes de repetir")
            self.fn("SteamAPI_RunCallbacks", None)()
            time.sleep(0.1)
        if not get(self.utils, call, C.byref(out), C.sizeof(out), kind.ID, C.byref(failed)) or failed.value:
            sys.exit(f"{kind.__name__}: Steam devolvió un fallo")
        return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--confirmar", action="store_true", help="publica de verdad")
    ap.add_argument("--nota", default="", help="notas del cambio")
    a = ap.parse_args()
    d = read_sheet()
    vis, tags = VISIBILITY[d["visibility"]], d["tags"].split(";")
    if subprocess.run([sys.executable, str(L.ROOT / "tests/run.py")], stdout=subprocess.DEVNULL).returncode:
        sys.exit("Las pruebas fallan: no publico")
    steam = Steam()
    print(f"{d['title']} | {d['id'] or 'artículo nuevo'} | {d['visibility']} | {tags}")
    if not a.confirmar:
        return print("Ensayo correcto: no se ha enviado nada")

    if not d["id"]:
        r = steam.wait(steam.call("CreateItem", (C.c_uint32, APP), (C.c_int, 0)), Created)
        if r.result != 1:
            sys.exit(f"Steam no creó el artículo (EResult {r.result})")
        d["id"] = str(r.item)
        # Se guarda antes de seguir: repetir tras un fallo no debe crear otro artículo.
        SHEET.write_text(SHEET.read_text(encoding="utf-8").replace("version=1\n", f"version=1\nid={r.item}\n", 1), encoding="utf-8")
        print("Creado", r.item)

    text = f"{d['description']}\n\nWorkshop ID: {d['id']}\n" + "\n".join(f"Mod ID: {m}" for m in L.MODS)
    arr = (C.c_char_p * len(tags))(*[t.encode() for t in tags])
    h = steam.call("StartItemUpdate", (C.c_uint32, APP), (C.c_uint64, int(d["id"])))
    H = (C.c_uint64, h)
    for name, *args in (("SetItemTitle", (C.c_char_p, d["title"].encode())),
                        ("SetItemDescription", (C.c_char_p, text.encode())),
                        ("SetItemVisibility", (C.c_int, vis)),
                        ("SetItemTags", (C.POINTER(Strings), C.byref(Strings(arr, len(tags)))), (C.c_bool, False)),
                        ("SetItemContent", (C.c_char_p, str(L.ITEM / "Contents").encode())),
                        ("SetItemPreview", (C.c_char_p, str(L.ITEM / "preview.png").encode()))):
        if not steam.call(name, H, *args):
            sys.exit(f"{name}: Steam rechazó el valor")
    r = steam.wait(steam.call("SubmitItemUpdate", H, (C.c_char_p, a.nota.encode())), Submitted, 480)
    if r.result != 1:
        sys.exit(f"Steam no aceptó el envío (EResult {r.result})")
    for m in L.dependencias().values():  # EResult 29: ya estaba enlazado
        if m["obligatorio"] and m["taller"]:
            k = steam.wait(steam.call("AddDependency", (C.c_uint64, int(d["id"])), (C.c_uint64, int(m["taller"]))), Linked)
            print("Elemento requerido", m["taller"], "OK" if k.result in (1, 29) else f"EResult {k.result}")
    if r.legal:
        print("Falta aceptar el acuerdo del Workshop: https://steamcommunity.com/sharedfiles/workshoplegalagreement")
    print("Publicado https://steamcommunity.com/sharedfiles/filedetails/?id=" + d["id"])


if __name__ == "__main__":
    main()
