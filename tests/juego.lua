-- Simulación mínima del juego, LOS y Enhanced para probar el mod con Lua 5.1.

local J = { reloj = 1000, eventos = {}, activos = {}, versiones = {}, guardado = {}, registro = {}, llamadas = {}, tamano = { 1920, 1080 } }

function J.lista(t)
    return { size = function() return #t end, get = function(_, i) return t[i + 1] end, contains = function(_, v)
        for _, x in ipairs(t) do if x == v then return true end end
        return false
    end }
end

local impresion = print
function print(s) J.registro[#J.registro + 1] = tostring(s) end
J.imprimir = impresion

Events = setmetatable({}, { __index = function(t, k)
    local l = {}
    local e = { Add = function(f) l[#l + 1] = f end, Remove = function(f)
        for i = #l, 1, -1 do if l[i] == f then table.remove(l, i) end end
    end }
    J.eventos[k] = l
    rawset(t, k, e)
    return e
end })
function J.emitir(nombre, ...)
    local copia = {}
    for _, f in ipairs(J.eventos[nombre] or {}) do copia[#copia + 1] = f end
    for _, f in ipairs(copia) do f(...) end
end

function getTextOrNull(k, ...)
    local t = J.textos[k]
    if not t then return nil end
    local a = { ... }
    return (string.gsub(t, "%%(%d)", function(n) return tostring(a[tonumber(n)]) end))
end
function getText(k, ...)
    local t = getTextOrNull(k, ...)
    if not t then J.faltan[k] = true end
    return t or k
end
J.faltan = {}
function getTimestampMs() return J.reloj end
function getActivatedMods() return J.lista(J.activos) end
function getModInfoByID(id) return J.versiones[id] and { getModVersion = function() return J.versiones[id] end } or nil end
function isClient() return J.mp == true end
function isServer() return false end
function isCtrlKeyDown() return J.ctrl == true end
function getMouseX() return J.mx or 0 end
function getMouseY() return J.my or 0 end
function getTexture(r) return { ruta = r } end
ModData = { getOrCreate = function(k) J.guardado[k] = J.guardado[k] or {} return J.guardado[k] end }
SandboxVars = { LosNuestros = {} }
UIFont = { Small = 1, Medium = 2 }
Keyboard = { KEY_F7 = 65 }
CharacterStat = { HUNGER = "h", THIRST = "s", FATIGUE = "c" }
IsoUtils = { DistanceTo = function(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end }
local nucleo = { getVersion = function() return J.version or "42.23.0 abc" end, getScreenWidth = function() return J.tamano[1] end, getScreenHeight = function() return J.tamano[2] end }
function getCore() return nucleo end
local letras = { getFontHeight = function(_, f) return f == 2 and 24 or 18 end, MeasureStringX = function(_, _, s) return #s * 8 end }
function getTextManager() return letras end
J.jugador = { getX = function() return 0 end, getY = function() return 0 end, isDead = function() return J.muerto == true end, isAsleep = function() return false end }
function getSpecificPlayer() return J.jugador end

-- LOS y Enhanced -----------------------------------------------------------------

local function anota(...) J.llamadas[#J.llamadas + 1] = { ... } end

function J.persona(id, nombre, x, datos)
    local rec = { id = id, forename = nombre, surname = "Perez", role = "companion", x = x, y = 0, z = 0, order = { kind = "follow" }, trade = datos.trade }
    for k, v in pairs(datos.rec or {}) do rec[k] = v end
    LastOnesStanding.fichas[id] = rec
    table.insert(LastOnesStanding.grupo, id)
    if datos.lejos then return rec end
    LastOnesStanding.Bodies.byId[id] = {
        isDead = function() return false end, getX = function() return x end, getY = function() return 0 end,
        getStats = function() return { get = function(_, k) return ({ h = 0.2, s = 0.1, c = 0.5 })[k] end } end,
        getBodyDamage = function() return { getBodyParts = function() return J.lista({ {
            bleeding = function() return datos.sangra == true end, bandaged = function() return false end, bitten = function() return false end,
            isCut = function() return false end, scratched = function() return false end, isDeepWounded = function() return false end,
        } }) end } end,
    }
    return rec
end

function J.mods()
    J.activos = { "NeatUI_Framework", "LastOnesStanding1993", "LastOnesStandingEnhancedAddon" }
    J.versiones = { NeatUI_Framework = "1.0.12", LastOnesStanding1993 = "1.0", LastOnesStandingEnhancedAddon = "1.13.0" }
    local L = { VERSION = "1.5", fichas = {}, grupo = {}, radios = {}, base = true, almacen = true }
    LastOnesStanding = L
    L.T = function(s) return s .. " [t]" end
    L.hp = function() return 0.8 end
    L.say = function(_, s) anota("say", s) end
    L.Bodies = { byId = {} }
    L.Brain = { state = {} }
    L.Records = { get = function(id) return L.fichas[id] end }
    L.Background = { tradeOf = function(r) return r.trade end }
    L.OrderKinds = { doing = function() return "Doing" end }
    L.StateNames = { of = function(s) return s == "raro" and "being odd" or nil end }
    L.Ages = { canDo = function(r, k) return not (r.menor and k ~= "follow") end }
    L.Orders = {
        playerFaction = function() return { members = L.grupo } end,
        of = function(r) return r.order or { kind = "follow" } end,
        cantTake = function(k)
            if ({ follow = 1, wait = 1, keep = 1, patrol = 1, house = 1, explore = 1, area = 1, distract = 1, scavenge = 1 })[k] then return nil end
            if not L.base then return "No base", "base" end
            if not L.almacen then return "No storage", "storage at the base" end
        end,
        give = function(id, k, hora, callado)
            anota("give", id, k, hora, callado)
            if L.niega == id then return false, "No way." end
            L.fichas[id].order = { kind = k }
            return true
        end,
        houseHere = function() return L.edificio end,
        status = function(id) anota("status", id) return true end,
        defaultBack = function() return nil end, backAtFor = function(h) return h end,
    }
    L.Radio = {
        order = function(_, id, k, hora) anota("radio", id, k, hora) L.fichas[id].order = { kind = k } end,
        hear = function(_, id, s) anota("hear", id, s) end,
        radioToGive = function() return L.sobra end, giveRadio = function(_, id) anota("giveRadio", id) end,
    }
    L.Commands = { give = function(_, k, _, solo) anota("grito", k, solo) return 1, 0 end }
    L.Leisure = { giveBreak = function(id) anota("break", id) end }
    L.MapPick = { can = function() return L.mapa ~= false end, open = function(id) anota("mapa", id) end }
    L.DistractMenu = { open = function(id) anota("distraer", id) end }
    L.CraftMenu = { open = function(id, r) anota("fabricar", id, r) end }
    L.Share = { open = function(id) anota("share", id) end }
    L.Keys = { talkButton = function() return true end, commands = function() return 37 end }
    L.Auto = {
        VERSION = "1.13.0",
        canContact = function(_, id)
            if L.fichas[id].lost then return false, nil, "no answer" end
            local d = math.abs(L.fichas[id].x)
            if d <= 15 then return true, "voice" end
            if L.radios[id] == true then return true, "radio" end
            return false, nil, L.radios[id] or "no working radio on them"
        end,
        hasBase = function() return L.base end, baseAnchor = function() return { x = 50, y = 60, z = 0 } end,
        sendAllToBase = function(_, ids) anota("base", #ids) return true end,
    }
    J.llamadas = {}
    return L
end

-- Interfaz -------------------------------------------------------------------------

local Base = { Type = "ISUIElement" }
Base.__index = Base
ISUIElement = Base
function Base:derive(t)
    local o = setmetatable({ Type = t }, self)
    self.__index = self
    return o
end
function Base:new(x, y, w, h)
    local o = setmetatable({ x = x, y = y, width = w, height = h, visible = true }, self)
    self.__index = self
    return o
end
function Base:initialise() self.children = {} end
function Base:instantiate() if not self.java then self.java = true if self.createChildren then self:createChildren() end end end
function Base:addChild(c)
    self:instantiate()
    c:instantiate()
    c.parent = self
    table.insert(self.children, c)
end
function Base:removeChild(c) for i = #self.children, 1, -1 do if self.children[i] == c then table.remove(self.children, i) end end end
function Base:addToUIManager() self:instantiate() J.ventanas[#J.ventanas + 1] = self end
function Base:removeFromUIManager() end
J.ventanas = {}
for _, k in ipairs({ "X", "Y", "Width", "Height" }) do
    local c = string.lower(k)
    Base["set" .. k] = function(self, v) assert(type(v) == "number" and v == v, "medida no valida: " .. k) self[c] = v end
    Base["get" .. k] = function(self) return self[c] end
end
function Base:getRight() return self.x + self.width end
function Base:getAbsoluteX() return self.x + (self.parent and self.parent:getAbsoluteX() or 0) end
function Base:getAbsoluteY() return self.y + (self.parent and self.parent:getAbsoluteY() or 0) end
function Base:setVisible(v) self.visible = v end
function Base:getIsVisible() return self.visible end
Base.isReallyVisible = Base.getIsVisible
function Base:bringToTop() end
function Base:setAlwaysOnTop() end
local function traza(...) if J.trazo then J.trazo(...) end end
function Base:setStencilRect(x, y, w, h)
    J.recortes = (J.recortes or 0) + 1
    traza("recorta", self:getAbsoluteX() + (x or 0), self:getAbsoluteY() + (y or 0), w or self.width, h or self.height)
end
function Base:clearStencilRect() J.recortes = J.recortes - 1 traza("suelta") end
function Base:isMouseOver()
    local x, y = getMouseX() - self:getAbsoluteX(), getMouseY() - self:getAbsoluteY()
    return x >= 0 and y >= 0 and x < self.width and y < self.height
end
J.pintado = {}
local function numeros(...) for i = 1, select("#", ...) do assert(type((select(i, ...))) == "number", "dibujo con un valor que no es numero") end end
function Base:drawText(s, x, y, r, g, b, a) numeros(x, y, r, g, b, a) J.pintado[#J.pintado + 1] = s traza("texto", self:getAbsoluteX() + x, self:getAbsoluteY() + y, 0, 0, r, g, b, a, s) end
function Base:drawTextCentre(s, x, ...) self:drawText(s, x - #s * 4, ...) end
function Base:drawRect(x, y, w, h, a, r, g, b) numeros(x, y, w, h, a, r, g, b) traza("caja", self:getAbsoluteX() + x, self:getAbsoluteY() + y, w, h, r, g, b, a) end
function Base:drawTextureScaled(t, x, y, w, h, a, r, g, b)
    assert(t, "textura nula")
    numeros(x, y, w, h, a, r, g, b)
    traza("imagen", self:getAbsoluteX() + x, self:getAbsoluteY() + y, w, h, r, g, b, a, t.ruta or "")
end
NinePatchTexture = { getSharedTexture = function() return { render = function(_, x, y, w, h, r, g, b, a) numeros(x, y, w, h, r, g, b, a) traza("nueve", x, y, w, h, r, g, b, a) end } end }

ISPanel = Base:derive("ISPanel")
ISCollapsableWindow = ISPanel:derive("ISCollapsableWindow")
function ISCollapsableWindow:new(x, y, w, h)
    local o = Base.new(self, x, y, w, h)
    o.resizeimage = {}
    return o
end
function ISCollapsableWindow:createChildren() end
function ISCollapsableWindow:titleBarHeight() return 19 end
function ISCollapsableWindow:resizeWidgetHeight() return 14 end
ISButton = Base:derive("ISButton")
NI_SquareButton = ISButton:derive("NI_SquareButton")
function NI_SquareButton:new(x, y, s) return Base.new(self, x, y, s, s) end
ISModalRichText = { new = function(_, x, y, w, h, texto) J.modal = texto return Base.new(Base, x, y, w, h) end }
ISLayoutManager = { RegisterWindow = function() end }
NeatTool = { truncateText = function(s, w) assert(type(s) == "string") return #s * 8 <= w and s or string.sub(s, 1, math.max(0, math.floor(w / 8))) end }
UIManager = { getMillisSinceLastRender = function() return 33 end }
PZAPI = { ModOptions = { create = function() return {
    addDescription = function() end,
    addKeyBind = function(_, _, _, k) return { getValue = function() return k end } end,
} end } }

-- Lista propia si NeatUI no está instalado (GitHub Actions).
function J.listaSimple()
    NIVirtualScrollView = Base:derive("NIVirtualScrollView")
    local V = NIVirtualScrollView
    function V:new(...) local o = Base.new(self, ...) o.itemPool, o.dataSource, o.poolSize = {}, {}, 0 return o end
    function V:setPoolSize(n) self.poolSize = n if self.crear then self:setOnCreateItem(self.crear) end end
    function V:setConfig(h, p) self.itemHeight, self.padding = h, p end
    function V:setOnCreateItem(f)
        self.crear = f
        for _, i in ipairs(self.itemPool) do self:removeChild(i) end
        self.itemPool = {}
        for i = 1, self.poolSize do
            local e = f(i)
            e:initialise()
            e:setVisible(false)
            self:addChild(e)
            self.itemPool[i] = e
        end
    end
    function V:setOnUpdateItem(f) self.poner = f end
    function V:setDataSource(d)
        self.dataSource = d
        for i, e in ipairs(self.itemPool) do
            e:setVisible(d[i] ~= nil)
            if d[i] then self.poner(e, d[i]) e:setY(self.padding + (i - 1) * (self.itemHeight + self.padding)) end
        end
    end
    function V:prerender() self:setStencilRect() end
    function V:render() self:clearStencilRect() end
end

function J.pintar(e)
    if not e.visible then return end
    if e.prerender then e:prerender() end
    for _, c in ipairs(e.children or {}) do J.pintar(c) end
    if e.render then e:render() end
end

return J
