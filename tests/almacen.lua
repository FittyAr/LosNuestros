-- Almacén y camas de LOS y Enhanced, reducidos a lo que usa el mod. Los contenedores de J.deposito se pueden llenar y marcar.
return function(J)

ItemTag = { RIP_CLOTHING_COTTON = "tela" }
ArrayList = { new = function() local t = {} return { add = function(_, x) t[#t + 1] = x end, t = t } end }

Fluid, ZomboidGlobals, CharacterActionAnims = { Petrol = "gasolina" }, { BurnCorpsePetrolAmount = 0.2 }, { Pour = "vierte" }
IsoFireManager = { StartFire = function(_, sq) J.fuego = J.fuego or {} J.fuego[sq:getX() .. "," .. sq:getY()] = true end }
--- Las acciones propias se hacen al momento. J.corta: las interrumpen.
ISBaseTimedAction = {
    derive = function(_, tipo) return { Type = tipo } end, perform = function() end,
    new = function(clase, npc)
        local a = { character = npc, que = clase.Type }
        a.hacer = function() if not J.corta and clase.isValid(a) then clase.perform(a) end end
        return a
    end,
}

--- Una cosa con su categoría y su peso.
function J.cosa(tipo, clase, peso, extra)
    local it = { tipo = tipo, clase = clase, peso = peso or 1 }
    it.getFullType = function() return tipo end
    it.isFavorite, it.isBroken, it.getCondition = function() return it.favorito == true end, function() return it.estado == 0 end, function() return it.estado or 10 end
    local md = {}
    it.getModData, it.hasModData = function() return md end, function() return true end
    it.getUnequippedWeight, it.getFluidContainer, it.getContainer, it.UseAndSync = function() return it.peso end, function() end, function() return it.caja end, function() it.usos = (it.usos or 0) + 1 end
    it.hasTag = function(_, t) return it.etiqueta == t end
    for k, v in pairs(extra or {}) do it[k] = v end
    return it
end

function J.mueble(tipo, x, y, cabe)
    local c = J.bolsa(tipo)
    c.getCapacity = function() return cabe or 50 end
    c.getContentsWeight = function() local n = 0 for _, it in ipairs(c.t) do n = n + (it.peso or 1) end return n end
    c.hasRoomFor = function(_, _, it) return c:getContentsWeight() + (it.peso or 1) <= c:getCapacity() end
    local o = { c = c, x = x, y = y, es = "IsoObject" }
    o.getContainer = function() return c end
    o.getContainerCount = function() return 1 end
    o.getContainerByIndex = function(_, i) return i == 0 and c or nil end
    o.getSquare = function() return J.casilla(x, y) end
    return o
end

--- Base con esos muebles. principales: cuáles son almacén principal.
function J.deposito(L, muebles, principales)
    local St = L.Storage
    local function entrada(o) return { obj = o, o = o, c = o.c, sq = J.casilla(o.x, o.y), mark = o.marca, x = o.x, y = o.y, index = 0 } end
    local function lista(vale) local t = {} for _, o in ipairs(muebles) do if not o.privado and vale(o) then t[#t + 1] = entrada(o) end end return t end
    local function frio(o) return o.c:getType() == "fridge" or o.c:getType() == "freezer" end
    local function principal(o) for i, p in ipairs(principales or {}) do if p == o then return i end end end
    St.PARENT = { magazines = "ammo", gunparts = "guns" }
    St.mainOf = principal
    St.mark = function(o, _, tipo, si) o.marca = o.marca or { types = {} } o.marca.types[tipo] = si or nil end
    St.clearMark = function(o) o.marca = { types = {} } end
    St.marks = function() local t = {} for i, o in ipairs(muebles) do if o.marca then t[i] = { x = o.x, y = o.y, z = 0 } end end return t end
    St.boxOfMark = function(m) for _, o in ipairs(muebles) do if o.marca == m then return o, o.c, J.casilla(o.x, o.y) end end end
    St.containers = function() return lista(function(o) return principal(o) or o.marca ~= nil end) end
    St.coldPlaces = function() return lista(frio) end
    St.looseBoxes = function() return lista(function(o) return not frio(o) and not o.marca and not principal(o) and not St.GARBAGE[o.c:getType()] end) end
    St.markedNearest = function() return lista(function(o) return o.marca ~= nil end) end
    St.mains = function() return lista(principal) end
    St.placeFor = function(tipo, _, _, _, salta)
        for _, clave in ipairs({ tipo, St.PARENT[tipo] or tipo, "anything" }) do
            for _, e in ipairs(St.markedNearest()) do if e.mark.types[clave] and not (salta and salta(e.c)) then return e.obj, e.c, e.sq end end
        end
    end
    L.eachSquare = function(_, f) for _, o in ipairs(muebles) do
        local sq = J.casilla(o.x, o.y)
        sq.getObjects = function() local t = { o } for _, x in ipairs(J.objetosEn and J.objetosEn(o.x, o.y) or {}) do t[#t + 1] = x end return J.lista(t) end
        f(sq)
    end end
    J.objetosDe = function(x, y) local t = {} for _, o in ipairs(muebles) do if o.x == x and o.y == y then t[#t + 1] = o end end return t end
    L.objetos = setmetatable({}, { __index = function(_, k) for _, o in ipairs(muebles) do if o.x .. "," .. o.y == k then return { o } end end end })
end

function J.almacenes(L)
    local St, A = L.Storage, L.Auto
    St.looseBoxes, St.markedNearest, St.mains, St.mainOf = function() return {} end, function() return {} end, function() return {} end, function() end
    St.typeLabel, St.clearMark, St.PARENT = function(k) return "[" .. k .. "]" end, function() end, {}
    L.basura, L.tareas = {}, {}
    A.isTrashItem = function(it) return L.basura[it:getFullType()] == true end
    A.setTrashItemType = function(t, si) L.basura[t] = si or nil return true end
    A.BaseSort.invalidate = function() J.llamadas[#J.llamadas + 1] = { "ordenar" } end
    A.registerInterval = function(n, _, f) L.tareas[n] = f end
    -- Como Enhanced: sin sitio propio, el primero con hueco.
    local function sitioPara(it, npc)
        local function salta(c) return not c:hasRoomFor(npc, it) end
        local o, c = St.placeFor(it.clase, 0, 0, it, salta)
        if o then return c end
        for _, e in ipairs(St.mains(0, 0)) do if not salta(e.c) then return e.c end end
        for _, e in ipairs(St.markedNearest(0, 0)) do if not salta(e.c) then return e.c end end
        for _, e in ipairs(St.looseBoxes()) do if not salta(e.c) then return e.c end end
    end
    A.Trunk.step = function(it, npc) local c = sitioPara(it, npc) if c then c:AddItem(it) end return c ~= nil end
    A.GearBarricade = A.GearBarricade or {}
    A.GearBarricade._intervalAdded = true
    --- Lo que hace Enhanced en OnGameStart: registra lo suyo si cree que falta.
    function J.empezarEnhanced()
        if A.GearBarricade._intervalAdded then return end
        A.GearBarricade._intervalAdded = true
        A.registerInterval("gear_autoequip", 1000, function(it, npc) for _, e in ipairs(St.containers()) do if e.c:hasRoomFor(npc, it) then e.c:AddItem(it) return true end end return false end, true)
    end
    --- Rasga al momento la primera prenda suelta, como la receta del juego. L.corta: la interrumpen.
    L.handcraft = function(npc, receta, de)
        return { que = "rasga", a = receta, hacer = function()
            if L.corta then return end
            for _, it in ipairs(de.t[1].t) do if it.etiqueta == "tela" then
                de.t[1]:Remove(it)
                de.t[1]:AddItem(J.cosa("Base.RippedSheets", "medical", 0.1))
                return
            end end
        end }
    end
    L.isNight, L.walkableSquare = function() return J.noche == true end, function(x, y) return J.casilla(x, y) end
    L.Scavenge.weightRoom = function() return L.caben or 20 end
    L.Steps.noReach = function(_, br, sq) br.apartado = sq end
    L.Steps.resting = function() return false end
    -- Como Enhanced: ordena lo que no es privado.
    A.BaseSort.step = function() local n = 0 for _, e in ipairs(St.containers()) do if not St.isPrivate(e.obj, 0) then n = n + 1 end end return n end
    local faccion = L.Orders.playerFaction
    L.Orders.playerFaction = function()
        local f = faccion()
        f.beds = {}
        for _, b in ipairs(L.camas or {}) do f.beds[b.key] = b end
        return f
    end
    -- Camas: { key, sleeps, ids, mine, sick }.
    L.camas = nil -- Sin definir, todos tienen cama.
    local function cama(k) for _, b in ipairs(L.camas or {}) do if b.key == k then return b end end end
    L.Beds = {
        scan = function() return L.camas or {} end, sleepers = function(k) return cama(k).ids, cama(k).mine == true end, isSickBed = function(k) return cama(k).sick == true end,
        bedOf = function(id) if not L.camas then return "suya" end for _, b in ipairs(L.camas) do for _, i in ipairs(b.ids) do if i == id then return b.key end end end end,
        assign = function(id, k, caben)
            L.Beds.unassign(id)
            local ids = cama(k).ids
            if #ids >= caben then table.remove(ids, 1) end
            ids[#ids + 1] = id
        end,
        unassign = function(id) for _, b in ipairs(L.camas) do for i = #b.ids, 1, -1 do if b.ids[i] == id then table.remove(b.ids, i) end end end end,
        fill = function(camas)
            local n = 0
            for _, id in ipairs(L.grupo) do if not L.Beds.bedOf(id) then for _, b in ipairs(camas) do
                if not b.mine and not b.sick and #b.ids < b.sleeps then b.ids[#b.ids + 1] = id n = n + 1 break end
            end end end
            return n
        end,
    }
end

end
