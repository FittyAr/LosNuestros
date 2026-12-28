-- Cómo se comporta cada integrante ante los zombis. Se guarda con la partida en LN.Estado.
-- Vale para quien te sigue o te espera cerca; quien trabaja o vigila lejos actúa por su cuenta.
-- No cambia nada frente a personas armadas: para eso están las órdenes de combate.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Conductas"
require "LosNuestros/LN_PuenteCombate"
require "LosNuestros/LN_Refugio"

local Conducta = {}
LN.Conducta = Conducta

local ENCIMA = 2.5  -- Casillas a las que cualquiera se defiende. La misma distancia que usa LOS.
local LLEGANDO = 3.5 -- Quien viene a por el grupo y ya está aquí: no se le da la espalda, ni siendo pasiva.
local TOCANDO = 1.5 -- El zombi ya alcanza a su víctima.
local CONTIGO = 30
local ACOMPANA = { follow = true, wait = true }

local function guardadas() return LN.Estado.datos().conductas end

function Conducta.de(id)
    return guardadas()[tostring(id)] or LN.Conductas.LISTA[LN.Config.valor("ConductaInicial")].id
end

function Conducta.fijar(id, conducta)
    if not LN.Conductas.porId[conducta] then return false end
    guardadas()[tostring(id)] = conducta
    return true
end

--- Olvida a quien ya no está en el grupo. estan: { [id] = true } con el id como texto.
function Conducta.limpiar(estan)
    local fuera = {}
    for clave in pairs(guardadas()) do if not estan[clave] then fuera[#fuera + 1] = clave end end
    for _, clave in ipairs(fuera) do guardadas()[clave] = nil end
end

--- La de todos, "mixta" si no coinciden o nil si no hay nadie. Cuentan quienes pueden recibir
-- la orden: si no, alguien incomunicado dejaría el cambio rápido atascado en la primera.
function Conducta.delGrupo(jugador)
    local alcanza, resto = {}, {}
    for _, id in ipairs(LN.Puente.miembros()) do
        table.insert(LN.Puente.contacto(id, jugador) and alcanza or resto, id)
    end
    local comun = nil
    for _, id in ipairs(#alcanza > 0 and alcanza or resto) do
        local c = Conducta.de(id)
        if comun and comun ~= c then return "mixta" end
        comun = c
    end
    return comun
end

--- Si se ocupa de este zombi. z: { distancia, contraGrupo, aVictima, aTi, senalado }.
function Conducta.ataca(conducta, z, radio)
    if conducta == "libre" or z.senalado or z.distancia <= ENCIMA then return true end
    if not z.contraGrupo then return false end
    if z.aVictima <= TOCANDO then return true end
    return math.min(z.distancia, z.aTi) <= (conducta == "defender" and radio or LLEGANDO)
end

--- Lo consulta el adaptador cada vez que alguien del grupo piensa.
-- quien: { orden, distancia }. Devuelve nil si actúa por su cuenta; si no, su conducta y si evita disparar.
function Conducta.activa(id, quien)
    if LN.Refugio.esta(id) then return "pasiva", true end -- A cubierto nadie busca pelea.
    if not ACOMPANA[quien.orden] or quien.distancia > CONTIGO then return nil end
    local c = Conducta.de(id)
    if c == "libre" then return nil end
    return c, c == "pasiva" or LN.Config.valor("DefensaCallada")
end

function Conducta.empezar()
    LN.Puente.vigilarConducta(Conducta.activa, function(conducta, z)
        return Conducta.ataca(conducta, z, LN.Config.valor("DistanciaDefensa"))
    end)
end

return Conducta
