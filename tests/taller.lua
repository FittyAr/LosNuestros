-- El taller: vehículos con piezas que se quitan y se ponen, sus herramientas, el mecánico de LOS y el mod de entrenar.
return function(J)
local M = {}

function M.mods(L)
    -- El juego añade split a los textos.
    getmetatable("").__index.split = function(s, sep) local t = {} for x in string.gmatch(s, "[^" .. sep .. "]+") do t[#t + 1] = x end return t end
    L.Trades = L.Trades or {}
    L.Trades.mechanic = function() local l, t = L.vehicles(), {} for i = 0, l:size() - 1 do t[#t + 1] = l:get(i):getId() end if J.mecanicoFalla then error("fallo de prueba", 0) end J.miro = t return true end
    L.Skills.gain = function(npc, k, n) J.ganado = { npc.id, k, n } end
end

-- Una pieza suelta: tipo, estado.
function M.pieza(tipo, estado) local it, md = { tipo = tipo, estado = estado or 80 }, {} it.getFullType = function() return tipo end it.getCondition = function() return it.estado end it.hasTag = function(_, t) return it.tag == t end it.getContainer = function() return it.caja end
    it.getModData = function() return md end it.setItemCapacity = function() end it.getUnequippedWeight = function() return 1 end it.getID = function() return tipo end return it end

-- Pone a un vehículo las piezas { id = { tipos, estado o nil, { pide, tapa, sabe } } }.
function M.coche(id, x, piezas, orden)
    local v, t = J.coche(id, x), {} v.piezas = {}
    for _, n in ipairs(orden) do
        local d = piezas[n] local p = { puesta = d[2] and M.pieza(d[1][1], d[2]) or nil } local o = d[3] or {}
        local kv = { items = o.pide and { a = { tags = o.pide } } or nil, requireUninstalled = o.tapa, skills = o.sabe, time = "100" }
        for k, r in pairs({ getId = n, getContainerContentAmount = 0, getContainerSeatNumber = -1, getWheelIndex = -1, getArea = "zona", getItemContainer = false }) do p[k] = function() return r or nil end end
        p.getItemType = function() local l = J.lista(d[1]) l.contains = function(_, q) for _, y in ipairs(d[1]) do if y == q then return true end end return false end l.isEmpty = function() return #d[1] == 0 end return l end
        p.getInventoryItem, p.setInventoryItem, p.getCondition = function() return p.puesta end, function(_, it) p.puesta = it end, function() return p.puesta and p.puesta.estado or 0 end p.getTable = function() return kv end
        v.piezas[n], t[#t + 1] = p, p
    end
    v.getPartCount, v.getPartByIndex, v.getPartById = function() return #t end, function(_, i) return t[i + 1] end, function(_, n) return v.piezas[n] end v.getAreaCenter, v.transmitPartItem, v.getZ = function() end, function() end, function() return 0 end
    return v
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local L, antes, cola, inv, caja, hechos, T

    local function marca(id, uso) assert(LN.Canal.pedir("marcarvehiculo", { clave = LN.Puente.cochePorId(id).clave, uso = uso })) end
    local RUEDA, FRENO = { "Base.Rueda" }, { "Base.Freno" }
    local function dos() -- El 1, del grupo, sin rueda y con el freno gastado; el 2, del taller, entero.
        M.coche(1, 5, { Rueda = { RUEDA, nil, { pide = "llave" } }, Freno = { FRENO, 20, { pide = "gato" } } }, { "Rueda", "Freno" })
        M.coche(2, 8, { Rueda = { RUEDA, 70, { pide = "llave" } }, Freno = { FRENO, 90, { tapa = "Rueda", pide = "gato" } } }, { "Rueda", "Freno" }) marca(2, "taller")
    end
    local function coche(id) for _, v in ipairs(J.coches) do if v.id == id then return v end end end
    local function empieza()
        P.base() L = P.L() J.coches = {} hechos, cola = {}, {} J.anda, J.sabe = false, true
        antes = { J = {} } for _, k in ipairs({ "VehicleUtils", "ItemTag", "ResourceLocation", "ISVehiclePartMenu", "ISTimedActionQueue", "BAM", "HaloTextHelper", "ISInventoryTransferUtil", "ArrayList" }) do antes[k] = rawget(_G, k) or false end
        antes.encontrar, antes.reunir, antes.luego = LN.Puente.Alcance.encontrar, LN.Puente.Alcance.reunir, LN.Puente.Alcance.guardarLuego
        local si = function() return true end _G.VehicleUtils = { testPerks = function(_, s) return s == nil or J.sabe end, testProfession = si, testRecipes = si, testTraits = si, RequiredKeyNotFound = function() return false end }
        _G.ResourceLocation, _G.ItemTag = { of = function(t) return t end }, setmetatable({ get = function(t) return t end }, { __index = antes.ItemTag })
        inv = J.bolsa("none") caja = { M.pieza("Base.Llave"), M.pieza("Base.Gato") } caja[1].tag, caja[2].tag = "llave", "gato"
        local function pj(k, v) antes.J[k] = J.jugador[k] or false J.jugador[k] = function() return v() end end
        pj("getInventory", function() return inv end) pj("isPlayerMoving", function() return J.anda end) pj("isDead", function() return false end) pj("getPerkLevel", function() return 2 end)
        _G.ISTimedActionQueue = { getTimedActionQueue = function() return { queue = cola } end, isPlayerDoingAction = function() return false end, clear = function() while cola[1] do table.remove(cola) end end, add = function(a) cola[#cola + 1] = a end }
        _G.HaloTextHelper = { addGoodText = function(_, t) J.dicho = t end, addBadText = function(_, t) J.dicho = t end }
        local A = LN.Puente.Alcance
        A.encontrar = function(_, vale) for _, it in ipairs(caja) do if it.caja ~= inv and vale(it) then return it end end end
        A.reunir = function(_, t) for _, it in ipairs(t) do cola[#cola + 1] = function() hechos[#hechos + 1] = "trae " .. it.tipo inv:AddItem(it) end end return true end A.guardarLuego = function(_, it) hechos[#hechos + 1] = "aparta " .. it.tipo .. " " .. it.estado end
        _G.ISVehiclePartMenu = {
            onUninstallPart = function(_, p) cola[#cola + 1] = function() local it = p:getInventoryItem() assert(it) if J.sale == false then return end p:setInventoryItem(nil) inv:AddItem(it) hechos[#hechos + 1] = "quita " .. it.tipo .. " " .. it.estado end end,
            onInstallPart = function(_, p, it) cola[#cola + 1] = function() assert(it.caja == inv and not p:getInventoryItem()) inv:Remove(it) it.caja = nil p:setInventoryItem(it) hechos[#hechos + 1] = "pone " .. it.tipo .. " " .. it.estado end end }
        _G.BAM = { IsCurrentlyTraining = false, CanGainXP = function(_, _, p) return p.visto ~= true end, StartMechanicsTraining = function(_, j, v) assert(j == J.jugador) _G.BAM.IsCurrentlyTraining = true hechos[#hechos + 1] = "entrena " .. v.id end, StopMechanicsWork = function() _G.BAM.IsCurrentlyTraining = false hechos[#hechos + 1] = "para" end }
        _G.ArrayList = { new = function() local t = {} local l = J.lista(t) l.add = function(_, x) t[#t + 1] = x end return l end }
        T = LN.Taller T.empezar()
    end
    local function acaba()
        LN.Puente.Alcance.encontrar, LN.Puente.Alcance.reunir, LN.Puente.Alcance.guardarLuego = antes.encontrar, antes.reunir, antes.luego
        for k, v in pairs(antes.J) do J.jugador[k] = v or nil end for k, v in pairs(antes) do if k ~= "J" and k ~= "encontrar" and k ~= "reunir" and k ~= "luego" then _G[k] = v or nil end end
        T.empezar() for _, v in ipairs({ 1, 2, 3 }) do local c = LN.Puente.cochePorId(v) if c then LN.Canal.pedir("marcarvehiculo", { clave = c.clave }) end end J.coches, J.anda, J.sabe, J.sale = {}, nil, nil, nil P.fueraBase()
    end
    local function vive(n) for _ = 1, n or 40 do T.paso() while cola[1] do table.remove(cola, 1)() end end end
    local function hizo() return table.concat(hechos, " | ") end

    prueba("taller: nadie viaja en los marcados y se ven en el escenario", function()
        empieza() dos() marca(1, "grupo") local c1, c2 = LN.Puente.cochePorId(1).clave, LN.Puente.cochePorId(2).clave
        igual(LN.Vehiculos.puede(c1, 1, true), true) igual(LN.Vehiculos.puede(c2, 1, true), false) igual(LN.Vehiculos.puede(c2, 1), false) igual(LN.Vehiculos.viaja(c1), true) igual(LN.Vehiculos.viaja(c2), false)
        local n = 0 for _, s in ipairs(LN.Canal.pedir("trazas").sitios) do if s.cual == "taller" then n = n + 1 igual(s.x, 8) end end igual(n, 1) acaba()
    end)

    prueba("taller: LOS sabe nombrar lo que hacemos", function()
        P.base() LN.Puente.nombrarEstados() LN.Puente.nombrarEstados() local N = P.L().StateNames igual(N.of("lnTaller"), LN.T("Estado_lnTaller")) igual(N.of("lnNada"), nil) igual(N.of("raro"), "being odd") igual(N.of(nil), nil) P.fueraBase()
    end)

    prueba("taller: el mecánico no gasta en los marcados", function()
        empieza() dos() L.Trades.mechanic() igual(table.concat(J.miro, ","), "1") igual(L.vehicles():size(), 2, "los demás los ven todos")
        J.mecanicoFalla = true igual(pcall(L.Trades.mechanic), false) J.mecanicoFalla = nil igual(L.vehicles():size(), 2, "ni aunque falle se quedan escondidos") marca(2) L.Trades.mechanic() igual(#J.miro, 2) acaba()
    end)

    prueba("taller: pasa a otro las piezas buenas con sus herramientas", function()
        empieza() dos() local r = LN.Canal.pedir("taller", { id = 1 }) igual(r.repuestos, 2) igual(r.entrenar, false) igual(LN.Canal.pedir("taller", { id = 1, que = "repuestos" }).ok, true) vive()
        igual(hizo(), "trae Base.Llave | quita Base.Rueda 70 | pone Base.Rueda 70 | trae Base.Gato | quita Base.Freno 90 | aparta Base.Freno 20 | quita Base.Freno 20 | pone Base.Freno 90")
        igual(T.enFaena(), false) igual(J.dicho, LN.T("Taller_Puestas", "2")) igual(LN.Canal.pedir("taller", { id = 1, que = "repuestos" }).motivo, "sinRepuestos") acaba()
    end)

    prueba("taller: una pieza que no sale no lo deja atascado", function()
        empieza() dos() J.sale = false LN.Canal.pedir("taller", { id = 1, que = "repuestos" }) vive() igual(T.enFaena(), false) igual(J.dicho, LN.T("Taller_NadaPuesto", "0"))
        J.sale = nil caja[1].tag = nil LN.Canal.pedir("taller", { id = 1, que = "repuestos" }) T.paso() igual(#cola, 0, "sin la llave pasa a la siguiente") J.anda = true T.paso() igual(T.enFaena(), false, "al moverlo lo deja") acaba()
    end)

    prueba("taller: entrena, y solo si hay algo que aprender y con qué", function()
        empieza() dos() local r = LN.Canal.pedir("taller", { id = 2 }) igual(r.entrenar, true) igual(r.motivo, nil) igual(LN.Canal.pedir("taller", { id = 2, que = "entrenar" }).ok, true)
        vive(2) igual(hizo(), "trae Base.Llave | trae Base.Gato | entrena 2") igual(T.enFaena(), true) _G.BAM.IsCurrentlyTraining = false vive(1) igual(T.enFaena(), false)
        LN.Canal.pedir("taller", { id = 2, que = "entrenar" }) vive(1) igual(LN.Canal.pedir("taller", { id = 2 }).ocupado, true) igual(LN.Canal.pedir("taller", { que = "parar" }).ok, true) igual(hechos[#hechos], "para")
        igual(T.toca(J.jugador), false, "ya entrenó") T.empezar() igual(T.toca(J.jugador), true) igual(T.porSuCuenta(J.jugador), true) T.parar(J.jugador)
        for _, p in pairs(coche(2).piezas) do p.visto = true end igual(LN.Canal.pedir("taller", { id = 2 }).motivo, "nadaQueAprender") for _, p in pairs(coche(2).piezas) do p.visto = nil end
        inv.t[1], inv.t[2], caja[1].tag, caja[2].tag = nil, nil, nil, nil igual(LN.Canal.pedir("taller", { id = 2 }).motivo, "sinHerramientas") _G.BAM = nil igual(LN.Canal.pedir("taller", { id = 2 }).entrenar, false) igual(T.toca(J.jugador), false) acaba()
    end)

    prueba("taller: un superviviente saca el repuesto y luego ensaya", function()
        empieza() dos() local b = L.propias.lnTaller assert(b, "conducta registrada") local npc = L.Bodies.byId[1] local suyo, br, rec = J.bolsa("none"), {}, L.Records.get(1)
        local viejo = { npc.getInventory, L.Storage.containers, L.Scavenge.standingSquare, L.Objectives.walkTo, L.Orders.of, L.isNight, LN.Formacion.mecanica, LN.Puente.bloque, npc.getCurrentSquare } npc.getInventory = function() return suyo end
        local arcon = J.bolsa("crate", caja[1], caja[2]) L.Storage.containers = function() return { { c = arcon, sq = J.casilla(3, 3) } } end L.Scavenge.standingSquare = function(_, sq) return sq end L.Objectives.walkTo = function() return "done" end L.Orders.of = function() return { kind = "chores" } end L.isNight = function() return false end LN.Puente.bloque = function() return "a" end
        local hace ISTimedActionQueue.add = function(a) hace = a end local c = { role = "companion", rec = rec, br = br, npc = npc, id = 1, now = J.reloj + 1e6 }
        T.empezar() assert(b.wants(c), "hay algo que sacar") igual(b.run(c), true) igual(#suyo.t, 1, "toma la llave") igual(b.run(c), true) igual(hace.tag, "lnTaller") hace.job.hecho = true b.run(c)
        igual(coche(2).piezas.Rueda.puesta, nil) igual(suyo.t[2].tipo, "Base.Rueda") igual(suyo.t[2]:getModData().LOS_Haul, true) igual(suyo.t[1]:getModData().LOS_Haul, true, "y la llave, a su sitio") igual(J.ganado[2], "Mechanics")
        LN.Config.fijar("TallerRepuestos", false) c.now = c.now + 1e6 igual(b.wants(c), nil) local fin LN.Formacion.mecanica = function() return true end local pr = LN.Formacion.practicado LN.Formacion.practicado = function(id, que) fin = que.habilidad end T.empezar()
        c.now = c.now + 1e6 assert(b.wants(c), "ensaya") for _ = 1, 4 do b.run(c) if hace and hace.job == br.lnTaller then hace.job.hecho = true end end igual(fin, "Mechanics") igual(coche(2).piezas.Freno.puesta ~= nil, true, "ensayar no gasta nada") LN.Formacion.practicado = pr LN.Config.fijar("TallerRepuestos", true)
        npc.getInventory, L.Storage.containers, L.Scavenge.standingSquare, L.Objectives.walkTo, L.Orders.of, L.isNight, LN.Formacion.mecanica, LN.Puente.bloque, npc.getCurrentSquare = viejo[1], viejo[2], viejo[3], viejo[4], viejo[5], viejo[6], viejo[7], viejo[8], viejo[9] acaba()
    end)
end

return M
end
