-- Adaptador, parte del alcance: en la base, tu personaje sabe dónde está cada cosa. Al fabricar, construir o cocinar cuentan
-- también los almacenes de la base aunque estén lejos; al empezar va por lo que falta, lo trae, trabaja y devuelve lo que no gastó.
-- Las recetas y las acciones siguen siendo las del juego: aquí solo se le dice qué hay y se ponen delante los viajes.
-- Solo se amplía lo que ven esas ventanas. Si lo viera todo el mundo, un «romper toda la ropa» de otro mod alcanzaría a la guardada.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteYo"

local Puente = LN.Puente
local Yo = Puente.Yo
local Alcance = {}
Puente.Alcance = Alcance
local function los() return LastOnesStanding end

local CAJAS_MS = 2000        -- Lo que vale la lista de almacenes.
local LIBRE_MS = 600         -- Con la cola vacía ese rato, el viaje ha terminado.
local DEVOLVER_MS = 4000     -- Y este, antes de devolver lo que sobró.
local CARGA = 10             -- Kilos por viaje a una obra, aunque ya vaya cargado.
local MARGEN = 4

-- Lo que pide los contenedores en cada ventana: las del juego, Neat Crafting, Neat Building y Project Cook.
local PIDEN = {
    ISHandCraftPanel = { "updateContainers" }, ISBuildPanel = { "updateContainers", "createBuildIsoEntity" }, ISEntityBuildMenu = { "onBuildEntity" },
    NC_HandCraftPanel = { "updateContainers", "update" }, NC_ReturnToPlace = { "resolveOriginalContainer" },
    NB_BuildingPanel = { "updateContainers", "createBuildIsoEntity" },
    PJCK_HandCraftPanel = { "updateContainers" }, PJCK_Window = { "getContainers" }, PJCK_CookingUI = { "OnOpenPanel" },
    PJCK_EvoPanel = { "resolveCurrentBaseItem", "preparePendingBaseItemReplacement", "getRecipes", "getInputList", "getUsableGroupItems", "isUsableForRecipe" },
}
-- Durante un viaje no se vuelve a mirar qué hay cerca: perderían la mesa elegida. Estas responden false.
local ESPERAN = { NC_HandCraftPanel = "needUpdate", PJCK_HandCraftPanel = "needUpdate", PJCK_Window = "needUpdate", ISHandCraftPanel = "update" }
-- Con una abierta no se devuelve nada: se va a seguir trabajando.
local VENTANAS = { "ISHandCraftPanel", "ISBuildPanel", "NC_HandCraftPanel", "NB_BuildingPanel", "PJCK_Window" }

local sumar = function(a) return ISTimedActionQueue.add(a) end -- La cola del juego, sin lo nuestro.
local pedir = function(j) return ISInventoryPaneContextMenu.getContainers(j) end
local lista, hasta, sitios, propias = nil, 0, {}, {} -- sitios[contenedor] = casilla; propias: las privadas.
local abierto, viaje, libreDesde, ventana = false, false, 0, 0
local pedido, obra = {}, nil

local function yo() return getSpecificPlayer(0) end
Alcance.retener = function() return false end -- Lo pone LN_Taller: con algo a medias no se devuelve nada.
local function activo(j) return j ~= nil and j == yo() and LN.Config.valor("ReunirCosas") and Puente.tiene("alcance") and not j:getVehicle() and Puente.enBase(j, MARGEN) end

-- Los almacenes de la base, y también los que marcaste como tuyos: para los demás son privados, para ti no.
local function cajas(j)
    local ahora = getTimestampMs()
    if lista and ahora < hasta then return lista end
    lista, hasta, sitios, propias = {}, ahora + CAJAS_MS, {}, {}
    local St = los().Storage
    local function pon(o, c, sq)
        if not c or not sq or sitios[c] or St.cooksIn(c) or instanceof(o, "IsoThumpable") and o:isLockedToCharacter(j) then return end
        sitios[c] = sq
        lista[#lista + 1] = c
    end
    for _, e in ipairs(Puente.contenedoresBase()) do pon(e.obj, e.c, e.sq) end
    for _, e in ipairs(St.looseBoxes()) do pon(e.obj, e.c, e.sq) end
    for _, m in pairs(St.marks()) do
        if type(m) == "table" and m.private and m.x and St.inBase(m.x, m.y) then
            local o, c, sq = St.boxOfMark(m)
            pon(o, c, sq)
            if c then propias[c] = true end
        end
    end
    return lista
end

-- Ir ----------------------------------------------------------------------------------------------

local function cola(j) return ISTimedActionQueue.getTimedActionQueue(j).queue end

-- Dónde estará cuando acabe lo que tiene en la cola.
local function estara(j)
    local q = cola(j)
    for i = #q, 1, -1 do if q[i].location then return q[i].location end end
    return j:getCurrentSquare()
end

local function junto(a, b)
    return a ~= nil and a:getZ() == b:getZ() and math.abs(a:getX() - b:getX()) <= 1 and math.abs(a:getY() - b:getY()) <= 1 and (a == b or a:canReachTo(b))
end

-- Si la casilla le queda a mano al acabar lo que tiene en la cola; si no, desde dónde la alcanza. nil: no hay forma de llegar.
local function aMano(j, sq)
    local de = estara(j)
    if junto(de, sq) then return true end
    local desde = AdjacentFreeTileFinder.Find(sq, j)
    return desde ~= nil and desde == de, desde
end

local function ir(j, sq)
    local ya, desde = aMano(j, sq)
    if ya then return true end
    if not desde then return false end
    local paseo = ISWalkToTimedAction:new(j, desde)
    sumar(paseo)
    viaje = true
    return true
end

local function casillaDe(c)
    if sitios[c] then return sitios[c] end
    local o = c:getParent()
    return o and o:getSquare() or nil
end

local function encima(j, c) return c == j:getInventory() or c:isInCharacterInventory(j) end

-- Va por esas cosas, un contenedor tras otro, el más cercano primero. cabe(it, kilos ya pedidos). Devuelve lo que trae.
local function traer(j, cosas, cabe)
    local inv, de, quedan, kilos, t = j:getInventory(), {}, {}, 0, {}
    for _, it in ipairs(cosas) do
        local c = it:getContainer()
        if c and sitios[c] and not pedido[it] then
            if not de[c] then
                de[c] = {}
                quedan[#quedan + 1] = c
            end
            table.insert(de[c], it)
        end
    end
    while #quedan > 0 do
        local aqui, n, menor = estara(j), 1, nil
        for i, c in ipairs(quedan) do
            local sq = sitios[c]
            local d = IsoUtils.DistanceTo(aqui:getX(), aqui:getY(), sq:getX(), sq:getY()) + math.abs(sq:getZ() - aqui:getZ()) * 10
            if not menor or d < menor then n, menor = i, d end
        end
        local c = table.remove(quedan, n)
        local lleva = {}
        for _, it in ipairs(de[c]) do
            if cabe(it, kilos) then
                lleva[#lleva + 1] = it
                kilos = kilos + it:getUnequippedWeight()
            end
        end
        if #lleva > 0 and ir(j, sitios[c]) then
            for _, it in ipairs(lleva) do
                sumar(ISInventoryTransferUtil.newInventoryTransferAction(j, it, c, inv))
                pedido[it] = true
                t[#t + 1] = it
                Yo.prestar(it, c)
            end
        end
    end
    return t
end

-- Dónde se guarda algo: el contenedor marcado para eso o, si no hay o salió de uno tuyo, de donde vino.
local function suSitio(j, it, c)
    if c and propias[c] then return c end
    local St = los().Storage
    local tipo = St.typeOf(it)
    local _, marcado = nil, nil
    if tipo then _, marcado = St.placeFor(tipo, math.floor(j:getX()), math.floor(j:getY()), it) end
    return marcado or c
end

--- Una cosa de los almacenes de la base que cumpla vale, también de los tuyos.
function Alcance.encontrar(j, vale)
    for _, c in ipairs(cajas(j)) do
        local it = c:getFirstEvalRecurse(vale)
        if it and it:getContainer() == c then return it end
    end
    return nil
end

--- Va por esas cosas. Al acabar se guardan en el contenedor marcado para ellas.
function Alcance.reunir(j, cosas)
    local inv, de = j:getInventory(), {}
    cajas(j)
    for _, it in ipairs(cosas) do de[it] = it:getContainer() end
    local t = traer(j, cosas, function(it, kilos) return inv:hasRoomFor(j, kilos + it:getUnequippedWeight()) end)
    for _, it in ipairs(t) do
        Yo.olvidarPrestado(it)
        Yo.prestar(it, suSitio(j, it, de[it]))
    end
    return #t > 0
end

--- Algo que lleva o llevará encima y hay que guardar después, si tiene dónde.
function Alcance.guardarLuego(j, it)
    local c = suSitio(j, it)
    Yo.olvidarPrestado(it)
    if c then Yo.prestar(it, c) end
end

local function avisar(j, clave) HaloTextHelper.addGoodText(j, LN.T(clave)) end
local function quejarse(j, clave) HaloTextHelper.addBadText(j, LN.T(clave)) end

-- Fabricar y cocinar --------------------------------------------------------------------------------

local function juntar(t, visto, otros)
    for i = 0, otros and otros:size() - 1 or -1 do
        local it = otros:get(i)
        if it and instanceof(it, "InventoryItem") and not visto[it] then
            visto[it] = true
            t[#t + 1] = it
        end
    end
end

-- Lo que gastará o usará una fabricación. Lo que el juego deja para el último momento se elige ahora, igual que él.
local function necesita(j, a)
    local t, visto = {}, {}
    if a.manualInputs then for _, otros in pairs(a.manualInputs) do juntar(t, visto, otros) end end
    juntar(t, visto, a.items)
    if a.recipeItem and not visto[a.recipeItem] then t[#t + 1] = a.recipeItem end
    if #t == 0 then
        local l = HandcraftLogic.new(j, a.craftBench, a.isoObject)
        l:setContainers(a.containers)
        l:setRecipe(a.craftRecipe)
        juntar(t, visto, l:getRecipeData() and l:getRecipeData():getAllInputItems())
    end
    return t
end

local function lejano(j, it)
    local c = it:getContainer()
    return c ~= nil and sitios[c] ~= nil and not encima(j, c) and not aMano(j, sitios[c])
end

-- Antes de una fabricación: por lo que falta y de vuelta a la mesa.
local function fabricar(j, a)
    local cosas, lejos = necesita(j, a), false
    for _, it in ipairs(cosas) do lejos = lejos or not pedido[it] and lejano(j, it) end
    if lejos then
        if not viaje then avisar(j, "Alcance_Voy") end
        local inv = j:getInventory()
        traer(j, cosas, function(it, kilos) return inv:hasRoomFor(j, kilos + it:getUnequippedWeight()) end)
    end
    local mesa = viaje and a.isoObject and (a.craftBench or a.craftRecipe:isAnySurfaceCraft()) and a.isoObject:getSquare()
    if mesa then ir(j, mesa) end
end

-- Antes de mover algo: hasta donde está y, si no es para llevarlo encima, hasta donde va.
local function trasladar(j, a)
    local de, destino, inv = a.srcContainer, a.destContainer, j:getInventory()
    local desde, adonde = not encima(j, de) and casillaDe(de), not encima(j, destino) and destino:getType() ~= "floor" and casillaDe(destino)
    if desde and (viaje or sitios[de]) and not aMano(j, desde) then
        ir(j, desde)
        if adonde then
            sumar(ISInventoryTransferUtil.newInventoryTransferAction(j, a.item, de, inv))
            a.srcContainer = inv
        end
    end
    if adonde and (viaje or sitios[destino]) then ir(j, adonde) end
end

-- Construir -----------------------------------------------------------------------------------------
-- Una obra puede pedir más de lo que se puede cargar: se hacen viajes y lo de cada uno se deja en el suelo, junto a ella.

local function faltanEn(j, logica)
    local t, d = {}, logica:getRecipeData()
    juntar(t, {}, d and d:getAllInputItems())
    for i = #t, 1, -1 do if not lejano(j, t[i]) then table.remove(t, i) end end
    return t
end

local function dejarObra(j, por)
    obra, viaje, pedido = nil, false, {}
    quejarse(j, por)
end

local function empezarObra(j, cursor, x, y, z, faltan)
    obra = { cursor = cursor, x = x, y = y, z = z, faltan = faltan, receta = cursor.buildPanelLogic:getRecipe(), encima = {} }
    getCell():setDrag(nil, 0)
    avisar(j, "Alcance_Voy")
end

local function pasoObra(j)
    local o, quedan = obra, {}
    for _, it in ipairs(o.faltan) do
        local c = it:getContainer()
        if c and sitios[c] then quedan[#quedan + 1] = it end
    end
    -- Si algo de este viaje no llegó a sus manos, lo interrumpiste.
    for _, it in ipairs(o.encima) do if it:getContainer() ~= j:getInventory() then return dejarObra(j, "Alcance_Corte") end end
    pedido = {}
    local sq = getCell():getGridSquare(o.x, o.y, o.z)
    if #quedan > 0 and o.antes and #o.encima > 0 then
        -- Vuelve cargado y aún falta: lo deja al lado antes de seguir.
        if not sq or not ir(j, sq) then return dejarObra(j, "Alcance_Corte") end
        local suelo = ISInventoryPage.GetFloorContainer(0)
        for _, it in ipairs(o.encima) do
            if it:getContainer() == j:getInventory() then
                Yo.olvidarPrestado(it)
                sumar(ISInventoryTransferUtil.newInventoryTransferAction(j, it, j:getInventory(), suelo))
            end
        end
        o.encima, o.antes = {}, nil
        return
    end
    if #quedan > 0 then
        local inv = j:getInventory()
        local tope = math.max(CARGA, j:getMaxWeight() - inv:getCapacityWeight())
        o.antes = #quedan
        o.encima = traer(j, quedan, function(it, kilos)
            local pesa = it:getUnequippedWeight()
            return inv:hasRoomFor(j, kilos + pesa) and (kilos == 0 or kilos + pesa <= tope)
        end)
        if #o.encima == 0 then dejarObra(j, "Alcance_Peso") end
        return
    end
    obra = nil
    local logica = o.cursor.buildPanelLogic
    if logica:getRecipe() ~= o.receta then return quejarse(j, "Alcance_Cambio") end
    logica:setContainers(Alcance.contenedores(j))
    if not logica:canPerformCurrentRecipe() then return quejarse(j, "Alcance_Falta") end
    o.cursor.lnReunido = true
    o.cursor:tryBuild(o.x, o.y, o.z)
    o.cursor.lnReunido = nil
end

-- Las funciones del juego que se amplían ---------------------------------------------------------------

--- Los contenedores al alcance de tu personaje, con los de la base.
function Alcance.contenedores(j)
    local t = pedir(j)
    if t and activo(j) then for _, c in ipairs(cajas(j)) do if not t:contains(c) then t:add(c) end end end
    return t
end

local function envolver(de, nombre, hacer)
    local fn = de and de[nombre]
    if type(fn) ~= "function" then return end
    de[nombre] = hacer(fn)
end

local function abriendo(fn)
    return function(...)
        local antes = abierto
        abierto = true
        local a, b, c = fn(...)
        abierto = antes
        return a, b, c
    end
end

local function ventanas()
    for clase, metodos in pairs(PIDEN) do for _, m in ipairs(metodos) do envolver(rawget(_G, clase), m, abriendo) end end
    for clase, m in pairs(ESPERAN) do
        envolver(rawget(_G, clase), m, function(fn) return function(...) if viaje then return false end return fn(...) end end)
    end
    for _, clase in ipairs(VENTANAS) do
        envolver(rawget(_G, clase), "prerender", function(fn) return function(...)
            ventana = getTimestampMs()
            return fn(...)
        end end)
    end
    -- La ventana de una mesa se cierra al alejarse: durante el viaje, espera.
    envolver(rawget(_G, "ISBaseEntityWindow"), "shouldAutoClose", function(fn) return function(self, ...)
        if viaje and self.player == yo() and self.entity and not self:wasEntityRemoved() then return false end
        return fn(self, ...)
    end end)
    envolver(rawget(_G, "NC_EntityWindow"), "update", function(fn) return function(self, ...)
        if viaje and self.player == yo() and self.entity and not self:wasEntityRemoved() then return true end
        return fn(self, ...)
    end end)
end

local puesto = false
--- Una vez, con la partida empezada: los otros mods ya han puesto sus ventanas.
function Alcance.poner()
    if puesto or not Puente.tiene("alcance") or not rawget(_G, "ISInventoryPaneContextMenu") then return end
    puesto = true
    ventanas()
    pedir, sumar = ISInventoryPaneContextMenu.getContainers, ISTimedActionQueue.add
    ISInventoryPaneContextMenu.getContainers = function(j, ...)
        if not abierto then return pedir(j, ...) end
        local ok, t = LN.intentar("Alcance", Alcance.contenedores, j)
        return ok and t or pedir(j, ...)
    end
    ISTimedActionQueue.add = function(a, ...)
        local j = a and a.character
        if j and j == yo() then
            if a.Type == "ISHandcraftAction" and activo(j) then LN.intentar("Alcance", fabricar, j, a)
            elseif a.Type == "ISInventoryTransferAction" and (viaje or sitios[a.srcContainer] or sitios[a.destContainer]) and activo(j) then LN.intentar("Alcance", trasladar, j, a) end
        end
        return sumar(a, ...)
    end
    -- El juego vacía la cola cada vez que va a un contenedor: así no se podría ir a dos.
    envolver(luautils, "walkToContainer", function(fn) return function(c, n)
        local j = n == 0 and yo()
        local sq = j and c and (viaje or sitios[c]) and c:getType() ~= "floor" and not encima(j, c) and activo(j) and casillaDe(c)
        if sq and not (not viaje and c:getParent() and sq:DistToProper(j:getCurrentSquare()) < 2) then return ir(j, sq) end
        return fn(c, n)
    end end)
    envolver(ISEntityUI, "WalkToEntity", function(fn) return function(j, ...)
        if viaje and j == yo() then return true end -- La vuelta a la mesa se pone con la fabricación.
        return fn(j, ...)
    end end)
    envolver(ISBuildIsoEntity, "tryBuild", function(fn) return function(self, x, y, z)
        local j = self.character
        if not self.lnReunido and self.buildPanelLogic and activo(j) and not ISBuildMenu.cheat and not j:isBuildCheat() then
            if obra then return quejarse(j, "Alcance_Ocupado") end
            cajas(j)
            local ok, faltan = LN.intentar("Alcance", faltanEn, j, self.buildPanelLogic)
            if ok and #faltan > 0 then return empezarObra(j, self, x, y, z, faltan) end
        end
        return fn(self, x, y, z)
    end end)
end

--- Si está de viaje por lo que le hace falta.
function Alcance.deViaje() return viaje or obra ~= nil end
function Alcance.enObra() return obra ~= nil end

--- Cinco veces por segundo: los viajes de una obra y, al terminar, devolver lo que sobró.
function Alcance.paso()
    abierto = false -- Por si una ventana falló a medias.
    local j, ahora = yo(), getTimestampMs()
    if not j then return end
    if Yo.ocupado(j) then
        libreDesde = ahora
        return
    end
    if obra then
        libreDesde = ahora
        if not activo(j) or j:isPlayerMoving() or Puente.hayAlarma() then return dejarObra(j, "Alcance_Corte") end
        return pasoObra(j)
    end
    if ahora - libreDesde < LIBRE_MS then return end
    if viaje then viaje, pedido = false, {} end
    if ahora - libreDesde < DEVOLVER_MS or ahora - ventana < DEVOLVER_MS or not LN.Config.valor("DevolverCosas") or Alcance.retener() then return end
    if Yo.porGuardar(j) and activo(j) and not getCell():getDrag(0) and not j:isPlayerMoving() and not Puente.hayAlarma() then Yo.guardar(j) end
end

--- Otra partida u otro personaje.
function Alcance.empezar()
    lista, hasta, sitios, abierto, viaje, pedido, obra, libreDesde, ventana = nil, 0, {}, false, false, {}, nil, 0, 0
    Alcance.poner()
end

return Puente
