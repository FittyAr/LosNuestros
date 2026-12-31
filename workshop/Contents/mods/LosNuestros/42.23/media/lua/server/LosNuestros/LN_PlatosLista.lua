-- Los platos que se preparan en la base, con los datos del juego: qué sale de cada uno, los pasos previos y las latas.

local Lista = {}
LN.PlatosLista = Lista

-- da: los objetos que salen, según el recipiente. fuego: se cocina al final. minimo: ingredientes sin contar las especias.
-- antes: recetas que dejan lista la base, de la preferida a la alternativa. micro: también vale el microondas.
Lista.LISTA = {
    { id = "estofado", fuego = true, minimo = 2, da = { "Base.PotOfStew", "Base.PotForgedStew" } },
    { id = "sopa", fuego = true, minimo = 2, da = { "Base.PotOfSoupRecipe", "Base.PotForgedSoupRecipe" } },
    { id = "salteado", fuego = true, minimo = 2, da = { "Base.PanFriedVegetables", "Base.GriddlePanFriedVegetables", "Base.PanFriedVegetablesForged" } },
    { id = "asado", fuego = true, minimo = 2, da = { "Base.PanFriedVegetables2" } },
    { id = "pasta", fuego = true, minimo = 1, da = { "Base.PastaPot", "Base.PastaPotForged", "Base.PastaPan", "Base.PastaPanCopper" }, antes = { "PlacePastaInCookingPot2", "PlacePastaInSaucepan2" } },
    { id = "arroz", fuego = true, minimo = 1, da = { "Base.RicePot", "Base.RicePotForged", "Base.RicePan", "Base.RicePanCopper" }, antes = { "PlaceRiceInCookingPot2", "PlaceRiceInSaucepan2" } },
    { id = "pizza", fuego = true, minimo = 1, da = { "Base.PizzaRecipe" }, antes = { "MakePizza" } },
    { id = "tarta", fuego = true, minimo = 1, da = { "Base.PieWholeRaw", "Base.PieWholeRawSweet" }, antes = { "PlacePieInBakingPan" } },
    { id = "pastel", fuego = true, minimo = 1, da = { "Base.CakeRaw", "Base.BakingTray_Muffin_Recipe" }, antes = { "PlaceCakeInBakingPan", "PrepareMuffins" } },
    { id = "omelette", fuego = true, minimo = 1, da = { "Base.OmeletteRecipe", "Base.OmeletteRecipeForged" }, antes = { "PrepareOmelette" } },
    { id = "avena", fuego = true, micro = true, minimo = 1, da = { "Base.Oatmeal" }, antes = { "MakeBowlOfOatmeal" } },
    { id = "hamburguesa", minimo = 2, da = { "Base.BurgerRecipe" } },
    { id = "perrito", minimo = 1, da = { "Base.Hotdog" }, antes = { "MakeHotDog" } },
    { id = "sandwich", minimo = 2, da = { "Base.Sandwich", "Base.BaguetteSandwich" } },
    { id = "taco", minimo = 2, da = { "Base.TacoRecipe", "Base.BurritoRecipe" } },
    { id = "ensalada", minimo = 2, da = { "Base.Salad", "Base.SaladClay" } },
    { id = "frutas", minimo = 2, da = { "Base.FruitSalad", "Base.FruitSaladClay" } },
}

local OLLA, CAZO, CUENCO = { "Base.Pot", "Base.PotForged" }, { "Base.Saucepan", "Base.SaucepanCopper" }, { "Base.Bowl", "Base.ClayBowl" }
local REMOVER, HARINA = { "Base.Spoon", etiqueta = "MIXING_UTENSIL" }, { "Base.Flour2", etiqueta = "FLOUR" }
local HUEVOS, GRASA, AZUCAR = { "Base.Egg", etiqueta = "EGG" }, { "Base.Butter", etiqueta = "BAKING_FAT" }, { "Base.Sugar", etiqueta = "SUGAR" }

-- Pasos previos. pide: cada cosa es una lista de tipos equivalentes; con etiqueta vale todo lo que la lleve y el primero
-- es el ejemplo que se nombra. de: si no está, se hace con esa otra receta. agua: litros.
Lista.PASOS = {
    PlacePastaInCookingPot2 = { pide = { OLLA, { "Base.Pasta", etiqueta = "PASTA" } }, agua = 1.5 },
    PlacePastaInSaucepan2 = { pide = { CAZO, { "Base.Pasta", etiqueta = "PASTA" } }, agua = 0.6 },
    PlaceRiceInCookingPot2 = { pide = { OLLA, { "Base.Rice" } }, agua = 1.5 },
    PlaceRiceInSaucepan2 = { pide = { CAZO, { "Base.Rice" } }, agua = 0.6 },
    MakeBowlOfOatmeal = { pide = { CUENCO, { "Base.OatsRaw" } }, agua = 0.3 },
    PrepareOmelette = { pide = { { "Base.Pan", "Base.PanForged" }, REMOVER, HUEVOS } },
    MakeHotDog = { pide = { { "Base.BunsHotdog_single" }, { "Base.Hotdog_single" } } },
    MakePizza = { pide = { { "Base.RollingPin", etiqueta = "ROLLING_PIN" }, REMOVER, CUENCO, HARINA, { "Base.Salt" }, { "Base.Cheese" }, { "Base.TomatoPaste", etiqueta = "PIZZA_SAUCE" }, { "Base.Yeast" } }, agua = 0.5 },
    MakePieDough = { pide = { { "Base.RollingPin", etiqueta = "ROLLING_PIN" }, REMOVER, CUENCO, HARINA, { "Base.Butter", "Base.Lard", "Base.Margarine" }, { "Base.Salt", "Base.SeasoningSalt" } }, agua = 2 },
    PlacePieInBakingPan = { pide = { { "Base.BakingPan" }, { "Base.RollingPin" }, { "Base.PieDough", de = "MakePieDough" } } },
    MakeCakeBatter = { pide = { REMOVER, CUENCO, HARINA, GRASA, AZUCAR, HUEVOS, { "Base.Yeast" } } },
    PlaceCakeInBakingPan = { pide = { { "Base.BakingPan" }, { "Base.CakeBatter", de = "MakeCakeBatter" } } },
    PrepareMuffins = { pide = { { "Base.MuffinTray" }, REMOVER, CUENCO, HARINA, GRASA, AZUCAR, HUEVOS } },
}

-- { cerrada, abierta, sin cuchillo, sin herramienta }: con abrelatas se abren todas; la de atún, solo con él.
Lista.LATAS = {
    { "Base.CannedTomato2", "Base.CannedTomatoOpen" }, { "Base.CannedPotato2", "Base.CannedPotatoOpen" }, { "Base.CannedCarrots2", "Base.CannedCarrotsOpen" }, { "Base.CannedPeas", "Base.CannedPeasOpen" },
    { "Base.CannedCorn", "Base.CannedCornOpen" }, { "Base.TinnedBeans", "Base.OpenBeans" }, { "Base.CannedCornedBeef", "Base.CannedCornedBeefOpen", false, true }, { "Base.CannedSardines", "Base.CannedSardinesOpen", false, true },
    { "Base.TunaTin", "Base.TunaTinOpen", true }, { "Base.CannedBolognese", "Base.CannedBologneseOpen" }, { "Base.CannedMushroomSoup", "Base.CannedMushroomSoupOpen" }, { "Base.CannedChili", "Base.CannedChiliOpen" },
    { "Base.CannedFruitCocktail", "Base.CannedFruitCocktailOpen" }, { "Base.CannedPeaches", "Base.CannedPeachesOpen" }, { "Base.CannedPineapple", "Base.CannedPineappleOpen" },
}

return Lista
