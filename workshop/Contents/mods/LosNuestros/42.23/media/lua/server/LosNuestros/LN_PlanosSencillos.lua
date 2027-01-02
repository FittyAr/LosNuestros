-- Los planos sencillos: medidas de cada cuarto, puertas y muebles. Los de formas más vistosas, en LN_PlanosDibujados.
-- Qué significa cada campo, en LN_Planos. Una obra empezada recuerda sus piezas por número: lo que ya hay aquí no se
-- cambia, se añade otro.

local CAMA, MESA, SILLA, CAJONERA, ESTANTE, CAJON = "Wood_Bed", "Wood_TableLvl1", "Wood_Chair_Lvl1", "Wood_TableDrawerLvl1", "Wood_Bookcase_Lvl1", "Wood_Crate_Lvl1"
local COMEDERO, COMEDEROS, GALLINERO = "FeedingTroughSimple", "FeedingTroughDouble", "ChickenHutch"

LN.PlanosSencillos = {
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

return LN.PlanosSencillos
