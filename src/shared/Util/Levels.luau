--!strict
-- Krzywa XP i awanse (05_Drzewko_Umiejetnosci.md §1, liczby w Config/Progression).
-- Czysta logika na tabeli { level, xp, skillPoints } — działa na danych postaci i w samoteście.

local Progression = require(script.Parent.Parent.Config.Progression)

export type State = { level: number, xp: number, skillPoints: number }

local Levels = {}

-- XP potrzebne na awans z poziomu `level` na następny; nil na maksymalnym poziomie.
-- 1e-9: n^1,5 dla kwadratów (4, 9, 16…) bywa o włos poniżej całkowitej, a floor zjadłby 1 XP.
function Levels.xpToNext(level: number): number?
	if level >= Progression.MAX_LEVEL then
		return nil
	end
	return math.floor(Progression.XP_BASE * level ^ Progression.XP_EXPONENT + Progression.XP_FLAT + 1e-9)
end

-- Dodaje XP do stanu na miejscu (wiele awansów naraz też działa); co 5. poziom daje punkty umiejętności.
-- Na maksymalnym poziomie XP przepada. Zwraca liczbę zdobytych poziomów.
function Levels.addXp(state: State, amount: number): number
	local gained = 0
	state.xp += amount
	while true do
		local need = Levels.xpToNext(state.level)
		if need == nil then
			state.xp = 0
			break
		end
		if state.xp < need then
			break
		end
		state.xp -= need
		state.level += 1
		gained += 1
		if state.level % Progression.POINTS_EVERY_LEVELS == 0 then
			state.skillPoints += Progression.POINTS_PER_MILESTONE
		end
	end
	return gained
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function Levels.selfTest(): number
	local failures = 0
	local function check(name: string, got: any, expected: any)
		if got ~= expected then
			failures += 1
			warn(`[Levels] {name}: {got}, expected {expected}`)
		end
	end
	-- tabela z 05 §1
	for level, expected in
		{ [1] = 100, [4] = 660, [9] = 2180, [19] = 6645, [29] = 12513, [39] = 19504, [49] = 27460, [59] = 36275 }
	do
		check(`xpToNext({level})`, Levels.xpToNext(level), expected)
	end
	check("xpToNext(60)", Levels.xpToNext(60), nil)
	local total = 0
	for level = 1, Progression.MAX_LEVEL - 1 do
		total += Levels.xpToNext(level) :: number
	end
	check("suma XP do poziomu 60", total, 874977)

	local state: State = { level = 1, xp = 0, skillPoints = 0 }
	check("99 XP", Levels.addXp(state, 99), 0)
	check("+1 XP → awans", Levels.addXp(state, 1), 1)
	check("poziom po awansie", state.level, 2)
	check("xp po awansie", state.xp, 0)
	check("awans z nadwyżką", Levels.addXp(state, (Levels.xpToNext(2) :: number) + 7), 1)
	check("nadwyżka zostaje", state.xp, 7)

	local full: State = { level = 1, xp = 0, skillPoints = 0 }
	Levels.addXp(full, 100000000)
	check("limit poziomu", full.level, Progression.MAX_LEVEL)
	check("xp na limicie", full.xp, 0)
	check("maks. punkty z poziomów", full.skillPoints, 36) -- 12 × 3

	local five: State = { level = 4, xp = 0, skillPoints = 0 }
	Levels.addXp(five, Levels.xpToNext(4) :: number)
	check("poziom 5 daje 3 punkty", five.skillPoints, 3)
	return failures
end

return Levels
