-- Adaptador, parte de obras: alguien de la base lleva los materiales del almacén al sitio, en los viajes que hagan
-- falta, y construye. Lo que se levanta y lo que cuesta es del juego (Camps.buildThing). En un plano trabajan varias
-- personas, cada una con su pieza (LN_PuenteLevantar). El muro, en LN_PuenteMuro.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteFabricar"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuentePedidos"
require "LosNuestros/LN_PuenteTareas"
require "LosNuestros/LN_PuenteMezcla"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local hacia, buscar, tomar = Tareas.hacia, Tareas.buscar, Tareas.tomar
local function los() return LastOnesStanding end

local PESO = 0.53                          -- Como las tareas de la base.
local ESPERA, ESPERA_FALLO = 30000, 300000 -- Milisegundos entre intentos.
local MARGEN = 12                          -- Casillas fuera de la base en las que aún se construye.
local RUIDO = 15
local INTENTOS = 4                         -- Piezas de un plano que se prueban si no hay por dónde llegar.

local function martillo(it) return it:hasTag(ItemTag.HAMMER) and not it:isBroken() end

-- Lo que se puede construir ------------------------------------------------------------------------------

local recetas = {}

local function recetaDe(nombre)
    if recetas[nombre] == nil then
        local info = SpriteConfigManager.GetObjectInfo(nombre)
        local r = info and info:getRecipe()
        recetas[nombre] = r and r:getCraftRecipe() or false
    end
    return recetas[nombre] or nil
end

Puente.recetaObra = recetaDe

--- { habilidad, id, nivel } que pide el juego, o nil si no existe en esta versión.
function Puente.requisito(nombre)
    local r = recetaDe(nombre)
    if not r then return nil end
    if r:getRequiredSkillCount() == 0 then return { nivel = 0 } end
    local q = r:getRequiredSkill(0)
    return { habilidad = q:getPerk():getName(), id = los().Skills.nameOf(q:getPerk()), nivel = q:getLevel() }
end

function Puente.sabeConstruir(id, nombre)
    local npc, r = los().Bodies.byId[id], recetaDe(nombre)
    return npc ~= nil and r ~= nil and los().Craft.able(npc, r) == true
end

local ocupa = {}
--- Las casillas que ocupa una obra desde la suya: { { x, y, z } }.
function Puente.ocupa(que, lado)
    local clave = que .. (lado or 1)
    if ocupa[clave] then return ocupa[clave] end
    local info, cara, t = SpriteConfigManager.GetObjectInfo(que), nil, {}
    for _, n in ipairs(LN.CARAS[lado or 1]) do cara = cara or info and info:getFace(n) end
    if not cara then return { { x = 0, y = 0, z = 0 } } end
    for z = 0, cara:getzLayers() - 1 do for x = 0, cara:getWidth() - 1 do for y = 0, cara:getHeight() - 1 do
        local p = cara:getTileInfo(x, y, z)
        if p and p:getSpriteName() then t[#t + 1] = { x = x, y = y, z = z } end
    end end end
    ocupa[clave] = t
    return t
end

-- La zona de la base nueva durante una mudanza: también se puede ir encargando allí lo que hará falta.
local futura = nil
function Puente.fijarFutura(r) futura = r end

--- Si está en la base o junto a ella.
function Puente.enTerreno(x, y)
    if los().Auto.isNearBase(x, y, MARGEN) == true then return true end
    return futura ~= nil and x >= futura.x1 - MARGEN and x <= futura.x2 + MARGEN and y >= futura.y1 - MARGEN and y <= futura.y2 + MARGEN
end

--- Por qué no se puede poner ahí una obra, o nil. q: su fila del catálogo.
function Puente.falloObra(x, y, z, q, lado)
    if q.knox and Puente.falloMesaKnox(x, y) then return "regionConMesa" end
    for _, c in ipairs(Puente.ocupa(q.que, lado)) do
        local sq = getCell():getGridSquare(x + c.x, y + c.y, z + c.z)
        if not sq then return "lejos" end
        if not Puente.enTerreno(x + c.x, y + c.y) then return "fueraDeBase" end
        if q.fuera and not sq:isOutside() then return "bajoTecho" end
        if q.dentro and not sq:getRoom() then return "sinTecho" end
        if not sq:isFree(false) then return "estorba" end
    end
    return nil
end

--- Deja en el suelo lo que ya se había llevado.
function Puente.devolver(o)
    local sq = getCell():getGridSquare((o.en or o).x, (o.en or o).y, o.z)
    if not sq then return false end
    for tipo, n in pairs(o.puesto) do for i = 1, n do sq:AddWorldInventoryItem(o.trajo and o.trajo[tipo] and o.trajo[tipo][i] or tipo, 0.3 + ZombRandFloat(0, 0.4), 0.3 + ZombRandFloat(0, 0.4), 0) end end
    return true
end

-- LOS siempre construye mirando al oeste; con otro lado se le cambia.
local function levantar(npc, o, materiales)
    local sq, C, nuevo = getCell():getGridSquare(o.x, o.y, o.z), los().Camps, ISBuildIsoEntity.new
    if not sq then return false, "lejos" end
    if (o.lado or 1) > 1 then ISBuildIsoEntity.new = function(clase, quien, info, _, ...) return nuevo(clase, quien, info, o.lado, ...) end end
    local si, por, nunca = false, nil, nil
    LN.intentar("Construir", function() si, por, nunca = C.buildThing(npc, sq, o.que, materiales) end)
    ISBuildIsoEntity.new = nuevo
    if si then return true end
    LN.info("Obra %s en %d,%d: %s", o.que, o.x, o.y, tostring(por))
    return false, nunca and "receta" or "estorba"
end

local BUSCADO = { martillo = martillo }
--- Si alguien de los cercanos lleva encima esa herramienta.
function Puente.alguienLleva(cual)
    for _, id in ipairs(Puente.miembros()) do
        local npc = los().Bodies.byId[id]
        if npc and npc:getInventory():getFirstEvalRecurse(BUSCADO[cual]) then return true end
    end
    return false
end

-- La acción ------------------------------------------------------------------------------------------------

local Construir = nil

local function callar(a) if a.ruido and a.ruido ~= 0 then a.character:stopOrTriggerSound(a.ruido) end end

local function accion(npc, job)
    if not Construir then
        Construir = ISBaseTimedAction:derive("LNConstruir")
        function Construir:isValid() return not self.job.martillo or self.character:getInventory():contains(self.job.martillo) end
        function Construir:start()
            -- Lo que se encarga desde el menú del juego lleva su propio gesto: soldar, cavar, apilar.
            local g = self.guion
            self:setActionAnim(g and g:getActionAnim() or "BuildLow")
            if g and g:getAnimVarKey() then self:setAnimVariable(g:getAnimVarKey(), g:getAnimVarVal()) end
            self:setOverrideHandModels(self.job.martillo, nil)
            local suena = not g and "Hammering" or g:getSound()
            if suena then self.ruido = self.character:playSound(suena) end
        end
        function Construir:update()
            self.character:faceLocation(self.job.hace.x, self.job.hace.y)
            if self.proximo and getTimestampMs() < self.proximo then return end
            self.proximo = getTimestampMs() + 2000
            addSound(self.character, self.character:getX(), self.character:getY(), self.character:getZ(), RUIDO, 10)
        end
        function Construir:stop()
            callar(self)
            ISBaseTimedAction.stop(self)
        end
        function Construir:perform()
            callar(self)
            LN.intentar("Terminar la obra", self.terminar, self.character, self.job)
            ISBaseTimedAction.perform(self)
        end
    end
    local a, r = ISBaseTimedAction.new(Construir, npc), recetaDe(job.hace.que)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.job = math.max(150, r and r:getTime() or 200), true, true, "lnObra", job
    a.guion = job.usa and r and r:getTimedActionScript() or nil
    a.terminar = function(quien, j)
        if j.pieza then j.hecha, j.fallo = Puente.levantar(quien, j.hace, LN.Planos.MATERIALES[j.hace.que])
        elseif j.usa then j.hecha, j.fallo = Puente.levantar(quien, { clase = "libre", que = j.obra.que, lado = j.obra.lado, x = j.obra.x, y = j.obra.y, z = j.obra.z }, j.obra.materiales)
        else j.hecha, j.fallo = levantar(quien, j.obra, j.obra.materiales) end
    end
    return a
end

-- La tarea ----------------------------------------------------------------------------------------------------

local siguiente, alAcabar, planos = function() return nil end, function() end, nil

--- Quién está con una obra: su número, o nil.
function Puente.obraDe(id)
    local br = los().Brain.state[id]
    return br and br.lnObra and br.lnObra.obra.n or nil
end

local function sirve(m, tipo)
    if not m.vale then return m[1] == tipo end
    for _, x in ipairs(m.vale) do if x == tipo then return true end end
    return false
end

--- Quiénes están con una obra, sin contar a uno: { { id, pieza, lleva = { [tipo] = cuántos } } }.
function Puente.trabajosDe(n, salvo)
    local t = {}
    for _, id in ipairs(Puente.miembros()) do
        local br = id ~= salvo and los().Brain.state[id] or nil
        local job = br and br.lnObra
        if job and job.obra.n == n then
            local e = { id = id, pieza = job.pieza, lleva = {} }
            for _, it in ipairs(job.items) do e.lleva[it:getFullType()] = (e.lleva[it:getFullType()] or 0) + 1 end
            t[#t + 1] = e
        end
    end
    return t
end

local function llevados(job, m)
    local n = 0
    for _, it in ipairs(job.items) do if sirve(m, it:getFullType()) then n = n + 1 end end
    return n
end

-- A por más de un material, si cabe y lo hay.
local function traer(npc, job, m, falta)
    local queda = los().Scavenge.weightRoom(npc)
    falta = falta - llevados(job, m)
    local b = falta > 0 and queda > 0.5 and buscar(npc, function(it) return sirve(m, it:getFullType()) end)
    if not b or b.it:getUnequippedWeight() > queda and #job.items > 0 or not hacia(npc, job, "traer", b.sq) then return false end
    job.trae = { c = b.c, m = m, n = falta }
    return true
end

-- El martillo, propio o del almacén, y al sitio.
local function martillar(npc, job, sitio)
    local mio = npc:getInventory():getFirstEvalRecurse(martillo)
    if mio then
        job.martillo = mio
        return hacia(npc, job, "construir", sitio, true)
    end
    local b = buscar(npc, martillo)
    if not b then return false end
    job.trae = { c = b.c, martillo = b.it }
    return hacia(npc, job, "traer", b.sq)
end

-- Los útiles de lo que se levanta con su propia receta, uno a uno, y al sitio. Lo que se acaba se prepara, si se puede.
local function equipar(npc, job, sitio)
    local o, inv, que = job.obra, npc:getInventory(), job.hace.que
    local ficha = Puente.fichaLibre(que)
    if not ficha then return false end
    job.usa, job.martillo, o.sinUtil = {}, nil, nil
    for _, u in ipairs(ficha.utiles) do
        local vale, van = Puente.valeUtil(que, u, npc), 0
        local lleva = inv:getAllEvalRecurse(vale)
        for i = 0, lleva:size() - 1 do
            if van < (u.usos or u[2]) then
                van = van + Puente.cuentaUtil(u, lleva:get(i))
                job.usa[#job.usa + 1] = lleva:get(i)
            end
        end
        if van < (u.usos or u[2]) then
            local b = buscar(npc, vale)
            if b then
                job.trae = { c = b.c, martillo = b.it }
                return hacia(npc, job, "traer", b.sq)
            end
            local si, falta = Puente.reponer(npc, job, u, sitio)
            if not si then o.sinUtil = falta end
            return si
        end
    end
    job.martillo = job.usa[1]
    return hacia(npc, job, "construir", sitio, true)
end

-- En un plano: dejar lo que lleva, levantar una pieza o traer para las próximas. Lo de arriba se hace desde abajo.
local function prepararPlano(npc, job, sitio)
    local o = job.obra
    for _ = 1, INTENTOS do
        job.pieza, job.hace = nil, nil
        local i, faltan, fin = planos.paso(o, job.id)
        for _, m in ipairs(faltan or {}) do if traer(npc, job, m, m[2]) then return true end end
        if #job.items > 0 then return hacia(npc, job, "sitio", sitio, true) end
        if fin then alAcabar(o, job.id, fin == "hecho", o.motivo) end
        if not i then return false end
        job.pieza, job.hace = i, planos.pieza(o, i, job.id)
        local donde = getCell():getGridSquare(job.hace.x, job.hace.y, o.z)
        job.usa = nil
        if donde and (planos.conUtiles(job.hace.que) and equipar or martillar)(npc, job, donde) then return true end
        job.pieza = nil
        if not donde or not job.martillo then return false end
        -- A esa no se llega: queda para luego y se prueba con otra.
        alAcabar(o, job.id, false, "sinPaso", i)
    end
    return false
end

--- Lo siguiente: más material, dejarlo en el sitio o, si ya está todo, el martillo y a construir. false si no puede.
local function preparar(npc, job)
    local o = job.obra
    local sitio = Puente.casillaObra((o.en or o).x, (o.en or o).y, o.z)
    if not sitio then return false end
    if o.plano then return prepararPlano(npc, job, sitio) end
    local completa = true
    for _, m in ipairs(o.materiales) do
        local falta = m[2] - (o.puesto[m[1]] or 0)
        if m[1] ~= "Base.Hammer" and falta > 0 then
            completa = false
            if traer(npc, job, m, falta) then return true end
        end
    end
    if #job.items > 0 then return hacia(npc, job, "sitio", sitio, true) end
    job.hace = o
    return completa and (o.id == "libre" and equipar or martillar)(npc, job, sitio)
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnObra then return PESO end
    if c.cur or c.now < (br.lnObraEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnObraEn = c.now + ESPERA
    if L.isNight() or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or L.Scavenge.weightRoom(c.npc) < 1 then return nil end
    local o = siguiente(c.id)
    if not o then return nil end
    local job = { obra = o, id = c.id, items = {}, prestado = {} }
    if not preparar(c.npc, job) then
        br.lnObraEn = c.now + ESPERA_FALLO
        return nil
    end
    br.lnObra = job
    return PESO
end

--- Lo que no llegó a dejar se marca como carga: LOS lo devuelve al almacén.
local function acabar(c, espera)
    local job, inv = c.br.lnObra, c.npc:getInventory()
    for _, lista in ipairs({ job.items, job.prestado }) do
        for _, it in ipairs(lista) do if inv:contains(it) then it:getModData().LOS_Haul = true end end
    end
    c.br.lnObra, c.br.lnObraEn = nil, c.now + espera
    return false
end

local LLEGA = {}

function LLEGA.traer(c, job)
    local q, n = job.trae, 0
    if q.martillo then
        if not tomar(c.npc, q.c, q.martillo) then return acabar(c, ESPERA) end
        job.prestado[#job.prestado + 1] = q.martillo
        return preparar(c.npc, job) or acabar(c, ESPERA_FALLO)
    end
    local cosas, t = q.c:getItems(), {}
    for i = 0, cosas:size() - 1 do if #t < q.n and sirve(q.m, cosas:get(i):getFullType()) then t[#t + 1] = cosas:get(i) end end
    for _, it in ipairs(t) do
        -- Una pieza se lleva siempre, aunque pese; las demás, si caben.
        if (n == 0 or los().Scavenge.weightRoom(c.npc) >= it:getUnequippedWeight()) and tomar(c.npc, q.c, it) then
            job.items[#job.items + 1], n = it, n + 1
        end
    end
    if n > 0 then return preparar(c.npc, job) or acabar(c, ESPERA_FALLO) end
    -- Otra persona se lo llevó antes: se entrega lo que ya se carga.
    local o = job.obra
    local sitio = #job.items > 0 and getCell():getGridSquare((o.en or o).x, (o.en or o).y, o.z)
    return sitio and hacia(c.npc, job, "sitio", sitio, true) or acabar(c, ESPERA)
end

function LLEGA.sitio(c, job)
    local inv, o = c.npc:getInventory(), job.obra
    if o.quitada then return acabar(c, ESPERA) end
    for _, it in ipairs(job.items) do
        if inv:contains(it) then
            inv:Remove(it)
            for _, m in ipairs(o.materiales) do
                if sirve(m, it:getFullType()) then
                    o.puesto[m[1]] = (o.puesto[m[1]] or 0) + 1
                    if m.vale then
                        o.trajo = o.trajo or {}
                        o.trajo[m[1]] = o.trajo[m[1]] or {}
                        table.insert(o.trajo[m[1]], it:getFullType())
                    end
                    break
                end
            end
        end
    end
    job.items = {}
    return preparar(c.npc, job) or acabar(c, ESPERA)
end

-- Llenar el balde, mezclar o recargar: una acción, y a ver qué toca después.
for fase, empezar in pairs(Puente.PREPARA) do
    LLEGA[fase] = function(c, job)
        if job.obra.quitada then return acabar(c, ESPERA) end
        if job.preparando then
            job.preparando = nil
            return preparar(c.npc, job) or acabar(c, ESPERA_FALLO)
        end
        job.preparando = true
        return empezar(c, job) or acabar(c, ESPERA_FALLO)
    end
end

function LLEGA.construir(c, job)
    if job.intento then
        if job.hecha ~= nil then alAcabar(job.obra, c.id, job.hecha, job.fallo, job.pieza) end
        -- En un plano se sigue con la pieza siguiente mientras sea de día.
        if job.pieza and job.hecha ~= nil and not los().isNight() then
            job.intento, job.hecha, job.fallo = nil, nil, nil
            return preparar(c.npc, job) or acabar(c, ESPERA)
        end
        return acabar(c, job.hecha and ESPERA or ESPERA_FALLO)
    end
    if job.obra.quitada then return acabar(c, ESPERA) end
    -- Para usarlos tienen que ir sueltos, no dentro de una bolsa.
    local inv = c.npc:getInventory()
    for _, it in ipairs(job.usa or { job.martillo }) do
        local de = it:getContainer()
        if de and de ~= inv then
            de:Remove(it)
            inv:AddItem(it)
        end
    end
    job.intento = true
    ISTimedActionQueue.add(accion(c.npc, job))
    return true
end

local function trabajar(c)
    local job = c.br.lnObra
    if c.cur then return c.cur.tag == "lnObra" end
    if not job then return false end
    local r = Tareas.andar(c, job, "lnObra", "to build")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    return LLEGA[job.fase](c, job)
end

--- cual(id) da la obra en la que puede trabajar alguien; fin(obra, id, hecha, fallo, pieza) la cierra, o una pieza suya;
-- reparto: paso(obra, id), pieza(obra, i, id) y conUtiles(que) de los planos.
function Puente.vigilarObras(cual, fin, reparto)
    siguiente, alAcabar, planos = cual, fin, reparto
    if not Puente.tiene("obras") then return end
    Tareas.registrar({ nombre = "lnObra", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
