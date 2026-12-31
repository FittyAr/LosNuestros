-- Adaptador, parte de los platos. LOS solo hace un plato si coincide todo cerca de la cocina y nunca añade nada a la pasta,
-- la pizza o las tartas. Aquí se prepara un trabajo de cocina suyo (br.cookJob) con ingredientes de toda la base y se
-- encadenan los pasos: abrir latas, agua, masa, ingredientes y fuego. Andar, recoger, cocinar y servir lo sigue haciendo LOS.

require "Fluids/ISFluidTransferAction"
require "LosNuestros/LN_PlatosLista"
require "LosNuestros/LN_PuenteCocina"
require "LosNuestros/LN_PuenteMesa"

local Puente = LN.Puente
local Lista = LN.PlatosLista
local function los() return LastOnesStanding end

local FOTO_MS, TROZO = 20000, 3   -- Cada cuánto se mira lo guardado, y milisegundos por fotograma.
local ESPECIAS, LATAS, PASOS = 2, 3, 10
local RESERVA = 1                 -- Litros de agua guardada por persona que no se gastan en cocinar.
local LEJOS_AGUA = 40
local XP = 3
local SIEMPRE = 1000000           -- Días de lo que no caduca, para ordenar.
local POTENCIA, MINUTOS = 100, 100

local FAMILIA, DE = {}, {}        -- Por su id, y qué familia da cada objeto.
for _, fam in ipairs(Lista.LISTA) do
    FAMILIA[fam.id] = fam
    for _, tipo in ipairs(fam.da) do DE[tipo] = fam.id end
end

-- Las recetas del juego ------------------------------------------------------------------------------------------------

local porFamilia = nil
--- { { r, base, da } } de una familia. Se leen una vez.
local function recetas(id)
    if not porFamilia then
        porFamilia = {}
        local todas = RecipeManager.getAllEvolvedRecipes()
        for i = 0, todas:size() - 1 do
            local r = todas:get(i)
            local da, base = r:getFullResultItem(), r:getBaseItem()
            local fam = DE[da]
            if fam then
                porFamilia[fam] = porFamilia[fam] or {}
                table.insert(porFamilia[fam], { r = r, da = da, tipos = {}, base = string.find(base, ".", 1, true) and base or "Base." .. base })
            end
        end
    end
    return porFamilia[id] or {}
end

local muestras = {}
local function muestra(tipo)
    if muestras[tipo] == nil then muestras[tipo] = instanceItem(tipo) or false end
    return muestras[tipo]
end

-- Si esa receta admite ese objeto y no pide que esté cocinado antes. Lo primero depende solo del tipo y se pregunta una vez.
local function admite(r, it, tipo)
    tipo = tipo or it:getFullType()
    if r.tipos[tipo] == nil then r.tipos[tipo] = r.r:getItemRecipe(it) ~= nil end
    return r.tipos[tipo] and r.r:needToBeCooked(it)
end

local function receta(n) return getScriptManager():getCraftRecipe(n) end

--- Si esa persona sabe hacer esa receta, o no hay que aprenderla.
function Puente.sabeReceta(id, n)
    local npc, r = los().Bodies.byId[id], receta(n)
    return npc ~= nil and r ~= nil and (not r:needToBeLearn() or npc:isRecipeActuallyKnown(r))
end

--- Todas las recetas de cocina que hay que aprender: { nombre }.
function Puente.recetasDeCocina()
    local t = {}
    for n in pairs(Puente.tiene("platos") and los().Kitchen.LEARNED or {}) do t[#t + 1] = n end
    table.sort(t)
    return t
end

--- Quien conoce una receta de cocina se la explica a los demás. Devuelve a cuántos.
function Puente.explicarCocina(n, jugador) return Puente.explicarReceta(n, receta(n), jugador) end

-- Lo guardado ----------------------------------------------------------------------------------------------------------

local ETIQUETAS, UTILES = { "CAN_OPENER", "SHARP_KNIFE" }, {}
do
    local puestas = {}
    for _, paso in pairs(Lista.PASOS) do
        for _, q in ipairs(paso.pide) do
            for _, tipo in ipairs(q) do UTILES[tipo] = true end
            if q.etiqueta and not puestas[q.etiqueta] then
                puestas[q.etiqueta] = true
                ETIQUETAS[#ETIQUETAS + 1] = q.etiqueta
            end
        end
    end
end

local fichas = {}
-- Lo que no cambia de un tipo de objeto a otro, para no preguntarlo cada vez.
local function ficha(it)
    local tipo = it:getFullType()
    local f = fichas[tipo]
    if not f then
        f = { tipo = tipo, comida = instanceof(it, "Food"), agua = it:getFluidContainer() ~= nil, etiquetas = {} }
        for _, e in ipairs(ETIQUETAS) do
            if ItemTag[e] and it:hasTag(ItemTag[e]) then
                f.etiquetas[e], f.sirve = true, true
            end
        end
        f.sirve = f.sirve or f.comida or f.agua or UTILES[tipo] == true
        fichas[tipo] = f
    end
    return f
end

local function aguaLimpia(it)
    local fc = it:getFluidContainer()
    return fc ~= nil and not fc:isEmpty() and fc:isPureFluid(Fluid.Water) and fc:getAmount() or 0
end

-- Comida que se puede gastar: ni pasada, ni ya hecha un plato, ni apartada por el jugador.
local function gastable(it, jugador)
    local L = los()
    return not it:isBurnt() and not it:isRotten() and not it:isFrozen() and not it:haveExtraItems() and not it:isFavorite() and not (jugador and it:isNoRecipes(jugador))
        and not L.Cook.fetchSkip(it) and not L.Needs.vermin(it) and not L.Auto.isPoisonousItem(it)
end

local foto, haciendo, proxima = nil, nil, 0

local function apuntar(t, clave, x)
    t[clave] = t[clave] or {}
    table.insert(t[clave], x)
end

local function nuevaFoto()
    local f = { de = {}, con = {}, comida = {}, agua = {}, vacios = {}, caja = {}, cajas = {}, hechos = 0 }
    local jugador, sitios = getSpecificPlayer(0), {}
    for _, e in ipairs(Puente.contenedoresBase()) do if not los().Storage.cooksIn(e.c) then sitios[#sitios + 1] = e end end
    return Puente.recorrerCajas(sitios, function(e)
        local cosas, util = e.c:getItems(), false
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            local q = ficha(it)
            if q.sirve then
                local x = { it = it, tipo = q.tipo, c = e.c }
                util = true
                apuntar(f.de, q.tipo, x)
                for etiqueta in pairs(q.etiquetas) do apuntar(f.con, etiqueta, x) end
                if q.comida then
                    if (it:isCooked() or it:haveExtraItems()) and not it:isRotten() and not it:isBurnt() then f.hechos = f.hechos + 1 end
                    if gastable(it, jugador) then
                        x.dias = Puente.diasDeComida(it, e.c)
                        f.comida[#f.comida + 1] = x
                    end
                elseif q.agua and aguaLimpia(it) > 0 then f.agua[#f.agua + 1] = x
                elseif q.agua and it:getFluidContainer():isEmpty() then f.vacios[#f.vacios + 1] = x end
            end
        end
        f.caja[e.c] = e
        if util then f.cajas[#f.cajas + 1] = e end
    end, function() foto = f end)
end

--- Repasa lo guardado por partes. Devuelve el último recuento, que es otro cada vez, o nil si aún no hay.
function Puente.mirarPlatos(ahora)
    if not haciendo and ahora >= proxima then haciendo = nuevaFoto() end
    if haciendo and haciendo(ahora + TROZO) then haciendo, proxima = nil, ahora + FOTO_MS end
    return foto
end

function Puente.olvidarPlatos() foto, haciendo, proxima = nil, nil, 0 end

--- Platos ya hechos en la base, servidos incluidos.
function Puente.platosHechos()
    local mesa, jugador = nil, getSpecificPlayer(0)
    if jugador and Puente.tiene("mesa") then mesa = Puente.servidos(jugador) end
    return (foto and foto.hechos or 0) + (mesa and mesa.total or 0)
end

-- Elegir con qué -------------------------------------------------------------------------------------------------------

-- p: lo que lleva hecho quien cocina: { cosas = { [objeto] = true }, latas, pasos }. Lo suyo va antes que lo guardado.
local function sigue(x) return x.c:contains(x.it) end

local function primero(lista, p, vale)
    for _, x in ipairs(lista or {}) do if not p.cosas[x.it] and sigue(x) and (not vale or vale(x.it)) then return x.it end end
    return nil
end

local function suyo(npc, p, vale)
    local inv = npc:getInventory()
    for it in pairs(p.cosas) do if inv:containsRecursive(it) and vale(it) then return it end end
    return nil
end

-- Si algo sirve de base: un recipiente vacío (o con agua limpia, si la receta lleva agua) o una masa sin nada.
local function sirveBase(r, it)
    if it:getFullType() ~= r.base or it:isFavorite() or it:haveExtraItems() then return false end
    if instanceof(it, "Food") then return not (it:isBurnt() or it:isRotten() or it:isFrozen()) and (it:isCooked() ~= true or r.base ~= r.da) end
    local fc = it:getFluidContainer()
    if r.r:getMinimumWater() > 0 then return fc ~= nil and (fc:isEmpty() or fc:isPureFluid(Fluid.Water)) end
    return fc == nil or fc:isEmpty()
end

-- Los ingredientes para esa receta: primero lo que antes caduca, sin repetir mientras se pueda; lo que no caduca, solo para
-- llegar al mínimo. Devuelve los que alimentan y las especias.
local function ingredientes(npc, fam, r, p, salvo)
    local inv, t = npc and npc:getInventory(), {}
    local function mira(x)
        local it = x.it
        if it == salvo or p.gasta and p.gasta[it] or not admite(r, it, x.tipo) or not fam.fuego and it:isbDangerousUncooked() and not it:isCooked() then return end
        t[#t + 1] = x
    end
    for it in pairs(p.cosas) do if instanceof(it, "Food") and inv and inv:containsRecursive(it) and gastable(it) then mira({ it = it, tipo = it:getFullType(), dias = -1 }) end end
    for _, x in ipairs(foto.comida) do if not p.cosas[x.it] and (not npc or sigue(x)) then mira(x) end end
    table.sort(t, function(a, b)
        local da, db = a.dias or SIEMPRE, b.dias or SIEMPRE
        if da ~= db then return da < db end
        return a.tipo < b.tipo
    end)
    local van, especias, visto, puesto = {}, {}, {}, {}
    local tope = math.min(LN.Config.valor("IngredientesPlato"), r.r:getMaxItems())
    for vuelta = 1, 2 do
        for _, x in ipairs(t) do
            local nuevo = not visto[x.tipo]
            if x.it:isSpice() then
                if vuelta == 1 and nuevo and #especias < ESPECIAS then
                    especias[#especias + 1], visto[x.tipo] = x, true
                end
            elseif not puesto[x.it] and #van < tope and (nuevo or vuelta == 2) and (x.dias or #van < fam.minimo) then
                van[#van + 1], visto[x.tipo], puesto[x.it] = x, true, true
            end
        end
    end
    return van, especias
end

local function abridor(npc, p, etiqueta)
    local tag = ItemTag[etiqueta]
    local function vale(it) return it:hasTag(tag) and not it:isBroken() and not (etiqueta == "SHARP_KNIFE" and it:isDull()) end
    return npc and (suyo(npc, p, vale) or npc:getInventory():getFirstEvalRecurse(vale)) or primero(foto.con[etiqueta], p, vale)
end

-- Latas guardadas que valdrían para esa receta: { { it, receta, util } }.
local function latasPara(npc, r, p)
    local t = {}
    local abre, corta = abridor(npc, p, "CAN_OPENER"), abridor(npc, p, "SHARP_KNIFE")
    for _, l in ipairs(Lista.LATAS) do
        local n, util = nil, nil
        if l[4] then n = "OpenCannedFood2"
        elseif abre then n, util = "OpenCannedFood", abre
        elseif corta and not l[3] then n, util = "OpenCannedFoodWithKnifeOrSharpStoneFlake", corta end
        local it = n and primero(foto.de[l[1]], p, function(x) return not x:isFavorite() and not x:isRotten() end)
        local abierta = it and muestra(l[2])
        if abierta and admite(r, abierta, l[2]) then t[#t + 1] = { it = it, receta = n, util = util } end
    end
    return t
end

local function abrir(l) return { r = { n = l.receta, store = true }, recipe = receta(l.receta), items = l.util and { l.util, l.it } or { l.it }, urg = 0, lnLata = true } end

-- Si un objeto sirve para eso que pide un paso.
local function cumple(q, it)
    for _, tipo in ipairs(q) do if it:getFullType() == tipo then return true end end
    return q.etiqueta ~= nil and it:hasTag(ItemTag[q.etiqueta])
end

local function hay(q, p)
    for _, tipo in ipairs(q) do if primero(foto.de[tipo], p) then return true end end
    if q.etiqueta and primero(foto.con[q.etiqueta], p) then return true end
    for it in pairs(p.cosas) do
        if it:getContainer() ~= nil and cumple(q, it) then return true end -- Lo gastado ya no está en ningún sitio.
    end
    return false
end

-- El plan que LOS haría de una sola receta, con lo de toda la base. Lo que sale se guarda aunque no sea comida: una masa no lo es.
local function planear(npc, n)
    local K, copia, cajas = los().Kitchen, { n = n, store = true }, { npc:getInventory() }
    for _, e in ipairs(K.RECIPES) do if e.n == n then copia.fill, copia.learn, copia.cook = e.fill, e.learn, e.cook end end
    for _, e in ipairs(foto.cajas) do cajas[#cajas + 1] = e.c end
    local todas = K.RECIPES
    K.RECIPES = { copia }
    local ok, plan = LN.cada("Planear " .. n, K.plan, npc, cajas, getTimestampMs(), nil)
    K.RECIPES = todas
    return ok and plan or nil
end

-- Si a una masa solo le falta el agua, LOS devuelve un plan con el recipiente y la harina, sin lo demás. Aquí se completa,
-- con el agua en algo que no sea el cuenco donde se amasa.
local function completar(npc, plan, n, p)
    local litros = plan.fill and plan.r.fill.anyWater
    if not litros then return plan end
    local items, usado = {}, {}
    local function sirve(it) return not usado[it] and not it:isFavorite() and not (instanceof(it, "Food") and it:isRotten()) end
    for _, q in ipairs(Lista.PASOS[n].pide) do
        local function vale(it) return sirve(it) and cumple(q, it) end
        local it = suyo(npc, p, vale) or q.etiqueta and primero(foto.con[q.etiqueta], p, vale)
        for _, tipo in ipairs(q) do it = it or primero(foto.de[tipo], p, vale) end
        if not it then return nil end
        items[#items + 1], usado[it] = it, true
    end
    local function cabe(it)
        local fc = it:getFluidContainer()
        return sirve(it) and not instanceof(it, "Food") and fc ~= nil and fc:isEmpty() and fc:getCapacity() >= litros
    end
    plan.fill = suyo(npc, p, cabe) or primero(foto.vacios, p, cabe)
    if not plan.fill then return nil end
    items[#items + 1] = plan.fill
    plan.items = items
    return plan
end

-- El paso previo que toca, o nil y lo que falta.
local function paso(npc, n, p)
    for _, q in ipairs(Lista.PASOS[n].pide) do
        if not hay(q, p) then
            if q.de then return paso(npc, q.de, p) end
            return nil, "recipiente"
        end
    end
    local plan = planear(npc, n)
    plan = plan and completar(npc, plan, n, p)
    if plan then return plan end
    return nil, "ingredientes"
end

--- Lo que toca ahora: { craft }, { base, recipe, picks }, { hecho } si ya no hay más que añadir, o nil y por qué.
local function siguiente(npc, fam, p)
    local mejor, conBase, propia = nil, nil, nil
    for _, r in ipairs(recetas(fam.id)) do
        local function vale(it) return sirveBase(r, it) end
        local mia = suyo(npc, p, vale)
        local base = mia or primero(foto.de[r.base], p, vale)
        if base then
            local van, especias = ingredientes(npc, fam, r, p, base)
            conBase, propia = conBase or { r = r, base = base }, propia or mia
            if #van >= fam.minimo and (not mejor or #van > #mejor.van) then mejor = { r = r, base = base, van = van, especias = especias } end
        end
    end
    if mejor then
        local picks = {}
        for _, lista in ipairs({ mejor.van, mejor.especias }) do for _, x in ipairs(lista) do picks[#picks + 1] = x.it end end
        return { base = mejor.base, recipe = mejor.r.r, picks = picks }
    end
    local plan, falta = nil, "recipiente"
    if not conBase then
        for _, n in ipairs(fam.antes or {}) do
            plan, falta = paso(npc, n, p)
            if plan then break end
        end
        if not plan then return nil, falta end
        p.gasta = {}
        for _, it in ipairs(plan.items) do p.gasta[it] = true end
    end
    -- Antes de gastar nada, que alcance para terminar; si no, con latas.
    local listo = nil
    for _, r in ipairs(conBase and { conBase.r } or recetas(fam.id)) do
        local van = ingredientes(npc, fam, r, p, conBase and conBase.base)
        if #van >= fam.minimo then listo = listo or {} else
            local latas = p.latas < LATAS and latasPara(npc, r, p) or {}
            if #van + #latas >= fam.minimo then listo = listo or { lata = latas[1] } end
        end
    end
    p.gasta = nil
    if listo and listo.lata then
        -- luego: para lo que se abre; si eso no se podrá hacer, mejor no gastar la lata.
        return { craft = abrir(listo.lata), luego = plan and { craft = plan } or { base = conBase.base, recipe = conBase.r.r } }
    end
    if propia then return { hecho = propia } end
    if not listo or not plan then return nil, "ingredientes" end
    return { craft = plan }
end

-- Dónde cocinar --------------------------------------------------------------------------------------------------------

--- La cocina para esa familia: { tipo, obj, casilla }, false si no hace falta, o nil si no hay ninguna que valga.
local function cocinaPara(fam)
    if not fam.fuego then return false end
    local v = Puente.mejorCocina()
    if not v or not v.tipo or v.tipo == "singas" or v.tipo == "bajoTecho" then return nil end
    if v.tipo ~= "microondas" then return v end
    if not fam.micro or not LN.Config.valor("Microondas") or v.obj:Activated() or v.obj:isBroken() or not Puente.microondasVacio(v.obj) then return nil end
    return v
end

function Puente.hayFuegoPara(fam) return cocinaPara(FAMILIA[fam]) ~= nil end

-- El trabajo -----------------------------------------------------------------------------------------------------------

local function pideAgua(s)
    if s.craft then
        local f = s.craft.fill and s.craft.r.fill
        return f and (f.fluid == "water" or f.anyWater) and (Lista.PASOS[s.craft.r.n] or {}).agua or 0, s.craft.fill
    end
    if s.recipe:getMinimumWater() <= 0 or s.recipe:hasMinimumWater(s.base) then return 0 end
    local fc = s.base:getFluidContainer()
    return fc:getCapacity() * s.recipe:getMinimumWater() + 0.02 - fc:getAmount(), s.base
end

-- Agua guardada para esos litros, dejando la reserva del grupo: una lista de botellas o nil.
local function botellas(litros, salvo)
    local total, t, suma = 0, {}, 0
    for _, x in ipairs(foto.agua) do if x.it ~= salvo and sigue(x) then total = total + aguaLimpia(x.it) end end
    if total - litros < RESERVA * (#Puente.miembros() + 1) then return nil end
    for _, x in ipairs(foto.agua) do
        if suma < litros and x.it ~= salvo and sigue(x) then
            t[#t + 1], suma = x.it, suma + aguaLimpia(x.it)
        end
    end
    return t
end

local function recoger(npc, job, cosas)
    local inv, p = npc:getInventory(), job.lnPlato
    for _, it in ipairs(cosas) do
        p.cosas[it] = true
        local c = it:getContainer()
        local e = not inv:containsRecursive(it) and foto.caja[c]
        if e then
            local g = nil
            for _, otro in ipairs(job.gets) do if otro.c == c then g = otro end end
            if not g then
                g = { obj = e.obj, c = c, sq = e.sq, items = {} }
                job.gets[#job.gets + 1] = g
            end
            g.items[#g.items + 1] = it
        end
    end
end

-- Si se puede llenar lo que pide ese paso, y con qué botellas y litros si no hay de dónde sacarla.
local function agua(npc, s)
    local litros, recipiente = pideAgua(s)
    if litros <= 0 or los().Water.findSource(npc:getX(), npc:getY(), math.floor(npc:getZ()), LEJOS_AGUA, npc, 0) then return true end
    local t = botellas(litros, recipiente)
    return t ~= nil, t, litros
end

-- Deja el trabajo listo para el paso s. false si no hay agua.
local function poner(npc, job, s)
    local p, hayAgua = job.lnPlato, not s.luego or agua(npc, s.luego)
    if hayAgua then hayAgua, p.agua, p.litros = agua(npc, s) end
    if not hayAgua then return false end
    job.craft, job.before, job.kept, job.counter, job.stand, job.water, job.filled, job.poured, job.meal, job.added = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    job._losAutoBenchPrep, job._losAutoAddPrep = nil, nil -- Apuntes de Enhanced de a qué mesada se acercó en el paso anterior.
    job.items, job.stage, job.at, job.tries = {}, "gather", getTimestampMs(), 0
    if s.craft then
        job.craft = s.craft
        recoger(npc, job, s.craft.items)
        if s.craft.fill then recoger(npc, job, { s.craft.fill }) end
    else
        job.meal = { base = s.base, recipe = s.recipe, picks = s.picks }
        recoger(npc, job, { s.base })
        recoger(npc, job, s.picks)
    end
    if p.agua then
        local copia = {}
        for i, it in ipairs(p.agua) do copia[i] = it end
        recoger(npc, job, copia)
    end
    return true
end

local marcha = {} -- [id] = su trabajo.

--- Pone a esa persona a preparar un plato. Devuelve si empieza o por qué no: recipiente, ingredientes, agua, fuego o lena.
function Puente.hacerPlato(id, familia)
    local L, fam = los(), FAMILIA[familia]
    local npc, br, v = L.Bodies.byId[id], L.Brain.state[id], cocinaPara(fam)
    if not foto or not npc or not br or br.cookJob then return false, "ocupado" end
    if v == nil then return false, "fuego" end
    local p = { fam = familia, cosas = {}, latas = 0, pasos = 0 }
    local s, falta = siguiente(npc, fam, p)
    if not s then return false, falta end
    local job = { gets = {}, lnPlato = p, kind = "mesa" }
    if not poner(npc, job, s) then return false, "agua" end
    if v then
        job.stove, job.stoveContainer, job.stoveSquare = v.obj, v.obj:getContainer(), v.casilla
        job.kind = (v.tipo == "lena" or v.tipo == "gas") and "fire" or "stove"
        if job.kind == "fire" and L.Cook.fireGets(npc, v.obj, foto.cajas, job.gets) then
            for _, g in ipairs(job.gets) do for _, it in ipairs(g.items) do it:getModData().LOS_CookFire = nil end end
            return false, "lena"
        end
        if v.tipo == "microondas" then
            v.obj:setMaxTemperature(POTENCIA)
            v.obj:setTimer(MINUTOS * 60)
        end
    else
        -- En frío: la mesada más cercana a una cocina, funcione o no, o a lo primero que recoge.
        local cocina = Puente.mejorCocina()
        local horno = cocina and cocina.hornos[1]
        job.stoveSquare = horno and horno.casilla or job.gets[1] and job.gets[1].sq or npc:getSquare()
    end
    br.cookIdleUntil, br.cookJob, marcha[id] = nil, job, job
    LN.info("Platos: %s empieza %s", tostring(id), familia)
    return true
end

--- Quién prepara qué ahora: { [familia] = id }.
function Puente.platosEnMarcha()
    local t = {}
    for id, job in pairs(marcha) do t[job.lnPlato.fam] = id end
    return t
end

local function verter(npc, job, botella)
    local s = { craft = job.craft, base = job.meal and job.meal.base, recipe = job.meal and job.meal.recipe }
    local p, recipiente = job.lnPlato, job.craft and job.craft.fill or s.base
    local litros = math.min(p.litros, aguaLimpia(botella))
    if litros <= 0 or not npc:getInventory():containsRecursive(botella) then return false end
    local a = los().Kitchen.pour(npc, { milk = botella, fill = recipiente, r = { fill = { amount = litros } } })
    if not a then return false end
    p.litros = p.litros - litros
    a.tag, a.losJob = "cook", "cook"
    ISTimedActionQueue.add(a)
    return true
end

-- El plato está montado: al fuego o, si se come en frío, a servir.
local function montado(npc, job, plato)
    local p = job.lnPlato
    p.cosas[plato], p.plato = nil, plato
    job.craft, job.meal, job.before, job.kept, job.stand, job.gets = nil, nil, nil, nil, nil, {}
    job.at, job.tries = getTimestampMs(), 0
    if FAMILIA[p.fam].fuego then
        job.items, job.stage = { plato }, "gather"
        return
    end
    -- La etapa de devolver, sin nada que devolver, lleva a LOS a servir lo que quede en serveNext.
    job.items, job.serveNext, job.back, job.stage, job.stand = {}, { plato }, { items = {} }, "back", npc:getSquare()
end

-- Acabado un paso: lo que salió y las herramientas siguen encima, y se decide el siguiente.
local function trasPaso(npc, br, job)
    local K, p = los().Kitchen, job.lnPlato
    K.release(npc, job.craft)
    local cruda, comida, vuelve, otras = K.sortOut(npc, job.before or {}, job.kept, Puente.cruda, job.craft)
    if #cruda + #comida + #otras == 0 then return false end -- No salió nada: que lo trate LOS como un fallo suyo.
    for _, lista in ipairs({ cruda, comida, vuelve, otras }) do for _, it in ipairs(lista) do p.cosas[it] = true end end
    p.pasos = p.pasos + 1
    if job.craft.lnLata then p.latas = p.latas + 1 end
    local s = p.pasos < PASOS and siguiente(npc, FAMILIA[p.fam], p) or nil
    if s and s.hecho then montado(npc, job, s.hecho) elseif not s or not poner(npc, job, s) then br.cookJob = nil end
    return true
end

-- Lo nuestro antes de cada paso de LOS. Devuelve si ya está atendido.
local function atender(npc, br, cur)
    local job = br.cookJob
    local p = job and job.lnPlato
    if not p or cur then return false end
    if job.stage == "gather" and not job.gets[1] and p.agua then
        while p.agua[1] do if verter(npc, job, table.remove(p.agua, 1)) then return true end end
        p.agua, job.filled = nil, job.craft ~= nil or nil
    elseif job.stage == "made" then return trasPaso(npc, br, job)
    elseif job.stage == "add" and job.added >= #job.meal.picks then
        local plato = npc:getInventory():getFirstTypeRecurse(job.meal.recipe:getFullResultItem())
        if not plato then return false end
        if job.xpPending and not npc:getInventory():containsRecursive(job.xpPending) then los().Skills.addXp(npc, Perks.Cooking, XP, false) end
        job.xpPending = nil
        montado(npc, job, plato)
    end
    return false
end

--- alPensar(id): quien va a cocinar está libre; es el momento de darle un plato.
function Puente.vigilarPlatos(alPensar)
    if not Puente.tiene("platos") then return end
    local C = los().Cook
    marcha = {}
    C.lnAlPensar = alPensar
    if C.lnPlatos then return end
    C.lnPlatos = true
    local cocinar = C.step
    C.step = function(id, npc, br, rec, role, cur, now, ctx)
        if not Puente.esNuestro(id) then return cocinar(id, npc, br, rec, role, cur, now, ctx) end
        if not br.cookJob and not cur and role == "companion" and now >= (br.cookIdleUntil or 0) then LN.cada("Elegir plato", C.lnAlPensar, id) end
        local job = br.cookJob
        if job and job.lnPlato then
            local ok, si = LN.cada("Preparar plato", atender, npc, br, cur)
            if not ok then br.cookJob = nil end
            if not br.cookJob then return false end
            if ok and si then return true end
        end
        local fase = job and job.stage
        local r = cocinar(id, npc, br, rec, role, cur, now, ctx)
        if job and job.lnPlato and br.cookJob ~= job and fase == "serve" and not job.failedWhy then job.lnPlato.servido = true end
        return r
    end
end

--- Llama a fin(id, familia, si) por cada plato que acaba, y deja como carga lo que quedó encima.
function Puente.repasarPlatos(fin)
    local L = los()
    local acabados = {}
    for id, job in pairs(marcha) do if (L.Brain.state[id] or {}).cookJob ~= job then acabados[#acabados + 1] = id end end
    for _, id in ipairs(acabados) do
        local p, npc = marcha[id].lnPlato, L.Bodies.byId[id]
        marcha[id] = nil
        local inv = npc and npc:getInventory()
        for it in pairs(inv and p.cosas or {}) do
            if inv:containsRecursive(it) then it:getModData().LOS_Haul = true end
        end
        proxima = 0
        fin(id, p.fam, p.servido == true)
    end
end

-- Para decidir y para el panel -----------------------------------------------------------------------------------------

local NADA = { cosas = {}, latas = 0, pasos = 0 }

-- Lo que falta para un paso previo: el tipo de ejemplo, o la receta que nadie sabe.
local function faltaPara(n, sabe)
    for _, q in ipairs(Lista.PASOS[n].pide) do
        if not hay(q, NADA) then
            if not q.de then return q[1] end
            local tipo, sin = faltaPara(q.de, sabe)
            if tipo or sin then return tipo, sin end
        end
    end
    if not sabe(n) then return nil, n end
    return nil
end

--- Si el juego tiene las recetas de esa familia.
function Puente.existePlato(familia) return recetas(familia)[1] ~= nil end

--- Cómo está un plato, o nil si aún no se sabe: { falta = tipo, receta = nombre, ingredientes, pronto }. sabe(receta): si
-- alguien la conoce. pronto: ingredientes a punto de caducar.
function Puente.examinarPlato(familia, sabe, avisar)
    if not foto or not Puente.existePlato(familia) then return nil end
    local fam, e = FAMILIA[familia], { ingredientes = 0, pronto = 0 }
    local lleva = false
    for _, r in ipairs(recetas(familia)) do
        lleva = lleva or primero(foto.de[r.base], NADA, function(it) return sirveBase(r, it) end) ~= nil
        local van = ingredientes(nil, fam, r, NADA)
        local n, pronto = #van, 0
        for _, x in ipairs(van) do if x.dias and x.dias <= avisar then pronto = pronto + 1 end end
        if n < fam.minimo then n = math.min(fam.minimo, n + #latasPara(nil, r, NADA)) end
        if n > e.ingredientes then e.ingredientes = n end
        if pronto > e.pronto then e.pronto = pronto end
    end
    if lleva then return e end
    if not fam.antes then
        e.falta = (recetas(familia)[1] or {}).base
        return e
    end
    for i, n in ipairs(fam.antes) do
        local tipo, sin = faltaPara(n, sabe)
        if not tipo and not sin then
            e.falta, e.receta = nil, nil
            return e
        end
        if i == 1 then e.falta, e.receta = tipo, sin end
    end
    return e
end

return Puente
