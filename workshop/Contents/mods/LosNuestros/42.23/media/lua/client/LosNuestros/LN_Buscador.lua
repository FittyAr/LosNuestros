-- Índice de los objetos del juego (y de otros mods) para buscarlos por su nombre.
-- Solo lee definiciones: no toca la partida.

require "LosNuestros/LN_Nucleo"

local Buscador = {}
LN.UI = LN.UI or {}
LN.UI.Buscador = Buscador

-- Cosas que existen como objeto pero no se pueden recoger.
local OCULTAS = { Wound = true, ZedDmg = true, Bandage = true, Corpse = true, Hidden = true, MaleBody = true, Furniture = true, Animal = true }
local MAXIMO = 60

local indice, porTipo, acentos = nil, {}, nil
local ultimo, encontrados = nil, nil

--- En minúsculas y sin acentos. Las equivalencias están en los textos: aquí no caben letras con acento.
function Buscador.llano(s)
    if not acentos then
        acentos = {}
        for a, b in string.gmatch(LN.T("Buscador_Acentos"), "(%S+)=(%S+)") do acentos[#acentos + 1] = { a, b } end
    end
    s = string.lower(s)
    for _, par in ipairs(acentos) do s = string.gsub(s, par[1], par[2]) end
    return s
end

local function crear()
    indice, porTipo = {}, {}
    local todos = getScriptManager():getAllItems()
    for i = 0, todos:size() - 1 do
        local it = todos:get(i)
        if not it:getObsolete() and not it:isHidden() and not OCULTAS[tostring(it:getDisplayCategory())] then
            local e = { tipo = it:getFullName(), nombre = it:getDisplayName(), guion = it }
            if e.nombre and e.nombre ~= "" then
                e.llano = Buscador.llano(e.nombre)
                indice[#indice + 1], porTipo[e.tipo] = e, e
            end
        end
    end
    table.sort(indice, function(a, b)
        if a.llano ~= b.llano then return a.llano < b.llano end
        return a.tipo < b.tipo
    end)
end

--- Objetos cuyo nombre contiene todas las palabras. Primero los que empiezan por el texto.
function Buscador.buscar(texto)
    if not indice then crear() end
    local palabras, delante, detras = {}, {}, {}
    texto = Buscador.llano(texto)
    if texto == ultimo then return encontrados end
    for p in string.gmatch(texto, "%S+") do palabras[#palabras + 1] = p end
    if #palabras == 0 then return {} end
    for _, e in ipairs(indice) do
        local si = true
        for _, p in ipairs(palabras) do if not string.find(e.llano, p, 1, true) then si = false break end end
        if si then
            local sitio = string.find(e.llano, texto, 1, true) == 1 and delante or detras
            sitio[#sitio + 1] = e
        end
    end
    for _, e in ipairs(detras) do
        if #delante >= MAXIMO then break end
        delante[#delante + 1] = e
    end
    while #delante > MAXIMO do table.remove(delante) end
    ultimo, encontrados = texto, delante
    return delante
end

--- Nombre e imagen de un objeto por su nombre completo.
function Buscador.objeto(tipo)
    if not indice then crear() end
    local e = porTipo[tipo]
    if not e then return tipo, nil end
    if e.textura == nil then e.textura = e.guion:getNormalTexture() or false end
    return e.nombre, e.textura or nil
end

--- Nombre, imagen e icono de un pedido ("c:comida", "t:Base.Nails").
function Buscador.pedido(clave)
    local c = LN.Categorias.de(clave)
    if c then return LN.T("Categoria_" .. c.id), nil, c.icono end
    local nombre, textura = Buscador.objeto(LN.Categorias.objetoDe(clave))
    return nombre, textura, "objeto"
end

return Buscador
