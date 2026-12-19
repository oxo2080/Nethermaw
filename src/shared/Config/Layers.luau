--!strict
-- Warstwy otchłani i przeliczanie głębokości (01_Swiat_i_Otchlan.md §2).
-- Krawędź stoi na Y = 0, mapa schodzi w dół. 1 stud ≈ 0,28 m, więc głębokość w metrach = −Y · 0,28.
-- Workspace.FallenPartsDestroyHeight = −14 000 studów (≈ 3920 m) — poniżej dna Paszczy.

export type Layer = { id: number, bottom: number } -- bottom: dolna granica warstwy w metrach gry

local METERS_PER_STUD = 0.28

-- shortcut: warstwa 0 to po prostu „Y ≥ 0”; gdy powstanie mapa, Krawędź i obozowiska dostaną własne strefy.
local LIST: { Layer } = {
	{ id = 0, bottom = 0 }, -- Krawędź (miasto)
	{ id = 1, bottom = 150 }, -- Jasny Gaj
	{ id = 2, bottom = 400 }, -- Zmierzchowy Bór
	{ id = 3, bottom = 900 }, -- Korzenna Katedra
	{ id = 4, bottom = 1800 }, -- Gnijące Głębie
	{ id = 5, bottom = 3500 }, -- Szpik
	{ id = 6, bottom = math.huge }, -- Paszcza
}

local Layers = {
	List = LIST,
	METERS_PER_STUD = METERS_PER_STUD,
}

-- Głębokość w metrach gry dla wysokości Y w studach (nad Krawędzią = 0).
function Layers.depthAt(y: number): number
	return math.max(0, -y * METERS_PER_STUD)
end

-- Numer warstwy dla wysokości Y w studach.
function Layers.layerAt(y: number): number
	local depth = Layers.depthAt(y)
	for _, layer in LIST do
		if depth <= layer.bottom then
			return layer.id
		end
	end
	return LIST[#LIST].id
end

return Layers
