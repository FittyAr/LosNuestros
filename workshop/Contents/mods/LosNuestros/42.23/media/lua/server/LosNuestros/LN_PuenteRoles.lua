-- Adaptador, parte de los roles: capacidades en LOS y prioridades en Enhanced.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Avisos"
require "LosNuestros/LN_Roles"
require "LosNuestros/LN_Reparto"
require "LosNuestros/LN_PuenteBase"

local Puente = LN.Puente
local function los() return LastOnesStanding end

--- Copia simple de lo que sabe hacer, para LN.Roles.elegir.
function Puente.capacidades(id)
    local L = los()
    local rec, npc = L.Records.get(id), L.Bodies and L.Bodies.byId[id]
    if not rec then return nil end
    local t = { oficio = L.Background.tradeOf(rec) or nil, habilidades = {} }
    t.militar = (rec.soldier or rec.background == "veteran" or rec.background == "police") and true or false
    for _, rol in ipairs(LN.Roles.LISTA) do
        for _, h in ipairs(rol.habilidades) do
            local nivel = rec.skills and tonumber(rec.skills[h]) or 0
            if npc and Perks and Perks[h] then nivel = math.max(nivel, npc:getPerkLevel(Perks[h]) or 0) end
            t.habilidades[h] = nivel
        end
    end
    return t
end

-- Prioridades ------------------------------------------------------------------------------
-- La única tabla es la de Enhanced: aquí se lee y se escribe, no se guarda copia. Así da igual en qué
-- ventana se cambie algo.

local MATRIZ_MS = 1500
local matriz, caduca = nil, 0

-- Lo que Enhanced reparte solo. Mirar las habilidades de todos cuesta: se guarda un momento.
local function reparto()
    local ahora = getTimestampMs()
    if not matriz or ahora >= caduca then matriz, caduca = los().Auto.computeAutoMatrix(), ahora + MATRIZ_MS end
    return matriz
end

local REPARTO_MS = 2000
local FISICO = { Strength = true, Fitness = true } -- Los tiene todo el mundo: no dicen que alguien sepa hacer algo.
local SUELTAS = { outdoors = true, patrol = true, forage = true }
local OFICIOS = { utilities = { electrician = true, welder = true } } -- Enhanced no cuenta estos para la energía.

local function loQueHace(id, rec, cat, meta, fijas)
    if not los().Auto.categoryAllowedFor(rec, cat) then return nil end
    local npc, nivel, fuerza = los().Bodies.byId[id], 0, 0
    for _, nombre in ipairs(meta.skills or {}) do
        local n = rec.skills and tonumber(rec.skills[nombre]) or 0
        if npc and Perks[nombre] then n = math.max(n, npc:getPerkLevel(Perks[nombre]) or 0) end
        if FISICO[nombre] then fuerza = math.max(fuerza, n) else nivel = math.max(nivel, n) end
    end
    local suyo = los().Background.tradeOf(rec)
    local oficio = suyo and ((meta.trades or {})[suyo] or (OFICIOS[cat] or {})[suyo]) == true
    local mente = meta.careful and los().Ways.mindOf(rec)
    local cuidado = mente and mente.habits and mente.habits.careful or 0
    return { nivel = nivel, oficio = oficio, afin = nivel + (oficio and 4 or 0) + fuerza * 0.05 + cuidado * 0.5, fija = fijas and fijas[cat] }
end

local porques = nil -- Lo que explica el último reparto: { causa, lleva, sabe = { [id] = { tarea = nivel } } }.

local function repartoPropio()
    local A, gente, tareas = los().Auto, {}, {}
    for _, cat in ipairs(A.CATEGORY_ORDER) do
        local meta, varios = A.CATEGORY_META[cat] or {}, false
        for _, trabajo in ipairs(A.CATEGORY_JOBS[cat] or {}) do varios = varios or (A.JOBS[trabajo] ~= nil and A.JOBS[trabajo].multi == true) end
        if not meta.optIn then tareas[#tareas + 1] = { id = cat, esencial = meta.essential == true, varios = varios, suelta = SUELTAS[cat], meta = meta } end
    end
    for _, id in ipairs(Puente.miembros()) do
        local rec = los().Records.get(id)
        if rec and not rec.lost then
            local p, fijas = { id = id, esta = Puente.trabajaEnBase(id), hace = {} }, Puente.fijadas(id)
            for _, t in ipairs(tareas) do p.hace[t.id] = loQueHace(id, rec, t.id, t.meta, fijas) end
            gente[#gente + 1] = p
        end
    end
    local r, causa, lleva = LN.Reparto.hacer(gente, tareas)
    porques = { causa = causa, lleva = lleva, gente = gente }
    -- Lo que no puede hacer, y lo que Enhanced solo activa si se pide, va apagado.
    for _, fila in pairs(r) do
        for _, cat in ipairs(A.CATEGORY_ORDER) do if fila[cat] == nil then fila[cat] = false end end
    end
    return r
end

--- Lo que Enhanced llama "Auto" pasa a repartirse entre todos. Lo fijado a mano no se toca. Se guarda un momento: lo
-- pide en cada paso de cada persona.
function Puente.equilibrarReparto()
    if not Puente.tiene("reparto") or los().Auto.repartoDeLosNuestros then return end
    local A, hecho, vence = los().Auto, nil, 0
    A.repartoDeLosNuestros = true
    local original = A.computeAutoMatrix
    A.computeAutoMatrix = function(...)
        if not LN.Config.valor("RepartoEquilibrado") then return original(...) end
        local ahora = getTimestampMs()
        if not hecho or ahora >= vence or ahora < vence - REPARTO_MS then
            local bien, r = LN.intentar("Reparto de tareas", repartoPropio)
            hecho, vence = bien and r or original(...), ahora + REPARTO_MS
        end
        return hecho
    end
end

--- Por qué tiene ese nivel en una tarea: { causa, sabe (nivel), oficio, lleva (nombre), otro } o nil. Con el reparto de Enhanced no se sabe.
function Puente.porque(id, cat)
    if not Puente.tiene("reparto") or not LN.Config.valor("RepartoEquilibrado") then return nil end
    los().Auto.computeAutoMatrix()
    if not porques or not porques.causa[id] then return nil end
    local _, mano = Puente.nivel(id, cat)
    local quien, t = porques.lleva[cat], { causa = mano and "mano" or porques.causa[id][cat] }
    if not t.causa then return nil end
    if quien and quien ~= id then t.lleva = Puente.nombre(quien) end
    for _, p in ipairs(porques.gente) do
        if p.id == id and p.hace[cat] then t.sabe, t.oficio, t.fuera = p.hace[cat].nivel, p.hace[cat].oficio, not p.esta end
    end
    return t
end

--- Si puede dedicarse a eso (un menor no hace guardias, por ejemplo).
function Puente.puedeCategoria(id, cat)
    local rec = los().Records.get(id)
    return rec ~= nil and los().Auto.categoryAllowedFor(rec, cat) == true
end

--- Nivel de 1 (lo primero) a 4, o 0 si no lo hace, y si está fijado a mano.
function Puente.nivel(id, cat)
    if not Puente.tiene("roles") then return 0, false end
    local v, mano = los().Auto.getPriority(id, cat, reparto())
    return tonumber(v) or 0, mano == true
end

--- Todos sus niveles en números, que se copian rápido: { categoria = nivel }, más 10 si está fijado a mano.
-- Falta la categoría que no puede hacer.
function Puente.niveles(id)
    local t = {}
    if not Puente.tiene("roles") then return t end
    local A, m, rec = los().Auto, reparto(), los().Records.get(id)
    for _, cat in ipairs(A.CATEGORY_ORDER) do
        if A.categoryAllowedFor(rec, cat) then
            local v, mano = A.getPriority(id, cat, m)
            t[cat] = (v or 0) + (mano and 10 or 0)
        end
    end
    return t
end

--- valor: de 1 a 4, false para que no lo haga o nil para que lo decida Enhanced. Falso si no puede.
function Puente.ponerPrioridad(id, cat, valor)
    if not Puente.puedeCategoria(id, cat) then return false end
    los().Auto.setPriority(id, cat, valor)
    matriz = nil
    return true
end

--- Lo que tiene fijado a mano: { categoria = valor }, solo para leer. nil si lo reparte todo Enhanced.
function Puente.fijadas(id)
    local fila = (los().Auto.prioritiesTable() or {})[tostring(id)]
    for _ in pairs(fila or {}) do return fila end
    return nil
end

--- El mismo botón que tiene Enhanced: olvida lo fijado y reparte según habilidades.
function Puente.repartirSolo()
    if not Puente.tiene("roles") then return false end
    los().Auto.autoAssignAll()
    matriz = nil
    return true
end

--- Escribe la plantilla de un rol en la tabla de Enhanced, en lugar de lo que hubiera.
function Puente.aplicarRol(id, rol)
    if not los().Records.get(id) then return false end
    los().Auto.clearMemberPriorities(id)
    for _, cat in ipairs(los().Auto.CATEGORY_ORDER or {}) do
        local quiere = LN.Roles.prioridad(rol, cat)
        if quiere then Puente.ponerPrioridad(id, cat, quiere) end
    end
    matriz = nil
    return true
end

--- fn(id) cuando alguien se une al grupo.
function Puente.alUnirse(fn)
    if Puente.escuchaUniones or not (los().Hooks and los().Hooks.on) then return end
    Puente.escuchaUniones = true
    los().Hooks.on("joined", function(ev) LN.intentar("Rol al unirse", fn, ev.id) end)
end

local URGENTES, TODOS = 2, 3 -- Valores del ajuste AvisosSobre.

--- Un aviso: va a la ventana flotante y, según los ajustes, también sobre el personaje. tipo y accion: los de LN_Avisos.
-- Uno igual a otro reciente solo se apunta, salvo con siempre, que es para lo urgente.
function Puente.anunciar(tipo, texto, siempre, accion)
    if not LN.Avisos.anotar(texto, siempre, tipo, accion) then return end
    local sobre = LN.Config.valor("AvisosSobre")
    -- Sin la ventana tienen que verse en algún sitio.
    if LN.Config.valor("VentanaAvisos") and sobre ~= TODOS and not (siempre and sobre == URGENTES) then return end
    local j = getSpecificPlayer(0)
    if j and HaloTextHelper then HaloTextHelper.addGoodText(j, texto) end
end

-- Señal en el mundo hacia algo que se busca: una flecha y un círculo, hasta llegar o que pase el tiempo.
local SENAL_MS, LLEGA = 30000, 1.8
local senal = nil

local function quitarSenal()
    if not senal then return end
    senal.flecha:remove()
    if senal.circulo then senal.circulo:remove() end
    senal = nil
end

function Puente.senalar(jugador, x, y, z)
    quitarSenal()
    local m, sq = getWorldMarkers(), getCell():getGridSquare(x, y, z)
    senal = { x = x, y = y, hasta = getTimestampMs() + SENAL_MS, flecha = m:addPlayerHomingPoint(jugador, x, y, 0.56, 0.85, 0.42, 1) }
    senal.circulo = sq and m:addGridSquareMarker(sq, 0.56, 0.85, 0.42, true, 0.6) or nil
    return true
end

function Puente.vigilarSenal(jugador)
    if not senal then return end
    if getTimestampMs() >= senal.hasta or not jugador or IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), senal.x + 0.5, senal.y + 0.5) <= LLEGA then quitarSenal() end
end

return Puente
