-- Ánimo y convivencia: quién está mal, por qué y qué lo arregla. LOS lleva la cuenta y decide quién se marcha;
-- aquí se avisa a tiempo y se dan los remedios: hablar, prometer, un día libre, un rato con un amigo o comer juntos.
--   datos = { libres = { ["id"] = { hasta, con } }, ultimo = { ["id"] = hora }, avisado = { ["id"] = true }, cena = hora }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteAnimo"
require "LosNuestros/LN_PuenteFormacion"
require "LosNuestros/LN_PuenteMesa"

local Animo = {}
LN.Animo = Animo

local BIEN, BAJO, FUERA = 60, 40, 25 -- Con menos de 40 se quejan; con menos de 25, LOS deja que se vayan.
local LIBRE, OTRA_VEZ = 8, 72        -- Horas que dura un día libre y cada cuánto vuelve a animar.
local ANIMA_LIBRE, ANIMA_AMIGO, ANIMA_CENA = 8, 5, 5
local CENA, OTRA_CENA = 3, 24

-- Qué ayuda más según la causa. Lo que no está aquí se arregla con un día libre.
local REMEDIO = { hungry = "comida", thirsty = "agua", outdoors = "camas", raider = "robos", led = "mando", hurt = "curar", grief = "amigo" }

local function datos() return LN.Estado.datos().animo end
local function hora() return getGameTime():getWorldAgeHours() end

local function contar(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

local function descansado(id) return hora() - (datos().ultimo[tostring(id)] or -OTRA_VEZ) >= OTRA_VEZ end

function Animo.nivel(valor) return valor < FUERA and "critico" or valor < BAJO and "mal" or valor < BIEN and "regular" or "bien" end

--- Un día libre, solo o con alguien. Devuelve si empieza.
function Animo.librar(id, con, jugador)
    if not LN.Puente.enForma(id, jugador) and not LN.Puente.trabajaEnBase(id) or datos().libres[tostring(id)] then return false end
    datos().libres[tostring(id)] = { hasta = hora() + LIBRE, con = con }
    LN.Puente.dejarLibre(id, jugador)
    return true
end

--- Otra orden termina el día libre, sin premio.
function Animo.soltar(id)
    if not datos().libres[tostring(id)] then return end
    datos().libres[tostring(id)] = nil
    LN.Puente.acabarLibre(id)
end

local function terminar(id, l)
    datos().libres[tostring(id)] = nil
    LN.Puente.acabarLibre(id)
    if not descansado(id) then return end
    datos().ultimo[tostring(id)] = hora()
    LN.Puente.animar(id, l.con and ANIMA_AMIGO or ANIMA_LIBRE, l.con and "time with a friend" or "a day off")
    if l.con and id < l.con then LN.Puente.unir(id, l.con, 6, "a day off together") end
end

local HACER = {}

function HACER.hablar(id) return LN.Puente.preguntar(id) end
function HACER.prometer(id) return LN.Puente.prometer(id) end
-- Quien trabaja en la base puede librar aunque estés lejos y no se le vea.
function HACER.libre(id, jugador) return (LN.Puente.presente(id) or LN.Puente.trabajaEnBase(id)) and Animo.librar(id, nil, jugador) end

function HACER.amigo(id, jugador)
    local a = LN.Puente.animo(id)
    if not (a and a.amigo) or not LN.Puente.presente(id) or not LN.Puente.presente(a.amigo) then return false end
    if datos().libres[tostring(a.amigo)] or not Animo.librar(id, a.amigo, jugador) then return false end
    Animo.librar(a.amigo, id, jugador)
    return true
end

--- accion: hablar, prometer, libre o amigo.
function Animo.hacer(id, accion, jugador)
    local suyo = false
    for _, x in ipairs(LN.Puente.miembros()) do suyo = suyo or x == id end
    return suyo and HACER[accion] ~= nil and HACER[accion](id, jugador) == true
end

--- Por qué no se puede comer juntos ahora, o nil.
function Animo.sinCena(jugador)
    if not LN.Puente.tiene("mesa") or not jugador then return "noDisponible" end
    if LN.Puente.comensales() then return "yaComen" end
    if hora() - (datos().cena or -OTRA_CENA) < OTRA_CENA then return "hacePoco" end
    local s = LN.Puente.servidos(jugador)
    if not s or s.total < 2 then return "sinPlatos" end
    return nil
end

function Animo.cenar(jugador)
    if Animo.sinCena(jugador) then return false end
    datos().cena = hora()
    LN.Puente.convocar(CENA)
    LN.Puente.anunciar("gente", LN.T("Animo_Cena_Aviso"), nil, LN.Avisos.lugar(LN.Puente.servidos(jugador).lugar))
    return true
end

local function acabarCena()
    local gente, dura = LN.Puente.comensales()
    if not gente or dura then return end
    LN.Puente.levantarMesa()
    if #gente < 2 then return end
    for i, id in ipairs(gente) do
        LN.Puente.animar(id, ANIMA_CENA, "a meal together")
        for j = i + 1, #gente do LN.Puente.unir(id, gente[j], 2, "a meal together") end
    end
    LN.Puente.anunciar("gente", LN.T("Animo_Cena_Fin", tostring(#gente)))
end

-- Avisa una vez por mala racha, antes de que LOS cuente las horas para irse.
local function avisar(id, a)
    local k = tostring(id)
    if a.valor >= BAJO then datos().avisado[k] = nil return end
    if a.valor >= FUERA or a.familia or datos().avisado[k] then return end
    datos().avisado[k] = true
    LN.Puente.anunciar("gente", LN.T("Animo_SeVa", LN.Puente.nombre(id), LN.TO("Animo_Causa_" .. tostring(a.causa), a.porQuien or "") or LN.T("Animo_Causa_low")), true, { va = "pagina", pagina = "comunidad/animo", ids = { id } })
end

--- Cada diez minutos.
function Animo.repasar(jugador)
    if not jugador or not LN.Puente.tiene("animo") then return end
    local d, vivos, peor, menor = datos(), {}, nil, BAJO
    acabarCena()
    for _, id in ipairs(LN.Puente.miembros()) do
        vivos[tostring(id)] = id
        local a = LN.Puente.animo(id)
        if a then
            avisar(id, a)
            if a.valor < menor and descansado(id) and not d.libres[tostring(id)] and LN.Puente.disponible(id, jugador) then peor, menor = id, a.valor end
        end
    end
    local acaban = {}
    for k, l in pairs(d.libres) do
        if not vivos[k] or hora() >= l.hasta then acaban[k] = l else LN.Puente.dejarLibre(vivos[k], jugador) end
    end
    for k, l in pairs(acaban) do if vivos[k] then terminar(vivos[k], l) else d.libres[k] = nil end end
    -- De uno en uno, para que la base no se quede parada.
    if peor and LN.Config.valor("DiasLibres") and contar(d.libres) == 0 and Animo.librar(peor, nil, jugador) then
        LN.Puente.anunciar("gente", LN.T("Animo_Libre_Aviso", LN.Puente.nombre(peor)), nil, { va = "pagina", pagina = "comunidad/animo" })
    end
end

function Animo.ver(jugador)
    if not LN.Puente.tiene("animo") then return nil end
    local t = { gente = {}, cena = Animo.sinCena(jugador) }
    for _, id in ipairs(LN.Puente.miembros()) do
        local a = LN.Puente.animo(id)
        if a then
            local l = datos().libres[tostring(id)]
            t.gente[#t.gente + 1] = {
                id = id, nombre = LN.Puente.nombre(id), valor = a.valor, nivel = Animo.nivel(a.valor), causa = a.valor < BIEN and (a.causa or "low") or nil, porQuien = a.porQuien,
                remedio = a.valor < BIEN and (REMEDIO[a.causa] or "libre") or nil, pide = a.pide, promesa = a.promesa, quedan = a.valor < FUERA and not a.familia and a.quedan or nil,
                amigo = a.amigo and LN.Puente.nombre(a.amigo) or nil, vinculo = a.vinculo, puedePrometer = a.puedePrometer, presente = LN.Puente.presente(id), enBase = LN.Puente.trabajaEnBase(id) or nil,
                libre = l and math.max(1, math.ceil(l.hasta - hora())) or nil,
            }
        end
    end
    return t
end

return Animo
