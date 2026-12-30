-- Vista libre: la cámara se aleja del personaje para gestionar la base. Con el juego en marcha o en pausa.
-- El juego vuelve a centrarla en cada fotograma; aquí se le pone otro desplazamiento justo antes de dibujar. Todo lo que
-- convierte el ratón en casillas (construir, marcar, las herramientas de LOS y Enhanced) usa ese mismo desplazamiento.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Marcador"

local Tema = LN.Tema
local C = Tema.COLOR
local Camara = {}
LN.Camara = Camara

local VELOCIDAD, CORRER = 900, 2.5  -- Puntos del escenario por segundo, y cuánto más con la tecla de correr.
local ALREDEDOR = 40                -- Casillas a cada lado cuando aún no hay base.
local BORDE, ARRIBA = 2, 8
local REPASO_MS, DANO = 400, 1

local vista, Barra, marcaba, opciones = nil, nil, false, {}

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end
local function yo() return getSpecificPlayer(0) end
local function salud(j) return j:getBodyDamage():getOverallBodyHealth() end

function Camara.activa() return vista ~= nil end

-- De puntos de la pantalla sin aumento a casillas.
local function enCasillas(px, py)
    local a, b = px / (32 * Core.getTileScale()), py / (16 * Core.getTileScale())
    return (a + b) / 2, (b - a) / 2
end

local function cargada(x, y) return getCell():getGridSquare(math.floor(x), math.floor(y), 0) ~= nil end

-- Se mueve dentro de la base y de lo que el juego tiene cargado; cada eje por su lado, para resbalar por el borde.
local function mover(dx, dy)
    local c = vista.caja
    local x, y = math.max(c.x1, math.min(c.x2 + 1, vista.x + dx)), math.max(c.y1, math.min(c.y2 + 1, vista.y + dy))
    if cargada(x, vista.y) then vista.x = x end
    if cargada(vista.x, y) then vista.y = y end
end

local function teclas()
    local x, y = 0, 0
    if isKeyDown(KeybindId.LEFT) or isKeyDown(Keyboard.KEY_LEFT) then x = x - 1 end
    if isKeyDown(KeybindId.RIGHT) or isKeyDown(Keyboard.KEY_RIGHT) then x = x + 1 end
    if isKeyDown(KeybindId.FORWARD) or isKeyDown(Keyboard.KEY_UP) then y = y - 1 end
    if isKeyDown(KeybindId.BACKWARD) or isKeyDown(Keyboard.KEY_DOWN) then y = y + 1 end
    if opciones.CamaraBordes then
        local mx, my = getMouseX(), getMouseY()
        if mx <= BORDE then x = -1 elseif mx >= getCore():getScreenWidth() - 1 - BORDE then x = 1 end
        if my <= BORDE then y = -1 elseif my >= getCore():getScreenHeight() - 1 - BORDE then y = 1 end
    end
    return x, y
end

-- Con el botón central se arrastra el escenario.
local function arrastre()
    if not isMouseButtonDown(2) then vista.mx = nil return 0, 0 end
    local mx, my, z = getMouseX(), getMouseY(), getCore():getZoom(0)
    local dx, dy = vista.mx and (vista.mx - mx) * z or 0, vista.mx and (vista.my - my) * z or 0
    vista.mx, vista.my = mx, my
    return dx, dy
end

local function colocar(z)
    IsoCamera.setOffX(math.floor(IsoUtils.XToScreen(vista.x, vista.y, z, 0) - IsoCamera.getOffscreenWidth(0) / 2))
    IsoCamera.setOffY(math.floor(IsoUtils.YToScreen(vista.x, vista.y, z, 0) - IsoCamera.getOffscreenHeight(0) / 2))
end

-- Por qué hay que volver al personaje, o nil.
local function volver(j)
    if j:isDead() or j:isAsleep() or j:getVehicle() then return "" end
    if not opciones.CamaraPeligro then return nil end
    local ahora = salud(j)
    if j:getStats():getNumChasingZombies() > 0 or ahora < vista.salud - DANO then return LN.T("Camara_Peligro") end
    vista.salud = ahora
    return nil
end

local function fotograma(pausa)
    local j, ahora = yo(), getTimestampMs()
    if not j then return Camara.cerrar() end
    if ahora >= vista.repaso then
        vista.repaso = ahora + REPASO_MS
        local porque = volver(j)
        if porque then return Camara.cerrar(porque) end
    end
    local pasado = math.min(100, ahora - vista.hora) / 1000
    vista.hora = ahora
    local x, y = teclas()
    if x ~= 0 or y ~= 0 then
        local paso = VELOCIDAD * (opciones.CamaraVelocidad or 100) / 100 * getCore():getZoom(0) * pasado * (isKeyDown(KeybindId.RUN) and CORRER or 1)
        mover(enCasillas(x * paso, y * paso))
    end
    local ax, ay = arrastre()
    if ax ~= 0 or ay ~= 0 then mover(enCasillas(ax, ay)) end
    colocar(j:getZ())
    -- En pausa el juego la centra después de esto; sin personaje al que seguir la deja donde está y lo repone al dibujar.
    if pausa then IsoCamera.clearCameraCharacter() end
end

-- La barra --------------------------------------------------------------------------------------------------------

-- Una fila para la vista y otra para lo que hace tu personaje. Los botones, desde la derecha: { qué, icono }.
local function filas(b)
    local vista = { icono = "camara", texto = b.texto, botones = { { "salir", "quitar" }, { "centrar", "centrar" } } }
    local e = LN.Piloto and LN.Piloto.estado
    if not e then return { vista } end
    local yo = { icono = "piloto", texto = LN.T("Auto_Titulo", e.texto or ""), vivo = e.que ~= nil, botones = { { "piloto", "automatico", e.encendida } } }
    if e.que then yo.botones[2] = { "saltar", "saltar" } end
    return { vista, yo }
end

local AYUDA = { salir = "Camara_salir", centrar = "Camara_centrar", saltar = "Auto_saltar" }

local function claseBarra()
    if Barra then return Barra end
    Barra = ISUIElement:derive("LN_BarraCamara")
    function Barra:botonEn(x, y)
        local f = filas(self)[math.floor(y / self.alto) + 1]
        local b = f and f.botones[math.floor((self.width - x) / (Tema.icono + Tema.margen)) + 1]
        return b and b[1] or nil, b
    end
    function Barra:prerender()
        self:setHeight(self.alto * #filas(self))
        Tema.panel(self, Tema.TEX.contenido, 0, 0, self.width, self.height, C.fondo, 0.85)
    end
    function Barra:render()
        local m, lado, sobre, b = Tema.margen, Tema.icono, nil, nil
        if self:isMouseOver() then sobre, b = self:botonEn(getMouseX() - self:getAbsoluteX(), getMouseY() - self:getAbsoluteY()) end
        for n, f in ipairs(filas(self)) do
            local y, aqui = (n - 1) * self.alto, nil
            for i, o in ipairs(f.botones) do
                if o[1] == sobre then aqui = LN.T(AYUDA[sobre] or b[3] and "Auto_piloto_no" or "Auto_piloto") end
                Tema.dibujarIcono(self, o[2], self.width - i * (lado + m), y + m, lado, (o[1] == sobre or o[3]) and C.acento or C.tenue)
            end
            Tema.dibujarIcono(self, f.icono, m, y + m, lado, (n == 1 or f.vivo) and C.acento or C.tenue)
            Tema.texto(self, aqui or f.texto, m * 2 + lado, y + (self.alto - Tema.FH) / 2, self.width - (lado + m) * #f.botones - m, (aqui or f.vivo) and C.texto or C.tenue)
        end
    end
    function Barra:onMouseDown() return true end
    function Barra:onMouseUp(x, y)
        local que = self:botonEn(x, y)
        if que == "salir" then Camara.cerrar() elseif que == "centrar" then Camara.ir(yo():getX(), yo():getY())
        elseif que == "piloto" then LN.Piloto.alternar() elseif que == "saltar" then LN.Piloto.saltar() end
        return true
    end
    -- Con algo en la mano, Esc es para soltarlo.
    function Barra:isKeyConsumed(k) return k == Keyboard.KEY_ESCAPE and not getCell():getDrag(0) end
    function Barra:onKeyRelease(k) if self:isKeyConsumed(k) then Camara.cerrar() end end
    return Barra
end

local function crearBarra()
    local texto = LN.T("Camara_Como", getKeyName(getCore():getKey(KeybindId.FORWARD)), getKeyName(getCore():getKey(KeybindId.LEFT)), getKeyName(getCore():getKey(KeybindId.BACKWARD)), getKeyName(getCore():getKey(KeybindId.RIGHT)))
    local ancho = getTextManager():MeasureStringX(UIFont.Small, texto) + Tema.margen * 5 + (Tema.icono + Tema.margen) * 3
    local b = ISUIElement.new(claseBarra(), (getCore():getScreenWidth() - ancho) / 2, ARRIBA, ancho, Tema.margen * 2 + Tema.icono)
    b.texto, b.alto = texto, Tema.margen * 2 + Tema.icono
    b:initialise()
    b:addToUIManager()
    b:setWantKeyEvents(true)
    return b
end

-- Entrar y salir --------------------------------------------------------------------------------------------------

--- Lleva la vista a esa casilla, sin salir de la base.
function Camara.ir(x, y)
    if not vista then return end
    local c = vista.caja
    x, y = math.max(c.x1, math.min(c.x2 + 1, x)), math.max(c.y1, math.min(c.y2 + 1, y))
    if cargada(x, y) then vista.x, vista.y = x, y end
end

--- que: { x, y } adónde mirar y marcando, si es para poner algo: entonces vale también sin base o lejos de ella.
-- Devuelve si se pudo y, si no, el motivo escrito.
function Camara.abrir(que)
    que = que or {}
    local j = yo()
    if not j or j:isDead() or j:isAsleep() then return false, motivo("noDisponible") end
    if j:getVehicle() then return false, LN.T("Camara_Vehiculo") end
    if LN.Fantasmas.en3D() then return false, LN.T("Camara_3D") end
    if not vista then
        local x, y, caja = j:getX(), j:getY(), LN.Canal.pedir("limites")
        if not caja or caja.lejos then
            if not que.marcando then return false, motivo(caja and "baseLejos" or "sinBase") end
            caja = { x1 = math.floor(x) - ALREDEDOR, y1 = math.floor(y) - ALREDEDOR, x2 = math.floor(x) + ALREDEDOR, y2 = math.floor(y) + ALREDEDOR }
        end
        -- Donde está el personaje se puede mirar siempre.
        caja.x1, caja.y1, caja.x2, caja.y2 = math.min(caja.x1, math.floor(x)), math.min(caja.y1, math.floor(y)), math.max(caja.x2, math.floor(x)), math.max(caja.y2, math.floor(y))
        vista = { x = x, y = y, caja = caja, hora = getTimestampMs(), repaso = 0, salud = salud(j), marcando = que.marcando == true }
        vista.barra = crearBarra()
        j:setBlockMovement(true)
    end
    if que.x then Camara.ir(que.x, que.y) end
    return true
end

--- Vuelve al personaje. porque: texto que se le dice al jugador.
function Camara.cerrar(porque)
    if not vista then return end
    local v, j = vista, yo()
    vista = nil
    if j then j:setBlockMovement(false) end
    v.barra:setVisible(false)
    v.barra:removeFromUIManager()
    if j and porque and porque ~= "" then HaloTextHelper.addBadText(j, porque) end
end

function Camara.alternar()
    if vista then return Camara.cerrar() end
    local ok, texto = Camara.abrir()
    if not ok and yo() then HaloTextHelper.addBadText(yo(), texto) end
end

--- La llama LN_Entrada cada medio segundo. Al ponerse a marcar algo, con nuestras herramientas o las de los otros mods,
-- se abre sola; al terminar, se cierra si se abrió por eso.
function Camara.vigilar(ajustes)
    opciones = ajustes or {}
    if not ajustes then return Camara.cerrar() end
    local ahora = LN.UI.Marcador.cursor ~= nil or LN.Canal.pedir("marcando") == true
    if ahora and not marcaba and ajustes.CamaraAlMarcar then Camara.abrir({ marcando = true })
    elseif marcaba and not ahora and vista and vista.marcando then Camara.cerrar() end
    marcaba = ahora
end

-- Un fallo aquí no puede dejar al personaje sin moverse.
local function seguro(pausa)
    if vista and not LN.cada("Vista libre", fotograma, pausa) then Camara.cerrar() end
end

function Camara.enMarcha() seguro(false) end
function Camara.siempre() if vista and isGamePaused() then seguro(true) end end

return Camara
