-- Tu personaje por su cuenta: la cola de acciones del juego, una base con cosas y sus pruebas.
return function(J)
local M = {}

function M.mods(L)
    for i, k in ipairs({ "ENDURANCE", "BOREDOM", "UNHAPPINESS" }) do CharacterStat[k] = "e" .. i end
    MoodleType.PANIC, CharacterTrait.ILLITERATE, Fluid = "panico", "noLee", { Petrol = "gasolina" }
    for i, k in ipairs({ "FLASHLIGHT", "USES_BATTERY", "UNINTERESTING" }) do ItemTag[k] = "et" .. i end
    L.Water = { findSource = function() end, useSource = function() return 0 end, isCleanSource = function(o) return o.agua ~= nil and o.agua > 0 end, whyNotFillable = function(it) return it.lleno and it.lleno >= 1 and "full" or it.cual ~= nil and it.cual ~= "agua" and "otro" or nil end }
    L.Beds = L.Beds or {}
    L.Beds.isBed, L.Beds.of = function(o) return o.cama ~= nil end, function(o) return { key = o.cama, obj = o, realBed = true } end
    L.Needs.vermin, L.Needs.eatenBefore = function(it) return it.bicho == true end, function(a, b) return a.dias < b.dias end
    L.Needs.waterProblem = L.Needs.waterProblem or function() return "x" end
end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, nil
    local A, s, cola, hechos, mundo, suelo, yo, antes

    local function hace(que, fn) return { que = que, hace = fn } end
    local function anade(a) cola[#cola + 1] = a end
    local function vacia() for i = #cola, 1, -1 do cola[i] = nil end end
    local function casilla(x, y) local k = x .. "," .. y return {
        getX = function() return x end, getY = function() return y end, getZ = function() return 0 end, clave = k,
        getObjects = function() return J.lista(mundo[k] or {}) end, getWorldObjects = function() return J.lista(suelo[k] or {}) end,
    } end
    -- Una cosa del escenario, con lo que haga falta.
    local function pon(x, y, o) local sq = casilla(x, y) o.es = o.es or "IsoObject" o.getSquare, o.getObjectIndex, o.getFluidAmount = function() return sq end, function() return o.quitada and -1 or 0 end, function() return o.agua or 0 end mundo[sq.clave] = mundo[sq.clave] or {} table.insert(mundo[sq.clave], o) return o end
    local function cosa(tipo, d)
        local it, md = d or {}, {} it.md = md
        for k, v in pairs({ getFullType = tipo, getType = tipo, getUnequippedWeight = it.peso or 1, isCanBandage = it.venda == true, isFavorite = it.favorita == true, isRecordedMedia = it.cinta ~= nil, getMediaType = 1, getSkillTrained = it.materia, getLvlSkillTrained = 1, getMaxLevelTrained = 2, getNumberOfPages = 100,
            getBoredomChange = it.alegra and -10 or 0, getUnhappyChange = 0, getStressChange = 0, getHungChange = -(it.sacia or 0), canBeActivated = it.luz == true, getLightStrength = it.luz and 1 or 0, getID = 7 }) do it[k] = function() return v end end
        it.getSkillTrained = function() return it.materia end it.getLearnedRecipes = function() end it.getModData = function() return md end it.getContainer = function() return it.caja end it.getWorldItem = function() return it.wo end
        it.hasTag = function(_, t) return it.luz == true and t == ItemTag.FLASHLIGHT end it.getCurrentUsesFloat = function() return it.carga or 0 end
        it.getMediaData = function() return it.cinta and { getId = function() return it.cinta end } or nil end it.getDeviceData = function() return it.dd end
        it.getFluidContainer = function() if not it.lleno then return nil end return { isEmpty = function() return it.lleno <= 0 end, getCapacity = function() return 1 end, getFreeCapacity = function() return 1 - it.lleno end, getAmount = function() return it.lleno end, isPureFluid = function(_, f) return it.cual == f end } end
        return it
    end
    local function caja(tipo, ...) local b = J.bolsa(tipo, ...) b.isInCharacterInventory = function() return b.mia == true end
        b.getAllEvalRecurse = function(_, f) local t = {} for _, it in ipairs(b.t) do if f(it) then t[#t + 1] = it end end return J.lista(t) end
        local quita = b.Remove b.Remove = function(c, it) quita(c, it) it.caja = nil end return b end
    local function mueve(it, a) if it.caja then it.caja:Remove(it) end a:AddItem(it) end
    local function hizo(que) for i, h in ipairs(hechos) do if h == que then return i end end return nil end
    local function pasa(ms, d) d = d or { vista = true } local e for _ = 1, math.max(1, ms / 500) do J.reloj = J.reloj + 500 e = LN.Canal.pedir("autonomia", d) end return e end
    local function trabaja() local n = 0 while #cola > 0 do n = n + 1 assert(n < 50, "cola sin fin") local a = table.remove(cola, 1) hechos[#hechos + 1] = a.que if a.hace then a.hace() end end end
    -- Deja pasar el tiempo haciendo lo que ponga en la cola.
    local function vive(ms, d) local e for _ = 1, ms / 500 do e = pasa(500, d) J.reloj = J.reloj + 1000 trabaja() end return e end

    local function empieza()
        P.base() L = P.L() A = LN.Autonomia mundo, suelo, cola, hechos = {}, {}, {}, {} s = { h = 0, s = 0, c = 0, e1 = 1, e2 = 0, e3 = 0 }
        L.Storage.base = function() return { parts = { { x1 = 0, y1 = 0, x2 = 20, y2 = 10 } } } end
        yo = caja("none") yo.mia, yo.t = true, yo.t J.heridas, J.manos, J.luz, J.sentado, J.dolor = {}, nil, nil, nil, 0
        antes = { guion = getScriptManager, cola = ISTimedActionQueue, lu = luautils, celda = getCell, j = {}, inv = J.misCosas, casilla = nil } J.misCosas = yo yo.getBestEvalRecurse, yo.containsEvalRecurse = yo.getBestEvalRecurse or function() end, yo.containsEvalRecurse or function() return false end
        local function pj(k, f) antes.j[k] = J.jugador[k] or false J.jugador[k] = f end
        pj("getStats", function() return { get = function(_, k) assert(k, "estado que no existe") return s[k] or 0 end, getNumChasingZombies = function() return J.persiguen or 0 end, getNumVeryCloseZombies = function() return J.encima or 0 end } end)
        pj("getX", function() return J.lejos and 60 or 5 end) pj("getY", function() return 5 end) pj("isAsleep", function() return J.duerme == true end) pj("isDraggingCorpse", function() return false end) pj("isSittingOnFurniture", function() return J.sentado == true end)
        pj("getBodyDamage", function() return { getOverallBodyHealth = function() return J.vida or 100 end, getBodyParts = function() return J.lista(J.heridas) end } end) pj("getMoodles", function() return { getMoodleLevel = function(_, k) assert(k) return J.dolor end } end)
        pj("getMaxWeight", function() return 20 end) pj("getPrimaryHandItem", function() return J.manos end) pj("getSecondaryHandItem", function() end) pj("hasTrait", function() return false end) pj("tooDarkToRead", function() return J.luz == false end)
        pj("getPerkLevel", function() return 0 end) pj("getAlreadyReadPages", function() return J.paginas or 0 end) pj("isLiteratureRead", function() return false end) pj("getKnownRecipes", function() end)
        L.Auto.isNearBase = function(x) return x <= 40 end
        getCell = function() return { getGridSquare = function(_, x, y, z) return z == 0 and casilla(x, y) or nil end, getDrag = function() end, getZombieList = function() return J.lista({}) end } end
        ISTimedActionQueue = { getTimedActionQueue = function() return { queue = cola } end, isPlayerDoingAction = function() return false end, clear = vacia, add = anade }
        luautils = { walkToContainer = function(c) vacia() if not c.mia then anade(hace("va")) end return c.lejos ~= true end, walkAdj = function() vacia() anade(hace("va")) return true end, walkAdjObject = function(_, _, _, sigue) if not sigue then vacia() end anade(hace("va")) return true end }
        ISInventoryTransferUtil = { newInventoryTransferAction = function(_, it, de, a) assert(it and de and a) return hace("mueve", function() assert(it.caja == de) if J.manos == it then J.manos = nil end mueve(it, a) end) end }
        ISGrabItemAction = { new = function(_, _, wo) return hace("recoge", function() local k = wo.sq.clave for i, w in ipairs(suelo[k]) do if w == wo then table.remove(suelo[k], i) break end end wo.sq = nil wo.it.wo = nil yo:AddItem(wo.it) end) end }
        ISApplyBandage = { new = function(_, _, _, it, p, si) return hace(si and "venda" or "desvenda", function() p.vendada, p.gastada = si, false if it then it.caja:Remove(it) end end) end }
        ISEquipWeaponAction = { new = function(_, _, it) return hace("empuna", function() J.manos = it end) end }
        ISWashYourself = { GetRequiredWater = function() return J.mugre or 0 end }
        local function trae(it) if it.caja ~= yo then vacia() anade(hace("va")) anade(hace("mueve", function() mueve(it, yo) end)) end end
        ISInventoryPaneContextMenu = { transferIfNeeded = function(_, it) trae(it) end, applyBandage = function(it, p) trae(it) anade(ISApplyBandage:new(J.jugador, J.jugador, it, p, true)) end,
            onDrinkFluid = function(it, parte) anade(hace("bebe botella", function() s.s, it.lleno = 0, it.lleno * (1 - parte) end)) end, OnNewCraft = function(it, r) assert(r) anade(hace("pila", function() it.carga = 1 for _, x in ipairs(yo.t) do if x.getFullType() == "Base.Battery" then yo:Remove(x) break end end end)) end,
            eatItem = function(it, parte) trae(it) anade(hace("come " .. it.getType(), function() s.h = math.max(0, s.h - it.sacia * parte) it.caja:Remove(it) end)) end, readItem = function(it) assert(it.caja == yo, "se lee lo que se lleva") anade(hace("lee", function() J.paginas = 100 end)) end }
        ISWorldObjectContextMenu = { addToolTip = ISWorldObjectContextMenu and ISWorldObjectContextMenu.addToolTip, grabItemTime = function() return 50 end, onDrink = function() anade(hace("va")) anade(hace("bebe grifo", function() if not J.seco then s.s = 0 end end)) end,
            onTakeWater = function(_, o, lista) assert(o) anade(hace("va")) for _, it in ipairs(lista) do assert(it.caja == yo) anade(hace("llena", function() it.lleno, it.cual = 1, "agua" end)) end end,
            doAddFuelGenerator = function(_, g, _, bidon) vacia() anade(hace("va")) anade(hace("empuna", function() J.manos = bidon end)) anade(hace("gasolina", function() g.nivel, bidon.lleno = 90, 0.2 end)) end,
            onConfirmSleep = function(_, b, _, en) assert(b.internal == "YES" and en) vacia() anade(hace("duerme", function() J.duerme, s.c = true, 0 end)) end, onRest = function(en) assert(en) anade(hace("se sienta", function() J.sentado = true end)) end, onWashYourself = function() anade(hace("se lava", function() J.mugre = 0 end)) end }
        getScriptManager = function() return { getCraftRecipe = function(_, n) return n == "InsertBattery" and {} or nil end } end
        ISDeviceMediaAction = { new = function(_, _, fuera, it, sq) return hace(fuera and "saca cinta" or "mete cinta", function() local t = mundo[sq.clave][1] if fuera then yo:AddItem(cosa("cinta", { cinta = t.dentro })) t.dentro = nil else t.dentro = it.cinta it.caja:Remove(it) end end) end }
        ISRadioAction = { new = function(_, que, _, o) return hace(que, function() if que == "ToggleOnOff" then o.on = true else o.pone = true J.vistas[o.dentro] = true end end) end } J.vistas = {}
        ISDeviceBatteryAction = { new = function(_, _, fuera, it, de) return hace(fuera and "saca pila" or "mete pila", function() if not fuera then it.caja:Remove(it) J.puesta = de end end) end }
        getZomboidRadio = function() return { getRecordedMedia = function() return { hasListenedToAll = function(_, _, m) return J.vistas[m:getId()] == true end } end } end
        A.empezar() J.duerme, J.lejos, J.mugre, J.seco, J.paginas = nil, nil, nil, nil, 0
    end
    local function acaba()
        A.empezar() J.misCosas, ISTimedActionQueue, luautils, getCell, getScriptManager, J.duerme = antes.inv, antes.cola, antes.lu, antes.celda, antes.guion, nil
        for k, f in pairs(antes.j) do J.jugador[k] = f or nil end for _, d in ipairs(LN.Config.LISTA) do if d.grupo == "Autonomia" then LN.Config.fijar(d.id, d.defecto) end end P.fueraBase()
    end
    local function herida(d) d.bleeding, d.bandaged, d.getBandageLife, d.getBurnTime = function() return d.sangra == true end, function() return d.vendada == true end, function() return d.gastada and 0 or 1 end, function() return 0 end for _, k in ipairs({ "scratched", "isCut", "deepWounded", "bitten" }) do d[k] = function() return d.rasguno == true end end return d end
    local function tira(x, y, it) local sq = casilla(x, y) suelo[sq.clave] = suelo[sq.clave] or {} local wo = { es = "IsoWorldInventoryObject", it = it, sq = sq } wo.getItem, wo.getSquare = function() return it end, function() return wo.sq end it.wo = wo table.insert(suelo[sq.clave], wo) return it end
    local function almacen(...) local c = caja("crate", ...) L.Storage.containers = function() return { { c = c, sq = casilla(9, 9) } } end L.Storage.placeFor = function() return {}, c, casilla(9, 9) end return c end

    prueba("autonomia: se cura, bebe y come, por ese orden", function()
        empieza() J.heridas = { herida({ rasguno = true }), herida({ sangra = true }), herida({ vendada = true, gastada = true }) } s.s, s.h = 0.5, 0.5 pon(8, 8, { agua = 100 })
        L.Needs.foodProblem = function(it) return it.sacia == nil and "x" or it.mala and "x" or nil end L.Needs.trivial = function() return false end L.Needs.waterProblem = function(it) if it.cual == "agua" and it.lleno and it.lleno > 0 then return nil end return "x" end
        local guisado = cosa("guisado", { sacia = 0.5, dias = 1 }) almacen(cosa("lata", { sacia = 0.5, dias = 900 }), guisado, cosa("tarta", { sacia = 0.5, dias = 0, favorita = true }), cosa("podrido", { sacia = 0.5, dias = 0, mala = true }), cosa("v1", { venda = true }), cosa("v2", { venda = true }), cosa("v3", { venda = true }), cosa("trapo Dirty", { venda = true }))
        vive(30000) assert(hizo("venda") < hizo("bebe grifo") and hizo("bebe grifo") < hizo("come guisado"), table.concat(hechos, " ")) igual(J.heridas[2].vendada, true) igual(J.heridas[1].vendada, true) assert(hizo("desvenda"), "la venda usada se cambia") igual(s.h, 0) igual(s.s, 0)
        igual(hizo("come lata"), nil) igual(LN.Canal.pedir("autonomia", { vista = true }).texto, LN.T("Auto_No_nada"))
        s.s, mundo = 0.5, {} A.empezar() yo:AddItem(cosa("botella", { lleno = 1, cual = "agua" })) vive(6000) assert(hizo("bebe botella"), "sin grifo, de lo que lleva") acaba()
    end)

    prueba("autonomia: lo servido va antes y lo que no sirve se deja estar", function()
        empieza() L.Needs.foodProblem = function(it) return it.sacia == nil and "x" or nil end L.Needs.trivial = function() return false end s.h = 0.4
        local plato = cosa("sopa", { sacia = 0.4, dias = 2 }) almacen(cosa("lata", { sacia = 0.5, dias = 1 })) local de = LN.Puente.platoServido tira(6, 6, plato) plato.md.lnServido = 1 LN.Puente.platoServido = function(_, vale) return plato.wo and vale(plato) and { it = plato, wo = plato.wo, sq = plato.wo.sq } or nil end
        vive(6000) assert(hizo("recoge") and hizo("come sopa")) igual(plato.md.lnServido, nil) igual(hizo("come lata"), nil) LN.Puente.platoServido = de
        J.seco, s.s = true, 0.6 pon(8, 8, { agua = 100 }) A.empezar() hechos = {} vive(30000) local n = 0 for _, h in ipairs(hechos) do if h == "bebe grifo" then n = n + 1 end end igual(n, 1, "si no sirve de nada no insiste") acaba()
    end)

    prueba("autonomia: cuando empieza, cuando espera y cuando se corta", function()
        empieza() pon(8, 8, { agua = 100 }) s.s = 0.5 local e = pasa(5000, { quieto = 5000 }) igual(#cola, 0, "aun estas ahi") igual(e.texto, LN.T("Auto_No_espera")) e = pasa(2000, { quieto = 31000 }) assert(#cola > 0) igual(e.que, "beber") igual(e.texto, LN.T("Auto_beber"))
        pasa(500, { quieto = 0, mueve = true }) igual(#cola, 0, "al moverlo lo deja") pasa(5000, { quieto = 1000 }) igual(#cola, 0)
        cola[1] = hace("lo tuyo") e = pasa(3000) igual(#cola, 1, "lo tuyo va primero") igual(e.texto, LN.T("Auto_No_tuyo")) vacia() pasa(1000) igual(#cola, 0, "deja un respiro") pasa(4000) assert(#cola > 0)
        J.persiguen = 1 e = pasa(500) igual(#cola, 0) igual(e.texto, LN.T("Auto_No_peligro")) J.persiguen = 0 pasa(5000) igual(#cola, 0) pasa(12000) assert(#cola > 0)
        J.lejos = true e = pasa(500) igual(#cola, 0) igual(e.texto, LN.T("Auto_No_fuera")) J.lejos = nil
        LN.Config.fijar("AutonomiaCuando", 2) pasa(10000, { quieto = 90000 }) igual(#cola, 0, "solo con la vista libre") pasa(5000) assert(#cola > 0) vacia() A.empezar() LN.Config.fijar("AutonomiaCuidarse", false) pasa(5000) igual(#cola, 0)
        LN.Config.fijar("AutonomiaCuidarse", true) LN.Config.fijar("AutonomiaCuando", 1) e = pasa(5000) igual(#cola, 0) igual(e.encendida, false) acaba()
    end)

    prueba("autonomia: botellas, generador, pilas y lo suelto vuelven a su sitio", function()
        empieza() pon(8, 8, { agua = 100 }) local mia, vacia1, bidon = cosa("botella", { lleno = 0.2, cual = "agua" }), cosa("vacia", { lleno = 0 }), cosa("bidon", { lleno = 0.9, cual = "gasolina" }) yo:AddItem(mia)
        local arma, luz, nueva, resto = cosa("hacha"), cosa("linterna", { luz = true, es = "DrainableComboItem", carga = 0 }), cosa("Base.Battery", { carga = 1 }), cosa("Base.Battery", { carga = 1 }) yo:AddItem(arma) yo:AddItem(luz) J.manos = arma
        local c = almacen(vacia1, bidon, nueva, resto) local g = pon(3, 3, { es = "IsoGenerator", nivel = 10 }) g.getFuelPercentage = function() return g.nivel end
        local tabla, puesta, leno = tira(2, 2, cosa("clavos")), tira(2, 2, cosa("adorno")), tira(4, 2, cosa("tronco", { peso = 9 })) puesta.md.LOS_Placed = "2,2,0" L.Storage.typeOf = function() return "materials" end
        vive(200000) igual(mia.lleno, 1) igual(vacia1.lleno, 1) igual(vacia1.caja, c, "la botella vuelve al almacén") igual(g.nivel, 90) igual(bidon.caja, c, "el bidón también") igual(J.manos, arma, "vuelve a empuñar lo suyo") igual(luz.carga, 1)
        igual(tabla.caja, c, "los clavos, guardados") igual(puesta.caja, nil, "lo que colocaste se queda") igual(leno.caja, nil, "lo pesado también") local n = 0 for _, it in ipairs(yo.t) do if it.getFullType() == "Base.Battery" then n = n + 1 end end igual(n, 1, "una pila de repuesto") acaba()
    end)

    prueba("autonomia: la pila de una radio de la base", function()
        empieza() local r = pon(3, 3, { es = "IsoWaveSignal" }) r.getDeviceData = function() return { getIsBatteryPowered = function() return true end, getHasBattery = function() return true end, getPower = function() return 0 end } end almacen(cosa("Base.Battery", { carga = 1 }))
        vive(20000) assert(hizo("saca pila") and hizo("saca pila") < hizo("mete pila")) igual(J.puesta.clave, "3,3") acaba()
    end)

    prueba("autonomia: avisa antes de dormir y se puede impedir", function()
        empieza() J.hora = 122 s.c = 0.7 L.Beds.sleepers = function(k) return k == "mia" and {} or { 9 }, k == "mia" end L.Beds.isSickBed = function() return false end pon(4, 4, { cama = "otra" }) local e = pasa(3000) igual(e.que, nil, "la cama es de otra persona") 
        e = pasa(500) A.empezar() pon(5, 4, { cama = "mia" }) e = pasa(3000) igual(e.que, "dormir") igual(#cola, 0) igual(e.texto, LN.T("Auto_Cuenta_dormir", "9")) igual(LN.Canal.pedir("autonomia", { que = "saltar" }), true) pasa(60000) igual(#cola, 0, "esta noche no insiste")
        A.empezar() vive(15000) igual(J.duerme, true) J.duerme = nil J.dolor, s.c = 2, 0.7 A.empezar() hechos = {} vive(20000) igual(hizo("duerme"), nil, "con dolor no puede") J.hora = 112 J.dolor = 0 vive(20000) igual(hizo("duerme"), nil, "de día aguanta") s.c = 0.9 vive(20000) assert(hizo("duerme")) J.hora = nil acaba()
    end)

    prueba("autonomia: lee, ve vídeos, descansa y se lava", function()
        empieza() SkillBook.Carpentry = SkillBook.Carpentry or { perk = "Woodwork" } local libro = cosa("libro", { es = "Literature", materia = "Carpentry" }) local cinta = cosa("cinta", { cinta = "k7" }) local c = almacen(libro, cinta, cosa("novela", { es = "Literature", alegra = true }))
        local tv = pon(6, 5, { es = "IsoTelevision" }) local dd = { getMediaType = function() return 1 end, isPlayingMedia = function() return tv.pone == true end, getIsBatteryPowered = function() return false end, canBePoweredHere = function() return true end, hasMedia = function() return tv.dentro ~= nil end, getIsTurnedOn = function() return tv.on == true end, getMediaData = function() return { getId = function() return tv.dentro end } end } tv.getDeviceData = function() return dd end
        local e = vive(8000) assert(hizo("mete cinta") and hizo("ToggleOnOff") and hizo("TogglePlayMedia"), table.concat(hechos, " ")) igual(e.que, "videos") igual(hizo("lee"), nil, "mientras ve el vídeo no lee")
        tv.pone = false vive(12000) assert(hizo("saca cinta")) igual(tv.dentro, nil) local vuelve = false for _, it in ipairs(c.t) do vuelve = vuelve or it.cinta == "k7" end igual(vuelve, true, "la cinta vuelve al almacén") assert(hizo("lee")) igual(J.paginas, 100) vive(8000) igual(libro.caja, c, "y el libro")
        J.paginas = 0 A.empezar() pon(8, 8, { agua = 100 }) for _ = 1, 20 do pasa(500) if cola[1] and cola[1].que == "lee" then break end trabaja() end igual(cola[1] and cola[1].que, "lee") s.s = 0.5 pasa(1000) assert(cola[#cola].que == "bebe grifo", "la sed corta la lectura") vacia()
        L.Beds.sleepers = function() return {}, true end pon(4, 4, { cama = "mia" }) s.s, s.e1, J.mugre = 0, 0.3, 12 A.empezar() hechos = {} e = vive(5000) igual(e.que, "descansar") igual(hizo("se lava"), nil) s.e1 = 1 vive(8000) assert(hizo("se lava")) J.sentado = nil acaba()
    end)

    prueba("autonomia: la barra dice qué hace, lo salta y la apaga", function()
        empieza() pon(8, 8, { agua = 100 }) s.s = 0.5 local a = LN.Canal.pedir("ajustes") antes.limites = L.elMuro L.elMuro = nil LN.Piloto.vigilar(nil) LN.Piloto.vigilar(a) igual(LN.Piloto.estado.texto, LN.T("Auto_No_espera")) LN.Camara.vigilar(a) assert(LN.Camara.abrir())
        for _ = 1, 4 do J.reloj = J.reloj + 500 LN.Piloto.vigilar(a) end igual(LN.Piloto.estado.que, "beber") local b for i = #J.ventanas, 1, -1 do if J.ventanas[i].Type == "LN_BarraCamara" then b = J.ventanas[i] break end end assert(b) J.pintar(b) igual(b.height, b.alto * 3)
        local ancho = LN.Tema.icono + LN.Tema.margen b:onMouseUp(b.width - ancho * 1.5, b.alto * 2.5) igual(#cola, 0, "saltar") LN.Piloto.vigilar(a) igual(LN.Piloto.estado.que, nil) b:onMouseUp(b.width - ancho * 0.5, b.alto * 2.5) igual(LN.Config.valor("AutonomiaCuando"), 1) b:onMouseUp(b.width - ancho * 0.5, b.alto * 2.5) igual(LN.Config.valor("AutonomiaCuando"), 3)
        LN.Piloto.tocar(getCore():getKey(KeybindId.LEFT)) LN.Camara.cerrar() LN.Piloto.vigilar(nil) igual(LN.Piloto.estado, nil) L.elMuro = antes.limites acaba()
    end)
end

return M
end
