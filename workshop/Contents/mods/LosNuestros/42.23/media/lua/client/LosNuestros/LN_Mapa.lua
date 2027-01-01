-- Lo que se dibuja en el mapa del juego: la zona de cada misión en curso, las notas de lo que se encontró por el camino y,
-- si se pide desde el panel, la ruta de un viaje. A las personas y a los amigos ya los pone Enhanced. No usa las marcas del
-- juego: esas son tuyas, piden lápiz y no se podrían corregir solas.

require "ISUI/Maps/ISWorldMap"
require "ISUI/Maps/ISMiniMap"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Config"

local Mapa = {}
LN.Mapa = Mapa

local C = LN.Tema.COLOR
local CADA_MS = 1000
local LADO, MINI, MARCO = 18, 12, 3 -- Icono en el mapa, en el minimapa y el fondo que lo rodea.
local JUNTAS = 12                   -- Píxeles: las que caen encima de otra se leen en ella.
local LINEAS = 6
local zonas, notas, proxima = {}, {}, 0

Mapa.NOTA = {
    zombis = { icono = "zombi", color = C.regular }, horda = { icono = "horda", color = C.mal }, hostiles = { icono = "hostil", color = C.mal }, base = { icono = "base", color = C.radio },
    atasco = { icono = "atasco", color = C.regular }, corte = { icono = "corte", color = C.regular }, caido = { icono = "caidos", color = C.tenue },
}
Mapa.SUCESO = {
    atasco = { icono = "atasco", color = C.mal }, parada = { icono = "hora", color = C.regular }, campo = { icono = "cultivar", color = C.regular }, perdido = { icono = "perdido", color = C.mal }, fallo = { icono = "volante", color = C.mal },
}

local function leer()
    local ahora = getTimestampMs()
    if ahora < proxima then return end
    proxima = ahora + CADA_MS
    zonas, notas = LN.Canal.pedir("zonas") or {}, LN.Canal.pedir("notas") or {}
end

local function dibujarZonas(mapa, api)
    local c = C.acento
    for _, m in ipairs(zonas) do
        local z, esquinas = m.zona, {}
        for i, p in ipairs({ { z.x1, z.y1 }, { z.x2 + 1, z.y1 }, { z.x2 + 1, z.y2 + 1 }, { z.x1, z.y2 + 1 } }) do
            esquinas[i] = { x = api:worldToUIX(p[1], p[2]), y = api:worldToUIY(p[1], p[2]) }
        end
        for i, a in ipairs(esquinas) do
            local b = esquinas[i % 4 + 1]
            mapa.javaObject:DrawLine(nil, a.x, a.y, b.x, b.y, 2, c.r, c.g, c.b, 1)
        end
        mapa:drawText(LN.T("Mision_EnCurso", tostring(m.n)), esquinas[1].x + 4, esquinas[1].y + 2, c.r, c.g, c.b, 1, UIFont.Small)
    end
end

local function marca(ui, que, x, y, lado, alfa)
    local m = lado / 2 + MARCO
    ui:drawRect(x - m, y - m, m * 2, m * 2, 0.8 * alfa, 0.07, 0.08, 0.07)
    ui:drawRectBorder(x - m, y - m, m * 2, m * 2, alfa, que.color.r, que.color.g, que.color.b)
    LN.Tema.dibujarIcono(ui, que.icono, x - lado / 2, y - lado / 2, lado, que.color, alfa)
end

--- Cuándo y quién, en una frase.
function Mapa.cuando(e)
    local hace = e.hace < 1 and LN.T("Nota_AhoraMismo") or e.hace < 48 and LN.T("Nota_Horas", tostring(e.hace)) or LN.T("Nota_Dias", tostring(math.floor(e.hace / 24)))
    return e.quien and LN.T("Nota_Por", e.quien, hace) or hace
end

-- Dibuja las que caben y devuelve las que están bajo el ratón.
local function dibujarNotas(ui, api, x0, y0, ancho, alto, lado, mx, my)
    local puestas, bajo = {}, {}
    for _, e in ipairs(notas) do
        local x, y = api:worldToUIX(e.x, e.y), api:worldToUIY(e.x, e.y)
        if x >= lado and y >= lado and x <= ancho - lado and y <= alto - lado then
            local tapada = false
            for _, p in ipairs(puestas) do tapada = tapada or (math.abs(p.x - x) < JUNTAS and math.abs(p.y - y) < JUNTAS) end
            if not tapada then
                puestas[#puestas + 1] = { x = x, y = y }
                marca(ui, Mapa.NOTA[e.tipo], x0 + x, y0 + y, lado, 1 - 0.5 * e.vieja)
            end
            if mx and math.abs(mx - x) <= JUNTAS and math.abs(my - y) <= JUNTAS then bajo[#bajo + 1] = e end
        end
    end
    return bajo
end

local function globo(ui, lista, x, y)
    local FH, lineas, ancho = LN.Tema.FH, {}, 0
    for i, e in ipairs(lista) do
        if i <= LINEAS then lineas[#lineas + 1] = LN.T("Nota_Globo", e.titulo, Mapa.cuando(e)) end
    end
    if #lista > LINEAS then lineas[#lineas + 1] = LN.T("Nota_Mas", tostring(#lista - LINEAS)) end
    lineas[#lineas + 1] = LN.T("Nota_Clic")
    for _, s in ipairs(lineas) do ancho = math.max(ancho, getTextManager():MeasureStringX(UIFont.Small, s)) end
    ancho = ancho + 16
    local alto = #lineas * FH + 10
    x, y = math.min(x + 16, ui.width - ancho - 4), math.min(y + 12, ui.height - alto - 4)
    ui:drawRect(x, y, ancho, alto, 0.94, 0.07, 0.08, 0.07)
    ui:drawRectBorder(x, y, ancho, alto, 1, C.acento.r, C.acento.g, C.acento.b)
    for i, s in ipairs(lineas) do
        local c = i == #lineas and C.tenue or C.texto
        ui:drawText(s, x + 8, y + 5 + (i - 1) * FH, c.r, c.g, c.b, 1, UIFont.Small)
    end
end

local function dibujarRuta(mapa, api)
    local r = Mapa.ruta
    if not r then return end
    local p, c = r.puntos, C.acento
    for i = 3, #p, 2 do
        mapa.javaObject:DrawLine(nil, api:worldToUIX(p[i - 2], p[i - 1]), api:worldToUIY(p[i - 2], p[i - 1]), api:worldToUIX(p[i], p[i + 1]), api:worldToUIY(p[i], p[i + 1]), 3, c.r, c.g, c.b, 1)
    end
    for _, s in ipairs(r.sucesos) do marca(mapa, Mapa.SUCESO[s.que], api:worldToUIX(s.x, s.y), api:worldToUIY(s.x, s.y), MINI, 1) end
    mapa:drawText(r.nombre, api:worldToUIX(p[1], p[2]) + 6, api:worldToUIY(p[1], p[2]) + 4, c.r, c.g, c.b, 1, UIFont.Small)
end

local function dibujar(mapa)
    local api = mapa.mapAPI
    if not api then return end
    leer()
    if LN.Tema.FH == nil then LN.Tema.medir() end
    dibujarZonas(mapa, api)
    dibujarRuta(mapa, api)
    local mx, my = mapa:getMouseX(), mapa:getMouseY()
    Mapa.bajo = dibujarNotas(mapa, api, 0, 0, mapa.width, mapa.height, LADO, mx, my)
    if #Mapa.bajo > 0 then globo(mapa, Mapa.bajo, mx, my) end
end

local function dibujarMini(mini)
    local dentro = mini.inner
    local api = dentro and dentro.mapAPI
    if not api or not dentro:isVisible() or not LN.Config.valor("NotasMinimapa") then return end
    leer()
    local x, y, w, h = dentro:getX(), dentro:getY(), dentro:getWidth(), dentro:getHeight()
    dibujarNotas(mini, api, x, y, w, h, MINI)
end

local function borrar(n)
    LN.Canal.pedir("borrarnota", { n = n })
    proxima = 0
end

--- El menú de las notas que hay bajo el ratón. Devuelve si había alguna.
function Mapa.menu(mapa, x, y)
    local lista = Mapa.bajo or {}
    if #lista == 0 then return false end
    local menu = ISContextMenu.get(0, x + mapa:getAbsoluteX(), y + mapa:getAbsoluteY())
    for i, e in ipairs(lista) do
        if i <= LINEAS then
            LN.UI.Menu.opcion(menu, "senal", LN.T("Nota_Senalar", e.titulo), e, function(n) LN.UI.Filas.senalar({ x = n.x, y = n.y, z = 0, nombre = n.titulo }) end)
            LN.UI.Menu.opcion(menu, "quitar", LN.T("Nota_Borrar", e.titulo), e.n, borrar)
        end
    end
    return true
end

--- Abre el mapa en un punto. Devuelve si se pudo.
function Mapa.abrir(x, y, largo)
    if not ISWorldMap.IsAllowed() then return false end
    -- Cada nivel de aumento enseña la mitad.
    local aumento = 18 - math.max(0, math.min(6, math.log(math.max(1, (largo or 0) / 250)) / math.log(2)))
    ISWorldMap.ShowWorldMap(0, x, y, aumento)
    return true
end

--- Enseña un viaje: { puntos, sucesos, nombre }. Se va al cerrar el mapa.
function Mapa.verRuta(r)
    local p, x1, y1, x2, y2 = r.puntos, math.huge, math.huge, -math.huge, -math.huge
    for i = 1, #p, 2 do x1, x2, y1, y2 = math.min(x1, p[i]), math.max(x2, p[i]), math.min(y1, p[i + 1]), math.max(y2, p[i + 1]) end
    if not Mapa.abrir((x1 + x2) / 2, (y1 + y2) / 2, math.max(x2 - x1, y2 - y1)) then return false end
    Mapa.ruta = r
    return true
end

--- Se añade detrás de lo que hace el juego. Una sola vez.
function Mapa.empezar()
    if Mapa.puesto then return end
    Mapa.puesto = true
    local antes, cerrar, derecho = ISWorldMap.render, ISWorldMap.close, ISWorldMap.onRightMouseUp
    function ISWorldMap:render()
        antes(self)
        LN.cada("Zonas en el mapa", dibujar, self)
    end
    function ISWorldMap:close(...)
        Mapa.ruta = nil
        return cerrar(self, ...)
    end
    function ISWorldMap:onRightMouseUp(x, y)
        local ok, si = LN.intentar("Menu del mapa", Mapa.menu, self, x, y)
        if ok and si then return true end
        return derecho and derecho(self, x, y)
    end
    if ISMiniMapOuter then
        local mini = ISMiniMapOuter.render
        function ISMiniMapOuter:render()
            mini(self)
            LN.cada("Notas en el minimapa", dibujarMini, self)
        end
    end
end

Events.OnGameStart.Add(function() LN.intentar("Mapa", Mapa.empezar) end)

return Mapa
