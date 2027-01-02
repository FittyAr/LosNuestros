-- De quién es cada vehículo y quién puede llevarlo.
--   vehiculos["clave"] = { uso, ids = { ["id"] = true }, nombre, x, y }
-- Usos: "grupo" (cualquiera), "mio" (solo el jugador), "gente" (solo esas personas) y "taller" (no viaja nadie en él: sirve
-- para entrenar mecánica y para sacar repuestos). Sin ficha: sin marcar.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuentePiezas"
require "LosNuestros/LN_PuenteTrayecto"
require "LosNuestros/LN_PuenteAparcar"

local Vehiculos = {}
LN.Vehiculos = Vehiculos

local USOS = { grupo = true, mio = true, gente = true, taller = true }

local function fichas() return LN.Estado.datos().vehiculos end

function Vehiculos.uso(clave)
    local f = fichas()[clave]
    return f and f.uso or nil
end

--- ¿Puede llevarlo esta persona? solo: lo elige el mod, no el jugador; entonces cuenta que esté marcado.
function Vehiculos.puede(clave, id, solo)
    local f = fichas()[clave]
    if not f then return not solo or LN.Config.valor("UsarSinMarcar") end
    return f.uso == "grupo" or (f.uso == "gente" and f.ids[tostring(id)] == true)
end

--- Si el mod puede contar con él para un viaje.
function Vehiculos.viaja(clave)
    local uso = Vehiculos.uso(clave)
    return uso ~= "mio" and uso ~= "taller"
end

function Vehiculos.hayTaller()
    for _, f in pairs(fichas()) do if f.uso == "taller" then return true end end
    return false
end

--- Los del taller que están a la vista: { { nombre, x, y } }.
function Vehiculos.taller()
    local t = {}
    if not Vehiculos.hayTaller() then return t end
    for clave, v in pairs(LN.Puente.cochesCargados()) do if Vehiculos.uso(clave) == "taller" then t[#t + 1] = { nombre = v.nombre, x = v.x, y = v.y } end end
    return t
end

--- Marca un vehículo. uso nil: sin marcar. ids: las personas, con uso "gente".
function Vehiculos.marcar(clave, uso, ids)
    local v = LN.Puente.cocheDe(clave)
    local f = fichas()[clave]
    if not (v or f) or (uso and not USOS[uso]) then return false end
    local quienes, hay = {}, false
    if uso == "gente" then
        for _, id in ipairs(ids or {}) do if LN.Puente.esNuestro(id) then quienes[tostring(id)], hay = true, true end end
        if not hay then uso = nil end
    end
    if v and uso then LN.Puente.abrirOlvidado(clave) end
    if v and (uso == "mio" or (f and f.uso == "mio")) then LN.Puente.respetarCoche(clave, uso == "mio") end
    fichas()[clave] = uso and { uso = uso, ids = quienes, nombre = v and v.nombre or f.nombre, x = v and v.x or f.x, y = v and v.y or f.y } or nil
    return true
end

--- Añade o quita a una persona de quienes pueden llevarlo.
function Vehiculos.alternar(clave, id)
    local f, ids, estaba = fichas()[clave], {}, false
    if f and f.uso == "gente" then
        for _, x in ipairs(LN.Puente.miembros()) do
            if f.ids[tostring(x)] then
                if x == id then estaba = true else ids[#ids + 1] = x end
            end
        end
    end
    if not estaba then ids[#ids + 1] = id end
    return Vehiculos.marcar(clave, "gente", ids)
end

--- Dónde se dejó uno que ya no está cargado.
function Vehiculos.anotar(clave, x, y)
    local f = fichas()[clave]
    if f then f.x, f.y = math.floor(x), math.floor(y) end
end

function Vehiculos.repasar()
    local hay = false
    for _ in pairs(fichas()) do hay = true end
    if not hay then return {} end
    local cargados = LN.Puente.cochesCargados()
    for clave, v in pairs(cargados) do Vehiculos.anotar(clave, v.x, v.y) end
    return cargados
end

--- Abre los marcados y los de la base que se quedaron cerrados con la llave dentro.
function Vehiculos.abrir()
    for clave, v in pairs(LN.Puente.cochesCargados()) do
        if fichas()[clave] or LN.Puente.juntoABase(v.x, v.y) then LN.Puente.abrirOlvidado(clave) end
    end
end

-- Minutos que le faltan al que viaja como dato. nil si va por el mundo o no va a ninguna parte.
local function faltan(viaje)
    local meta = viaje.datos and viaje[viaje.pagado or viaje.meta or "casa"]
    local en = meta and LN.Puente.dondeEsta(viaje.conductor)
    if not en then return nil end
    return math.max(1, math.floor(LN.Puente.duracion(IsoUtils.DistanceTo(en.x, en.y, meta.x, meta.y)) / 60 + 0.5))
end

local function nombres(f)
    local t = {}
    for _, id in ipairs(LN.Puente.miembros()) do if f.ids[tostring(id)] then t[#t + 1] = LN.Puente.nombre(id) end end
    return table.concat(t, ", ")
end

--- Los marcados, estén donde estén, y los que funcionan cerca del jugador.
function Vehiculos.ver(jugador)
    local t, ya, cargados = {}, {}, Vehiculos.repasar()
    local enViaje, minutos = {}, {}
    for _, lista in ipairs({ LN.Salidas.abiertas(), LN.Regresos.abiertos() }) do
        for _, s in ipairs(lista) do
            if s.viaje and s.viaje.fase ~= "apie" then
                local lleva = LN.Puente.nombre(s.viaje.conductor)
                enViaje[LN.Puente.claveViaje(s.viaje)] = lleva
                minutos[LN.Puente.claveViaje(s.viaje)] = s.regreso and faltan(s.viaje) or nil
                if s.viaje.remolque then enViaje[LN.Puente.claveViaje(s.viaje.remolque)] = lleva end
            end
        end
    end
    local function poner(clave, nombre, x, y, cerca)
        local f = fichas()[clave]
        ya[clave] = true
        t[#t + 1] = {
            clave = clave, nombre = nombre, uso = f and f.uso, gente = f and f.uso == "gente" and nombres(f) or nil, cerca = cerca, x = x, y = y,
            distancia = math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), x, y)), lleva = enViaje[clave], minutos = minutos[clave],
        }
    end
    for clave, f in pairs(fichas()) do
        local v = cargados[clave]
        poner(clave, f.nombre, v and v.x or f.x, v and v.y or f.y, v ~= nil)
    end
    for _, c in ipairs(LN.Puente.coches(jugador, LN.Config.valor("RadioCoche"))) do
        if not ya[c.clave] then poner(c.clave, c.nombre, c.x, c.y, true) end
    end
    table.sort(t, function(a, b)
        if a.distancia ~= b.distancia then return a.distancia < b.distancia end
        return a.clave < b.clave
    end)
    return t
end

--- Lo que necesita el menú de un vehículo.
function Vehiculos.menu(cocheId, jugador)
    local v = LN.Puente.cochePorId(cocheId)
    if not v then return nil end
    local f, gente = fichas()[v.clave], {}
    for _, id in ipairs(LN.Puente.miembros()) do
        local volveria = LN.Puente.juntoAlCoche(cocheId, id) and LN.Regresos.compensa(id)
        gente[#gente + 1] = {
            id = id, nombre = LN.Puente.nombre(id), puede = f ~= nil and f.uso == "gente" and f.ids[tostring(id)] == true,
            volveria = volveria, impide = volveria and LN.Regresos.impide({ id }, jugador, cocheId) or nil,
        }
    end
    return { clave = v.clave, nombre = v.nombre, uso = f and f.uso, gente = gente, volcado = LN.Puente.estaVolcado(cocheId) }
end

function Vehiculos.empezar() LN.Puente.vigilarPermisos(Vehiculos.puede) end

return Vehiculos
