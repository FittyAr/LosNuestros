-- Adaptador, parte de la ruta: siempre por carretera o camino, porque en el pasto y el bosque los vehículos se atascan.
-- LOS cobra 1 por cada trozo de carretera ancha, casi 3 si es estrecha, como un camino de ripio, y menos de 2 por el
-- campo que ve: con un camino al lado, corta por el pasto. Además recorta las curvas. Aquí el campo cuesta tanto que solo
-- se pisa para rodear un obstáculo, y al salir o al llegar si no hay camino hasta allí.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"
require "LosNuestros/LN_PuenteCultivos"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CELDA, CLAVE = 3, 100000 -- LOS busca por cuadros de 3 casillas y los nombra así: cx * CLAVE + cy.
local CALLE, SOLIDO = 1, 4     -- Cómo apunta LOS lo que ve en cada cuadro.
local CAMPO, ORILLA, FIRME = 40, 8, 2 -- Lo que cuesta un cuadro. La carretera, entre 1 y 3. Orilla: pegada a ella, para rodear algo.
local ANCHO_ORILLA = 2         -- En cuadros.
local PARADO, POSTE, LADO, PEGADO = 15, 2, 30, 2 -- Lo que se añade junto a un vehículo, un poste, al rozarlo o junto a algo sólido.
local MAS_CAMINOS = 100000     -- Cuadros que se recuerdan. Son unos 300 km de camino.

-- Los caminos que ya se vieron. Muchos de ripio no figuran en el mapa, y a lo lejos LOS los toma por campo.
local vistos, cuantos = {}, 0
local function recordar(k)
    if vistos[k] then return end
    if cuantos >= MAS_CAMINOS then
        for v in pairs(vistos) do vistos[v] = nil end
        cuantos = 0
    end
    vistos[k], cuantos = CALLE, cuantos + 1
end

local function esCampo(cx, cy)
    local sq = getCell():getGridSquare(cx * CELDA + 1, cy * CELDA + 1, 0)
    local suelo = sq and sq:getFloor()
    local dibujo = suelo and suelo:getSprite()
    local nombre = dibujo and dibujo:getName()
    return nombre ~= nil and string.find(nombre, "natural", 1, true) ~= nil
end

--- ¿Es pasto, bosque o tierra sin camino?
function Puente.campoEn(x, y) return esCampo(math.floor(x / CELDA), math.floor(y / CELDA)) end

local function hayCerca(ruta, k, ancho, que)
    for dx = -ancho * CLAVE, ancho * CLAVE, CLAVE do
        for dy = -ancho, ancho do
            local o = k + dx + dy
            if ruta.cells[o] == que and not ruta.guess[o] then return true end
        end
    end
    return false
end

local function coste(ruta, k, campo)
    local c, coches = FIRME, ruta.cars[k]
    if campo then c = hayCerca(ruta, k, ANCHO_ORILLA, CALLE) and ORILLA or CAMPO end
    if coches then c = c + (coches > 0 and PARADO or POSTE) end
    if ruta.sides[k] then c = c + LADO end
    return hayCerca(ruta, k, 1, SOLIDO) and c + PEGADO or c
end

-- LOS apunta en cells y en open lo que ve, y en costs lo que ya calculó: el coste del terreno abierto se le da hecho.
local function encarecer(ruta)
    local campo, vista = {}, ruta.view
    -- Lo anotado en el mapa: { [cuadro] = lo que se añade }. Lo pone LN_Notas.
    local caras = Puente.celdasCaras and Puente.celdasCaras() or {}
    setmetatable(ruta.cells, { __index = vistos, __newindex = function(t, k, v)
        rawset(t, k, v)
        if v == CALLE then recordar(k) end
    end })
    setmetatable(ruta.open, { __newindex = function(t, k, v)
        rawset(t, k, v)
        campo[k] = esCampo(vista.cx, vista.cy)
    end })
    setmetatable(ruta.costs, { __index = function(t, k)
        local mas, esCalle = caras[k], ruta.cells[k] ~= nil
        if (campo[k] == nil or esCalle) and not mas then return nil end
        local c = coste(ruta, k, not esCalle and campo[k] == true) + (mas or 0)
        rawset(t, k, c)
        return c
    end })
end

-- En una calle de ciudad LOS no recorta las curvas y apenas sale a lo que aún no ve: se le dice que lo es. Menos una vez,
-- al dar la ruta por buena: allí buscaría otra más larga en cuanto el vehículo esté aparcado fuera de la carretera.
local function comoEnCiudad(ruta, opciones)
    local o, preguntado = {}, false
    for k, v in pairs(opciones) do o[k] = v end
    o.town, o.porCarretera = nil, true
    return setmetatable(o, { __index = function(_, k)
        if k ~= "town" then return nil end
        if ruta.result and not preguntado then
            preguntado = true
            return false
        end
        return true
    end })
end

--- Solo para quien conduce de verdad y para nuestras guías. En la ciudad, LOS ya lo hace.
function Puente.preferirCarretera()
    local Ro = Puente.tiene("ruta") and los().Roads
    if not Ro or Ro.deLosNuestros then return end
    Ro.deLosNuestros = true
    local original = Ro.plan
    Ro.plan = function(x1, y1, x2, y2, opciones, intento)
        local ruta = original(x1, y1, x2, y2, opciones, intento)
        if opciones and (opciones.own or opciones.guia) then LN.intentar("Rodear los cultivos", Puente.rodearCultivos, ruta) end
        if opciones and (opciones.own or opciones.guia) and (opciones.porCarretera or not opciones.town) and LN.Config.valor("PorCarretera") then
            LN.intentar("Ruta por carretera", function()
                encarecer(ruta)
                -- Si la repite más ancha, las opciones ya vienen preparadas.
                if not opciones.porCarretera then ruta.opts = comoEnCiudad(ruta, opciones) end
            end)
        end
        return ruta
    end
end

--- Mientras vas en un vehículo se recuerda por dónde pasas: así saben volver por el mismo camino.
local AL_LADO = 1
function Puente.recordarCamino(jugador)
    local v = jugador and jugador:getVehicle()
    if not v or not LN.Config.valor("PorCarretera") then return end
    local cx, cy, calle = math.floor(v:getX() / CELDA), math.floor(v:getY() / CELDA), los().Roads.isStreet
    for dx = -AL_LADO, AL_LADO do
        for dy = -AL_LADO, AL_LADO do
            local k = (cx + dx) * CLAVE + cy + dy
            local sq = not vistos[k] and getCell():getGridSquare((cx + dx) * CELDA + 1, (cy + dy) * CELDA + 1, 0)
            if sq and calle(sq) then recordar(k) end
        end
    end
end

return Puente
