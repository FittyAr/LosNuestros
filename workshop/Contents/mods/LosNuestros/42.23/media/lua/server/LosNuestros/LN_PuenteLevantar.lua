-- Adaptador, parte de levantar: una pieza de un plano con las reglas del juego (ISBuildIsoEntity), y si ya está hecha,
-- se puede hacer o hay algo en medio. Qué piezas son lo dice LN_Planos.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local POSTE = "walls_exterior_wooden_01_27"
local ARMAZON = { woodenwallframe = true, metalwallframe = true }

-- Lo que hay en un borde: "hoja" (puerta o ventana), "vano" (hueco de puerta), "marco" (armazón), "pared" o nil.
local function borde(sq, norte)
    if sq:getDoorOrWindow(norte) or sq:getGarageDoor(norte) then return "hoja" end
    local cosas, hay = sq:getSpecialObjects(), nil
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        if instanceof(o, "IsoThumpable") and o:getNorth() == norte then
            if o:getName() and ARMAZON[string.lower(o:getName())] then return "marco" end
            if o:isDoor() then return "hoja" end
            hay = o:isDoorFrame() and "vano" or (o:isWindow() or o:isHoppable()) and "pared" or hay
        end
    end
    if hay then return hay end
    local o = sq:getWall(norte) or sq:getHoppable(norte)
    if not o then return nil end
    local s = o:getSprite()
    return s and s:getProperties():has(norte and IsoFlagType.DoorWallN or IsoFlagType.DoorWallW) and "vano" or "pared"
end

-- Si ahí hay una pared más basta que la que se pide: el juego deja ponerle la buena encima.
local function mejorable(sq, norte, que)
    local cosas = sq:getSpecialObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        if instanceof(o, "IsoThumpable") and o:getNorth() == norte and o:getName() then
            for _, peor in ipairs(LN.Planos.peores(que)) do if string.lower(o:getName()) == string.lower(peor) then return true end end
        end
    end
    return false
end

local MIRA = {}

function MIRA.suelo(p, sq)
    if not sq then return "falta" end
    if sq:HasStairsBelow() then return "hecha" end
    if p.z > 0 then return sq:getFloor() and "hecha" or "falta" end
    if not sq:hasNaturalFloor() then return "hecha" end
    return sq:HasTree() and "estorba" or "falta"
end
MIRA.techo = MIRA.suelo

-- hecho: con qué se da por terminada; antes: lo que tiene que haber.
local function enBorde(hecho, antes)
    return function(p, sq)
        -- Arriba, la casilla de fuera no existe hasta que se levanta algo en ella.
        if not sq then return p.z > 0 and not antes and "falta" or "espera" end
        local hay = borde(sq, p.lado == 2)
        if hay and hecho[hay] then return "hecha" end
        if antes and hay ~= antes then return "espera" end
        if hay and hay ~= antes then return "estorba" end
        return sq:isVehicleIntersecting() and "estorba" or "falta"
    end
end
MIRA.marco = enBorde({ marco = true, pared = true, vano = true, hoja = true })
local nueva = enBorde({ pared = true, vano = true, hoja = true }, "marco")
function MIRA.pared(p, sq) return sq and mejorable(sq, p.lado == 2, p.que) and "falta" or nueva(p, sq) end
MIRA.muro = enBorde({ pared = true, vano = true, hoja = true }) -- De troncos, piedra o ladrillo: no lleva armazón.
MIRA.vano = enBorde({ pared = true, vano = true, hoja = true })
MIRA.puerta = enBorde({ pared = true, hoja = true }, "vano")
MIRA.valla = enBorde({ marco = true, pared = true, vano = true, hoja = true })
MIRA.porton = enBorde({ pared = true, hoja = true, vano = true })

function MIRA.mueble(p)
    for _, c in ipairs(Puente.ocupa(p.que, p.lado)) do
        local sq = getCell():getGridSquare(p.x + c.x, p.y + c.y, p.z + c.z)
        if not sq or p.z > 0 and not sq:getFloor() then return "espera" end
        if not sq:isFree(false) then return "estorba" end
    end
    return "falta"
end

-- Un poste va en la esquina de una casilla y no estorba a nada: solo se sabe que está por su dibujo.
function MIRA.poste(p, sq)
    if not sq then return "espera" end
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do if cosas:get(i):getSpriteName() == POSTE then return "hecha" end end
    return sq:isVehicleIntersecting() and "estorba" or "falta"
end

function MIRA.escalera(p, sq)
    if not sq then return "espera" end
    if sq:HasStairs() then return "hecha" end
    for _, c in ipairs(Puente.ocupa(p.que, p.lado)) do
        local encima = getCell():getGridSquare(p.x + c.x, p.y + c.y, p.z + 1)
        if encima and encima:getFloor() then return "pisoArriba" end
    end
    return MIRA.mueble(p)
end

--- "hecha", "falta" (se puede hacer), "espera" (va antes otra) o el motivo por el que no se puede.
function Puente.estadoPieza(p)
    if p.z > 0 and not getCell():getGridSquare(p.x, p.y, 0) then return "lejos" end
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq and p.z == 0 then return "lejos" end
    return MIRA[p.clase](p, sq)
end

-- El juego no deja empezar un piso en el aire: la primera baldosa se apoya en la pared de debajo.
local function apoyar(sq, que)
    local cara = SpriteConfigManager.GetObjectInfo(que):getFace(1)
    sq:addFloor(cara:getTileInfo(0, 0, 0):getSpriteName())
    sq:EnsureSurroundNotNull()
    sq:RecalcAllWithNeighbours(true)
    getCell():checkHaveRoof(sq:getX(), sq:getY())
    DesignationZoneAnimal.addNewRoof(sq:getX(), sq:getY(), sq:getZ())
    for z = sq:getZ() - 1, 0, -1 do
        local debajo = getCell():getGridSquare(sq:getX(), sq:getY(), z)
        if debajo then debajo:RecalcAllWithNeighbours(true) end
    end
end

-- Lo que hay en unas casillas: { [objeto] = su dibujo }.
local function foto(casillas)
    local t = {}
    for _, sq in ipairs(casillas) do
        local cosas = sq:getObjects()
        for i = 0, cosas:size() - 1 do t[cosas:get(i)] = cosas:get(i):getSpriteName() or "" end
    end
    return t
end

local function cambio(antes, casillas)
    for o, dibujo in pairs(foto(casillas)) do if antes[o] ~= dibujo then return true end end
    return false
end

local function construir(npc, p, materiales)
    local info, inv, dados = SpriteConfigManager.GetObjectInfo(p.que), npc:getInventory(), {}
    local de = ArrayList.new()
    de:add(inv)
    local b = ISBuildIsoEntity:new(npc, info, p.lado or 1, de, nil)
    los().quietBuild(b, npc)
    b.player = 0
    b:getFace()
    b:getSprite()
    b:ensureSquaresExist(p.x, p.y, p.z)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return false, "lejos" end
    if p.z > 0 and (p.clase == "suelo" or p.clase == "techo") and not sq:connectedWithFloor() then
        apoyar(sq, p.que)
        return true
    end
    if not b:isValid(sq) then return false, "estorba" end
    -- El juego gasta lo que lleve encima: se le da justo lo que hay en la obra y se retira lo que sobre.
    for _, m in ipairs(materiales) do for _ = 1, m[1] ~= "Base.Hammer" and m[2] or 0 do dados[#dados + 1] = inv:AddItem(m[1]) end end
    local habia, libre = sq:getObjects():size(), p.clase == "libre"
    local sobras = libre or LN.Planos.conUtiles(p.que)
    local casillas = libre and b:getOccupiedTiles(sq) or {}
    local antes, llevaba = foto(casillas), {}
    for i = 0, sobras and inv:getItems():size() - 1 or -1 do llevaba[inv:getItems():get(i)] = true end
    LN.intentar("Construir", function()
        local logica = b.buildPanelLogic
        logica:setManualSelectInputs(false)
        logica:updateFloorContainer()
        if not logica:canPerformCurrentRecipe() then return end
        logica:startCraftAction(nil)
        b:create(p.x, p.y, p.z, b.north == true, nil)
        b:onActionComplete()
    end)
    for _, it in ipairs(dados) do if it and inv:contains(it) then inv:Remove(it) end end
    if sobras then
        -- Lo que quede de la obra, como un balde vacío, va al almacén.
        for i = 0, inv:getItems():size() - 1 do
            local it = inv:getItems():get(i)
            if not llevaba[it] then it:getModData().LOS_Haul = true end
        end
    end
    if libre then
        if cambio(antes, casillas) then return true end
        return false, "receta"
    end
    -- El juego no dice si lo puso: se mira.
    if p.clase == "mueble" and sq:getObjects():size() > habia or p.clase ~= "mueble" and Puente.estadoPieza(p) == "hecha" then return true end
    return false, "receta"
end

--- Levanta una pieza de un plano. materiales: { { tipo, cuántos } }. Devuelve si pudo y, si no, el motivo.
function Puente.levantar(npc, p, materiales)
    local ok, si, por = LN.intentar("Levantar", construir, npc, p, materiales)
    if ok and si then return true end
    LN.info("Obra %s en %d,%d,%d: %s", p.que, p.x, p.y, p.z, tostring(por))
    return false, por or "estorba"
end

--- Marca un corral terminado como zona de animales, si no lo era ya.
function Puente.zonaAnimal(nombre, x, y, z, ancho, alto)
    if DesignationZoneAnimal.getZone(x + 1, y + 1, z) then return false end
    DesignationZoneAnimal.new(nombre, x, y, z, x + ancho, y + alto, true)
    return true
end

return Puente
