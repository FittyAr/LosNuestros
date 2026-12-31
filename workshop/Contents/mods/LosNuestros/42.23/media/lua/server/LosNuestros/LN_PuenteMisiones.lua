-- Adaptador, parte de las misiones: marcar la zona en el mapa, enviar y grupos guardados (las
-- escuadras de Enhanced). La capa del mapa deriva de la de LOS, que envía a una sola persona.

require "LosNuestros/LN_PuenteSalidas"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CAPA = "lnMision"

local function prepararCapa()
    local capas = los().MapPick.layers
    if capas[CAPA] then return end
    local Capa = LOSMapPick:derive("LN_CapaMision")
    capas[CAPA] = Capa
    function Capa:new(mapa, id, papel)
        local o = LOSMapPick.new(self, mapa, id, papel)
        local p = Puente.pendiente
        o.pendiente = p
        o.who, o.whoFull = p.corto, p.nombres
        if p.hora ~= nil then o.hour = p.hora end
        return o
    end
    -- El botón de LOS lleva fijada su función, y la nuestra no se llamaría nunca.
    function Capa:createChildren()
        LOSMapPick.createChildren(self)
        self.bSend.onclick = Capa.onSend
    end
    function Capa:recount()
        LOSMapPick.recount(self)
        local r = self.rect
        local region = r and Puente.regionEn((r.x1 + r.x2) / 2, (r.y1 + r.y2) / 2)
        if region and region.trato == "guerra" and not self.warn then self.warn = LN.T("Region_Guerra", region.nombre, region.dueno) end
        local hay = r and not self.warn and Puente.avisoZona and Puente.avisoZona(r)
        if hay then self.warn = LN.T("Nota_EnZona", hay) end
    end
    function Capa:onSend()
        if not self.rect then return end
        local r, hora, p = self.rect, self.hour, self.pendiente
        self:closeMap()
        LN.intentar("Zona marcada", p.alMarcar, { x1 = r.x1, y1 = r.y1, x2 = r.x2, y2 = r.y2 }, hora)
    end
end

--- Abre el mapa para marcar una zona. d: { id, corto, nombres, hora, alMarcar(zona, hora) }.
-- id: persona desde la que se mide la distancia. hora false: sin límite.
function Puente.marcarZona(d)
    prepararCapa()
    Puente.pendiente = d
    return los().MapPick.open(d.id, CAPA) ~= false
end

--- Envía a una zona. Devuelve ok; si pide una razón antes de ir, falso.
function Puente.enviarZona(id, zona, hora) return los().Expedition.send(id, zona, hora) == true end

-- Grupos ------------------------------------------------------------------------------

function Puente.grupos()
    local t, porNombre, Q = {}, {}, los().Auto.Squad
    for _, nombre in ipairs(Q.listSquads()) do
        t[#t + 1] = { nombre = nombre, ids = {} }
        porNombre[nombre] = t[#t]
    end
    for _, id in ipairs(Puente.miembros()) do
        local g = porNombre[Q.squadOf(los().Records.get(id)) or ""]
        if g then table.insert(g.ids, id) end
    end
    return t
end

function Puente.fijarGrupo(id, nombre) return los().Auto.Squad.setSquadOf(id, nombre) == true end
function Puente.crearGrupo(nombre) return los().Auto.Squad.createSquad(nombre) == true end

return Puente
