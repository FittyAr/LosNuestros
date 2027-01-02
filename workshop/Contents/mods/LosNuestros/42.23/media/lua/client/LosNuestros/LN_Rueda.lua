-- La rueda del juego, la que se abre manteniendo V, con lo nuestro dentro. Se describe como una lista de opciones; las que
-- tienen hijas abren otra rueda. Todo lleva su icono.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_FilasComunidad"

local Rueda = {}
LN.UI.Rueda = Rueda

local CABEN = 10     -- Con más porciones no se distinguen: el resto pasa a otra rueda.
local ANCHO = 24     -- Letras por renglón en el centro de la rueda.

--- Añade a la lista una opción: fn(d) al elegirla. motivo: por qué no se puede; se ve en la rueda y se repite al pulsarla.
function Rueda.opcion(lista, icono, texto, d, fn, motivo)
    local o = { icono = icono, texto = texto, d = d, fn = fn, motivo = motivo and LN.UI.FilasComunidad.motivo(motivo) or nil }
    lista[#lista + 1] = o
    return o
end

--- Una opción que abre otra rueda. Devuelve la lista en la que poner lo suyo.
function Rueda.sub(lista, icono, texto)
    local o = Rueda.opcion(lista, icono, texto)
    o.hijas = {}
    return o.hijas
end

--- Algo que está puesto o no.
function Rueda.casilla(lista, texto, d, fn, si) return Rueda.opcion(lista, si and "marcada" or "sinmarcar", texto, d, fn) end

-- El centro de la rueda es estrecho y el juego no parte los renglones.
local function enRenglones(texto)
    local t, largo = {}, 0
    for palabra in string.gmatch(texto, "%S+") do
        if largo > 0 and largo + #palabra + 1 > ANCHO then
            t[#t + 1], largo = "\n", 0
        elseif largo > 0 then
            t[#t + 1], largo = " ", largo + 1
        end
        t[#t + 1], largo = palabra, largo + #palabra
    end
    return table.concat(t)
end

local function menu() return getPlayerRadialMenu(0) end

local function elegir(o)
    if o.motivo then return HaloTextHelper.addBadText(getSpecificPlayer(0), o.motivo) end
    if o.hijas then return Rueda.abrir(o.hijas, o.de) end
    LN.intentar("Rueda: " .. o.texto, o.fn, o.d)
end

--- Pone una opción en la rueda que esté abierta. de: la lista en la que está, para poder regresar a ella.
function Rueda.poner(o, de)
    o.de = de
    menu():addSlice(enRenglones(o.texto .. (o.motivo and ". " .. o.motivo or "")), LN.Tema.texturaIcono(o.icono), elegir, o)
end

--- Abre una rueda con esa lista. vuelta: la lista a la que se regresa, si la hay; se recuerda.
function Rueda.abrir(lista, vuelta)
    local m = menu()
    vuelta = vuelta or lista.vuelta
    lista.vuelta = vuelta
    if m:isReallyVisible() then m:undisplay() end
    m:clear()
    local caben = vuelta and CABEN - 1 or CABEN
    for i, o in ipairs(lista) do
        if i == caben and #lista > caben then
            local resto = {}
            for j = i, #lista do resto[#resto + 1] = lista[j] end
            Rueda.poner({ icono = "masopciones", texto = LN.T("Rueda_Mas"), hijas = resto }, lista)
            break
        end
        Rueda.poner(o, lista)
    end
    if vuelta then Rueda.poner({ icono = "anterior", texto = LN.T("Rueda_Atras"), hijas = vuelta }) end
    m:center()
    m:addToUIManager()
    if JoypadState.players[1] then
        m:setHideWhenButtonReleased(Joypad.DPadUp)
        setJoypadFocus(0, m)
    end
end

return Rueda
