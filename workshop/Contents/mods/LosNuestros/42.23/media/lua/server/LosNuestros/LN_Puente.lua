-- Adaptador: solo los archivos LN_Puente* tocan Last Ones Standing, Enhanced o Knox Dominion.
-- Hacia fuera solo devuelve datos simples con nombres nuestros. Si un mod base
-- cambia, se corrige aquí y en LN_Contrato.lua. Continúa en LN_PuenteRoles.lua y
-- LN_PuenteTrato.lua.

require "LosNuestros/LN_Nucleo"
require "LosNuestros/LN_Contrato"
require "LosNuestros/LN_Config"

local Puente = {}
LN.Puente = Puente

local rotas = nil

local function los() return LastOnesStanding end

local function funcionDe(ruta)
    local v = los()
    for paso in string.gmatch(ruta, "[^%.]+") do
        if type(v) ~= "table" then return nil end
        v = v[paso]
    end
    return type(v) == "function" and v or nil
end

--- Partes que no se pueden usar: { parte = { rutas que faltan } }.
function Puente.revisarContrato()
    rotas = {}
    for parte, rutas in pairs(LN.CONTRATO) do
        for _, ruta in ipairs(rutas) do
            if not funcionDe(ruta) then
                rotas[parte] = rotas[parte] or {}
                table.insert(rotas[parte], ruta)
            end
        end
        if rotas[parte] then
            LN.error("Parte '%s' desactivada; faltan: %s", parte, table.concat(rotas[parte], ", "))
        end
    end
    return rotas
end

function Puente.tiene(parte)
    if not parte then return true end
    if not rotas then Puente.revisarContrato() end
    return rotas[parte] == nil
end

function Puente.partesRotas()
    local t = {}
    for parte in pairs(rotas or {}) do t[#t + 1] = parte end
    table.sort(t)
    return t
end

--- LOS apaga su lógica en multijugador; nosotros también.
function Puente.unJugador()
    return not (isClient() or isServer())
end

function Puente.listo()
    return Puente.unJugador() and Puente.tiene("nucleo")
end

-- Lectura ---------------------------------------------------------------------

function Puente.miembros()
    local t = {}
    for _, id in ipairs(los().Orders.playerFaction().members) do t[#t + 1] = id end
    return t
end

local function ficha(id) return los().Records.get(id) end

local function cuerpo(id)
    local B = los().Bodies
    local npc = B and B.byId and B.byId[id] or nil
    if npc and npc:isDead() then return nil end
    return npc
end

local function cerebro(id)
    local B = los().Brain
    return B and B.state and B.state[id] or nil
end

-- Motivos de LOS y Enhanced (en inglés) -> clave nuestra. Se compara el principio.
local MOTIVOS = {
    { "your radio isn't on", "miRadio" },
    { "no working radio on them", "sinRadio" },
    { "on another channel", "otroCanal" },
    { "out of range", "fueraAlcance" },
    { "out of earshot", "lejos" },
    { "no answer", "sinRespuesta" },
    { "gone", "ausente" },
    { "dead", "ausente" },
}

function Puente.motivo(texto)
    for _, m in ipairs(MOTIVOS) do
        if string.find(tostring(texto or ""), m[1], 1, true) == 1 then return m[2] end
    end
    return "lejos"
end

--- "voz" o "radio"; o nil y la clave del motivo.
function Puente.contacto(id, jugador)
    local ok, como, porque = los().Auto.canContact(jugador, id)
    if ok then return como == "voice" and "voz" or "radio" end
    return nil, Puente.motivo(porque)
end

local function heridas(npc)
    local n, sangra, mordida = 0, false, false
    local partes = npc:getBodyDamage():getBodyParts()
    for i = 0, partes:size() - 1 do
        local p = partes:get(i)
        local sangrando = p:bleeding() and not p:bandaged()
        if sangrando then sangra = true end
        if p:bitten() then mordida = true end
        if sangrando or p:bitten() or ((p:isCut() or p:scratched() or p:isDeepWounded()) and not p:bandaged()) then n = n + 1 end
    end
    return n, sangra, mordida
end

local function mayuscula(s) return (string.gsub(s, "^%l", string.upper)) end

--- LOS pregunta el nombre de cada estado para enseñarlo, y apunta un fallo si no lo tiene: aquí contesta por los nuestros.
function Puente.nombrarEstados()
    local S = Puente.tiene("actividad") and los().StateNames
    if not S or S.lnDe then return end
    S.lnDe = S.of
    function S.of(estado) return S.lnDe(estado) or type(estado) == "string" and string.sub(estado, 1, 2) == "ln" and LN.TO("Estado_" .. estado) or nil end
end

-- Primero nuestro español; si no hay clave, el texto de LOS (o su traducción).
local function actividad(rec, br, kind)
    if br and br.state and br.state ~= "idle" and br.state ~= kind then
        local mio = LN.TO("Estado_" .. string.gsub(br.state, "[ %-]", "_"))
        if mio then return mio end
        local suyo = Puente.tiene("actividad") and los().StateNames.of(br.state)
        if suyo then return mayuscula(los().T(suyo)) end
    end
    if rec.travelling then return LN.T("Haciendo_regreso") end
    local mio = LN.TO("Haciendo_" .. kind)
    if mio then return mio end
    local suyo = Puente.tiene("actividad") and los().OrderKinds.doing(kind)
    return suyo and los().T(suyo) or kind
end

function Puente.nombre(id)
    local rec = ficha(id)
    return rec and tostring(rec.forename or "?") .. " " .. tostring(rec.surname or "") or "?"
end

--- Copia simple de cómo está una persona, o nil si ya no existe.
function Puente.integrante(id, jugador)
    local rec = ficha(id)
    if not rec then return nil end
    local npc, br = cuerpo(id), cerebro(id)
    local via, motivo = Puente.contacto(id, jugador)
    local x, y = npc and npc:getX() or rec.x, npc and npc:getY() or rec.y
    local t = {
        id = id,
        nombre = Puente.nombre(id),
        oficio = Puente.tiene("oficio") and los().Background.tradeOf(rec) or nil,
        orden = los().Orders.of(rec).kind,
        presente = npc ~= nil,
        perdido = rec.lost and true or false,
        via = via,
        motivo = motivo,
        distancia = x and y and math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), x, y) + 0.5) or nil,
    }
    if not t.oficio then t.oficio = nil end
    t.puesto, t.region = Puente.puestoDe(id)
    t.sinCama = not t.perdido and Puente.leFaltaCama(id)
    if npc then
        local st = npc:getStats()
        t.salud = los().hp(npc)
        t.hambre, t.sed, t.cansancio = st:get(CharacterStat.HUNGER), st:get(CharacterStat.THIRST), st:get(CharacterStat.FATIGUE)
        t.heridas, t.sangra, t.mordida = heridas(npc)
        t.duerme = br ~= nil and br.asleep and true or false
    else
        local h = rec.health or {}
        local s = h.stats or {}
        t.salud = h.overall and h.overall / 100 or nil
        t.hambre, t.sed, t.cansancio = s.HUNGER or 0, s.THIRST or 0, s.FATIGUE or 0
    end
    t.actividad = t.perdido and LN.T("Haciendo_lost") or Puente.enAlarma(id) and LN.T("Haciendo_alarma") or t.puesto and LN.T("Puesto_" .. t.puesto, t.region) or actividad(rec, npc and br, t.orden)
    return t
end

--- Qué impide dar esta orden a cualquiera: clave del motivo o nil.
function Puente.falta(orden)
    if (orden.via == "orden" or orden.via == "ventana") and orden.kind then
        local _, que = los().Orders.cantTake(orden.kind)
        if que == "base" then return "sinBase" elseif que then return "sinAlmacen" end
    end
    if (orden.via == "base" or orden.via == "asignar") and not los().Auto.hasBase() then return "sinBase" end
    if orden.kind == "house" and not los().Orders.houseHere() then return "sinEdificio" end
    if (orden.via == "mapa" or orden.id == "zona" or orden.id == "distraer") and not los().MapPick.can() then return "sinMapa" end
    if orden.via == "radio" and not los().Radio.radioToGive(getSpecificPlayer(0)) then return "sinRadioQueDar" end
    return nil
end

--- LOS no deja que un menor haga ciertas cosas.
function Puente.esMenorPara(id, kind)
    local E = los().Ages
    if not (kind and E and E.canDo) then return false end
    return E.canDo(ficha(id), kind) == false
end

-- Acciones ----------------------------------------------------------------------
-- Todas devuelven ok y, si falla, el texto que dio LOS (ya traducido) o nil.

local function texto(linea) return linea and los().T and los().T(linea) or nil end

-- Persona lejana y sin contacto: solo cuando el ajuste ExigirContacto está apagado.
-- Escribe la orden en su ficha igual que hace LOS.Radio.order.
local function anotar(id, kind, hora)
    local O, rec = los().Orders, ficha(id)
    if kind == "explore" then kind = "scavenge" end
    local rechazo = O.cantTake(kind)
    if rechazo then return false, texto(rechazo) end
    local ancla = kind == "chores" and los().Auto.baseAnchor and los().Auto.baseAnchor() or nil
    rec.order = {
        kind = kind, x = math.floor(ancla and ancla.x or rec.x), y = math.floor(ancla and ancla.y or rec.y),
        z = ancla and ancla.z or rec.z, returnHome = ancla and true or nil,
    }
    rec.objective = { kind = kind == "scavenge" and "scavenge" or "none" }
    if kind == "scavenge" then
        if hora == nil then hora = O.defaultBack() end
        if hora then rec.order.backBy, rec.order.backAt = hora, O.backAtFor(hora) end
    end
    return true
end

function Puente.ordenar(id, jugador, via, kind, callado, hora)
    local L = los()
    if via == "radio" and Puente.tiene("radio") then
        -- Responde por radio y despierta a quien duerme; no devuelve resultado,
        -- así que se mira si la orden cambió de verdad.
        local rec = ficha(id)
        local antes = rec.order
        L.Radio.order(jugador, id, kind, hora)
        return rec.order ~= antes, nil
    end
    if cuerpo(id) then
        local ok, linea = L.Orders.give(id, kind, hora, callado == true)
        return ok == true, texto(linea)
    end
    return anotar(id, kind, hora)
end

function Puente.aLaBase(ids, jugador)
    return los().Auto.sendAllToBase(jugador, ids) == true
end

--- soloId nil: a todo el grupo que pueda oírlo.
function Puente.gritar(jugador, kind, soloId)
    local voz, radio = los().Commands.give(jugador, kind, false, soloId)
    return (voz or 0) + (radio or 0) > 0
end

--- Llama a gritos a quien duerme, huye o, si te persiguen zombis, a todos los presentes.
function Puente.reunir(ids, jugador)
    local peligro, van = Puente.zombis(jugador) > 0, {}
    for _, id in ipairs(ids) do
        local br = cuerpo(id) and cerebro(id)
        if br and (peligro or br.asleep or br.rout) then van[#van + 1] = id end
    end
    if #van > 1 and #van == #Puente.miembros() then return Puente.gritar(jugador, "onme", nil) end
    for _, id in ipairs(van) do Puente.gritar(jugador, "onme", id) end
    return #van > 0
end

function Puente.descansar(id, jugador, via, callado)
    local L, npc = los(), cuerpo(id)
    if not npc then return false end
    -- Con sueño, que duerma: un rato de ocio no quita el cansancio.
    if not (Puente.tiene("dormir") and L.Sleep.rest(id)) then L.Leisure.giveBreak(id, getTimestampMs()) end
    if not callado then
        if via == "radio" and Puente.tiene("radio") then L.Radio.hear(jugador, id, "Taking five.")
        else L.say(npc, "Don't have to tell me twice.") end
    end
    return true
end

function Puente.informe(id, jugador, via)
    if via == "radio" and Puente.tiene("radio") then
        los().Radio.order(jugador, id, "status")
        return true
    end
    return los().Orders.status(id) == true
end

function Puente.darRadio(id, jugador)
    if not cuerpo(id) then return false end
    los().Radio.giveRadio(jugador, id)
    return true
end

local VENTANAS = {
    zona = function(L, id) return L.MapPick.open(id) end,
    distraer = function(L, id) return L.DistractMenu.open(id) end,
    fabricar = function(L, id, via) return L.CraftMenu.open(id, via == "radio") end,
    intercambiar = function(L, id) return L.Share.open(id) end,
    ficha = function(L, id) return L.Auto.Dossier.open(id) end,
}

--- Abre una ventana de LOS que pide más datos.
function Puente.abrir(cual, id, via)
    return VENTANAS[cual](los(), id, via) ~= false
end

--- Oculta el botón de hablar y la rueda de órdenes de LOS mientras oculta() sea
-- verdadero. La tecla de hablar sigue activa: hace falta para los desconocidos.
function Puente.ruedas(oculta)
    if not Puente.tiene("ruedas") or Puente.ruedasListas then return end
    Puente.ruedasListas = true
    local K = los().Keys
    local boton, tecla = K.talkButton, K.commands
    K.talkButton = function() if oculta() then return false end return boton() end
    K.commands = function() if oculta() then return -1 end return tecla() end
end

return Puente
