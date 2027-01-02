-- Pruebas del generador de la base: gasolina de cualquier bidón, encenderlo sin saber de electricidad y luz en toda la base.
return function(J)
local M = {}

function M.mods(L)
    L.Base = { upkeepStep = function(id) J.llamadas[#J.llamadas + 1] = { "llenar", id } return false end }
    L.Power = {
        plan = function() return L.sabe end,
        need = function(g) return g:getFuel() > 0 and g:isConnected() and not g:isActivated() and g:getModData().LOS_Start and "start" or nil end,
    }
end

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local l, mundo, trozos, celda, avisos, alto

    local function trozo(x, y)
        local k = math.floor(x / 8) .. "," .. math.floor(y / 8)
        trozos[k] = trozos[k] or { pos = {}, getMaxLevel = function() return alto end,
            addGeneratorPos = function(t, a, b, c) t.pos[a .. "," .. b .. "," .. c] = { a, b, c } end, removeGeneratorPos = function(t, a, b, c) t.pos[a .. "," .. b .. "," .. c] = nil end }
        return trozos[k]
    end
    local function casilla(x, y, z)
        if x < 0 or y < 0 or x > 70 or z < 0 or z > alto or J.lejos then return nil end
        local k = x .. "," .. y .. "," .. z
        mundo[k] = mundo[k] or {}
        if mundo[k].sq then return mundo[k].sq end
        local sq = J.casilla(x, y)
        mundo[k].sq = sq
        sq.getZ, sq.clave, sq.getChunk, sq.getObjects = function() return z end, k, function() return trozo(x, y) end, function() return J.lista(mundo[k]) end sq.getRoom = function() return J.casa and {} or nil end
        sq.hasGridPower = function() return J.red == true end
        sq.getGenerator = function() for _, o in ipairs(mundo[k]) do if o.es == "IsoGenerator" then return o end end end
        sq.transmitRemoveItemFromSquare = function(_, wo) wo.quitado = true for i, o in ipairs(mundo[k]) do if o == wo then table.remove(mundo[k], i) return end end end
        return sq
    end
    -- Si a una casilla le llega luz, con la regla del juego.
    local function luz(x, y, z)
        local r, v = SandboxVars.GeneratorTileRange or 20, SandboxVars.GeneratorVerticalPowerRange or 3
        for _, p in pairs(trozo(x, y).pos) do if (p[1] - x) ^ 2 + (p[2] - y) ^ 2 <= r * r and math.abs(p[3] - z) <= v then return true end end
        return false
    end
    local function toda(si) for x = 0, 59 do for y = 0, 40 do for z = 0, alto do if luz(x, y, z) ~= si then return false end end end end return true end
    local function pon(x, y, z, o)
        local sq = casilla(x, y, z)
        o.getSquare, o.getObjectIndex = function() return not o.quitado and sq or nil end, function() return o.quitado and -1 or 0 end
        o.getContainerCount, o.getGeneratorPowerConsumption = o.getContainerCount or function() return 0 end, function() return o.gasta or 0 end
        o.checkHaveElectricity = function() avisos = avisos + 1 end
        table.insert(mundo[sq.clave], o)
        return o
    end
    local function generador(x, y, d)
        local md = {}
        d.es, d.getModData = "IsoGenerator", function() return md end
        d.getFuel, d.getFuelPercentage, d.setFuel = function() return d.n end, function() return d.n * 10 end, function(_, n) d.n = n end
        d.isActivated, d.isConnected, d.getCondition = function() return d.on == true end, function() return d.suelto ~= true end, function() return 80 end
        return pon(x, y, 0, d)
    end
    local function gasolina(it, litros)
        local f = { isEmpty = function() return litros <= 0 end, isPureFluid = function(_, q) return q == Fluid.Petrol end, getAmount = function() return litros end }
        it.getFluidContainer = function() return f end
        return it
    end
    local function bidon(litros) local it = gasolina(J.cosa("Base.PetrolCan", "tools", 8), litros) it.setWorldItem = function() end return it end
    local function alSuelo(x, y, it) it:getModData().LOS_Placed = "x" return pon(x, y, 0, { es = "IsoWorldInventoryObject", getItem = function() return it end, getFluidContainer = it.getFluidContainer, removeFromWorld = function() end, removeFromSquare = function() end, setSquare = function() end }) end
    local function pasa(ms) for _ = 1, ms / 200 do J.reloj = J.reloj + 200 LN.Generador.vigilar() end end

    local antes
    local function empieza()
        P.base() l = P.L() mundo, trozos, avisos, alto = {}, {}, 0, 5
        celda = getCell getCell = function() return { getGridSquare = function(_, x, y, z) return casilla(x, y, z) end } end
        antes = { triggerEvent = triggerEvent, todos = {} } triggerEvent = function(q) antes.evento = q end
        l.Storage.base = function() return l.base and { parts = { { x1 = 0, y1 = 0, x2 = 59, y2 = 40 } } } or nil end l.Storage.inBase = function(x) return x >= 0 and x <= 59 end
        J.deposito(l, {}) l.Storage.looseBoxes = function() return antes.cajas or {} end LN.Generador.empezar()
        for _, n in pairs(l.Bodies.byId) do local inv = n:getInventory() inv.getAllEvalRecurse = nil end
    end
    local function acaba() getCell, triggerEvent = celda, antes.triggerEvent J.lejos, J.red, J.casa, J.hora = nil, nil, nil, nil SandboxVars.GeneratorTileRange, SandboxVars.GeneratorVerticalPowerRange = nil, nil LN.Generador.empezar() P.fueraBase() end
    local function caja(...) local c = J.bolsa("crate", ...) c.getAllEvalRecurse = function(_, f) local t = {} for _, it in ipairs(c.t) do if f(it) then t[#t + 1] = it end end return J.lista(t) end return c end
    -- Una persona que piensa en el generador hasta que ya no va a por gasolina.
    local function atiende(id) local npc, br = l.Bodies.byId[id], l.Brain.state[id] or {} l.Brain.state[id] = br
        for _ = 1, 5 do J.reloj = J.reloj + 31000 if not l.Base.upkeepStep(id, npc, br, l.fichas[id], "companion", nil, J.reloj, l.Brain.ctx) then break end end return npc:getInventory(), br end

    prueba("generador: la luz llega a toda la base y se va con el", function()
        empieza() local g = generador(3, 3, { n = 10, on = true }) local comida, edad = J.comida("Base.Steak", {}), 0 comida.updateAge = function() edad = edad + 1 end
        local nevera = J.bolsa("fridge", comida) pon(55, 30, 0, { es = "IsoObject", gasta = 0.08, getContainerCount = function() return 1 end, getContainerByIndex = function() return nevera end }) pon(5, 3, 0, { es = "IsoObject", gasta = 5 })
        LN.Config.fijar("LuzTodaBase", false) pasa(30000) igual(toda(false), true, "apagado el ajuste, solo lo del juego") LN.Config.fijar("LuzTodaBase", true)
        pasa(5000) igual(toda(true), true, "cada casilla y cada planta") assert(edad >= 1, "la comida se pone al día antes") assert(avisos >= 2) igual(antes.evento, "OnElectricityChanged")
        for _, t in pairs(trozos) do for _, p in pairs(t.pos) do assert(casilla(p[1], p[2], p[3]):getGenerator() == nil, "nunca donde hay uno de verdad") end end
        -- Lo lejano gasta; lo cercano ya lo cobra el juego.
        J.hora = 110 pasa(3000) local n = g.n J.hora = 120 pasa(3000) assert(math.abs(n - g.n - 0.8) < 0.001, "gasta " .. n - g.n) J.hora = 1000 pasa(3000) assert(g.n >= n - 0.8 - 24 * 0.08 - 0.001, "sin sustos al volver")
        igual(LN.Generador.ver().toda, true) igual(LN.Canal.pedir("base").orden.generador.lista[1].encendido, true) assert(LN.Canal.esSimple(LN.Canal.pedir("base")))
        -- Lejos, sin cargar: queda como estaba. De vuelta y apagado: se quita.
        J.lejos = true pasa(70000) J.lejos = nil igual(toda(true), true) g.on = false pasa(60000) igual(toda(false), true) igual(LN.Generador.ver().toda, false)
        g.on = true pasa(3000) igual(toda(true), true) J.red = true pasa(3000) igual(toda(false), true, "con luz de la red no hace falta") J.red = nil pasa(3000) l.base = nil l.Auto.hasBase = function() return false end pasa(3000) igual(toda(false), true, "sin base")
        acaba()
    end)

    prueba("generador: con poco alcance y muchas plantas tambien llega", function()
        for _, r in ipairs({ { 1, 1 }, { 3, 2 }, { 5, 1 }, { 6, 3 } }) do
            empieza() SandboxVars.GeneratorTileRange, SandboxVars.GeneratorVerticalPowerRange, alto = r[1], r[2], 6 generador(4, 4, { n = 10, on = true }) pasa(30000) igual(toda(true), true, "alcance " .. r[1] .. "," .. r[2]) acaba()
        end
        -- Lo que quedó apuntado de otra sesión se limpia aunque esté apagado.
        empieza() generador(4, 4, { n = 10 }) trozo(20, 20):addGeneratorPos(20, 20, 0) pasa(30000) igual(toda(false), true) acaba()
    end)

    prueba("generador: toman la gasolina del suelo, de cajas sin marcar y de maleteros", function()
        empieza() local g = generador(3, 3, { n = 0 }) local uno, dos = bidon(10), bidon(8) local wo = alSuelo(9, 9, uno) pasa(30000)
        igual(LN.Generador.ver().litros, 10) igual(LN.Generador.ver().poca, 0) LN.Config.fijar("GeneradorGasolina", 1) igual(atiende(2):contains(uno), false, "solo del almacén") LN.Config.fijar("GeneradorGasolina", 2)
        J.llamadas = {} local inv, br = atiende(2) igual(inv:contains(uno), true) igual(wo.quitado, true) igual(uno:getModData().LOS_Placed, nil) igual(br.upkeepIdleUntil, 0, "LOS lo vierte ya") igual(#llamadas("llenar"), 1) inv:Remove(uno)
        -- Con gasolina en el almacén, lo hace LOS.
        local c = caja(dos) antes.cajas = { { c = c, sq = casilla(12, 9, 0) } } local propio = caja(bidon(5)) l.Storage.containers = function() return { { c = propio, sq = casilla(1, 1, 0) } } end atiende(1) igual(c:contains(dos), true)
        l.Storage.containers = function() return {} end g.n = 9 atiende(1) igual(c:contains(dos), true, "lleno no hace falta") g.n = 1 inv = atiende(1) igual(inv:contains(dos), true) inv:Remove(dos) antes.cajas = nil
        local maleta = bidon(4) local coche = caja(maleta) local buscar = LN.Puente.buscarCoche LN.Puente.buscarCoche = function(f) return f({ getX = function() return 20 end, getY = function() return 9 end, getZ = function() return 0 end, getDriver = function() end, getCurrentSpeedKmHour = function() return 0 end, getPartById = function() end, getAreaCenter = function() return casilla(21, 9, 0) end }) end
        l.Storage.trunkPart = function() return { getItemContainer = function() return coche end, getArea = function() return "TruckBed" end } end atiende(2) igual(coche:contains(maleta), true) LN.Config.fijar("GeneradorGasolina", 3) inv = atiende(2) igual(inv:contains(maleta), true) inv:Remove(maleta) LN.Puente.buscarCoche = buscar LN.Config.fijar("GeneradorGasolina", 2)
        -- Sin nada en ninguna parte, lo dice la lista de lo que falta.
        pasa(62000) local hay = false for _, f in ipairs(LN.Almacen.faltas()) do hay = hay or f.id == "gasolina" end igual(hay, true) acaba()
    end)

    prueba("generador: lo enciende cualquiera si se quedo seco", function()
        empieza() local g = generador(3, 3, { n = 0 }) pasa(30000) igual(g:getModData().LOS_Start, true) g.n = 10 local function plan() return l.Power.plan(2, l.Bodies.byId[2], {}, { g }, J.reloj, nil) end
        igual(plan().what, "start") igual(plan().gen, g) local _, br = atiende(2) igual(br.upkeepIdleUntil, 0) LN.Config.fijar("GeneradorEncender", false) igual(plan(), nil) LN.Config.fijar("GeneradorEncender", true)
        J.casa = function() return true end igual(plan(), nil, "bajo techo, nunca") igual(LN.Generador.ver().lista[1].techo, true) J.casa = nil l.sabe = { what = "repair" } igual(plan().what, "repair", "lo de LOS va antes") acaba()
        empieza() g = generador(3, 3, { n = 5 }) pasa(30000) igual(g:getModData().LOS_Start, nil, "si lo apagaste tú, se queda") acaba()
    end)

    prueba("generador: solo uno encendido, y el otro espera", function()
        empieza() local a, b = generador(3, 3, { n = 10, on = true }), generador(20, 20, { n = 4, on = true })
        for _, g in ipairs({ a, b }) do g.setActivated = function(x, si) x.on = si end end
        LN.Config.fijar("UnSoloGenerador", false) pasa(62000) igual(b.on, true, "con el ajuste apagado no se toca") LN.Config.fijar("UnSoloGenerador", true)
        J.llamadas = {} pasa(5000) igual(a.on, true, "el más lleno") igual(b.on, false) igual(toda(true), true, "sin perder la luz") igual(#llamadas("halo"), 1)
        local v = LN.Generador.ver() igual(v.lista[2].reserva, true) igual(v.poca, nil, "el de reserva no pide gasolina") b:getModData().LOS_Ran = nil pasa(62000) igual(b:getModData().LOS_Start, nil, "nadie lo reenciende") igual(#llamadas("halo"), 1)
        a.n, a.on = 0, false pasa(62000) igual(b:getModData().LOS_Start, true, "toca la reserva") igual(a:getModData().LOS_Start, true) igual(l.Power.plan(2, l.Bodies.byId[2], {}, { b }, J.reloj, nil).what, "start")
        b.on, a.n, a.on = true, 10, true pasa(5000) igual(b.on, false, "al volver los dos, queda uno") acaba()
    end)

    prueba("generador: Knox no pone otro donde ya hay", function()
        empieza() J.llamadas = {} local yo = "player"
        FactionWar = {} for _, r in ipairs(LN.CONTRATO_KNOX) do FactionWar[string.gsub(r, "FactionWar.", "")] = function() end end
        FactionWar.PLAYER, FactionWar.on, FactionWar.ownerOf = "player", function() return true end, function() return yo end
        FactionWar.placeGenerator = function(_, d) J.llamadas[#J.llamadas + 1] = { "knoxpone", d.x } return {} end
        LN.Generador.empezar() local pon = function(x) return FactionWar.placeGenerator(1, { x = x, y = 5 }) end
        igual(pon(5), nil, "aún no se sabe si hay") local g = generador(3, 3, { n = 5 }) pasa(30000) igual(pon(5), nil) igual(#llamadas("knoxpone"), 0)
        assert(pon(200), "en otra parte, sí") yo = "convicts" assert(pon(5), "la base de otros, sí") yo = "player" LN.Config.fijar("UnSoloGenerador", false) assert(pon(5)) LN.Config.fijar("UnSoloGenerador", true)
        table.remove(mundo[g:getSquare().clave]) g.quitado = true pasa(65000) assert(pon(5), "sin ninguno, que lo ponga") FactionWar = nil acaba()
    end)
end

return M
end
