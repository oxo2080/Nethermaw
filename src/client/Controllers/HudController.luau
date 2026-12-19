--!strict
-- HUD w grze (CLAUDE.md §2): HP u góry pośrodku, na dole stamina, Rytm i pasek XP — wszystkie paski podzielone na segmenty.
-- Stan czyta z atrybutów gracza (XpService: Level, Xp, XpToNext, SkillPoints; CombatService: Stamina, MaxStamina, Rhythm)
-- i z Humanoida postaci (HP); poza grą (menu) HUD jest ukryty.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Theme = require(script.Parent.Parent.Ui.Theme)

local EMPTY_COLOR = Color3.fromRGB(30, 30, 38)
local XP_COLOR = Color3.fromRGB(80, 200, 190) -- turkus bioluminescencji
local HP_COLOR = Theme.Colors.Accent
local STAMINA_COLOR = Color3.fromRGB(215, 190, 90)
local RHYTHM_COLOR = Color3.fromRGB(170, 120, 230)

local HudController = {}

-- Pasek z `count` segmentów; zwraca funkcję ustawiającą wypełnienie 0–1 (ostatni segment wypełnia się płynnie).
local function segmentBar(parent: Instance, count: number, color: Color3): (Frame, (fraction: number) -> ())
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.Parent = parent
	local gap = 0.006
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder -- domyślnie sortuje po nazwie: Segment10 stałoby przed Segment2
	layout.Padding = UDim.new(gap, 0)
	layout.Parent = bar
	local segments: { Frame } = {}
	for i = 1, count do
		local segment = Instance.new("Frame")
		segment.Name = `Segment{i}`
		segment.BorderSizePixel = 0
		segment.BackgroundColor3 = EMPTY_COLOR
		segment.Size = UDim2.fromScale((1 - gap * (count - 1)) / count, 1)
		segment.LayoutOrder = i
		segment.Parent = bar
		segments[i] = segment
	end
	return bar,
		function(fraction: number)
			fraction = math.clamp(fraction, 0, 1)
			for i, segment in segments do
				segment.BackgroundColor3 = EMPTY_COLOR:Lerp(color, math.clamp(fraction * count - (i - 1), 0, 1))
			end
		end
end

function HudController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- HP: góra, pośrodku
	local hpRoot = Instance.new("Frame")
	hpRoot.Name = "Hp"
	hpRoot.BackgroundTransparency = 1
	hpRoot.AnchorPoint = Vector2.new(0.5, 0)
	hpRoot.Position = UDim2.fromScale(0.5, 0.03)
	hpRoot.Size = UDim2.fromScale(0.34, 0.03)
	hpRoot.Parent = gui
	local hpBar, setHp = segmentBar(hpRoot, 20, HP_COLOR)
	hpBar.Size = UDim2.fromScale(1, 1)

	-- Dół: punkty umiejętności, stamina, Rytm, XP
	local root = Instance.new("Frame")
	root.Name = "Xp"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.fromScale(0.5, 0.975)
	root.Size = UDim2.fromScale(0.42, 0.115)
	root.Parent = gui

	local points = Theme.label("", UDim2.fromScale(1, 0.26), { color = Theme.Colors.Accent, maxTextSize = 16 })
	points.Name = "Points"
	points.Parent = root

	local staminaBar, setStamina = segmentBar(root, 20, STAMINA_COLOR)
	staminaBar.Name = "Stamina"
	staminaBar.Position = UDim2.fromScale(0.22, 0.3)
	staminaBar.Size = UDim2.fromScale(0.58, 0.14)

	local rhythmBar, setRhythm = segmentBar(root, 3, RHYTHM_COLOR) -- 3 segmenty: Odrzut od 1/3 paska
	rhythmBar.Name = "Rhythm"
	rhythmBar.Position = UDim2.fromScale(0.22, 0.47)
	rhythmBar.Size = UDim2.fromScale(0.58, 0.06)

	local row = Instance.new("Frame")
	row.Name = "Bar"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0, 1)
	row.Size = UDim2.fromScale(1, 0.4)
	row.Parent = root

	local level = Theme.label("", UDim2.fromScale(0.21, 1), { heading = true, maxTextSize = 20 })
	level.Name = "Level"
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.Parent = row

	local xpBar, setXp = segmentBar(row, 20, XP_COLOR)
	xpBar.Name = "Segments"
	xpBar.Position = UDim2.fromScale(0.22, 0.15)
	xpBar.Size = UDim2.fromScale(0.58, 0.7)

	local amount = Theme.label("", UDim2.fromScale(0.2, 1), { color = Theme.Colors.Muted, maxTextSize = 16 })
	amount.Name = "Amount"
	amount.AnchorPoint = Vector2.new(1, 0)
	amount.Position = UDim2.fromScale(1, 0)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Parent = row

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

	-- HP z Humanoida aktualnej postaci (nowe ciało po odrodzeniu = nowe połączenia).
	local hpConnections: { RBXScriptConnection } = {}
	local function watchHealth(character: Model)
		for _, connection in hpConnections do
			connection:Disconnect()
		end
		table.clear(hpConnections)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid == nil then
			return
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
