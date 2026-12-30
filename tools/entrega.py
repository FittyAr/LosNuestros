"""Cierra una versión: número, notas, pruebas, commit, etiqueta, push e instalación.

    python3 tools/entrega.py X.Y.Z notas.md "resumen para el commit y la hoja de ruta"

Si algo falla, no hay commit. Con el juego abierto publica en GitHub pero no instala.
"""
import datetime, re, subprocess, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
MOD = R / "workshop/Contents/mods/LosNuestros/42.23"
AUTOR = ["-c", "user.name=FittyAr", "-c", "user.email=10284757+FittyAr@users.noreply.github.com"]


def cambia(f, patron, nuevo):
    s, n = re.subn(patron, lambda _: nuevo, f.read_text(encoding="utf-8"), count=1)
    assert n == 1, (f, patron)
    f.write_text(s, encoding="utf-8")


def corre(*orden, **k):
    r = subprocess.run(orden, cwd=R, capture_output=True, text=True, **k)
    if r.returncode:
        sys.exit("\n".join((r.stdout + r.stderr).splitlines()[-25:]))
    return r.stdout.strip()


v, notas, resumen = sys.argv[1], Path(sys.argv[2]).read_text(encoding="utf-8").strip(), sys.argv[3]
if f"modversion={v}\n" not in (MOD / "mod.info").read_text(encoding="utf-8"):
    cambia(MOD / "mod.info", r"modversion=\S+", f"modversion={v}")
    cambia(MOD / "media/lua/shared/LosNuestros/LN_Nucleo.lua", r'LN\.VERSION = "[^"]+"', f'LN.VERSION = "{v}"')
    cambia(R / "README.md", r"\*\*Versión [\d.]+\*\*", f"**Versión {v}.**")
    cambia(R / "CHANGELOG.md", r"\n## ", f"\n## {v} ({datetime.date.today()})\n\n{notas}\n\n## ")
    cambia(R / "CLAUDE.md", r"\| [\w.]+ \| Otros idiomas \|", f"| {v} | {resumen} |\n| Después | Otros idiomas |")
py = sys.executable
corre(py, "tools/ln.py", "build")
pruebas = subprocess.Popen([py, "tests/run.py"], cwd=R, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
print(corre(py, "tools/ln.py", "contrato").splitlines()[-1])
salida = pruebas.communicate()[0].splitlines()
print("\n".join(salida[-2:]))
if pruebas.returncode:
    sys.exit("\n".join(x for x in salida if "FALLA" in x))
corre("git", "add", "-A")
corre("git", *AUTOR, "commit", "-q", "-F", "-", input=f"{resumen} ({v})\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\n")
corre("git", "tag", f"v{v}")
corre("git", "push", "-q", "origin", "main", f"v{v}")
print(corre("git", "log", "--oneline", "-1"))
r = subprocess.run([py, "tools/ln.py", "install"], cwd=R, capture_output=True, text=True)
print((r.stdout + r.stderr).strip().splitlines()[-1])
