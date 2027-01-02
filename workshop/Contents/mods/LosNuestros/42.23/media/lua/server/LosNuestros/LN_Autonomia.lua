-- Tu personaje se ocupa de sí mismo y de la base mientras tú la gestionas. Aquí se decide qué toca; LN_PuenteYo lo pone en
-- marcha con las acciones del juego. Lo que tú le mandes va siempre primero: solo actúa con la cola de acciones vacía.
-- Una tarea nueva es una entrada en TAREAS, su texto Auto_<id> y, si se puede apagar, su ajuste.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteYo"
require "LosNuestros/LN_Ocio"
require "LosNuestros/LN_Taller"

local Autonomia = {}
LN.Autonomia = Autonomia

local NUNCA, SIEMPRE = 1, 3             -- AutonomiaCuando: nunca, con la vista libre o también si no tocas nada.
local RESPIRO_MS, NADA_MS, FALLO_MS = 2000, 60000, 180000
local TUYO_MS = 3000                    -- Lo que espera tras algo que le mandaste.
local SUSTO_MS = 15000                  -- Lo que espera tras un peligro.
local SALTO_MS = 600000                 -- Lo que descansa la tarea que mandas saltar.
local ACOSTARSE_MS = 10000
local IDAS = 4                          -- Viajes seguidos por una misma tarea.
local DANO = 1
local NECESIDAD, GRAVE = 0.25, 0.75
local SUENO, MUCHO_SUENO = 0.6, 0.8
local AGUANTE, REPUESTO = 0.5, 0.95
local GENERADOR, SUCIO, ABURRIDO = 50, 6, 20

local Yo = LN.Puente.Yo
local tarea, descansos, cuenta, seguir = nil, {}, nil, nil
local libreDesde, espera, vida, idas = 0, nil, nil, 0

local function valor(id) return LN.Config.valor(id) end
local function stat(j, cual) return j:getStats():get(CharacterStat[cual]) end

local function esDeNoche()
    local h = getGameTime():getHour()
    return h >= 21 or h < 5
end

local function conSueno(j)
    local s = stat(j, "FATIGUE")
    return (s >= MUCHO_SUENO or s >= SUENO and esDeNoche()) and Yo.puedeDormir(j) and Yo.hayCama()
end

local function aburrido(j) return stat(j, "BOREDOM") >= ABURRIDO or stat(j, "UNHAPPINESS") >= ABURRIDO end

-- De lo más urgente a lo que puede esperar.
--   quiere(j): si hace falta; se pregunta a menudo, así que no busca nada. hacer(j): lo pone en marcha, como en LN_PuenteYo.
--   mide(j): algo que cambia si salió bien. sigue(j): si continúa sin acciones en la cola. encadena: sus acciones traen otras.
--   corta(j): lo que hay que parar además de la cola si se deja a medias.
--   avisa: cuenta atrás antes de empezar. urge: hace dejar lo que está a medias en las que llevan larga.
local TAREAS = {
    { id = "curar", ajuste = "AutonomiaCuidarse", quiere = function(j) return Yo.heridas(j) > 0 end, hacer = Yo.curar, mide = Yo.heridas, urge = true },
    { id = "beber", ajuste = "AutonomiaCuidarse", quiere = function(j) return stat(j, "THIRST") >= NECESIDAD end, hacer = Yo.beber, mide = function(j) return stat(j, "THIRST") end, urge = true },
    { id = "comer", ajuste = "AutonomiaCuidarse", quiere = function(j) return stat(j, "HUNGER") >= NECESIDAD end, hacer = Yo.comer, mide = function(j) return stat(j, "HUNGER") end, urge = true },
    { id = "descansar", ajuste = "AutonomiaCuidarse", quiere = function(j) return stat(j, "ENDURANCE") < AGUANTE end, hacer = Yo.descansar, encadena = true,
        sigue = function(j) return j:isSittingOnFurniture() and stat(j, "ENDURANCE") < REPUESTO end },
    { id = "dormir", ajuste = "AutonomiaDormir", quiere = conSueno, hacer = Yo.dormir, encadena = true, avisa = ACOSTARSE_MS, urge = true },
    { id = "guardar", quiere = Yo.porGuardar, hacer = Yo.guardar },
    { id = "botellas", ajuste = "AutonomiaBotellas", hacer = Yo.botellas },
    { id = "pilas", ajuste = "AutonomiaPilas", hacer = Yo.pilas },
    { id = "generador", ajuste = "AutonomiaGenerador", hacer = function(j) return Yo.generador(j, GENERADOR) end },
    { id = "asearse", ajuste = "AutonomiaAseo", quiere = function(j) return Yo.suciedad(j) >= SUCIO end, hacer = Yo.asearse, mide = Yo.suciedad },
    { id = "ordenar", ajuste = "AutonomiaOrden", hacer = Yo.ordenar },
    { id = "mecanica", ajuste = "AutonomiaMecanica", quiere = LN.Taller.toca, hacer = LN.Taller.porSuCuenta, sigue = LN.Taller.enFaena, corta = LN.Taller.parar, larga = true, encadena = true },
    { id = "ocio", ajuste = "AutonomiaOcio", quiere = aburrido, hacer = function(j) return LN.Ocio.entretener(j) end },
    { id = "videos", ajuste = "AutonomiaVideos", quiere = function(j) return not Yo.viendo(j) end, sigue = Yo.viendo, acaba = Yo.sacarVideo, hacer = function(j)
        local puesto, otra = Yo.video(j, aburrido(j) and LN.Ocio.meGusta or nil)
        return puesto or Yo.sacarVideo(j), otra
    end },
    { id = "leer", ajuste = "AutonomiaLeer", quiere = Yo.puedeLeer, larga = true, hacer = function(j) return Yo.leer(j, aburrido(j)) end },
}

local function permitida(t) return not t.ajuste or valor(t.ajuste) == true end

local function descansar(t, ms) descansos[t.id] = getTimestampMs() + ms end
local function toca(j, t, ahora) return permitida(t) and ahora >= (descansos[t.id] or 0) and (not t.quiere or t.quiere(j)) end

local function algoUrge(j, ahora)
    for _, t in ipairs(TAREAS) do if t.urge and toca(j, t, ahora) then return true end end
    return false
end

local function peligro(j)
    local s, ahora = j:getStats(), j:getBodyDamage():getOverallBodyHealth()
    local herido = vida ~= nil and ahora < vida - DANO
    vida = ahora
    return herido or s:getNumChasingZombies() > 0 or s:getNumVeryCloseZombies() > 0 or LN.Puente.hayAlarma()
end

-- Por qué no puede ahora: una palabra de Auto_No_<motivo>, o nil.
local function impedimento(j)
    if j:isDead() or j:isAsleep() or j:getVehicle() or j:isAiming() or j:isDraggingCorpse() then return "ocupado" end
    if not LN.Puente.enBase(j, 0) then return "fuera" end
    return nil
end

local function cortar(j)
    if tarea and Yo.enCurso(j, tarea.t.encadena) then Yo.parar(j) end
    if tarea and tarea.t.corta then tarea.t.corta(j) end
    if tarea then descansar(tarea.t, RESPIRO_MS) end
    tarea, cuenta, seguir = nil, nil, nil
end

-- vuelve: sigue con lo que fue a buscar.
local function empezar(j, t, ahora, vuelve)
    idas = vuelve and idas + 1 or 1
    local antes = t.mide and t.mide(j)
    local puesto, otra = t.hacer(j)
    if not puesto then
        descansar(t, NADA_MS)
        return false
    end
    if not vuelve and valor("AutonomiaDecir") then HaloTextHelper.addGoodText(j, LN.T("Auto_" .. t.id)) end
    tarea, seguir = { t = t, desde = ahora, antes = antes }, otra and idas < IDAS and t or nil
    return true
end

-- Ha terminado lo que había en la cola. Si no sirvió de nada, esa tarea descansa un rato largo.
local function terminar(j, ahora)
    local t, antes, duro = tarea.t, tarea.antes, ahora - tarea.desde
    tarea = nil
    if t.acaba then t.acaba(j) end
    if seguir then return end
    if t.mide and antes and t.mide(j) == antes or duro < 1000 then descansar(t, FALLO_MS) else descansar(t, RESPIRO_MS) end
end

-- Una tarea por vez y solo una búsqueda por paso: mirar los almacenes cuesta.
local function elegir(j, ahora)
    if seguir then
        local t = seguir
        seguir = nil
        return empezar(j, t, ahora, true)
    end
    for _, t in ipairs(TAREAS) do
        if tarea and tarea.t == t then return true end -- Lo de ahora sigue: nada más urgente.
        if toca(j, t, ahora) then
            if t.avisa and not (cuenta and cuenta.t == t) then
                cuenta = { t = t, hasta = ahora + t.avisa }
                HaloTextHelper.addGoodText(j, LN.T("Auto_Pronto_" .. t.id))
                return true
            end
            if cuenta and ahora < cuenta.hasta then return true end
            cuenta = nil
            if tarea and tarea.t.corta then tarea.t.corta(j) end
            return empezar(j, t, ahora)
        end
    end
    cuenta = nil
    return false
end

local function estado(activa, porque)
    local t = cuenta and cuenta.t or tarea and tarea.t
    local e = { encendida = valor("AutonomiaCuando") ~= NUNCA, activa = activa, que = t and t.id or nil }
    if cuenta then e.texto = LN.T("Auto_Cuenta_" .. cuenta.t.id, tostring(math.max(0, math.ceil((cuenta.hasta - getTimestampMs()) / 1000))))
    elseif t then e.texto = LN.T("Auto_" .. t.id)
    elseif porque then e.texto = LN.T("Auto_No_" .. porque) end
    return e
end

--- La llama la interfaz cada medio segundo. d: { vista, quieto, mueve }: si la vista libre está abierta, los milisegundos sin
-- tocar nada y si se está moviendo al personaje. Devuelve { encendida, activa, que, texto }.
function Autonomia.paso(j, d)
    local ahora, cuando = getTimestampMs(), valor("AutonomiaCuando")
    if not LN.Puente.tiene("autonomia") then return { encendida = false } end
    -- Algo que mandaste y va por pasos: entre uno y otro la cola queda vacía, pero sigue siendo tuyo.
    if LN.Puente.Alcance.enObra() or LN.Taller.enFaena() and not (tarea and tarea.t.id == "mecanica") then
        tarea, cuenta, seguir, libreDesde, espera = nil, nil, nil, math.max(libreDesde, ahora + TUYO_MS), "tuyo"
        return estado(true, "tuyo")
    end
    local porque = cuando == NUNCA and "apagada" or impedimento(j)
    if porque or d.mueve and not d.vista then
        cortar(j)
        vida = nil
        if porque == "fuera" and not LN.Puente.enBase(j, 60) then Yo.olvidar() end
        return estado(false, porque)
    end
    if peligro(j) then
        cortar(j)
        libreDesde, espera = ahora + SUSTO_MS, "peligro"
        return estado(false, "peligro")
    end
    if Yo.enCurso(j, tarea and tarea.t.encadena) and not (tarea and tarea.t.larga and algoUrge(j, ahora)) then return estado(true) end
    if tarea and tarea.t.larga and Yo.enCurso(j) then cortar(j) end
    if Yo.ocupado(j) then
        -- Lo que haya en la cola es tuyo.
        tarea, cuenta, seguir, libreDesde, espera = nil, nil, nil, math.max(libreDesde, ahora + TUYO_MS), "tuyo"
        return estado(true, "tuyo")
    end
    if tarea and not (tarea.t.sigue and tarea.t.sigue(j)) then terminar(j, ahora) end
    if Yo.ocupado(j) then return estado(true) end
    -- Sin la vista libre espera a que lleves un rato sin tocar nada; lo que ya empezó lo termina.
    local puede = d.vista or seguir or cuenta or tarea or cuando == SIEMPRE and (d.quieto or 0) >= valor("AutonomiaEspera") * 1000
    if not puede then return estado(false, cuando == SIEMPRE and "espera" or "vista") end
    if ahora < libreDesde then return estado(true, espera) end
    if not Yo.mirar(ahora) then return estado(true, "mirando") end
    elegir(j, ahora)
    return estado(true, "nada")
end

--- Deja lo que está haciendo y no vuelve a ello en un rato.
function Autonomia.saltar(j)
    local t = cuenta and cuenta.t or tarea and tarea.t
    if not t then return false end
    cortar(j)
    descansar(t, SALTO_MS)
    return true
end

local previa = nil
--- La enciende o la apaga del todo. Es el mismo ajuste que se ve en la página de ajustes.
function Autonomia.alternar(j)
    local ahora = valor("AutonomiaCuando")
    if ahora == NUNCA then
        LN.Config.fijar("AutonomiaCuando", previa or SIEMPRE)
        return true
    end
    previa = ahora
    LN.Config.fijar("AutonomiaCuando", NUNCA)
    cortar(j)
    return false
end

--- Al empezar la partida o cambiar de personaje.
function Autonomia.empezar()
    tarea, descansos, cuenta, seguir, libreDesde, espera, vida, idas = nil, {}, nil, nil, 0, nil, nil, 0
    Yo.empezar()
end

return Autonomia
