"""Busca llamadas nuestras a LOS y Enhanced con argumentos de menos.

El contrato solo dice que la función existe. Aquí se compara cuántos argumentos le damos con los que declara, y se
avisa si uno de los que faltan se usa en su código en una cuenta o como tabla sin comprobar antes que haya llegado.
"""
import collections
import re


def definiciones(textos):
    defs = collections.defaultdict(list)
    for s in textos:
        alias = {m[2]: m[1] for m in re.finditer(r"(?:LOS|LastOnesStanding)\.(\w+)\s*=\s*(\w+)\s*\n", s)}
        for m in re.finditer(r"function ((?:\w+\.)+)(\w+)\(([^)]*)\)", s):
            tabla = m[1].rstrip(".")
            pide = [p.strip() for p in m[3].split(",") if p.strip()]
            if "..." not in pide:
                defs[alias.get(tabla, tabla.split(".")[-1]), m[2]].append((pide, s[m.end():].split("\nend")[0][:3000]))
    return defs


def argumentos(s, i):
    """Los de la llamada cuyo paréntesis se abre justo antes de i."""
    hondo, cita, uno, todos = 1, None, "", []
    while i < len(s):
        c = s[i]
        if cita:
            cita = None if c == cita else cita
        elif c in "\"'":
            cita = c
        elif c in "({[":
            hondo += 1
        elif c in ")}]":
            hondo -= 1
            if not hondo:
                break
        elif c == "," and hondo == 1:
            todos.append(uno.strip())
            uno, i = "", i + 1
            continue
        uno += c
        i += 1
    return todos + [uno.strip()] if uno.strip() or todos else []


def cortas(ajenos, nuestros):
    """ajenos: textos de los otros mods. nuestros: {nombre: texto}. Devuelve una frase por cada llamada sospechosa."""
    defs, avisos = definiciones(ajenos), []
    for nombre, s in sorted(nuestros.items()):
        for m in re.finditer(r"(?:\bL|los\(\)|LastOnesStanding|\bA)\.(?:Auto\.)?(\w+)\.(\w+)\(", s):
            dados = argumentos(s, m.end())
            # Con "..." o una llamada al final no se sabe cuántos son.
            if dados and (dados[-1] == "..." or dados[-1].endswith(")")):
                continue
            for pide, cuerpo in defs.get((m[1], m[2]), ()):
                for p in pide[len(dados):]:
                    usado = re.search(rf"(?<![\w.]){p}\s*(?:[-+*/<>]|\.\w|:|\[)", cuerpo)
                    mirado = re.search(rf"if (?:not )?{p}\b|\b{p} (?:and|or|==|~=)|\b{p} = {p}\b", cuerpo)
                    if usado and not mirado:
                        avisos.append(f"{nombre}:{s[:m.start()].count(chr(10)) + 1}: a {m[1]}.{m[2]} le falta «{p}»")
    return avisos
