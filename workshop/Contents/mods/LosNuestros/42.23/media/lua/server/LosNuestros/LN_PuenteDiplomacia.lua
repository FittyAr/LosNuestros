-- Adaptador, parte de diplomacia: los grupos que conoces, lo que piden y lo que se les puede decir por radio. Las
-- relaciones, los tributos y los encargos los lleva LOS (Standing, Yours, Board); se habla por su RadioDesk.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local ORDEN = { raiders = 0, hostile = 1, wary = 2, neutral = 3, friendly = 4, allied = 5 }

--- { distancia, rumbo } desde el jugador; rumbo: "n", "ne"... En el juego, x crece hacia el este e y hacia el sur.
local RUMBOS = { "e", "se", "s", "so", "o", "no", "n", "ne" }
function Puente.rumbo(jugador, x, y)
    local dx, dy = x - jugador:getX(), y - jugador:getY()
    local i = math.floor(math.atan2(dy, dx) / (math.pi / 4) + 0.5) % 8
    return math.floor(math.sqrt(dx * dx + dy * dy) + 0.5), RUMBOS[i + 1]
end

-- Asuntos: lo que esperan que contestes ---------------------------------------------------------------

local function nombreDe(clave)
    local d = clave and los().Standing.byKey(clave)
    return d and los().Standing.nameOf(d) or "?"
end

local function crudos()
    local t, y = {}, los().Records.data().yours
    for _, m in ipairs(y and y.matters or {}) do t[m.id] = m end
    return t
end

--- { [clave del grupo] = { { id, tipo, otro, precio, horas, respuestas = { { id, nada } } } } }
local function asuntos()
    local t, de, hora = {}, crudos(), getGameTime():getWorldAgeHours()
    for _, a in ipairs(los().Yours.open()) do
        local m = de[a.id] or {}
        local e = { id = a.id, tipo = a.kind, otro = m.other and nombreDe(m.other) or nil, precio = m.price, respuestas = {} }
        if m.answerBy then e.horas = math.max(0, math.floor(m.answerBy - hora)) end
        for i, r in ipairs(a.answers) do e.respuestas[i] = { id = r.key, nada = r.off ~= nil } end
        t[a.key] = t[a.key] or {}
        table.insert(t[a.key], e)
    end
    return t
end

-- Lo que se les puede decir ---------------------------------------------------------------------------------

--- Por qué no llega el mensaje, o nil.
local function sinVoz(g, radio)
    if not radio then return "miRadio" end
    if not g.channel then return "sinFrecuencia" end
    if not g.reach then return "fueraAlcance" end
    return nil
end

local DECIR = {
    { id = "truce", vale = function(n) return n == ORDEN.hostile end },
    { id = "need", vale = function(n) return n >= ORDEN.wary end },
    { id = "where", vale = function(n, g) return n >= ORDEN.wary and not g.owner.homeKnown end },
    { id = "trade", vale = function(n) return n >= ORDEN.neutral end, pide = ORDEN.friendly, falta = "soloAmigos" },
    { id = "help", vale = function(n) return n >= ORDEN.friendly end, pide = ORDEN.allied, falta = "soloAliados" },
    { id = "tribute", vale = function(n, g) return n >= ORDEN.wary and n < ORDEN.allied and los().Yours.canDemand(g.owner) == true end },
}

local function decibles(g, voz)
    local t, n = {}, ORDEN[g.level] or ORDEN.neutral
    for _, d in ipairs(DECIR) do
        if d.vale(n, g) then t[#t + 1] = { id = d.id, motivo = d.pide and n < d.pide and d.falta or voz } end
    end
    return t
end

local function encargos()
    local t, hechos = {}, { taken = true, found = true }
    for _, j in ipairs(los().Board.taken()) do
        if hechos[j.state] then
            t[j.key] = t[j.key] or {}
            table.insert(t[j.key], {
                id = j.id, tipo = j.kind, hecho = j.state == "found", que = j.what, n = j.need, van = j.got, x = j.bx or j.x, y = j.by or j.y,
                quien = j.who and (tostring(j.who.forename) .. " " .. tostring(j.who.surname)) or nil, para = j.to and nombreDe(j.to) or nil,
            })
        end
    end
    return t
end

--- Los grupos que conoces y siguen vivos.
function Puente.vecinos(jugador)
    local t, de, pedidos = {}, asuntos(), encargos()
    local radio = los().Radio.playerRadio(jugador) ~= nil
    for _, g in ipairs(los().RadioDesk.groups(jugador)) do
        if not g.special and g.owner then
            local voz = sinVoz(g, radio)
            local e = { clave = g.key, nombre = g.name, nivel = g.level, relacion = math.floor(g.standing), gente = g.people, canal = g.channel and g.channel / 1000 or nil,
                sinVoz = voz, decir = decibles(g, voz), asuntos = de[g.key] or {}, encargos = pedidos[g.key] or {}, nosPagan = g.owner.paysPlayer ~= nil }
            if g.request then e.pide, e.faltan = g.request.kind, math.max(1, g.request.need - g.request.got) end
            local casa = g.owner.homeKnown and los().Standing.homeOf(g.owner) or nil
            if casa then
                e.x, e.y, e.z = math.floor(casa.x), math.floor(casa.y), math.floor(casa.z or 0)
                e.distancia, e.rumbo = Puente.rumbo(jugador, casa.x, casa.y)
            end
            t[#t + 1] = e
        end
    end
    return t
end

local function vecino(jugador, clave)
    for _, g in ipairs(Puente.vecinos(jugador)) do if g.clave == clave then return g end end
    return nil
end

--- Un mensaje por radio. Devuelve { ok, motivo }.
function Puente.decirles(jugador, clave, que)
    local g = vecino(jugador, clave)
    for _, d in ipairs(g and g.decir or {}) do
        if d.id == que then
            if d.motivo then return { ok = false, motivo = d.motivo } end
            return { ok = los().RadioDesk.send(jugador, clave, que) == true, motivo = "sinRespuesta" }
        end
    end
    return { ok = false, motivo = "cambio" }
end

--- Contesta a un asunto. frase: lo que dice el jugador.
function Puente.contestarles(jugador, clave, id, respuesta, frase)
    local g = vecino(jugador, clave)
    for _, a in ipairs(g and g.asuntos or {}) do
        if a.id == id then
            if g.sinVoz then return { ok = false, motivo = g.sinVoz } end
            for _, r in ipairs(a.respuestas) do
                if r.id == respuesta then
                    if r.nada then return { ok = false, motivo = "sinComida" } end
                    return { ok = los().RadioDesk.answer(jugador, clave, id, respuesta, frase) == true, motivo = "sinRespuesta" }
                end
            end
        end
    end
    return { ok = false, motivo = "cambio" }
end

return Puente
