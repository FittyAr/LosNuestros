-- Planos con formas más vistosas que una caja: porches, alas, patios, balcones y torres. Cada letra es una casilla; qué
-- significa cada una y cada campo, en LN_Planos. Añadir uno es añadir una fila y su texto Obra_. Una obra empezada
-- recuerda sus piezas por número: lo que ya hay aquí no se cambia, se añade otro.

local CAMA, MESA, MESITA, SILLA = "Wood_Bed", "Wood_TableLvl1", "Wood_TableSmall_Lvl1", "Wood_Chair_Lvl1"
local CAJONERA, ESTANTE, LIBRERO, CAJON, BARRA = "Wood_TableDrawerLvl1", "Wood_Bookcase_Lvl1", "Wood_BookcaseSmall_Lvl1", "Wood_Crate_Lvl1", "Wood_BarElement_Lvl1"
local COMEDERO, COMEDEROS, GALLINERO, FOGATA = "FeedingTroughSimple", "FeedingTroughDouble", "ChickenHutch", "Campfire"

-- Estructuras ------------------------------------------------------------------------------------------------

local ESTRUCTURA = {
    -- Para arrimarlo a una casa por el norte.
    { id = "porche", plantas = { {
        mapa = { "pppppp", "pppppp" }, abiertos = { { 0, 0, "N", 6 }, { 2, 2, "N", 2 } },
        muebles = { { SILLA, 0, 0, 4 }, { MESITA, 1, 0, 4 }, { SILLA, 5, 0, 4 } },
    } } },
    { id = "tarima", plantas = { {
        mapa = { "tttttt", "tttttt", "tttttt", "tttttt" }, abiertos = { { 2, 4, "N", 2 } },
        muebles = { { MESA, 1, 1, 4 }, { SILLA, 1, 0, 4 }, { SILLA, 2, 0, 4 }, { SILLA, 1, 2, 2 }, { SILLA, 2, 2, 2 }, { MESITA, 5, 0, 4 }, { SILLA, 4, 0, 3 } },
    } } },
    { id = "garita", plantas = { { mapa = { "AAA", "AAA", "AAA", "ppp" }, puertas = { { 1, 3, "N" } }, muebles = { { MESITA, 0, 0, 4 }, { SILLA, 1, 0, 1 }, { CAJON, 2, 2, 4 } } } } },
    { id = "lenera", plantas = { {
        mapa = { "cccccc", "cccccc" }, muros = { { 0, 0, "N", 6 }, { 0, 0, "W", 2 }, { 6, 0, "W", 2 } },
        muebles = { { CAJON, 0, 0, 4 }, { CAJON, 1, 0, 4 }, { CAJON, 2, 0, 4 }, { CAJON, 3, 0, 4 }, { CAJON, 4, 0, 4 }, { CAJON, 5, 0, 4 } },
    } } },
    { id = "cochera", plantas = { {
        mapa = { "AAAcccccc", "AAAcccccc", "AAAcccccc", "AAAcccccc", "AAAcccccc", "AAAcccccc" }, muros = { { 3, 0, "N", 6 } }, puertas = { { 3, 4, "W" } },
        muebles = { { ESTANTE, 0, 0, 4 }, { ESTANTE, 1, 0, 4 }, { CAJONERA, 0, 2, 3 }, { CAJONERA, 0, 3, 3 }, { CAJON, 0, 5, 4 }, { CAJON, 1, 5, 4 } },
    } } },
    { id = "granero", plantas = { {
        mapa = { ".AAAAAA.", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA" }, abiertos = { { 3, 7, "N", 2 } },
        muebles = {
            { CAJON, 1, 0, 4 }, { CAJON, 2, 0, 4 }, { CAJON, 3, 0, 4 }, { CAJON, 4, 0, 4 }, { CAJON, 5, 0, 4 }, { CAJON, 6, 0, 4 }, { ESTANTE, 0, 2, 3 }, { ESTANTE, 0, 3, 3 },
            { ESTANTE, 7, 2, 1 }, { ESTANTE, 7, 3, 1 }, { CAJON, 0, 5, 4 }, { CAJON, 0, 6, 4 }, { CAJON, 7, 5, 4 }, { CAJON, 7, 6, 4 },
        },
    } } },
    { id = "mirador", plantas = {
        { mapa = { "cccc", "cccc", "cccc", "cccc", "cccc" }, escalera = { 0, 1 }, muebles = { { CAJON, 3, 0, 4 } } },
        { mapa = { "tttt", "tttt", "tttt", "tttt", "tttt" }, muebles = { { SILLA, 3, 4, 2 } } },
    } },
    { id = "torrealta", plantas = {
        { mapa = { "AAAAA", "AAAAA", "AAAAA", "AAAAA", "AAAAA" }, puertas = { { 3, 5, "N" } }, escalera = { 0, 1 }, muebles = { { CAJON, 4, 0, 4 }, { ESTANTE, 2, 0, 4 } } },
        { mapa = { "BBBBB", "BBBBB", "BBBBB", "BBBBB", "BBBBB" }, escalera = { 2, 1 }, muebles = { { CAMA, 3, 4, 4 } } },
        { mapa = { "ttttt", "ttttt", "ttttt", "ttttt", "ttttt" }, muebles = { { SILLA, 4, 0, 4 }, { SILLA, 0, 4, 2 } } },
    } },
}

-- Ambientes ---------------------------------------------------------------------------------------------------

local AMBIENTES = {
    { id = "suite", plantas = { {
        mapa = { "AAAAA", "AAAAA", "AAAAA", "AAAAA", "ppppp", "ppppp" }, puertas = { { 2, 4, "N" } },
        muebles = { { CAMA, 1, 0, 4 }, { MESITA, 0, 0, 4 }, { MESITA, 3, 0, 4 }, { ESTANTE, 4, 2, 1 }, { LIBRERO, 0, 3, 3 }, { SILLA, 0, 4, 4 }, { MESITA, 1, 4, 4 }, { SILLA, 4, 4, 4 } },
    } } },
    { id = "barracon", plantas = { {
        mapa = { "AAAAAAAAAAA", "AAAAAAAAAAA", "AAAAAAAAAAA", "AAAAAAAAAAA", "AAAAAAAAAAA", "...ppppp...", "...ppppp..." }, puertas = { { 5, 5, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 3, 0, 4 }, { MESITA, 5, 0, 4 }, { CAMA, 6, 0, 4 }, { MESITA, 8, 0, 4 }, { CAMA, 9, 0, 4 },
            { CAMA, 0, 4, 4 }, { MESITA, 2, 4, 4 }, { CAMA, 3, 4, 4 }, { CAMA, 6, 4, 4 }, { MESITA, 8, 4, 4 }, { CAMA, 9, 4, 4 }, { SILLA, 3, 5, 4 }, { SILLA, 7, 5, 4 },
        },
    } } },
    { id = "salon", plantas = { {
        mapa = { "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "..ppp..", "..ppp.." }, puertas = { { 3, 5, "N" } },
        muebles = {
            { LIBRERO, 0, 0, 4 }, { LIBRERO, 1, 0, 4 }, { ESTANTE, 2, 0, 4 }, { ESTANTE, 4, 0, 4 }, { LIBRERO, 5, 0, 4 }, { LIBRERO, 6, 0, 4 }, { MESITA, 3, 2, 4 }, { SILLA, 2, 2, 3 },
            { SILLA, 4, 2, 1 }, { CAJONERA, 0, 3, 3 }, { SILLA, 1, 3, 1 }, { LIBRERO, 6, 3, 1 },
        },
    } } },
    { id = "cocina", plantas = { {
        mapa = { "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA" }, puertas = { { 5, 6, "N" }, { 0, 3, "W" } },
        muebles = {
            { CAJONERA, 0, 0, 4 }, { CAJONERA, 1, 0, 4 }, { CAJONERA, 4, 0, 4 }, { CAJONERA, 5, 0, 4 }, { ESTANTE, 6, 0, 4 }, { BARRA, 2, 2, 4 }, { BARRA, 3, 2, 4 }, { BARRA, 4, 2, 4 }, { BARRA, 5, 2, 4 },
            { SILLA, 2, 3, 2 }, { SILLA, 3, 3, 2 }, { SILLA, 4, 3, 2 }, { SILLA, 5, 3, 2 }, { MESA, 1, 5, 4 }, { SILLA, 0, 5, 3 }, { SILLA, 3, 5, 1 },
        },
    } } },
    { id = "taberna", plantas = { {
        mapa = { "AAAAAAAAA", "AAAAAAAAA", "AAAAAAAAA", "AAAAAAAAA", "AAAAAAAAA", "AAAAAAAAA", ".ppppppp.", ".ppppppp." }, puertas = { { 4, 6, "N" } },
        muebles = {
            { ESTANTE, 0, 0, 4 }, { ESTANTE, 1, 0, 4 }, { ESTANTE, 2, 0, 4 }, { ESTANTE, 3, 0, 4 }, { BARRA, 0, 2, 4 }, { BARRA, 1, 2, 4 }, { BARRA, 2, 2, 4 }, { BARRA, 3, 2, 4 },
            { SILLA, 0, 3, 2 }, { SILLA, 1, 3, 2 }, { SILLA, 2, 3, 2 }, { SILLA, 3, 3, 2 }, { MESITA, 7, 1, 4 }, { SILLA, 6, 1, 3 }, { SILLA, 8, 1, 1 }, { MESITA, 7, 4, 4 }, { SILLA, 6, 4, 3 }, { SILLA, 8, 4, 1 },
            { MESITA, 1, 5, 4 }, { SILLA, 0, 5, 3 }, { SILLA, 2, 5, 1 }, { MESITA, 1, 6, 4 }, { SILLA, 2, 6, 1 }, { MESITA, 7, 6, 4 }, { SILLA, 6, 6, 3 },
        },
    } } },
    { id = "biblioteca", plantas = { {
        mapa = { ".AAAAAA.", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "..pppp.." }, puertas = { { 4, 6, "N" } },
        muebles = {
            { ESTANTE, 1, 0, 4 }, { ESTANTE, 2, 0, 4 }, { ESTANTE, 3, 0, 4 }, { ESTANTE, 4, 0, 4 }, { ESTANTE, 5, 0, 4 }, { ESTANTE, 6, 0, 4 }, { LIBRERO, 0, 1, 3 }, { LIBRERO, 0, 4, 3 }, { LIBRERO, 7, 1, 1 }, { LIBRERO, 7, 4, 1 },
            { MESA, 2, 3, 4 }, { SILLA, 2, 2, 4 }, { SILLA, 3, 2, 4 }, { SILLA, 2, 4, 2 }, { SILLA, 3, 4, 2 }, { MESITA, 5, 3, 4 }, { SILLA, 6, 3, 1 },
        },
    } } },
    { id = "hospital", plantas = { {
        mapa = { "AAAAAABBBB", "AAAAAABBBB", "AAAAAABBBB", "AAAAAACCCC", "AAAAAACCCC", "AAAAAACCCC", ".ppppp....", ".ppppp...." }, puertas = { { 3, 6, "N" }, { 6, 1, "W" }, { 6, 4, "W" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 3, 0, 4 }, { MESITA, 5, 0, 4 }, { CAMA, 0, 2, 4 }, { CAMA, 0, 4, 4 }, { CAJONERA, 5, 5, 2 }, { CAMA, 8, 0, 4 }, { CAJONERA, 7, 0, 4 }, { ESTANTE, 9, 2, 1 },
            { ESTANTE, 7, 5, 2 }, { ESTANTE, 8, 5, 2 }, { ESTANTE, 9, 5, 2 }, { CAJON, 9, 3, 4 }, { SILLA, 1, 6, 4 }, { SILLA, 5, 6, 4 },
        },
    } } },
    { id = "mando", plantas = { {
        mapa = { "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA", "AAAAAAA" }, puertas = { { 3, 6, "N" } },
        muebles = {
            { MESA, 2, 2, 4 }, { MESITA, 4, 2, 4 }, { SILLA, 2, 1, 4 }, { SILLA, 3, 1, 4 }, { SILLA, 4, 1, 4 }, { SILLA, 2, 3, 2 }, { SILLA, 3, 3, 2 }, { SILLA, 4, 3, 2 },
            { ESTANTE, 0, 0, 4 }, { ESTANTE, 6, 0, 4 }, { CAJONERA, 0, 2, 3 }, { CAJONERA, 0, 3, 3 }, { LIBRERO, 6, 2, 1 }, { LIBRERO, 6, 3, 1 }, { CAJON, 0, 5, 4 }, { CAJON, 6, 5, 4 },
        },
    } } },
    { id = "armeria", plantas = { {
        ciega = true, mapa = { "BBBBB", "BBBBB", "BBBBB", "AAAAA", "AAAAA" }, puertas = { { 2, 5, "N" }, { 2, 3, "N" } },
        muebles = { { ESTANTE, 0, 0, 4 }, { ESTANTE, 1, 0, 4 }, { ESTANTE, 2, 0, 4 }, { ESTANTE, 3, 0, 4 }, { ESTANTE, 4, 0, 4 }, { CAJON, 0, 2, 4 }, { CAJON, 4, 2, 4 }, { CAJONERA, 0, 3, 3 }, { SILLA, 1, 3, 1 }, { LIBRERO, 4, 3, 1 } },
    } } },
    -- Tres cuartos vacíos para poner duchas, lavabos y lavadoras.
    { id = "banos", plantas = { {
        mapa = { "AABBCC", "AABBCC", "DDDDDD", "DDDDDD", "..pp.." }, puertas = { { 0, 2, "N" }, { 2, 2, "N" }, { 4, 2, "N" }, { 2, 4, "N" } },
        muebles = { { SILLA, 0, 3, 3 }, { LIBRERO, 4, 3, 2 }, { LIBRERO, 5, 3, 2 } },
    } } },
    { id = "tallerpatio", plantas = { {
        mapa = { "AAAAAAcccc", "AAAAAAcccc", "AAAAAAcccc", "AAAAAAcccc", "AAAAAAcccc" }, muros = { { 6, 0, "N", 4 } }, puertas = { { 6, 2, "W" }, { 2, 5, "N" } },
        muebles = {
            { CAJONERA, 0, 0, 4 }, { CAJONERA, 1, 0, 4 }, { CAJONERA, 2, 0, 4 }, { ESTANTE, 4, 0, 4 }, { ESTANTE, 5, 0, 4 }, { SILLA, 1, 1, 2 }, { CAJON, 0, 4, 4 }, { CAJON, 0, 3, 4 }, { MESA, 3, 3, 4 },
            { MESA, 7, 0, 4 }, { CAJON, 9, 0, 4 }, { CAJON, 9, 1, 4 },
        },
    } } },
    { id = "gimnasio", plantas = { {
        mapa = { ".AAAAAA.", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", ".AAAAAA.", "..pppp.." }, puertas = { { 4, 7, "N" } },
        muebles = { { LIBRERO, 1, 0, 4 }, { CAJON, 6, 0, 4 }, { SILLA, 0, 2, 3 }, { SILLA, 0, 3, 3 }, { SILLA, 0, 4, 3 }, { SILLA, 7, 2, 1 }, { SILLA, 7, 3, 1 }, { SILLA, 7, 4, 1 } },
    } } },
}

-- Casas ---------------------------------------------------------------------------------------------------------

local BASES = {
    { id = "cabana", plantas = { {
        mapa = { "AAAAAA", "AAAAAA", "AAAAAA", "AAAAAA", "AAAAAA", "pppppp", "pppppp" }, puertas = { { 3, 5, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { ESTANTE, 5, 0, 4 }, { CAJONERA, 4, 0, 4 }, { MESITA, 4, 2, 4 }, { SILLA, 5, 2, 1 }, { SILLA, 4, 3, 2 }, { LIBRERO, 0, 3, 3 }, { CAJON, 0, 4, 4 },
            { SILLA, 0, 5, 4 }, { MESITA, 1, 5, 4 }, { SILLA, 5, 5, 4 },
        },
    } } },
    { id = "cabanabosque", plantas = { {
        mapa = { "..AAAA..", "..AAAA..", ".vAAAAv.", "vvAAAAvv", "vvppppvv", "vvvvvvvv", "vvvvvvvv", ".vvvvvv." }, puertas = { { 4, 4, "N" }, { 4, 8, "N" } },
        muebles = { { CAMA, 2, 0, 4 }, { ESTANTE, 5, 0, 4 }, { MESITA, 2, 2, 4 }, { SILLA, 2, 3, 2 }, { CAJON, 5, 2, 4 }, { FOGATA, 2, 6, 4 }, { SILLA, 1, 6, 3 }, { SILLA, 2, 5, 4 }, { SILLA, 3, 6, 1 } },
    } } },
    { id = "casal", plantas = { {
        mapa = { "AAAA....", "AAAA....", "AAAApppp", "AAAApppp", "BBBBBBBB", "BBBBBBBB", "BBBBBBBB", "BBBBBBBB" }, puertas = { { 6, 4, "N" }, { 1, 4, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { ESTANTE, 3, 0, 4 }, { LIBRERO, 0, 3, 3 }, { SILLA, 4, 2, 4 }, { MESITA, 5, 2, 4 },
            { CAJONERA, 0, 7, 2 }, { CAJONERA, 1, 7, 2 }, { CAJONERA, 2, 7, 2 }, { ESTANTE, 0, 5, 3 }, { MESA, 4, 6, 4 }, { SILLA, 4, 5, 4 }, { SILLA, 5, 5, 4 }, { SILLA, 4, 7, 2 }, { SILLA, 5, 7, 2 }, { LIBRERO, 7, 6, 1 }, { CAJON, 7, 7, 4 },
        },
    } } },
    { id = "casau", plantas = { {
        mapa = { "AAAAtttCCCC", "AAAAtttCCCC", "AAAAtttCCCC", "AAAAtttCCCC", "BBBBBBBBBBB", "BBBBBBBBBBB", "BBBBBBBBBBB", "BBBBBBBBBBB", "...ppppp...", "...ppppp..." },
        puertas = { { 5, 4, "N" }, { 2, 4, "N" }, { 8, 4, "N" }, { 5, 8, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 0, 2, 4 }, { ESTANTE, 3, 2, 1 }, { CAMA, 9, 0, 4 }, { MESITA, 8, 0, 4 }, { CAMA, 9, 2, 4 }, { ESTANTE, 7, 2, 3 }, { MESITA, 5, 1, 4 }, { SILLA, 4, 1, 3 }, { SILLA, 6, 1, 1 },
            { CAJONERA, 0, 7, 2 }, { CAJONERA, 1, 7, 2 }, { ESTANTE, 0, 5, 3 }, { BARRA, 3, 6, 3 }, { BARRA, 3, 7, 3 }, { MESA, 7, 6, 4 }, { SILLA, 7, 5, 4 }, { SILLA, 8, 5, 4 }, { SILLA, 7, 7, 2 }, { SILLA, 8, 7, 2 }, { LIBRERO, 10, 5, 1 }, { LIBRERO, 10, 6, 1 },
            { SILLA, 3, 8, 4 }, { SILLA, 7, 8, 4 },
        },
    } } },
    { id = "casapatio", plantas = { {
        mapa = { "AAAABBBCCCC", "AAAABBBCCCC", "AAAABBBCCCC", "AAAABBBCCCC", "DDDDvvvEEEE", "DDDDvvvEEEE", "DDDDvvvEEEE", "FFFFFFFFFFF", "FFFFFFFFFFF", "FFFFFFFFFFF", "FFFFFFFFFFF", "...ppppp..." },
        puertas = { { 4, 2, "W" }, { 7, 2, "W" }, { 5, 4, "N" }, { 4, 5, "W" }, { 7, 5, "W" }, { 5, 7, "N" }, { 5, 11, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 0, 2, 4 }, { ESTANTE, 3, 0, 4 }, { CAMA, 9, 0, 4 }, { MESITA, 8, 0, 4 }, { CAMA, 9, 2, 4 }, { ESTANTE, 7, 0, 4 }, { LIBRERO, 4, 0, 4 }, { SILLA, 5, 0, 4 }, { LIBRERO, 6, 0, 4 },
            { ESTANTE, 0, 4, 3 }, { ESTANTE, 0, 5, 3 }, { ESTANTE, 0, 6, 3 }, { CAJON, 3, 4, 4 }, { CAJON, 3, 6, 4 }, { CAJONERA, 10, 4, 1 }, { CAJONERA, 10, 5, 1 }, { CAJONERA, 10, 6, 1 }, { CAJON, 7, 4, 4 }, { FOGATA, 5, 5, 4 },
            { MESA, 2, 9, 4 }, { SILLA, 2, 8, 4 }, { SILLA, 3, 8, 4 }, { SILLA, 2, 10, 2 }, { SILLA, 3, 10, 2 }, { MESITA, 8, 9, 4 }, { SILLA, 7, 9, 3 }, { SILLA, 9, 9, 1 }, { LIBRERO, 10, 7, 1 }, { LIBRERO, 0, 7, 3 },
        },
    } } },
    { id = "casagaleria", plantas = { {
        mapa = { "AAAABBBBCCCC", "AAAABBBBCCCC", "AAAABBBBCCCC", "AAAABBBBCCCC", "AAAABBBBCCCC", "pppppppppppp", "pppppppppppp" }, puertas = { { 1, 5, "N" }, { 5, 5, "N" }, { 9, 5, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 0, 2, 4 }, { ESTANTE, 3, 0, 4 }, { CAJON, 3, 4, 4 }, { CAMA, 9, 0, 4 }, { MESITA, 11, 0, 4 }, { CAMA, 10, 2, 4 }, { ESTANTE, 8, 0, 4 }, { CAJON, 11, 4, 4 },
            { CAJONERA, 4, 0, 4 }, { CAJONERA, 5, 0, 4 }, { ESTANTE, 6, 0, 4 }, { MESA, 5, 2, 4 }, { SILLA, 5, 1, 4 }, { SILLA, 6, 1, 4 }, { SILLA, 5, 3, 2 }, { SILLA, 6, 3, 2 }, { SILLA, 3, 5, 4 }, { MESITA, 4, 5, 4 }, { SILLA, 7, 5, 4 }, { SILLA, 11, 5, 4 },
        },
    } } },
    { id = "casados", plantas = { {
        mapa = { "AAAABBBB", "AAAABBBB", "AAAABBBB", "CCCCDDDD", "CCCCDDDD", "CCCCDDDD", "CCCCDDDD", "pppppppp", "pppppppp" }, puertas = { { 1, 3, "N" }, { 6, 3, "N" }, { 1, 7, "N" }, { 6, 7, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { ESTANTE, 3, 0, 4 }, { CAMA, 6, 0, 4 }, { MESITA, 5, 0, 4 }, { ESTANTE, 4, 0, 4 },
            { CAJONERA, 3, 3, 1 }, { CAJONERA, 3, 4, 1 }, { MESITA, 0, 5, 4 }, { SILLA, 0, 4, 4 }, { SILLA, 0, 6, 2 }, { CAJON, 3, 6, 4 }, { CAJONERA, 4, 3, 3 }, { CAJONERA, 4, 4, 3 }, { MESITA, 7, 5, 4 }, { SILLA, 7, 4, 4 }, { SILLA, 7, 6, 2 }, { CAJON, 4, 6, 4 },
            { SILLA, 3, 7, 4 }, { SILLA, 4, 7, 4 },
        },
    } } },
    { id = "casaredonda", plantas = { {
        mapa = { "..AAAA..", ".AAAAAA.", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", "AAAAAAAA", ".AAAAAA.", "..AAAA..", "..pppp.." }, puertas = { { 4, 8, "N" } },
        muebles = {
            { CAMA, 2, 0, 4 }, { MESITA, 4, 0, 4 }, { ESTANTE, 5, 0, 4 }, { CAMA, 0, 2, 4 }, { CAMA, 6, 2, 4 }, { MESA, 3, 4, 4 }, { SILLA, 3, 3, 4 }, { SILLA, 4, 3, 4 }, { SILLA, 3, 5, 2 }, { SILLA, 4, 5, 2 },
            { CAJONERA, 0, 4, 3 }, { CAJONERA, 0, 5, 3 }, { LIBRERO, 7, 4, 1 }, { CAJON, 7, 5, 4 }, { CAJON, 1, 6, 4 }, { LIBRERO, 2, 7, 2 }, { LIBRERO, 5, 7, 2 },
        },
    } } },
    { id = "casaalas", plantas = { {
        mapa = { "AAAABBBBBBCCCC", "AAAABBBBBBCCCC", "AAAABBBBBBCCCC", "AAAABBBBBBCCCC", "DDDDBBBBBBEEEE", "DDDDBBBBBBEEEE", "DDDDBBBBBBEEEE", "DDDDBBBBBBEEEE", "...pppppppp...", "...pppppppp..." },
        puertas = { { 4, 2, "W" }, { 10, 2, "W" }, { 4, 6, "W" }, { 10, 6, "W" }, { 6, 8, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 0, 3, 4 }, { ESTANTE, 3, 0, 4 }, { CAMA, 12, 0, 4 }, { MESITA, 11, 0, 4 }, { CAMA, 12, 3, 4 }, { ESTANTE, 10, 0, 4 }, { CAMA, 0, 4, 4 }, { MESITA, 2, 4, 4 }, { CAMA, 0, 7, 4 },
            { ESTANTE, 13, 4, 1 }, { ESTANTE, 13, 5, 1 }, { ESTANTE, 13, 6, 1 }, { CAJON, 12, 7, 4 }, { CAJON, 13, 7, 4 }, { CAJON, 11, 4, 4 }, { CAJONERA, 4, 0, 4 }, { CAJONERA, 5, 0, 4 }, { CAJONERA, 8, 0, 4 }, { ESTANTE, 9, 0, 4 },
            { MESA, 6, 3, 4 }, { MESITA, 8, 3, 4 }, { SILLA, 6, 2, 4 }, { SILLA, 7, 2, 4 }, { SILLA, 8, 2, 4 }, { SILLA, 6, 4, 2 }, { SILLA, 7, 4, 2 }, { SILLA, 8, 4, 2 }, { LIBRERO, 4, 7, 2 }, { LIBRERO, 9, 7, 2 }, { SILLA, 3, 8, 4 }, { MESITA, 4, 8, 4 }, { SILLA, 10, 8, 4 },
        },
    } } },
    { id = "casabalcon", plantas = {
        {
            mapa = { "AAAAABBB", "AAAAABBB", "AAAAABBB", "AAAAACCC", "AAAAACCC", "AAAAACCC", "AAAAACCC", "pppppppp", "pppppppp" }, escalera = { 0, 1 }, puertas = { { 2, 7, "N" }, { 5, 1, "W" }, { 5, 5, "W" } },
            muebles = {
                { MESA, 2, 3, 4 }, { SILLA, 2, 2, 4 }, { SILLA, 3, 2, 4 }, { SILLA, 2, 4, 2 }, { SILLA, 3, 4, 2 }, { LIBRERO, 4, 0, 4 }, { LIBRERO, 0, 6, 3 }, { ESTANTE, 7, 0, 4 }, { ESTANTE, 6, 0, 4 }, { CAJON, 7, 2, 4 },
                { CAJONERA, 5, 3, 4 }, { CAJONERA, 6, 3, 4 }, { ESTANTE, 7, 3, 4 }, { CAJONERA, 7, 5, 1 }, { SILLA, 0, 7, 4 }, { MESITA, 5, 7, 4 }, { SILLA, 6, 7, 4 },
            },
        },
        {
            mapa = { "DDEEEEEE", "DDEEEEEE", "DDEEEEEE", "DDEEEEEE", "DDFFFFFF", "DDFFFFFF", "DDFFFFFF", "tttttttt", "tttttttt" }, puertas = { { 2, 2, "W" }, { 2, 5, "W" }, { 1, 7, "N" }, { 5, 7, "N" } },
            muebles = {
                { CAMA, 3, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 6, 0, 4 }, { ESTANTE, 7, 2, 1 }, { LIBRERO, 4, 3, 2 }, { CAMA, 3, 4, 4 }, { MESITA, 5, 4, 4 }, { CAMA, 6, 4, 4 }, { ESTANTE, 7, 6, 1 }, { CAJON, 2, 6, 4 }, { SILLA, 3, 7, 4 }, { MESITA, 4, 7, 4 }, { SILLA, 7, 7, 4 },
            },
        },
    } },
    { id = "casona", plantas = {
        {
            mapa = { "AAAAAABBBBBB", "AAAAAABBBBBB", "AAAAAABBBBBB", "AAAAAABBBBBB", "AAAAAACCCCCC", "AAAAAACCCCCC", "AAAAAACCCCCC", "AAAAAACCCCCC", "ppppppp.....", "ppppppp....." }, escalera = { 0, 1 }, puertas = { { 3, 8, "N" }, { 6, 2, "W" }, { 6, 6, "W" } },
            muebles = {
                { MESA, 2, 3, 4 }, { SILLA, 2, 2, 4 }, { SILLA, 3, 2, 4 }, { SILLA, 2, 4, 2 }, { SILLA, 3, 4, 2 }, { LIBRERO, 3, 0, 4 }, { LIBRERO, 4, 0, 4 }, { CAJONERA, 0, 6, 3 }, { ESTANTE, 0, 7, 3 },
                { CAJONERA, 7, 0, 4 }, { CAJONERA, 8, 0, 4 }, { CAJONERA, 10, 0, 4 }, { ESTANTE, 11, 0, 4 }, { BARRA, 8, 2, 4 }, { BARRA, 9, 2, 4 }, { BARRA, 10, 2, 4 }, { SILLA, 8, 3, 2 }, { SILLA, 9, 3, 2 }, { SILLA, 10, 3, 2 },
                { ESTANTE, 7, 4, 4 }, { ESTANTE, 8, 4, 4 }, { ESTANTE, 9, 4, 4 }, { CAJON, 11, 4, 4 }, { CAJON, 11, 5, 4 }, { CAJON, 11, 7, 4 }, { CAJON, 10, 7, 4 }, { SILLA, 0, 8, 4 }, { MESITA, 1, 8, 4 }, { SILLA, 6, 8, 4 },
            },
        },
        {
            mapa = { "DDEEEEtttttt", "DDEEEEtttttt", "DDEEEEtttttt", "DDEEEEtttttt", "DDFFFFtttttt", "DDFFFFtttttt", "DDFFFFtttttt", "DDFFFFtttttt", "ttttttt.....", "ttttttt....." }, puertas = { { 2, 2, "W" }, { 2, 6, "W" }, { 6, 2, "W" }, { 1, 8, "N" } },
            muebles = {
                { CAMA, 2, 0, 4 }, { MESITA, 4, 0, 4 }, { ESTANTE, 5, 0, 4 }, { CAMA, 3, 3, 4 }, { CAMA, 2, 4, 4 }, { MESITA, 4, 4, 4 }, { ESTANTE, 5, 4, 4 }, { CAMA, 3, 7, 4 },
                { MESA, 8, 2, 4 }, { SILLA, 8, 1, 4 }, { SILLA, 9, 1, 4 }, { SILLA, 8, 3, 2 }, { SILLA, 9, 3, 2 }, { SILLA, 11, 6, 1 }, { MESITA, 11, 7, 4 }, { SILLA, 4, 8, 4 },
            },
        },
    } },
    { id = "casatorre", plantas = {
        {
            mapa = { "AAAAAA", "AAAAAA", "AAAAAA", "AAAAAA", "AAAAAA", "AAAAAA", ".pppp." }, escalera = { 0, 1 }, puertas = { { 3, 6, "N" } },
            muebles = { { CAJONERA, 2, 0, 4 }, { CAJONERA, 3, 0, 4 }, { ESTANTE, 5, 0, 4 }, { MESA, 3, 3, 4 }, { SILLA, 3, 2, 4 }, { SILLA, 4, 2, 4 }, { SILLA, 3, 4, 2 }, { SILLA, 4, 4, 2 }, { CAJON, 0, 5, 4 }, { CAJON, 5, 5, 4 } },
        },
        { mapa = { "BBBBBB", "BBBBBB", "BBBBBB", "BBBBBB", "BBBBBB", "BBBBBB", ".tttt." }, escalera = { 2, 1 }, puertas = { { 3, 6, "N" } }, muebles = { { CAMA, 4, 0, 4 }, { MESITA, 5, 1, 4 }, { CAMA, 4, 3, 4 }, { SILLA, 4, 6, 4 }, { ESTANTE, 1, 5, 2 } } },
        { mapa = { "tttttt", "tttttt", "tttttt", "tttttt", "tttttt", "tttttt", "......" }, muebles = { { MESITA, 4, 2, 4 }, { SILLA, 4, 1, 4 }, { SILLA, 5, 2, 1 }, { SILLA, 0, 5, 2 }, { SILLA, 5, 5, 2 } } },
    } },
    { id = "granja", plantas = { {
        mapa = {
            "AAAABBBBvvvvvvvv", "AAAABBBBvvvvvvvv", "AAAABBBBvvvvvvvv", "AAAABBBBvvvvvvvv", "CCCCCCCCvvvvvvvv", "CCCCCCCCvvvvvvvv", "CCCCCCCCvvvvvvvv", "CCCCCCCCvvvvvvvv", "ppppppppvvvvvvvv", "ppppppppvvvvvvvv",
        },
        puertas = { { 1, 4, "N" }, { 6, 4, "N" }, { 3, 8, "N" }, { 8, 6, "W" }, { 12, 10, "N" } },
        muebles = {
            { CAMA, 0, 0, 4 }, { MESITA, 2, 0, 4 }, { CAMA, 0, 2, 4 }, { ESTANTE, 3, 0, 4 }, { CAMA, 6, 0, 4 }, { MESITA, 5, 0, 4 }, { CAMA, 6, 2, 4 }, { ESTANTE, 4, 0, 4 }, { CAJONERA, 0, 7, 2 }, { CAJONERA, 1, 7, 2 }, { ESTANTE, 0, 5, 3 },
            { MESA, 4, 6, 4 }, { SILLA, 4, 5, 4 }, { SILLA, 5, 5, 4 }, { SILLA, 4, 7, 2 }, { SILLA, 5, 7, 2 }, { CAJON, 7, 7, 4 }, { SILLA, 0, 8, 4 }, { MESITA, 1, 8, 4 }, { SILLA, 7, 8, 4 },
        },
    } } },
}

-- Patios y exteriores ----------------------------------------------------------------------------------------------

local PATIOS = {
    { id = "fogata", plantas = { {
        mapa = { "..vvv..", ".vvvvv.", "vvvvvvv", "vvvvvvv", "vvvvvvv", ".vvvvv.", "..vvv.." }, puertas = { { 3, 7, "N" }, { 3, 0, "N" } },
        muebles = { { FOGATA, 3, 3, 4 }, { SILLA, 3, 1, 4 }, { SILLA, 1, 3, 3 }, { SILLA, 5, 3, 1 }, { SILLA, 3, 5, 2 }, { MESITA, 1, 4, 4 }, { MESITA, 5, 4, 4 } },
    } } },
    { id = "merendero", plantas = { {
        mapa = { "cccccccc", "cccccccc", "cccccccc", "cccccccc", "cccccccc" },
        muebles = {
            { MESA, 1, 2, 4 }, { SILLA, 1, 1, 4 }, { SILLA, 2, 1, 4 }, { SILLA, 1, 3, 2 }, { SILLA, 2, 3, 2 }, { MESA, 5, 2, 4 }, { SILLA, 5, 1, 4 }, { SILLA, 6, 1, 4 }, { SILLA, 5, 3, 2 }, { SILLA, 6, 3, 2 },
        },
    } } },
    { id = "jardin", plantas = { {
        mapa = { "vvvvvvvvv", "vvvvvvvvv", "vvvcccvvv", "vvvcccvvv", "vvvcccvvv", "vvvvvvvvv", "vvvvvvvvv" }, puertas = { { 4, 7, "N" }, { 4, 0, "N" } },
        muebles = { { MESITA, 4, 3, 4 }, { SILLA, 3, 3, 3 }, { SILLA, 5, 3, 1 }, { SILLA, 1, 1, 3 }, { SILLA, 7, 1, 1 }, { SILLA, 1, 5, 3 }, { SILLA, 7, 5, 1 } },
    } } },
    { id = "huertovallado", plantas = { {
        mapa = { "AAAvvvvvvvv", "AAAvvvvvvvv", "AAAvvvvvvvv", "vvvvvvvvvvv", "vvvvvvvvvvv", "vvvvvvvvvvv", "vvvvvvvvvvv", "vvvvvvvvvvv" }, puertas = { { 1, 3, "N" }, { 5, 8, "N" }, { 11, 4, "W" } },
        muebles = { { ESTANTE, 0, 0, 4 }, { CAJON, 2, 0, 4 }, { CAJON, 2, 1, 4 }, { CAJONERA, 0, 2, 3 } },
    } } },
    { id = "mercado", plantas = { {
        mapa = { "cccccc", "cccccc", "cccccc" }, muros = { { 0, 0, "N", 6 }, { 0, 0, "W", 2 }, { 6, 0, "W", 2 } },
        muebles = { { ESTANTE, 0, 0, 4 }, { ESTANTE, 1, 0, 4 }, { CAJON, 4, 0, 4 }, { CAJON, 5, 0, 4 }, { BARRA, 1, 2, 4 }, { BARRA, 2, 2, 4 }, { BARRA, 3, 2, 4 }, { BARRA, 4, 2, 4 } },
    } } },
    -- Un fondo alto y sitio delante: el lugar de la rocola.
    { id = "escenario", plantas = { {
        mapa = { ".cccccc.", ".cccccc.", ".cccccc.", "vvvvvvvv", "vvvvvvvv", "vvvvvvvv", "vvvvvvvv" }, muros = { { 1, 0, "N", 6 }, { 1, 0, "W", 2 }, { 7, 0, "W", 2 } }, puertas = { { 4, 7, "N" } },
        muebles = { { CAJON, 1, 0, 4 }, { MESITA, 6, 0, 4 }, { SILLA, 1, 4, 2 }, { SILLA, 2, 4, 2 }, { SILLA, 5, 4, 2 }, { SILLA, 6, 4, 2 }, { SILLA, 1, 5, 2 }, { SILLA, 2, 5, 2 }, { SILLA, 5, 5, 2 }, { SILLA, 6, 5, 2 } },
    } } },
    { id = "quiosco", plantas = { {
        mapa = { ".ppp.", "ppppp", "ppppp", "ppppp", ".ppp." }, abiertos = { { 2, 5, "N" }, { 2, 0, "N" }, { 0, 2, "W" }, { 5, 2, "W" } },
        muebles = { { MESITA, 2, 2, 4 }, { SILLA, 1, 1, 4 }, { SILLA, 3, 1, 4 }, { SILLA, 1, 3, 2 }, { SILLA, 3, 3, 2 } },
    } } },
}

-- Animales ------------------------------------------------------------------------------------------------------------

local CORRALES = {
    { id = "establo", zona = true, plantas = { {
        mapa = { "ccccccccc", "ccccccccc", "ccccccccc", "vvvvvvvvv", "vvvvvvvvv", "vvvvvvvvv", "vvvvvvvvv", "vvvvvvvvv" },
        muros = { { 0, 0, "N", 9 }, { 0, 0, "W", 3 }, { 9, 0, "W", 3 }, { 3, 0, "W", 2 }, { 6, 0, "W", 2 } }, puertas = { { 4, 8, "N" } },
        muebles = { { COMEDEROS, 0, 0, 4 }, { COMEDEROS, 3, 0, 4 }, { COMEDEROS, 6, 0, 4 } },
    } } },
    { id = "gallineros", zona = true, plantas = { {
        mapa = { "AAAvvvvvvv", "AAAvvvvvvv", "AAAvvvvvvv", "vvvvvvvvvv", "vvvvvvvvvv", "vvvvvvvvvv" }, puertas = { { 1, 3, "N" }, { 5, 6, "N" } },
        muebles = { { GALLINERO, 4, 0, 1 }, { GALLINERO, 7, 0, 1 }, { COMEDERO, 0, 5, 4 }, { COMEDERO, 2, 5, 4 }, { ESTANTE, 0, 0, 4 }, { CAJON, 2, 0, 4 }, { CAJON, 2, 2, 4 } },
    } } },
    { id = "corralredondo", zona = true, plantas = { {
        mapa = { "...vvvv...", ".vvvvvvvv.", ".vvvvvvvv.", "vvvvvvvvvv", "vvvvvvvvvv", "vvvvvvvvvv", "vvvvvvvvvv", ".vvvvvvvv.", ".vvvvvvvv.", "...vvvv..." }, puertas = { { 5, 10, "N" } },
        muebles = { { COMEDEROS, 4, 0, 4 }, { COMEDERO, 1, 1, 4 } },
    } } },
    { id = "porqueriza", zona = true, plantas = { {
        mapa = { "ccccvvvvv", "ccccvvvvv", "ccccvvvvv", "ccccvvvvv", "ccccvvvvv" }, muros = { { 0, 0, "N", 4 }, { 0, 0, "W", 5 }, { 0, 5, "N", 4 } }, puertas = { { 9, 2, "W" } },
        muebles = { { COMEDEROS, 0, 0, 4 }, { COMEDEROS, 0, 4, 4 }, { COMEDERO, 5, 0, 4 } },
    } } },
    { id = "establogrande", zona = true, plantas = { {
        mapa = {
            "AAAccccccccc", "AAAccccccccc", "AAAccccccccc", "AAAccccccccc", "vvvvvvvvvvvv", "vvvvvvvvvvvv", "vvvvvvvvvvvv", "vvvvvvvvvvvv", "vvvvvvvvvvvv", "vvvvvvvvvvvv",
        },
        muros = { { 3, 0, "N", 9 }, { 12, 0, "W", 4 }, { 6, 0, "W", 2 }, { 9, 0, "W", 2 } }, puertas = { { 1, 4, "N" }, { 6, 10, "N" } },
        muebles = { { ESTANTE, 0, 0, 4 }, { CAJON, 2, 0, 4 }, { CAJON, 2, 1, 4 }, { CAJONERA, 0, 2, 3 }, { COMEDEROS, 3, 0, 4 }, { COMEDEROS, 6, 0, 4 }, { COMEDEROS, 9, 0, 4 }, { COMEDERO, 0, 9, 4 } },
    } } },
}

LN.PlanosDibujados = {}
for _, g in ipairs({ { "estructura", ESTRUCTURA }, { "ambientes", AMBIENTES }, { "bases", BASES }, { "patios", PATIOS }, { "corrales", CORRALES } }) do
    for _, p in ipairs(g[2]) do
        p.grupo = g[1]
        LN.PlanosDibujados[#LN.PlanosDibujados + 1] = p
    end
end

return LN.PlanosDibujados
