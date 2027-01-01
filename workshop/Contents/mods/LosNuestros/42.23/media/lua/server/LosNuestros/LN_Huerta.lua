-- La huerta: lo que le falta para rendir. Si hay plantas jóvenes sin abonar y nada con qué, se busca fertilizante en las
-- salidas; si se cultiva cereal, avisa de las dos obras sin las que no se puede comer. No guarda nada con la partida.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteHuerta"
require "LosNuestros/LN_Obras"

local Huerta = {}
LN.Huerta = Huerta

local CERCA = 40 -- Casillas a las que las parcelas están cargadas.
local ABONO = { "t:Base.Fertilizer", "t:Base.CompostBag" }
local GAVILLA = { "t:Base.WheatSheaf", "t:Base.RyeSheaf", "t:Base.BarleySheaf", "t:Base.WheatSheafDried", "t:Base.RyeSheafDried", "t:Base.BarleySheafDried" }
--- Lo que se encarga: lo más sencillo de cada clase, y lo que también valdría.
local CONSTRUIR = {
    secadero = { "Simple_Drying_Rack", "Drying_Rack" },
    molino = { "Stone_Quern", "Stone_Mill" },
}

local foto = nil

local function suma(hay, claves)
    local n = 0
    for _, k in ipairs(claves) do n = n + (hay[k] and hay[k].n or 0) end
    return n
end

function Huerta.repasar(jugador)
    if not jugador or not LN.Puente.hayBase() then foto = nil return end
    if not LN.Puente.enBase(jugador, CERCA) then return end
    local h = LN.Puente.huerta()
    if h then
        local claves = {}
        for _, lista in ipairs({ ABONO, GAVILLA }) do for _, k in ipairs(lista) do claves[#claves + 1] = k end end
        local hay = LN.Puente.guardados(claves, jugador)
        h.abono, h.gavillas = suma(hay, ABONO), suma(hay, GAVILLA)
        h.cereal = h.cereal or h.gavillas > 0
    end
    foto = h
end

local function encargada(cual)
    for _, que in ipairs(CONSTRUIR[cual]) do if LN.Obras.pedida(que) then return true end end
    return false
end

--- Lo que falta: { { id, dato, construir } }. construir: la estructura que lo resuelve.
function Huerta.falta()
    local t = {}
    if not foto or not LN.Config.valor("CuidarHuerta") then return t end
    if foto.sinAbonar > 0 and foto.abono == 0 then t[#t + 1] = { id = "abono", dato = tostring(foto.sinAbonar) } end
    if foto.cereal and foto.mirado then
        for _, cual in ipairs({ "secadero", "molino" }) do
            if not foto[cual] and not encargada(cual) then t[#t + 1] = { id = cual, construir = CONSTRUIR[cual][1] } end
        end
    end
    return t
end

--- Lo que se busca en las salidas de la base.
function Huerta.faltan()
    local f = Huerta.falta()[1]
    return f and f.id == "abono" and { { clave = ABONO[1], cantidad = 1, parte = 0.3 } } or {}
end

--- Para la página de la cocina, o nil sin parcelas.
function Huerta.ver() return foto and LN.copiar(foto) or nil end
function Huerta.empezar() foto = nil end

return Huerta
