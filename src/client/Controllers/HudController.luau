--!strict
-- HUD w grze (CLAUDE.md §2): na dole pasek XP podzielony na segmenty, poziom i punkty umiejętności.
-- Stan czyta z atrybutów gracza, które ustawia serwer (XpService); poza grą (menu) HUD jest ukryty.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Theme = require(script.Parent.Parent.Ui.Theme)

local SEGMENTS = 20
local XP_COLOR = Color3.fromRGB(80, 200, 190) -- turkus bioluminescencji
local EMPTY_COLOR = Color3.fromRGB(30, 30, 38)

local HudController = {}

function HudController.start()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local root = Instance.new("Frame")
	root.Name = "Xp"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.fromScale(0.5, 0.975)
	root.Size = UDim2.fromScale(0.42, 0.075)
	root.Parent = gui

	local points = Theme.label("", UDim2.fromScale(1, 0.4), { color = Theme.Colors.Accent, maxTextSize = 16 })
	points.Name = "Points"
	points.Parent = root

	local row = Instance.new("Frame")
	row.Name = "Bar"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0, 1)
	row.Size = UDim2.fromScale(1, 0.55)
	row.Parent = root

	local level = Theme.label("", UDim2.fromScale(0.21, 1), { heading = true, maxTextSize = 20 })
	level.Name = "Level"
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.Parent = row

	local bar = Instance.new("Frame")
	bar.Name = "Segments"
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.fromScale(0.22, 0.15)
	bar.Size = UDim2.fromScale(0.58, 0.7)
	bar.Parent = row
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder -- domyślnie sortuje po nazwie: Segment10 stałoby przed Segment2
	layout.Padding = UDim.new(0.006, 0)
	layout.Parent = bar
	local segments: { Frame } = {}
	for i = 1, SEGMENTS do
		local segment = Instance.new("Frame")
		segment.Name = `Segment{i}`
		segment.BorderSizePixel = 0
		segment.BackgroundColor3 = EMPTY_COLOR
		segment.Size = UDim2.fromScale((1 - 0.006 * (SEGMENTS - 1)) / SEGMENTS, 1)
		segment.LayoutOrder = i
		segment.Parent = bar
		segments[i] = segment
	end

	local amount = Theme.label("", UDim2.fromScale(0.2, 1), { color = Theme.Colors.Muted, maxTextSize = 16 })
	amount.Name = "Amount"
	amount.AnchorPoint = Vector2.new(1, 0)
	amount.Position = UDim2.fromScale(1, 0)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	amount.Parent = row

	local function refresh()
		local current = player:GetAttribute("Level")
		gui.Enabled = typeof(current) == "number"
		if typeof(current) ~= "number" then
			return
		end
		local xp = player:GetAttribute("Xp") :: number? or 0
		local need = player:GetAttribute("XpToNext") :: number? or 0
		local skillPoints = player:GetAttribute("SkillPoints") :: number? or 0
		local fraction = if need > 0 then math.clamp(xp / need, 0, 1) else 1 -- poziom maksymalny: pełny pasek
		for i, segment in segments do
			segment.BackgroundColor3 = EMPTY_COLOR:Lerp(XP_COLOR, math.clamp(fraction * SEGMENTS - (i - 1), 0, 1))
		end
		level.Text = `{Strings.Hud.LevelShort} {current}` -- krótki zapis mieści się w jednej linii
		amount.Text = if need > 0 then `{xp}/{need}` else ""
		points.Text = if skillPoints > 0 then Theme.spaced(`+{skillPoints} {Strings.Hud.SkillPoints}`) else ""
	end
	for _, name in { "Level", "Xp", "XpToNext", "SkillPoints" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return HudController
