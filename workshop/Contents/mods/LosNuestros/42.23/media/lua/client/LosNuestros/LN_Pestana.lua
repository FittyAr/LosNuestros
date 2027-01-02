-- Pestaña acoplada a un borde de la pantalla: siempre a la vista y casi sin ocupar sitio.
-- Su color dice el riesgo. Un clic abre la ventana rápida a su lado; un clic en el icono de
-- la conducta la cambia; con el botón derecho se abre el panel. Se arrastra a cualquier borde.

require "ISUI/ISUIElement"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Conductas"

local Tema = LN.Tema
local C = Tema.COLOR
local Pestana = ISUIElement:derive("LN_Pestana")
LN.Pestana = Pestana

local MOVER, AVISO_MS = 5, 3500
local FRANJA = 4 -- Grosor de la línea de color.

-- tinte: cuánto se colorea el fondo. pulso: milisegundos de cada latido.
local RIESGO = {
    nadie = { color = C.apagado, tinte = 0 }, calma = { color = C.bien, tinte = 0.12 },
    atencion = { color = C.regular, tinte = 0.22 }, peligro = { color = C.mal, tinte = 0.35, pulso = 1600 },
    critico = { color = C.mal, tinte = 0.6, pulso = 700 },
}
local SITUACION = { hostil = "hostil", pidiendo = "hora", tregua = "paz", calma = "encuentro" }
-- Naranja y no rojo: el rojo se reserva para el peligro.
local CONDUCTA = { pasiva = C.radio, defender = C.acento, libre = C.regular, mixta = C.tenue }

--- Icono y color de una conducta.
function Pestana.aspecto(conducta)
    return conducta == "mixta" and "conducta" or LN.Conductas.porId[conducta].orden, CONDUCTA[conducta]
end

function Pestana:new()
    local o = ISUIElement.new(self, 0, 0, 10, 10)
    o.lado, o.pos, o.opacidad = "derecha", 0.35, 0.7
    o.r = { riesgo = "nadie", cuantos = 0, zombis = 0, grupo = 0 }
    return o
end

-- Datos y sitio ----------------------------------------------------------------------

function Pestana:vertical() return self.lado == "izquierda" or self.lado == "derecha" end

local function piezasDe(r)
    local t, riesgo = {}, RIESGO[r.riesgo].tinte > 0.3 and C.texto or RIESGO[r.riesgo].color
    if r.cuantos > 0 then
        local color = r.causa == "gente" and riesgo or C.tenue
        t[#t + 1] = { icono = SITUACION[r.situacion or "calma"], color = color }
        t[#t + 1] = { texto = tostring(r.cuantos), color = C.texto }
        t[#t + 1] = { texto = LN.T("Panel_Distancia", tostring(r.distancia)), color = color }
    end
    if r.zombis > 0 then
        t[#t + 1] = { icono = "zombi", color = r.causa == "zombis" and riesgo or C.tenue }
        t[#t + 1] = { texto = tostring(r.zombis), color = C.texto }
    end
    if #t == 0 then t[1] = { icono = "integrantes", color = C.tenue } end
    if r.conducta then
        local icono, color = Pestana.aspecto(r.conducta)
        t[#t + 1] = { separador = true }
        t[#t + 1] = { icono = icono, color = color, conducta = true }
    end
    return t
end

--- Coloca las piezas en columna o en fila y pega la pestaña a su borde.
function Pestana:componer()
    local m, tm = Tema.margen, getTextManager()
    local v = self:vertical()
    local ancho = Tema.icono + m * 2 + FRANJA
    self.piezas = piezasDe(self.r)
    local largo = m
    for i, p in ipairs(self.piezas) do
        local otra = self.piezas[i + 1]
        local w = p.icono and Tema.icono or p.texto and tm:MeasureStringX(UIFont.Small, p.texto) or 1
        local h = p.icono and Tema.icono or p.texto and Tema.FH or 1
        p.desde, p.ancho, p.alto = largo, w, h
        largo = largo + (v and h or w) + (v and p.texto and otra and otra.texto and 1 or math.floor(m * 0.8))
        if v and p.texto then ancho = math.max(ancho, w + m + FRANJA) end
    end
    largo = largo + math.floor(m * 0.4)
    self.grueso = ancho
    self:setWidth(v and ancho or largo)
    self:setHeight(v and largo or ancho)
    if not self.movida then self:pegar() end
end

function Pestana:pegar()
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local x = self.lado == "izquierda" and 0 or self.lado == "derecha" and sw - self.width or math.floor(self.pos * (sw - self.width))
    local y = self.lado == "arriba" and 0 or self.lado == "abajo" and sh - self.height or math.floor(self.pos * (sh - self.height))
    self:setX(x)
    self:setY(y)
end

--- Al soltarla se queda en el borde más cercano.
function Pestana:acoplar()
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local cx, cy = self:getX() + self.width / 2, self:getY() + self.height / 2
    local mejor = nil
    for _, b in ipairs({ { "izquierda", cx }, { "derecha", sw - cx }, { "arriba", cy }, { "abajo", sh - cy } }) do
        if not mejor or b[2] < mejor[2] then mejor = b end
    end
    self.lado, self.movida = mejor[1], false
    self:componer()
    local total = self:vertical() and sh - self.height or sw - self.width
    local centro = self:vertical() and cy - self.height / 2 or cx - self.width / 2
    self.pos = math.max(0, math.min(1, centro / total))
    self:pegar()
end

--- Dónde va una ventana de este tamaño para que parezca salir de la pestaña.
function Pestana:junto(w, h)
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local x, y = self:getX(), self:getY()
    if self.lado == "izquierda" then x = self.width elseif self.lado == "derecha" then x = x - w
    elseif self.lado == "arriba" then y = self.height else y = y - h end
    return math.max(0, math.min(x, sw - w)), math.max(0, math.min(y, sh - h))
end

-- Sin nadie cerca la situación se pregunta la mitad de veces: cuesta varios milisegundos.
local CALMA_MS = 950

--- La llama LN_Entrada cada medio segundo. ajustes nil: no se muestra.
function Pestana.vigilar(ajustes)
    local v = Pestana.instancia
    if not (ajustes and ajustes.Pestana) then
        if v then v:setVisible(false) end
        return
    end
    local ahora = getTimestampMs()
    local r = v and v:getIsVisible() and ahora < (v.otraVez or 0) and v.r or LN.Canal.pedir("resumen")
    if not r then return end
    if not v then
        v = Pestana:new()
        v:initialise()
        v:addToUIManager()
        Pestana.instancia = v
        ISLayoutManager.RegisterWindow("LosNuestros_Pestana", Pestana, v)
    end
    if r ~= v.r then v.otraVez = r.cuantos == 0 and r.zombis == 0 and ahora + CALMA_MS or 0 end
    v.r, v.opacidad, v.latido = r, ajustes.OpacidadPestana / 100, ajustes.PestanaPulso
    v:setVisible(true)
    v:componer()
end

function Pestana.visible()
    local v = Pestana.instancia
    return v ~= nil and v:getIsVisible() and v or nil
end

--- Cambia la conducta del grupo y lo dice junto a la pestaña (o sobre el jugador si está oculta).
function Pestana.rotarConducta()
    if LN.Canal.pedir("listo") ~= true then return end
    local r = LN.Canal.pedir("conducta") or { ok = false }
    local texto, color
    if r.ok then
        texto, color = LN.T("Pestana_Conducta", LN.T("Orden_conducta" .. r.conducta)), CONDUCTA[r.conducta]
        if r.enviados < r.pedidos then texto = texto .. " " .. LN.T("Pestana_Parcial", tostring(r.enviados), tostring(r.pedidos)) end
    else
        texto, color = LN.TO("Motivo_" .. tostring(r.motivo)) or LN.T("Motivo_noDisponible"), C.mal
        if r.motivo == "sinSeleccion" then texto = LN.T("Trato_SinGrupo") end
    end
    local v = Pestana.visible()
    if not v then
        local j = getSpecificPlayer(0)
        if j then HaloTextHelper.addGoodText(j, texto) end
        return
    end
    v.aviso, v.avisoColor, v.avisoHasta = texto, color, getTimestampMs() + AVISO_MS
    v.r = LN.Canal.pedir("resumen") or v.r
    v:componer()
end

-- Dibujo ------------------------------------------------------------------------------

local function mezclar(a, b, k) return { r = a.r + (b.r - a.r) * k, g = a.g + (b.g - a.g) * k, b = a.b + (b.b - a.b) * k } end

--- Frase con la situación, para la nota que sale al pasar el cursor.
local function frase(r)
    if r.causa == "zombis" then return LN.T("Pestana_Zombis", tostring(r.zombis)) end
    if r.cuantos > 0 then return LN.T("Pestana_" .. (r.situacion or "calma"), tostring(r.cuantos), tostring(r.distancia)) end
    return LN.T("Pestana_nadie")
end

function Pestana:nota(lineas)
    local m, tm, w = Tema.margen, getTextManager(), 0
    for _, l in ipairs(lineas) do w = math.max(w, tm:MeasureStringX(UIFont.Small, l[1])) end
    w = w + m * 3
    local h = #lineas * Tema.FH + m * 2
    local x, y = self:junto(w, h)
    x, y = x - self:getX(), y - self:getY()
    Tema.panel(self, Tema.TEX.tarjeta, x, y, w, h, C.fondo, 0.92)
    for i, l in ipairs(lineas) do Tema.texto(self, l[1], x + m * 1.5, y + m + (i - 1) * Tema.FH, w, l[2]) end
end

function Pestana:render() LN.cada("Dibujar la pestana", self.dibujar, self) end

function Pestana:dibujar()
    if not self.piezas then return end
    local riesgo = RIESGO[self.r.riesgo]
    local encima = self:isMouseOver() or self.pulsada
    local alfa = encima and 1 or self.opacidad
    local tinte = riesgo.tinte
    if riesgo.pulso and self.latido then
        -- Late entre la mitad y el total del color, y se deja ver más aunque sea muy transparente.
        local onda = 0.5 + 0.5 * math.sin(getTimestampMs() % riesgo.pulso / riesgo.pulso * 2 * math.pi)
        tinte = tinte * (0.4 + 0.6 * onda)
        alfa = math.min(1, alfa + 0.3 * onda)
    end
    local w, h, v = self.width, self.height, self:vertical()
    Tema.panel(self, Tema.TEX.tarjeta, 0, 0, w, h, mezclar(C.fondo, riesgo.color, tinte), alfa)
    local c = riesgo.color
    -- La línea de color va en el lado que mira a la pantalla.
    local fx, fy = self.lado == "izquierda" and w - FRANJA or 0, self.lado == "arriba" and h - FRANJA or 0
    self:drawRect(fx, fy, v and FRANJA or w, v and h or FRANJA, math.min(1, alfa + 0.2), c.r, c.g, c.b)
    -- Lo de dentro no se apaga tanto como el fondo: tiene que poder leerse.
    local tinta, centro = 0.4 + 0.6 * alfa, (self.grueso - FRANJA) / 2 + ((self.lado == "derecha" or self.lado == "abajo") and FRANJA or 0)
    self.zona = nil
    for _, p in ipairs(self.piezas) do
        local x = v and centro - p.ancho / 2 or p.desde
        local y = v and p.desde or centro - p.alto / 2
        if p.separador then
            local largo = self.grueso - FRANJA - Tema.margen * 2
            self:drawRect(v and centro - largo / 2 or p.desde, v and p.desde or centro - largo / 2, v and largo or 1, v and 1 or largo, 0.5 * tinta, C.tenue.r, C.tenue.g, C.tenue.b)
        elseif p.icono then
            Tema.dibujarIcono(self, p.icono, x, y, Tema.icono, p.color, tinta)
            if p.conducta then self.zona = p.desde - Tema.margen / 2 end
        else
            self:drawText(p.texto, math.floor(x), math.floor(y), p.color.r, p.color.g, p.color.b, tinta, UIFont.Small)
        end
    end
    if self.aviso and getTimestampMs() < self.avisoHasta then
        self:nota({ { self.aviso, self.avisoColor } })
    elseif encima and not self.movida and not (LN.VentanaTrato.instancia and LN.VentanaTrato.instancia:getIsVisible()) then
        local lineas = { { frase(self.r), self.r.riesgo == "nadie" and C.texto or riesgo.color } }
        if self.r.conducta then
            local nombre = self.r.conducta == "mixta" and LN.T("Pestana_Mixta") or LN.T("Orden_conducta" .. self.r.conducta)
            lineas[2] = { LN.T("Pestana_Conducta", nombre), CONDUCTA[self.r.conducta] }
        end
        lineas[#lineas + 1] = { LN.T(self:enConducta() and "Pestana_AyudaConducta" or "Pestana_Ayuda"), C.tenue }
        self:nota(lineas)
    end
end

--- Si el cursor está sobre el icono de la conducta.
function Pestana:enConducta()
    if not self.zona or not self:isMouseOver() then return false end
    return (self:vertical() and getMouseY() - self:getAbsoluteY() or getMouseX() - self:getAbsoluteX()) >= self.zona
end

-- Ratón -------------------------------------------------------------------------------

function Pestana:onMouseDown(x, y)
    self.pulsada, self.movida = true, false
    self.px, self.py, self.ox, self.oy = getMouseX(), getMouseY(), x, y
    return true
end

function Pestana:arrastrar()
    if not self.pulsada then return end
    local mx, my = getMouseX(), getMouseY()
    if not self.movida and math.abs(mx - self.px) + math.abs(my - self.py) < MOVER then return end
    self.movida = true
    self:setX(math.max(0, math.min(getCore():getScreenWidth() - self.width, mx - self.ox)))
    self:setY(math.max(0, math.min(getCore():getScreenHeight() - self.height, my - self.oy)))
end
function Pestana:onMouseMove() self:arrastrar() end
function Pestana:onMouseMoveOutside() self:arrastrar() end

function Pestana:onMouseUp()
    if not self.pulsada then return true end
    self.pulsada = false
    if self.movida then self:acoplar()
    elseif self:enConducta() then LN.intentar("Cambiar conducta", Pestana.rotarConducta)
    else LN.intentar("Abrir encuentros", LN.VentanaTrato.alternar) end
    return true
end
function Pestana:onMouseUpOutside()
    if self.pulsada and self.movida then self:acoplar() end
    self.pulsada = false
end
function Pestana:onRightMouseDown() return true end
function Pestana:onRightMouseUp()
    LN.intentar("Abrir el panel", LN.Panel.alternar)
    return true
end

local LADOS = { izquierda = true, derecha = true, arriba = true, abajo = true }
function Pestana:RestoreLayout(_, d)
    local pos = tonumber(d.pos)
    if LADOS[d.lado] and pos then
        self.lado, self.pos = d.lado, math.max(0, math.min(1, pos))
        if self.piezas then self:componer() end
    end
end
function Pestana:SaveLayout(_, d) d.lado, d.pos = self.lado, self.pos end

return Pestana
