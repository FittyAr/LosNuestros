-- Simulación mínima del juego, LOS y Enhanced para probar el mod con Lua 5.1.

local J = { reloj = 1000, eventos = {}, activos = {}, versiones = {}, guardado = {}, registro = {}, llamadas = {}, tamano = { 1920, 1080 } }

function J.lista(t)
    return { size = function() return #t end, get = function(_, i) return t[i + 1] end, contains = function(_, v)
        for _, x in ipairs(t) do if x == v then return true end end
        return false
    end }
end

local impresion = print
function print(s) J.registro[#J.registro + 1] = tostring(s) end
J.imprimir = impresion

Events = setmetatable({}, { __index = function(t, k)
    local l = {}
    local e = { Add = function(f) l[#l + 1] = f end, Remove = function(f)
        for i = #l, 1, -1 do if l[i] == f then table.remove(l, i) end end
    end }
    J.eventos[k] = l
    rawset(t, k, e)
    return e
end })
function J.emitir(nombre, ...)
    local copia = {}
    for _, f in ipairs(J.eventos[nombre] or {}) do copia[#copia + 1] = f end
    for _, f in ipairs(copia) do f(...) end
end

function getTextOrNull(k, ...)
    local t = J.textos[k]
    if not t then return nil end
    local a = { ... }
    return (string.gsub(t, "%%([%d%%])", function(n) return n == "%" and "%" or tostring(a[tonumber(n)]) end))
end
function getText(k, ...)
    local t = getTextOrNull(k, ...)
    if not t then J.faltan[k] = true end
    return t or k
end
J.faltan = {}
function getTimestampMs() return J.reloj end
function getActivatedMods() return J.lista(J.activos) end
function getModInfoByID(id) return J.versiones[id] and { getModVersion = function() return J.versiones[id] end } or nil end
function isClient() return J.mp == true end
function isServer() return false end
function isCtrlKeyDown() return J.ctrl == true end
function getMouseX() return J.mx or 0 end
function getMouseY() return J.my or 0 end
function getTexture(r) return { ruta = r } end
ModData = { getOrCreate = function(k) J.guardado[k] = J.guardado[k] or {} return J.guardado[k] end }
SandboxVars = { LosNuestros = {}, FoodRotSpeed = 3, FridgeFactor = 3 }
UIFont = { Small = 1, Medium = 2 }
Keyboard = { KEY_F7 = 65, KEY_F9 = 67, KEY_CAPITAL = 58, KEY_ESCAPE = 1, KEY_1 = 2, KEY_TAB = 15 }
function getKeyName(k) return ({ [65] = "F7", [67] = "F9", [58] = "CAPITAL" })[k] or tostring(k) end
ItemTag = { HAS_METAL = 1, CLEAR_ASHES = 2 }
Perks = setmetatable({}, { __index = function(_, k) return k end })
function ZombRand(n) return math.min(n - 1, J.azar or 0) end
function instanceof(o, que) if o and o.es then return o.es == que end return o ~= nil and o ~= false and que ~= "Food" and que ~= "InventoryContainer" and que ~= "IsoStove" and que ~= "IsoZombie" and que ~= "DrainableComboItem" and (que ~= "HandWeapon" or not o.clase or o.clase == "melee") end
function getGameTime() return { getWorldAgeHours = function() return J.hora or 100 end, getHour = function() return (J.hora or 100) % 24 end, getDayPlusOne = function() return 9 end, getMonth = function() return 7 end, getYear = function() return 1993 end, getDay = function() return 8 end, getTrueMultiplier = function() return 1 end } end
function getCell() return { setDrag = function(_, c) J.cursor = c end, getDrag = function() return J.cursor end, getZombieList = function() return J.lista(J.zombis or {}) end, getGridSquare = function(_, x, y) return math.abs(x) <= 70 and J.casilla(x, y) or nil end } end
function isHelicopterActive() return J.helicoptero == true end
--- J.tapadas(x, y): si está bajo techo; J.muertos["x,y"]: cuerpos en esa casilla.
-- J.casa(x, y, bandera): si es interior (sin bandera) o si esa casilla lleva esa pared, puerta o ventana.
--- En el juego todo objeto de una casilla tiene getSprite.
function J.conLamina(t) for _, o in ipairs(t) do o.getSprite = o.getSprite or function() end end return t end
function J.casilla(x, y) return { getGenerator = function() end, getChunk = function() return { getMaxLevel = function() return 0 end, addGeneratorPos = function() end, removeGeneratorPos = function() end } end, haveElectricity = function() return J.luz == true end, hasGridPower = function() return false end, getRoom = function() return J.casa and J.casa(x, y) and {} or nil end, has = function(_, b) assert(b, "bandera que no existe") return J.casa ~= nil and J.casa(x, y, b) == true end, TreatAsSolidFloor = function() return true end,
    getX = function() return x end, getY = function() return y end, getZ = function() return 0 end, getFloor = function() return { getSprite = function() end } end, isFree = function() return true end, isOutside = function() return not (J.tapadas and J.tapadas(x, y)) end, getDeadBodys = function() return J.lista((J.muertos or {})[x .. "," .. y] or {}) end, getObjects = function() return J.lista(J.conLamina((LastOnesStanding.objetos or {})[x .. "," .. y] or {})) end,
    getWorldObjects = function() return J.lista(J.objetosEn and J.objetosEn(x, y) or {}) end, haveFire = function() return J.fuego ~= nil and J.fuego[x .. "," .. y] == true end,
    hasNaturalFloor = function() return J.tierra == true end, HasStairs = function() return false end,
    -- J.pared(x, y, x2, y2): si hay pared. J.puerta(x, y, x2, y2): la puerta entre dos casillas.
    isBlockedTo = function(_, b) return J.pared ~= nil and J.pared(x, y, b:getX(), b:getY()) == true end, getDoorTo = function(_, b) return J.puerta and J.puerta(x, y, b:getX(), b:getY()) or nil end, getBuilding = function() return J.edificio and J.edificio(x) or nil end } end
--- Un vehículo aparcado. Se conduce "solo": la prueba dice cuándo llega o se pierde de vista.
function J.coche(id, x, datos)
    datos = datos or {}
    local v = { id = id, x = x, datos = datos, asientos = {}, litros = datos.litros or 20, maletero = {} }
    local function parte(nombre, extra)
        local p = { getDoor = function() return nil end, getId = function() return nombre end, getCondition = function() return datos.roto and 0 or 80 end, getItemContainer = function() return nil end }
        p.pieza = { es = nombre == "Battery" and "DrainableComboItem" or nil, tipo = "Base." .. nombre, uso = 0.8, getFullType = function(i) return i.tipo end, getCurrentUsesFloat = function(i) return i.uso end, setUsedDelta = function(i, u) i.uso = u end }
        p.getInventoryItem, p.setInventoryItem, p.setCondition = function() return p.pieza end, function(_, i) p.pieza = i end, function() end
        for k, f in pairs(extra or {}) do p[k] = f end
        return p
    end
    v.puerta = { cerrada = datos.cerrada == true, isLocked = function(d) return d.cerrada end, setLocked = function(d, si) d.cerrada = si end, isLockBroken = function(d) return d.rota == true end, setLockBroken = function(d, si) d.rota = si end }
    local partes = {
        GasTank = parte("GasTank", { getContainerContentAmount = function() return v.litros end, getContainerCapacity = function() return 40 end }), Engine = parte("Engine"),
        Battery = parte("Battery", { getDoor = function() return v.puerta end }),
        TruckBed = parte("TruckBed", { getItemContainer = function() return { getCapacity = function() return datos.cabe or 50 end, getItems = function() return J.lista(v.maletero) end, haveThisKeyId = function() return datos.enGuantera end } end }),
    }
    local orden = { partes.GasTank, partes.Engine, partes.Battery, partes.TruckBed }
    local m = {
        getId = function() return v.id end, getSquare = function() return J.casilla(v.x, 0) end, getSqlId = function() return 500 + id end, getX = function() return v.x end, getY = function() return 0 end, getKeyId = function() return 1000 + id end, getScriptName = function() return "Base.Van" end,
        getScript = function() return { getName = function() return "Van" end } end, getMaxPassengers = function() return datos.plazas or 4 end, isSeatInstalled = function() return true end,
        getPartForSeatContainer = function() return { getItemContainer = function() return { getCapacity = function() return 10 end } end } end,
        isSeatOccupied = function(_, a) return v.asientos[a] ~= nil or datos.carga == a end, getCharacter = function(_, a) return v.asientos[a] end, getPartById = function(_, n) return partes[n] end,
        getPartCount = function() return #orden end, getPartByIndex = function(_, i) return orden[i + 1] end, getEngineQuality = function() return 50 end, getEngineLoudness = function() return 10 end, getEnginePower = function() return 100 end, setEngineFeature = function(_, ...) v.motor = { ... } end, setHotwired = function(_, si) v.puente = si end,
        getCurrentKey = function() return datos.llave end, getAnimals = function() return J.lista(datos.animales or {}) end, getVehicleTowing = function() return datos.remolca end,
        getVehicleTowedBy = function() return datos.remolcado end, isKeysInIgnition = function() return datos.sinLlave ~= true end, isHotwired = function() return false end, isHotwiredBroken = function() return false end,
        getDriver = function() return v.asientos[0] end, isRemovedFromWorld = function() return false end, setAlarmed = function() end, getUpVectorDot = function() return datos.techo or 1 end, flipUpright = function() datos.techo = 1 end, isEngineRunning = function() return false end,
        permanentlyRemove = function() for _, o in ipairs(J.coches) do if o.datos.remolca == v then o.datos.remolca = nil end end datos.remolcado = nil for i, o in ipairs(J.coches) do if o == v then table.remove(J.coches, i) end end end,
    }
    for k, f in pairs(m) do v[k] = f end
    table.insert(J.coches, v)
    return v
end
--- Objetos: { clase, etiqueta, nombre }.
J.objetos = {
    ["Base.Nails"] = { "materials", "Material", "Clavos" }, ["Base.NailsBox"] = { "materials", "Material", "Caja de clavos" }, ["Base.TinnedBeans"] = { "dryfood", "Food", "Frijoles en lata" },
    ["Base.Bandage"] = { "medical", "FirstAid", "Venda" }, ["Base.Hammer"] = { "tools", "Tool", "Martillo" }, ["Base.Bag_Schoolbag"] = { "clothing", "Bag", "Mochila escolar" },
    ["Base.MetalMag"] = { "books", "Literature", "Revista de metal", { "MetalWallLvl1" } }, ["Base.Cana"] = { "outdoors", "Fishing", "Caña de pescar" }, ["Base.Oculto"] = { "misc", "Hidden", "Clavos ocultos" },
}
function J.bolsa(tipo, ...)
    local t = { ... }
    local b
    b = { t = t, getParent = function() return b.titulo and {} or nil end, AddItem = function(_, it) t[#t + 1] = it it.caja = b end, getItems = function() return J.lista(t) end, getType = function() return tipo or "none" end, getCapacityWeight = function() return #t end,
        getCustomName = function() if not b:getParent() then error("sin objeto detras, como en el juego") end return b.titulo end, hasRoomFor = function() return b.llena ~= true end, isPowered = function() return true end,
        Remove = function(_, it) for i, x in ipairs(t) do if x == it then table.remove(t, i) return end end end,
        containsEvalRecurse = function(_, f) return b:getFirstEvalRecurse(f) ~= nil end, getBestEvalRecurse = function(_, f) return b:getFirstEvalRecurse(f) end,
        containsRecursive = function(_, it) return b:contains(it) end,
        contains = function(_, it) for _, x in ipairs(t) do if x == it then return true end end return false end,
        getFirstEvalRecurse = function(_, f) for _, it in ipairs(t) do if f(it) then return it end end end, haveThisKeyId = function(_, k) for _, it in ipairs(t) do if it.llave == k then return it end end end }
    for _, it in ipairs(t) do it.caja = b end
    return b
end
--- Alimento. d: { cocido, podrido, congelado, edad, dura, nocongela }.
function J.comida(tipo, d)
    d = d or {}
    local it = { es = "Food", d = d }
    it.getContainer = function() return it.caja end
    for k, v in pairs({ getFullType = tipo, isCookable = d.cocido ~= nil and not d.cocido or d.cocido == nil, isCooked = d.cocido == true, isBurnt = false, isRotten = d.podrido == true, isFrozen = d.congelado == true,
        canBeFrozen = not d.nocongela, getAge = d.edad or 0, getOffAgeMax = d.dura or 10 }) do it[k] = function() return v end end
    return it
end
--- Linterna (o pila) con la carga dada.
function J.linterna(carga, tipo)
    local it = { es = "DrainableComboItem", carga = carga }
    for k, v in pairs({ canBeActivated = tipo == nil, getLightStrength = tipo and 0 or 1.8, getLightDistance = tipo and 0 or 15, getUseDelta = 0.25, getUnequippedWeight = 0.5, getFullType = tipo or "Base.HandTorch",
        isCooked = false, isBurnt = false, isRotten = false, getMetalValue = 1 }) do it[k] = function() return v end end
    it.getCurrentUsesFloat = function() return it.carga end
    it.setCurrentUsesFloat = function(_, v) it.carga = v end
    it.getContainer = function() return it.caja end
    it.getAttachedToModel, it.setAttachedToModel, it.setAttachedSlot, it.setAttachedSlotType = function() return it.sitio end, function(_, v) it.sitio = v end, function() end, function() end
    return it
end
function J.objeto(tipo)
    local o, md = J.objetos[tipo], {}
    return o and { tipo = tipo, clase = o[1], getFullType = function() return tipo end, getDisplayCategory = function() return o[2] end, getCondition = function() return 1 end,
        isCanBandage = function() return o[1] == "medical" end, getModData = function() return md end } or nil
end
instanceItem = J.objeto
function J.contenedor(...)
    local t = {}
    for _, tipo in ipairs({ ... }) do t[#t + 1] = J.objeto(tipo) end
    return { getItems = function() return J.lista(t) end, t = t }
end
local guion = {
    getCraftRecipe = function(_, n) return n end,
    getVehicle = function() return { getExtents = function() return { x = function() return 2.2 end, z = function() return 5 end } end } end,
    FindItem = function(_, tipo) return J.objetos[tipo] and { getActualWeight = function() return 1 end, getDisplayName = function() return J.objetos[tipo][3] end } end,
    getAllItems = function()
        local t = {}
        for tipo, o in pairs(J.objetos) do t[#t + 1] = {
            getObsolete = function() return false end, isHidden = function() return false end, getDisplayCategory = function() return o[2] end,
            getFullName = function() return tipo end, isItemType = function(_, x) return x == "libro" and o[4] ~= nil end, getLearnedRecipes = function() return o[4] and J.lista(o[4]) end, getDisplayName = function() return o[3] end, getNormalTexture = function() return { ruta = tipo } end,
        } end
        return J.lista(t)
    end,
}
function getScriptManager() return guion end
--- J.vias: carreteras del mapa, { x, y, ancho, alto }.
function getWorld() return { getMetaGrid = function() return { getZonesIntersecting = function(_, x, y, _, w, h)
    local t = {}
    for _, v in ipairs(J.vias or {}) do
        if v[1] < x + w and v[1] + v[3] > x and v[2] < y + h and v[2] + v[4] > y then
            v.zona = v.zona or { getType = function() return "Nav" end, isRectangle = function() return true end, getX = function() return v[1] end, getY = function() return v[2] end, getWidth = function() return v[3] end, getHeight = function() return v[4] end }
            t[#t + 1] = v.zona
        end
    end
    return J.lista(t)
end, getBuildingAt = function(_, x, y)
    return { getX = function() return math.floor(x / 10) * 10 end, getY = function() return math.floor(y / 10) * 10 end,
        getRooms = function() local t = {} for _, n in ipairs(J.salas or {}) do t[#t + 1] = { getName = function() return n end } end return J.lista(t) end }
end } end } end
function addSound(_, _, _, _, r) J.llamadas[#J.llamadas + 1] = { "ruido", r } end
function isoToScreenX(_, x) return 960 + x * 64 end
function isoToScreenY(_, _, y, z) return 540 + y * 32 - z * 96 end
function getWorldMarkers()
    local function marca(que) return function() J.llamadas[#J.llamadas + 1] = { que } return { remove = function() J.llamadas[#J.llamadas + 1] = { "quita " .. que } end } end end
    return { addPlayerHomingPoint = marca("flecha"), addGridSquareMarker = marca("circulo") }
end
HaloTextHelper = { addGoodText = function(_, s) J.llamadas[#J.llamadas + 1] = { "halo", s } end }
HaloTextHelper.addBadText = HaloTextHelper.addGoodText
JoypadState = { players = {} }
ISVehicleMenu = { getVehicleToInteractWith = function() return J.apuntado end }
--- La rueda del juego: V la abre y, al soltar, la cierra.
local rueda = { slices = {} }
J.laRueda = rueda
function rueda:isReallyVisible() return self.visible == true end
function rueda:undisplay() self.visible = false end
function rueda:clear() self.slices = {} end
function rueda:isEmpty() return #self.slices == 0 end
function rueda:addSlice(texto, icono, fn, d) self.slices[#self.slices + 1] = { texto = texto, icono = icono, pulsar = function() self:undisplay() fn(d) end } end
function rueda:center() end
function rueda:addToUIManager() self.visible = true end
function getPlayerRadialMenu() return rueda end
function ISVehicleMenu.showRadialMenu(yo)
    if not yo:getVehicle() then return ISVehicleMenu.showRadialMenuOutside(yo) end
    rueda:clear()
    if rueda.visible then return rueda:undisplay() end
    rueda:addSlice("Cambiar de asiento", nil, function() end) rueda:addToUIManager()
end
function ISVehicleMenu.showRadialMenuOutside()
    if rueda.visible then return rueda:undisplay() end
    rueda:clear()
    if J.apuntado then rueda:addSlice("Mecanica", nil, function() end) rueda:addToUIManager() end
end
--- Lo que ofrece la rueda del vehículo, sin dibujarla: { nombre, elegir, notAvailable, marcada, sub }.
function J.menuCoche()
    local function pasa(lista)
        local t = {}
        for i, o in ipairs(lista) do t[i] = { nombre = o.texto, motivo = o.motivo, notAvailable = o.motivo ~= nil, marcada = o.icono == "marcada", icono = o.icono, sub = o.hijas and { opciones = pasa(o.hijas) }, elegir = function() o.fn(o.d) end } end
        return t
    end
    local v = J.jugador:getVehicle() or J.apuntado
    return { opciones = v and pasa(LN.UI.RuedaCoche.opciones(v)) or {} }
end
function J.submenu(m, nombre) for _, o in ipairs(m.opciones) do if string.find(o.nombre, nombre, 1, true) then return o.sub and o.sub.opciones or o, o.nombre end end end
IsoObjectPicker = { Instance = { PickVehicle = function() return J.apuntado end } }
getMouseXScaled, getMouseYScaled = function() return 0 end, function() return 0 end
CharacterStat = { HUNGER = "h", THIRST = "s", FATIGUE = "c" }
IsoUtils = { DistanceTo = function(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end }
local nucleo = { getKey = function(_, k) return k == "girar" and 19 or 0 end, isKey = function(_, k, t) return k == t end, getGoodHighlitedColor = function() return {} end, getVersion = function() return J.version or "42.23.0 abc" end, getScreenWidth = function() return J.tamano[1] end, getScreenHeight = function() return J.tamano[2] end }
function getCore() return nucleo end
function getItemNameFromFullType(t) return t end
local letras = { getFontHeight = function(_, f) return f == 2 and 24 or 18 end, MeasureStringX = function(_, _, s) return #s * 8 end }
function getTextManager() return letras end
ISWorldObjectContextMenu = ISWorldObjectContextMenu or { addToolTip = function() return {} end }
CharacterTrait = CharacterTrait or {}
J.jugador = {
    getJoypadBind = function() return -1 end, getPlayerNum = function() return 0 end, getPerkLevel = function() return 0 end, hasTrait = function() return false end,
    getDescriptor = function() return { getForename = function() return "Yo" end, getSurname = function() return "Mismo" end } end,
    getVehicle = function() end,
    getInventory = function() return J.misCosas end,
    getZ = function() return 0 end, isAiming = function() return J.apunta == true end, getDotWithForwardDirection = function() return 1 end,
    getStats = function() return { getNumChasingZombies = function() return J.persiguen or 0 end, getNumVeryCloseZombies = function() return J.encima or 0 end } end,
    getPrimaryHandItem = function() return J.arma end, Say = function(_, s) J.llamadas[#J.llamadas + 1] = { "digo", s } end,
    playEmote = function(_, g) J.llamadas[#J.llamadas + 1] = { "gesto", g } end,
    getX = function() return 0 end, getY = function() return 0 end, isDead = function() return J.muerto == true end, isAsleep = function() return false end, isDraggingCorpse = function() return false end,
    getBodyDamage = function() return { getOverallBodyHealth = function() return J.vida or 100 end } end }
function getSpecificPlayer() return J.jugador end

-- LOS y Enhanced -----------------------------------------------------------------

local function anota(...) J.llamadas[#J.llamadas + 1] = { ... } end

function J.persona(id, nombre, x, datos)
    local rec = { id = id, forename = nombre, surname = "Perez", role = "companion", x = x, y = 0, z = 0, order = { kind = "follow" }, trade = datos.trade }
    for k, v in pairs(datos.rec or {}) do rec[k] = v end
    LastOnesStanding.fichas[id] = rec
    table.insert(LastOnesStanding.grupo, id)
    if datos.lejos then return rec end
    local cosas = J.bolsa()
    LastOnesStanding.Bodies.byId[id] = {
        id = id, colgado = {}, getAttachedItem = function(yo, s) return yo.colgado[s] end, setAttachedItem = function(yo, s, it) yo.colgado[s] = it end, isEquipped = function() return false end,
        removeAttachedItem = function(yo, it) for s, x in pairs(yo.colgado) do if x == it then yo.colgado[s] = nil end end end,
        getInventory = function() return cosas end, getVehicle = function(yo) return yo.coche end, isDead = function() return datos.muerto == true end, getX = function() return x end, getY = function() return 0 end,
        DistTo = function(_, o) assert(o.isDead or o.DistTo or o.caido ~= nil or o.vivo ~= nil, "DistTo solo admite personajes") return math.abs(o:getX() - x) end, getPerkLevel = function(_, h) return datos.habilidades and datos.habilidades[h] or 0 end,
        getWornItems = function() return J.lista(datos.puesto or {}) end, getMaxWeight = function() return 8 end, isSneaking = function() return false end, isSpeaking = function() return datos.habla == true end, getZ = function() return 0 end,
        getStats = function() return { get = function(_, k) return ({ h = 0.2, s = 0.1, c = datos.cansancio or 0.5 })[k] end } end,
        getBodyDamage = function() return { IsInfected = function() return false end, getBodyParts = function() return J.lista({ {
            bleeding = function() return datos.sangra == true end, bandaged = function() return false end, bitten = function() return datos.mordida == true end,
            isCut = function() return false end, scratched = function() return false end, isDeepWounded = function() return false end,
        } }) end } end,
    }
    if J.conManos then J.conManos(LastOnesStanding.Bodies.byId[id]) end
    return rec
end

--- Alguien ajeno al grupo. clave: su grupo en la simulación.
function J.ajeno(id, nombre, x, clave, rec)
    local L = LastOnesStanding
    local datos = { rec = rec or {} }
    datos.rec.role = datos.rec.role or "survivor"
    local r = J.persona(id, nombre, x, datos)
    table.remove(L.grupo)
    if clave then
        L.grupos[clave] = L.grupos[clave] or { id = clave, members = {} }
        table.insert(L.grupos[clave].members, id)
        r.dueno = L.grupos[clave]
    end
    return r
end

function J.mods()
    J.activos = { "NeatUI_Framework", "LastOnesStanding1993", "LastOnesStandingEnhancedAddon", "UnifiedCarts", "LosNuestrosCarros" }
    J.suelo = {}
    J.versiones = { NeatUI_Framework = "1.0.12", LastOnesStanding1993 = "1.0", LastOnesStandingEnhancedAddon = "1.13.0", UnifiedCarts = "0.95.2", LosNuestrosCarros = "1.0.1" }
    local L = { VERSION = "1.5", fichas = {}, armas = {}, grupo = {}, radios = {}, grupos = {}, prioridades = {}, oyen = {}, rendidos = {}, escuadras = { "Alpha", "Base" }, base = true, almacen = true }
    LastOnesStanding = L
    L.T = function(s) return s .. " [t]" end
    L.hp = function() return 0.8 end
    L.say = function(_, s) anota("say", s) end
    L.Bodies = { byId = {}, despawn = function(id) L.Bodies.byId[id] = nil end }
    L.Supply = { count = function() end } L.Brain = { state = {}, tick = function() end, calm = function(br, ahora) assert(type(ahora) == "number", "calm necesita la hora") return br.peligro ~= true end }
    J.coches, J.misCosas = {}, J.bolsa()
    L.vehicles = function() return J.lista(J.coches) end
    L.inView = function() return J.aLaVista == true end
    local volantes = {}
    L.volantes = volantes
    L.Drive = {
        takeWheel = function(id, v, o) anota("volante", id) if L.niega == id then return false, "no" end volantes[id] = { v = v, o = o } return true end,
        go = function(id, x, y) anota("conduce", id, x, y) return true end, get = function(id) return L.trayectos and L.trayectos[id] end, isDriver = function(id) return volantes[id] ~= nil end, endNow = function(id) volantes[id] = nil return true end,
        driverOf = function(v) for id, d in pairs(volantes) do if d.v == v then return id end end end,
    }
    L.seatDoorSpot = function(v) return v.x end
    --- El trayecto termina.
    function J.finTrayecto(id, ok, motivo) local d = volantes[id] volantes[id] = nil d.o.onDone(id, ok, motivo) end
    function J.sentar(id, v, a) v.asientos[a], L.Bodies.byId[id].coche = L.Bodies.byId[id], v end
    function J.alejar(id, x) L.Bodies.byId[id], L.fichas[id].x = nil, x end
    L.Convoy = { rideFor = function() end, any = function() return L.detras == true end, ask = function() anota("convoy") return 1 end, park = function() anota("paran") L.detras = false end }
    L.DriveMenu = {}
    L.Items = { save = function(it) return { type = it.tipo, keyId = it.llave } end }
    L.Cars = {
        FUEL_TILE = 0.0018, capture = function(d, v) d.script, d.keyId, d.fuel, d.x, d.y, d.modelo, d.parts, d.maletero = "Base.Van", v:getKeyId(), v.litros, v.x, 0, v, { { id = "GasTank" }, { id = "TruckBed" } }, v.maletero end,
        TILES_S = 14, standsOn = function(sq) return sq:isFree() and sq:isOutside() end,
        spotNear = function(x) return J.casilla(x, 0) end, makeCar = function(d, s) d.modelo.x, d.modelo.y, d.modelo.litros, d.modelo.asientos = s:getX(), s:getY(), d.fuel, {} table.insert(J.coches, d.modelo) return d.modelo end,
    }
    -- Como LOS: apunta lo que ve en cells y open, y dice su coste.
    L.Roads = { CELL = 3, isStreet = function(sq) return not J.calle or J.calle(sq:getX(), sq:getY()) end, plan = function(x1, y1, x2, y2, o) anota("ruta", x2, y2)
        return { x1 = x1, y1 = y1, x2 = x2, y2 = y2, opts = o or {}, cells = {}, open = {}, costs = {}, cars = {}, sides = {}, guess = {}, looked = 0, view = {} } end,
        step = function(r) if L.sinGuia then return false end if L.sinCamino then return true end r.result = { points = L.camino and L.camino(r) or { { x = r.x1, y = r.y1 }, { x = r.x2, y = r.y2 } }, length = 1 } return true end }
    L.Records = { get = function(id) return L.fichas[id] end, moved = function(rec) anota("movido", rec.x, rec.y) end, data = function() return L.datos end }
    L.datos = { searched = { player = {} }, searchedPlaces = { player = {} } }
    L.Storage = { typeOf = function(it) return it.clase end, hauling = function() return L.almacen end, anyStore = function() return L.almacen end,
        eachStore = function(f) if L.guardado then f(L.guardado) return 1 end return 0 end }
    L.partes, L.marcados, L.ocio, L.ajustes = { { x1 = 0, y1 = 0, x2 = 20, y2 = 20 } }, {}, {}, { autoRoomLights = true, autoLightsOff = true }
    L.Storage.base = function() return L.base and { parts = L.partes } or nil end
    L.Storage.containers = function() return L.crudos and { { sq = J.casilla(3, 0), c = { getItems = function() return J.lista(L.crudos) end, getType = function() return "fridge" end, getParent = function() end, getCustomName = function() error("sin objeto detras, como en el juego") end, getFirstEvalRecurse = function(_, f) for _, it in ipairs(L.crudos) do if f(it) then return it end end end } } } or {} end
    L.Storage.trunkPart = function(v) return v:getPartById("TruckBed") end
    L.Storage.isCar = function(v) return L.marcados[v:getId()] == true end
    L.Storage.cars = function() local t = {} for id in pairs(L.marcados) do t[#t + 1] = { id = 500 + id } end return t end
    L.notOneOfTheDead = function(z) return z.vivo == true end
    L.wantTests = { bleach = function(it) return it.lejia end, scrubber = function(it) return it.fregona end, lighter = function(it) return it.mechero end }
    L.Clean = { need = function() return (L.manchas or 0) > 0 and 0.5 or 0, L.manchas or 0 end, step = function(id) anota("sangre", id) return L.hayLejia == true end }
    --- Los pasos de LOS, sin andar: cada llamada hace el que toca. L.falla: no llega.
    L.Steps = {
        current = function(br, tipo) return br.steps and br.steps.kind == tipo and br.steps or nil end,
        start = function(_, br, run) run.i, br.steps = 1, run end,
        step = function(npc, br)
            local run = br.steps
            local p = run.steps[run.i]
            local a = not L.falla and (p.move == "use" and p.make(run, p, npc) or p.move == "fetch" and p.items(run, p, npc))
            if not a then br.steps = nil run.cleanup(run, npc, "failed") return false end
            if p.move == "use" then a:complete() else for _, it in ipairs(a) do p.c:Remove(it) npc:getInventory():AddItem(it) end end
            run.i = run.i + 1
            if run.steps[run.i] then return true end
            br.steps = nil run.cleanup(run, npc, "done") return false
        end,
    }
    L.Cook = { fetchSkip = function(it) return it.reservado end, step = function() end }
    L.Talk = { addOptions = function(m) if L.Auto.Trunk.hasVehicle() then return m:getX() end return true end }
    L.quema = nil
    L.Corpses = {
        setSpot = function(x, y, z) L.datos.bodySpot = { x = x, y = y, z = z, set = true } end, clearSpot = function() L.datos.bodySpot = nil end,
        spotSet = function() return L.datos.bodySpot ~= nil end, spot = function() return L.datos.bodySpot end, spotNear = function() return L.datos.bodySpot end,
        step = function(id) anota("cuerpos", id, L.datos.bodySpot and L.datos.bodySpot.x) return true end,
    }
    L.Burn = {
        ground = function() return L.falloSuelo end, safe = function() return L.falloSuelo == nil and not J.estorba end,
        pile = function(p) local c = (J.muertos or {})[p.x .. "," .. p.y] or {} return #c > 0 and { { sq = J.casilla(p.x, p.y), count = #c } } or {}, #c end,
    }
    L.StoragePlan = { open = function(modo) anota("plan", modo) if L.base then L.StoragePlan.instance = ISCollapsableWindow:new(0, 0, 600, 400) L.StoragePlan.instance:initialise() end end }
    L.Storage.setCar = function(v) if L.marcados[v:getId()] then return false end L.marcados[v:getId()] = true return true end
    L.Storage.clearCar = function(v) L.marcados[v:getId()] = nil end
    L.eachSquare = function(_, f) if L.cocinas then f({ getObjects = function() return J.lista(L.cocinas) end, getX = function() return 5 end, getY = function() return 6 end, getZ = function() return 0 end }) end end
    L.Looks, L.Sleep = { torch = function() end }, { wants = function(npc) return npc.sueno == true end }
    L.Looks.putAway = function(npc, _, w) npc.mano, npc.guardada = nil, w end
    L.Movers = { claimed = function() return false end }
    L.Tidy = { kitKind = function(it) return it.kit end }
    L.Storage.needs = function() return nil end
    L.Storage.resupplyPicks = function() return {} end
    L.Storage.resupplySource = function() return nil end
    L.Storage.carryRoom = function() return 5 end
    L.Storage.inBase = function(x) return x >= 0 and x <= 20 end
    --- L.sitios: { { c, sq, congela } } por orden de preferencia de LOS.
    L.Storage.placeFor = function(_, _, _, _, salta) for _, e in ipairs(L.sitios or {}) do if not (salta and salta(e.c)) then return {}, e.c, e.sq end end end
    L.Storage.targetFor = function(...) return L.Storage.placeFor(...) end
    --- L.frios: neveras y congeladores de la base. L.objetos: lo que hay en cada casilla ("x,y").
    L.Storage.coldPlaces = function() return L.frios or {} end
    L.Storage.cooksIn = function(c) return c:getType() == "stove" end
    L.Storage.GARBAGE = { bin = true }
    L.Storage.isPrivate = function(o) return o.privado == true end
    L.Storage.markOf, L.Storage.boxOfMark = function(o) return o.marca end, function(m) if m.o then return m.o, m.o.c, J.casilla(m.o.x, m.o.y) end end
    L.Storage.marks, L.Storage.setPrivate = function() return {} end, function() end
    L.Storage.mark = function(o, k, tipo, si) anota("marca", k, tipo, si) o.marca = { types = { [tipo] = si or nil } } end
    L.Cook.thawBatch = function() end
    L.Sleep.rest = function(id) if (J.sueno or 0) < 0.25 then return false end anota("acuesta", id) return true end
    L.Sleep.wake = function(id, _, br) br.asleep = nil anota("despierta", id) end
    L.quieren = {}
    L.groupWant = function(k, _, si) L.quieren[k] = si or nil end
    L.isDark = function() return J.noche == true end
    --- J.luz(x): luz de una casilla, de 0 a 1.
    L.lightAt = function(sq) return J.luz and J.luz(sq:getX()) or 0 end
    L.sightReach = function(_, z, r) return J.luz and J.luz(z:getX()) >= 0.75 and r or r * 0.3 end
    L.Cook.noteLeft = function(sq, id) L.datos.cookLeft = L.datos.cookLeft or {} L.datos.cookLeft[sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()] = { id = id } end
    L.Cook.switchOff = function() anota("apaga") end
    L.Brain.standUp = function() end
    L.Brain.ctx = { standUp = function() return false end, setState = function() end, orderMove = function(npc, sq, _, tag) anota("camina", npc.id, sq:getX(), tag) end }
    L.Mind = { quitWhy = function(npc) return npc.desanimo end, bitten = function(npc) return npc.mordida == true end }
    L.Expedition = { send = function(id, zona, hora)
        anota("send", id, zona.x1, hora)
        if L.niega == id then return false, "held back: trust" end
        L.fichas[id].order = { kind = "expedition", phase = "out", area = zona } return true
    end, explore = function(id) anota("explore", id) if L.sinEdificios then return false end L.fichas[id].order = { kind = "expedition", phase = "out" } return true end }
    L.deseos = { "want" }
    L.groupWants = function() return L.deseos end
    L.BulletHit = { npcShot = function(quien, a, arma, dano) anota("bala", a, dano) return true end }
    L.Scavenge = {
        standingSquare = function(_, sq) return sq end, bags = function() return {} end,
        SEARCH_AGAIN_HOURS = 168,
        haulKind = function(it) return it.clase end, focusHaul = function(it) if it.clase == "dryfood" then return "food", 1 end end,
        pick = function(_, c, _, haul)
            local t = {}
            for i = 0, c:getItems():size() - 1 do
                local it = c:getItems():get(i)
                local kind = type(haul) == "table" and haul.kind(it) or haul == true and it.clase
                if kind and (haul == true or haul.want(kind)) then t[#t + 1] = it end
            end
            return t, {}
        end,
        find = function(npc, _, haul) return L.Scavenge.pick(npc, L.contenedor, nil, haul) end,
        remember = function(_, k) L.datos.searched.player[k] = { at = J.hora or 100, left = {} } end,
        haulItems = function(npc) return npc.carga or {} end, haulWeight = function(npc) return #(npc.carga or {}) end, haulLoad = function() return 10 end,
    }
    L.canSee = function() return J.ciego ~= true end
    L.idOf = function(c) return c.id end
    L.weaponOf = function(c) return L.armas[c.id] or { getFullType = function() return "Base.Axe" end, getCondition = function() return 5 end, getConditionMax = function() return 10 end } end
    L.Ammo = { status = function(_, w) return w.carga end }
    L.targetOf = function(z) return z.victima end
    L.Team = { helping = function(_, z) return z.senalado == true end }
    -- Lista de conductas de LOS, reducida: elegir objetivo, huir, replegarse, atacar y ayudar.
    J.hizo = {}
    local function hace(que) return function(c) J.hizo[#J.hizo + 1] = que return true end end
    local lista = {
        { name = "target", run = function(c) if c.ve then c.target, c.td, c.human = c.ve, c.ve.d, c.ve.persona end return false end },
        { name = "molotovDead", run = function(c) if L.molotov and c.target then return hace("molotov")(c) end return false end },
        { name = "flee", run = function(c) if c.target and c.huye then return hace("huye")(c) end return false end },
        { name = "stayBack", run = function(c) if c.target and c.br.stayBack and c.td > 2.5 then return hace("contigo")(c) end return false end },
        -- Como el de LOS: con un arma de fuego y sin disparar, empuja al que está de pie y al caído solo lo mira.
        { name = "holdFire", run = function(c)
            if not (c.target and not c.human and c.ranged and c.br.holdFire) then return false end
            return hace(c.td <= 1.5 and not L.isDown(c.target) and "empuja" or "mira")(c)
        end },
        { name = "engage", run = function(c) if c.target then return hace(c.br.holdFire and "golpea" or "ataca")(c) end return false end },
        { name = "help", run = hace("ayuda") }, { name = "radioCall", run = hace("acude") }, { name = "noise", run = hace("investiga") },
    }
    L.isDown = function(z) return z.caido == true end
    L.deadOnLevel = function() return true end
    L.notOneOfTheDead = function() return false end
    L.Loadout = { backupMelee = function(npc) return npc.palo end }
    L.Bodies.equip = function(npc, w) anota("empuna", npc.id, w) npc.arma = w end
    ISTimedActionQueue = { getTimedActionQueue = function() return { queue = {} } end, isPlayerDoingAction = function() return true end, clear = function() end, add = function(a) anota(a.que, a.a) if a.hacer then a.hacer() end end }
    LOSStomp = { new = function(_, _, z) return { que = "pisa", a = z } end }
    L.propias = {}
    L.Behaviours = { waiting = function(br) br.espera = true end, of = function(capa) return capa == "danger" and lista or {} end, add = function(b) if b.name == "lnOcio" or b.name == "lnTaller" then L.propias[b.name] = b elseif b.name == "lnCarro" then L.propias.carro = b elseif b.name == "lnCarga" then L.propias.carga = b elseif b.name == "lnTrapos" then L.propias.trapos = b elseif b.name == "lnQuemar" then L.propias.quemar = b elseif b.name == "lnObra" then L.propias.obra = b elseif b.name == "lnEquipo" then L.propias.equipo = b elseif b.name == "lnConserva" or b.name == "lnLluvia" or b.name == "lnPractica" or b.name == "lnReceta" or b.name == "lnPaquete" or b.name == "lnTraslado" then L.propias[b.name] = b else L.propia = b end end }
    --- Una vuelta del cerebro de id viendo a ve. Devuelve lo que hizo.
    function J.pensar(id, ve, extra)
        J.hizo = {}
        local br = L.Brain.state[id] or {}
        L.Brain.state[id] = br
        local c = { id = id, npc = L.Bodies.byId[id], br = br, rec = L.fichas[id], role = L.fichas[id].role, player = J.jugador, now = J.reloj, ve = ve }
        for k, v in pairs(extra or {}) do c[k] = v end
        for _, b in ipairs(lista) do if b.run(c) then break end end
        return J.hizo[1]
    end
    L.sayRaw = function(c, s) anota("dice", c.id, s) end
    J.pesos, J.oyentes = {}, {}
    L.Hooks = {
        on = function(n, f) J.oyentes[n] = f end,
        onWeigh = function(n, f) J.pesos[n] = f end,
    }
    L.Relations = { hostileToPlayer = function(r) return r.role == "raider" or r.hostilePlayer == true or (r.dueno ~= nil and r.dueno.hostilePlayer == true) end }
    L.Standing = {
        byKey = function(k) return L.grupos[string.sub(k, 2)] or L.grupos[k] end,
        ownerOf = function(r) return r.dueno end, keyOf = function(o) return o and "f" .. o.id or nil end, nameOf = function(o) return o.id end,
        level = function(o) return o and (o.hostile and "raiders" or o.hostilePlayer and "hostile") or "neutral" end, isFaction = function() return true end,
        addFor = function(r, n) anota("relacion", r.id, n) end,
        askTruce = function(o) anota("paz", o.id) if L.niegaPaz then return false, L.niegaPaz end o.hostilePlayer = nil return true end,
    }
    L.Ways = { remember = function(r, k) anota("recuerda", r.id, k) end, mindOf = function(r) return r.mente end }
    L.Robbery = { spares = function() end, anyoneToGiveUpTo = function() return J.ciego ~= true end }
    L.Raids = { callOffFor = function(o) anota("cancela", o.id) end }
    L.Surrender = {
        heard = function(s, e, t) anota("exige", e.id, #t) end, isHeld = function(id) return L.rendidos[id] == true end,
        letGo = function(id) anota("suelta", id) L.rendidos[id] = nil return true end,
    }
    L.Emotes = { on = function(g) anota("emote", g) end }
    L.Meet = { hold = function(id) anota("para", id) end }
    L.Trade = { canTrade = function() return true end, askNeeds = function(id) anota("necesidades", id) end,
        kept = function() return L.reservados or {} end }
    L.TradeWindow = { barterWith = function(id) anota("comercia", id) end, open = function(id) anota("inventario", id) return true end }
    L.Factions = { introduce = function(id) anota("quienes", id) end }
    L.Member = { canAsk = function() return L.admite == true end, ask = function(id) anota("suyo", id) end }
    L.Yours = { canPress = function() return L.obligable == true end, press = function(id) anota("obliga", id) end }
    L.Trespass = { canShoo = function() return true end, shoo = function(id) anota("fuera", id) end }
    L.Hail = {
        listening = function() return L.oyen end, tellFrequency = function(id) anota("frecuencia", id) end,
        call = function(_, k) anota("llama", k) end, ask = function(_, k, q) anota("pregunta", k, q) end,
    }
    L.Background = { tradeOf = function(r) return r.trade or false end, personalityOf = function(r) return r.caracter or { aggression = 0.5, courage = 0.5, sociability = 0.5 } end }
    L.OrderKinds = { doing = function() return "Doing" end }
    L.StateNames = { of = function(s) return s == "raro" and "being odd" or nil end }
    L.Ages = { canDo = function(r, k) return not (r.menor and k ~= "follow") end, mayDrive = function(r) return not r.menor end }
    L.Orders = {
        playerFaction = function() return { members = L.grupo } end,
        of = function(r) return r.order or { kind = "follow" } end,
        cantTake = function(k)
            if ({ follow = 1, wait = 1, keep = 1, patrol = 1, house = 1, explore = 1, area = 1, distract = 1, scavenge = 1 })[k] then return nil end
            if not L.base then return "No base", "base" end
            if not L.almacen then return "No storage", "storage at the base" end
        end,
        give = function(id, k, hora, callado)
            anota("give", id, k, hora, callado)
            if L.niega == id then return false, "No way." end
            L.fichas[id].order = { kind = k == "explore" and "scavenge" or k }
            return true
        end,
        kept = function(r) if r.order.kind ~= "follow" then return { order = LN.copiar(r.order), objective = { kind = "none" } } end end,
        endRun = function(r, porque) anota("endRun", r.id, porque) r.order.endWhy, r.order.kind = porque, "scavenge" return true end,
        houseHere = function() return L.edificio end,
        status = function(id) anota("status", id) return true end,
        askToJoin = function(id) anota("unirse", id) end, askAllToJoin = function(id) anota("unirsetodos", id) end,
        canAskAll = function(id) return L.fichas[id].dueno ~= nil end, joinChance = function() return 55 end, groupJoinChance = function() return 12 end,
        defaultBack = function() return nil end, backAtFor = function(h) return h end,
    }
    L.Radio = {
        order = function(_, id, k, hora) anota("radio", id, k, hora) L.fichas[id].order = { kind = k == "explore" and "expedition" or k } end,
        hear = function(_, id, s) anota("hear", id, s) end,
        playerRadio = function() end,
        radioToGive = function() return L.sobra end, giveRadio = function(_, id) anota("giveRadio", id) end,
    }
    L.Commands = { give = function(_, k, _, solo) anota("grito", k, solo) return 1, 0 end, stayBack = function() end }
    L.Leisure = { giveBreak = function(id) anota("break", id) end }
    L.MapPick = { can = function() return L.mapa ~= false end, layers = {}, open = function(id, capa)
        anota("mapa", id)
        if capa then L.capa = L.MapPick.layers[capa]:new({ getWidth = function() return 800 end, getHeight = function() return 600 end }, id) end
        return true
    end }
    L.DistractMenu = { open = function(id) anota("distraer", id) end }
    L.CraftMenu = { open = function(id, r) anota("fabricar", id, r) end }
    L.Share = { open = function(id) anota("share", id) end }
    L.Keys = { talkButton = function() return true end, commands = function() return 37 end }
    L.Auto = {
        VERSION = "1.13.0",
        CATEGORY_ORDER = { "medical", "logistics", "cleanup", "food", "farming", "woodwork", "defense", "utilities", "crafts", "outdoors", "forage", "scavenge", "patrol" },
        setPriority = function(id, c, v)
            anota("prioridad", id, c, v)
            local k = tostring(id)
            L.prioridades[k] = L.prioridades[k] or {}
            L.prioridades[k][c] = v
        end,
        getPriority = function(id, c, m)
            local v = (L.prioridades[tostring(id)] or {})[c]
            if v ~= nil then return v, true end
            if not L.Auto.categoryAllowedFor(L.fichas[id], c) then return false, false end
            return ((m or L.Auto.computeAutoMatrix())[id] or {})[c] or 3, false
        end,
        CATEGORY_META = { medical = { essential = true, skills = { "Doctor" }, trades = { medic = true }, careful = true }, logistics = { essential = true, careful = true }, cleanup = { essential = true, skills = { "Strength" } },
            food = { essential = true, skills = { "Cooking" }, trades = { cook = true } }, farming = { essential = true, skills = { "Farming" }, trades = { farmer = true } }, woodwork = { skills = { "Woodwork", "Strength" }, trades = { carpenter = true } },
            defense = { skills = { "Woodwork" }, trades = { carpenter = true } }, utilities = { essential = true, skills = { "Electricity", "Mechanics" }, trades = { mechanic = true } }, crafts = { skills = { "Tailoring", "Mechanics" }, trades = { tailor = true, mechanic = true } },
            outdoors = { skills = { "Trapping" }, trades = { trapper = true } }, forage = { skills = { "PlantScavenging" } }, scavenge = { optIn = true }, patrol = { skills = { "Aiming" } } },
        CATEGORY_JOBS = { defense = { "walls" }, cleanup = { "bodies" }, medical = { "medic" } }, JOBS = { walls = { multi = true }, bodies = { multi = true }, medic = {} },
        computeAutoMatrix = function() return L.matriz or {} end,
        autoAssignAll = function() L.prioridades = {} end,
        clearMemberPriorities = function(id) L.prioridades[tostring(id)] = nil end,
        Dossier = { open = function(id) anota("ficha", id) return {} end },
        Jobs = { release = function(id) anota("suelta trabajo", id) end,
            -- Como Enhanced: sin lejía ni fregona no se pregunta si hay que limpiar.
            step = function(id, npc, br, ...) return not (L.deseos.bleach or L.deseos.scrubber) and L.Clean.need(0) > 0 and L.Clean.step(id, npc, br, ...) end }, BaseSort = { hasWork = function() return L.desorden == true end },
        Trunk = {
            hasVehicle = function() return #L.Storage.cars() > 0 end, findDesignatedCar = function() return #L.Storage.cars() end, checkAuto = function() anota("vacia", #L.Storage.cars()) end,
        },
        prioritiesTable = function() return L.prioridades end,
        categoryAllowedFor = function(r, c) return not (r.menor and c == "patrol") end,
        canContact = function(_, id)
            if L.fichas[id].lost then return false, nil, "no answer" end
            local d = math.abs(L.fichas[id].x)
            if d <= 15 then return true, "voice" end
            if L.radios[id] == true then return true, "radio" end
            return false, nil, L.radios[id] or "no working radio on them"
        end,
        isEnabled = function() return L.automatico == true end, setEnabled = function(v) anota("automatico", v) L.automatico = v return true end,
        Squad = { listSquads = function() return L.escuadras end, squadOf = function(r) return r.escuadra end, setSquadOf = function(id, n) L.fichas[id].escuadra = n return true end,
            createSquad = function(n) table.insert(L.escuadras, n) return true, n end, getShift = function(r) return r.shift or "any" end, setShift = function(id, s) anota("turno", id, s) L.fichas[id].shift = s ~= "any" and s or nil return true end },
        cfg = function() return L.ajustes end, getIdleReason = function(id) return L.ocio[id] end,
        isNearBase = function(x, _, mas) mas = mas or 0 return L.base and x >= -mas and x <= 20 + mas end,
        Alert = {
            isRallied = function() return L.datos.losAutoRally ~= nil end,
            allClear = function()
                for _, r in pairs(L.fichas) do if r.losAutoPreRally then r.order, r.losAutoPreRally = r.losAutoPreRally.order, nil end end
                L.datos.losAutoRally = nil
            end,
        },
        hasBase = function() return L.base end, baseAnchor = function() return { x = 50, y = 60, z = 0 } end,
        sendAllToBase = function(_, ids) anota("base", #ids) for _, id in ipairs(ids) do L.fichas[id].order = { kind = "chores", auto = true } end return true end,
    }
    --- La alarma de la base: todos de guardia hasta que alguien la termine.
    function J.alarma()
        L.datos.losAutoRally = { active = true }
        for _, id in ipairs(L.grupo) do
            local r = L.fichas[id]
            r.losAutoPreRally, r.order = { order = r.order }, { kind = "guard", losAutoRally = true }
        end
    end
    J.comunidad.mods(L)
    J.libres.mods(L) J.almacenes(L)
    J.mesas(L)
    J.radios(L)
    J.horario.mods(L)
    J.huerta.mods(L)
    J.marcador.mods(L)
    J.asistente.mods(L)
    J.fantasma.mods(L)
    J.vista.mods(L)
    J.autonomia.mods(L)
    J.provisiones.mods(L)
    J.planos.mods(L)
    L.IsHostileNPC = function() return false end J.generador.mods(L) J.platos.mods(L)
    J.aprender.mods(L) J.ocio.mods(L) J.taller.mods(L) J.sacos.mods(L) J.planes.mods(L) J.sitios.mods(L)
    J.llamadas = {}
    return L
end

-- Interfaz -------------------------------------------------------------------------

local Base = { Type = "ISUIElement" }
Base.__index = Base
ISUIElement = Base
function Base:derive(t)
    local o = setmetatable({ Type = t }, self)
    self.__index = self
    return o
end
function Base:new(x, y, w, h)
    local o = setmetatable({ x = x, y = y, width = w, height = h, visible = true }, self)
    self.__index = self
    return o
end
function Base:initialise() self.children = {} end
function Base:instantiate() if not self.java then self.java = true if self.createChildren then self:createChildren() end end end
function Base:addChild(c)
    self:instantiate()
    c:instantiate()
    c.parent = self
    table.insert(self.children, c)
end
function Base:removeChild(c) for i = #self.children, 1, -1 do if self.children[i] == c then table.remove(self.children, i) end end end
function Base:addToUIManager() self:instantiate() J.ventanas[#J.ventanas + 1] = self end
function Base:removeFromUIManager() end
J.ventanas = {}
for _, k in ipairs({ "X", "Y", "Width", "Height" }) do
    local c = string.lower(k)
    Base["set" .. k] = function(self, v) assert(type(v) == "number" and v == v, "medida no valida: " .. k) self[c] = v end
    Base["get" .. k] = function(self) return self[c] end
end
function Base:getRight() return self.x + self.width end
function Base:getAbsoluteX() return self.x + (self.parent and self.parent:getAbsoluteX() or 0) end
function Base:getAbsoluteY() return self.y + (self.parent and self.parent:getAbsoluteY() or 0) end
function Base:setVisible(v) self.visible = v end
function Base:setWantMouseEvents(v) self.recibe = v end
function Base:getIsVisible() return self.visible end
Base.isReallyVisible = Base.getIsVisible
function Base:bringToTop() end
function Base:setWantKeyEvents(v) self.quiereTeclas = v end
function Base:setAlwaysOnTop() end
local function traza(...) if J.trazo then J.trazo(...) end end
function Base:setStencilRect(x, y, w, h)
    J.recortes = (J.recortes or 0) + 1
    traza("recorta", self:getAbsoluteX() + (x or 0), self:getAbsoluteY() + (y or 0), w or self.width, h or self.height)
end
function Base:clearStencilRect() J.recortes = J.recortes - 1 traza("suelta") end
function Base:isMouseOver()
    local x, y = getMouseX() - self:getAbsoluteX(), getMouseY() - self:getAbsoluteY()
    return x >= 0 and y >= 0 and x < self.width and y < self.height
end
J.pintado = {}
local function numeros(...) for i = 1, select("#", ...) do assert(type((select(i, ...))) == "number", "dibujo con un valor que no es numero") end end
function Base:drawText(s, x, y, r, g, b, a) numeros(x, y, r, g, b, a) J.pintado[#J.pintado + 1] = s traza("texto", self:getAbsoluteX() + x, self:getAbsoluteY() + y, 0, 0, r, g, b, a, s) end
function Base:drawTextCentre(s, x, ...) self:drawText(s, x - #s * 4, ...) end
function Base:drawRect(x, y, w, h, a, r, g, b) numeros(x, y, w, h, a, r, g, b) traza("caja", self:getAbsoluteX() + x, self:getAbsoluteY() + y, w, h, r, g, b, a) end
function Base:drawRectBorder(x, y, w, h, a, r, g, b) numeros(x, y, w, h, a, r, g, b) end
function Base:drawTextureScaled(t, x, y, w, h, a, r, g, b)
    assert(t, "textura nula")
    numeros(x, y, w, h, a, r, g, b)
    traza("imagen", self:getAbsoluteX() + x, self:getAbsoluteY() + y, w, h, r, g, b, a, t.ruta or "")
end
J.siluetas = {}
function Base:drawTextureScaledUniform(t, x, y, escala, a, r, g, b)
    assert(t, "textura nula") numeros(x, y, escala, a, r, g, b)
    J.siluetas[#J.siluetas + 1] = { ruta = t.ruta, x = x, y = y, escala = escala }
    traza("caja", x + 40, y + 130, 48, 90, r, g, b, a)
end
NinePatchTexture = { getSharedTexture = function() return { render = function(_, x, y, w, h, r, g, b, a) numeros(x, y, w, h, r, g, b, a) traza("nueve", x, y, w, h, r, g, b, a) end } end }

ISPanel = Base:derive("ISPanel")
ISCollapsableWindow = ISPanel:derive("ISCollapsableWindow")
function ISCollapsableWindow:new(x, y, w, h)
    local o = Base.new(self, x, y, w, h)
    o.resizeimage, o.pin = {}, true
    return o
end
function ISCollapsableWindow:createChildren()
    for _, k in ipairs({ "collapseButton", "pinButton" }) do self[k] = { setImage = function(_, t) assert(t) end, setTooltip = function(_, s) assert(s) end } end
end
function ISCollapsableWindow:collapse() self.pin = false end
function ISCollapsableWindow:pin() self.pin = true end
function ISCollapsableWindow:setMaxDrawHeight(h) self.altoMaximo = h end
function ISCollapsableWindow:clearMaxDrawHeight() self.altoMaximo = nil end
function ISCollapsableWindow:close() self.visible, self.cerrada = false, true end
function ISCollapsableWindow:titleBarHeight() return 19 end
function ISCollapsableWindow:resizeWidgetHeight() return 14 end
ISButton = Base:derive("ISButton")
function ISButton:new(x, y, w, h, texto, destino, fn) local o = Base.new(self, x, y, w, h) o.titulo, o.pulsarlo = texto, function() fn(destino) end return o end
ISContextMenu = { getNew = function() return J.menu() end }
-- marcada: si lleva el icono de lo que está puesto.
function J.menu() return { opciones = {}, removeOptionByName = function(m, n) for i, o in ipairs(m.opciones) do if o.nombre == n then table.remove(m.opciones, i) return end end end, addOption = function(m, n, d, f) local o = setmetatable({ nombre = n, elegir = function() f(d) end }, { __index = function(o, k) if k == "marcada" then return string.find(o.iconTexture.ruta, "/marcada", 1, true) ~= nil end end }) m.opciones[#m.opciones + 1] = o return o end, addSubMenu = function(_, o, sub) o.sub = sub end } end
NI_SquareButton = ISButton:derive("NI_SquareButton")
function NI_SquareButton:new(x, y, s) return Base.new(self, x, y, s, s) end
function NI_SquareButton:setActive(v) self.isActive = v end
function NI_SquareButton:setActiveColor() end
ISTextEntryBox = Base:derive("ISTextEntryBox")
function ISTextEntryBox:new(s, ...) local o = Base.new(self, ...) o.escrito = s return o end
function ISTextEntryBox:setPlaceholderText() end
function ISTextEntryBox:setText(s) self.escrito = s end
function ISTextEntryBox:setClearButton() end
function ISTextEntryBox:getInternalText() assert(self.java) return self.escrito end
function ISTextEntryBox:isFocused() return self.foco == true end
function ISTextEntryBox:unfocus() self.foco = false end
function ISTextEntryBox:prerender() self:drawRect(0, 0, self.width, self.height, 1, 0.04, 0.04, 0.04) end
ISModalRichText = { new = function(_, x, y, w, h, texto) J.modal = texto local v = Base.new(Base, x, y, w, h) function v:destroy() self.visible = false end return v end }
ISWorldMap = Base:derive("ISWorldMap")
function ISWorldMap:render() end
function ISWorldMap:close() self.visible = false end
function ISWorldMap:onRightMouseUp() return false end
function ISWorldMap:getMouseX() return J.sobreMapa and J.sobreMapa[1] or 0 end
function ISWorldMap:getMouseY() return J.sobreMapa and J.sobreMapa[2] or 0 end
function ISWorldMap.IsAllowed() return J.sinMapa ~= true end
function ISWorldMap.ShowWorldMap(_, x, y, aumento) J.mapaEn = { x, y, aumento } end
ISMiniMapOuter = Base:derive("ISMiniMapOuter")
function ISMiniMapOuter:render() end
ISContextMenu.get = function() J.menuMapa = J.menu() return J.menuMapa end
LOSMapPick = ISPanel:derive("LOSMapPick")
function LOSMapPick:new(_, id) local o = Base.new(self, 0, 0, 800, 600) o.id, o.hour = id, 19 return o end
function LOSMapPick:recount() end
-- Como en LOS: el botón lleva la función de la clase original.
function LOSMapPick:onSend() J.llamadas[#J.llamadas + 1] = { "envioDeLOS" } end
function LOSMapPick:createChildren() self.bSend = { onclick = LOSMapPick.onSend } end
LOSDrivePick = ISPanel:derive("LOSDrivePick")
function LOSDrivePick:new(_, id)
    local o = Base.new(self, 0, 0, 800, 600)
    o.id, o.car, LastOnesStanding.DriveMenu.car = id, LastOnesStanding.DriveMenu.car, nil
    return o
end
function LOSDrivePick:onGo() J.llamadas[#J.llamadas + 1] = { "conduceLOS" } end
function LOSDrivePick:createChildren() self.bGo = { onclick = LOSDrivePick.onGo, setEnable = function(b, si) b.activo = si end } end
function LOSDrivePick:onMouseUp(x, y)
    self.spot, self.way, self.warn = { x = x, y = y }, nil, nil
    self.job = LastOnesStanding.Roads.plan(0, 0, x, y, { own = self.car })
    self.bGo:setEnable(true)
    return true
end
function LOSDrivePick:prerender()
    if self.job then self.way, self.job = { points = J.camino or { { x = 0, y = 0 }, { x = self.spot.x, y = self.spot.y } }, length = 1, openCells = 0 }, nil end
end
function LOSMapPick:closeMap() self.cerrado = true end
LOSDrivePick.closeMap = LOSMapPick.closeMap
ISLayoutManager = { RegisterWindow = function() end }
NeatTool = { truncateText = function(s, w) assert(type(s) == "string") return #s * 8 <= w and s or string.sub(s, 1, math.max(0, math.floor(w / 8))) end }
UIManager = { getMillisSinceLastRender = function() return 33 end }
PZAPI = { ModOptions = { create = function() return {
    addDescription = function() end,
    addKeyBind = function(_, _, _, k) return { getValue = function() return k end } end,
} end } }

-- Lista propia si NeatUI no está instalado (GitHub Actions).
function J.listaSimple()
    NIVirtualScrollView = Base:derive("NIVirtualScrollView")
    local V = NIVirtualScrollView
    function V:new(...) local o = Base.new(self, ...) o.itemPool, o.dataSource, o.poolSize = {}, {}, 0 return o end
    function V:setPoolSize(n) self.poolSize = n if self.crear then self:setOnCreateItem(self.crear) end end
    function V:setConfig(h, p) self.itemHeight, self.padding = h, p end
    function V:setOnCreateItem(f)
        self.crear = f
        for _, i in ipairs(self.itemPool) do self:removeChild(i) end
        self.itemPool = {}
        for i = 1, self.poolSize do
            local e = f(i)
            e:initialise()
            e:setVisible(false)
            self:addChild(e)
            self.itemPool[i] = e
        end
    end
    function V:setOnUpdateItem(f) self.poner = f end
    function V:setDataSource(d)
        self.dataSource = d
        for i, e in ipairs(self.itemPool) do
            e:setVisible(d[i] ~= nil)
            if d[i] then self.poner(e, d[i]) e:setY(self.padding + (i - 1) * (self.itemHeight + self.padding)) end
        end
    end
    function V:setYScroll() end
    function V:prerender() self:setStencilRect() end
    function V:render() self:clearStencilRect() end
end

function J.pintar(e)
    if not e.visible then return end
    if e.prerender then e:prerender() end
    for _, c in ipairs(e.children or {}) do J.pintar(c) end
    if e.render then e:render() end
end

--- Deja solo lo que ofrece el Lua del juego (stdlib.lua y las clases de Kahlua de projectzomboid.jar).
function J.soloKahlua()
    local hay = {
        math = "pi huge abs acos asin atan atan2 ceil cos cosh deg exp floor fmod frexp ldexp log log10 modf pow rad sin sinh sqrt tan tanh max min",
        string = "sub char byte lower upper reverse format find match gsub len rep gmatch",
        table = "concat insert remove sort",
        os = "time date difftime",
    }
    for nombre, lista in pairs(hay) do
        local t = {}
        for k in string.gmatch(lista, "%w+") do t[k] = _G[nombre][k] end
        hay[nombre] = t
    end
    for nombre, t in pairs(hay) do _G[nombre] = t end
    for _, k in ipairs({ "next", "io", "debug", "package", "module", "xpcall", "load", "loadfile", "loadstring", "dofile", "gcinfo", "newproxy", "jit", "bit" }) do _G[k] = nil end
end

return J
