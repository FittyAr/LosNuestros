-- Dibuja en el mapa del juego la zona de cada misión en curso. A las personas ya las pone Enhanced.

require "ISUI/Maps/ISWorldMap"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"

local Mapa = {}
LN.Mapa = Mapa

local CADA_MS = 1000
local zonas, proxima = {}, 0

local function dibujar(mapa)
    local ahora = getTimestampMs()
    if ahora >= proxima then
        proxima = ahora + CADA_MS
        zonas = LN.Canal.pedir("zonas") or {}
    end
    local api, c = mapa.mapAPI, LN.Tema.COLOR.acento
    if not api then return end
    for _, m in ipairs(zonas) do
        local z, esquinas = m.zona, {}
        for i, p in ipairs({ { z.x1, z.y1 }, { z.x2 + 1, z.y1 }, { z.x2 + 1, z.y2 + 1 }, { z.x1, z.y2 + 1 } }) do
            esquinas[i] = { x = api:worldToUIX(p[1], p[2]), y = api:worldToUIY(p[1], p[2]) }
        end
        for i, a in ipairs(esquinas) do
            local b = esquinas[i % 4 + 1]
            mapa.javaObject:DrawLine(nil, a.x, a.y, b.x, b.y, 2, c.r, c.g, c.b, 1)
        end
        mapa:drawText(LN.T("Mision_EnCurso", tostring(m.n)), esquinas[1].x + 4, esquinas[1].y + 2, c.r, c.g, c.b, 1, UIFont.Small)
    end
end

--- Se añade detrás del dibujo del mapa. Una sola vez.
function Mapa.empezar()
    if Mapa.puesto then return end
    Mapa.puesto = true
    local antes = ISWorldMap.render
    function ISWorldMap:render()
        antes(self)
        LN.cada("Zonas en el mapa", dibujar, self)
    end
end

Events.OnGameStart.Add(function() LN.intentar("Mapa", Mapa.empezar) end)

return Mapa
