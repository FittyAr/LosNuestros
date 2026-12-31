-- Quién se encarga de cada tarea cuando nadie lo fijó a mano. Solo la cuenta: los datos los trae LN_PuenteRoles.
-- Enhanced mira cada tarea por separado, y la misma persona puede acabar con tres "lo primero" y otra tarea sin nadie.
-- Aquí se reparten entre todos: cada tarea tiene un encargado y, si admite varios, un apoyo.
--   gente   { { id, esta, hace = { tarea = { nivel, afin, oficio, fija } } } }   sin hace[tarea], no puede
--   tareas  { { id, esencial, varios, suelta } }   suelta: se hace al no quedar nada más, no cuenta como carga
-- Causas: "tuya" (la fijaste en primer lugar), "sabe" (quien mejor la hace con hueco), "nadie" (nadie sabe y tenía menos encargos),
-- "apoyo", "ayuda" (la lleva otro) y "ultimo".

local Reparto = {}
LN.Reparto = Reparto

local BUENO = 3    -- Desde este nivel se le da bien.
local PRIMERAS = 2 -- Cuántas tareas pueden ser "lo primero" para una persona.

-- El mejor para una tarea entre quienes tienen menos encargos. tope: no más de tantos.
local function elegir(tarea, estan, carga, tope, menos)
    local mejor
    for _, p in ipairs(estan) do
        local h = p.hace[tarea.id]
        if h and h.fija == nil and p ~= menos and carga[p] < tope then
            local m = mejor and mejor.hace[tarea.id]
            if not m or carga[p] < carga[mejor] or (carga[p] == carga[mejor] and h.afin > m.afin) then mejor = p end
        end
    end
    return mejor
end

--- { [id] = { tarea = 1 a 4 } }, y por qué: { [id] = { tarea = causa } }, { tarea = id de quien la lleva }. Las que no puede hacer quedan fuera.
function Reparto.hacer(gente, tareas)
    local estan, carga, encargos, encargado, r, causa, lleva = {}, {}, {}, {}, {}, {}, {}
    for _, p in ipairs(gente) do
        if p.esta then estan[#estan + 1] = p end
        carga[p], encargos[p], r[p.id], causa[p.id] = 0, {}, {}, {}
    end
    if #estan == 0 then estan = gente end

    -- Lo que el jugador ya puso en primer lugar queda cubierto.
    local pendientes = 0
    for _, t in ipairs(tareas) do
        for _, p in ipairs(estan) do
            local h = p.hace[t.id]
            if h and h.fija == 1 and not encargado[t.id] then
                encargado[t.id], causa[p.id][t.id] = p, "tuya"
                if not t.suelta then carga[p] = carga[p] + 1 end
            end
        end
        if not encargado[t.id] and not t.suelta then pendientes = pendientes + 1 end
    end
    local tope = math.max(PRIMERAS, math.ceil(pendientes / math.max(1, #estan)))
    local function encargar(t, p, porque)
        encargado[t.id], causa[p.id][t.id] = p, porque
        if not t.suelta then carga[p] = carga[p] + 1 end
        table.insert(encargos[p], t)
    end

    -- Primero, a quien se le da bien: de más a menos.
    local parejas = {}
    for i, t in ipairs(tareas) do
        for j, p in ipairs(estan) do
            local h = p.hace[t.id]
            if h and h.fija == nil and (h.nivel > 0 or h.oficio) then parejas[#parejas + 1] = { t = t, p = p, afin = h.afin, orden = i * 1000 + j } end
        end
    end
    table.sort(parejas, function(a, b)
        if a.afin ~= b.afin then return a.afin > b.afin end
        return a.orden < b.orden
    end)
    for _, x in ipairs(parejas) do
        if not encargado[x.t.id] and (x.t.suelta or carga[x.p] < tope) then encargar(x.t, x.p, "sabe") end
    end
    -- Después, lo que no sabe hacer nadie: a quien tenga menos. Lo esencial, antes.
    for vuelta = 1, 2 do
        for _, t in ipairs(tareas) do
            if not encargado[t.id] and (vuelta == 2 or t.esencial) then
                local p = elegir(t, estan, carga, math.huge)
                if p then encargar(t, p, "nadie") end
            end
        end
    end

    for p, suyas in pairs(encargos) do
        -- Lo esencial y lo que mejor sabe, por delante.
        local function peso(t) return (t.esencial and 100 or 0) + p.hace[t.id].afin end
        table.sort(suyas, function(a, b)
            if peso(a) ~= peso(b) then return peso(a) > peso(b) end
            return a.id < b.id
        end)
        local unos = 0
        for _, t in ipairs(suyas) do
            local h = p.hace[t.id]
            local sabe = h.oficio or h.nivel >= BUENO
            if t.suelta then r[p.id][t.id] = sabe and 2 or 3
            elseif (t.esencial or sabe) and unos < PRIMERAS then unos, r[p.id][t.id] = unos + 1, 1
            else r[p.id][t.id] = 2 end
        end
    end
    for _, t in ipairs(tareas) do
        if t.varios and not t.suelta then
            local p = elegir(t, estan, carga, math.huge, encargado[t.id])
            if p and not r[p.id][t.id] then r[p.id][t.id], causa[p.id][t.id], carga[p] = 2, "apoyo", carga[p] + 1 end
        end
    end
    -- El resto: se ayuda en lo que se sabe y en lo esencial, sin adelantarlo a lo propio.
    for _, p in ipairs(gente) do
        for _, t in ipairs(tareas) do
            local h = p.hace[t.id]
            if h and not r[p.id][t.id] then
                local ayuda = not t.suelta and (t.esencial or h.oficio or h.nivel > 0)
                r[p.id][t.id], causa[p.id][t.id] = ayuda and 3 or 4, causa[p.id][t.id] or (ayuda and "ayuda" or "ultimo")
            end
        end
    end
    for tarea, p in pairs(encargado) do lleva[tarea] = p.id end
    return r, causa, lleva
end

return Reparto
