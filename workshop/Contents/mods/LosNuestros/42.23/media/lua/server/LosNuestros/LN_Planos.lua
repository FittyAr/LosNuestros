-- Planos: conjuntos de piezas que se encargan de una vez, como un dormitorio, una casa o un corral. Aquí se calculan las
-- piezas y el orden en que se levantan; cuáles hay, en LN_PlanosSencillos y LN_PlanosDibujados; encargarlos y repartir el
-- trabajo es de LN_Obras. Un plano lleva una o más plantas, y cada una se cuenta de una de estas dos formas:
--   por medidas. cuartos: { x, y, ancho, alto } con suelo, techo y pared alrededor; vallas, cubiertos y suelos, igual.
--   con un dibujo. mapa: una fila de texto por cada fila de casillas, y cada letra es lo que hay:
--     mayúscula  un cuarto; letras distintas, cuartos distintos, con pared entre ellos
--     p          porche: suelo, techo, postes y barandilla       t  terraza: suelo y barandilla
--     c          cubierto: suelo, techo y postes                 v  terreno vallado       .  nada
--     Las ventanas se ponen solas y la barandilla se abre delante de cada puerta.
-- En las dos: puertas, ventanas, abiertos (sin pared ni valla) y muros: { x, y, "N" o "W", cuántos seguidos }, el borde norte u
--   oeste de esa casilla. Una puerta en una valla es un portón.
--   muebles: { nombre en el juego, x, y, lado }. lado: 1 mira al oeste, 2 al norte, 3 al este y 4 al sur.
--   ciega: sin ventanas.

require "LosNuestros/LN_PuenteObras"
require "LosNuestros/LN_PlanosSencillos"
require "LosNuestros/LN_PlanosDibujados"

local Planos = {}
LN.Planos = Planos

local T, C, H, TRONCO, TRAPO = "Base.Plank", "Base.Nails", { "Base.Hammer", 1 }, "Base.Log", "Base.RippedSheets"
local BISAGRA, POMO = "Base.Hinge", "Base.Doorknob"
local BLOQUE, LADRILLO, CHAPA, BARRA = "Base.StoneBlock", "Base.ClayBrick", "Base.SmallSheetMetal", "Base.MetalBar"
local SUELO, MARCO, PARED, VENTANA = "WoodFloorLvl1", "WoodenWallFrame", "WoodenWallLvl1", "WoodenWindowFrameLvl1"
local VANO, PUERTA, VALLA, PORTON, ESCALERA, POSTE = "WoodDoorFrameLvl1", "WoodenDoorLvl1", "WoodFenceLvl1", "WoodFenceGate", "Wood_Stairs", "WoodenPole"

Planos.MATERIALES = {
    [SUELO] = { H, { T, 1 }, { C, 1 } }, [MARCO] = { H, { T, 2 }, { C, 2 } }, [PARED] = { H, { T, 2 }, { C, 4 } }, [VENTANA] = { H, { T, 2 }, { C, 4 } },
    [VANO] = { H, { T, 4 }, { C, 4 } }, [PUERTA] = { H, { T, 4 }, { C, 4 }, { BISAGRA, 2 }, { POMO, 1 } }, [VALLA] = { H, { T, 2 }, { C, 2 } },
    [PORTON] = { H, { T, 4 }, { C, 4 }, { BISAGRA, 2 }, { POMO, 1 } }, [ESCALERA] = { H, { T, 13 }, { C, 8 } }, [POSTE] = { H, { T, 1 }, { C, 1 } },
    Wood_Bed = { H, { T, 6 }, { C, 4 }, { "Base.Mattress", 1 } }, Wood_TableLvl1 = { H, { T, 4 }, { C, 4 } }, Wood_Chair_Lvl1 = { H, { T, 2 }, { C, 2 } },
    Wood_TableDrawerLvl1 = { H, { T, 4 }, { C, 4 } }, Wood_Bookcase_Lvl1 = { H, { T, 4 }, { C, 4 } }, Wood_Crate_Lvl1 = { H, { T, 4 }, { C, 4 } },
    Wood_TableSmall_Lvl1 = { H, { T, 2 }, { C, 2 } }, Wood_BarElement_Lvl1 = { H, { T, 4 }, { C, 4 } }, Wood_BookcaseSmall_Lvl1 = { H, { T, 2 }, { C, 2 } },
    FeedingTroughSimple = { H, { T, 2 }, { C, 2 } }, FeedingTroughDouble = { H, { T, 4 }, { C, 2 } }, ChickenHutch = { H, { T, 5 }, { C, 5 } }, Campfire = { H, { "Base.Stone2", 3 } },
-- De piedra, de ladrillo y de metal. Además llevan herramientas y cemento o soplete: eso lo dice la receta del juego.
    StoneWall = { { BLOQUE, 6 } }, StoneWindowFrame = { { BLOQUE, 5 } }, StoneDoorFrame = { { BLOQUE, 4 } },
    BrickWallLvl1 = { { LADRILLO, 4 } }, BrickWindowFrameLvl1 = { { LADRILLO, 4 } }, BrickDoorFrameLvl1 = { { LADRILLO, 4 } },
    BrickWallLvl2 = { { LADRILLO, 4 } }, BrickWindowFrameLvl2 = { { LADRILLO, 4 } }, BrickDoorFrameLvl2 = { { LADRILLO, 4 } }, BrickFenceLvl2 = { { LADRILLO, 2 } },
    MetalWallLvl1 = { { CHAPA, 3 } }, MetalWindowFrameLvl1 = { { CHAPA, 3 } }, MetalDoorFrameLvl1 = { { BARRA, 4 } }, MetalDoorLvl1 = { { CHAPA, 3 }, { BISAGRA, 2 }, { POMO, 1 } },
    MetalWallLvl2 = { { CHAPA, 4 } }, MetalWindowFrameLvl2 = { { CHAPA, 4 } }, MetalDoorFrameLvl2 = { { BARRA, 4 } }, MetalDoorLvl2 = { { CHAPA, 3 }, { BISAGRA, 2 }, { POMO, 1 } },
    MetalFenceLvl2 = { { BARRA, 2 } },
    LogWall = { H, { TRONCO, 4 }, { TRAPO, 4 } }, LogWindowFrameLvl1 = { H, { TRONCO, 4 }, { TRAPO, 4 } }, LogDoorFrameLvl1 = { H, { TRONCO, 3 }, { TRAPO, 3 } }, LogFence = { H, { TRONCO, 2 }, { TRAPO, 2 } },
}

-- Las que se pueden mirar por los cuatro lados; las demás solo tienen dos caras y al darles la vuelta se quedan igual.
local CUATRO = { Wood_Chair_Lvl1 = true, Wood_TableDrawerLvl1 = true, Wood_Bookcase_Lvl1 = true, Wood_BarElement_Lvl1 = true, Wood_BookcaseSmall_Lvl1 = true }

-- Los acabados ---------------------------------------------------------------------------------------------

local function de(hasta)
    local t = {}
    for base, tope in pairs({
        [PARED] = 3, [VENTANA] = 3, [VANO] = 3, [PUERTA] = 3, [VALLA] = 3, Wood_TableLvl1 = 3, Wood_Chair_Lvl1 = 3, Wood_TableDrawerLvl1 = 3,
        Wood_TableSmall_Lvl1 = 3, Wood_BarElement_Lvl1 = 3, Wood_Bookcase_Lvl1 = 2, Wood_BookcaseSmall_Lvl1 = 2, Wood_Crate_Lvl1 = 2,
    }) do t[base] = string.sub(base, 1, -2) .. math.min(tope, hasta) end
    t[SUELO] = "WoodFloorLvl3" -- Con saber poner una pared de nivel 2 ya se sabe poner el suelo bueno.
    return t
end

-- Las paredes de otro material; las puertas, los muebles y las vallas que no se digan, de madera y lo mejor que se sepa.
local function otro(paredes, suelo)
    local t = de(3)
    for base, que in pairs(paredes) do t[base] = que end
    t[SUELO] = suelo
    return t
end

--- Qué pieza del juego se usa en lugar de la más basta. El número es el que guarda cada obra: 1 o nil, tal cual.
-- Las tejas solo salen de un horno y el suelo de chapa gasta un soplete cada diez casillas: pisos y techos son de tablas.
Planos.ACABADOS = {
    {}, de(2), de(3),
    { [PARED] = "LogWall", [VENTANA] = "LogWindowFrameLvl1", [VANO] = "LogDoorFrameLvl1", [VALLA] = "LogFence", [SUELO] = "WoodFloorLvl2" },
    otro({ [PARED] = "StoneWall", [VENTANA] = "StoneWindowFrame", [VANO] = "StoneDoorFrame" }, "WoodFloorLvl2"),
    otro({ [PARED] = "BrickWallLvl1", [VENTANA] = "BrickWindowFrameLvl1", [VANO] = "BrickDoorFrameLvl1" }, "WoodFloorLvl2"),
    otro({ [PARED] = "BrickWallLvl2", [VENTANA] = "BrickWindowFrameLvl2", [VANO] = "BrickDoorFrameLvl2", [VALLA] = "BrickFenceLvl2" }, "WoodFloorLvl3"),
    otro({ [PARED] = "MetalWallLvl1", [VENTANA] = "MetalWindowFrameLvl1", [VANO] = "MetalDoorFrameLvl1", [PUERTA] = "MetalDoorLvl1" }, "WoodFloorLvl2"),
    otro({ [PARED] = "MetalWallLvl2", [VENTANA] = "MetalWindowFrameLvl2", [VANO] = "MetalDoorFrameLvl2", [PUERTA] = "MetalDoorLvl2", [VALLA] = "MetalFenceLvl2" }, "WoodFloorLvl3"),
}
-- Los que no llevan armazón: la pared se levanta de una vez. El metal se suelda sobre uno de madera.
local SIN_ARMAZON = { [4] = true, [5] = true, [6] = true, [7] = true }

-- De cada pieza, la misma en más basto, de mejor a peor. Cuestan lo mismo: solo cambia lo que hay que saber.
local peores = {}
for _, a in ipairs({ 2, 3 }) do
    for base, buena in pairs(Planos.ACABADOS[a]) do
        Planos.MATERIALES[buena] = Planos.MATERIALES[base]
        local t = {}
        for n = tonumber(string.sub(buena, -1)) - 1, 1, -1 do t[#t + 1] = string.sub(buena, 1, -2) .. n end
        peores[buena] = t
    end
end
Planos.MATERIALES.WoodFloorLvl2 = Planos.MATERIALES[SUELO]
for _, que in ipairs({ "MetalWallLvl", "MetalWindowFrameLvl", "MetalDoorFrameLvl", "MetalDoorLvl" }) do peores[que .. 2] = { que .. 1 } end

--- La pared de un acabado: lo que dice de qué oficio es.
function Planos.pared(acabado) return Planos.ACABADOS[Planos.acabado(acabado)][PARED] or PARED end

--- Si una pieza se levanta con las herramientas de su receta y no con un martillo.
function Planos.conUtiles(que) return Planos.MATERIALES[que] ~= nil and Planos.MATERIALES[que][1][1] ~= H[1] end

--- Las versiones más bastas de una pieza, de mejor a peor.
function Planos.peores(que) return peores[que] or {} end

--- El número de un acabado que existe.
function Planos.acabado(n) return Planos.ACABADOS[n] and n or 1 end

-- El catálogo ------------------------------------------------------------------------------------------------

Planos.LISTA = {}
local por = {}
for _, lista in ipairs({ LN.PlanosSencillos, LN.PlanosDibujados }) do
    for _, p in ipairs(lista) do
        if not p.ancho then p.ancho, p.alto = string.len(p.plantas[1].mapa[1]), #p.plantas[1].mapa end
        Planos.LISTA[#Planos.LISTA + 1], por[p.id] = p, p
    end
end

function Planos.de(id) return por[id] end

-- Las piezas, en su orden ------------------------------------------------------------------------------

-- El orden dentro de cada planta. Los techos son el suelo de la de arriba, puesto desde abajo.
local FASE = { suelo = 1, marco = 2, poste = 2, vano = 3, pared = 3, muro = 3, valla = 3, escalera = 4, techo = 5, porton = 6, puerta = 6, mueble = 7 }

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
    for _, b in ipairs(lista or {}) do
        for i = 0, (b[4] or 1) - 1 do
            if b[3] == "N" then t[clave(b[1] + i, b[2], 2)] = true else t[clave(b[1], b[2] + i, 1)] = true end
        end
    end
    return t
end

-- Lo que necesita una planta para ir poniendo piezas en t.
local function preparar(t, d, nivel)
    local o = { nivel = nivel, hechos = {}, hueco = {}, puertas = indice(d.puertas), ventanas = indice(d.ventanas), abiertos = indice(d.abiertos), portones = indice(d.portones), muros = indice(d.muros) }
    function o.pon(clase, que, x, y, lado, z)
        local p = { clase = clase, que = que, x = x, y = y, z = z or nivel, lado = lado or 1, orden = nivel * 10 + FASE[clase] }
        t[#t + 1] = p
        return p
    end
    function o.muro(x, y, lado, ventana)
        local k = clave(x, y, lado)
        if o.hechos[k] or o.abiertos[k] then return end
        o.hechos[k] = true
        if o.puertas[k] then
            o.pon("vano", VANO, x, y, lado)
            return o.pon("puerta", PUERTA, x, y, lado)
        end
        o.pon("marco", MARCO, x, y, lado)
        o.pon("pared", (ventana or o.ventanas[k]) and VENTANA or PARED, x, y, lado)
    end
    function o.techo(x, y) if not o.hueco[clave(x, y, 0)] then o.pon("techo", SUELO, x, y, 1, nivel + 1) end end
    if d.escalera then
        o.pon("escalera", ESCALERA, d.escalera[1], d.escalera[2], 1)
        for i = 0, 2 do o.hueco[clave(d.escalera[1], d.escalera[2] + i, 0)] = true end
    end
    return o
end

local function porMedidas(o, d)
    for _, r in ipairs(d.suelos or {}) do cadaCasilla(r, function(x, y) o.pon("suelo", SUELO, x, y) end) end
    for _, r in ipairs(d.cuartos or {}) do
        if o.nivel == 0 then cadaCasilla(r, function(x, y) o.pon("suelo", SUELO, x, y) end) end
        cadaBorde(r, o.muro)
        cadaCasilla(r, o.techo)
    end
    -- Lo cubierto de un corral lleva pared donde iría la valla.
    local valla = {}
    for _, r in ipairs(d.vallas or {}) do cadaBorde(r, function(x, y, lado) valla[clave(x, y, lado)] = true end) end
    for _, r in ipairs(d.cubiertos or {}) do
        cadaBorde(r, function(x, y, lado) if valla[clave(x, y, lado)] then o.muro(x, y, lado) end end)
        cadaCasilla(r, o.techo)
    end
    for _, r in ipairs(d.vallas or {}) do
        cadaBorde(r, function(x, y, lado)
            local k = clave(x, y, lado)
            if o.hechos[k] then return end
            o.hechos[k] = true
            o.pon(o.portones[k] and "porton" or "valla", o.portones[k] and PORTON or VALLA, x, y, lado)
        end)
    end
end

local CON_SUELO, CON_TECHO, CON_VALLA = { p = true, t = true, c = true }, { p = true, c = true }, { p = true, t = true, v = true }
local CADA = 3              -- Casillas entre postes y entre ventanas.
local ALTOS = { Wood_Bookcase_Lvl1 = true } -- Tapan la ventana que tendrían detrás.

-- Una puerta que da a un porche o a una terraza abre la barandilla de enfrente.
local function abrirPaso(o, letra, b)
    local norte = b[3] == "N"
    local dx, dy = norte and 0 or 1, norte and 1 or 0
    for _, s in ipairs({ 1, -1 }) do
        local x, y = b[1], b[2]
        if s < 0 then x, y = x - dx, y - dy end
        if CON_VALLA[letra(x, y)] and letra(x, y) ~= "v" then
            while CON_SUELO[letra(x, y)] do x, y = x + dx * s, y + dy * s end
            if o.nivel == 0 and letra(x, y) == "." then o.abiertos[clave(s > 0 and x or x + dx, s > 0 and y or y + dy, norte and 2 or 1)] = true end
        end
    end
end

local function porDibujo(o, d)
    local filas = d.mapa
    local ancho, alto = string.len(filas[1]), #filas
    local function letra(x, y)
        if x < 0 or y < 0 or x >= ancho or y >= alto then return "." end
        return string.sub(filas[y + 1], x + 1, x + 1)
    end
    local function cuarto(l) return l >= "A" and l <= "Z" end
    for _, b in ipairs(d.puertas or {}) do abrirPaso(o, letra, b) end
    local tapada = {}
    for _, m in ipairs(d.muebles or {}) do if ALTOS[m[1]] then tapada[clave(m[2], m[3], 0)] = true end end
    for k in pairs(o.hueco) do tapada[k] = true end

    for y = 0, alto - 1 do for x = 0, ancho - 1 do
        local l = letra(x, y)
        if o.nivel == 0 and (cuarto(l) or CON_SUELO[l]) then
            local p = o.pon("suelo", SUELO, x, y)
            p.visto = CON_SUELO[l]
        end
    end end
    -- Los bordes: pared si hay un cuarto a un lado, y valla donde se acaba un porche, una terraza o un vallado.
    for y = 0, alto do for x = 0, ancho do for lado = 1, 2 do
        local ox, oy = lado == 1 and x - 1 or x, lado == 1 and y or y - 1
        local a, b, k = letra(ox, oy), letra(x, y), clave(x, y, lado)
        if a ~= b or o.muros[k] then
            if cuarto(a) or cuarto(b) or o.muros[k] then
                local fuera = not (cuarto(a) and cuarto(b)) and not o.muros[k]
                local toca = (lado == 1 and y or x) % CADA == 1 and not d.ciega and not tapada[clave(ox, oy, 0)] and not tapada[clave(x, y, 0)]
                o.muro(x, y, lado, fuera and toca)
            elseif (a == "." and CON_VALLA[b] or b == "." and CON_VALLA[a]) and not o.abiertos[k] then
                if o.puertas[k] then o.pon("porton", PORTON, x, y, lado) else o.pon("valla", VALLA, x, y, lado) end
            end
        end
    end end end
    -- Postes en las esquinas de lo cubierto y, en un porche, también cada pocas casillas.
    for y = 0, o.nivel == 0 and alto or -1 do for x = 0, ancho do
        local n, pared, porche = 0, false, false
        local q = { letra(x - 1, y - 1), letra(x, y - 1), letra(x - 1, y), letra(x, y) }
        for _, l in ipairs(q) do
            pared, porche = pared or cuarto(l), porche or l == "p"
            if CON_TECHO[l] then n = n + 1 end
        end
        for _, k in ipairs({ clave(x, y, 1), clave(x, y, 2), clave(x - 1, y, 2), clave(x, y - 1, 1) }) do pared = pared or o.muros[k] end
        local recto = n == 2 and CON_TECHO[q[1]] ~= CON_TECHO[q[4]] and porche and (CON_TECHO[q[1]] == CON_TECHO[q[2]] and x or y) % CADA == 0
        if not pared and (n == 1 or n == 3 or recto) then o.pon("poste", POSTE, x, y) end
    end end
    for y = 0, alto - 1 do for x = 0, ancho - 1 do if cuarto(letra(x, y)) or CON_TECHO[letra(x, y)] then o.techo(x, y) end end end
end

local function planta(t, d, nivel)
    local o = preparar(t, d, nivel)
    if d.mapa then porDibujo(o, d) else porMedidas(o, d) end
    for _, m in ipairs(d.muebles or {}) do o.pon("mueble", m[1], m[2], m[3], m[4]) end
end

-- Cambia las piezas por las del acabado.
local function acabar(t, acabado)
    local cambio, r = Planos.ACABADOS[acabado], {}
    for _, p in ipairs(t) do
        p.que = cambio[p.que] or p.que
        if SIN_ARMAZON[acabado] and p.clase == "pared" then p.clase = "muro" end
        if not SIN_ARMAZON[acabado] or p.clase ~= "marco" then r[#r + 1] = p end
    end
    return r
end

local BORDE = { marco = true, pared = true, muro = true, vano = true, puerta = true, valla = true, porton = true }

-- Media vuelta: lo que estaba al norte pasa al sur.
local function volver(p, ancho, alto, cuatro)
    if p.clase == "poste" then
        p.x, p.y = ancho - p.x, alto - p.y
        return
    elseif BORDE[p.clase] then
        if p.lado == 2 then p.x, p.y = ancho - 1 - p.x, alto - p.y else p.x, p.y = ancho - p.x, alto - 1 - p.y end
        return
    end
    local a, b = 1, 1
    if p.clase == "mueble" then
        for _, c in ipairs(LN.Puente.ocupa(p.que, p.lado)) do a, b = math.max(a, c.x + 1), math.max(b, c.y + 1) end
        if cuatro then p.lado = (p.lado + 1) % 4 + 1 end
    end
    p.x, p.y = ancho - p.x - a, alto - p.y - b
end

local OTRO = { 2, 1, 4, 3 }

-- Cambia el norte por el oeste.
local function tumbar(p) p.x, p.y, p.lado = p.y, p.x, p.clase == "poste" and 1 or OTRO[p.lado] end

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
function Planos.piezas(id, lado, acabado)
    lado, acabado = math.min(math.max(lado or 1, 1), Planos.giros(id)), Planos.acabado(acabado)
    local cual = id .. lado .. "," .. acabado
    if hechas[cual] then return hechas[cual] end
    local p, t = por[id], {}
    for i, d in ipairs(p.plantas) do planta(t, d, i - 1) end
    for i, q in ipairs(t) do q.i, q.cuatro = i, CUATRO[q.que] end
    t = acabar(t, acabado)
    table.sort(t, function(a, b) if a.orden ~= b.orden then return a.orden < b.orden end return a.i < b.i end)
    for _, q in ipairs(t) do
        if lado > 2 then volver(q, p.ancho, p.alto, q.cuatro) end
        if lado % 2 == 0 then tumbar(q) end
        q.i, q.cuatro = nil, nil
    end
    hechas[cual] = t
    return t
end

local OCULTA = { marco = true, techo = true, suelo = true }
--- Si una pieza se enseña antes de construirla: el suelo, los armazones y los techos taparían lo demás.
function Planos.seVe(id, p) return not OCULTA[p.clase] or p.visto == true or por[id].plantas[1].suelos ~= nil end

--- Las piezas que se enseñan al ponerlo, desde su esquina.
function Planos.vista(id, lado, acabado)
    if not por[id] then return nil end
    local t = {}
    for _, p in ipairs(Planos.piezas(id, lado, acabado)) do if Planos.seVe(id, p) then t[#t + 1] = { que = p.que, x = p.x, y = p.y, z = p.z, lado = p.lado } end end
    return t
end

-- De delante atrás dentro de una casilla.
local CAPA = { suelo = 0, techo = 0, pared = 1, muro = 1, vano = 1, valla = 1, porton = 2, puerta = 2, poste = 2, escalera = 3, mueble = 3 }

--- Cómo quedará, para dibujarlo en la ventana: { ancho, alto, plantas, piezas = { { que, x, y, z, lado, capa, borde } } }. Sin armazones.
function Planos.muestra(id, lado, acabado)
    if not por[id] then return nil end
    lado = math.min(math.max(lado or 1, 1), Planos.giros(id))
    local r = { plantas = #por[id].plantas, piezas = {} }
    r.ancho, r.alto = Planos.medidas(id, lado)
    for _, p in ipairs(Planos.piezas(id, lado, acabado)) do
        if CAPA[p.clase] then r.piezas[#r.piezas + 1] = { que = p.que, x = p.x, y = p.y, z = p.z, lado = p.lado, capa = CAPA[p.clase], borde = BORDE[p.clase] } end
    end
    return r
end

-- Si nadie sabe hacer la buena, vale una más basta: un mueble o una puerta peor no estropea la casa; una pared, sí.
local CEDE = { puerta = true, porton = true, valla = true, mueble = true }

--- Las piezas que valen para una, de mejor a peor.
function Planos.valen(p)
    local t = { p.que }
    for _, que in ipairs(CEDE[p.clase] and Planos.peores(p.que) or {}) do t[#t + 1] = que end
    return t
end

--- Los tipos de pieza que hay que saber hacer para un plano, sin repetir. No calcula sus piezas: se pide de todos a la vez.
function Planos.tipos(id, acabado)
    local p, t, visto = por[id], {}, {}
    acabado = Planos.acabado(acabado)
    p.tipos = p.tipos or {}
    if p.tipos[acabado] then return p.tipos[acabado] end
    local function pon(clase, que)
        que = Planos.ACABADOS[acabado][que] or que
        local valen = Planos.valen({ clase = clase, que = que })
        que = valen[#valen]
        if not visto[que] then visto[que], t[#t + 1] = true, que end
    end
    for _, d in ipairs(p.plantas) do
        local letras = table.concat(d.mapa or {})
        local cuartos = d.cuartos or d.cubiertos or d.muros or string.find(letras, "%u")
        if cuartos or d.suelos or string.find(letras, "[ptc]") then pon("suelo", SUELO) end
        if cuartos then
            if not SIN_ARMAZON[acabado] then pon("marco", MARCO) end
            pon("pared", PARED)
            if not d.ciega then pon("pared", VENTANA) end
            if d.puertas then pon("vano", VANO) pon("puerta", PUERTA) end
        elseif d.puertas then pon("porton", PORTON) end
        if d.portones or d.puertas and string.find(letras, "v") then pon("porton", PORTON) end
        if d.vallas or string.find(letras, "[ptv]") then pon("valla", VALLA) end
        if string.find(letras, "[pc]") then pon("poste", POSTE) end
        if d.escalera then pon("escalera", ESCALERA) end
        for _, m in ipairs(d.muebles or {}) do pon("mueble", m[1]) end
    end
    p.tipos[acabado] = t
    return t
end

--- Si un acabado cambia algo en un plano: una terraza de ladrillo sin ninguna pared sería igual que una de tablas.
function Planos.cambia(id, acabado)
    if acabado < 4 then return true end
    local suya = {}
    for _, que in pairs(Planos.ACABADOS[acabado]) do suya[que] = string.sub(que, 1, 4) ~= "Wood" end
    for _, que in ipairs(Planos.tipos(id, acabado)) do if suya[que] then return true end end
    return false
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

local sumas = {}
--- Todo lo que pide un plano entero.
function Planos.materiales(id, acabado)
    local cual = id .. Planos.acabado(acabado)
    sumas[cual] = sumas[cual] or Planos.suma(Planos.piezas(id, 1, acabado))
    return sumas[cual]
end

return Planos
