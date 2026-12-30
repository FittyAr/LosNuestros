-- Lo que hace el botón de un aviso, en la ventana flotante y en el panel. Las acciones se describen en LN_Avisos.

require "LosNuestros/LN_Filas"

local Atender = { ICONO = { lugar = "senal", pagina = "informe", orden = "descansar", marcar = "mas" } }
LN.UI.Atender = Atender

--- El texto del botón.
function Atender.etiqueta(a)
    return LN.T("Avisos_Va_" .. (a.va == "orden" and a.orden or a.va == "marcar" and a.cual or a.va))
end

local HACER = {
    lugar = function(a) LN.UI.Filas.senalar(a) end,
    pagina = function(a)
        LN.Panel.abrir()
        local p = LN.Panel.instancia
        if not p then return end
        if a.ids then p:elegirA(a.ids) end
        p:irA(a.pagina)
    end,
    marcar = function(a)
        if a.cual ~= "obra" then return LN.UI.Marcador.empezar({ cual = a.cual }) end
        for _, o in ipairs(LN.Canal.pedir("obras") or {}) do if o.id == a.id then return LN.UI.FilasObras.marcar(o) end end
    end,
    orden = function(_, texto)
        local r = LN.Canal.pedir("ordenaviso", { texto = texto }) or { ok = false, motivo = "noDisponible" }
        local j = getSpecificPlayer(0)
        if r.ok then HaloTextHelper.addGoodText(j, LN.T("Avisos_Ordenado", tostring(r.enviados))) else HaloTextHelper.addBadText(j, LN.UI.FilasComunidad.motivo(r.motivo)) end
    end,
}

--- Atiende un aviso: { texto, accion }.
function Atender.hacer(aviso) LN.intentar("Atender un aviso", HACER[aviso.accion.va], aviso.accion, aviso.texto) end

return Atender
