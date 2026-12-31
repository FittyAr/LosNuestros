-- Misiones: varias personas a una zona del mapa, con la lista de búsqueda y una hora de regreso.
-- Es una salida (LN.Salidas) con zona, hora y conducta ante el peligro. Sus fases son
-- marcar la zona, ir, buscar, volver y terminar; las tres centrales se leen de LOS.

require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Busqueda"
require "LosNuestros/LN_PuenteMisiones"
require "LosNuestros/LN_Viajes"
require "LosNuestros/LN_Regresos"
require "LosNuestros/LN_Equipo"

local Misiones = { revisores = {} } -- revisores[origen](salida): salidas de otros que también van a una zona en coche.
LN.Misiones = Misiones

local PRUDENTE, NORMAL = 1, 2 -- Opciones de PeligroMision. La tercera, aguantar, no añade nada.
local HERIDA = { hurt = true, bitten = true }
local SALUD_GRUPO, SALUD_PROPIA = 0.7, 0.5
local NOMBRES = 3

--- Abre el mapa. enviar(zona, hora): lo que se hace al confirmar.
function Misiones.marcar(ids, enviar)
    local nombres = {}
    for i, id in ipairs(ids) do if i <= NOMBRES then nombres[i] = LN.Puente.nombre(id) end end
    local todos = table.concat(nombres, ", ")
    if #ids > NOMBRES then todos = LN.T("Mision_YMas", todos, tostring(#ids - NOMBRES)) end
    return LN.Puente.marcarZona({
        id = ids[1], corto = #ids == 1 and nombres[1] or LN.T("Mision_ElGrupo"), nombres = todos, hora = LN.Config.horaRegreso(), alMarcar = enviar,
    })
end

-- Coche ----------------------------------------------------------------------------------

local elegido -- Id del vehículo para la próxima misión. nil: a pie.

local function coches()
    if not LN.Puente.tiene("coches") then return {} end
    local t = {}
    for _, c in ipairs(LN.Puente.coches(getSpecificPlayer(0), LN.Config.valor("RadioCoche"))) do if LN.Vehiculos.uso(c.clave) ~= "mio" then t[#t + 1] = c end end
    return t
end

--- Pasa al coche siguiente o anterior; entre el último y el primero, a pie.
function Misiones.rotarCoche(sentido)
    local lista, i = coches(), 0
    for n, c in ipairs(lista) do if c.id == elegido then i = n end end
    i = (i + sentido) % (#lista + 1)
    elegido = i > 0 and lista[i].id or nil
    return true
end

--- El coche elegido para estas personas: { nombre, plazas, gasolina, conduce, suben } o { motivo }.
local function verCoche(ids)
    local lista = coches()
    local t = { hay = #lista }
    for _, c in ipairs(lista) do
        if c.id == elegido then
            t.nombre, t.plazas, t.gasolina = c.nombre, c.plazas, c.gasolina
            if #ids > 0 then
                local r, motivo = LN.Puente.repartir(c.id, ids, getSpecificPlayer(0))
                t.motivo = motivo
                if r then t.conduce, t.suben = LN.Puente.nombre(r.conductor), #r.ids end
            end
        end
    end
    if not t.nombre then elegido = nil end
    return t
end

--- Sale el grupo. Devuelve cuántos.
function Misiones.salir(ids, zona, hora)
    local viaje
    if elegido and #ids > 0 then
        local motivo
        viaje, motivo = LN.Puente.nuevoViaje(elegido, ids, math.floor((zona.x1 + zona.x2) / 2), math.floor((zona.y1 + zona.y2) / 2), getSpecificPlayer(0))
        if not viaje then
            LN.Puente.anunciar("salida", LN.T("Viaje_NoSale", LN.T("Motivo_" .. motivo)), nil, { va = "pagina", pagina = "misiones/vehiculos" })
            return 0
        end
        elegido = nil
    end
    local claves = {}
    for _, p in ipairs(LN.Busqueda.lista()) do claves[#claves + 1] = p.clave end
    LN.Puente.reabrirLugares(claves)
    local s = LN.Salidas.nueva("mision", LN.Busqueda.lista(), { zona = zona, hora = hora or nil, peligro = LN.Config.valor("PeligroMision") })
    if viaje then LN.Viajes.asignar(s, viaje) end
    local n = 0
    for _, id in ipairs(ids) do
        local ok, fue = LN.intentar("Enviar a " .. tostring(id), LN.Salidas.enviar, s, id, function() return LN.Puente.enviarZona(id, zona, hora) end)
        if ok and fue then n = n + 1 end
    end
    LN.info("Mision %d: salen %d de %d a %d,%d - %d,%d", s.n, n, #ids, zona.x1, zona.y1, zona.x2, zona.y2)
    LN.Puente.anunciar("salida", LN.T(n == #ids and "Mision_Salen" or n > 0 and "Mision_SalenParte" or "Mision_NadieSale", tostring(n), tostring(#ids)), nil, n > 0 and { va = "pagina", pagina = "misiones/curso" } or nil)
    return n
end

--- Que vuelva alguien. En una misión, quien recibe el aviso se lo dice al resto.
function Misiones.volver(id)
    local s = LN.Salidas.deQuien(id)
    if s and s.zona then
        s.volver = true
        return true
    end
    local como = LN.Puente.salidaDe(id)
    return como ~= nil and como.volviendo or LN.Puente.regresar(id)
end

local function enPeligro(id, como, salud, minimo)
    return LN.Puente.debeVolver(id) or como.perdido or como.refugiado or HERIDA[como.porque] or (salud or 1) < minimo
end

--- Se llama en cada revisión de una salida, antes de mirar si está completa.
local function alRevisar(s, jugador)
    if not s.zona then
        -- A por reservas salen solos, aunque Enhanced lo tome por una orden tuya si el trabajo automático está apagado.
        for _, p in pairs(s.origen == "reserva" and s.gente or {}) do
            local como = LN.Puente.salidaDe(p.id)
            if como and not como.volviendo and LN.Puente.debeVolver(p.id) then LN.Puente.regresar(p.id) end
        end
        return
    end
    if s.viaje then LN.cada("Coche de la mision", LN.Viajes.paso, s) end
    for _, p in pairs(s.gente) do
        local como, quien = LN.Puente.salidaDe(p.id), LN.Puente.integrante(p.id, jugador)
        if como and quien then
            if s.peligro == PRUDENTE and enPeligro(p.id, como, quien.salud, SALUD_GRUPO) then s.volver = true end
            if s.peligro == NORMAL and not como.volviendo and ((quien.salud or 1) < SALUD_PROPIA or LN.Puente.debeVolver(p.id)) then LN.Puente.regresar(p.id) end
        end
    end
    if s.peligro == PRUDENTE and s.perdidos then s.volver = true end
    if Misiones.revisores[s.origen] then Misiones.revisores[s.origen](s) end
end

function Misiones.empezar()
    elegido = nil
    LN.Salidas.alRevisar = alRevisar
    if LN.Puente.tiene("coches") then
        LN.Viajes.empezar()
        LN.Vehiculos.empezar()
        LN.Regresos.empezar()
        LN.Salidas.alPaso = LN.Viajes.reponer
    end
end

-- Grupos ------------------------------------------------------------------------------

--- Mete a estas personas en un grupo guardado o, si ya estaban todas, las saca.
function Misiones.agrupar(nombre, ids)
    if #ids == 0 then return false end
    local dentro, estan = {}, 0
    for _, g in ipairs(LN.Puente.grupos()) do if g.nombre == nombre then for _, id in ipairs(g.ids) do dentro[id] = true end end end
    for _, id in ipairs(ids) do if dentro[id] then estan = estan + 1 end end
    for _, id in ipairs(ids) do LN.Puente.fijarGrupo(id, estan < #ids and nombre or nil) end
    return true
end

function Misiones.nuevoGrupo(ids)
    local hay = {}
    for _, g in ipairs(LN.Puente.grupos()) do hay[g.nombre] = true end
    local n = 1
    while hay[LN.T("Mision_Grupo", tostring(n))] do n = n + 1 end
    local nombre = LN.T("Mision_Grupo", tostring(n))
    return LN.Puente.crearGrupo(nombre) and (#ids == 0 or Misiones.agrupar(nombre, ids))
end

--- Lo que muestra la página de misiones para las personas elegidas.
function Misiones.ver(ids)
    local yo = getSpecificPlayer(0)
    local t = { region = LN.Puente.regionEn(yo:getX(), yo:getY()), coche = verCoche(ids or {}), equipo = LN.Equipo.paraMision(), grupos = LN.Puente.tiene("grupos") and LN.Puente.grupos() or {}, lista = #LN.Busqueda.lista(), salidas = {}, informes = LN.copiar(LN.Salidas.informes()), vehiculos = LN.Puente.tiene("coches") and LN.Vehiculos.ver(yo) or nil }
    for _, s in ipairs(LN.Salidas.abiertas()) do t.salidas[#t.salidas + 1] = LN.Salidas.ver(s) end
    return t
end

--- Zonas de las misiones en curso, para el mapa.
function Misiones.zonas()
    local t = {}
    for _, s in ipairs(LN.Salidas.abiertas()) do
        if s.zona then t[#t + 1] = { n = s.n, zona = LN.copiar(s.zona) } end
    end
    return t
end

return Misiones
