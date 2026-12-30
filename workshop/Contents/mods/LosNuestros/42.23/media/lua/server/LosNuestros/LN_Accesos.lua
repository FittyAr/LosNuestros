-- A qué contenedores de la base no llegan y por qué. Se dice una vez en voz alta y queda en «Qué falta en la base»
-- hasta que se arregla. Tras varios fallos, nadie vuelve a intentarlo durante unas horas.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteAccesos"
require "LosNuestros/LN_PuentePedidos"

local Accesos = {}
LN.Accesos = Accesos

local OLVIDO = 6    -- Horas que dura un fallo sin causa visible, y hasta que se repite en voz alta.
local VECES = 2     -- Fallos sin causa visible hasta que cuenta: uno solo puede ser un zombi de paso.
local INSISTEN = 3  -- Fallos, sean de quien sean, hasta que se deja descansar el sitio.
local MAXIMO = 4    -- Líneas en la lista.
local REPETIR = 60000 -- Milisegundos hasta volver a buscar la causa de un mismo sitio: recorrerlo es caro.

local fallos, dicho = {}, {}

local function hora() return getGameTime():getWorldAgeHours() end
local function activo() return LN.Config.valor("AvisarAcceso") end
local function descanso() return LN.Config.valor("DescansoAcceso") end

--- Horas que quedan hasta que vuelvan a intentarlo, o 0.
local function espera(f) return math.max(0, (f.hasta or 0) - hora()) end

local function soltar(f)
    f.hasta = nil
    LN.Puente.apartar(f.x, f.y, f.z, false)
end

local function olvidar(k)
    soltar(fallos[k])
    fallos[k] = nil
end

local function diagnosticar(f, npc, sq)
    local causa, puerta = LN.Puente.porQueNoLlega(npc, sq)
    local en = puerta or sq
    f.causa, f.lugar = causa, { x = en:getX(), y = en:getY(), z = en:getZ(), nombre = f.nombre }
end

local function cuenta(f) return f.causa ~= "camino" or f.n >= VECES end

local function apuntar(id, npc, sq, nombre)
    local horas = descanso()
    if not activo() and horas == 0 then return end
    local k = sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
    local f = fallos[k] or { x = sq:getX(), y = sq:getY(), z = sq:getZ(), n = 0, clave = k }
    fallos[k] = f
    f.nombre, f.n, f.hora, f.quien = nombre, f.n + 1, hora(), id
    local ahora = getTimestampMs()
    if not f.causa or ahora >= (f.otra or 0) then
        f.otra = ahora + REPETIR
        diagnosticar(f, npc, sq)
        LN.info("Accesos: %s no llega a %s en %s: %s", tostring(id), nombre, k, f.causa)
    end
    if horas > 0 and f.n >= INSISTEN and espera(f) == 0 then
        f.hasta = hora() + horas
        LN.Puente.apartar(f.x, f.y, f.z, true)
        LN.info("Accesos: %s descansa %d horas", k, horas)
    end
    if activo() and cuenta(f) and hora() - (dicho[k] or -OLVIDO) >= OLVIDO then
        dicho[k] = hora()
        LN.Puente.decirDe(id, LN.T("Acceso_Frase", nombre, LN.T("Acceso_" .. f.causa)))
    end
end

--- Cada diez minutos del juego: quita lo que ya se arregló y deja probar otra vez lo que ya descansó.
function Accesos.repasar()
    for k, f in pairs(fallos) do
        local npc, sq = LN.Puente.cuerpoDe(f.quien), LN.Puente.casillaEn(f.x, f.y, f.z)
        if f.hasta and (espera(f) == 0 or descanso() == 0) then
            soltar(f)
            f.hora = hora()
        end
        if not activo() and descanso() == 0 or f.causa == "camino" and not f.hasta and hora() - f.hora >= OLVIDO then olvidar(k)
        elseif f.causa ~= "camino" and npc and sq then
            diagnosticar(f, npc, sq)
            if f.causa == "camino" then olvidar(k) end
        end
    end
end

--- Que lo intenten todo otra vez, sin esperar.
function Accesos.reintentar()
    for _, f in pairs(fallos) do
        soltar(f)
        f.n = math.min(f.n, INSISTEN - 1)
    end
end

--- Los que nadie puede abrir porque algo los tapa, sin esperar a que alguien lo intente. Una vez por hora. Devuelve un
-- paso como los de Puente.recorrerCajas, o nil si no hay nada que mirar.
function Accesos.mirador(todas)
    if not activo() or not LN.Puente.tiene("accesos") then return nil end
    for _, id in ipairs(LN.Puente.miembros()) do
        local npc = LN.Puente.cuerpoDe(id)
        if npc then
            return LN.Puente.buscarTapados(npc, todas, function(sq, nombre)
                local x, y, z = sq:getX(), sq:getY(), sq:getZ()
                local k = x .. "," .. y .. "," .. z
                fallos[k] = fallos[k] or { x = x, y = y, z = z, n = 1, clave = k, nombre = nombre, hora = hora(), quien = id, causa = "tapado", lugar = { x = x, y = y, z = z, nombre = nombre } }
            end)
        end
    end
    return nil
end

--- { { nombre, causa, espera, lugar } }, los más recientes primero.
function Accesos.ver()
    local t = {}
    if not activo() then return t end
    for _, f in pairs(fallos) do
        if cuenta(f) then
            f.espera = f.hasta and math.ceil(espera(f)) or nil
            t[#t + 1] = f
        end
    end
    table.sort(t, function(a, b)
        if a.hora ~= b.hora then return a.hora > b.hora end
        return a.clave < b.clave
    end)
    for i = #t, MAXIMO + 1, -1 do t[i] = nil end
    return t
end

function Accesos.empezar()
    fallos, dicho = {}, {}
    LN.Puente.olvidarApartados()
    LN.Puente.vigilarAccesos(apuntar)
end

return Accesos
