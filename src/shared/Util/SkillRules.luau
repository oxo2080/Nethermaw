--!strict
-- Reguły drzewka (05_Drzewko_Umiejetnosci.md §1): odblokowanie węzła i reset. Czysta logika na danych postaci —
-- serwer (SkillTreeService) decyduje, klient może z canUnlock tylko wyszarzać przyciski.

local SkillTree = require(script.Parent.Parent.Config.SkillTree)

export type Character = { skillPoints: number, skillTree: { [string]: boolean } }
export type Reason = "unknown" | "owned" | "locked" | "points"

local SkillRules = {}

function SkillRules.canUnlock(character: Character, nodeId: string): (boolean, Reason?)
	local node = SkillTree.Nodes[nodeId]
	if node == nil then
		return false, "unknown"
	end
	if character.skillTree[nodeId] then
		return false, "owned"
	end
	if node.requires ~= nil and not character.skillTree[node.requires] then
		return false, "locked"
	end
	if character.skillPoints < node.cost then
		return false, "points"
	end
	return true, nil
end

-- Odblokowuje węzeł i pobiera punkty; zmienia dane na miejscu.
function SkillRules.unlock(character: Character, nodeId: string): (boolean, Reason?)
	local ok, reason = SkillRules.canUnlock(character, nodeId)
	if not ok then
		return false, reason
	end
	character.skillPoints -= SkillTree.Nodes[nodeId].cost
	character.skillTree[nodeId] = true
	return true, nil
end

-- Zeruje drzewko i zwraca wydane punkty. Nie dotyka Ścieżki przemiany ani Brzemion (to inne pola postaci).
-- shortcut: węzeł usunięty z configu przepada bez zwrotu punktów; przy zmianie drzewka dopisać migrację.
function SkillRules.reset(character: Character): number
	local refunded = 0
	for nodeId in character.skillTree do
		local node = SkillTree.Nodes[nodeId]
		if node ~= nil then
			refunded += node.cost
		end
	end
	character.skillPoints += refunded
	table.clear(character.skillTree)
	return refunded
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function SkillRules.selfTest(): number
	local failures = 0
	local function check(name: string, got: any, expected: any)
		if got ~= expected then
			failures += 1
			warn(`[SkillRules] {name}: {got}, expected {expected}`)
		end
	end
	-- koszty ścieżek z 05: strony magii po 14, reszta po 12
	for _, p in SkillTree.Paths do
		local sum = 0
		for _, cost in p.costs do
			sum += cost
		end
		check(`koszt ścieżki {p.id}`, sum, if p.branch == "Magic" then 14 else 12)
	end
	check("liczba ścieżek", #SkillTree.Paths, 12)

	local c: Character = { skillPoints = 4, skillTree = {} }
	local ok, reason = SkillRules.unlock(c, "Blades_2")
	check("kolejność: bez węzła 1", ok, false)
	check("powód: zablokowany", reason, "locked")
	check("punkty nietknięte", c.skillPoints, 4)
	check("węzeł 1", (SkillRules.unlock(c, "Blades_1")), true)
	check("punkty po węźle 1", c.skillPoints, 3)
	_, reason = SkillRules.unlock(c, "Blades_1")
	check("powód: już jest", reason, "owned")
	check("węzeł 2", (SkillRules.unlock(c, "Blades_2")), true)
	check("punkty po węźle 2", c.skillPoints, 1)
	_, reason = SkillRules.unlock(c, "Blades_3")
	check("powód: za mało punktów", reason, "points")
	_, reason = SkillRules.unlock(c, "Nope_1")
	check("powód: nieznany", reason, "unknown")
	_, reason = SkillRules.unlock(c, "Blades_9")
	check("powód: nieznany numer", reason, "unknown")
	check("ścieżki są niezależne", (SkillRules.unlock(c, "Defense_1")), true)

	check("zwrot przy resecie", SkillRules.reset(c), 4) -- 1 + 2 + 1
	check("punkty po resecie", c.skillPoints, 4)
	check("drzewko puste po resecie", next(c.skillTree), nil)
	return failures
end

return SkillRules
