-- Un mundo pequeño con casillas, muebles y objetos que se cargan y descargan, y las pruebas de la mudanza.
return function(J)
local M = {}
local MUEBLES = { caja = { peso = 5, cabe = 1 }, nevera = { peso = 20, cabe = 1 }, cama = { peso = 15, red = { "cama", "cama2" } }, cama2 = { peso = 15, red = { "cama", "cama2" } }, pared = { fijo = true }, estante = { fijo = true, cabe = 1 }, lavabo = { peso = 5, agua = true } }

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
        local c = J.bolsa(nombre)
        c.getItemWithID = function(_, id) for _, it in ipairs(c.t) do if it.id == id then return it end end end
        c.setCustomName = function(_, n) c.titulo = n end
        cajas[1] = c
    end
    return {
        es = "IsoObject", c = cajas[1], sprite = nombre, getSprite = function() return sprite(nombre) end, getSquare = function() return sq end, getModData = function() return md end,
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
    local W = { casillas = {}, visible = function() return true end }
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
    getCell = function() return { getGridSquare = function(_, x, y, z) return W.en(x, y, z) end, getZombieList = function() return J.lista({}) end } end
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
    L.Movers.piece = function(o)
        local n = o:getSprite():getName()
        local d, sq = MUEBLES[n], o:getSquare()
        local x = sq:getX()
        if d.red then for i, s in ipairs(d.red) do if s == n then x = x - i + 1 end end n = d.red[1] end
        local p = ISMoveableSpriteProps.new(n)
        return { props = p, sprite = n, x = x, y = sq:getY(), z = 0, multi = d.red ~= nil, name = n }
    end
    ISMoveableSpriteProps = { new = function(n)
        return {
            spriteName = n, type = "Object", weight = MUEBLES[n].peso, sprite = sprite(n), instanceItem = function() return J.algo("Moveables." .. n, 1, { marca = "mueble " .. n }) end,
            pickUpMoveableInternal = function(_, _, sq, o) for i, x in ipairs(sq.objs) do if x == o then table.remove(sq.objs, i) return true end end end,
            placeMoveableInternal = function(_, _, sq, _, nombre) local o = objetoDe(nombre, sq) sq.objs[#sq.objs + 1] = o return o end,
        }
    end }
end

function M.pruebas(P)
    local prueba, igual, L, llamadas = P.prueba, P.igual, P.L, P.llamadas
    local function pide(que) return LN.Canal.pedir("mudanza", { que = que }) end
    local function cuenta() for _ = 1, 400 do J.reloj = J.reloj + 1 LN.Mudanza.avanzar() end end

    -- Base vieja en x 0-9 y nueva en x 1000-1009. Devuelve el mundo.
    local function dosBases()
        P.base() local l = L()
        LN.Estado.datos().mudanza = { bultos = {}, quitar = {}, entregas = {} } LN.Mudanza.empezar()
        local W = M.mundo(l)
        l.zonas = { { x1 = 0, y1 = 0, x2 = 9, y2 = 4 } }
        l.Storage.base = function() return l.zonas and { parts = l.zonas } or nil end
        l.Storage.markOf = function(o) return o.marcaSuya end l.Storage.mark = function(o, _, t) o.marcaSuya = o.marcaSuya or { types = {} } o.marcaSuya.types[t] = true end
        l.Storage.mainOf = function(o) return o.principal and 1 or nil end l.Storage.clearMark = function(o) o.marcaSuya = nil end l.Storage.setPrivate = function(o) o.marcaSuya = { types = {}, private = true } end
        l.Storage.placeFor = function() end l.Storage.typeOf = function() return "tools" end
        l.Items.save = function(it) return { type = it.tipo, marca = it.marca, es = it.es } end
        l.Auto.hasBase = function() return true end l.Auto.isNearBase = function(x) return l.zonas ~= nil and x >= l.zonas[1].x1 - 30 and x <= l.zonas[1].x2 + 30 end
        return W, l
    end
    local function cosa(marca, peso, extra) extra = extra or {} extra.marca = marca return J.algo("Base." .. marca, peso, extra) end
    local function llena(W)
        local mochila = cosa("mochila", 3, { es = "InventoryContainer" }) mochila.dentro:AddItem(cosa("carta", 1))
        W.pon("caja", 1, 1, cosa("clavos", 2), cosa("martillo", 1), mochila).marcaSuya = { types = { tools = true } }
        W.pon("nevera", 3, 1, cosa("carne", 1)).principal = true
        W.pon("cama", 5, 1) W.pon("cama2", 6, 1) W.pon("pared", 0, 0) W.pon("lavabo", 0, 1) W.pon("estante", 8, 1, cosa("libro", 1)) W.en(8, 3):AddWorldInventoryItem(cosa("leña", 4))
    end
    local function limpiar(W) getCell = W.antes LN.Estado.datos().mudanza = { bultos = {}, quitar = {}, entregas = {} } LN.Mudanza.empezar() P.fueraBase() end
    -- Un viaje entero sin pasar por la carretera: alguien llega, carga y vuelve.
    local function viaje(cabida, vuelve)
        local s = { origen = "mudanza", zona = {}, cabida = cabida, gente = { ["1"] = { id = 1 } }, viaje = { fase = "fuera" } }
        local ficha = L().fichas[1] local antes = ficha.order ficha.order = { kind = "expedition", phase = "out" }
        LN.Misiones.revisores.mudanza(s) igual(s.carga, nil, "aún va de camino") igual(ficha.order.escorted, true)
        ficha.order.phase = "search" LN.Misiones.revisores.mudanza(s) igual(s.volver, true) local n = s.carga and #s.carga or 0
        ficha.order = antes LN.Salidas.alCerrar.mudanza(s, { nombres = vuelve == false and {} or { "Ana" }, perdidos = {} })
        return n
    end

    prueba("mudanza: todo llega una vez, con la base vieja lejos", function()
        local W, l = dosBases() llena(W)
        igual(pide("aqui").motivo, "noEdificio") igual(pide("descargar").ok, false) igual(pide("preparar").ok, true) cuenta()
        local m = LN.Mudanza.ver() igual(m.fase, "contada") igual(m.muebles, 3) igual(m.objetos, 6) igual(m.faltan, 0) assert(LN.Canal.esSimple(LN.Canal.pedir("base")))
        igual(pide("preparar").ok, true, "se puede repetir") cuenta() igual(LN.Mudanza.ver().objetos, 6, "sin contar doble")
        -- La base nueva es el edificio en el que está el jugador; la vieja se descarga.
        W.visible = function(x) return x >= 900 end local def = { getX = function() return 1000 end, getY = function() return 0 end, getW = function() return 10 end, getH = function() return 10 end }
        local x = J.jugador.getX J.jugador.getX = function() return 1005 end W.edificio = function(q) return q >= 1000 and { getDef = function() return def end } or nil end
        -- Marcando se puede elegir desde fuera; probar no cambia nada.
        local vista = LN.Canal.pedir("mudanza", { que = "aqui", x = 1001, y = 1, z = 0, probar = true }) igual(vista.ok, true) igual(vista.zona.x1, 997) igual(LN.Mudanza.ver().fase, "contada") igual(LN.Canal.pedir("mudanza", { que = "aqui", x = 990, y = 1, z = 0 }).motivo, "noEdificio")
        igual(pide("aqui").ok, true) igual(l.zonas[1].x1, 997) igual(LN.Mudanza.ver().fase, "activa") igual(pide("cancelar").ok, false) igual(pide("preparar").motivo, "enMudanza")
        local viajes = 0 while #LN.Estado.datos().mudanza.bultos > 0 and viajes < 40 do viaje(12) viajes = viajes + 1 end assert(viajes >= 4 and viajes < 15, viajes) cuenta()
        local n, muebles, t = W.hay(1000, 1040) igual(n, 7, "con lo de la mochila") igual(muebles, 4) for _, k in ipairs({ "clavos", "martillo", "mochila", "carta", "carne", "libro", "leña" }) do igual(t[k], 1, k) end
        local caja for _, s in pairs(W.casillas) do for _, o in ipairs(s.objs) do if s.x > 900 and o.sprite == "caja" then caja = o end end end igual(caja.marcaSuya.types.tools, true)
        -- Al volver a cargarse la vieja, lo llevado desaparece antes de que se pueda usar.
        igual((W.hay(0, 9)), 7) W.visible = function() return true end cuenta() J.reloj = J.reloj + 3000 cuenta() n, muebles, t = W.hay(0, 9) igual(n, 0) igual(muebles, 3, "pared, lavabo y estante") igual(#LN.Estado.datos().mudanza.quitar, 0)
        J.hora = 300 LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 0, "no se vuelve a contar") LN.Mudanza.repasar(J.jugador) igual(LN.Mudanza.ver().fase, nil, "terminada")
        J.jugador.getX = x limpiar(W)
    end)

    prueba("mudanza: a la vista manda lo que hay de verdad", function()
        local W, l = dosBases() llena(W) pide("preparar") cuenta() l.zonas = { { x1 = 1000, y1 = 0, x2 = 1009, y2 = 9 } }
        local d = LN.Estado.datos().mudanza d.fase, d.vieja, d.punto = "activa", { { x1 = 0, y1 = 0, x2 = 9, y2 = 4 } }, { x = 1004, y = 4, z = 0 }
        -- Alguien se llevó los clavos y metió otra cosa en la nevera después de contar.
        local caja, nevera = W.en(1, 1).objs[1], W.en(3, 1).objs[1] caja.c:Remove(caja.c.t[1]) nevera.c:AddItem(cosa("nueva", 1))
        igual(viaje(1000), 5) igual(#d.quitar, 0) igual(#d.bultos, 0) cuenta() local n, _, t = W.hay(1000, 1040) igual(t.clavos, nil) igual(t.carne, 1) igual(n, 6) local _, m, q = W.hay(0, 9) igual(q.nueva, 1, "queda en el suelo, no se pierde") igual(m, 3)
        -- Se cuenta de nuevo lo que quedó, y si no vuelve nadie la carga espera allí.
        J.hora = 400 LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 1) viaje(1000, false) igual(#d.bultos, 1) igual(d.bultos[1].fantasma, true) J.hora = 402 LN.Mudanza.repasar(J.jugador) cuenta() igual(LN.Mudanza.ver().objetos, 1, "sigue apuntada") viaje(1000) cuenta() _, _, t = W.hay(1000, 1040) igual(t.nueva, 1)
        limpiar(W)
    end)

    prueba("mudanza: salen solos en un vehiculo del grupo", function()
        local W, l = dosBases() llena(W) pide("preparar") cuenta() LN.Misiones.empezar() LN.Mudanza.empezar() l.zonas = { { x1 = 30, y1 = 50, x2 = 60, y2 = 70 } }
        local d = LN.Estado.datos().mudanza d.fase, d.vieja, d.punto, d.hora = "activa", { { x1 = 0, y1 = 0, x2 = 9, y2 = 4 } }, { x = 44, y = 60, z = 0 }, J.hora
        local function repasa() J.llamadas = {} LN.Mudanza.repasar(J.jugador) return LN.Mudanza.ver().motivo end
        igual(repasa(), "sinGente", "nadie trabaja en la base") for _, id in ipairs({ 1, 2, 3 }) do l.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
        igual(repasa(), "sinCoche") J.jugador.getY = function() return 0 end J.coche(7, 45) igual(repasa(), "sinPermiso") LN.Canal.pedir("marcarvehiculo", { clave = LN.Puente.cochePorId(7).clave, uso = "grupo" })
        J.hora = 98 igual(repasa(), "horario") J.hora = 106 d.pausa = true igual(repasa(), "pausa") d.pausa = nil
        igual(repasa(), nil) local s = LN.Salidas.abiertas()[1] igual(s.origen, "mudanza") igual(s.cabida, 150) igual(s.viaje ~= nil, true) local n = 0 for _ in pairs(s.gente) do n = n + 1 end igual(n <= 2, true) igual(LN.Mudanza.ver().enCamino, 1)
        assert(LN.Canal.esSimple(LN.Canal.pedir("base"))) igual(#llamadas("send") + #llamadas("volante") > 0, true) limpiar(W)
        -- La página, en cada fase y con cada motivo.
        for _, fase in ipairs({ "", "contada", "activa" }) do for _, m in ipairs({ "pausa", "contando", "nada", "horario", "ausente", "sinCoche", "sinPermiso", "sinGente", "sinGasolina", "sinLlave", "noArranca", "ocupado", "remolcado", "cocheLejos" }) do
            local filas = {} LN.UI.FilasMudanza.seccion(filas, { fase = fase ~= "" and fase or nil, motivo = m, viajes = 1, enCamino = 0, entregas = 1, faltan = 1, quedan = 1, muebles = 1, objetos = 1, peso = 1, contando = m == "nada", punto = { x = 1, y = 1, z = 0 } }, {}) assert(#filas >= 3)
        end end
        local filas, dicho, visto = {}, nil, LN.Mudanza.terminar LN.UI.FilasMudanza.seccion(filas, { fase = "activa", viajes = 1, enCamino = 0, entregas = 0, faltan = 0, quedan = 0, muebles = 1, objetos = 1, peso = 1, punto = { x = 1, y = 1, z = 0 } }, { decir = function(t) dicho = t end, actualizar = function() end })
        local veces = 0 LN.Mudanza.terminar = function() veces = veces + 1 return true end filas[#filas].pulsar() igual(veces, 0, "pide confirmar") igual(dicho, LN.T("Mudanza_Seguro")) filas[#filas].pulsar() igual(veces, 1) LN.Mudanza.terminar = visto
    end)

    prueba("mudanza: por partes, sin sitio y sin muebles", function()
        local W = dosBases() W.pon("caja", 1, 1, cosa("a", 8), cosa("b", 8), cosa("c", 30)) local animal = cosa("gallina", 1, { es = "AnimalInventoryItem" }) W.en(2, 2):AddWorldInventoryItem(animal)
        pide("preparar") cuenta() igual(LN.Mudanza.ver().quedan, 1) local d = LN.Estado.datos().mudanza d.fase, d.vieja, d.punto = "activa", { { x1 = 0, y1 = 0, x2 = 9, y2 = 4 } }, { x = 1004, y = 4, z = 0 } W.visible = function(x) return x > 900 end
        igual(viaje(10), 1) igual(viaje(10), 1) igual(viaje(10), 1) igual(viaje(10), 1, "la caja, al final") igual(viaje(10), 0) local libre = J.casilla
        for x = 980, 1030 do for y = -20, 30 do if x ~= 1004 or y ~= 4 then W.en(x, y).isFree = function() return false end end end end W.en(1004, 4).isFree = function() return false end cuenta() local n, m, t = W.hay(980, 1030) igual(m, 0) igual(t["mueble caja"], 1, "desmontada") igual(n, 4)
        W.visible = function() return true end J.reloj = J.reloj + 5000 cuenta() n, m = W.hay(0, 9) igual(n, 1, "la gallina se queda") igual(m, 0)
        LN.Config.fijar("MudanzaMuebles", false) W.pon("caja", 1, 1, cosa("d", 1)) d.fase = nil pide("preparar") cuenta() igual(LN.Mudanza.ver().muebles, 0) d.fase, d.vieja = "activa", { { x1 = 0, y1 = 0, x2 = 9, y2 = 4 } } viaje(10) _, m = W.hay(0, 9) igual(m, 1, "la caja no se toca") LN.Config.fijar("MudanzaMuebles", true)
        igual(pide("pausa").ok, true) igual(LN.Mudanza.ver().pausa, true) igual(pide("terminar").ok, true) igual(LN.Mudanza.ver().fase, nil) limpiar(W)
    end)
end

return M
end
