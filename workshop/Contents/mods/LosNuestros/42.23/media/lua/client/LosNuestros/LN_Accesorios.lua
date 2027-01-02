-- Gunsmith solo deja montar piezas con su propia acción, así que en la ventana de Attachments UI sus armas salían siempre
-- con «ahora no se puede», faltara algo o no. Aquí se dice qué falta y, si no falta nada, se monta con la acción de Gunsmith.
-- Los dos son opcionales: sin alguno, no se engancha nada.

require "ISUI/ISInventoryPaneContextMenu"
require "TimedActions/ISTimedActionQueue"
require "LosNuestros/LN_Contrato"

local Accesorios = {}
LN.Accesorios = Accesorios

local BLOQUEO = "Blocked" -- Lo que responde Attachments UI cuando la pieza se niega sin decir por qué.
local REPASO = 500 -- Mirar lo que hay alrededor cada medio segundo basta: la ventana pregunta por cada pieza.

local G, BA
local dichos = {} -- Textos nuestros que viajan como motivo: Attachments UI los buscaría como clave de traducción.
local alrededor = {}

-- La superficie de trabajo y los contenedores a mano.
local function cerca(j)
    local n, ahora = j:getPlayerNum(), getTimestampMs()
    local a = alrededor[n]
    if not a or a.x ~= j:getX() or a.y ~= j:getY() or ahora - a.cuando > REPASO then
        a = { cuando = ahora, x = j:getX(), y = j:getY(), mesa = G.FindSurface(j) ~= nil, sitios = ISInventoryPaneContextMenu.getContainers(j) }
        alrededor[n] = a
    end
    return a
end

local function anadir(lista, texto)
    if not texto then return end
    for _, t in ipairs(lista) do if t == texto then return end end
    lista[#lista + 1] = texto
end

-- El hueco de Gunsmith donde va esa pieza, o nil si no es suya.
local function huecoDe(arma, pieza)
    local def = G.IsGun(arma) and G.PartDef(pieza)
    return def and G.Slot(arma, def.slot) and def.slot or nil
end

local function huecoPuesto(arma, tipo)
    local pieza = G.IsGun(arma) and arma:getWeaponPart(tipo)
    for _, s in ipairs(pieza and G.Slots(arma) or {}) do
        if G.SlotPart(arma, s) == pieza then return s.id end
    end
end

-- Lo que impide la pieza en sí: descargar, guardar el arma, quitar otra antes... Poner encima de una es quitarla primero.
local function pegas(lista, arma, hueco, pieza)
    local puesta = G.Installed(arma, hueco)
    if puesta then anadir(lista, G.RemoveBlocker(arma, hueco)) end
    if not pieza then return end
    local def = G.PartDef(pieza)
    if def.setsCaliber then anadir(lista, G.LoadedBlocker(arma)) end
    if def.swapOnInstall and arma:getFullType() ~= def.swapOnInstall then anadir(lista, G.SwapBlocker(arma)) end
    if #lista == 0 then anadir(lista, G.CandidateBlocker(arma, hueco, pieza)) end
end

--- Todo lo que falta para poner esa pieza, o para quitar la del hueco si no se da ninguna. Lista vacía: se puede.
function Accesorios.falta(j, arma, hueco, pieza)
    local lista, a = {}, cerca(j)
    pegas(lista, arma, hueco, pieza)
    if not a.mesa then anadir(lista, LN.T("Accesorios_Mesa")) end
    local utiles = {}
    if G.Installed(arma, hueco) then for _, n in ipairs(G.MissingTools(j, arma, hueco, nil, a.sitios)) do anadir(utiles, n) end end
    if pieza then
        for _, n in ipairs(G.MissingTools(j, arma, hueco, pieza, a.sitios)) do anadir(utiles, n) end
        for _, n in ipairs(G.MissingConsumables(j, pieza, a.sitios)) do anadir(utiles, n) end
    end
    if #utiles > 0 then anadir(lista, LN.T("Accesorios_Util", table.concat(utiles, ", "))) end
    return lista
end

-- El motivo para la ventana, o nil si se puede.
local function motivo(j, arma, hueco, pieza)
    local lista = Accesorios.falta(j, arma, hueco, pieza)
    if #lista == 0 then return nil end
    local texto = LN.T("Accesorios_Falta") .. " <LINE> - " .. table.concat(lista, " <LINE> - ")
    dichos[texto] = true
    return texto
end

-- Cambia el «no se puede» sin explicación por el nuestro. Si algo falla, queda el suyo.
local function explicar(razon, j, arma, hueco, pieza)
    if razon ~= BLOQUEO or not hueco then return razon end
    local ok, nuestro = LN.intentar("Accesorios del arma", motivo, j, arma, hueco, pieza)
    if not ok then return razon end
    return nuestro
end

-- Encarga una pieza como la ventana de Gunsmith: trae lo que esté a mano y usa su acción, que lo revisa todo otra vez.
local function encargar(j, arma, hueco, pieza)
    local traer = ISInventoryPaneContextMenu.transferIfNeeded
    local sitios = cerca(j).sitios
    traer(j, arma)
    for _, u in ipairs(G.ToolStatus(j, arma, hueco, pieza, sitios)) do
        if u.nearby then traer(j, u.item) end
    end
    if pieza then
        for _, c in ipairs(G.ConsumableStatus(j, pieza, sitios)) do
            for _, it in ipairs(c.nearItems) do traer(j, it) end
        end
        traer(j, pieza)
    end
    ISTimedActionQueue.add(GS_FitPartAction:new(j, arma, hueco, pieza))
end

--- Pone la pieza, quitando antes la que haya.
function Accesorios.poner(j, arma, hueco, pieza)
    if G.Installed(arma, hueco) then encargar(j, arma, hueco, nil) end
    encargar(j, arma, hueco, pieza)
end

function Accesorios.quitar(j, arma, hueco) encargar(j, arma, hueco, nil) end

local function completo()
    for _, ruta in ipairs(LN.CONTRATO_ARMAS) do
        local tabla, campo = string.match(ruta, "^(%a+)%.(%a+)$")
        if type(_G[tabla]) ~= "table" or type(_G[tabla][campo]) ~= "function" then
            LN.aviso("Accesorios: falta %s", ruta)
            return false
        end
    end
    return BAWorkbench.installPart ~= nil and BAWorkbench.removePart ~= nil
end

--- Se engancha con todo cargado. Sin los dos mods, nada.
function Accesorios.enganchar()
    if not (AttachmentsUI and BAWorkbench and Gunsmith and GS_FitPartAction) or BAWorkbench.lnAccesorios or not completo() then return end
    BAWorkbench.lnAccesorios = true
    G, BA = Gunsmith, AttachmentsUI
    local texto, sustituir, retirar = BA.text, BA.replacementReason, BA.removeReason
    BA.text = function(clave)
        if dichos[clave] then return clave end
        return texto(clave)
    end
    BA.replacementReason = function(j, arma, pieza, ...)
        local razon = sustituir(j, arma, pieza, ...)
        return explicar(razon, j, arma, razon == BLOQUEO and huecoDe(arma, pieza), pieza)
    end
    -- Solo lo que pregunta la ventana. Las acciones del juego y los conjuntos guardados dan también la pieza o piden el
    -- inventario principal, y esas no pueden tocar un arma de Gunsmith: se quedan con la respuesta de siempre.
    BA.removeReason = function(j, arma, tipo, pieza, principal)
        local razon = retirar(j, arma, tipo, pieza, principal)
        if pieza ~= nil or principal then return razon end
        return explicar(razon, j, arma, razon == BLOQUEO and huecoPuesto(arma, tipo))
    end
    local poner, quitar = BAWorkbench.installPart, BAWorkbench.removePart
    function BAWorkbench:installPart()
        local pieza, tipo = self.selectedPart, self.selectedSlot
        local hueco = pieza and tipo ~= "@Magazine" and huecoDe(self.weapon, pieza)
        if not hueco then return poner(self) end
        if self:isBusy() then return end
        if BA.replacementReason(self.character, self.weapon, pieza, BA.outcomeFor(self.weapon, pieza, tipo)) then return self:refresh() end
        LN.intentar("Poner una pieza del arma", Accesorios.poner, self.character, self.weapon, hueco, pieza)
        self:baEquipAfter()
        self:updateButtons()
    end
    function BAWorkbench:removePart()
        local tipo = self.selectedSlot
        local hueco = tipo and tipo ~= "@Magazine" and huecoPuesto(self.weapon, tipo)
        if not hueco then return quitar(self) end
        if self:isBusy() or BA.removeReason(self.character, self.weapon, tipo, nil, false) then return end
        LN.intentar("Quitar una pieza del arma", Accesorios.quitar, self.character, self.weapon, hueco)
        self:baEquipAfter()
        self:updateButtons()
    end
end

Events.OnGameStart.Add(function() LN.intentar("Accesorios del arma", Accesorios.enganchar) end)

return Accesorios
