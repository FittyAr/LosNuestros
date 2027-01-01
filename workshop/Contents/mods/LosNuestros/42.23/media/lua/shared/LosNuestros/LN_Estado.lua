-- Único dueño de los datos que se guardan con la partida.
-- La interfaz nunca lee ni escribe aquí: pide una copia por LN.Canal.

require "LosNuestros/LN_Nucleo"

local Estado = {}
LN.Estado = Estado

local ETIQUETA = "LosNuestros"
Estado.ESQUEMA = 29

-- Paso N: lleva los datos del esquema N-1 al N.
Estado.MIGRACIONES = {
    [1] = function(d) d.ajustes = d.ajustes or {} end,
    [2] = function(d)
        d.roles = d.roles or {}           -- [id] = { rol }
        d.traiciones = d.traiciones or {} -- horas de juego en las que rompiste una tregua
    end,
    [3] = function(d)
        d.conductas = d.conductas or {}   -- [id] = conducta elegida ante los zombis
        -- La pestaña sustituye al botón de encuentros.
        if d.ajustes.AvisoEncuentro == false then d.ajustes.Pestana = false end
        d.ajustes.AvisoEncuentro = nil
    end,
    [4] = function(d)
        d.busqueda = d.busqueda or { lista = {} }                       -- ver LN_Busqueda
        d.salidas = d.salidas or { numero = 0, abiertas = {}, informes = {} } -- ver LN_Salidas
    end,
    [5] = function(d)
        d.base = d.base or { gente = {}, reservas = {}, descanso = {} } -- ver LN_Base
    end,
    [6] = function(d) d.coches = d.coches or {} end, -- Coches guardados que esperan a que se cargue su sitio
    [7] = function(d)
        d.refugio = d.refugio or { gente = {} }  -- ver LN_Refugio
        d.lugares = d.lugares or { quema = {} }  -- ver LN_Lugares
        d.intocables = d.intocables or {}        -- vehículos de la base que no se vacían
    end,
    [8] = function(d)
        d.guardia = d.guardia or { gente = {}, libre = {} } -- ver LN_Guardia
        d.despensa = d.despensa or {}                       -- aviso: hora del último
    end,
    [9] = function(d)
        d.vehiculos = d.vehiculos or {}                 -- ver LN_Vehiculos
        d.regresos = d.regresos or { abiertos = {} }    -- ver LN_Regresos
    end,
    [10] = function(d) d.lugares.aparcar = d.lugares.aparcar or {} end, -- aparcamientos de la base
    [11] = function(d) d.carros = d.carros or {} end, -- ver LN_Carros
    [12] = function(d) d.almacen = d.almacen or { puestas = {}, cubos = {}, avisos = {} } end, -- ver LN_Almacen
    -- Las prioridades viven solo en la tabla de Enhanced: aquí queda qué rol se dio.
    [13] = function(d) for _, r in pairs(d.roles) do r.aplicadas = nil end end,
    [14] = function(d)
        d.lugares.servir = d.lugares.servir or {}  -- donde quiere el jugador que sirvan la comida
        d.despensa.mesas = d.despensa.mesas or {}  -- ["x,y,z"] = casillas con comida servida
    end,
    [15] = function(d)
        d.avisos = d.avisos or {} -- ver LN_Avisos
        d.radio = d.radio or {}   -- emisora: lo último que se supo de la de la base
    end,
    -- No decían qué caja de una pila eran ni qué se les puso: no se puede saber si siguen siendo del mod.
    [16] = function(d) d.almacen.puestas = {} end,
    [17] = function(d) d.existencias = d.existencias or { lista = {} } end, -- ver LN_Existencias
    [18] = function(d) d.formacion = d.formacion or { clases = {} } end, -- ver LN_Formacion
    [19] = function(d) d.animo = d.animo or { libres = {}, ultimo = {}, avisado = {} } end, -- ver LN_Animo
    [20] = function(d) d.obras = d.obras or { lista = {} } end, -- ver LN_Obras
    [21] = function(d) d.diplomacia = d.diplomacia or { niveles = {}, asuntos = {} } end, -- ver LN_Diplomacia
    [22] = function(d) d.equipo = d.equipo or { ropa = {}, llevar = {}, puesto = {} } end, -- ver LN_Equipo
    [23] = function(d) d.diario = d.diario or { gente = {}, muertes = {}, notas = {}, caidos = {} } end, -- ver LN_Diario
    [24] = function(d) d.mudanza = d.mudanza or { bultos = {}, quitar = {}, entregas = {} } end, -- ver LN_Mudanza
    [25] = function(d) d.despensa.platos, d.despensa.encargos = d.despensa.platos or {}, d.despensa.encargos or {} end, -- [plato] = hora del último, y los que pide el jugador; ver LN_Platos
    [26] = function(d) d.ocio = d.ocio or { rocolas = {}, gente = {}, maquinas = {}, vistas = {}, mios = {} } end, -- ver LN_Ocio
    [27] = function(d)
        d.bitacora = d.bitacora or { numero = 0, lista = {} } -- ver LN_Bitacora
        d.mapa = d.mapa or { numero = 0, notas = {}, ocultas = {} } -- ver LN_Notas
    end, -- viajes y notas del mapa
    [28] = function(d) d.ejercicio = d.ejercicio or {} end, -- días de ejercicio de cada persona; ver LN_Ejercicio
    [29] = function(d) 
        local m = d.mudanza
        -- Una mudanza empezada con la versión anterior: la base ya se había cambiado, así que solo queda traer.
        m.relevo = m.fase == "activa" or nil
        m.fase = m.fase == "activa" and "viajes" or m.fase == "contada" and "plan" or nil
        m.plazas, m.aparcar = m.plazas or {}, m.aparcar or {}
    end, -- mudanza con plan, sitios marcados y relevo; ver LN_Mudanza
}

function Estado.datos()
    local d = ModData.getOrCreate(ETIQUETA)
    local desde = d.esquema or 0
    if desde < Estado.ESQUEMA then
        for n = desde + 1, Estado.ESQUEMA do
            Estado.MIGRACIONES[n](d)
            d.esquema = n
        end
        LN.info("Datos de la partida en el esquema %d", Estado.ESQUEMA)
    end
    return d
end

return Estado
