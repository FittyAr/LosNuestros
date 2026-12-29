-- Qué cura le falta a cada herido, dicho por su nombre y solo si no la hay en la base.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuentePedidos"
require "LosNuestros/LN_Busqueda"

local Pedidos = {}
LN.Pedidos = Pedidos

local REPETIR = 6  -- Horas hasta que la misma persona vuelve a pedir lo mismo.
local CANTIDAD = 2 -- Cuántos se añaden a la lista por cada persona que lo necesita.

local dicho, faltan = {}, {}

--- Cada diez minutos del juego.
function Pedidos.repasar(jugador)
    faltan = {}
    if not jugador or not LN.Config.valor("PedirConcreto") then return end
    local ahora = getGameTime():getWorldAgeHours()
    for _, id in ipairs(LN.Puente.miembros()) do
        local nuevas = {}
        for _, cura in ipairs(LN.Puente.curasQueFaltan(id, jugador)) do
            faltan[cura] = faltan[cura] or {}
            table.insert(faltan[cura], LN.Puente.nombre(id))
            local clave = id .. cura
            if ahora - (dicho[clave] or -REPETIR) >= REPETIR then nuevas[#nuevas + 1], dicho[clave] = LN.T("Cura_" .. cura), ahora end
        end
        if #nuevas > 0 then LN.Puente.decirDe(id, LN.T("Pedido_Frase", table.concat(nuevas, ", "))) end
    end
end

local function clave(cura) return "t:" .. LN.Puente.CURAS[cura].tipos[1] end

local function enLista(cura)
    for _, p in ipairs(LN.Busqueda.lista()) do if p.clave == clave(cura) then return true end end
    return false
end

--- { { id de cura, quienes, enLista } } en el orden de CURAS, que es el de urgencia.
function Pedidos.ver()
    local t = {}
    for _, cura in ipairs({ "vendas", "aguja", "ferula", "pinzas", "desinfectante", "antibioticos", "analgesicos" }) do
        if faltan[cura] then t[#t + 1] = { id = cura, quienes = table.concat(faltan[cura], ", "), enLista = enLista(cura) } end
    end
    return t
end

--- Añade la cura a la lista de búsqueda.
function Pedidos.buscar(cura)
    if not faltan[cura] then return false end
    return LN.Busqueda.poner(clave(cura), CANTIDAD * #faltan[cura])
end

function Pedidos.empezar()
    dicho, faltan = {}, {}
    LN.Puente.callarPedidos()
end

return Pedidos
