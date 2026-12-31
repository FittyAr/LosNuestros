-- Adaptador, parte de las salidas: qué se recoge, qué se lleva encima y cómo se vuelve.
-- LOS registra los contenedores con LOS.Scavenge.find y pick, que aceptan una tabla que dice qué
-- interesa. Cuando alguien sale con una lista, se le pasa la nuestra en lugar de la suya.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Categorias"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PREFIJO = "ln:"
local SIN_CLASIFICAR = PREFIJO .. "?"
local clases = {}

local function clasificar(item)
    local L = los()
    local que = { tipo = item:getFullType(), clase = L.Storage.typeOf(item), etiqueta = tostring(item:getDisplayCategory()) }
    if instanceof(item, "HandWeapon") and item:getCondition() <= 0 then que.inservible = true end
    -- LOS no guarda como medicina las vendas sucias.
    if que.clase == "medical" and item:isCanBandage() and L.Scavenge.haulKind(item) == nil then que.inservible = true end
    if L.Auto.isPoisonousItem and L.Auto.isPoisonousItem(item) then que.inservible = true end
    return que
end

--- Cómo es un objeto del que solo se sabe el nombre completo. { tipo, clase, etiqueta }.
function Puente.queEs(tipo)
    if not clases[tipo] then
        local item = instanceItem(tipo)
        clases[tipo] = item and clasificar(item) or { tipo = tipo }
    end
    return clases[tipo]
end

function Puente.existeObjeto(tipo) return getScriptManager():FindItem(tipo) ~= nil end

-- Rareza: cuánto aparece un objeto en las tablas de botín del juego (y de otros mods).
-- Solo importa lejos de ti, donde lo encontrado se calcula.
local FRECUENTE, TOPE, MINIMA = 300, 50, 0.02
local pesos = nil

local function sumarTabla(t, tiradas)
    local cosas = t and t.items
    if type(cosas) ~= "table" then return end
    for i = 1, #cosas - 1, 2 do
        local nombre, peso = tostring(cosas[i]), tonumber(cosas[i + 1]) or 0
        if not string.find(nombre, ".", 1, true) then nombre = "Base." .. nombre end
        -- El tope evita que una sola sala especial haga común a un generador.
        pesos[nombre] = (pesos[nombre] or 0) + math.min(TOPE, peso * tiradas)
    end
end

--- Se llama al entrar en la partida: recorre más de mil listas.
function Puente.medirRareza()
    pesos = nil
    local listas = ProceduralDistributions and ProceduralDistributions.list
    if type(listas) ~= "table" then return end
    pesos = {}
    for _, t in pairs(listas) do
        if type(t) == "table" then
            sumarTabla(t, tonumber(t.rolls) or 1)
            if type(t.junk) == "table" then sumarTabla(t.junk, tonumber(t.junk.rolls) or 1) end
        end
    end
end

--- De 0,02 (casi imposible) a 1 (corriente). Lo suelto cuenta también por su caja: clavos, munición.
function Puente.frecuencia(tipo)
    if not pesos then return 1 end
    local peso = math.max(pesos[tipo] or 0, pesos[tipo .. "Box"] or 0)
    return math.max(MINIMA, math.min(1, peso / FRECUENTE))
end

-- Clases de almacén que puede contener un pedido.
local function clasesDe(clave)
    local c = LN.Categorias.de(clave)
    if c and c.clases then return c.clases end
    local que = Puente.queEs(c and c.muestra[1] or LN.Categorias.objetoDe(clave))
    return que.clase and { que.clase } or {}
end

-- Lo que LOS llama "haul": kind(item) dice si interesa y want(kind) con qué prioridad.
local function listaDe(pedidos, tambien)
    local L = los()
    local t = { ln = true, wants = { [SIN_CLASIFICAR] = true }, wantList = L.groupWants and L.groupWants() or nil }
    local otros = {}
    for _, p in ipairs(pedidos) do
        for _, clase in ipairs(clasesDe(p.clave)) do t.wants[PREFIJO .. clase] = true end
    end
    local function elegir(item)
        local que = clasificar(item)
        for i, p in ipairs(pedidos) do
            if (p.falta == nil or p.falta > 0) and LN.Categorias.encaja(p.clave, que) then
                if p.falta then p.falta = p.falta - 1 end
                return PREFIJO .. i
            end
        end
        if not tambien then return nil end
        local kind, prioridad = L.Scavenge.focusHaul(item, nil)
        if kind and prioridad then otros[kind] = #pedidos + prioridad end
        return prioridad and kind or nil
    end
    t.kind = function(item)
        local ok, kind = LN.cada("Elegir objeto", elegir, item)
        return ok and kind or nil
    end
    t.want = function(kind) return otros[kind] or tonumber(string.match(kind, "^ln:(%d+)$")) end
    return t
end

local function memoria()
    local d = los().Records.data()
    return d.searched and d.searched.player or {}
end

--- pedidosDe(id) -> { { clave, falta } } y si también interesa lo de siempre; o nil si sale sin lista.
function Puente.vigilarBusqueda(pedidosDe)
    local S = los().Scavenge
    if not Puente.tiene("salidas") or S.lnEnvuelta then return end
    S.lnEnvuelta = true
    local function cambiar(npc, haul)
        if haul ~= true and not (type(haul) == "table" and haul.ln) then return haul end
        local ok, pedidos, tambien = LN.cada("Lista de busqueda", pedidosDe, los().idOf(npc))
        if not (ok and pedidos) then return haul end
        return listaDe(pedidos, tambien)
    end
    local elegir, buscar, recordar = S.pick, S.find, S.remember
    -- La tabla se rehace en cada contenedor: lleva la cuenta de lo que falta por recoger.
    S.pick = function(npc, c, base, haul) return elegir(npc, c, base, cambiar(npc, haul)) end
    S.find = function(npc, saltar, haul) return buscar(npc, saltar, cambiar(npc, haul)) end
    -- LOS recuerda qué quedó en cada contenedor, pero solo de lo que él recoge. Se anota el resto.
    local function anotar(k, c, llevados)
        local e = memoria()[k]
        if not (e and e.left) then return end
        local llevado = {}
        for _, it in ipairs(llevados or {}) do llevado[it] = true end
        local cosas = c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            local clase = not llevado[it] and los().Storage.typeOf(it)
            if clase then e.left[PREFIJO .. clase] = (e.left[PREFIJO .. clase] or 0) + 1 end
        end
        e.left.lnVisto = 0
    end
    S.remember = function(npc, k, c, llevados)
        recordar(npc, k, c, llevados)
        local rec = los().Records.get(los().idOf(npc))
        if rec and rec.role == "companion" then LN.cada("Recordar contenedor", anotar, k, c, llevados) end
    end
end

--- Al salir con una lista: los edificios donde quedó algo de lo pedido vuelven a estar por registrar.
function Puente.reabrirLugares(claves)
    local d, S = los().Records.data(), los().Scavenge
    local lugares = d.searchedPlaces and d.searchedPlaces.player
    local hora, interesa = getGameTime():getWorldAgeHours(), {}
    for _, clave in ipairs(claves) do for _, clase in ipairs(clasesDe(clave)) do interesa[PREFIJO .. clase] = true end end
    local plano = getWorld():getMetaGrid()
    for k, e in pairs(memoria()) do
        if type(e) == "table" and e.left then
            if not e.left.lnVisto then e.left[SIN_CLASIFICAR] = 1 end
            local queda = false
            for clase in pairs(interesa) do if (e.left[clase] or 0) > 0 then queda = true end end
            if queda and lugares and hora - (e.at or 0) >= (S.SEARCH_AGAIN_HOURS or 0) then
                local x, y = string.match(k, "^(%-?%d+),(%-?%d+),")
                local b = x and plano:getBuildingAt(tonumber(x), tonumber(y))
                if b then lugares[b:getX() .. "," .. b:getY()] = nil end
            end
        end
    end
end

-- La salida de cada persona -----------------------------------------------------------

local FUERA = { scavenge = true, expedition = true }

--- { fuera, presente, registrados, x, y, volviendo, refugiado, perdido } o nil si ya no está en el grupo.
function Puente.salidaDe(id)
    local L = los()
    local rec = L.Records.get(id)
    if not (rec and Puente.esNuestro(id)) then return nil end
    local npc = L.Bodies and L.Bodies.byId[id]
    local o = rec.order or {}
    return {
        fuera = FUERA[o.kind] == true or (o.kind == "wait" and o.homeAgain ~= nil),
        presente = npc ~= nil, perdido = rec.lost and true or false, refugiado = o.hunker ~= nil,
        volviendo = o.kind == "scavenge" and (o.endWhy ~= nil or (o.backAt ~= nil and getGameTime():getWorldAgeHours() >= o.backAt)),
        porque = o.endWhy, enCamino = o.kind == "expedition" and o.phase == "out",
        registrados = o.searched or 0, x = npc and npc:getX() or rec.x, y = npc and npc:getY() or rec.y,
    }
end

--- Si ya no puede seguir buscando: con una mordedura o sin balas ni nada con que golpear.
-- LOS lo manda a casa, pero Enhanced lo impide en lo que ordena el jugador, y para él eso es toda salida de quien
-- no estaba en el trabajo automático.
function Puente.debeVolver(id)
    if not Puente.tiene("retirada") then return false end
    local L = los()
    local npc, rec = L.Bodies and L.Bodies.byId[id], L.Records.get(id)
    if not npc or npc:isDead() or not (rec and rec.order and rec.order.kind == "scavenge") then return false end
    if L.Mind.bitten(npc) then return true end
    local w = L.weaponOf(npc)
    return w ~= nil and w.isRanged ~= nil and w:isRanged() and L.Ammo.status(npc, w) == "dry" and not L.Loadout.backupMelee(npc)
end

--- La tarea que tiene ahora, para retomarla al volver.
function Puente.tareaActual(id)
    local L = los()
    local rec = L.Records.get(id)
    local antes = L.Orders.kept(rec)
    if antes then return LN.copiar(antes) end
    -- LOS no guarda "sígueme": al volver retomaría una espera en la base.
    return { order = { kind = "follow" }, objective = { kind = "none" } }
end

--- LOS vuelve a "before" al llegar a casa. Algunas salidas largas lo pierden por el camino.
function Puente.alVolver(id, antes)
    local rec = los().Records.get(id)
    local o = rec and rec.order
    if o and FUERA[o.kind] and type(o.before) ~= "table" then o.before = LN.copiar(antes) end
end

--- Da por terminada la salida y vuelve a casa. completa: porque ya tienen lo que buscaban.
-- A quien espera en un refugio se le deja allí hasta que pueda salir. El motivo es siempre "found":
-- con uno que LOS no conozca, volvería a salir solo a la mañana siguiente.
function Puente.regresar(id, completa)
    local rec = los().Records.get(id)
    if not rec or (rec.order and rec.order.hunker) then return false end
    return los().Orders.endRun(rec, "found", { said = not completa }) == true
end

--- Si ya no puede cargar más y no hay almacén donde dejarlo.
function Puente.cargaLlena(id)
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    if not npc or L.Storage.hauling() then return false end
    local peso = L.Scavenge.haulWeight(npc)
    return peso > 0 and peso >= L.Scavenge.haulLoad(npc) * 0.9
end

--- Habitaciones del edificio en el que está, en minúsculas.
function Puente.habitaciones(x, y)
    local t, b = {}, getWorld():getMetaGrid():getBuildingAt(math.floor(x), math.floor(y))
    local r = b and b:getRooms()
    for i = 0, (r and r:size() or 0) - 1 do t[#t + 1] = string.lower(tostring(r:get(i):getName() or "")) end
    return t
end

--- Llama a alVer(que) por cada cosa para el grupo que aún no lleva la marca de esta salida.
-- Lejos de ti, alVer puede devolver otro objeto que ocupe su lugar.
function Puente.cargaNueva(id, marca, alVer)
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    if npc then
        for _, it in ipairs(L.Scavenge.haulItems(npc)) do
            local md = it:getModData()
            if md.lnSalida ~= marca then
                md.lnSalida = marca
                alVer(clasificar(it))
            end
        end
        return
    end
    for _, e in ipairs(L.Records.get(id).carried or {}) do
        if e.type and e.md and e.md.LOS_Haul and e.md.lnSalida ~= marca then
            e.md.lnSalida = marca
            e.type = alVer(Puente.queEs(e.type)) or e.type
        end
    end
end

return Puente
