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
-- ancho: el de la lista; con él, una nota larga ocupa las filas que le hagan falta.
function Filas.agrupar(t, ancho)
    local dentro = false
    for _, d in ipairs(t) do
        if d.dibujar == Filas.seccion or d.dibujar == Filas.titulo then d.nivel, dentro = 0, true
        else d.nivel = dentro and (d.hondo and 2 or 1) or 0 end
    end
    if ancho then t = Filas.repartirNotas(t, ancho) end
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

-- Dos líneas por fila: las notas que no caben siguen en otra.
function Filas.repartirNotas(t, ancho)
    local todas = {}
    for _, d in ipairs(t) do
        todas[#todas + 1] = d
        if d.dibujar == Filas.nota then
            local lineas = Tema.partir(d.nombre, ancho - d.nivel * Tema.sangria - Tema.margen * 4 - (d.icono and Tema.icono or 0))
            d.lineas = { lineas[1], lineas[2] }
            for i = 3, #lineas, 2 do
                todas[#todas + 1] = { dibujar = Filas.nota, nombre = d.nombre, lineas = { lineas[i], lineas[i + 1] }, conIcono = d.icono ~= nil, continua = true, hondo = d.hondo, nivel = d.nivel, ayuda = d.ayuda, pulsar = d.pulsar }
            end
        end
    end
    return todas
end

local GROSOR, CODO = 2, 6

--- Dibuja la rama que une la fila con su grupo y devuelve cuánto se sangra.
function Filas.sangrar(f, d)
    local nivel = d.nivel or 0
    if nivel == 0 then return 0 end
    local c, alto, h = C.acento, f.height, Tema.hueco
    local function trazo(x, y, w, l) f:drawRect(x, y, w, l, 0.3, c.r, c.g, c.b) end
    if nivel == 2 and d.sigueUno then trazo(Tema.margen, -h, GROSOR, alto + h) end
    local x, medio = Tema.margen + (nivel - 1) * Tema.sangria, math.floor(alto / 2)
    if d.continua then -- Sigue la nota de arriba: la rama pasa de largo.
        if d.sigue then trazo(x, -h, GROSOR, alto + h) end
        return nivel * Tema.sangria
    end
    trazo(x, -h, GROSOR, (d.sigue and alto or medio - CODO) + h)
    -- Codo redondeado.
    trazo(x + 1, medio - CODO, GROSOR, 3)
    trazo(x + 2, medio - 3, GROSOR, 2)
    trazo(x + 4, medio - 1, GROSOR, GROSOR)
    trazo(x + CODO, medio, nivel * Tema.sangria - x - CODO, GROSOR)
    return nivel * Tema.sangria
end

--- Fondo e icono de una fila. Devuelve dónde empieza el texto. Lo que se puede pulsar va en tarjeta; lo que solo informa, con
-- una línea debajo.
function Filas.base(f, d, encima)
    local s, lado = Filas.sangrar(f, d), Tema.icono
    local m = s + Tema.margen
    if d.pulsar or d.elegida then Tema.panel(f, Tema.TEX.tarjeta, s, 0, f.width - s, f.height, (d.elegida or encima and not d.apagada) and C.encima or C.tarjeta, 0.95)
    else f:drawRect(m, f.height - 1, f.width - m - Tema.margen, 1, 1, C.tarjeta.r, C.tarjeta.g, C.tarjeta.b) end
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
    local x, a = Tema.margen * 2 + Tema.icono, C.acento
    x = x + Tema.texto(f, d.nombre, x, y, f.width - Tema.icono - Tema.margen * 3, a) + Tema.margen
    if x < f.width then f:drawRect(x, math.floor(y + Tema.FH / 2), f.width - x - Tema.margen, 1, 0.35, a.r, a.g, a.b) end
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
function Filas.nota(f, d, encima)
    if encima and d.pulsar then Tema.panel(f, Tema.TEX.tarjeta, 0, 0, f.width, f.height, C.tarjeta, 1) end
    local x = Filas.sangrar(f, d) + Tema.margen * 2
    if d.icono then
        Tema.dibujarIcono(f, d.icono, x - Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, d.color or C.tenue)
        x = x + Tema.icono
    elseif d.conIcono then x = x + Tema.icono end
    if not d.lineas then return Tema.parrafo(f, d.nombre, x, 0, f.width - x - Tema.margen * 2, C.tenue, 2) end
    local alto = math.min(Tema.FH, math.floor(f.height / #d.lineas))
    local y = (f.height - alto * (d.continua and 2 or #d.lineas)) / 2
    for i, s in ipairs(d.lineas) do f:drawText(s, x, math.floor(y + (i - 1) * alto), C.tenue.r, C.tenue.g, C.tenue.b, 1, UIFont.Small) end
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
    local w = math.floor(math.min(ancho * 0.42, Tema.FH * 9))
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

-- Subir, bajar y el agarre para arrastrar, al final de una fila que se ordena.
local ORDEN = { { "subir", "subir" }, { "bajar", "bajar" }, { "agarre", "arrastrar" } }
local function zonaOrden(ancho)
    local paso = Tema.iconoMini + Tema.margen * 2
    return ancho - paso * #ORDEN - Tema.margen, paso
end

--- Qué se pulsó en una fila que se ordena: "subir", "bajar", "agarre" o nil.
function Filas.parteOrden(d, x, ancho)
    local ox, paso = zonaOrden(ancho)
    local o = d.orden and x >= ox and ORDEN[math.floor((x - ox) / paso) + 1]
    return o and o[1] or nil
end

local function dibujarOrden(f, d, encima)
    local ox, paso = zonaOrden(f.width)
    local parte = encima and Filas.parteOrden(d, getMouseX() - f:getAbsoluteX(), f.width)
    for i, o in ipairs(ORDEN) do
        local puede = o[1] == "agarre" or d.orden[o[1]]
        Tema.dibujarIcono(f, o[2], ox + (i - 1) * paso + Tema.margen, (f.height - Tema.iconoMini) / 2, Tema.iconoMini, parte == o[1] and puede and C.acento or C.tenue, puede and 1 or 0.3)
    end
    d.ayuda = parte and d.orden.ayudas[parte] or d.orden.ayuda
    return ox
end

-- Cuánto ocupa el nombre: si no cabe con el detalle, se reparten el sitio según d.parte. Se mide una vez por ancho.
local function anchoNombre(d, queda)
    if d.queda == queda then return d.anchoNombre end
    local tm = getTextManager()
    local suyo, otro = tm:MeasureStringX(UIFont.Small, d.nombre), tm:MeasureStringX(UIFont.Small, d.detalle or "")
    local hueco = otro > 0 and Tema.margen * 3 or Tema.margen
    d.queda, d.anchoNombre = queda, suyo + otro + hueco <= queda and suyo + 1 or math.max(queda * (d.parte or 0.6), queda - otro - hueco)
    return d.anchoNombre
end

--- Nombre a la izquierda y detalle a la derecha. d.boton: texto de un botón al final. d.orden: { subir, bajar, ayuda, ayudas },
-- en las que se ordenan.
function Filas.detalle(f, d, encima)
    local x, y = Filas.base(f, d, encima)
    local fin = f.width
    if d.boton then
        local bx, bw = zonaBoton(d.boton, f.width)
        Tema.boton(f, bx, 3, bw, f.height - 6, d, encima and getMouseX() - f:getAbsoluteX() >= bx)
        Tema.texto(f, d.boton, bx + Tema.margen * 1.5, y, bw - Tema.margen * 2, C.texto)
        fin = bx
    end
    if d.orden then fin = dibujarOrden(f, d, encima) end
    local w = Tema.texto(f, d.nombre, x, y, anchoNombre(d, fin - x), d.apagada and C.apagado or d.colorNombre or C.texto)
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

--- Botón que ocupa toda la fila, sin pasar de lo que mide una columna. d.principal: lo que más se hace en esa página, uno
-- como mucho. d.mal: quita o borra algo.
function Filas.accion(f, d, encima)
    local s = Filas.sangrar(f, d)
    local w, h = math.min(f.width - s, Tema.FH * 28), math.min(f.height, Tema.filaOrden)
    local arriba, x = math.floor((f.height - h) / 2), s + Tema.margen * 2 + Tema.icono
    local icono, texto = Tema.boton(f, s, arriba, w, h, d, encima)
    Tema.dibujarIcono(f, d.icono, s + Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, icono)
    local van = Tema.texto(f, d.nombre, x, (f.height - Tema.FH) / 2, s + w - x - Tema.margen, texto)
    if d.detalle then Tema.textoDerecha(f, d.detalle, s + w - Tema.margen, (f.height - Tema.FH) / 2, s + w - x - van - Tema.margen * 2, d.apagada and C.apagado or C.regular) end
end

--- Vuelve a la página de la que se vino: un enlace, no una acción.
function Filas.volver(f, d, encima)
    local color = encima and C.texto or C.acento
    Tema.dibujarIcono(f, "anterior", Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, color)
    local x = Tema.margen * 2 + Tema.icono
    local w = Tema.texto(f, d.nombre, x, (f.height - Tema.FH) / 2, f.width - x - Tema.margen, color)
    if d.detalle then Tema.textoDerecha(f, d.detalle, f.width - Tema.margen, (f.height - Tema.FH) / 2, f.width - x - w - Tema.margen * 2, C.tenue) end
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
        local x = s + (i - 1) * w
        local bajo = raton >= x and raton < x + w
        if bajo then d.ayuda = b.ayuda end
        local icono, texto = Tema.boton(f, x, 0, w - Tema.hueco, f.height, b, bajo)
        Tema.dibujarIcono(f, b.icono, x + Tema.margen, (f.height - Tema.icono) / 2, Tema.icono, icono)
        local tx = Tema.margen * 1.5 + Tema.icono
        Tema.texto(f, b.nombre, x + tx, (f.height - Tema.FH) / 2, w - Tema.hueco - tx - 2, texto)
    end
end

function Filas.pulsarBotones(d, x, ancho)
    local s, w = reparto(d, ancho)
    local b = x >= s and d.botones[math.floor((x - s) / w) + 1]
    if b and not b.apagada then b.pulsar() end
end

--- Añade un botón que envía un pedido y repinta. Textos: clave y clave_ayuda.
function Filas.boton(t, icono, clave, pedido, alCambiar, detalle, principal)
    t[#t + 1] = {
        dibujar = Filas.accion, principal = principal, icono = icono, nombre = LN.T(clave), ayuda = LN.T(clave .. "_ayuda"), detalle = detalle,
        pulsar = function()
            LN.Canal.pedir(pedido)
            alCambiar()
        end,
    }
end

return Filas
