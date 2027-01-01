-- Adaptador, parte de la huerta. Sembrar, regar, abonar, curar y cosechar lo hace LOS en las parcelas que marcas. Aquí solo se
-- mira lo que su informe ya sabe y lo que hace falta para que la cosecha llegue a la cocina: el cereal no se cocina en espiga,
-- hay que secarlo, trillarlo y molerlo, y sin esas dos obras se queda guardado sin que nadie diga por qué.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local REPASO_MS = 120000
local CEREAL = { Wheat = true, Rye = true, Barley = true }
local OBRA = { Drying_Rack = "secadero", Simple_Drying_Rack = "secadero", Stone_Quern = "molino", Stone_Mill = "molino" }

local function parcelas() return Puente.tiene("huerta") and los().Farm.plots() or {} end

Puente.ronda("huerta", {
    cada = REPASO_MS, quiere = function() return #parcelas() > 0 end,
    empezar = function() return {} end,
    mirar = function(v, _, cosas)
        for _, o in ipairs(cosas) do
            local e = o.getEntityScript and o:getEntityScript()
            local cual = e and OBRA[e:getName()]
            if cual then v[cual] = true end
        end
    end,
    acabar = function(v) return v end,
})

--- Lo que hay en las parcelas: { parcelas, plantas, sinAbonar, cereal, secadero, molino, mirado }, o nil sin parcelas.
-- mirado: si ya se recorrió la base y se sabe qué obras hay. Solo vale cerca: lo que no está cargado parece vacío.
function Puente.huerta()
    local lista = parcelas()
    if #lista == 0 then return nil end
    local t = { parcelas = #lista, plantas = 0, sinAbonar = 0 }
    for _, p in ipairs(lista) do
        local r = los().Farm.plotReport(p)
        t.plantas = t.plantas + r.growing + r.sown
        if los().Farm.careOn(p, "feed") then t.sinAbonar = t.sinAbonar + r.unfed end
        for _, c in pairs(r.tile) do t.cereal = t.cereal or CEREAL[c.kind] end
    end
    local obras = Puente.deRonda("huerta")
    t.mirado = obras ~= nil
    if obras then t.secadero, t.molino = obras.secadero, obras.molino end
    return t
end

return Puente
