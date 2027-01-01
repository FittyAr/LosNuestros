-- Adaptador, parte de la despensa: qué hay guardado en la base y dónde, qué comida se va a estropear, en qué
-- contenedor se deja la cocinada y congelar la cruda que sobra.

require "LosNuestros/LN_PuenteTrabajo"
require "LosNuestros/LN_Paquetes"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CONTAR_MS, CONGELAR_MS = 3000, 60000
local BOLSAS = 2          -- Mochilas dentro de mochilas que se miran.
local LOTE, HOLGURA = 4, 3 -- Alimentos por viaje, y cuántos de más hacen falta para que valga la pena.
local FRIO = { fridge = true, freezer = true }
-- Los valores del juego para cada opción de sandbox: a qué ritmo se pudre la comida y cuánto ayuda la nevera.
local PUDRE, NEVERA = { 1.7, 1.4, 1, 0.7, 0.4 }, { 0.4, 0.3, 0.2, 0.1, 0.03, 0 }
local NO_CADUCA = 1000000

--- El nombre que se lee al abrir el contenedor.
function Puente.nombreContenedor(c)
    return c:getCustomName() or getTextOrNull("IGUI_ContainerTitle_" .. c:getType()) or c:getType()
end

local function lugar(e, jugador, n)
    local x, y = e.sq:getX(), e.sq:getY()
    return { nombre = Puente.nombreContenedor(e.c), n = n, x = x, y = y, z = e.sq:getZ(), distancia = math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), x + 0.5, y + 0.5) + 0.5) }
end

-- Todo lo que el grupo usa, neveras incluidas. Lo marcado como privado no está.
local function contenedores()
    local St, t, visto = los().Storage, {}, {}
    for _, lista in ipairs({ St.containers(), St.coldPlaces() }) do
        for _, e in ipairs(lista) do
            if not visto[e.c] and e.sq then
                visto[e.c] = true
                t[#t + 1] = e
            end
        end
    end
    return t
end

Puente.contenedoresBase = contenedores

--- Días que le quedan a un alimento donde está, o nil si no caduca o está congelado.
function Puente.diasDeComida(it, c)
    if it:isFrozen() or it:isBurnt() or it:getOffAgeMax() >= NO_CADUCA then return nil end
    local ritmo = PUDRE[SandboxVars.FoodRotSpeed or 3] or 1
    if FRIO[c:getType()] and c:isPowered() then ritmo = ritmo * (NEVERA[SandboxVars.FridgeFactor or 3] or 0.2) end
    if ritmo <= 0 then return nil end
    return (it:getOffAgeMax() - it:getAge()) / ritmo
end

-- Cuenta --------------------------------------------------------------------------------------

local foto, proxima = nil, 0
function Puente.recontar() proxima = 0 end

local function apuntar(de, clave, e, d, cuantos)
    local a = de[clave]
    if not a then
        a = { n = 0, mas = 0, en = {} }
        de[clave] = a
    end
    a.n = a.n + (cuantos or 1)
    local n = (a.en[e] or 0) + 1
    a.en[e] = n
    if n > a.mas then a.mas, a.lleno = n, e end
    if not a.d or d < a.d then a.d, a.cerca = d, e end
end

local function mirar(f, e, cosas, d, avisar, hondo)
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        local tipo = it:getFullType()
        local p = LN.Paquetes.LISTA[tipo]
        apuntar(f.tipos, tipo, e, d)
        if p then apuntar(f.cerrados, p.da, e, d, p.n) end
        if instanceof(it, "Food") then
            if it:isRotten() then apuntar(f.comida, "podrida", e, d)
            elseif not it:isBurnt() then
                if it:isCooked() then apuntar(f.comida, "hecha", e, d) end
                local dias = avisar > 0 and Puente.diasDeComida(it, e.c)
                if dias and dias <= avisar then apuntar(f.comida, "pronto", e, d) end
            end
        elseif hondo < BOLSAS and instanceof(it, "InventoryContainer") then mirar(f, e, it:getItemContainer():getItems(), d, avisar, hondo + 1) end
    end
end

--- Cuenta la despensa por partes. Devuelve un paso como los de Puente.recorrerCajas.
function Puente.contarDespensa(jugador)
    if not Puente.tiene("despensa") or not los().Auto.hasBase() then return function()
        foto = nil
        return true
    end end
    local f, avisar = { tipos = {}, cerrados = {}, comida = {} }, LN.Config.valor("CaducaDias")
    return Puente.recorrerCajas(contenedores(), function(e)
        mirar(f, e, e.c:getItems(), IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), e.sq:getX(), e.sq:getY()), avisar, 0)
    end, function() foto, proxima = f, getTimestampMs() + CONTAR_MS end)
end

local function mirarTodo(jugador)
    local ahora = getTimestampMs()
    if foto and ahora < proxima then return foto end
    proxima, foto = ahora + CONTAR_MS, nil
    Puente.contarDespensa(jugador)()
    return foto
end

--- La comida de la base: { total, lugar, pronto, podrida }. lugar: donde hay más comida hecha o, si no
-- queda, donde irá la próxima. pronto y podrida: { total, lugar } o nil.
function Puente.comidaHecha(jugador)
    local f = mirarTodo(jugador)
    if not f then return nil end
    local function resumen(a) return a and { total = a.n, lugar = lugar(a.lleno, jugador, a.mas) } or nil end
    local t = resumen(f.comida.hecha) or { total = 0 }
    if t.total == 0 then
        local o, c, sq = los().Storage.targetFor("usefirst", jugador:getX(), jugador:getY())
        t.lugar = o and lugar({ c = c, sq = sq }, jugador, 0) or nil
    end
    local mesa = Puente.tiene("mesa") and Puente.servidos(jugador)
    if mesa then t.total, t.lugar = t.total + mesa.total, mesa.lugar end
    t.pronto, t.podrida = resumen(f.comida.pronto), resumen(f.comida.podrida)
    return t
end

local categoria = {}
local function categoriaDe(tipo)
    if categoria[tipo] == nil then
        local c = LN.Categorias.buscar(Puente.queEs(tipo))
        categoria[tipo] = c and c.clave or false
    end
    return categoria[tipo]
end

--- El id de la categoría de un objeto, o nil.
function Puente.categoriaDe(tipo)
    local clave = categoriaDe(tipo)
    return clave and LN.Categorias.de(clave).id or nil
end

--- Cuánto hay de cada clave ("t:Base.Nails", "c:comida") y el contenedor más cercano que lo tiene.
-- Solo salen las que hay: { [clave] = lugar }. De un objeto se cuenta también lo que está en cajas cerradas: su lugar trae
-- en sueltos lo que se puede usar ya.
function Puente.guardados(claves, jugador)
    local f, t = mirarTodo(jugador), {}
    if not f then return t end
    if not f.grupos then
        f.grupos = {}
        for tipo, a in pairs(f.tipos) do
            local c = categoriaDe(tipo)
            local g = c and f.grupos[c]
            if c and not g then f.grupos[c] = { n = a.n, d = a.d, cerca = a.cerca }
            elseif g then
                g.n = g.n + a.n
                if a.d < g.d then g.d, g.cerca = a.d, a.cerca end
            end
        end
    end
    for _, clave in ipairs(claves) do
        local tipo = LN.Categorias.objetoDe(clave)
        local a, b = tipo and f.tipos[tipo] or f.grupos[clave], tipo and f.cerrados[tipo]
        if a or b then
            t[clave] = lugar((a or b).cerca, jugador, (a and a.n or 0) + (b and b.n or 0))
            t[clave].sueltos = a and a.n or 0
        end
    end
    return t
end

-- Dónde se deja la comida hecha ------------------------------------------------------------------
-- Es la marca «usefirst» de LOS, la misma que se pone en su ventana de almacenes.

--- Contenedores de una casilla que sirven: { { n, c, nombre, si } }. n: objeto; c: cuál de los suyos.
function Puente.despensasEn(x, y, z)
    local St, t = los().Storage, {}
    local sq = Puente.tiene("despensa") and St.inBase(x, y) and getCell():getGridSquare(x, y, z)
    if not sq then return t end
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        for k = 0, o:getContainerCount() - 1 do
            local c = o:getContainerByIndex(k)
            if c and c:getType() ~= "freezer" and not St.cooksIn(c) and not St.GARBAGE[c:getType()] and not St.isPrivate(o, k) then
                local marca = St.markOf(o, k)
                t[#t + 1] = { n = i, c = k, nombre = Puente.nombreContenedor(c), si = marca ~= nil and marca.types ~= nil and marca.types.usefirst == true }
            end
        end
    end
    return t
end

--- Elige (o deja de elegir) un contenedor para la comida hecha.
function Puente.marcarDespensa(d)
    for _, e in ipairs(Puente.despensasEn(d.x, d.y, d.z)) do
        if e.n == d.n and e.c == d.c then
            los().Storage.mark(getCell():getGridSquare(d.x, d.y, d.z):getObjects():get(d.n), d.c, "usefirst", d.si == true)
            Puente.recontar()
            return true
        end
    end
    return false
end

-- Congelar lo que sobra ------------------------------------------------------------------------
-- LOS tiene un viaje para pasar comida del congelador a la nevera (cookJob.thaw). Aquí se le da la vuelta:
-- se recoge de la nevera y se deja en el congelador. La persona lo lleva en la mano, no aparece allí.

local function congelable(it) return Puente.cruda(it) and it:canBeFrozen() and not los().Cook.fetchSkip(it) end

local turno = 0
--- Manda a alguien a congelar la comida cruda que pase de lo que se deja a mano. Devuelve su id.
function Puente.congelarSobrante()
    local L, ahora, dejar = los(), getTimestampMs(), LN.Config.valor("CrudaFuera")
    if ahora < turno or dejar == 0 or not Puente.tiene("congelar") or not L.Auto.hasBase() then return nil end
    turno = ahora + CONGELAR_MS
    local hielo, sobra = nil, {}
    for _, e in ipairs(L.Storage.coldPlaces()) do if e.c:getType() == "freezer" and e.c:isPowered() then hielo = hielo or e end end
    if not hielo then return nil end
    for _, e in ipairs(contenedores()) do
        local cosas = e.c:getType() ~= "freezer" and e.c:getItems()
        for i = 0, cosas and cosas:size() - 1 or -1 do
            local it = cosas:get(i)
            if congelable(it) then sobra[#sobra + 1] = { it = it, e = e, dias = Puente.diasDeComida(it, e.c) or 1000 } end
        end
    end
    if #sobra < dejar + HOLGURA then return nil end
    local id = Puente.cocinero()
    if not id then return nil end
    -- Primero lo que antes se estropea, y de un solo contenedor por viaje.
    table.sort(sobra, function(a, b) return a.dias < b.dias end)
    local de, items = sobra[1].e, {}
    for _, s in ipairs(sobra) do
        if s.e == de and #items < math.min(LOTE, #sobra - dejar) and hielo.c:hasRoomFor(L.Bodies.byId[id], s.it) then items[#items + 1] = s.it end
    end
    if #items == 0 then return nil end
    local br = L.Brain.state[id]
    br.cookIdleUntil = nil
    br.cookJob = {
        stage = "gather", kind = "stove", gets = { { obj = de.obj, c = de.c, sq = de.sq, items = items } }, items = items,
        thaw = { obj = hielo.obj, c = hielo.c, sq = hielo.sq }, at = ahora, tries = 0,
    }
    LN.info("Despensa: %s lleva %d alimentos al congelador", tostring(id), #items)
    return id
end

return Puente
