-- Planos: conjuntos de piezas que se encargan de una vez, como un dormitorio, una casa o un corral. Aquí están las
-- medidas y el orden en que se levantan; encargarlos y repartir el trabajo es de LN_Obras.
--   cuartos: { x, y, ancho, alto } con suelo, techo y pared alrededor; las paredes comunes se comparten.
--   puertas, ventanas y abiertos: { x, y, "N" o "W" }, el borde norte u oeste de esa casilla.
--   muebles: { nombre en el juego, x, y, lado }. lado: 1 mira al oeste, 2 al norte, 3 al este y 4 al sur.

require "LosNuestros/LN_PuenteObras"

local Planos = {}
LN.Planos = Planos

local T, C, H = "Base.Plank", "Base.Nails", { "Base.Hammer", 1 }
local BISAGRA, POMO = "Base.Hinge", "Base.Doorknob"
local SUELO, MARCO, PARED, VENTANA = "WoodFloorLvl1", "WoodenWallFrame", "WoodenWallLvl1", "WoodenWindowFrameLvl1"
local VANO, PUERTA, VALLA, PORTON, ESCALERA = "WoodDoorFrameLvl1", "WoodenDoorLvl1", "WoodFenceLvl1", "WoodFenceGate", "Wood_Stairs"
local CAMA, MESA, SILLA, CAJONERA, ESTANTE, CAJON = "Wood_Bed", "Wood_TableLvl1", "Wood_Chair_Lvl1", "Wood_TableDrawerLvl1", "Wood_Bookcase_Lvl1", "Wood_Crate_Lvl1"
local COMEDERO, COMEDEROS, GALLINERO = "FeedingTroughSimple", "FeedingTroughDouble", "ChickenHutch"

Planos.MATERIALES = {
    [SUELO] = { H, { T, 1 }, { C, 1 } }, [MARCO] = { H, { T, 2 }, { C, 2 } }, [PARED] = { H, { T, 2 }, { C, 4 } }, [VENTANA] = { H, { T, 2 }, { C, 4 } },
    [VANO] = { H, { T, 4 }, { C, 4 } }, [PUERTA] = { H, { T, 4 }, { C, 4 }, { BISAGRA, 2 }, { POMO, 1 } }, [VALLA] = { H, { T, 2 }, { C, 2 } },
    [PORTON] = { H, { T, 4 }, { C, 4 }, { BISAGRA, 2 }, { POMO, 1 } }, [ESCALERA] = { H, { T, 13 }, { C, 8 } }, [CAMA] = { H, { T, 6 }, { C, 4 }, { "Base.Mattress", 1 } },
    [MESA] = { H, { T, 4 }, { C, 4 } }, [SILLA] = { H, { T, 2 }, { C, 2 } }, [CAJONERA] = { H, { T, 4 }, { C, 4 } }, [ESTANTE] = { H, { T, 4 }, { C, 4 } }, [CAJON] = { H, { T, 4 }, { C, 4 } },
    [COMEDERO] = { H, { T, 2 }, { C, 2 } }, [COMEDEROS] = { H, { T, 4 }, { C, 2 } }, [GALLINERO] = { H, { T, 5 }, { C, 5 } },
}

-- Las que se pueden mirar por los cuatro lados; las demás solo tienen dos caras y al darles la vuelta se quedan igual.
local CUATRO = { [SILLA] = true, [CAJONERA] = true, [ESTANTE] = true }

--- Añadir un plano es añadir una fila y su texto Obra_.
Planos.LISTA = {
    { id = "suelo", grupo = "estructura", ancho = 4, alto = 4, plantas = { { suelos = { { 0, 0, 4, 4 } } } } },
    { id = "cobertizo", grupo = "estructura", ancho = 4, alto = 3, plantas = { { cuartos = { { 0, 0, 4, 3 } }, abiertos = { { 0, 3, "N" }, { 1, 3, "N" }, { 2, 3, "N" }, { 3, 3, "N" } } } } },
    { id = "caseta", grupo = "estructura", ancho = 3, alto = 3, plantas = { {
        cuartos = { { 0, 0, 3, 3 } }, puertas = { { 1, 3, "N" } }, ventanas = { { 1, 0, "N" }, { 0, 1, "W" }, { 3, 1, "W" } }, muebles = { { SILLA, 0, 0, 4 } },
    } } },
    { id = "torre", grupo = "estructura", ancho = 4, alto = 5, plantas = {
        { cuartos = { { 0, 0, 4, 5 } }, puertas = { { 3, 5, "N" } }, ventanas = { { 4, 2, "W" } }, escalera = { 0, 1 } },
        { vallas = { { 0, 0, 4, 5 } } },
    } },

    { id = "dormitorio", grupo = "ambientes", ancho = 4, alto = 4, plantas = { {
        cuartos = { { 0, 0, 4, 4 } }, puertas = { { 1, 4, "N" } }, ventanas = { { 0, 1, "W" }, { 4, 1, "W" } },
        muebles = { { CAMA, 0, 0, 4 }, { CAMA, 2, 0, 4 }, { ESTANTE, 0, 2, 3 }, { CAJON, 3, 3, 4 } },
    } } },
    { id = "dormitorios", grupo = "ambientes", ancho = 6, alto = 5, plantas = { {
        cuartos = { { 0, 0, 6, 5 } }, puertas = { { 3, 5, "N" } }, ventanas = { { 0, 1, "W" }, { 6, 1, "W" } },
        muebles = { { CAMA, 0, 0, 4 }, { CAMA, 2, 0, 4 }, { CAMA, 4, 0, 4 }, { CAMA, 0, 2, 4 }, { CAMA, 4, 2, 4 }, { CAJON, 0, 4, 4 }, { CAJON, 5, 4, 4 } },
    } } },
    { id = "enfermeria", grupo = "ambientes", ancho = 5, alto = 4, plantas = { {
        cuartos = { { 0, 0, 5, 4 } }, puertas = { { 2, 4, "N" } }, ventanas = { { 2, 0, "N" } },
        muebles = { { CAMA, 0, 0, 4 }, { CAMA, 3, 0, 4 }, { CAJONERA, 0, 3, 2 }, { ESTANTE, 4, 3, 2 } },
    } } },
    { id = "comedor", grupo = "ambientes", ancho = 6, alto = 5, plantas = { {
        cuartos = { { 0, 0, 6, 5 } }, puertas = { { 5, 5, "N" } }, ventanas = { { 0, 2, "W" }, { 6, 2, "W" } },
        muebles = { { MESA, 2, 2, 4 }, { SILLA, 2, 1, 4 }, { SILLA, 3, 1, 4 }, { SILLA, 2, 3, 2 }, { SILLA, 3, 3, 2 }, { CAJONERA, 0, 0, 4 }, { CAJONERA, 1, 0, 4 }, { ESTANTE, 5, 0, 4 }, { CAJON, 0, 4, 4 } },
    } } },
    { id = "taller", grupo = "ambientes", ancho = 5, alto = 4, plantas = { {
        cuartos = { { 0, 0, 5, 4 } }, puertas = { { 2, 4, "N" } }, ventanas = { { 5, 2, "W" } },
        muebles = { { CAJONERA, 0, 0, 4 }, { CAJONERA, 1, 0, 4 }, { CAJONERA, 2, 0, 4 }, { ESTANTE, 4, 0, 4 }, { SILLA, 1, 1, 2 }, { CAJON, 0, 3, 4 }, { CAJON, 4, 3, 4 } },
    } } },
    { id = "despensa", grupo = "ambientes", ancho = 5, alto = 4, plantas = { {
        cuartos = { { 0, 0, 5, 4 } }, puertas = { { 2, 4, "N" } },
        muebles = { { ESTANTE, 0, 0, 4 }, { ESTANTE, 1, 0, 4 }, { ESTANTE, 2, 0, 4 }, { CAJON, 3, 0, 4 }, { CAJON, 4, 0, 4 }, { CAJON, 0, 3, 4 }, { CAJON, 4, 3, 4 } },
    } } },

    { id = "basechica", grupo = "bases", ancho = 8, alto = 6, plantas = { {
        cuartos = { { 0, 0, 4, 3 }, { 4, 0, 4, 3 }, { 0, 3, 8, 3 } }, puertas = { { 1, 3, "N" }, { 5, 3, "N" }, { 3, 6, "N" } }, ventanas = { { 0, 1, "W" }, { 0, 4, "W" }, { 8, 4, "W" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { CAMA, 2, 0, 4 }, { ESTANTE, 4, 0, 4 }, { ESTANTE, 5, 0, 4 }, { ESTANTE, 6, 0, 4 }, { CAJON, 7, 0, 4 }, { CAJON, 7, 1, 4 },
            { MESA, 5, 4, 4 }, { SILLA, 5, 5, 2 }, { SILLA, 6, 5, 2 }, { CAJONERA, 0, 5, 2 }, { CAJONERA, 1, 5, 2 }, { ESTANTE, 0, 3, 3 },
        },
    } } },
    { id = "basemedia", grupo = "bases", ancho = 12, alto = 9, plantas = { {
        cuartos = { { 0, 0, 6, 4 }, { 6, 0, 6, 4 }, { 0, 4, 7, 5 }, { 7, 4, 5, 5 } },
        puertas = { { 3, 4, "N" }, { 8, 4, "N" }, { 7, 6, "W" }, { 3, 9, "N" }, { 9, 9, "N" } }, ventanas = { { 0, 1, "W" }, { 8, 0, "N" }, { 0, 6, "W" }, { 12, 1, "W" }, { 12, 6, "W" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { CAMA, 2, 0, 4 }, { CAMA, 4, 0, 4 }, { CAMA, 0, 2, 4 }, { CAMA, 4, 2, 4 }, { CAMA, 6, 0, 4 }, { CAMA, 10, 0, 4 }, { CAJONERA, 6, 3, 2 }, { ESTANTE, 11, 3, 2 },
            { MESA, 2, 6, 4 }, { SILLA, 2, 5, 4 }, { SILLA, 3, 5, 4 }, { SILLA, 2, 7, 2 }, { SILLA, 3, 7, 2 }, { CAJONERA, 0, 4, 4 }, { CAJONERA, 1, 4, 4 }, { ESTANTE, 0, 8, 2 }, { CAJON, 6, 8, 4 },
            { CAJONERA, 10, 4, 4 }, { CAJONERA, 11, 4, 4 }, { ESTANTE, 7, 8, 2 }, { CAJON, 11, 7, 4 }, { CAJON, 11, 8, 4 },
        },
    } } },
    { id = "basegrande", grupo = "bases", ancho = 12, alto = 9, plantas = {
        {
            cuartos = { { 0, 0, 7, 9 }, { 7, 0, 5, 4 }, { 7, 4, 5, 5 } }, escalera = { 0, 1 },
            puertas = { { 7, 2, "W" }, { 7, 6, "W" }, { 3, 9, "N" } }, ventanas = { { 0, 6, "W" }, { 5, 9, "N" }, { 12, 6, "W" } },
            muebles = {
                { MESA, 3, 4, 4 }, { SILLA, 3, 3, 4 }, { SILLA, 4, 3, 4 }, { SILLA, 3, 5, 2 }, { SILLA, 4, 5, 2 }, { CAJONERA, 2, 0, 4 }, { CAJONERA, 3, 0, 4 }, { ESTANTE, 5, 0, 4 },
                { ESTANTE, 8, 0, 4 }, { ESTANTE, 9, 0, 4 }, { ESTANTE, 10, 0, 4 }, { CAJON, 11, 0, 4 }, { CAJON, 11, 3, 4 }, { CAJONERA, 10, 8, 2 }, { CAJONERA, 11, 8, 2 }, { CAJON, 7, 8, 4 }, { CAJON, 11, 4, 4 },
            },
        },
        {
            cuartos = { { 0, 0, 3, 9 }, { 3, 0, 5, 5 }, { 8, 0, 4, 5 }, { 3, 5, 9, 4 } },
            puertas = { { 3, 1, "W" }, { 9, 5, "N" }, { 3, 7, "W" } }, ventanas = { { 0, 6, "W" }, { 5, 0, "N" }, { 9, 0, "N" }, { 12, 7, "W" }, { 7, 9, "N" } },
            muebles = {
                { CAMA, 4, 0, 4 }, { CAMA, 6, 0, 4 }, { CAMA, 6, 3, 4 }, { CAMA, 8, 0, 4 }, { CAMA, 10, 0, 4 }, { CAMA, 10, 2, 4 }, { CAMA, 4, 5, 4 }, { CAMA, 6, 5, 4 },
                { CAJONERA, 5, 8, 2 }, { ESTANTE, 7, 8, 2 }, { CAJON, 11, 8, 4 }, { CAJON, 2, 8, 4 },
            },
        },
    } },

    -- zona: al terminar queda marcado como zona de animales. cubiertos: con techo y pared en lugar de valla.
    { id = "corralaves", grupo = "corrales", ancho = 6, alto = 5, zona = true, plantas = { { vallas = { { 0, 0, 6, 5 } }, portones = { { 3, 5, "N" } }, muebles = { { GALLINERO, 0, 0, 1 }, { COMEDERO, 4, 0, 4 } } } } },
    { id = "corralcerdos", grupo = "corrales", ancho = 7, alto = 6, zona = true, plantas = { {
        vallas = { { 0, 0, 7, 6 } }, portones = { { 3, 6, "N" } }, cubiertos = { { 4, 0, 3, 2 } }, muebles = { { COMEDEROS, 0, 0, 4 }, { COMEDERO, 3, 0, 4 } },
    } } },
    { id = "corralovejas", grupo = "corrales", ancho = 8, alto = 7, zona = true, plantas = { {
        vallas = { { 0, 0, 8, 7 } }, portones = { { 3, 7, "N" } }, cubiertos = { { 5, 0, 3, 3 } }, muebles = { { COMEDERO, 0, 0, 4 }, { COMEDERO, 2, 0, 4 } },
    } } },
    { id = "corralvacas", grupo = "corrales", ancho = 10, alto = 8, zona = true, plantas = { {
        vallas = { { 0, 0, 10, 8 } }, portones = { { 4, 8, "N" } }, cubiertos = { { 6, 0, 4, 3 } }, muebles = { { COMEDEROS, 0, 0, 4 }, { COMEDEROS, 3, 0, 4 } },
    } } },
}
local por = {}
for _, p in ipairs(Planos.LISTA) do por[p.id] = p end

function Planos.de(id) return por[id] end

-- Las piezas, en su orden ------------------------------------------------------------------------------

-- El orden dentro de cada planta. Los techos son el suelo de la de arriba, puesto desde abajo.
local FASE = { suelo = 1, marco = 2, vano = 3, pared = 3, valla = 3, escalera = 4, techo = 5, porton = 6, puerta = 6, mueble = 7 }

local function clave(x, y, lado) return x .. "," .. y .. "," .. lado end
local function cadaCasilla(r, f) for y = r[2], r[2] + r[4] - 1 do for x = r[1], r[1] + r[3] - 1 do f(x, y) end end end
local function cadaBorde(r, f)
    for x = r[1], r[1] + r[3] - 1 do
        f(x, r[2], 2)
        f(x, r[2] + r[4], 2)
    end
    for y = r[2], r[2] + r[4] - 1 do
        f(r[1], y, 1)
        f(r[1] + r[3], y, 1)
    end
end

local function indice(lista)
    local t = {}
    for _, b in ipairs(lista or {}) do t[clave(b[1], b[2], b[3] == "N" and 2 or 1)] = true end
    return t
end

local function planta(t, d, nivel, arriba)
    local function pon(clase, que, x, y, lado, z) t[#t + 1] = { clase = clase, que = que, x = x, y = y, z = z or nivel, lado = lado or 1, orden = nivel * 10 + FASE[clase] } end
    local puertas, ventanas, abiertos, portones, hechos, hueco = indice(d.puertas), indice(d.ventanas), indice(d.abiertos), indice(d.portones), {}, {}
    local function muro(x, y, lado)
        local k = clave(x, y, lado)
        if hechos[k] or abiertos[k] then return end
        hechos[k] = true
        if puertas[k] then
            pon("vano", VANO, x, y, lado)
            return pon("puerta", PUERTA, x, y, lado)
        end
        pon("marco", MARCO, x, y, lado)
        pon("pared", ventanas[k] and VENTANA or PARED, x, y, lado)
    end
    if d.escalera then
        pon("escalera", ESCALERA, d.escalera[1], d.escalera[2], 1)
        for i = 0, 2 do hueco[clave(d.escalera[1], d.escalera[2] + i, 0)] = true end
    end
    local function techo(r) cadaCasilla(r, function(x, y) if not hueco[clave(x, y, 0)] then pon("techo", SUELO, x, y, 1, nivel + 1) end end) end
    for _, r in ipairs(d.suelos or {}) do cadaCasilla(r, function(x, y) pon("suelo", SUELO, x, y) end) end
    for _, r in ipairs(d.cuartos or {}) do
        if nivel == 0 then cadaCasilla(r, function(x, y) pon("suelo", SUELO, x, y) end) end
        cadaBorde(r, muro)
        techo(r)
    end
    -- Lo cubierto de un corral lleva pared donde iría la valla.
    local valla = {}
    for _, r in ipairs(d.vallas or {}) do cadaBorde(r, function(x, y, lado) valla[clave(x, y, lado)] = true end) end
    for _, r in ipairs(d.cubiertos or {}) do
        cadaBorde(r, function(x, y, lado) if valla[clave(x, y, lado)] then muro(x, y, lado) end end)
        techo(r)
    end
    for _, r in ipairs(d.vallas or {}) do
        cadaBorde(r, function(x, y, lado)
            local k = clave(x, y, lado)
            if hechos[k] then return end
            hechos[k] = true
            pon(portones[k] and "porton" or "valla", portones[k] and PORTON or VALLA, x, y, lado)
        end)
    end
    for _, m in ipairs(d.muebles or {}) do pon("mueble", m[1], m[2], m[3], m[4]) end
end

local BORDE = { marco = true, pared = true, vano = true, puerta = true, valla = true, porton = true }

-- Media vuelta: lo que estaba al norte pasa al sur.
local function volver(p, ancho, alto)
    if BORDE[p.clase] then
        if p.lado == 2 then p.x, p.y = ancho - 1 - p.x, alto - p.y else p.x, p.y = ancho - p.x, alto - 1 - p.y end
        return
    end
    local a, b = 1, 1
    if p.clase == "mueble" then
        for _, c in ipairs(LN.Puente.ocupa(p.que, p.lado)) do a, b = math.max(a, c.x + 1), math.max(b, c.y + 1) end
        if CUATRO[p.que] then p.lado = (p.lado + 1) % 4 + 1 end
    end
    p.x, p.y = ancho - p.x - a, alto - p.y - b
end

local OTRO = { 2, 1, 4, 3 }

-- Cambia el norte por el oeste.
local function tumbar(p) p.x, p.y, p.lado = p.y, p.x, OTRO[p.lado] end

--- De cuántas formas se puede poner. El juego solo tiene escaleras que suben al norte o al oeste.
function Planos.giros(id)
    for _, d in ipairs(por[id].plantas) do if d.escalera then return 2 end end
    return 4
end

--- ancho y alto, según cómo se ponga.
function Planos.medidas(id, lado)
    local p = por[id]
    if lado % 2 == 0 then return p.alto, p.ancho end
    return p.ancho, p.alto
end

local hechas = {}
--- Las piezas de un plano desde su esquina, en el orden en que se levantan: { { clase, que, x, y, z, lado, orden } }.
-- orden: la fase; una no empieza hasta que acaba la anterior.
function Planos.piezas(id, lado)
    lado = math.min(math.max(lado or 1, 1), Planos.giros(id))
    if hechas[id .. lado] then return hechas[id .. lado] end
    local p, t = por[id], {}
    for i, d in ipairs(p.plantas) do planta(t, d, i - 1) end
    for i, q in ipairs(t) do q.i = i end
    table.sort(t, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.i < b.i end)
    for _, q in ipairs(t) do
        if lado > 2 then volver(q, p.ancho, p.alto) end
        if lado % 2 == 0 then tumbar(q) end
        q.i = nil
    end
    hechas[id .. lado] = t
    return t
end

local OCULTA = { marco = true, techo = true, suelo = true }
--- Si una pieza se enseña antes de construirla: el suelo, los armazones y los techos taparían lo demás.
function Planos.seVe(id, p) return not OCULTA[p.clase] or por[id].plantas[1].suelos ~= nil end

--- Las piezas que se enseñan al ponerlo, desde su esquina.
function Planos.vista(id, lado)
    if not por[id] then return nil end
    local t = {}
    for _, p in ipairs(Planos.piezas(id, lado)) do if Planos.seVe(id, p) then t[#t + 1] = { que = p.que, x = p.x, y = p.y, z = p.z, lado = p.lado } end end
    return t
end

--- Los tipos de pieza de un plano, sin repetir.
function Planos.tipos(id)
    local p = por[id]
    if not p.tipos then
        local visto = {}
        p.tipos = {}
        for _, q in ipairs(Planos.piezas(id, 1)) do if not visto[q.que] then visto[q.que], p.tipos[#p.tipos + 1] = true, q.que end end
    end
    return p.tipos
end

--- La suma de lo que piden unas piezas, con la forma de los materiales de una obra.
function Planos.suma(piezas)
    local t, visto = {}, {}
    for _, p in ipairs(piezas) do
        for _, m in ipairs(Planos.MATERIALES[p.que]) do
            local fila = visto[m[1]]
            if not fila then
                fila = { m[1], 0 }
                visto[m[1]], t[#t + 1] = fila, fila
            end
            fila[2] = m[1] == H[1] and 1 or fila[2] + m[2]
        end
    end
    return t
end

return Planos
