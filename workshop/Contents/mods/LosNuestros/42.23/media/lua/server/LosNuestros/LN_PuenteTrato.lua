-- Adaptador, parte del trato con gente ajena al grupo.
-- "Contacto" es un grupo (o alguien solo) que tienes cerca o al otro lado de la radio.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local VER = 30          -- casillas a las que se tiene en cuenta a alguien
local OIR = 15          -- a un enemigo tan cerca se le puede hablar sin verlo
local RECUERDO_MS = 6000 -- quien se esconde un momento sigue en el panel
local APUNTAR = 0.8
local ZOMBI_CERCA, ZOMBIS_TOPE = 12, 10

local function cuerpos() return los().Bodies and los().Bodies.byId or {} end
local function vivo(id)
    local npc = cuerpos()[id]
    return npc and not npc:isDead() and npc or nil
end
local function ficha(id) return los().Records.get(id) end

local vistos = {}
local function alcanza(jugador, id, npc, enemigo, d)
    local ahora = getTimestampMs()
    if d <= 4 or (enemigo and d <= OIR) or los().canSee(jugador, npc) then
        vistos[id] = ahora
        return true
    end
    return vistos[id] ~= nil and ahora - vistos[id] < RECUERDO_MS
end

local function duenoDe(rec)
    local S = los().Standing
    local dueno = S.ownerOf(rec)
    return dueno, S.keyOf(dueno) or ("s" .. tostring(rec.id))
end

local function armado(npc)
    local w = los().weaponOf(npc)
    return w ~= nil and instanceof(w, "HandWeapon")
end

local function enemigoDe(rec) return los().Relations.hostileToPlayer(rec) == true end

--- Gente ajena cerca, por grupos: el más cercano primero y los enemigos delante.
function Puente.contactos(jugador)
    local porClave, lista = {}, {}
    for id, npc in pairs(cuerpos()) do
        local rec = ficha(id)
        if rec and rec.role ~= "companion" and not npc:isDead() then
            local d = npc:DistTo(jugador)
            local enemigo = d <= VER and enemigoDe(rec)
            if d <= VER and alcanza(jugador, id, npc, enemigo, d) then
                local dueno, clave = duenoDe(rec)
                local g = porClave[clave]
                if not g then
                    g = { clave = clave, presentes = {}, enemigos = false, armados = 0, rendidos = 0, distancia = d }
                    g.saqueadores = rec.role == "raider" or (dueno ~= nil and dueno.hostile == true)
                    g.nivel = los().Standing.level(dueno)
                    porClave[clave] = g
                    lista[#lista + 1] = g
                end
                g.presentes[#g.presentes + 1] = { id = id, distancia = d }
                if enemigo then g.enemigos = true end
                if armado(npc) then g.armados = g.armados + 1 end
                if los().Surrender and los().Surrender.isHeld(id) then g.rendidos = g.rendidos + 1 end
            end
        end
    end
    for _, g in ipairs(lista) do
        table.sort(g.presentes, function(a, b)
            if a.distancia ~= b.distancia then return a.distancia < b.distancia end
            return a.id < b.id
        end)
        g.portavoz = g.presentes[1].id
        g.distancia = math.floor(g.presentes[1].distancia + 0.5)
        g.nombre = Puente.nombre(g.portavoz)
    end
    table.sort(lista, function(a, b)
        if a.enemigos ~= b.enemigos then return a.enemigos end
        if a.distancia ~= b.distancia then return a.distancia < b.distancia end
        return a.clave < b.clave
    end)
    return lista
end

--- Si llevas una radio que sirva para hablar.
function Puente.radioLista(jugador)
    return Puente.tiene("radioAjena") and los().Radio.playerRadio(jugador) ~= nil
end

local RADIO_MS = 3000 -- Para saber quién escucha, LOS busca la radio de cada persona de cada grupo del mapa.
local escuchan, escuchanHasta = nil, 0

function Puente.olvidarEscuchas() escuchan = nil end

--- Grupos que escuchan tu canal de radio.
function Puente.contactosRadio(jugador)
    if not Puente.tiene("radioAjena") then return {} end
    local ahora = getTimestampMs()
    if escuchan and ahora < escuchanHasta and escuchanHasta <= ahora + RADIO_MS and Puente.radioLista(jugador) then return escuchan end
    local lista = {}
    for _, e in ipairs(los().Hail.listening(jugador)) do
        local nivel = los().Standing.level(e.owner)
        lista[#lista + 1] = {
            clave = "r" .. e.key, llamada = e.key, radio = true, nivel = nivel, enemigos = nivel == "hostile",
            nombre = Puente.faccionDe and Puente.faccionDe(e.speaker) or e.owner.known and los().Standing.nameOf(e.owner) or nil,
            distancia = math.floor(e.dist + 0.5), presentes = {}, armados = 0, rendidos = 0,
        }
    end
    escuchan, escuchanHasta = lista, ahora + RADIO_MS
    return lista
end

--- Todos los del grupo, también los que no están a la vista.
function Puente.miembrosDe(clave, presentes)
    local ids, esta = {}, {}
    for _, p in ipairs(presentes) do
        ids[#ids + 1], esta[p.id] = p.id, true
    end
    local rec = presentes[1] and ficha(presentes[1].id)
    local dueno, suya = nil, nil
    if rec then dueno, suya = duenoDe(rec) end
    for _, id in ipairs(suya == clave and dueno and dueno.members or {}) do
        if not esta[id] then ids[#ids + 1] = id end
    end
    return ids
end

-- Situación ----------------------------------------------------------------------

function Puente.apuntando(jugador, ids)
    if not jugador:isAiming() then return false end
    for _, id in ipairs(ids) do
        local npc = vivo(id)
        if npc and npc:DistTo(jugador) <= VER and jugador:getDotWithForwardDirection(npc:getX(), npc:getY()) > APUNTAR then return true end
    end
    return false
end

function Puente.vaArmado(jugador)
    local w = jugador:getPrimaryHandItem()
    return w ~= nil and instanceof(w, "HandWeapon")
end

--- Cuántos de los tuyos están contigo.
function Puente.acompanantes(jugador, radio)
    local n = 0
    for _, id in ipairs(Puente.miembros()) do
        local npc = vivo(id)
        if npc and npc:DistTo(jugador) <= (radio or 20) then n = n + 1 end
    end
    return n
end

function Puente.distanciaA(jugador, id)
    local npc = vivo(id)
    return npc and npc:DistTo(jugador) or nil
end

local function zombisCerca(npc)
    local n, z = 0, getCell():getZombieList()
    for i = 0, z:size() - 1 do
        local uno = z:get(i)
        if not uno:isDead() and npc:DistTo(uno) <= ZOMBI_CERCA and not (los().notOneOfTheDead and los().notOneOfTheDead(uno)) then
            n = n + 1
            if n >= ZOMBIS_TOPE then break end
        end
    end
    return n
end

--- Lo que pesa en su decisión, en datos simples (ver LN.Tregua.posibilidad).
function Puente.ponderar(g, jugador)
    local L, id = los(), g.portavoz
    local npc, rec = vivo(id), ficha(id)
    if not (npc and rec) then return nil end
    local p, dueno = L.Background.personalityOf(rec), L.Standing.ownerOf(rec)
    local tuyo = L.Records.data and L.Records.data().yours or nil
    return {
        agresividad = p.aggression or 0.5, valor = p.courage or 0.5, trato = p.sociability or 0.5,
        salud = L.hp(npc), ellos = #g.presentes - g.rendidos, nosotros = 1 + Puente.acompanantes(jugador),
        muertos = dueno and dueno.killedByPlayer or 0, temor = tuyo and tuyo.fear or 0,
        mando = L.Leadership and L.Leadership.levelOf and L.Leadership.levelOf(jugador) or 0,
        zombis = zombisCerca(npc), saqueadores = g.saqueadores == true,
        asalto = rec.objective ~= nil and rec.objective.kind == "raid",
    }
end

--- Knox Dominion: hay quien no negocia y facciones en guerra que no firman la paz.
function Puente.fanatico(id)
    local rec = ficha(id)
    return rec ~= nil and rec.fwFaction ~= nil and FactionWar ~= nil and FactionWar.isCult ~= nil and FactionWar.isCult(rec.fwFaction) == true
end

function Puente.enGuerra(id)
    local rec = ficha(id)
    return rec ~= nil and rec.fwFaction ~= nil and FactionWar ~= nil and FactionWar.hostileToPlayer ~= nil
        and FactionWar.hostileToPlayer(rec.fwFaction) == true
end

-- Voz ------------------------------------------------------------------------------

function Puente.decir(id, texto)
    local npc = vivo(id)
    if npc then los().sayRaw(npc, texto) end
end

--- El jugador habla. Un grito también lo oyen los zombis.
function Puente.hablar(jugador, texto, radio)
    jugador:Say(texto)
    if radio then addSound(jugador, math.floor(jugador:getX()), math.floor(jugador:getY()), math.floor(jugador:getZ()), radio, radio) end
end

-- Tregua -----------------------------------------------------------------------------

--- perdona(id, objetivoId, atacaElNuestro) decide si id no ataca; objetivoId es nil si es el jugador.
-- LOS lo consulta antes de elegir blanco y antes de cada disparo, en los dos sentidos.
function Puente.vigilarTregua(perdona, alGolpear)
    if Puente.treguaLista or not Puente.tiene("tregua") then return end
    Puente.treguaLista = true
    local L = los()
    L.Hooks.onWeigh("spares", function(valor, ctx)
        if valor == true then return true end
        local suyo = nil
        if ctx.target ~= getSpecificPlayer(0) then
            suyo = L.idOf(ctx.target)
            if suyo == nil then return valor end
        end
        return perdona(ctx.id, suyo) or valor
    end, "LosNuestros.tregua")
    L.Hooks.on("hitByPlayer", function(ev) LN.intentar("Golpe en tregua", alGolpear, ev.id) end)
end

function Puente.esNuestro(id)
    local rec = ficha(id)
    return rec ~= nil and rec.role == "companion"
end

--- Rompiste tu palabra: lo recuerdan ellos y los suyos.
function Puente.traicionados(ids)
    local L, contado = los(), false
    for _, id in ipairs(ids) do
        local rec = ficha(id)
        if rec then
            L.Ways.remember(rec, "betrayed")
            if not contado then L.Standing.addFor(rec, -15, "the player broke a truce") end
            contado = true
        end
    end
end

--- Se marchan andando, cada uno desde donde está.
function Puente.retirarse(ids, jugador)
    local L, ahora = los(), getGameTime():getWorldAgeHours()
    for _, id in ipairs(ids) do
        local rec = ficha(id)
        if rec and vivo(id) then
            rec.shooed = { untilH = ahora + 3, fromX = jugador:getX(), fromY = jugador:getY(), at = getTimestampMs(), walking = true }
        end
    end
    local rec = ficha(ids[1])
    local dueno = rec and L.Standing.ownerOf(rec)
    if dueno and L.Raids and L.Raids.callOffFor then L.Raids.callOffFor(dueno, "agreed to walk away") end
end

-- LOS solo negocia con grupos. A quien va por su cuenta se le pregunta igual.
local pazPedida = {}
local function pazConUno(rec, jugador)
    local L, hora = los(), getGameTime():getWorldAgeHours()
    if pazPedida[rec.id] and hora - pazPedida[rec.id] < 24 then return false, "soon" end
    pazPedida[rec.id] = hora
    local posible = 60 - 40 * (L.Background.personalityOf(rec).aggression or 0.5)
    if L.Leadership and L.Leadership.levelOf then posible = posible + 3 * L.Leadership.levelOf(jugador) end
    if ZombRand(100) >= posible then return false end
    rec.hostilePlayer = nil
    rec.trust = math.max(rec.trust or 0, -20)
    return true
end

--- true, o false y "pronto" si ya preguntaste hoy.
function Puente.pedirPaz(id, jugador)
    local rec = ficha(id)
    local dueno, si, porque = los().Standing.ownerOf(rec), nil, nil
    if dueno then si, porque = los().Standing.askTruce(dueno, jugador) else si, porque = pazConUno(rec, jugador) end
    return si == true, porque == "soon" and "pronto" or nil
end

-- Acciones de LOS ------------------------------------------------------------------------

function Puente.gestoJugador(jugador, gesto)
    jugador:playEmote(gesto)
    los().Emotes.on(gesto)
end

function Puente.puedeRendirse(jugador) return los().Robbery.anyoneToGiveUpTo(jugador) == true end

--- Exige que se rindan. LOS compara la presión con su valor.
function Puente.exigirRendicion(g)
    local todos = {}
    for _, p in ipairs(g.presentes) do
        local npc, rec = vivo(p.id), ficha(p.id)
        if npc and rec then todos[#todos + 1] = { id = p.id, npc = npc, rec = rec } end
    end
    if #todos == 0 then return false end
    los().Surrender.heard("hands up", todos[1], todos)
    return true
end

--- Suelta a los rendidos y devuelve sus ids.
function Puente.soltar(g)
    local ids = {}
    for _, p in ipairs(g.presentes) do
        local npc, rec = vivo(p.id), ficha(p.id)
        if npc and rec and los().Surrender.isHeld(p.id) and los().Surrender.letGo(p.id, npc, rec) then ids[#ids + 1] = p.id end
    end
    return ids
end

--- Datos que deciden qué acciones tranquilas aparecen.
function Puente.opciones(g, jugador)
    local L, id = los(), g.portavoz
    local rec = ficha(id)
    local t = { desconocido = rec ~= nil and rec.role == "survivor" }
    if Puente.tiene("reclutar") then
        t.varios = L.Orders.canAskAll(id) == true
        if t.desconocido then t.unirse = L.Orders.joinChance(rec, jugador) end
        if t.varios then t.unirsetodos = L.Orders.groupJoinChance(rec, jugador) end
    end
    if Puente.tiene("obligar") then t.obligable = L.Yours.canPress(id) == true end
    if Puente.tiene("suGrupo") then t.admiten = L.Member.canAsk(id) == true end
    if Puente.tiene("comercio") then t.comercia = L.Trade.canTrade(rec) ~= false end
    if Puente.tiene("marchar") then t.marchable = L.Trespass.canShoo(id) == true end
    return t
end

local TRATOS = {
    saludar = function(_, _, jugador) Puente.gestoJugador(jugador, "wavehi") end,
    unirse = function(L, id, jugador) L.Orders.askToJoin(id, jugador) end,
    unirsetodos = function(L, id, jugador) L.Orders.askAllToJoin(id, jugador) end,
    obligar = function(L, id) L.Yours.press(id) end,
    comerciar = function(L, id) L.TradeWindow.barterWith(id) end,
    necesidades = function(L, id) L.Trade.askNeeds(id) end,
    quienes = function(L, id) L.Factions.introduce(id) end,
    frecuencia = function(L, id) L.Hail.tellFrequency(id) end,
    suyo = function(L, id, jugador) L.Member.ask(id, jugador) end,
    marchar = function(L, id) L.Trespass.shoo(id) end,
}
Puente.TRATOS = TRATOS

function Puente.tratar(accion, id, jugador)
    if not vivo(id) then return false end
    -- Se detiene a escucharte, igual que al abrir la rueda de LOS.
    if accion ~= "saludar" and accion ~= "marchar" and Puente.tiene("reclutar") then los().Meet.hold(id, "the talk menu") end
    TRATOS[accion](los(), id, jugador)
    return true
end

function Puente.porRadio(jugador, llamada, pregunta)
    if pregunta == "call" then los().Hail.call(jugador, llamada) else los().Hail.ask(jugador, llamada, pregunta) end
    return true
end

return Puente
