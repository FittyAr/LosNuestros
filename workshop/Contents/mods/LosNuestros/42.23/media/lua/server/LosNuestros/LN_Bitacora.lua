-- Registro de viajes: por dónde fue cada vehículo, dónde se atascó, dónde paró y cómo acabó. Sirve para saber por qué un
-- viaje salió mal. Solo ve los viajes que ocurren cerca de ti: lejos, LOS no conduce de verdad. Se puede apagar.
--   datos = { numero, lista = { { n, nombre, coche, fecha, minutos, casillas, campo, como, porque, sucesos = { { que, x, y } }, puntos = { x1, y1, x2, y2... } } } }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteBitacora"
require "LosNuestros/LN_Notas"

local Bitacora = {}
LN.Bitacora = Bitacora

local CADA_MS = 1000
local GRACIA_MS = 20000    -- Entre dos tramos el vehículo se detiene: hasta aquí es el mismo viaje.
local GUARDA, SUCESOS, PUNTOS = 20, 30, 120
local CORTO = 15           -- Menos casillas que esto es una maniobra.
local LLEGA = 30
local PARADA_MS, PASTO = 10000, 10 -- Quieto cuánto tiempo y cuántas casillas por el campo para apuntarlo.
local PASO, GIRO = 4, 0.26 -- Cada cuántas casillas se mira el rumbo y cuánto debe cambiar para guardar otro punto.
local abiertos, proximo = {}, 0

local function datos() return LN.Estado.datos().bitacora end
local function hora() return getGameTime():getWorldAgeHours() end
local function fecha()
    local g = getGameTime()
    return string.format("%02d/%02d, %d h", g:getDayPlusOne(), g:getMonth() + 1, g:getHour())
end
local function distancia(x, y, a, b) return IsoUtils.DistanceTo(x, y, a, b) end

local function nombreDe(id) return id == LN.Puente.YO and LN.T("Viajes_Tu") or LN.Puente.nombre(id) end

-- De cada tres puntos interiores quedan dos: la ruta pierde detalle, no longitud.
local function aligerar(p)
    local t, n = {}, #p / 2
    for i = 1, n do if i == 1 or i == n or i % 3 ~= 0 then t[#t + 1], t[#t + 2] = p[i * 2 - 1], p[i * 2] end end
    return t
end

-- En recta se mueve el último punto; al girar se añade otro.
local function trazar(v, x, y)
    local p = v.puntos
    local n = #p
    if distancia(p[n - 1], p[n], x, y) < PASO then return end
    local rumbo = math.atan2(y - p[n], x - p[n - 1])
    local giro = v.rumbo and math.abs(rumbo - v.rumbo) or 9
    if giro > math.pi and giro < 9 then giro = 2 * math.pi - giro end
    if giro <= GIRO and n > 2 then p[n - 1], p[n] = math.floor(x), math.floor(y) return end
    p[n + 1], p[n + 2], v.rumbo = math.floor(x), math.floor(y), rumbo
    if #p > PUNTOS * 2 then v.puntos = aligerar(p) end
end

local function suceso(v, que, x, y)
    if #v.sucesos >= SUCESOS then return end
    v.sucesos[#v.sucesos + 1] = { que = que, x = math.floor(x), y = math.floor(y) }
    if LN.Config.valor("RegistroViajes") then LN.info("Viaje de %s: %s en %d,%d", v.nombre, que, x, y) end
end

local function abrir(m, ahora)
    return {
        id = m.id, clave = m.clave, nombre = nombreDe(m.id), coche = m.coche, fecha = fecha(), desde = hora(), visto = ahora, x = m.x, y = m.y,
        casillas = 0, campo = 0, sucesos = {}, puntos = { math.floor(m.x), math.floor(m.y) }, atasco = m.atasco,
    }
end

local function seguir(v, m, ahora)
    local d, pasa = distancia(v.x, v.y, m.x, m.y), ahora - v.visto
    v.porque = nil -- Siguió.
    v.casillas, v.x, v.y, v.visto, v.meta, v.sigue = v.casillas + d, m.x, m.y, ahora, m.meta or v.meta, m.sigue
    if m.campo then
        v.campo, v.seguido = v.campo + d, (v.seguido or 0) + d
        if v.seguido >= PASTO and not v.enCampo then
            v.enCampo = true
            suceso(v, "campo", m.x, m.y)
        end
    else v.seguido, v.enCampo = 0, false end
    v.quieto = d < 0.5 and (v.quieto or 0) + pasa or 0
    if v.quieto >= PARADA_MS and v.quieto - pasa < PARADA_MS then suceso(v, "parada", m.x, m.y) end
    if m.atasco and m.atasco ~= v.atasco then
        v.atasco = m.atasco
        suceso(v, "atasco", m.x, m.y)
        LN.Notas.atasco(m.id, m.x, m.y)
    end
    if m.perdido and not v.perdido then
        v.perdido = true
        suceso(v, "perdido", m.x, m.y)
    end
    trazar(v, m.x, m.y)
end

local function comoAcabo(v)
    if v.perdido then return "perdido" elseif v.sigue then return "siguio" end
    if v.meta and distancia(v.x, v.y, v.meta.x, v.meta.y) <= LLEGA then return "llego" end
    return LN.Puente.presente(v.id) and "corto" or "lejos"
end

local function cuenta(v, que)
    local n = 0
    for _, s in ipairs(v.sucesos) do if s.que == que then n = n + 1 end end
    return n
end

local function cerrar(v)
    abiertos[v.id] = nil
    if (v.casillas < CORTO and not v.porque) or not LN.Config.valor("RegistroViajes") then return end
    local d = datos()
    d.numero = d.numero + 1
    local e = {
        n = d.numero, nombre = v.nombre, coche = v.coche, fecha = v.fecha, minutos = math.floor((hora() - v.desde) * 60), casillas = math.floor(v.casillas), campo = math.floor(v.campo),
        como = comoAcabo(v), porque = v.porque, sucesos = v.sucesos, puntos = v.puntos,
    }
    table.insert(d.lista, 1, e)
    while #d.lista > GUARDA do table.remove(d.lista) end
    LN.info("Viaje %d de %s en %s: %d casillas, %d por el campo, %d atascos, %d paradas, %s", e.n, e.nombre, e.coche, e.casillas, e.campo, cuenta(e, "atasco"), cuenta(e, "parada"), e.como)
end

--- Tu personaje dejó de conducir sin que lo pidieras, o ni siquiera salió. viaje: el de LN_Conductor. porque: Conductor_Fin_*.
function Bitacora.fallo(viaje, porque)
    LN.info("Tu personaje deja de conducir: %s", porque)
    local en = LN.Puente.cocheEn(viaje)
    if not en or not LN.Config.valor("RegistroViajes") then return end
    local id, ahora = viaje.conductor, getTimestampMs()
    local v = abiertos[id] or abrir({ id = id, clave = viaje.clave, coche = viaje.nombre, x = en.x, y = en.y }, ahora)
    v.porque, abiertos[id] = porque, v
    suceso(v, "fallo", en.x, en.y)
end

--- En cada instante; mira una vez por segundo. Los atascos hacen falta también para las notas del mapa.
function Bitacora.paso(ahora)
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    if not LN.Config.valor("RegistroViajes") and not LN.Notas.activas() then abiertos = {} return end
    for _, m in ipairs(LN.Puente.enRuta()) do
        local v = abiertos[m.id]
        if v and v.clave ~= m.clave then
            cerrar(v)
            v = nil
        end
        if v then seguir(v, m, ahora) else abiertos[m.id] = abrir(m, ahora) end
    end
    local acabados = {}
    for _, v in pairs(abiertos) do if ahora - v.visto > GRACIA_MS then acabados[#acabados + 1] = v end end
    for _, v in ipairs(acabados) do cerrar(v) end
end

local function resumen(v, n, entero)
    return {
        n = n, nombre = v.nombre, coche = v.coche, fecha = v.fecha, minutos = v.minutos or math.floor((hora() - v.desde) * 60), casillas = math.floor(v.casillas), campo = math.floor(v.campo), como = v.como, porque = v.porque,
        atascos = cuenta(v, "atasco"), paradas = cuenta(v, "parada"), sucesos = entero and v.sucesos or nil, puntos = entero and v.puntos or nil,
    }
end

--- { apagado, lista }, primero los que están en marcha (n negativo). abierto: de cuál se dan los sucesos y la ruta.
function Bitacora.ver(abierto)
    local t = { apagado = not LN.Config.valor("RegistroViajes") or nil, lista = {} }
    if not t.apagado then for id, v in pairs(abiertos) do t.lista[#t.lista + 1] = resumen(v, -math.abs(id), -math.abs(id) == abierto) end end
    table.sort(t.lista, function(a, b) return a.n > b.n end)
    for _, v in ipairs(datos().lista) do t.lista[#t.lista + 1] = resumen(v, v.n, v.n == abierto) end
    return t
end

function Bitacora.vaciar()
    datos().lista = {}
    return true
end

function Bitacora.empezar() abiertos, proximo = {}, 0 end

return Bitacora
