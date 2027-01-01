-- Pruebas de los platos: elegir, juntar ingredientes, pasos previos, latas, agua, fuego, servir y aprender recetas.
return function(J)
local M = {}

local function no() return false end

--- Un alimento o utensilio. d: { sirve, dias, especia, cruda, cocido, extras, etiqueta, litros, cabe }.
local function cosa(tipo, d)
    d = d or {}
    local it = J.cosa(tipo, "food", d.peso or 0.1, d)
    if not d.util then it.es = "Food" end
    it.isCooked, it.isBurnt, it.isRotten, it.isFrozen = function() return it.cocido == true end, no, function() return it.podrido == true end, function() return it.helado == true end
    it.haveExtraItems, it.isNoRecipes, it.isSpice, it.isbDangerousUncooked = function() return it.extras ~= nil end, no, function() return it.especia == true end, function() return it.cruda == true end
    it.isCookable, it.getAge, it.getOffAgeMax, it.isDull = function() return it.fuego == true end, function() return 0 end, function() return it.dias or 1000000000 end, no
    it.getMetalValue, it.isEquipped, it.canBeFrozen, it.getDisplayName = function() return 0 end, no, no, function() return tipo end
    if d.cabe then
        it.litros = d.litros or 0
        local f = { isEmpty = function() return it.litros <= 0 end, isPureFluid = function(_, q) return it.sucia ~= true and q == Fluid.Water end, getAmount = function() return it.litros end, getCapacity = function() return d.cabe end, isTainted = function() return it.sucia == true end }
        it.getFluidContainer = function() return f end
    end
    return it
end
M.cosa = cosa

local UTIL = { ["Base.Pot"] = 1.5, ["Base.Saucepan"] = 0.6, ["Base.Bowl"] = 0.6, ["Base.Bucket"] = 10 }
local function util(tipo) return cosa(tipo, { util = true, cabe = UTIL[tipo], litros = 0 }) end

-- Recetas del juego que se prueban: { base, da, máximo, al fuego, agua, admite }.
local VERDURA = { ["Base.Carrots"] = true, ["Base.Potato"] = true, ["Base.Cabbage"] = true, ["Base.Steak"] = true, ["Base.CannedTomatoOpen"] = true, ["Base.OpenBeans"] = true, ["Base.Salt"] = true, ["Base.Rice"] = true, ["Base.Cheese"] = true, ["Base.Pepper"] = true }
local EVOLUCIONA = {
    { "Base.Pot", "Base.PotOfStew", 6, true, 0.9 }, { "Base.Pot", "Base.PotOfSoupRecipe", 6, true, 0.9 }, { "Base.Pan", "Base.PanFriedVegetables", 4, true }, { "Base.WaterPotPasta", "Base.PastaPot", 5, true },
    { "Base.PiePrep", "Base.PieWholeRaw", 4, true }, { "Base.Bowl", "Base.Salad", 6, false }, { "Pizza", "Base.PizzaRecipe", 6, true }, { "Base.BucketEmpty", "Base.BucketOfStew", 6, true, 0.9 }, { "Base.Oatmeal", "Base.Oatmeal", 3, true },
}
-- Pasos previos: lo que gastan, lo que conservan y lo que dan. aprende: hay que saberla.
local HACE = {
    PlacePastaInCookingPot2 = { gasta = { "Base.Pot", "Base.Pasta" }, da = "Base.WaterPotPasta", llena = "Base.Pot" },
    MakePieDough = { gasta = { "Base.Flour2", "Base.Butter", "Base.Salt" }, usa = { "Base.RollingPin", "Base.Spoon", "Base.Bowl" }, da = "Base.PieDough", masa = true, aprende = true, agua = 2 },
    PlacePieInBakingPan = { gasta = { "Base.BakingPan", "Base.PieDough" }, usa = { "Base.RollingPin" }, da = "Base.PiePrep" }, MakePizza = { gasta = {}, da = "Base.PizzaRecipe", aprende = true }, MakeSushi = { gasta = {}, da = "Base.Sushi", aprende = true },
    OpenCannedFood = { da = "Base.CannedTomatoOpen", lata = true }, OpenCannedFoodWithKnifeOrSharpStoneFlake = { da = "Base.CannedTomatoOpen", lata = true }, OpenCannedFood2 = { da = "Base.CannedSardinesOpen", lata = true },
}

-- Las de cocina, con lo que se les pregunta; el resto, como estaban.
local function laReceta(antes)
    return function(g, n)
        if not HACE[n] and not LN.PlatosLista.PASOS[n] then return antes(g, n) end
        return { n = n, needToBeLearn = function() return HACE[n] ~= nil and HACE[n].aprende == true end, getName = function() return n end, sabida = function(yo) return (yo.sabe or yo.recetas or {})[n] == true end }
    end
end

function M.mods(L)
    local g = getScriptManager()
    getScriptManager = function() return g end
    g.getCraftRecipe = laReceta(g.getCraftRecipe)
    Fluid.Water = Fluid.Water or "agua"
    for i, k in ipairs({ "CAN_OPENER", "SHARP_KNIFE", "MIXING_UTENSIL", "ROLLING_PIN", "FLOUR", "PIZZA_SAUCE", "EGG", "BAKING_FAT", "SUGAR", "PASTA" }) do ItemTag[k] = ItemTag[k] or "coc" .. i end
    local lista = {}
    for i, e in ipairs(EVOLUCIONA) do
        lista[i] = {
            getFullResultItem = function() return e[2] end, getBaseItem = function() return e[1] end, getMaxItems = function() return e[3] end, isCookable = function() return e[4] end, getMinimumWater = function() return e[5] or 0 end,
            getItemRecipe = function(_, it) J.preguntas = (J.preguntas or 0) + 1 return VERDURA[it:getFullType()] and {} or nil end, needToBeCooked = function(_, it) return it.antesCocida ~= true or it:isCooked() end,
            hasMinimumWater = function(_, it) return it.litros ~= nil and it.litros / it:getFluidContainer():getCapacity() >= (e[5] or 0) end, getUntranslatedName = function() return e[2] end,
        }
    end
    RecipeManager = { getAllEvolvedRecipes = function() return J.lista(lista) end }
    L.Water = L.Water or {}
    L.Water.findSource = function() return L.grifo or nil end
    L.Needs = L.Needs or {}
    L.Needs.vermin = L.Needs.vermin or no
    L.Auto.isPoisonousItem = function(it) return it.veneno == true end
    L.Cook.fireGets = function(_, fuego) return fuego.sinLena and "no wood" or nil end
    local K = { RECIPES = { { n = "MakePancake" }, { n = "PlacePastaInCookingPot2", fill = { vessel = {}, fluid = "water" }, cook = true }, { n = "MakePieDough", learn = true, fill = { anyWater = 2 } }, { n = "PlacePieInBakingPan" } }, LEARNED = { MakePieDough = true, MakePizza = true, MakeSushi = true } }
    L.Kitchen = K
    K.release, K.counter, K.failed = function() end, function() end, function() end
    K.pour = function(_, plan) return { verter = plan } end
    K.action = function() end
    -- Como la de LOS: mira la primera receta que tenga, con lo que haya en los contenedores.
    K.plan = function(npc, cajas, _, ssq)
        assert(ssq == nil)
        local r = K.RECIPES[1]
        local h, items, fill = HACE[r.n], {}, nil
        if h.aprende and not (npc.sabe or {})[r.n] then return nil end
        for _, l in ipairs({ h.gasta or {}, h.usa or {} }) do
            for _, tipo in ipairs(l) do
                local visto = nil
                for _, c in ipairs(cajas) do for _, it in ipairs(c.t) do if not visto and it:getFullType() == tipo then visto = it end end end
                if not visto then return nil end
                items[#items + 1] = visto
                if tipo == h.llena and visto.litros < visto:getFluidContainer():getCapacity() then fill = visto end
            end
        end
        -- Como fillPlan: sin agua para la masa, solo el primer recipiente vacío donde quepa y la harina.
        if h.agua then
            local vaso, seco = nil, nil
            for _, c in ipairs(cajas) do for _, it in ipairs(c.t) do
                local fc = it.es ~= "Food" and it:getFluidContainer()
                if not vaso and fc and fc:isEmpty() and fc:getCapacity() >= r.fill.anyWater then vaso = it end
                if it:getFullType() == "Base.Flour2" then seco = it end
            end end
            return vaso and { r = r, recipe = r.n, items = { vaso, seco }, fill = vaso, urg = 0 } or nil
        end
        return { r = r, recipe = r.n, items = items, fill = r.fill and fill or nil, urg = 0 }
    end
    K.sortOut = function(npc, before, kept, cruda, plan)
        local a = { {}, {}, {}, {} }
        for _, it in ipairs(npc:getInventory().t) do if not before[it] then table.insert(it.es == "Food" and (cruda(it) and a[1] or a[2]) or plan.r.store and a[4] or a[3], it) end end
        for _, it in ipairs(kept or {}) do table.insert(a[3], it) end
        return a[1], a[2], a[3], a[4]
    end
    -- La cocina de LOS en pequeño: las mismas etapas y los mismos campos.
    L.Cook.step = function(id, npc, br, _, _, cur)
        local job, inv = br.cookJob, npc and npc:getInventory()
        if not L.guisa or not job or cur then return false end
        local function falla(que) br.cookJob = nil job.failedWhy = que return false end
        local function sirve() for _, it in ipairs(job.items) do inv:Remove(it) L.mesa[#L.mesa + 1] = it end br.cookJob = nil return true end
        J.etapas[#J.etapas + 1] = job.stage
        if job.stage == "gather" then
            local g = table.remove(job.gets, 1)
            if g then
                if g.lejos then return true end
                for _, it in ipairs(g.items) do if g.c:contains(it) then g.c:Remove(it) inv:AddItem(it) end end
                return true
            end
            if job.craft then
                local c = job.craft
                if c.fill and not job.filled then if not L.grifo then return falla("no clean water") end c.fill.litros = c.fill:getFluidContainer():getCapacity() job.filled = true end
                if J.sinMesada then return falla("no counter") end
                job.stage, job.before, job.kept = "made", {}, {}
                for _, it in ipairs(inv.t) do job.before[it] = true end
                local h = HACE[c.r.n]
                for _, it in ipairs(c.items) do assert(inv:contains(it), "sin recoger " .. it:getFullType()) end
                -- El juego mira lo que lleva encima, no la lista: si falta algo de la receta, no la hace.
                local function encima(tipo) for _, it in ipairs(inv.t) do if it:getFullType() == tipo then return it end end error("falta " .. tipo) end
                for _, tipo in ipairs(h.gasta or {}) do inv:Remove(encima(tipo)) end
                for _, tipo in ipairs(h.usa or {}) do job.kept[#job.kept + 1] = encima(tipo) end
                if h.agua then assert(c.fill:getFullType() ~= "Base.Bowl" and c.fill.litros >= h.agua, "agua para la masa") c.fill.litros = 0 end
                if h.lata then for i, it in ipairs(c.items) do if i < #c.items then job.kept[#job.kept + 1] = it else inv:Remove(it) end end end
                inv:AddItem(cosa(h.da, { util = h.masa, dias = 3, fuego = not h.masa and not h.lata }))
                J.hechas[#J.hechas + 1] = c.r.n
                return true
            end
            if job.meal then
                local r = job.meal.recipe
                assert(inv:contains(job.meal.base), "sin la base")
                if r:getMinimumWater() > 0 and not r:hasMinimumWater(job.meal.base) then if not L.grifo then return falla("no water") end job.meal.base.litros = 9 end
                job.stage, job.added = "add", 0
                return true
            end
            job.stage = "carry"
            return true
        elseif job.stage == "add" then
            local m = job.meal
            job.added = job.added + 1
            local it, da = m.picks[job.added], m.recipe:getFullResultItem()
            assert(it and inv:contains(it), "ingrediente")
            local plato = nil
            for _, x in ipairs(inv.t) do if x:getFullType() == da and (x ~= m.base or m.base:getFullType() == da) then plato = x end end
            if not plato then inv:Remove(m.base) plato = cosa(da, { fuego = m.recipe:isCookable(), dias = 3 }) inv:AddItem(plato) end
            plato.extras = plato.extras or {}
            inv:Remove(it) table.insert(plato.extras, it:getFullType()) job.xpPending = it
            return true
        elseif job.stage == "carry" then
            for _, it in ipairs(job.items) do inv:Remove(it) job.stoveContainer:AddItem(it) end
            job.stage = "watch"
            return true
        elseif job.stage == "watch" then
            for _, it in ipairs(job.items) do job.stoveContainer:Remove(it) it.cocido = true inv:AddItem(it) end
            job.stage = "serve"
            return true
        elseif job.stage == "back" then
            assert(#job.back.items == 0 and job.stand)
            job.items, job.serveNext, job.stage = job.serveNext, nil, "serve"
            return true
        elseif job.stage == "serve" then return sirve() end
        return falla(job.stage)
    end
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local l, caja, nevera, cola

    local function quiere(id) return l.Bodies.byId[id], l.Brain.state[id] end
    local function empieza(...)
        P.base() l = P.L() l.guisa, l.mesa, l.grifo, J.etapas, J.hechas, cola, J.sinMesada = true, {}, "grifo", {}, {}, {}, nil
        caja, nevera = J.mueble("crate", 4, 4, 500), J.mueble("fridge", 6, 4, 500) J.deposito(l, { caja, nevera }) l.Storage.mark(caja, 0, "anything", true)
        l.Storage.cooksIn = no l.eachSquare = function(_, f) if l.cocinas then f({ getObjects = function() return J.lista(l.cocinas) end, getX = function() return 5 end, getY = function() return 6 end, getZ = function() return 0 end, getRoom = function() return l.dentro and {} or nil end }) end end
        for _, n in pairs(l.Bodies.byId) do n.sabe = nil n.getSquare = function() return J.casilla(1, 1) end n.isRecipeActuallyKnown = function(yo, r) return (yo.sabe or {})[r.n] == true end n.learnRecipe = function(yo, r) yo.sabe = yo.sabe or {} yo.sabe[r] = true end
            local inv = n:getInventory() inv.getFirstTypeRecurse = function(_, t) for _, it in ipairs(inv.t) do if it:getFullType() == t then return it end end end end
        ISTimedActionQueue.lnAdd = ISTimedActionQueue.lnAdd or ISTimedActionQueue.add ISTimedActionQueue.add = function(a) cola[#cola + 1] = a end
        LN.Comunidad.repasar() for id in pairs(l.fichas) do l.fichas[id].order = { kind = "chores" } l.Brain.state[id] = {} end LN.Puente.ponerPrioridad(2, "food", 1)
        for _, it in ipairs({ ... }) do (it.dias and it.es == "Food" and nevera or caja).c:AddItem(it) end
        for _, t in ipairs({ "Base.CannedTomatoOpen", "Base.OpenBeans" }) do J.objetos[t] = { "food", "Food", t } end
        LN.Platos.empezar() J.reloj = J.reloj + 40000
    end
    local function acaba() ISTimedActionQueue.add = ISTimedActionQueue.lnAdd l.guisa, l.cocinas, l.dentro = nil, nil, nil for t in pairs({ ["Base.CannedTomatoOpen"] = 1, ["Base.OpenBeans"] = 1 }) do J.objetos[t] = nil end LN.Platos.empezar() P.fueraBase() end
    local function horno(d)
        d = d or {}
        local c = J.bolsa(d.micro and "microwave" or "stove") c.isPowered = function() return d.sinLuz ~= true end
        local o = { es = d.es or "IsoStove", isMicrowave = function() return d.micro == true end, getContainer = function() return c end, Activated = no, isBroken = no, setMaxTemperature = function() end, setTimer = function() end, getX = function() return 5 end }
        for k, v in pairs(d) do o[k] = v end
        l.cocinas = { o }
        return o
    end
    -- Un minuto de juego: repasa la despensa y quien cocina da los pasos que pueda.
    local function mira() for _ = 1, 40 do J.reloj = J.reloj + 200 LN.Platos.vigilar() end end
    local function cocina(id, veces)
        local npc, br = quiere(id)
        for _ = 1, veces or 40 do
            if not br.cookJob then break end
            J.reloj = J.reloj + 100 l.Cook.step(id, npc, br, l.fichas[id], "companion", nil, J.reloj, l.Brain.ctx)
            for _, a in ipairs(cola) do local v = a.verter v.milk.litros = v.milk.litros - v.r.fill.amount v.fill.litros = v.fill.litros + v.r.fill.amount end if cola[1] then J.vertidas = (J.vertidas or 0) + #cola cola = {} end
        end
        LN.Platos.vigilar()
    end
    local function estado(id) for _, p in ipairs(LN.Platos.ver().lista) do if p.id == id then return p.estado, p end end end
    local function quedan(c, tipo) local n = 0 for _, it in ipairs(c.t) do if it:getFullType() == tipo then n = n + 1 end end return n end

    prueba("platos: un estofado con lo que antes caduca, y a la mesa", function()
        empieza(util("Base.Pot"), cosa("Base.Carrots", { dias = 9 }), cosa("Base.Potato", { dias = 1 }), cosa("Base.Cabbage", { dias = 4 }), cosa("Base.Steak", { dias = 2, cruda = true }), cosa("Base.Steak", { dias = 2, cruda = true }), cosa("Base.Rice"), cosa("Base.Salt", { especia = true }), cosa("Base.Carrots", { dias = 1, podrido = true }), cosa("Base.Carrots", { dias = 1, veneno = true }))
        horno() LN.Config.fijar("IngredientesPlato", 4) mira()
        local _, br = quiere(2) assert(br.cookJob, "quien cocina") igual(br.cookJob.lnPlato.fam, "estofado") igual(LN.Platos.ver().lista[1].estado, "haciendo") igual(LN.Platos.ver().lista[1].quien, LN.Puente.nombre(2)) igual(estado("sopa"), "listo")
        cocina(2) igual(br.cookJob, nil) igual(#l.mesa, 1) local plato = l.mesa[1] igual(plato:getFullType(), "Base.PotOfStew") igual(plato:isCooked(), true, "cocinado antes de servir")
        igual(table.concat(plato.extras, " "), "Base.Potato Base.Steak Base.Cabbage Base.Carrots Base.Salt", "variado, lo que antes caduca y al final la sal") igual(quedan(caja.c, "Base.Rice"), 1, "lo que no caduca se guarda") igual(quedan(nevera.c, "Base.Carrots"), 2, "ni podrido ni envenenado")
        igual(LN.Estado.datos().despensa.platos.estofado, getGameTime():getWorldAgeHours()) assert(LN.Canal.esSimple(LN.Canal.pedir("base", { parte = "cocina" })))
        acaba()
    end)

    prueba("platos: paso a paso, con masa, molde y horno", function()
        empieza(util("Base.Bowl"), util("Base.Bucket"), util("Base.RollingPin"), util("Base.Spoon"), util("Base.BakingPan"), cosa("Base.Flour2"), cosa("Base.Butter"), cosa("Base.Salt", { especia = true }), cosa("Base.Steak", { dias = 3, cruda = true }))
        horno() mira() local npc, br = quiere(2) igual(br.cookJob, nil) local que, p = estado("tarta") igual(que, "receta") igual(p.falta, LN.Puente.revistaDe("MakePieDough"))
        npc.sabe = { MakePieDough = true } J.reloj = J.reloj + 20000 mira() assert(br.cookJob) igual(br.cookJob.lnPlato.fam, "tarta") cocina(2)
        igual(table.concat(J.hechas, " "), "MakePieDough PlacePieInBakingPan") igual(#l.mesa, 1) igual(l.mesa[1]:getFullType(), "Base.PieWholeRaw") igual(l.mesa[1]:isCooked(), true) igual(l.mesa[1].extras[1], "Base.Steak")
        for _, it in ipairs(npc:getInventory().t) do igual(it:getModData().LOS_Haul, true, "las herramientas vuelven al almacen: " .. it:getFullType()) end assert(#npc:getInventory().t >= 3)
        acaba()
    end)

    prueba("platos: latas y agua guardada", function()
        local abre = util("Base.TinOpener") abre.etiqueta = "abrelatas"
        empieza(util("Base.Pot"), cosa("Base.Pasta"), cosa("Base.CannedTomato2"), abre) abre.etiqueta = ItemTag.CAN_OPENER horno()
        for _, it in ipairs(caja.c.t) do if it:getFullType() == "Base.Pasta" then it.etiqueta = ItemTag.PASTA end end
        l.grifo = nil local agua = cosa("Base.WaterBottle", { util = true, cabe = 1 }) agua.litros = 1 caja.c:AddItem(agua) mira() local _, br = quiere(2) igual(br.cookJob, nil, "la reserva no se toca") igual(estado("pasta"), "agua")
        for _ = 1, 9 do local b = cosa("Base.WaterBottle", { util = true, cabe = 1 }) b.litros = 1 caja.c:AddItem(b) end LN.Platos.encargar("pasta") J.reloj = J.reloj + 30000 mira() assert(br.cookJob) igual(br.cookJob.lnPlato.fam, "pasta") J.vertidas = 0 cocina(2)
        igual(table.concat(J.hechas, " "), "OpenCannedFood PlacePastaInCookingPot2") igual(J.vertidas, 2, "dos botellas") igual(l.mesa[1]:getFullType(), "Base.PastaPot") igual(l.mesa[1].extras[1], "Base.CannedTomatoOpen") igual(LN.Estado.datos().despensa.encargos.pasta, nil, "el encargo se cumple")
        acaba()
    end)

    prueba("platos: con qué fuego", function()
        empieza(util("Base.Pan"), util("Base.Bowl"), cosa("Base.Carrots", { dias = 3 }), cosa("Base.Potato", { dias = 3 }), cosa("Base.Steak", { dias = 1, cruda = true })) mira() local _, br = quiere(2)
        igual(estado("salteado"), "fuego") igual(br.cookJob.lnPlato.fam, "ensalada", "sin fuego, algo frio") igual(br.cookJob.stove, nil) cocina(2) igual(l.mesa[1]:getFullType(), "Base.Salad") igual(l.mesa[1]:isCooked(), false) for _, x in ipairs(l.mesa[1].extras) do assert(x ~= "Base.Steak", "nada crudo peligroso en frio") end
        for _ = 1, 2 do nevera.c:AddItem(cosa("Base.Cabbage", { dias = 2 })) end horno({ micro = true }) J.reloj = J.reloj + 40000 mira() igual(estado("salteado"), "fuego", "una sarten no va al microondas")
        horno({ es = "IsoBarbecue", isFireInteractionObject = function() return true end, isPropaneBBQ = function() return true end, hasFuel = function() return true end }) l.dentro = true J.reloj = J.reloj + 40000 mira() igual(estado("salteado"), "fuego") igual(LN.Canal.pedir("base", { parte = "cocina" }).cocina, "bajoTecho") igual(LN.Puente.fuego(), nil)
        l.dentro = nil J.reloj = J.reloj + 40000 mira() igual(br.cookJob.lnPlato.fam, "salteado") igual(br.cookJob.kind, "fire") cocina(2) igual(l.mesa[2]:getFullType(), "Base.PanFriedVegetables")
        acaba()
    end)

    prueba("platos: fallos, sobra comida y apagado", function()
        empieza(util("Base.Pot"), cosa("Base.Carrots", { dias = 9 }), cosa("Base.Potato", { dias = 9 }), cosa("Base.Cabbage", { dias = 9 })) local leno = horno({ es = "IsoFireplace", isFireInteractionObject = function() return true end, isLit = no, hasFuel = no }) leno.sinLena = true
        mira() local npc, br = quiere(2) igual(br.cookJob, nil) igual(estado("estofado"), "lena") igual(#npc:getInventory().t, 0) leno.sinLena = nil LN.Platos.encargar("sopa") mira() igual(br.cookJob.lnPlato.fam, "sopa")
        -- Lo dejan a medias: lo recogido vuelve al almacén y ese plato descansa.
        cocina(2, 2) assert(#npc:getInventory().t > 0) br.cookJob = nil LN.Platos.vigilar() for _, it in ipairs(npc:getInventory().t) do igual(it:getModData().LOS_Haul, true) end igual(estado("sopa") == "fallo" or estado("sopa") == "recipiente", true)
        acaba()
        empieza(util("Base.Pot"), cosa("Base.Carrots", { dias = 9 }), cosa("Base.Potato", { dias = 9 })) horno() for _ = 1, 20 do nevera.c:AddItem(cosa("Base.Salad", { dias = 5, cocido = true, extras = {} })) end mira() _, br = quiere(2) igual(br.cookJob, nil, "ya sobra") igual(estado("estofado"), "listo")
        nevera.c:AddItem(cosa("Base.Cabbage", { dias = 0.2 })) J.reloj = J.reloj + 30000 mira() mira() assert(br.cookJob, "salvo que algo se estropee") br.cookJob = nil LN.Platos.vigilar()
        LN.Config.fijar("Platos", false) J.reloj = J.reloj + 700000 mira() igual(br.cookJob, nil) igual(LN.Platos.ver().activo, false) LN.Config.fijar("Platos", true)
        -- Un error propio no deja a nadie atascado, y lo de LOS sigue igual.
        LN.Platos.encargar("estofado") mira() mira() assert(br.cookJob) br.cookJob.stage, br.cookJob.meal = "add", nil br.cookJob.added = 0 J.errores = nil l.Cook.step(2, quiere(2), br, l.fichas[2], "companion", nil, J.reloj, l.Brain.ctx) igual(br.cookJob, nil) for i = #J.registro, 1, -1 do if string.find(J.registro[i], "Preparar plato", 1, true) then table.remove(J.registro, i) end end
        acaba()
    end)

    prueba("platos: recetas, revistas y salidas", function()
        J.objetos["Base.CookingMag1"], J.objetos["Base.CookingMag3"] = { "books", "Literature", "Revista de cocina", { "MakePieDough" } }, { "books", "Literature", "Pizzas", { "MakePizza" } }
        empieza(util("Base.RollingPin"), util("Base.Spoon"), util("Base.Bowl"), util("Base.BakingPan"), cosa("Base.Flour2"), cosa("Base.Butter"), cosa("Base.Salt"), cosa("Base.Cheese"), cosa("Base.Yeast"), cosa("Base.TomatoPaste")) mira()
        local function pedidos() local t = {} for _, p in ipairs(LN.Platos.faltan()) do t[p.clave] = p.parte end return t end
        local nivel = {} for id, n in pairs(l.Bodies.byId) do n.getPerkLevel = function(_, h) return h == "Cooking" and nivel[id] or 0 end end nivel[1] = 3
        igual(LN.Platos.recetasPara(2), nil, "la lee quien mejor cocina") local r = LN.Platos.recetasPara(1) igual(r.MakePieDough, true) igual(r.MakeSushi, true)
        local f = pedidos() if LN.Puente.revistaDe("MakePizza") then assert(f["t:" .. LN.Puente.revistaDe("MakePizza")]) end assert(f["t:Base.Pot"], "sin olla ni sarten, la buscan") LN.Platos.encargar("salteado") igual(pedidos()["t:Base.Pan"] ~= nil, true) LN.Platos.encargar("salteado")
        J.jugador.isRecipeActuallyKnown = function(_, x) return x.n == "MakePizza" end l.Auto.isNearBase = function() return true end LN.Platos.repasar(J.jugador) igual(LN.Puente.sabeReceta(1, "MakePizza"), true, "se la explicas") igual(LN.Platos.recetasPara(1).MakePizza, nil) J.jugador.isRecipeActuallyKnown = nil
        LN.Config.fijar("AprenderRecetas", false) igual(LN.Platos.recetasPara(1), nil) LN.Config.fijar("AprenderRecetas", true)
        J.objetos["Base.CookingMag1"], J.objetos["Base.CookingMag3"] = nil, nil acaba()
    end)

    prueba("platos: mirar una despensa grande no pesa", function()
        empieza(util("Base.Pot")) horno() l.Storage.containers = function() local t = {} for i = 1, 60 do t[i] = { obj = caja, c = caja.c, sq = J.casilla(4, 4) } end return t end
        local TIPOS = { "Base.Carrots", "Base.Potato", "Base.Steak", "Base.Cosa", "Base.Otra" } for i = 1, 400 do nevera.c:AddItem(cosa(TIPOS[i % 5 + 1], { dias = i % 7 + 1 })) end
        J.preguntas = 0 mira() mira() assert(J.preguntas < 200, "se pregunta por tipo, no por objeto: " .. J.preguntas)
        acaba()
    end)
end

--- La página «Cocina» con un poco de todo, para la captura.
function M.escena(p)
    local d = {
        estofado = { "haciendo", quien = "Ana Pérez" }, sopa = { "listo", encargado = true }, salteado = { "listo", hace = 7 }, asado = { "recipiente", falta = "Base.RoastingPan" }, pasta = { "agua" }, arroz = { "ingredientes" }, pizza = { "receta", falta = "Base.CookingMag3" },
        tarta = { "receta", falta = "Base.CookingMag1" }, pastel = { "receta", falta = "Base.CookingMag1" }, omelette = { "fallo" }, avena = { "lena" }, hamburguesa = { "ingredientes" }, perrito = { "recipiente", falta = "Base.Hotdog_single" }, sandwich = { "listo" }, taco = { "ingredientes" }, ensalada = { "listo", hace = 2 }, frutas = { "mirando" },
    }
    J.objetos["Base.RoastingPan"], J.objetos["Base.Hotdog_single"] = { "tools", "Material", "Fuente de horno" }, { "food", "Food", "Salchicha" }
    LN.Platos.ver = function()
        local t = { lista = {}, activo = true, hechos = 3 }
        for i, fam in ipairs(LN.PlatosLista.LISTA) do local e = d[fam.id] t.lista[i] = { id = fam.id, tipo = fam.da[1], fuego = fam.fuego == true, estado = e[1], quien = e.quien, falta = e.falta, encargado = e.encargado == true, hace = e.hace } end
        return t
    end
    LN.Huerta.ver = function() return { parcelas = 2, plantas = 84, sinAbonar = 12, abono = 0 } end
    p:irA("base/cocina")
end

return M
end
