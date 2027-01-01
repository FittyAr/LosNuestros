-- El menú de construcción del juego, ampliado: con cualquier estructura elegida, el botón «Encargar a la base» saca su
-- fantasma y, al colocarlo, queda en la cola de obras. No hace falta tener el plano ni los materiales. El botón original y
-- lo que el juego deja construir no cambian; sin poder construir, el doble clic también encarga.
-- Neat Building pone su propia ventana en lugar de la del juego: lleva el mismo botón, bajo los materiales.

require "Entity/ISUI/BuildRecipe/ISWidgetBuildControl"
require "Entity/ISUI/BuildRecipe/ISBuildPanel"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasObras"

local Menu = { activo = false }
LN.MenuObras = Menu

local HUECO = 5 -- El que deja el juego entre sus botones.
local puesto, puestoNeat = false, false

--- La estructura elegida en el menú, o nil si es pintura, papel o nada.
function Menu.elegida(logica)
    local info = logica:getSelectedBuildObject()
    return info and logica:getRecipe() and info:getName() or nil
end

--- Saca el fantasma de lo elegido para ponerlo en la cola. Devuelve si pudo.
function Menu.encargar(logica)
    local que = Menu.elegida(logica)
    if not que then return false end
    local r = LN.Canal.pedir("encargable", { que = que }) or { motivo = "sinBase" }
    if r.ok then return LN.UI.FilasObras.marcar(r) end
    HaloTextHelper.addBadText(getSpecificPlayer(0), LN.UI.FilasComunidad.motivo(r.motivo))
    return false
end

local function poner()
    local Control, Panel = ISWidgetBuildControl, ISBuildPanel
    if puesto or not Control or not Panel then return end
    puesto = true
    local crear, colocar, dibujar, doble = Control.createChildren, Control.calculateLayout, Control.prerender, Panel.onDoubleClick
    function Control:createChildren()
        crear(self)
        local b = ISButton:new(0, 0, 48, self.buttonCraft:getHeight(), LN.T("Encargar_Boton"), self, function(control) LN.intentar("Encargar", Menu.encargar, control.logic) end)
        b:initialise()
        b:instantiate()
        b.tooltip = LN.T("Encargar_Boton_ayuda")
        self.lnEncargar = b
        self:addChild(b)
    end
    -- El juego calcula el alto a partir de sus botones: se le pide sitio para uno más.
    function Control:calculateLayout(ancho, alto)
        local b = self.lnEncargar
        self.minimumHeight = 0
        if not b then return colocar(self, ancho, alto) end
        b:setVisible(Menu.activo)
        if not Menu.activo then return colocar(self, ancho, alto) end
        local ultimo = self.buttonForceCraft or self.buttonCraft
        local suyos = self.buttonForceCraft and 2 or 1
        self.minimumHeight = (suyos + 1) * (self.buttonCraft:getHeight() + HUECO) + HUECO + 2
        colocar(self, ancho, alto)
        b:setX(ultimo:getX())
        b:setY(ultimo:getY() + ultimo:getHeight() + HUECO)
        b:setWidth(ultimo:getWidth())
        self:insertNewLineOfButtons(b)
    end
    function Control:prerender()
        dibujar(self)
        if self.lnEncargar then self.lnEncargar.enable = Menu.elegida(self.logic) ~= nil end
    end
    function Panel:onDoubleClick(cosa)
        local control = self.craftRecipePanel and self.craftRecipePanel.craftControl
        if Menu.activo and control and not control.buttonCraft.enable and Menu.elegida(self.logic) then return LN.intentar("Encargar", Menu.encargar, self.logic) end
        return doble(self, cosa)
    end
end

-- En Neat Building ----------------------------------------------------------------------------------------------------

-- El doble clic sin poder construir saca allí un fantasma rojo que no sirve para poner nada. Junto a la base, el nuestro;
-- lejos, el suyo, que ayuda a planear. Devuelve si se ocupa.
local function encargarNeat(panel)
    local logica = panel.logic
    local que = Menu.elegida(logica)
    if not que or logica:isCraftActionInProgress() or logica:canPerformCurrentRecipe() or panel.player:isBuildCheat() then return false end
    local r = LN.Canal.pedir("encargable", { que = que })
    if not (r and r.ok and r.enBase) then return false end
    if panel.closeSettingsPanel then panel:closeSettingsPanel() end
    LN.UI.FilasObras.marcar(r)
    return true
end

local function botonNeat(info)
    if not (info.mainColumn and info.addRow and info.setElement) then return end
    local b = ISButton:new(0, 0, 48, getTextManager():getFontHeight(UIFont.Small) + 8, LN.T("Encargar_Boton"), info, function(i) LN.intentar("Encargar", Menu.encargar, i.logic) end)
    b:initialise()
    b:instantiate()
    b.tooltip = LN.T("Encargar_Boton_ayuda")
    info.lnFila = info:addRow(nil)
    info:setElement(info.mainColumn:index(), info.lnFila:index(), b)
    info.lnEncargar = b
end

local function ponerNeat()
    local Panel, Info = NB_BuildingPanel, NB_BuildingInfoPanel
    if puestoNeat or not (Panel and Info and Panel.startBuild and Info.createChildren) then return end
    puestoNeat = true
    local empezar, crear, colocar, dibujar = Panel.startBuild, Info.createChildren, Info.calculateLayout, Info.prerender
    function Panel:startBuild()
        if Menu.activo then
            local ok, hecho = LN.intentar("Encargar", encargarNeat, self)
            if ok and hecho then return true end
        end
        return empezar(self)
    end
    function Info:createChildren()
        crear(self)
        LN.intentar("Boton de encargar", botonNeat, self)
    end
    function Info:calculateLayout(ancho, alto)
        if self.lnFila then self.lnFila.visible = Menu.activo end
        return colocar(self, ancho, alto)
    end
    function Info:prerender()
        dibujar(self)
        if self.lnEncargar then self.lnEncargar.enable = Menu.elegida(self.logic) ~= nil end
    end
end

--- La llama LN_Entrada cada medio segundo.
function Menu.vigilar(ajustes)
    Menu.activo = ajustes ~= nil and ajustes.EncargarDesdeMenu == true
    if not Menu.activo then return end
    poner()
    ponerNeat()
end

return Menu
