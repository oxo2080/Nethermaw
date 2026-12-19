--!strict
-- Wygląd postaci (04_Rzemioslo_i_Postac.md §1, §1a): fryzury, twarz, cechy ras i linii, barwy wariantów, ubrania.
-- Postać R6 (Util/CharacterLook). Twarz: Decale z Config/FaceTextures (pixel-art). Ubrania: klasyczne Shirt/Pants.
-- Fryzury: siatki „stylizowane bloki / low poly” (mesh = szablon w ReplicatedStorage/Assets/Hair, z assets/hair/hairgen.js).
-- Bryły z kodu (top/back/sides/front/extras) zostają tylko jako zapas, gdyby szablonu brakło. Postać ma dwie fryzury (hair, hair2).
-- Jednostka „v” = 1/8 szerokości głowy (głowa ma 8×8×8 v, środek głowy = 0,0,0; przód = −Z, góra = +Y).
-- Nazwy dla gracza: Strings.Looks.

export type Box = { number } -- { x, y, z, w, h, d } w v; x/y/z = dolny róg względem środka części
export type Feature = { part: string, box: Box, color: string }
export type Hairstyle = {
	id: string,
	top: boolean, -- warstwa na czubku głowy
	back: number, -- ile rzędów (v) w dół z tyłu; > 8 = włosy poniżej głowy
	sides: number, -- ile rzędów po bokach
	front: { string }, -- grzywka: rzędy od góry, 10 znaków (x od −5 do 4), „#” = włos
	extras: { Box }, -- dodatkowe bryły (kucyk, kok, irokez, kolce)
	mesh: string?, -- nazwa szablonu MeshPart w ReplicatedStorage/Assets/Hair (zamiast brył z kodu)
	meshOffset: Vector3?, -- środek ramki siatki względem środka głowy, w studach (hair_meta.json → center)
}
export type Named = { id: string }
export type VariantLook = {
	colors: { [string]: Color3 }?, -- nadpisuje kolory cech (fur, chitin, fin, cap, leaf, flower, crystal…)
	glow: { [string]: boolean }?, -- te klucze świecą (Neon)
	eyes: Color3?, -- kolor oczu zamiast wybranego
	eyeRight: Color3?, -- inne prawe oko (heterochromia)
	eyeWhite: Color3?, -- białka (np. ciemne oczy)
	eyeGlow: boolean?,
	skin: Color3?, -- skóra zamiast wybranej (np. Paleface)
	mark: string?, -- dodatkowy znak twarzy wariantu (id z MARKS), ponad dwa wybrane
	striped: boolean?, -- sierść i pióra w pręgi (wersje siatek *_Striped)
}
export type Outfit = {
	shirt: Color3, -- kolor tułowia i rąk, gdy nie ma szablonu Shirt
	pants: Color3, -- kolor nóg, gdy nie ma szablonu Pants
	shirtTemplate: string?, -- rbxassetid szablonu Shirt (od użytkownika)
	pantsTemplate: string?,
	bareArms: boolean?, -- ręce w kolorze skóry (bez szablonu)
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Appearance = require(ReplicatedStorage.Shared.Config.Appearance)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- ── Fryzury ────────────────────────────────────────────────────────────────
local FULL = "##########"

-- fryzura z siatki (bez brył z kodu)
local function meshStyle(id: string, offset: Vector3): Hairstyle
	return { id = id, top = false, back = 0, sides = 0, front = {}, extras = {}, mesh = id, meshOffset = offset }
end

local HAIRSTYLES: { Hairstyle } = {
	{
		id = "Crop",
		top = true,
		back = 3,
		sides = 2,
		front = { FULL },
		extras = {},
		mesh = "Crop",
		meshOffset = Vector3.new(0.0016, 0.3111, 0.0087),
	},
	{
		id = "Buzz",
		top = true,
		back = 1,
		sides = 1,
		front = {},
		extras = {},
		mesh = "Buzz",
		meshOffset = Vector3.new(-0.0057, 0.2821, 0.0299),
	},
	{
		id = "SidePart",
		top = true,
		back = 4,
		sides = 3,
		front = { FULL, "######....", "###......." },
		extras = {},
		mesh = "SidePart",
		meshOffset = Vector3.new(-0.0053, 0.2694, -0.0115),
	},
	{
		id = "Shaggy",
		top = true,
		back = 6,
		sides = 5,
		front = { FULL, "##.##.##.#", "#..#..#..#" },
		extras = {},
		mesh = "Shaggy",
		meshOffset = Vector3.new(-0.0087, 0.1387, 0.0259),
	},
	{
		id = "Long",
		top = true,
		back = 13,
		sides = 8,
		front = { FULL, "##......##", "#........#" },
		extras = {},
		mesh = "Long",
		meshOffset = Vector3.new(0.0031, -0.4638, 0.1517),
	},
	{
		id = "Ponytail",
		top = true,
		back = 3,
		sides = 2,
		front = { FULL },
		extras = { { -1, 0, 5, 2, 2, 1 }, { -1, -6, 5, 2, 6, 1 } },
		mesh = "Ponytail",
		meshOffset = Vector3.new(0.0035, -0.2911, 0.1801),
	},
	{
		id = "Bun",
		top = true,
		back = 3,
		sides = 2,
		front = { FULL },
		extras = { { -2, 4, 1, 4, 3, 4 } },
		mesh = "Bun",
		meshOffset = Vector3.new(-0.0002, 0.4317, 0.1229),
	},
	{
		id = "Mohawk",
		top = false,
		back = 0,
		sides = 0,
		front = {},
		extras = { { -1, 4, -4, 2, 2, 9 } },
		mesh = "Mohawk",
		meshOffset = Vector3.new(0, 0.4479, 0.0671),
	},
	{
		id = "Spiky",
		top = true,
		back = 3,
		sides = 2,
		front = { FULL, "#.#.#.#.#." },
		extras = { { -4, 5, -3, 2, 2, 2 }, { -1, 5, -1, 2, 3, 2 }, { 2, 5, -3, 2, 2, 2 }, { 0, 5, 2, 2, 2, 2 } },
		mesh = "Spiky",
		meshOffset = Vector3.new(-0.1372, 0.5122, 0.1897),
	},
	{ id = "Bald", top = false, back = 0, sides = 0, front = {}, extras = {} },
	{
		id = "Messy",
		top = false,
		back = 0,
		sides = 0,
		front = {},
		extras = {},
		mesh = "Messy",
		meshOffset = Vector3.new(0.0077, 0.2115, 0.0362),
	},
	-- 12+: siatki z hairgen.js (2026-12-16); od „Ahoge” = dodatki bez czapki, do nakładania jako druga fryzura
	meshStyle("Braided", Vector3.new(0.0035, -0.2394, 0.0644)),
	meshStyle("Swept", Vector3.new(-0.0023, 0.3223, 0.005)),
	meshStyle("Palm", Vector3.new(0.0035, -0.3705, 0.1024)),
	meshStyle("Slicked", Vector3.new(0.0003, 0.2157, 0.0456)),
	meshStyle("Clipped", Vector3.new(0.0066, 0.1531, 0.0937)),
	meshStyle("Veil", Vector3.new(0.013, -0.4496, 0.0978)),
	meshStyle("HighTail", Vector3.new(0.0044, 0.0068, 0.179)),
	meshStyle("Undercut", Vector3.new(0.0146, 0.2826, -0.0107)),
	meshStyle("Hime", Vector3.new(0.0032, -0.539, 0.1235)),
	meshStyle("Twintails", Vector3.new(-0.0172, -0.0633, 0.0453)),
	meshStyle("Bob", Vector3.new(0.0031, 0.1541, 0.0164)),
	meshStyle("Wolf", Vector3.new(-0.0088, -0.1429, 0.0376)),
	meshStyle("Upswept", Vector3.new(0, 0.548, 0.003)),
	meshStyle("Fluffy", Vector3.new(-0.0202, 0.3672, 0.0683)),
	meshStyle("Duckback", Vector3.new(0.0004, 0.4742, 0.1396)),
	meshStyle("Curtain", Vector3.new(-0.0102, 0.2087, -0.0049)),
	meshStyle("TopKnot", Vector3.new(-0.001, 0.4938, 0.0235)),
	meshStyle("Wild", Vector3.new(0.0069, 0.4639, 0.152)),
	meshStyle("Ahoge", Vector3.new(0.0089, 1.0172, -0.1856)),
	meshStyle("BraidPiece", Vector3.new(0, -0.8041, 0.8312)),
	meshStyle("TailPiece", Vector3.new(0.009, 0.0052, 0.884)),
	meshStyle("KnotPiece", Vector3.new(-0.0006, 0.9273, 0.5783)),
	meshStyle("Locks", Vector3.new(0, -0.2477, -0.5049)),
	meshStyle("Mane", Vector3.new(-0.0164, -0.6686, 0.5187)),
	meshStyle("Pixie", Vector3.new(0.007, 0.3104, -0.0144)),
	meshStyle("Blaze", Vector3.new(0, 0.6597, -0.0047)),
	meshStyle("SideTail", Vector3.new(0.1661, -0.0222, 0.1951)),
	meshStyle("LowTail", Vector3.new(0.0017, -0.3857, 0.2176)),
	meshStyle("TwinBuns", Vector3.new(-0.0038, 0.3785, -0.0004)),
	meshStyle("Swoop", Vector3.new(0.0055, 0.3029, -0.0805)),
	meshStyle("Shoulder", Vector3.new(-0.0006, -0.1183, 0.0581)),
	meshStyle("Pompadour", Vector3.new(0.019, 0.3829, 0.0063)),
	meshStyle("Puff", Vector3.new(0.0002, 0.2576, 0.076)),
	meshStyle("Braids", Vector3.new(0.0023, -0.2773, 0.0577)),
	meshStyle("Unkempt", Vector3.new(0.0081, -0.2245, 0.0851)),
	meshStyle("Bangs", Vector3.new(0.0174, 0.4731, -0.4247)),
	meshStyle("Buns", Vector3.new(0.0004, 0.9418, -0.1766)),
	meshStyle("SideTailPiece", Vector3.new(0.7948, -0.3745, 0.7229)),
	meshStyle("SpikesPiece", Vector3.new(0, 0.8733, 0.3982)),
}

-- ── Twarz: warstwy Decal na przodzie głowy (tekstury w Config/FaceTextures, Pixelated) ──
-- Kolejność = numery zapisane w slocie (appearance.eyes / brows / nose / mouth / face / mark2).
-- Zestaw v2 (2026-12-15) zastąpił stary — od teraz nowe pozycje dopisywać NA KOŃCU.
-- Oczy 15–28 to oczy specjalne (znak w tęczówce). Znaki: 1 = brak; postać ma dwa miejsca (face, mark2).
local EYES: { Named } = {
	{ id = "Classic" },
	{ id = "Sharp" },
	{ id = "Soft" },
	{ id = "Sleepy" },
	{ id = "Wide" },
	{ id = "Narrow" },
	{ id = "Droopy" },
	{ id = "Cat" },
	{ id = "Doll" },
	{ id = "Fierce" },
	{ id = "Hooded" },
	{ id = "Tired" },
	{ id = "Monolid" },
	{ id = "Lashed" },
	{ id = "Starry" },
	{ id = "Feral" },
	{ id = "Crosshair" },
	{ id = "Halo" },
	{ id = "Hollow" },
	{ id = "Lunar" },
	{ id = "Gem" },
	{ id = "Sigil" },
	{ id = "Fractured" },
	{ id = "Bloom" },
	{ id = "Hypno" },
	{ id = "Madness" },
	{ id = "Abyssal" },
	{ id = "Fiend" },
}

local BROWS: { Named } = {
	{ id = "Classic" },
	{ id = "Neutral" },
	{ id = "Angry" },
	{ id = "Worried" },
	{ id = "Thick" },
	{ id = "Raised" },
	{ id = "Arched" },
	{ id = "Thin" },
	{ id = "Furrowed" },
	{ id = "Slanted" },
	{ id = "Scarred" },
	{ id = "Bushy" },
	{ id = "Dots" },
}

local NOSES: { Named } = {
	{ id = "Dot" },
	{ id = "Hook" },
	{ id = "Line" },
	{ id = "Button" },
	{ id = "Bridge" },
}

local MOUTHS: { Named } = {
	{ id = "Neutral" },
	{ id = "Smile" },
	{ id = "Smirk" },
	{ id = "Frown" },
	{ id = "Open" },
	{ id = "Grit" },
	{ id = "Grin" },
	{ id = "Pout" },
	{ id = "Fang" },
	{ id = "Wavy" },
	{ id = "Gasp" },
	{ id = "Sneer" },
	{ id = "Tight" },
	{ id = "Cat" },
}

local MARKS: { Named } = {
	{ id = "None" },
	{ id = "EyeScar" },
	{ id = "CheekScar" },
	{ id = "CrossScar" },
	{ id = "NoseScar" },
	{ id = "ClawScars" },
	{ id = "Stitches" },
	{ id = "MouthScar" },
	{ id = "Bandage" },
	{ id = "Tear" },
	{ id = "Mole" },
	{ id = "WarPaint" },
	{ id = "Fangs" },
	{ id = "SealLines" },
	{ id = "Dots" },
	{ id = "Sigil" },
	{ id = "Crescent" },
	{ id = "AbyssCracks" },
	{ id = "Freckles" },
	{ id = "Blush" },
	{ id = "Burn" },
	{ id = "BrowScar" },
	{ id = "LipScar" },
	{ id = "JawScar" },
	{ id = "SlashScars" },
	{ id = "Whiskers" },
	{ id = "Chevrons" },
	{ id = "ThirdEye" },
	{ id = "Star" },
	{ id = "Heart" },
	{ id = "Mask" },
	{ id = "TearStreaks" },
	{ id = "Bruise" },
	{ id = "BeautyMark" },
	{ id = "Rune" },
	{ id = "AbyssVeins" },
	{ id = "Trinity" },
}

local DEFAULT_SKIN = Appearance.SkinTones

local SKIN_PALETTES: { [string]: { Color3 } } = {
	Deepborn = { rgb(214, 214, 220), rgb(190, 192, 202), rgb(168, 174, 186), rgb(146, 150, 168), rgb(120, 122, 140) },
	Tideborn = { rgb(176, 208, 206), rgb(146, 186, 190), rgb(118, 160, 170), rgb(96, 136, 150), rgb(74, 110, 128) },
	Mycelian = { rgb(214, 204, 190), rgb(190, 176, 160), rgb(160, 146, 136), rgb(136, 126, 122), rgb(112, 104, 110) },
	Florakin = { rgb(196, 214, 160), rgb(160, 190, 128), rgb(128, 164, 104), rgb(102, 136, 84), rgb(170, 160, 110) },
	Crystalkin = { rgb(206, 220, 236), rgb(176, 196, 222), rgb(150, 170, 206), rgb(196, 176, 220), rgb(130, 140, 170) },
}

-- ── Cechy ras i linii (bryły w v względem środka części) ───────────────────
local function feature(part: string, color: string, box: Box): Feature
	return { part = part, box = box, color = color }
end

local FEATURES: { [string]: { Feature } } = {
	-- Bestiokrwiści (linie)
	Lupine = {
		feature("Head", "fur", { -4, 4, -1, 2, 3, 1 }),
		feature("Head", "fur", { -4, 7, -1, 1, 1, 1 }),
		feature("Head", "fur", { 2, 4, -1, 2, 3, 1 }),
		feature("Head", "fur", { 3, 7, -1, 1, 1, 1 }),
		feature("LowerTorso", "fur", { -1, -1, 3, 2, 2, 3 }),
		feature("LowerTorso", "fur", { -1.5, -4, 5, 3, 4, 2 }),
	},
	Feline = {
		feature("Head", "fur", { -4, 4, -1, 2, 2, 1 }),
		feature("Head", "fur", { -4, 6, -1, 1, 1, 1 }),
		feature("Head", "fur", { 2, 4, -1, 2, 2, 1 }),
		feature("Head", "fur", { 3, 6, -1, 1, 1, 1 }),
		feature("LowerTorso", "fur", { -0.5, 0, 3, 1, 1, 4 }),
		feature("LowerTorso", "fur", { -0.5, -5, 6, 1, 6, 1 }),
	},
	Ursine = {
		feature("Head", "fur", { -5, 4, -1, 2, 2, 1 }),
		feature("Head", "fur", { 3, 4, -1, 2, 2, 1 }),
		feature("LowerTorso", "fur", { -1, -1, 3, 2, 2, 1 }),
	},
	Reptilian = {
		feature("Head", "scale", { -0.5, 4, -3, 1, 1, 8 }),
		feature("LowerTorso", "scale", { -1.5, -2, 3, 3, 3, 4 }),
		feature("LowerTorso", "scale", { -1, -5, 6, 2, 4, 2 }),
		feature("LowerTorso", "scale", { -0.5, -8, 7, 1, 3, 2 }),
	},
	Avian = {
		feature("Head", "feather", { -0.5, 4, -2, 1, 3, 1 }),
		feature("Head", "feather", { -0.5, 4, 0, 1, 4, 1 }),
		feature("Head", "feather", { -0.5, 4, 2, 1, 3, 1 }),
		feature("LowerTorso", "feather", { -2, -2, 3, 4, 1, 4 }),
	},
	-- Chitynici (linie)
	Beetle = {
		feature("Head", "chitin", { -0.5, 2, -6, 1, 1, 2 }),
		feature("Head", "chitin", { -0.5, 3, -7, 1, 3, 1 }),
		feature("UpperTorso", "chitin", { -6, -5, 3, 12, 11, 2 }),
	},
	Mantis = {
		feature("Head", "chitin", { -2, 4, -3, 0.5, 4, 0.5 }),
		feature("Head", "chitin", { -3, 8, -3, 1, 0.5, 0.5 }),
		feature("Head", "chitin", { 1.5, 4, -3, 0.5, 4, 0.5 }),
		feature("Head", "chitin", { 2, 8, -3, 1, 0.5, 0.5 }),
		feature("LeftLowerArm", "chitin", { -4, -4, -1, 1, 6, 2 }),
		feature("RightLowerArm", "chitin", { 3, -4, -1, 1, 6, 2 }),
	},
	Spider = {
		feature("Head", "chitin", { -2, -4, -5, 1, 2, 1 }),
		feature("Head", "chitin", { 1, -4, -5, 1, 2, 1 }),
		feature("UpperTorso", "chitin", { -5, -4, 3, 10, 8, 1 }),
	},
	Moth = {
		feature("Head", "chitin", { -3, 4, -3, 1, 4, 0.5 }),
		feature("Head", "chitin", { -4, 6, -3, 1, 2, 0.5 }),
		feature("Head", "chitin", { 2, 4, -3, 1, 4, 0.5 }),
		feature("Head", "chitin", { 3, 6, -3, 1, 2, 0.5 }),
		feature("UpperTorso", "wing", { -12, -6, 4, 11, 13, 0.5 }),
		feature("UpperTorso", "wing", { 1, -6, 4, 11, 13, 0.5 }),
	},
	-- Rasy bez linii
	Tideborn = {
		feature("Head", "fin", { -5, -1, -1, 1, 4, 3 }),
		feature("Head", "fin", { 4, -1, -1, 1, 4, 3 }),
		feature("Head", "fin", { -0.5, 4, -2, 1, 2, 6 }),
	},
	Mycelian = {
		feature("Head", "cap", { -6, 4, -6, 12, 2, 12 }),
		feature("Head", "cap", { -4, 6, -4, 8, 1, 8 }),
		feature("Head", "capSpots", { -3, 6.5, -2, 2, 1, 2 }),
		feature("Head", "capSpots", { 1, 6.5, 0, 2, 1, 2 }),
		feature("Head", "capSpots", { -1, 6.5, 2, 1, 1, 1 }),
	},
	Florakin = {
		feature("Head", "leaf", { -5, 4, -1, 3, 1, 4 }),
		feature("Head", "leaf", { 2, 5, -2, 3, 1, 3 }),
		feature("Head", "leaf", { -1, 5, 1, 2, 2, 3 }),
		feature("Head", "flower", { 2, 5, -4, 2, 2, 2 }),
	},
	Crystalkin = {
		feature("Head", "crystal", { 2, 4, -2, 1, 3, 1 }),
		feature("Head", "crystal", { -3, 4, 1, 1, 2, 1 }),
		feature("UpperTorso", "crystal", { -7, 5, -1, 2, 4, 2 }),
		feature("UpperTorso", "crystal", { 5, 5, 0, 2, 3, 2 }),
	},
}

-- Domyślne kolory cech („hair” = kolor włosów gracza).
local FEATURE_COLORS: { [string]: Color3 | string } = {
	fur = "hair",
	feather = "hair",
	scale = rgb(80, 120, 70),
	chitin = rgb(70, 50, 40),
	wing = rgb(180, 170, 150),
	fin = rgb(70, 150, 150),
	cap = rgb(140, 80, 50),
	capSpots = rgb(235, 225, 200),
	leaf = rgb(80, 140, 60),
	crystal = rgb(170, 210, 240),
	-- klucze modeli 3D (assets/traits/traitgen.js)
	capGill = rgb(225, 205, 180),
	flowerCore = rgb(240, 200, 80),
	flower = rgb(240, 150, 190),
	pearl = rgb(240, 235, 245),
	moss = rgb(70, 110, 50),
	heartstone = rgb(130, 130, 135),
	stone = rgb(92, 88, 96), -- skalny krater Kamieniosercych, skorupa Geode
	underside = rgb(200, 185, 140), -- gardło gada, sowia tarcza
	-- głowy 3D (eye / eyeGlow / accent biorą kolor oczu / włosów gracza w CharacterLook)
	accent = "hair", -- czułki, grzebienie, rogi głów 3D: kolor włosów z kreatora
	pupil = rgb(22, 16, 22),
	maw = rgb(70, 30, 35),
	beak = rgb(215, 165, 60),
}

-- ── Warianty: jak zmieniają wygląd (04 §1a „Warianty ras”) ─────────────────
local VARIANTS: { [string]: VariantLook } = {
	-- Ludzie
	Brinkborn = {},
	Wayfarer = { mark = "SlashScars", skin = rgb(176, 128, 92) },
	AlchemistBlood = { mark = "Rune" },
	AbyssTouched = { eyeRight = rgb(150, 80, 220), mark = "AbyssCracks" },
	-- Bestiokrwiści
	Striped = { colors = { fur = rgb(196, 120, 50), feather = rgb(196, 120, 50) }, striped = true },
	Dun = { colors = { fur = rgb(160, 130, 90), scale = rgb(120, 110, 80), feather = rgb(160, 130, 90) } },
	Albino = {
		colors = { fur = rgb(240, 240, 235), scale = rgb(235, 230, 220), feather = rgb(245, 245, 240) },
		eyes = rgb(200, 40, 50),
	},
	Shadowpelt = {
		colors = { fur = rgb(25, 22, 28), scale = rgb(30, 30, 35), feather = rgb(25, 22, 28) },
		eyes = rgb(255, 210, 80),
		eyeGlow = true,
	},
	-- Głębianie
	Paleface = { skin = rgb(214, 214, 222) },
	WetEye = { eyeWhite = rgb(25, 25, 35) },
	SaltVeined = { skin = rgb(176, 186, 196) }, -- shortcut: białe żyłki wymagają nowej warstwy twarzy; na razie tylko szarobłękitna skóra
	Lanterneye = { eyes = rgb(255, 230, 150), eyeGlow = true },
	-- Toniowie
	Reefling = { colors = { fin = rgb(230, 110, 90) } },
	Silt = { colors = { fin = rgb(110, 120, 80) } },
	Pearlscale = { colors = { fin = rgb(235, 230, 240) } },
	Deepglow = { colors = { fin = rgb(60, 220, 210) }, glow = { fin = true } },
	-- Chitynici
	Dullshell = { colors = { chitin = rgb(80, 66, 54) } },
	Iridescent = { colors = { chitin = rgb(60, 150, 160), wing = rgb(150, 210, 220), eye = rgb(120, 220, 230) } },
	Spined = { colors = { chitin = rgb(120, 40, 40) } },
	Goldcarapace = { colors = { chitin = rgb(212, 170, 60) } },
	-- Grzybnicy
	Moldling = { colors = { cap = rgb(225, 225, 215), capSpots = rgb(190, 200, 180) } },
	Capcrown = { colors = { cap = rgb(170, 50, 40) } },
	Glowcap = {
		colors = { cap = rgb(60, 200, 190), capSpots = rgb(200, 255, 250) },
		glow = { capSpots = true, capGill = true },
	},
	VioletCore = { colors = { cap = rgb(110, 60, 150), capSpots = rgb(200, 150, 255) }, glow = { capSpots = true } },
	-- Listorodni
	Mossback = { colors = { moss = rgb(70, 110, 50) } },
	Autumnal = { colors = { leaf = rgb(200, 90, 40) } },
	Bloomed = { colors = { leaf = rgb(90, 160, 70), flower = rgb(240, 130, 180) } },
	Nightbloom = {
		colors = { leaf = rgb(60, 40, 80), flower = rgb(220, 220, 255), flowerCore = rgb(180, 230, 255) },
		glow = { flower = true, flowerCore = true },
	},
	-- Kryształowcy
	Quartz = { colors = { crystal = rgb(225, 235, 240) } },
	Amethyst = { colors = { crystal = rgb(150, 90, 210) } },
	Obsidian = { colors = { crystal = rgb(30, 25, 35) } },
	Prismatic = { colors = { crystal = rgb(140, 240, 255) }, glow = { crystal = true } },
	-- Kamieniosercy (Kamień Bestii w piersi)
	Greystone = { colors = { heartstone = rgb(120, 120, 128) } },
	Veined = { colors = { heartstone = rgb(110, 60, 60) } },
	Bloodstone = { colors = { heartstone = rgb(200, 30, 40) }, glow = { heartstone = true } },
	Abyssstone = { colors = { heartstone = rgb(40, 28, 62) } },
}

-- ── Ubrania startowe: klasyczne Shirt / Pants (gładkie, ResampleMode Default) ──
-- Szablony z assets/clothes/clothesgen.js (585×559, gładkie); kolory shirt/pants = zapas, gdy szablon się nie wczyta.
local OUTFITS: { [string]: Outfit } = {
	Recruit = {
		shirt = rgb(72, 82, 98),
		pants = rgb(62, 46, 36),
		shirtTemplate = "rbxassetid://135715782050665",
		pantsTemplate = "rbxassetid://124009596977819",
	},
	Gatherer = {
		shirt = rgb(86, 96, 62),
		pants = rgb(122, 102, 72),
		shirtTemplate = "rbxassetid://93114175491413",
		pantsTemplate = "rbxassetid://114903440394209",
	},
	Smith = {
		shirt = rgb(150, 140, 122),
		pants = rgb(72, 62, 52),
		bareArms = true,
		shirtTemplate = "rbxassetid://101649611784524",
		pantsTemplate = "rbxassetid://104110377924375",
	},
	Alchemist = {
		shirt = rgb(70, 46, 96),
		pants = rgb(56, 40, 72),
		shirtTemplate = "rbxassetid://124820153307273",
		pantsTemplate = "rbxassetid://121422675839630",
	},
}

-- ── Ciała R6 (decyzja 2026-12-13): Male = klasyczne R6, Female = klasyczne R6 z tułowiem „ROBLOX Girl - Torso” (Roblox, bundle 282) ──
local BODIES: { [string]: { [string]: number } } = {
	Female = { Torso = 48474356 },
	Male = {},
}

-- Cechy ras są opisane względem części R15; na R6 przenosimy je na część R6 z przesunięciem w pionie (study).
local R6_PARTS: { [string]: { part: string, y: number } } = {
	Head = { part = "Head", y = 0 },
	UpperTorso = { part = "Torso", y = 0.2 },
	LowerTorso = { part = "Torso", y = -0.8 },
	LeftLowerArm = { part = "Left Arm", y = -0.22 },
	RightLowerArm = { part = "Right Arm", y = -0.22 },
}

local Looks = {
	Hairstyles = HAIRSTYLES,
	Eyes = EYES,
	Brows = BROWS,
	Noses = NOSES,
	Mouths = MOUTHS,
	Marks = MARKS,
	Features = FEATURES,
	FeatureColors = FEATURE_COLORS,
	Variants = VARIANTS,
	Outfits = OUTFITS,
	Bodies = BODIES,
	R6Parts = R6_PARTS,
	DefaultSkin = DEFAULT_SKIN,
	-- Fryzura domyślna dla płci (obie listy są dostępne dla obu płci — 04 §1).
	DefaultHair = { Female = 5, Male = 1 },
}

-- Paleta skóry rasy (niektóre rasy mają własną).
-- Linie z głową 3D mają własną paletę „skóry” (pancerz, łuski, pióra) — barwi ciało i czaszkę głowy.
local HEAD_PALETTES: { [string]: { Color3 } } = {
	Mantis = { rgb(120, 170, 70), rgb(95, 145, 60), rgb(150, 180, 90), rgb(170, 150, 80), rgb(90, 110, 60) },
	Beetle = { rgb(70, 55, 45), rgb(45, 60, 85), rgb(60, 90, 60), rgb(120, 40, 35), rgb(30, 30, 35) },
	Spider = { rgb(60, 50, 45), rgb(40, 36, 40), rgb(110, 85, 60), rgb(80, 60, 90), rgb(150, 130, 100) },
	Moth = { rgb(200, 190, 165), rgb(170, 150, 120), rgb(140, 125, 110), rgb(220, 215, 205), rgb(120, 100, 90) },
	Reptilian = { rgb(80, 120, 70), rgb(110, 130, 60), rgb(60, 100, 90), rgb(150, 120, 70), rgb(90, 80, 60) },
	Avian = { rgb(120, 85, 60), rgb(60, 55, 60), rgb(200, 195, 185), rgb(160, 110, 60), rgb(70, 90, 110) },
}

function Looks.skinPalette(raceId: string?, lineage: string?): { Color3 }
	if lineage ~= nil and HEAD_PALETTES[lineage] ~= nil then
		return HEAD_PALETTES[lineage]
	end
	return if raceId ~= nil and SKIN_PALETTES[raceId] ~= nil then SKIN_PALETTES[raceId] else DEFAULT_SKIN
end

-- Głowa 3D zamiast ludzkiej (decyzja 2026-12-17): Chitynici (każda linia), Gadzia i Ptasia linia, Kryształowcy.
-- Te postacie nie mają twarzy z tekstur ani włosów; opcje głowy = TraitMeshes.Heads[id].slots (appearance.headParts).
local HEAD_LINEAGES = { Mantis = true, Beetle = true, Spider = true, Moth = true, Reptilian = true, Avian = true }
function Looks.headFor(raceId: string?, lineage: string?): string?
	if lineage ~= nil and HEAD_LINEAGES[lineage] then
		return lineage
	end
	if raceId == "Crystalkin" then
		return raceId
	end
	return nil
end

return Looks
