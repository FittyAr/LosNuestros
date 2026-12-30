-- Existencias mínimas: cuánto debe haber siempre de cada objeto. Lo que falta se fabrica con lo que hay en la base; lo que
-- no se puede fabricar se añade a lo que buscan las salidas de la base (LN_Base).
--   datos = { lista = { { tipo, minimo, hay, pausa, recomendada } }, quitados = { [tipo] = true }, visto = personas con las que se calcularon, encargo = { id, tipo, receta, habia } }
-- Los recomendados (LN_Categorias.OBJETOS) entran solos y siguen al número de personas hasta que los cambies o los quites.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteFabricar"

local Existencias = {}
LN.Existencias = Existencias

local MAXIMO, TOPE = 20, 999
local CERCA = 60   -- Casillas a las que se cuenta el almacén.
local TANDA = 10   -- Veces que se hace una receta por encargo.
local PAUSA = 24   -- Horas sin repetir una receta que no aumentó lo que hay.

local estado, turno = {}, 0 -- [tipo] = por qué falta

local function datos() return LN.Estado.datos().existencias end
local function hora() return getGameTime():getWorldAgeHours() end

local function posicion(tipo)
    for i, p in ipairs(datos().lista) do if p.tipo == tipo then return i end end
    return nil
end

--- Fija el mínimo de un objeto; con nil lo quita.
function Existencias.poner(tipo, minimo)
    if type(tipo) ~= "string" then return false end
    local lista, i = datos().lista, posicion(tipo)
    if minimo == nil then
        if not i then return false end
        datos().quitados = datos().quitados or {}
        datos().quitados[tipo] = true
        table.remove(lista, i)
        return true
    end
    if type(minimo) ~= "number" or minimo ~= math.floor(minimo) or minimo < 1 or minimo > TOPE then return false end
    if i then lista[i].minimo, lista[i].recomendada = minimo, nil
    elseif #lista >= MAXIMO or not LN.Puente.existeObjeto(tipo) then return false
    else lista[#lista + 1] = { tipo = tipo, minimo = minimo } end
    return true
end

-- Añade los recomendados que falten y ajusta sus cantidades al grupo.
local function completar()
    local d, si = datos(), LN.Config.valor("ReservasRecomendadas")
    local como = si and #LN.Puente.miembros() or 0
    if d.visto == como then return end
    d.visto = como
    if not si then
        for i = #d.lista, 1, -1 do if d.lista[i].recomendada then table.remove(d.lista, i) end end
        return
    end
    local gente = como
    for _, o in ipairs(LN.Categorias.OBJETOS) do
        local i = posicion(o.tipo)
        if i and d.lista[i].recomendada then d.lista[i].minimo = LN.Categorias.recomendado(o, gente)
        elseif not i and not (d.quitados or {})[o.tipo] and #d.lista < MAXIMO and LN.Puente.existeObjeto(o.tipo) then
            d.lista[#d.lista + 1] = { tipo = o.tipo, minimo = LN.Categorias.recomendado(o, gente), recomendada = true }
        end
    end
end

--- Quita los que añadiste y vuelve a los recomendados.
function Existencias.recomendar()
    datos().lista, datos().quitados, datos().visto = {}, nil, nil
    completar()
end

local function contar(jugador)
    completar()
    local lista, claves = datos().lista, {}
    if #lista == 0 or not jugador or not LN.Puente.enBase(jugador, CERCA) then return false end
    for i, p in ipairs(lista) do claves[i] = "t:" .. p.tipo end
    local hay = LN.Puente.guardados(claves, jugador)
    for i, p in ipairs(lista) do p.hay = hay[claves[i]] and hay[claves[i]].n or 0 end
    return true
end

local function buscandolo(tipo)
    for _, s in ipairs(LN.Salidas.abiertas()) do
        for _, p in ipairs(s.lista) do if p.clave == "t:" .. tipo then return true end end
    end
    return false
end

-- Lo que falta, de más a menos urgente.
local function cortos()
    local t = {}
    for _, p in ipairs(datos().lista) do if p.hay and p.hay < p.minimo then t[#t + 1] = p end end
    table.sort(t, function(a, b)
        local x, y = a.hay / a.minimo, b.hay / b.minimo
        if x ~= y then return x < y end
        return a.tipo < b.tipo
    end)
    return t
end

-- El encargo en curso, o nil si ya terminó. Si no aumentó lo que había, esa receta descansa.
local function encargo()
    local e = datos().encargo
    if not e then return nil end
    if LN.Puente.fabricando(e.id) == e.receta then return e end
    datos().encargo = nil
    local i = posicion(e.tipo)
    local p = i and datos().lista[i]
    if p and (p.hay or 0) <= e.habia then p.pausa = hora() + PAUSA end
    return nil
end

local function gente(jugador)
    local t = {}
    for _, id in ipairs(LN.Puente.miembros()) do if not LN.Puente.esMenorPara(id, "craft") and LN.Puente.disponible(id, jugador) then t[#t + 1] = id end end
    return t
end

-- Encarga lo más urgente que pueda hacer alguien. Se mira a una persona en cada repaso: reunir los materiales es caro.
local function encargar(faltan, jugador)
    local quienes, recetas, de = gente(jugador), {}, {}
    for _, p in ipairs(faltan) do
        local suyas = LN.Puente.recetasDe(p.tipo)
        if #suyas == 0 then estado[p.tipo] = "sinReceta"
        elseif (p.pausa or 0) > hora() then estado[p.tipo] = "sinMaterial"
        elseif #quienes == 0 then estado[p.tipo] = "sinGente"
        else
            local alguien = false
            for _, id in ipairs(quienes) do alguien = alguien or LN.Puente.sabeHacer(id, suyas) end
            estado[p.tipo] = alguien and "sinMaterial" or "sinSaber"
            for _, r in ipairs(suyas) do
                recetas[#recetas + 1] = r
                de[r.nombre] = de[r.nombre] or { p = p, da = r.da }
            end
        end
    end
    if #recetas == 0 then return end
    turno = turno % #quienes + 1
    local id = quienes[turno]
    local veces = LN.Puente.puedeHacer(id, recetas)
    if not veces then return end
    for _, p in ipairs(faltan) do
        for _, r in ipairs(recetas) do
            if de[r.nombre].p == p and (veces[r.nombre] or 0) > 0 then
                local n = math.min(veces[r.nombre], TANDA, math.ceil((p.minimo - p.hay) / r.da))
                if LN.Puente.fabricar(id, r.nombre, n) then
                    datos().encargo = { id = id, tipo = p.tipo, receta = r.nombre, habia = p.hay }
                    LN.info("Existencias: %s hace %d de %s", tostring(id), n, r.nombre)
                end
                return
            end
        end
    end
end

--- Cada diez minutos del juego.
function Existencias.repasar(jugador)
    if not contar(jugador) then return end
    estado = {}
    local e, faltan = encargo(), cortos()
    if not LN.Config.valor("Existencias") or e or #faltan == 0 or not LN.Puente.tiene("fabricarsolo") then return end
    encargar(faltan, jugador)
end

--- Lo que tienen que traer las salidas de la base: { { clave, cantidad, parte } }.
function Existencias.faltan()
    local t, e = {}, datos().encargo
    if not LN.Config.valor("BuscarExistencias") then return t end
    for _, p in ipairs(cortos()) do
        local seHace = e and e.tipo == p.tipo or estado[p.tipo] == "sinGente"
        if not seHace then t[#t + 1] = { clave = "t:" .. p.tipo, cantidad = p.minimo - p.hay, parte = (p.minimo - p.hay) / p.minimo } end
    end
    return t
end

--- Lo que trajo una salida, para no volver a pedirlo hasta la próxima cuenta.
function Existencias.sumar(tipo, n)
    local i = posicion(tipo)
    local p = i and datos().lista[i]
    if p and p.hay then p.hay = p.hay + n end
end

function Existencias.ver(jugador)
    local t, e = {}, datos().encargo
    contar(jugador)
    for i, p in ipairs(datos().lista) do
        local falta = p.hay and p.hay < p.minimo
        local como = p.hay == nil and "sinContar" or not falta and "bien" or e and e.tipo == p.tipo and "haciendo" or buscandolo(p.tipo) and "buscando"
            or not LN.Config.valor("Existencias") and "apagadas" or estado[p.tipo] or "pendiente"
        t[i] = { tipo = p.tipo, recomendada = p.recomendada == true, categoria = LN.Puente.categoriaDe(p.tipo), minimo = p.minimo, hay = p.hay or 0, estado = como, quien = como == "haciendo" and LN.Puente.nombre(e.id) or nil }
    end
    return t
end

return Existencias
