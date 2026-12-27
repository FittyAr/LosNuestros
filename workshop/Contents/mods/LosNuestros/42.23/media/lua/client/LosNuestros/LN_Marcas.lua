-- Iconos de estado sobre los integrantes, encima de la etiqueta con su nombre y su barra de vida.
-- La posición se pide en cada fotograma; los estados, cada segundo.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"

local Tema = LN.Tema
local C = Tema.COLOR
local Marcas = {}
LN.Marcas = Marcas

local REFRESCO_MS = 1000
-- Enhanced sube su etiqueta mientras alguien habla, para no tapar lo que dice; aquí igual.
local HABLA_MS, SUBE = 4500, 34
local COLOR = {
    mal = C.mal, regular = C.regular, info = C.tenue,
    conductapasiva = C.radio, conductadefender = C.acento, conductalibre = C.regular, duerme = C.radio,
}

local lienzo, estados, proxima, hablaHasta = nil, {}, 0, {}
Marcas.activas, Marcas.escala = false, 1

--- La llama LN_Entrada cada medio segundo.
function Marcas.vigilar(ajustes)
    Marcas.activas = ajustes ~= nil and ajustes.Iconos == true
    Marcas.escala = ajustes and ajustes.IconosTamano and ajustes.IconosTamano / 100 or 1
end

-- Viewpoint muestra la partida en 3D y esta proyección no le sirve.
local function en3D()
    return Viewpoint ~= nil and Viewpoint.Loot ~= nil and type(Viewpoint.Loot.viewOn) == "function" and Viewpoint.Loot.viewOn() == true
end

local function preparar()
    if not lienzo then
        lienzo = ISUIElement:new(0, 0, 1, 1)
        lienzo:initialise()
        lienzo:instantiate()
    end
    return lienzo
end

--- Centro de la etiqueta de Enhanced, en píxeles.
local function sitio(p, ahora)
    if p.habla then hablaHasta[p.id] = ahora + HABLA_MS end
    local pies, cabeza = isoToScreenY(0, p.x, p.y, p.z), isoToScreenY(0, p.x, p.y, p.z + 1)
    local alto = math.max(18, (pies - cabeza) * 0.66 * (p.agachado and 0.72 or 1))
    local sube = hablaHasta[p.id] and ahora < hablaHasta[p.id] and SUBE or 0
    return isoToScreenX(0, p.x, p.y, p.z), pies - alto - 12 - sube
end

function Marcas.dibujar()
    if not Marcas.activas or en3D() then return end
    local ahora = getTimestampMs()
    if ahora >= proxima then
        proxima = ahora + REFRESCO_MS
        estados = LN.Canal.pedir("estados") or {}
    end
    if next(estados) == nil then return end
    local ui = preparar()
    local lado = math.max(8, math.floor(Tema.icono * 0.75 * Marcas.escala))
    local hueco = math.max(2, math.floor(lado * 0.18))
    for _, p in ipairs(LN.Canal.pedir("posiciones") or {}) do
        local iconos = estados[tostring(p.id)] or {}
        if #iconos > 0 then
            local cx, cy = sitio(p, ahora)
            local ancho = #iconos * (lado + hueco) + hueco
            local x, y = math.floor(cx - ancho / 2), math.floor(cy - (Tema.FH + 4) / 2 - lado - hueco * 2 - 2)
            ui:drawRect(x, y, ancho, lado + hueco * 2, 0.6, C.hundido.r, C.hundido.g, C.hundido.b)
            for i, e in ipairs(iconos) do
                Tema.dibujarIcono(ui, e.icono, x + hueco + (i - 1) * (lado + hueco), y + hueco, lado, COLOR[e.icono] or COLOR[e.nivel])
            end
        end
    end
end

return Marcas
