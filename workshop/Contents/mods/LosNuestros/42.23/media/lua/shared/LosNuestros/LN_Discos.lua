-- Discos, películas y juegos: de qué género es cada cosa y qué le gusta a cada persona.
-- Las grabaciones del juego se reconocen por el principio de su identificador. Las de otros mods que no estén aquí
-- valen para todos por igual, salvo los vídeos que enseñan algo: esos no son ocio y se los queda LOS para aprender.

require "LosNuestros/LN_Nucleo"

local Discos = {}
LN.Discos = Discos

Discos.MUSICA = { "pop", "rock", "country", "soul", "baile", "clasica" }
Discos.CINE = { "accion", "terror", "comedia", "drama", "ficcion", "familiar" }
Discos.GUSTOS = { "gusta", "normal", "no" }
Discos.FACTOR = { gusta = 1.5, normal = 1, no = 0.4 }

-- palabra: audiolibros, historia y sermones; no van en la rocola. aprende: vídeos de ejercicio.
local GENEROS = {
    pop = "226a3c97 4edd74be 69e6e2d6 7053a51c 732847fd 89108e07 8e86efde c7ff45aa e721ba21",
    rock = "1fadc63a 4ec05fe5 5764c415 6cf66309 8dfedf9e b3e9c731 c0a6fc65 c654d451 d93fca54 e9353f2a fcb1279d",
    country = "01424d67 1c93b0d3 1e75a2c7 21d0cf8f 7ac03fdf 7c8a1990 a7daa3b8 cee92348 e08ca516 e3e2d8d9 ec7fd24e f26f41b1",
    soul = "13d6ca10 34ba6ab4 7c17de42 7f455072 b7b8d081 b8d9e7aa",
    baile = "1f452ba8 5b80fd14 b6355549 c3b9fd54",
    clasica = "504ed5e2 598421e1 6597509e 8c12c79d",
    palabra = "0607ad40 09cfd631 14755483 2000971d 279c63c0 2aba6585 37fc2a5f 49329116 4bea3e0c 6d1dd169 6fed2f1b 86f5f6a0 87844aba 881a12c2"
        .. " 9831f1dc a0c98d75 a8abf964 b8c1d37d bddec6d5 c214d739 d069e31c d8a54f2b e1164c65",
    accion = "01940222 037fc8e4 0454442e 0bac9338 145c607e 22b33878 255cccad 25df99f3 26d31e43 31a726b7 38cc7ba3 3a6e9627 4255a86b 4f3f30d6"
        .. " 5a504f00 72f5baec 8b07e425 8c204a6e 929a2ae1 932853dc 9822e2c7 9a18b23e a2ed359c ac4302bc b68b207a c6224369 c79ef837 d3b8c97d"
        .. " d7715bdb e311d6ae e50928ac",
    terror = "092a6643 21411665 462ca6e0 526534f0 53c7fa63 620997ad 77facb85 9ec23879 9fcadfea d006671e",
    comedia = "0ee453da 1a5d1e8a 2f5f43fd 3633446b 4638a251 473bb1b2 47d9170a 4d2ed157 75c5a4a9 8812702d a84da6ea b2575483 b9d78079 be51ed1d"
        .. " c36c34f8 cc884f89 cddde004 d46ebbd8 d778665f d8644aea f3e24301 fc734b68",
    drama = "05f702e8 1d57ab8f 1ef8dff0 23c075cf 254ce9f9 4467d917 53015c80 7bdb6cb5 9953e7f7 9fd2da4a ce2d2ae4 d544e324 d8779c82 eab285a7",
    ficcion = "074d0c6d 17596597 1f13efd4 23e9dec5 26437711 30ef3e9e 35991256 4a0838f5 4b60b0ce 68b564ed 6f03e034 7e713c4c 8b5aafc8 8e792270"
        .. " 9b8500f2 a3189d19 ab77e300 ac791ef2 b6777358 bd31c750 be64169e c30b6008 e34b5a15",
    familiar = "03885118 05f9056b 38580dcf b5a52c62 fd334e37",
    aprende = "3297434d 98406d57 d27e7cd9 ebd9a190 f87aee3b",
}

local de, sabidos = {}, {}
for g, lista in pairs(GENEROS) do for id in string.gmatch(lista, "%x+") do de[id] = g end end

local MUSICAL = { otros = true }
for _, g in ipairs(Discos.MUSICA) do MUSICAL[g] = true end

-- Un vídeo que enseña lleva en sus frases el código de una habilidad o de una receta.
local function ensena(r)
    for _, l in ipairs(r.lines or {}) do
        for codigo in string.gmatch(l.codes or "", "(%u%u%u)[%+%-=]") do
            if codigo ~= "BOR" and codigo ~= "STS" and codigo ~= "FAT" and codigo ~= "PAN" and codigo ~= "UHP" then return true end
        end
    end
    return false
end

--- Género de una grabación por su identificador: uno de los de arriba, "palabra", "aprende" u "otros".
function Discos.genero(id)
    if sabidos[id] then return sabidos[id] end
    local r = RecMedia and RecMedia[id]
    local g = de[string.sub(id, 1, 8)]
    if not g then
        if r and r.category == "Home-VHS" then g = "familiar"
        elseif r and ensena(r) then g = "aprende"
        else g = "otros" end
    end
    sabidos[id] = g
    return g
end

--- Si un disco sirve para la rocola.
function Discos.esMusica(id) return MUSICAL[Discos.genero(id)] == true end

--- Si un vídeo es para pasar el rato y no para aprender.
function Discos.esCine(id) return Discos.genero(id) ~= "aprende" end

-- Gustos -------------------------------------------------------------------------------------------

local function azar(semilla, n) return (semilla * 7919 + n * 10473 + math.floor(semilla / 7) * 311) % 10007 end

-- Dos que le gustan y uno que no soporta.
local function reparto(t, lista, semilla, n)
    local total = #lista
    local a = azar(semilla, n) % total
    local b = (a + 1 + azar(semilla, n + 1) % (total - 1)) % total
    local c = azar(semilla, n + 2) % total
    while c == a or c == b do c = (c + 1) % total end
    for i, g in ipairs(lista) do t[g] = (i - 1 == a or i - 1 == b) and "gusta" or i - 1 == c and "no" or "normal" end
end

--- Los gustos de alguien: siempre los mismos para el mismo número y nombre. { [genero] = gusto, juegos = gusto }.
function Discos.gustos(id, nombre)
    local semilla, t = id * 131 + 17, {}
    for i = 1, #nombre do semilla = (semilla * 31 + string.byte(nombre, i)) % 99991 end
    reparto(t, Discos.MUSICA, semilla, 1)
    reparto(t, Discos.CINE, semilla, 11)
    local j = azar(semilla, 21) % 10
    t.juegos = j < 4 and "gusta" or j < 8 and "normal" or "no"
    return t
end

return Discos
