-- Mesas, comida servida, compostador y heridas, reducidos a lo que usa el mod.
return function(J)

local casilla = J.casilla
J.enSuelo, J.muebles, J.cuartos = {}, {}, {}

local function mundo(it, k) return {
    getItem = function() return it end, getSquare = function() return J.casilla(k[1], k[2]) end, setIgnoreRemoveSandbox = function() end, setExtendedPlacement = function() end,
} end

--- J.muebles["x,y"] = lista de { alto, tabla, encima, tipo }. J.cuartos(x): el cuarto de una casilla.
function J.casilla(x, y)
    local sq, k = casilla(x, y), x .. "," .. y
    if J.muebles[k] then
        local t = {}
        for i, m in ipairs(J.muebles[k]) do t[i] = {
            es = "IsoObject", getProperties = function() return { has = function(_, p) return p == "IsTable" and m.tabla == true or p == "IsTableTop" and m.encima == true end } end,
            getSurfaceOffsetNoTable = function() return m.alto or 0 end, hasWater = function() return m.agua == true end, getContainer = function() return m.tipo and J.bolsa(m.tipo) or nil end,
        } end
        sq.getObjects = function() return J.lista(t) end
    end
    -- A los muebles de otras pruebas les falta decir que no son mesas.
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        o.getProperties, o.hasWater, o.getSurfaceOffsetNoTable = o.getProperties or function() end, o.hasWater or function() return false end, o.getSurfaceOffsetNoTable or function() return 0 end
        o.getContainer = o.getContainer or function() end
        o.getContainerCount = o.getContainerCount or function() return 0 end
        o.getAttachedAnimSprite, o.getSpriteName = o.getAttachedAnimSprite or function() end, o.getSpriteName or function() end
    end
    sq.getRoom = function() if J.casa then return J.casa(x, y) and "sala" or nil end return J.cuarto and J.cuarto(x) or "sala" end
    if J.enSuelo[k] then sq.getWorldObjects = function() return J.lista(J.enSuelo[k]) end end
    sq.AddWorldInventoryItem = function(_, it, dx, dy, z)
        local wo = mundo(it, { x, y })
        J.enSuelo[k] = J.enSuelo[k] or {}
        table.insert(J.enSuelo[k], wo)
        it.wo, it.z, it.caja = wo, z, nil
        return it
    end
    return sq
end

--- Un plato. d: como en J.comida.
function J.plato(tipo, d)
    local it, md = J.comida(tipo, d), {}
    it.getModData, it.getWorldItem, it.getType = function() return md end, function() return it.wo end, function() return tipo end
    it.getHungChange = function() return -0.3 end
    return it
end
ISEatFoodAction = { new = function(_, _, it) return { que = "come", a = it } end }

--- Herida. d: { sangra, vendada, sucia, cristal, bala, profunda, cosida, rota, ferula, infectada, limpia }.
function J.herida(d)
    local function si(v) return function() return v == true end end
    return {
        bitten = si(false), isCut = si(false), scratched = si(false), isDeepWounded = si(d.profunda),
        bleeding = si(d.sangra), bandaged = si(d.vendada), isBandageDirty = si(d.sucia), getBandageLife = function() return 1 end, haveGlass = si(d.cristal), haveBullet = si(d.bala),
        deepWounded = si(d.profunda), stitched = si(d.cosida), getFractureTime = function() return d.rota and 10 or 0 end, getSplintFactor = function() return d.ferula and 1 or 0 end,
        isInfectedWound = si(d.infectada), getAlcoholLevel = function() return d.limpia and 1 or 0 end,
    }
end
MoodleType = { PAIN = "dolor" }

--- Lo añade a LOS y vacía el mundo. L.montones: compostadores { c, x }.
function J.mesas(L)
    J.enSuelo, J.muebles, J.cuarto = {}, {}, nil
    L.montones, L.kits = {}, {}
    L.Objectives = {
        resupply = function(id) J.llamadas[#J.llamadas + 1] = { "abastece", id } if L.alAbastecer then L.alAbastecer() end return false end,
        --- La primera vez está de camino; la segunda, allí. L.falla: no llega.
        walkTo = function(_, _, _, _, _, job, tag, que)
            if L.falla then return "failed" end
            if job.camino then return "here" end
            job.camino = true
            J.llamadas[#J.llamadas + 1] = { "va", job.stand:getX(), tag, que }
            return "busy"
        end,
    }
    L.Needs = {
        isHungry = function(npc) return npc.hambriento == true end, trivial = function() return false end, foodProblem = function(it) return it:isRotten() and "rotten" or nil end,
        vermin = function(it) return it.bicho == true end,
        readyFood = function(npc) return npc:getInventory():getFirstEvalRecurse(function(it) return it.es == "Food" end) ~= nil end,
    }
    L.Take = { fromFloor = function(npc, wo)
        for _, t in pairs(J.enSuelo) do for i, o in ipairs(t) do if o == wo then
            table.remove(t, i)
            wo:getItem().wo = nil
            npc:getInventory():AddItem(wo:getItem())
            return true
        end end end
        return false
    end }
    L.Compost = {
        compostable = function(it) return it.es == "Food" and it:isRotten() end,
        list = function() local t = {} for _, m in ipairs(L.montones) do t[#t + 1] = { c = m.c, sq = J.casilla(m.x, 0) } end return t end,
        placeFor = function(it) if L.montones[1] and it:isRotten() then return { c = L.montones[1].c, sq = J.casilla(L.montones[1].x, 0) } end end,
    }
    L.pide = {}
    L.Mind.step = function(id, npc) local t = L.Trade.shortOf(npc) for _, k in ipairs({ "water", "medical", "ammo", "weapon" }) do if t[k] then J.llamadas[#J.llamadas + 1] = { "pide", id, k } end end end
    L.Trade.shortOf = function(npc) local t = {} for k in pairs(L.pide[npc.id] or {}) do t[k] = true end return t end
    L.SelfCare = { kit = function(npc) return L.kits[npc.id] or {} end }
end

end
