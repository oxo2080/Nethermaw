--!strict
-- Suma modyfikatorów statystyk postaci (04_Rzemioslo_i_Postac.md §1a–1b): rasa + wariant + Brzemiona, wszystko w %.
-- Systemy pytają o jedną statystykę (np. "MaxHealth", "HungerDrain") i dostają mnożnik, nie znają źródeł.

local Races = require(script.Parent.Parent.Config.Races)
local Burdens = require(script.Parent.Parent.Config.Burdens)
local StatSources = require(script.Parent.Parent.Config.StatSources)

export type Subject = { race: string?, raceVariant: string?, burdens: { string } }

local StatMods = {}

local function sum(list: { StatSources.StatMod }?, stat: string): number
	local total = 0
	if list ~= nil then
		for _, mod in list do
			if mod.stat == stat then
				total += mod.value
			end
		end
	end
	return total
end

-- Suma w procentach (np. -15 = 15% mniej).
function StatMods.total(subject: Subject, stat: string): number
	local total = 0
	local race = if subject.race ~= nil then Races.ById[subject.race] else nil
	if race ~= nil then
		total += sum(race.stats, stat)
	end
	if subject.raceVariant ~= nil then
		total += sum(StatSources.Variants[subject.raceVariant], stat)
	end
	for _, burden in subject.burdens do
		total += sum(StatSources.Burdens[burden], stat)
	end
	if stat == "XPGain" then
		-- każde Brzemię ponad pierwsze daje dodatkowe XP (04 §1b)
		total += math.max(0, #subject.burdens - 1) * Burdens.XP_PER_EXTRA * 100
	end
	return total
end

-- Mnożnik do pomnożenia wartości bazowej (nie niższy od 0).
function StatMods.multiplier(subject: Subject, stat: string): number
	return math.max(0, 1 + StatMods.total(subject, stat) / 100)
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function StatMods.selfTest(): number
	local failures = 0
	local function check(name: string, got: any, expected: any)
		if math.abs(got - expected) > 1e-9 then
			failures += 1
			warn(`[StatMods] {name}: {got}, expected {expected}`)
		end
	end
	local plain: Subject = { race = "Human", raceVariant = "Brinkborn", burdens = { "Ravenous" } }
	check("rasa: Ludzie +5% XP, jedno Brzemię bez dodatku", StatMods.total(plain, "XPGain"), 5)
	check("Brzemię: głód +50%", StatMods.total(plain, "HungerDrain"), 50)
	check("Brzemię: +10% max HP", StatMods.multiplier(plain, "MaxHealth"), 1.1)
	local mixed: Subject =
		{ race = "Human", raceVariant = "Wayfarer", burdens = { "Ravenous", "GlassJaw", "Misfortune" } }
	check("wariant + Brzemię: głód +50% −10%", StatMods.total(mixed, "HungerDrain"), 40)
	check("HP: +10% −15%", StatMods.total(mixed, "MaxHealth"), -5)
	check("XP: rasa 5 + Pech 15 + 2 Brzemiona ponad pierwsze", StatMods.total(mixed, "XPGain"), 5 + 15 + 10)
	local empty: Subject = { race = nil, raceVariant = nil, burdens = {} }
	check("pusty: mnożnik 1", StatMods.multiplier(empty, "MaxHealth"), 1)
	local huge: Subject = {
		race = nil,
		raceVariant = nil,
		burdens = { "ShortBreath", "ShortBreath", "ShortBreath", "ShortBreath", "ShortBreath" },
	}
	check("mnożnik nie schodzi poniżej 0", StatMods.multiplier(huge, "MaxStamina"), 0)
	check(
		"nieznana rasa i wariant",
		StatMods.total({ race = "Nope", raceVariant = "Nope", burdens = { "Nope" } }, "MaxHealth"),
		0
	)
	return failures
end

return StatMods
