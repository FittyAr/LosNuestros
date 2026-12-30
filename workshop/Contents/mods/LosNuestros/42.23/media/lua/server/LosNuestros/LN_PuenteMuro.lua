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

--- Traza el rectángulo entre dos esquinas; con sumar, lo une al que había. Con solo, dice si se puede.
function Puente.trazarMuro(d, solo)
    if not Puente.tiene("muro") then return { ok = false, motivo = "noDisponible" } end
    local ancho, alto, tope = math.abs(d.x2 - d.x) + 1, math.abs(d.y2 - d.y) + 1, LastOnesStanding.Storage.BASE_MAX or LADO
    if ancho < 2 or alto < 2 then return { ok = false, motivo = "zonaChica" } end
    if ancho > tope or alto > tope then return { ok = false, motivo = "zonaGrande" } end
    if not solo and not muro().setLine(d.x, d.y, d.x2, d.y2, d.sumar == true) then return { ok = false, motivo = "muchasZonas" } end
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
    for _, s in ipairs((muro().segments())) do
        if w.gates and w.gates[s.key] then
            t.puntos[#t.puntos + 1] = { x = s.ix, y = s.iy, z = 0 }
            t.puntos[#t.puntos + 1] = { x = s.ix + (s.north and 1 or 0), y = s.iy + (s.north and 0 or 1), z = 0 }
        end
    end
    return t
end
