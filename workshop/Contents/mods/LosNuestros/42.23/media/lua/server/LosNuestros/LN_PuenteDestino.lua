-- Adaptador, parte de elegir a dónde conduce tu personaje: la ventana con la que LOS pregunta a un compañero dónde llevarte,
-- con su ruta dibujada, pero para ti.

require "LosNuestros/LN_PuenteConductor"
require "LosNuestros/LN_Red"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CAPA = "lnConducir"
local LEJOS = 300 -- Como en LN_PuenteTrayecto.
local CERCA = 25 -- Un clic a menos de esto de un camino es ese camino.

--- El camino junto a ese punto, o el mismo punto si no hay ninguno cerca o ya se ve que es calle.
function Puente.alCamino(x, y)
    local sq = getCell():getGridSquare(x, y, 0)
    if sq and los().Roads.isStreet(sq) then return { x = x, y = y } end
    local p = sq and Puente.calleCerca(x, y) or Puente.enCarretera(x, y)
    if p and IsoUtils.DistanceTo(p.x, p.y, x, y) <= CERCA then return { x = p.x, y = p.y } end
    return { x = x, y = y }
end

-- La ruta que se enseña: de lejos, por la red de carreteras, que sale al momento.
local RED_MS = 6
local function pedirRuta(capa, c)
    local x, y = capa.car:getX(), capa.car:getY()
    capa.job, capa.red, capa.way = nil, nil, nil
    if IsoUtils.DistanceTo(x, y, c.x, c.y) > LEJOS then capa.red = LN.Red.plan(x, y, c.x, c.y, Puente.celdasCaras and Puente.celdasCaras())
    else capa.job = los().Roads.plan(x, y, c.x + 0.5, c.y + 0.5, { own = capa.car }) end
end

local function buscarRuta(capa)
    local b = capa.red
    if not LN.Red.paso(b, RED_MS) then return end
    capa.red = nil
    if b.puntos then capa.way = { points = b.puntos, length = b.largo, openCells = math.floor(b.sinMarcar / los().Roads.CELL) }
    else capa.job = los().Roads.plan(capa.car:getX(), capa.car:getY(), capa.spot.x + 0.5, capa.spot.y + 0.5, { own = capa.car }) end
end

local function prepararCapa()
    local capas = los().MapPick.layers
    if capas[CAPA] then return true end
    if not LOSDrivePick then return false end
    local Capa = LOSDrivePick:derive("LN_CapaConducir")
    capas[CAPA] = Capa
    function Capa:new(mapa, id, papel)
        local p = Puente.destinoPendiente
        los().DriveMenu.car = p.coche
        local o = LOSDrivePick.new(self, mapa, id, papel)
        o.pendiente, o.who, o.whoFull = p, LN.T("Conductor_Quien"), p.nombre
        return o
    end
    -- El botón de LOS lleva fijada su función.
    function Capa:createChildren()
        LOSDrivePick.createChildren(self)
        self.bGo.onclick = Capa.onGo
    end
    function Capa:onMouseUp(x, y)
        local antes = self.spot
        LOSDrivePick.onMouseUp(self, x, y)
        local s = self.spot
        if s ~= antes then self.motivo, self.red = nil, nil end
        if not s or s == antes or self.warn or not self.car then return true end
        LN.intentar("Destino en el mapa", function()
            local c = Puente.alCamino(s.x, s.y)
            self.spot = c
            pedirRuta(self, c)
            local motivo = self.pendiente.impide(c.x, c.y)
            if motivo then
                self.motivo = LN.T("Motivo_" .. motivo)
                self.warn = self.motivo
                self.bGo:setEnable(false)
            end
        end)
        return true
    end
    function Capa:prerender()
        if self.red and not self.spot then self.red = nil end -- Lo quitó con clic derecho.
        if self.red then LN.cada("Ruta en el mapa", buscarRuta, self) end
        local buscaba = self.job ~= nil
        LOSDrivePick.prerender(self)
        -- Al acabar de buscar, LOS escribe su aviso encima.
        if self.motivo then self.warn = self.motivo
        elseif buscaba and not self.job and not self.way then self.warn = LN.T("Conductor_SinRuta") end
        if not self.way or self.way == self.mirada then return end
        self.mirada = self.way
        local hay = not self.warn and Puente.avisoRuta and Puente.avisoRuta(self.way.points)
        if hay then self.warn = LN.T("Nota_EnRuta", hay) end
    end
    function Capa:onGo()
        if not self.spot or not self.car then return end
        local a = { x = self.spot.x, y = self.spot.y }
        self:closeMap()
        LN.intentar("Destino elegido", self.pendiente.alElegir, a)
    end
    return true
end

--- ¿Hay un mapa donde elegir?
function Puente.hayMapa() return Puente.tiene("destino") and los().MapPick.can() == true end

--- Abre el mapa para elegir a dónde. alElegir({ x, y }).
function Puente.elegirDestino(cocheId, jugador, alElegir)
    local v = Puente.buscarCoche(function(c) return c:getId() == cocheId end)
    if not v or not Puente.hayMapa() or not prepararCapa() then return false end
    local d = jugador:getDescriptor()
    Puente.destinoPendiente = {
        coche = v, alElegir = alElegir, nombre = d and d:getForename() .. " " .. d:getSurname() or LN.T("Viajes_Tu"),
        impide = function(x, y) return Puente.impideConducir(cocheId, jugador, x, y) end,
    }
    return los().MapPick.open(Puente.YO, CAPA) ~= false
end

return Puente
