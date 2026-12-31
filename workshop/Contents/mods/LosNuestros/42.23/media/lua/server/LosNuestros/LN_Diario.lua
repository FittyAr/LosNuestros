-- Diario de la comunidad: quién llegó, quién se fue, qué se hizo juntos y el recuerdo de los caídos.
--   datos = { desde, gente = { ["id"] = { nombre, desde, zombis, personas, arma } }, muertes = { ["id"] = { causa, x, y, z } },
--             notas = { { tipo, texto, fecha } }, caidos = { { ... } }, zombis = de quienes ya no están }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Avisos"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteDiario"
require "LosNuestros/LN_Notas"

local Diario = {}
LN.Diario = Diario

local NOTAS, CAIDOS = 150, 60 -- Lo que se conserva.

local function datos() return LN.Estado.datos().diario end
local function hora() return getGameTime():getWorldAgeHours() end
local function fecha()
    local g = getGameTime()
    return string.format("%02d/%02d", g:getDayPlusOne(), g:getMonth() + 1)
end
-- Lo que también sale en los avisos; lo demás ya se anuncia donde ocurre.
local AVISA = { llegada = "gente", marcha = "gente", vuelta = "gente", caida = "peligro", perdido = "peligro" }

local function activo() return LN.Config.valor("Diario") end
local function dias(desde, hasta) return math.max(0, math.floor((hasta - desde) / 24)) end

--- Apunta algo. accion: la del aviso, si también sale en ellos. El texto se guarda ya escrito: quien lo protagoniza puede faltar mañana.
function Diario.anotar(tipo, texto, accion)
    if AVISA[tipo] then LN.Avisos.anotar(texto, tipo == "caida", AVISA[tipo], accion) end
    if not activo() then return end
    local t = datos().notas
    table.insert(t, 1, { tipo = tipo, texto = texto, fecha = fecha() })
    while #t > NOTAS do table.remove(t) end
end

local function llega(id, h, primera)
    datos().gente[tostring(id)] = { nombre = h.nombre, desde = hora() }
    if not primera then Diario.anotar("llegada", LN.T("Diario_llegada", h.nombre), { va = "pagina", pagina = "ordenes", ids = { id } }) end
end

local function seFue(k, p)
    local d = datos()
    local m = d.muertes[k] or LN.Puente.muerteDe(k)
    d.gente[k], d.muertes[k] = nil, nil
    d.zombis = (d.zombis or 0) + (p.zombis or 0)
    if not m then Diario.anotar("marcha", LN.T("Diario_marcha", p.nombre)) return end
    LN.Notas.caido(p.nombre, m)
    -- «heridas» es que nadie vio más: si llevaba la infección, fue eso.
    local causa = m.causa == "heridas" and p.mordida and "infeccion" or m.causa
    table.insert(d.caidos, 1, { nombre = p.nombre, dias = dias(p.desde, hora()), fecha = fecha(), causa = causa, x = m.x, y = m.y, z = m.z, zombis = p.zombis or 0, personas = p.personas or 0, arma = p.arma })
    while #d.caidos > CAIDOS do table.remove(d.caidos) end
    Diario.anotar("caida", LN.T("Diario_caida", p.nombre, LN.T("Causa_" .. causa)), LN.Avisos.lugar(m, p.nombre))
end

--- Alguien pasa a ser el jugador: no se marchó. antes: cómo acabó el personaje anterior.
function Diario.relevar(id, nombre, antes)
    local d, p = datos(), datos().gente[tostring(id)]
    d.gente[tostring(id)] = nil
    if p then d.zombis = (d.zombis or 0) + (p.zombis or 0) end
    if not activo() then return end
    antes.fecha, antes.personas = fecha(), 0
    table.insert(d.caidos, 1, antes)
    while #d.caidos > CAIDOS do table.remove(d.caidos) end
    Diario.anotar("relevo", LN.T("Diario_relevo", nombre, antes.nombre))
end

--- Compara el grupo con el de la última vez.
function Diario.repasar()
    if not activo() or not LN.Puente.tiene("diario") then return end
    local d, primera, siguen = datos(), datos().desde == nil, {}
    d.desde = d.desde or hora()
    for _, id in ipairs(LN.Puente.miembros()) do
        local k, h = tostring(id), LN.Puente.hazanas(id)
        siguen[k] = true
        if h then
            if not d.gente[k] then llega(id, h, primera) end
            local p = d.gente[k]
            if (p.perdido or nil) ~= h.perdido then Diario.anotar(h.perdido and "perdido" or "vuelta", LN.T(h.perdido and "Diario_perdido" or "Diario_vuelta", h.nombre)) end
            p.nombre, p.zombis, p.personas, p.arma, p.mordida, p.perdido = h.nombre, h.zombis, h.personas, h.arma, h.mordida, h.perdido
        end
    end
    local faltan = {}
    for k in pairs(d.gente) do if not siguen[k] then faltan[#faltan + 1] = k end end
    for _, k in ipairs(faltan) do seFue(k, d.gente[k]) end
end

local function alCerrar(s, informe)
    if s.origen ~= "mision" then return end
    if #informe.nombres > 0 then Diario.anotar("mision", LN.T("Diario_mision", table.concat(informe.nombres, ", "), tostring(informe.total)))
    elseif #informe.perdidos > 0 then Diario.anotar("mision", LN.T("Diario_misionMal", table.concat(informe.perdidos, ", "))) end
end

function Diario.ver()
    if not LN.Puente.tiene("diario") then return nil end
    Diario.repasar()
    local d = datos()
    local t = { apagado = not activo() or nil, dias = d.desde and dias(d.desde, hora()) or 0, zombis = d.zombis or 0, notas = LN.copiar(d.notas), caidos = LN.copiar(d.caidos), gente = {} }
    for _, p in pairs(d.gente) do
        t.zombis = t.zombis + (p.zombis or 0)
        t.gente[#t.gente + 1] = { nombre = p.nombre, dias = dias(p.desde, hora()), zombis = p.zombis or 0, personas = p.personas or 0, arma = p.arma }
    end
    table.sort(t.gente, function(a, b) if a.zombis ~= b.zombis then return a.zombis > b.zombis end return a.nombre < b.nombre end)
    return t
end

local escucha = false
function Diario.empezar()
    LN.Salidas.alCerrar.diario = alCerrar
    if not escucha and LN.Puente.tiene("diario") then
        escucha = true
        LN.Puente.alMorir(function(id, m) if datos().gente[tostring(id)] then datos().muertes[tostring(id)] = m end end)
    end
    Diario.repasar()
end

return Diario
