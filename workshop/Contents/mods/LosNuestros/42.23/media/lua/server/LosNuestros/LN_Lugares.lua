-- Sitios de la base que elige el jugador: puntos de quema para los cuerpos y dónde refugiarse.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteLugares"

local Lugares = {}
LN.Lugares = Lugares

local MAXIMO = 5
local JUNTOS = 6 -- Dos puntos más cerca que esto serían la misma pila.

local function datos() return LN.Estado.datos().lugares end

function Lugares.quema() return datos().quema end

local function aplicar() return LN.Puente.fijarQuema(datos().quema[1]) end

local function aqui(jugador, d)
    local x, y, z = tonumber(d.x) or jugador:getX(), tonumber(d.y) or jugador:getY(), tonumber(d.z) or jugador:getZ()
    return { x = math.floor(x), y = math.floor(y), z = math.floor(z) }
end

--- Añade un punto en d.x, d.y, d.z o, sin ellos, donde está el jugador. Devuelve { ok, motivo }.
function Lugares.poner(jugador, d)
    local p = aqui(jugador, d)
    if d.cual == "refugio" then
        datos().refugio = p
        return { ok = true }
    end
    if d.cual ~= "quema" or not LN.Puente.tiene("quema") then return { ok = false, motivo = "noDisponible" } end
    local t = datos().quema
    if #t >= MAXIMO then return { ok = false, motivo = "muchosPuntos" } end
    for _, q in ipairs(t) do if IsoUtils.DistanceTo(p.x, p.y, q.x, q.y) < JUNTOS then return { ok = false, motivo = "puntoCerca" } end end
    t[#t + 1] = p
    aplicar()
    local fallo = LN.Puente.falloQuema(p)
    return { ok = true, motivo = fallo and "quema" .. fallo or nil }
end

--- Quita un punto de quema por su número, o el refugio. Sin puntos, vuelve a elegir LOS.
function Lugares.quitar(d)
    if d.cual == "refugio" then
        datos().refugio = nil
        return true
    end
    if d.cual ~= "quema" or not datos().quema[d.n] then return false end
    table.remove(datos().quema, d.n)
    return aplicar()
end

local function distancia(jugador, p) return math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), p.x + 0.5, p.y + 0.5) + 0.5) end

--- Lo que hay en una casilla, para el menú del suelo: { quema = número, refugio }.
function Lugares.en(d)
    local t, r = {}, datos().refugio
    for i, p in ipairs(datos().quema) do if IsoUtils.DistanceTo(d.x, d.y, p.x, p.y) < JUNTOS then t.quema = i end end
    t.refugio = r ~= nil and IsoUtils.DistanceTo(d.x, d.y, r.x, r.y) < 2
    return t
end

--- Para la interfaz.
function Lugares.ver(jugador)
    local t, d = { quema = {} }, datos()
    if d.refugio then t.refugio = { distancia = distancia(jugador, d.refugio) } end
    if not LN.Puente.tiene("quema") then return t end
    for i, p in ipairs(d.quema) do t.quema[i] = { distancia = distancia(jugador, p), cuerpos = LN.Puente.cuerposEn(p), fallo = LN.Puente.falloQuema(p) } end
    if #d.quema > 0 then t.para = LN.Puente.paraQuemar() end
    return t
end

function Lugares.empezar()
    -- Se respeta el punto que ya hubieras puesto con el menú de LOS.
    local suyo = #datos().quema == 0 and LN.Puente.puntoQuema()
    if suyo then datos().quema[1] = suyo end
    LN.Puente.vigilarQuema(Lugares.quema)
end

return Lugares
