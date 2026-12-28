-- Quién tiene cada rol. Se guarda con la partida en LN.Estado.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Roles"
require "LosNuestros/LN_PuenteRoles"
require "LosNuestros/LN_Conducta"

local Comunidad = {}
LN.Comunidad = Comunidad

local function roles() return LN.Estado.datos().roles end

function Comunidad.rolDe(id)
    local r = roles()[tostring(id)]
    return r and r.rol or nil
end

--- Da un rol. aProposito: lo eligió el jugador.
function Comunidad.asignar(id, idRol, aProposito)
    local rol = LN.Roles.porId[idRol]
    if not rol or not LN.Puente.tiene("roles") then return false end
    local clave = tostring(id)
    local antes = roles()[clave]
    local puestas = LN.Puente.aplicarRol(id, rol, antes and antes.aplicadas or {}, aProposito)
    roles()[clave] = { rol = idRol, aplicadas = puestas }
    LN.info("Rol de %s: %s%s", clave, idRol, aProposito and "" or " (automatico)")
    return true
end

--- Pone o quita un tipo de trabajo como lo primero que hace. Al cambiar de rol se empieza de nuevo.
function Comunidad.centrar(id, categorias, si)
    if not LN.Puente.tiene("roles") then return false end
    local r = roles()[tostring(id)] or { aplicadas = {} }
    roles()[tostring(id)] = r
    local n = 0
    for _, cat in ipairs(categorias) do
        local valor = 1
        if not si then
            local rol = LN.Roles.porId[r.rol]
            valor = rol and LN.Roles.prioridad(rol, cat) or nil
            if valor == 1 then valor = LN.Roles.RESTO end
        end
        if LN.Puente.ponerPrioridad(id, cat, valor) then r.aplicadas[cat], n = valor, n + 1 end
    end
    return n > 0
end

--- Reparte un rol a quien no lo tiene y olvida a quien ya no está en el grupo.
function Comunidad.repasar()
    local ocupados, estan, faltan = {}, {}, {}
    for _, id in ipairs(LN.Puente.miembros()) do
        estan[tostring(id)] = true
        local rol = Comunidad.rolDe(id)
        if rol then ocupados[rol] = (ocupados[rol] or 0) + 1 else faltan[#faltan + 1] = id end
    end
    LN.Conducta.limpiar(estan)
    if not LN.Puente.tiene("roles") then return end
    local fuera = {}
    for clave in pairs(roles()) do if not estan[clave] then fuera[#fuera + 1] = clave end end
    for _, clave in ipairs(fuera) do
        LN.Puente.aplicarRol(tonumber(clave) or clave, nil, roles()[clave].aplicadas, false)
        roles()[clave] = nil
    end
    if not LN.Config.valor("RolAutomatico") then return end
    for _, id in ipairs(faltan) do
        local c = LN.Puente.capacidades(id)
        if c then
            local rol = LN.Roles.elegir(c, ocupados)
            if Comunidad.asignar(id, rol, false) then
                ocupados[rol] = (ocupados[rol] or 0) + 1
                -- Aparte: un fallo al mostrarlo no debe dejar a los demás sin rol.
                LN.intentar("Anunciar rol", LN.Puente.anunciar, LN.T("Rol_Nuevo", LN.Puente.nombre(id), LN.T("Orden_rol" .. rol)))
            end
        end
    end
end

function Comunidad.empezar()
    Comunidad.repasar()
    LN.Puente.alUnirse(Comunidad.repasar)
end

return Comunidad
