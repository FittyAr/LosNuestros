-- Acceso rápido para tratar con otros supervivientes y con tu grupo, pensado para usarlo con prisa:
-- una columna corta, un número por acción y nada que escribir.
-- Solo muestra copias y envía pedidos por LN.Canal.

require "ISUI/ISUIElement"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Tratos"
require "LosNuestros/LN_Panel"
require "LosNuestros/LN_Pestana"

local Tema = LN.Tema
local C = Tema.COLOR
local Ventana = ISUIElement:derive("LN_VentanaTrato")
LN.VentanaTrato = Ventana

local REFRESCO_MS, MENSAJE_MS, MOVER = 250, 6000, 5
local LINEAS_PIE = 4

local ASPECTO = {
    hostil = { "hostil", C.mal }, pidiendo = { "hora", C.regular }, tregua = { "paz", C.regular },
    calma = { "encuentro", C.bien }, radio = { "radio", C.radio }, mios = { "integrantes", C.acento },
}

function Ventana:new()
    Tema.medir()
    local ancho = Tema.FH * 14
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local o = ISUIElement.new(self, math.floor(math.min(sw * 0.6, sw - ancho - 10)), math.floor(sh * 0.28), ancho, Tema.FH * 10)
    o.datos, o.proxima, o.opacidad = { contactos = {}, acciones = {} }, 0, 0.65
    o:setWantKeyEvents(true)
    return o
end

-- Datos ----------------------------------------------------------------------------

function Ventana:contacto()
    for i, c in ipairs(self.datos.contactos) do if c.clave == self.datos.elegido then return c, i end end
    return nil
end

function Ventana:actualizar()
    self.proxima = getTimestampMs() + REFRESCO_MS
    self.datos = LN.Canal.pedir("encuentro", { contacto = self.elegido }) or { contactos = {} }
    -- Las acciones de tu grupo van en dos hojas.
    local todas, t = self.datos.acciones or {}, {}
    for _, a in ipairs(todas) do if not a.de or a.de == (self.hoja or 1) then t[#t + 1] = a end end
    self.datos.acciones = t
    self:setWidth(self:anchoJusto())
    -- Se fija el elegido: si se acerca otro, la acción no cambia de destino.
    self.elegido = self.datos.elegido
    local m = Tema.margen
    self.filasY = m * 4 + Tema.filaOrden + Tema.FH
    self.pieY = self.elegido and self.filasY + #self.datos.acciones * Tema.filaOrden + m or m
    self:setHeight(self.pieY + Tema.FH * LINEAS_PIE + m)
    local p = LN.Pestana.visible()
    if p then
        local x, y = p:junto(self.width, self.height)
        self:setX(x)
        self:setY(y)
    else
        self:setY(math.max(0, math.min(self:getY(), getCore():getScreenHeight() - self.height)))
    end
end

-- Lo justo para el texto más largo, sin que la ventana baile al cambiar una nota.
function Ventana:anchoJusto()
    local w, m, tm = Tema.FH * 14, Tema.margen, getTextManager()
    for _, a in ipairs(self.datos.acciones) do
        local d = LN.Tratos.porId[a.id]
        local nota = d.en.mios and 0 or Tema.FH * 5
        w = math.max(w, m * 7 + Tema.FH + Tema.icono + tm:MeasureStringX(UIFont.Small, LN.T(d.texto)) + nota)
    end
    return math.min(w, Tema.FH * 20)
end

function Ventana:cambiar(paso)
    local lista = self.datos.contactos
    local _, i = self:contacto()
    if not i or #lista < 2 then return end
    self.elegido, self.hoja = lista[(i - 1 + paso + #lista) % #lista + 1].clave, 1
    self:actualizar()
end

function Ventana:decir(texto, color)
    self.mensaje, self.mensajeColor, self.mensajeHasta = texto, color, getTimestampMs() + MENSAJE_MS
end

local function motivoDe(clave) return LN.TO("Motivo_" .. tostring(clave)) or LN.T("Motivo_noDisponible") end

function Ventana:hacer(n)
    local a = self.datos.acciones[n]
    if not a then return end
    local d = LN.Tratos.porId[a.id]
    local nombre = LN.T(d.texto)
    if not a.ok then return self:decir(LN.T("Resultado_No", nombre, motivoDe(a.motivo)), C.mal) end
    if d.hoja then
        self.hoja = d.hoja
        return self:actualizar()
    end
    if d.abre == "panel" then
        self:setVisible(false)
        return LN.Panel.abrir()
    end
    local r = LN.Canal.pedir("trato", { accion = a.id, contacto = self.datos.elegido })
    if not r then self:decir(LN.T("Resultado_Fallo"), C.mal)
    elseif not r.ok then self:decir(LN.T("Resultado_No", nombre, r.texto or motivoDe(r.motivo)), C.mal)
    elseif r.enviados and r.enviados < r.pedidos then self:decir(LN.T("Resultado_Parcial", nombre, tostring(r.enviados), tostring(r.pedidos)) .. " " .. (r.texto or motivoDe(r.motivo)), C.regular)
    elseif r.enviados then self:decir(LN.T("Resultado_Si", nombre, tostring(r.enviados)), C.bien)
    elseif r.aviso then self:decir(LN.T("TratoAviso_" .. r.aviso), C.regular)
    else self:decir(LN.T("Resultado_Hecho", nombre), C.bien) end
    self:actualizar()
end

-- Dibujo ------------------------------------------------------------------------------

local function nivelPosible(p)
    if p >= 65 then return "alta", C.bien elseif p >= 40 then return "media", C.regular
    elseif p >= 20 then return "baja", C.mal end
    return "minima", C.mal
end

local function estadoDe(c)
    local s = c.situacion
    if s == "tregua" or s == "pidiendo" then return LN.T("Situacion_" .. s, tostring(c.quedan or 0)) end
    if s == "hostil" and c.saqueadores then return LN.T("Situacion_saqueadores") end
    if s == "hostil" or s == "mios" then return LN.T("Situacion_" .. s) end
    return LN.TO("Nivel_" .. tostring(c.nivel)) or LN.T("Nivel_neutral")
end

function Ventana:dibujarCabecera(c, i)
    local m, w, alto = Tema.margen, self.width, Tema.filaOrden
    local varios = #self.datos.contactos > 1
    local lado, x = Tema.icono, m * 2
    local a = ASPECTO[c.situacion]
    if varios then
        Tema.dibujarIcono(self, "anterior", m, (alto - lado) / 2 + m / 2, lado, C.texto)
        Tema.dibujarIcono(self, "cerrada", w - m - lado, (alto - lado) / 2 + m / 2, lado, C.texto)
        x = x + lado
    end
    local y = math.floor((alto - Tema.FH) / 2 + m / 2)
    Tema.dibujarIcono(self, a[1], x, (alto - lado) / 2 + m / 2, lado, a[2])
    x = x + lado + m
    local derecha = varios and w - m * 2 - lado or w - m * 2
    if varios then derecha = derecha - Tema.textoDerecha(self, LN.T("Panel_Parcial", tostring(i), tostring(#self.datos.contactos)), derecha, y, w / 4, C.apagado) - m end
    Tema.texto(self, c.nombre or LN.T(c.situacion == "mios" and "Trato_LosMios" or "Trato_Desconocidos"), x, y, derecha - x, C.texto)
    -- Segunda línea: cómo están las cosas, cuántos son y a qué distancia.
    y = alto + m * 2
    local dx = w - m * 2
    if c.distancia then dx = dx - Tema.textoDerecha(self, LN.T("Panel_Distancia", tostring(c.distancia)), dx, y, w / 4, C.tenue) - m end
    local mini = Tema.iconoMini
    local function cuenta(icono, n, color)
        if n < 1 then return end
        dx = dx - Tema.textoDerecha(self, tostring(n), dx, y, w / 6, color) - 3 - mini
        Tema.dibujarIcono(self, icono, dx, y + (Tema.FH - mini) / 2, mini, color)
        dx = dx - m
    end
    cuenta("manosarriba", c.rendidos, C.regular)
    cuenta("fuego", c.armados, C.mal)
    cuenta("integrantes", c.cuantos, C.tenue)
    Tema.texto(self, estadoDe(c), m * 2, y, dx - m * 2, a[2])
end

function Ventana:dibujarAccion(n, a, y, encima)
    local m, w, alto = Tema.margen, self.width, Tema.filaOrden
    local d = LN.Tratos.porId[a.id]
    -- Un solo fondo para toda la ventana: solo se rellena lo que señalas o lo que está activo.
    if a.ok and (encima or a.actual) then Tema.panel(self, Tema.TEX.tarjeta, m, y + 1, w - m * 2, alto - 2, encima and C.encima or C.elegida, math.min(1, self.opacidad + 0.2)) end
    local color, ty = a.ok and C.texto or C.apagado, y + math.floor((alto - Tema.FH) / 2)
    self:drawTextCentre(tostring(n % 10), m * 2 + Tema.FH / 2, ty, C.acento.r, C.acento.g, C.acento.b, a.ok and 1 or 0.4, UIFont.Small)
    local x = m * 3 + Tema.FH
    Tema.dibujarIcono(self, d.icono, x, y + (alto - Tema.icono) / 2, Tema.icono, a.ok and d.riesgo and C.regular or color)
    x = x + Tema.icono + m
    local ancho = Tema.texto(self, LN.T(d.texto), x, ty, w - x - m * 2, color)
    local nota, tono = nil, C.apagado
    if not a.ok then nota = motivoDe(a.motivo)
    elseif a.posible then
        local nivel, c = nivelPosible(a.posible)
        nota, tono = LN.T("Posible_" .. nivel), c
    elseif a.actual then nota, tono = LN.T("Panel_SuConducta"), C.acento
    elseif d.riesgo then nota, tono = LN.T("Posible_riesgo"), C.regular end
    local queda = w - x - ancho - m * 4
    if nota and queda > Tema.FH * 2 then Tema.textoDerecha(self, nota, w - m * 2, ty, queda, tono) end
end

--- Número de la acción que hay bajo el cursor, o nil.
function Ventana:bajoCursor()
    if not self:isMouseOver() or not self.filasY then return nil end
    local n = math.floor((getMouseY() - self:getAbsoluteY() - self.filasY) / Tema.filaOrden) + 1
    return n >= 1 and self.datos.acciones[n] and n or nil
end

function Ventana:prerender()
    if getTimestampMs() >= self.proxima then LN.intentar("Actualizar encuentros", self.actualizar, self) end
    Tema.panel(self, Tema.TEX.ventana, 0, 0, self.width, self.height, C.fondo, self.opacidad)
end

function Ventana:render()
    local m = Tema.margen
    local c, i = self:contacto()
    if not c then
        Tema.parrafo(self, LN.T("Trato_Nadie"), m * 2, self.pieY, self.width - m * 4, C.tenue, 3)
        return
    end
    self:dibujarCabecera(c, i)
    local encima = self:bajoCursor()
    for n, a in ipairs(self.datos.acciones) do self:dibujarAccion(n, a, self.filasY + (n - 1) * Tema.filaOrden, n == encima) end
    -- Pie: la ayuda de lo que señalas; si no, el último resultado o la nota de la situación.
    local texto, color = LN.TO("SituacionAyuda_" .. c.situacion), C.tenue
    if self.mensaje and getTimestampMs() < self.mensajeHasta then texto, color = self.mensaje, self.mensajeColor end
    if encima then texto, color = LN.T(LN.Tratos.porId[self.datos.acciones[encima].id].ayuda), C.tenue end
    if texto then Tema.parrafo(self, texto, m * 2, self.pieY, self.width - m * 4, color, LINEAS_PIE) end
end

-- Ratón y teclado --------------------------------------------------------------------------

function Ventana:onMouseDown(x, y)
    self.pulsada, self.movida = true, false
    self.px, self.py, self.ox, self.oy = getMouseX(), getMouseY(), x, y
    self:bringToTop()
    return true
end

function Ventana:arrastrar()
    -- Con la pestaña a la vista, el sitio lo marca ella.
    if not self.pulsada or self.oy > Tema.filaOrden + Tema.margen or LN.Pestana.visible() then return end
    local mx, my = getMouseX(), getMouseY()
    if not self.movida and math.abs(mx - self.px) + math.abs(my - self.py) < MOVER then return end
    self.movida = true
    self:setX(math.max(0, math.min(getCore():getScreenWidth() - self.width, mx - self.ox)))
    self:setY(math.max(0, math.min(getCore():getScreenHeight() - self.height, my - self.oy)))
end
function Ventana:onMouseMove() self:arrastrar() end
function Ventana:onMouseMoveOutside() self:arrastrar() end

function Ventana:onMouseUp(x, y)
    local era = self.pulsada and not self.movida
    self.pulsada = false
    if not era then return true end
    if y <= Tema.filaOrden + Tema.margen then
        local lado = Tema.icono + Tema.margen * 2
        if x <= lado then self:cambiar(-1) elseif x >= self.width - lado then self:cambiar(1) end
        return true
    end
    local n = self:bajoCursor()
    if n then LN.intentar("Trato", self.hacer, self, n) end
    return true
end
function Ventana:onMouseUpOutside() self.pulsada = false end

local function numeroDe(tecla)
    local n = tecla - Keyboard.KEY_1 + 1 -- 1 a 9 y 0 son consecutivas.
    return n >= 1 and n <= LN.Tratos.MAXIMO and n or nil
end

--- Mientras está abierta se queda con los números: así no cambian el arma del cinturón.
function Ventana:isKeyConsumed(tecla)
    if not self:getIsVisible() then return false end
    if tecla == Keyboard.KEY_ESCAPE then return true end
    if tecla == Keyboard.KEY_TAB then return #self.datos.contactos > 1 end
    return numeroDe(tecla) ~= nil and #self.datos.acciones > 0
end

function Ventana:onKeyRelease(tecla)
    if not self:isKeyConsumed(tecla) then return end
    if tecla == Keyboard.KEY_ESCAPE then self:setVisible(false)
    elseif tecla == Keyboard.KEY_TAB then self:cambiar(1)
    else LN.intentar("Trato", self.hacer, self, numeroDe(tecla)) end
end

function Ventana:RestoreLayout(_, d)
    local x, y = tonumber(d.x), tonumber(d.y)
    if x and y then
        self:setX(math.min(x, getCore():getScreenWidth() - self.width))
        self:setY(math.min(y, getCore():getScreenHeight() - self.height))
    end
end
function Ventana:SaveLayout(_, d) d.x, d.y = self:getX(), self:getY() end

function Ventana.alternar()
    if not getSpecificPlayer(0) then return end
    if LN.Canal.pedir("listo") ~= true then return LN.Aviso.mostrar(true) end
    local v = Ventana.instancia
    if not v then
        v = Ventana:new()
        v:initialise()
        v:addToUIManager()
        Ventana.instancia = v
        ISLayoutManager.RegisterWindow("LosNuestros_Trato", Ventana, v)
    elseif v:getIsVisible() then
        return v:setVisible(false)
    end
    v:setVisible(true)
    -- Al abrirla se elige lo más urgente: el enemigo más cercano.
    v.elegido, v.mensaje, v.hoja = nil, nil, 1
    v:actualizar()
    v:bringToTop()
end

return Ventana
