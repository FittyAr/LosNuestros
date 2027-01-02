-- Adaptador, parte de la despensa: qué hay guardado en la base y dónde, qué comida se va a estropear, en qué
-- contenedor se deja la cocinada y congelar la cruda que sobra.

require "LosNuestros/LN_PuenteTrabajo"
require "LosNuestros/LN_Paquetes"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CONTAR_MS, CONGELAR_MS = 3000, 60000
local MIRANDO_MS, TRANQUILO_MS = 10000, 60000 -- Entre cuentas con alguien mirando la página, y sin nadie.
local POR_FOTOGRAMA, VIVA_MS, CERCA = 2, 1000, 40
local BOLSAS = 2          -- Mochilas dentro de mochilas que se miran.
local LOTE, HOLGURA = 4, 3 -- Alimentos por viaje, y cuántos de más hacen falta para que valga la pena.
local FRIO = { fridge = true, freezer = true }
-- Los valores del juego para cada opción de sandbox: a qué ritmo se pudre la comida y cuánto ayuda la nevera.
local PUDRE, NEVERA = { 1.7, 1.4, 1, 0.7, 0.4 }, { 0.4, 0.3, 0.2, 0.1, 0.03, 0 }
local NO_CADUCA = 1000000

--- El nombre que se lee al abrir el contenedor. Una bolsa no tiene objeto detrás y el juego falla al pedirle su nombre propio.
function Puente.nombreContenedor(c)
    return c:getParent() and c:getCustomName() or getTextOrNull("IGUI_ContainerTitle_" .. c:getType()) or c:getType()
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

-- Mirar todo lo guardado son unas décimas de segundo: en el juego se cuenta por trozos, siempre de fondo, y quien pregunta
-- recibe la última cuenta. Lejos de la base vale la última: a medio cargar parecería que falta todo.
local foto, proxima = nil, 0
local haciendo, latido, pedida = nil, nil, 0
function Puente.recontar() proxima = 0 end

local tambien = {}
--- Cuenta también los objetos que cumplan fn: salen como f[nombre].
function Puente.contarTambien(nombre, fn) tambien[#tambien + 1] = { nombre = nombre, fn = fn } end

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

-- Lo que impide comerlo ahora mismo, pero se arregla abriéndolo, descongelándolo o cocinándolo.
local TIENE_ARREGLO = { sealed = true, frozen = true, ["needs cooking"] = true, ["needs a tool to open"] = true }

--- Si un alimento sirve para comer. Ni podrido, ni hierba para los animales, ni sal, chicles o bichos.
function Puente.alimenta(it)
    if LN.Paquetes.LISTA[it:getFullType()] then return not it:isRotten() end -- Una caja de huevos no se come: sus huevos sí.
    local N = los().Needs
    if los().Storage.isAnimalFeed(it) or N.vermin(it) then return false end
    local problema = N.foodProblem(it)
    if problema == "sealed" then return not it:isRotten() end
    return not N.trivial(it) and (problema == nil or TIENE_ARREGLO[problema] == true)
end

-- Lo que se cuenta solo de lo que está a la vista, sin abrir bolsas.
local function sumar(f, it, tipo)
    local cual = Puente.categoriaDe(tipo)
    if cual == "comida" and instanceof(it, "Food") and not Puente.alimenta(it) then cual = nil end
    if cual and not (instanceof(it, "Food") and it:isRotten()) then f.categorias[cual] = (f.categorias[cual] or 0) + 1 end
    for _, x in ipairs(tambien) do if x.fn(it) then f[x.nombre] = f[x.nombre] + 1 end end
end

local function mirar(f, e, cosas, d, avisar, hondo)
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        local tipo = it:getFullType()
        local p = LN.Paquetes.LISTA[tipo]
        if hondo == 0 then sumar(f, it, tipo) end
        apuntar(f.tipos, tipo, e, d)
        if p then apuntar(f.cerrados, p.da, e, d, p.n) end
        if instanceof(it, "Food") then
            if it:isRotten() then apuntar(f.comida, "podrida", e, d)
            elseif not it:isBurnt() then
                if it:isCooked() then apuntar(f.comida, "hecha", e, d) end
                if Puente.cruda(it) then f.comida.cruda = f.comida.cruda or { n = 1, lleno = e, mas = 1 } end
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
    local f, avisar = { tipos = {}, cerrados = {}, comida = {}, categorias = {}, muebles = 0 }, LN.Config.valor("CaducaDias")
    for _, x in ipairs(tambien) do f[x.nombre] = 0 end
    local visto, otros = {}, {}
    local todos = contenedores()
    for _, e in ipairs(todos) do visto[e.c] = true end
    -- Los maleteros y montones que el grupo usa de almacén cuentan para las reservas, pero no hay un mueble al que mandar a nadie.
    f.muebles = los().Storage.eachStore(function(c) if not visto[c] then otros[#otros + 1] = c end end)
    for _, c in ipairs(otros) do todos[#todos + 1] = { suelto = c } end
    return Puente.recorrerCajas(todos, function(e)
        if e.suelto then
            local cosas = e.suelto:getItems()
            for i = 0, cosas:size() - 1 do sumar(f, cosas:get(i), cosas:get(i):getFullType()) end
            return
        end
        mirar(f, e, e.c:getItems(), IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), e.sq:getX(), e.sq:getY()), avisar, 0)
    end, function() foto, proxima = f, getTimestampMs() + CONTAR_MS end)
end

local function viva(ahora) return latido ~= nil and foto ~= nil and (math.abs(ahora - latido) < VIVA_MS or isGamePaused()) end

local function mirarTodo(jugador)
    local ahora = getTimestampMs()
    pedida = ahora
    if foto and (ahora < proxima or viva(ahora)) then return foto end
    proxima, foto = ahora + CONTAR_MS, nil
    Puente.contarDespensa(jugador)()
    return foto
end

--- La última cuenta: { tipos, cerrados, comida, categorias, muebles, … }, o nil sin base.
function Puente.despensa(jugador) return jugador and mirarTodo(jugador) or nil end

--- En cada fotograma: un trozo de la cuenta, si toca.
function Puente.contarDeFondo(ahora)
    latido = ahora
    if not haciendo then
        if ahora < proxima and proxima - ahora <= TRANQUILO_MS then
            -- Alguien abrió la página: no hay que esperar al minuto.
            if ahora - pedida < VIVA_MS and proxima - ahora > MIRANDO_MS then proxima = ahora + MIRANDO_MS end
            return
        end
        proxima = ahora + TRANQUILO_MS
        local jugador = getSpecificPlayer(0)
        if not los().Auto.hasBase() then foto = nil return end
        if not jugador or not Puente.enBase(jugador, CERCA) then return end
        haciendo = Puente.contarDespensa(jugador)
    end
    local h = haciendo
    haciendo = nil -- Si falla, se empieza otra.
    if h(ahora + POR_FOTOGRAMA) then proxima = ahora + TRANQUILO_MS else haciendo = h end
end

--- Al empezar una partida o al cambiar de base.
function Puente.olvidarDespensa() foto, haciendo, proxima = nil, nil, 0 end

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

local turno, buscando = 0, nil

-- Con todo mirado: el viaje de quien cocina.
local function mandarACongelar(hielo, sobra, dejar)
    if #sobra < dejar + HOLGURA then return nil end
    local L, id = los(), Puente.cocinero()
    if not id then return nil end
    -- Primero lo que antes se estropea, y de un solo contenedor por viaje.
    table.sort(sobra, function(a, b) return a.dias < b.dias end)
    local de, items = sobra[1].e, {}
    for _, s in ipairs(sobra) do
        if s.e == de and s.e.c:contains(s.it) and #items < math.min(LOTE, #sobra - dejar) and hielo.c:hasRoomFor(L.Bodies.byId[id], s.it) then items[#items + 1] = s.it end
    end
    if #items == 0 then return nil end
    local br = L.Brain.state[id]
    br.cookIdleUntil = nil
    br.cookJob = {
        stage = "gather", kind = "stove", gets = { { obj = de.obj, c = de.c, sq = de.sq, items = items } }, items = items,
        thaw = { obj = hielo.obj, c = hielo.c, sq = hielo.sq }, at = getTimestampMs(), tries = 0,
    }
    LN.info("Despensa: %s lleva %d alimentos al congelador", tostring(id), #items)
    return id
end

--- Manda a alguien a congelar la comida cruda que pase de lo que se deja a mano. Lo busca por trozos. Devuelve su id.
function Puente.congelarSobrante()
    local L, ahora = los(), getTimestampMs()
    if buscando then
        local b = buscando
        buscando = nil
        if not b(ahora + POR_FOTOGRAMA) then buscando = b end
        return nil
    end
    local dejar = LN.Config.valor("CrudaFuera")
    if ahora < turno or dejar == 0 or not Puente.tiene("congelar") or not L.Auto.hasBase() then return nil end
    turno = ahora + CONGELAR_MS
    local hielo, sobra, sitios = nil, {}, {}
    for _, e in ipairs(L.Storage.coldPlaces()) do if e.c:getType() == "freezer" and e.c:isPowered() then hielo = hielo or e end end
    if not hielo then return nil end
    for _, e in ipairs(contenedores()) do if e.c:getType() ~= "freezer" then sitios[#sitios + 1] = e end end
    local id = nil
    local paso = Puente.recorrerCajas(sitios, function(e)
        local cosas = e.c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if congelable(it) then sobra[#sobra + 1] = { it = it, e = e, dias = Puente.diasDeComida(it, e.c) or 1000 } end
        end
    end, function() id = mandarACongelar(hielo, sobra, dejar) end)
    if paso(ahora + POR_FOTOGRAMA) then return id end
    buscando = paso
    return nil
end

return Puente
