--!strict
-- Ekran wyboru postaci (Modele/Journey): rząd kart slotów u góry, pod nim warsztat — informacje i akcje wybranego slotu oraz
-- duży animowany podgląd postaci, który można obracać (przeciągnięcie, przyciski, Q / E). Układ liczony w pikselach z rozmiaru
-- ekranu: szeroki (komputer), pionowy (telefon) i niski poziomy (telefon na boku). Ekran tylko pokazuje; akcje robi MenuController.
-- Numer slotu na karcie to trwały numer z serwera (SlotSummary.index), nie pozycja karty — po usunięciu postaci nic się nie przenumerowuje.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local UiV3 = require(ReplicatedStorage.Shared.Config.UiV3)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local Theme = require(script.Parent.Theme)
local SlotPortrait = require(script.Parent.SlotPortrait)

type AccountSummary = PlayerDataTypes.AccountSummary
type SlotSummary = PlayerDataTypes.SlotSummary

export type Deps = {
	enter: (slot: SlotSummary) -> (),
	customize: (slot: SlotSummary) -> (),
	delete: (slot: SlotSummary) -> (),
	create: (slotIndex: number) -> (),
	discardDraft: (slotIndex: number) -> (),
	buySlot: () -> (),
	servers: () -> (),
	back: () -> (),
	variantText: (variantId: string?) -> (string, Color3?),
}

export type Handle = {
	setAccount: (summary: AccountSummary, drafts: { [number]: boolean }) -> (),
	selectRelative: (delta: number) -> (),
	activate: () -> (), -- Enter / A: wejście do świata, kreator albo zakup slotu
	rotate: (radians: number) -> (),
	selectedSlot: () -> number?, -- trwały numer wybranego slotu (nil = karta „+”)
}

local Menu = Strings.Menu
local TURN = math.rad(35)
local ROW_HEIGHT = 22
local BUTTON_HEIGHT = 38
local STATUS_ROW = 36 -- miejsce nad dolnym paskiem na komunikat (statusLabel menu)

local SlotsScreen = {}

type Card = { kind: string, slot: SlotSummary?, index: number } -- kind: "filled" | "empty" | "locked"; index = trwały numer slotu

local function freeIndex(summary: AccountSummary): number
	local taken: { [number]: boolean } = {}
	for _, slot in summary.slots do
		taken[slot.index] = true
	end
	for i = 1, AccountConfig.MAX_SLOTS do
		if not taken[i] then
			return i
		end
	end
	return AccountConfig.MAX_SLOTS
end

function SlotsScreen.new(root: Frame, deps: Deps): Handle
	local cards: { Card } = {}
	local drafts: { [number]: boolean } = {}
	local selected = 1 -- pozycja karty w cards
	local selectedKey = "" -- trwała tożsamość wybranej karty: "slot:3" / "empty" / "locked"
	local cardFrames: { Frame } = {}
	local portrait: ViewportFrame? = nil
	local yawTarget = 0
	local zoomed = false

	-- ── Elementy stałe ──────────────────────────────────────────────────────
	local title = Theme.label(Menu.ChooseSlot, UDim2.new(0.6, 0, 0, 40), { heading = true, maxTextSize = 40 })
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = root
	local subtitle = Theme.label(Theme.spaced(Menu.Title), UDim2.new(0.3, 0, 0, 18), {
		color = Theme.Colors.Muted,
		maxTextSize = 13,
	})
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Parent = root
	local rule = Instance.new("Frame")
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = Theme.Colors.Border
	rule.BackgroundTransparency = 0.5
	rule.Parent = root

	local roster = Instance.new("ScrollingFrame")
	roster.Name = "Cards"
	roster.BackgroundTransparency = 1
	roster.BorderSizePixel = 0
	roster.ScrollBarThickness = 4
	roster.ScrollingDirection = Enum.ScrollingDirection.X
	roster.AutomaticCanvasSize = Enum.AutomaticSize.X
	roster.CanvasSize = UDim2.new()
	roster.ClipsDescendants = true
	roster.Parent = root
	local rosterLayout = Instance.new("UIListLayout")
	rosterLayout.FillDirection = Enum.FillDirection.Horizontal
	rosterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rosterLayout.Padding = UDim.new(0, 8)
	rosterLayout.Parent = roster

	local infoPanel, infoContent = Theme.panel(UDim2.fromOffset(300, 300), UDim2.fromOffset(0, 0), Vector2.zero)
	infoPanel.Name = "Info"
	infoPanel.Parent = root
	local info = Instance.new("ScrollingFrame")
	info.Name = "Scroll"
	info.BackgroundTransparency = 1
	info.BorderSizePixel = 0
	info.Size = UDim2.fromScale(1, 1)
	info.ScrollBarThickness = 3
	info.AutomaticCanvasSize = Enum.AutomaticSize.Y
	info.CanvasSize = UDim2.new()
	info.Parent = infoContent
	local infoLayout = Instance.new("UIListLayout")
	infoLayout.SortOrder = Enum.SortOrder.LayoutOrder
	infoLayout.Padding = UDim.new(0, 4)
	infoLayout.Parent = info
	local infoPadding = Instance.new("UIPadding")
	infoPadding.PaddingRight = UDim.new(0, 16) -- miejsce na pasek przewijania
	infoPadding.Parent = info

	local stagePanel, stageContent = Theme.panel(UDim2.fromOffset(300, 300), UDim2.fromOffset(0, 0), Vector2.zero)
	stagePanel.Name = "Stage"
	stagePanel.Parent = root
	local stage = Instance.new("Frame") -- tu trafia podgląd postaci (jedna instancja naraz)
	stage.Name = "View"
	stage.BackgroundTransparency = 1
	stage.Size = UDim2.new(1, 0, 1, -44)
	stage.Active = true
	stage.Parent = stageContent
	local controls = Instance.new("Frame")
	controls.Name = "Controls"
	controls.BackgroundTransparency = 1
	controls.AnchorPoint = Vector2.new(0, 1)
	controls.Position = UDim2.fromScale(0, 1)
	controls.Size = UDim2.new(1, 0, 0, 38)
	controls.Parent = stageContent
	local controlsLayout = Instance.new("UIListLayout")
	controlsLayout.FillDirection = Enum.FillDirection.Horizontal
	controlsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	controlsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	controlsLayout.Padding = UDim.new(0.02, 0)
	controlsLayout.Parent = controls

	local hints = Instance.new("Frame")
	hints.Name = "Hints"
	hints.BackgroundTransparency = 1
	hints.Parent = root
	local hintLayout = Instance.new("UIListLayout")
	hintLayout.FillDirection = Enum.FillDirection.Horizontal
	hintLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hintLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hintLayout.Padding = UDim.new(0, 8)
	hintLayout.Parent = hints
	Theme.keyCap(Menu.PrevKey, 1).Parent = hints
	Theme.keyCap(Menu.NextKey, 2).Parent = hints
	Theme.hint(Menu.SelectHint, 3).Parent = hints
	Theme.keyCap(Menu.EnterKey, 4, 0.08).Parent = hints
	Theme.hint(Menu.ChooseHint, 5).Parent = hints
	Theme.keyCap(Menu.RotateLeftKey, 6).Parent = hints
	Theme.keyCap(Menu.RotateRightKey, 7).Parent = hints
	Theme.hint(Menu.RotateHint, 8).Parent = hints

	local backButton = Theme.button(Menu.Back, UDim2.fromOffset(140, 40), deps.back)
	backButton.AnchorPoint = Vector2.new(1, 1)
	backButton.Parent = root

	-- ── Obrót podglądu ──────────────────────────────────────────────────────
	local function applyView()
		if portrait ~= nil then
			portrait:SetAttribute("Yaw", yawTarget)
			portrait:SetAttribute("Zoom", zoomed)
		end
	end
	local function rotate(radians: number)
		yawTarget += radians
		applyView()
	end
	local function addControl(text: string, order: number, onClick: () -> ()): TextButton
		local button = Theme.button(text, UDim2.fromScale(0.23, 1), onClick)
		button.LayoutOrder = order
		button.Parent = controls
		return button
	end
	addControl(Menu.TurnLeft, 1, function()
		rotate(TURN)
	end)
	addControl(Menu.TurnAround, 2, function()
		rotate(math.pi)
	end)
	addControl(Menu.TurnRight, 3, function()
		rotate(-TURN)
	end)
	local zoomButton: TextButton
	zoomButton = addControl(Menu.FaceView, 4, function()
		zoomed = not zoomed
		zoomButton.Text = Theme.spaced(if zoomed then Menu.BodyView else Menu.FaceView)
		applyView()
	end)
	-- Przeciągnięcie po podglądzie obraca postać (mysz i dotyk).
	local dragging = false
	local lastX = 0
	stage.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			lastX = input.Position.X
		end
	end)
	stage.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			rotate((input.Position.X - lastX) * 0.016)
			lastX = input.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	-- ── Zawartość ───────────────────────────────────────────────────────────
	local function clearInfo()
		for _, child in info:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
	end
	local order = 0
	local function addInfo(child: GuiObject)
		order += 1
		child.LayoutOrder = order
		child.Parent = info
	end
	local function infoLabel(text: string, height: number, heading: boolean?, color: Color3?, size: number?)
		local label =
			Theme.label(text, UDim2.new(1, 0, 0, height), { heading = heading, color = color, maxTextSize = size })
		label.TextXAlignment = Enum.TextXAlignment.Left
		addInfo(label)
	end
	local function infoButton(text: string, onClick: () -> (), variant: string?)
		addInfo(Theme.button(text, UDim2.new(1, 0, 0, BUTTON_HEIGHT), onClick, variant))
	end
	-- Dwa przyciski obok siebie w jednym wierszu (oszczędza wysokość panelu).
	local function infoPair(
		leftText: string,
		onLeft: () -> (),
		rightText: string,
		onRight: () -> (),
		rightVariant: string?
	)
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0.03, 0)
		layout.Parent = row
		local left = Theme.button(leftText, UDim2.fromScale(0.485, 1), onLeft)
		left.LayoutOrder = 1
		left.Parent = row
		local right = Theme.button(rightText, UDim2.fromScale(0.485, 1), onRight, rightVariant)
		right.LayoutOrder = 2
		right.Parent = row
		addInfo(row)
	end

	local function showStage(card: Card)
		if portrait ~= nil then
			portrait:Destroy()
			portrait = nil
		end
		for _, child in stage:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		yawTarget = 0
		zoomed = false
		zoomButton.Text = Theme.spaced(Menu.FaceView)
		if card.kind == "filled" and card.slot ~= nil then
			local view = SlotPortrait.new(card.slot, UDim2.fromScale(1, 1), 2.3)
			view:SetAttribute("Active", true)
			view.Parent = stage
			portrait = view
			applyView()
		else
			local sigil = PixelImage.label(UiV3.Sigil)
			sigil.AnchorPoint = Vector2.new(0.5, 0.5)
			sigil.Position = UDim2.fromScale(0.5, 0.5)
			sigil.Size = UDim2.fromOffset(UiV3.SigilSize * 2, UiV3.SigilSize * 2)
			sigil.ImageTransparency = 0.5
			sigil.Parent = stage
		end
		for _, child in controls:GetChildren() do
			if child:IsA("TextButton") then
				Theme.setEnabled(child, card.kind == "filled")
			end
		end
	end

	local compactInfo = false -- wąski/niski układ: przyciski przed statystykami, żeby Enter world było bez przewijania
	local function showInfo(card: Card)
		clearInfo()
		order = 0
		infoLabel(Theme.spaced(string.format(Menu.SlotLabel, card.index)), 18, false, Theme.Colors.Muted, 13)
		if card.kind == "filled" and card.slot ~= nil then
			local slot = card.slot
			infoLabel(slot.name or "", 36, true, nil, 30)
			local race = slot.race and Strings.Races[slot.race]
			local rows: { { any } } = { { Menu.Race, if race then race.name else Menu.None } }
			if slot.raceLine then
				local lineage = Strings.Lineages[slot.raceLine]
				table.insert(rows, { Menu.Lineage, if lineage then lineage.name else slot.raceLine })
			end
			local variantName, variantColor = deps.variantText(slot.raceVariant)
			local seconds = slot.playTime or 0
			table.insert(rows, { Menu.Variant, variantName, variantColor })
			table.insert(rows, { Menu.Level, tostring(slot.level or 1) })
			table.insert(rows, { Menu.Whistle, Strings.Whistles[slot.whistle or "Ash"] or "" })
			table.insert(rows, { Menu.Deepest, string.format(Menu.LayerValue, slot.deepestLayer or 0) })
			table.insert(rows, { Menu.Played, string.format(Menu.PlayTime, seconds // 3600, (seconds % 3600) // 60) })
			local function addRows()
				for _, row in rows do
					addInfo(Theme.row(row[1], row[2], UDim2.new(1, 0, 0, ROW_HEIGHT), row[3]))
				end
			end
			local function addButtons()
				infoButton(Menu.EnterWorld, function()
					deps.enter(slot)
				end)
				infoPair(Menu.Customize, function()
					deps.customize(slot)
				end, Menu.ServerShort, deps.servers)
				infoButton(Menu.Delete, function()
					deps.delete(slot)
				end, "danger")
			end
			if compactInfo then
				addButtons()
				addRows()
			else
				addRows()
				addButtons()
			end
		elseif card.kind == "empty" then
			local hasDraft = drafts[card.index] == true
			infoLabel(Menu.NewCharacter, 36, true, nil, 30)
			infoLabel(if hasDraft then Menu.DraftHint else Menu.NewHint, 60, false, Theme.Colors.Muted, 16)
			infoButton(if hasDraft then Menu.ContinueDraft else Menu.CreateCharacter, function()
				deps.create(card.index)
			end)
			if hasDraft then
				infoButton(Menu.DiscardDraft, function()
					deps.discardDraft(card.index)
				end, "danger")
			end
			infoButton(Menu.ChangeServer, deps.servers)
		else
			infoLabel(Menu.NewSlot, 36, true, nil, 30)
			infoLabel(Menu.UnlockHint, 60, false, Theme.Colors.Muted, 16)
			infoButton(Menu.UnlockSlot, deps.buySlot)
			infoButton(Menu.ChangeServer, deps.servers)
		end
	end

	local function selectionKey(card: Card): string
		return if card.kind == "filled" then `slot:{card.index}` else card.kind
	end

	local function highlight()
		for i, frame in cardFrames do
			Theme.skin(frame, if i == selected then "Hover" else "Panel")
		end
		local frame = cardFrames[selected]
		if frame ~= nil and frame.Parent ~= nil and roster.AbsoluteSize.X > 0 then
			local left = frame.AbsolutePosition.X - roster.AbsolutePosition.X + roster.CanvasPosition.X
			local right = left + frame.AbsoluteSize.X
			local view = roster.CanvasPosition.X
			if left < view then
				roster.CanvasPosition = Vector2.new(left, 0)
			elseif right > view + roster.AbsoluteSize.X then
				roster.CanvasPosition = Vector2.new(right - roster.AbsoluteSize.X, 0)
			end
		end
	end

	local function selectCard(index: number)
		if #cards == 0 then
			return
		end
		selected = math.clamp(index, 1, #cards)
		local card = cards[selected]
		selectedKey = selectionKey(card)
		highlight()
		showStage(card)
		showInfo(card)
	end

	local function buildCard(card: Card, position: number): Frame
		local frame = Instance.new("Frame")
		frame.Name = `Card{position}`
		frame.Size = UDim2.fromOffset(180, 100)
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.LayoutOrder = position
		Theme.skin(frame, "Panel")
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Activated:Connect(function()
			selectCard(position)
		end)
		hit.Parent = frame

		local slotLabel = Theme.label(
			Theme.spaced(string.format(Menu.SlotLabel, card.index)),
			UDim2.fromScale(0.6, 0.18),
			{ color = Theme.Colors.Muted, maxTextSize = 11 }
		)
		slotLabel.TextXAlignment = Enum.TextXAlignment.Left
		slotLabel.Position = UDim2.fromScale(0.06, 0.06)
		slotLabel.ZIndex = 3
		slotLabel.Parent = frame

		if card.kind == "filled" and card.slot ~= nil then
			local snapshot = SlotPortrait.new(card.slot, UDim2.fromScale(0.36, 0.74), 2.1) -- migawka: bez Active nie animuje
			snapshot.Position = UDim2.fromScale(0.04, 0.24)
			snapshot.Parent = frame
			local name =
				Theme.label(card.slot.name or "", UDim2.fromScale(0.52, 0.3), { heading = true, maxTextSize = 18 })
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Position = UDim2.fromScale(0.42, 0.3)
			name.Parent = frame
			local lineage = card.slot.raceLine and Strings.Lineages[card.slot.raceLine]
			local sub = Theme.label(
				string.format("%s · %d", if lineage then lineage.name else "", card.slot.level or 1),
				UDim2.fromScale(0.52, 0.2),
				{ color = Theme.Colors.Muted, maxTextSize = 13 }
			)
			sub.TextXAlignment = Enum.TextXAlignment.Left
			sub.Position = UDim2.fromScale(0.42, 0.62)
			sub.Parent = frame
		else
			local plus = Theme.label(
				"+ " .. (if card.kind == "empty" then Menu.NewCharacter else Menu.NewSlot),
				UDim2.fromScale(0.9, 0.3),
				{
					heading = true,
					maxTextSize = 17,
					color = if card.kind == "empty" then Theme.Colors.Text else Theme.Colors.Muted,
				}
			)
			plus.AnchorPoint = Vector2.new(0.5, 0.5)
			plus.Position = UDim2.fromScale(0.5, 0.55)
			plus.Parent = frame
			if card.kind == "empty" and drafts[card.index] then
				local tag = Theme.label(
					Theme.spaced(Menu.DraftTag),
					UDim2.fromScale(0.5, 0.16),
					{ color = Theme.Colors.Accent, maxTextSize = 11 }
				)
				tag.AnchorPoint = Vector2.new(0.5, 0)
				tag.Position = UDim2.fromScale(0.5, 0.78)
				tag.Parent = frame
			end
		end
		return frame
	end

	local function sizeCards()
		local cardHeight = roster.AbsoluteSize.Y - (if roster.AbsoluteSize.Y > 0 then 8 else 0)
		local cardWidth = math.clamp(root.AbsoluteSize.X * 0.2, 170, 250)
		for _, frame in cardFrames do
			frame.Size = UDim2.fromOffset(cardWidth, math.max(cardHeight, 60))
		end
	end

	local function rebuildCards()
		for _, child in roster:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		cardFrames = {}
		for position, card in cards do
			local frame = buildCard(card, position)
			frame.Parent = roster
			cardFrames[position] = frame
		end
		sizeCards()
	end

	-- ── Układ w pikselach ───────────────────────────────────────────────────
	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local W, H = size.X, size.Y
		local wide = W / H >= 1.25 and W >= 700
		local short = H < 520
		local margin = math.max(12, W * 0.04)
		local bottomBar = 52 -- przycisk Back i podpowiedzi klawiszy
		local gap = 10

		local headerBottom: number
		if short then
			title.Visible = false
			subtitle.Visible = false
			rule.Visible = false
			headerBottom = 8
		else
			title.Visible = true
			local titleH = if wide then math.clamp(H * 0.06, 36, 52) else 34
			title.Size = UDim2.fromOffset(W - margin * 2, titleH)
			title.Position = UDim2.fromOffset(margin, if wide then H * 0.06 else 14)
			subtitle.Visible = wide
			rule.Visible = wide
			subtitle.Position = UDim2.fromOffset(margin, title.Position.Y.Offset + titleH + 2)
			rule.Position = UDim2.fromOffset(margin, subtitle.Position.Y.Offset + 24)
			rule.Size = UDim2.fromOffset(math.min(W * 0.42, 520), 1)
			headerBottom = title.Position.Y.Offset + titleH + (if wide then 34 else 8)
		end

		local rosterH = if short then 70 elseif wide then math.clamp(H * 0.17, 84, 130) else 92
		roster.Position = UDim2.fromOffset(margin, headerBottom)
		roster.Size = UDim2.fromOffset(W - margin * 2, rosterH + 8)
		sizeCards()

		local top = headerBottom + rosterH + 8 + gap
		local bottom = H - bottomBar - STATUS_ROW - gap
		local width = W - margin * 2
		if wide or short and W > H then
			local infoW = math.floor(width * 0.42)
			infoPanel.Position = UDim2.fromOffset(margin, top)
			infoPanel.Size = UDim2.fromOffset(infoW, bottom - top)
			stagePanel.Position = UDim2.fromOffset(margin + infoW + gap, top)
			stagePanel.Size = UDim2.fromOffset(width - infoW - gap, bottom - top)
		else
			local stageH = math.floor((bottom - top) * 0.46)
			stagePanel.Position = UDim2.fromOffset(margin, top)
			stagePanel.Size = UDim2.fromOffset(width, stageH)
			infoPanel.Position = UDim2.fromOffset(margin, top + stageH + gap)
			infoPanel.Size = UDim2.fromOffset(width, bottom - top - stageH - gap)
		end
		hints.Visible = wide
		local compact = not wide or short
		if compactInfo ~= compact then
			compactInfo = compact
			if cards[selected] ~= nil then
				showInfo(cards[selected])
			end
		end
		hints.Position = UDim2.fromOffset(margin, H - bottomBar + 8)
		hints.Size = UDim2.fromOffset(math.min(W * 0.55, 700), 28)
		backButton.Position = UDim2.fromOffset(W - margin, H - 10)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- ── Uchwyt ──────────────────────────────────────────────────────────────
	local handle: Handle
	handle = {
		setAccount = function(summary: AccountSummary, draftSet: { [number]: boolean })
			drafts = draftSet
			cards = {}
			for _, slot in summary.slots do
				table.insert(cards, { kind = "filled", slot = slot, index = slot.index })
			end
			if #summary.slots < AccountConfig.MAX_SLOTS then
				local free = freeIndex(summary)
				table.insert(
					cards,
					{ kind = if #summary.slots < summary.slotsUnlocked then "empty" else "locked", index = free }
				)
			end
			rebuildCards()
			-- Zachowaj wybór po trwałym numerze; po usunięciu wybierz pierwszą zajętą kartę (bez przenumerowania).
			local keep = 1
			local found = false
			for position, card in cards do
				if selectionKey(card) == selectedKey then
					keep = position
					found = true
					break
				end
			end
			if not found then
				for position, card in cards do
					if card.kind == "filled" then
						keep = position
						break
					end
				end
			end
			selectCard(keep)
		end,
		selectRelative = function(delta: number)
			if #cards > 0 then
				selectCard((selected - 1 + delta) % #cards + 1)
			end
		end,
		activate = function()
			local card = cards[selected]
			if card == nil then
				return
			end
			if card.kind == "filled" and card.slot ~= nil then
				deps.enter(card.slot)
			elseif card.kind == "empty" then
				deps.create(card.index)
			else
				deps.buySlot()
			end
		end,
		rotate = rotate,
		selectedSlot = function(): number?
			local card = cards[selected]
			return if card ~= nil and card.kind == "filled" then card.index else nil
		end,
	}
	return handle
end

return SlotsScreen
