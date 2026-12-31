-- Notas del mapa: lo que tú o los tuyos encuentran por el camino queda apuntado para todos. Las rutas por carretera lo
-- rodean, las misiones avisan si la zona lo contiene y el mapa lo enseña. Se corrigen solas: al volver a ver el sitio
-- despejado se borran, y con los días caducan. Quien no tiene voz ni radio lo cuenta al recuperar el contacto.
--   datos = { numero, notas = { { n, tipo, x, y, hora, cuantos, nombre, clave, nivel, quien, de } }, ocultas = { [clave] = true } }
--   quien: nombre de quien lo vio (nil: tú). de: su número, mientras no haya podido contarlo.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Avisos"
require "LosNuestros/LN_PuenteNotas"

local Notas = {}
LN.Notas = Notas

--   familia  las de una misma familia se funden    junta   a cuántas casillas son la misma
--   dura     cuántas veces los días del ajuste; sin ella no caduca
--   radio    casillas que conviene evitar          coste   cuánto se encarece pasar por ahí: rodear hasta ese número de cuadros
local TIPOS = {
    zombis = { familia = "zombis", junta = 25, dura = 1, radio = 12, coste = 12 },
    horda = { familia = "zombis", junta = 30, dura = 1, radio = 18, coste = 45, avisa = true },
    hostiles = { familia = "hostiles", junta = 25, dura = 1, radio = 20, coste = 40, avisa = true },
    base = { familia = "base", junta = 10, radio = 25, coste = 30, avisa = true },
    atasco = { familia = "atasco", junta = 12, dura = 4, radio = 5, coste = 25 },
    corte = { familia = "corte", junta = 15, dura = 4, radio = 6, coste = 60, avisa = true },
    caido = { familia = "caido", junta = 3 },
}
Notas.TIPOS = TIPOS

local HORDA = 25          -- Desde cuántos zombis es una horda.
local MAXIMO = 200
local CADA_MS = 700       -- Una cosa cada vez: zombis, gente, caminos y contarlo.
local DESPEJA = 15        -- A esta distancia se ve si ya no hay nadie.
local CONFIRMA_MS = 8000  -- Un corte se apunta si sigue ahí: un vehículo que pasa también tapa el camino.
local OLVIDA_MS = 60000
local HOSTILES = { hostile = true, raiders = true }
local CUADRO, CLAVE = 3, 100000 -- Los cuadros con los que LOS busca caminos.

local proximo, turno, vuelta, sospechas = 0, 0, 0, {}
local celdas = nil        -- Lo que se encarece, ya calculado; nil si algo cambió.

local function datos() return LN.Estado.datos().mapa end
local function hora() return getGameTime():getWorldAgeHours() end
local function distancia(a, x, y) return IsoUtils.DistanceTo(a.x, a.y, x, y) end

function Notas.activas() return LN.Config.valor("NotasMapa") == true end

--- La nota en una frase corta.
function Notas.titulo(e) return LN.T("Nota_" .. e.tipo, tostring(e.nombre or e.cuantos or ""), tostring(e.cuantos or "")) end

local function lugar(e) return { va = "lugar", x = e.x, y = e.y, z = 0, nombre = Notas.titulo(e) } end

local function contar(e)
    if e.quien and TIPOS[e.tipo].avisa and LN.Config.valor("NotasAviso") then LN.Puente.anunciar("peligro", LN.T("Nota_Aviso", e.quien, Notas.titulo(e)), nil, lugar(e)) end
end

local function buscar(e)
    local t = TIPOS[e.tipo]
    for i, o in ipairs(datos().notas) do
        if TIPOS[o.tipo].familia == t.familia and o.de == e.de then
            if e.clave and o.clave == e.clave then return o, i end
            if not e.clave and distancia(o, e.x, e.y) <= t.junta then return o, i end
        end
    end
    return nil
end

local function quitar(i)
    table.remove(datos().notas, i)
    celdas = nil
end

-- Si no caben, se va la más vieja de las que caducan.
local function hacerSitio()
    local t = datos().notas
    if #t < MAXIMO then return end
    local cual
    for i, e in ipairs(t) do if TIPOS[e.tipo].dura and (not cual or e.hora < t[cual].hora) then cual = i end end
    quitar(cual or 1)
end

local function guardar(e)
    local o = buscar(e)
    if not o then
        hacerSitio()
        local d = datos()
        d.numero = d.numero + 1
        e.n, celdas = d.numero, nil
        table.insert(d.notas, e)
        return e, true
    end
    if o.tipo ~= e.tipo or distancia(o, e.x, e.y) >= CUADRO or o.nivel ~= e.nivel then celdas = nil end
    local crece = o.tipo ~= e.tipo and e.tipo == "horda"
    if e.tipo == "atasco" then e.cuantos = (o.cuantos or 1) + (e.hora > o.hora and 1 or 0) end
    o.tipo, o.x, o.y, o.hora, o.cuantos, o.nombre, o.nivel, o.quien = e.tipo, e.x, e.y, e.hora, e.cuantos, e.nombre or o.nombre, e.nivel, e.quien
    return o, crece
end

--- Apunta algo. e: { tipo, x, y, cuantos, nombre, clave, nivel }. id: quién lo vio, nil si tú.
function Notas.anotar(e, id)
    if not Notas.activas() or (e.clave and datos().ocultas[e.clave]) or LN.Puente.juntoABase(e.x, e.y) then return nil end
    e.x, e.y, e.hora = math.floor(e.x), math.floor(e.y), hora()
    if id and id ~= LN.Puente.YO then
        e.quien = LN.Puente.nombre(id)
        if LN.Config.valor("ExigirContacto") and not LN.Puente.contacto(id, getSpecificPlayer(0)) then e.de = id end
    end
    local o, nueva = guardar(e)
    if nueva and not o.de then contar(o) end
    return o
end

function Notas.atasco(id, x, y) return Notas.anotar({ tipo = "atasco", x = x, y = y, cuantos = 1 }, id) end

--- Alguien murió. donde: { x, y } o nil.
function Notas.caido(nombre, donde) if donde and donde.x then Notas.anotar({ tipo = "caido", x = donde.x, y = donde.y, nombre = nombre }) end end

-- Lo que se mira ------------------------------------------------------------------------------

local function mirarZombis(jugador, ojos)
    local minimo = LN.Config.valor("NotasZombis")
    local grupos, cuantosEn = LN.Puente.multitudes(ojos, minimo)
    for _, g in ipairs(grupos) do Notas.anotar({ tipo = g.n >= HORDA and "horda" or "zombis", x = g.x, y = g.y, cuantos = g.n }, g.quien) end
    local t = datos().notas
    for i = #t, 1, -1 do
        local e = t[i]
        if TIPOS[e.tipo].familia == "zombis" then
            for _, o in ipairs(ojos) do
                if distancia(o, e.x, e.y) <= DESPEJA and cuantosEn(e.x, e.y) < minimo / 2 then
                    quitar(i)
                    break
                end
            end
        end
    end
end

local function mirarGente(jugador, ojos)
    local gente, casas = LN.Puente.ajenosVistos(jugador, ojos)
    local vistos = {}
    for _, g in ipairs(gente) do
        vistos[g.clave] = true
        Notas.anotar({ tipo = "hostiles", clave = g.clave, x = g.x, y = g.y, cuantos = g.n, nombre = g.nombre }, g.quien)
    end
    for _, c in ipairs(casas) do Notas.anotar({ tipo = "base", clave = c.clave, x = c.x, y = c.y, nombre = c.nombre, nivel = c.nivel }, c.quien) end
    local t = datos().notas
    for i = #t, 1, -1 do
        local e = t[i]
        if e.tipo == "hostiles" and not vistos[e.clave] and distancia(ojos[1], e.x, e.y) <= DESPEJA then quitar(i) end
    end
end

local function mirarCaminos(_, ojos, ahora)
    for _, o in ipairs(ojos) do
        for _, c in ipairs(LN.Puente.cortes(o)) do
            local k = math.floor(c.x / 10) .. "," .. math.floor(c.y / 10)
            local s = sospechas[k]
            if not s or ahora - s.visto > OLVIDA_MS then sospechas[k] = { desde = ahora, visto = ahora }
            else
                s.visto = ahora
                if ahora - s.desde >= CONFIRMA_MS then Notas.anotar({ tipo = "corte", x = c.x, y = c.y }, o.id) end
            end
        end
    end
    local t = datos().notas
    for i = #t, 1, -1 do
        local e = t[i]
        if e.tipo == "corte" then
            for _, o in ipairs(ojos) do
                if distancia(o, e.x, e.y) <= DESPEJA and LN.Puente.sigueCortado(e.x, e.y) == false then
                    quitar(i)
                    break
                end
            end
        end
    end
end

-- Lo que vio alguien sin contacto pasa a ser de todos cuando lo recupera, y se pierde con él si no vuelve.
local function repartir(jugador)
    local t, listas, nuestros = datos().notas, {}, {}
    for _, id in ipairs(LN.Puente.miembros()) do nuestros[id] = true end
    for i = #t, 1, -1 do
        local e = t[i]
        if e.de and (not nuestros[e.de] or LN.Puente.contacto(e.de, jugador)) then
            table.remove(t, i)
            if nuestros[e.de] then table.insert(listas, 1, e) end
        end
    end
    for _, e in ipairs(listas) do
        e.de = nil
        local vista = e.hora
        local o, nueva = guardar(e)
        o.hora = vista
        if nueva then contar(o) end
    end
end

local TAREAS = { mirarZombis, mirarGente, mirarCaminos, repartir }

--- En cada instante; hace una cosa cada vez y la siguiente al rato.
function Notas.paso(jugador, ahora)
    if ahora < proximo or not jugador or jugador:isDead() then return end
    proximo = ahora + CADA_MS
    if not Notas.activas() then return end
    turno = turno % #TAREAS + 1
    -- La misma persona hace la vuelta entera: si cambiara en cada tarea, siempre haría la misma.
    if turno == 1 then vuelta = vuelta + 1 end
    TAREAS[turno](jugador, turno < #TAREAS and LN.Puente.ojos(jugador, LN.Config.valor("NotasGente"), vuelta) or nil, ahora)
end

--- Cada diez minutos: caducan, se añaden las casas conocidas y se van las de quienes ya son amigos.
function Notas.repasar(jugador)
    if not Notas.activas() or not jugador then return end
    local dias, t = LN.Config.valor("NotasDias"), datos().notas
    for i = #t, 1, -1 do
        local e, fuera = t[i], false
        local dura = TIPOS[e.tipo].dura
        if dura and dias > 0 then fuera = hora() - e.hora > dias * dura * 24 end
        if e.tipo == "base" then
            local trato = LN.Puente.tratoCon(e.clave)
            fuera = trato == nil or trato == "friendly" or trato == "allied"
            if trato ~= e.nivel then e.nivel, celdas = trato, nil end
        end
        if fuera then quitar(i) end
    end
    for _, c in ipairs(LN.Puente.casasConocidas(jugador)) do Notas.anotar({ tipo = "base", clave = c.clave, x = c.x, y = c.y, nombre = c.nombre, nivel = c.nivel }) end
    for k, s in pairs(sospechas) do if getTimestampMs() - s.visto > OLVIDA_MS then sospechas[k] = nil end end
end

-- Para qué sirven -----------------------------------------------------------------------------

local function peligrosa(e)
    if e.de or not TIPOS[e.tipo].coste then return false end
    return e.tipo ~= "base" or HOSTILES[e.nivel] == true
end

--- { [cuadro] = lo que se encarece }, o nil si no hay que evitar nada.
function Notas.celdas()
    if not Notas.activas() or not LN.Config.valor("NotasEvitar") then return nil end
    if celdas then return celdas end
    celdas = {}
    for _, e in ipairs(datos().notas) do
        if peligrosa(e) then
            local t, cx, cy = TIPOS[e.tipo], math.floor(e.x / CUADRO), math.floor(e.y / CUADRO)
            local r = math.ceil(t.radio / CUADRO)
            for dx = -r, r do
                for dy = -r, r do
                    if dx * dx + dy * dy <= r * r then
                        local k = (cx + dx) * CLAVE + cy + dy
                        celdas[k] = math.max(celdas[k] or 0, t.coste)
                    end
                end
            end
        end
    end
    return celdas
end

local function frase(lista)
    if #lista == 0 then return nil end
    local t = {}
    for i, e in ipairs(lista) do if i <= 2 then t[i] = Notas.titulo(e) end end
    local s = table.concat(t, ", ")
    return #lista > 2 and LN.T("Nota_YMas", s, tostring(#lista - 2)) or s
end

--- Lo peligroso que hay anotado en una zona, en una frase. nil si nada.
function Notas.enZona(z)
    local t = {}
    for _, e in ipairs(Notas.activas() and datos().notas or {}) do
        local r = peligrosa(e) and e.tipo ~= "atasco" and e.tipo ~= "corte" and TIPOS[e.tipo].radio
        if r and e.x >= z.x1 - r and e.x <= z.x2 + r and e.y >= z.y1 - r and e.y <= z.y2 + r then t[#t + 1] = e end
    end
    return frase(t)
end

--- Lo mismo a lo largo de una ruta: { { x, y } }.
function Notas.enRuta(puntos)
    local t = {}
    for _, e in ipairs(Notas.activas() and datos().notas or {}) do
        if peligrosa(e) then
            for i = 1, #puntos - 1 do
                local a, b = puntos[i], puntos[i + 1]
                local dx, dy = b.x - a.x, b.y - a.y
                local l2 = dx * dx + dy * dy
                local k = l2 > 0 and math.max(0, math.min(1, ((e.x - a.x) * dx + (e.y - a.y) * dy) / l2)) or 0
                if distancia(e, a.x + dx * k, a.y + dy * k) <= TIPOS[e.tipo].radio then
                    t[#t + 1] = e
                    break
                end
            end
        end
    end
    return frase(t)
end

--- Para el mapa y el panel: { { n, tipo, x, y, titulo, quien, hace (horas), distancia, vieja (0 a 1) } }, las más cercanas primero.
function Notas.ver(jugador)
    local t, dias = {}, LN.Config.valor("NotasDias")
    if not Notas.activas() then return t end
    for _, e in ipairs(datos().notas) do
        if not e.de then
            local hace, dura = math.max(0, hora() - e.hora), TIPOS[e.tipo].dura
            t[#t + 1] = {
                n = e.n, tipo = e.tipo, x = e.x, y = e.y, titulo = Notas.titulo(e), quien = e.quien, hace = math.floor(hace), distancia = math.floor(distancia(e, jugador:getX(), jugador:getY())),
                vieja = dura and dias > 0 and math.min(1, hace / (dias * dura * 24)) or 0, amenaza = peligrosa(e),
            }
        end
    end
    table.sort(t, function(a, b)
        if a.distancia ~= b.distancia then return a.distancia < b.distancia end
        return a.n < b.n
    end)
    return t
end

--- La borras tú. La de una base no vuelve a salir.
function Notas.borrar(n)
    for i, e in ipairs(datos().notas) do
        if e.n == n then
            if e.tipo == "base" then datos().ocultas[e.clave] = true end
            quitar(i)
            return true
        end
    end
    return false
end

function Notas.empezar()
    proximo, turno, vuelta, sospechas, celdas = 0, 0, 0, {}, nil
    LN.Puente.celdasCaras, LN.Puente.avisoZona, LN.Puente.avisoRuta = Notas.celdas, Notas.enZona, Notas.enRuta
end

return Notas
