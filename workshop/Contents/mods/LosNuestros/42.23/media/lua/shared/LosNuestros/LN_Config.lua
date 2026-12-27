-- Ajustes del mod. El valor sale, por orden, de: lo cambiado durante la partida,
-- las opciones de sandbox y el valor por defecto de esta tabla.
-- sandbox-options.txt debe declarar lo mismo; tests/run.py lo comprueba.

require "LosNuestros/LN_Nucleo"
require "LosNuestros/LN_Estado"

local Config = {}
LN.Config = Config

Config.LISTA = {
    { id = "ExigirContacto", tipo = "boolean", defecto = true, icono = "radio", grupo = "Ordenes" },
    { id = "UnaVoz", tipo = "boolean", defecto = true, icono = "voz", grupo = "Ordenes" },
    { id = "HoraRegreso", tipo = "enum", opciones = 6, defecto = 1, icono = "hora", grupo = "Ordenes" },
    { id = "RolAutomatico", tipo = "boolean", defecto = true, icono = "rol", grupo = "Ordenes" },
    { id = "DuracionTregua", tipo = "integer", min = 30, max = 300, paso = 15, defecto = 90, icono = "hora", grupo = "Encuentros" },
    { id = "Traiciones", tipo = "boolean", defecto = true, icono = "traicion", grupo = "Encuentros" },
    { id = "MostrarPosibilidades", tipo = "boolean", defecto = true, icono = "posibilidad", grupo = "Encuentros" },
    { id = "AvisoEncuentro", tipo = "boolean", defecto = true, icono = "encuentro", grupo = "Encuentros" },
    { id = "OcultarRuedas", tipo = "boolean", defecto = false, icono = "rueda", grupo = "Interfaz" },
    { id = "BotonPantalla", tipo = "boolean", defecto = true, icono = "integrantes", grupo = "Interfaz" },
    { id = "Opacidad", tipo = "integer", min = 40, max = 100, paso = 5, defecto = 90, icono = "opacidad", grupo = "Interfaz" },
    { id = "Refresco", tipo = "integer", min = 1, max = 10, paso = 1, defecto = 2, icono = "refresco", grupo = "Interfaz" },
    { id = "AvisarDependencias", tipo = "boolean", defecto = true, icono = "aviso", grupo = "Interfaz" },
}

Config.porId = {}
for _, d in ipairs(Config.LISTA) do Config.porId[d.id] = d end

-- Valor de HoraRegreso -> hora que entiende LOS. nil: la de LOS. false: sin límite.
local HORAS = { [2] = false, [3] = 18, [4] = 19, [5] = 20, [6] = 21 }

local function valido(d, v)
    if d.tipo == "boolean" then return type(v) == "boolean" end
    if type(v) ~= "number" or v ~= math.floor(v) then return false end
    if d.tipo == "enum" then return v >= 1 and v <= d.opciones end
    return v >= d.min and v <= d.max
end

function Config.valor(id)
    local d = Config.porId[id]
    if not d then error("ajuste desconocido: " .. tostring(id)) end
    local v = LN.Estado.datos().ajustes[id]
    if v ~= nil and valido(d, v) then return v end
    v = SandboxVars and SandboxVars.LosNuestros and SandboxVars.LosNuestros[id]
    if v ~= nil and valido(d, v) then return v end
    return d.defecto
end

--- Cambia un ajuste en esta partida. Devuelve false si el valor no es válido.
function Config.fijar(id, valor)
    local d = Config.porId[id]
    if not d or not valido(d, valor) then return false end
    LN.Estado.datos().ajustes[id] = valor
    LN.info("Ajuste %s = %s", id, tostring(valor))
    return true
end

--- Vuelve a los valores elegidos en el sandbox.
function Config.restablecer()
    LN.Estado.datos().ajustes = {}
    LN.info("Ajustes restablecidos")
    return true
end

function Config.todos()
    local t = {}
    for _, d in ipairs(Config.LISTA) do t[d.id] = Config.valor(d.id) end
    return t
end

function Config.horaRegreso()
    return HORAS[Config.valor("HoraRegreso")]
end

return Config
