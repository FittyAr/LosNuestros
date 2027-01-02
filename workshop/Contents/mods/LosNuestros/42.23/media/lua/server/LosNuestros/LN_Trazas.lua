-- Lo que ya se ha decidido y se enseña sobre el escenario: obras y muro sin terminar, y los sitios puestos.
-- Lo dibuja LN_Fantasmas. Un tipo de sitio nuevo es una palabra en TIPOS.

require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Obras"
require "LosNuestros/LN_PuenteMuro"
require "LosNuestros/LN_Mudanza"

local Trazas = {}
LN.Trazas = Trazas

local TIPOS = { "guardia", "aparcar", "servir", "quema", "refugio" }

--- { piezas = { { que, lado, x, y, z, estado, id, hecho } }, sitios = { { cual, nombre, x, y, z, dir } } }.
-- piezas: lo que se verá construido; estado: "espera", "enMarcha" o "fallo"; hecho: de 0 a 1, solo en las obras.
function Trazas.ver()
    local t = { piezas = {}, sitios = {} }
    if LN.Config.valor("FantasmasObras") then
        t.piezas = LN.Puente.tramosPendientes()
        for _, o in ipairs(LN.Obras.trazas()) do t.piezas[#t.piezas + 1] = o end
    end
    local m = LN.Mudanza.trazas()
    if m then for _, p in ipairs(m.piezas) do t.piezas[#t.piezas + 1] = p end end -- Sin ellas no se sabe dónde va cada caja.
    if LN.Config.valor("SitiosEscenario") == 3 then return t end
    local puestos = LN.Lugares.guardia()
    for _, cual in ipairs(TIPOS) do
        for i, p in ipairs(LN.Lugares.sitios(cual)) do
            t.sitios[#t.sitios + 1] = { cual = cual, nombre = cual == "guardia" and puestos[i].nombre or LN.T("Lugar_Uno_" .. cual, tostring(i)), x = p.x, y = p.y, z = p.z or 0, dir = p.dir }
        end
    end
    for i, p in ipairs(m and m.aparcar or {}) do t.sitios[#t.sitios + 1] = { cual = "aparcar", nombre = LN.T("Lugar_Uno_aparcar", tostring(i)), x = p.x, y = p.y, z = p.z } end
    if m and m.punto then t.sitios[#t.sitios + 1] = { cual = "descarga", nombre = LN.T("Marcar_descarga"), x = m.punto.x, y = m.punto.y, z = m.punto.z or 0 } end
    for _, v in ipairs(LN.Vehiculos.taller()) do t.sitios[#t.sitios + 1] = { cual = "taller", nombre = LN.T("Vehiculo_Taller", v.nombre), x = v.x, y = v.y, z = 0 } end
    return t
end

return Trazas
