--!strict
-- Rasy, linie i warianty (04_Rzemioslo_i_Postac.md §1a). Tu tylko ID i zasady losowania;
-- nazwy i opisy dla gracza są w Config/Strings (Races, Lineages, Variants).

export type Rarity = "Common" | "Uncommon" | "Rare" | "Legendary"
export type Variant = { id: string, rarity: Rarity }
export type StatMod = { stat: string, value: number } -- value w %, nazwy statystyk: Config/Stats
export type Race = { id: string, hidden: boolean, lineages: { string }?, variants: { Variant }, stats: { StatMod } }

local function mods(list: { { any } }): { StatMod }
	local out = {}
	for _, pair in list do
		table.insert(out, { stat = pair[1], value = pair[2] })
	end
	return out
end

local function variants(common: string, uncommon: string, rare: string, legendary: string): { Variant }
	return {
		{ id = common, rarity = "Common" },
		{ id = uncommon, rarity = "Uncommon" },
		{ id = rare, rarity = "Rare" },
		{ id = legendary, rarity = "Legendary" },
	}
end

-- Kolejność = kolejność kart w kreatorze.
local LIST: { Race } = {
	{
		id = "Human",
		hidden = false,
		variants = variants("Brinkborn", "Wayfarer", "AlchemistBlood", "AbyssTouched"),
		stats = mods({ { "MaxEssence", 10 }, { "XPGain", 5 }, { "ImplantRecovery", -25 } }),
	},
	{
		id = "Beastkin",
		hidden = false,
		lineages = { "Lupine", "Feline", "Ursine", "Reptilian", "Avian" },
		variants = variants("Striped", "Dun", "Albino", "Shadowpelt"),
		stats = mods({ { "WalkSpeed", 5 }, { "MaxStamina", 10 }, { "HungerDrain", 10 } }),
	},
	{
		id = "Deepborn",
		hidden = false,
		variants = variants("Paleface", "WetEye", "SaltVeined", "Lanterneye"),
		stats = mods({ { "DarkVision", 25 }, { "HungerDrain", -15 }, { "ThirstDrain", -15 }, { "MaxHealth", -5 } }),
	},
	{
		id = "Tideborn",
		hidden = false,
		variants = variants("Reefling", "Silt", "Pearlscale", "Deepglow"),
		stats = mods({ { "SwimSpeed", 25 }, { "BreathTime", 100 }, { "ThirstDrain", 25 } }),
	},
	{
		id = "Insectoid",
		hidden = false,
		lineages = { "Beetle", "Mantis", "Spider", "Moth" },
		variants = variants("Dullshell", "Iridescent", "Spined", "Goldcarapace"),
		stats = mods({ { "SlashDamageTaken", -15 }, { "ClimbSpeed", 20 }, { "BluntDamageTaken", 20 } }),
	},
	{
		id = "Mycelian",
		hidden = false,
		variants = variants("Moldling", "Capcrown", "Glowcap", "VioletCore"),
		stats = mods({
			{ "PoisonDamageTaken", -25 },
			{ "HealingReceived", 15 },
			{ "FireDamageTaken", 20 },
			{ "ThirstDrain", 15 },
		}),
	},
	{
		id = "Florakin",
		hidden = false,
		variants = variants("Mossback", "Autumnal", "Bloomed", "Nightbloom"),
		stats = mods({ { "HealingReceived", 10 }, { "ThirstDrain", -20 }, { "FireDamageTaken", 20 } }),
	},
	{
		id = "Crystalkin",
		hidden = false,
		variants = variants("Quartz", "Amethyst", "Obsidian", "Prismatic"),
		stats = mods({
			{ "MaxEssence", 15 },
			{ "SlashDamageTaken", -10 },
			{ "WalkSpeed", -5 },
			{ "BluntDamageTaken", 10 },
		}),
	},
	-- Ukryta: tylko z rytuału Surowego Kamienia Bestii, nigdy w kreatorze.
	{
		id = "Stoneheart",
		hidden = true,
		variants = variants("Greystone", "Veined", "Bloodstone", "Abyssstone"),
		stats = mods({ { "MaxHealth", 10 }, { "PostureDamageTaken", -10 } }),
	},
}

local BY_ID: { [string]: Race } = {}
for _, race in LIST do
	BY_ID[race.id] = race
end

-- Szanse wariantu w procentach (pokazywane graczowi przed losowaniem — wymóg płatnych losowań).
local RARITY_WEIGHTS: { [Rarity]: number } = { Common = 40, Uncommon = 30, Rare = 20, Legendary = 10 }

local Races = {
	List = LIST,
	ById = BY_ID,
	RarityWeights = RARITY_WEIGHTS,
}

-- Losuje wariant rasy wg RARITY_WEIGHTS. `roll` = liczba z [0, 100) (serwer podaje Random, test podaje stałe).
function Races.pickVariant(race: Race, roll: number): string
	local acc = 0
	for _, variant in race.variants do
		acc += RARITY_WEIGHTS[variant.rarity]
		if roll < acc then
			return variant.id
		end
	end
	return race.variants[#race.variants].id
end

function Races.findVariant(variantId: string): Variant?
	for _, race in LIST do
		for _, variant in race.variants do
			if variant.id == variantId then
				return variant
			end
		end
	end
	return nil
end

return Races
