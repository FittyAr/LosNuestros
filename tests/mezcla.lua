-- Los acabados de piedra, ladrillo y metal: quién sabe hacerlos, el cemento que se mezcla y el soplete que se recarga.
return function(J)
local M = {}

local OFICIO = { Brick = "Masonry", Stone = "Masonry", Metal = "MetalWelding" }
local CEMENTO, LLANA = { { "Base.BucketConcreteFull", "Base.BucketCarvedConcreteFull" }, 2, usos = 0.25 }, { { "Base.MasonsTrowel" }, 1, queda = true }
local SOPLETE, MASCARA, VARILLAS = { { "Base.BlowTorch" }, 4, usos = 0.1 }, { { "Base.WeldingMask" }, 1, queda = true }, { { "Base.WeldingRods" }, 4, usos = 0.05 }

-- La receta de una pieza, como en el juego: los niveles de las de oficio y sus entradas.
local function receta(que)
    local oficio = OFICIO[string.sub(que, 1, 5)]
    local nivel = not oficio and ((LastOnesStanding.niveles or {})[que] or 1) or oficio == "Masonry" and (string.find(que, "Lvl2") and 5 or 2) or string.find(que, "Lvl2") and 5 or 3
    local entradas = not oficio and {} or oficio == "Masonry" and { LLANA, CEMENTO } or string.find(que, "Door") and {} or { MASCARA, SOPLETE, VARILLAS }
    local r = { nombre = que }
    r.oficio, r.nivel = oficio or "Woodwork", nivel
    r.getName, r.getTranslationName, r.getTime, r.getTimedActionScript = function() return que end, function() return "Nombre de " .. que end, function() return 200 end, function() end
    r.needToBeLearn = function() return string.sub(que, 1, 9) == "MetalWall" or string.sub(que, 1, 11) == "MetalWindow" end
    r.getRequiredSkillCount, r.getRequiredSkill = function() return 1 end, function() return { getPerk = function() return { getName = function() return r.oficio end, es = r.oficio } end, getLevel = function() return nivel end } end
    local t = {}
    for i, e in ipairs(entradas) do t[i] = {
        getResourceType = function() return ResourceType.Item end, isItemCount = function() return false end, isKeep = function() return e.queda == true end, isDestroy = function() return false end, getIntAmount = function() return e[2] end, canUseItem = function() return true end,
        getPossibleInputItems = function() local s = {} for k, tipo in ipairs(e[1]) do s[k] = { getFullName = function() return tipo end, isItemType = function(_, x) return x == ItemType.DRAINABLE and e.usos ~= nil end, getUseDelta = function() return e.usos end } end return J.lista(s) end,
    } end
    r.getInputs = function() return J.lista(t) end
    return r
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual

    -- Un plano mínimo de dos paredes, con las recetas de arriba, y quien trabaja en él. sabe = { [id] = { oficio = nivel } }.
    local function con(sabe, fn)
        P.base() local l = P.L()
        local antes = { SpriteConfigManager.GetObjectInfo, LN.Puente.recetaObra, LN.Puente.requisito, l.Craft.able, LN.Planos.piezas, LN.Planos.tipos, LN.Puente.estadoPieza, LN.Puente.levantar, LN.Puente.fichaLibre, getScriptManager, LN.Puente.conocePlano, LN.Puente.sabeConstruir, LN.Puente.tieneOficio, FluidCategory, J.hora, l.Water.findSource, l.Water.useSource, LN.Puente.valeUtil }
        local suyas, fichas = {}, {} local function de(que) suyas[que] = suyas[que] or receta(que) return suyas[que] end
        SpriteConfigManager.GetObjectInfo = function(que) return { getRecipe = function() return { getCraftRecipe = function() return de(que) end } end, getFace = function() end } end
        LN.Puente.requisito = function(que) local r = de(que) return { habilidad = r.oficio, id = r.oficio, nivel = r.nivel } end
        LN.Puente.tieneOficio = function(id, que) local r = de(que) return ((sabe[id] or {})[r.oficio] or 0) >= r.nivel end
        LN.Puente.conocePlano = function(id, que) return not de(que).needToBeLearn() or (sabe[id] or {}).plano == true end
        LN.Puente.sabeConstruir = function(id, que) return LN.Puente.tieneOficio(id, que) and LN.Puente.conocePlano(id, que) end
        -- La ficha se saca de la receta igual que en el juego.
        LN.Puente.fichaLibre = function(que)
            if fichas[que] then return fichas[que] end
            local f, r = { materiales = {}, utiles = {} }, de(que):getInputs()
            for i = 0, r:size() - 1 do local e = r:get(i) local p = e:getPossibleInputItems() local u = { p:get(0):getFullName(), e:getIntAmount(), i = i } if p:size() > 1 then u.vale = {} for k = 0, p:size() - 1 do u.vale[k + 1] = p:get(k):getFullName() end end
                if p:get(0):isItemType(ItemType.DRAINABLE) then local cada = math.floor(1 / p:get(0):getUseDelta() + 0.5) u.usos, u.cada, u[2] = u[2], cada, math.ceil(u[2] / cada) end
                u.saco, u.gas = u[1] == "Base.BucketConcreteFull" and LN.Puente.SACO or nil, u[1] == "Base.BlowTorch" and LN.Puente.TANQUE or nil f.utiles[i + 1] = u end
            fichas[que] = f return f
        end
        LN.Puente.valeUtil = function(_, u) return function(it) local si = it.tipo == u[1] for _, x in ipairs(u.vale or {}) do si = si or x == it.tipo end return si and (not u.usos or it:getCurrentUses() > 0) end end
        FluidCategory = { Water = "agua" } getScriptManager = function() local g = antes[10]() return setmetatable({ getCraftRecipe = function() return { getTime = function() return 150 end, getTimedActionScript = function() end } end }, { __index = g }) end
        l.Auto.isNearBase, J.hora, l.niveles = function(x) return x < 60 end, 300, {} LN.Estado.datos().obras.lista = {}
        local caja = J.mueble("crate", 4, 4, 100000) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true)
        local npc, br = l.Bodies.byId[2], {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" }
        local inv, mete = npc:getInventory(), nil for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
        inv.getAllEvalRecurse = function(_, f) local t = {} for _, it in ipairs(inv.t) do if f(it) then t[#t + 1] = it end end return J.lista(t) end for _, n in pairs(l.Bodies.byId) do local i = n:getInventory() i.containsTypeRecurse = function(_, tipo) for _, it in ipairs(i.t) do if it.tipo == tipo then return true end end return false end end
        local function gasta(tipo, usos, de_) local it = J.cosa(tipo, "tools", 1, { es = "DrainableComboItem", canBeActivated = function() return false end, usos = usos, max = de_ or usos }) it.getCurrentUses, it.getMaxUses, it.getCurrentUsesFloat = function() return it.usos end, function() return it.max end, function() return it.usos / it.max end it.setCurrentUses, it.setCurrentUsesFloat = function(_, n) it.usos = n end, function(_, n) it.usos = math.floor(n * it.max + 0.5) end return it end
        mete = inv.AddItem inv.AddItem = function(yo, it) if it == "Base.BucketConcreteFull" or it == "Base.BucketCarvedConcreteFull" then it = gasta(it, 4) elseif type(it) == "string" then it = J.cosa(it, "materials", 1) end mete(yo, it) return it end
        local function balde(tipo, litros, otra) local it = J.cosa(tipo, "tools", 1) local f = { n = litros or 0 } f.getAmount, f.isEmpty, f.isAllCategory = function() return f.n end, function() return f.n <= 0 end, function(_, c) return c == "agua" and not otra end it.f = f it.getFluidContainer = function() return f end return it end
        -- El agua: un grifo que da lo que diga J.grifo.
        l.Water.findSource = function() if J.grifo then return { "grifo" }, J.casilla(20, 9), J.casilla(20, 10), false end end
        l.Water.useSource = function(_, _, bebe, baldes, anade) igual(bebe, false) local a = { que = "agua", a = baldes[1].tipo } a.hacer = function() baldes[1].f.n = math.min(10, baldes[1].f.n + J.grifo) end anade(a) igual(a.tag, "lnObra") return 1 end
        -- Dos paredes sueltas, y se apunta lo que llevaba quien las levanta.
        local hechas = {} LN.Puente.estadoPieza = function(p) return hechas[p.x] and "hecha" or "falta" end
        LN.Puente.levantar = function(quien, p) hechas[p.x] = true local t, vacio = {}, nil for _, it in ipairs(quien:getInventory().t) do t[#t + 1] = it.tipo if it.tipo:find("ConcreteFull") then it.usos = it.usos - 2 if it.usos <= 0 then vacio = it end elseif it.tipo == "Base.BlowTorch" or it.tipo == "Base.WeldingRods" then it.usos = it.usos - 4 end end if vacio then quien:getInventory():Remove(vacio) quien:getInventory():AddItem(balde("Base.Bucket")) end -- Como en el juego.
            hechas[#hechas + 1] = table.concat(t, " ") return true end
        LN.Obras.empezar()
        local function encarga(que, cuantas) local t = {} for i = 1, cuantas do t[i] = { que = que, clase = "muro", orden = 1, x = i, y = 0, z = 0, lado = 2 } end
            LN.Planos.piezas, LN.Planos.tipos = function() return t end, function() return { que } end
            local o = { n = 900 + #que, id = "casal", plano = true, x = 10, y = 10, z = 0, lado = 1, acabado = 7, van = 0, previas = 0, hechas = {}, pausas = {}, puesto = {}, materiales = LN.Planos.suma(t), en = { x = 10, y = 11 } } LN.Estado.datos().obras.lista = { o } return o end
        local function hace(n) local k = l.propias.obra for _ = 1, n or 1 do J.reloj = J.reloj + 700000 local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj } local v = 0 while k.wants(x) and v < 80 do k.run(x) J.reloj, x.now, v = J.reloj + 3000, J.reloj + 3000, v + 1 end end return #hechas end
        local function ver() J.reloj = J.reloj + 11000 local d = LN.Canal.pedir("base", { parte = "obras" }) assert(LN.Canal.esSimple(d)) return d.obras.lista[1] end
        local ok, por = pcall(fn, { l = l, npc = npc, caja = caja.c, encarga = encarga, hace = hace, ver = ver, balde = balde, gasta = gasta, hechas = hechas, pon = function(tipo, n) for _ = 1, n or 1 do caja.c:AddItem(J.cosa(tipo, "materials", 1)) end end })
        inv.AddItem, J.grifo, l.Brain.state[2], l.niveles = mete, nil, nil, {} LN.Estado.datos().obras.lista = {}
        SpriteConfigManager.GetObjectInfo, LN.Puente.recetaObra, LN.Puente.requisito, l.Craft.able, LN.Planos.piezas, LN.Planos.tipos, LN.Puente.estadoPieza, LN.Puente.levantar, LN.Puente.fichaLibre, getScriptManager, LN.Puente.conocePlano, LN.Puente.sabeConstruir, LN.Puente.tieneOficio, FluidCategory, J.hora, l.Water.findSource, l.Water.useSource, LN.Puente.valeUtil = unpack(antes, 1, 18)
        P.fueraBase() if not ok then error(por, 0) end
    end
    local function encima(inv, tipo) local n = 0 for _, it in ipairs(inv.t) do if it.tipo == tipo then n = n + 1 end end return n end
    local function faltan() local t = {} for _, f in ipairs(LN.Obras.faltan()) do t[f.clave] = f.cantidad end return t end

    prueba("acabados: sin cemento mezclado, lo mezcla quien construye", function() con({ [2] = { Masonry = 5, Woodwork = 9 } }, function(c)
        local o = c.encarga("BrickWallLvl2", 3) local falta = faltan() igual(falta["t:Base.ConcretePowder"], 2, "tres paredes, dos baldes") igual(falta["t:Base.BucketConcreteFull"], nil, "el mezclado no se encuentra") igual(falta["t:Base.Bucket"], 1) igual(falta["t:Base.MasonsTrowel"], 1) igual(falta["t:Base.ClayBrick"], 12)
        c.pon("Base.ClayBrick", 12) c.pon("Base.MasonsTrowel") igual(c.ver().estado, "sinMaterial") igual(c.hace(), 0) c.pon("Base.ConcretePowder", 2) igual(c.hace(), 0, "sin balde no") igual(o.sinUtil, "Base.Bucket") igual(c.ver().estado, "sinUtil")
        local b = c.balde("Base.BucketEmpty") c.caja:AddItem(b) igual(c.hace(), 0, "sin agua no") igual(o.sinUtil, "agua") assert(c.caja:contains(b), "sin agua no mueve el balde")
        J.grifo = 6 J.llamadas = {} igual(c.hace(4), 3, "las tres") igual(encima(c.caja, "Base.ConcretePowder"), 0, "dos sacos") igual(c.caja:contains(b), false) assert(c.hechas[1]:find("BucketConcreteFull"), c.hechas[1]) igual(o.sinUtil, nil)
        local viajes, mezclas = 0, 0 for _, x in ipairs(J.llamadas) do if x[1] == "agua" then viajes = viajes + 1 elseif x[1] == "LNPreparar" then mezclas = mezclas + 1 end end igual(mezclas, 2) assert(viajes >= 2, "el grifo da seis litros: " .. viajes)
    end) end)

    prueba("acabados: el balde con otra cosa no se toca y el grifo que no da se deja", function() con({ [2] = { Masonry = 5 } }, function(c)
        local o = c.encarga("BrickWallLvl2", 1) c.pon("Base.ClayBrick", 4) c.pon("Base.MasonsTrowel") c.pon("Base.ConcretePowder") local gasolina = c.balde("Base.Bucket", 5, true) c.caja:AddItem(gasolina) J.grifo = 5
        igual(c.hace(), 0) igual(o.sinUtil, "Base.Bucket") igual(gasolina.f.n, 5) c.caja:AddItem(c.balde("Base.BucketCarved")) J.grifo = 0 igual(c.hace(), 0) igual(o.sinUtil, "agua", "tras unos viajes lo deja") J.grifo = 10 igual(c.hace(2), 1) assert(c.hechas[1]:find("BucketCarvedConcreteFull"), c.hechas[1])
    end) end)

    prueba("acabados: el soplete vacio se recarga en el tanque", function() con({ [2] = { MetalWelding = 5, plano = true } }, function(c)
        local o = c.encarga("MetalWallLvl2", 3) igual(faltan()["t:Base.PropaneTank"], 1, "doce usos son mas de un soplete") c.pon("Base.SmallSheetMetal", 12) c.pon("Base.WeldingMask")
        local soplete, varillas, tanque = c.gasta("Base.BlowTorch", 5, 10), c.gasta("Base.WeldingRods", 20), c.gasta("Base.PropaneTank", 100) c.caja:AddItem(soplete) c.caja:AddItem(varillas)
        igual(c.hace(2), 1, "con cinco usos, una pared") igual(o.sinUtil, "Base.PropaneTank") igual(c.ver().estado, "sinUtil") c.caja:AddItem(tanque) igual(c.hace(3), 3) assert(c.caja:contains(tanque), "el tanque no se mueve") igual(tanque.usos < 40 and tanque.usos > 20, true, tostring(tanque.usos)) igual(varillas.usos, 8)
    end) end)

    prueba("acabados: un plano puede pedir dos oficios y una revista", function()
        con({ [1] = { Masonry = 5, MetalWelding = 9 }, [2] = { Woodwork = 9 } }, function(c)
            local pide = LN.ObrasPlano.requisitos("casal", 7) igual(pide[1].id, "Masonry", "primero el de la pared") igual(pide[1].nivel, 5) igual(pide[2].id, "Woodwork") igual(#LN.ObrasPlano.requisitos("casal", 1), 1) igual(LN.ObrasPlano.requisitos("casal", 9)[1].id, "MetalWelding")
            local casa for _, x in ipairs(LN.Canal.pedir("obras")) do if x.id == "casal" then casa = x end end local a = {} for _, x in ipairs(casa.acabados) do a[x.n] = x end igual(#a[7].pide, 2) assert(a[7].sabe and a[7].sabe:find(", "), "entre dos") igual(a[9].sabe, nil, "nadie ha leido la revista") igual(casa.acabado, 3, "de entrada, tablas")
            LN.Estado.datos().obras.lista = { { n = 1, id = "casal", plano = true, x = 1, y = 1, z = 0, lado = 1, acabado = 9, van = 0, previas = 0, hechas = {}, pausas = {}, puesto = {}, materiales = {} } } igual(LN.Obras.planosPendientes().MetalWallLvl2, true) igual(LN.Obras.planosPendientes().WoodenDoorLvl3, nil) igual(#LN.Obras.sinSaber(), 0)
        end)
    end)

    prueba("acabados: cada uno cambia algo en los planos que lo ofrecen", function()
        igual(LN.Planos.cambia("casal", 7), true) local sinPared = 0 for _, p in ipairs(LN.Planos.LISTA) do local propia = false for _, x in ipairs(LN.Planos.piezas(p.id, 1, 5)) do propia = propia or x.que:find("^Stone") ~= nil end igual(LN.Planos.cambia(p.id, 5), propia, p.id) if not propia then sinPared = sinPared + 1 end end assert(sinPared > 0, "hay planos sin paredes")
        for _, p in ipairs(LN.Planos.piezas("casal", 1, 7)) do assert(p.clase ~= "marco" and p.clase ~= "pared", p.que) end local marcos = 0 for _, p in ipairs(LN.Planos.piezas("casal", 1, 9)) do if p.clase == "marco" then marcos = marcos + 1 end end assert(marcos > 10, "el metal se suelda sobre madera") igual(LN.Planos.peores("MetalWallLvl2")[1], "MetalWallLvl1")
    end)
end

return M
end
