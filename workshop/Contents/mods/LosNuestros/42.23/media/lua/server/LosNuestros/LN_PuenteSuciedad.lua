-- Adaptador, parte de Aftermath (opcional): la basura que ese mod reparte también se limpia. Forma parte de
-- la tarea «limpiar» de siempre: la sangre primero, si hay con qué, y luego la basura, que no necesita nada
-- aunque con una escoba se tarda menos. Sin Aftermath no se cambia nada.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local REPASO_MS = 60000      -- Entre una vuelta a la base y la siguiente.
local POR_PASO, PASO_MS = 12, 2 -- Casillas que se miran cada vez, y milisegundos: una base grande lleva unos segundos.
local MUCHA = 12             -- Montones con los que la tarea llega a su máxima urgencia.
local APARTADO_MS = 90000
local INACCESIBLE_MS = 450000

local montones, vuelta = {}, nil -- montones[clave] = casilla desde la que se limpia lo de alrededor.
local apartados, inaccesibles = {}, {}

local avisado = false
local function tidy()
    local R = RiotAftermath
    if type(R) ~= "table" then return nil end
    for _, ruta in ipairs(LN.CONTRATO_AFTERMATH) do
        local v = _G
        for parte in string.gmatch(ruta, "[^.]+") do v = type(v) == "table" and v[parte] or nil end
        if type(v) ~= "function" then
            if not avisado then LN.aviso("Aftermath sin %s: no se limpia su basura", ruta) end
            avisado = true
            return nil
        end
    end
    return R.Tidy
end

--- ¿Está el mod y hay con qué usarlo?
function Puente.hayAftermath() return tidy() ~= nil and RiotAftermathCleanUp ~= nil and Puente.tiene("suciedad") end
local function activo() return LN.Config.valor("LimpiarSuciedad") and Puente.hayAftermath() end

local function claveDe(sq) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() end

-- Buscar ----------------------------------------------------------------------------------

-- Preguntar a Aftermath por una casilla cuesta más que mirarla: la ronda da la lista y se le pregunta aparte, poco a poco.
Puente.ronda("suciedad", {
    cada = REPASO_MS, quiere = function() return activo() end,
    empezar = function() return { lista = {}, i = 0, vistos = {}, montones = {} } end,
    mirar = function(v, sq) v.lista[#v.lista + 1] = sq end,
    acabar = function(v)
        vuelta = v
        return v
    end,
})

--- Mira unas pocas casillas de la base cada vez.
function Puente.buscarSuciedad()
    if not vuelta then
        if not activo() or not los().Auto.hasBase() then montones = {} else Puente.deRonda("suciedad") end
        return
    end
    local T, v, hasta = tidy(), vuelta, getTimestampMs() + PASO_MS
    for n = 1, POR_PASO do
        if n > 1 and getTimestampMs() >= hasta then return end
        v.i = v.i + 1
        local sq = v.lista[v.i]
        if not sq then
            montones, vuelta = v.montones, nil
            return
        end
        local aqui = claveDe(sq)
        if not v.vistos[aqui] then
            -- La respuesta abarca las casillas de alrededor: lo que se limpia desde aquí no hace otro montón.
            local lista, propia = T.trash(sq, false), false
            for _, e in ipairs(lista) do propia = propia or claveDe(e[1]) == aqui end
            if propia then
                for _, e in ipairs(lista) do v.vistos[claveDe(e[1])] = true end
                v.montones[aqui] = sq
            end
        end
    end
end

--- Cuántos montones quedan por limpiar. nil sin Aftermath.
function Puente.suciedad()
    if not activo() then return nil end
    local n, ahora = 0, getTimestampMs()
    for k in pairs(montones) do if ahora >= (inaccesibles[k] or 0) then n = n + 1 end end
    return n
end

-- Limpiar ---------------------------------------------------------------------------------

local function esEscoba(it) return it ~= nil and it:hasTag(ItemTag.CLEAR_ASHES) and not it:isBroken() end

local function traerEscoba(npc)
    local L = los()
    if npc:getInventory():getFirstEvalRecurse(esEscoba) then return nil end
    for _, e in ipairs(L.Storage.containers()) do
        local it = e.c:getFirstEvalRecurse(esEscoba)
        local sitio = it and L.Scavenge.standingSquare(npc, e.sq)
        if sitio then
            return { move = "fetch", obj = e.obj, c = e.c, want = { it }, handy = true, optional = true, stand = sitio, what = "a broom", items = function(_, paso)
                if not paso.c:contains(it) then return {} end
                it:getModData().LOS_Haul = true -- Así la devuelve al almacén.
                return { it }
            end }
        end
    end
    return nil
end

local function recoger(run, paso, npc)
    if #tidy().trash(paso.sq, false) == 0 then return nil, "the rubbish is gone" end
    local escoba = npc:getInventory():getFirstEvalRecurse(esEscoba)
    if escoba then
        local de = escoba:getContainer()
        if de and de ~= npc:getInventory() then
            de:Remove(escoba)
            npc:getInventory():AddItem(escoba)
        end
        los().Bodies.equip(npc, escoba)
    end
    npc:faceLocation(paso.sq:getX(), paso.sq:getY())
    run.ctx.setState(run.br, run.role, run.now, "clean", "(clearing rubbish)")
    local a = RiotAftermathCleanUp:new(npc, paso.sq, false)
    a.tag = "clean"
    return a
end

local function alAcabar(run, _, como)
    apartados[run.clave] = nil
    if como == "failed" then inaccesibles[run.clave] = getTimestampMs() + INACCESIBLE_MS
    elseif como == "done" then montones[run.clave] = nil end
end

local function siguiente(id, npc, ahora)
    local mejor, d
    for k, sq in pairs(montones) do
        local a = apartados[k]
        if ahora >= (inaccesibles[k] or 0) and not (a and a.id ~= id and ahora < a.hasta) then
            local e = IsoUtils.DistanceTo(npc:getX(), npc:getY(), sq:getX() + 0.5, sq:getY() + 0.5) + math.abs(npc:getZ() - sq:getZ()) * 20
            if not d or e < d then mejor, d = k, e end
        end
    end
    return mejor
end

local function basura(id, npc, br, role, cur, now, ctx)
    local Pasos = los().Steps
    local run = Pasos.current(br, "clean")
    if run and run.clave then
        run.now, run.ctx, run.role = now, ctx, role
        if Pasos.step(npc, br, role, now, ctx) then return true end
    end
    if cur or br.steps then return false end
    local k = siguiente(id, npc, now)
    if not k then return false end
    local pasos = { traerEscoba(npc) }
    pasos[#pasos + 1] = { move = "use", sq = montones[k], make = recoger, what = "the rubbish" }
    apartados[k] = { id = id, hasta = now + APARTADO_MS }
    Pasos.start(npc, br, { kind = "clean", why = "rubbish", clave = k, steps = pasos, cleanup = alAcabar, id = id, br = br, role = role, now = now, ctx = ctx }, now)
    return Pasos.step(npc, br, role, now, ctx)
end

-- Enhanced no limpia nada si falta lejía o una fregona, y lo mira en la lista de lo que quiere el grupo. Mientras
-- decide se quitan esas dos de la lista, solo si hay basura, y se vuelven a poner.
local FALTAN = { "bleach", "scrubber" }
local sinMaterial = false

function Puente.vigilarSuciedad()
    montones, vuelta, apartados, inaccesibles, sinMaterial = {}, nil, {}, {}, false
    Puente.volverAMirar("suciedad")
    if not Puente.hayAftermath() then return end
    local L = los()
    local C, J = L.Clean, L.Auto.Jobs
    if C.lnSuciedad then return end
    C.lnSuciedad = true
    local need, paso, trabajo = C.need, C.step, J.step
    function C.need(now)
        local u, n = need(now)
        local m = Puente.suciedad() or 0
        return math.max(sinMaterial and 0 or u, math.min(1, m / MUCHA)), n
    end
    function C.step(id, npc, br, rec, role, cur, now, ctx)
        local run = L.Steps.current(br, "clean")
        -- La acción en marcha es suya o nuestra; la nuestra lleva la clave del montón.
        if run and run.clave then return basura(id, npc, br, role, cur, now, ctx) end
        if not sinMaterial and paso(id, npc, br, rec, role, cur, now, ctx) then return true end
        if not Puente.esNuestro(id) or (Puente.suciedad() or 0) == 0 then return false end
        return basura(id, npc, br, role, cur, now, ctx)
    end
    function J.step(...)
        if (Puente.suciedad() or 0) == 0 then return trabajo(...) end
        local lista, antes = L.groupWants(), {}
        for _, k in ipairs(FALTAN) do antes[k], lista[k] = lista[k], nil end
        sinMaterial = antes.bleach ~= nil or antes.scrubber ~= nil
        local ok, r = pcall(trabajo, ...)
        for _, k in ipairs(FALTAN) do if lista[k] == nil then lista[k] = antes[k] end end
        sinMaterial = false
        if not ok then error(r, 0) end
        return r
    end
end

return Puente
