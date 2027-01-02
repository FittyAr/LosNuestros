-- Lo encargado, sobre el escenario: la silueta de cada obra y del muro hasta que estén construidos, y un icono en cada sitio.
-- Se dibuja antes que las ventanas y no dentro del mundo: allí el juego apaga la profundidad y la gente se vería a través de las paredes.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"

local Tema = LN.Tema
local C = Tema.COLOR
local Fantasmas = {}
LN.Fantasmas = Fantasmas

local REFRESCO_MS = 2500
local QUIETA = 2             -- Casillas que se mueve la vista sin que haga falta elegir otra vez.
local LEJOS, TOPE = 45, 200  -- Casillas desde el centro de la vista y piezas a la vez.
local ALFA = 0.5
local ICONO = { guardia = "puesto", aparcar = "aparcar", servir = "servir", quema = "quema", refugio = "refugio", descarga = "maletero", taller = "vehiculos" }
local TINTE = { espera = { r = 0.65, g = 0.85, b = 1 }, enMarcha = { r = 0.6, g = 1, b = 0.6 }, fallo = { r = 1, g = 0.5, b = 0.4 }, mudanza = { r = 1, g = 0.85, b = 0.5 } }
local SIEMPRE, GESTIONANDO = 1, 2

local lienzo, datos, lista, proxima, revisar, formas = nil, nil, {}, 0, 0, {}
local vista = nil -- De dónde salió la lista: { datos, x, y, planta }.
local tomas, tomasEn, TOMAS_MS = {}, 0, 5000
Fantasmas.activos, Fantasmas.modo = false, SIEMPRE

--- La llama LN_Entrada cada medio segundo.
function Fantasmas.vigilar(ajustes)
    Fantasmas.modo = ajustes and ajustes.SitiosEscenario or SIEMPRE
    Fantasmas.tomas = ajustes ~= nil and ajustes.TomasDebajo == true
    Fantasmas.activos = ajustes ~= nil and (ajustes.FantasmasObras == true or Fantasmas.modo <= GESTIONANDO)
end

--- Vuelve a preguntar enseguida: algo ha cambiado.
function Fantasmas.refrescar() proxima, revisar = 0, 0 end

--- Las baldosas de una obra, como se verán construidas: { { x, y, z, nombre } }.
function Fantasmas.piezas(que, lado)
    local clave = que .. lado
    if formas[clave] then return formas[clave] end
    local info, t = SpriteConfigManager.GetObjectInfo(que), {}
    local cara = nil
    for _, n in ipairs(LN.CARAS[lado]) do cara = cara or info and info:getFace(n) end
    if not cara then return t end
    for z = 0, cara:getzLayers() - 1 do
        for x = 0, cara:getWidth() - 1 do
            for y = 0, cara:getHeight() - 1 do
                local p = cara:getTileInfo(x, y, z)
                if p and p:getSpriteName() then t[#t + 1] = { x = x, y = y, z = z, nombre = p:getSpriteName() } end
            end
        end
    end
    formas[clave] = t
    return t
end

function Fantasmas.en3D()
    return Viewpoint ~= nil and Viewpoint.Loot ~= nil and type(Viewpoint.Loot.viewOn) == "function" and Viewpoint.Loot.viewOn() == true
end

local function gestionando()
    local p = LN.Panel and LN.Panel.instancia
    return LN.UI.Marcador and LN.UI.Marcador.cursor ~= nil or p ~= nil and p:getIsVisible()
end

local function preparar()
    if not lienzo then
        lienzo = ISUIElement:new(0, 0, 1, 1)
        lienzo:initialise()
        lienzo:instantiate()
    end
    return lienzo
end

-- Se ve si está en tu planta, o en la calle si miras desde arriba.
local function aLaVista(p, planta)
    if p.z == planta then return true end
    if p.z > planta then return false end
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    return sq ~= nil and sq:isOutside()
end

-- Las baldosas que tocan ahora, de atrás adelante: las de cerca del centro de la vista.
local function elegir()
    local jugador, t = getSpecificPlayer(0), {}
    if not jugador or not datos then lista, vista = t, nil return end
    local planta = LN.Camara.planta()
    local px, py = getCore():getScreenWidth() / 2, getCore():getScreenHeight() / 2
    local cx, cy = screenToIsoX(0, px, py, planta), screenToIsoY(0, px, py, planta)
    local v = vista
    if v and v.datos == datos and v.planta == planta and math.abs(v.x - cx) < QUIETA and math.abs(v.y - cy) < QUIETA then return end
    lista, vista = t, { datos = datos, x = cx, y = cy, planta = planta }
    local function pon(p, estado)
        if #t >= TOPE or math.abs(p.x - cx) > LEJOS or math.abs(p.y - cy) > LEJOS or not aLaVista(p, planta) then return end
        for _, b in ipairs(p.baldosas or Fantasmas.piezas(p.que, p.lado)) do
            local textura = getTexture(b.nombre)
            if textura then t[#t + 1] = { textura = textura, x = p.x + b.x, y = p.y + b.y, z = p.z + b.z, alto = p.alto or 0, tinte = TINTE[estado] } end
        end
    end
    for _, p in ipairs(datos.piezas) do
        if p.piezas then for _, q in ipairs(p.piezas) do pon(q, p.estado) end else pon(p, p.estado) end
    end
    table.sort(t, function(a, b)
        local da, db = a.x + a.y + a.z * 3, b.x + b.y + b.z * 3
        if da ~= db then return da < db end
        if a.x ~= b.x then return a.x < b.x end
        return a.alto < b.alto
    end)
    t.sitios = {}
    for _, s in ipairs(datos.sitios) do if aLaVista(s, planta) then t.sitios[#t.sitios + 1] = { icono = ICONO[s.cual], nombre = s.nombre, x = s.x, y = s.y, z = s.z, dir = s.dir } end end
    for _, p in ipairs(datos.piezas) do
        if p.id and aLaVista(p, planta) then
            t.sitios[#t.sitios + 1] = {
                icono = "obras", obra = true, hecho = p.hecho, tinte = TINTE[p.estado], x = p.x, y = p.y, z = p.z,
                nombre = LN.T("Fantasma_" .. p.estado, p.nombre, tostring(math.floor(p.hecho * 100))),
            }
        end
    end
end

-- Tres puntos en el suelo, hacia donde mira un guardia.
local function rumbo(ui, s)
    local h = LN.UI.Marcador.haciaDonde(s.dir)
    for i = 1, h and 3 or 0 do
        local x, y = s.x + 0.5 + h[1] * i * 0.4, s.y + 0.5 + h[2] * i * 0.4
        ui:drawRect(math.floor(isoToScreenX(0, x, y, s.z)) - 2, math.floor(isoToScreenY(0, x, y, s.z)) - 2, 4, 4, 0.9 - i * 0.2, C.radio.r, C.radio.g, C.radio.b)
    end
end

-- El icono de un sitio, con su nombre al pasar el ratón por encima. Las obras llevan una barra con lo que ya hay.
local function icono(ui, s, lado, ancho, alto)
    local x, y = isoToScreenX(0, s.x + 0.5, s.y + 0.5, s.z), isoToScreenY(0, s.x + 0.5, s.y + 0.5, s.z)
    if x < -lado or y < -lado or x > ancho + lado or y > alto + lado then return end
    local hueco = math.max(2, math.floor(lado * 0.18))
    if s.dir then rumbo(ui, s) end
    x, y = math.floor(x - lado / 2), math.floor(y - lado * 1.6)
    ui:drawRect(x - hueco, y - hueco, lado + hueco * 2, lado + hueco * 2 + (s.obra and 4 or 0), 0.55, C.hundido.r, C.hundido.g, C.hundido.b)
    Tema.dibujarIcono(ui, s.icono, x, y, lado, s.tinte or C.radio, 0.9)
    if s.obra then ui:drawRect(x, y + lado + hueco, math.floor(lado * s.hecho), 3, 0.9, C.bien.r, C.bien.g, C.bien.b) end
    local mx, my = getMouseX(), getMouseY()
    if mx >= x - hueco and mx <= x + lado + hueco and my >= y - hueco and my <= y + lado + hueco then
        local w = getTextManager():MeasureStringX(UIFont.Small, s.nombre) + Tema.margen * 2
        local tx = math.floor(x + lado / 2 - w / 2)
        ui:drawRect(tx, y - Tema.FH - hueco * 2, w, Tema.FH + 2, 0.8, C.hundido.r, C.hundido.g, C.hundido.b)
        Tema.texto(ui, s.nombre, tx + Tema.margen, y - Tema.FH - hueco * 2 + 1, w, C.texto)
    end
end

-- Desde arriba no se sabe qué hay debajo: las casillas en las que un recolector llega a cada grifo, y su nombre.
local function desagues(ui, lado, ancho, alto, ahora)
    if not Fantasmas.tomas or not (LN.Camara.activa() or getCell():getDrag(0)) then return end
    local planta = LN.Camara.planta()
    if planta < 1 then return end
    if ahora >= tomasEn then tomas, tomasEn = LN.Canal.pedir("tomas") or {}, ahora + TOMAS_MS end
    for _, t in ipairs(tomas) do
        if t.z == planta - 1 then
            local c = t.conectada and C.bien or C.radio
            if not t.conectada then addAreaHighlightForPlayer(0, t.x - 1, t.y - 1, t.x + 2, t.y + 2, planta, c.r, c.g, c.b, 0.18) end
            addAreaHighlightForPlayer(0, t.x, t.y, t.x + 1, t.y + 1, planta, c.r, c.g, c.b, 0.45)
            icono(ui, { icono = "agua", tinte = c, x = t.x, y = t.y, z = planta, nombre = LN.T(t.conectada and "Toma_Conectada" or "Toma_Debajo", t.nombre) }, lado, ancho, alto)
        end
    end
end

-- Lo que hace falta aunque no se quieran siluetas: los grifos de debajo y dónde está tu personaje si no se le ve.
local function ayudas(ahora)
    local yo = LN.Camara.escondido()
    local ui, ancho, alto = preparar(), getCore():getScreenWidth(), getCore():getScreenHeight()
    local lado = math.max(12, math.floor(Tema.icono * 0.9))
    desagues(ui, lado, ancho, alto, ahora)
    if yo then icono(ui, { icono = "piloto", tinte = C.acento, x = yo.x - 0.5, y = yo.y - 0.5, z = yo.z, nombre = LN.T("Camara_Tu", LN.Camara.nombrePiso(yo.z)) }, lado, ancho, alto) end
end

-- La vista es la misma para todas las piezas y va en línea recta: basta con preguntar dónde cae una y cuánto suma cada eje.
-- Se mide lejos y se divide: el juego redondea, y de casilla en casilla el error crecería con la distancia.
local PASO = 64
local function ejes(aPantalla, o)
    if not o then return 0, 0, 0, 0 end
    local a = aPantalla(0, o.x, o.y, o.z)
    return a, (aPantalla(0, o.x + PASO, o.y, o.z) - a) / PASO, (aPantalla(0, o.x, o.y + PASO, o.z) - a) / PASO, (aPantalla(0, o.x, o.y, o.z + PASO) - a) / PASO
end

function Fantasmas.dibujar()
    if Fantasmas.en3D() then return end
    local ahora = getTimestampMs()
    ayudas(ahora)
    if not Fantasmas.activos then return end
    if ahora >= proxima then
        proxima, revisar = ahora + REFRESCO_MS, 0
        datos = LN.Canal.pedir("trazas")
    end
    if ahora >= revisar then
        revisar = ahora + REFRESCO_MS / 5
        elegir()
    end
    if #lista == 0 and not (lista.sitios and #lista.sitios > 0) then return end
    local ui, ancho, alto = preparar(), getCore():getScreenWidth(), getCore():getScreenHeight()
    local escala = 1 / getCore():getZoom(0)
    local mx, my = 32 * Core.getTileScale() * escala, 96 * Core.getTileScale() * escala
    local o = lista[1]
    local x0, xx, xy, xz = ejes(isoToScreenX, o)
    local y0, yx, yy, yz = ejes(isoToScreenY, o)
    local porAlto = Core.getTileScale() * escala
    for _, b in ipairs(lista) do
        local dx, dy, dz = b.x - o.x, b.y - o.y, b.z - o.z
        local x = x0 + dx * xx + dy * xy + dz * xz - mx
        local y = y0 + dx * yx + dy * yy + dz * yz - my - b.alto * porAlto
        if x > -mx * 2 and y > -my * 2 and x < ancho and y < alto then ui:drawTextureScaledUniform(b.textura, x, y, escala, ALFA, b.tinte.r, b.tinte.g, b.tinte.b) end
    end
    local todos = Fantasmas.modo == SIEMPRE or Fantasmas.modo == GESTIONANDO and gestionando()
    local lado = math.max(12, math.floor(Tema.icono * 0.9))
    for _, s in ipairs(lista.sitios or {}) do if s.obra or todos then icono(ui, s, lado, ancho, alto) end end
end

return Fantasmas
