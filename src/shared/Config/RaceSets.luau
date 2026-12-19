--!strict
-- Zestawy akcesoriów ras (paczka „Relikty popiołu II”, modele kolegi): linie z zestawami noszą zwykłą twarz i fryzury z kreatora,
-- a cechy rasy są modelami 3D zaczepionymi do R6 (głowa, szyja, plecy, pas). Pliki: Modele/Relikty_Popiolu_II/GLB, rozmiary
-- i zaczepy: Config/RacePieces (generowane), szablony: ReplicatedStorage/Assets/RacePieces/<nazwa>.
--
-- Linia ma stały układ miejsc (Lines[x].slots), a każdy zestaw (Sets) dostarcza siatki do tych miejsc. Zestaw wybiera wariant rasy:
-- Pospolity / Niepospolity → pierwszy zestaw linii, Rzadki / Legendarny → drugi (gdy linia ma dwa). Gracz wybiera tylko, które
-- elementy nosi (appearance.traitParts: numer opcji w każdym miejscu; ostatnia opcja = brak).
local Races = require(script.Parent.Races)

export type Slot = {
	id: string, -- klucz tekstu miejsca (Strings.Creator.PieceSlots)
	part: string, -- część R6, do której należy zaczep
	attach: Vector3, -- zaczep względem środka tej części (standardowy R6, sprawdzone na CreateHumanoidModelFromDescription)
	options: { string }, -- opcje (klucze Strings.Creator.PieceOptions); po nich zawsze dochodzi „brak”
}
export type Line = { sets: { string }, slots: { Slot } }

local HEAD = { part = "Head", attach = Vector3.new(0, 0.6, 0) }

local function slot(id: string, part: string, attach: Vector3, options: { string }): Slot
	return { id = id, part = part, attach = attach, options = options }
end

local FACE = Vector3.new(0, 0, -0.6)
local HAT = HEAD.attach
local NECK = Vector3.new(0, 1, 0)
local BACK = Vector3.new(0, 0, 0.5)
local WAIST = Vector3.new(0, -1, 0.5)

local LINES: { [string]: Line } = {
	Reptilian = {
		sets = { "Lamia" },
		slots = {
			slot("Face", "Head", FACE, { "Tongue" }),
			slot("Head", "Head", HAT, { "Diadem" }),
			slot("Neck", "Torso", NECK, { "ScaleCollar" }),
			slot("Waist", "Torso", WAIST, { "SerpentTail" }),
		},
	},
	Avian = {
		sets = { "Harfang", "Harpia" },
		slots = {
			slot("Head", "Head", HAT, { "Plumes" }),
			slot("Neck", "Torso", NECK, { "Ruff" }),
			slot("Back", "Torso", BACK, { "Wings" }),
			slot("Waist", "Torso", WAIST, { "TailFeathers" }),
		},
	},
	Beetle = {
		sets = { "Skaryt", "Jelonek" },
		slots = {
			slot("Head", "Head", HAT, { "Whiskers", "Mandibles" }),
			slot("Neck", "Torso", NECK, { "Carapace" }),
			slot("Back", "Torso", BACK, { "WingCases" }),
		},
	},
	Mantis = {
		sets = { "Modliszka", "Orchidea" },
		slots = {
			slot("Head", "Head", HAT, { "Antennae" }),
			slot("Neck", "Torso", NECK, { "Gorget" }),
			slot("Back", "Torso", BACK, { "Wings", "Sickles" }),
			slot("Waist", "Torso", WAIST, { "Abdomen" }),
		},
	},
	Spider = {
		sets = { "Tkacz" },
		slots = {
			slot("Head", "Head", HAT, { "WeaverCrown" }),
			slot("Neck", "Torso", NECK, { "Collar" }),
			slot("Back", "Torso", BACK, { "ExtraArms" }),
			slot("Waist", "Torso", WAIST, { "Cocoon" }),
		},
	},
	Moth = {
		sets = { "Cma" },
		slots = {
			slot("Head", "Head", HAT, { "FeatheredAntennae" }),
			slot("Neck", "Torso", NECK, { "Fluff" }),
			slot("Back", "Torso", BACK, { "EyespotWings" }),
		},
	},
}

-- Siatki zestawu w kolejności opcji miejsca (miejsce → lista nazw szablonów w Assets/RacePieces).
local SETS: { [string]: { [string]: { string } } } = {
	Lamia = {
		Face = { "01_FaceFront_Jezyk" },
		Head = { "01_Hat_Diadem" },
		Neck = { "01_Neck_Luski" },
		Waist = { "01_WaistBack_Ogon" },
	},
	Harfang = {
		Head = { "03_Hat_Pioropusze" },
		Neck = { "03_Neck_Kryza" },
		Back = { "03_BodyBack_Skrzydla" },
		Waist = { "03_WaistBack_Sterowki" },
	},
	Harpia = {
		Head = { "05_Hat_Pioropusze" },
		Neck = { "05_Neck_Kryza" },
		Back = { "05_BodyBack_Skrzydla" },
		Waist = { "05_WaistBack_Sterowki" },
	},
	Skaryt = {
		Head = { "04_Hat_Wasy", "04_Hat_Zuwaczki" },
		Neck = { "04_Neck_Karapaks" },
		Back = { "04_BodyBack_Pokrywy" },
	},
	Jelonek = {
		Head = { "08_Hat_Wasy", "08_Hat_Zuwaczki" },
		Neck = { "08_Neck_Karapaks" },
		Back = { "08_BodyBack_Pokrywy" },
	},
	Modliszka = {
		Head = { "02_Hat_Czulki" },
		Neck = { "02_Neck_Gorget" },
		Back = { "02_BodyBack_Lotki", "02_BodyBack_Sierpy" },
		Waist = { "02_WaistBack_Odwlok" },
	},
	Orchidea = {
		Head = { "09_Hat_Czulki" },
		Neck = { "09_Neck_Gorget" },
		Back = { "09_BodyBack_Platki", "09_BodyBack_Sierpy" },
		Waist = { "09_WaistBack_Odwlok" },
	},
	Tkacz = {
		Head = { "07_Hat_Korona_Tkacza" },
		Neck = { "07_Neck_Obroza" },
		Back = { "07_BodyBack_Dodatkowe_ramiona" },
		Waist = { "07_WaistBack_Kokon" },
	},
	Cma = {
		Head = { "06_Hat_Pierzaste_czulki" },
		Neck = { "06_Neck_Puch" },
		Back = { "06_BodyBack_Skrzydla_lunuli" },
	},
}

local RaceSets = {
	Lines = LINES,
	Sets = SETS,
}

-- Zestaw dla linii i wariantu (nil = linia bez zestawów). Rzadki i Legendarny dostają drugi zestaw linii.
function RaceSets.setFor(lineage: string?, variantId: string?): string?
	local line = if lineage ~= nil then LINES[lineage] else nil
	if line == nil then
		return nil
	end
	local variant = if variantId ~= nil then Races.findVariant(variantId) else nil
	local rare = variant ~= nil and (variant.rarity == "Rare" or variant.rarity == "Legendary")
	return if rare and line.sets[2] ~= nil then line.sets[2] else line.sets[1]
end

-- Liczba opcji miejsca z opcją „brak” na końcu.
function RaceSets.optionCount(slotDef: Slot): number
	return #slotDef.options + 1
end

-- Nazwa szablonu siatki dla miejsca i numeru opcji (nil = brak elementu).
function RaceSets.pieceFor(lineage: string?, variantId: string?, slotIndex: number, option: number): string?
	local line = if lineage ~= nil then LINES[lineage] else nil
	local setId = RaceSets.setFor(lineage, variantId)
	if line == nil or setId == nil then
		return nil
	end
	local slotDef = line.slots[slotIndex]
	local pieces = if slotDef ~= nil then SETS[setId][slotDef.id] else nil
	return if pieces ~= nil then pieces[option] else nil
end

-- Samosprawdzenie (Studio przez execute_luau): każdy zestaw ma siatkę dla każdej opcji każdego miejsca linii, a każda siatka ma metadane.
function RaceSets.selfTest(): number
	local RacePieces = require(script.Parent.RacePieces)
	local failures = 0
	local function check(name: string, ok: boolean)
		if not ok then
			failures += 1
			warn(`[RaceSets] {name}`)
		end
	end
	local used: { [string]: boolean } = {}
	for lineId, line in LINES do
		check(`{lineId}: linia ma zestawy`, #line.sets >= 1)
		for _, setId in line.sets do
			local set = SETS[setId]
			check(`{lineId}/{setId}: zestaw istnieje`, set ~= nil)
			for _, slotDef in line.slots do
				local pieces = if set ~= nil then set[slotDef.id] else nil
				check(
					`{setId}/{slotDef.id}: siatki dla wszystkich opcji`,
					pieces ~= nil and #pieces == #slotDef.options
				)
				for _, mesh in pieces or {} do
					used[mesh] = true
					local meta = RacePieces[mesh]
					check(`{mesh}: metadane`, meta ~= nil)
					if meta ~= nil then
						local expected = if slotDef.part == "Head"
							then (if slotDef.id == "Face" then "FaceFrontAttachment" else "HatAttachment")
							else (if slotDef.id == "Neck"
								then "NeckAttachment"
								elseif slotDef.id == "Back" then "BodyBackAttachment"
								else "WaistBackAttachment")
						check(`{mesh}: zaczep {meta.attachment} zamiast {expected}`, meta.attachment == expected)
					end
				end
			end
		end
	end
	for mesh in RacePieces do
		check(`{mesh}: nieużywana siatka`, used[mesh] == true)
	end
	check("rzadki wariant → drugi zestaw", RaceSets.setFor("Beetle", "Spined") == "Jelonek")
	check("pospolity wariant → pierwszy zestaw", RaceSets.setFor("Beetle", "Dullshell") == "Skaryt")
	check("linia z jednym zestawem", RaceSets.setFor("Moth", "Goldcarapace") == "Cma")
	check("linia bez zestawu", RaceSets.setFor("Lupine", "Striped") == nil)
	check("opcja „brak”", RaceSets.pieceFor("Beetle", "Dullshell", 1, 3) == nil)
	check("opcja 2", RaceSets.pieceFor("Beetle", "Dullshell", 1, 2) == "04_Hat_Zuwaczki")
	return failures
end

return RaceSets
