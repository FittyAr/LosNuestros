-- Adaptador, parte del modo avanzado: abre la ventana de la base de LOS y Enhanced en el sitio de la
-- nuestra, por la pestaña equivalente, y le pone un botón para volver. No se incrusta: cambia a menudo.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Esc"

local Puente = LN.Puente
local PESTANAS = { equipo = "priorities", ordenes = "priorities", base = "storage", ajustes = "settings", muro = "walls" }

-- Con esa ventana abierta, LOS vuelve a mirar la base entera cada cinco segundos. En una grande tarda hasta un segundo: un
-- parón tras otro. Se espacia según lo que tardó; al pulsar algo en ella se mira al momento, como siempre.
local LENTO_MS, POR_MS, TOPE_MS = 80, 40, 60000

function Puente.aliviarPlan()
    local W = LOSStoragePlan
    if not W or W.lnAliviada or type(W.scan) ~= "function" or type(W.prerender) ~= "function" then return end
    W.lnAliviada = true
    local mirar, dibujar = W.scan, W.prerender
    function W:scan(...)
        local desde = getTimestampMs()
        mirar(self, ...)
        self.lnTardo = getTimestampMs() - desde
    end
    function W:prerender(...)
        dibujar(self, ...)
        local tardo = self.lnTardo
        self.lnTardo = nil
        if tardo and tardo >= LENTO_MS and self.nextScan then
            self.nextScan = math.max(self.nextScan, getTimestampMs() + math.min(tardo * POR_MS, TOPE_MS))
        end
    end
end

function Puente.abrirAvanzado(pagina, x, y)
    local L = LastOnesStanding
    if not Puente.tiene("avanzado") or not Puente.hayBase() then return false end
    L.StoragePlan.open(PESTANAS[pagina] or "priorities")
    local w = L.StoragePlan.instance
    if not w then return false end
    w:setX(math.max(0, math.min(x, getCore():getScreenWidth() - w:getWidth())))
    w:setY(math.max(0, math.min(y, getCore():getScreenHeight() - w:getHeight())))
    local texto, alto = LN.T("Panel_Simple"), w:titleBarHeight() - 4
    local ancho = getTextManager():MeasureStringX(UIFont.Small, texto) + 16
    -- A la izquierda de los botones de ayuda y de cerrar.
    local b = ISButton:new(w:getWidth() - ancho - alto * 2 - 16, 2, ancho, alto, texto, w, function()
        local d = { x = w:getX(), y = w:getY() }
        w:close()
        LN.Canal.pedir("modosimple", d)
    end)
    b:initialise()
    b.anchorLeft, b.anchorRight = false, true
    b.borderColor = { r = 0.56, g = 0.75, b = 0.42, a = 0.8 }
    w:addChild(b)
    LN.conEsc(w, w.close)
    return true
end

return Puente
