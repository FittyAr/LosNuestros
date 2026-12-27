-- Conductas ante los zombis: solo datos. De más prudente a más agresiva.
-- El orden es el del ajuste ConductaInicial y el del cambio rápido.
-- Cada una tiene su orden "conducta<id>" en LN.Catalogo, que le da texto e icono.

require "LosNuestros/LN_Nucleo"

local Conductas = {}
LN.Conductas = Conductas

Conductas.LISTA = {
    { id = "pasiva" },   -- Deja a los zombis en paz mientras no los toquen.
    { id = "defender" }, -- Solo a los que vienen por el grupo y ya están cerca.
    { id = "libre" },    -- Como en Last Ones Standing.
}

Conductas.porId = {}
for i, c in ipairs(Conductas.LISTA) do
    c.numero, c.orden = i, "conducta" .. c.id
    Conductas.porId[c.id] = c
end

--- La que sigue en el cambio rápido. Si el grupo está mezclado se empieza por la más prudente.
function Conductas.siguiente(id)
    local c = Conductas.porId[id]
    return Conductas.LISTA[c and c.numero % #Conductas.LISTA + 1 or 1].id
end

return Conductas
