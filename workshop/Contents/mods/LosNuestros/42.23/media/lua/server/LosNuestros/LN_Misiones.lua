-- Misiones: varias personas a una zona del mapa, con la lista de búsqueda y una hora de regreso.
-- Es una salida (LN.Salidas) con zona, hora y conducta ante el peligro. Sus fases son
-- marcar la zona, ir, buscar, volver y terminar; las tres centrales se leen de LOS.

require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Busqueda"
require "LosNuestros/LN_PuenteMisiones"

local Misiones = {}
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

--- Sale el grupo. Devuelve cuántos.
function Misiones.salir(ids, zona, hora)
    local claves = {}
    for _, p in ipairs(LN.Busqueda.lista()) do claves[#claves + 1] = p.clave end
    LN.Puente.reabrirLugares(claves)
    local s = LN.Salidas.nueva("mision", LN.Busqueda.lista(), { zona = zona, hora = hora or nil, peligro = LN.Config.valor("PeligroMision") })
    local n = 0
    for _, id in ipairs(ids) do
        local ok, fue = LN.intentar("Enviar a " .. tostring(id), LN.Salidas.enviar, s, id, function() return LN.Puente.enviarZona(id, zona, hora) end)
        if ok and fue then n = n + 1 end
    end
    LN.info("Mision %d: salen %d de %d a %d,%d - %d,%d", s.n, n, #ids, zona.x1, zona.y1, zona.x2, zona.y2)
    LN.Puente.anunciar(LN.T(n == #ids and "Mision_Salen" or n > 0 and "Mision_SalenParte" or "Mision_NadieSale", tostring(n), tostring(#ids)))
    return n
end

--- Que vuelva alguien. En una misión, quien recibe el aviso se lo dice al resto.
function Misiones.volver(id)
    local s = LN.Salidas.deQuien(id)
    if s and s.origen == "mision" then
        s.volver = true
        return true
    end
    local como = LN.Puente.salidaDe(id)
    return como ~= nil and como.volviendo or LN.Puente.regresar(id)
end

local function enPeligro(como, salud, minimo)
    return como.perdido or como.refugiado or HERIDA[como.porque] or (salud or 1) < minimo
end

--- Se llama en cada revisión de una salida, antes de mirar si está completa.
local function alRevisar(s, jugador)
    if s.origen ~= "mision" then return end
    for _, p in pairs(s.gente) do
        local como, quien = LN.Puente.salidaDe(p.id), LN.Puente.integrante(p.id, jugador)
        if como and quien then
            if s.peligro == PRUDENTE and enPeligro(como, quien.salud, SALUD_GRUPO) then s.volver = true end
            if s.peligro == NORMAL and not como.volviendo and (quien.salud or 1) < SALUD_PROPIA then LN.Puente.regresar(p.id) end
        end
    end
    if s.peligro == PRUDENTE and s.perdidos then s.volver = true end
end

function Misiones.empezar() LN.Salidas.alRevisar = alRevisar end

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

--- Lo que muestra la página de misiones.
function Misiones.ver()
    local t = { grupos = LN.Puente.tiene("grupos") and LN.Puente.grupos() or {}, lista = #LN.Busqueda.lista(), salidas = {}, informes = LN.copiar(LN.Salidas.informes()) }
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
