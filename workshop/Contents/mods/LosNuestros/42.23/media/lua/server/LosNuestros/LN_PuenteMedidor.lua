-- Adaptador, parte del medidor: cuánto tardan Last Ones Standing y Enhanced. Sus funciones solo se cambian mientras el
-- medidor está encendido; las ventanas de LOS cuentan aparte de su trabajo.

require "LosNuestros/LN_Medidor"
require "LosNuestros/LN_Puente"

local Puente = LN.Puente

-- Lo que LOS llama en cada fotograma. "Brain" incluye lo que Enhanced añade a cada persona.
local LLAMADAS = { { "Brain", "tick" }, { "Bodies", "update" }, { "Live", "tick" }, { "Bodies", "captureSome" }, { "Records", "sweep" } }
local VENTANAS = { "LOSStoragePlan", "LOSGroupWindow", "LOSStatusPanel", "LOSTradeWindow", "LOSCraftWindow", "LOSRadioWindow", "LOSMainPick" }
-- Lo que recorre todo lo guardado: cuenta aparte de la conducta que lo pide.
local ALMACEN = { "containers", "looseBoxes", "coldPlaces", "eachStore", "resupplySource", "placeFor", "targetFor" }
local CAPAS = { "reflex", "danger", "life", "idle" }
local cambiadas = {}

local function cambiar(de, nombre, que)
    local fn = de and de[nombre]
    if type(fn) ~= "function" then return end
    local nueva = LN.Medidor.envolver("los", que, fn)
    de[nombre] = nueva
    cambiadas[#cambiadas + 1] = { de = de, nombre = nombre, fn = fn, nueva = nueva }
end

--- Mide o deja de medir a los otros mods.
function Puente.medirOtros(si)
    -- Si otro mod envolvió encima, se deja: apagado, solo comprueba una variable.
    for _, x in ipairs(cambiadas) do if x.de[x.nombre] == x.nueva then x.de[x.nombre] = x.fn end end
    cambiadas = {}
    local L = LastOnesStanding
    if not si or not L then return end
    for _, x in ipairs(LLAMADAS) do cambiar(L[x[1]], x[2], x[1] .. "." .. x[2]) end
    -- El resto del mundo de LOS: una parte por fotograma, cada una en su update.
    for nombre, parte in pairs(L) do
        if type(parte) == "table" and nombre ~= "Bodies" then cambiar(rawget(parte, "update") and parte, "update", tostring(nombre) .. ".update") end
    end
    -- El cerebro, conducta por conducta: "Hacer" es ponerse a ello y "Pensar", decidir si toca.
    for _, capa in ipairs(CAPAS) do
        for _, b in ipairs(L.Behaviours.of(capa)) do
            cambiar(b, "run", "Hacer " .. b.name)
            cambiar(b, "wants", "Pensar " .. b.name)
        end
    end
    for _, f in ipairs(ALMACEN) do cambiar(L.Storage, f, "Almacen." .. f) end
    for _, v in ipairs(VENTANAS) do
        for _, f in ipairs({ "prerender", "render" }) do cambiar(rawget(_G, v), f, v .. ":" .. f) end
    end
end

--- Las tareas periódicas de Enhanced se registran una vez, al empezar: se envuelven siempre y apagado no miden.
function Puente.medirTarea(nombre, fn) return LN.Medidor.envolver("enhanced", nombre, fn) end

return Puente
