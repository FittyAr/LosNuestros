-- Los platos completos: cuál conviene hacer ahora, quién lo hace, los que encarga el jugador y las recetas por aprender.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_PuentePlatos"
require "LosNuestros/LN_PuenteRecetas"

local Platos = {}
LN.Platos = Platos
local LISTA = LN.PlatosLista.LISTA

local CADA_MS, ENTRE_MS = 5000, 4000        -- Entre intentos de empezar uno, y entre preguntas de quien va a cocinar.
local DESCANSO_MS = 600000                  -- Lo que descansa un plato que salió mal.
local POR_PERSONA = 2                       -- Platos hechos por persona a partir de los que no se cocina más.
local INTENTOS = 3
local DIA = 24                              -- Horas en las que repetir plato pesa en contra.
local POR_FUEGO, POR_PRONTO, POR_REPETIR = 3, 4, 6
local RECIPIENTE, REVISTA, ENCARGO = 0.4, 0.25, 0.7 -- Urgencia de buscar cada cosa en las salidas.

local proxima, pregunta, turno, marca = 0, 0, 0, nil
local estado, pausa = {}, {} -- [plato] = lo que dice el adaptador; { hasta, por } si descansa.

local function datos() return LN.Estado.datos().despensa end
local function hora() return getGameTime():getWorldAgeHours() end
local function activo() return LN.Config.valor("Platos") and LN.Puente.tiene("platos") and LN.Puente.hayBase() end

local porId = {}
for _, fam in ipairs(LISTA) do porId[fam.id] = fam end

local function quienSabe(receta)
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.sabeReceta(id, receta) then return id end end
    return nil
end

--- "listo", "recipiente", "receta", "ingredientes", "fuego", "agua", "lena" o nil si aún no se sabe.
local function como(fam)
    local e = estado[fam.id]
    if not e then return nil end
    if e.receta then return "receta" end
    if e.falta then return "recipiente" end
    if e.ingredientes < fam.minimo then return "ingredientes" end
    if not LN.Puente.hayFuegoPara(fam.id) then return "fuego" end
    local p = pausa[fam.id]
    return p and getTimestampMs() < p.hasta and p.por or "listo"
end

--- Lo que se puede hacer ahora, lo mejor primero. Con comida de sobra, solo lo encargado y lo que se va a estropear.
local function posibles()
    local t, d = {}, datos()
    local sobra = LN.Puente.platosHechos() >= POR_PERSONA * (#LN.Puente.miembros() + 1)
    for i, fam in ipairs(LISTA) do
        local e = estado[fam.id]
        if como(fam) == "listo" and (not sobra or d.encargos[fam.id] or e.pronto > 0) then
            local nota = e.ingredientes + e.pronto * POR_PRONTO + (fam.fuego and POR_FUEGO or 0) - i / 100
            if hora() - (d.platos[fam.id] or -DIA) < DIA then nota = nota - POR_REPETIR end
            t[#t + 1] = { fam = fam, nota = d.encargos[fam.id] and nota + 1000 or nota }
        end
    end
    table.sort(t, function(a, b) return a.nota > b.nota end)
    return t
end

local function empezar(id)
    for i, x in ipairs(posibles()) do
        if i > INTENTOS then return false end
        local ok, por = LN.Puente.hacerPlato(id, x.fam.id)
        if ok then return true end
        if por == "ocupado" then return false end
        pausa[x.fam.id] = { hasta = getTimestampMs() + DESCANSO_MS, por = por == "recipiente" and "ingredientes" or por }
    end
    return false
end

-- Quien va a cocinar está libre: antes de que LOS decida, un plato.
local function alPensar(id)
    local ahora = getTimestampMs()
    if ahora < pregunta or not activo() then return end
    pregunta = ahora + ENTRE_MS
    for _ in pairs(LN.Puente.platosEnMarcha()) do return end
    empezar(id)
end

local function acabado(id, plato, si)
    LN.info("Platos: %s %s %s", tostring(id), si and "termina" or "deja", plato)
    if si then datos().platos[plato], datos().encargos[plato] = hora(), nil
    else pausa[plato] = { hasta = getTimestampMs() + DESCANSO_MS, por = "fallo" } end
end

--- En cada fotograma: cuenta lo guardado por partes, revisa un plato cada vez, una sola vuelta por recuento, y pone a
-- alguien a cocinar.
function Platos.vigilar()
    local ahora = getTimestampMs()
    LN.Puente.repasarPlatos(acabado)
    if not activo() then
        if marca then
            LN.Puente.olvidarPlatos()
            estado, marca = {}, nil
        end
        return
    end
    local recuento = LN.Puente.mirarPlatos(ahora)
    if not recuento then return end
    if recuento ~= marca then marca, turno = recuento, 0 end
    if turno < #LISTA then
        turno = turno + 1
        local id = LISTA[turno].id
        estado[id] = LN.Puente.examinarPlato(id, quienSabe, LN.Config.valor("CaducaDias"))
        return
    end
    if ahora < proxima then return end
    proxima = ahora + CADA_MS
    local quien = LN.Puente.cocinero()
    if quien then empezar(quien) end
end

--- El jugador pide ese plato para que sea el siguiente, o lo quita. Devuelve si queda pedido.
function Platos.encargar(id)
    if not porId[id] then return nil end
    local d = datos()
    d.encargos[id] = not d.encargos[id] or nil
    pausa[id], proxima = nil, 0
    return d.encargos[id] == true
end

-- Recetas -------------------------------------------------------------------------------------------------------------

--- Las de cocina que nadie conoce, si le toca aprenderlas a esa persona: a quien mejor cocina.
function Platos.recetasPara(id)
    if not activo() or not LN.Config.valor("AprenderRecetas") then return nil end
    local mio = LN.Puente.nivelDe(id, "Cooking")
    for _, otro in ipairs(LN.Puente.miembros()) do if LN.Puente.nivelDe(otro, "Cooking") > mio then return nil end end
    local t, hay = {}, false
    for _, n in ipairs(LN.Puente.recetasDeCocina()) do if not quienSabe(n) then t[n], hay = true, true end end
    return hay and t or nil
end

local function aprendida(id, _, revista) LN.Puente.anunciar("gente", LN.T("Receta_Leida", LN.Puente.nombre(id), revista), nil, { va = "pagina", pagina = "base/cocina" }) end

--- Cada diez minutos del juego: las que tú conoces y nadie más, las explicas al estar en la base.
function Platos.repasar(jugador)
    if not jugador or not activo() or not LN.Config.valor("AprenderRecetas") then return end
    local van = 0
    for _, n in ipairs(LN.Puente.recetasDeCocina()) do if not quienSabe(n) and LN.Puente.explicarCocina(n, jugador) > 0 then van = van + 1 end end
    if van > 0 then LN.Puente.anunciar("gente", LN.T("Receta_Explicadas", tostring(van)), nil, { va = "pagina", pagina = "base/cocina" }) end
end

--- Lo que conviene traer de fuera: { { clave, cantidad, parte } }. Las revistas de los platos, un recipiente si no hay
-- ninguno que sirva y lo que le falta a lo encargado.
function Platos.faltan()
    local t, visto = {}, {}
    if not activo() then return t end
    local function pide(tipo, parte)
        if tipo and not visto[tipo] then
            visto[tipo] = true
            t[#t + 1] = { clave = "t:" .. tipo, cantidad = 1, parte = parte }
        end
    end
    local alFuego, recipiente = false, nil
    for _, fam in ipairs(LISTA) do
        local e = estado[fam.id] or {}
        local encargo = datos().encargos[fam.id]
        if fam.fuego and estado[fam.id] and not fam.micro then
            alFuego = alFuego or not e.falta and not e.receta
            recipiente = recipiente or e.falta
        end
        if encargo then pide(e.falta, ENCARGO) end
        if e.receta and LN.Config.valor("AprenderRecetas") and LN.Config.valor("BuscarLibros") then
            local revista = LN.Puente.revistaDe(e.receta)
            local claves = revista and { "t:" .. revista }
            local jugador = getSpecificPlayer(0)
            if claves and not (jugador and (LN.Puente.guardados(claves, jugador) or {})[claves[1]]) then pide(revista, encargo and ENCARGO or REVISTA) end
        end
    end
    if not alFuego then pide(recipiente, RECIPIENTE) end
    return t
end

--- Para el panel: { lista = { { id, tipo, fuego, estado, quien, falta, encargado, hace } }, hechos } o nil si no se sabe.
function Platos.ver()
    if not LN.Puente.tiene("platos") then return nil end
    local t, enMarcha, d = { lista = {}, activo = LN.Config.valor("Platos"), hechos = LN.Puente.platosHechos() }, LN.Puente.platosEnMarcha(), datos()
    for _, fam in ipairs(LISTA) do
        local e, id = estado[fam.id] or {}, enMarcha[fam.id]
        local revista = e.receta and LN.Puente.revistaDe(e.receta) or nil
        t.lista[#t.lista + 1] = LN.Puente.existePlato(fam.id) and {
            id = fam.id, tipo = fam.da[1], fuego = fam.fuego == true, estado = id and "haciendo" or como(fam) or "mirando", quien = id and LN.Puente.nombre(id) or nil,
            falta = e.falta or revista, encargado = d.encargos[fam.id] == true, hace = d.platos[fam.id] and math.floor(hora() - d.platos[fam.id]) or nil,
        } or nil
    end
    return t
end

function Platos.empezar()
    proxima, pregunta, turno, marca, estado, pausa = 0, 0, 0, nil, {}, {}
    LN.Puente.olvidarPlatos()
    LN.Puente.vigilarPlatos(alPensar)
    LN.Puente.vigilarRecetas("cocina", Platos.recetasPara, aprendida)
end

return Platos
