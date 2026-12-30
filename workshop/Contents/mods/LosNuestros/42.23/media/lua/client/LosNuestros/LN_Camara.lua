-- Vista libre: la cámara se aleja del personaje para gestionar la base. Con el juego en marcha o en pausa.
-- El juego la centra en el personaje al empezar cada dibujo (Core.StartFrame), después de cualquier aviso a los mods: no vale
-- con moverla a ella. Mientras se dibuja, y solo entonces, el personaje «está» en el punto que se mira.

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

local CENTRO_Y = -56                -- Lo que el juego baja la vista respecto a los pies (IsoCamera.playerOffsetY).
local NO_SIGUE, LEJOS = 30, 400     -- Dibujos seguidos sin que la cámara obedezca y puntos a los que ya se nota.

local PISO_MIN, PISO_MAX = -4, 7
local APOYO, APOYO_LEJOS = 12, 40   -- Casillas alrededor en las que se busca suelo: al moverse y al cambiar de piso.

-- libre: la cámara es la que se mueve. Con false, la barra sigue abierta pero las teclas llevan al personaje.
local vista, Barra, marcaba, opciones, libre = nil, nil, false, {}, true

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end
local function yo() return getSpecificPlayer(0) end
local function salud(j) return j:getBodyDamage():getOverallBodyHealth() end

function Camara.activa() return vista ~= nil end
--- Si las teclas son de la cámara y no del personaje.
function Camara.libre() return vista ~= nil and libre end

-- Las teclas del personaje ----------------------------------------------------------------------------------------
-- Al devolvérselas con una de andar pulsada daría un paso, y en un techo eso es una caída: se espera a que se suelte.

local esperando = false
local function andando()
    return isKeyDown(KeybindId.LEFT) or isKeyDown(KeybindId.RIGHT) or isKeyDown(KeybindId.FORWARD) or isKeyDown(KeybindId.BACKWARD)
end

-- Otros mods devuelven las teclas al personaje en cada instante (CheatMenu Reborn): el último en hablar es este.
local function quieto(j)
    if j ~= yo() then return end
    if Camara.libre() or esperando and andando() then return j:setBlockMovement(true) end
    esperando = false
    Events.OnPlayerUpdate.Remove(quieto)
    j:setBlockMovement(false)
end

local function teclasDe(camara)
    local j = yo()
    esperando = false
    Events.OnPlayerUpdate.Remove(quieto)
    if not j then return end
    esperando = not camara and andando() and not (j:isDead() or j:isAsleep() or j:getVehicle())
    j:setBlockMovement(camara or esperando)
    if camara or esperando then Events.OnPlayerUpdate.Add(quieto) end
end

-- La posición prestada --------------------------------------------------------------------------------------------
-- El juego decide dónde centrar y qué plantas, techos y paredes se ven por la posición del personaje al empezar a dibujar.
-- Está allí solo mientras se dibuja, sin que se le vea, y vuelve antes de que nada más lo mire: ni camina ni puede caerse.

local prestado = nil

--- Devuelve al personaje a su sitio. Se puede llamar siempre.
function Camara.devolver()
    local p = prestado
    if not p then return end
    prestado = nil
    local j = p.j
    j:setX(p.x) j:setY(p.y) j:setZ(p.z)
    j:setNextX(p.nx) j:setNextY(p.ny) j:setLastZ(p.lz)
    j:setCurrent(p.sq)
    j:setAlpha(0, p.alfa) j:setTargetAlpha(0, p.meta)
end

local function prestar(j, sq, x, y, z)
    prestado = {
        j = j, x = j:getX(), y = j:getY(), z = j:getZ(), nx = j:getNextX(), ny = j:getNextY(), lz = j:getLastZ(),
        sq = j:getCurrentSquare(), alfa = j:getAlpha(0), meta = j:getTargetAlpha(0),
    }
    j:setX(x) j:setY(y) j:setZ(z)
    j:setCurrent(sq)
    j:setAlphaAndTarget(0, 0)
end

local function suPlanta(j) return math.floor(prestado and prestado.z or j:getZ()) end

--- La planta que se está mirando.
function Camara.planta()
    local j = yo()
    return vista and vista.z or j and suPlanta(j) or 0
end

--- Dónde está el personaje si ahora no se le ve, o nil.
function Camara.escondido()
    local j = yo()
    return vista and vista.lejos and j and { x = j:getX(), y = j:getY(), z = suPlanta(j) } or nil
end

local function conSuelo(x, y, z)
    local sq = getCell():getGridSquare(x, y, z)
    return sq and sq:getFloor() and sq or nil
end

-- La casilla con suelo más cercana en esa planta, de dentro afuera.
local function apoyo(x, y, z, radio)
    x, y = math.floor(x), math.floor(y)
    local sq = conSuelo(x, y, z)
    for r = 1, sq and 0 or radio do
        for i = -r, r do
            sq = conSuelo(x + i, y - r, z) or conSuelo(x + i, y + r, z) or conSuelo(x - r, y + i, z) or conSuelo(x + r, y + i, z)
            if sq then return sq end
        end
    end
    return sq
end

-- La casilla que manda en lo que se ve: la que se mira o la más cercana con suelo. Solo se busca al cambiar de casilla.
local function mirador(j)
    local v, z = vista, Camara.planta()
    local x, y = math.floor(v.x), math.floor(v.y)
    if v.mx0 ~= x or v.my0 ~= y or v.mz0 ~= z then
        v.mx0, v.my0, v.mz0 = x, y, z
        local sq = apoyo(x, y, z, APOYO)
        if sq then v.apoyo = sq elseif v.apoyo and v.apoyo:getZ() ~= z then v.apoyo = nil end
    end
    return v.apoyo or j:getCurrentSquare()
end

--- Sube (1) o baja (-1) un piso. Falso si ahí no hay nada en la base.
function Camara.cambiarPiso(cuanto)
    local j = yo()
    if not vista or not j then return false end
    local z = Camara.planta() + cuanto
    if z < PISO_MIN or z > PISO_MAX then return false end
    if z == suPlanta(j) then vista.z = nil
    else
        local sq = apoyo(vista.x, vista.y, z, libre and APOYO_LEJOS or APOYO)
        if not sq then return false end
        vista.z = z
        if math.abs(sq:getX() - vista.x) > APOYO or math.abs(sq:getY() - vista.y) > APOYO then Camara.ir(sq:getX(), sq:getY()) end
    end
    LN.Fantasmas.refrescar()
    return true
end

function Camara.nombrePiso(z)
    if z == 0 then return LN.T("Camara_PlantaBaja") end
    return LN.T(z > 0 and "Camara_PisoAlto" or "Camara_Sotano", tostring(math.abs(z)))
end

--- Hace fn(...) como si el personaje estuviera en el piso que se mira: las herramientas de los otros mods marcan en el suyo.
function Camara.enPiso(fn, ...)
    local j = yo()
    if not j or prestado or not vista or not vista.z or vista.z == suPlanta(j) then return fn(...) end
    local z, lz = j:getZ(), j:getLastZ()
    j:setZ(vista.z)
    local ok, a, b, c, d = pcall(fn, ...)
    j:setZ(z) j:setLastZ(lz)
    if not ok then error(a) end
    return a, b, c, d
end

-- El cursor de construcción del juego pone las cosas en la planta del personaje: aquí se le da la que se mira. La casilla
-- se calcula al dibujar, cuando la cámara ya está en su sitio, y vale para el clic.
local quitada, ux, uy = nil, nil, nil
local function enCasilla(que, dibuja, x, y, z, sq)
    local j = yo()
    if vista and vista.z and j and vista.z ~= suPlanta(j) then
        z = vista.z
        if dibuja or not ux then
            local mx, my = getMouseX(), getMouseY()
            ux, uy = math.floor(screenToIsoX(0, mx, my, z)), math.floor(screenToIsoY(0, mx, my, z))
        end
        x, y = ux, uy
        sq = getCell():getGridSquare(x, y, z)
    end
    return quitada(que, dibuja, x, y, z, sq)
end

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
    vista.suelta = true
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

-- Sin zoom el juego no la centra al dibujar, así que también se le dice a ella.
local function colocar(z)
    vista.ox = math.floor(IsoUtils.XToScreen(vista.x, vista.y, z, 0) - IsoCamera.getOffscreenWidth(0) / 2)
    vista.oy = math.floor(IsoUtils.YToScreen(vista.x, vista.y, z, 0) - IsoCamera.getOffscreenHeight(0) / 2) + CENTRO_Y
    IsoCamera.setOffX(vista.ox)
    IsoCamera.setOffY(vista.oy)
end

-- Por qué hay que volver al personaje, o nil.
local function volver(j)
    if j:getVehicle() then return LN.T("Camara_Vehiculo") end
    if j:isDead() or j:isAsleep() then return "" end
    if not opciones.CamaraPeligro or not libre then
        vista.salud = salud(j)
        return nil
    end
    local ahora = salud(j)
    if j:getStats():getNumChasingZombies() > 0 or ahora < vista.salud - DANO then return LN.T("Camara_Peligro") end
    vista.salud = ahora
    return nil
end

local function fotograma()
    local j, ahora = yo(), getTimestampMs()
    if not j then return Camara.cerrar() end
    if ahora >= vista.repaso then
        vista.repaso = ahora + REPASO_MS
        local porque = volver(j)
        if porque then return Camara.cerrar(porque) end
    end
    local pasado = math.min(100, ahora - vista.hora) / 1000
    vista.hora = ahora
    if libre then
        local x, y = teclas()
        if x ~= 0 or y ~= 0 then
            local paso = VELOCIDAD * (opciones.CamaraVelocidad or 100) / 100 * getCore():getZoom(0) * pasado * (isKeyDown(KeybindId.RUN) and CORRER or 1)
            mover(enCasillas(x * paso, y * paso))
        end
        local ax, ay = arrastre()
        if ax ~= 0 or ay ~= 0 then mover(enCasillas(ax, ay)) end
    end
    -- Hasta que se aparta, sigue al personaje.
    if not vista.suelta then vista.x, vista.y = j:getX(), j:getY() end
    if vista.z == suPlanta(j) then vista.z = nil end
    vista.lejos = vista.suelta or vista.z ~= nil
    if not vista.lejos then return end
    local z = vista.z or j:getZ()
    colocar(z)
    local sq = mirador(j)
    if sq then prestar(j, sq, vista.x, vista.y, z) end
end

-- Si algo impide mover la cámara, el personaje no puede quedarse clavado: recupera sus teclas y se dice.
local function comprobar(j)
    if not vista.suelta or not vista.ox then return end
    local z, dx, dy = j:getZ(), IsoCamera.getOffX() - vista.ox, IsoCamera.getOffY() - vista.oy
    local ax = IsoCamera.getOffX() - (IsoUtils.XToScreen(j:getX(), j:getY(), z, 0) - IsoCamera.getOffscreenWidth(0) / 2)
    local ay = IsoCamera.getOffY() - (IsoUtils.YToScreen(j:getX(), j:getY(), z, 0) - IsoCamera.getOffscreenHeight(0) / 2) - CENTRO_Y
    local falta, sobra = dx * dx + dy * dy, ax * ax + ay * ay
    vista.fallos = falta > LEJOS * LEJOS and sobra < falta and (vista.fallos or 0) + 1 or 0
    if vista.fallos < NO_SIGUE then return end
    LN.unaVez("Vista libre", "La camara no obedece: pedido %d %d, queda %d %d", vista.ox, vista.oy, IsoCamera.getOffX(), IsoCamera.getOffY())
    Camara.soltar(false)
    HaloTextHelper.addBadText(j, LN.T("Camara_NoSigue"))
end

-- La barra --------------------------------------------------------------------------------------------------------

-- Una fila para la vista y otra para lo que hace tu personaje. Los botones, desde la derecha: { qué, icono }.
local function filas(b)
    local vista = { icono = "camara", texto = libre and b.texto or LN.T("Camara_Contigo"), botones = { { "salir", "quitar" }, { "centrar", "centrar" }, { "libre", "vistalibre", libre } } }
    local e = LN.Piloto and LN.Piloto.estado
    local z = Camara.planta()
    local piso = { icono = "piso", texto = LN.T("Camara_Solo", Camara.nombrePiso(z)), vivo = true, botones = { { "bajar", "bajar" }, { "subir", "subir" } } }
    if z ~= suPlanta(getSpecificPlayer(0)) then piso.texto = LN.T("Camara_Piso", Camara.nombrePiso(z), Camara.nombrePiso(suPlanta(getSpecificPlayer(0)))) end
    if not e then return { vista, piso } end
    local yo = { icono = "piloto", texto = LN.T("Auto_Titulo", e.texto or ""), vivo = e.que ~= nil, botones = { { "piloto", "automatico", e.encendida } } }
    if e.que then yo.botones[2] = { "saltar", "saltar" } end
    return { vista, piso, yo }
end

local PISO = { subir = 1, bajar = -1 }
local AYUDA = { subir = "Camara_subir", bajar = "Camara_bajar", salir = "Camara_salir", centrar = "Camara_centrar", saltar = "Auto_saltar" }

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
                if o[1] == sobre then aqui = LN.T(AYUDA[sobre] or (sobre == "libre" and "Camara_libre" or "Auto_piloto") .. (b[3] and "_no" or "")) end
                Tema.dibujarIcono(self, o[2], self.width - i * (lado + m), y + m, lado, (o[1] == sobre or o[3]) and C.acento or C.tenue)
            end
            Tema.dibujarIcono(self, f.icono, m, y + m, lado, (n == 1 or f.vivo) and C.acento or C.tenue)
            Tema.texto(self, aqui or f.texto, m * 2 + lado, y + (self.alto - Tema.FH) / 2, self.width - (lado + m) * #f.botones - m, (aqui or f.vivo) and C.texto or C.tenue)
        end
    end
    function Barra:onMouseDown() return true end
    function Barra:onMouseUp(x, y)
        local que = self:botonEn(x, y)
        if PISO[que] then self:piso(PISO[que])
        elseif que == "salir" then Camara.cerrar() elseif que == "centrar" then Camara.centrar()
        elseif que == "libre" then Camara.soltar(not libre)
        elseif que == "piloto" then LN.Piloto.alternar() elseif que == "saltar" then LN.Piloto.saltar() end
        return true
    end
    -- Con algo en la mano, Esc es para soltarlo.
    function Barra:isKeyConsumed(k) return k == Keyboard.KEY_PRIOR or k == Keyboard.KEY_NEXT or k == Keyboard.KEY_ESCAPE and not getCell():getDrag(0) end
    function Barra:onKeyRelease(k)
        if k == Keyboard.KEY_PRIOR then self:piso(1) elseif k == Keyboard.KEY_NEXT then self:piso(-1) elseif self:isKeyConsumed(k) then Camara.cerrar() end
    end
    function Barra:piso(cuanto)
        local j = yo()
        if not Camara.cambiarPiso(cuanto) and j then HaloTextHelper.addBadText(j, LN.T("Camara_SinPiso")) end
    end
    return Barra
end

local function crearBarra()
    local texto = LN.T("Camara_Como", getKeyName(getCore():getKey(KeybindId.FORWARD)), getKeyName(getCore():getKey(KeybindId.LEFT)), getKeyName(getCore():getKey(KeybindId.BACKWARD)), getKeyName(getCore():getKey(KeybindId.RIGHT)))
    local ancho = getTextManager():MeasureStringX(UIFont.Small, texto) + Tema.margen * 5 + (Tema.icono + Tema.margen) * 4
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
    if cargada(x, y) then vista.x, vista.y, vista.suelta = x, y, true end
end

--- Vuelve a mirar al personaje y lo sigue hasta que se aparte la vista.
function Camara.centrar()
    if vista then vista.suelta, vista.z = false, nil end
end

--- Deja mover la cámara (true) o al personaje (false), sin cerrar la barra.
function Camara.soltar(si)
    libre = si
    if not vista then return end
    vista.fallos = 0
    if not si then vista.suelta = false end
    teclasDe(si)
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
        teclasDe(libre)
        Camara.enganchar(true)
    end
    if que.x then
        if not libre then Camara.soltar(true) end
        Camara.ir(que.x, que.y)
    end
    return true
end

--- Vuelve al personaje. porque: texto que se le dice al jugador.
function Camara.cerrar(porque)
    if not vista then return end
    Camara.devolver()
    Camara.enganchar(false)
    local v, j = vista, yo()
    vista = nil
    teclasDe(false)
    v.barra:setVisible(false)
    v.barra:removeFromUIManager()
    if j and porque and porque ~= "" then HaloTextHelper.addBadText(j, porque) end
end

function Camara.alternar()
    if vista then return Camara.cerrar() end
    libre = true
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
local function seguro()
    if vista and not LN.cada("Vista libre", fotograma) then Camara.cerrar() end
end

function Camara.enMarcha() seguro() end
function Camara.siempre()
    Camara.devolver()
    if vista and isGamePaused() then seguro() end
end

-- Nadie más debe ver al personaje fuera de su sitio: lo nuestro va siempre detrás de todos.
local function alFinal(evento, fn)
    evento.Remove(fn)
    evento.Add(fn)
end

local function dibujado()
    Camara.devolver()
    if not vista then return end
    if not LN.cada("Vista libre", comprobar, yo()) then return Camara.cerrar() end
    alFinal(Events.OnTick, Camara.enMarcha)
    alFinal(Events.OnTickEvenPaused, Camara.siempre)
end

--- Los eventos que solo hacen falta con la vista abierta.
function Camara.enganchar(si)
    Events.OnPostRender.Remove(dibujado)
    if quitada then
        Events.OnDoTileBuilding_Keyboard.Remove(enCasilla)
        Events.OnDoTileBuilding_Keyboard.Add(quitada)
        quitada = nil
    end
    if not si then return end
    Events.OnPostRender.Add(dibujado)
    if DoTileBuilding then
        quitada, ux, uy = DoTileBuilding, nil, nil
        Events.OnDoTileBuilding_Keyboard.Remove(quitada)
        Events.OnDoTileBuilding_Keyboard.Add(enCasilla)
    end
end

return Camara
