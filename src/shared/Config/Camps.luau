--!strict
-- Obozowiska (01_Swiat_i_Otchlan.md §2 i §6): każda warstwa poza Paszczą ma obozowisko; odpoczynek ustawia `spawnCamp`.
-- Obozowisko w świecie to model albo część z tagiem „Campfire” i atrybutem CampId (klucz z tej listy); CampService dokłada do niego
-- podpowiedzi „Rest” i „Cook”. Źródło wody: tag „WaterSource”. Mapa i modele są zadaniem osobnym (Studio / kolega), kod już działa na tagach.
-- Nazwy dla gracza: Config/Strings.Camps.

export type Camp = { id: string, layer: number }

local LIST: { Camp } = {
	{ id = "Brink", layer = 0 }, -- Krawędź (start)
	{ id = "BrightGrove", layer = 1 }, -- Jasny Gaj
	{ id = "DuskWood", layer = 2 }, -- Zmierzchowy Bór
	{ id = "RootCathedral", layer = 3 }, -- Korzenna Katedra
	{ id = "RottenDepths", layer = 4 }, -- Gnijące Głębie
	{ id = "Marrow", layer = 5 }, -- Szpik (warstwa 6, Paszcza, nie ma obozowiska)
}

local BY_ID: { [string]: Camp } = {}
for _, camp in LIST do
	BY_ID[camp.id] = camp
end

return table.freeze({
	List = table.freeze(LIST),
	ById = table.freeze(BY_ID),
	Default = "Brink",
	CampTag = "Campfire",
	WaterTag = "WaterSource",
})
