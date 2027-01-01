-- Horario de cada persona: 24 casillas, una por hora. Se elige qué pintar y se pulsa la casilla; con Mayús se
-- pinta hasta la última pulsada. Es la misma tabla que la pestaña «Horario» de Enhanced.

require "LosNuestros/LN_Filas"

local Tema = LN.Tema
local C = Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasHorario = Filas

local BLOQUES = {
    { letra = "a", icono = "turnolibre", color = C.apagado }, { letra = "w", icono = "oficio", color = C.bien }, { letra = "r", icono = "relajarse", color = C.regular },
    { letra = "e", icono = "ejercicio", color = C.mal }, { letra = "s", icono = "duerme", color = C.radio }, { letra = "g", icono = "puesto", color = C.texto },
}
local PREAJUSTES = { { letra = "default", icono = "quitar" }, { letra = "day", icono = "turnodia" }, { letra = "pt", icono = "ejercicio" }, { letra = "night", icono = "turnonoche" }, { letra = "watch", icono = "puesto" } }
local COLOR = {}
for _, b in ipairs(BLOQUES) do COLOR[b.letra] = b.color end

local pincel, ultima = "w", nil
local DIA = {}
local PARTE = 0.3 -- Ancho del nombre; el resto son las horas.

local function zona(ancho)
    local x = math.floor(ancho * PARTE)
    return x, (ancho - x - Tema.margen) / 24
end

--- La hora que hay en esa posición de la fila, o nil.
function Filas.horaEn(x, ancho)
    local desde, lado = zona(ancho)
    local h = math.floor((x - desde) / lado)
    return h >= 0 and h < 24 and h or nil
end

local function dibujar(f, d, encima)
    local x, y = Comun.base(f, d, encima)
    local desde, lado = zona(f.width)
    Tema.texto(f, d.nombre, x, y, desde - x - Tema.margen, C.texto)
    local alto = math.floor(f.height * 0.56)
    local arriba = math.floor((f.height - alto) / 2)
    for h = 0, 23 do
        local c = COLOR[string.sub(d.cadena, h + 1, h + 1)] or C.apagado
        f:drawRect(desde + h * lado, arriba, math.max(1, lado - 2), alto, d.propio and 0.9 or 0.45, c.r, c.g, c.b)
    end
    local a = C.acento
    f:drawRect(desde + d.hora * lado, f.height - 4, math.max(1, lado - 2), 2, 1, a.r, a.g, a.b)
end

-- Las horas, encima de las casillas.
local function regla(f)
    local desde, lado = zona(f.width)
    for h = 0, 21, 3 do Tema.texto(f, tostring(h), desde + h * lado, (f.height - Tema.FH) / 2, lado * 3, C.tenue) end
end

-- Varios botones en una fila. El nombre completo y la explicación salen al pasar el ratón.
local function tira(lista, elegida, ayuda, alPulsar)
    local d = { ayuda = LN.T(ayuda) }
    d.dibujar = function(f, _, encima)
        local s, m = Comun.sangrar(f, d), 4
        local lado = (f.width - s) / #lista
        local sobre = encima and math.floor((getMouseX() - f:getAbsoluteX() - s) / lado) + 1
        d.desde = s
        for i, q in ipairs(lista) do
            local x, suya = s + (i - 1) * lado, q.letra == elegida
            Tema.panel(f, Tema.TEX.tarjeta, x, 0, lado - 3, f.height, suya and C.elegida or i == sobre and C.encima or C.tarjeta, 1)
            Tema.dibujarIcono(f, q.icono, x + m, (f.height - Tema.iconoMini) / 2, Tema.iconoMini, q.color or C.acento)
            if q.color then f:drawRect(x + m, f.height - 3, lado - 3 - m * 2, 2, 1, q.color.r, q.color.g, q.color.b) end
            Tema.texto(f, LN.T("Horario_" .. q.letra), x + m * 2 + Tema.iconoMini, (f.height - Tema.FH) / 2, lado - Tema.iconoMini - m * 2 - 3, suya and C.texto or C.tenue)
        end
        local q = sobre and lista[sobre]
        d.globo, d.ayuda = q and LN.T("Horario_" .. q.letra) or nil, q and LN.T("Horario_" .. q.letra .. "_ayuda") or LN.T(ayuda)
    end
    d.pulsar = function(_, x, ancho) alPulsar(lista[math.max(1, math.min(#lista, math.floor((x - (d.desde or 0)) / ((ancho - (d.desde or 0)) / #lista)) + 1))]) end
    return d
end

-- Los días de ejercicio de una persona: siete casillas que se encienden y se apagan.
local function semana(f, d, encima)
    local x, y = Comun.base(f, d, encima)
    local desde = math.floor(f.width * PARTE)
    local lado = (f.width - desde - Tema.margen) / 7
    Tema.texto(f, d.nombre, x, y, desde - x - Tema.margen, C.texto)
    local sobre = encima and math.floor((getMouseX() - f:getAbsoluteX() - desde) / lado) + 1
    for i = 1, 7 do
        local si, izq = string.sub(d.dias, i, i) == "1", desde + (i - 1) * lado
        Tema.panel(f, Tema.TEX.tarjeta, izq, 2, lado - 3, f.height - 4, si and C.elegida or i == sobre and C.encima or C.tarjeta, 1)
        if si then f:drawRect(izq + 4, f.height - 5, lado - 11, 2, 1, C.bien.r, C.bien.g, C.bien.b) end
        Tema.texto(f, DIA[i], izq + 6, (f.height - Tema.FH) / 2, lado - 12, i == d.hoy and C.acento or si and C.texto or C.tenue)
    end
end

--- El día que hay en esa posición de la fila, o nil.
function Filas.diaEn(x, ancho)
    local desde = math.floor(ancho * PARTE)
    local i = math.floor((x - desde) / ((ancho - desde - Tema.margen) / 7)) + 1
    return i >= 1 and i <= 7 and i or nil
end

local PLANES = { { letra = "0000000", icono = "quitar" }, { letra = "1010100", icono = "ejercicio" }, { letra = "1111100", icono = "ejercicio" }, { letra = "1111111", icono = "ejercicio" } }
--- Los días de ejercicio de cada persona. h: { decir, actualizar }.
function Filas.ejercicio(t, h)
    local r = LN.Canal.pedir("horario", {})
    if not r or not r.gente[1] or not r.gente[1].dias then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Ejercicio_Explica") }
    for i = 1, 7 do DIA[i] = LN.T("Ejercicio_Dia" .. i) end
    for _, p in ipairs(r.gente) do
        t[#t + 1] = {
            dibujar = semana, icono = "integrantes", nombre = p.nombre, dias = p.dias, hoy = r.hoy, ayuda = LN.T("Ejercicio_Fila_ayuda"),
            pulsar = function(d, x, ancho)
                local i = Filas.diaEn(x, ancho)
                if not i then return end
                local otro = string.sub(d.dias, i, i) == "1" and "0" or "1"
                LN.Canal.pedir("horario", { id = p.id, dias = string.sub(d.dias, 1, i - 1) .. otro .. string.sub(d.dias, i + 1) })
                h.actualizar()
            end,
        }
    end
    t[#t + 1] = tira(PLANES, nil, "Ejercicio_Todos_ayuda", function(q)
        LN.Canal.pedir("horario", { dias = q.letra })
        h.decir(LN.T("Ejercicio_Aplicado", LN.T("Horario_" .. q.letra)), C.bien)
        h.actualizar()
    end)
end

--- h: { decir, actualizar }.
function Filas.seccion(t, h)
    local r = LN.Canal.pedir("horario", {})
    if not r then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Horario_Explica") }
    t[#t + 1] = tira(BLOQUES, pincel, "Horario_Pincel_ayuda", function(q)
        pincel = q.letra
        h.actualizar()
    end)
    t[#t + 1] = { dibujar = regla }
    for _, p in ipairs(r.gente) do
        t[#t + 1] = {
            dibujar = dibujar, icono = "integrantes", nombre = p.nombre, cadena = p.cadena, propio = p.propio, hora = r.hora, ayuda = LN.T(p.propio and "Horario_Fila_ayuda" or "Horario_Turno_ayuda"),
            pulsar = function(d, x, ancho)
                local hora = Filas.horaEn(x, ancho)
                if not hora then return end
                local a, b = hora, hora
                if ultima and ultima.id == p.id and isShiftKeyDown() then a, b = math.min(hora, ultima.hora), math.max(hora, ultima.hora) end
                ultima = { id = p.id, hora = hora }
                LN.Canal.pedir("horario", { id = p.id, cadena = string.sub(d.cadena, 1, a) .. string.rep(pincel, b - a + 1) .. string.sub(d.cadena, b + 2) })
                h.actualizar()
            end,
        }
    end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Horario_Todos") }
    t[#t + 1] = tira(PREAJUSTES, nil, "Horario_Todos_ayuda", function(q)
        LN.Canal.pedir("horario", { preajuste = q.letra })
        h.decir(LN.T("Horario_Aplicado", LN.T("Horario_" .. q.letra)), C.bien)
        h.actualizar()
    end)
end

return Filas
