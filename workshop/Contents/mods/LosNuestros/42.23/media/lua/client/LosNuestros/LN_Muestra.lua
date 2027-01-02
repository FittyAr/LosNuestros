-- Cómo quedará un plano, dibujado en el panel con las baldosas del propio juego: entero por fuera o una planta por dentro.
-- Un clic lo gira. Las piezas se piden una vez por postura y acabado, y solo se vuelven a colocar si cambia algo.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Fantasmas"

local Tema = LN.Tema
local C = Tema.COLOR
local Muestra = ISUIElement:derive("LN_Muestra")
LN.UI.Muestra = Muestra

-- Una baldosa del juego mide 128 por 256 y su suelo es un rombo de 128 por 64 al pie.
local MEDIO, CUARTO, PISO = 64, 32, 192
local MAYOR = 0.6       -- Nada se dibuja más grande que esto: un plano pequeño se vería borroso.
local DELANTE = 0.3     -- Las paredes que taparían el interior.

function Muestra.crear(panel)
    local m = ISUIElement.new(Muestra, 0, 0, 10, 10)
    m.panel, m.lado = panel, 1
    m:initialise()
    panel:addChild(m)
    m:setVisible(false)
    return m
end

--- Qué plano se enseña: su fila de "obras" y el acabado. nil: ninguno.
function Muestra:poner(o, acabado)
    if not o or not self.o or self.o.id ~= o.id then self.lado, self.planta = 1, nil end
    self.o, self.acabado = o, acabado
end

--- Lo que pide y sus piezas, del servidor. Se guarda lo último.
function Muestra:datos()
    if not self.o then return nil end
    local clave = self.o.id .. " " .. self.lado .. " " .. tostring(self.acabado)
    if self.clave ~= clave then
        self.clave, self.visto, self.lista = clave, LN.Canal.pedir("muestraplano", { id = self.o.id, lado = self.lado, acabado = self.acabado }), nil
    end
    return self.visto
end

function Muestra:colocar(x, y, w, h)
    self:setX(x)
    self:setY(y)
    self:setWidth(w)
    self:setHeight(h)
    self.lista = nil
end

--- Por fuera, por dentro de cada planta y otra vez por fuera.
function Muestra:otraPlanta()
    local d = self:datos()
    local n = (self.planta or -1) + 1
    self.planta, self.lista = d and n < d.plantas and n or nil, nil
end

function Muestra:girar() self.lado = self.lado % (self.o and self.o.giros or 1) + 1 end

-- Las baldosas en su sitio, de atrás adelante.
function Muestra:preparar(d)
    local t, planta, m = {}, self.planta, Tema.margen
    local ancho, alto = self.width - m * 2, self.height - Tema.FH - m * 3
    local pisos = planta and planta + 1 or d.plantas
    local esc = math.min(MAYOR, ancho / ((d.ancho + d.alto) * MEDIO), alto / ((d.ancho + d.alto) * CUARTO + pisos * PISO + CUARTO))
    local ox = m + (ancho - (d.ancho + d.alto) * MEDIO * esc) / 2 + d.alto * MEDIO * esc
    local oy = m + (alto - ((d.ancho + d.alto) * CUARTO + pisos * PISO) * esc) / 2 + pisos * PISO * esc
    for _, p in ipairs(d.piezas) do
        if not planta or p.z <= planta then
            local delante = planta == p.z and p.borde and (p.lado == 2 and p.y or p.x) > 0
            for _, b in ipairs(LN.Fantasmas.piezas(p.que, p.lado)) do
                local textura = getTexture(b.nombre)
                local x, y, z = p.x + b.x, p.y + b.y, p.z + b.z
                if textura then
                    t[#t + 1] = { textura = textura, z = z, d = x + y, capa = p.capa, o = #t, x = ox + ((x - y) * MEDIO - MEDIO) * esc, y = oy + ((x + y) * CUARTO - z * PISO - PISO) * esc, alfa = delante and DELANTE or 1 }
                end
            end
        end
    end
    table.sort(t, function(a, b)
        if a.z ~= b.z then return a.z < b.z end
        if a.d ~= b.d then return a.d < b.d end
        if a.capa ~= b.capa then return a.capa < b.capa end
        return a.o < b.o
    end)
    self.lista, self.escala = t, esc / (Core.getTileScale() / 2)
end

function Muestra:dibujar()
    local d = self:datos()
    local m = Tema.margen
    Tema.panel(self, Tema.TEX.contenido, 0, 0, self.width, self.height, C.hundido, 1)
    if not d then return end
    if not self.lista then self:preparar(d) end
    for _, b in ipairs(self.lista) do self:drawTextureScaledUniform(b.textura, b.x, b.y, self.escala, b.alfa, 1, 1, 1) end
    Tema.texto(self, LN.T("Muestra_Pie"), m, self.height - Tema.FH - m, self.width - m * 2, C.tenue)
end

function Muestra:render() LN.cada("Dibujar la muestra", self.dibujar, self) end

function Muestra:onMouseDown() return true end
function Muestra:onMouseUp()
    self:girar()
    return true
end

return Muestra
