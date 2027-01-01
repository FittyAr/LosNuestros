-- Un mundo pequeño con casillas, muebles y objetos que se cargan y descargan, y las pruebas de la mudanza.
return function(J)
local M = {}
local MUEBLES = { caja = { peso = 5, cabe = 1 }, nevera = { peso = 20, cabe = 1 }, cama = { peso = 15, red = { "cama", "cama2" } }, cama2 = { peso = 15, red = { "cama", "cama2" } }, pared = { fijo = true }, estante = { fijo = true, cabe = 1 }, lavabo = { peso = 5, agua = true },
    cama3 = { peso = 15, red = { "cama3", "cama4" } }, cama4 = { peso = 15, red = { "cama3", "cama4" } }, pila = { peso = 5, cabe = 1, alto = 32 }, colector = { peso = 10, recoge = true }, vitrina = { peso = 8, cabe = 1, rompe = true }, emisora = { peso = 4, es = "IsoWaveSignal" } }
local GIROS = { cama = "cama3", cama3 = "cama" }

IsoFlagType = setmetatable({ waterPiped = "agua" }, { __index = function(_, k) return k end })
local function sprite(nombre)
    local d = MUEBLES[nombre]
    return {
        getName = function() return nombre end, getProperties = function() return { has = function(_, k) return (k == "IsMoveAble" and not d.fijo) or (k == "agua" and d.agua == true) end } end,
        getSpriteGrid = function() return d.red and { getWidth = function() return #d.red end, getHeight = function() return 1 end, getSprite = function(_, x) return sprite(d.red[x + 1]) end } or nil end,
    }
end

local function objetoDe(nombre, sq)
    local md, cajas = {}, {}
    if MUEBLES[nombre].cabe then
        local c = J.bolsa(nombre) c.getParent = function() return o or {} end
        c.getItemWithID = function(_, id) for _, it in ipairs(c.t) do if it.id == id then return it end end end
        c.setCustomName = function(_, n) c.titulo = n end
        cajas[1] = c
    end
    return {
        es = MUEBLES[nombre].es or "IsoObject", getDeviceData = function() return { getIsTwoWay = function() return true end } end, c = cajas[1], sprite = nombre, getSprite = function() return sprite(nombre) end, getSquare = function() return sq end, getModData = function() return md end,
        getContainerCount = function() return #cajas end, getContainerByIndex = function(_, i) return cajas[i + 1] end,
    }
end

local numero = 0
--- Un objeto con identificador propio.
function J.algo(tipo, peso, extra)
    numero = numero + 1
    local it = J.cosa(tipo, "tools", peso or 1, extra)
    it.id, it.es = numero, extra and extra.es or "InventoryItem"
    it.getID, it.getType, it.isCustomName, it.getName = function() return it.id end, function() return tipo end, function() return it.nombre ~= nil end, function() return it.nombre end
    it.getRecordedMediaIndex, it.getHaveBeenRepaired, it.hasSharpness, it.setWorldItem = function() return -1 end, function() return 1 end, function() return false end, function() end
    it.setName, it.setCustomName = function(_, n) it.nombre = n end, function() end
    if it.es == "InventoryContainer" then
        it.dentro = J.bolsa("bolsa")
        it.getItemContainer = function() return it.dentro end
    end
    return it
end

--- mundo.zona(x): si la casilla está cargada.
function M.mundo(L)
    local W = { casillas = {}, zombis = {}, animales = {}, visible = function() return true end }
    function W.en(x, y, z)
        if (z or 0) ~= 0 or not W.visible(x) then return nil end
        local k = x .. "," .. y
        local sq = W.casillas[k]
        if not sq then
            sq = { x = x, y = y, objs = {}, suelo = {}, getX = function() return x end, getY = function() return y end, getZ = function() return 0 end }
            sq.getObjects = function() local t = {} for _, o in ipairs(sq.objs) do t[#t + 1] = o end for _, o in ipairs(sq.suelo) do t[#t + 1] = o end return J.lista(t) end
            sq.getWorldObjects = function() return J.lista(sq.suelo) end
            sq.isSolidFloor, sq.HasStairs, sq.isVehicleIntersecting, sq.has = function() return true end, function() return false end, function() return false end, function() return false end
            sq.isFree = function() return #sq.objs == 0 end
            sq.AddWorldInventoryItem = function(_, it)
                local wo = { es = "IsoWorldInventoryObject", getItem = function() return it end, removeFromWorld = function() end }
                wo.removeFromSquare = function() for i, o in ipairs(sq.suelo) do if o == wo then table.remove(sq.suelo, i) return end end end
                sq.suelo[#sq.suelo + 1] = wo
            end
            sq.transmitRemoveItemFromSquare = function() end
            sq.isOutside = function() return y >= 7 end
            sq.getBuilding = function() return W.edificio and W.edificio(x) or nil end
            W.casillas[k] = sq
        end
        return sq
    end
    function W.pon(nombre, x, y, ...)
        local sq = W.en(x, y)
        local o = objetoDe(nombre, sq)
        sq.objs[#sq.objs + 1] = o
        for _, it in ipairs({ ... }) do o.c:AddItem(it) end
        return o
    end
    --- Todo lo que hay entre dos columnas: identidad de cada objeto y número de muebles.
    function W.hay(x1, x2)
        local t, n, m = {}, 0, 0
        for _, sq in pairs(W.casillas) do if sq.x >= x1 and sq.x <= x2 then
            local function ver(it) t[it.marca] = (t[it.marca] or 0) + 1 n = n + 1 if it.dentro then for _, d in ipairs(it.dentro.t) do ver(d) end end end
            for _, o in ipairs(sq.objs) do m = m + 1 if o.c then for _, it in ipairs(o.c.t) do ver(it) end end end
            for _, wo in ipairs(sq.suelo) do ver(wo:getItem()) end
        end end
        return n, m, t
    end
    W.antes = getCell
    getCell = function() return setmetatable({ getGridSquare = function(_, x, y, z) return W.en(x, y, z) end, getZombieList = function() return J.lista(W.zombis) end, getAnimals = function() return J.lista(W.animales) end }, { __index = W.antes() }) end
    return W
end

function M.mods(L)
    local St = L.Storage
    St.setBase = function(x1, y1, x2, y2) L.zonas = { { x1 = x1, y1 = y1, x2 = x2, y2 = y2 } } end
    St.set, St.clear = function(o) o.principal = true end, function(o) o.principal = nil end
    L.eachTile = function(partes, fn) for _, r in ipairs(partes) do for y = r.y1, r.y2 do for x = r.x1, r.x2 do if fn(x, y) then return true end end end end return false end
    L.Items.copyPlain = function(t) return LN.copiar(t) end
    L.Items.make = function(e)
        if e.type == "Base.Roto" then error("no se puede") end
        return J.algo(e.type, e.w, { marca = e.marca, es = e.es })
    end
    L.Movers = L.Movers or {}
    L.Movers.turned = function(s) return GIROS[s] end
    L.Movers.blocked = function(s, x, y)
        for i in ipairs(MUEBLES[s].red or { s }) do
            local sq = getCell():getGridSquare(x + i - 1, y, 0)
            if not sq then return true end
            for _, o in ipairs(sq.objs) do if not (MUEBLES[s].alto and MUEBLES[o.sprite].alto) then return true end end
        end
        return false
    end
    L.Livestock = L.Livestock or {}
    L.corrales = {}
    L.Livestock.pens = function() return L.corrales end
    L.Livestock.penAt = function(x, y) for _, p in ipairs(L.corrales) do if x >= p.x1 and x <= p.x2 and y >= p.y1 and y <= p.y2 then return p end end end
    L.Livestock.addPen = function(x1, y1, x2, y2) table.insert(L.corrales, { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }) end
    DesignationZoneAnimal = { getZone = function(x, y) local z = L.zonaAnimal if z and x >= z.x and x < z.x + 4 and y >= z.y and y < z.y + 4 then return { getX = function() return z.x end, getY = function() return z.y end, getW = function() return 4 end, getH = function() return 4 end } end end }
    L.Movers.piece = function(o)
        local n = o:getSprite():getName()
        local d, sq = MUEBLES[n], o:getSquare()
        local x = sq:getX()
        if d.red then for i, s in ipairs(d.red) do if s == n then x = x - i + 1 end end n = d.red[1] end
        local p = ISMoveableSpriteProps.new(n)
        return { props = p, sprite = n, x = x, y = sq:getY(), z = 0, multi = d.red ~= nil, name = n }
    end
    ISMoveableSpriteProps = { new = function(n)
        local d = MUEBLES[n]
        if not d then return {} end
        return {
            isMultiSprite = d.red ~= nil, isStackable = d.alto ~= nil, isTable = d.alto ~= nil, surface = d.alto, canBreak = d.rompe, pickUpLevel = 0, isWaterCollector = d.recoge,
            spriteName = n, type = "Object", weight = MUEBLES[n].peso, sprite = sprite(n), instanceItem = function() return J.algo("Moveables." .. n, 1, { marca = "mueble " .. n }) end,
            pickUpMoveableInternal = function(_, _, sq, o) for i, x in ipairs(sq.objs) do if x == o then table.remove(sq.objs, i) return true end end end,
            placeMoveableInternal = function(_, _, sq, _, nombre) local o = objetoDe(nombre, sq) sq.objs[#sq.objs + 1] = o return o end,
        }
    end }
end

local numeroAnimal = 0
--- Un animal con lo que se guarda de él. Al quitarlo desaparece de la lista de su mundo.
local function animal(W, x, y, d)
    numeroAnimal = numeroAnimal + 1
    local a = { id = numeroAnimal, d = d or {}, genes = {} }
    local v = { Age = 40, Size = 1, Weight = 30, WoolQuantity = 0, MilkQuantity = 3, PregnancyTime = 0 }
    local datos = { canHaveMilk = function() return true end, setCanHaveMilk = function() end, isPregnant = function() return a.d.prenada == true end, setPregnant = function(_, si) a.d.prenada = si end, setMaleGenome = function() end }
    for k, n in pairs(v) do datos["get" .. k], datos["set" .. k] = function() return v[k] end, function(_, q) v[k] = q end end
    local necesita = {}
    a.getData, a.getStats = function() return datos end, function() return { get = function(_, k) return necesita[k] or 0.1 end, set = function(_, k, q) necesita[k] = q end } end
    a.getAnimalID, a.getAnimalType, a.getBreed = function() return a.id end, function() return a.d.tipo or "cow" end, function() return { getName = function() return "angus" end } end
    a.getCustomName, a.setCustomName, a.getFullName = function() return a.d.nombre end, function(_, n) a.d.nombre = n end, function() return a.d.nombre or "Vaca" end
    a.isFemale, a.setFemale, a.getHealth, a.setHealth, a.isDead, a.isWild, a.setWild = function() return true end, function() end, function() return 1 end, function() end, function() return false end, function() return a.d.salvaje == true end, function() end
    a.getFullGenome = function() return { get = function() end } end
    a.getHutch, a.getX, a.getY, a.getZ, a.addToWorld = function() end, function() return x end, function() return y end, function() return 0 end, function() W.animales[#W.animales + 1] = a end
    a.remove = function() for i, o in ipairs(W.animales) do if o == a then table.remove(W.animales, i) return end end end
    return a
end

function M.pruebas(P)
    local igual, L, llamadas = P.igual, P.L, P.llamadas
    local W, l, guardado, pista
    local VIEJA, NUEVA = { x1 = 0, y1 = 0, x2 = 9, y2 = 9 }, { x1 = 1000, y1 = 0, x2 = 1009, y2 = 9 }
    local function pide(que, d) d = d or {} d.que = que return LN.Canal.pedir("mudanza", d) end
    local function datos() return LN.Estado.datos().mudanza end
    local function cuenta(veces) for _ = 1, veces or 400 do J.reloj = J.reloj + 1 LN.Mudanza.avanzar() end end
    local function pasa(segundos) for _ = 1, segundos do J.reloj = J.reloj + 1000 LN.Mudanza.avanzar() end end
    local function vacia() LN.Estado.datos().mudanza = { bultos = {}, quitar = {}, entregas = {}, plazas = {}, aparcar = {}, cabidaReal = true } LN.Estado.datos().salidas.abiertas = {} LN.Mudanza.empezar() end
    local function en(x, y) J.jugador.getX, J.jugador.getY = function() return x end, function() return y or 1 end end

    -- Base vieja en x 0-9 y nueva en x 1000-1009; al raso desde la fila 7.
    local function dosBases()
        P.base() l = L() guardado = { x = J.jugador.getX, y = J.jugador.getY, cama = l.Beds.isBed, emisora = LN.Puente.buscarEmisora, estado = LN.Puente.estadoEmisora, mapa = transformIntoKahluaTable, defs = AnimalDefinitions, crea = addAnimal, set = l.Storage.set }
        W = M.mundo(l) vacia() l.corrales, l.zonaAnimal = {}, nil
        l.zonas = { LN.copiar(VIEJA) }
        l.Storage.base = function() return l.zonas and { parts = l.zonas } or nil end
        l.Storage.inBase = function(x) return l.zonas ~= nil and x >= l.zonas[1].x1 and x <= l.zonas[1].x2 end
        l.Storage.markOf = function(o) return o.marcaSuya end l.Storage.mark = function(o, _, t) o.marcaSuya = o.marcaSuya or { types = {} } o.marcaSuya.types[t] = true end
        l.Storage.mainOf = function(o) return o.principal and 1 or nil end l.Storage.clearMark = function(o) o.marcaSuya = nil end l.Storage.setPrivate = function(o) o.marcaSuya = { types = {}, private = true } end
        l.Storage.placeFor = function() end l.Storage.typeOf = function() return "tools" end
        l.Items.save = function(it) return { type = it.tipo, marca = it.marca, es = it.es } end
        l.Auto.hasBase = function() return true end l.Auto.isNearBase = function(x) return l.zonas ~= nil and x >= l.zonas[1].x1 - 30 and x <= l.zonas[1].x2 + 30 end
        l.Beds.isBed = function(o) return o.sprite ~= nil and string.sub(o.sprite, 1, 4) == "cama" end
        transformIntoKahluaTable = function() return {} end AnimalDefinitions = { getDef = function() return { getBreedByName = function(_, n) return n end } end }
        addAnimal = function(_, x, y) return animal(W, x, y) end
        LN.Puente.buscarEmisora = function() return { lista = true } end LN.Puente.estadoEmisora = function(o) return o.es == "IsoWaveSignal" and (o.apagada and "apagada" or "lista") or nil end
        W.edificio = function(x) local x1 = x >= 1000 and 1000 or x <= 9 and 0 or nil return x1 and { getDef = function() return { getX = function() return x1 end, getY = function() return 0 end, getW = function() return 10 end, getH = function() return 10 end } end } or nil end
    end
    local function limpiar()
        if not guardado then return end
        getCell, J.jugador.getX, J.jugador.getY, l.Beds.isBed, LN.Puente.buscarEmisora, LN.Puente.estadoEmisora = W.antes, guardado.x, guardado.y, guardado.cama, guardado.emisora, guardado.estado
        transformIntoKahluaTable, AnimalDefinitions, addAnimal = guardado.mapa, guardado.defs, guardado.crea
        l.Storage.set = guardado.set vacia() guardado, l.corrales, l.zonaAnimal, J.coches = nil, {}, nil, {} P.fueraBase()
    end
    local function prueba(nombre, fn)
        P.prueba(nombre, function()
            local ok, e = pcall(fn) pcall(limpiar) if not ok then error(e, 0) end
        end)
    end
    local function cosa(marca, peso, extra) extra = extra or {} extra.marca = marca return J.algo("Base." .. marca, peso, extra) end
    local function llena()
        local mochila = cosa("mochila", 3, { es = "InventoryContainer" }) mochila.dentro:AddItem(cosa("carta", 1))
        W.pon("caja", 1, 1, cosa("clavos", 2), cosa("martillo", 1), mochila).marcaSuya = { types = { tools = true } }
        W.pon("nevera", 3, 1, cosa("carne", 1)).principal = true
        W.pon("cama", 5, 1) W.pon("cama2", 6, 1) W.pon("pared", 0, 0) W.pon("lavabo", 0, 1) W.pon("estante", 8, 1, cosa("libro", 1)) W.en(8, 3):AddWorldInventoryItem(cosa("leña", 4))
        W.pon("colector", 2, 8)
    end
    local function paso(id) for _, p in ipairs(LN.Mudanza.ver().pasos or {}) do if p.id == id then return p end end end
    local function prepara() igual(pide("preparar").ok, true) cuenta() end
    local function elige() en(1005, 4) igual(pide("aqui").ok, true) end
    -- Directo a los viajes, sin pasar por los requisitos.
    local function enViajes(relevo)
        local d = datos() d.fase, d.nueva, d.punto, d.relevo, d.total = "viajes", LN.copiar(NUEVA), { x = 1004, y = 4, z = 0 }, relevo, { bultos = 1, esenciales = 1 }
        if relevo then l.zonas = { LN.copiar(NUEVA) } end return d
    end
    -- Un viaje sin pasar por la carretera: alguien llega, hace lo suyo y vuelve.
    local function llega(s, vuelve)
        local ficha = L().fichas[1] local antes = ficha.order ficha.order = { kind = "expedition", phase = "out" } s.gente = { ["1"] = { id = 1 } }
        LN.Misiones.revisores.mudanza(s) igual(s.volver, nil, "aún va de camino") igual(ficha.order.escorted, true)
        ficha.order.phase = "search" local n, vez = 0, 0
        while not s.volver and vez < 50 do vez = vez + 1 LN.Misiones.revisores.mudanza(s) end assert(s.volver) n = s.carga and #s.carga or 0
        ficha.order = antes LN.Salidas.alCerrar.mudanza(s, { nombres = vuelve == false and {} or { "Ana" }, perdidos = {} })
        for i, o in ipairs(LN.Salidas.abiertas()) do if o == s then table.remove(LN.Salidas.abiertas(), i) end end
        return n
    end
    local function trae(cabida, vuelve) return llega({ origen = "mudanza", zona = {}, sentido = "traer", cabida = cabida, viaje = { fase = "fuera" } }, vuelve) end
    -- Gente trabajando y un vehículo del grupo junto al jugador.
    local function conCoche()
        for _, id in ipairs({ 1, 2, 3 }) do l.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
        en(5, 1) J.coche(7, 8, { cabe = 200 }) LN.Canal.pedir("marcarvehiculo", { clave = LN.Puente.cochePorId(7).clave, uso = "grupo" })
    end

    prueba("mudanza: el plan dice qué falta y empieza sola", function()
        dosBases() llena() en(5, 1)
        igual(pide("aqui").motivo, "sinPlan") igual(pide("repartir").motivo, "sinPlan") igual(pide("siguiente", { grupo = "cajas" }).ok, false) prepara()
        local m = LN.Mudanza.ver() igual(m.fase, "plan") igual(m.muebles, 4) igual(m.objetos, 6) igual(m.faltan, 0) igual(paso("contar").hecho, true) igual(paso("base").hecho, false) igual(paso("cajas").b, "2") igual(paso("camas").b, "1") igual(paso("construido").b, "1") igual(paso("corral"), nil)
        assert(LN.Canal.esSimple(LN.Canal.pedir("base", { parte = "mudanza" }))) igual(pide("repartir").motivo, "sinNueva") igual(pide("aqui").motivo, "mismaBase")
        -- Probar no cambia nada; elegir no quita la base actual.
        local v = pide("aqui", { x = 1001, y = 1, z = 0, probar = true }) igual(v.ok, true) igual(v.zona.x1, 997) igual(datos().nueva, nil) igual(pide("aqui", { x = 500, y = 1, z = 0 }).motivo, "noEdificio")
        elige() igual(l.zonas[1].x1, 0, "la base sigue siendo la misma") igual(datos().nueva.x1, 997)
        -- Zombis y radio.
        local z = { isDead = function() return false end, getX = function() return 1003 end, getY = function() return 3 end } W.zombis = { z } pasa(20) igual(paso("zombis").a, "1") igual(paso("zombis").hecho, false) igual(paso("radioNueva").estado, "sinRadio") igual(paso("radioVieja").hecho, true)
        W.zombis = {} local radio = W.pon("emisora", 1009, 5) radio.apagada = true pasa(40) igual(paso("zombis").hecho, true) igual(paso("radioNueva").estado, "apagada") radio.apagada = nil pasa(40) igual(paso("radioNueva").hecho, true)
        -- Aparcar: separados y cerca.
        igual(pide("aparcar", { x = 1012, y = 1, z = 0, probar = true }).ok, true) igual(#datos().aparcar, 0) igual(pide("aparcar", { x = 1012, y = 1, z = 0 }).ok, true) igual(pide("aparcar", { x = 1013, y = 1, z = 0 }).motivo, "aparcamientoCerca") igual(pide("aparcar", { x = 1200, y = 1, z = 0 }).motivo, "fueraNueva")
        -- La cama se gira; no cabe sobre otra cosa ni fuera de la zona.
        local s = pide("siguiente", { grupo = "camas" }) igual(s.ok, true) igual(#s.formas, 2) igual(#s.formas[1], 2) igual(s.formas[2][1].nombre, "cama3") igual(pide("plaza", { clave = s.clave, x = 1008, y = 5, z = 0, lado = 1 }).motivo, "estorba") igual(pide("plaza", { clave = s.clave, x = 900, y = 5, z = 0, lado = 1 }).motivo, "fueraNueva")
        igual(pide("plaza", { clave = s.clave, x = 1002, y = 5, z = 0, lado = 2, probar = true }).ok, true) igual(paso("camas").a, "0") igual(pide("plaza", { clave = s.clave, x = 1002, y = 5, z = 0, lado = 2 }).ok, true) igual(paso("camas").hecho, true) igual(pide("siguiente", { grupo = "camas" }).motivo, "todoPuesto")
        s = pide("siguiente", { grupo = "construido" }) igual(pide("plaza", { clave = s.clave, x = 1002, y = 2, z = 0, lado = 1, probar = true }).sirve, false, "bajo techo no recoge") igual(pide("plaza", { clave = s.clave, x = 1003, y = 5, z = 0, lado = 1 }).motivo, "estorba", "ahí va la cama")
        igual(LN.Mudanza.ver().fase, "plan") igual(#LN.Mudanza.trazas().piezas, 1) local r = pide("repartir") igual(r.ok, true, r.motivo) igual(r.puestos, 3) for _, q in pairs(datos().plazas) do if q.sprite == "colector" then assert(q.y >= 7, "al raso") end end igual(#LN.Mudanza.trazas().piezas, 4) igual(LN.Trazas == nil or LN.Canal.esSimple(LN.Mudanza.trazas()), true)
        igual(pide("rehacer", { grupo = "cajas" }).ok, true) igual(paso("cajas").hecho, false) pasa(10) igual(LN.Mudanza.ver().fase, "plan") pide("repartir") pasa(10)
        igual(LN.Mudanza.ver().fase, "viajes", "sin pedirlo") igual(l.zonas[1].x1, 0) igual(pide("cancelar").ok, false) igual(pide("preparar").motivo, "enMudanza")
    end)

    prueba("mudanza: todo llega una vez, a su sitio, y la base cambia sola", function()
        dosBases() llena() en(5, 1) LN.Misiones.empezar() LN.Mudanza.empezar() prepara() elige() pide("aparcar", { x = 1012, y = 1, z = 0 }) pide("repartir") local d = enViajes() conCoche()
        W.visible = function(x) return x < 900 end local plazas, s = LN.copiar(d.plazas), nil
        J.hora = 106 d.hora = J.hora LN.Mudanza.repasar(J.jugador) assert(d.carga, LN.Mudanza.ver().motivo) igual(LN.Mudanza.ocupado(d.carga.ids[1]), true) assert(LN.Canal.esSimple(LN.Canal.pedir("base", { parte = "mudanza" }))) J.hora = 108 d.hora = J.hora pasa(6) s = LN.Salidas.abiertas()[1] assert(s, "salen") igual(s.sentido, "llevar") igual(d.carga, nil) igual(s.viaje ~= nil, true)
        igual((W.hay(0, 9)), 0, "a la vista se levanta al cargar") igual(l.zonas[1].x1, 0, "hasta que llega, la base es la vieja") igual(#s.carga, 6)
        -- Al llegar lo último esencial, relevo.
        local principal l.Storage.set = function(o) principal = o return true end
        W.visible = function(x) return x > 900 end en(1005, 4) llega(s) igual(d.relevo, true) igual(l.zonas[1].x1, 1000) igual(s.viaje.casa.x, 1012, "el vehículo se queda allí") igual(d.viajes, 1) local aparca = 0 for _, q in ipairs(LN.Lugares.ver and LN.Estado.datos().lugares.aparcar or {}) do if q.x == 1012 then aparca = aparca + 1 end end igual(aparca, 1)
        pasa(20) local n, muebles, t = W.hay(1000, 1040) igual(n, 7, "con lo de la mochila") igual(muebles, 5, "la cama son dos") for _, k in ipairs({ "clavos", "martillo", "mochila", "carta", "carne", "libro", "leña" }) do igual(t[k], 1, k) end
        for _, q in pairs(plazas) do local hay = false for _, o in ipairs(W.en(q.x, q.y).objs) do hay = hay or o.sprite == q.sprite if o.sprite == "caja" then igual(o.marcaSuya.types.tools, true) end if o.sprite == "nevera" then igual(principal, o, "sigue siendo el principal") end end assert(hay, q.sprite) end
        W.visible = function() return true end d.hora = nil LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().bultos, 0) LN.Mudanza.repasar(J.jugador) igual(LN.Mudanza.ver().fase, nil, "terminada") igual(#d.quitar, 0)
    end)

    prueba("mudanza: cargan caja por caja", function()
        dosBases() W.pon("caja", 1, 1, cosa("a", 2)) W.pon("caja", 3, 1, cosa("b", 2)) en(5, 1) LN.Misiones.empezar() LN.Mudanza.empezar() prepara() local d = enViajes() conCoche() J.hora = 106 d.hora = J.hora LN.Mudanza.repasar(J.jugador) assert(d.carga, LN.Mudanza.ver().motivo)
        local tarea = l.propias.lnTraslado assert(tarea) local br, id, fase = {}, d.carga.ids[1], {} local function c() return { id = id, npc = l.Bodies.byId[id], br = br, rec = l.fichas[id], role = "companion", now = J.reloj } end l.Bodies.byId[id].getVehicle = function() end
        local anda = l.Objectives.walkTo l.Objectives.walkTo = function(_, _, _, _, _, job) fase[job.fase] = true return "there" end
        for _ = 1, 40 do J.reloj = J.reloj + 1000 if tarea.wants(c()) then tarea.run(c()) end LN.Mudanza.avanzar() end l.Objectives.walkTo = anda
        igual(fase.caja, true) igual(fase.coche, true) igual((W.hay(0, 9)), 0) local s = LN.Salidas.abiertas()[1] assert(s) igual(#s.carga, 2)
    end)

    prueba("mudanza: con la base nueva, siguen trayendo", function()
        dosBases() llena() en(5, 1) prepara() local d = enViajes(true) W.visible = function(x) return x >= 900 end en(1005, 4)
        local viajes = 0 while #d.bultos > 0 and viajes < 40 do trae(12) viajes = viajes + 1 end assert(viajes >= 4 and viajes < 15, viajes) cuenta() pasa(20)
        local n, muebles, t = W.hay(980, 1040) igual(n, 7) igual(muebles, 5) for _, k in ipairs({ "clavos", "martillo", "mochila", "carta", "carne", "libro", "leña" }) do igual(t[k], 1, k) end
        -- Al volver a cargarse la vieja, lo llevado desaparece antes de que se pueda usar.
        igual((W.hay(0, 9)), 7) W.visible = function() return true end pasa(5) n, muebles = W.hay(0, 9) igual(n, 0) igual(muebles, 3, "pared, lavabo y estante") igual(#d.quitar, 0)
        d.hora = nil LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 0, "no se vuelve a contar") LN.Mudanza.repasar(J.jugador) igual(LN.Mudanza.ver().fase, nil, "terminada")
    end)

    prueba("mudanza: a la vista manda lo que hay de verdad", function()
        dosBases() llena() en(5, 1) prepara() local d = enViajes(true)
        -- Alguien se llevó los clavos y metió otra cosa en la nevera después de contar: se lleva lo que hay.
        local caja, nevera = W.en(1, 1).objs[1], W.en(3, 1).objs[1] caja.c:Remove(caja.c.t[1]) nevera.c:AddItem(cosa("nueva", 1))
        igual(trae(1000), 6) igual(#d.quitar, 0) igual(#d.bultos, 0) pasa(20) local n, _, t = W.hay(1000, 1040) igual(t.clavos, nil) igual(t.carne, 1) igual(t.nueva, 1) igual(n, 7)
        -- Si no vuelve nadie, la carga espera allí.
        W.pon("caja", 1, 1, cosa("otra", 1)) J.hora = 400 LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 1) trae(1000, false) igual(LN.Mudanza.ver().bultos, 1) igual(d.bultos[1].fantasma, true) J.hora = 402 LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 1, "sigue apuntada") trae(1000) pasa(20) _, _, t = W.hay(1000, 1040) igual(t.otra, 1)
    end)

    prueba("mudanza: dejarla no pierde nada", function()
        dosBases() llena() en(5, 1) prepara() local d = enViajes() trae(1000, false) igual((W.hay(0, 9)), 0) igual(pide("terminar").ok, true) igual(LN.Mudanza.ver().fase, nil) igual(l.zonas[1].x1, 0) pasa(30)
        local n, muebles = W.hay(0, 9) igual(n, 7, "todo vuelve a la vieja") igual(muebles, 8, "a su sitio") igual(W.en(1, 1).objs[1].sprite, "caja") igual(#d.entregas, 0)
        prepara() d = enViajes(true) trae(1000, false) pide("terminar") pasa(30) igual((W.hay(1000, 1040)), 7, "después del relevo, a la nueva")
    end)

    prueba("mudanza: cuándo salen y quién se queda", function()
        dosBases() llena() en(5, 1) LN.Misiones.empezar() LN.Mudanza.empezar() prepara() local d = enViajes() d.hora = 106
        local function repasa() d.hora = J.hora LN.Mudanza.repasar(J.jugador) return LN.Mudanza.ver().motivo end for _, id in ipairs(l.grupo) do LN.Base.asignar(id, false) end J.coches = {}
        J.hora = 106 igual(repasa(), "sinGente", "nadie trabaja en la base") for _, id in ipairs({ 1, 2, 3 }) do l.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
        igual(repasa(), "sinCoche") J.coche(7, 8) igual(repasa(), "sinPermiso") LN.Canal.pedir("marcarvehiculo", { clave = LN.Puente.cochePorId(7).clave, uso = "grupo" })
        J.hora = 98 igual(repasa(), "horario") J.hora = 106 pide("pausa") igual(repasa(), "pausa") pide("pausa") en(500, 1) igual(repasa(), "ausentevieja") en(5, 1)
        d.encargado = 1 igual(repasa(), nil) for _, id in ipairs(d.carga.ids) do assert(id ~= 1, "cuida el huerto") end igual(#d.carga.ids <= 2, true) igual(d.carga.cabida, 50 + 10 * (4 - #d.carga.ids), "el maletero y los asientos libres")
    end)

    prueba("mudanza: por partes, sin sitio, sin muebles y sin oficio", function()
        dosBases() en(5, 1) W.pon("caja", 1, 1, cosa("a", 8), cosa("b", 8), cosa("c", 30)) W.en(2, 2):AddWorldInventoryItem(cosa("gallina", 1, { es = "AnimalInventoryItem" })) W.pon("vitrina", 7, 1, cosa("copa", 1))
        for _, n in pairs(l.Bodies.byId) do n.getPerkLevel = function() return n.nivelDe or 0 end end prepara() igual(LN.Mudanza.ver().quedan, 1) igual(LN.Mudanza.ver().sinOficio, 1) igual(LN.Mudanza.ver().muebles, 1, "la vitrina se rompería")
        l.Bodies.byId[2].nivelDe = 3 LN.Bultos.olvidar() prepara() igual(LN.Mudanza.ver().sinOficio, 0) igual(LN.Mudanza.ver().muebles, 2, "ya hay quien sepa") l.Bodies.byId[2].nivelDe = 0 LN.Bultos.olvidar() prepara()
        local d = enViajes(true) W.visible = function(x) return x > 900 end local n = 0 while #d.bultos > 0 and n < 20 do trae(10) n = n + 1 end igual(n < 9, true, n)
        for x = 980, 1030 do for y = -20, 30 do W.en(x, y).isFree = function() return false end end end pasa(20) local hay, m, t = W.hay(980, 1030) igual(m, 0) igual(t["mueble caja"], 1, "desmontada") igual(t["mueble vitrina"], nil) igual(hay, 5)
        W.visible = function() return true end pasa(5) hay, m = W.hay(0, 9) igual(hay, 1, "la gallina se queda") igual(m, 1, "y la vitrina")
        LN.Config.fijar("MudanzaMuebles", false) W.pon("caja", 1, 1, cosa("d", 1)) pide("terminar") l.zonas = { LN.copiar(VIEJA) } prepara() igual(LN.Mudanza.ver().muebles, 0) enViajes(true) trae(10) _, m = W.hay(0, 9) LN.Config.fijar("MudanzaMuebles", true) igual(m, 2, "la caja no se toca")
    end)

    prueba("mudanza: los animales esperan al corral", function()
        dosBases() en(5, 1) W.pon("caja", 1, 1, cosa("a", 2)) for _, d in ipairs({ { nombre = "Lola", prenada = true }, { salvaje = true } }) do animal(W, 4, 8, d):addToWorld() end prepara() local m = LN.Mudanza.ver() igual(m.animales, 1, "los salvajes no son suyos") igual(m.sinCorral, true) igual(paso("corral").opcional, true)
        elige() l.zonaAnimal = { x = 1004, y = 7 } pasa(40) igual(paso("corral").hecho, true) igual(LN.Mudanza.ver().sinCorral, nil)
        local d = datos() local corral = d.corral d.corral = nil d = enViajes(true) igual(trae(200), 1, "sin corral no viaja") igual(#W.animales, 2) d.corral = corral igual(trae(200), 1) igual(#W.animales, 1) pasa(10) igual(#W.animales, 2) local vaca = W.animales[2] igual(vaca.d.nombre, "Lola") igual(vaca.d.prenada, true) igual(vaca:getX(), 1005)
    end)

    prueba("mudanza: una empezada con la versión anterior", function()
        dosBases() local d = LN.Estado.datos() local antes = d.mudanza d.mudanza = { fase = "activa", bultos = {}, quitar = {}, entregas = {}, punto = { x = 1, y = 1, z = 0 }, vieja = { LN.copiar(NUEVA) } } LN.Estado.MIGRACIONES[29](d) igual(d.mudanza.fase, "viajes") igual(d.mudanza.relevo, true) LN.Mudanza.empezar() igual(d.mudanza.nueva.x1, 0, "la base de ahora es la nueva") assert(LN.Mudanza.ver())
        d.mudanza = { fase = "contada", bultos = {}, quitar = {}, entregas = {} } LN.Estado.MIGRACIONES[29](d) igual(d.mudanza.fase, "plan") LN.Mudanza.empezar() assert(LN.Mudanza.ver().pasos) d.mudanza = antes
    end)

    prueba("mudanza: la página, en cada fase y con cada motivo", function()
        dosBases() llena() en(5, 1) animal(W, 4, 8):addToWorld() prepara() local dicho, ido, h = nil, nil, { abiertas = {} } h.decir, h.irA, h.actualizar = function(t) dicho = t end, function(p) ido = p end, function() end
        local F = LN.UI.FilasMudanza local function dos() local m, a, b = LN.Mudanza.ver(), {}, {} F.lista(a, m, h) F.detalle(b, { mudanza = m, salidas = LN.Canal.pedir("base").salidas }, h) return a, b end
        local a, b = dos() igual(b[1].nombre, LN.T("Mudanza_Paso_base"), "lo primero que falta") local principales = 0 for _, t in ipairs({ a, b }) do for _, f in ipairs(t) do if f.principal then principales = principales + 1 end end end igual(principales, 1)
        for _, p in ipairs(LN.Mudanza.ver().pasos) do h.abiertas.mudanza = p.id a, b = dos() igual(b[1].nombre, LN.T("Mudanza_Paso_" .. p.id)) assert(#b >= 2) end
        h.abiertas.mudanza = "corral" a, b = dos() b[#b].pulsar() igual(ido, "obras") igual(h.abiertas.catalogogrupo, "corrales")
        h.abiertas.mudanza = nil a = dos() a[#a].pulsar() igual(dicho, LN.T("Mudanza_CancelarSeguro")) igual(datos().fase, "plan") a[#a].pulsar() igual(datos().fase, nil) a, b = dos() igual(#b, 5) assert(a[#a].principal) a[#a].pulsar() igual(datos().fase, "plan") cuenta()
        for _, relevo in ipairs({ false, true }) do local d = enViajes(relevo or nil) d.encargado, d.carga = 1, relevo and nil or { coche = "x", nombre = "Camioneta", ids = { 1 }, cabida = 50, lleva = {}, mano = {}, desde = J.hora } a, b = dos() assert(#a >= 5 and #b >= 4)
            local ver = LN.Mudanza.ver for _, m in ipairs({ "pausa", "contando", "nada", "horario", "ausente", "ausentevieja", "corral", "sinCoche", "sinPermiso", "sinGente", "sinGasolina", "sinLlave", "noArranca", "ocupado", "remolcado", "cocheLejos" }) do LN.Mudanza.ver = function() local v = ver() v.motivo, v.faltan, v.quedan, v.sinOficio, v.entregas = m, 1, 1, 1, 1 return v end dos() end LN.Mudanza.ver = ver end
        a, b = dos() local boton for _, f in ipairs(b) do if f.nombre == LN.T("Mudanza_Terminar") then boton = f end end boton.pulsar() igual(dicho, LN.T("Mudanza_Seguro")) igual(datos().fase, "viajes") boton.pulsar() igual(datos().fase, nil)
    end)

    prueba("mudanza: el cursor pasa al siguiente mueble", function()
        dosBases() W.pon("pila", 1, 1, cosa("a", 1)) W.pon("pila", 3, 1, cosa("b", 1)) en(5, 1) prepara() elige() local c = LN.UI.Marcador
        igual(c.empezar({ cual = "plaza", grupo = "camas" }), false, "no hay camas") c.empezar({ cual = "plaza", grupo = "cajas" }) local cur = J.cursor assert(cur) igual(cur.giros, 1) local primera = cur.mueble c.poner(cur, 1002, 2, 0) assert(datos().plazas[primera]) assert(cur.mueble ~= primera)
        c.poner(cur, 1002, 2, 0) igual(paso("cajas").hecho, true, "una encima de la otra") local t = LN.Mudanza.trazas().piezas igual(#t, 2) igual(t[1].alto + t[2].alto, 32)
    end)
end

return M
end
