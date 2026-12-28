-- Filas de lista que comparten las páginas del panel. Cada una es { dibujar, pulsar, ... }.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"

local Tema = LN.Tema
local C = Tema.COLOR
local Filas = {}
LN.UI = LN.UI or {}
LN.UI.Filas = Filas

--- Marca como hijas las filas que van detrás de una cabecera: se dibujan sangradas y unidas por una línea,
-- para ver de qué grupo son. La llama el panel con todas las páginas.
function Filas.agrupar(t)
    local dentro = false
    for _, d in ipairs(t) do
        if d.dibujar == Filas.seccion or d.dibujar == Filas.titulo then dentro = true else d.hija = dentro end
    end
    return t
end

--- Dibuja la línea del grupo y devuelve cuánto se sangra la fila.
function Filas.sangrar(f, d)
    if not d.hija then return 0 end
    local c = C.acento
    f:drawRect(Tema.margen, 0, 2, f.height + Tema.hueco, 0.6, c.r, c.g, c.b)
    return Tema.sangria
end

--- Fondo e icono de una fila. Devuelve dónde empieza el texto.
function Filas.base(f, d, encima)
    local s, lado = Filas.sangrar(f, d), Tema.icono
    local m = s + Tema.margen
    Tema.panel(f, Tema.TEX.tarjeta, s, 0, f.width - s, f.height, encima and d.pulsar and not d.apagada and C.encima or C.tarjeta, 0.95)
    if d.textura then f:drawTextureScaled(d.textura, m, math.floor((f.height - lado) / 2), lado, lado, 1, 1, 1, 1)
    else Tema.dibujarIcono(f, d.icono, m, (f.height - lado) / 2, lado, d.apagada and C.apagado or d.color or C.tenue) end
    return m + lado + Tema.margen, (f.height - Tema.FH) / 2
end

function Filas.titulo(f, d)
    local y = f.height - Tema.FH - 4
    Tema.dibujarIcono(f, d.icono, Tema.margen, y - (Tema.icono - Tema.FH) / 2, Tema.icono, C.acento)
    Tema.texto(f, d.nombre, Tema.margen * 2 + Tema.icono, y, f.width - Tema.icono - Tema.margen * 3, C.acento)
end

--- Cabecera que se abre y se cierra. Más oscura que sus filas, con una franja y separada del grupo anterior.
function Filas.seccion(f, d, encima)
    local arriba, a = math.floor(f.height * 0.16), C.acento
    local alto = f.height - arriba
    local m, y = Tema.margen, arriba + (alto - Tema.FH) / 2
    Tema.panel(f, Tema.TEX.tarjeta, 0, arriba, f.width, alto, encima and C.encima or C.cabecera, 1)
    f:drawRect(0, arriba, 3, alto, 1, a.r, a.g, a.b)
    f:drawRect(0, f.height - 1, f.width, 1, 0.6, a.r, a.g, a.b)
    Tema.dibujarIcono(f, d.icono, m, arriba + (alto - Tema.icono) / 2, Tema.icono, C.acento)
    local lado = Tema.iconoMini
    Tema.dibujarIcono(f, d.abierta and "abierta" or "cerrada", f.width - m - lado, arriba + (alto - lado) / 2, lado, C.acento)
    Tema.texto(f, d.nombre, m * 2 + Tema.icono, y, f.width - Tema.icono - lado - m * 4, C.acento)
end

--- Texto suelto, sin tarjeta.
function Filas.nota(f, d)
    local x = Filas.sangrar(f, d) + Tema.margen * 2
    Tema.parrafo(f, d.nombre, x, 2, f.width - x - Tema.margen * 2, C.tenue, 2)
end

-- Zona con lo que ya hay guardado, a la izquierda de la casilla; la comparten el dibujo y el clic.
local function zonaGuardado(ancho)
    local w = math.floor(ancho * 0.3)
    return ancho - Tema.icono - Tema.margen * 2 - w, w
end

--- Si se pulsó la señal de lo guardado.
function Filas.enGuardado(d, x, ancho)
    local gx, gw = zonaGuardado(ancho)
    return d.guardado ~= nil and x >= gx and x < gx + gw
end

--- Una flecha en el mundo lleva hasta un lugar { x, y, z, nombre }.
function Filas.senalar(l)
    if LN.Canal.pedir("senalar", { x = l.x, y = l.y, z = l.z }) then HaloTextHelper.addGoodText(getSpecificPlayer(0), LN.T("Comida_Senal", l.nombre)) end
end

--- d.guardado: { n, distancia }, cuánto hay en la base y a qué distancia.
function Filas.casilla(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local lado = Tema.icono
    Tema.dibujarIcono(f, d.valor and "marcada" or "sinmarcar", f.width - Tema.margen - lado, (f.height - lado) / 2, lado, d.valor and C.acento or C.apagado)
    local fin = f.width - lado - Tema.margen * 2
    if d.guardado then
        local gx, gw = zonaGuardado(f.width)
        local mini = Tema.iconoMini
        Tema.dibujarIcono(f, "senal", gx + gw - mini, (f.height - mini) / 2, mini, encima and C.acento or C.bien)
        Tema.textoDerecha(f, d.textoGuardado, gx + gw - mini - 4, y, gw - mini - 4, C.bien)
        fin = gx - Tema.margen
    end
    Tema.texto(f, d.nombre, x, y, fin - x, C.texto)
end

-- Zona del valor, compartida por el dibujo y el clic.
local function zonaValor(ancho)
    local w = math.floor(ancho * 0.42)
    return ancho - w - Tema.margen, w
end

--- Valor con - y +. d.quitar: el icono de la izquierda sirve para quitar la fila.
function Filas.numero(f, d, encima)
    local quitando = d.quitar and encima
    local x, y = Filas.base(f, quitando and { icono = "quitar", color = C.mal, pulsar = d.pulsar, hija = d.hija } or d, encima)
    local vx, vw = zonaValor(f.width)
    local lado = Tema.iconoMini
    Tema.dibujarIcono(f, "menos", vx, (f.height - lado) / 2, lado, C.texto)
    Tema.dibujarIcono(f, "mas", vx + vw - lado, (f.height - lado) / 2, lado, C.texto)
    local s = NeatTool.truncateText(d.textoValor, vw - lado * 2 - 8, UIFont.Small)
    local c = d.colorValor or C.acento
    f:drawTextCentre(s, vx + vw / 2, y, c.r, c.g, c.b, 1, UIFont.Small)
    Tema.texto(f, d.nombre, x, y, vx - x - Tema.margen, C.texto)
end

--- Qué se pulsó en una fila de valor: -1, 1, "quitar" o nil.
function Filas.parteNumero(d, x, ancho)
    if d.quitar and x < (d.hija and Tema.sangria or 0) + Tema.margen * 2 + Tema.icono then return "quitar" end
    local vx, vw = zonaValor(ancho)
    if x < vx then return nil end
    return x < vx + vw / 2 and -1 or 1
end

--- Nombre a la izquierda y detalle a la derecha.
function Filas.detalle(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local w = Tema.texto(f, d.nombre, x, y, (f.width - x) * (d.parte or 0.6), d.apagada and C.apagado or d.colorNombre or C.texto)
    Tema.textoDerecha(f, d.detalle or "", f.width - Tema.margen, y, f.width - x - w - Tema.margen * 3, d.colorDetalle or d.color or C.tenue)
end

--- Botón que ocupa toda la fila.
function Filas.accion(f, d, encima)
    local viva = not d.apagada
    local s = Filas.sangrar(f, d)
    Tema.panel(f, Tema.TEX.tarjeta, s, 0, f.width - s, f.height, viva and (encima and C.encima or C.elegida) or C.tarjeta, 1)
    local x = s + Tema.margen * 2 + Tema.icono
    Tema.dibujarIcono(f, d.icono, s + Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, viva and C.acento or C.apagado)
    local w = Tema.texto(f, d.nombre, x, (f.height - Tema.FH) / 2, f.width - x - Tema.margen, viva and C.texto or C.apagado)
    if d.detalle then Tema.textoDerecha(f, d.detalle, f.width - Tema.margen, (f.height - Tema.FH) / 2, f.width - x - w - Tema.margen * 2, viva and C.regular or C.apagado) end
end

--- Añade un botón que envía un pedido y repinta. Textos: clave y clave_ayuda.
function Filas.boton(t, icono, clave, pedido, alCambiar, detalle)
    t[#t + 1] = {
        dibujar = Filas.accion, icono = icono, nombre = LN.T(clave), ayuda = LN.T(clave .. "_ayuda"), detalle = detalle,
        pulsar = function()
            LN.Canal.pedir(pedido)
            alCambiar()
        end,
    }
end

return Filas
