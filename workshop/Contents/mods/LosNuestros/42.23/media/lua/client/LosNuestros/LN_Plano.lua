-- El plano de la base, a la derecha de la subpestaña «Plano»: se ven la casa, los sitios, las obras, el muro y la gente,
-- y se arrastran para moverlos. A la izquierda, lo que se puede poner. Los datos y los cambios se piden por LN.Canal.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Marcador"
require "LosNuestros/LN_Camara"

local Tema, Comun = LN.Tema, LN.UI.Filas
local C = Tema.COLOR
local Plano = ISUIElement:derive("LN_Plano")
LN.UI.Plano = Plano

local TIPOS = { "guardia", "aparcar", "servir", "quema", "refugio" }
local HACIA = { N = { 0, -1 }, NE = { 1, -1 }, E = { 1, 0 }, SE = { 1, 1 }, S = { 0, 1 }, SW = { -1, 1 }, W = { -1, 0 }, NW = { -1, -1 } }
local PARED = { pared = { C.tenue, 0.9 }, ventana = { C.radio, 0.9 }, puerta = { C.regular, 0.5 } }
local ACERCA, CERCA, LEJOS = 1.2, 40, 2 -- Lo que cambia cada paso de la rueda y los límites, en píxeles por casilla.
local AGARRE, QUIETO = 6, 4             -- Píxeles: a cuánto se agarra un borde y lo que se puede mover un clic.
local PISOS = { -4, 7 }
local REPASO = 500                      -- Milisegundos que vale una comprobación en la misma casilla.

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end
local function icono(cual) return LN.UI.Marcador.TIPO[cual].icono end

function Plano.crear(panel)
    local p = ISUIElement.new(Plano, 0, 0, 10, 10)
    p.panel, p.z, p.esc, p.ox, p.oy, p.botones = panel, nil, 1, 0, 0, {}
    p:initialise()
    panel:addChild(p)
    p:setVisible(false)
    return p
end

--- Al entrar en la página: se vuelve a leer la casa, que puede haber cambiado.
function Plano:abrir()
    self.planta, self.nueva, self.mano, self.modo, self.ajustado = nil, true, nil, nil, false
end

--- Lo que manda "plano". Al entrar se ajusta a la ventana.
function Plano:recibir(d)
    self.datos = d
    if not d then return end
    if not self.z then self.z = math.max(PISOS[1], math.min(PISOS[2], d.tu.x >= d.caja.x1 and d.tu.x <= d.caja.x2 and d.tu.y >= d.caja.y1 and d.tu.y <= d.caja.y2 and d.tu.z or 0)) end
    if not self.ajustado then self:ajustar() end
end

function Plano:colocar(x, y, w, h)
    self:setX(x)
    self:setY(y)
    if self.width == w and self.height == h then return end
    self:setWidth(w)
    self:setHeight(h)
    self:ajustar()
end

-- Medidas -----------------------------------------------------------------------------------------------------------

local function altoBarra() return Tema.icono + Tema.margen * 2 end
function Plano:arriba() return altoBarra() end
function Plano:abajo() return self.height - altoBarra() end

--- Que quepa todo.
function Plano:ajustar()
    local c = self.datos and self.datos.caja
    if not c then return end
    local alto = self:abajo() - self:arriba()
    local dx, dy = c.x2 - c.x1 + 1, c.y2 - c.y1 + 1
    self.esc = math.max(LEJOS, math.min(CERCA, self.width / dx, alto / dy))
    self.ox, self.oy = c.x1 + dx / 2 - self.width / self.esc / 2, c.y1 + dy / 2 - alto / self.esc / 2
    self.ajustado = true
end

function Plano:aX(x) return math.floor((x - self.ox) * self.esc) end
function Plano:aY(y) return math.floor((y - self.oy) * self.esc) + self:arriba() end
function Plano:casilla(x, y) return math.floor(x / self.esc + self.ox), math.floor((y - self:arriba()) / self.esc + self.oy) end
function Plano:raton() return getMouseX() - self:getAbsoluteX(), getMouseY() - self:getAbsoluteY() end
function Plano:enMapa(x, y) return x >= 0 and x < self.width and y >= self:arriba() and y < self:abajo() end

-- Lo que hay bajo el ratón --------------------------------------------------------------------------------------------

function Plano:centro(s) return self:aX(s.x + 0.5), self:aY(s.y + 0.5) end

local function clave(s) return s.cual .. s.n end

function Plano:sitioEn(x, y)
    local mejor, cerca = nil, math.max(self.esc, Tema.icono) / 2 + 2
    for _, s in ipairs(self.datos.sitios) do
        local cx, cy = self:centro(s)
        local d = math.max(math.abs(cx - x), math.abs(cy - y))
        if s.z == self.z and d <= cerca then mejor, cerca = s, d end
    end
    return mejor
end

--- El borde del muro que se puede agarrar ahí: { n, x1, y1, x2, y2 }, con cierto en los lados que se moverían.
function Plano:bordeEn(x, y)
    if self.z ~= 0 or not self.datos.muro.propio then return nil end
    for n, q in ipairs(self.datos.muro.zonas) do
        local x1, y1, x2, y2 = self:aX(q.x1), self:aY(q.y1), self:aX(q.x2 + 1), self:aY(q.y2 + 1)
        if x >= x1 - AGARRE and x <= x2 + AGARRE and y >= y1 - AGARRE and y <= y2 + AGARRE then
            local b = { n = n, x1 = math.abs(x - x1) <= AGARRE, y1 = math.abs(y - y1) <= AGARRE, x2 = math.abs(x - x2) <= AGARRE, y2 = math.abs(y - y2) <= AGARRE }
            if b.x1 or b.x2 or b.y1 or b.y2 then return b end
        end
    end
    return nil
end

function Plano:elegido()
    for _, s in ipairs(self.datos and self.datos.sitios or {}) do if clave(s) == self.cual then return s end end
    return nil
end

-- Cambios -----------------------------------------------------------------------------------------------------------

-- Lo que se pide para dejar lo que se lleva en la mano donde está el ratón: servicio y datos, o nil si no se movería.
function Plano:pedido()
    local m = self.mano
    local x, y = self:casilla(self:raton())
    if m and m.sitio then
        local s = m.sitio
        if s.x == x and s.y == y then return nil end
        return s.cual == "obra" and "obra" or "lugar", { cual = s.cual, id = s.id, mueve = s.n, x = x, y = y, z = self.z }
    elseif m and m.borde then
        local b, q = m.borde, self.datos.muro.zonas[m.borde.n]
        if not q then return nil end
        local d = { n = b.n, x = q.x1, y = q.y1, x2 = q.x2, y2 = q.y2 }
        if b.x1 then d.x = math.min(x, q.x2) elseif b.x2 then d.x2 = math.max(x, q.x1) end
        if b.y1 then d.y = math.min(y, q.y2) elseif b.y2 then d.y2 = math.max(y, q.y1) end
        if d.x == q.x1 and d.y == q.y1 and d.x2 == q.x2 and d.y2 == q.y2 then return nil end
        return "cambiarmuro", d
    elseif self.modo then
        return self.modo == "puerta" and "puertamuro" or "lugar", { cual = self.modo, x = x, y = y, z = self.z }
    end
    return nil
end

--- Si se puede dejar ahí: { ok, motivo }.
function Plano:comprobar(servicio, d)
    local firma = table.concat({ servicio, d.cual or "", tostring(d.mueve or d.n), d.x, d.y, tostring(d.x2), tostring(d.y2), tostring(d.z) }, " ")
    if self.firma ~= firma or getTimestampMs() > self.vale then
        self.firma, self.vale = firma, getTimestampMs() + REPASO
        d.probar = true
        self.puede = LN.Canal.pedir(servicio, d) or { ok = false, motivo = "noDisponible" }
        d.probar = nil
    end
    return self.puede
end

function Plano:decir(ok, texto)
    self.panel:decir(texto, ok and C.bien or C.mal)
    self.firma = nil
    self.panel:actualizar()
end

function Plano:cambiar(servicio, d)
    local r = LN.Canal.pedir(servicio, d) or { ok = false, motivo = "noDisponible" }
    if r.ok and d.cual == "guardia" and d.mueve then self.cual = nil end -- Enhanced lo pone al final de su lista.
    self:decir(r.ok, r.ok and LN.T(servicio == "cambiarmuro" and "Plano_Muro" or (d.mueve and "Plano_Movido" or "Marcar_Hecho_" .. d.cual)) or motivo(r.motivo))
end

function Plano:ponerModo(cual)
    self.modo, self.cual = self.modo ~= cual and cual or nil, nil
    if cual == "puerta" and self.modo then self:irPlanta(0) end
    self.panel:actualizar()
end

function Plano:irPlanta(z)
    z = math.max(PISOS[1], math.min(PISOS[2], z))
    if z ~= self.z then self.z, self.planta, self.cual = z, nil, nil end
end

function Plano:acercar(pasos, x, y)
    local wx, wy = x / self.esc + self.ox, (y - self:arriba()) / self.esc + self.oy
    self.esc = math.max(LEJOS, math.min(CERCA, self.esc * ACERCA ^ pasos))
    self.ox, self.oy = wx - x / self.esc, wy - (y - self:arriba()) / self.esc
end

local ACCION = {
    senalar = function(_, s) Comun.senalar({ x = s.x, y = s.y, z = s.z, nombre = s.nombre }) end,
    girar = function(self, s)
        local ok = LN.Canal.pedir(s.cual == "obra" and "girarobra" or "girarlugar", { n = s.n }) == true
        self:decir(ok, ok and LN.T("Obra_Girada", s.nombre) or motivo("noDisponible"))
    end,
    quitar = function(self, s)
        local ok = LN.Canal.pedir(s.cual == "obra" and "quitarobra" or "quitarlugar", { cual = s.cual, n = s.n }) == true
        self.cual = nil
        self:decir(ok, LN.T(ok and "Obra_Quitada" or "Obra_NoQuitada", s.nombre))
    end,
    bajar = function(self) self:irPlanta(self.z - 1) end,
    subir = function(self) self:irPlanta(self.z + 1) end,
    ajustar = function(self) self:ajustar() end,
    -- Lo elegido o, si no hay nada, el centro de lo que enseña el plano.
    camara = function(self, s)
        local x, y = self:casilla(self.width / 2, (self:arriba() + self:abajo()) / 2)
        local ok, texto = LN.Camara.abrir({ x = s and s.x or x, y = s and s.y or y })
        if not ok then return self:decir(false, texto) end
        self.panel:soltarTeclado()
        self.panel:setVisible(false)
    end,
}

-- Ratón ---------------------------------------------------------------------------------------------------------------

function Plano:botonEn(x, y)
    for _, b in ipairs(self.botones) do if x >= b.x and x < b.x + Tema.icono + Tema.margen and y >= b.y and y < b.y + altoBarra() then return b end end
    return nil
end

function Plano:onMouseDown(x, y)
    if not self.datos then return true end
    local b = self:botonEn(x, y)
    self.mano = { x = x, y = y, ox = self.ox, oy = self.oy, boton = b }
    if b or not self:enMapa(x, y) or self.modo then return true end
    self.mano.sitio = self:sitioEn(x, y)
    self.mano.borde = not self.mano.sitio and self:bordeEn(x, y) or nil
    self.cual = self.mano.sitio and clave(self.mano.sitio) or nil
    return true
end

function Plano:arrastrar()
    local m = self.mano
    if not m or m.boton then return end
    local x, y = self:raton()
    if math.abs(x - m.x) > QUIETO or math.abs(y - m.y) > QUIETO then m.movida = true end
    if m.movida and not m.sitio and not m.borde then self.ox, self.oy = m.ox - (x - m.x) / self.esc, m.oy - (y - m.y) / self.esc end
end
function Plano:onMouseMove() self:arrastrar() end
function Plano:onMouseMoveOutside() self:arrastrar() end

function Plano:soltar()
    local m = self.mano
    local x, y = self:raton()
    if not m then return end
    if m.boton then
        self.mano = nil
        local b = self:botonEn(x, y)
        if b and b.id == m.boton.id then ACCION[b.id](self, self:elegido()) end
        return
    end
    -- Un clic elige o pone; hay que arrastrar para mover, y soltar dentro.
    local servicio, d = nil, nil
    if self:enMapa(x, y) and (self.modo and not m.movida or not self.modo and m.movida) then servicio, d = self:pedido() end
    self.mano = nil
    if servicio then self:cambiar(servicio, d) end
end

function Plano:onMouseUp()
    LN.intentar("Soltar en el plano", self.soltar, self)
    return true
end
function Plano:onMouseUpOutside() self.mano = nil end

function Plano:onRightMouseDown()
    self.mano, self.cual = nil, nil
    if self.modo then self:ponerModo(self.modo) end
    return true
end

function Plano:onMouseWheel(cuanto)
    local x, y = self:raton()
    if self.datos and self:enMapa(x, y) then self:acercar(cuanto > 0 and -1 or 1, x, y) end
    return true
end

-- Dibujo ----------------------------------------------------------------------------------------------------------------

-- Recortado al plano, que se puede acercar y mover.
function Plano:caja(x1, y1, x2, y2, c, alfa)
    x1, y1, x2, y2 = math.max(0, x1), math.max(self:arriba(), y1), math.min(self.width, x2), math.min(self:abajo(), y2)
    if x2 > x1 and y2 > y1 then self:drawRect(x1, y1, x2 - x1, y2 - y1, alfa, c.r, c.g, c.b) end
end

function Plano:zona(q, c, alfa, fondo, grosor)
    local x1, y1, x2, y2, g = self:aX(q.x1), self:aY(q.y1), self:aX(q.x2 + 1), self:aY(q.y2 + 1), grosor or 1
    if fondo then self:caja(x1, y1, x2, y2, c, fondo) end
    self:caja(x1, y1, x2, y1 + g, c, alfa)
    self:caja(x1, y2 - g, x2, y2, c, alfa)
    self:caja(x1, y1, x1 + g, y2, c, alfa)
    self:caja(x2 - g, y1, x2, y2, c, alfa)
end

function Plano:punto(x, y, lado, c, alfa) self:caja(x - lado / 2, y - lado / 2, x + lado / 2, y + lado / 2, c, alfa) end

function Plano:casa()
    if not self.planta then
        self.planta = LN.Canal.pedir("planta", { z = self.z, nueva = self.nueva })
        self.nueva = nil
        if not self.planta then return end
    end
    for _, s in ipairs(self.planta.suelos) do self:caja(self:aX(s.x1), self:aY(s.y1), self:aX(s.x2 + 1), self:aY(s.y2 + 1), s.tipo == "dentro" and C.encima or C.tarjeta, 1) end
    local g = math.max(1, math.floor(self.esc / 6))
    for _, w in ipairs(self.planta.paredes) do
        local t, x, y = PARED[w.tipo], self:aX(w.x1), self:aY(w.y1)
        self:caja(x, y, math.max(x + g, self:aX(w.x2)), math.max(y + g, self:aY(w.y2)), t[1], t[2])
    end
end

function Plano:sitio(s, x, y, elegido)
    local lado = math.max(Tema.iconoMini, math.min(Tema.icono, math.floor(self.esc * 1.5)))
    if not self:enMapa(x, y) then return end
    local alfa = s.z == self.z and 1 or 0.3
    if elegido then self:punto(x, y, lado + 8, C.elegida, 1) end
    self:punto(x, y, lado + 2, C.cabecera, alfa * 0.8)
    local h = HACIA[s.dir]
    if h then self:punto(x + h[1] * (lado / 2 + 4), y + h[2] * (lado / 2 + 4), 4, C.radio, alfa) end
    Tema.dibujarIcono(self, icono(s.cual), x - lado / 2, y - lado / 2, lado, s.cual == "obra" and C.regular or C.acento, alfa)
end

function Plano:mapa()
    local d = self.datos
    self:casa()
    for _, q in ipairs(d.zonas) do self:zona(q, C.acento, 0.4, 0.05) end
    if self.z == 0 then
        for _, q in ipairs(d.muro.zonas) do self:zona(q, C.regular, 0.9, nil, 2) end
        for _, p in ipairs(#d.muro.zonas > 0 and d.muro.puntos or {}) do self:zona({ x1 = p.x, y1 = p.y, x2 = p.x, y2 = p.y }, C.bien, 0.8, 0.4) end
    end
    local elegido = self:elegido()
    for _, s in ipairs(d.sitios) do
        local x, y = self:centro(s)
        self:sitio(s, x, y, s == elegido)
    end
    for _, g in ipairs(d.gente) do if g.z == self.z then self:punto(self:aX(g.x), self:aY(g.y), 6, C.radio, 1) end end
    if d.tu.z == self.z then self:punto(self:aX(d.tu.x), self:aY(d.tu.y), 7, C.texto, 1) end
end

-- Lo que se lleva en la mano. Devuelve la frase de abajo y su color.
function Plano:llevado()
    local x, y = self:raton()
    local m = self.mano
    if not self:enMapa(x, y) or not (self.modo or m and m.movida and (m.sitio or m.borde)) then return nil end
    local servicio, d = self:pedido()
    if not servicio then return nil end
    local r = self:comprobar(servicio, d)
    local c = r.ok and C.bien or C.mal
    if servicio == "cambiarmuro" then
        self:zona({ x1 = d.x, y1 = d.y, x2 = d.x2, y2 = d.y2 }, c, 1, 0.12, 2)
        return r.motivo and motivo(r.motivo) or LN.T("Marcar_Medida", tostring(d.x2 - d.x + 1), tostring(d.y2 - d.y + 1)), c
    end
    self:zona({ x1 = d.x, y1 = d.y, x2 = d.x, y2 = d.y }, c, 1, 0.4)
    self:sitio({ cual = d.cual, z = self.z, dir = r.dir }, x, y)
    return r.motivo and motivo(r.motivo) or LN.T(self.modo and "Plano_Pon" or "Plano_Suelta"), r.motivo and r.ok and C.regular or c
end

function Plano:frase()
    local texto, color = self:llevado()
    if texto then return texto, color end
    if self.modo then return LN.T("Plano_Toca", LN.T("Marcar_" .. self.modo)), C.acento end
    local x, y = self:raton()
    local s = self:elegido()
    if self:enMapa(x, y) and not self.mano then
        s = self:sitioEn(x, y) or s
        for _, g in ipairs(self.datos.gente) do if g.z == self.z and math.abs(self:aX(g.x) - x) < AGARRE and math.abs(self:aY(g.y) - y) < AGARRE then return g.nombre, C.radio end end
        if not s and self:bordeEn(x, y) then return LN.T("Plano_Borde"), C.regular end
    end
    if s then return s.nombre, C.texto end
    if self.planta and not self.planta.visto then return LN.T("Plano_Lejos"), C.regular end
    return LN.T("Plano_Ayuda"), C.tenue
end

-- Botones de derecha a izquierda. Devuelve dónde empiezan.
function Plano:barra(y, lista)
    local m, x = Tema.margen, self.width
    local rx, ry = self:raton()
    for _, q in ipairs(lista) do
        x = x - Tema.icono - m
        local b = { id = q[1], x = x, y = y }
        self.botones[#self.botones + 1] = b
        local encima = rx >= x and rx < x + Tema.icono + m and ry >= y and ry < y + altoBarra()
        Tema.dibujarIcono(self, q[2], x, y + m, Tema.icono, encima and C.acento or C.tenue)
        if encima then self.panel.ayuda, self.panel.ayudaHasta = LN.T("Plano_" .. q[1]), getTimestampMs() + 250 end
    end
    return x
end

function Plano:dibujar()
    local m = Tema.margen
    self.botones = {}
    if not self.datos then return Tema.texto(self, LN.T("Base_SinBase"), m, m, self.width - m * 2, C.tenue) end
    self:mapa()
    local texto, color = self:frase()
    local s = self:elegido()
    local lista = {}
    if s then
        lista = { { "quitar", "quitar" }, { "senalar", "senal" } }
        if s.cual == "guardia" or s.cual == "obra" then lista[3] = { "girar", "rueda" } end
    end
    local x = self:barra(self:abajo(), lista)
    Tema.texto(self, texto, m, self:abajo() + (altoBarra() - Tema.FH) / 2, x - m * 2, color)
    x = self:barra(0, { { "ajustar", "despejar" }, { "subir", "mas" }, { "bajar", "menos" }, { "camara", "camara" } })
    Tema.textoDerecha(self, LN.T("Plano_Planta", tostring(self.z)), x - m, (altoBarra() - Tema.FH) / 2, x - m * 2, C.texto)
end

function Plano:render() LN.cada("Dibujar el plano", self.dibujar, self) end

-- Filas de la izquierda ---------------------------------------------------------------------------------------------------

--- Lo que se puede poner, con lo que ya hay de cada cosa. h: { irA }.
function Plano:filas(h)
    local d, t, cuantos = self.datos, {}, {}
    if not d then return { { dibujar = Comun.nota, nombre = LN.T("Base_SinBase") } } end
    for _, s in ipairs(d.sitios) do cuantos[s.cual] = (cuantos[s.cual] or 0) + 1 end
    local function pon(cual, nombre, detalle, boton, ayuda, fn)
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.7, icono = icono(cual), color = self.modo == cual and C.acento or C.tenue, nombre = nombre, detalle = detalle, boton = boton, ayuda = ayuda,
            pulsar = fn or function() self:ponerModo(cual) end,
        }
    end
    local function modo(cual) return LN.T(self.modo == cual and "Plano_Dejar" or "Plano_Poner") end
    t[1] = { dibujar = Comun.titulo, icono = "mas", nombre = LN.T("Plano_Titulo") }
    for _, cual in ipairs(TIPOS) do pon(cual, LN.T("Lugar_Tipo_" .. cual), tostring(cuantos[cual] or 0), modo(cual), LN.T("Lugar_Aqui_" .. cual .. "_ayuda")) end
    pon("obra", LN.T("Obra_Titulo"), tostring(cuantos.obra or 0), LN.T("Plano_Elegir"), LN.T("Obra_Anadir_ayuda"), function() h.irA("obras") end)
    if d.muro.hay then
        pon("muro", LN.T("Obra_Muro"), "", LN.T("Marcar_Boton"), LN.T("Marcar_muro_ayuda"), function() LN.UI.Marcador.empezar({ cual = "muro" }) end)
        if #d.muro.zonas > 0 then pon("puerta", LN.T("Plano_Puertas"), "", modo("puerta"), LN.T("Marcar_puerta_ayuda")) end
    end
    return t
end

return Plano
