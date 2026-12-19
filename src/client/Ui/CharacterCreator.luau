--!strict
-- Kreator postaci (04_Rzemioslo_i_Postac.md §1). Klient zbiera wybory jako ID i wysyła je raz, na końcu;
-- serwer sprawdza wszystko i sam losuje wariant. Kroki: Race → Lineage (tylko rasy z liniami) → Variant → Burdens →
-- Appearance → Outfit → Name → Confirm. Po lewej opcje kroku, na środku podgląd, po prawej opis i podsumowanie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Products = require(ReplicatedStorage.Shared.Config.Products)
local Burdens = require(ReplicatedStorage.Shared.Config.Burdens)
local Appearance = require(ReplicatedStorage.Shared.Config.Appearance)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)
local RaceSets = require(ReplicatedStorage.Shared.Config.RaceSets)
local TraitMeshes = require(ReplicatedStorage.Shared.Config.TraitMeshes)
local CharacterLook = require(ReplicatedStorage.Shared.Util.CharacterLook)
local PassiveMotion = require(ReplicatedStorage.Shared.Util.PassiveMotion)
local Living = require(ReplicatedStorage.Shared.Config.Living)
local PackedColor = require(ReplicatedStorage.Shared.Util.PackedColor)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local UiTextures = require(ReplicatedStorage.Shared.Config.UiTextures)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local Theme = require(script.Parent.Theme)

type ActionResult = PlayerDataTypes.ActionResult
type SlotSummary = PlayerDataTypes.SlotSummary

-- Tryb Customize: zmiana wyglądu istniejącej postaci + ponowne losowanie wariantu za spin.
export type Customize = {
	slot: SlotSummary,
	save: ({ [string]: any }) -> ActionResult,
	reroll: () -> ActionResult,
}

-- Szkic kreatora nowej postaci (osobny dla każdego slotu): stan opcji i krok. Wariant-szkic trzyma serwer (account.variantDrafts).
export type Snapshot = { state: { [string]: any }, step: number }

export type Deps = {
	restore: Snapshot?, -- szkic do przywrócenia (kreator nowej postaci); nil = od zera
	create: ({ [string]: any }) -> ActionResult,
	-- Wariant-szkic dla rasy (reroll = true zużywa spin). Losuje serwer.
	draftVariant: (race: string, reroll: boolean) -> ActionResult,
	-- Zakup paczki spinów (indeks w Products.SpinPacks); okno otwiera serwer po sprawdzeniu PolicyService.
	buySpins: (packIndex: number) -> (),
	spinShop: boolean, -- false = płatne losowania zablokowane w kraju gracza (PolicyService)
	spins: number,
	setStatus: (string?, boolean?) -> (),
	onCreated: (ActionResult) -> (),
	onCancel: () -> (),
	customize: Customize?,
}

local C = Strings.Creator
local ROW = 0.062 -- wysokość przycisku opcji (część panelu)
local GAP = 0.012
local LOOK_ROW = 0.047 -- krok Appearance ma 9 przełączników + 3 palety: wiersze niższe, żeby zmieściły się w panelu
local ROTATE_STEP = math.pi / 8 -- obrót podglądu na jedno naciśnięcie Q / E
local ZOOM_STEP = 0.34 -- jedno kółko myszy (0 = cała postać, 1 = twarz)
local HEAD_DISTANCE = 7 -- odległość kamery przy pełnym przybliżeniu na głowę (FOV 30)
local ZOOM_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local ConfirmDialog = require(script.Parent.ConfirmDialog)

local CharacterCreator = {}

export type Handle = {
	setSpins: (number) -> (),
	snapshot: () -> Snapshot?, -- nil = nic wartego zapisania
}

function CharacterCreator.open(root: Frame, deps: Deps): Handle
	for _, child in root:GetChildren() do
		child:Destroy()
	end

	local state = {
		race = nil :: string?,
		lineage = nil :: string?,
		burdens = {} :: { string },
		gender = 2,
		skinTone = 1,
		hair = Looks.DefaultHair.Male,
		hair2 = 0, -- druga fryzura (0 = bez)
		coat = 0, -- kolor kurtki (Appearance.CoatTints), 0 = bez zmiany
		hairColor = 1,
		hairCustom = nil :: number?, -- własny kolor z koła (PackedColor); nil = paleta
		face = 1,
		mark2 = 1,
		eyes = 1,
		eyeColor = 1,
		eyeCustom = nil :: number?,
		brows = 1,
		nose = 1,
		mouth = 1,
		headParts = {} :: { number }, -- opcje głowy 3D (rasy z Looks.headFor); poza zakresem = pierwsza opcja
		traitParts = {} :: { number }, -- opcje akcesoriów linii (Config/RaceSets); poza zakresem = pierwsza opcja
		outfit = nil :: string?,
		name = "",
	}
	-- Głowa 3D wybranej rasy / linii (nil = ludzka twarz z włosami)
	local function currentHead(): TraitMeshes.Head?
		return TraitMeshes.Heads[Looks.headFor(state.race, state.lineage) or ""]
	end
	-- Opcje głowy przycięte do slotów bieżącej głowy (zmiana linii nie zostawia numerów spoza listy)
	local function headParts(): { number }?
		local head = currentHead()
		if head == nil then
			return nil
		end
		local parts = {}
		for i, slot in head.slots do
			local k = state.headParts[i]
			parts[i] = if k and slot.options[k] then k else 1
		end
		return parts
	end
	-- Zestaw akcesoriów bieżącej linii (nil = linia bez akcesoriów) i wybrane opcje przycięte do jego miejsc
	local function currentLine(): RaceSets.Line?
		return if state.lineage ~= nil then RaceSets.Lines[state.lineage] else nil
	end
	local function traitParts(): { number }?
		local line = currentLine()
		if line == nil then
			return nil
		end
		local parts = {}
		for i, slotDef in line.slots do
			local k = state.traitParts[i]
			parts[i] = if k and k >= 1 and k <= RaceSets.optionCount(slotDef) then k else 1
		end
		return parts
	end
	local stepIndex = 1
	local sending = false
	local custom = deps.customize
	local variantId: string? = nil -- Customize: wariant postaci
	local drafts: { [string]: string } = {} -- kreator: wariant-szkic dla rasy (z serwera)
	local fetching: { [string]: boolean } = {}
	local spins = deps.spins
	local lastRoll: string? = nil -- wynik ostatniego losowania (linia pod przyciskiem Roll)
	local rolling = false -- trwa animowane losowanie: nawigacja zablokowana, przycisk Roll wyłączony
	local stripSet: ((position: number) -> ())? = nil -- ustawia pasek losowania (0-based, ułamek = między nazwami)
	local rollButton: TextButton? = nil
	if custom then
		local slot = custom.slot
		local look = slot.appearance
		state.race = slot.race
		state.lineage = slot.raceLine
		state.burdens = table.clone(slot.burdens or {})
		state.name = slot.name or ""
		variantId = slot.raceVariant
		if look then
			state.gender = table.find(Appearance.Genders, look.gender) or state.gender
			-- zapisy sprzed palet linii (2026-12-17) mogą mieć odcień spoza krótszej palety
			state.skinTone = math.min(look.skinTone, #Looks.skinPalette(slot.race, slot.raceLine))
			state.hair = look.hair
			state.hair2 = look.hair2 or 0
			state.coat = look.coat or 0
			state.hairColor = look.hairColor
			state.hairCustom = look.hairCustom
			state.face = look.face
			state.mark2 = look.mark2 or 1
			state.eyes = look.eyes
			state.eyeColor = look.eyeColor
			state.eyeCustom = look.eyeCustom
			state.brows = look.brows or 1
			state.nose = look.nose or 1
			state.mouth = look.mouth
			state.headParts = table.clone(look.headParts or {})
			state.traitParts = table.clone(look.traitParts or {})
			state.outfit = look.outfit
		end
	end

	-- ── Układ ──────────────────────────────────────────────────────────────
	local titleText = if custom then string.format(C.CustomizeTitle, state.name) else C.Title
	local title = Theme.label(Theme.spaced(titleText), UDim2.fromScale(0.5, 0.045), { heading = true })
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.025)
	title.Parent = root

	local stepBar = Instance.new("Frame")
	stepBar.Name = "Steps"
	stepBar.BackgroundTransparency = 1
	stepBar.AnchorPoint = Vector2.new(0.5, 0)
	stepBar.Position = UDim2.fromScale(0.5, 0.085)
	stepBar.Size = UDim2.fromScale(0.94, 0.04)
	stepBar.Parent = root
	local stepLayout = Instance.new("UIListLayout")
	stepLayout.FillDirection = Enum.FillDirection.Horizontal
	stepLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stepLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stepLayout.Padding = UDim.new(0.01, 0)
	stepLayout.Parent = stepBar

	local leftPanel, options = Theme.panel(UDim2.fromScale(0.27, 0.68), UDim2.fromScale(0.03, 0.15), Vector2.zero)
	leftPanel.Name = "Options"
	leftPanel.Parent = root

	local rightPanel, right = Theme.panel(UDim2.fromScale(0.27, 0.68), UDim2.fromScale(0.97, 0.15), Vector2.new(1, 0))
	rightPanel.Name = "Details"
	rightPanel.Parent = root
	local details = Instance.new("Frame")
	details.Name = "Info"
	details.BackgroundTransparency = 1
	details.Size = UDim2.fromScale(1, 0.5)
	details.Parent = right
	local detailsLayout = Theme.verticalList(details, 0.025)
	local summary = Instance.new("Frame")
	summary.Name = "Summary"
	summary.BackgroundTransparency = 1
	summary.Position = UDim2.fromScale(0, 0.52)
	summary.Size = UDim2.fromScale(1, 0.48)
	summary.Parent = right
	Theme.verticalList(summary, 0.02)

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.BackgroundTransparency = 1
	viewport.AnchorPoint = Vector2.new(0.5, 0)
	viewport.Position = UDim2.fromScale(0.5, 0.15)
	viewport.Size = UDim2.fromScale(0.38, 0.68)
	viewport.Ambient = Color3.fromRGB(150, 150, 160)
	viewport.LightColor = Color3.fromRGB(255, 240, 225)
	viewport.Parent = root
	-- Podpowiedzi klawiszy pod podglądem: [Q][E] ROTATE   [ENTER] NEXT   [TAB] BACK (obrót też przeciąganiem).
	local hints = Instance.new("Frame")
	hints.Name = "KeyHints"
	hints.BackgroundTransparency = 1
	hints.AnchorPoint = Vector2.new(0.5, 0)
	hints.Position = UDim2.fromScale(0.5, 0.84)
	hints.Size = UDim2.fromScale(0.5, 0.03)
	hints.Parent = root
	local hintLayout = Instance.new("UIListLayout")
	hintLayout.FillDirection = Enum.FillDirection.Horizontal
	hintLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	hintLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hintLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hintLayout.Padding = UDim.new(0.01, 0)
	hintLayout.Parent = hints
	Theme.keyCap(C.RotateLeftKey, 1).Parent = hints
	Theme.keyCap(C.RotateRightKey, 2).Parent = hints
	Theme.hint(C.RotateHint, 3).Parent = hints
	Theme.keyCap(Strings.Menu.EnterKey, 4, 0.1).Parent = hints
	Theme.hint(C.Next, 5).Parent = hints
	Theme.keyCap(C.BackKey, 6, 0.08).Parent = hints
	Theme.hint(C.Back, 7).Parent = hints
	Theme.keyCap(C.ZoomKey, 8).Parent = hints
	Theme.hint(C.ZoomHint, 9).Parent = hints

	local refresh: (keepOptions: boolean?) -> ()

	-- ── Podgląd postaci ────────────────────────────────────────────────────
	local rig: Model? = nil
	local angle = 0
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	-- Przybliżenie: 0 = cała postać, 1 = twarz (kółko myszy nad podglądem, klawisz Z).
	local zoom = 0
	local zoomValue = Instance.new("NumberValue")
	local bodyFocus: Vector3? = nil
	local bodyDistance = 0
	local bodyLift = 0
	local function frameCamera()
		if rig == nil or bodyFocus == nil then
			return
		end
		local head = rig:FindFirstChild("Head")
		local headPosition = if head and head:IsA("BasePart") then head.Position else bodyFocus
		local z = zoomValue.Value
		local focus = bodyFocus:Lerp(headPosition, z)
		local distance = bodyDistance + (HEAD_DISTANCE - bodyDistance) * z
		-- Postać patrzy w −Z, więc kamera stoi z przodu, na −Z.
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, bodyLift * (1 - z), -distance), focus)
	end
	zoomValue.Changed:Connect(frameCamera)
	local function setZoom(target: number)
		zoom = math.clamp(target, 0, 1)
		TweenService:Create(zoomValue, ZOOM_TWEEN, { Value = zoom }):Play()
	end

	local currentVariant: () -> string?
	local ensureRig: () -> boolean
	local paintRig: () -> ()
	local motion: { PassiveMotion.Entry } = {} -- ruchome dekoracje ras (uszy, ogony, skrzydła…) animowane ręcznie w ViewportFrame
	local motionStart = os.clock()
	local builtLook = "" -- przebudowa tylko po zmianie wyglądu (obrót nie przebudowuje)
	local initialLook: string? = nil -- wygląd z chwili otwarcia Customize (do pytania o odrzucenie zmian)
	local exitCreator: () -> ()
	function paintRig()
		if currentVariant == nil or not ensureRig() or rig == nil then -- pierwsze malowanie robi refresh() (funkcje kroku są niżej)
			return
		end
		local look: CharacterLook.Look = {
			race = state.race,
			lineage = state.lineage,
			variant = currentVariant(),
			skinTone = state.skinTone,
			hair = state.hair,
			hair2 = state.hair2,
			coat = state.coat,
			hairColor = state.hairColor,
			hairCustom = state.hairCustom,
			face = state.face,
			mark2 = state.mark2,
			eyes = state.eyes,
			eyeColor = state.eyeColor,
			eyeCustom = state.eyeCustom,
			brows = state.brows,
			nose = state.nose,
			mouth = state.mouth,
			headParts = headParts(),
			traitParts = traitParts(),
			outfit = state.outfit,
			gender = Appearance.Genders[state.gender],
		}
		local key = table.concat({
			look.gender or "",
			look.race or "",
			look.lineage or "",
			look.variant or "",
			look.outfit or "",
			look.skinTone,
			look.hair,
			state.hair2,
			state.coat,
			look.hairColor,
			state.hairCustom or -1,
			state.eyeCustom or -1,
			look.face,
			state.mark2,
			look.eyes,
			look.eyeColor,
			state.brows,
			state.nose,
			look.mouth,
			table.concat(look.headParts or {}, ","),
			table.concat(look.traitParts or {}, ","),
		}, "|")
		if key ~= builtLook then
			builtLook = key
			rig:PivotTo(CFrame.identity)
			CharacterLook.apply(rig, look)
			motion = PassiveMotion.collect(rig, 0)
		end
		rig:PivotTo(CFrame.Angles(0, angle, 0))
	end

	-- Ciało R6 zależy od płci (PreviewRigFemale / PreviewRigMale z serwera) — przy zmianie płci podmieniamy model.
	local rigGender: string? = nil
	local loadingGender: string? = nil
	function ensureRig(): boolean
		local gender = Appearance.Genders[state.gender]
		if rigGender == gender and rig ~= nil then
			return true
		end
		if loadingGender ~= gender then
			loadingGender = gender
			task.spawn(function()
				local template = ReplicatedStorage:WaitForChild(`PreviewRig{gender}`, 15)
				if template == nil or not root.Parent or loadingGender ~= gender then
					return
				end
				local clone = template:Clone() :: Model
				clone:PivotTo(CFrame.identity)
				local first = rig == nil
				if rig ~= nil then
					rig:Destroy()
				end
				clone.Parent = viewport
				rig = clone
				rigGender = gender
				builtLook = ""
				paintRig() -- ustawia też części po stawach (CharacterLook)
				if first then
					local center, size = clone:GetBoundingBox()
					bodyFocus = center.Position
					bodyDistance = size.Y * 2.7
					bodyLift = size.Y * 0.05
				end
				frameCamera()
			end)
		end
		return rig ~= nil
	end

	local dragging = false
	local lastX = 0
	viewport.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = true
			lastX = input.Position.X
		end
	end)
	viewport.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	viewport.MouseLeave:Connect(function()
		dragging = false
	end)
	viewport.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if dragging and (kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch) then
			angle += (input.Position.X - lastX) * 0.015
			lastX = input.Position.X
			paintRig()
		elseif kind == Enum.UserInputType.MouseWheel then
			setZoom(zoom + math.sign(input.Position.Z) * ZOOM_STEP)
		end
	end)

	-- ── Kroki ──────────────────────────────────────────────────────────────
	local function steps(): { string }
		local hasTraits = currentLine() ~= nil
		if custom then
			return if hasTraits then { "Appearance", "Traits", "Variant" } else { "Appearance", "Variant" }
		end
		local list = { "Race" }
		local race = state.race and Races.ById[state.race]
		if race and race.lineages then
			table.insert(list, "Lineage")
		end
		for _, name in { "Variant", "Burdens", "Appearance", "Traits", "Outfit", "Name", "Confirm" } do
			if name ~= "Traits" or hasTraits then
				table.insert(list, name)
			end
		end
		return list
	end

	local function trimmedName(): string
		return string.match(state.name, "^%s*(.-)%s*$") or ""
	end

	function currentVariant(): string?
		if custom then
			return variantId
		end
		return if state.race then drafts[state.race] else nil
	end

	local function stepValid(step: string): boolean
		if step == "Variant" then
			return currentVariant() ~= nil
		elseif step == "Race" then
			return state.race ~= nil
		elseif step == "Lineage" then
			return state.lineage ~= nil
		elseif step == "Burdens" then
			return #state.burdens >= Burdens.MIN and #state.burdens <= Burdens.MAX
		elseif step == "Outfit" then
			return state.outfit ~= nil
		elseif step == "Name" then
			local length = #trimmedName()
			return length >= AccountConfig.NAME_MIN and length <= AccountConfig.NAME_MAX
		end
		return true
	end

	-- ── Prawy panel ────────────────────────────────────────────────────────
	local function clear(frame: Instance)
		for _, child in frame:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	local function text(
		parent: Instance,
		value: string,
		height: number,
		order: number,
		color: Color3?,
		heading: boolean?
	)
		local label = Theme.label(value, UDim2.fromScale(1, height), { color = color, heading = heading })
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.LayoutOrder = order
		label.Parent = parent
	end

	-- Opis wybranej opcji: tytuł + pary (nagłówek, tekst).
	local function setDetails(heading: string, sections: { { string } })
		clear(details)
		text(details, heading, 0.1, 1, Theme.Colors.Text, true)
		for i, section in sections do
			if section[1] ~= "" then
				text(details, Theme.spaced(section[1]), 0.06, i * 2, Theme.Colors.Muted)
			end
			text(details, section[2], 0.17, i * 2 + 1)
		end
	end

	local function renderSummary()
		clear(summary)
		text(summary, Theme.spaced(C.YourCharacter), 0.09, 1, Theme.Colors.Text, true)
		local race = state.race and Strings.Races[state.race]
		local lineage = state.lineage and Strings.Lineages[state.lineage]
		local burdenNames = {}
		for _, id in state.burdens do
			table.insert(burdenNames, Strings.Burdens[id].name)
		end
		local rows = {
			{ Strings.Menu.Race, if race then race.name else C.NoLineage },
			{ Strings.Menu.Lineage, if lineage then lineage.name else C.NoLineage },
			{
				Strings.Menu.Variant,
				if currentVariant() then Strings.Variants[currentVariant() :: string].name else C.VariantRolled,
			},
			{ C.Steps.Burdens, if #burdenNames > 0 then table.concat(burdenNames, ", ") else C.NoLineage },
			{ C.Steps.Outfit, if state.outfit then Strings.Outfits[state.outfit] else C.NoLineage },
			{ C.Steps.Name, if trimmedName() ~= "" then trimmedName() else C.NoLineage },
		}
		for i, row in rows do
			local frame = Theme.row(row[1], row[2], UDim2.fromScale(1, 0.12))
			frame.LayoutOrder = i + 1
			frame.Parent = summary
		end
	end

	-- ── Lewy panel: opcje bieżącego kroku ──────────────────────────────────
	local function optionButton(label: string, order: number, selected: boolean, onClick: () -> ()): TextButton
		local button = Theme.button(label, UDim2.fromScale(1, ROW), onClick)
		button.LayoutOrder = order
		Theme.setSelected(button, selected)
		button.Parent = options
		return button
	end

	local function sectionLabel(value: string, order: number)
		local label = Theme.label(
			Theme.spaced(value),
			UDim2.fromScale(1, 0.045),
			{ color = Theme.Colors.Muted, maxTextSize = 14 }
		)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.LayoutOrder = order
		label.Parent = options
	end

	-- customCell: dodatkowe pole „własny kolor” na końcu (koło kolorów); color = wybrany własny kolor albo nil.
	local function swatches(
		colors: { Color3 },
		columns: number,
		selected: number,
		order: number,
		pick: (number) -> (),
		customCell: { color: Color3?, open: () -> () }?
	)
		if customCell then
			columns += 1
			selected = if customCell.color then 0 else selected
		end
		local rows = math.ceil((#colors + (if customCell then 1 else 0)) / columns)
		local grid = Instance.new("Frame")
		grid.BackgroundTransparency = 1
		grid.Size = UDim2.fromScale(1, 0.07 * rows)
		grid.LayoutOrder = order
		local layout = Instance.new("UIGridLayout")
		layout.CellSize = UDim2.fromScale(1 / columns - 0.025, 1 / rows - 0.08)
		layout.CellPadding = UDim2.fromScale(0.025, 0.08)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = grid
		for i, color in colors do
			local swatch = Instance.new("TextButton")
			swatch.Name = `Swatch{i}`
			swatch.Text = ""
			swatch.AutoButtonColor = false
			swatch.BackgroundColor3 = color
			swatch.BorderSizePixel = 0
			swatch.LayoutOrder = i
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = swatch
			Theme.setSelected(swatch, i == selected)
			swatch.Activated:Connect(function()
				pick(i)
			end)
			swatch.Parent = grid
		end
		if customCell then
			local cell = Instance.new("TextButton")
			cell.Name = "SwatchCustom"
			cell.Text = ""
			cell.AutoButtonColor = false
			cell.BackgroundColor3 = customCell.color or Theme.Colors.Panel
			cell.BorderSizePixel = 0
			cell.LayoutOrder = #colors + 1
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = cell
			if customCell.color == nil then
				local wheel = PixelImage.label(UiTextures.ColorWheel, UDim2.fromScale(0.8, 0.8))
				wheel.AnchorPoint = Vector2.new(0.5, 0.5)
				wheel.Position = UDim2.fromScale(0.5, 0.5)
				wheel.Parent = cell
			end
			Theme.setSelected(cell, customCell.color ~= nil)
			cell.Activated:Connect(customCell.open)
			cell.Parent = grid
		end
		grid.Parent = options
	end

	-- ── Koło kolorów: własny kolor włosów / oczu ───────────────────────────
	-- shortcut: tylko mysz / dotyk (bez obsługi pada), dodać sterowanie gałką przy wsparciu konsol.
	local picker: Frame? = nil
	local function closePicker()
		if picker then
			picker:Destroy()
			picker = nil
		end
		rightPanel.Visible = true
	end
	local function pointer(input: InputObject): Vector2
		-- Pozycja wejścia nie liczy paska u góry; menu ma IgnoreGuiInset, więc go dodajemy.
		local position = Vector2.new(input.Position.X, input.Position.Y)
		local gui = root:FindFirstAncestorWhichIsA("ScreenGui")
		return if gui and gui.IgnoreGuiInset then position + GuiService:GetGuiInset() else position
	end
	local function openPicker(kind: string)
		closePicker()
		local isHair = kind == "Hair"
		local current = if isHair then state.hairCustom else state.eyeCustom
		local start = if current
			then PackedColor.unpack(current)
			elseif isHair then Appearance.HairColors[state.hairColor]
			else Appearance.EyeColors[state.eyeColor]
		local h, s, v = start:ToHSV()

		-- Na miejscu prawego panelu (opis), żeby nie zasłaniać podglądu postaci.
		local panel, content = Theme.panel(UDim2.fromScale(0.27, 0.68), UDim2.fromScale(0.97, 0.15), Vector2.new(1, 0))
		panel.Name = "ColorPicker"
		local layout = Theme.verticalList(content, 0.03)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		local heading = Theme.label(
			Theme.spaced(if not isHair then C.EyeColor elseif currentHead() then C.AccentColor else C.HairColor),
			UDim2.fromScale(1, 0.07),
			{ color = Theme.Colors.Muted, maxTextSize = 14 }
		)
		heading.LayoutOrder = 1
		heading.Parent = content

		local wheel = PixelImage.button(UiTextures.ColorWheel, UDim2.fromScale(1, 0.6))
		wheel.Name = "Wheel"
		wheel.LayoutOrder = 2
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = wheel
		local wheelMark = Instance.new("Frame")
		wheelMark.AnchorPoint = Vector2.new(0.5, 0.5)
		wheelMark.Size = UDim2.fromScale(0.07, 0.07)
		wheelMark.BackgroundTransparency = 1
		local markStroke = Instance.new("UIStroke")
		markStroke.Color = Color3.new(1, 1, 1)
		markStroke.Thickness = 2
		markStroke.Parent = wheelMark
		wheelMark.Parent = wheel
		wheel.Parent = content

		local bar = Instance.new("TextButton")
		bar.Name = "Brightness"
		bar.Text = ""
		bar.AutoButtonColor = false
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.Size = UDim2.fromScale(1, 0.07)
		bar.LayoutOrder = 3
		local gradient = Instance.new("UIGradient")
		gradient.Parent = bar
		local barMark = Instance.new("Frame")
		barMark.AnchorPoint = Vector2.new(0.5, 0.5)
		barMark.Size = UDim2.new(0, 3, 1.3, 0)
		barMark.BackgroundColor3 = Color3.new(1, 1, 1)
		barMark.BorderSizePixel = 0
		barMark.Parent = bar
		bar.Parent = content

		local done = Theme.button(C.Done, UDim2.fromScale(1, 0.1), closePicker)
		done.Name = "Done"
		done.LayoutOrder = 4
		done.Parent = content

		local lastPaint = 0
		local function render()
			local angleRad = h * 2 * math.pi
			wheelMark.Position = UDim2.fromScale(0.5 + 0.5 * s * math.cos(angleRad), 0.5 + 0.5 * s * math.sin(angleRad))
			gradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
			barMark.Position = UDim2.fromScale(v, 0.5)
		end
		-- Zapis do stanu dopiero po ruchu gracza (samo otwarcie koła nie zmienia koloru).
		local function apply()
			local color = Color3.fromHSV(h, s, v)
			if isHair then
				state.hairCustom = PackedColor.pack(color)
			else
				state.eyeCustom = PackedColor.pack(color)
			end
			render()
			if os.clock() - lastPaint > 0.05 then -- przebudowa podglądu maks. 20×/s podczas przeciągania
				lastPaint = os.clock()
				paintRig()
			end
		end
		local function fromWheel(input: InputObject)
			local radius = wheel.AbsoluteSize.X / 2
			local offset = pointer(input) - (wheel.AbsolutePosition + wheel.AbsoluteSize / 2)
			h = (math.atan2(offset.Y, offset.X) / (2 * math.pi)) % 1 -- ta sama konwencja co assets/ui/colorwheel.js
			s = math.min(offset.Magnitude / radius, 1)
			if v < 0.2 then
				v = 1 -- z bardzo ciemnego koloru (np. czarne włosy) koło nic by nie zmieniało
			end
			apply()
		end
		local function fromBar(input: InputObject)
			v = math.clamp((pointer(input).X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			apply()
		end
		local function isPress(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
		end
		local dragTo: ((InputObject) -> ())? = nil
		wheel.InputBegan:Connect(function(input)
			if isPress(input) then
				dragTo = fromWheel
				fromWheel(input)
			end
		end)
		bar.InputBegan:Connect(function(input)
			if isPress(input) then
				dragTo = fromBar
				fromBar(input)
			end
		end)
		local moved = UserInputService.InputChanged:Connect(function(input)
			local move = input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			if dragTo and move then
				dragTo(input)
			end
		end)
		local released = UserInputService.InputEnded:Connect(function(input)
			if dragTo and isPress(input) then
				dragTo = nil
				refresh() -- pole „własny kolor” w palecie pokazuje nowy kolor
			end
		end)
		panel.Destroying:Connect(function()
			moved:Disconnect()
			released:Disconnect()
		end)
		render()
		rightPanel.Visible = false -- koło stoi na miejscu prawego panelu (panel jest półprzezroczysty)
		panel.Parent = root
		picker = panel
	end

	-- Opis rasy + to, co daje (zielone) i co odbiera (czerwone), jak w karcie rasy z referencji.
	local function showRaceDetails(raceId: string)
		local strings = Strings.Races[raceId]
		setDetails(strings.name, { { "", strings.description } })
		-- Liczby z Config/Races + cechy opisowe z Strings; dobre na zielono (najpierw), złe na czerwono.
		local good, bad = {}, {}
		for _, mod in Races.ById[raceId].stats do
			local sign = if mod.value > 0 then "+" else ""
			local line = string.format(Strings.Stats[mod.stat], `{sign}{mod.value}%`)
			table.insert(if (mod.value > 0) == Stats[mod.stat].higherIsBetter then good else bad, line)
		end
		for _, line in strings.strengths do
			table.insert(good, line)
		end
		for _, line in strings.weaknesses do
			table.insert(bad, line)
		end
		local order = 10
		for _, group in { { good, Theme.Colors.Success }, { bad, Theme.Colors.Accent } } do
			for _, line in group[1] do
				order += 1
				text(details, line, 0.045, order, group[2])
			end
		end
	end

	local function showBurdenDetails(id: string)
		local strings = Strings.Burdens[id]
		setDetails(strings.name, { { C.Downside, strings.minus }, { C.Upside, strings.plus }, { "", C.BurdensHint } })
	end

	local function showOutfitDetails(id: string)
		local items = {}
		for _, outfit in Appearance.Outfits do
			if outfit.id == id then
				for _, item in outfit.items do
					table.insert(items, Strings.Items[item.id])
				end
			end
		end
		setDetails(Strings.Outfits[id], { { C.StarterItem, table.concat(items, ", ") } })
	end

	local renderers: { [string]: () -> () } = {}

	renderers.Race = function()
		for i, race in Races.List do
			if not race.hidden then
				optionButton(Strings.Races[race.id].name, i, state.race == race.id, function()
					state.race = race.id
					lastRoll = nil
					state.skinTone = math.min(state.skinTone, #Looks.skinPalette(race.id))
					local lineages = race.lineages
					if lineages == nil or (state.lineage and table.find(lineages, state.lineage) == nil) then
						state.lineage = nil
					end
					refresh()
					showRaceDetails(race.id)
				end)
			end
		end
		if state.race then
			showRaceDetails(state.race)
		else
			setDetails(C.Steps.Race, {})
		end
	end

	renderers.Lineage = function()
		local race = Races.ById[state.race :: string]
		for i, id in race.lineages or {} do
			optionButton(Strings.Lineages[id].name, i, state.lineage == id, function()
				state.lineage = id
				state.traitParts = {} -- inna linia = inne miejsca na akcesoria
				state.skinTone = math.min(state.skinTone, #Looks.skinPalette(state.race, id))
				refresh()
				setDetails(Strings.Lineages[id].name, { { "", Strings.Lineages[id].passive } })
			end)
		end
		local current = state.lineage
		if current then
			setDetails(Strings.Lineages[current].name, { { "", Strings.Lineages[current].passive } })
		else
			setDetails(C.Steps.Lineage, { { "", Strings.Races[race.id].description } })
		end
	end

	renderers.Burdens = function()
		sectionLabel(string.format(C.BurdensCount, #state.burdens), 0)
		for i, id in Burdens.List do
			local chosen = table.find(state.burdens, id)
			optionButton(Strings.Burdens[id].name, i, chosen ~= nil, function()
				local index = table.find(state.burdens, id)
				if index then
					table.remove(state.burdens, index)
				elseif #state.burdens < Burdens.MAX then
					table.insert(state.burdens, id)
				end
				refresh()
				showBurdenDetails(id)
			end)
		end
		local last = state.burdens[#state.burdens]
		if last then
			showBurdenDetails(last)
		else
			setDetails(C.Steps.Burdens, { { "", C.BurdensHint } })
		end
	end

	-- Wiersz „ETYKIETA  ◀ nazwa ▶” — przewija listę opcji w kółko.
	local function cycler(label: string, order: number, names: { string }, selected: number, pick: (number) -> ())
		local row = Instance.new("Frame")
		row.Name = `Cycle{label}`
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(1, LOOK_ROW)
		row.LayoutOrder = order
		local caption =
			-- długie nazwy (MANDIBLES, ANTENNAE) bez rozstrzelenia liter — inaczej łamią się w dwie linie
			Theme.label(
				if #label > 7 then string.upper(label) else Theme.spaced(label),
				UDim2.fromScale(0.32, 1),
				{ color = Theme.Colors.Muted, maxTextSize = 14 }
			)
		caption.TextXAlignment = Enum.TextXAlignment.Left
		caption.Parent = row
		local function step(delta: number)
			pick((selected - 1 + delta) % #names + 1)
			refresh()
		end
		local prev = Theme.iconButton("Back", UDim2.fromScale(0.13, 1), function()
			step(-1)
		end)
		prev.Name = "Prev"
		prev.Position = UDim2.fromScale(0.34, 0)
		prev.Parent = row
		local value = Theme.label(names[selected], UDim2.fromScale(0.4, 1))
		value.Position = UDim2.fromScale(0.47, 0)
		value.Parent = row
		local nextOne = Theme.iconButton("Next", UDim2.fromScale(0.13, 1), function()
			step(1)
		end)
		nextOne.Name = "Next"
		nextOne.Position = UDim2.fromScale(0.87, 0)
		nextOne.Parent = row
		row.Parent = options
	end

	local function lookNames(list: { { id: string } }, names: { [string]: string }): { string }
		local out = {}
		for _, entry in list do
			table.insert(out, names[entry.id])
		end
		return out
	end

	renderers.Appearance = function()
		local genders = Instance.new("Frame")
		genders.BackgroundTransparency = 1
		genders.Size = UDim2.fromScale(1, LOOK_ROW)
		genders.LayoutOrder = 1
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Padding = UDim.new(0.04, 0)
		layout.Parent = genders
		for i, gender in Appearance.Genders do
			local button = Theme.button(Strings.Genders[gender], UDim2.fromScale(0.48, 1), function()
				-- Fryzura domyślna płci zmienia się razem z płcią, jeśli gracz jej jeszcze nie ruszał.
				local oldDefault = (Looks.DefaultHair :: any)[Appearance.Genders[state.gender]]
				if state.hair == oldDefault then
					state.hair = (Looks.DefaultHair :: any)[gender]
				end
				state.gender = i
				refresh()
			end)
			button.LayoutOrder = i
			Theme.setSelected(button, state.gender == i)
			button.Parent = genders
		end
		genders.Parent = options

		local L = Strings.Looks
		local function hairSwatches(order: number)
			swatches(Appearance.HairColors, #Appearance.HairColors, state.hairColor, order, function(i)
				state.hairColor = i
				state.hairCustom = nil
				refresh()
			end, {
				color = if state.hairCustom then PackedColor.unpack(state.hairCustom) else nil,
				open = function()
					openPicker("Hair")
				end,
			})
		end
		local function eyeSwatches(order: number)
			swatches(Appearance.EyeColors, #Appearance.EyeColors, state.eyeColor, order, function(i)
				state.eyeColor = i
				state.eyeCustom = nil
				refresh()
			end, {
				color = if state.eyeCustom then PackedColor.unpack(state.eyeCustom) else nil,
				open = function()
					openPicker("Eye")
				end,
			})
		end
		local head = currentHead()
		if head then
			-- Głowa 3D: zamiast fryzur i twarzy — opcje głowy; kolor włosów = kolor akcentu (czułki, grzebienie, rogi)
			local parts = headParts() :: { number }
			for i, slot in head.slots do
				local names = {}
				for _, option in slot.options do
					table.insert(names, (L.HeadOptions :: any)[option.id])
				end
				cycler((L.HeadSlots :: any)[slot.id], 1 + i, names, parts[i], function(k)
					state.headParts = parts
					state.headParts[i] = k
				end)
			end
			sectionLabel(C.AccentColor, 7)
			hairSwatches(8)
			sectionLabel(C.EyeColor, 9)
			eyeSwatches(10)
		else
			cycler(C.Hair, 2, lookNames(Looks.Hairstyles, L.Hair), state.hair, function(i)
				state.hair = i
			end)
			-- druga fryzura (dodatek: warkocz, kucyk, pasma…); pierwsza pozycja = brak
			local hair2Names = lookNames(Looks.Hairstyles, L.Hair)
			table.insert(hair2Names, 1, Strings.Menu.None)
			cycler(C.Hair2, 3, hair2Names, state.hair2 + 1, function(i)
				state.hair2 = i - 1
			end)
			hairSwatches(4)
			cycler(C.Eyes, 5, lookNames(Looks.Eyes, L.Eyes), state.eyes, function(i)
				state.eyes = i
			end)
			eyeSwatches(6)
			cycler(C.Brows, 7, lookNames(Looks.Brows, L.Brows), state.brows, function(i)
				state.brows = i
			end)
			cycler(C.Nose, 8, lookNames(Looks.Noses, L.Noses), state.nose, function(i)
				state.nose = i
			end)
			cycler(C.Mouth, 9, lookNames(Looks.Mouths, L.Mouths), state.mouth, function(i)
				state.mouth = i
			end)
			cycler(C.Mark, 10, lookNames(Looks.Marks, L.Marks), state.face, function(i)
				state.face = i
			end)
			cycler(C.Mark2, 11, lookNames(Looks.Marks, L.Marks), state.mark2, function(i)
				state.mark2 = i
			end)
		end
		sectionLabel(C.SkinTone, 12)
		local palette = Looks.skinPalette(state.race, state.lineage)
		swatches(palette, #palette, state.skinTone, 13, function(i)
			state.skinTone = i
			refresh()
		end)
		-- Kolor kurtki: pierwsza komórka = bez zmiany, potem Sea, Mulberry, Slate, Moss, Rust, Ink.
		sectionLabel(C.Coat, 14)
		local coatColors: { Color3 } = { Color3.fromRGB(110, 110, 120) }
		for _, tint in Appearance.CoatTints do
			table.insert(coatColors, tint)
		end
		swatches(coatColors, #coatColors, state.coat + 1, 15, function(i)
			state.coat = i - 1
			refresh()
		end)
		setDetails(C.Steps.Appearance, { { "", C.AppearanceHint } })
	end

	renderers.Traits = function()
		local line = currentLine()
		if line == nil then
			return
		end
		local L = Strings.Looks
		local parts = traitParts() :: { number }
		for i, slotDef in line.slots do
			local names = {}
			for _, optionId in slotDef.options do
				table.insert(names, (L.PieceOptions :: any)[optionId])
			end
			table.insert(names, Strings.Menu.None) -- ostatnia opcja: bez elementu
			cycler((L.PieceSlots :: any)[slotDef.id], i, names, parts[i], function(k)
				state.traitParts = parts
				state.traitParts[i] = k
			end)
		end
		setDetails(C.Steps.Traits, { { "", C.TraitsHint } })
	end

	renderers.Outfit = function()
		for i, outfit in Appearance.Outfits do
			optionButton(Strings.Outfits[outfit.id], i, state.outfit == outfit.id, function()
				state.outfit = outfit.id
				refresh()
				showOutfitDetails(outfit.id)
			end)
		end
		if state.outfit then
			showOutfitDetails(state.outfit)
		else
			setDetails(C.Steps.Outfit, { { "", C.StarterItem } })
		end
	end

	renderers.Name = function()
		sectionLabel(C.Steps.Name, 1)
		local box = Theme.textBox(C.NamePlaceholder, UDim2.fromScale(1, 0.08))
		box.Name = "NameBox"
		box.Text = state.name
		box.LayoutOrder = 2
		box:GetPropertyChangedSignal("Text"):Connect(function()
			state.name = box.Text
			renderSummary()
			refresh(true)
		end)
		box.Parent = options
		setDetails(C.Steps.Name, { { "", C.NameRules } })
	end

	renderers.Confirm = function()
		sectionLabel(C.Steps.Confirm, 1)
		local current = currentVariant()
		setDetails(C.Steps.Confirm, {
			{ Strings.Menu.Variant, if current then Strings.Variants[current].name else C.VariantRolled },
		})
	end

	-- Kreator: szkic wariantu dla rasy z serwera (pierwszy darmowy, zapisany na koncie). Po odpowiedzi odświeża ekran.
	local function fetchDraft(raceId: string)
		if fetching[raceId] then
			return
		end
		fetching[raceId] = true
		task.spawn(function()
			local result = deps.draftVariant(raceId, false)
			fetching[raceId] = nil
			if not root.Parent then
				return
			end
			if result.ok and result.variant then
				drafts[raceId] = result.variant
				if state.race == raceId then
					refresh(steps()[stepIndex] ~= "Variant") -- inny krok: nie przebudowuj opcji (np. pole imienia)
				end
			else
				deps.setStatus(result.message or Strings.Errors.TryAgain, true)
			end
		end)
	end

	-- Animowane losowanie (20_Zywe_R6.md): klient wysyła jedną intencję i czeka na wynik serwera; do tego czasu pasek nazw
	-- kręci się ze stałą prędkością, a postać się obraca. Gdy wynik przyjdzie, pasek wyhamowuje (1 - (1 - t)^2.4) dokładnie na
	-- wylosowanym wariancie, postać wraca do poprzedniego kąta i następuje błysk. Wynik, koszt i szanse liczy tylko serwer.
	local function rollVariant()
		local raceId = state.race
		if sending or rolling or raceId == nil then
			return
		end
		local race = Races.ById[raceId]
		local n = #race.variants
		local D = Living.Draw
		sending = true
		rolling = true
		local button = rollButton
		if button ~= nil and button.Parent ~= nil then
			Theme.setEnabled(button, false)
			button.Text = C.Rolling
		end
		local before = currentVariant()
		local fromIndex = 1
		for i, variant in race.variants do
			if variant.id == before then
				fromIndex = i
			end
		end
		local result: ActionResult? = nil
		task.spawn(function()
			result = if custom then custom.reroll() else deps.draftVariant(raceId, true)
		end)
		local startAngle = angle
		local position = fromIndex - 1
		local startedAt = os.clock()
		local last = startedAt
		local function show()
			local set = stripSet
			if set ~= nil then
				set(position)
			end
			paintRig()
		end
		-- Faza 1: czekamy na serwer.
		while result == nil and os.clock() - startedAt < D.TimeoutSeconds do
			RunService.RenderStepped:Wait()
			if not root.Parent then
				return
			end
			local now = os.clock()
			local dt = now - last
			last = now
			position += D.SearchSpeed * dt
			angle += D.SpinSpeed * dt
			show()
		end
		local answer = result
		local rolled: string? = nil
		if answer ~= nil then
			rolled = if custom then (answer.created and answer.created.raceVariant) else answer.variant
		end
		local toIndex = 1
		for i, variant in race.variants do
			if variant.id == rolled then
				toIndex = i
			end
		end
		if answer == nil or not answer.ok or rolled == nil then
			-- błąd: wracamy do potwierdzonego stanu
			angle = startAngle
			position = fromIndex - 1
			rolling = false
			sending = false
			show()
			if root.Parent then
				deps.setStatus(if answer ~= nil then answer.message else Strings.Errors.TryAgain, true)
				refresh()
			end
			return
		end
		-- Faza 2: wyhamowanie na wyniku z serwera.
		local duration = math.max(D.ScrollSeconds - (os.clock() - startedAt), D.MinDecelSeconds)
		local target = math.ceil(position + D.SearchSpeed * duration / D.Ease)
		while (target - (toIndex - 1)) % n ~= 0 do
			target += 1
		end
		local fullTurn = 2 * math.pi
		local angleFrom = angle
		local angleTo = startAngle
			+ fullTurn * math.ceil((angle + D.SpinSpeed * duration / D.Ease - startAngle) / fullTurn)
		local positionFrom = position
		local decelStart = os.clock()
		repeat
			RunService.RenderStepped:Wait()
			if not root.Parent then
				return
			end
			local u = math.min(1, (os.clock() - decelStart) / duration)
			local k = 1 - (1 - u) ^ D.Ease
			position = positionFrom + (target - positionFrom) * k
			angle = angleFrom + (angleTo - angleFrom) * k
			show()
		until u >= 1
		-- Prezentacja wyniku: nowy wygląd, błysk w kolorze rzadkości, napis pod przyciskiem.
		if custom then
			variantId = rolled
		else
			drafts[raceId] = rolled
		end
		lastRoll = rolled
		spins = if answer.account then answer.account.variantSpins else spins - 1
		deps.setStatus(nil)
		rolling = false
		sending = false
		local info = Races.findVariant(rolled)
		local flash = Instance.new("Frame")
		flash.Name = "RollFlash"
		flash.Size = UDim2.fromScale(1, 1)
		flash.BorderSizePixel = 0
		flash.BackgroundColor3 = if info then Theme.RarityColors[info.rarity] else Theme.Colors.Text
		flash.BackgroundTransparency = 0.45
		flash.ZIndex = 10
		flash.Parent = viewport
		TweenService
			:Create(flash, TweenInfo.new(D.RevealSeconds, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			:Play()
		task.delay(D.RevealSeconds + 0.05, function()
			flash:Destroy()
		end)
		refresh()
	end

	-- Krok Variant (kreator i Customize). Prawy panel: rzadkości z szansą i nazwą wariantu, Roll i wynik.
	-- Lewy panel: statystyki wariantu pod kursorem (domyślnie obecnego).
	renderers.Variant = function()
		local race = Races.ById[state.race :: string]
		local current = currentVariant()
		if current == nil and not custom then
			fetchDraft(race.id)
		end

		sectionLabel(C.CurrentVariant, 1)
		local info = Instance.new("Frame")
		info.Name = "VariantInfo"
		info.BackgroundTransparency = 1
		info.Size = UDim2.fromScale(1, 0.6)
		info.LayoutOrder = 2
		info.Parent = options
		Theme.verticalList(info, 0.03)
		local function showInfo(id: string?)
			clear(info)
			local variant = id and Races.findVariant(id)
			if id == nil or variant == nil then
				text(info, Strings.Menu.Loading, 0.08, 1, Theme.Colors.Muted)
				return
			end
			local rarity = variant.rarity
			text(info, Strings.Variants[id].name, 0.09, 1, Theme.RarityColors[rarity], true)
			text(info, `{Strings.Rarities[rarity]}  {Races.RarityWeights[rarity]}%`, 0.06, 2, Theme.Colors.Muted)
			text(info, Strings.Variants[id].passive, 0.2, 3)
			text(info, C.VariantHover, 0.12, 4, Theme.Colors.Muted)
		end
		showInfo(current)

		-- Prawy panel na całą wysokość (podsumowanie schowane w refresh).
		clear(details)
		text(details, C.Steps.Variant, 0.06, 1, Theme.Colors.Text, true)
		for i, variant in race.variants do
			local header = Theme.row(
				Strings.Rarities[variant.rarity],
				`{Races.RarityWeights[variant.rarity]}%`,
				UDim2.fromScale(1, 0.045),
				Theme.Colors.Muted
			)
			for _, child in header:GetChildren() do
				if child:IsA("TextLabel") and child.Name ~= "Value" then
					child.TextColor3 = Theme.RarityColors[variant.rarity]
					child.TextScaled = false -- czytelny napis rzadkości (TextScaled dawał bardzo mały tekst)
					child.TextSize = 14
				end
			end
			header.LayoutOrder = i * 2
			header.Parent = details
			local button = Theme.button(Strings.Variants[variant.id].name, UDim2.fromScale(1, 0.06), function()
				showInfo(variant.id) -- dotyk / pad: klik pokazuje statystyki
			end)
			Theme.setSelected(button, variant.id == current)
			button.MouseEnter:Connect(function()
				showInfo(variant.id)
			end)
			button.MouseLeave:Connect(function()
				showInfo(currentVariant())
			end)
			button.LayoutOrder = i * 2 + 1
			button.Parent = details
		end
		text(details, string.format(C.Spins, spins), 0.045, 20, Theme.Colors.Muted)
		-- Bez spinów Roll otwiera zakup najtańszej paczki (jeśli sklep jest dostępny).
		-- Pasek losowania: nazwy wariantów rasy przewijają się w poziomie, środek = wybrany wariant.
		local names: { string } = {}
		local rarities: { string } = {}
		local startIndex = 1
		for i, variant in race.variants do
			names[i] = Strings.Variants[variant.id].name
			rarities[i] = variant.rarity
			if variant.id == current then
				startIndex = i
			end
		end
		local count = #names
		local strip = Instance.new("Frame")
		strip.Name = "RollStrip"
		strip.Size = UDim2.fromScale(1, 0.06)
		strip.BackgroundColor3 = Theme.Colors.Panel
		strip.BackgroundTransparency = 0.2
		strip.BorderSizePixel = 0
		strip.ClipsDescendants = true
		strip.LayoutOrder = 19
		local marker = Instance.new("Frame")
		marker.Name = "Marker"
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Position = UDim2.fromScale(0.5, 0.5)
		marker.Size = UDim2.fromScale(0.44, 1)
		marker.BackgroundTransparency = 1
		local markerStroke = Instance.new("UIStroke")
		markerStroke.Color = Theme.Colors.Border
		markerStroke.Thickness = 1
		markerStroke.Parent = marker
		marker.Parent = strip
		local slots: { TextLabel } = {}
		for k = 1, 5 do
			local label = Instance.new("TextLabel")
			label.Name = "Slot" .. tostring(k)
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Size = UDim2.fromScale(0.44, 1)
			label.BackgroundTransparency = 1
			label.FontFace = Theme.BodyFont
			label.TextSize = 16
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Parent = strip
			slots[k] = label
		end
		stripSet = function(position: number)
			local base = math.floor(position)
			local frac = position - base
			for k, label in slots do
				local offset = k - 3
				local index = (base + offset) % count + 1
				local distance = math.abs(offset - frac)
				label.Position = UDim2.fromScale(0.5 + (offset - frac) * 0.44, 0.5)
				label.Text = names[index]
				label.TextTransparency = math.clamp(distance * 0.55, 0, 0.9)
				label.TextColor3 = if distance < 0.5 then Theme.RarityColors[rarities[index]] else Theme.Colors.Muted
			end
		end
		stripSet(startIndex - 1)
		strip.Parent = details
		local roll = Theme.button(C.Reroll, UDim2.fromScale(1, 0.07), function()
			if spins > 0 then
				-- Koszt i szanse widać przed losowaniem; spin schodzi dopiero po potwierdzeniu.
				local parts = {}
				for _, rarity in { "Common", "Uncommon", "Rare", "Legendary" } do
					table.insert(parts, string.format("%s %d%%", Strings.Rarities[rarity], Races.RarityWeights[rarity]))
				end
				local currentName = if custom
						and variantId
						and Strings.Variants[variantId]
					then Strings.Variants[variantId].name
					else ""
				ConfirmDialog.show(root, {
					title = C.RerollTitle,
					body = string.format(C.RerollCost, spins, spins - 1) .. "\n" .. (if custom
						then string.format(C.RerollReplace, currentName)
						else C.RerollDraft) .. "\n" .. string.format(C.RerollOdds, table.concat(parts, ", ")),
					confirm = C.Reroll,
					cancel = C.Cancel,
					onConfirm = rollVariant,
				})
			elseif deps.spinShop then
				deps.buySpins(1)
			else
				deps.setStatus(Strings.Errors.NoSpins, true)
			end
		end)
		roll.Name = "RollVariant"
		rollButton = roll
		roll.LayoutOrder = 21
		roll.Parent = details
		Theme.setEnabled(roll, current ~= nil)
		local rolled = lastRoll and Races.findVariant(lastRoll)
		if lastRoll and rolled then
			text(
				details,
				string.format(C.Rolled, Strings.Variants[lastRoll].name, Strings.Rarities[rolled.rarity]),
				0.05,
				22,
				Theme.RarityColors[rolled.rarity]
			)
		end
		if deps.spinShop then
			local shop = Instance.new("Frame")
			shop.Name = "SpinShop"
			shop.BackgroundTransparency = 1
			shop.Size = UDim2.fromScale(1, 0.06)
			shop.LayoutOrder = 24
			local row = Instance.new("UIListLayout")
			row.FillDirection = Enum.FillDirection.Horizontal
			row.Padding = UDim.new(0.02, 0)
			row.SortOrder = Enum.SortOrder.LayoutOrder
			row.Parent = shop
			for i, pack in Products.SpinPacks do
				local buy = Theme.button(
					string.format(C.SpinPack, pack.spins, pack.price),
					UDim2.fromScale(0.32, 1),
					function()
						deps.buySpins(i)
					end
				)
				buy.Name = `BuySpins{i}`
				buy.Text = string.format(C.SpinPack, pack.spins, pack.price) -- bez rozstrzelenia liter: wąski przycisk
				buy.TextWrapped = false
				buy.FontFace = Theme.BodyFont
				buy.TextScaled = false
				buy.TextSize = 14
				buy.LayoutOrder = i
				buy.Parent = shop
			end
			shop.Parent = details
		end
		text(details, C.RerollHint, 0.06, 25, Theme.Colors.Muted)
	end

	-- ── Nawigacja ──────────────────────────────────────────────────────────
	local backButton: TextButton
	local nextButton: TextButton

	-- Wygląd jako numery z list (serwer sprawdza je w CharacterChoices.validateAppearance).
	local function lookPayload(): { [string]: any }
		return {
			gender = state.gender,
			skinTone = state.skinTone,
			hair = state.hair,
			hair2 = state.hair2,
			coat = state.coat,
			hairColor = state.hairColor,
			hairCustom = state.hairCustom,
			face = state.face,
			mark2 = state.mark2,
			eyes = state.eyes,
			eyeColor = state.eyeColor,
			eyeCustom = state.eyeCustom,
			brows = state.brows,
			nose = state.nose,
			mouth = state.mouth,
			headParts = headParts(),
			traitParts = traitParts(),
		}
	end

	local function finish()
		if sending then
			return
		end
		sending = true
		deps.setStatus(Strings.Menu.Loading)
		if custom then
			local saved = custom.save(lookPayload())
			sending = false
			if saved.ok then
				clear(root)
				deps.onCreated(saved)
			else
				deps.setStatus(saved.message or Strings.Errors.TryAgain, true)
			end
			return
		end
		local payload = lookPayload()
		payload.race = state.race
		payload.lineage = state.lineage
		payload.burdens = table.clone(state.burdens)
		payload.outfit = state.outfit
		payload.name = trimmedName()
		local result = deps.create(payload)
		sending = false
		if result.ok then
			clear(root)
			deps.onCreated(result)
		else
			deps.setStatus(result.message or Strings.Errors.TryAgain, true)
		end
	end

	-- keepOptions: odśwież tylko pasek, podsumowanie i przyciski (np. przy pisaniu imienia — nie gub fokusu).
	refresh = function(keepOptions: boolean?)
		local list = steps()
		stepIndex = math.clamp(stepIndex, 1, #list)
		local current = list[stepIndex]
		if current ~= "Appearance" then
			closePicker()
		end

		clear(stepBar)
		for i, step in list do
			local color = if i == stepIndex
				then Theme.Colors.Accent
				elseif i < stepIndex then Theme.Colors.Text
				else Theme.Colors.Muted
			local label = Theme.label(
				`{i}. {string.upper(C.Steps[step])}`,
				UDim2.fromScale(0.99 / #list - 0.01, 1), -- 7 lub 8 kroków zawsze mieści się w pasku
				{ heading = i == stepIndex, color = color, maxTextSize = 16 }
			)
			label.LayoutOrder = i
			label.TextWrapped = false
			label.TextScaled = false -- równy rozmiar wszystkich kroków
			label.TextSize = 15
			label.Parent = stepBar
		end

		-- Krok Variant zajmuje cały prawy panel (lista rzadkości + Roll), podsumowanie wraca na innych krokach.
		local variantStep = current == "Variant"
		detailsLayout.Padding = UDim.new(if variantStep then 0.012 else 0.025, 0)
		details.Size = UDim2.fromScale(1, if variantStep then 1 else 0.5)
		summary.Visible = not variantStep

		if not keepOptions then
			for _, child in options:GetChildren() do
				if not child:IsA("UIPadding") then
					child:Destroy()
				end
			end
			local layout = Theme.verticalList(options, GAP)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
			renderers[current]()
		end
		renderSummary()
		paintRig()
		if initialLook == nil and builtLook ~= "" then
			initialLook = builtLook
		end

		local isLast = stepIndex == #list
		nextButton.Text = Theme.spaced(if not isLast then C.Next elseif custom then C.Save else C.Finish)
		Theme.setEnabled(nextButton, stepValid(current))
		backButton.Text = Theme.spaced(if stepIndex == 1 then C.Cancel else C.Back)
	end

	-- Wyjście z kreatora: Customize z niezapisanymi zmianami pyta o odrzucenie; nowa postać zapisuje szkic (MenuController).
	function exitCreator()
		if rolling or sending then
			return
		end
		if custom ~= nil and initialLook ~= nil and builtLook ~= initialLook then
			ConfirmDialog.show(root, {
				title = C.DiscardChanges,
				body = C.DiscardBody,
				confirm = C.Discard,
				cancel = C.KeepEditing,
				danger = true,
				onConfirm = deps.onCancel,
			})
			return
		end
		deps.onCancel()
	end

	local function goBack()
		if rolling then
			return
		end
		deps.setStatus(nil)
		if stepIndex == 1 then
			exitCreator()
		else
			stepIndex -= 1
			refresh()
		end
	end

	local function goNext()
		if rolling then
			return
		end
		local list = steps()
		if not stepValid(list[stepIndex]) then
			return
		end
		deps.setStatus(nil)
		if stepIndex == #list then
			finish()
		else
			stepIndex += 1
			refresh()
		end
	end

	backButton = Theme.button(C.Back, UDim2.fromScale(0.14, 0.055), goBack)
	backButton.Name = "BackStep"
	backButton.Position = UDim2.fromScale(0.03, 0.88)
	backButton.Parent = root

	nextButton = Theme.button(C.Next, UDim2.fromScale(0.16, 0.055), goNext)
	nextButton.Name = "NextStep"
	nextButton.AnchorPoint = Vector2.new(1, 0)
	nextButton.Position = UDim2.fromScale(0.97, 0.88)
	nextButton.Parent = root

	-- Klawisze (Input Action System). Kontekst żyje tak długo jak ekran kreatora.
	local context = Instance.new("InputContext")
	context.Name = "CreatorContext"
	local function action(name: string, keys: { Enum.KeyCode }, onPressed: () -> ())
		local inputAction = Instance.new("InputAction")
		inputAction.Name = name
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = inputAction
		end
		inputAction.Pressed:Connect(function()
			-- Wybrany przycisk (pad / nawigacja) obsługuje Enter sam — bez podwójnego kroku.
			if root.Parent and not sending and GuiService.SelectedObject == nil then
				onPressed()
			end
		end)
		inputAction.Parent = context
	end
	action("RotateLeft", { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, function()
		angle -= ROTATE_STEP
		paintRig()
	end)
	action("RotateRight", { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 }, function()
		angle += ROTATE_STEP
		paintRig()
	end)
	action("Zoom", { Enum.KeyCode.Z, Enum.KeyCode.ButtonY }, function()
		setZoom(if zoom < 0.5 then 1 else 0)
	end)
	action("NextStep", { Enum.KeyCode.Return }, goNext)
	action("PrevStep", { Enum.KeyCode.Tab, Enum.KeyCode.ButtonB }, function()
		if stepIndex > 1 then -- Tab nie zamyka kreatora; do tego jest przycisk Cancel
			goBack()
		end
	end)
	context.Parent = ReplicatedStorage
	-- Ruch pasywny podglądu: tylko ozdoby, na bieżąco z kamerą; kończy się razem z kreatorem.
	local motionLoop = RunService.RenderStepped:Connect(function()
		if rig ~= nil and #motion > 0 then
			PassiveMotion.step(motion, os.clock() - motionStart, true)
		end
	end)
	title.Destroying:Connect(function()
		motionLoop:Disconnect()
		context:Destroy()
	end)

	-- Przywrócenie szkicu nowej postaci (opcje i krok); wariant-szkic zostaje na serwerze i wróci przy kroku Variant.
	if deps.restore ~= nil and not custom then
		for key, value in deps.restore.state do
			(state :: any)[key] = if typeof(value) == "table" then table.clone(value) else value
		end
		stepIndex = math.clamp(deps.restore.step, 1, #steps())
	end
	local exitButton = Theme.button(C.Exit, UDim2.fromScale(0.1, 0.045), function()
		exitCreator()
	end)
	exitButton.Name = "ExitCreator"
	exitButton.Position = UDim2.fromScale(0.03, 0.025)
	exitButton.Parent = root

	refresh()

	return {
		snapshot = function(): Snapshot?
			if custom ~= nil or (state.race == nil and state.name == "") then
				return nil
			end
			local copy: { [string]: any } = {}
			for key, value in state :: any do
				copy[key] = if typeof(value) == "table" then table.clone(value) else value
			end
			return { state = copy, step = stepIndex }
		end,
		-- Po zakupie paczki MenuController podaje nową liczbę spinów.
		setSpins = function(value: number)
			spins = value
			if root.Parent and steps()[stepIndex] == "Variant" then
				refresh()
			end
		end,
	}
end

return CharacterCreator
