-- La lista de búsqueda del grupo: qué traer y cuánto. Quien sale con ella pasa a LN.Salidas.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"

local Busqueda = {}
LN.Busqueda = Busqueda

local MAXIMO, CANTIDAD_MAXIMA = 20, 999

function Busqueda.lista() return LN.Estado.datos().busqueda.lista end

local function posicion(clave)
    for i, p in ipairs(Busqueda.lista()) do if p.clave == clave then return i end end
    return nil
end

--- Añade, cambia la cantidad (0: todo lo que puedan) o, con cantidad nil, quita un renglón.
function Busqueda.poner(clave, cantidad)
    if not LN.Categorias.valida(clave) then return false end
    local lista, i = Busqueda.lista(), posicion(clave)
    if cantidad == nil then
        if i then table.remove(lista, i) end
        return i ~= nil
    end
    if type(cantidad) ~= "number" or cantidad ~= math.floor(cantidad) or cantidad < 0 or cantidad > CANTIDAD_MAXIMA then return false end
    if i then
        lista[i].cantidad = cantidad
        return true
    end
    local objeto = LN.Categorias.objetoDe(clave)
    if #lista >= MAXIMO or (objeto and not LN.Puente.existeObjeto(objeto)) then return false end
    lista[#lista + 1] = { clave = clave, cantidad = cantidad }
    return true
end

function Busqueda.vaciar()
    LN.Estado.datos().busqueda.lista = {}
    return true
end

--- Prepara la salida que se llevará la lista actual.
function Busqueda.preparar()
    local claves = {}
    for _, p in ipairs(Busqueda.lista()) do claves[#claves + 1] = p.clave end
    LN.Puente.reabrirLugares(claves)
    return LN.Salidas.nueva("lista", Busqueda.lista())
end

--- Lo que muestra la página de búsqueda.
function Busqueda.ver()
    local t = { lista = LN.copiar(Busqueda.lista()), salidas = {}, informes = LN.copiar(LN.Salidas.informes()) }
    for _, p in ipairs(t.lista) do
        local objeto = LN.Categorias.objetoDe(p.clave)
        local f = objeto and LN.Puente.frecuencia(objeto) or 1
        p.rareza = f < 0.05 and "rarisimo" or f < 0.25 and "raro" or nil
    end
    for _, s in ipairs(LN.Salidas.abiertas()) do t.salidas[#t.salidas + 1] = LN.Salidas.ver(s) end
    return t
end

return Busqueda
