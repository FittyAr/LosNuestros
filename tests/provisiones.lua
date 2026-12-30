-- Pruebas de las conservas y del agua de lluvia.
return function(J)
local M = {}

function M.mods(L)
    L.Needs.allOn, L.Needs.openerFor, L.Needs.carries = function() return {} end, function() end, function() return true end
    Fluid.Water, Fluid.TaintedWater, ItemTag.CAN_OPENER, ItemTag.SHARP_KNIFE = "agua", "sucia", "abrelatas", "cuchillo"
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local L = P.L

    local function liquido(cabe, agua, sucia, lluvia)
        local f = { cabe = cabe, n = agua or 0, sucia = sucia, lluvia = lluvia or 0 }
        f.getCapacity, f.getAmount, f.getFreeCapacity = function() return f.cabe end, function() return f.n end, function() return f.cabe - f.n end
        f.isEmpty, f.isTainted, f.isPoisonous, f.getRainCatcher = function() return f.n <= 0 end, function() return f.n > 0 and f.sucia == true end, function() return false end, function() return f.lluvia end
        f.isPureFluid = function(_, que) return f.n > 0 and (que == Fluid.TaintedWater) == (f.sucia == true) end f.contains = f.isPureFluid
        f.transferFrom = function(_, de, n) if de.sucia then f.sucia = true end f.n, de.n = f.n + n, de.n - n end
        f.Empty, f.addFluid = function() f.n, f.sucia = 0, nil end, function(_, que, n) f.n, f.sucia = f.n + n, que == Fluid.TaintedWater or nil end
        return f
    end
    local function envase(tipo, ...) local f = liquido(...) local it = J.cosa(tipo, "water", 0.5) it.f = f it.getFluidContainer = function() return f end it.setWorldItem, it.getDisplayCategory = function() end, function() return tipo == "Base.PetrolCan" and "VehicleMaintenance" or "WaterContainer" end return it end

    local function puesto()
        P.base() local l = L() l.Auto.isNearBase = function() return true end local npc, br = l.Bodies.byId[2], {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" }
        local inv = npc:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
        local function hace(nombre, prisa) local k, n = l.propias[nombre], 0 J.reloj = J.reloj + 310000 local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj }
            while k.wants(x) and n < 60 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end return n end
        return l, npc, br, inv, hace
    end

    prueba("conservas: con hambre abren latas aunque el abrelatas lo tenga otro", function()
        local l, npc, br, inv, hace = puesto() local hambre = 0.5 npc.getStats = function() return { get = function() return hambre end } end npc.getSquare = function() return J.casilla(1, 0) end
        local caja = J.mueble("shelves", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "food", true) local antes = l.Needs
        l.Needs = setmetatable({ foodProblem = function(it) return it.mal end, trivial = function(it) return it.trivial == true end, vermin = function() return false end, isHungry = function() return hambre > 0.25 end, allOn = function(n) local t = {} for _, it in ipairs(n:getInventory().t) do t[#t + 1] = { item = it } end return t end,
            openerFor = function(todo) for _, e in ipairs(todo) do if e.item.etiqueta == ItemTag.CAN_OPENER or e.item.etiqueta == ItemTag.SHARP_KNIFE then return "OpenCannedFood", e end end return nil, nil, "needs" end,
            carries = function(n) for _, it in ipairs(n:getInventory().t) do if it.es == "Food" and not it.mal then return true end end return false end }, { __index = antes })
        local function comida(tipo, mal, trivial) return J.cosa(tipo, "food", 1, { es = "Food", mal = mal, trivial = trivial, isRotten = function() return false end, getHungChange = function() return -0.2 end, getType = function() return (string.gsub(tipo, "Base.", "")) end }) end
        LN.Puente.vigilarConservas() local function lleva(tipo) for _, it in ipairs(inv.t) do if it.tipo == tipo then return it end end end
        caja.c:AddItem(comida("Base.TinnedBeans", "sealed")) igual(hace("lnConserva"), 0, "sin con qué abrirla") igual(LN.Puente.faltaAbrelatas(), true) local hay = false for _, f in ipairs(LN.Almacen.faltas()) do hay = hay or f.id == "abrelatas" end igual(hay, true)
        J.objetos["Base.TinOpener"] = { "cooking", "Normal", "Abrelatas" } igual(LN.Canal.pedir("resolver", { id = "abrelatas" }).ok, true) J.objetos["Base.TinOpener"] = nil igual(LN.Busqueda.lista()[1].clave, "t:Base.TinOpener")
        local abre = J.cosa("Base.TinOpener", "cooking", 0.1, { etiqueta = ItemTag.CAN_OPENER, isDull = function() return false end }) local otro = l.Bodies.byId[1] otro:getInventory():AddItem(abre) otro.getSquare, otro.getPrimaryHandItem = function() return J.casilla(5, 0) end, function() end
        assert(hace("lnConserva") > 0) assert(lleva("Base.TinnedBeans"), "la lata") assert(lleva("Base.TinOpener"), "y el abrelatas de Ana") igual(LN.Puente.faltaAbrelatas(), false) igual(br.lnConserva, nil)
        -- El cuchillo del almacén vuelve cuando ya no tiene hambre.
        for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end caja.c:AddItem(comida("Base.TunaTin", "sealed")) caja.c:AddItem(J.cosa("Base.KitchenKnife", "cooking", 0.1, { etiqueta = ItemTag.SHARP_KNIFE, isDull = function() return false end })) hace("lnConserva") local k = lleva("Base.KitchenKnife") assert(k) hambre = 0.1 hace("lnConserva") igual(k:getModData().LOS_Haul, true)
        -- La miel, si no hay otra cosa; el orégano, nunca.
        hambre = 0.3 for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end caja.c:AddItem(comida("Base.Seasoning_Oregano", nil, true)) igual(hace("lnConserva"), 0) caja.c:AddItem(comida("Base.Honey", nil, true)) assert(hace("lnConserva") > 0) assert(lleva("Base.Honey"))
        for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end caja.c:AddItem(comida("Base.Honey", nil, true)) LN.Config.fijar("Conservas", false) igual(hace("lnConserva"), 0) LN.Config.fijar("Conservas", true) l.Needs = antes P.fueraBase()
    end)

    prueba("lluvia: la recogen, la hierven, la guardan y sacan recipientes", function()
        local l, npc, br, inv, hace = puesto() local caja = J.mueble("shelves", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "food", true) local antes, corte, fuego = l.eachSquare, SandboxVars.WaterShutModifier, LN.Puente.fuego
        local suelo, puestos, sitio = {}, {}, nil
        local function pon(it) local wo = { es = "IsoWorldInventoryObject", getItem = function() return it end, getFluidContainer = it.getFluidContainer, removeFromWorld = function() end, removeFromSquare = function() end, setSquare = function() end, sync = function() end } wo.getSquare = function() return wo.fuera ~= true and sitio or nil end suelo[#suelo + 1] = wo return wo end
        local function casilla(x, cosas) return { getX = function() return x end, getY = function() return 0 end, getZ = function() return 0 end, isOutside = function() return true end, getFloor = function() return {} end, isFree = function() return true end, getObjects = function() return J.lista(cosas) end,
            transmitRemoveItemFromSquare = function(_, wo) wo.fuera = true for i, w in ipairs(suelo) do if w == wo then table.remove(suelo, i) end end end, AddWorldInventoryItem = function(_, it) puestos[#puestos + 1] = it pon(it) end } end
        sitio = casilla(6, suelo) local libre = casilla(7, {}) l.eachSquare = function(_, f) return f(sitio) or f(libre) end l.Scavenge.weightRoom = function() return 20 end
        local cubo = envase("Base.Bucket", 10, 6, true, 1) local wo = pon(cubo) local a, b = envase("Base.WaterBottle", 2), envase("Base.PopBottle", 1) local bidon = envase("Base.PetrolCan", 10) for _, it in ipairs({ bidon, a, b }) do caja.c:AddItem(it) end
        SandboxVars.WaterShutModifier = 14 J.hora = 10 LN.Puente.fuego = function() return casilla(2, {}) end LN.Puente.vigilarLluvia()
        igual(hace("lnLluvia"), 0, "con agua corriente no hace falta") J.hora = 24 * 30 + 10 LN.Config.fijar("AguaLluvia", false) igual(hace("lnLluvia"), 0) LN.Config.fijar("AguaLluvia", true)
        assert(hace("lnLluvia") > 0) igual(a.f.n, 2) igual(b.f.n, 1) igual(a.f.sucia, nil, "hervida") igual(cubo.f.n, 3) igual(bidon.f.n, 0, "la gasolina no") igual(a:getModData().LOS_Haul, true, "al almacén") igual(inv:contains(a), true)
        -- Sin envases libres se lleva el cubo entero; sin fuego, el agua se guarda sin hervir y se avisa.
        for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end LN.Puente.fuego = function() end J.reloj = J.reloj + 70000 igual(LN.Puente.aguaDeLluvia().litros, 3) igual(LN.Puente.aguaDeLluvia().hierve, false) local function falta(id) for _, f in ipairs(LN.Almacen.faltas()) do if f.id == id then return true end end return false end igual(falta("hervir"), true)
        assert(hace("lnLluvia") > 0) igual(inv:contains(cubo), true) igual(cubo.f.sucia, true) igual(#suelo, 0) igual(falta("lluvia"), true)
        -- Y con el almacén lleno de cubos vacíos, los saca.
        inv:Remove(cubo) cubo.f.n = 0 caja.c:AddItem(cubo) J.reloj = J.reloj + 70000 LN.Config.fijar("SacarRecipientes", false) igual(hace("lnLluvia"), 0) LN.Config.fijar("SacarRecipientes", true) assert(hace("lnLluvia") > 0) igual(puestos[1], cubo) igual(cubo:getModData().LOS_Placed, "7,0,0") igual(falta("lluvia"), false)
        l.eachSquare, SandboxVars.WaterShutModifier, LN.Puente.fuego, J.hora = antes, corte, fuego, nil P.fueraBase()
    end)
end

return M
end
