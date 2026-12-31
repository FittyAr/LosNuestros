-- Qué rol se le dio a cada uno. Se guarda con la partida en LN.Estado.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Roles"
require "LosNuestros/LN_PuenteRoles"
require "LosNuestros/LN_Conducta"

local Comunidad = {}
LN.Comunidad = Comunidad

local function roles() return LN.Estado.datos().roles end

-- El rol es una plantilla: escribe en la tabla de Enhanced y no guarda copia. Se nota por ella si sigue
-- valiendo: sin nada fijado, reparte Enhanced ("ayudante"); con otra cosa delante, es a gusto del jugador ("propio").
function Comunidad.rolDe(id)
    local r = roles()[tostring(id)]
    if not r or not LN.Puente.tiene("roles") then return r and r.rol or nil end
    local rol, fijadas = LN.Roles.porId[r.rol], LN.Puente.fijadas(id)
    if not fijadas then return "ayudante" end
    if not rol or rol.id == "ayudante" then return "propio" end
    for cat, v in pairs(rol.prioridades) do
        if v == 1 and fijadas[cat] ~= 1 and LN.Puente.puedeCategoria(id, cat) then return "propio" end
    end
    return rol.id
end

--- Da un rol. aProposito: lo eligió el jugador; si no, se respeta a quien ya tiene algo fijado.
function Comunidad.asignar(id, idRol, aProposito)
    local rol = LN.Roles.porId[idRol]
    if not rol or not LN.Puente.tiene("roles") then return false end
    if (aProposito or not LN.Puente.fijadas(id)) and not LN.Puente.aplicarRol(id, rol) then return false end
    roles()[tostring(id)] = { rol = idRol }
    LN.info("Rol de %s: %s%s", tostring(id), idRol, aProposito and "" or " (automatico)")
    return true
end

--- Reparte un rol a quien no lo tiene y olvida a quien ya no está en el grupo.
function Comunidad.repasar()
    local ocupados, estan, faltan = {}, {}, {}
    for _, id in ipairs(LN.Puente.miembros()) do
        estan[tostring(id)] = true
        local r = roles()[tostring(id)]
        local rol = r and r.rol
        if rol then ocupados[rol] = (ocupados[rol] or 0) + 1 else faltan[#faltan + 1] = id end
    end
    LN.Conducta.limpiar(estan)
    if not LN.Puente.tiene("roles") then return end
    local fuera = {}
    for clave in pairs(roles()) do if not estan[clave] then fuera[#fuera + 1] = clave end end
    for _, clave in ipairs(fuera) do roles()[clave] = nil end
    -- Un rol fija todas las tareas. Con el reparto equilibrado sobra: ya tiene en cuenta a quien llega.
    if not LN.Config.valor("RolAutomatico") or LN.Config.valor("RepartoEquilibrado") then return end
    for _, id in ipairs(faltan) do
        local c = LN.Puente.capacidades(id)
        if c then
            local rol = LN.Roles.elegir(c, ocupados)
            if Comunidad.asignar(id, rol, false) then
                ocupados[rol] = (ocupados[rol] or 0) + 1
                -- Aparte: un fallo al mostrarlo no debe dejar a los demás sin rol.
                LN.intentar("Anunciar rol", LN.Puente.anunciar, "gente", LN.T("Rol_Nuevo", LN.Puente.nombre(id), LN.T("Orden_rol" .. rol)), nil, { va = "pagina", pagina = "ordenes/rol", ids = { id } })
            end
        end
    end
end

function Comunidad.empezar()
    Comunidad.repasar()
    LN.Puente.alUnirse(Comunidad.repasar)
end

return Comunidad
