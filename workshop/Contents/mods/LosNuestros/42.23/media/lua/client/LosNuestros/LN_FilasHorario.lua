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
    { letra = "e", icono = "salud", color = C.mal }, { letra = "s", icono = "duerme", color = C.radio }, { letra = "g", icono = "puesto", color = C.texto },
}
local PREAJUSTES = { "default", "day", "pt", "night", "watch" }
local COLOR = {}
for _, b in ipairs(BLOQUES) do COLOR[b.letra] = b.color end

local pincel, ultima = "w", nil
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

--- h: { decir, actualizar }.
function Filas.seccion(t, h)
    local r = LN.Canal.pedir("horario", {})
    if not r then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Horario_Explica") }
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
    t[#t + 1] = { dibujar = Comun.titulo, icono = "oficio", nombre = LN.T("Horario_Pincel") }
    for _, b in ipairs(BLOQUES) do
        t[#t + 1] = {
            dibujar = Comun.casilla, icono = b.icono, color = b.color, valor = pincel == b.letra, nombre = LN.T("Horario_" .. b.letra), ayuda = LN.T("Horario_" .. b.letra .. "_ayuda"),
            pulsar = function()
                pincel = b.letra
                h.actualizar()
            end,
        }
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "todos", nombre = LN.T("Horario_Todos") }
    for _, p in ipairs(PREAJUSTES) do
        t[#t + 1] = {
            dibujar = Comun.accion, icono = "turnolibre", nombre = LN.T("Horario_" .. p), ayuda = LN.T("Horario_" .. p .. "_ayuda"),
            pulsar = function()
                LN.Canal.pedir("horario", { preajuste = p })
                h.decir(LN.T("Horario_Aplicado", LN.T("Horario_" .. p)), C.bien)
                h.actualizar()
            end,
        }
    end
end

return Filas
