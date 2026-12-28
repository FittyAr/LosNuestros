-- Categorías de objetos que se pueden pedir: solo datos y la cuenta que dice si algo encaja.
--   clases        tipos de almacén de LOS que incluye
--   etiqueta      categoría del juego, cuando LOS no distingue
--   objetos       objetos concretos que también cuentan
--   salas         palabras del nombre de una habitación donde suele haber
--   muestra       lo que se encuentra lejos de ti, donde el juego no carga los contenedores
-- Un pedido se nombra con una clave: "c:comida" (categoría) o "t:Base.Nails" (objeto).

require "LosNuestros/LN_Nucleo"

local Categorias = {}
LN.Categorias = Categorias

Categorias.LISTA = {
    { id = "comida", icono = "catcomida", clases = { "dryfood", "freshfood", "usefirst" }, salas = { "kitchen", "grocery", "gigamart", "restaurant", "cafe", "pantry", "store", "bar", "dining" },
        muestra = { "Base.TinnedBeans", "Base.CannedChili", "Base.CannedCornedBeef", "Base.CannedSardines", "Base.TinnedSoup", "Base.Crackers", "Base.BeefJerky" } },
    { id = "bebida", icono = "sed", clases = { "water" }, salas = { "kitchen", "grocery", "gigamart", "restaurant", "store", "bar" },
        muestra = { "Base.WaterBottle" } },
    { id = "medicina", icono = "catmedicina", clases = { "medical" }, salas = { "bathroom", "pharmacy", "medical", "clinic", "hospital" },
        muestra = { "Base.Bandage", "Base.AlcoholWipes", "Base.Pills", "Base.Disinfectant", "Base.SutureNeedle" } },
    { id = "armas", icono = "catarmas", clases = { "melee", "guns", "gunparts" }, salas = { "gun", "police", "armory", "army", "hunting", "garage", "shed" },
        muestra = { "Base.BaseballBat", "Base.Crowbar", "Base.HuntingKnife", "Base.Pistol" } },
    { id = "municion", icono = "catmunicion", clases = { "ammo", "magazines", "reloading" }, salas = { "gun", "police", "armory", "army", "hunting" },
        muestra = { "Base.Bullets9mmBox", "Base.ShotgunShellsBox", "Base.308Box" } },
    { id = "herramientas", icono = "catherramientas", clases = { "tools" }, salas = { "garage", "shed", "storage", "tool", "warehouse" },
        muestra = { "Base.Hammer", "Base.Screwdriver", "Base.Saw", "Base.Wrench" } },
    { id = "materiales", icono = "catmateriales", clases = { "materials" }, salas = { "garage", "shed", "storage", "tool", "warehouse", "construction" },
        muestra = { "Base.NailsBox", "Base.DuctTape", "Base.Woodglue", "Base.Plank", "Base.SheetMetal" } },
    { id = "ropa", icono = "catropa", clases = { "clothing" }, salas = { "bedroom", "clothing", "clothes", "laundry", "closet" },
        muestra = { "Base.Jacket_WhiteTINT", "Base.Shoes_ArmyBoots", "Base.Trousers_Denim" } },
    { id = "mochilas", icono = "catmochilas", etiqueta = "Bag", salas = { "bedroom", "camping", "school", "closet", "army" },
        muestra = { "Base.Bag_Schoolbag", "Base.Bag_NormalHikingBag" } },
    { id = "linternas", icono = "linterna", etiqueta = "LightSource", objetos = { "Base.Battery" }, salas = { "garage", "shed", "storage", "tool", "camping", "police", "gas" },
        muestra = { "Base.HandTorch", "Base.Battery", "Base.PenLight" } },
    { id = "electronica", icono = "catelectronica", clases = { "radios" }, salas = { "electronic", "garage", "living", "bedroom", "office" },
        muestra = { "Base.Battery", "Base.HandTorch", "Base.WalkieTalkie1" } },
    { id = "libros", icono = "catlibros", clases = { "books" }, salas = { "book", "library", "living", "bedroom", "office", "school", "class" },
        muestra = { "Base.Book", "Base.Magazine", "Base.BookCarpentry1", "Base.BookFirstAid1" } },
    { id = "cocina", icono = "catcocina", clases = { "cooking" }, salas = { "kitchen", "restaurant", "cafe" },
        muestra = { "Base.TinOpener", "Base.Pot", "Base.Pan" } },
    { id = "huerto", icono = "cathuerto", clases = { "farming", "animalfeed" }, salas = { "garden", "shed", "farm", "barn", "greenhouse" },
        muestra = { "Base.CarrotSeed", "Base.PotatoSeed", "Base.HandShovel" } },
    { id = "coche", icono = "catcoche", clases = { "carparts" }, salas = { "garage", "mechanic", "gas" },
        muestra = { "Base.PetrolCan", "Base.Jack", "Base.LugWrench", "Base.CarBattery1" } },
    { id = "acampar", icono = "catacampar", clases = { "outdoors" }, salas = { "camping", "fishing", "hunting", "shed", "garage" },
        muestra = { "Base.Matches", "Base.FishingRod", "Base.TrapMouse" } },
    { id = "hogar", icono = "cathogar", clases = { "household" }, salas = { "kitchen", "bathroom", "laundry", "living", "storage" },
        muestra = { "Base.Bleach", "Base.Soap2", "Base.Sponge" } },
}

Categorias.porId = {}
for _, c in ipairs(Categorias.LISTA) do
    c.clave, c.esClase, c.esObjeto = "c:" .. c.id, {}, {}
    for _, k in ipairs(c.clases or {}) do c.esClase[k] = true end
    for _, k in ipairs(c.objetos or {}) do c.esObjeto[k] = true end
    Categorias.porId[c.id] = c
end

--- La categoría de una clave "c:...", o nil.
function Categorias.de(clave)
    local id = string.match(clave, "^c:(.+)$")
    return id and Categorias.porId[id] or nil
end

--- El objeto de una clave "t:...", o nil.
function Categorias.objetoDe(clave) return string.match(clave, "^t:(.+)$") end

function Categorias.valida(clave)
    return type(clave) == "string" and (Categorias.de(clave) ~= nil or Categorias.objetoDe(clave) ~= nil)
end

--- que: { tipo = "Base.Nails", clase = "materials", etiqueta = "Material", inservible }.
function Categorias.encaja(clave, que)
    if que.inservible then return false end
    local objeto = Categorias.objetoDe(clave)
    if objeto then return que.tipo == objeto end
    local c = Categorias.de(clave)
    if not c then return false end
    if c.esObjeto[que.tipo or ""] then return true end
    if c.etiqueta then return que.etiqueta == c.etiqueta end
    return c.esClase[que.clase or ""] == true
end

--- La primera categoría en la que encaja, o nil.
function Categorias.buscar(que)
    for _, c in ipairs(Categorias.LISTA) do if Categorias.encaja(c.clave, que) then return c end end
    return nil
end

--- Si alguna de estas habitaciones (en minúsculas) es de las buenas para la categoría.
function Categorias.sala(c, habitaciones)
    for _, nombre in ipairs(habitaciones) do
        for _, palabra in ipairs(c.salas) do
            if string.find(nombre, palabra, 1, true) then return true end
        end
    end
    return false
end

return Categorias
