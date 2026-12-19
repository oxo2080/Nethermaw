--!strict
-- Ekwipunek, pasek szybkiego dostępu (klawisze 1–6) i wiadomości na ekranie. Klient tylko pokazuje stan z serwera (InventorySync)
-- i wysyła prośby (InventoryAction: Use, UseHotbar, SetHotbar, Discard, Equip); o skutkach decyduje InventoryService.
-- Ikony przedmiotów: Config/ItemArt.Icons (32×32, Pixelated). Bez ikony w slocie jest skrót nazwy w ramce (grafika zastępcza).
-- Klawisze: I — ekwipunek, 1–6 — użyj slotu paska.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inventory = require(ReplicatedStorage.Shared.Config.Inventory)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local ItemArt = require(ReplicatedStorage.Shared.Config.ItemArt)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Theme = require(script.Parent.Parent.Ui.Theme)

local InventoryController = {}

type Stack = { id: string, count: number, uid: string?, charges: number?, water: string?, durability: number? }
type State = {
	stacks: { Stack },
	hotbar: { number },
	equipped: number,
	weight: number,
	maxWeight: number,
	softWeight: number,
	slots: number,
}

local SLOT = 22 -- jednostki UI (1 jednostka = całkowita skala pikseli jak w HUD)
local GAP = 2
local UNIT_DIVISOR = 480

local player = Players.LocalPlayer

local state: State = {
	stacks = {},
	hotbar = { 0, 0, 0, 0, 0, 0 },
	equipped = 0,
	weight = 0,
	maxWeight = Inventory.MaxWeight,
	softWeight = Inventory.SoftWeight,
	slots = Inventory.Slots,
}
local selected = 0
local panelOpen = false

local function itemName(id: string): string
	return (Strings.Items :: any)[id] or id
end

-- Skrót nazwy do slotu bez ikony: pierwsze litery słów albo dwie pierwsze litery jednego słowa.
local function abbreviation(name: string): string
	local letters = {}
	for word in string.gmatch(name, "%a+") do
		table.insert(letters, string.upper(string.sub(word, 1, 1)))
	end
	if #letters == 1 then
		return string.upper(string.sub(name, 1, 2))
	end
	return table.concat(letters, "", 1, math.min(#letters, 2))
end

local function waterColor(stack: Stack): Color3
	return if stack.water == "Dirty" then Color3.fromRGB(176, 140, 80) else Color3.fromRGB(110, 190, 235)
end

-- Co pokazać jako liczbę w rogu slotu: sztuki, a dla bukłaka łyki.
local function badge(stack: Stack): (string, Color3)
	local item = Items.get(stack.id)
	if item ~= nil and item.charges ~= nil then
		return tostring(stack.charges or 0), waterColor(stack)
	end
	return if stack.count > 1 then tostring(stack.count) else "", Theme.Colors.Text
end

type SlotView = { button: TextButton, icon: ImageLabel, abbr: TextLabel, count: TextLabel, key: TextLabel? }

local function makeSlot(parent: Instance, keyText: string?): SlotView
	local button = Instance.new("TextButton")
	button.Name = "Slot"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.Colors.Panel
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 0
	button.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Border
	stroke.Transparency = 0.45
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local icon = PixelImage.label("")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.78, 0.78)
	icon.Visible = false
	icon.ZIndex = 2
	icon.Parent = button

	local abbr = Theme.label("", UDim2.fromScale(0.8, 0.5), { heading = true, maxTextSize = 20 })
	abbr.Name = "Abbr"
	abbr.AnchorPoint = Vector2.new(0.5, 0.5)
	abbr.Position = UDim2.fromScale(0.5, 0.5)
	abbr.ZIndex = 2
	abbr.Parent = button

	local count = Theme.label("", UDim2.fromScale(0.6, 0.3), { maxTextSize = 14 })
	count.Name = "Count"
	count.AnchorPoint = Vector2.new(1, 1)
	count.Position = UDim2.fromScale(0.96, 0.98)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.ZIndex = 3
	count.Parent = button

	local key: TextLabel? = nil
	if keyText ~= nil then
		local label = Theme.label(keyText, UDim2.fromScale(0.35, 0.3), { color = Theme.Colors.Muted, maxTextSize = 12 })
		label.Name = "Key"
		label.Position = UDim2.fromScale(0.06, 0.02)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.ZIndex = 3
		label.Parent = button
		key = label
	end
	return { button = button, icon = icon, abbr = abbr, count = count, key = key }
end

local function showStack(view: SlotView, stack: Stack?, equipped: boolean)
	if stack == nil then
		view.icon.Visible = false
		view.abbr.Text = ""
		view.count.Text = ""
		Theme.setSelected(view.button, false)
		return
	end
	local iconId = ItemArt.Icons[stack.id]
	view.icon.Visible = iconId ~= nil
	if iconId ~= nil then
		view.icon.Image = iconId
	end
	view.abbr.Visible = iconId == nil
	view.abbr.Text = abbreviation(itemName(stack.id))
	local text, color = badge(stack)
	view.count.Text = text
	view.count.TextColor3 = color
	view.button.BackgroundColor3 = if equipped then Color3.fromRGB(40, 22, 26) else Theme.Colors.Panel
end

function InventoryController.start()
	local actionRemote = Remotes.getFunction(Remotes.Names.InventoryAction)

	local gui = Instance.new("ScreenGui")
	gui.Name = "Inventory"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local layouts: { (number) -> () } = {}
	local function relayout()
		local unit = math.max(1, gui.AbsoluteSize.Y // UNIT_DIVISOR)
		for _, apply in layouts do
			apply(unit)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

	local function send(action: string, a: number?, b: number?)
		task.spawn(function()
			pcall(function()
				actionRemote:InvokeServer(action, a, b)
			end)
		end)
	end

	-- ── Pasek szybkiego dostępu (nad blokiem XP w HUD) ──────────────────────────────
	local bar = Instance.new("Frame")
	bar.Name = "Hotbar"
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Parent = gui
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.SortOrder = Enum.SortOrder.LayoutOrder
	barLayout.Parent = bar
	local hotbarViews: { SlotView } = {}
	for i = 1, Inventory.HotbarSlots do
		local view = makeSlot(bar, tostring(i))
		view.button.LayoutOrder = i
		view.button.Name = `Slot{i}`
		view.button.MouseButton1Click:Connect(function()
			send("UseHotbar", i)
		end)
		hotbarViews[i] = view
	end
	table.insert(layouts, function(unit)
		bar.Size =
			UDim2.fromOffset((Inventory.HotbarSlots * SLOT + (Inventory.HotbarSlots - 1) * GAP) * unit, SLOT * unit)
		bar.Position = UDim2.new(0.5, 0, 0.975, -86 * unit)
		barLayout.Padding = UDim.new(0, GAP * unit)
		for _, view in hotbarViews do
			view.button.Size = UDim2.fromOffset(SLOT * unit, SLOT * unit)
		end
	end)

	-- ── Wiadomości na ekranie ───────────────────────────────────────────────────────
	local notice = Theme.label("", UDim2.fromScale(0.5, 0.035), { color = Theme.Colors.Text, maxTextSize = 18 })
	notice.Name = "Notice"
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.Position = UDim2.fromScale(0.5, 0.115)
	notice.Parent = gui
	local noticeToken = 0
	Remotes.getEvent(Remotes.Events.Notice).OnClientEvent:Connect(function(text: unknown)
		if typeof(text) ~= "string" then
			return
		end
		notice.Text = text
		noticeToken += 1
		local token = noticeToken
		task.delay(Inventory.NoticeSeconds, function()
			if token == noticeToken then
				notice.Text = ""
			end
		end)
	end)

	-- ── Panel ekwipunku ─────────────────────────────────────────────────────────────
	local panel, content = Theme.panel(UDim2.fromOffset(272, 172))
	panel.Name = "InventoryPanel"
	panel.Visible = false
	panel.Parent = gui

	local title = Theme.label(
		Theme.spaced(Strings.Inventory.Title),
		UDim2.fromOffset(100, 14),
		{ heading = true, maxTextSize = 22 }
	)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = content

	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Parent = content
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	local gridViews: { SlotView } = {}
	for i = 1, Inventory.Slots do
		local view = makeSlot(grid, nil)
		view.button.LayoutOrder = i
		view.button.Name = `Cell{i}`
		view.button.MouseButton1Click:Connect(function()
			selected = if selected == i then 0 else i
			InventoryController.refresh()
		end)
		gridViews[i] = view
	end

	local weightLabel = Theme.label("", UDim2.fromOffset(128, 12), { color = Theme.Colors.Muted, maxTextSize = 14 })
	weightLabel.TextXAlignment = Enum.TextXAlignment.Left
	weightLabel.Parent = content
	local slotsLabel = Theme.label("", UDim2.fromOffset(128, 12), { color = Theme.Colors.Muted, maxTextSize = 14 })
	slotsLabel.TextXAlignment = Enum.TextXAlignment.Left
	slotsLabel.Parent = content

	local detail = Instance.new("Frame")
	detail.Name = "Detail"
	detail.BackgroundTransparency = 1
	detail.Parent = content
	local nameLabel = Theme.label("", UDim2.fromOffset(120, 14), { heading = true, maxTextSize = 20 })
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = detail
	local metaLabel = Theme.label("", UDim2.fromOffset(120, 10), { color = Theme.Colors.Muted, maxTextSize = 13 })
	metaLabel.TextXAlignment = Enum.TextXAlignment.Left
	metaLabel.Parent = detail
	local descLabel = Theme.label("", UDim2.fromOffset(120, 34), { maxTextSize = 14 })
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.Parent = detail
	local statLabel = Theme.label("", UDim2.fromOffset(120, 10), { color = Theme.Colors.Muted, maxTextSize = 13 })
	statLabel.TextXAlignment = Enum.TextXAlignment.Left
	statLabel.Parent = detail

	local primary = Theme.button(Strings.Inventory.Use, UDim2.fromOffset(120, 16), function()
		send("Use", selected)
	end)
	primary.Parent = detail
	local discard = Theme.button(Strings.Inventory.DiscardOne, UDim2.fromOffset(120, 14), function()
		send("Discard", selected, 1)
	end, "danger")
	discard.Parent = detail
	-- Napis przycisku skaluje się z wysokością; bez limitu "D R O P  1" wychodziłby poza przycisk.
	local buttonText = {}
	for _, button in { primary, discard } do
		local limit = button:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
		limit.Parent = button
		table.insert(buttonText, limit)
	end
	local assignRow = Instance.new("Frame")
	assignRow.Name = "Assign"
	assignRow.BackgroundTransparency = 1
	assignRow.Parent = detail
	local assignLayout = Instance.new("UIListLayout")
	assignLayout.FillDirection = Enum.FillDirection.Horizontal
	assignLayout.SortOrder = Enum.SortOrder.LayoutOrder
	assignLayout.Parent = assignRow
	local assignButtons: { TextButton } = {}
	for slot = 1, Inventory.HotbarSlots do
		-- Mały kwadrat z numerem (nie Theme.button: ozdobna ramka 9-slice zjada cały tekst przy takim rozmiarze).
		local button = Instance.new("TextButton")
		button.Name = `Assign{slot}`
		button.AutoButtonColor = false
		button.BackgroundColor3 = Theme.Colors.Panel
		button.BackgroundTransparency = 0.25
		button.BorderSizePixel = 0
		button.FontFace = Theme.HeadingFont
		button.Text = tostring(slot)
		button.TextColor3 = Theme.Colors.Text
		button.TextScaled = true
		button.LayoutOrder = slot
		button.Parent = assignRow
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.Colors.Border
		stroke.Transparency = 0.45
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		button.MouseButton1Click:Connect(function()
			if selected == 0 then
				return
			end
			-- Ten sam slot jeszcze raz = wyczyść go.
			local clear = state.hotbar[slot] == selected
			send("SetHotbar", slot, if clear then 0 else selected)
		end)
		assignButtons[slot] = button
	end

	table.insert(layouts, function(unit)
		panel.Size = UDim2.fromOffset(272 * unit, 172 * unit)
		title.Size = UDim2.fromOffset(120 * unit, 14 * unit)
		title.Position = UDim2.fromOffset(8 * unit, 6 * unit)
		grid.Position = UDim2.fromOffset(8 * unit, 24 * unit)
		grid.Size = UDim2.fromOffset(128 * unit, 102 * unit)
		gridLayout.CellSize = UDim2.fromOffset(24 * unit, 24 * unit)
		gridLayout.CellPadding = UDim2.fromOffset(2 * unit, 2 * unit)
		weightLabel.Size = UDim2.fromOffset(128 * unit, 12 * unit)
		weightLabel.Position = UDim2.fromOffset(8 * unit, 132 * unit)
		slotsLabel.Size = UDim2.fromOffset(128 * unit, 12 * unit)
		slotsLabel.Position = UDim2.fromOffset(8 * unit, 146 * unit)
		detail.Position = UDim2.fromOffset(144 * unit, 24 * unit)
		detail.Size = UDim2.fromOffset(120 * unit, 130 * unit)
		nameLabel.Size = UDim2.fromOffset(120 * unit, 14 * unit)
		metaLabel.Size = UDim2.fromOffset(120 * unit, 10 * unit)
		metaLabel.Position = UDim2.fromOffset(0, 15 * unit)
		descLabel.Size = UDim2.fromOffset(120 * unit, 34 * unit)
		descLabel.Position = UDim2.fromOffset(0, 27 * unit)
		statLabel.Size = UDim2.fromOffset(120 * unit, 10 * unit)
		statLabel.Position = UDim2.fromOffset(0, 63 * unit)
		primary.Size = UDim2.fromOffset(120 * unit, 20 * unit)
		primary.Position = UDim2.fromOffset(0, 73 * unit)
		discard.Size = UDim2.fromOffset(120 * unit, 18 * unit)
		discard.Position = UDim2.fromOffset(0, 95 * unit)
		for _, limit in buttonText do
			limit.MaxTextSize = 9 * unit
		end
		assignRow.Size = UDim2.fromOffset(120 * unit, 14 * unit)
		assignRow.Position = UDim2.fromOffset(0, 116 * unit)
		assignLayout.Padding = UDim.new(0, 2 * unit)
		for _, button in assignButtons do
			button.Size = UDim2.fromOffset(18 * unit, 14 * unit)
		end
	end)

	-- ── Odświeżanie widoku ──────────────────────────────────────────────────────────
	local function refresh()
		for i, view in hotbarViews do
			local index = state.hotbar[i] or 0
			showStack(view, if index > 0 then state.stacks[index] else nil, index > 0 and index == state.equipped)
		end
		if not panelOpen then
			return
		end
		for i, view in gridViews do
			view.button.Visible = i <= state.slots
			showStack(view, state.stacks[i], i == state.equipped)
			Theme.setSelected(view.button, i == selected)
		end
		weightLabel.Text = `{Strings.Inventory.Weight} {string.format("%.1f", state.weight)} / {state.maxWeight}`
		weightLabel.TextColor3 = if state.weight > state.softWeight then Theme.Colors.Accent else Theme.Colors.Muted
		slotsLabel.Text = `{Strings.Inventory.Slots} {#state.stacks} / {state.slots}`

		local stack = if selected > 0 then state.stacks[selected] else nil
		local item = if stack ~= nil then Items.get(stack.id) else nil
		if stack == nil or item == nil then
			selected = 0
			nameLabel.Text = ""
			metaLabel.Text = ""
			descLabel.Text = if #state.stacks == 0 then Strings.Inventory.Empty else Strings.Inventory.Select
			statLabel.Text = ""
			primary.Visible = false
			discard.Visible = false
			assignRow.Visible = false
			return
		end
		nameLabel.Text = itemName(stack.id)
		metaLabel.Text = `{(Strings.Inventory.Kinds :: any)[item.kind] or item.kind} · {string.format(
			"%.1f",
			item.weight * stack.count
		)}`
		descLabel.Text = (Strings.ItemDescriptions :: any)[stack.id] or ""
		if item.charges ~= nil then
			statLabel.Text = `{Strings.Inventory.Charges} {stack.charges or 0}/{item.charges} · {if stack.water
					== "Dirty"
				then Strings.Inventory.DirtyWater
				else Strings.Inventory.CleanWater}`
			statLabel.TextColor3 = waterColor(stack)
		elseif stack.durability ~= nil and item.durability ~= nil then
			statLabel.Text = `{Strings.Inventory.Durability} {stack.durability}/{item.durability}`
			statLabel.TextColor3 = Theme.Colors.Muted
		else
			statLabel.Text = if stack.count > 1 then `x{stack.count}` else ""
			statLabel.TextColor3 = Theme.Colors.Muted
		end
		local label: string? = if item.kind == "Food"
			then Strings.Inventory.Eat
			elseif item.kind == "Container" then Strings.Inventory.Drink
			elseif item.kind == "Weapon" then (if selected == state.equipped
				then Strings.Inventory.Unequip
				else Strings.Inventory.Equip)
			else nil
		primary.Visible = label ~= nil
		if label ~= nil then
			primary.Text = Theme.spaced(label)
		end
		discard.Visible = true
		assignRow.Visible = true
		for slot, button in assignButtons do
			Theme.setSelected(button, state.hotbar[slot] == selected)
		end
	end
	InventoryController.refresh = refresh

	local function setPanel(open: boolean)
		panelOpen = open
		panel.Visible = open
		refresh()
	end

	Remotes.getEvent(Remotes.Events.InventorySync).OnClientEvent:Connect(function(data: unknown)
		if typeof(data) ~= "table" then
			return
		end
		local incoming = data :: any
		if typeof(incoming.stacks) == "table" and typeof(incoming.hotbar) == "table" then
			state = incoming :: State
			refresh()
		end
	end)

	-- Widoczne tylko w grze (po wejściu postacią ze slotu serwer ustawia staminę).
	local function refreshVisibility()
		local inGame = player:GetAttribute("MaxStamina") ~= nil and player.Character ~= nil
		gui.Enabled = inGame
		if not inGame and panelOpen then
			setPanel(false)
		end
	end
	player:GetAttributeChangedSignal("MaxStamina"):Connect(refreshVisibility)
	player.CharacterAdded:Connect(refreshVisibility)
	refreshVisibility()
	relayout()

	-- Klawisze (Input Action System).
	local context = Instance.new("InputContext")
	context.Name = "Inventory"
	context.Parent = ReplicatedStorage
	local function bind(name: string, keyCode: Enum.KeyCode, onPressed: () -> ())
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		action.Parent = context
		local binding = Instance.new("InputBinding")
		binding.KeyCode = keyCode
		binding.Parent = action
		action.Pressed:Connect(onPressed)
	end
	bind("ToggleInventory", Enum.KeyCode.I, function()
		if gui.Enabled then
			setPanel(not panelOpen)
		end
	end)
	local numberKeys = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
	}
	for slot, keyCode in numberKeys do
		bind(`Hotbar{slot}`, keyCode, function()
			if gui.Enabled then
				send("UseHotbar", slot)
			end
		end)
	end
	context.Enabled = true
end

InventoryController.refresh = function() end

return InventoryController
