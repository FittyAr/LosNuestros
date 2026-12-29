-- Quién lleva un carro. carros["id"] = { x, y, z, auto }: dónde está o se dejó, y si lo tomó por su cuenta.
-- El carro lleva en su modData la marca lnCarro con el id de su dueño, que se conserva al guardar.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCarros"

local Carros = {}
LN.Carros = Carros

local function lista() return LN.Estado.datos().carros end

function Carros.de(id) return lista()[tostring(id)] end

--- Le aparta el carro libre más cercano; irá por él en cuanto pueda. Devuelve si lo hizo y, si no, la clave del motivo.
function Carros.asignar(id, auto)
    if Carros.de(id) then return true end
    local sitio = LN.Puente.apartarCarro(id, Carros.de)
    if not sitio then return false, "sinCarro" end
    sitio.auto = auto or nil
    lista()[tostring(id)] = sitio
    LN.info("Carro: %s va por el de %d,%d", tostring(id), sitio.x, sitio.y)
    return true
end

--- Lo deja donde esté y ya no vuelve por él.
function Carros.dejar(id)
    if not Carros.de(id) then return false end
    lista()[tostring(id)] = nil
    LN.Puente.soltarCarro(id, true)
    return true
end

--- Al salir a buscar cosas desde la base, si así está puesto.
function Carros.alSalir(id)
    if LN.Config.valor("CarroAlSalir") and LN.Puente.hayCarros() and LN.Puente.integranteEnBase(id) then Carros.asignar(id, true) end
end

--- Quien ya no está en el grupo deja libre el suyo.
function Carros.repasar()
    for id in pairs(LN.copiar(lista())) do
        if not LN.Puente.esNuestro(tonumber(id) or id) then lista()[id] = nil end
    end
end

function Carros.empezar()
    LN.Puente.vigilarCarros({
        de = Carros.de,
        -- El suyo ya no está: alguien se lo llevó.
        perdido = function(id)
            lista()[tostring(id)] = nil
            LN.Puente.decir(id, LN.T("Voz_SinCarro"))
        end,
        -- Vacío y en casa. Lo que tomó por su cuenta queda para el siguiente que salga.
        guardado = function(id)
            local a = Carros.de(id)
            if a and a.auto then Carros.dejar(id) end
        end,
    })
end

return Carros
