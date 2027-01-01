-- Frontera entre la interfaz y la lógica (patrón Comando).
-- La interfaz pide por nombre y con datos simples; la lógica valida, ejecuta y
-- devuelve una copia. Con multijugador, solo cambiaría este archivo.

require "LosNuestros/LN_Nucleo"

local Canal = {}
LN.Canal = Canal

local servicios, lecturas = {}, {}
Canal.cambios = 0 -- Sube con cada pedido que puede cambiar algo: lo recordado para una página deja de valer.

local function simple(v)
    local t = type(v)
    if t == "table" then
        for k, x in pairs(v) do
            if not (simple(k) and simple(x)) then return false end
        end
        return true
    end
    return t == "nil" or t == "string" or t == "number" or t == "boolean"
end
Canal.esSimple = simple

--- Registra quién atiende un pedido. fn(datos, jugador) -> datos simples.
-- lectura: la interfaz lo pide continuamente; si falla, se espacia (ver LN.cada).
function Canal.atender(nombre, fn, lectura)
    servicios[nombre], lecturas[nombre] = fn, lectura == true
end

--- Envía un pedido y devuelve la respuesta, o nil si no se pudo atender.
function Canal.pedir(nombre, datos)
    local fn = servicios[nombre]
    if not fn then return nil end
    if not simple(datos) then
        LN.unaVez("canal" .. nombre, "Pedido %s con datos que no son simples", nombre)
        return nil
    end
    if not lecturas[nombre] then Canal.cambios = Canal.cambios + 1 end
    local proteger = lecturas[nombre] and LN.cada or LN.intentar
    local ok, r = proteger("Pedido " .. nombre, fn, LN.copiar(datos) or {}, getSpecificPlayer(0))
    if not ok then return nil end
    return LN.copiar(r)
end

return Canal
