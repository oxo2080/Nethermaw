--!strict
-- HUD w grze (CLAUDE.md §2, grafika V2): HP i stamina po 20 segmentów, Rytm 3, głód i pragnienie po 10, XP 20 segmentów + poziom.
-- Segment to obraz 16×8 (UiV3.Fill) skalowany tylko całkowicie; ostatni, częściowy segment jest przycinany do ułamka.
-- Stan czyta z atrybutów gracza (XpService: Level, Xp, XpToNext, SkillPoints; CombatService: Stamina, MaxStamina, Rhythm)
-- i z Humanoida postaci (HP); poza grą (menu) HUD jest ukryty.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local UiV3 = require(ReplicatedStorage.Shared.Config.UiV3)
local Theme = require(script.Parent.Parent.Ui.Theme)

-- Jednostka układu: całkowita skala pikseli grafiki (1 przy 768 px wysokości, 2 przy 1080, 3 przy 1440).
local UNIT_DIVISOR = 480
local SEGMENT_W, SEGMENT_H = 16, 8
local ICON = 16
local ICON_GAP = 2

local HudController = {}

type Layout = (unit: number) -> ()

local FILLS: { [string]: string } = UiV3.Fill :: any

-- Pasek z `count` segmentów rodzaju `kind` (klucz UiV3.Fill); zwraca ramkę i funkcję ustawiającą wypełnienie 0–1.
local function segmentBar(parent: Instance, count: number, kind: string, layouts: { Layout }): (Frame, (number) -> ())
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder -- domyślnie sortuje po nazwie: Segment10 stałoby przed Segment2
	layout.Parent = bar

	local clips: { Frame } = {}
	local fills: { ImageLabel } = {}
	for i = 1, count do
		local segment = Instance.new("Frame")
		segment.Name = `Segment{i}`
		segment.BackgroundTransparency = 1
		segment.Size = UDim2.fromScale(1 / count, 1)
		segment.LayoutOrder = i
		segment.Parent = bar

		local empty = PixelImage.label(UiV3.Fill.Empty)
		empty.Name = "Empty"
		empty.ScaleType = Enum.ScaleType.Stretch
		empty.Parent = segment

		local clip = Instance.new("Frame")
		clip.Name = "Clip"
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Visible = false
		clip.ZIndex = 2
		clip.Parent = segment
		local fill = PixelImage.label(FILLS[kind])
		fill.Name = "Fill"
		fill.ScaleType = Enum.ScaleType.Stretch
		fill.ZIndex = 2
		fill.Parent = clip
		clips[i] = clip
		fills[i] = fill
	end

	table.insert(layouts, function(unit: number)
		bar.Size = UDim2.fromOffset(count * SEGMENT_W * unit, SEGMENT_H * unit)
	end)
	return bar,
		function(fraction: number)
			fraction = math.clamp(fraction, 0, 1)
			for i = 1, count do
				-- Ułamek ostatniego segmentu zaokrąglamy w górę do pełnej kolumny pikseli: każda niezerowa wartość jest widoczna.
				local part = math.ceil(math.clamp(fraction * count - (i - 1), 0, 1) * SEGMENT_W) / SEGMENT_W
				clips[i].Visible = part > 0
				if part > 0 then
					clips[i].Size = UDim2.fromScale(part, 1)
					fills[i].Size = UDim2.fromScale(1 / part, 1) -- obraz zachowuje pełny rozmiar segmentu, klip go tylko ucina
				end
			end
		end
end

-- Wiersz: ikona 16×16 po lewej i pasek wyśrodkowany w pionie względem ikony.
local function statRow(
	parent: Instance,
	icon: string,
	kind: string,
	count: number,
	layouts: { Layout }
): (Frame, (number) -> ())
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Parent = parent
	local image = Theme.icon(icon)
	image.Parent = row
	local bar, set = segmentBar(row, count, kind, layouts)
	table.insert(layouts, function(unit: number)
		row.Size = UDim2.fromOffset((ICON + ICON_GAP + count * SEGMENT_W) * unit, ICON * unit)
		image.Size = UDim2.fromOffset(ICON * unit, ICON * unit)
		bar.Position = UDim2.fromOffset((ICON + ICON_GAP) * unit, (ICON - SEGMENT_H) * unit // 2)
	end)
	return row, set
end

function HudController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local layouts: { Layout } = {}
	local function relayout()
		local unit = math.max(1, gui.AbsoluteSize.Y // UNIT_DIVISOR)
		for _, apply in layouts do
			apply(unit)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

	-- HP: góra, pośrodku (pod nim znacznik „w walce”)
	local hpRow, setHp = statRow(gui, "HP", "HP", 20, layouts)
	hpRow.Name = "Hp"
	hpRow.AnchorPoint = Vector2.new(0.5, 0)
	hpRow.Position = UDim2.fromScale(0.5, 0.03)

	-- Dół pośrodku: punkty umiejętności, stamina, Rytm, XP z poziomem
	local root = Instance.new("Frame")
	root.Name = "Xp"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.fromScale(0.5, 0.975)
	root.Parent = gui

	local points = Theme.label("", UDim2.fromScale(1, 0), { color = Theme.Colors.Accent, maxTextSize = 16 })
	points.Name = "Points"
	points.Parent = root

	local staminaRow, setStamina = statRow(root, "Stamina", "Stamina", 20, layouts)
	staminaRow.Name = "Stamina"
	local rhythmRow, setRhythm = statRow(root, "Rhythm", "Rhythm", 3, layouts) -- 3 segmenty: Odrzut od 1/3 paska
	rhythmRow.Name = "Rhythm"
	local xpRow, setXp = statRow(root, "XP", "XP", 20, layouts)
	xpRow.Name = "XpBar"

	local level = Theme.label("", UDim2.fromScale(0.3, 0), { heading = true, maxTextSize = 20 })
	level.Name = "Level"
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.Parent = root

	local amount = Theme.label("", UDim2.fromScale(0.5, 0), { color = Theme.Colors.Muted, maxTextSize = 16 })
	amount.Name = "Amount"
	amount.AnchorPoint = Vector2.new(1, 0)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Parent = root

	-- Układ pionowy w jednostkach: punkty 12, stamina 16, Rytm 16, XP 16, poziom i wartość 12 (z odstępami 2).
	table.insert(layouts, function(unit: number)
		local width = (ICON + ICON_GAP + 20 * SEGMENT_W) * unit
		root.Size = UDim2.fromOffset(width, 82 * unit)
		points.Size = UDim2.fromOffset(width, 12 * unit)
		staminaRow.Position = UDim2.fromOffset(0, 14 * unit)
		rhythmRow.Position = UDim2.fromOffset(0, 32 * unit)
		xpRow.Position = UDim2.fromOffset(0, 50 * unit)
		level.Size = UDim2.fromOffset(width * 0.3, 12 * unit)
		level.Position = UDim2.fromOffset((ICON + ICON_GAP) * unit, 68 * unit)
		amount.Size = UDim2.fromOffset(width * 0.5, 12 * unit)
		amount.Position = UDim2.fromOffset(width, 68 * unit)
	end)

	local function refreshXp()
		local current = player:GetAttribute("Level")
		gui.Enabled = typeof(current) == "number"
		if typeof(current) ~= "number" then
			return
		end
		local xp = player:GetAttribute("Xp") :: number? or 0
		local need = player:GetAttribute("XpToNext") :: number? or 0
		local skillPoints = player:GetAttribute("SkillPoints") :: number? or 0
		setXp(if need > 0 then xp / need else 1) -- poziom maksymalny: pełny pasek
		level.Text = `{Strings.Hud.LevelShort} {current}` -- krótki zapis mieści się w jednej linii
		amount.Text = if need > 0 then `{xp}/{need}` else ""
		points.Text = if skillPoints > 0 then Theme.spaced(`+{skillPoints} {Strings.Hud.SkillPoints}`) else ""
	end
	for _, name in { "Level", "Xp", "XpToNext", "SkillPoints" } do
		player:GetAttributeChangedSignal(name):Connect(refreshXp)
	end
	refreshXp()

	local function refreshCombat()
		local stamina = player:GetAttribute("Stamina") :: number? or 0
		local maxStamina = player:GetAttribute("MaxStamina") :: number? or 1
		local rhythm = player:GetAttribute("Rhythm") :: number? or 0
		setStamina(stamina / math.max(maxStamina, 1))
		setRhythm(rhythm / Combat.Rhythm.max)
	end
	for _, name in { "Stamina", "MaxStamina", "Rhythm" } do
		player:GetAttributeChangedSignal(name):Connect(refreshCombat)
	end
	refreshCombat()

	-- Dół po lewej: głód i pragnienie (SurvivalService: Hunger, Thirst, Hungry, Thirsty); status niski = czerwony podpis
	local survival = Instance.new("Frame")
	survival.Name = "Survival"
	survival.BackgroundTransparency = 1
	survival.AnchorPoint = Vector2.new(0, 1)
	survival.Position = UDim2.fromScale(0.02, 0.975)
	survival.Parent = gui
	local CAPTION_W = 44
	table.insert(layouts, function(unit: number)
		survival.Size = UDim2.fromOffset((ICON + ICON_GAP + 10 * SEGMENT_W + 4 + CAPTION_W) * unit, 34 * unit)
	end)
	local function survivalRow(name: string, order: number, caption: string, flag: string)
		local rowFrame, setBar = statRow(survival, name, name, 10, layouts)
		rowFrame.Name = name
		table.insert(layouts, function(unit: number)
			rowFrame.Position = UDim2.fromOffset(0, (order - 1) * 18 * unit)
		end)
		local text =
			Theme.label(Theme.spaced(caption), UDim2.fromScale(0, 0), { color = Theme.Colors.Muted, maxTextSize = 14 })
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextWrapped = false -- rozstrzelony napis ma zmniejszyć czcionkę, a nie zawinąć się do drugiej linii
		text.Parent = survival
		table.insert(layouts, function(unit: number)
			text.Size = UDim2.fromOffset(CAPTION_W * unit, ICON * unit)
			text.Position = UDim2.fromOffset((ICON + ICON_GAP + 10 * SEGMENT_W + 4) * unit, (order - 1) * 18 * unit)
		end)
		local function refresh()
			local value = player:GetAttribute(name) :: number? or 100
			setBar(value / 100)
			local low = player:GetAttribute(flag) == true
			text.TextColor3 = if low then Theme.Colors.Accent else Theme.Colors.Muted
		end
		player:GetAttributeChangedSignal(name):Connect(refresh)
		player:GetAttributeChangedSignal(flag):Connect(refresh)
		refresh()
	end
	survivalRow("Hunger", 1, Strings.Hud.Hunger, "Hungry")
	survivalRow("Thirst", 2, Strings.Hud.Thirst, "Thirsty")

	-- Znacznik walki: widoczny, dopóki CombatTagUntil (czas serwera) jest w przyszłości
	local inCombat = Theme.label(
		Theme.spaced(Strings.Hud.InCombat),
		UDim2.fromScale(0.34, 0.03),
		{ color = Theme.Colors.Accent, maxTextSize = 14 }
	)
	inCombat.Name = "InCombat"
	inCombat.AnchorPoint = Vector2.new(0.5, 0)
	inCombat.Position = UDim2.fromScale(0.5, 0.075)
	inCombat.Visible = false
	inCombat.Parent = gui
	local combatToken = 0
	local function refreshTag()
		local untilTime = player:GetAttribute("CombatTagUntil")
		local remaining = if typeof(untilTime) == "number" then untilTime - Workspace:GetServerTimeNow() else 0
		inCombat.Visible = remaining > 0
		if remaining > 0 then
			combatToken += 1
			local token = combatToken
			task.delay(remaining + 0.05, function()
				if token == combatToken then
					refreshTag()
				end
			end)
		end
	end
	player:GetAttributeChangedSignal("CombatTagUntil"):Connect(refreshTag)
	refreshTag()

	relayout()

	-- HP z Humanoida aktualnej postaci (nowe ciało po odrodzeniu = nowe połączenia).
	local hpConnections: { RBXScriptConnection } = {}
	local function watchHealth(character: Model)
		for _, connection in hpConnections do
			connection:Disconnect()
		end
		table.clear(hpConnections)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid == nil or player.Character ~= character then
			return -- brak Humanoida albo już nowe ciało: stare połączenia by przeciekły
		end
		local function refreshHp()
			setHp(humanoid.Health / math.max(humanoid.MaxHealth, 1))
		end
		table.insert(hpConnections, humanoid.HealthChanged:Connect(refreshHp))
		table.insert(hpConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHp))
		refreshHp()
	end
	player.CharacterAdded:Connect(watchHealth)
	if player.Character ~= nil then
		task.spawn(watchHealth, player.Character)
	end
end

return HudController
