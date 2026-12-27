-- Comparación de versiones "1.13.0", "3.8" o "1.0.12-t3".

require "LosNuestros/LN_Nucleo"

local Version = {}
LN.Version = Version

function Version.partes(texto)
    local t = {}
    -- Lo que sigue a un guion ("-t3", "-beta") no cuenta como número.
    local base = string.match(tostring(texto or ""), "^[^%-]*")
    for n in string.gmatch(base, "%d+") do t[#t + 1] = tonumber(n) end
    return t
end

--- -1 si a < b, 0 si son iguales, 1 si a > b; nil si alguna no tiene números.
function Version.comparar(a, b)
    local x, y = Version.partes(a), Version.partes(b)
    if #x == 0 or #y == 0 then return nil end
    for i = 1, math.max(#x, #y) do
        local p, q = x[i] or 0, y[i] or 0
        if p ~= q then return p < q and -1 or 1 end
    end
    return 0
end

return Version
