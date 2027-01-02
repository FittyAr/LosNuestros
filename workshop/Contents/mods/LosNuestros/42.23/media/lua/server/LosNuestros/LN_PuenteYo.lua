-- Adaptador, parte de tu personaje: encontrar en la base lo que le hace falta y pedírselo al juego.
-- Todo son las mismas acciones que salen con el botón derecho: se ven, tardan lo de siempre y se pueden cortar.
-- LN_Autonomia decide qué toca. Cada función devuelve true si ha puesto algo en la cola de acciones y, si solo fue por lo
-- que le hacía falta, otro true: al llegar hay que volver a llamarla.
-- Ir a un contenedor vacía la cola (luautils.walkToContainer): por eso cada viaje es un paso aparte.

require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteMesa"

local Puente = LN.Puente
local Yo = {}
Puente.Yo = Yo
local function los() return LastOnesStanding end

local PILA = "Base.Battery"
local COLUMNAS = 60          -- Casillas de la base que se miran por fotograma, con todas sus plantas.
local ABAJO, ARRIBA = -2, 6
local VIEJO_MS = 180000      -- Pasado ese tiempo se vuelve a mirar qué hay en la base.
local SUELTOS = 60
local LOTE = 6               -- Cosas del suelo por viaje.
local BOTELLAS = 4
local LITROS_POR_SED = 2     -- Los del juego: medio litro quita un cuarto de la sed.
local POCA_LUZ = 0.02
local POCA_PILA = 0.08
local JUNTO_TV = 6
local TOPE_SUELTO = 8        -- Lo más pesado se queda donde está.

-- La cola -----------------------------------------------------------------------------------------

local function cola(j) return ISTimedActionQueue.getTimedActionQueue(j).queue end

function Yo.ocupado(j) return #cola(j) > 0 or ISTimedActionQueue.isPlayerDoingAction(j) end

--- Marca como del mod lo que hay en la cola: se llama con la cola recién llenada.
local function firmar(j)
    for _, a in ipairs(cola(j)) do a.lnYo = true end
    return #cola(j) > 0
end

Yo.firmar = firmar

--- Si aún queda algo de lo que puso el mod. Con sigue, todo lo que haya: descansar y dormir encadenan acciones.
function Yo.enCurso(j, sigue)
    for _, a in ipairs(cola(j)) do if sigue or a.lnYo then return true end end
    return false
end

function Yo.parar(j) ISTimedActionQueue.clear(j) end

-- Lo que hay en la base -----------------------------------------------------------------------------

local hallado, vuelta = nil, nil -- hallado: { agua, teles, radios, generadores, camas, ocio, sueltos, hora }.

local function mirarCosas(v, sq)
    local W, Bd, cosas = los().Water, los().Beds, sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        if instanceof(o, "IsoTelevision") then v.teles[#v.teles + 1] = o
        elseif instanceof(o, "IsoWaveSignal") then v.radios[#v.radios + 1] = o
        elseif instanceof(o, "IsoGenerator") then v.generadores[#v.generadores + 1] = o
        elseif W.isCleanSource(o) then v.agua[#v.agua + 1] = o
        elseif Bd.isBed(o) then v.camas[#v.camas + 1] = o
        elseif Puente.deOcio(o) then v.ocio[#v.ocio + 1] = o end
    end
    local suelo = sq:getWorldObjects()
    for i = 0, suelo:size() - 1 do
        if #v.sueltos < SUELTOS then v.sueltos[#v.sueltos + 1] = suelo:get(i) end
    end
end

--- Recorre la base unas pocas casillas cada vez. Devuelve si ya se sabe lo que hay.
function Yo.mirar(ahora)
    if not vuelta and hallado and ahora - hallado.hora < VIEJO_MS then return true end
    if not vuelta then
        local b = los().Storage.base()
        if not b then return false end
        vuelta = { partes = b.parts, n = 1, agua = {}, teles = {}, radios = {}, generadores = {}, camas = {}, ocio = {}, sueltos = {} }
    end
    local v, celda = vuelta, getCell()
    for _ = 1, COLUMNAS do
        local p = v.partes[v.n]
        if not p then
            v.hora, hallado, vuelta = ahora, v, nil
            return true
        end
        v.x, v.y = v.x or p.x1, v.y or p.y1
        for z = ABAJO, ARRIBA do
            local sq = celda:getGridSquare(v.x, v.y, z)
            if sq then mirarCosas(v, sq) end
        end
        v.x = v.x + 1
        if v.x > p.x2 then v.x, v.y = p.x1, v.y + 1 end
        if v.y > p.y2 then v.x, v.y, v.n = nil, nil, v.n + 1 end
    end
    return hallado ~= nil
end

--- Olvida lo visto: al dejar la base o empezar otra partida.
function Yo.olvidar() hallado, vuelta = nil, nil end

local function sigueAhi(o) return o:getSquare() ~= nil and (instanceof(o, "IsoWorldInventoryObject") or o:getObjectIndex() ~= -1) end

--- Lo que se ha visto de una clase y sigue en su sitio. clase: una de las listas de hallado.
function Yo.vistos(clase)
    local t = {}
    for _, o in ipairs(hallado and hallado[clase] or {}) do if sigueAhi(o) then t[#t + 1] = o end end
    return t
end

-- El más cercano que valga; cada planta de diferencia cuenta como diez casillas.
local function cercano(j, lista, vale)
    local mejor, menor
    for _, o in ipairs(lista or {}) do
        if sigueAhi(o) and vale(o) then
            local sq = o:getSquare()
            local d = IsoUtils.DistanceTo(j:getX(), j:getY(), sq:getX() + 0.5, sq:getY() + 0.5) + math.abs(sq:getZ() - j:getZ()) * 10
            if not menor or d < menor then mejor, menor = o, d end
        end
    end
    return mejor
end

local function agua(j, litros)
    return cercano(j, hallado and hallado.agua, function(o) return los().Water.isCleanSource(o) and o:getFluidAmount() >= litros end)
end

-- Encima y en el almacén --------------------------------------------------------------------------

local function encima(j, vale)
    local t, todos = {}, j:getInventory():getAllEvalRecurse(vale)
    for i = 0, todos:size() - 1 do t[#t + 1] = todos:get(i) end
    return t
end

-- Lo que vale de los almacenes del grupo. Lo que marcaste como privado no se toca.
local function guardado(vale, tope)
    local t = {}
    for _, e in ipairs(Puente.contenedoresBase()) do
        local cosas = e.c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if vale(it) then
                t[#t + 1] = it
                if tope and #t >= tope then return t end
            end
        end
    end
    return t
end

local function primero(j, vale) return encima(j, vale)[1] or guardado(vale, 1)[1] end

-- Lo prestado -------------------------------------------------------------------------------------

local prestado, manos = {}, nil -- prestado: { it, c, cinta }.

local function cabe(j, it)
    return j:getInventory():hasRoomFor(j, it) and j:getInventory():getCapacityWeight() + it:getUnequippedWeight() <= j:getMaxWeight()
end

-- Trae cosas de un mismo contenedor y se apunta de dónde son.
local function traer(j, lista)
    local c = lista[1] and lista[1]:getContainer()
    if not c or not luautils.walkToContainer(c, 0) then return false end
    local n = 0
    for _, it in ipairs(lista) do
        if it:getContainer() == c and cabe(j, it) then
            ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(j, it, c, j:getInventory()))
            prestado[#prestado + 1] = { it = it, c = c }
            n = n + 1
        end
    end
    if n == 0 then ISTimedActionQueue.clear(j) end
    return firmar(j), true
end

-- El vídeo que sale del aparato es otro objeto: se reconoce por su grabación.
local function recuperar(j, p)
    if p.it:getContainer() == j:getInventory() then return p.it end
    if not p.cinta then return nil end
    return encima(j, function(it) return it:isRecordedMedia() and it:getMediaData() ~= nil and it:getMediaData():getId() == p.cinta end)[1]
end

--- Apunta algo que trajo otro para que vuelva a su sitio; olvidarPrestado, que ya no tiene que volver.
function Yo.prestar(it, c) prestado[#prestado + 1] = { it = it, c = c } end
function Yo.olvidarPrestado(it) for i = #prestado, 1, -1 do if prestado[i].it == it then table.remove(prestado, i) end end end

function Yo.debe() return #prestado > 0 or manos ~= nil end

--- Devuelve a su sitio lo que tomó y vuelve a empuñar lo que llevaba.
function Yo.guardar(j)
    local c, quedan, enCinta = nil, {}, {}
    for _, p in ipairs(prestado) do
        local it = recuperar(j, p)
        if it and (not c or p.c == c) and p.c:hasRoomFor(j, it) then
            if not c and not luautils.walkToContainer(p.c, 0) then
                it = nil
            else
                c = p.c
                ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(j, it, j:getInventory(), p.c))
            end
        elseif it and c and p.c ~= c then quedan[#quedan + 1] = p
        elseif not it and p.cinta then enCinta[#enCinta + 1] = p end
    end
    prestado = quedan
    for _, p in ipairs(enCinta) do prestado[#prestado + 1] = p end
    if not c and manos then
        local it, dos = manos.it, manos.dos
        manos = nil
        if it and it:getContainer() and it:getContainer():isInCharacterInventory(j) and j:getPrimaryHandItem() ~= it then
            ISTimedActionQueue.add(ISEquipWeaponAction:new(j, it, 50, true, dos))
        end
    end
    return firmar(j)
end

--- Lo que se queda dentro del vídeo hasta que se vea no cuenta como pendiente de guardar.
function Yo.porGuardar(j)
    if manos then return true end
    for _, p in ipairs(prestado) do if not p.cinta or recuperar(j, p) then return true end end
    return false
end

-- Cuidarse ----------------------------------------------------------------------------------------

local function abierta(p) return p:bleeding() or p:scratched() or p:isCut() or p:deepWounded() or p:bitten() or p:getBurnTime() > 0 end

--- La herida que atender y si antes hay que quitarle la venda usada. La que sangra va primero.
local function herida(j)
    local partes, otra, vieja = j:getBodyDamage():getBodyParts(), nil, nil
    for i = 0, partes:size() - 1 do
        local p = partes:get(i)
        if not p:bandaged() and abierta(p) then
            if p:bleeding() then return p, false end
            otra = otra or p
        elseif p:bandaged() and p:getBandageLife() <= 0 then vieja = vieja or p end
    end
    if otra then return otra, false end
    return vieja, vieja ~= nil
end

function Yo.heridas(j)
    local n, partes = 0, j:getBodyDamage():getBodyParts()
    for i = 0, partes:size() - 1 do
        local p = partes:get(i)
        if p:bandaged() and p:getBandageLife() <= 0 or not p:bandaged() and abierta(p) then n = n + 1 end
    end
    return n
end

local function venda(it) return it:isCanBandage() and string.find(it:getType(), "Dirty", 1, true) == nil end

function Yo.curar(j)
    local p, quitar = herida(j)
    local it = p and primero(j, venda)
    if not it then return false end
    if quitar then ISTimedActionQueue.add(ISApplyBandage:new(j, j, nil, p, false))
    else ISInventoryPaneContextMenu.applyBandage(it, p, 0) end
    return firmar(j)
end

local function bebible(it) return los().Needs.waterProblem(it) == nil end

function Yo.beber(j)
    local litros = j:getStats():get(CharacterStat.THIRST) * LITROS_POR_SED
    local it, grifo = encima(j, bebible)[1], agua(j, 1)
    -- Con un grifo a mano, el agua de la botella se guarda para la calle.
    if grifo then
        ISWorldObjectContextMenu.onDrink(nil, grifo, 0)
        return firmar(j)
    end
    it = it or guardado(bebible, 1)[1]
    if not it then return false end
    ISInventoryPaneContextMenu.onDrinkFluid(it, math.min(1, litros / it:getFluidContainer():getAmount()), j)
    return firmar(j)
end

local elegido = nil -- Lo que tomó de la mesa para comérselo.

function Yo.comer(j)
    local N, hambre = los().Needs, j:getStats():get(CharacterStat.HUNGER)
    -- Lo marcado como favorito se lo reserva el jugador.
    local function vale(it) return N.foodProblem(it) == nil and not it:isFavorite() and not N.trivial(it) and not N.vermin(it) end
    local it = elegido and elegido:getContainer() == j:getInventory() and vale(elegido) and elegido or nil
    elegido = nil
    if not it then
        -- Lo que está servido en la mesa va antes: es de hoy y a eso se sienta el resto.
        local plato = Puente.platoServido(j, vale)
        if plato then
            if not luautils.walkAdj(j, plato.sq) then return false end
            ISTimedActionQueue.add(ISGrabItemAction:new(j, plato.wo, ISWorldObjectContextMenu.grabItemTime(j, plato.wo)))
            elegido = plato.it
            return firmar(j), true
        end
        local lista = encima(j, vale)
        for _, x in ipairs(guardado(vale)) do lista[#lista + 1] = x end
        for _, x in ipairs(lista) do if not it or N.eatenBefore(x, it) then it = x end end
    end
    if not it then return false end
    Puente.quitarServido(it)
    local parte = hambre / math.max(0.01, -it:getHungChange())
    ISInventoryPaneContextMenu.eatItem(it, parte <= 0.25 and 0.25 or parte <= 0.5 and 0.5 or 1, 0)
    return firmar(j)
end

--- Tu cama; si no marcaste ninguna, una libre que no sea de enfermería.
local function cama()
    local B, libre = los().Beds, nil
    for _, o in ipairs(hallado and hallado.camas or {}) do
        local b = sigueAhi(o) and B.of(o)
        if b then
            local ids, tuya = B.sleepers(b.key)
            if tuya then return b.obj end
            if #ids == 0 and not B.isSickBed(b.key) and (not libre or b.realBed and not libre.realBed) then libre = b end
        end
    end
    return libre and libre.obj or nil
end
function Yo.hayCama() return cama() ~= nil end

--- Por dolor o miedo el juego no deja dormir.
function Yo.puedeDormir(j)
    local animo, dolor = j:getMoodles(), nil
    dolor = animo:getMoodleLevel(MoodleType.PAIN) >= 2 and j:getStats():get(CharacterStat.FATIGUE) <= 0.85
    return not dolor and animo:getMoodleLevel(MoodleType.PANIC) < 1
end

function Yo.dormir(j)
    local en = cama()
    if not en then return false end
    ISWorldObjectContextMenu.onConfirmSleep(nil, { internal = "YES" }, 0, en)
    firmar(j)
    return true
end

function Yo.descansar(j)
    local en = cama()
    if not en then return false end
    ISWorldObjectContextMenu.onRest(en, 0)
    return firmar(j)
end

function Yo.suciedad(j) return ISWashYourself.GetRequiredWater(j) end

function Yo.asearse(j)
    local grifo = agua(j, Yo.suciedad(j) + 10)
    if not grifo then return false end
    ISWorldObjectContextMenu.onWashYourself(j, grifo, nil)
    return firmar(j)
end

-- Deberes -----------------------------------------------------------------------------------------

local function rellenable(it)
    local fc = it:getFluidContainer()
    return fc ~= nil and los().Water.whyNotFillable(it) == nil and fc:getFreeCapacity() >= fc:getCapacity() * 0.25
end

--- Llena las suyas y, después, las vacías del almacén, que vuelven a su sitio.
function Yo.botellas(j)
    local grifo = agua(j, 5)
    if not grifo then return false end
    local mias = encima(j, rellenable)
    while #mias > BOTELLAS do table.remove(mias) end
    if #mias > 0 then
        ISWorldObjectContextMenu.onTakeWater(nil, grifo, mias, nil, 0)
        return firmar(j)
    end
    local vacia = guardado(function(it) return rellenable(it) and it:getFluidContainer():isEmpty() end, 1)[1]
    if not vacia then return false end
    local c, lote = vacia:getContainer(), {}
    for i = 0, c:getItems():size() - 1 do
        local it = c:getItems():get(i)
        if #lote < BOTELLAS and rellenable(it) and it:getFluidContainer():isEmpty() then lote[#lote + 1] = it end
    end
    return traer(j, lote)
end

local function linterna(it) return instanceof(it, "DrainableComboItem") and it:canBeActivated() and it:getLightStrength() > 0 and (it:hasTag(ItemTag.FLASHLIGHT) or it:hasTag(ItemTag.USES_BATTERY)) end
local function pila(it) return it:getFullType() == PILA and it:getCurrentUsesFloat() > POCA_PILA * 2 end
local function aPilas(it)
    local dd = instanceof(it, "Radio") and it:getDeviceData()
    return dd and dd:getIsBatteryPowered() == true
end
local function gastada(dd) return dd:getIsBatteryPowered() and (not dd:getHasBattery() or dd:getPower() <= POCA_PILA) end

--- Pila nueva para su linterna, su radio o una de la base; y una de repuesto encima si lleva algo que las use.
function Yo.pilas(j)
    local mio = j:getInventory()
    local luz = encima(j, function(it) return linterna(it) and it:getCurrentUsesFloat() <= POCA_LUZ end)[1]
    local radio = encima(j, function(it) return aPilas(it) and it:getContainer() == mio and gastada(it:getDeviceData()) end)[1]
    local deBase = not luz and not radio and cercano(j, hallado and hallado.radios, function(o) return gastada(o:getDeviceData()) end) or nil
    local nueva = encima(j, pila)[1]
    if not nueva then
        if not (luz or radio or deBase or encima(j, function(it) return linterna(it) or aPilas(it) == true end)[1]) then return false end
        nueva = guardado(pila, 1)[1]
        if not nueva or not luautils.walkToContainer(nueva:getContainer(), 0) then return false end
        ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(j, nueva, nueva:getContainer(), mio))
        return firmar(j), (luz or radio or deBase) ~= nil
    end
    if luz then
        local receta = getScriptManager():getCraftRecipe("InsertBattery")
        if not receta then return false end
        ISInventoryPaneContextMenu.OnNewCraft(luz, receta, 0, false)
        return firmar(j)
    end
    local aparato = radio or deBase
    if not aparato then return false end
    if deBase and not luautils.walkAdjObject(j, deBase, true, true) then return false end
    ISInventoryPaneContextMenu.transferIfNeeded(j, nueva)
    local donde = radio and radio:getID() or deBase:getSquare()
    if aparato:getDeviceData():getHasBattery() then ISTimedActionQueue.add(ISDeviceBatteryAction:new(j, true, nil, donde)) end
    ISTimedActionQueue.add(ISDeviceBatteryAction:new(j, false, nueva, donde))
    return firmar(j)
end

function Yo.generador(j, minimo)
    local g = cercano(j, hallado and hallado.generadores, function(o) return o:getFuelPercentage() < minimo end)
    if not g then return false end
    local bidon = encima(j, Puente.deGasolina)[1]
    if not bidon then
        local en = guardado(Puente.deGasolina, 1)
        if #en > 0 then return traer(j, en) end
        local wo = LN.Config.valor("GeneradorGasolina") > 1 and cercano(j, Puente.bidonesSueltos(), function() return true end)
        if not wo or not luautils.walkAdj(j, wo:getSquare()) then return false end
        ISTimedActionQueue.add(ISGrabItemAction:new(j, wo, ISWorldObjectContextMenu.grabItemTime(j, wo)))
        return firmar(j)
    end
    local arma = j:getPrimaryHandItem()
    if arma ~= bidon then manos = { it = arma, dos = arma ~= nil and j:getSecondaryHandItem() == arma } end
    ISWorldObjectContextMenu.doAddFuelGenerator(nil, g, nil, bidon, 0)
    return firmar(j)
end

--- Recoge lo que hay por el suelo de la base; Yo.guardar lo deja en el contenedor que le toca.
function Yo.ordenar(j)
    local St, L, base = los().Storage, los(), nil
    local function destino(wo)
        local it, sq = wo:getItem(), wo:getSquare()
        if not it or not sq or it:getModData().LOS_Placed or it:getModData().lnServido or it:getUnequippedWeight() > TOPE_SUELTO or not cabe(j, it) then return nil end
        local tipo = L.Auto.isTrashItem(it) and "trash" or St.typeOf(it)
        if not tipo then return nil end
        local _, c = St.placeFor(tipo, sq:getX(), sq:getY(), it)
        return c and c:hasRoomFor(j, it) and c or nil
    end
    base = cercano(j, hallado and hallado.sueltos, function(wo) return destino(wo) ~= nil end)
    if not base or not luautils.walkAdj(j, base:getSquare()) then return false end
    local n, sq = 0, base:getSquare()
    for _, wo in ipairs(hallado.sueltos) do
        local c = n < LOTE and wo:getSquare() == sq and destino(wo)
        if c then
            ISTimedActionQueue.add(ISGrabItemAction:new(j, wo, ISWorldObjectContextMenu.grabItemTime(j, wo)))
            prestado[#prestado + 1] = { it = wo:getItem(), c = c }
            n = n + 1
        end
    end
    return firmar(j)
end

-- Ocio --------------------------------------------------------------------------------------------

local function porLeer(j, aburrido)
    return function(it)
        if not instanceof(it, "Literature") or it:hasTag(ItemTag.UNINTERESTING) then return false end
        local materia = it:getSkillTrained() and SkillBook[it:getSkillTrained()]
        if materia then
            local nivel = j:getPerkLevel(materia.perk)
            return it:getLvlSkillTrained() <= nivel + 1 and it:getMaxLevelTrained() >= nivel + 1 and it:getNumberOfPages() > 0 and j:getAlreadyReadPages(it:getFullType()) < it:getNumberOfPages()
        end
        local recetas = it:getLearnedRecipes()
        if recetas and not recetas:isEmpty() then return not j:getKnownRecipes():containsAll(recetas) end
        local titulo = it:getModData().literatureTitle
        if titulo and j:isLiteratureRead(titulo) then return false end
        return aburrido and (it:getBoredomChange() < 0 or it:getUnhappyChange() < 0 or it:getStressChange() < 0)
    end
end

function Yo.puedeLeer(j) return not j:hasTrait(CharacterTrait.ILLITERATE) and not j:tooDarkToRead() end

function Yo.leer(j, aburrido)
    local it = encima(j, porLeer(j, false))[1] or aburrido and encima(j, porLeer(j, true))[1]
    if not it then
        it = guardado(porLeer(j, false), 1)[1] or aburrido and guardado(porLeer(j, true), 1)[1]
        if not it then return false end
        return traer(j, { it })
    end
    ISInventoryPaneContextMenu.readItem(it, 0)
    return firmar(j)
end

local tele = nil -- El aparato que está viendo.

local function sinVer(j, media) return media ~= nil and not getZomboidRadio():getRecordedMedia():hasListenedToAll(j, media) end

--- Si sigue delante de un vídeo en marcha que aún no conocía entero.
function Yo.viendo(j)
    if not tele or not sigueAhi(tele) then return false end
    local sq = tele:getSquare()
    return tele:getDeviceData():isPlayingMedia() and sq:getZ() == j:getZ() and IsoUtils.DistanceTo(j:getX(), j:getY(), sq:getX() + 0.5, sq:getY() + 0.5) <= JUNTO_TV
end

--- prefiere(cinta), si se da: qué vídeos van antes.
function Yo.video(j, prefiere)
    local en = cercano(j, hallado and hallado.teles, function(o)
        local dd = o:getDeviceData()
        return dd ~= nil and dd:getMediaType() >= 0 and not dd:isPlayingMedia() and (dd:getIsBatteryPowered() and dd:getPower() > 0 or dd:canBePoweredHere())
    end)
    if not en then return false end
    local dd = en:getDeviceData()
    local function cinta(it) return it:isRecordedMedia() and it:getMediaType() == dd:getMediaType() and sinVer(j, it:getMediaData()) end
    local dentro = dd:hasMedia() and sinVer(j, dd:getMediaData())
    local nueva = not dentro and encima(j, cinta)[1] or nil
    if not dentro and not nueva then
        local mejor = prefiere and guardado(function(it) return cinta(it) and prefiere(it) end, 1) or {}
        return traer(j, #mejor > 0 and mejor or guardado(cinta, 1))
    end
    if not luautils.walkAdjObject(j, en, true, false) then return false end
    if not dentro then
        ISInventoryPaneContextMenu.transferIfNeeded(j, nueva)
        if dd:hasMedia() then ISTimedActionQueue.add(ISDeviceMediaAction:new(j, true, nil, en:getSquare())) end
        ISTimedActionQueue.add(ISDeviceMediaAction:new(j, false, nueva, en:getSquare()))
        for _, p in ipairs(prestado) do if p.it == nueva then p.cinta = nueva:getMediaData():getId() end end
    end
    if not dd:getIsTurnedOn() then ISTimedActionQueue.add(ISRadioAction:new("ToggleOnOff", j, en)) end
    ISTimedActionQueue.add(ISRadioAction:new("TogglePlayMedia", j, en))
    tele = en
    return firmar(j)
end

--- Saca el vídeo que trajo del almacén cuando se acaba.
function Yo.sacarVideo(j)
    if not tele or not sigueAhi(tele) then tele = nil return false end
    local dd, suyo = tele:getDeviceData(), false
    for _, p in ipairs(prestado) do suyo = suyo or p.cinta ~= nil end
    if dd:isPlayingMedia() or not dd:hasMedia() or not suyo then return false end
    if not luautils.walkAdjObject(j, tele, true, false) then return false end
    ISTimedActionQueue.add(ISDeviceMediaAction:new(j, true, nil, tele:getSquare()))
    tele = nil
    return firmar(j)
end

--- Lo prestado se olvida al empezar otra partida o cambiar de personaje.
function Yo.empezar() prestado, manos, elegido, tele = {}, nil, nil, nil Yo.olvidar() end

return Puente
