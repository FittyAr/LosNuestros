-- Clic derecho en la rocola o en una recreativa: tu personaje va hasta ella y la usa.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasOcio"
require "LosNuestros/LN_Menu"

local Menu = {}
LN.UI.MenuOcio = Menu

local function hacer(d) LN.UI.FilasOcio.usar(d.m, d.accion, d.disco) end

local function mueble(objetos)
    local vista = {}
    for _, o in ipairs(objetos) do
        local sq = o:getSquare()
        local k = sq and sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
        if k and not vista[k] then
            vista[k] = true
            local m = LN.Canal.pedir("muebleocio", { x = sq:getX(), y = sq:getY(), z = sq:getZ() })
            if m then return m end
        end
    end
    return nil
end

local function deRocola(menu, m)
    local Filas = LN.UI.FilasOcio
    local sub = LN.UI.Menu.sub(menu, "rocola", LN.T("Ocio_Rocola", tostring(m.nivel)) .. ": " .. Filas.estado(m))
    local function opcion(de, icono, texto, accion, disco) return LN.UI.Menu.opcion(de, icono, texto, { m = m, accion = accion, disco = disco }, hacer) end
    opcion(sub, m.encendida and "callar" or "ocio", LN.T(m.encendida and "Ocio_Apagar" or "Ocio_Encender"), "alternar")
    if #m.discos > 0 then opcion(sub, "saltar", LN.T("Ocio_Siguiente"), "siguiente") end
    opcion(sub, "volumen", LN.T("Ocio_Volumen_" .. m.volumen), "volumen")
    if #m.nuevos > 0 then opcion(sub, "mas", LN.T("Ocio_Poner", tostring(#m.nuevos)), "poner") end
    if #m.discos == 0 then return end
    local otro = LN.UI.Menu.sub(sub, "menos", LN.T("Ocio_Sacar"))
    for _, d in ipairs(m.discos) do opcion(otro, "disco", d.titulo, "sacar", d.id) end
end

function Menu.llenar(jugador, menu, objetos, prueba)
    if prueba or jugador ~= 0 or not objetos[1] then return end
    local m = mueble(objetos)
    if not m then return end
    if m.tipo == "rocola" then return deRocola(menu, m) end
    local o = LN.UI.Menu.opcion(menu, "maquina", LN.T("Ocio_JugarA", LN.T("Ocio_Juego_" .. m.juego), LN.UI.FilasOcio.record(m)), { m = m, accion = "jugar" }, hacer)
    o.notAvailable = not (m.luz and m.libre)
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del ocio", Menu.llenar, ...) end)

return Menu
