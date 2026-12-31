-- Comprueba los mods de los que dependemos. Solo se exige una versión mínima:
-- una más nueva que la probada funciona y se indica en Ajustes.

require "LosNuestros/LN_Nucleo"
require "LosNuestros/LN_Version"

local Dep = {}
LN.Dependencias = Dep

Dep.JUEGO_PROBADO = "42.23"

-- apagado: variable que el mod pone a true cuando se desactiva solo. Enhanced lo hace si LOS cambia de versión y él aún no.
-- taller vacio: viene en este mismo articulo. global: variable Lua con la versión real, cuando el mod.info no la refleja.
Dep.LISTA = {
    { id = "NeatUI_Framework", taller = "3508537032", nombre = "NeatUI Framework", minimo = "1.0.12", probado = "1.0.13", obligatorio = true },
    { id = "LastOnesStanding1993", taller = "3830310103", nombre = "Last Ones Standing", minimo = "1.5", probado = "1.5", obligatorio = true,
      global = { "LastOnesStanding", "VERSION" } },
    { id = "LastOnesStandingEnhancedAddon", taller = "3861069662", nombre = "Last Ones Standing: Enhanced", minimo = "1.13.0", probado = "1.13.0", obligatorio = true,
      global = { "LastOnesStanding", "Auto", "VERSION" }, apagado = { "LastOnesStanding", "Auto", "BASE_UPDATE_DISABLED" } },
    { id = "UnifiedCarts", taller = "3841311674", nombre = "Unified Carts", minimo = "0.87.1", probado = "0.87.1", obligatorio = true },
    { id = "LosNuestrosCarros", taller = "", nombre = "Los Nuestros: carros", minimo = "1.0.0", probado = "1.0.0", obligatorio = true },
    { id = "KnoxDominion", taller = "3861883568", nombre = "Knox Dominion", minimo = "3.8", probado = "3.8", obligatorio = false },
    { id = "RiotAftermath", taller = "3861471562", nombre = "Aftermath", minimo = "1.33.0", probado = "1.37.0", obligatorio = false },
}

Dep.CONFLICTOS = {
    { id = "Bandits2", taller = "3268487204", nombre = "Bandits" },
}

local function activo(id)
    local mods = getActivatedMods()
    return mods ~= nil and mods:contains(id) == true
end

local function leer(ruta)
    local v = _G
    for _, k in ipairs(ruta) do v = type(v) == "table" and v[k] or nil end
    return v
end

local function versionDe(d)
    local real = d.global and leer(d.global)
    if real then return tostring(real) end
    local info = getModInfoByID(d.id)
    local v = info and info:getModVersion()
    return v and v ~= "" and tostring(v) or nil
end

--- Lista de { id, nombre, taller, obligatorio, version, minimo, estado, grave }.
-- estado: ok, nueva, antigua, apagado, falta, ausente (opcional), desconocida, conflicto.
function Dep.revisar()
    local lista, grave = {}, false
    for _, d in ipairs(Dep.LISTA) do
        local r = { id = d.id, nombre = d.nombre, taller = d.taller, obligatorio = d.obligatorio, minimo = d.minimo }
        if not activo(d.id) then
            r.estado = d.obligatorio and "falta" or "ausente"
        else
            local ok, v = LN.intentar("Leer la version de " .. d.id, versionDe, d)
            r.version = ok and v or nil
            local contraMinimo = LN.Version.comparar(r.version, d.minimo)
            if not contraMinimo then r.estado = "desconocida"
            elseif contraMinimo < 0 then r.estado = "antigua"
            elseif d.apagado and leer(d.apagado) == true then r.estado = "apagado"
            elseif LN.Version.comparar(r.version, d.probado) > 0 then r.estado = "nueva"
            else r.estado = "ok" end
        end
        r.grave = r.estado == "falta" or r.estado == "antigua" or r.estado == "apagado"
        grave = grave or r.grave
        lista[#lista + 1] = r
    end
    for _, d in ipairs(Dep.CONFLICTOS) do
        if activo(d.id) then
            lista[#lista + 1] = { id = d.id, nombre = d.nombre, taller = d.taller, estado = "conflicto", grave = true }
            grave = true
        end
    end
    return lista, grave
end

--- "ok" o "nueva", según la versión del juego frente a la probada.
function Dep.juego()
    local v = tostring(getCore():getVersion() or "")
    local p = LN.Version.partes(v)
    local corta = p[1] and (p[1] .. "." .. (p[2] or 0)) or ""
    local c = LN.Version.comparar(corta, Dep.JUEGO_PROBADO)
    return { version = v, estado = (c and c > 0) and "nueva" or "ok" }
end

function Dep.registrar(lista)
    for _, r in ipairs(lista) do
        local texto = string.format("%s: %s (instalada %s, minima %s)", r.nombre, r.estado, r.version or "-", r.minimo or "-")
        if r.grave then LN.error("%s", texto) elseif r.estado == "nueva" or r.estado == "desconocida" then LN.aviso("%s", texto) else LN.info("%s", texto) end
    end
end

return Dep
