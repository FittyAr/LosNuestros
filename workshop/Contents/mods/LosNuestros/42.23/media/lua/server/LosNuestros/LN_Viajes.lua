-- El coche de una misión. Cerca de ti suben y conducen de verdad; cuando se alejan, el coche se guarda y
-- viaja como dato hasta que alguien del grupo vuelve a aparecer cerca.
--   viaje = { clave, modelo, nombre, conductor, ids, casa, zona, fase, meta, datos, maletero, remolque }
-- Fases: "fuera" (nadie al volante), "subiendo", "conduciendo" y "apie" (ya no se usa el coche).

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuentePiezas"
require "LosNuestros/LN_Vehiculos"

local Viajes = {}
LN.Viajes = Viajes

local CERCA = 40        -- Por menos de esto no merece la pena el coche.
local INTENTOS = 3
local SE_FUERON = { ["the driver is gone"] = true, ["the car is gone"] = true }

local function gente(s)
    local t = {}
    for _, id in ipairs(s.viaje.ids) do if s.gente[tostring(id)] then t[#t + 1] = id end end
    return t
end

--- Baja a todos y les devuelve la orden que tenían.
local function bajar(s)
    local ids = {}
    for _, p in pairs(s.gente) do
        if p.viajando then
            ids[#ids + 1] = p.id
            if LN.Puente.sigueDeViaje(p.id) then LN.Puente.reponerOrden(p.id, p.orden) end -- Si no, le diste otra.
            p.viajando, p.orden = nil, nil
        end
    end
    LN.Puente.bajar(s.viaje, ids)
end

local function pendientes() return LN.Estado.datos().coches end

--- Lo que llevaban enganchado queda junto al coche, en cuanto se cargue el sitio y no lo veas aparecer.
local function dejarRemolque(v, en)
    local r = v.remolque
    if not r then return end
    en = en or v.datos or v[v.meta or "zona"]
    table.insert(pendientes(), { datos = r.datos, x = en.x, y = en.y })
    v.remolque = nil
    LN.Vehiculos.anotar(LN.Puente.claveViaje(r), en.x, en.y)
end

local function aPie(s, porque)
    s.viaje.fase = "apie"
    dejarRemolque(s.viaje, LN.Puente.cocheEn(s.viaje))
    LN.info("%s %d: siguen a pie (%s)", s.regreso and "Regreso" or "Mision", s.n, tostring(porque))
end

--- Descuenta la gasolina de un trayecto que no se condujo de verdad.
local function gastar(viaje, meta)
    local d, a = viaje.datos, viaje[meta]
    d.fuel = math.max(0, (d.fuel or 0) - LN.Puente.consumo(IsoUtils.DistanceTo(d.x, d.y, a.x, a.y)))
end

local function guardar(s, meta)
    local v = s.viaje
    if not LN.Puente.guardarCoche(v) then return false end
    v.fase = "fuera"
    if meta then gastar(v, meta) end
    v.datos.x, v.datos.y = v[meta or "zona"].x, v[meta or "zona"].y
    v.pagado = meta
    return true
end

local function alTerminar(s, ok, motivo)
    local v = s.viaje
    if v.fase ~= "subiendo" and v.fase ~= "conduciendo" then return end
    local meta = v.meta
    bajar(s)
    v.fase = "fuera"
    if SE_FUERON[motivo] and not LN.Puente.tieneCuerpo(v.conductor) then
        if guardar(s, meta) then
            local van = {}
            for _, id in ipairs(gente(s)) do van[id] = true end
            LN.Puente.viajan(v, v.ids, van)
        else
            aPie(s, "no se pudo guardar el coche")
        end
    elseif not ok then
        local en = LN.Puente.cocheEn(v) -- Aparcar mal delante de la meta no es noticia.
        if not en or IsoUtils.DistanceTo(en.x, en.y, v[meta].x, v[meta].y) > CERCA * 2 then LN.Puente.anunciar(LN.T("Viaje_APie")) end
        aPie(s, motivo)
    end
end

local function subir(s, meta, ids)
    local v = s.viaje
    v.intentos = (v.intentos or 0) + 1
    if v.intentos > INTENTOS then return aPie(s, "demasiados intentos") end
    local r = LN.Puente.quienVa(v, ids)
    if not r then return end
    v.conductor, v.meta, v.fase = r.conductor, meta, "subiendo"
    s.esperaHasta = getTimestampMs() + LN.Config.valor("EsperaSubir") * 1000
    for _, id in ipairs(r.ids) do
        local p = s.gente[tostring(id)]
        p.orden, p.viajando = LN.Puente.ordenDe(id), true
    end
    if not LN.Puente.subir(v, r.ids, function(ok, motivo) alTerminar(s, ok, motivo) end) then
        bajar(s)
        aPie(s, "nadie pudo ponerse al volante")
    end
end

--- Arranca cuando están todos sentados o se acaba la espera; quien no subió va a pie.
local function subiendo(s)
    local v, faltan = s.viaje, {}
    for _, p in pairs(s.gente) do if p.viajando and not LN.Puente.sentado(v, p.id) then faltan[#faltan + 1] = p end end
    if #faltan > 0 and getTimestampMs() < (s.esperaHasta or 0) then return end
    if not LN.Puente.sentado(v, v.conductor) then return end -- LOS se rinde solo si no llega al volante.
    for _, p in ipairs(faltan) do
        LN.Puente.bajarA(p.id)
        LN.Puente.reponerOrden(p.id, p.orden)
        p.viajando, p.orden = nil, nil
    end
    v.fase = "conduciendo"
    LN.Puente.recogerRemolque(v)
    LN.Puente.conducir(v, v[v.meta].x, v[v.meta].y)
end

--- Hacia dónde van todos: "zona", "casa" o nil si alguno está en otra cosa.
local function rumbo(ids)
    local meta
    for _, id in ipairs(ids) do
        local como = LN.Puente.salidaDe(id)
        local va = como and (como.enCamino and "zona" or como.volviendo and "casa") or nil
        if not va or (meta and va ~= meta) then return nil end
        meta = va
    end
    return meta
end

local function lejos(s, ids, meta)
    local v = s.viaje
    -- Si el conductor ya no está, otro se queda con el coche.
    local hay = false
    for _, id in ipairs(ids) do hay = hay or id == v.conductor end
    if not hay then
        LN.Puente.olvidarCoche(v, v.ids)
        v.conductor = ids[1]
    end
    if meta == "casa" and v.pagado ~= "casa" then
        gastar(v, "casa")
        v.pagado, v.datos.x, v.datos.y = "casa", v.casa.x, v.casa.y
    end
    local van = {}
    if meta then for _, id in ipairs(ids) do van[id] = true end end
    LN.Puente.viajan(v, v.ids, van)
end

--- Se llama cada dos segundos por cada salida que lleva coche.
function Viajes.paso(s)
    local v = s.viaje
    if not v or v.fase == "apie" then return end
    if v.datos and LN.Puente.repuesto(v) then v.datos, v.pagado = nil, nil end
    if v.fase == "subiendo" or v.fase == "conduciendo" then
        if not LN.Puente.alVolante(v) then -- Partida recién cargada.
            bajar(s)
            v.fase = "fuera"
        elseif s.volver and v.meta == "zona" then
            bajar(s)
            v.fase = "fuera"
        elseif v.fase == "subiendo" then return subiendo(s)
        else return end
    end
    local ids, presentes = gente(s), {}
    if #ids == 0 then return end
    for _, id in ipairs(ids) do if LN.Puente.tieneCuerpo(id) then presentes[#presentes + 1] = id end end
    local meta = s.regreso and "casa" or rumbo(ids)
    if v.datos then
        if #presentes > 0 then
            local c = LN.Puente.salidaDe(presentes[1])
            if LN.Puente.ponerCoche(v.datos, c.x, c.y) then
                LN.Puente.olvidarCoche(v, v.ids)
                v.datos, v.pagado = nil, nil
                return
            end
        end
        return lejos(s, ids, meta)
    end
    local en = LN.Puente.cocheEn(v)
    if not en then return end
    if #presentes == 0 then guardar(s, meta) return end
    if meta and not (s.volver and meta == "zona") and IsoUtils.DistanceTo(en.x, en.y, v[meta].x, v[meta].y) > CERCA then subir(s, meta, presentes) end
end

--- Lo que alguien acaba de encontrar pasa al coche guardado, si vino en él.
function Viajes.cargar(s, id)
    local v = s.viaje
    if not (v and v.datos and v.fase == "fuera" and LN.Config.valor("CargarMaletero")) then return end
    for _, x in ipairs(v.ids) do if x == id then LN.Puente.cargarMaletero(v, id) end end
end

--- Ya no lo usa nadie. Si sigue guardado, espera donde quedó o en el punto dado hasta que se cargue.
function Viajes.soltar(s, donde)
    local v = s.viaje
    local clave = LN.Puente.claveViaje(v)
    if not v.datos or LN.Puente.repuesto(v) then
        local en = LN.Puente.cocheEn(v)
        if en then LN.Vehiculos.anotar(clave, en.x, en.y) end
        return dejarRemolque(v, en or donde)
    end
    donde = donde or v.datos
    dejarRemolque(v, donde)
    LN.Puente.olvidarCoche(v, v.ids)
    LN.Vehiculos.anotar(clave, donde.x, donde.y)
    table.insert(pendientes(), { datos = v.datos, x = donde.x, y = donde.y })
end

function Viajes.alCerrar(s, informe)
    local v = s.viaje
    if not v then return end
    informe.coche, informe.maletero = v.nombre, v.maletero and v.maletero.cosas or nil
    Viajes.soltar(s)
end

--- Pone los coches que esperan cuando su sitio se carga.
function Viajes.reponer()
    local t = pendientes()
    for i = #t, 1, -1 do if LN.Puente.ponerCoche(t[i].datos, t[i].x, t[i].y) then table.remove(t, i) end end
end

--- Da el coche a una salida recién creada. Devuelve ok y el motivo.
function Viajes.asignar(s, viaje)
    viaje.fase = "fuera"
    s.viaje = viaje
end

function Viajes.empezar()
    LN.Puente.vigilarViajes()
    LN.Puente.vigilarPiezas()
    LN.Salidas.alCerrar.viajes, LN.Salidas.alCargar = Viajes.alCerrar, Viajes.cargar
end

return Viajes
