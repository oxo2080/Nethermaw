--!strict
-- Drzewko umiejętności (05_Drzewko_Umiejetnosci.md): 4 gałęzie, 12 ścieżek, węzły odblokowuje się po kolei.
-- Węzeł = "<ścieżka>_<numer>" (np. "Blades_3"); wymaga poprzedniego węzła tej ścieżki. Zapis: character.skillTree[id] = true.
-- Nazwy i opisy węzłów (tekst w grze) dojdą do Strings razem z UI drzewka — tu tylko struktura i koszty.
-- shortcut: Zakazane Strony (EarthCircles_7) wymagają też strony z warstwy 4+; ekwipunku jeszcze nie ma, więc tego nie sprawdzamy.

export type Path = { id: string, branch: string, costs: { number } }
export type Node = { id: string, path: string, branch: string, index: number, cost: number, requires: string? }

local function path(id: string, branch: string, costs: { number }): Path
	return table.freeze({ id = id, branch = branch, costs = table.freeze(costs) })
end

-- Ścieżki bojowe, ciała i rzemiosła: 5 węzłów po 1 / 2 / 2 / 3 / 4 = 12 pkt.
local function standard(id: string, branch: string): Path
	return path(id, branch, { 1, 2, 2, 3, 4 })
end

local PATHS: { Path } = {
	-- Magia i Alchemia: trzy strony po 14 pkt
	path("EarthCircles", "Magic", { 1, 1, 2, 2, 2, 3, 3 }),
	path("ReadyCircles", "Magic", { 1, 1, 1, 2, 2, 2, 2, 3 }),
	path("Incantations", "Magic", { 1, 1, 2, 2, 2, 3, 3 }),
	standard("Blades", "Combat"),
	standard("Blunts", "Combat"),
	standard("Defense", "Combat"),
	standard("Endurance", "Body"),
	standard("Automail", "Body"),
	standard("Senses", "Body"),
	standard("Gathering", "Craft"),
	standard("Smithing", "Craft"),
	standard("Brewing", "Craft"),
}

local nodes: { [string]: Node } = {}
local pathNodes: { [string]: { string } } = {}
for _, p in PATHS do
	local list = {}
	for index, cost in p.costs do
		local id = `{p.id}_{index}`
		nodes[id] = table.freeze({
			id = id,
			path = p.id,
			branch = p.branch,
			index = index,
			cost = cost,
			requires = if index > 1 then `{p.id}_{index - 1}` else nil,
		})
		table.insert(list, id)
	end
	pathNodes[p.id] = table.freeze(list)
end

return table.freeze({
	Paths = table.freeze(PATHS),
	Nodes = table.freeze(nodes) :: { [string]: Node },
	PathNodes = table.freeze(pathNodes) :: { [string]: { string } },
})
