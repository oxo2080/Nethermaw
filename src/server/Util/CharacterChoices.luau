--!strict
-- Sprawdza wybory z kreatora postaci przysłane przez klienta (04_Rzemioslo_i_Postac.md §1 „Walidacja”).
-- Czysta funkcja (bez filtra imienia i bez losowania) — da się ją testować bez gracza.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Races = require(ReplicatedStorage.Shared.Config.Races)
local Burdens = require(ReplicatedStorage.Shared.Config.Burdens)
local Appearance = require(ReplicatedStorage.Shared.Config.Appearance)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)
local PackedColor = require(ReplicatedStorage.Shared.Util.PackedColor)
local RaceSets = require(ReplicatedStorage.Shared.Config.RaceSets)
local TraitMeshes = require(ReplicatedStorage.Shared.Config.TraitMeshes)

export type Choices = {
	race: string,
	lineage: string?,
	burdens: { string },
	gender: string,
	skinTone: number,
	hair: number,
	hair2: number, -- 0 = bez drugiej fryzury
	coat: number, -- 0 = bez zmiany koloru kurtki
	headParts: { number }?, -- tylko rasy z głową 3D (Looks.headFor)
	traitParts: { number }?, -- tylko linie z zestawami akcesoriów (RaceSets.Lines)
	hairColor: number,
	hairCustom: number?,
	face: number,
	mark2: number,
	eyes: number,
	eyeColor: number,
	eyeCustom: number?,
	brows: number,
	nose: number,
	mouth: number,
	outfit: string,
	name: unknown, -- imię sprawdza SlotService (filtr tekstu Robloxa)
}

local CharacterChoices = {}

local function isIndex(value: unknown, count: number): boolean
	return typeof(value) == "number" and value == value and value % 1 == 0 and value >= 1 and value <= count
end

export type AppearanceChoices = {
	gender: string,
	skinTone: number,
	hair: number,
	hair2: number, -- 0 = bez drugiej fryzury
	coat: number, -- 0 = bez zmiany koloru kurtki
	headParts: { number }?, -- tylko rasy z głową 3D (Looks.headFor)
	traitParts: { number }?, -- tylko linie z zestawami akcesoriów (RaceSets.Lines)
	hairColor: number,
	hairCustom: number?,
	face: number,
	mark2: number,
	eyes: number,
	eyeColor: number,
	eyeCustom: number?,
	brows: number,
	nose: number,
	mouth: number,
}

-- Sam wygląd (kreator i ekran Customize): numery z list w Config/Appearance i Config/Looks.
-- Głowa 3D z opcjami (Looks.headFor): numer opcji w każdym slocie, dokładnie tyle wpisów, ile slotów.
local function validateHeadParts(value: unknown, headId: string?): (boolean, { number }?)
	if headId == nil then
		return value == nil, nil
	end
	local head = TraitMeshes.Heads[headId]
	if head == nil or typeof(value) ~= "table" then
		return false, nil
	end
	local count = 0
	for _ in value :: { [any]: any } do
		count += 1
	end
	if count ~= #head.slots then
		return false, nil
	end
	local parts: { number } = {}
	for i, slot in head.slots do
		local v = (value :: { [any]: any })[i]
		if not isIndex(v, #slot.options) then
			return false, nil
		end
		parts[i] = v
	end
	return true, parts
end

-- Akcesoria linii (RaceSets): numer opcji w każdym miejscu linii (ostatnia opcja = brak). Brak pola = pierwsze opcje (stare zapisy).
local function validateTraitParts(value: unknown, lineage: string?): (boolean, { number }?)
	local line = if lineage ~= nil then RaceSets.Lines[lineage] else nil
	if value == nil then
		return true, nil
	end
	if line == nil or typeof(value) ~= "table" then
		return false, nil
	end
	local count = 0
	for _ in value :: { [any]: any } do
		count += 1
	end
	if count ~= #line.slots then
		return false, nil
	end
	local parts: { number } = {}
	for i, slotDef in line.slots do
		local v = (value :: { [any]: any })[i]
		if not isIndex(v, RaceSets.optionCount(slotDef)) then
			return false, nil
		end
		parts[i] = v
	end
	return true, parts
end

-- Paleta skóry zależy od rasy (Looks.skinPalette), opcje głowy 3D od rasy i linii (Looks.headFor).
function CharacterChoices.validateAppearance(payload: unknown, raceId: string?, lineage: string?): AppearanceChoices?
	if typeof(payload) ~= "table" then
		return nil
	end
	local p = payload :: { [any]: any }
	local headOk, headParts = validateHeadParts(p.headParts, Looks.headFor(raceId, lineage))
	local traitsOk, traitParts = validateTraitParts(p.traitParts, lineage)
	if
		not headOk
		or not traitsOk
		or not isIndex(p.gender, #Appearance.Genders)
		or not isIndex(p.skinTone, #Looks.skinPalette(raceId, lineage))
		or not isIndex(p.hair, #Looks.Hairstyles)
		or not (p.hair2 == nil or p.hair2 == 0 or isIndex(p.hair2, #Looks.Hairstyles))
		or not (p.coat == nil or p.coat == 0 or isIndex(p.coat, #Appearance.CoatTints))
		or not isIndex(p.hairColor, #Appearance.HairColors)
		or not isIndex(p.face, #Looks.Marks)
		or not isIndex(p.mark2, #Looks.Marks)
		or not isIndex(p.eyes, #Looks.Eyes)
		or not isIndex(p.eyeColor, #Appearance.EyeColors)
		or not isIndex(p.brows, #Looks.Brows)
		or not isIndex(p.nose, #Looks.Noses)
		or not isIndex(p.mouth, #Looks.Mouths)
		or (p.hairCustom ~= nil and not PackedColor.isValid(p.hairCustom))
		or (p.eyeCustom ~= nil and not PackedColor.isValid(p.eyeCustom))
	then
		return nil
	end
	return {
		gender = Appearance.Genders[p.gender],
		skinTone = p.skinTone,
		hair = p.hair,
		hair2 = p.hair2 or 0,
		coat = p.coat or 0,
		headParts = headParts,
		traitParts = traitParts,
		hairColor = p.hairColor,
		hairCustom = p.hairCustom,
		face = p.face,
		mark2 = p.mark2,
		eyes = p.eyes,
		eyeColor = p.eyeColor,
		eyeCustom = p.eyeCustom,
		brows = p.brows,
		nose = p.nose,
		mouth = p.mouth,
	}
end

-- Zwraca znormalizowane wybory albo nil, jeśli cokolwiek jest nie tak.
function CharacterChoices.validate(payload: unknown): Choices?
	if typeof(payload) ~= "table" then
		return nil
	end
	local p = payload :: { [any]: any }

	local race = if typeof(p.race) == "string" then Races.ById[p.race] else nil
	if race == nil or race.hidden then
		return nil
	end

	local lineage: string? = nil
	if race.lineages ~= nil then
		if typeof(p.lineage) ~= "string" or table.find(race.lineages, p.lineage) == nil then
			return nil
		end
		lineage = p.lineage
	elseif p.lineage ~= nil then
		return nil
	end

	-- Brzemiona: lista 1..3 różnych, istniejących ID, bez dziur i dziwnych kluczy.
	if typeof(p.burdens) ~= "table" then
		return nil
	end
	local burdens: { string } = {}
	local count, maxKey = 0, 0
	for key, id in p.burdens do
		if not isIndex(key, Burdens.MAX) or typeof(id) ~= "string" or not Burdens.Valid[id] then
			return nil
		end
		if table.find(burdens, id) ~= nil then
			return nil
		end
		count += 1
		maxKey = math.max(maxKey, key)
		table.insert(burdens, id)
	end
	if count < Burdens.MIN or count ~= maxKey then
		return nil
	end

	local look = CharacterChoices.validateAppearance(p, race.id, lineage)
	if look == nil then
		return nil
	end

	local outfitOk = false
	for _, outfit in Appearance.Outfits do
		if outfit.id == p.outfit then
			outfitOk = true
		end
	end
	if not outfitOk then
		return nil
	end

	return {
		race = race.id,
		lineage = lineage,
		burdens = burdens,
		gender = look.gender,
		skinTone = look.skinTone,
		hair = look.hair,
		hair2 = look.hair2,
		coat = look.coat,
		headParts = look.headParts,
		traitParts = look.traitParts,
		hairColor = look.hairColor,
		hairCustom = look.hairCustom,
		face = look.face,
		mark2 = look.mark2,
		eyes = look.eyes,
		eyeColor = look.eyeColor,
		eyeCustom = look.eyeCustom,
		brows = look.brows,
		nose = look.nose,
		mouth = look.mouth,
		outfit = p.outfit,
		name = p.name,
	}
end

-- Samosprawdzenie (uruchamiane w Studio przez execute_luau): zwraca liczbę błędów.
function CharacterChoices.selfTest(): number
	local good = {
		race = "Beastkin",
		lineage = "Feline",
		burdens = { "Misfortune", "Ravenous" },
		gender = 1,
		skinTone = 3,
		hair = 6,
		hairColor = 2,
		face = 2,
		mark2 = 21,
		eyes = 28,
		eyeColor = 4,
		brows = 13,
		nose = 5,
		mouth = 3,
		outfit = "Smith",
		name = "Test",
	}
	local function with(changes: { [string]: any }, remove: string?): any
		local copy = table.clone(good)
		for k, v in changes do
			copy[k] = v
		end
		if remove then
			copy[remove] = nil -- `{ x = nil }` nie usuwa klucza, więc usuwamy jawnie
		end
		return copy
	end
	local cases: { { any } } = {
		{ good, true },
		{ with({ race = "Human" }, "lineage"), true },
		{ with({ race = "Human" }), false }, -- linia u rasy bez linii
		{ with({}, "lineage"), false }, -- brak wymaganej linii
		{ with({ lineage = "Mantis" }), false }, -- linia innej rasy
		{ with({ race = "Stoneheart" }, "lineage"), false }, -- ukryta rasa
		{ with({ burdens = {} }), false },
		{ with({ burdens = { "Misfortune", "Misfortune" } }), false },
		{ with({ burdens = { "A", "B", "C", "D" } }), false },
		{ with({ burdens = { "Misfortune", "Ravenous", "Branded", "HotBlood" } }), false },
		{ with({ burdens = { [1] = "Misfortune", [3] = "Ravenous" } }), false },
		{ with({ skinTone = 0 / 0 }), false },
		{ with({ skinTone = 1.5 }), false },
		{ with({ hairColor = math.huge }), false },
		{ with({ hair = #Looks.Hairstyles + 1 }), false },
		{ with({ hair = #Looks.Hairstyles }), true },
		{ with({ hair2 = 0 }), true },
		{ with({ hair2 = #Looks.Hairstyles }), true },
		{ with({ hair2 = #Looks.Hairstyles + 1 }), false },
		{ with({ hair2 = -1 }), false },
		{ with({ hair2 = 0.5 }), false },
		{ with({ hair2 = 0 / 0 }), false },
		{ with({ hair2 = "2" }), false },
		{ with({ eyes = 0 }), false },
		{ with({ mouth = "1" }), false },
		{ with({ face = -1 }), false },
		{ with({ hairCustom = 0x7F3FBF, eyeCustom = 0 }), true },
		{ with({ hairCustom = 0x1000000 }), false },
		{ with({ eyeCustom = 1.5 }), false },
		{ with({ hairCustom = 0 / 0 }), false },
		{ with({ eyeCustom = "red" }), false },
		{ with({ mark2 = #Looks.Marks + 1 }), false },
		{ with({}, "mark2"), false },
		{ with({ eyes = #Looks.Eyes + 1 }), false },
		{ with({ brows = #Looks.Brows + 1 }), false },
		{ with({ nose = 0 }), false },
		{ with({}, "brows"), false },
		{ with({ race = "Florakin", skinTone = 5 }, "lineage"), true }, -- własna paleta: 5 odcieni
		{ with({ race = "Florakin", skinTone = 6 }, "lineage"), false },
		{ with({ outfit = "King" }), false },
		{ with({ coat = 6 }), true },
		{ with({ coat = 0 }), true },
		{ with({ coat = 7 }), false },
		{ with({ coat = 1.5 }), false },
		{ with({ headParts = { 1 } }), false }, -- Feline nie ma głowy 3D
		{ with({ race = "Insectoid", lineage = "Mantis" }), true }, -- zestaw akcesoriów: brak pola = pierwsze opcje
		{ with({ race = "Insectoid", lineage = "Mantis", headParts = { 1, 1, 1, 1 } }), false }, -- Mantis nie ma już głowy 3D
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 1, 1 } }), true },
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 2, 2, 3, 2 } }), true }, -- ostatnie opcje = brak
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 3, 1, 1, 1 } }), false }, -- Head ma 2 opcje
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 4, 1 } }), false }, -- Back ma 3 opcje
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 1 } }), false }, -- za mało miejsc
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 1, 1, 1 } }), false },
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 1, 0.5 } }), false },
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 0 / 0, 1 } }), false },
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = "1" }), false },
		-- selene: allow(mixed_table) -- celowo: zła tabela od klienta
		{ with({ race = "Insectoid", lineage = "Mantis", traitParts = { 1, 1, 1, x = 1 } }), false },
		{ with({ traitParts = { 1 } }), false }, -- Feline nie ma zestawu akcesoriów
		{ with({ race = "Beastkin", lineage = "Avian", traitParts = { 2, 2, 2, 2 } }), true },
		{ with({ race = "Beastkin", lineage = "Reptilian", traitParts = { 1, 1, 1, 1 } }), true },
		{ with({ race = "Crystalkin", headParts = { 2, 4, 3 } }, "lineage"), true },
		{ with({ race = "Crystalkin", headParts = "1" }, "lineage"), false },
		{ "nope", false },
	}
	local failures = 0
	for i, case in cases do
		local ok = CharacterChoices.validate(case[1]) ~= nil
		if ok ~= case[2] then
			failures += 1
			warn(`[CharacterChoices] case {i}: expected {case[2]}, got {ok}`)
		end
	end
	-- Losowanie wariantu: granice przedziałów 40/30/20/10.
	local beast = Races.ById.Beastkin
	local expected = {
		[0] = "Striped",
		[39.9] = "Striped",
		[40] = "Dun",
		[70] = "Albino",
		[90] = "Shadowpelt",
		[99.99] = "Shadowpelt",
	}
	for roll, id in expected do
		if Races.pickVariant(beast, roll) ~= id then
			failures += 1
			warn(`[CharacterChoices] roll {roll}: expected {id}`)
		end
	end
	return failures
end

return CharacterChoices
