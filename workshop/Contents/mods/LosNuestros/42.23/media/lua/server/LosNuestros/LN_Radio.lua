-- La radio del grupo: qué le falta a cada uno para oírte, cómo se arregla y la emisora de la base.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteRadio"
require "LosNuestros/LN_PuenteRefugio"

local Radio = {}
LN.Radio = Radio

local CERCA = 40 -- Casillas a las que la base está cargada y se puede mirar.
-- Lo que se arregla con un botón. Los demás estados solo se explican.
local ARREGLO = { sin = "dar", sinPila = "pila", poca = "pila", apagada = "encender", otroCanal = "canal" }

local function datos() return LN.Estado.datos().radio end
local function emisora() return datos().emisora end

--- Cada diez minutos del juego: mira la emisora y mantiene las radios que ya llevan.
function Radio.repasar(jugador)
    if jugador and LN.Puente.hayBase() and LN.Puente.enBase(jugador, CERCA) then
        local e = LN.Puente.buscarEmisora()
        if e ~= nil then datos().emisora = e or nil end
    end
    if not LN.Config.valor("RadioSola") then return end
    for _, id in ipairs(LN.Puente.miembros()) do
        if LN.Puente.radioSinPila(id) then LN.Puente.pilaDeRadio(id) else LN.Puente.encenderRadio(id) end
    end
end

--- Para la interfaz: { mia, emisora, gente = { con problemas }, oyen, total, mando }.
function Radio.ver(jugador)
    if not LN.Puente.tiene("radios") then return nil end
    local mia, e = LN.Puente.miRadio(jugador), emisora()
    local t = { mia = mia, gente = {}, oyen = 0, total = 0, mando = LN.Puente.mandoKnox(jugador, mia) }
    t.emisora = { hay = e ~= nil, lista = e and e.lista or false, nexo = LN.Config.valor("EmisoraNexo") and e ~= nil and e.lista and e.alcance >= 5000 or false, corriente = e and e.corriente or false, base = LN.Puente.hayBase() }
    for _, id in ipairs(LN.Puente.miembros()) do
        local estado, r = LN.Puente.estadoRadio(id, jugador, mia)
        t.total = t.total + 1
        if estado == "bien" or estado == "emisora" then t.oyen = t.oyen + 1
        else
            if estado == "poca" then t.oyen = t.oyen + 1 end
            local arreglo = ARREGLO[estado]
            if arreglo ~= "canal" and not LN.Puente.alLado(id, jugador) then arreglo = nil end
            t.gente[#t.gente + 1] = { id = id, nombre = LN.Puente.nombre(id), estado = estado, pila = r and r.pila and math.floor(r.pila * 100 + 0.5) or nil, arreglo = arreglo }
        end
    end
    return t
end

--- El canal de la base, para elegirlo en cualquier radio: { canal, nombre }. canal es nil si aún no hay; nil entero, sin
-- base ni canal.
function Radio.canalBase()
    if not LN.Puente.tiene("radios") then return nil end
    local canal = LN.Puente.canalGrupo() or emisora() and emisora().canal
    if not canal and not LN.Puente.hayBase() then return nil end
    local nombre = LN.Puente.nombreGrupo()
    return { canal = canal, nombre = nombre and LN.T("Canal_BaseDe", nombre) or LN.T("Canal_Base") }
end

local HACER = {
    pila = function(id, jugador) return LN.Puente.pilaDeRadio(id, jugador) end,
    encender = function(id) return LN.Puente.encenderRadio(id) end,
    canal = function(_, jugador) return LN.Puente.ponerCanal(jugador) end,
    emisora = function(_, jugador)
        local si = LN.Puente.encenderEmisora()
        if si then Radio.repasar(jugador) end
        return si
    end,
    mando = function(_, jugador) return LN.Puente.abrirMando(jugador) end,
}

--- Un botón de la sección. Devuelve si pudo y el texto que lo explica.
function Radio.hacer(que, id, jugador)
    local f = HACER[que]
    if not f or not LN.Puente.tiene("radios") then return false, LN.T("Motivo_noDisponible") end
    if (que == "pila" or que == "encender") and not LN.Puente.alLado(id, jugador) then return false, LN.T("Radio_Acercate") end
    local si = f(id, jugador) == true
    return si, LN.T("Radio_" .. que .. (si and "_si" or "_no"))
end

function Radio.empezar()
    LN.Puente.volverAMirar("emisora")
    LN.Puente.vigilarRadio(emisora)
end

return Radio
