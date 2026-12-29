-- Adaptador, parte de los carros: que un integrante lleve uno en las manos y guarde en él lo que encuentra.
-- Los carros los pone el mod LosNuestrosCarros (tabla LNC), que a su vez usa Unified Carts. LOS no sabe nada de
-- carros: para él son un bolso más, y el arma está guardada (LOS_Holstered), como cuando pasea tranquilo.
--
-- Una sola regla sostiene lo demás: el carro va en ambas manos o en el suelo. Si algo le ocupa una mano (sacar el
-- arma, una herramienta), se deja allí mismo; cuando vuelve la calma, quien lo tenía asignado regresa por él.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local ETIQUETA = "lnCarro"
local PESO = 0.8                 -- Por encima de seguirte o registrar; por debajo de curarse y de lo que le pidas en persona.
local BUSCAR, VOLVER = 25, 30    -- Casillas a las que se busca uno libre, y desde las que se vuelve por el suyo.
local CUIDAR_MS, OTRA_MS = 3000, 60000
local INTENTOS, CAIDAS, CAIDAS_MS, REPOSO_MS = 3, 5, 180000, 300000
local EN_CASA_MS = 180000        -- Lo que espera con el carro lleno en la base a que lo guarde todo.
local APROVECHA = 0.6            -- Parte de lo que cabe en el carro que se suma a lo que LOS le deja juntar.

-- Órdenes con las que tiene sentido llevarlo. Con «chores», solo si está fuera de la base.
local LLEVA = { follow = true, scavenge = true, expedition = true, house = true }

local quien = nil -- { de(id), perdido(id), guardado(id) }: lo pone LN_Carros.

function Puente.hayCarros() return LNC ~= nil and LNC.listo() and Puente.tiene("carros") end

local function cuerpo(id)
    local npc = los().Bodies and los().Bodies.byId[id]
    return npc and not npc:isDead() and npc or nil
end

function Puente.integranteEnBase(id)
    local npc = cuerpo(id)
    return npc ~= nil and los().Auto.hasBase() and los().Auto.isNearBase(npc:getX(), npc:getY(), 0) == true
end

local function duenoDe(item) return item:hasModData() and item:getModData().lnCarro or nil end

--- Aparta el carro libre más cercano y dice dónde está, o nil. asignado(id): si esa persona aún tiene uno.
function Puente.apartarCarro(id, asignado)
    local npc = Puente.hayCarros() and cuerpo(id)
    if not npc then return nil end
    local suyo = LNC.enManos(npc)
    if suyo and LNC.sirve(suyo) then
        suyo:getModData().lnCarro = id
        return { x = math.floor(npc:getX()), y = math.floor(npc:getY()), z = math.floor(npc:getZ()) }
    end
    local o = LNC.buscar(npc:getX(), npc:getY(), npc:getZ(), BUSCAR, function(item)
        local dueno = duenoDe(item)
        return LNC.sirve(item) and (dueno == nil or dueno == id or not asignado(dueno))
    end)
    if not o then return nil end
    o:getItem():getModData().lnCarro = id
    local sq = o:getSquare()
    return { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
end

-- En las manos y en el suelo ---------------------------------------------------------------------------

-- El que lleva encima, aunque no lo tenga en las manos.
local function encima(npc)
    local cosas = npc:getInventory():getItems()
    for i = 0, cosas:size() - 1 do if LNC.esCarro(cosas:get(i)) then return cosas:get(i) end end
    return nil
end

local function dejarEnElSuelo(id, npc, carro)
    if not LNC.soltar(npc, carro) then return false end
    local a = quien and quien.de(id)
    if a and duenoDe(carro) == id then a.x, a.y, a.z = math.floor(npc:getX()), math.floor(npc:getY()), math.floor(npc:getZ()) end
    return true
end

--- Suelta el carro que lleve. olvidar: además deja de ser suyo.
function Puente.soltarCarro(id, olvidar)
    local npc = cuerpo(id)
    if not npc or not Puente.hayCarros() then return false end
    local carro = LNC.enManos(npc)
    if not carro then return false end
    if olvidar then carro:getModData().lnCarro = nil end
    return dejarEnElSuelo(id, npc, carro)
end

--- { dentro, cabe } del carro que lleva en las manos, o nil.
function Puente.carroDe(id)
    local npc = Puente.hayCarros() and cuerpo(id)
    local carro = npc and LNC.enManos(npc)
    if not carro then return nil end
    local dentro, cabe = LNC.carga(carro)
    return { dentro = math.floor(dentro + 0.5), cabe = cabe }
end

-- El objeto del suelo que es su carro. false: su sitio está cargado y ya no está allí.
local function elSuyo(id, a)
    local o = LNC.buscar(a.x + 0.5, a.y + 0.5, a.z or 0, 6, function(item) return duenoDe(item) == id end)
    if o then return o end
    if getCell():getGridSquare(a.x, a.y, a.z or 0) then return false end
    return nil
end

-- Lo que cada uno decide -------------------------------------------------------------------------------

local function orden(c) return los().Orders.of(c.rec).kind end

local function toca(c)
    local L, kind = los(), orden(c)
    if kind ~= "chores" then return LLEVA[kind] == true end
    return not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0)
end

local function traspasar(npc, carro)
    local dentro = carro:getItemContainer()
    for _, it in ipairs(los().Scavenge.haulItems(npc)) do
        local de = it:getContainer()
        if de and de ~= dentro and not npc:isEquipped(it) and not LNC.esCarro(it) and dentro:hasRoomFor(npc, it) then
            ISTransferAction:transferItem(npc, it, de, dentro, nil)
        end
    end
end

-- Mientras lo lleva: pasa al carro lo que recoge, lo mantiene al día y lo deja al llegar a casa.
local function cuidar(c, a, carro)
    local npc, br, now = c.npc, c.br, c.now
    if now < (br.lnCuidar or 0) then return end
    br.lnCuidar = now + CUIDAR_MS
    a.x, a.y, a.z = math.floor(npc:getX()), math.floor(npc:getY()), math.floor(npc:getZ())
    if toca(c) then
        br.lnEnCasa = nil
        traspasar(npc, carro)
    else
        br.lnEnCasa = br.lnEnCasa or now
        local lleno = orden(c) == "chores" and los().Scavenge.haulWeight(npc) > 0
        if not lleno or now - br.lnEnCasa > EN_CASA_MS then
            br.lnEnCasa = nil
            if dejarEnElSuelo(c.id, npc, carro) and not lleno then quien.guardado(c.id) end
            return
        end
    end
    local peso = LNC.carga(carro)
    if br.lnPeso ~= peso then
        br.lnPeso = peso
        LNC.refrescar(carro)
    end
end

-- Si se le cae una y otra vez (una ventana en el camino, algo que le ocupa las manos), descansa un rato de él.
local function anotarCaida(br, now)
    local t = br.lnCaidas
    if not t or now - t.desde > CAIDAS_MS then t = { n = 0, desde = now } end
    t.n = t.n + 1
    br.lnCaidas = t
    if t.n >= CAIDAS then br.lnCaidas, br.lnCarroNo = nil, now + REPOSO_MS end
end

local function mismoLado(npc, sq)
    local aqui = npc:getCurrentSquare()
    return aqui ~= nil and sq ~= nil and aqui:getBuilding() == sq:getBuilding()
end

-- El peso de ir por el carro ahora, o nil. Corre en cada pensamiento: sin carro asignado termina enseguida.
local function quiere(c)
    if c.role ~= "companion" or not c.rec then return nil end
    local a, npc, br, now, L = quien.de(c.id), c.npc, c.br, c.now, los()
    local carro = LNC.enManos(npc)
    if npc:getVehicle() or not (a or carro) then return nil end
    if not a then
        -- Se lo quitaron mientras no podia soltarlo, dentro de un vehiculo por ejemplo.
        LNC.soltar(npc, carro)
        return nil
    end
    if carro then
        cuidar(c, a, carro)
        return nil
    end
    if now < (br.lnMirar or 0) and not br.lnCarroVa then return nil end
    br.lnMirar = now + 500
    carro = encima(npc)
    if carro then
        -- Acaba de aparecer, bajó de un vehículo o tomó otra cosa.
        dejarEnElSuelo(c.id, npc, carro)
        anotarCaida(br, now)
        return nil
    end
    if now < (br.lnCarroNo or 0) or not L.Brain.calm(br, now) or br.toolPrevWeapon or br.asleep or not toca(c) then return nil end
    if c.cur and c.cur.Type ~= "LOSWalkTo" then return nil end
    if IsoUtils.DistanceTo(npc:getX(), npc:getY(), a.x + 0.5, a.y + 0.5) > VOLVER then return nil end
    local o = elSuyo(c.id, a)
    if o == false then
        quien.perdido(c.id)
        return nil
    end
    if not o or not mismoLado(npc, o:getSquare()) then return nil end
    c.lnObjeto = o
    return PESO
end

local function abandonar(br, now)
    br.lnCarroVa, br.lnCarroNo = nil, now + OTRA_MS
    return false
end

local function ir(c)
    local L, npc, br, now, o = los(), c.npc, c.br, c.now, c.lnObjeto
    if not o then return false end
    local ctx = L.Brain.ctx
    if LNC.alcanza(npc, o) then
        ISTimedActionQueue.clear(npc)
        c.cur, br.lnCarroVa = nil, nil
        local w = npc:getPrimaryHandItem()
        if w and instanceof(w, "HandWeapon") then L.Looks.putAway(npc, br, w) end
        local carro = LNC.tomar(npc, o)
        if not carro then return abandonar(br, now) end
        LNC.refrescar(carro)
        br.lnPeso, br.lnCuidar = nil, now + CUIDAR_MS
        return true
    end
    local va = br.lnCarroVa
    if va and c.cur and c.cur.tag == ETIQUETA then return true end
    if ctx.standUp(npc, br, ETIQUETA) then return true end
    local sitio = L.Scavenge.standingSquare(npc, o:getSquare())
    va = va or { n = 0 }
    va.n = va.n + 1
    if not sitio or va.n > INTENTOS then return abandonar(br, now) end
    br.lnCarroVa = va
    ctx.setState(br, c.role, now, "idle", "(to its cart)")
    ctx.orderMove(npc, sitio, false, ETIQUETA)
    return true
end

-- Ante el peligro se suelta antes de nada: con las manos ocupadas no se pelea ni se corre.
local function anteElPeligro(c)
    if c.target and LNC.enManos(c.npc) then dejarEnElSuelo(c.id, c.npc, LNC.enManos(c.npc)) end
    return false
end

-- Lo que se cambia en LOS --------------------------------------------------------------------------------

--- q: { de(id), perdido(id), guardado(id) }. Se llama una vez por partida; las envolturas, solo la primera.
function Puente.vigilarCarros(q)
    quien = q
    local L = los()
    if not Puente.hayCarros() or L.lnCarros then return end
    L.lnCarros = true
    local Sc, B, Mv = L.Scavenge, L.Bodies, L.Movers
    local bolsos, junta, equipar, apartado, tipo = Sc.bags, Sc.haulLoad, B.equip, Mv.claimed, L.Storage.typeOf
    -- El carro es un bolso más: LOS y Enhanced deciden con esta lista dónde guardar.
    Sc.bags = function(npc)
        local t = bolsos(npc)
        local carro = LNC.enManos(npc)
        if carro then t[#t + 1] = carro:getItemContainer() end
        return t
    end
    Sc.haulLoad = function(npc)
        local carro = LNC.enManos(npc)
        if not carro then return junta(npc) end
        local _, cabe = LNC.carga(carro)
        return junta(npc) + cabe * APROVECHA
    end
    B.equip = function(npc, item)
        local carro = LNC.enManos(npc)
        if carro and item ~= carro then LN.cada("Soltar el carro", dejarEnElSuelo, L.idOf(npc), npc, carro) end
        return equipar(npc, item)
    end
    -- Los que recogen la base no guardan los carros en un armario: LOS pregunta lo primero y Enhanced, lo segundo.
    Mv.claimed = function(it, ...) return LNC.esCarro(it) or apartado(it, ...) end
    L.Storage.typeOf = function(it, ...)
        if LNC.esCarro(it) then return nil end
        return tipo(it, ...)
    end

    -- Justo detras de la que elige a quien enfrentarse; asi no lo suelta por un zombi que va a dejar en paz.
    local peligro, sitio = L.Behaviours.of("danger"), 1
    for i, b in ipairs(peligro) do if b.name == "target" then sitio = i + 1 end end
    table.insert(peligro, sitio, { name = "lnSoltarCarro", layer = "danger", run = function(c)
        LN.cada("Soltar ante el peligro", anteElPeligro, c)
        return false
    end })
    L.Behaviours.add({
        name = ETIQUETA, layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Buscar su carro", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Ir por su carro", ir, c)
            return ok and si == true
        end,
    })
end

return Puente
