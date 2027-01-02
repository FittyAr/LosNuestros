-- Adaptador, parte de buscar sitio. LOS mira todas las marcas de la base por cada objeto que no está en su lugar, y solo
-- descansa entre una caja y la siguiente: con una caja de cientos de cosas el juego se para unas décimas de segundo.
--   1. Las marcas que sirven para cada tipo se miran una vez, y de ellas se elige la misma que elegiría LOS.
--   2. Su repaso de la base también descansa dentro de una caja.
--   3. El tipo de cada objeto vale para el siguiente repaso, el de LOS y el de Enhanced.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local VALE_MS = 200        -- Lo que dura la lista de marcas: lo que se tarda en varios fotogramas.
local TIPOS_MS = 20000     -- Lo que dura el tipo de un objeto, solo para los repasos. Al ir a por él se vuelve a mirar.
local PORCION_MS = 4       -- Lo mismo que se da LOS en cada fotograma.
local HERIDOS_MS = 1000
local COMIDA = { dryfood = true, freshfood = true, usefirst = true }
local COMO = { "marked", "food", "anything" }

-- El tipo de cada cosa -------------------------------------------------------------------------

local tipos, tiposHasta = {}, 0

function Puente.olvidarTipos() tipos, tiposHasta = {}, 0 end

--- El tipo de un objeto según de (St.typeOf), recordado entre repasos.
function Puente.tipoRecordado(de, it, ...)
    local r = tipos[it]
    if r == nil then
        r = de(it, ...) or false
        tipos[it] = r
    end
    return r or nil
end

--- Al empezar cada trozo de un repaso: se olvida lo viejo de una vez, para no guardar cosas que ya no existen.
function Puente.renovarTipos(ahora)
    if ahora < tiposHasta and tiposHasta <= ahora + TIPOS_MS then return end
    tipos, tiposHasta = {}, ahora + TIPOS_MS
end

-- A dónde va -----------------------------------------------------------------------------------

local porTipo, muebles, caduca, deMarcas = {}, {}, 0, nil

function Puente.olvidarSitios() porTipo, muebles, caduca = {}, {}, 0 end

local function rangoDe(St, t, tipo)
    if t[tipo] then return 1 end
    if COMIDA[tipo] and (t.dryfood or t.freshfood or t.usefirst) then return 2 end
    local padre = St.PARENT and St.PARENT[tipo]
    if padre and t[padre] then return 2 end
    return t.anything and 3 or nil
end

local function candidatas(St, tipo)
    local marcas, ahora = St.marks(), getTimestampMs()
    if marcas ~= deMarcas or ahora >= caduca or caduca > ahora + VALE_MS then
        porTipo, muebles, deMarcas, caduca = {}, {}, marcas, ahora + VALE_MS
    end
    local t = porTipo[tipo]
    if t then return t end
    t = {}
    for _, m in pairs(marcas) do
        if type(m) == "table" and not m.private and m.types and m.x then
            local rango = rangoDe(St, m.types, tipo)
            if rango and St.inBase(m.x, m.y) then t[#t + 1] = { m = m, rango = rango } end
        end
    end
    porTipo[tipo] = t
    return t
end

-- El mueble de una marca, o false si no está o es para cocinar.
local function muebleDe(St, m)
    local r = muebles[m]
    if r == nil then
        local o, c, sq = St.boxOfMark(m)
        r = c ~= nil and not St.cooksIn(c) and { o = o, c = c, sq = sq }
        muebles[m] = r
    end
    return r
end

local function sitioRapido(tipo, x, y, it, salta)
    local L = los()
    local St = L.Storage
    if not tipo or it and tipo ~= "trash" and L.Auto.isIdCard(it) then return nil end
    local mejor, rango, lejos = nil, nil, nil
    for _, e in ipairs(candidatas(St, tipo)) do
        if not rango or e.rango <= rango then
            local dx, dy = e.m.x - x, e.m.y - y
            local d = dx * dx + dy * dy
            if not rango or e.rango < rango or d < lejos then
                local b = muebleDe(St, e.m)
                if b and not (salta and salta(b.c)) then mejor, rango, lejos = b, e.rango, d end
            end
        end
    end
    if rango ~= 1 and St.perishable(tipo) then
        local frios = St.coldPlaces()
        if salta then
            local t = {}
            for _, e in ipairs(frios) do if not salta(e.c) then t[#t + 1] = e end end
            frios = t
        end
        local e = St.nearestCold(frios, x, y, St.coldFirst(it, true))
        if e then return e.obj, e.c, e.sq, "cold" end
    end
    if not mejor then return nil end
    return mejor.o, mejor.c, mejor.sq, COMO[rango]
end

-- Ordenar, sin parar el juego ------------------------------------------------------------------

-- Dónde está un objeto: la lista que se está recorriendo.
local function listaDe(it)
    local c = it:getContainer()
    if c then return c:getItems() end
    local enSuelo = it:getWorldItem()
    local sq = enSuelo and enSuelo:getSquare()
    return sq and sq:getWorldObjects()
end
Puente.listaDe = listaDe

-- Mientras corre el repaso de LOS, preguntar por el tipo de un objeto también es un momento para descansar. Si al seguir
-- alguien se llevó algo de esa caja, la cuenta ya no vale: se deja, y LOS repite el repaso cuando le toca. Se deja parado
-- y a LOS se le dice que acabó sin nada que guardar. Cortarlo con error() no sirve: dentro de una corrutina Kahlua lo
-- convierte en un fallo suyo, que llega hasta LOS, y con el juego en modo debug abre el depurador y detiene la partida.
local dejado = nil

local function conDescansos(reanudar)
    return function(co, ...)
        dejado = nil
        local St, n, limite = los().Storage, 0, nil
        local antes = St.typeOf
        local function tipo(it, ...)
            n = n + 1
            if n % 4 == 0 and getTimestampMs() >= limite then
                local lista = it and listaDe(it)
                local cuantos = lista and lista:size()
                if cuantos then
                    coroutine.yield()
                    if lista:size() < cuantos then
                        dejado = co
                        while true do coroutine.yield() end
                    end
                end
            end
            return Puente.tipoRecordado(antes, it, ...)
        end
        limite = getTimestampMs() + PORCION_MS
        Puente.renovarTipos(limite)
        St.typeOf = tipo
        local ok, r = reanudar(co, ...)
        if St.typeOf == tipo then St.typeOf = antes end
        if dejado == co then return true, {} end
        return ok, r
    end
end

local function trocear(paso)
    return function(...)
        local reanudar, estado = coroutine.resume, coroutine.status
        coroutine.resume = conDescansos(reanudar)
        coroutine.status = function(co) return co == dejado and "dead" or estado(co) end
        local r = { pcall(paso, ...) }
        coroutine.resume, coroutine.status, dejado = reanudar, estado, nil
        if r[1] then return r[2], r[3], r[4] end
        error(r[2], 0)
    end
end

-- Heridos --------------------------------------------------------------------------------------

local heridosHasta, hayHeridos = 0, true

-- Enhanced mira todo lo guardado en busca de vendas antes de saber si hay alguien a quien curar.
local function alguienHerido()
    local ahora = getTimestampMs()
    if ahora < heridosHasta and heridosHasta <= ahora + HERIDOS_MS then return hayHeridos end
    heridosHasta, hayHeridos = ahora + HERIDOS_MS, true
    local herido = los().Auto.Medic.isInjured
    local hay = herido(getSpecificPlayer(0)) == true
    for _, id in ipairs(Puente.miembros()) do hay = hay or herido(los().Bodies.byId[id]) == true end
    hayHeridos = hay
    return hay
end

function Puente.acelerarSitios()
    Puente.olvidarTipos()
    Puente.olvidarSitios()
    heridosHasta = 0
    local L = los()
    if not Puente.tiene("sitios") or L.lnSitios then return end
    L.lnSitios = true
    L.Storage.placeFor = sitioRapido
    if coroutine then L.Tidy.need, L.Tidy.step = trocear(L.Tidy.need), trocear(L.Tidy.step) end
    local Me = L.Auto.Medic
    local buscar = Me.findPatient
    Me.findPatient = function(id, npc, ahora, forzado, ...)
        if forzado == nil then
            local ok, hay = LN.cada("Heridos", alguienHerido)
            if ok and not hay then return nil end
        end
        return buscar(id, npc, ahora, forzado, ...)
    end
end

return Puente
