-- Lo que se puede hacer con gente ajena al grupo: solo datos.
--   en       situaciones en las que aparece (ver LN.Encuentros)
--   alcance  distancia máxima; nil si no importa
--   parte    grupo de LN.CONTRATO que necesita
--   riesgo   se marca como arriesgada
--   aparece  condición extra para mostrarse (campo del contacto)
-- El orden fija el número de cada acción dentro de su situación.

require "LosNuestros/LN_Nucleo"

local Tratos = {}
LN.Tratos = Tratos

local HABLAR = 4   -- Alcance de conversación de LOS.
local GRITAR = 25
local AMENAZAR = 15

Tratos.LISTA = {
    -- Combate
    { id = "alto", en = { hostil = true }, alcance = GRITAR, parte = "tregua", riesgo = true },
    { id = "manosarriba", en = { hostil = true }, alcance = AMENAZAR, parte = "rendicion", riesgo = true },
    { id = "rendirme", en = { hostil = true }, parte = "rendirme", riesgo = true },
    { id = "paz", en = { tregua = true }, alcance = GRITAR, parte = "paz" },
    { id = "separarse", en = { tregua = true }, alcance = GRITAR, parte = "marchar" },
    { id = "dejarir", en = { hostil = true, tregua = true, calma = true }, alcance = AMENAZAR, parte = "rendicion", aparece = "rendidos" },
    { id = "misretirada", en = { hostil = true, tregua = true, pidiendo = true }, parte = "combate", aparece = "conmigo", kind = "fallback", icono = "retirada" },
    { id = "misconmigo", en = { hostil = true, tregua = true }, parte = "combate", aparece = "conmigo", kind = "onme", icono = "conmigo" },
    { id = "misfuego", en = { hostil = true }, parte = "combate", aparece = "conmigo", kind = "fire", icono = "fuego" },
    { id = "romper", en = { tregua = true }, parte = "tregua", riesgo = true },

    -- Encuentro tranquilo
    { id = "saludar", en = { calma = true }, alcance = AMENAZAR, parte = "saludo" },
    { id = "unirse", en = { calma = true }, alcance = HABLAR, parte = "reclutar" },
    { id = "unirsetodos", en = { calma = true }, alcance = HABLAR, parte = "reclutar", aparece = "varios" },
    { id = "obligar", en = { calma = true }, alcance = HABLAR, parte = "obligar", aparece = "obligable", riesgo = true },
    { id = "comerciar", en = { calma = true }, alcance = AMENAZAR, parte = "comercio" },
    { id = "necesidades", en = { calma = true }, alcance = HABLAR, parte = "comercio" },
    { id = "quienes", en = { calma = true }, alcance = HABLAR, parte = "presentarse" },
    { id = "frecuencia", en = { calma = true }, alcance = HABLAR, parte = "frecuencia" },
    { id = "suyo", en = { calma = true }, alcance = HABLAR, parte = "suGrupo", aparece = "admiten" },
    { id = "marchar", en = { calma = true }, alcance = AMENAZAR, parte = "marchar" },
    { id = "amenazar", en = { calma = true }, alcance = AMENAZAR, parte = "rendicion", riesgo = true, icono = "manosarriba" },

    -- Por radio
    { id = "llamar", en = { radio = true }, parte = "radioAjena", pregunta = "call" },
    { id = "radiotregua", en = { radio = true }, parte = "radioAjena", pregunta = "truce", aparece = "enemigos", icono = "paz" },
    { id = "radiocomercio", en = { radio = true }, parte = "radioAjena", pregunta = "trade", icono = "comerciar" },
    { id = "radionecesidades", en = { radio = true }, parte = "radioAjena", pregunta = "need", icono = "necesidades" },
    { id = "radionoticias", en = { radio = true }, parte = "radioAjena", pregunta = "news" },
    { id = "radiodonde", en = { radio = true }, parte = "radioAjena", pregunta = "where" },
    { id = "radioayuda", en = { radio = true }, parte = "radioAjena", pregunta = "help" },
}

Tratos.MAXIMO = 10 -- Teclas 1 a 9 y 0.

Tratos.porId = {}
for _, a in ipairs(Tratos.LISTA) do
    a.icono = a.icono or a.id
    Tratos.porId[a.id] = a
end

return Tratos
