-- Marcar sitios en el escenario con el cursor de construcción del juego: la casilla se resalta bajo el ratón, un clic la
-- pone, R o arrastrar la giran y con el botón derecho o Esc se termina. Mientras tanto se ve lo que ya hay de ese tipo.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Fantasmas"

local Tema = LN.Tema
local C = Tema.COLOR
local Marcador = {}
LN.UI.Marcador = Marcador

local REPASO, REPASO_PLANO = 500, 3000 -- Milisegundos que vale una comprobación en la misma casilla.
local ARRIBA = 60  -- Altura del cartel en la pantalla.

local GIROS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
local HACIA = { N = { 0, -1 }, NE = { 1, -1 }, E = { 1, 0 }, SE = { 1, 1 }, S = { 0, 1 }, SW = { -1, 1 }, W = { -1, 0 }, NW = { -1, -1 } }

-- pedido: servicio al que se pide, con los datos fijos de "con". gira: "ocho" direcciones o por "caras", dos o las que diga la obra.
-- "formas": los giros del mueble que toca, que da el servidor de uno en uno.
-- zona: se arrastra de esquina a esquina. sigue: después de poner uno se puede poner otro.
local TIPO = {
    guardia = { icono = "puesto", pedido = "lugar", gira = "ocho", sigue = true }, aparcar = { icono = "aparcar", pedido = "lugar", sigue = true },
    servir = { icono = "servir", pedido = "lugar", sigue = true }, quema = { icono = "quema", pedido = "lugar", sigue = true },
    refugio = { icono = "refugio", pedido = "lugar" }, obra = { icono = "obras", pedido = "obra", gira = "caras", sigue = true },
    muro = { icono = "tapiar", pedido = "trazarmuro", zona = true }, ampliar = { icono = "tapiar", pedido = "trazarmuro", con = { sumar = true }, zona = true, ver = "muro", sigue = true },
    puerta = { icono = "puerta", pedido = "puertamuro", sigue = true }, descarga = { icono = "maletero", pedido = "mudanza", con = { que = "descargar" } },
    base = { icono = "base", pedido = "mudanza", con = { que = "aqui" } }, aparcarnueva = { icono = "aparcar", pedido = "mudanza", con = { que = "aparcar" }, sigue = true },
    plaza = { icono = "mudanza", pedido = "mudanza", con = { que = "plaza" }, gira = "formas", sigue = true },
    casa = { icono = "base", pedido = "fundar", ver = "base" }, zona = { icono = "zona", pedido = "fundar", zona = true, ver = "base" }, almacen = { icono = "almacen", pedido = "ponalmacen" },
}
Marcador.TIPO = TIPO

local Cursor, Cartel = nil, nil

-- Hacia dónde mira la obra: 1 oeste, 2 norte, 3 este y 4 sur.
local function cara(c) return (c.nSprite - 1) % c.giros + 1 end

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end

-- Lo que se pide al servidor para esa casilla.
local function datos(c, x, y, z, probar)
    local d = { cual = c.cual, id = c.id, que = c.id == "libre" and c.que or nil, acabado = c.acabado, x = x, y = y, z = z, dir = c.dir, probar = probar or nil, lado = (c.tipo.gira == "caras" or c.formas) and cara(c) or nil, clave = c.mueble }
    for k, v in pairs(c.tipo.con or {}) do d[k] = v end
    if c.tipo.zona then d.x2, d.y2 = c.finX or x, c.finY or y end
    return d
end

--- Si se puede ahí: { ok, motivo, dir, zona }. Vale unos instantes, para no preguntar en cada fotograma.
function Marcador.comprobar(c, sq)
    if not sq or c.cartel:isMouseOver() then return { ok = false } end
    if not c.isLeftDown and not c.build then c.finX, c.finY = nil, nil end
    if c.tipo.zona and not c.finX then return { ok = true } end
    local d = datos(c, sq:getX(), sq:getY(), sq:getZ(), true)
    local clave = table.concat({ d.x, d.y, d.z, tostring(d.x2), tostring(d.y2), tostring(d.dir), tostring(d.lado), tostring(d.clave) }, " ")
    if c.clave ~= clave or getTimestampMs() > c.vale then
        c.clave, c.vale = clave, getTimestampMs() + (c.plano and REPASO_PLANO or REPASO)
        c.puede = LN.Canal.pedir(c.tipo.pedido, d) or { ok = false, motivo = "noDisponible" }
    end
    return c.puede
end

-- El mueble que toca colocar. false si ya están todos.
local function siguiente(c)
    local r = LN.Canal.pedir("mudanza", { que = "siguiente", grupo = c.grupo }) or { ok = false }
    if not r.ok then return false end
    c.mueble, c.formas, c.giros, c.lado = r.clave, r.formas, #r.formas, nil
    c.titulo = LN.T("Mudanza_Colocando", r.nombre, tostring(r.van + 1), tostring(r.son))
    return true
end

function Marcador.poner(c, x, y, z)
    local r = LN.Canal.pedir(c.tipo.pedido, datos(c, x, y, z)) or { ok = false, motivo = "noDisponible" }
    local cupo = r.ok and r.cupo
    local fin = cupo and cupo.van >= cupo.caben
    c.dicho = cupo and LN.T(fin and "Obra_Llena" or "Obra_Puesta", tostring(cupo.van), tostring(cupo.caben)) or r.ok and LN.T("Marcar_Hecho_" .. c.cual) or motivo(r.motivo)
    c.salioBien = r.ok
    LN.Fantasmas.refrescar()
    c.finX, c.finY, c.dir, c.clave = nil, nil, nil, nil
    if r.ok and c.grupo and not siguiente(c) then
        c.dicho = LN.T("Mudanza_TodoPuesto")
        fin = true
    end
    if fin or r.ok and not c.tipo.sigue then return Marcador.terminar() end
    c.marcas = LN.Canal.pedir("marcas", { cual = c.tipo.ver or c.cual })
end

-- El cursor -------------------------------------------------------------------------------------------------------

-- Hacia dónde queda una casilla respecto de otra, en ocho direcciones.
local function rumbo(dx, dy)
    local ax, ay = math.abs(dx), math.abs(dy)
    if ax == 0 and ay == 0 then return nil end
    return (ay * 2 >= ax and (dy < 0 and "N" or "S") or "") .. (ax * 2 >= ay and (dx < 0 and "W" or "E") or "")
end

-- Las baldosas de una obra, listas para dibujarlas bajo el cursor.
local function piezas(c, lado)
    local t, imagen = {}, {}
    if c.formas then
        for _, p in ipairs(c.formas[lado] or {}) do
            local s = IsoSprite.new()
            s:LoadSingleTexture(p.nombre)
            t[#t + 1] = { x = p.x, y = p.y, z = p.z, sprite = s }
        end
        return t
    end
    for _, q in ipairs(c.plano and LN.Canal.pedir("vistaplano", { id = c.id, lado = lado, acabado = c.acabado }) or { { que = c.que, lado = lado, x = 0, y = 0, z = 0 } }) do
        for _, p in ipairs(LN.Fantasmas.piezas(q.que, q.lado)) do
            if not imagen[p.nombre] then
                imagen[p.nombre] = IsoSprite.new()
                imagen[p.nombre]:LoadSingleTexture(p.nombre)
            end
            t[#t + 1] = { x = q.x + p.x, y = q.y + p.y, z = q.z + p.z, sprite = imagen[p.nombre] }
        end
    end
    return t
end

-- Se crea al usarlo: el juego carga sus archivos de construcción después de los del cliente.
local function clase()
    if Cursor then return Cursor end
    Cursor = ISBuildingObject:derive("LNCursor")
    Cursor.__index = Cursor
    function Cursor:isValid(sq) return Marcador.comprobar(self, sq).ok == true end
    function Cursor:walkTo() return true end
    function Cursor:create(x, y, z) LN.intentar("Marcar un sitio", Marcador.poner, self, x, y, z) end
    function Cursor:render(x, y, z, sq)
        local si = self:isValid(sq)
        local c = si and C.bien or C.mal
        self:getFloorCursorSprite():RenderGhostTileColor(x, y, z, c.r, c.g, c.b, 0.8)
        if not self.que and not self.plano and not self.formas then return end
        local lado = cara(self)
        if self.lado ~= lado then self.lado, self.piezas = lado, piezas(self, lado) end
        for _, p in ipairs(self.piezas) do p.sprite:RenderGhostTileColor(x + p.x, y + p.y, z + p.z, si and 1 or 0.65, si and 1 or 0.2, si and 1 or 0.2, 0.6) end
    end
    function Cursor:girar(sentido)
        if self.tipo.gira == "caras" or self.formas then self.nSprite = (cara(self) - 1 + sentido) % self.giros + 1
        elseif self.tipo.gira == "ocho" then
            local ahora = 1
            for i, d in ipairs(GIROS) do if d == (self.dir or self.puede and self.puede.dir) then ahora = i end end
            self.dir = GIROS[(ahora - 1 + sentido) % #GIROS + 1]
        end
    end
    function Cursor:rotateKey(tecla) if getCore():isKey(KeybindId.ROTATE_BUILDING, tecla) then self:girar(1) end end
    -- Con el botón pulsado, x e y son la casilla del ratón y self.square, la primera.
    function Cursor:rotateMouse(x, y)
        if not self.square then return end
        local dx, dy = x - self.square:getX(), y - self.square:getY()
        if self.tipo.zona then self.finX, self.finY = x, y
        elseif self.tipo.gira == "ocho" then self.dir = rumbo(dx, dy) or self.dir
        elseif self.tipo.gira == "caras" and dx ~= dy then
            local tumbada = math.abs(dx) > math.abs(dy)
            self.nSprite = (tumbada and 1 or 2) + (self.giros == 4 and (tumbada and dx > 0 or not tumbada and dy > 0) and 2 or 0)
        end
    end
    function Cursor:onJoypadPressButton(indice, mando, boton)
        if boton == Joypad.RBumper then self:girar(1) elseif boton == Joypad.LBumper then self:girar(-1)
        else ISBuildingObject.onJoypadPressButton(self, indice, mando, boton) end
    end
    function Cursor:getAPrompt() return self.canBeBuild and LN.T("Marcar_Poner") or nil end
    return Cursor
end

-- El cartel -------------------------------------------------------------------------------------------------------

local function resaltar(x1, y1, x2, y2, z, color, alfa) addAreaHighlightForPlayer(0, x1, y1, x2 + 1, y2 + 1, z, color.r, color.g, color.b, alfa) end

function Marcador.haciaDonde(dir) return HACIA[dir] end

local function flecha(p, dir, color)
    local h = HACIA[dir]
    if h then for n = 1, 2 do resaltar(p.x + h[1] * n, p.y + h[2] * n, p.x + h[1] * n, p.y + h[2] * n, p.z, color, 0.35 / n) end end
end

--- Lo que ya hay y lo que se va a poner. Devuelve el estado en una frase y su color.
function Marcador.resaltar(c)
    for _, q in ipairs(c.marcas and c.marcas.zonas or {}) do resaltar(q.x1, q.y1, q.x2, q.y2, 0, C.radio, 0.2) end
    for _, p in ipairs(c.marcas and c.marcas.puntos or {}) do
        resaltar(p.x, p.y, p.x, p.y, p.z, C.radio, 0.6)
        flecha(p, p.dir, C.radio)
    end
    local sq = c.square
    if not sq then return nil end
    local r, x, y, z = Marcador.comprobar(c, sq), sq:getX(), sq:getY(), sq:getZ()
    local color = r.ok and C.bien or C.mal
    if c.finX then resaltar(math.min(x, c.finX), math.min(y, c.finY), math.max(x, c.finX), math.max(y, c.finY), z, color, 0.45)
    else resaltar(x, y, x, y, z, color, 0.7) end
    if r.zona then resaltar(r.zona.x1, r.zona.y1, r.zona.x2, r.zona.y2, z, color, 0.3) end
    flecha({ x = x, y = y, z = z }, c.dir or r.dir, color)
    if c.finX then
        local medida = LN.T("Marcar_Medida", tostring(math.abs(x - c.finX) + 1), tostring(math.abs(y - c.finY) + 1))
        return r.motivo and LN.T("Existencia_Nombre", medida, motivo(r.motivo)) or medida, color
    end
    if r.motivo then return motivo(r.motivo), r.ok and C.regular or C.mal end
    if r.nota then return r.nota, r.sirve and C.bien or C.regular end
    return r.ok and LN.T("Marcar_Bien") or nil, color
end

local function claseCartel()
    if Cartel then return Cartel end
    Cartel = ISUIElement:derive("LN_Cartel")
    function Cartel:prerender()
        local c = self.cursor
        -- El juego quita el cursor con Esc, con el botón derecho, al subir a un vehículo o al morir.
        if getCell():getDrag(0) ~= c then return Marcador.terminar() end
        self.estado, self.color = Marcador.resaltar(c)
        Tema.panel(self, Tema.TEX.contenido, 0, 0, self.width, self.height, C.fondo, 0.85)
    end
    function Cartel:render()
        local m, FH, c = Tema.margen, Tema.FH, self.cursor
        Tema.dibujarIcono(self, c.tipo.icono, m, m, Tema.icono, C.acento)
        Tema.texto(self, c.titulo, m * 2 + Tema.icono, m + (Tema.icono - FH) / 2, self.width, C.texto)
        local y = m * 2 + Tema.icono
        local estado, color = self.estado, self.color
        if c.dicho and not c.isLeftDown and not (estado and color == C.mal) then estado, color = c.dicho, c.salioBien and C.bien or C.mal end
        if estado then Tema.texto(self, estado, m, y, self.width - m * 2, color) end
        Tema.texto(self, c.como, m, y + FH + 2, self.width - m * 2, C.tenue)
        -- Por qué no se puede, también junto al ratón: es donde se está mirando.
        if self.estado and self.color == C.mal and not self:isMouseOver() then
            local x, ry = getMouseX() - self:getAbsoluteX() + Tema.icono, getMouseY() - self:getAbsoluteY() + Tema.icono
            local ancho = getTextManager():MeasureStringX(UIFont.Small, self.estado)
            Tema.panel(self, Tema.TEX.tarjeta, x, ry, ancho + m * 2, FH + m, C.fondo, 0.9)
            Tema.texto(self, self.estado, x + m, ry + m / 2, ancho + 2, C.mal)
        end
    end
    function Cartel:onMouseDown() return true end
    function Cartel:onMouseUp()
        Marcador.terminar()
        return true
    end
    return Cartel
end

--- que: { cual, id y que (obras), plano, acabado, giros, nombre }. Oculta el panel y lo devuelve al terminar.
function Marcador.empezar(que)
    local jugador = getSpecificPlayer(0)
    local tipo = TIPO[que.cual]
    if not jugador or not tipo then return false end
    Marcador.terminar()
    local c = setmetatable({}, clase())
    c:init()
    c.cual, c.id, c.que, c.tipo, c.vale = que.cual, que.id, que.que, tipo, 0
    c.plano, c.giros, c.acabado = que.plano, que.giros or 2, que.acabado
    c.character, c.player, c.skipBuildAction, c.noNeedHammer = jugador, 0, true, true
    c.titulo, c.grupo = que.nombre or LN.T("Marcar_" .. que.cual), que.grupo
    if c.grupo and not siguiente(c) then return false end
    c.como = LN.T(tipo.zona and "Marcar_ComoZona" or tipo.gira == "formas" and "Marcar_ComoFormas" or tipo.gira and "Marcar_ComoGira" or "Marcar_Como", getKeyName(getCore():getKey(KeybindId.ROTATE_BUILDING)))
    c.marcas = LN.Canal.pedir("marcas", { cual = tipo.ver or que.cual })
    local ancho = math.max(getTextManager():MeasureStringX(UIFont.Small, c.como), c.grupo and Tema.FH * 24 or 0) + Tema.margen * 4
    local v = ISUIElement.new(claseCartel(), (getCore():getScreenWidth() - ancho) / 2, ARRIBA, ancho, Tema.margen * 3 + Tema.icono + Tema.FH * 2 + 4)
    v.cursor, c.cartel = c, v
    v:initialise()
    v:addToUIManager()
    local p = LN.Panel and LN.Panel.instancia
    if p and p:getIsVisible() then
        p:soltarTeclado()
        p:setVisible(false)
        c.panel = p
    end
    Marcador.cursor = c
    getCell():setDrag(c, c.player)
    return true
end

function Marcador.terminar()
    local c = Marcador.cursor
    if not c then return end
    Marcador.cursor = nil
    if getCell():getDrag(0) == c then getCell():setDrag(nil, c.player) end
    c.cartel:setVisible(false)
    c.cartel:removeFromUIManager()
    if not c.panel then
        if c.dicho then HaloTextHelper.addGoodText(getSpecificPlayer(0), c.dicho) end
        return
    end
    c.panel:setVisible(true)
    c.panel:actualizar()
    if c.dicho then c.panel:decir(c.dicho, c.salioBien and C.bien or C.mal) end
end

return Marcador
