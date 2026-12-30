-- Volver a la base en vehículo. La orden sigue siendo la de siempre, trabajar en la base; aquí solo se
-- decide en qué van. El trayecto lo lleva LN.Viajes, igual que en las misiones.
--   regreso = { n, regreso = true, viaje, gente = { ["id"] = persona }, x, y, llego }

require "LosNuestros/LN_Vehiculos"
require "LosNuestros/LN_Viajes"

local Regresos = {}
LN.Regresos = Regresos

local LEJOS = 120 -- Más cerca, se llega antes andando que subiendo al coche.
local PASO_MS = 2000

function Regresos.abiertos() return LN.Estado.datos().regresos.abiertos end

local function vacia(s) for _ in pairs(s.gente) do return false end return true end

--- ¿Está cargado en el mundo y tan lejos de la base que merece la pena un vehículo?
function Regresos.compensa(id)
    local b = LN.Puente.puntoBase()
    if not b or not LN.Puente.tieneCuerpo(id) then return false end
    local p = LN.Puente.dondeEsta(id)
    return IsoUtils.DistanceTo(p.x, p.y, b.x, b.y) > LEJOS
end

--- Por qué estas personas no pueden volver en ese vehículo. nil si pueden.
function Regresos.impide(ids, jugador, cocheId)
    local b = LN.Puente.puntoBase()
    if not b then return "sinBase" end
    return LN.Puente.impideVuelta(ids, b.x, b.y, jugador, cocheId)
end

local function cerrar(s)
    local t = Regresos.abiertos()
    for i = #t, 1, -1 do if t[i] == s then table.remove(t, i) end end
    LN.Viajes.soltar(s, not s.llego and s.x and s or nil)
    LN.info("Regreso %d terminado: %s", s.n, s.llego and "en la base" or "sin llegar en vehiculo")
end

local function sacar(s, p)
    s.gente[tostring(p.id)] = nil
    if p.viajando then LN.Puente.bajarA(p.id, s.viaje) end
end

--- Otra orden: se olvida el vehículo.
function Regresos.dejar(id)
    local copia = {}
    for _, s in ipairs(Regresos.abiertos()) do copia[#copia + 1] = s end
    for _, s in ipairs(copia) do
        local p = s.gente[tostring(id)]
        if p then
            sacar(s, p)
            if vacia(s) then cerrar(s) end
        end
    end
end

--- Reparte a quienes acaban de recibir la orden de volver entre los vehículos que pueden usar.
-- cocheId: el que eligió el jugador; sin él, los marcados. Devuelve cuántos van en uno, cuántos
-- podrían haber ido y el motivo de los que no.
function Regresos.salir(ids, jugador, cocheId)
    local base, quedan = LN.Puente.puntoBase(), {}
    for _, id in ipairs(ids) do if LN.Puente.trabajaEnBase(id) and Regresos.compensa(id) then quedan[#quedan + 1] = id end end
    local total, van, motivo = #quedan, 0, nil
    while #quedan > 0 do
        local viaje, no = LN.Puente.viajeDeVuelta(quedan, base.x, base.y, jugador, cocheId)
        if not viaje then motivo = no break end
        local d, s = LN.Estado.datos().regresos, { regreso = true, viaje = viaje, gente = {} }
        d.numero = (d.numero or 0) + 1
        s.n = d.numero
        viaje.fase = "fuera"
        for _, id in ipairs(viaje.ids) do s.gente[tostring(id)] = { id = id } end
        table.insert(d.abiertos, s)
        LN.Viajes.paso(s)
        van = van + #viaje.ids
        local resto = {}
        for _, id in ipairs(quedan) do if not s.gente[tostring(id)] then resto[#resto + 1] = id end end
        quedan = resto
        LN.info("Regreso %d: %d en %s", s.n, #viaje.ids, viaje.modelo)
        if cocheId then break end
    end
    return van, total, motivo
end

local function revisar(s)
    local gente = {}
    for _, p in pairs(s.gente) do gente[#gente + 1] = p end
    for _, p in ipairs(gente) do
        local en = LN.Puente.esNuestro(p.id) and LN.Puente.dondeEsta(p.id)
        if en then s.x, s.y = en.x, en.y end
        if not en or p.andando then sacar(s, p)
        elseif p.viajando then if not LN.Puente.sigueDeViaje(p.id) then sacar(s, p) end
        elseif not LN.Puente.trabajaEnBase(p.id) then sacar(s, p)
        elseif LN.Puente.juntoABase(en.x, en.y) then
            sacar(s, p)
            if not s.llego and s.viaje.fase ~= "apie" and LN.Config.valor("AvisarSalidas") then LN.Puente.anunciar("salida", LN.T("Regreso_Llega", s.viaje.nombre)) end
            s.llego = true
        end
    end
    if vacia(s) or s.viaje.fase == "apie" then cerrar(s) else LN.Viajes.paso(s) end
end

local proximo = 0
function Regresos.paso(ahora)
    if ahora < proximo then return end
    proximo = ahora + PASO_MS
    local copia = {}
    for _, s in ipairs(Regresos.abiertos()) do copia[#copia + 1] = s end
    for _, s in ipairs(copia) do LN.cada("Regreso " .. s.n, revisar, s) end
end

function Regresos.empezar() proximo = 0 end

return Regresos
