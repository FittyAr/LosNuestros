-- Lo que se lleva en una mudanza: cada mueble con lo que tiene dentro, lo del suelo y los animales. Cuánto pesa, si es esencial,
-- en qué orden va y cómo se parte lo que no cabe. El bulto está descrito en LN_PuenteMudanza.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteTraslado"

local Bultos = {}
LN.Bultos = Bultos

local CADA_OFICIO = 10000 -- Milisegundos que vale saber si alguien tiene un oficio.
-- Los animales, lo último de lo esencial: así quien los cuida llega con ellos. Las emisoras, al final de todo.
local ORDEN = { cama = 1, agua = 2, caja = 3, generador = 4, compost = 5, fijo = 6, otro = 7, suelo = 8, animal = 9, radio = 10 }

local function pesoDe(lista)
    local n = 0
    for _, e in ipairs(lista) do n = n + (e.w or 0) end
    return n
end

--- Las listas de objetos de un bulto.
function Bultos.listas(b)
    local t = {}
    if b.suelto then t[1] = b.suelto end
    for _, c in ipairs(b.cajas) do t[#t + 1] = c.objetos end
    return t
end

local oficios = {}
--- Si alguien del grupo puede levantarlo sin romperlo.
function Bultos.alguienSabe(b)
    local o = b.oficio
    if not o or b.fantasma then return true end
    local clave, ahora = o.clave .. o.nivel, getTimestampMs()
    local v = oficios[clave]
    if not v or ahora >= v.hasta then
        v = { si = LN.Puente.hayOficio(o), hasta = ahora + CADA_OFICIO }
        oficios[clave] = v
    end
    return v.si
end

function Bultos.olvidar() oficios = {} end

--- Si el mueble viaja, además de lo que tenga dentro.
function Bultos.conMueble(b) return b.sprite ~= nil and not b.sinMueble and LN.Config.valor("MudanzaMuebles") and Bultos.alguienSabe(b) end

--- Lo que pesa sin contar lo de dentro.
function Bultos.pesoVacio(b) return (b.animal or b.generador or Bultos.conMueble(b)) and b.peso or 0 end

function Bultos.peso(b)
    local n = Bultos.pesoVacio(b)
    for _, l in ipairs(Bultos.listas(b)) do n = n + pesoDe(l) end
    return n
end

function Bultos.cuantos(b)
    local n = 0
    for _, l in ipairs(Bultos.listas(b)) do n = n + #l end
    return n
end

--- Si no queda nada que llevar de él.
function Bultos.vacio(b) return not (b.animal or b.generador or Bultos.conMueble(b)) and Bultos.cuantos(b) == 0 end

--- Identidad del mueble en su sitio de siempre.
function Bultos.clave(b) return b.partes[1].sprite .. "@" .. b.x .. "," .. b.y .. "," .. b.z end

--- Sin ello no se puede vivir en la base nueva.
function Bultos.esencial(b) return b.clase == "cama" or b.clase == "agua" or b.clase == "generador" or b.clase == "animal" or b.vital == true end

function Bultos.hayVitales(lista)
    for _, b in ipairs(lista) do if b.vital then return true end end
    return false
end

--- Cuando nadie ha marcado para qué es cada caja: son esenciales todas las que tienen algo.
function Bultos.valorar(lista)
    for _, b in ipairs(lista) do if b.clase == "caja" and Bultos.cuantos(b) > 0 then b.vital = true end end
end

--- Lo esencial primero y, dentro de eso, por clases. Lo demás conserva su orden.
function Bultos.ordenar(lista)
    local puesto = {}
    for i, b in ipairs(lista) do puesto[b] = (Bultos.esencial(b) and 0 or 1000000) + (ORDEN[b.clase] or 7) * 10000 + i end
    table.sort(lista, function(a, b) return puesto[a] < puesto[b] end)
end

--- Aparta de un bulto lo que quepa. Devuelve otro con eso, que ya no está en el primero.
function Bultos.partir(b, cabe)
    local t = { x = b.x, y = b.y, z = b.z, nombre = b.nombre, clase = b.clase, vital = b.vital, partes = LN.copiar(b.partes), peso = 0, cajas = {}, suelto = {}, fantasma = b.fantasma, trozo = true }
    for _, l in ipairs(Bultos.listas(b)) do
        local quedan = {}
        for _, e in ipairs(l) do
            if e.w <= cabe or #t.suelto == 0 then
                t.suelto[#t.suelto + 1] = e
                cabe = cabe - e.w
            else quedan[#quedan + 1] = e end
        end
        for i = #l, 1, -1 do l[i] = quedan[i] end
    end
    return t
end

-- Lo que hay que retirar de la base vieja por haberse llevado eso.
local function deuda(b)
    local ids = {}
    for _, l in ipairs(Bultos.listas(b)) do for _, e in ipairs(l) do ids[#ids + 1] = e.id end end
    return { x = b.x, y = b.y, z = b.z, partes = LN.copiar(b.partes), ids = ids, mueble = Bultos.conMueble(b) or nil, generador = b.generador and true or nil, animal = b.animal and LN.copiar(b.animal) or nil }
end

--- Lo levanta. Si el sitio está a la vista, solo se llevan lo que de verdad hay; si no, lo que falta retirar va a quitar.
-- Devuelve el bulto, o nil si ya no queda nada en él.
function Bultos.recoger(b, quitar)
    if b.fantasma then return b end -- Ya no está en el mundo.
    if not b.trozo and not b.animal and not LN.Puente.mirarBulto(b, Bultos.clave(b)) then return nil end
    local q = deuda(b)
    local r = LN.Puente.retirar(q)
    if not r then table.insert(quitar, q)
    else
        for _, l in ipairs(Bultos.listas(b)) do for i = #l, 1, -1 do if not r.ids[l[i].id] then table.remove(l, i) end end end
        if not r.mueble then b.sinMueble = true end
        if b.generador and not r.generador then b.generador = nil end
        if b.animal and not r.animal then b.animal = nil end
    end
    if not Bultos.conMueble(b) then b.sinMueble = true end
    b.fantasma = true
    return not Bultos.vacio(b) and b or nil
end

return Bultos
