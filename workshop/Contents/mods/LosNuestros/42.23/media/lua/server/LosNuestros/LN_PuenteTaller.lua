-- Adaptador, parte del taller: los vehículos marcados para entrenar y dar repuestos. LOS ya monta en un vehículo las piezas
-- que encuentra en el almacén, así que aquí alguien las saca de los marcados y las deja guardadas; de ponerlas se ocupa su
-- mecánico, que con los marcados no gasta ni piezas ni tiempo. Con ellos también se ensaya mecánica en los ratos libres.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuenteFormacion"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local Taller = {}
Puente.Taller = Taller
local function los() return LastOnesStanding end

local PESO = 0.42                              -- Como la práctica: por debajo de cualquier trabajo.
local ESPERA, ESPERA_FALLO = 60000, 300000     -- Milisegundos entre intentos.
local PEDIDA = 1800000                         -- Lo que se espera a que el mecánico ponga una pieza antes de sacar otra igual.
local MARGEN = 12                              -- Casillas alrededor de la base.
local MALA, MEJORA = 40, 25                    -- Lo mismo que pide LOS para cambiar una pieza.
local ENSAYO = 1800                            -- Lo que dura un ensayo, en la medida del juego.

local esTaller, hay, quiereEnsayar, alEnsayar = function() return false end, function() return false end, function() return false end, function() end
local filtra, pedidas, Obrar = false, {}, nil

-- Piezas y herramientas -----------------------------------------------------------------------------

local function enBase(v) return Puente.cercaDeBase({ x = v:getX(), y = v:getY() }, MARGEN) end

local function entero(v)
    local n = v:getScript():getName()
    return not (string.find(n, "Burnt") or string.find(n, "Smashed") or v:isEngineRunning())
end

--- Los marcados que están en la base.
function Taller.coches()
    local t = {}
    if not hay() then return t end
    Puente.buscarCoche(function(v)
        if esTaller(Puente.claveCoche(v)) and enBase(v) then t[#t + 1] = v end
        return false
    end)
    return t
end

local function tiposDe(part)
    local t = part:getItemType()
    return t and not t:isEmpty() and part:getId() ~= "Radio" and t or nil
end

--- Si esa persona sabe quitar ("uninstall") o poner ("install") la pieza y nada lo impide, sin contar herramientas. Devuelve
-- lo que pide el juego; si lo que estorba es otra pieza montada encima, nil y esa pieza.
function Taller.permite(quien, v, part, que)
    local kv = part:getTable(que)
    if not kv then return nil end
    for _, id in ipairs(kv.requireInstalled and kv.requireInstalled:split(";") or {}) do
        local p = v:getPartById(id)
        if not p or not p:getInventoryItem() then return nil end
    end
    if que == "uninstall" and kv.requireEmpty then
        local c, plaza = part:getItemContainer(), part:getContainerSeatNumber()
        if part:getContainerContentAmount() > 0 or c and not c:isEmpty() or plaza ~= -1 and v:isSeatOccupied(plaza) then return nil end
    end
    if not (VehicleUtils.testPerks(quien, kv.skills) and VehicleUtils.testProfession(quien, kv.professions)
        and VehicleUtils.testRecipes(quien, kv.recipes) and VehicleUtils.testTraits(quien, kv.traits)) or VehicleUtils.RequiredKeyNotFound(part, quien) then return nil end
    local encima = kv.requireUninstalled and v:getPartById(kv.requireUninstalled)
    if encima and encima:getInventoryItem() then return nil, encima end
    return kv
end

--- Las herramientas que pide: { { clave, vale(it) } }. La pieza misma no cuenta como herramienta.
function Taller.herramientas(part, kv, t)
    t = t or {}
    local tipos = part:getItemType()
    for _, n in pairs(kv.items or {}) do
        if not (n.type and tipos and tipos:contains(n.type)) then
            local clave, tags, ya = tostring(n.type) .. tostring(n.tags), {}, false
            for _, x in ipairs(t) do ya = ya or x.clave == clave end
            for _, tag in ipairs(n.tags and n.tags:split(";") or {}) do tags[#tags + 1] = ItemTag.get(ResourceLocation.of(tag)) end
            if not ya then
                t[#t + 1] = { clave = clave, vale = function(it)
                    if it:getCondition() <= 0 then return false end
                    if n.type and it:getFullType() == n.type then return true end
                    for _, tag in ipairs(tags) do if it:hasTag(tag) then return true end end
                    return false
                end }
            end
        end
    end
    return t
end

function Taller.encima(quien, vale) return quien:getInventory():getFirstEvalRecurse(vale) end

--- Lo que se puede pasar de los marcados a otros vehículos de la base: { { v, parte, de, pieza, previa } }. previa: antes hay
-- que quitar esa otra pieza, que tapa la buena. solo: nada más que para ese vehículo.
function Taller.repuestos(quien, solo)
    local t, hay, vacio = {}, {}, true
    for _, de in ipairs(Taller.coches()) do
        for i = 0, entero(de) and de:getPartCount() - 1 or -1 do
            local p = de:getPartByIndex(i)
            local it = p:getInventoryItem()
            if it and tiposDe(p) and p:getCondition() >= MEJORA then
                local tipo = it:getFullType()
                hay[tipo], vacio = hay[tipo] or {}, false
                table.insert(hay[tipo], { de = de, pieza = p, estado = p:getCondition() })
            end
        end
    end
    if vacio then return t end
    local gastadas = {} -- Una pieza no vale para dos sitios.
    local function mejor(tipos, minimo)
        local r = nil
        for i = 0, tipos:size() - 1 do
            for _, o in ipairs(hay[tipos:get(i)] or {}) do
                if not gastadas[o.pieza] and o.estado >= minimo and (not r or o.estado > r.estado) then
                    local kv, tapa = Taller.permite(quien, o.de, o.pieza, "uninstall")
                    if kv then r = { de = o.de, pieza = o.pieza, estado = o.estado }
                    elseif tapa and Taller.permite(quien, o.de, tapa, "uninstall") then r = { de = o.de, pieza = o.pieza, estado = o.estado, previa = tapa } end
                end
            end
        end
        return r
    end
    Puente.buscarCoche(function(v)
        if solo and v ~= solo or not entero(v) or not enBase(v) or esTaller(Puente.claveCoche(v)) then return false end
        for i = 0, v:getPartCount() - 1 do
            local p = v:getPartByIndex(i)
            local tipos, puesta = tiposDe(p), p:getInventoryItem()
            if tipos and (not puesta or p:getCondition() < MALA) and (not puesta or Taller.permite(quien, v, p, "uninstall")) and Taller.permite(quien, v, p, "install") then
                local r = mejor(tipos, puesta and p:getCondition() + MEJORA or MEJORA)
                if r then
                    gastadas[r.pieza] = true
                    r.v, r.parte = v, p
                    t[#t + 1] = r
                end
            end
        end
        return false
    end)
    return t
end

-- Los supervivientes --------------------------------------------------------------------------------

-- Si en el almacén ya hay una que sirve, la pondrá el mecánico de LOS.
local function guardada(tipos, minimo)
    for _, e in ipairs(Puente.contenedoresBase()) do
        local cosas = e.c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if tipos:contains(it:getFullType()) and it:getCondition() >= minimo then return true end
        end
    end
    return false
end

local function pedida(r) return tostring(r.v:getId()) .. ":" .. r.parte:getId() end

local function aSacar(npc, ahora)
    for _, r in ipairs(Taller.repuestos(npc)) do
        if ahora >= (pedidas[pedida(r)] or 0) and not guardada(r.parte:getItemType(), r.parte:getInventoryItem() and r.parte:getCondition() + MEJORA or 1) then
            if not r.previa then pedidas[pedida(r)] = ahora + PEDIDA end
            return { v = r.de, part = r.previa or r.pieza, saca = true }
        end
    end
    return nil
end

-- Una pieza cualquiera que sepa quitar y volver a poner.
local function aEnsayar(npc)
    for _, v in ipairs(Taller.coches()) do
        local valen = {}
        for i = 0, entero(v) and v:getPartCount() - 1 or -1 do
            local p = v:getPartByIndex(i)
            if p:getInventoryItem() and tiposDe(p) and Taller.permite(npc, v, p, "uninstall") and p:getTable("install") then valen[#valen + 1] = p end
        end
        if #valen > 0 then return { v = v, part = valen[ZombRand(#valen) + 1] } end
    end
    return nil
end

local function accion(npc, job)
    if not Obrar then
        Obrar = ISBaseTimedAction:derive("LNTaller")
        function Obrar:isValid() return not self.job.v:isRemovedFromWorld() and self.job.part:getInventoryItem() ~= nil end
        function Obrar:update() self.character:faceThisObject(self.job.v) end
        function Obrar:start()
            local p = self.job.part
            self:setActionAnim((p:getWheelIndex() ~= -1 or string.find(p:getId(), "Brake")) and "VehicleWorkOnTire" or "VehicleWorkOnMid")
        end
        function Obrar:perform()
            self.job.hecho = true
            ISBaseTimedAction.perform(self)
        end
    end
    local a = ISBaseTimedAction.new(Obrar, npc)
    local tarda = tonumber(job.part:getTable("uninstall").time) or 50
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.job = job.saca and math.max(100, tarda * 2) or ENSAYO, true, true, "lnTaller", job
    return a
end

local function sitioDe(v, part)
    local c = v:getAreaCenter(part:getArea())
    return c and getCell():getGridSquare(math.floor(c:getX()), math.floor(c:getY()), math.floor(v:getZ())) or v:getSquare()
end

-- El paso siguiente: por la primera herramienta que le falte o, con todas, al vehículo.
local function seguir(npc, job)
    for _, n in ipairs(job.piden) do
        if not Taller.encima(npc, n.vale) then
            local de = Tareas.buscar(npc, n.vale)
            if not de or not Tareas.hacia(npc, job, "traer", de.sq) then return false end
            job.c, job.it = de.c, de.it
            return true
        end
    end
    return Tareas.hacia(npc, job, "coche", sitioDe(job.v, job.part), true)
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnTaller then return PESO end
    if c.cur or c.now < (br.lnTallerEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnTallerEn = c.now + ESPERA
    local hora = Puente.bloque(c.id) or "a"
    if br.asleep or hora ~= "a" and hora ~= "r" or L.isNight() or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) then return nil end
    if not LN.Config.valor("TallerRepuestos") and not quiereEnsayar(c.id) or #Taller.coches() == 0 then return nil end
    local job = LN.Config.valor("TallerRepuestos") and aSacar(c.npc, c.now) or quiereEnsayar(c.id) and aEnsayar(c.npc) or nil
    if not job then return nil end
    job.tomadas, job.piden = {}, Taller.herramientas(job.part, job.part:getTable("uninstall"))
    if not job.saca then Taller.herramientas(job.part, job.part:getTable("install"), job.piden) end
    if not seguir(c.npc, job) then
        br.lnTallerEn = c.now + ESPERA_FALLO
        return nil
    end
    br.lnTaller = job
    return PESO
end

-- Lo que tomó lo guarda LOS donde toque: el contenedor marcado para herramientas, si lo hay.
local function acabar(c, espera)
    for _, it in ipairs(c.br.lnTaller and c.br.lnTaller.tomadas or {}) do if c.npc:getInventory():contains(it) then it:getModData().LOS_Haul = true end end
    c.br.lnTaller, c.br.lnTallerEn = nil, c.now + espera
    return false
end

local function sacar(npc, job)
    local v, part, inv = job.v, job.part, npc:getInventory()
    local it, kv = part:getInventoryItem(), part:getTable("uninstall")
    it:setItemCapacity(part:getContainerContentAmount())
    part:setInventoryItem(nil)
    if inv:hasRoomFor(npc, it) then
        inv:AddItem(it)
        it:getModData().LOS_Haul = true
    else npc:getCurrentSquare():AddWorldInventoryItem(it, 0.5, 0.5, 0) end
    if kv.complete then VehicleUtils.callLua(kv.complete, v, part, it) end
    v:transmitPartItem(part)
    los().Skills.gain(npc, "Mechanics", 2)
end

local function trabajar(c)
    local job = c.br.lnTaller
    if c.cur then return c.cur.tag == "lnTaller" end
    if not job then return false end
    if job.puesta then
        if not job.hecho or not job.part:getInventoryItem() then return acabar(c, ESPERA_FALLO) end
        if job.saca then sacar(c.npc, job) else alEnsayar(c.id) end
        return acabar(c, ESPERA)
    end
    local r = Tareas.andar(c, job, "lnTaller", job.fase == "coche" and "to the vehicle" or "to fetch a tool")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    if job.fase == "traer" then
        if not Tareas.tomar(c.npc, job.c, job.it) then return acabar(c, ESPERA_FALLO) end
        job.tomadas[#job.tomadas + 1] = job.it
        if not seguir(c.npc, job) then return acabar(c, ESPERA_FALLO) end
        return true
    end
    job.puesta = true
    ISTimedActionQueue.add(accion(c.npc, job))
    return true
end

-- El mecánico de LOS mira todos los vehículos de la base: los marcados no se los enseñamos.
local function esconder()
    local L = los()
    if L.Trades.lnTaller then return end
    L.Trades.lnTaller = true
    local todos, mecanico = L.vehicles, L.Trades.mechanic
    function L.vehicles()
        local lista = todos()
        if not filtra then return lista end
        local quedan = ArrayList.new()
        for i = 0, lista:size() - 1 do if not esTaller(Puente.claveCoche(lista:get(i))) then quedan:add(lista:get(i)) end end
        return quedan
    end
    function L.Trades.mechanic(...)
        if not hay() then return mecanico(...) end
        filtra = true
        local ok, r = pcall(mecanico, ...)
        filtra = false
        if not ok then error(r, 0) end
        return r
    end
end

--- marcado(clave): si es del taller. alguno(): si hay alguno marcado. ensaya(id): si le toca ensayar mecánica. fin(id): cuando termina un ensayo.
function Puente.vigilarTaller(marcado, alguno, ensaya, fin)
    esTaller, hay, quiereEnsayar, alEnsayar = marcado, alguno, ensaya, fin
    pedidas = {}
    if not Puente.tiene("taller") then return end
    esconder()
    Tareas.registrar({ nombre = "lnTaller", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
