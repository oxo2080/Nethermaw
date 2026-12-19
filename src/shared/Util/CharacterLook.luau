--!strict
-- Buduje wygląd postaci R6 (04_Rzemioslo_i_Postac.md §1): kolory ciała, ubrania (Shirt/Pants), twarz z warstw tekstur,
-- fryzura, cechy rasy/linii w barwach wariantu. Ten sam kod dla podglądu w kreatorze
-- (klient) i postaci w świecie (serwer). Dane: Config/Looks, palety: Config/Appearance.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.Looks)
local Appearance = require(ReplicatedStorage.Shared.Config.Appearance)
local FaceTextures = require(ReplicatedStorage.Shared.Config.FaceTextures)
local RacePieces = require(ReplicatedStorage.Shared.Config.RacePieces)
local RacePiecesV2 = require(ReplicatedStorage.Shared.Config.RacePiecesV2)
local BaldFitV3 = require(ReplicatedStorage.Shared.Config.BaldFitV3)
local HatFitV4 = require(ReplicatedStorage.Shared.Config.HatFitV4)
local RacePiecesFit = require(ReplicatedStorage.Shared.Config.RacePiecesFit)
local RaceSets = require(ReplicatedStorage.Shared.Config.RaceSets)
local TraitMeshes = require(ReplicatedStorage.Shared.Config.TraitMeshes)
local PackedColor = require(ReplicatedStorage.Shared.Util.PackedColor)
local ClothesV3 = require(ReplicatedStorage.Shared.Config.ClothesV3)
local WingMotionV2 = require(ReplicatedStorage.Shared.Config.WingMotionV2)
local PassiveMotion = require(ReplicatedStorage.Shared.Util.PassiveMotion)

export type Look = {
	tearState: number?, -- 0..3: stopień podarcia ubrania (Config/Tear); nil = 0
	race: string?,
	lineage: string?,
	variant: string?,
	skinTone: number,
	hair: number,
	hair2: number?, -- druga fryzura nałożona na pierwszą; nil / 0 = bez
	coat: number?, -- kolor kurtki (Appearance.CoatTints); nil / 0 = bez zmiany
	hairColor: number,
	hairCustom: number?, -- własny kolor (PackedColor) zamiast palety
	face: number, -- znak 1 (Looks.Marks)
	mark2: number?, -- znak 2; nil w zapisach sprzed 2026-12-15 = brak
	eyes: number,
	eyeColor: number,
	eyeCustom: number?, -- własny kolor (PackedColor) zamiast palety
	brows: number?,
	nose: number?,
	mouth: number,
	traitParts: { number }?, -- akcesoria linii (Config/RaceSets): numer opcji w każdym miejscu; brak = pierwsze opcje
	headParts: { number }?, -- głowa 3D (Looks.headFor): numer opcji w każdym slocie; brak = pierwsze opcje
	outfit: string?,
	gender: string?, -- Appearance.Genders; "Male" = męska wersja oczu (bez rzęs i kreski)
}

local FOLDER = "Look"
local FEATURE_INFLATE = 1.04 -- cechy minimalnie większe, żeby nie migotały na styku z włosami
local HEAD_VOXEL = 1.2 / 8 -- 1/8 szerokości głowy R6 (siatka Head, skala 1.25)
-- Import .glb do Robloxa obraca siatkę o 180° wokół Y (sprawdzone na wierzchołkach 2026-12-16) — odwracamy przy nakładaniu
local MESH_IMPORT_TURN = CFrame.Angles(0, math.pi, 0)
local HAIR2_SCALE = 1.025 -- druga fryzura minimalnie większa: czapki dwóch siatek nie leżą w tym samym miejscu
local HEAD3D_SCALE = 1.15 -- głowy 3D trochę większe od głowy R6: to one niosą wygląd rasy
-- Klucze czaszki głowy 3D: kolor = skóra (paleta linii), chyba że wariant nadpisuje klucz (np. Goldcarapace)
local HEAD_SKULL_KEYS = { chitin = true, scale = true, feather = true, wing = true, crystal = true }

local CharacterLook = {}

local function newPart(
	folder: Instance,
	part: BasePart,
	offset: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
)
	local piece = Instance.new("Part")
	piece.Anchored = false
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Size = size
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.CFrame = part.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = folder
	return piece
end

-- Bryła w jednostkach v (1/8 głowy) względem środka części.
local function voxelBox(
	folder: Instance,
	part: BasePart,
	v: number,
	box: { number },
	color: Color3,
	inflate: number?,
	yOffset: number
)
	local x, y, z, w, h, d = box[1], box[2], box[3], box[4], box[5], box[6]
	local center = Vector3.new((x + w / 2) * v, (y + h / 2) * v + yOffset, (z + d / 2) * v)
	return newPart(folder, part, CFrame.new(center), Vector3.new(w, h, d) * v * (inflate or 1), color)
end

-- ── Fryzura: powłoka 1 v wokół głowy, złączona w większe bryły ────────────
function CharacterLook.hairBoxes(style: Looks.Hairstyle): { { number } }
	local cells: { [string]: boolean } = {}
	local list: { Vector3 } = {}
	local function add(x: number, y: number, z: number)
		local key = `{x},{y},{z}`
		if not cells[key] then
			cells[key] = true
			table.insert(list, Vector3.new(x, y, z))
		end
	end
	if style.top then
		for x = -5, 4 do
			for z = -5, 4 do
				add(x, 4, z)
			end
		end
	end
	for i = 0, style.back - 1 do
		for x = -5, 4 do
			add(x, 3 - i, 4)
		end
	end
	for i = 0, style.sides - 1 do
		for z = -5, 4 do
			add(-5, 3 - i, z)
			add(4, 3 - i, z)
		end
	end
	for i, row in style.front do
		for c = 1, #row do
			if string.sub(row, c, c) == "#" then
				add(c - 6, 4 - i, -5)
			end
		end
	end

	-- 1) ciągi wzdłuż X
	table.sort(list, function(a, b)
		if a.Y ~= b.Y then
			return a.Y < b.Y
		elseif a.Z ~= b.Z then
			return a.Z < b.Z
		end
		return a.X < b.X
	end)
	local boxes: { { number } } = {}
	for _, cell in list do
		local last = boxes[#boxes]
		if last and last[2] == cell.Y and last[3] == cell.Z and last[1] + last[4] == cell.X then
			last[4] += 1
		else
			table.insert(boxes, { cell.X, cell.Y, cell.Z, 1, 1, 1 })
		end
	end
	-- 2) łączenie wzdłuż Z, potem 3) wzdłuż Y (te same pozostałe wymiary, styk ścianami)
	local function merge(axis: number, sizeAxis: number, same: { number })
		table.sort(boxes, function(a, b)
			for _, k in same do
				if a[k] ~= b[k] then
					return a[k] < b[k]
				end
			end
			return a[axis] < b[axis]
		end)
		local merged: { { number } } = {}
		for _, box in boxes do
			local last = merged[#merged]
			local fits = last ~= nil and last[axis] + last[sizeAxis] == box[axis]
			if fits and last then
				for _, k in same do
					if last[k] ~= box[k] then
						fits = false
						break
					end
				end
			end
			if fits and last then
				last[sizeAxis] += box[sizeAxis]
			else
				table.insert(merged, table.clone(box))
			end
		end
		boxes = merged
	end
	merge(3, 6, { 1, 4, 2, 5 })
	merge(2, 5, { 1, 4, 3, 6 })
	for _, extra in style.extras do
		table.insert(boxes, extra)
	end
	return boxes
end

-- ── Twarz: warstwy tekstur na paskach wokół głowy (pixel-art, ResampleMode Pixelated) ─────
-- Decal na siatce Head Roblox pokazuje w ok. 128 px (sprawdzone w Studio 2026-12-15), ta sama tekstura na zwykłej
-- części jest ostra. Dlatego twarz leży na niewidocznych paskach ułożonych po walcu głowy. Siatka Head (skala 1.25)
-- to walec o promieniu 0.6; Roblox rzutuje na nią twarz płasko z przodu: u = 0.5 - x/1.2, v = 0.5 - y/1.2,
-- widoczne do 45° w bok. Paski robią to samo, więc tekstury rysujemy dokładnie jak dla zwykłej twarzy.
local FACE_RADIUS = 0.6
local FACE_GAP = 0.004 -- odstęp od powierzchni głowy (bez migotania)
local FACE_STRIPS = 6 -- 15° na pasek: odstęp na krawędziach ≤ 0.01 studa
local FACE_HALF_ANGLE = math.rad(45)
local FACE_HALF_HEIGHT = 0.42 -- wyżej głowa się zaokrągla; treść tekstur mieści się w v 0.15–0.85 (facegen.js)
local FACE_TEXTURE_SIZE = 1.2
local FACE_DEPTH = 0.02

type FaceLayer = { texture: string?, color: Color3?, z: number }

local function addFace(folder: Instance, head: BasePart, layers: { FaceLayer })
	local step = 2 * FACE_HALF_ANGLE / FACE_STRIPS
	local distance = FACE_RADIUS + FACE_GAP -- środek paska dotyka walca
	local corner = distance / math.cos(step / 2) -- krawędzie paska
	for i = 0, FACE_STRIPS - 1 do
		local a0 = -FACE_HALF_ANGLE + i * step
		local a1 = a0 + step
		local x0, x1 = corner * math.sin(a0), corner * math.sin(a1)
		local width = 2 * distance * math.tan(step / 2)
		local offset = CFrame.Angles(0, -(a0 + a1) / 2, 0) * CFrame.new(0, 0, -distance + FACE_DEPTH / 2)
		local strip = newPart(folder, head, offset, Vector3.new(width, 2 * FACE_HALF_HEIGHT, FACE_DEPTH), head.Color)
		strip.Name = "FaceStrip"
		strip.Transparency = 1
		-- Lewa krawędź (patrząc na twarz) to +X paska, czyli x1. Kafel tekstury = cała twarz 1.2 × 1.2.
		local tileU = width * FACE_TEXTURE_SIZE / (x1 - x0)
		local uLeft = 0.5 - x1 / FACE_TEXTURE_SIZE
		local vTop = 0.5 - FACE_HALF_HEIGHT / FACE_TEXTURE_SIZE
		for _, layer in layers do
			if layer.texture then
				local texture = Instance.new("Texture")
				texture.Face = Enum.NormalId.Front
				texture.Texture = layer.texture
				texture.Color3 = layer.color or Color3.new(1, 1, 1)
				texture.ResampleMode = Enum.ResamplerMode.Pixelated
				texture.ZIndex = layer.z
				texture.StudsPerTileU = tileU
				texture.StudsPerTileV = FACE_TEXTURE_SIZE
				-- Offset = miejsce kafla widoczne na lewej/górnej krawędzi (dodatnie, sprawdzone w Studio 2026-12-16)
				texture.OffsetStudsU = uLeft * tileU
				texture.OffsetStudsV = vTop * FACE_TEXTURE_SIZE
				texture.Parent = strip
			end
		end
	end
end

-- Ciało R6 dla płci (Looks.Bodies): opis do CreateHumanoidModelFromDescriptionAsync(…, R6).
function CharacterLook.description(gender: string?): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	for slot, assetId in Looks.Bodies[gender or "Male"] or {} do
		(description :: any)[slot] = assetId
	end
	return description
end

-- Model z CreateHumanoidModelFromDescriptionAsync poza Workspace ma wszystkie części w jednym punkcie — stawy
-- (Motor6D) układają je dopiero w świecie. Ustawiamy je sami od HumanoidRootPart, zanim przyspawamy dodatki.
local function solveJoints(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local placed: { [BasePart]: boolean } = { [root] = true }
	local progress = true
	while progress do
		progress = false
		for _, joint in model:GetDescendants() do
			if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
				local part0, part1 = joint.Part0, joint.Part1
				if placed[part0] and not placed[part1] then
					part1.CFrame = part0.CFrame * joint.C0 * joint.C1:Inverse()
					placed[part1] = true
					progress = true
				end
			end
		end
	end
end

-- ── Główna funkcja ─────────────────────────────────────────────────────────
-- Czy postać nie ma żadnej warstwy włosów (brak fryzury albo „Bald” w obu miejscach); tylko wtedy działa Config/BaldFitV3.
local function hasNoHairLayers(look: Look): boolean
	for _, index in { look.hair, look.hair2 } do
		local style = if index ~= nil then Looks.Hairstyles[index] else nil
		if style ~= nil and style.id ~= "Bald" then
			return false
		end
	end
	return true
end

function CharacterLook.apply(model: Model, look: Look)
	solveJoints(model)
	local old = model:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	for _, child in model:GetDescendants() do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") or child:IsA("Accessory") then
			child:Destroy()
		end
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy() -- domyślna twarz Robloxa i poprzednie warstwy
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER

	local variant: Looks.VariantLook = (look.variant and Looks.Variants[look.variant]) or {}
	local palette = Looks.skinPalette(look.race, look.lineage)
	local skin = variant.skin or palette[look.skinTone] or palette[1]
	local hairColor = if look.hairCustom
		then PackedColor.unpack(look.hairCustom)
		else Appearance.HairColors[look.hairColor] or Appearance.HairColors[1]
	local eyeColor = variant.eyes -- wariant (np. Albino) ma pierwszeństwo przed wyborem gracza
		or (if look.eyeCustom then PackedColor.unpack(look.eyeCustom) else nil)
		or Appearance.EyeColors[look.eyeColor]
		or Appearance.EyeColors[1]
	local outfit = Looks.Outfits[look.outfit or "Recruit"] or Looks.Outfits.Recruit
	-- Ubrania V2 (4 stany podarcia); stare szablony z Looks.Outfits zostają wariantem awaryjnym.
	local shirtTemplate = ClothesV3.shirt(look.outfit or "Recruit", look.tearState or 0) or outfit.shirtTemplate
	local pantsTemplate = ClothesV3.pants(look.outfit or "Recruit", look.tearState or 0) or outfit.pantsTemplate

	-- Kolory ciała: BodyColors (R6 bez niego jest czarne) + Color części (podgląd w ViewportFrame).
	local arms = if shirtTemplate == nil and not outfit.bareArms then outfit.shirt else skin
	local torso = if shirtTemplate == nil then outfit.shirt else skin
	local legs = if pantsTemplate == nil then outfit.pants else skin
	local colors = model:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	colors.HeadColor3 = skin
	colors.TorsoColor3 = torso
	colors.LeftArmColor3 = arms
	colors.RightArmColor3 = arms
	colors.LeftLegColor3 = legs
	colors.RightLegColor3 = legs
	colors.Parent = model
	for name, color in
		{
			Head = skin,
			Torso = torso,
			["Left Arm"] = arms,
			["Right Arm"] = arms,
			["Left Leg"] = legs,
			["Right Leg"] = legs,
		}
	do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
	if shirtTemplate then
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = shirtTemplate
		local coat = if look.coat ~= nil then Appearance.CoatTints[look.coat] else nil
		if coat ~= nil then
			shirt.Color3 = coat
		end
		shirt.Parent = model
	end
	if pantsTemplate then
		local pants = Instance.new("Pants")
		pants.PantsTemplate = pantsTemplate
		pants.Parent = model
	end

	-- Głowa 3D (Chitynici, Gadzia i Ptasia linia, Kryształowcy): zamiast twarzy i włosów — model z Config/TraitMeshes.Heads
	local headDef = TraitMeshes.Heads[Looks.headFor(look.race, look.lineage) or ""]
	head.Transparency = if headDef then 1 else 0

	-- Twarz: dwa znaki, białka, tęczówki (barwione kolorem oczu), brwi, nos, usta.
	local function texture(list: { { id: string } }, textures: any, index: number?): string?
		local entry = list[index or 1]
		return entry and textures[entry.id]
	end
	-- Każda warstwa ma własny ZIndex (od spodu): znaki, nos, usta, białka, tęczówki, brwi.
	local eyesId = Looks.Eyes[look.eyes] and Looks.Eyes[look.eyes].id
	local eyes = eyesId and (FaceTextures.Eyes :: any)[eyesId]
	if eyes and look.gender == "Male" and eyes.male then
		eyes = eyes.male
	end
	if headDef == nil then
		addFace(folder, head, {
			{ texture = variant.mark and (FaceTextures.Marks :: any)[variant.mark], z = 0 }, -- znak wariantu (np. Wayfarer)
			{ texture = texture(Looks.Marks, FaceTextures.Marks, look.face), z = 1 },
			{ texture = texture(Looks.Marks, FaceTextures.Marks, look.mark2), z = 2 },
			{ texture = texture(Looks.Noses, FaceTextures.Noses, look.nose), z = 3 },
			{ texture = texture(Looks.Mouths, FaceTextures.Mouths, look.mouth), z = 4 },
			{ texture = eyes and eyes.eyes, color = variant.eyeWhite, z = 5 },
			{ texture = eyes and eyes.irisL, color = eyeColor, z = 6 },
			{ texture = eyes and eyes.irisR, color = variant.eyeRight or eyeColor, z = 7 },
			{ texture = texture(Looks.Brows, FaceTextures.Brows, look.brows), z = 8 },
		})
	end

	-- Fryzura: siatka z Assets/Hair (barwiona SurfaceAppearance.Color) albo voxele z kodu.
	-- Druga fryzura (hair2) nakłada się na pierwszą, minimalnie powiększona, żeby czapki obu siatek nie migotały.
	local v = HEAD_VOXEL
	local function addHair(index: number?, scale: number)
		local style = if index ~= nil then Looks.Hairstyles[index] else nil
		if style and style.mesh then
			local assets = ReplicatedStorage:FindFirstChild("Assets")
			-- HairV2 (paczka Nethermaw_V2, 2026-12-19) ma pierwszeństwo; stare szablony Assets/Hair zostają jako wariant awaryjny.
			local folderHair = assets and assets:FindFirstChild("HairV2")
			local template = folderHair and folderHair:FindFirstChild(style.mesh)
			if template == nil then
				folderHair = assets and assets:FindFirstChild("Hair")
				template = folderHair and folderHair:FindFirstChild(style.mesh)
			end
			if template and template:IsA("MeshPart") then
				local hair = template:Clone()
				hair.Size *= scale
				hair.CFrame = head.CFrame * CFrame.new((style.meshOffset or Vector3.zero) * scale) * MESH_IMPORT_TURN
				local surface = hair:FindFirstChildWhichIsA("SurfaceAppearance")
				if surface then
					surface.Color = hairColor
				end
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = head
				weld.Part1 = hair
				weld.Parent = hair
				hair.Parent = folder
			else
				warn(`[CharacterLook] brak szablonu fryzury Assets/Hair/{style.mesh}`)
			end
		elseif style then
			for _, box in CharacterLook.hairBoxes(style) do
				voxelBox(folder, head, v, box, hairColor, nil, 0)
			end
		end
	end
	if headDef == nil then
		addHair(look.hair, 1)
		addHair(look.hair2, HAIR2_SCALE)
	end

	-- Cechy rasy i linii w barwach wariantu (opisane względem części R15 → Looks.R6Parts)
	local function featureColor(key: string): Color3?
		local override = variant.colors and variant.colors[key]
		if override then
			return override
		end
		if key == "eye" or key == "eyeGlow" then
			return eyeColor
		end
		local base = Looks.FeatureColors[key]
		if base == "hair" then
			return hairColor
		end
		return base :: Color3?
	end
	-- Modele 3D cech (Assets/Traits, assets/traits/traitgen.js) dla rasy, linii i wariantu; bryły z kodu tylko gdy brak modeli
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local traitFolder = assets and assets:FindFirstChild("Traits")
	local function addTrait(t: TraitMeshes.TraitMesh, headPiece: boolean?): boolean
		local part = model:FindFirstChild(t.part)
		local name = "Trait_" .. t.mesh .. (if t.striped and variant.striped then "_Striped" else "")
		local template = traitFolder and traitFolder:FindFirstChild(name)
		local override = variant.colors and variant.colors[t.key]
		local color = if headPiece and HEAD_SKULL_KEYS[t.key] and override == nil then skin else featureColor(t.key)
		if not (part and part:IsA("BasePart") and template and template:IsA("MeshPart") and color) then
			warn(`[CharacterLook] brak szablonu cechy Assets/Traits/{name} albo części {t.part}`)
			return false
		end
		local piece = template:Clone()
		piece.Anchored = false -- przytwierdzona cecha zamraża całą postać (błąd z 2026-12-17)
		piece.CanCollide = false
		piece.Massless = true
		local scale = if headPiece then HEAD3D_SCALE else 1
		piece.Size *= scale
		piece.CFrame = part.CFrame * CFrame.new(t.offset * scale) * MESH_IMPORT_TURN
		local surface = piece:FindFirstChildWhichIsA("SurfaceAppearance")
		-- na głowie 3D świecą tylko oczy (Neon na całej czaszce gubi kształt)
		local glow = (not headPiece and variant.glow and variant.glow[t.key])
			or t.key == "eyeGlow"
			or (t.key == "eye" and variant.eyeGlow == true)
		if glow then
			if surface then
				surface:Destroy() -- Neon nie świeci pod SurfaceAppearance
			end
			piece.Material = Enum.Material.Neon
			piece.Color = color
		elseif surface then
			surface.Color = color
		end
		if t.thin then
			piece.Transparency = 0.15
		end
		piece.Parent = folder
		if headPiece or PassiveMotion.joint(part, piece, part.CFrame:ToObjectSpace(piece.CFrame), t.mesh) == nil then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = piece
			weld.Parent = piece
		end
		return true
	end
	if headDef then
		for _, t in headDef.base do
			addTrait(t, true)
		end
		for i, slot in headDef.slots do
			local option = slot.options[look.headParts and look.headParts[i] or 1] or slot.options[1]
			for _, t in option.meshes do
				addTrait(t, true)
			end
		end
	end
	-- Akcesoria linii (Config/RaceSets, modele z Assets/RacePieces): zestaw wybiera wariant, opcje gracza to traitParts.
	-- Gdy szablonów brakuje (paczka niewgrana), zostają stare cechy linii.
	local racePieces = assets and assets:FindFirstChild("RacePieces")
	local racePiecesV2 = assets and assets:FindFirstChild("RacePiecesV2")
	local racePiecesFit = assets and assets:FindFirstChild("RacePiecesFit")
	local line = if look.lineage ~= nil then RaceSets.Lines[look.lineage] else nil
	local usePieces = line ~= nil and racePieces ~= nil
	local bald = hasNoHairLayers(look)
	if line ~= nil and racePieces ~= nil then
		for i, slotDef in line.slots do
			local mesh = RaceSets.pieceFor(look.lineage, look.variant, i, look.traitParts and look.traitParts[i] or 1)
			if mesh == nil then
				continue -- opcja „brak”
			end
			-- V2 (Nethermaw_V2) ma pierwszeństwo; stara paczka zostaje wariantem awaryjnym.
			local meta = RacePiecesV2[mesh]
			local template = if meta ~= nil and racePiecesV2 ~= nil then racePiecesV2:FindFirstChild(mesh) else nil
			-- Nasada czułków schodzi niżej: HatFitV4 (stałe, każda fryzura) zamiast BaldFitV3 (tylko łysa głowa) — jedno albo drugie,
			-- dodane do środka raz, bez zmiany rozmiaru, tylko dla szablonów V2.
			local baldDrop = 0
			-- Poprawione siatki Codexa (Config/RacePiecesFit): środek i rozmiar z Fit.json, bez HatFitV4 i BaldFitV3.
			local fitMeta = RacePiecesFit[mesh]
			local fitTemplate = if fitMeta ~= nil and racePiecesFit ~= nil
				then racePiecesFit:FindFirstChild(mesh)
				else nil
			if fitTemplate ~= nil and fitTemplate:IsA("MeshPart") then
				meta = fitMeta
				template = fitTemplate
			elseif template ~= nil then
				baldDrop = HatFitV4[mesh] or (if bald then BaldFitV3[mesh] or 0 else 0)
			end
			if template == nil then
				meta = RacePieces[mesh]
				template = racePieces:FindFirstChild(mesh)
			end
			local part = model:FindFirstChild(slotDef.part)
			-- Skrzydła ruchome (Nethermaw_V2/Motion): trzy części na Motor6D; ruch animuje klient (Controllers/WingController).
			local wing = WingMotionV2.Sets[mesh]
			local wingTemplate = if wing ~= nil and assets ~= nil then assets:FindFirstChild("WingsV2") else nil
			wingTemplate = if wingTemplate ~= nil then wingTemplate:FindFirstChild(mesh) else nil
			if wing ~= nil and wingTemplate ~= nil and part ~= nil and part:IsA("BasePart") then
				for _, src in wingTemplate:GetChildren() do
					if not src:IsA("MeshPart") then
						continue
					end
					local role = src.Name -- Left / Right / Root
					local offset = (src:GetAttribute("Offset") :: Vector3) * WingMotionV2.Scale
					local hinge = if role == "Root"
						then Vector3.zero
						else Vector3.new(
							if role == "Left" then wing.hinge.X else -wing.hinge.X,
							wing.hinge.Y,
							wing.hinge.Z
						) * WingMotionV2.Scale
					local wingPiece = src:Clone()
					wingPiece.Anchored = false
					wingPiece.CanCollide = false
					wingPiece.CanTouch = false
					wingPiece.Massless = true
					wingPiece.Size = src.Size * WingMotionV2.Scale
					local motor = Instance.new("Motor6D")
					motor.Name = "WingMotor"
					motor.Part0 = part
					motor.Part1 = wingPiece
					motor.C0 = CFrame.new(slotDef.attach) * MESH_IMPORT_TURN * CFrame.new(hinge)
					motor.C1 = CFrame.new(hinge - offset)
					wingPiece.CFrame = part.CFrame * motor.C0 * motor.C1:Inverse()
					motor:SetAttribute("Role", role)
					motor.Parent = wingPiece
					CollectionService:AddTag(motor, "WingMotor")
					wingPiece.Name = "Wing" .. role
					if role ~= "Root" then
						PassiveMotion.markWing(wingPiece, mesh, role)
					end
					wingPiece.Parent = folder
				end
				continue
			end
			if not (meta and part and part:IsA("BasePart") and template and template:IsA("MeshPart")) then
				warn(`[CharacterLook] brak szablonu akcesorium Assets/RacePieces/{mesh} albo części {slotDef.part}`)
				usePieces = false
				continue
			end
			local piece = template:Clone()
			piece.Anchored = false -- przytwierdzone akcesorium zamraża całą postać (błąd z 2026-12-17)
			piece.CanCollide = false
			piece.CanTouch = false
			piece.Massless = true
			piece.Size = meta.size -- rozmiar w studach niezależnie od skali importu
			piece.CFrame = part.CFrame
				* CFrame.new(slotDef.attach + meta.center + Vector3.new(0, baldDrop, 0))
				* MESH_IMPORT_TURN
			piece.Parent = folder
			-- Element z ruchem pasywnym (Config/PassiveMotion) dostaje ruchomy staw zamiast weldu.
			if PassiveMotion.joint(part, piece, part.CFrame:ToObjectSpace(piece.CFrame), mesh) == nil then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = part
				weld.Part1 = piece
				weld.Parent = piece
			end
		end
	end
	for _, id in { look.race, look.lineage, look.variant } do
		if usePieces and id == look.lineage then
			continue -- cechy linii zastąpiły akcesoria
		end
		local meshes = if id ~= nil then TraitMeshes.Traits[id] else nil
		if meshes then
			local ok = true
			for _, t in meshes do
				ok = addTrait(t) and ok
			end
			if ok then
				continue
			end
		end
		local features = if id ~= nil then Looks.Features[id] else nil
		for _, f in features or {} do
			local target = Looks.R6Parts[f.part]
			local part = target and model:FindFirstChild(target.part)
			local color = featureColor(f.color)
			if target and part and part:IsA("BasePart") and color then
				local piece = voxelBox(folder, part, v, f.box, color, FEATURE_INFLATE, target.y)
				if variant.glow and variant.glow[f.color] then
					piece.Material = Enum.Material.Neon
				elseif f.color == "crystal" then
					piece.Material = Enum.Material.Glass
					piece.Transparency = 0.15
				elseif f.color == "wing" then
					piece.Transparency = 0.25
				end
			end
		end
	end

	folder.Parent = model
end

-- Podmienia tylko koszulę i spodnie na wariant o danym stopniu podarcia (bez przebudowy całego wyglądu).
function CharacterLook.setTear(model: Model, outfitId: string?, state: number)
	local id = outfitId or "Recruit"
	local shirtId = ClothesV3.shirt(id, state)
	local pantsId = ClothesV3.pants(id, state)
	local shirt = model:FindFirstChildOfClass("Shirt")
	if shirt ~= nil and shirtId ~= nil then
		shirt.ShirtTemplate = shirtId
	end
	local pants = model:FindFirstChildOfClass("Pants")
	if pants ~= nil and pantsId ~= nil then
		pants.PantsTemplate = pantsId
	end
end

return CharacterLook
