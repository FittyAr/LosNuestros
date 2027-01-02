-- Sitios de la base que elige el jugador: puntos de quema para los cuerpos, puestos de guardia,
-- aparcamientos, mesas donde servir la comida y dónde refugiarse.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteLugares"
require "LosNuestros/LN_PuenteGuardia"

local Lugares = {}
LN.Lugares = Lugares

local MAXIMO = 5
local ENCIMA = 2 -- A menos de esto se está señalando el propio punto.
local JUNTOS = 6 -- Dos puntos más cerca que esto serían la misma pila.
local PEGADOS, FUERA = 2, 20 -- Puestos de guardia: separación y lejanía de la base.

local PLAZAS, ANCHO, CERCA_BASE = 5, 3, 60 -- Aparcamientos: cuántos, separación y lejanía de la base.

local MESAS = 3 -- Lugares para servir la comida.

local function datos() return LN.Estado.datos().lugares end

function Lugares.quema() return datos().quema end
function Lugares.guardia() return LN.Puente.puestos() end
function Lugares.aparcar() return datos().aparcar end
function Lugares.servir() return datos().servir end

local function aplicar() return LN.Puente.fijarQuema(datos().quema[1]) end

local function aqui(jugador, d)
    local x, y, z = tonumber(d.x) or jugador:getX(), tonumber(d.y) or jugador:getY(), tonumber(d.z) or jugador:getZ()
    return { x = math.floor(x), y = math.floor(y), z = math.floor(z), dir = d.dir }
end

-- En los que siguen, con solo no se añade nada: se dice si se podría. mueve: el número del que cambia de sitio, que no cuenta.
local function lleno(t, tope, mueve) return #t - (mueve and 1 or 0) >= tope end
local function junto(t, p, distancia, mueve)
    for i, q in ipairs(t) do if i ~= mueve and IsoUtils.DistanceTo(p.x, p.y, q.x, q.y) < distancia then return q end end
    return nil
end
local function guardar(t, p, mueve)
    if mueve then t[mueve] = p else t[#t + 1] = p end
end

local function ponerGuardia(p, solo, mueve)
    local t = Lugares.guardia()
    if not LN.Puente.tiene("guardias") or not LN.Puente.tiene("puestos") then return { ok = false, motivo = "noDisponible" } end
    if lleno(t, LN.Puente.topePuestos(), mueve) then return { ok = false, motivo = "muchosPuestos" } end
    for i, q in ipairs(t) do if i ~= mueve and IsoUtils.DistanceTo(p.x, p.y, q.x, q.y) < PEGADOS and p.z == q.z then return { ok = false, motivo = "puestoCerca" } end end
    if not LN.Puente.cercaDeBase(p, FUERA) then return { ok = false, motivo = "fueraBase" } end
    if solo then return { ok = true, dir = p.dir or LN.Puente.haciaFuera(p), motivo = LN.Puente.iluminado(p) == false and "sinLuz" or nil } end
    local ok
    if mueve then ok = LN.Puente.moverPuesto(t[mueve].id, p) else ok = LN.Puente.ponerPuesto(p, LN.T("Lugar_Uno_guardia", tostring(#t + 1))) end
    if not ok then return { ok = false, motivo = "noDisponible" } end
    return { ok = true, motivo = LN.Puente.iluminado(p) == false and "puestoOscuro" or nil }
end

local function ponerAparcar(p, solo, mueve)
    local t = datos().aparcar
    if not LN.Puente.tiene("aparcar") then return { ok = false, motivo = "noDisponible" } end
    if lleno(t, PLAZAS, mueve) then return { ok = false, motivo = "muchosAparcamientos" } end
    if junto(t, p, ANCHO, mueve) then return { ok = false, motivo = "aparcamientoCerca" } end
    if not LN.Puente.cercaDeBase(p, CERCA_BASE) then return { ok = false, motivo = "fueraBase" } end
    if not solo then guardar(t, p, mueve) end
    return { ok = true }
end

--- Dónde dejar el vehículo del viaje al volver a la base, en (x, y): un aparcamiento libre de los marcados, la calle más
-- cercana o, si no hay, ese punto.
function Lugares.dondeDejarlo(viaje, x, y)
    for _, p in ipairs(Lugares.aparcar()) do if not LN.Puente.sitioOcupado(p.x, p.y, viaje) then return p end end
    -- La del mapa no cambia. Los caminos que no figuran en él solo se ven al acercarse.
    if viaje.calle == nil then viaje.calle = LN.Puente.enCarretera(x, y) or false end
    return viaje.calle or LN.Puente.calleCerca(x, y) or { x = x, y = y }
end

-- La mesa de esa casilla o, si no hay, la de al lado: nadie se para encima de una.
local function mesaEn(p)
    if LN.Puente.hayMesa(p) then return p end
    for dx = -1, 1 do
        for dy = -1, 1 do
            local q = { x = p.x + dx, y = p.y + dy, z = p.z }
            if LN.Puente.hayMesa(q) then return q end
        end
    end
end

local function ponerServir(p, solo, mueve)
    local t = datos().servir
    if not LN.Puente.tiene("mesa") then return { ok = false, motivo = "noDisponible" } end
    if lleno(t, MESAS, mueve) then return { ok = false, motivo = "muchasMesas" } end
    if not LN.Puente.cercaDeBase(p, 0) then return { ok = false, motivo = "fueraBase" } end
    p = mesaEn(p)
    if not p then return { ok = false, motivo = "sinMesa" } end
    for i, q in ipairs(t) do if i ~= mueve and q.x == p.x and q.y == p.y and q.z == p.z then return { ok = false, motivo = "mesaPuesta" } end end
    if not solo then guardar(t, p, mueve) end
    return { ok = true }
end

--- Añade un punto en d.x, d.y, d.z o, sin ellos, donde está el jugador. Con d.probar solo dice si se puede.
-- Con d.mueve, el que tiene ese número pasa a estar ahí. Devuelve { ok, motivo, dir }.
function Lugares.poner(jugador, d)
    local p, mueve = aqui(jugador, d), d.mueve
    if mueve and d.cual ~= "refugio" and not Lugares.sitios(d.cual)[mueve] then return { ok = false, motivo = "noDisponible" } end
    if d.cual == "refugio" then
        if not d.probar then datos().refugio = p end
        return { ok = true }
    end
    if d.cual == "guardia" then return ponerGuardia(p, d.probar, mueve) end
    if d.cual == "aparcar" then return ponerAparcar(p, d.probar, mueve) end
    if d.cual == "servir" then return ponerServir(p, d.probar, mueve) end
    if d.cual ~= "quema" or not LN.Puente.tiene("quema") then return { ok = false, motivo = "noDisponible" } end
    local t = datos().quema
    if lleno(t, MAXIMO, mueve) then return { ok = false, motivo = "muchosPuntos" } end
    if junto(t, p, JUNTOS, mueve) then return { ok = false, motivo = "puntoCerca" } end
    if not d.probar then
        guardar(t, p, mueve)
        aplicar()
    end
    local fallo = LN.Puente.falloQuema(p)
    return { ok = true, motivo = fallo and "quema" .. fallo or nil }
end

--- Quita un punto de quema, un puesto de guardia, un aparcamiento o una mesa por su número, o el refugio. Sin puntos, vuelve a elegir LOS.
function Lugares.quitar(d)
    if d.cual == "refugio" then
        datos().refugio = nil
        return true
    end
    if d.cual == "guardia" then
        local p = Lugares.guardia()[d.n]
        return p ~= nil and LN.Puente.quitarPuesto(p.id)
    end
    if d.cual == "aparcar" or d.cual == "servir" then return table.remove(datos()[d.cual], d.n) ~= nil end
    if d.cual ~= "quema" or not datos().quema[d.n] then return false end
    table.remove(datos().quema, d.n)
    return aplicar()
end

--- Gira un puesto de guardia.
function Lugares.girar(n)
    local p = Lugares.guardia()[n]
    return p ~= nil and LN.Puente.girarPuesto(p)
end

--- Quita los sitios que cumplan fn(punto).
function Lugares.olvidar(fn)
    local d = datos()
    for _, p in ipairs(Lugares.guardia()) do if fn(p) then LN.Puente.quitarPuesto(p.id) end end
    for _, cual in ipairs({ "quema", "aparcar", "servir" }) do
        for i = #d[cual], 1, -1 do if fn(d[cual][i]) then table.remove(d[cual], i) end end
    end
    if d.refugio and fn(d.refugio) then d.refugio = nil end
    if LN.Puente.tiene("quema") then aplicar() end
end

local function distancia(jugador, p) return math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), p.x + 0.5, p.y + 0.5) + 0.5) end

--- Dónde están los de un tipo: { { x, y, z, dir } }.
function Lugares.sitios(cual)
    local t = {}
    local hay = cual == "guardia" and Lugares.guardia() or cual == "refugio" and { datos().refugio } or datos()[cual] or {}
    for i, p in ipairs(hay) do t[i] = { x = p.x, y = p.y, z = p.z or 0, dir = p.dir } end
    return t
end

--- Lo que hay en una casilla, para el menú del suelo; quemaCerca, el punto que hay al lado y se puede traer aquí: { quema, guardia, aparcar y servir = número, refugio, despensas, mesa }.
function Lugares.en(d)
    local t, r = {}, datos().refugio
    for i, p in ipairs(datos().quema) do
        local lejos = p.z == d.z and IsoUtils.DistanceTo(d.x, d.y, p.x, p.y) or JUNTOS
        if lejos < ENCIMA then t.quema, t.quemaCerca = i, nil elseif lejos < JUNTOS and not t.quema then t.quemaCerca = i end
    end
    for i, p in ipairs(Lugares.guardia()) do if IsoUtils.DistanceTo(d.x, d.y, p.x, p.y) < PEGADOS then t.guardia = i end end
    for i, p in ipairs(datos().aparcar) do if IsoUtils.DistanceTo(d.x, d.y, p.x, p.y) < ANCHO then t.aparcar = i end end
    for i, p in ipairs(datos().servir) do if d.x == p.x and d.y == p.y and d.z == p.z then t.servir = i end end
    t.mesa = LN.Puente.tiene("mesa") and LN.Puente.cercaDeBase(d, 0) and LN.Puente.hayMesa(d) == true
    t.despensas = LN.Puente.despensasEn(d.x, d.y, d.z)
    t.refugio = r ~= nil and IsoUtils.DistanceTo(d.x, d.y, r.x, r.y) < 2
    return t
end

--- Para la interfaz.
function Lugares.ver(jugador)
    local t, d = { quema = {}, guardia = {}, aparcar = {}, servir = {}, zonas = LN.Puente.zonasOscuras(jugador) }, datos()
    for i, p in ipairs(Lugares.guardia()) do t.guardia[i] = { nombre = p.nombre, dir = p.dir, fijo = p.quien ~= nil, distancia = distancia(jugador, p), x = p.x, y = p.y, z = p.z, quien = p.quien and LN.Puente.nombre(p.quien) or LN.Guardia.en(p), luz = LN.Puente.iluminado(p) } end
    for i, p in ipairs(d.aparcar) do t.aparcar[i] = { distancia = distancia(jugador, p), x = p.x, y = p.y, z = p.z or 0 } end
    for i, p in ipairs(d.servir) do t.servir[i] = { distancia = distancia(jugador, p), x = p.x, y = p.y, z = p.z, platos = LN.Puente.platosEn(p), quitada = LN.Puente.hayMesa(p) == false } end
    if d.refugio then t.refugio = { distancia = distancia(jugador, d.refugio), x = d.refugio.x, y = d.refugio.y, z = d.refugio.z } end
    if not LN.Puente.tiene("quema") then return t end
    for i, p in ipairs(d.quema) do t.quema[i] = { distancia = distancia(jugador, p), x = p.x, y = p.y, z = p.z, cuerpos = LN.Puente.cuerposEn(p), fallo = LN.Puente.falloQuema(p) } end
    if #d.quema > 0 then t.para = LN.Puente.paraQuemar() end
    return t
end

function Lugares.empezar()
    -- Hasta la 1.24 los puestos se guardaban aparte de los de Enhanced.
    for _, p in ipairs(LN.Puente.tiene("puestos") and datos().guardia or {}) do LN.Puente.ponerPuesto(p, LN.T("Lugar_Uno_guardia", tostring(#Lugares.guardia() + 1))) end
    if LN.Puente.tiene("puestos") then datos().guardia = nil end
    -- Se respeta el punto que ya hubieras puesto con el menú de LOS.
    local suyo = #datos().quema == 0 and LN.Puente.puntoQuema()
    if suyo then datos().quema[1] = suyo end
    LN.Puente.vigilarQuema(Lugares.quema)
end

return Lugares
