-- Adaptador, parte del muro de la base: lo traza y le pone puertas. Lo construye LOS (Walls), que lo lleva todo.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function muro() return LastOnesStanding.Walls end

local LADO = 60 -- Lo que admite LOS si no dice otra cosa.

--- { trazado, propio, activo, parado, hecho, total, gente }. Sin trazar uno propio, sigue el borde de la base.
function Puente.muro()
    if not Puente.tiene("muro") then return nil end
    local w = muro().get()
    local t = { activo = w ~= nil and w.on == true, propio = w ~= nil and w.own ~= nil and #w.own > 0, trazado = muro().box() ~= nil }
    if t.activo then
        local r = muro().report()
        t.parado, t.hecho, t.total, t.gente = r.paused, r.done, r.total, #r.people
    end
    return t
end

--- que: "empezar", "parar" o "seguir".
function Puente.llevarMuro(que)
    local m = Puente.muro()
    if not m or not m.trazado then return false end
    if que == "empezar" then muro().setOn(true)
    elseif not m.activo then return false
    else muro().setPaused(que == "parar") end
    return true
end

--- Por qué ese rectángulo no vale, o nil.
function Puente.malaZona(d)
    local ancho, alto, tope = math.abs(d.x2 - d.x) + 1, math.abs(d.y2 - d.y) + 1, LastOnesStanding.Storage.BASE_MAX or LADO
    return (ancho < 2 or alto < 2) and "zonaChica" or (ancho > tope or alto > tope) and "zonaGrande" or nil
end

--- Traza el rectángulo entre dos esquinas; con sumar, lo une al que había. Con solo, dice si se puede.
function Puente.trazarMuro(d, solo)
    if not Puente.tiene("muro") then return { ok = false, motivo = "noDisponible" } end
    local mal = Puente.malaZona(d)
    if mal then return { ok = false, motivo = mal } end
    if not solo and not muro().setLine(d.x, d.y, d.x2, d.y2, d.sumar == true) then return { ok = false, motivo = "muchasZonas" } end
    return { ok = true }
end

--- Cambia de tamaño el rectángulo d.n del trazado y conserva los demás y las puertas que sigan en él.
function Puente.cambiarMuro(d, solo)
    local w = Puente.tiene("muro") and muro().get()
    local zonas = w and LN.copiar(w.own or Puente.zonasBase())
    if not zonas or not zonas[d.n] then return { ok = false, motivo = "noDisponible" } end
    local mal = Puente.malaZona(d)
    if mal then return { ok = false, motivo = mal } end
    if solo then return { ok = true } end
    local puertas = LN.copiar(w.gates or {})
    zonas[d.n] = { x1 = d.x, y1 = d.y, x2 = d.x2, y2 = d.y2 }
    for i, z in ipairs(zonas) do muro().setLine(z.x1, z.y1, z.x2, z.y2, i > 1) end
    local _, tramos = muro().segments()
    for clave in pairs(puertas) do if tramos[clave] then muro().get().gates[clave] = true end end
    return { ok = true }
end

--- Pone o quita una puerta en el tramo que toca esa casilla.
function Puente.puertaMuro(d, solo)
    if not Puente.tiene("muro") then return { ok = false, motivo = "noDisponible" } end
    local _, tramos = muro().segments()
    local hay = false
    for _, k in ipairs({ { d.x, d.y, true }, { d.x, d.y + 1, true }, { d.x, d.y, false }, { d.x + 1, d.y, false } }) do
        local clave = muro().keyOf(k[1], k[2], k[3])
        if tramos[clave] then
            hay = true
            if not solo and muro().toggleGate(clave) == true then return { ok = true } end
        end
    end
    return { ok = hay and solo == true, motivo = not hay and "sinMuro" or not solo and "puertaSitio" or nil }
end

--- Lo trazado, para enseñarlo: { zonas = { { x1, y1, x2, y2 } }, puntos = casillas con puerta }.
function Puente.trazoMuro()
    local t = { zonas = {}, puntos = {} }
    local w = Puente.tiene("muro") and muro().get()
    if not w then return t end
    t.zonas = w.own and LN.copiar(w.own) or Puente.zonasBase() or {}
    local _, tramos = muro().segments()
    for clave in pairs(w.gates or {}) do
        local s = tramos[clave]
        if s then
            t.puntos[#t.puntos + 1] = { x = s.ix, y = s.iy, z = 0 }
            t.puntos[#t.puntos + 1] = { x = s.ix + (s.north and 1 or 0), y = s.iy + (s.north and 0 or 1), z = 0 }
        end
    end
    return t
end

-- Cómo va un tramo según LOS. Lo demás (hecho, casa o sin cargar) no se enseña.
local PENDIENTE = { todo = "espera", going = "enMarcha", blocked = "fallo" }

--- Lo que falta del muro trazado, pieza a pieza: { { que, lado, x, y, z, estado } }. Una puerta ocupa dos tramos y sale una vez.
function Puente.tramosPendientes()
    local t, w = {}, Puente.tiene("muro") and Puente.tiene("tramos") and muro().get()
    if not w or not (w.on or w.own and #w.own > 0) then return t end
    local ahora = getTimestampMs()
    for _, s in ipairs((muro().segments())) do
        local puerta = muro().gateOf(s.key)
        local estado = (not puerta or puerta == s.key) and PENDIENTE[muro().stateOf(s, w, ahora)]
        if estado then t[#t + 1] = { que = puerta and (muro().GATE and muro().GATE.key or "LogGate") or w.kind or "LogWall", lado = s.north and 2 or 1, x = s.x, y = s.y, z = 0, estado = estado } end
    end
    return t
end
