-- El plan de una mudanza: qué falta para empezar los viajes y dónde irá cada mueble en la base nueva. Los sitios se guardan en
-- datos().mudanza.plazas = { [clave del bulto] = { x, y, z, sprite } }; sprite: cómo queda al girarlo. El flujo, en docs/MUDANZA.md.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Bultos"
require "LosNuestros/LN_Lugares"

local Plan = {}
LN.PlanMudanza = Plan

local GRUPO = { caja = "cajas", cama = "camas", agua = "construido", compost = "construido" } -- Lo que no viaja sin un sitio marcado.
local PASOS = { "cajas", "camas", "construido" }
local FUERA = { agua = true, compost = true }
local ALREDEDOR = 10  -- Casillas de la zona nueva en las que tampoco puede haber zombis.
local PLAZAS, ANCHO, CERCA = 5, 3, 60 -- Aparcamientos: cuántos, separación y lejanía de la zona.
local RADIO = 30      -- Hasta dónde se reparten solos los sitios.

local cambios = 0     -- Sube con cada sitio que se marca: las siluetas se rehacen solo entonces.

local function datos() return LN.Estado.datos().mudanza end

local function dentro(p, r, margen) return p.x >= r.x1 - (margen or 0) and p.x <= r.x2 + (margen or 0) and p.y >= r.y1 - (margen or 0) and p.y <= r.y2 + (margen or 0) end

-- Sitios -------------------------------------------------------------------------------------------------------------

local function necesita(b, grupo) return GRUPO[b.clase] == grupo and not b.fantasma and not b.trozo and LN.Bultos.conMueble(b) end

-- Los bultos de un grupo, los iguales seguidos: { bulto }, y cuántos tienen ya sitio.
local function delGrupo(grupo)
    local t, van, plazas = {}, 0, datos().plazas
    for _, b in ipairs(datos().bultos) do
        if necesita(b, grupo) then
            t[#t + 1] = b
            if plazas[LN.Bultos.clave(b)] then van = van + 1 end
        end
    end
    table.sort(t, function(a, b)
        if a.sprite ~= b.sprite then return a.sprite < b.sprite end
        return LN.Bultos.clave(a) < LN.Bultos.clave(b)
    end)
    return t, van
end

-- Lo reservado en cada casilla: { ["x,y,z"] = { alto o false } }.
local function reservado()
    local t = {}
    for _, q in pairs(datos().plazas) do
        local f = LN.Puente.formaDe(q.sprite)
        for _, c in ipairs(f and f.partes or {}) do
            local k = (q.x + c.dx) .. "," .. (q.y + c.dy) .. "," .. q.z
            t[k] = t[k] or {}
            table.insert(t[k], f.alto or false)
        end
    end
    return t
end

-- Por qué no puede ir ahí esa forma, o nil; y lo que tendrá debajo.
local function fallo(forma, x, y, z, ocupadas)
    local r, debajo = datos().nueva, 0
    for _, c in ipairs(forma.partes) do
        if not dentro({ x = x + c.dx, y = y + c.dy }, r) then return "fueraNueva" end
        local altos = ocupadas[(x + c.dx) .. "," .. (y + c.dy) .. "," .. z]
        if altos then
            if not LN.Puente.seApila(forma, altos) then return "estorba" end
            for _, a in ipairs(altos) do debajo = debajo + a end
        end
    end
    return LN.Puente.cabeMueble(forma.sprite, x, y, z), debajo
end

local function baldosas(forma)
    local t = {}
    for i, c in ipairs(forma.partes) do t[i] = { x = c.dx, y = c.dy, z = 0, nombre = c.sprite } end
    return t
end

local function buscar(clave)
    for _, b in ipairs(datos().bultos) do if b.sprite and LN.Bultos.clave(b) == clave then return b end end
    return nil
end

--- El siguiente mueble de un grupo sin sitio: { ok, clave, nombre, formas = { { baldosa } }, van, son }, u { ok = false } si no queda.
function Plan.siguiente(grupo)
    if not datos().nueva then return { ok = false, motivo = "sinNueva" } end
    local lista, van = delGrupo(grupo)
    for _, b in ipairs(lista) do
        if not datos().plazas[LN.Bultos.clave(b)] then
            local t = { ok = true, clave = LN.Bultos.clave(b), nombre = b.nombre, formas = {}, van = van, son = #lista }
            for i, f in ipairs(LN.Puente.formasDe(b.sprite)) do t.formas[i] = baldosas(f) end
            return t
        end
    end
    return { ok = false, van = van, son = #lista, motivo = "todoPuesto" }
end

--- Le guarda un sitio. d: { clave, x, y, z, lado, probar }. Devuelve { ok, motivo, nota, sirve }.
function Plan.poner(d)
    local b = d.clave and buscar(d.clave)
    if not b or not datos().nueva then return { ok = false, motivo = "noDisponible" } end
    local formas = LN.Puente.formasDe(b.sprite)
    local forma = formas[((d.lado or 1) - 1) % #formas + 1]
    local no = fallo(forma, d.x, d.y, d.z or 0, reservado())
    if no then return { ok = false, motivo = no } end
    if d.probar then
        if FUERA[b.clase] and not LN.Puente.alRaso(d.x, d.y, d.z or 0) then return { ok = true, nota = LN.T("Motivo_bajoTecho"), sirve = false } end
        return { ok = true }
    end
    datos().plazas[d.clave] = { x = d.x, y = d.y, z = d.z or 0, sprite = forma.sprite }
    cambios = cambios + 1
    return { ok = true }
end

--- Borra los sitios de un grupo para volver a elegirlos.
function Plan.rehacer(grupo)
    for _, b in ipairs(delGrupo(grupo)) do datos().plazas[LN.Bultos.clave(b)] = nil end
    cambios = cambios + 1
    return true
end

--- Reparte los que faltan alrededor del jugador o, si no está en la zona, del punto de descarga. Devuelve { ok, motivo, puestos, faltan }.
function Plan.repartir(jugador)
    local d = datos()
    if not d.nueva then return { ok = false, motivo = "sinNueva" } end
    local p = { x = math.floor(jugador:getX()), y = math.floor(jugador:getY()), z = math.floor(jugador:getZ()) }
    if not dentro(p, d.nueva) then p = d.punto end
    if not LN.Puente.cargada(p.x, p.y) then return { ok = false, motivo = "nuevaLejos" } end
    local libres, ocupadas, puestos, faltan = LN.Puente.sitiosLibres(d.nueva, p, RADIO), reservado(), 0, 0
    for _, grupo in ipairs(PASOS) do
        for _, b in ipairs(delGrupo(grupo)) do
            local clave, forma = LN.Bultos.clave(b), LN.Puente.formaDe(b.sprite)
            if not d.plazas[clave] then
                -- Los colectores, solo al raso; el resto, bajo techo mientras quede sitio.
                for _, raso in ipairs(FUERA[b.clase] and { true } or { false, true }) do
                    for i, s in ipairs(libres) do
                        if not d.plazas[clave] and s.fuera == raso and not ocupadas[s.x .. "," .. s.y .. "," .. p.z] and not fallo(forma, s.x, s.y, p.z, ocupadas) then
                            d.plazas[clave] = { x = s.x, y = s.y, z = p.z, sprite = forma.sprite }
                            for _, c in ipairs(forma.partes) do ocupadas[(s.x + c.dx) .. "," .. (s.y + c.dy) .. "," .. p.z] = { false } end
                            table.remove(libres, i)
                            break
                        end
                    end
                end
                if d.plazas[clave] then puestos = puestos + 1 else faltan = faltan + 1 end
            end
        end
    end
    cambios = cambios + 1
    return { ok = faltan == 0, motivo = faltan > 0 and "sinSitioNueva" or nil, puestos = puestos, faltan = faltan }
end

--- Un aparcamiento de la base nueva. Devuelve { ok, motivo }.
function Plan.aparcar(d)
    local m = datos()
    if not m.nueva then return { ok = false, motivo = "sinNueva" } end
    if #m.aparcar >= PLAZAS then return { ok = false, motivo = "muchosAparcamientos" } end
    for _, q in ipairs(m.aparcar) do if IsoUtils.DistanceTo(d.x, d.y, q.x, q.y) < ANCHO then return { ok = false, motivo = "aparcamientoCerca" } end end
    if not dentro(d, m.nueva, CERCA) then return { ok = false, motivo = "fueraNueva" } end
    if not d.probar then table.insert(m.aparcar, { x = d.x, y = d.y, z = d.z or 0 }) end
    return { ok = true }
end

function Plan.quitarAparcar()
    datos().aparcar = {}
    return true
end

--- Cambia la zona elegida: se olvida lo que quede fuera y se vuelve a mirar todo.
function Plan.elegir(r, punto)
    local d, sobran = datos(), {}
    d.nueva, d.punto = r, punto
    d.zombis, d.radioNueva, d.corral, d.parcelaNueva, d.mirada = nil, nil, nil, nil, nil
    for clave, q in pairs(d.plazas) do if not dentro(q, r) then sobran[#sobran + 1] = clave end end
    for _, clave in ipairs(sobran) do d.plazas[clave] = nil end
    for i = #d.aparcar, 1, -1 do if not dentro(d.aparcar[i], r, CERCA) then table.remove(d.aparcar, i) end end
    LN.Puente.fijarFutura(r)
    cambios = cambios + 1
end

function Plan.cambiado() cambios = cambios + 1 end

-- Lo que falta ----------------------------------------------------------------------------------------------------------

--- Mira lo que no necesita recorrer la zona: los zombis de la nueva y la emisora de la vieja.
function Plan.mirar()
    local d = datos()
    if d.nueva then
        local n = LN.Puente.zombisEn(d.nueva, ALREDEDOR)
        if n then d.zombis = n end
    end
    if d.relevo then return end
    local e = LN.Puente.tiene("radio") and LN.Puente.buscarEmisora()
    if e then d.radioVieja = e.lista and "lista" or "apagada" elseif e == false then d.radioVieja = "no" end
    local r = d.vieja and d.vieja[1]
    if r and LN.Puente.mesaDeMando(math.floor((r.x1 + r.x2) / 2), math.floor((r.y1 + r.y2) / 2)) then d.radioVieja = "lista" end
end

--- Un paso que recorre la zona nueva, o nil si no hace falta.
function Plan.recorrer()
    local d = datos()
    if not d.nueva or not d.punto or not LN.Puente.cargada(d.punto.x, d.punto.y) then return nil end
    return LN.Puente.mirarZona(d.nueva, function(v)
        d.mirada = true
        if v.radio or v.sinVer == 0 then d.radioNueva = v.radio or "no" end
        d.corral = v.corral or v.sinVer > 0 and d.corral or nil
        if d.relevo and d.corral then LN.Puente.marcarCorral(d.corral) end
        d.parcelaNueva = v.parcela or nil
    end)
end

local function animales()
    local n = 0
    for _, b in ipairs(datos().bultos) do if b.animal then n = n + 1 end end
    return n
end
Plan.animales = animales

--- Lo que hay que hacer: { { id, hecho, estado, a, b, opcional } }. estado: la frase que dice cómo va, con a y b como datos.
function Plan.pasos()
    local d, t = datos(), {}
    local function paso(id, hecho, estado, a, b, opcional)
        t[#t + 1] = { id = id, hecho = hecho == true, estado = estado, a = a and tostring(a) or nil, b = b and tostring(b) or nil, opcional = opcional }
    end
    local muebles = 0
    for _, b in ipairs(d.bultos) do if LN.Bultos.conMueble(b) then muebles = muebles + 1 end end
    paso("contar", d.contado == true, d.contado and "contados" or "contando", muebles)
    paso("base", d.nueva ~= nil, d.nueva and "elegida" or "pendiente")
    paso("zombis", d.zombis == 0, d.zombis == 0 and "limpia" or d.zombis and "zombis" or d.nueva and "acercate" or "pendiente", d.zombis)
    paso("aparcar", #d.aparcar > 0, #d.aparcar > 0 and "marcados" or "pendiente", #d.aparcar)
    for _, grupo in ipairs(PASOS) do
        local lista, van = delGrupo(grupo)
        if #lista > 0 or not d.contado then paso(grupo, d.contado and van == #lista, d.contado and "puestos" or "pendiente", van, #lista) end
    end
    for _, cual in ipairs({ "radioVieja", "radioNueva" }) do
        local r = d[cual]
        paso(cual, r == "lista", r == "lista" and "radio" or r == "apagada" and "apagada" or r == "no" and "sinRadio" or cual == "radioNueva" and d.nueva and "acercate" or "pendiente")
    end
    local n = animales()
    if n > 0 then paso("corral", d.corral ~= nil, d.corral and "corral" or "sinCorral", n, nil, true) end
    if d.cultiva then paso("parcela", d.parcelaNueva == true, d.parcelaNueva and "parcela" or "pendiente", nil, nil, true) end
    return t
end

--- Si se puede empezar.
function Plan.completo()
    if not datos().contado or not datos().nueva then return false end
    for _, p in ipairs(Plan.pasos()) do if not p.hecho and not p.opcional then return false end end
    return true
end

-- Para enseñarlo --------------------------------------------------------------------------------------------------------

local vista, vistaDe = nil, nil
--- Las siluetas de lo que aún no se ha colocado: { { baldosas, x, y, z, alto, estado } }.
function Plan.trazas()
    local d = datos()
    local clave = cambios .. "/" .. #d.entregas .. "/" .. #d.bultos
    if vista and vistaDe == clave then return vista end
    local t, pila = {}, {}
    local function poner(q)
        local f = LN.Puente.formaDe(q.sprite)
        if not f then return end
        local k = q.x .. "," .. q.y .. "," .. q.z
        t[#t + 1] = { baldosas = baldosas(f), x = q.x, y = q.y, z = q.z, alto = pila[k] or 0, estado = "mudanza" }
        pila[k] = (pila[k] or 0) + (f.alto or 0)
    end
    local orden = {}
    for k in pairs(d.plazas) do orden[#orden + 1] = k end
    table.sort(orden)
    for _, k in ipairs(orden) do poner(d.plazas[k]) end
    for _, b in ipairs(d.entregas) do if b.plaza and b.plaza.sprite then poner(b.plaza) end end
    vista, vistaDe = t, clave
    return t
end

--- Lo marcado en la base nueva, para el cursor: { puntos, zonas }.
function Plan.marcas(cual)
    local d = datos()
    return { puntos = LN.copiar(cual == "aparcarnueva" and d.aparcar or cual == "descarga" and d.punto and { d.punto } or {}), zonas = d.nueva and { LN.copiar(d.nueva) } or {} }
end

function Plan.empezar()
    vista, vistaDe, cambios = nil, nil, 0
    LN.Bultos.olvidar()
    LN.Puente.fijarFutura(datos().fase and not datos().relevo and datos().nueva or nil)
end

return Plan
