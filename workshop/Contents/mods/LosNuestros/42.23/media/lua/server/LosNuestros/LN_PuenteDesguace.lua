-- Adaptador, parte del desguace: tu personaje corta con soplete un vehículo entero o el elevador de un taller. Es la misma
-- acción con la que el juego corta los vehículos quemados (ISRemoveBurntVehicle): mismos requisitos, tiempo, materiales y
-- experiencia. Aquí solo cambia a qué se aplica.

require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente
local USOS = 10      -- Los que gasta la acción del juego.
local BORDE = 0.9    -- Lo que se reparte por la casilla lo que cae al suelo.

local function esMascara(it) return it:hasTag(ItemTag.WELDING_MASK) or it:getType() == "WeldingMask" end
local function esSoplete(it) return it ~= nil and (it:hasTag(ItemTag.BLOW_TORCH) or it:getType() == "BlowTorch") end
local function valeSoplete(it) return esSoplete(it) and it:getCurrentUses() >= USOS end

-- Vehículos -----------------------------------------------------------------------------------------------

local function porId(id) return Puente.buscarCoche(function(v) return v:getId() == id end) end

-- Quemados y chocados son del juego.
local function entero(v)
    local nombre = v:getScript():getName()
    return not string.find(nombre, "Burnt", 1, true) and not string.find(nombre, "Smashed", 1, true)
end

local function impide(v)
    if v:isEngineRunning() then return "motorEnMarcha" end
    if v:getVehicleTowing() then return "remolca" end
    if v:getVehicleTowedBy() then return "remolcado" end
    for a = 0, v:getMaxPassengers() - 1 do if v:getCharacter(a) then return "genteDentro" end end
    return nil
end

local function alSuelo(sq, it) sq:AddWorldInventoryItem(it, ZombRandFloat(0, BORDE), ZombRandFloat(0, BORDE), 0) end

-- Lo que hay en el maletero, la guantera y los asientos no se pierde con el vehículo.
local function vaciar(v)
    local sq = v:getSquare()
    for i = 0, v:getPartCount() - 1 do
        local c = v:getPartByIndex(i):getItemContainer()
        local cosas, t = c and c:getItems(), {}
        for k = 0, cosas and cosas:size() - 1 or -1 do t[#t + 1] = cosas:get(k) end
        for _, it in ipairs(t) do
            c:Remove(it)
            alSuelo(sq, it)
        end
    end
end

-- El elevador ---------------------------------------------------------------------------------------------
-- Ocupa tres casillas seguidas, cada una con una pieza de pie y otra pegada al suelo. Hay un juego de piezas por orientación.

local PIEZA = {}
for i = 0, 5 do PIEZA["location_business_machinery_01_" .. i], PIEZA["location_business_machinery_01_" .. i + 8] = { i, 1 }, { i, 2 } end
local LADOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- fn(pieza, objeto, n): n es su puesto entre lo pegado al suelo, o nil si es un objeto entero. De la última a la primera.
local function cadaPieza(sq, fn)
    local cosas = sq:getObjects()
    for i = cosas:size() - 1, 0, -1 do
        local o = cosas:get(i)
        local pegadas = o:getAttachedAnimSprite()
        for n = pegadas and pegadas:size() - 1 or -1, 0, -1 do
            local p = PIEZA[pegadas:get(n):getName() or ""]
            if p then fn(p, o, n) end
        end
        local p = PIEZA[o:getSpriteName() or ""]
        if p then fn(p, o, nil) end
    end
end

-- Las casillas del elevador que pasa por aquí, o nil. Ninguna pieza sale dos veces: así no se lleva el de al lado.
local function elevadorEn(x, y, z)
    local casillas, tiene, lado, vista = {}, {}, nil, {}
    local function mirar(cx, cy)
        local k = cx .. "," .. cy
        local sq = not vista[k] and getCell():getGridSquare(cx, cy, z)
        vista[k] = true
        if not sq then return end
        local suyas = {}
        cadaPieza(sq, function(p) if (lado or p[2]) == p[2] and not tiene[p[1]] then suyas[#suyas + 1], lado = p[1], p[2] end end)
        if #suyas == 0 then return end
        for _, n in ipairs(suyas) do tiene[n] = true end
        casillas[#casillas + 1] = sq
        for _, l in ipairs(LADOS) do mirar(cx + l[1], cy + l[2]) end
    end
    mirar(x, y)
    return #casillas > 0 and casillas or nil
end

local function quitarElevador(casillas)
    for _, sq in ipairs(casillas) do
        cadaPieza(sq, function(_, o, n)
            if n then o:RemoveAttachedAnim(n) else sq:transmitRemoveItemFromSquare(o) end
        end)
        sq:RecalcProperties()
        sq:RecalcAllWithNeighbours(true)
    end
end

-- La acción -----------------------------------------------------------------------------------------------

local Cortar = nil
local function accion(jugador, d)
    if not Cortar then
        Cortar = ISRemoveBurntVehicle:derive("LN_Cortar")
        function Cortar:isValid() return valeSoplete(self.character:getPrimaryHandItem()) and not self.vehicle:isRemovedFromWorld() and not self.d.impide() end
        function Cortar:update()
            self.character:faceThisObject(self.d.mira)
            self.item:setJobDelta(self:getJobDelta())
            self.item:setJobType(self.d.texto)
            if self.sound ~= 0 and not self.character:getEmitter():isPlaying(self.sound) then self.sound = self.character:playSound("BlowTorch") end
            self.character:setMetabolicTarget(Metabolics.HeavyWork)
        end
        function Cortar:complete()
            if not self:isValid() then return false end
            self.d.antes()
            return ISRemoveBurntVehicle.complete(self)
        end
    end
    local a = ISBaseTimedAction.new(Cortar, jugador)
    a.vehicle, a.d, a.stopOnWalk, a.stopOnRun = d.coche, d, false, false
    a.maxTime = a:getDuration()
    return a
end

-- Lo que pide la acción del juego a un vehículo, para el elevador.
local function comoCoche(casillas, sq)
    local quitado = false
    return {
        getSquare = function() return sq end,
        isRemovedFromWorld = function() return quitado end,
        permanentlyRemove = function()
            quitado = true
            quitarElevador(casillas)
        end,
    }
end

-- A qué se refiere: { coche, mira, sq, nombre, motivo, texto, impide, antes }, o nil.
local function blanco(d, marcado)
    if d.id then
        local v = porId(d.id)
        if not v or not entero(v) then return nil end
        return {
            coche = v, mira = v, sq = v:getSquare(), nombre = Puente.nombreCoche(v), motivo = impide(v), marcado = marcado(Puente.claveCoche(v)),
            texto = LN.T("Desguace_Coche"), impide = function() return impide(v) end, antes = function() vaciar(v) end,
        }
    end
    local casillas = elevadorEn(d.x, d.y, d.z)
    if not casillas then return nil end
    local sq, mira = casillas[1], nil
    cadaPieza(sq, function(_, o) mira = o end)
    return { coche = comoCoche(casillas, sq), mira = mira, sq = sq, texto = LN.T("Desguace_Elevador"), impide = function() return nil end, antes = function() end }
end

--- Lo que necesita el menú, o nil si ahí no hay nada que cortar. d: { id } de un vehículo o { x, y, z }.
function Puente.menuDesguace(d, jugador, marcado)
    local b = blanco(d, marcado)
    if not b then return nil end
    local inv, usos = jugador:getInventory(), 0
    local soplete = inv:getBestEvalRecurse(esSoplete, function(a, c) return a:getCurrentUses() - c:getCurrentUses() end)
    if soplete then usos = soplete:getCurrentUses() end
    return { nombre = b.nombre, motivo = b.motivo, marcado = b.marcado, usos = usos, mascara = inv:containsEvalRecurse(esMascara) }
end

--- Tu personaje va, se pone la máscara y corta. Devuelve si pudo y, si no, por qué.
function Puente.desguazar(d, jugador, marcado)
    local b, que = blanco(d, marcado), Puente.menuDesguace(d, jugador, marcado)
    if not b then return false, d.id and "sinCoche" or "noDisponible" end
    if b.motivo then return false, b.motivo end
    if b.marcado and not d.seguro then return false, "cocheMarcado" end
    if not que.mascara or que.usos < USOS then return false, "sinSoplete" end
    if not luautils.walkAdj(jugador, b.sq) then return false, "sinCamino" end
    ISWorldObjectContextMenu.equip(jugador, jugador:getPrimaryHandItem(), valeSoplete, true)
    ISInventoryPaneContextMenu.wearItem(jugador:getInventory():getFirstEvalRecurse(esMascara), jugador:getPlayerNum())
    ISTimedActionQueue.add(accion(jugador, b))
    return true
end
