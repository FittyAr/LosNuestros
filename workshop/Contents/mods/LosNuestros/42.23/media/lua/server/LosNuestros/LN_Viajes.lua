-- El coche de una misión. Cerca de ti suben y conducen de verdad; cuando se alejan, el coche se guarda y
-- viaja como dato hasta que alguien del grupo vuelve a aparecer cerca.
--   viaje = { clave, modelo, nombre, conductor, ids, casa, zona, fase, meta, datos, maletero, remolque, tramo, final, calle, marcha, reloj }
-- Fases: "fuera" (nadie al volante), "subiendo", "conduciendo" y "apie" (ya no se usa el coche).

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuentePiezas"
require "LosNuestros/LN_PuenteTrayecto"
require "LosNuestros/LN_PuenteAparcar"
require "LosNuestros/LN_Vehiculos"
require "LosNuestros/LN_Lugares"

local Viajes = {}
LN.Viajes = Viajes

local CERCA = 40        -- Por menos de esto no merece la pena el coche.
local INTENTOS = 3
local QUIETO = 4          -- Moverse menos casillas que estas es seguir parado.
local PASOS_OCULTO, PASOS_VISTO = 10, 30 -- Repasos de dos segundos sin moverse antes de salir sin conducir.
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
    r.datos.lnMeta = v.datos and LN.copiar(v.datos.lnMeta) or nil
    v.remolque = nil
    LN.Vehiculos.anotar(LN.Puente.claveViaje(r), en.x, en.y)
end

--- A qué punto conducir: quien vuelve a la base deja el vehículo en un aparcamiento o en la calle, no en mitad del terreno.
local function destino(s)
    local v = s.viaje
    local m = v[v.meta]
    if s.regreso and v.meta == "casa" then return LN.Lugares.dondeDejarlo(v, m.x, m.y) end
    return m
end

-- callado: ya se ha dicho, o no es noticia.
local function aPie(s, porque, callado)
    s.viaje.fase = "apie"
    if not callado then LN.Puente.anunciar("salida", LN.T("Viaje_APie")) end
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
    -- Una misión lo devuelve donde estaba; quien vuelve a la base lo aparca donde convenga.
    v.datos.lnMeta = { x = v.casa.x, y = v.casa.y, mismo = not s.regreso or nil }
    return true
end

--- Se han perdido de vista: el coche se guarda y siguen como datos.
local function seVan(s, meta)
    local v = s.viaje
    if not guardar(s, meta) then return aPie(s, "no se pudo guardar el coche") end
    local van = {}
    for _, id in ipairs(gente(s)) do van[id] = true end
    LN.Puente.viajan(v, v.ids, van)
    if s.regreso and LN.Config.valor("AvisarSalidas") then
        local en = LN.Puente.dondeEsta(v.conductor)
        local s2 = en and LN.Puente.duracion(IsoUtils.DistanceTo(en.x, en.y, v.casa.x, v.casa.y)) or 0
        LN.Puente.anunciar("salida", LN.T("Regreso_Sale", v.nombre, tostring(math.max(1, math.floor(s2 / 60 + 0.5)))))
    end
end

--- No arrancan o se han atascado: siguen el viaje como si ya se hubieran alejado. Devuelve si pudo ser.
local function salirSinConducir(s, meta)
    local v = s.viaje
    if not (LN.Config.valor("SalirSinConducir") and LN.Puente.tiene("salir") and LN.Puente.cocheArranca(v)) then return false end
    local p = LN.Puente.puntoDeSalida(v, v[meta].x, v[meta].y)
    if not p then return false end
    LN.Puente.recogerRemolque(v)
    for _, id in ipairs(gente(s)) do if LN.Puente.tieneCuerpo(id) and not LN.Puente.llevar(id, p) then return false end end
    LN.info("%s %d: salen sin conducir desde %d,%d", s.regreso and "Regreso" or "Mision", s.n, p.x, p.y)
    seVan(s, meta)
    return true
end

local function alTerminar(s, ok, motivo)
    local v = s.viaje
    if v.fase ~= "subiendo" and v.fase ~= "conduciendo" then return end
    local meta = v.meta
    bajar(s)
    v.fase = "fuera"
    if SE_FUERON[motivo] then return seVan(s, meta) end
    local en = LN.Puente.cocheEn(v)
    local llego = en ~= nil and IsoUtils.DistanceTo(en.x, en.y, v[meta].x, v[meta].y) <= CERCA * 2
    if ok then
        if not llego then v.intentos = 0 end -- Acabó un tramo: vuelven a subir para el siguiente.
    elseif en and not llego and LN.Puente.tieneCuerpo(v.conductor) then
        v.atascado = motivo -- LOS todavía está cerrando el trayecto: se decide en el próximo repaso.
    else
        aPie(s, motivo, llego) -- Aparcar mal delante de la meta no es noticia.
    end
end

local function subir(s, meta, ids)
    local v = s.viaje
    v.intentos = (v.intentos or 0) + 1
    if v.intentos > INTENTOS then return aPie(s, "demasiados intentos") end
    local r = LN.Puente.quienVa(v, ids)
    if not r then return end
    v.conductor, v.meta, v.fase = r.conductor, meta, "subiendo"
    local a = destino(s)
    LN.Puente.guiar(v, a.x, a.y) -- El camino se busca mientras suben.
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
    local a = destino(s)
    LN.Puente.guiar(v, a.x, a.y) -- Una guía que nadie pide se olvida.
    if #faltan > 0 and getTimestampMs() < (s.esperaHasta or 0) then return end
    if not LN.Puente.sentado(v, v.conductor) then return end -- LOS se rinde solo si no llega al volante.
    for _, p in ipairs(faltan) do
        LN.Puente.bajarA(p.id)
        LN.Puente.reponerOrden(p.id, p.orden)
        p.viajando, p.orden = nil, nil
        p.andando = s.regreso or nil -- Que el coche no reaparezca a su lado.
    end
    v.fase, v.marcha = "conduciendo", nil
    LN.Puente.recogerRemolque(v)
    LN.Puente.conducir(v, a.x, a.y)
end

--- Pide el tramo siguiente y, si no se mueven, los da por salidos.
local function conduciendo(s)
    local v, en = s.viaje, LN.Puente.cocheEn(s.viaje)
    local meta = v[v.meta]
    if not en then return end
    local a = destino(s)
    LN.Puente.seguirTramo(v, a.x, a.y)
    local m = v.marcha
    if not m or IsoUtils.DistanceTo(m.x, m.y, en.x, en.y) > QUIETO then
        v.marcha = { x = en.x, y = en.y, pasos = 0 }
        return
    end
    m.pasos = m.pasos + 1
    if m.pasos < (LN.Puente.cocheALaVista(v) and PASOS_VISTO or PASOS_OCULTO) or IsoUtils.DistanceTo(en.x, en.y, meta.x, meta.y) <= CERCA * 2 then return end
    m.pasos = 0
    if not (LN.Config.valor("SalirSinConducir") and LN.Puente.puntoDeSalida(v, meta.x, meta.y)) then return end
    local cual = v.meta
    bajar(s)
    v.fase = "fuera"
    if not salirSinConducir(s, cual) then aPie(s, "no arrancan") end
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
    if meta and LN.Puente.tiene("salir") then LN.Puente.adelantar(v, ids, v[meta], getTimestampMs()) end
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
        else return conduciendo(s) end
    end
    if v.atascado then
        local motivo, cual = v.atascado, v.meta
        v.atascado = nil
        if v.fase == "fuera" and salirSinConducir(s, cual) then return end
        return aPie(s, motivo)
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
    LN.Puente.vigilarAparcar(LN.Lugares.aparcar)
    LN.Salidas.alCerrar.viajes, LN.Salidas.alCargar = Viajes.alCerrar, Viajes.cargar
end

return Viajes
