-- Único dueño de los datos que se guardan con la partida.
-- La interfaz nunca lee ni escribe aquí: pide una copia por LN.Canal.

require "LosNuestros/LN_Nucleo"

local Estado = {}
LN.Estado = Estado

local ETIQUETA = "LosNuestros"
Estado.ESQUEMA = 3

-- Paso N: lleva los datos del esquema N-1 al N.
Estado.MIGRACIONES = {
    [1] = function(d) d.ajustes = d.ajustes or {} end,
    [2] = function(d)
        d.roles = d.roles or {}           -- [id] = { rol, aplicadas = { categoria = prioridad } }
        d.traiciones = d.traiciones or {} -- horas de juego en las que rompiste una tregua
    end,
    [3] = function(d)
        d.conductas = d.conductas or {}   -- [id] = conducta elegida ante los zombis
        -- La pestaña sustituye al botón de encuentros.
        if d.ajustes.AvisoEncuentro == false then d.ajustes.Pestana = false end
        d.ajustes.AvisoEncuentro = nil
    end,
}

function Estado.datos()
    local d = ModData.getOrCreate(ETIQUETA)
    local desde = d.esquema or 0
    if desde < Estado.ESQUEMA then
        for n = desde + 1, Estado.ESQUEMA do
            Estado.MIGRACIONES[n](d)
            d.esquema = n
        end
        LN.info("Datos de la partida en el esquema %d", Estado.ESQUEMA)
    end
    return d
end

return Estado
