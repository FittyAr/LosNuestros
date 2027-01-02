-- Lo que viene cerrado y cuántas cosas trae: para contarlo como lo que es y saber cuándo hay que abrirlo. Solo datos.
--   abre: la receta del juego con la que se abre. Sin ella, ya lo abre Enhanced (LOSAuto_Unpack).

require "LosNuestros/LN_Nucleo"

local Paquetes = {}
LN.Paquetes = Paquetes

Paquetes.LISTA = {
    ["Base.NailsBox"] = { da = "Base.Nails", n = 100, abre = "OpenBox100" },
    ["Base.ScrewsBox"] = { da = "Base.Screws", n = 100, abre = "OpenBox100" },
    ["Base.PaperclipBox"] = { da = "Base.Paperclip", n = 40, abre = "OpenBoxOfPaperclip" },
    ["Base.FishingHookBox"] = { da = "Base.FishingHook", n = 10, abre = "OpenBoxOfFishingHooks" },
    ["Base.AdhesiveBandageBox"] = { da = "Base.Bandaid", n = 24, abre = "UnpackBoxOfAdhesiveBandages" },
    ["Base.TongueDepressorBox"] = { da = "Base.TongueDepressor", n = 20, abre = "UnpackTongueDepressors" },
    ["Base.EggCarton"] = { da = "Base.Egg", n = 12, abre = "OpenEggCarton" },
    ["Base.NailsCarton"] = { da = "Base.Nails", n = 1200 }, ["Base.ScrewsCarton"] = { da = "Base.Screws", n = 1200 },
    ["Base.BandageBox"] = { da = "Base.Bandage", n = 12 }, ["Base.BatteryBox"] = { da = "Base.Battery", n = 12 },
    ["Base.DuctTapeBox"] = { da = "Base.DuctTape", n = 12 }, ["Base.AdhesiveTapeBox"] = { da = "Base.Scotchtape", n = 12 },
    ["Base.AntibioticsBox"] = { da = "Base.Antibiotics", n = 12 }, ["Base.SutureNeedleBox"] = { da = "Base.SutureNeedle", n = 12 },
    ["Base.CottonBallsBox"] = { da = "Base.CottonBalls", n = 12 }, ["Base.LightBulbBox"] = { da = "Base.LightBulb", n = 6 },
    ["Base.RippedSheetsBundle"] = { da = "Base.RippedSheets", n = 12 }, ["Base.RopeStack"] = { da = "Base.Rope", n = 12 },
    ["Base.SheetRopeBundle"] = { da = "Base.SheetRope", n = 12 }, ["Base.WireStack"] = { da = "Base.Wire", n = 12 },
    ["Base.BarbedWireStack"] = { da = "Base.BarbedWire", n = 12 }, ["Base.LogStacks2"] = { da = "Base.Log", n = 2 },
    ["Base.LogStacks3"] = { da = "Base.Log", n = 3 }, ["Base.LogStacks4"] = { da = "Base.Log", n = 4 },
}

--- Cuántas de cada tipo se sacan de una vez de una bolsa, por categoría y de la más a la menos urgente. Las demás no se tocan:
-- ropa, libros sueltos o recuerdos pueden estar en una bolsa a propósito.
Paquetes.SACAR = {
    { "comida", 6 }, { "medicina", 4 }, { "bebida", 4 }, { "materiales", 15 }, { "huerto", 10 }, { "municion", 4 }, { "herramientas", 1 }, { "cocina", 1 },
    { "linternas", 2 }, { "libros", 2 },
}

return Paquetes
