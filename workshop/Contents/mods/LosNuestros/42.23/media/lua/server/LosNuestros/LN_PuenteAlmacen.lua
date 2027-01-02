-- Adaptador, parte del almacén: que cada cosa acabe en su sitio. Enhanced guarda equipo y cargas de maletero en
-- cualquier contenedor con hueco cuando el suyo está lleno, heladeras incluidas; aquí se le ocultan mientras
-- guarda. También mira qué contenedores están llenos, qué hay fuera de lugar y qué es basura.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"
require "LosNuestros/LN_PuenteMedidor"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local FRIO = { fridge = true, freezer = true }
local COMIDA = { dryfood = true, freshfood = true, usefirst = true, water = true }
-- Lo que se ponen, empuñan o cargan: los contenedores que Enhanced puede usar al cambiar el equipo de alguien.
-- El número es el orden: la ropa primero, que es lo que más se guarda.
local EQUIPO = { clothing = 1, anything = 2, melee = 3, guns = 3, gunparts = 4, magazines = 4, ammo = 4, reloading = 4, tools = 4, explosives = 4 }
local SIN_MARCA = 2
local TAREAS = { gear_autoequip = true, gear_ground_gun = true }
local LLENO, HUECO = 0.94, 1 -- Parte ocupada desde la que cuenta como lleno, y peso libre que hace falta.
local CASI_VACIO = 2         -- Objetos con los que un contenedor aún se puede dedicar a otra cosa.
local MEDIO = 0.6            -- Hasta aquí ocupado, uno nuestro admite otra categoría.
local TIPOS_JUNTOS = 4
local SOBRA = 0.1            -- Peso libre por debajo del cual no se intenta guardar nada en un contenedor.
local AL_ANDAR = 1500        -- Milisegundos entre cálculos de quien va de camino al maletero o al almacén.
local VALE = 2000            -- Milisegundos que dura la lista de casillas con marca, por si alguien la cambia por otro lado.

-- Recordar -------------------------------------------------------------------------------------
-- LOS busca la marca de un mueble entre todas las de la base. Lo hace por cada mueble al listar los que no tienen,
-- y su ventana del almacén, en cada fotograma: con muchas cajas sin configurar el juego se arrastra.

local casillas, deMarcas, caduca = {}, nil, 0
local cambios = 0

-- Un número por casilla: en cada fotograma no conviene crear textos.
local function casillaDe(x, y, z) return (x * 65536 + y) * 128 + z end

local function hayMarcaEn(marcas, sq)
    local ahora = getTimestampMs()
    if deMarcas ~= marcas or ahora >= caduca then
        casillas, deMarcas, caduca = {}, marcas, ahora + VALE
        for _, m in pairs(marcas) do if type(m) == "table" and m.x then casillas[casillaDe(m.x, m.y, m.z)] = true end end
    end
    return casillas[casillaDe(sq:getX(), sq:getY(), sq:getZ())]
end

--- LOS guarda las marcas por casilla y puesto en la pila. Si en ese puesto hubo otro mueble, su marca vieja sigue ahí:
-- escribe en ella, no la reconoce como del nuevo y la caja se queda siempre sin configurar. Se quita antes de marcar;
-- si el mueble viejo sigue en la casilla, en otro puesto, se le lleva la suya.
local function quitarVieja(obj, k)
    local St, sq = los().Storage, obj and obj:getSquare()
    local c = sq and obj:getContainerByIndex(k)
    if not c or St.markOf(obj, k) then return end
    local base, puestos, n = sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() .. "," .. k, {}, 0
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        if o:getContainerCount() > k then
            n = n + 1
            puestos[o] = n
        end
    end
    local function claveEn(puesto) return puesto == 1 and base or base .. ":" .. puesto end
    local marcas, clave = St.marks(), claveEn(puestos[obj] or 1)
    local vieja = marcas[clave]
    if type(vieja) ~= "table" or not vieja.ctype or vieja.ctype == c:getType() then return end
    local de = St.boxOfMark(vieja)
    marcas[clave] = nil
    if de and puestos[de] and not marcas[claveEn(puestos[de])] then
        vieja.slot = puestos[de]
        marcas[claveEn(vieja.slot)] = vieja
    end
    deMarcas, cambios = nil, cambios + 1
    LN.info("Almacen: marca vieja de %s quitada en %s", tostring(vieja.ctype), clave)
end

--- La marca de un mueble solo puede ser una de su casilla: si no hay ninguna, no hace falta que LOS la busque.
function Puente.acelerarMarcas()
    local St = los().Storage
    if not Puente.tiene("almacen") or St.lnRapida then return end
    St.lnRapida = true
    local markOf = St.markOf
    St.markOf = function(obj, k)
        local sq = obj and obj:getSquare()
        if not sq or not hayMarcaEn(St.marks(), sq) then return nil end
        return markOf(obj, k)
    end
    for _, nombre in ipairs({ "mark", "setPrivate", "clearMark" }) do
        local antes = St[nombre]
        St[nombre] = function(obj, k, ...)
            if nombre ~= "clearMark" then LN.intentar("Marca vieja", quitarVieja, obj, k or 0) end
            antes(obj, k, ...)
            deMarcas, cambios = nil, cambios + 1
        end
    end
end

-- Mientras dura una función los muebles no cambian, salvo que ella misma marque alguno (cambios).

local dentro = false

-- Las listas de cajas duran algo más que un fotograma: LOS recuerda las suyas 20 segundos, pero vuelve a filtrarlas cada vez.
local LISTAS_MS = 1000
local listas = { hasta = 0 }
local function listasDe(base)
    local ahora = getTimestampMs()
    if listas.cambios ~= cambios or listas.base ~= base or ahora >= listas.hasta or listas.hasta > ahora + LISTAS_MS then
        listas = { hasta = ahora + LISTAS_MS, cambios = cambios, base = base }
    end
    return listas
end
function Puente.olvidarListas() listas = { hasta = 0 } end

--- Ejecuta fn(...) preguntando a LOS una sola vez por cada mueble.
local function recordando(fn, ...)
    if dentro then return fn(...) end
    local St = los().Storage
    local antes = { markOf = St.markOf, boxOfMark = St.boxOfMark, looseBoxes = St.looseBoxes, containers = St.containers }
    local marcas, muebles, visto = {}, {}, cambios
    local l = listasDe(St.base())
    local function alDia()
        if visto ~= cambios then marcas, muebles, visto, l = {}, {}, cambios, listasDe(St.base()) end
    end
    St.markOf = function(obj, k)
        if not obj then return nil end
        alDia()
        local de, i = marcas[obj], k or 0
        if not de then
            de = {}
            marcas[obj] = de
        end
        if de[i] == nil then de[i] = antes.markOf(obj, i) or false end
        return de[i] or nil
    end
    St.boxOfMark = function(marca)
        alDia()
        local r = muebles[marca]
        if not r then
            r = {}
            r.o, r.c, r.sq = antes.boxOfMark(marca)
            muebles[marca] = r
        end
        return r.o, r.c, r.sq
    end
    St.looseBoxes = function()
        alDia()
        l.sueltos = l.sueltos or antes.looseBoxes()
        local t = {} -- LOS ordena la que recibe: a cada uno, la suya.
        for i, e in ipairs(l.sueltos) do t[i] = e end
        return t
    end
    St.containers = function()
        alDia()
        l.todos = l.todos or antes.containers()
        return l.todos
    end
    dentro = true
    local r = { pcall(fn, ...) }
    dentro = false
    for nombre, f in pairs(antes) do St[nombre] = f end
    if not r[1] then error(r[2], 0) end
    return r[2], r[3], r[4]
end

Puente.recordando = recordando

--- Cada superviviente libre repasa decenas de tareas, y casi todas piden la lista de cajas: LOS la rehace entera cada vez. Se le
-- da la misma mientras dura un fotograma, y también al contar las existencias.
function Puente.acelerarPensar()
    local L = los()
    if not Puente.tiene("pensar") or L.lnPensar then return end
    L.lnPensar = true
    for _, x in ipairs({ { L.Brain, "tick" }, { L.Supply, "count" } }) do
        local fn = x[1][x[2]]
        x[1][x[2]] = function(...) return recordando(fn, ...) end
    end
end

-- Guardar bien ---------------------------------------------------------------------------------

local function indiceDe(obj, c)
    for k = 0, obj:getContainerCount() - 1 do if obj:getContainerByIndex(k) == c then return k end end
    return 0
end

--- Los tipos marcados en un contenedor, o nil si no tiene ninguno.
local function tiposDe(marca)
    for _, si in pairs(marca and marca.types or {}) do if si then return marca.types end end
    return nil
end

local function paraEquipo(lista)
    local filas, t = {}, {}
    for i, e in ipairs(lista) do
        if not FRIO[e.c:getType()] then
            local tipos = tiposDe(los().Storage.markOf(e.obj, indiceDe(e.obj, e.c)))
            local orden = not tipos and SIN_MARCA or nil
            for tipo, si in pairs(tipos or {}) do
                local n = si and EQUIPO[tipo]
                if n and (not orden or n < orden) then orden = n end
            end
            if orden then filas[#filas + 1] = { e = e, orden = orden, i = i } end
        end
    end
    table.sort(filas, function(a, b)
        if a.orden ~= b.orden then return a.orden < b.orden end
        return a.i < b.i
    end)
    for _, f in ipairs(filas) do t[#t + 1] = f.e end
    return t
end

--- Los que sirven para cualquier cosa: ni fríos ni reservados a una categoría.
local function deTodo(lista)
    local t = {}
    for _, e in ipairs(lista) do
        local tipos = tiposDe(e.mark)
        if not FRIO[e.c:getType()] and (not tipos or tipos.anything) then t[#t + 1] = e end
    end
    return t
end

--- Una lista de LOS sin los que están llenos, calculada una vez por sitio desde el que se mira.
local function conSitio(fn)
    local listas = {}
    return function(x, y)
        local clave = tostring(x) .. "," .. tostring(y)
        if not listas[clave] then
            local t = {}
            for _, e in ipairs(fn(x, y)) do if e.c:getCapacity() - e.c:getContentsWeight() > SOBRA then t[#t + 1] = e end end
            listas[clave] = t
        end
        return listas[clave]
    end
end

--- Ejecuta fn con los contenedores de LOS filtrados. LOS pregunta antes por el sitio exacto (placeFor), así se
-- sabe qué se está guardando; lo que hace falta filtrar es lo que Enhanced prueba después.
local function filtrando(fn, ...)
    local St = los().Storage
    local antes = { placeFor = St.placeFor, containers = St.containers, markedNearest = St.markedNearest, mains = St.mains, looseBoxes = St.looseBoxes }
    local tipo
    local principales = conSitio(antes.mains)
    St.placeFor = function(clave, ...)
        tipo = clave
        return antes.placeFor(clave, ...)
    end
    St.containers = function(...)
        -- LOS arma esta lista con la de los sueltos, y de aquí también se toman cosas: los llenos cuentan.
        local filtrados = St.looseBoxes
        St.looseBoxes = antes.looseBoxes
        local t = antes.containers(...)
        St.looseBoxes = filtrados
        return paraEquipo(t)
    end
    St.markedNearest = conSitio(function(...) return deTodo(antes.markedNearest(...)) end)
    St.looseBoxes = conSitio(antes.looseBoxes)
    St.mains = function(...)
        local t = {}
        for _, e in ipairs(principales(...)) do if COMIDA[tipo] or not FRIO[e.c:getType()] then t[#t + 1] = e end end
        return t
    end
    local r = { pcall(fn, ...) }
    for nombre, f in pairs(antes) do St[nombre] = f end
    if not r[1] then error(r[2], 0) end
    return r[2], r[3], r[4]
end

local function guardando(fn)
    return function(...)
        if not LN.Config.valor("AlmacenOrdenado") then return recordando(fn, ...) end
        return recordando(filtrando, fn, ...)
    end
end

--- Enhanced decide de nuevo dónde va cada objeto del maletero en cada pensamiento, también de camino. Mientras
-- anda no hace falta: al llegar se queda sin acción y se calcula en el momento.
local function sinRepetir(paso)
    return function(id, npc, br, rec, role, cur, ahora, ...)
        local orden = type(rec) == "table" and rec.order
        if cur and orden and br.trunkJob and cur.tag == orden.kind and ahora < (br.lnMaletero or 0) then return true end
        local r = paso(id, npc, br, rec, role, cur, ahora, ...)
        if orden and ahora then br.lnMaletero = ahora + AL_ANDAR end
        return r
    end
end

--- Las tareas de equipo de Enhanced son locales y se registran por su nombre. Al empezar la partida las vuelve a
-- registrar si cree que no lo están; ahí se cambian por las nuestras. Va antes de OnGameStart.
function Puente.prepararEquipo()
    local L = LastOnesStanding
    local A = L and L.Auto
    local G = A and A.GearBarricade
    if not (G and G._intervalAdded and type(A.registerInterval) == "function") or A.lnEquipo then return false end
    A.lnEquipo = true
    local original = A.registerInterval
    A.registerInterval = function(nombre, ms, fn, ...)
        if TAREAS[nombre] and type(fn) == "function" then fn = guardando(fn) end
        if type(fn) == "function" then fn = Puente.medirTarea(nombre, fn) end
        return original(nombre, ms, fn, ...)
    end
    G._intervalAdded = nil
    return true
end

function Puente.guardarCargas()
    if not Puente.tiene("almacen") then return end
    local T = los().Auto.Trunk
    if T.lnGuardando then return end
    T.lnGuardando = true
    T.step, T.checkAuto = sinRepetir(guardando(T.step)), guardando(T.checkAuto)
    -- Al ponerse un conjunto, Enhanced guarda al momento el arma que sustituye.
    local G = los().Auto.GearBarricade
    if G and type(G.applyOutfit) == "function" then G.applyOutfit = guardando(G.applyOutfit) end
end

-- Qué hay y dónde --------------------------------------------------------------------------------

-- Como LOS: casilla, número de contenedor y, si hay varios muebles apilados, el puesto que ocupa.
local function claveDe(sq, k, puesto) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() .. "," .. k .. (puesto > 1 and ":" .. puesto or "") end

--- El puesto de un mueble entre los de su casilla con contenedor k, y el que ocupa el pedido, si se pide uno.
local function puestoDe(sq, k, obj, pedido)
    local cosas, n = sq:getObjects(), 0
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        if o:getContainerCount() > k then
            n = n + 1
            if o == obj or n == pedido then return n, o end
        end
    end
    return 1, nil
end

local function ocupado(c)
    local cabe = c:getCapacity()
    return cabe > 0 and c:getContentsWeight() / cabe or 1
end

local function libre(c) return c:getCapacity() - c:getContentsWeight() end
local function conHueco(c) return ocupado(c) < LLENO and libre(c) >= HUECO end

local function caja(e)
    local k = indiceDe(e.obj, e.c)
    local puesto = puestoDe(e.sq, k, e.obj)
    return { obj = e.obj, c = e.c, sq = e.sq, k = k, puesto = puesto, clave = claveDe(e.sq, k, puesto), frio = FRIO[e.c:getType()] == true, tipos = tiposDe(los().Storage.markOf(e.obj, k)) }
end

--- Todos los contenedores de la base que usa el grupo. Los privados no están.
local function cajas()
    local St, t, visto = los().Storage, {}, {}
    for _, lista in ipairs({ St.containers(), St.coldPlaces(), St.looseBoxes() }) do
        for _, e in ipairs(lista) do
            if e.obj and e.sq and not visto[e.c] then
                visto[e.c] = true
                t[#t + 1] = caja(e)
            end
        end
    end
    return t
end

Puente.cajasBase = cajas

--- Lo mismo que cajasBase, en varias llamadas: paso(hasta) prepara las que quepan y devuelve si acabó. listo(cajas), al final.
function Puente.juntarCajas(listo)
    local pendientes, t, i, visto = nil, {}, 0, {}
    return function(hasta)
        if not pendientes then
            pendientes = {}
            local St = los().Storage
            for _, lista in ipairs({ St.containers(), St.coldPlaces(), St.looseBoxes() }) do
                for _, e in ipairs(lista) do
                    if e.obj and e.sq and not visto[e.c] then
                        visto[e.c] = true
                        pendientes[#pendientes + 1] = e
                    end
                end
            end
        end
        while i < #pendientes do
            i = i + 1
            if pendientes[i].obj:getSquare() then t[#t + 1] = caja(pendientes[i]) end
            if hasta and getTimestampMs() >= hasta then break end
        end
        if i < #pendientes then return false end
        listo(t)
        return true
    end
end

--- Un paso que recorre las cajas en varias llamadas: paso(hasta) mira las que quepan antes de ese milisegundo y
-- devuelve si acabó. Sin hasta, las mira todas. todas: las de cajas(), si quien llama ya las tiene.
local function recorrer(todas, porCaja, alAcabar)
    local i = 0
    return function(hasta)
        todas = todas or cajas()
        while i < #todas do
            i = i + 1
            porCaja(todas[i], i)
            if hasta and getTimestampMs() >= hasta then break end
        end
        if i < #todas then return false end
        alAcabar(todas)
        return true
    end
end

Puente.recorrerCajas = recorrer

local function tipoDe(it) return los().Auto.isTrashItem(it) and "trash" or los().Storage.typeOf(it) end

--- El mismo criterio que usa Enhanced al ordenar: su categoría, la que la engloba o cualquier comida.
local function admite(tipos, tipo)
    local padre = los().Storage.PARENT[tipo]
    return tipos ~= nil and (tipos[tipo] or padre and tipos[padre] or tipo ~= "water" and COMIDA[tipo] and (tipos.dryfood or tipos.freshfood or tipos.usefirst)) and true or false
end

--- Si algo está donde no debe: en frío sin ser comida, o en un contenedor de otra categoría.
local function malPuesto(b, tipo, it)
    if admite(b.tipos, tipo) then return false end
    if b.frio then return tipo == "trash" or not (COMIDA[tipo] or instanceof(it, "Food")) end
    return b.tipos ~= nil and not b.tipos.anything
end

--- Rellena f = { sinSitio = { { tipo, n } }, fuera, basura, cubos, cubosLlenos }. sinSitio: categorías sin hueco, de la
-- que más cosas tiene mal puestas a la que menos. fuera: cuántas cosas están donde no deben. Devuelve un paso.
function Puente.revisor(f, todas)
    f.fuera, f.basura, f.cubos, f.cubosLlenos, f.sinSitio = 0, 0, 0, 0, {}
    local mal, marcados, hueco = {}, {}, {}
    return recorrer(todas, function(b)
        local cabe = conHueco(b.c)
        for tipo, si in pairs(b.tipos or {}) do
            if si then marcados[tipo], hueco[tipo] = true, hueco[tipo] or cabe end
        end
        local esCubo = b.tipos and b.tipos.trash
        if esCubo then f.cubos, f.cubosLlenos = f.cubos + 1, f.cubosLlenos + (cabe and 0 or 1) end
        local cosas = b.c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            local tipo = tipoDe(it)
            if tipo == "trash" and not esCubo then f.basura = f.basura + 1 end
            if tipo and malPuesto(b, tipo, it) then
                f.fuera = f.fuera + 1
                if tipo ~= "trash" then mal[tipo] = (mal[tipo] or 0) + 1 end
            end
        end
    end, function()
        local falta = {}
        for tipo in pairs(marcados) do if tipo ~= "trash" and not hueco[tipo] then falta[tipo] = mal[tipo] or 0 end end
        for tipo, n in pairs(mal) do
            local padre = los().Storage.PARENT[tipo]
            if not hueco[tipo] and not (padre and hueco[padre]) and not (COMIDA[tipo] and tipo ~= "water") then falta[tipo] = n end
        end
        -- Los almacenes principales reciben de todo: con ellos llenos hace falta otro para lo que no tiene categoría.
        local principales = los().Storage.mains(0, 0)
        local cabe = #principales == 0 or hueco.anything
        for _, e in ipairs(principales) do cabe = cabe or conHueco(e.c) end
        if not cabe then falta.anything = falta.anything or 0 end
        for tipo, n in pairs(falta) do f.sinSitio[#f.sinSitio + 1] = { tipo = tipo, n = n } end
        table.sort(f.sinSitio, function(a, b)
            if a.n ~= b.n then return a.n > b.n end
            return a.tipo < b.tipo
        end)
    end)
end

--- Los contenedores de basura de la base sin hueco.
function Puente.cubosLlenos(todas)
    local t = {}
    for _, b in ipairs(todas or cajas()) do if b.tipos and b.tipos.trash and not conHueco(b.c) then t[#t + 1] = b end end
    return t
end

function Puente.nombreTipo(tipo) return los().Storage.typeLabel(tipo) end

-- Dar más sitio -------------------------------------------------------------------------------------

local function cuantos(tipos)
    local n = 0
    for _, si in pairs(tipos or {}) do if si then n = n + 1 end end
    return n
end

local function losQueSi(tipos)
    local t = {}
    for tipo, si in pairs(tipos or {}) do if si then t[tipo] = true end end
    return t
end

local function iguales(a, b)
    for tipo in pairs(a) do if not b[tipo] then return false end end
    for tipo in pairs(b) do if not a[tipo] then return false end end
    return true
end

--- Si un contenedor sigue como lo dejó el mod: el mismo tipo de mueble y las categorías que le puso, ni una más ni una
-- menos. Si no, es del jugador. nil: su sitio no está cargado. Devuelve también el mueble.
function Puente.sigueNuestra(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return nil end
    local _, o = puestoDe(sq, p.k, nil, p.puesto)
    if not o or o:getContainerByIndex(p.k):getType() ~= p.ctype then return false end
    local marca = los().Storage.markOf(o, p.k)
    return marca ~= nil and not marca.private and iguales(losQueSi(marca.types), p.puso), o
end

-- Donde hubo otro mueble puede quedar su marca vieja: LOS escribe en ella y el nuevo sigue sin marcar.
local noSeMarcan = {}

--- Dedica un contenedor a una categoría: uno de los que ya eligió el mod si le queda sitio, o el mayor de los
-- vacíos sin marcar. nuestras: { [clave] = datos }. Devuelve { clave, x, y, z, k, puesto, ctype, nombre, puso } o nil si no hay ninguno.
function Puente.ampliar(tipo, nuestras)
    local St, mejor, nota = los().Storage, nil, nil
    local todas = cajas()
    for _, b in ipairs(todas) do
        if not b.frio and not noSeMarcan[b.c] and not Puente.apartado(b.sq) and libre(b.c) >= HUECO * 5 then
            local propia = nuestras[b.clave] and Puente.sigueNuestra(nuestras[b.clave]) and b.tipos and not b.tipos.anything and tipo ~= "anything" and cuantos(b.tipos) < TIPOS_JUNTOS and ocupado(b.c) <= MEDIO
            local vacia = not b.tipos and not St.mainOf(b.obj, b.k) and St.markOf(b.obj, b.k) == nil and b.c:getItems():size() <= CASI_VACIO
            local n = (propia or vacia) and libre(b.c) + (propia and 1000 or 0)
            if n and (not nota or n > nota) then mejor, nota = b, n end
        end
    end
    if not mejor then return nil end
    -- El nombre se mira antes: al marcarlo, LOS le pone el de la categoría.
    local d = { clave = mejor.clave, x = mejor.sq:getX(), y = mejor.sq:getY(), z = mejor.sq:getZ(), k = mejor.k, puesto = mejor.puesto, ctype = mejor.c:getType(), nombre = Puente.nombreContenedor(mejor.c) }
    St.mark(mejor.obj, mejor.k, tipo, true)
    local puestos = tiposDe(St.markOf(mejor.obj, mejor.k))
    if not (puestos and puestos[tipo]) then
        noSeMarcan[mejor.c] = true
        local otra = false
        for _, b in ipairs(todas) do otra = otra or b.clave == mejor.clave and b.tipos ~= nil end
        if not otra then nuestras[mejor.clave] = nil end
        LN.info("Almacen: %s no se deja marcar", mejor.clave)
        return Puente.ampliar(tipo, nuestras)
    end
    d.puso = losQueSi(puestos)
    return d
end

--- Le quita las categorías a un contenedor, solo si sigue como lo dejó el mod.
function Puente.desmarcar(d)
    local si, o = Puente.sigueNuestra(d)
    if si then los().Storage.clearMark(o, d.k) end
    return si == true
end

--- Que vuelvan a mirar ya qué hay que ordenar.
function Puente.ordenarYa()
    los().Auto.BaseSort.invalidate(true)
end

-- Basura -------------------------------------------------------------------------------------------------

-- Lo que nadie va a usar. La lista es la de Enhanced: se puede cambiar con clic derecho en el objeto.
local BASURA = {
    "TinCanEmpty", "PopEmpty", "Pop2Empty", "Pop3Empty", "BeerCanEmpty", "BeerEmpty", "WaterRationCanEmpty", "MayonnaiseEmpty", "RemouladeEmpty",
    "GardeningSprayEmpty", "SmashedBottle", "FishingTrash", "Receipt", "Cockroach", "DeadRat", "DeadRatBaby", "DeadMouse", "DeadMousePups",
}
local BOTELLAS = { ["Base.WaterBottle"] = true, ["Base.PopBottle"] = true, ["Base.PopBottleRare"] = true, ["Base.BeerBottle"] = true, ["Base.MilkBottle"] = true }

--- Añade nuestra lista a la de Enhanced. Se hace una sola vez por partida: lo que quites no vuelve.
function Puente.ponerBasura()
    if not Puente.tiene("basura") then return false end
    for _, tipo in ipairs(BASURA) do los().Auto.setTrashItemType("Base." .. tipo, true) end
    local todos = getScriptManager():getAllItems()
    for i = 0, todos:size() - 1 do
        local tipo = todos:get(i):getFullName()
        if string.find(tipo, "^Base%.%w+Seed%d*_Empty$") then los().Auto.setTrashItemType(tipo, true) end
    end
    return true
end

--- Marca para basura los cubos de la base que nadie marcó. ya: { [clave] = true } de los que se marcaron alguna vez.
-- alAcabar(cuántos). Devuelve un paso, como los de Puente.recorrerCajas.
function Puente.marcarCubos(ya, alAcabar)
    if not Puente.tiene("basura") then return function() return true end end
    local St, n = los().Storage, 0
    return Puente.recorrerBase(function(sq, cosas)
        local puestos = nil
        for _, o in ipairs(cosas) do
            for k = 0, o:getContainerCount() - 1 do
                puestos = puestos or {}
                puestos[k] = (puestos[k] or 0) + 1
                local c = o:getContainerByIndex(k)
                local clave = c and St.GARBAGE[c:getType()] and claveDe(sq, k, puestos[k])
                if clave and not ya[clave] and not St.isPrivate(o, k) then
                    ya[clave] = true
                    if not tiposDe(St.markOf(o, k)) then
                        St.mark(o, k, "trash", true)
                        n = n + 1
                    end
                end
            end
        end
    end, function() alAcabar(n) end)
end

local TRAPO = { ["Base.RippedSheets"] = true, ["Base.RippedSheetsDirty"] = true }
local sobran, trapos = {}, {}
local contando = false -- Mientras se cuenta, lo apuntado la vez anterior no influye.

--- Prendas de tela que sobran y se van a rasgar: { { it, c, sq } }.
function Puente.paraTrapos() return trapos end

local function vacia(it)
    local f = BOTELLAS[it:getFullType()] and it:getFluidContainer()
    return f ~= nil and f ~= false and f:isEmpty() == true
end

-- De verdad para pelear: un destornillador o un lápiz también son armas para el juego, pero no sobran.
local ARMAS = { melee = true, guns = true }

--- Las botellas vacías que pasan del mínimo cuentan como basura; el resto se queda para llenarlas de agua.
-- topes: { ropa, armas, trapos }: iguales que se guardan (0: todas) y trapos hasta los que se rasga ropa; sin él no se
-- miran. Se quedan las mejores de fuera del cubo: si lo tirado contase igual, irían y volverían sin fin. Lo roto sobra
-- siempre; lo favorito, nunca. Devuelve un paso.
function Puente.contador(minimo, topes, todas)
    local nuevas, telas, enCubo = {}, {}, {}
    local quedan, tipos, rotas, n = minimo, {}, {}, 0
    local faltan = topes and Puente.tiene("trapos") and topes.trapos or 0

    -- Lo que sobra va a la basura, salvo la ropa de tela mientras falten trapos.
    local function sobra(it, b)
        if faltan > 0 and instanceof(it, "Clothing") and it:hasTag(ItemTag.RIP_CLOTHING_COTTON) then
            nuevas[it], telas[#telas + 1] = "trapos", { it = it, c = b.c, sq = b.sq }
            faltan = faltan - 1
        else nuevas[it] = "resto" end
    end
    local function botella(it) if quedan > 0 then quedan = quedan - 1 else nuevas[it] = true end end
    local function apuntar(it, b, cubo)
        local arma = instanceof(it, "HandWeapon")
        if not arma and not instanceof(it, "Clothing") or it:isFavorite() then return end
        if it:isBroken() then
            rotas[#rotas + 1] = { it = it, b = b }
            return
        end
        if arma and not ARMAS[los().Storage.typeOf(it)] then return end
        local t = tipos[it:getFullType()] or {}
        tipos[it:getFullType()], n = t, n + 1
        t[#t + 1] = { it = it, b = b, cubo = cubo, i = n }
    end

    local paso = recorrer(todas, function(b)
        local cubo, cosas = b.tipos ~= nil and b.tipos.trash == true, b.c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if vacia(it) then
                if cubo then enCubo[#enCubo + 1] = it else botella(it) end
            elseif topes then
                if TRAPO[it:getFullType()] then faltan = faltan - 1 end
                apuntar(it, b, cubo)
            end
        end
    end, function()
        for _, it in ipairs(enCubo) do botella(it) end
        for _, r in ipairs(rotas) do sobra(r.it, r.b) end
        for clase, t in pairs(tipos) do
            local tope = instanceof(t[1].it, "Clothing") and topes.ropa or topes.armas
            if tope > 0 and #t > tope then
                table.sort(t, function(a, b)
                    if a.cubo ~= b.cubo then return b.cubo end
                    local x, y = a.it:getCondition(), b.it:getCondition()
                    if x ~= y then return x > y end
                    return a.i < b.i
                end)
                for i = tope + 1, #t do sobra(t[i].it, t[i].b) end
                LN.info("Almacen: sobran %d de %s", #t - tope, clase)
            end
        end
        sobran, trapos = nuevas, telas
    end)
    return function(hasta)
        contando = true
        local ok, r = pcall(paso, hasta)
        contando = false
        if not ok then error(r, 0) end
        return r
    end
end

function Puente.vigilarBotellas()
    if not Puente.tiene("basura") or los().Auto.lnBotellas then return end
    los().Auto.lnBotellas = true
    local original = los().Auto.isTrashItem
    -- Si la llenaron después de contarla, ya no es basura.
    los().Auto.isTrashItem = function(it)
        if original(it) then return not (instanceof(it, "Food") and Puente.paraCompost(it)) end
        return it ~= nil and not contando and (sobran[it] == "resto" or sobran[it] == true and vacia(it))
    end
end

return Puente
