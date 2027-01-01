-- Colores, medidas, iconos y dibujo. Todo sale del tamaño de letra del juego.

require "LosNuestros/LN_Nucleo"

local Tema = {}
LN.Tema = Tema

local NEAT = "media/ui/NeatUI/"
Tema.TEX = {
    ventana = NEAT .. "DefaultPanel/MainPanelBG_RoundTop.png",
    titulo = NEAT .. "DefaultPanel/MainTitle_BG.png",
    contenido = NEAT .. "DefaultPanel/ContentPanel_BG.png",
    tarjeta = NEAT .. "DefaultPanel/InnerPanel_BG.png",
}

Tema.COLOR = {
    acento = { r = 0.56, g = 0.75, b = 0.42 },
    texto = { r = 0.92, g = 0.92, b = 0.90 },
    tenue = { r = 0.64, g = 0.64, b = 0.62 },
    apagado = { r = 0.42, g = 0.42, b = 0.41 },
    bien = { r = 0.45, g = 0.80, b = 0.42 },
    regular = { r = 0.93, g = 0.70, b = 0.26 },
    mal = { r = 0.92, g = 0.38, b = 0.30 },
    radio = { r = 0.45, g = 0.70, b = 0.92 },
    fondo = { r = 0.09, g = 0.10, b = 0.09 },
    hundido = { r = 0.06, g = 0.07, b = 0.06 },
    tarjeta = { r = 0.17, g = 0.18, b = 0.16 },
    encima = { r = 0.24, g = 0.26, b = 0.22 },
    cabecera = { r = 0.05, g = 0.06, b = 0.05 },
    elegida = { r = 0.25, g = 0.34, b = 0.19 },
    borde = { r = 0.30, g = 0.37, b = 0.25 },
}

function Tema.medir()
    local tm = getTextManager()
    Tema.FH = tm:getFontHeight(UIFont.Small)
    Tema.FHM = tm:getFontHeight(UIFont.Medium)
    Tema.margen = math.max(4, math.floor(Tema.FH * 0.4))
    Tema.icono = math.floor(Tema.FH * 1.35)
    Tema.iconoMini = math.floor(Tema.FH * 0.85)
    Tema.sangria = Tema.margen * 3
    Tema.filaOrden = math.floor(Tema.FH * 1.9)
    Tema.filaPersona = Tema.FH * 3 + Tema.margen * 3
    Tema.filaEquipo = Tema.FH * 2 + Tema.margen * 3
    Tema.hueco = 3 -- Entre filas de una lista.
    Tema.barra = math.max(8, math.floor(Tema.FH * 0.6))
end

local texturas = {}
-- Solo se recuerda si se encontró: al arrancar, alguna textura puede no estar lista.
local function textura(ruta)
    local t = texturas[ruta]
    if not t then
        t = getTexture(ruta)
        texturas[ruta] = t
    end
    return t
end

function Tema.texturaIcono(nombre)
    return textura("media/ui/LosNuestros/" .. nombre .. ".png")
end

function Tema.dibujarIcono(ui, nombre, x, y, lado, color, alfa)
    local t = Tema.texturaIcono(nombre)
    if t then ui:drawTextureScaled(t, math.floor(x), math.floor(y), lado, lado, alfa or 1, color.r, color.g, color.b) end
end

--- Panel con esquinas redondeadas de NeatUI. x, y son relativas a ui.
function Tema.panel(ui, ruta, x, y, w, h, color, alfa)
    if w <= 0 or h <= 0 then return end
    local nueve = NinePatchTexture.getSharedTexture(ruta)
    if nueve then
        nueve:render(ui:getAbsoluteX() + x, ui:getAbsoluteY() + y, w, h, color.r, color.g, color.b, alfa)
    else
        ui:drawRect(x, y, w, h, alfa, color.r, color.g, color.b)
    end
end

--- Escribe el texto recortado al ancho y devuelve lo que ocupa.
function Tema.texto(ui, s, x, y, ancho, color, fuente)
    fuente = fuente or UIFont.Small
    s = NeatTool.truncateText(s, math.floor(ancho), fuente)
    ui:drawText(s, math.floor(x), math.floor(y), color.r, color.g, color.b, 1, fuente)
    return getTextManager():MeasureStringX(fuente, s)
end

function Tema.textoDerecha(ui, s, x, y, ancho, color)
    s = NeatTool.truncateText(s, math.floor(ancho), UIFont.Small)
    local w = getTextManager():MeasureStringX(UIFont.Small, s)
    ui:drawText(s, math.floor(x - w), math.floor(y), color.r, color.g, color.b, 1, UIFont.Small)
    return w
end

--- Escribe el texto en varias líneas, como mucho tantas como lineas.
function Tema.parrafo(ui, s, x, y, ancho, color, lineas)
    local tm, linea, n = getTextManager(), "", 1
    for palabra in string.gmatch(s, "%S+") do
        local larga = linea == "" and palabra or linea .. " " .. palabra
        if linea ~= "" and n < lineas and tm:MeasureStringX(UIFont.Small, larga) > ancho then
            Tema.texto(ui, linea, x, y + (n - 1) * Tema.FH, ancho, color)
            linea, n = palabra, n + 1
        else
            linea = larga
        end
    end
    if linea ~= "" then Tema.texto(ui, linea, x, y + (n - 1) * Tema.FH, ancho, color) end
end

--- Las líneas en las que cabe el texto.
function Tema.partir(s, ancho)
    local tm, t, linea = getTextManager(), {}, nil
    for palabra in string.gmatch(s, "%S+") do
        local larga = linea and linea .. " " .. palabra or palabra
        if linea and tm:MeasureStringX(UIFont.Small, larga) > ancho then
            t[#t + 1], linea = linea, palabra
        else linea = larga end
    end
    t[#t + 1] = linea
    return t
end

--- El cuerpo de un botón. Uno solo por página va relleno (principal); los demás, con contorno. Devuelve los colores del
-- icono y del texto.
function Tema.boton(ui, x, y, w, h, o, encima)
    local C, T = Tema.COLOR, Tema.TEX.tarjeta
    if o.apagada then
        Tema.panel(ui, T, x, y, w, h, C.tarjeta, 0.5)
        return C.apagado, C.apagado
    end
    if encima then Tema.panel(ui, T, x, y, w, h, C.encima, 1)
    elseif o.principal then Tema.panel(ui, T, x, y, w, h, C.elegida, 1)
    else
        Tema.panel(ui, T, x, y, w, h, C.borde, 1)
        Tema.panel(ui, T, x + 1, y + 1, w - 2, h - 2, C.hundido, 1)
    end
    return o.mal and C.mal or C.acento, C.texto
end

--- Verde, amarillo o rojo para un valor de 0 (mal) a 1 (bien).
function Tema.colorNivel(v)
    if v >= 0.65 then return Tema.COLOR.bien elseif v >= 0.35 then return Tema.COLOR.regular end
    return Tema.COLOR.mal
end

function Tema.medidor(ui, icono, x, y, ancho, valor)
    local C, lado = Tema.COLOR, Tema.iconoMini
    local color = valor and Tema.colorNivel(valor) or C.apagado
    Tema.dibujarIcono(ui, icono, x, y, lado, color)
    local bx, bw, bh = x + lado + 3, ancho - lado - 3, math.max(3, math.floor(lado * 0.35))
    local by = y + math.floor((lado - bh) / 2)
    ui:drawRect(bx, by, bw, bh, 0.9, 0.04, 0.04, 0.04)
    if valor then ui:drawRect(bx, by, math.floor(bw * math.max(0, math.min(1, valor))), bh, 1, color.r, color.g, color.b) end
end

return Tema
