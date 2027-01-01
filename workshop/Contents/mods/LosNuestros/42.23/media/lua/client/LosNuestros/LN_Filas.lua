-- Filas de lista que comparten las páginas del panel. Cada una es { dibujar, pulsar, ... }.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"

local Tema = LN.Tema
local C = Tema.COLOR
local Filas = {}
LN.UI = LN.UI or {}
LN.UI.Filas = Filas

--- Coloca las filas en árbol, para ver de un vistazo qué hay dentro de qué. Tras una cabecera van en el primer
-- nivel; las que llevan d.hondo, dentro de la última que no lo lleva. La llama el panel con todas las páginas.
function Filas.agrupar(t)
    local dentro = false
    for _, d in ipairs(t) do
        if d.dibujar == Filas.seccion or d.dibujar == Filas.titulo then d.nivel, dentro = 0, true
        else d.nivel = dentro and (d.hondo and 2 or 1) or 0 end
    end
    -- De abajo arriba: si más abajo queda otra del mismo nivel, la línea sigue.
    local uno, dos = false, false
    for i = #t, 1, -1 do
        local d = t[i]
        d.sigueUno, d.sigue = uno, uno
        if d.nivel == 0 then uno, dos = false, false
        elseif d.nivel == 1 then uno, dos = true, false
        else d.sigue, dos = dos, true end
    end
    return t
end

local GROSOR, CODO = 2, 6

--- Dibuja la rama que une la fila con su grupo y devuelve cuánto se sangra.
function Filas.sangrar(f, d)
    local nivel = d.nivel or 0
    if nivel == 0 then return 0 end
    local c, alto, h = C.acento, f.height, Tema.hueco
    local function trazo(x, y, w, l) f:drawRect(x, y, w, l, 0.45, c.r, c.g, c.b) end
    if nivel == 2 and d.sigueUno then trazo(Tema.margen, -h, GROSOR, alto + h) end
    local x, medio = Tema.margen + (nivel - 1) * Tema.sangria, math.floor(alto / 2)
    trazo(x, -h, GROSOR, (d.sigue and alto or medio - CODO) + h)
    -- Codo redondeado.
    trazo(x + 1, medio - CODO, GROSOR, 3)
    trazo(x + 2, medio - 3, GROSOR, 2)
    trazo(x + 4, medio - 1, GROSOR, GROSOR)
    trazo(x + CODO, medio, nivel * Tema.sangria - x - CODO, GROSOR)
    return nivel * Tema.sangria
end

--- Fondo e icono de una fila. Devuelve dónde empieza el texto.
function Filas.base(f, d, encima)
    local s, lado = Filas.sangrar(f, d), Tema.icono
    local m = s + Tema.margen
    Tema.panel(f, Tema.TEX.tarjeta, s, 0, f.width - s, f.height, (d.elegida or encima and d.pulsar and not d.apagada) and C.encima or C.tarjeta, 0.95)
    if d.elegida then f:drawRect(s, 3, 3, f.height - 6, 1, C.acento.r, C.acento.g, C.acento.b) end
    if d.textura then f:drawTextureScaled(d.textura, m, math.floor((f.height - lado) / 2), lado, lado, 1, 1, 1, 1)
    else Tema.dibujarIcono(f, d.icono, m, (f.height - lado) / 2, lado, d.apagada and C.apagado or d.color or C.tenue) end
    return m + lado + Tema.margen, (f.height - Tema.FH) / 2
end

--- Pide algo que responde { ok, texto }, lo dice en el pie y rehace la página. h: { decir, actualizar }.
function Filas.pedirYDecir(pedido, d, h)
    local r = LN.Canal.pedir(pedido, d)
    if r then h.decir(r.texto, r.ok and C.bien or C.regular) end
    h.actualizar()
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
    if d.icono then
        Tema.dibujarIcono(f, d.icono, x - Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, d.color or C.tenue)
        x = x + Tema.icono
    end
    Tema.parrafo(f, d.nombre, x, math.min(2, (f.height - Tema.FH * 2) / 2), f.width - x - Tema.margen * 2, C.tenue, 2)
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
    local x, y = Filas.base(f, quitando and { icono = "quitar", color = C.mal, pulsar = d.pulsar, nivel = d.nivel, sigue = d.sigue, sigueUno = d.sigueUno } or d, encima)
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
    if d.quitar and x < (d.nivel or 0) * Tema.sangria + Tema.margen * 2 + Tema.icono then return "quitar" end
    local vx, vw = zonaValor(ancho)
    if x < vx then return nil end
    return x < vx + vw / 2 and -1 or 1
end

-- Botón con texto al final de una fila; lo comparten el dibujo y el clic. Nunca más de media fila.
local function zonaBoton(texto, ancho)
    local w = math.min(math.floor(ancho / 2), getTextManager():MeasureStringX(UIFont.Small, texto) + Tema.margen * 3)
    return ancho - w - 3, w
end

--- Si se pulsó el botón de la fila.
function Filas.enBoton(d, x, ancho)
    return d.boton ~= nil and x >= zonaBoton(d.boton, ancho)
end

--- Nombre a la izquierda y detalle a la derecha. d.boton: texto de un botón al final.
function Filas.detalle(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local fin = f.width
    if d.boton then
        local bx, bw = zonaBoton(d.boton, f.width)
        Tema.panel(f, Tema.TEX.tarjeta, bx, 3, bw, f.height - 6, encima and getMouseX() - f:getAbsoluteX() >= bx and C.encima or C.elegida, 1)
        Tema.texto(f, d.boton, bx + Tema.margen * 1.5, y, bw - Tema.margen * 2, C.texto)
        fin = bx
    end
    local w = Tema.texto(f, d.nombre, x, y, (fin - x) * (d.parte or 0.6), d.apagada and C.apagado or d.colorNombre or C.texto)
    Tema.textoDerecha(f, d.detalle or "", fin - Tema.margen, y, fin - x - w - Tema.margen * 3, d.colorDetalle or d.color or C.tenue)
end

-- Diez cuadros de nivel y, al final, un botón. El botón mide siempre lo mismo para que las escalas queden alineadas.
local function zonaEscala(d, ancho)
    local _, boton = zonaBoton(d.botonAncho, ancho)
    local lado = math.max(5, math.floor(Tema.FH * 0.45))
    local paso = lado + 2
    return ancho - boton - 3 - Tema.margen - paso * 10, paso, lado, ancho - boton - 3, boton
end

--- Qué se pulsó en una escala: el nivel (1 a 10), "boton" o nil.
function Filas.parteEscala(d, x, ancho)
    local ex, paso, _, bx = zonaEscala(d, ancho)
    if x >= bx then return d.boton and "boton" or nil end
    local n = math.floor((x - ex) / paso) + 1
    return n >= 1 and n <= 10 and n or nil
end

--- Nombre, en qué está y su nivel en diez cuadros: llenos los que tiene, a medias los que le faltan para su meta.
-- d: sabe, meta, estado, colorEstado, boton, botonAncho, propuesta (meta que pone el botón), ayudaDe(parte).
function Filas.escala(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local ex, paso, lado, bx, bw = zonaEscala(d, f.width)
    local parte = encima and Filas.parteEscala(d, getMouseX() - f:getAbsoluteX(), f.width) or nil
    d.ayuda = d.ayudaDe(parte)
    -- Con el ratón encima se ve ya la meta que quedaría.
    local meta = d.meta
    if parte == "boton" then meta = d.propuesta elseif parte and parte > d.sabe then meta = parte end
    local ey, a, v = math.floor((f.height - lado) / 2), C.acento, C.hundido
    for i = 1, 10 do
        local cx = ex + (i - 1) * paso
        if i <= d.sabe then f:drawRect(cx, ey, lado, lado, 1, a.r, a.g, a.b)
        else
            f:drawRect(cx, ey, lado, lado, 1, v.r, v.g, v.b)
            if i <= (meta or 0) then f:drawRect(cx, ey, lado, lado, 0.4, a.r, a.g, a.b) end
        end
    end
    if d.boton then
        Tema.panel(f, Tema.TEX.tarjeta, bx, 3, bw, f.height - 6, parte == "boton" and C.encima or d.propuesta and C.elegida or C.cabecera, 1)
        Tema.texto(f, d.boton, bx + Tema.margen * 1.5, y, bw - Tema.margen * 2, d.propuesta and C.texto or C.tenue)
    end
    local w = Tema.texto(f, d.nombre, x, y, (ex - x) * 0.65, C.texto)
    local queda = ex - x - w - Tema.margen * 2
    if queda > Tema.FH * 2 then Tema.textoDerecha(f, d.estado, ex - Tema.margen, y, queda, d.colorEstado or C.tenue) end
end

--- Fila que contiene a las que van debajo (con hondo) y se pliega.
function Filas.padre(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local lado = Tema.iconoMini
    Tema.dibujarIcono(f, d.abierta and "abierta" or "cerrada", f.width - Tema.margen - lado, (f.height - lado) / 2, lado, C.acento)
    local w = Tema.texto(f, d.nombre, x, y, (f.width - x) * 0.6, C.texto)
    Tema.textoDerecha(f, d.detalle, f.width - Tema.margen * 2 - lado, y, f.width - x - w - lado - Tema.margen * 4, d.colorDetalle or C.tenue)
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

-- Dónde empieza cada uno de los botones de una fila y lo que mide.
local function reparto(d, ancho)
    local s = (d.nivel or 0) * Tema.sangria
    return s, (ancho - s + Tema.hueco) / #d.botones
end

--- Varios botones en una fila. d.botones: { { icono, nombre, ayuda, apagada, pulsar } }; la fila responde con Filas.pulsarBotones.
function Filas.botones(f, d, encima)
    Filas.sangrar(f, d)
    local s, w = reparto(d, f.width)
    local raton = encima and getMouseX() - f:getAbsoluteX() or -1
    d.ayuda = nil
    for i, b in ipairs(d.botones) do
        local x, viva = s + (i - 1) * w, not b.apagada
        local bajo = raton >= x and raton < x + w
        if bajo then d.ayuda = b.ayuda end
        Tema.panel(f, Tema.TEX.tarjeta, x, 0, w - Tema.hueco, f.height, viva and (bajo and C.encima or C.elegida) or C.tarjeta, 1)
        Tema.dibujarIcono(f, b.icono, x + Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, viva and C.acento or C.apagado)
        local tx = Tema.margen * 1.5 + Tema.icono
        Tema.texto(f, b.nombre, x + tx, (f.height - Tema.FH) / 2, w - Tema.hueco - tx - 2, viva and C.texto or C.apagado)
    end
end

function Filas.pulsarBotones(d, x, ancho)
    local s, w = reparto(d, ancho)
    local b = x >= s and d.botones[math.floor((x - s) / w) + 1]
    if b and not b.apagada then b.pulsar() end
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
