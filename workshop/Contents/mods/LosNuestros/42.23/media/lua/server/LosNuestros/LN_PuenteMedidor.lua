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
-- Lo que se hace y se mira al elegir tarea: cada una cuenta aparte de "Hacer order".
local TAREAS = {
    Auto = { "computeAutoMatrix" }, ["Auto.Jobs"] = { "step" }, ["Auto.Medic"] = { "step", "findPatient" }, ["Auto.BaseSort"] = { "step", "hasWork" }, ["Auto.Unpack"] = { "step", "hasWork" },
    Tidy = { "step", "emptyPack", "need" }, Clean = { "step", "need" }, Corpses = { "step", "look" }, Graves = { "step" }, Cook = { "step" }, Walls = { "step", "need" },
    Barricade = { "step", "need" }, Salvage = { "step", "need" }, Wood = { "step" }, Planks = { "step" }, Grass = { "step" }, Compost = { "step", "list" }, Mend = { "nextJob", "fixOf" },
    Base = { "upkeepStep", "plumbStep" }, Plumb = { "wanting" }, Farm = { "plantsIn", "wantsCompost" }, Livestock = { "report" }, Water = { "findSource" },
    Trades = { "farm", "animals", "mechanic", "trapper", "fish", "fishSpot", "tailor" }, Objectives = { "fetchWater" }, Leisure = { "study" }, Orders = { "patrolStep" },
    Scavenge = { "wantsMet", "need" }, Expedition = { "explore" },
}
-- El mapa a pantalla completa, al que se enganchan muchos mods. Cuenta como "juego y otros", pero con nombre.
local MAPA = { ShowWorldMap = "abrir", initDataAndStyle = "preparar", restoreSettings = "ajustes", prerender = "fondo", render = "dibujar", close = "cerrar" }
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
    for parte, lista in pairs(TAREAS) do
        local de = L
        for k in string.gmatch(parte, "[^%.]+") do de = de and de[k] end
        for _, f in ipairs(lista) do cambiar(de, f, parte .. "." .. f) end
    end
    for _, v in ipairs(VENTANAS) do
        for _, f in ipairs({ "prerender", "render" }) do cambiar(rawget(_G, v), f, v .. ":" .. f) end
    end
end

--- El mapa va aparte, en el primer fotograma: los demás mods se enganchan a él al empezar la partida.
function Puente.medirMapa()
    for f, que in pairs(MAPA) do
        local fn = ISWorldMap and ISWorldMap[f]
        if type(fn) == "function" then
            local nueva = LN.Medidor.envolver("juego", "Mapa: " .. que, fn)
            ISWorldMap[f] = nueva
            cambiadas[#cambiadas + 1] = { de = ISWorldMap, nombre = f, fn = fn, nueva = nueva }
        end
    end
end

--- Las tareas periódicas de Enhanced se registran una vez, al empezar: se envuelven siempre y apagado no miden.
function Puente.medirTarea(nombre, fn) return LN.Medidor.envolver("enhanced", nombre, fn) end

return Puente
