-- Un plano encargado: qué piezas quedan, cuál le toca a cada persona y qué material falta para seguir.
-- En la obra se guardan acabado, hechas (por número de pieza), pausas (las que no se pudieron) y en (dónde se junta el material).
-- Las piezas y sus medidas, en LN_Planos; levantarlas, en LN_PuenteLevantar.

require "LosNuestros/LN_Planos"
require "LosNuestros/LN_PuenteLevantar"

local Plano = {}
LN.ObrasPlano = Plano
local Planos = LN.Planos

local LOTE, PAUSA = 8, 6 -- Piezas para las que se junta material de una vez y horas sin insistir en una que falló.
local TANDA = 40         -- Lo que se pide de cada cosa a las salidas, como mucho.
local MARTILLO = "Base.Hammer"
-- Si nadie sabe hacer una de estas, lo demás sigue: una casa sin puertas ya da techo.
local SUELTA = { escalera = true, porton = true, puerta = true, mueble = true, poste = true }

local function hora() return getGameTime():getWorldAgeHours() end

-- acabado: el que se eligió al encargarla; las de antes no lo llevan y van con el más basto.
local function piezasDe(o) return Planos.piezas(o.id, o.lado, o.acabado) end

Plano.acabado = Planos.acabado

function Plano.lado(id, n) return math.min(math.max(math.floor(n or 1), 1), Planos.giros(id)) end

--- El rectángulo que ocupa: { x1, y1, x2, y2 }.
function Plano.zona(id, x, y, lado)
    local ancho, alto = Planos.medidas(id, lado)
    return { x1 = x, y1 = y, x2 = x + ancho - 1, y2 = y + alto - 1 }
end

local pide = {}
--- Lo que más habilidad pide: { que, habilidad, nivel }, o nil si al juego le falta alguna pieza.
function Plano.requisito(id, acabado)
    local cual = id .. Planos.acabado(acabado)
    if pide[cual] ~= nil then return pide[cual] or nil end
    local r = nil
    for _, que in ipairs(Planos.tipos(id, acabado)) do
        local q = LN.Puente.requisito(que)
        if not q then
            pide[cual] = false
            return nil
        end
        if not r or q.nivel > r.nivel then r = { que = que, habilidad = q.habilidad, id = q.id, nivel = q.nivel } end
    end
    pide[cual] = r
    return r
end

local function pieza(o, p) return { clase = p.clase, que = p.que, lado = p.lado, x = o.x + p.x, y = o.y + p.y, z = o.z + p.z } end

-- La mejor versión de una pieza que sabe hacer alguien, o nil.
local function sabida(p, sabe)
    for _, que in ipairs(Planos.valen(p)) do if sabe(que) then return que end end
    return nil
end

--- La pieza número i de una obra, en su sitio. id: quién la va a hacer, para darle la mejor que sepa.
function Plano.pieza(o, i, id)
    local p = pieza(o, piezasDe(o)[i])
    p.que = id and sabida(p, function(que) return LN.Puente.sabeConstruir(id, que) end) or p.que
    return p
end

--- Por qué no se puede poner ahí, o nil y las piezas que ya están: { [i] = true } y cuántas.
function Plano.comprobar(o)
    local r = Plano.zona(o.id, o.x, o.y, o.lado)
    for _, x in ipairs({ r.x1, r.x2 }) do for _, y in ipairs({ r.y1, r.y2 }) do if not LN.Puente.enTerreno(x, y) then return "fueraDeBase" end end end
    local piezas, hechas, n = piezasDe(o), {}, 0
    for i, p in ipairs(piezas) do
        local e = LN.Puente.estadoPieza(pieza(o, p))
        if e == "hecha" then hechas[i], n = true, n + 1
        elseif e ~= "falta" and e ~= "espera" then return e end
    end
    if n == #piezas then return "yaHecho" end
    return nil, hechas, n
end

-- Lo que falta por poner, con la forma de los materiales de una obra.
local function contar(o)
    local quedan = {}
    for i, p in ipairs(piezasDe(o)) do if not o.hechas[i] then quedan[#quedan + 1] = p end end
    o.materiales = Planos.suma(quedan)
end

--- Deja la obra lista para empezar en su sitio.
function Plano.preparar(o, hechas, n)
    local ancho, alto = Planos.medidas(o.id, o.lado)
    o.plano, o.hechas, o.van, o.previas, o.pausas, o.motivo = true, hechas, n, n, {}, nil
    o.en = { x = o.x + math.floor(ancho / 2), y = o.y + math.floor(alto / 2) }
    contar(o)
end

--- Cuántas piezas van y de cuántas, sin las que ya estaban.
function Plano.avance(o) return o.van - o.previas, #piezasDe(o) - o.previas end

local function anota(o, i) if not o.hechas[i] then o.hechas[i], o.van = true, o.van + 1 end end

--- Una pieza terminada: se descuenta lo que llevaba.
function Plano.hecha(o, i)
    for _, m in ipairs(Planos.MATERIALES[piezasDe(o)[i].que]) do
        if m[1] ~= MARTILLO then o.puesto[m[1]] = math.max(0, (o.puesto[m[1]] or 0) - m[2]) end
    end
    anota(o, i)
    contar(o)
end

--- Una pieza que no se pudo. Un poste es un adorno: si no cabe, se sigue sin él.
function Plano.fallo(o, i, motivo)
    if piezasDe(o)[i].clase == "poste" then return anota(o, i) end
    o.pausas[i], o.motivo = hora() + PAUSA, motivo
end

local function recordar(fn)
    local t = {}
    return function(que)
        if t[que] == nil then t[que] = fn(que) == true end
        return t[que]
    end
end

local function alcanza(p, libre)
    for _, m in ipairs(Planos.MATERIALES[p.que]) do if m[1] ~= MARTILLO and (libre[m[1]] or 0) < m[2] then return false end end
    return true
end

-- Las piezas que esa persona puede hacer ahora y si queda alguna para otra. nil si la zona no está cargada.
local function lote(o, id, ajenas)
    local ahora, t, fase, retiene, quedan, cambia = hora(), {}, 0, false, false, false
    local sabe = recordar(function(que) return LN.Puente.sabeConstruir(id, que) end)
    local alguien = recordar(function(que)
        for _, otro in ipairs(LN.Puente.miembros()) do if LN.Puente.sabeConstruir(otro, que) then return true end end
        return false
    end)
    for i, p in ipairs(piezasDe(o)) do
        if not o.hechas[i] then
            if retiene and p.orden > fase or #t >= LOTE then break end
            fase = p.orden
            if ajenas[i] then retiene, quedan = true, true
            elseif (o.pausas[i] or 0) <= ahora then
                local e = LN.Puente.estadoPieza(pieza(o, p))
                if e == "lejos" then return nil end
                if e == "hecha" then
                    anota(o, i)
                    cambia = true
                elseif e == "falta" then
                    quedan = true
                    if sabida(p, sabe) then t[#t + 1], retiene = i, true
                    elseif not SUELTA[p.clase] or sabida(p, alguien) then retiene = true end
                elseif e ~= "espera" then Plano.fallo(o, i, e) end
            end
        end
    end
    if cambia then contar(o) end
    return t, quedan
end

--- Lo siguiente para esa persona: el número de la pieza que ya se puede levantar; si no, lo que falta llevar
-- ({ { tipo, cuántos } }) y, cuando no queda nada que hacer, "hecho" o "bloqueado".
function Plano.paso(o, id)
    local piezas, ajenas, libre, llevan = piezasDe(o), {}, LN.copiar(o.puesto), {}
    for _, j in ipairs(LN.Puente.trabajosDe(o.n, id)) do
        if j.pieza then
            ajenas[j.pieza] = true
            for _, m in ipairs(Planos.MATERIALES[piezas[j.pieza].que]) do libre[m[1]] = (libre[m[1]] or 0) - m[2] end
        end
        for tipo, n in pairs(j.lleva) do llevan[tipo] = (llevan[tipo] or 0) + n end
    end
    local t, quedan = lote(o, id, ajenas)
    if not t then return nil end
    if not quedan then return nil, nil, o.van == #piezas and "hecho" or "bloqueado" end
    local mias = {}
    for n, i in ipairs(t) do
        if alcanza(piezas[i], libre) then return i end
        mias[n] = piezas[i]
    end
    local faltan = {}
    for _, m in ipairs(Planos.suma(mias)) do
        local n = m[1] ~= MARTILLO and m[2] - math.max(0, libre[m[1]] or 0) - (llevan[m[1]] or 0) or 0
        if n > 0 then faltan[#faltan + 1] = { m[1], n } end
    end
    return nil, faltan
end

--- Lo próximo sin mirar el escenario: el tipo de la primera pieza pendiente y lo que pide el lote.
function Plano.proximo(o)
    local t = {}
    for i, p in ipairs(piezasDe(o)) do
        if not o.hechas[i] and (o.pausas[i] or 0) <= hora() then t[#t + 1] = p end
        if #t >= LOTE then break end
    end
    return t[1] and t[1].que, Planos.suma(t)
end

--- Cuánto pedir a las salidas: un plano grande no llena la lista entera.
function Plano.tanda(n) return math.min(n, TANDA) end

local vistas = {}
--- Las piezas pendientes que se enseñan. Se rehacen solo cuando algo cambia.
function Plano.vista(o)
    local clave, v = table.concat({ o.x, o.y, o.z, o.lado, o.van }, " "), vistas[o.n]
    if v and v.clave == clave then return v.lista end
    v = { clave = clave, lista = {} }
    for i, p in ipairs(piezasDe(o)) do
        if not o.hechas[i] and Planos.seVe(o.id, p) then v.lista[#v.lista + 1] = { que = p.que, lado = p.lado, x = o.x + p.x, y = o.y + p.y, z = o.z + p.z } end
    end
    vistas[o.n] = v
    return v.lista
end

return Plano
