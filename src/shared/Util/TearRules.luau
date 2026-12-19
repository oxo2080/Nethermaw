--!strict
-- Reguły podarcia ubrań (czyste funkcje, bez Roblox API — łatwe do samotestu). Config: Shared/Config/Tear.
local Tear = require(script.Parent.Parent.Config.Tear)

local TearRules = {}

-- Stan wizualny 0..3 dla skumulowanej utraconej części maks. HP.
function TearRules.stateFor(fraction: number): number
	local state = 0
	for i, threshold in Tear.Thresholds do
		if fraction >= threshold then
			state = i
		end
	end
	return math.min(state, Tear.MaxState)
end

-- Dolicza stratę HP. Odrzuca NaN, wartości ujemne i nieskończone (leczenie nie cofa podarcia).
function TearRules.add(fraction: number, lostHp: number, maxHp: number): number
	if lostHp ~= lostHp or maxHp ~= maxHp or lostHp <= 0 or maxHp <= 0 or lostHp == math.huge or maxHp == math.huge then
		return fraction
	end
	return fraction + lostHp / maxHp
end

function TearRules.selfTest(): number
	local fails = 0
	local function check(name: string, got: any, want: any)
		if got ~= want then
			fails += 1
			warn(`[TearRules] {name}: got {got}, want {want}`)
		end
	end
	local f = 0
	check("start", TearRules.stateFor(f), 0)
	f = TearRules.add(f, 25, 100)
	check("-25 HP -> stan 1", TearRules.stateFor(f), 1)
	-- leczenie to brak wywołania add: ułamek zostaje
	check("leczenie nie cofa", TearRules.stateFor(f), 1)
	f = TearRules.add(f, 20, 100)
	check("-20 HP -> stan 2", TearRules.stateFor(f), 2)
	f = TearRules.add(f, 30, 100)
	check("-30 HP -> stan 3", TearRules.stateFor(f), 3)
	f = TearRules.add(f, 500, 100)
	check("max 3", TearRules.stateFor(f), 3)
	check("NaN", TearRules.add(0.1, 0 / 0, 100), 0.1)
	check("ujemna strata", TearRules.add(0.1, -5, 100), 0.1)
	check("inf", TearRules.add(0.1, math.huge, 100), 0.1)
	check("maxHp 0", TearRules.add(0.1, 5, 0), 0.1)
	check("tuż pod progiem", TearRules.stateFor(0.1999), 0)
	return fails
end

return TearRules
