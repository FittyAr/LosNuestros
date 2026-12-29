-- Adaptador, parte del inventario: qué lleva encima cada uno, esté cerca o lejos.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

-- Distancia hasta la que Enhanced deja intercambiar.
local ALCANCE = 8

--- Abre su inventario junto al tuyo. Falso si está lejos o no se puede.
function Puente.abrirInventario(id, jugador)
    local npc = los().Bodies.byId[id]
    if not Puente.tiene("inventario") or not npc or npc:isDead() or npc:DistTo(jugador) > ALCANCE then return false end
    return los().TradeWindow.open(id) ~= false
end

-- Suma lo repetido: { { tipo, n, estado } }, estado de 0 a 1 si se gasta con el uso.
local function sumar(grupo, tipo, estado)
    for _, x in ipairs(grupo.cosas) do
        if x.tipo == tipo then
            x.n = x.n + 1
            if estado and (not x.estado or estado < x.estado) then x.estado = estado end
            return
        end
    end
    grupo.cosas[#grupo.cosas + 1] = { tipo = tipo, n = 1, estado = estado }
end

local function pesoDe(tipo)
    local guion = getScriptManager():FindItem(tipo)
    return guion and guion:getActualWeight() or 0
end

-- Con cuerpo en el mundo se mira el inventario de verdad.
local function presente(npc, r)
    local puestos = {}
    local manos = los().weaponOf(npc)
    if manos then sumar(r.manos, manos:getFullType(), manos:getCondition() / math.max(1, manos:getConditionMax())) end
    local ropa = npc:getWornItems()
    for i = 0, ropa:size() - 1 do
        local it = ropa:get(i):getItem()
        if it then puestos[it] = true end
    end
    local function recorrer(caja, grupo)
        local cosas = caja:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if it ~= manos then sumar(puestos[it] and r.puesto or grupo, it:getFullType()) end
            if instanceof(it, "InventoryContainer") then
                local bolsa = { tipo = it:getFullType(), cosas = {} }
                r.bolsas[#r.bolsas + 1] = bolsa
                recorrer(it:getInventory(), bolsa)
            end
        end
    end
    recorrer(npc:getInventory(), r.encima)
    r.peso, r.maximo = npc:getInventory():getCapacityWeight(), npc:getMaxWeight()
end

-- Lejos no tiene cuerpo: LOS guarda lo que llevaba.
local function anotado(rec, r)
    local peso = 0
    local function recorrer(lista, grupo)
        for _, e in ipairs(lista or {}) do
            peso = peso + pesoDe(e.type)
            sumar(grupo, e.type)
            if e.items then
                local bolsa = { tipo = e.type, cosas = {} }
                r.bolsas[#r.bolsas + 1] = bolsa
                recorrer(e.items, bolsa)
            end
        end
    end
    if rec.weapon then recorrer({ rec.weapon }, r.manos) end
    recorrer(rec.worn, r.puesto)
    recorrer(rec.carried, r.encima)
    r.peso = peso
end

--- { id, nombre, presente, cerca, peso, maximo, manos, puesto, encima, bolsas }, o nil si no es del grupo.
function Puente.inventario(id, jugador)
    local rec = los().Records.get(id)
    if not rec or not Puente.tiene("inventario") then return nil end
    local suyo = false
    for _, otro in ipairs(Puente.miembros()) do suyo = suyo or otro == id end
    if not suyo then return nil end
    local npc = los().Bodies.byId[id]
    if npc and npc:isDead() then npc = nil end
    local r = { id = id, nombre = Puente.nombre(id), presente = npc ~= nil, manos = { cosas = {} }, puesto = { cosas = {} }, encima = { cosas = {} }, bolsas = {} }
    r.cerca = npc ~= nil and npc:DistTo(jugador) <= ALCANCE
    if npc then presente(npc, r) else anotado(rec, r) end
    return r
end

return Puente
