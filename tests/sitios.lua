-- Buscar sitio a lo guardado: que se elija el mismo que elegiría LOS, sin repasar todas las marcas por cada objeto.
return function(J)
local M = {}
local COMIDA = { dryfood = true, freshfood = true, usefirst = true }

function M.mods(L)
    local St = L.Storage
    St.isAnimalFeed = function(it) return it.pienso == true end
    St.perishable = St.perishable or function(tipo) return tipo == "freshfood" or tipo == "usefirst" end
    St.coldFirst = St.coldFirst or function() return "fridge" end
    St.nearestCold = St.nearestCold or function() return nil end
    L.Tidy.need, L.Tidy.step = function() return 0 end, function() return false end
    L.Auto.Medic = { isInjured = function() return false end, findPatient = function() J.llamadas[#J.llamadas + 1] = { "paciente" } return nil end }
end

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local L, St, marcas, frios, guardado

    -- Un almacén al azar: marcas con uno o varios tipos, unas privadas, otras sin mueble, de cocina o fuera de la base.
    local semilla = 7
    local function azar(n) semilla = (semilla * 16807) % 2147483647 return semilla % n + 1 end
    local TIPOS = { "dryfood", "freshfood", "usefirst", "tools", "clothing", "ammo", "pistol", "trash" }
    local function pon(n)
        marcas, frios = {}, {}
        for i = 1, n do
            local t = {}
            for _ = 1, azar(2) do t[TIPOS[azar(#TIPOS)]] = true end
            if azar(6) == 1 then t.anything = true end
            marcas["m" .. i] = { x = azar(40), y = azar(40), types = t, private = azar(9) == 1 or nil, caja = azar(9) > 1 and { n = i, cocina = azar(9) == 1 } or nil }
        end
        for i = 1, azar(4) - 1 do frios[i] = { obj = "frio" .. i, c = { n = 1000 + i }, sq = "sq", x = azar(40), y = azar(40) } end
    end
    -- La regla, escrita de la forma más simple: se miran todas.
    local function comoLOS(tipo, x, y, it, salta)
        local orden = {}
        for _, m in pairs(marcas) do
            local t = m.types
            local r = t[tipo] and 1 or (COMIDA[tipo] and (t.dryfood or t.freshfood or t.usefirst) or St.PARENT[tipo] and t[St.PARENT[tipo]]) and 2 or t.anything and 3
            if r and not m.private and m.x <= 35 and m.caja and not m.caja.cocina and not (salta and salta(m.caja)) then orden[#orden + 1] = { r, (m.x - x) ^ 2 + (m.y - y) ^ 2, m.caja } end
        end
        table.sort(orden, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
        local e = orden[1]
        if St.perishable(tipo) and (not e or e[1] ~= 1) then
            local t = {} for _, f in ipairs(frios) do if not (salta and salta(f.c)) then t[#t + 1] = f end end
            local f = St.nearestCold(t, x, y) if f then return nil, "cold", f.c end
        end
        return e and e[2], e and ({ "marked", "food", "anything" })[e[1]], e and e[3]
    end
    local function empieza()
        P.base() L = P.L() St = L.Storage guardado = {}
        for _, k in ipairs({ "marks", "boxOfMark", "inBase", "cooksIn", "coldPlaces", "nearestCold", "PARENT", "placeFor" }) do guardado[k] = St[k] or false end
        St.PARENT = { pistol = "ammo" }
        St.marks, St.inBase = function() return marcas end, function(x) return x <= 35 end
        St.boxOfMark = function(m) J.miradas = (J.miradas or 0) + 1 if m.caja then return m, m.caja, "sq" end end St.cooksIn = function(c) return c.cocina == true end
        St.coldPlaces = function() return frios end
        St.nearestCold = function(t, x, y) local b, d for _, e in ipairs(t) do local q = (e.x - x) ^ 2 + (e.y - y) ^ 2 if not d or q < d then b, d = e, q end end return b end
        L.lnSitios = nil LN.Puente.acelerarSitios()
    end
    local function acaba() for k, v in pairs(guardado) do St[k] = v or nil end LN.Puente.olvidarSitios() P.fueraBase() end

    prueba("sitios: elige el mismo sitio que LOS en miles de casos", function()
        empieza()
        for _ = 1, 150 do
            pon(azar(40)) J.reloj = J.reloj + 1000
            for _ = 1, 20 do
                local tipo, x, y = TIPOS[azar(#TIPOS)], azar(40), azar(40) local impar = azar(3) == 1 and function(c) return c.n % 2 == 1 end or nil
                local d, como, caja = comoLOS(tipo, x, y, nil, impar) local m, c, _, como2 = St.placeFor(tipo, x, y, nil, impar)
                igual(como2, como) if como == "cold" then igual(c, caja) elseif como then igual((m.x - x) ^ 2 + (m.y - y) ^ 2, d) end
            end
        end
        igual(St.placeFor(nil, 1, 1), nil) pon(5) J.reloj = J.reloj + 1000 igual(St.placeFor("tools", 1, 1, J.cosa("Base.IDcard", "x", 1)), nil, "los documentos no se guardan") acaba()
    end)

    prueba("sitios: con muchas marcas no abre cada mueble por cada objeto", function()
        empieza() pon(150) J.reloj, J.miradas = J.reloj + 1000, 0 for i = 1, 400 do St.placeFor(TIPOS[i % #TIPOS + 1], 5, 5) end
        igual(J.miradas <= 150, true, "miradas: " .. J.miradas) marcas = { a = { x = 1, y = 1, types = { tools = true }, caja = { n = 1 } } } igual(St.placeFor("tools", 1, 1), marcas.a, "una lista nueva vale en el acto") acaba()
    end)

    prueba("sitios: el repaso de LOS descansa dentro de una caja y acaba la cuenta", function()
        empieza() local c = J.bolsa("crate") for i = 1, 300 do c:AddItem(J.cosa("Base.Cosa" .. i, "x", 1)) end
        for _, it in ipairs(c.t) do it.getContainer = function() return c end end
        local de, co, cuenta = St.typeOf, nil, 0 St.typeOf = function() J.reloj = J.reloj + 1 return "tools" end
        L.Tidy.need = function() if not co then cuenta = 0 co = coroutine.create(function() for i = 0, c:getItems():size() - 1 do if St.typeOf(c:getItems():get(i)) then cuenta = cuenta + 1 end end return cuenta end) end
            local ok, n = coroutine.resume(co) if not ok then J.cortes = (J.cortes or 0) + 1 co = nil error(n, 0) end if coroutine.status(co) == "dead" then co = nil return type(n) == "table" and #n or n end return -1 end
        L.lnSitios = nil LN.Puente.acelerarSitios() local resume, tipo, estado = coroutine.resume, St.typeOf, coroutine.status J.cortes = nil
        local veces, peor, r = 0, 0, -1 while r == -1 and veces < 500 do local a = J.reloj r = L.Tidy.need() peor = math.max(peor, J.reloj - a) veces = veces + 1 end
        igual(r, 300) assert(peor <= 9, "en un fotograma: " .. peor) assert(veces > 20) igual(coroutine.resume == resume, true) igual(St.typeOf == tipo, true)
        J.reloj = J.reloj + 30000 L.Tidy.need() for _ = 1, 50 do c:Remove(c.t[1]) end igual(L.Tidy.need(), 0, "se llevaron algo: se deja") r = -1 for _ = 1, 500 do if r == -1 then r = L.Tidy.need() end end igual(r, 250, "y luego se repite")
        -- Nada de error() para dejarlo: en modo debug el juego se detiene en el depurador.
        igual(J.cortes, nil) igual(coroutine.status == estado and coroutine.resume == resume, true)
        St.typeOf = de acaba()
    end)

    prueba("sitios: sin heridos no se buscan vendas", function()
        empieza() local Me = L.Auto.Medic J.llamadas = {} Me.findPatient(1, {}, J.reloj) igual(#llamadas("paciente"), 0) Me.findPatient(1, {}, J.reloj, 2) igual(#llamadas("paciente"), 1, "si se manda a uno, siempre")
        Me.isInjured = function(n) return n == L.Bodies.byId[2] end J.reloj = J.reloj + 2000 Me.findPatient(1, {}, J.reloj) igual(#llamadas("paciente"), 2) acaba()
    end)
end

return M
end
