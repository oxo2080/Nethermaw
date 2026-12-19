--!strict
-- Menu główne i wybór slotu (04_Rzemioslo_i_Postac.md §0). Tylko wyświetla i prosi serwer — nic tu nie decyduje.
-- Ekrany: title → slots (rząd kart po 4, A/D wybór, Enter) → creator | delete | code | reveal.
-- Po „Load” menu znika i postać pojawia się w świecie.

local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Products = require(ReplicatedStorage.Shared.Config.Products)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local UiV3 = require(ReplicatedStorage.Shared.Config.UiV3)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local Theme = require(script.Parent.Parent.Ui.Theme)
local CharacterCreator = require(script.Parent.Parent.Ui.CharacterCreator)

type AccountSummary = PlayerDataTypes.AccountSummary
type ActionResult = PlayerDataTypes.ActionResult
type SlotSummary = PlayerDataTypes.SlotSummary
type Card = { kind: string, slot: SlotSummary? } -- kind: "filled" | "empty" | "locked"

local Menu = Strings.Menu
local Names = Remotes.Names

local CARDS_PER_PAGE = 4
local SELECT_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HIDDEN_CORE_GUI = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Chat,
}
-- shortcut: kamera menu patrzy na środek mapy; gdy powstanie Krawędź, ustawić ujęcie na rozpadlinę.
local MENU_CAMERA = CFrame.lookAt(Vector3.new(0, 60, 90), Vector3.zero)

local player = Players.LocalPlayer

local MenuController = {}

local gui: ScreenGui
local blur: BlurEffect
local backdrop: Frame
local inputContext: InputContext
local screens: { [string]: GuiObject } = {}
local statusLabel: TextLabel
local cardRow: Frame
local pageLabel: TextLabel
local codeBox: TextBox
local deleteBox: TextBox
local deleteHint: TextLabel
local actionsTitle: TextLabel
local actionsSlot: SlotSummary? = nil

local busy = false
local currentScreen = "title"
local codeReturnScreen = "title"
local pendingSlot = 0
local account: AccountSummary? = nil
local creatorHandle: CharacterCreator.Handle? = nil -- otwarty kreator (do odświeżenia spinów po zakupie)
local spinShop = false -- czy wolno sprzedawać spiny (PolicyService; serwer sprawdza jeszcze raz)
local cards: { Card } = {}
local selected = 1

local function setCoreGui(enabled: boolean)
	for _, kind in HIDDEN_CORE_GUI do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(kind, enabled)
		end)
	end
end

local function setStatus(text: string?, isError: boolean?)
	statusLabel.Text = text or ""
	statusLabel.TextColor3 = if isError then Theme.Colors.Accent else Theme.Colors.Success
end

local function show(name: string)
	currentScreen = name
	for screenName, screen in screens do
		screen.Visible = screenName == name
	end
	-- Na ekranie tytułowym grafika tła jest nieprzyciemniona (lewa strona jest ciemna na logo), na pozostałych przyciemniona pod tekst.
	backdrop.BackgroundTransparency = if name == "title" then 1 else 0.4
end

-- Wywołanie serwera. Blokuje kolejne kliknięcia, dopóki nie wróci odpowiedź.
local function invoke(remoteName: string, ...: any): (boolean, any)
	if busy then
		return false, nil
	end
	busy = true
	local args = table.pack(...)
	local ok, result = pcall(function()
		return Remotes.getFunction(remoteName):InvokeServer(table.unpack(args, 1, args.n))
	end)
	busy = false
	return ok, result
end

local function request(remoteName: string, ...: any): ActionResult
	local ok, result = invoke(remoteName, ...)
	if not ok or typeof(result) ~= "table" then
		return { ok = false, message = if ok then Strings.Errors.TryAgain else nil }
	end
	return result
end

local function closeMenu()
	gui:Destroy()
	blur:Destroy()
	inputContext:Destroy()
	setCoreGui(true)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function line(text: string, height: number, order: number, color: Color3?, heading: boolean?): TextLabel
	local label = Theme.label(text, UDim2.fromScale(1, height), { color = color, heading = heading })
	label.LayoutOrder = order
	return label
end

local function add(child: GuiObject, parent: Instance, order: number)
	child.LayoutOrder = order
	child.Parent = parent
end

local function onLoad(index: number)
	setStatus(Menu.Loading)
	local result = request(Names.PlaySlot, index)
	if result.ok then
		closeMenu()
	elseif result.message then
		setStatus(result.message, true)
	end
end

local function openDelete(slot: SlotSummary)
	pendingSlot = slot.index
	deleteHint.Text = string.format(Menu.DeleteHint, slot.name or "")
	deleteBox.Text = ""
	setStatus(nil)
	show("delete")
end

local function openCode()
	codeReturnScreen = currentScreen
	codeBox.Text = ""
	setStatus(nil)
	show("code")
end

local function buySlot()
	if Products.ExtraSlot ~= 0 then
		MarketplaceService:PromptProductPurchase(player, Products.ExtraSlot)
	end
end

local function variantText(variantId: string?): (string, Color3?)
	if variantId == nil then
		return Menu.None, nil
	end
	local variant = Races.findVariant(variantId)
	local strings = Strings.Variants[variantId]
	return if strings then strings.name else variantId, if variant then Theme.RarityColors[variant.rarity] else nil
end

local openCreator: () -> ()
local openActions: (slot: SlotSummary) -> ()

-- ── Karty slotów ───────────────────────────────────────────────────────────

local function fillFilled(inner: Frame, slot: SlotSummary)
	Theme.verticalList(inner, 0.018)
	add(line(slot.name or "", 0.09, 1, Theme.Colors.Text, true), inner, 1)
	local race = slot.race and Strings.Races[slot.race]
	local rows: { { any } } = { { Menu.Race, if race then race.name else Menu.None } }
	if slot.raceLine then
		local lineage = Strings.Lineages[slot.raceLine]
		table.insert(rows, { Menu.Lineage, if lineage then lineage.name else slot.raceLine })
	end
	local variantName, variantColor = variantText(slot.raceVariant)
	local seconds = slot.playTime or 0
	table.insert(rows, { Menu.Variant, variantName, variantColor })
	table.insert(rows, { Menu.Level, tostring(slot.level or 1) })
	table.insert(rows, { Menu.Whistle, Strings.Whistles[slot.whistle or "Ash"] or "" })
	table.insert(rows, { Menu.Deepest, string.format(Menu.LayerValue, slot.deepestLayer or 0) })
	table.insert(rows, { Menu.Played, string.format(Menu.PlayTime, seconds // 3600, (seconds % 3600) // 60) })
	for i, row in rows do
		add(Theme.row(row[1], row[2], UDim2.fromScale(1, 0.06), row[3]), inner, i + 1)
	end
end

local function fillCentered(inner: Frame, plusColor: Color3, title: string, subtitle: string, plain: boolean?)
	local list = Theme.verticalList(inner, 0.02)
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	add(Theme.label("+", UDim2.fromScale(1, 0.12), { heading = true, maxTextSize = 64, color = plusColor }), inner, 1)
	add(line(title, 0.06, 2, Theme.Colors.Text, true), inner, 2)
	add(line(if plain then subtitle else Theme.spaced(subtitle), 0.05, 3, Theme.Colors.Muted), inner, 3)
end

local choose: (index: number) -> ()
local selectCard: (index: number) -> ()

local function buildCard(card: Card, index: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = `Card{index}`
	frame.Size = UDim2.fromScale(0.23, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.LayoutOrder = index
	Theme.skin(frame, "Panel") -- skórka V2 (9-slice); zaznaczona karta dostaje jaśniejszą ramkę
	local scale = Instance.new("UIScale")
	scale.Parent = frame

	-- Cała karta jest klikalna (pod zawartością): najechanie wybiera, kliknięcie = Enter.
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.MouseEnter:Connect(function()
		selectCard(index)
	end)
	hit.Activated:Connect(function()
		choose(index)
	end)
	hit.Parent = frame

	local slotLabel = Theme.label(
		Theme.spaced(string.format(Menu.SlotLabel, index)),
		UDim2.fromScale(0.5, 0.03),
		{ color = Theme.Colors.Muted, maxTextSize = 12 }
	)
	slotLabel.TextXAlignment = Enum.TextXAlignment.Left
	slotLabel.Position = UDim2.fromScale(0.06, 0.025)
	slotLabel.Parent = frame

	local inner = Theme.dashedFrame(frame)
	if card.kind == "filled" and card.slot then
		fillFilled(inner, card.slot)
	elseif card.kind == "empty" then
		fillCentered(inner, Theme.Colors.Text, Menu.NewCharacter, Menu.Empty)
	else
		-- Brak wolnego slotu: kliknięcie plusa otwiera okno zakupu Robloxa (Developer Product).
		fillCentered(inner, Theme.Colors.Muted, Menu.NewSlot, Menu.UnlockSlot)
	end
	return frame
end

local function renderSlots()
	for _, child in cardRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local page = (selected - 1) // CARDS_PER_PAGE
	local pages = math.max(1, math.ceil(#cards / CARDS_PER_PAGE))
	for i = page * CARDS_PER_PAGE + 1, math.min(#cards, (page + 1) * CARDS_PER_PAGE) do
		buildCard(cards[i], i).Parent = cardRow
	end
	pageLabel.Text = if pages > 1 then string.format(Menu.PageValue, page + 1, pages) else ""
	selectCard(selected)
end

-- Podświetla wybraną kartę; przejście na inną stronę przebudowuje rząd.
selectCard = function(index: number)
	if #cards == 0 then
		return
	end
	index = math.clamp(index, 1, #cards)
	local pageChanged = (index - 1) // CARDS_PER_PAGE ~= (selected - 1) // CARDS_PER_PAGE
	selected = index
	if pageChanged then
		renderSlots()
		return
	end
	for _, child in cardRow:GetChildren() do
		if child:IsA("Frame") then
			local isSelected = child.Name == `Card{selected}`
			Theme.skin(child, if isSelected then "Hover" else "Panel")
			local scale = child:FindFirstChildOfClass("UIScale")
			if scale then
				TweenService:Create(scale, SELECT_INFO, { Scale = if isSelected then 1.03 else 1 }):Play()
			end
		end
	end
end

choose = function(index: number)
	local card = cards[index]
	if card == nil then
		return
	end
	if card.kind == "filled" and card.slot then
		openActions(card.slot)
	elseif card.kind == "empty" then
		openCreator()
	else
		buySlot()
	end
end

-- Karty: postacie, potem jeden plusik (jeśli < 6 postaci): wolny slot → kreator, brak → zakup slotu.
local function setAccount(summary: AccountSummary?)
	if summary == nil then
		return
	end
	account = summary
	cards = {}
	for _, slot in summary.slots do
		table.insert(cards, { kind = "filled", slot = slot })
	end
	if #summary.slots < AccountConfig.MAX_SLOTS then
		table.insert(cards, { kind = if #summary.slots < summary.slotsUnlocked then "empty" else "locked" })
	end
	selected = math.clamp(selected, 1, math.max(1, #cards))
	renderSlots()
end

local function openSlots()
	setStatus(Menu.Loading)
	show("slots")
	local ok, summary = invoke(Names.GetAccount)
	if ok and typeof(summary) == "table" then
		setAccount(summary)
		setStatus(nil)
	elseif ok then
		setStatus(Strings.Errors.TryAgain, true)
	end
end

-- Wynik akcji: odśwież sloty i wróć do listy, albo pokaż błąd.
local function handleResult(result: ActionResult, backTo: string)
	setAccount(result.account)
	if result.ok then
		show(backTo)
		setStatus(result.message)
	elseif result.message then
		setStatus(result.message, true)
	end
end

local function buySpins(packIndex: number)
	local result = request(Names.BuySpins, packIndex)
	if not result.ok then
		setStatus(result.message or Strings.Errors.TryAgain, true)
	end
end

local function draftVariant(race: string, reroll: boolean): ActionResult
	local result = request(Names.DraftVariant, race, reroll)
	if result.account then
		setAccount(result.account) -- aktualna liczba spinów (potrzebna przy zakupie paczki)
	end
	return result
end

openCreator = function()
	setStatus(nil)
	show("creator")
	creatorHandle = CharacterCreator.open(screens.creator :: Frame, {
		buySpins = buySpins,
		spinShop = spinShop,
		create = function(choices: { [string]: any }): ActionResult
			return request(Names.CreateCharacter, choices)
		end,
		draftVariant = draftVariant,
		spins = if account then account.variantSpins else 0,
		setStatus = setStatus,
		onCreated = function(result: ActionResult)
			-- Wariant gracz widział już w kreatorze — od razu wracamy do kart.
			setAccount(result.account)
			show("slots")
			setStatus(result.message)
		end,
		onCancel = function()
			setStatus(nil)
			show("slots")
		end,
	})
end

-- Customize: ten sam kreator, ale tylko wygląd i ponowne losowanie wariantu za spin.
local function openCustomize(slot: SlotSummary)
	setStatus(nil)
	show("creator")
	creatorHandle = CharacterCreator.open(screens.creator :: Frame, {
		buySpins = buySpins,
		spinShop = spinShop,
		create = function(_choices: { [string]: any }): ActionResult
			return { ok = false }
		end,
		draftVariant = draftVariant,
		spins = if account then account.variantSpins else 0,
		setStatus = setStatus,
		onCreated = function(result: ActionResult)
			setAccount(result.account)
			show("slots")
			setStatus(result.message)
		end,
		onCancel = function()
			-- Spin mógł zostać zużyty przed anulowaniem — odśwież karty.
			openSlots()
		end,
		customize = {
			slot = slot,
			save = function(appearance: { [string]: any }): ActionResult
				return request(Names.UpdateAppearance, slot.index, appearance)
			end,
			reroll = function(): ActionResult
				local result = request(Names.RerollVariant, slot.index)
				if result.account then
					setAccount(result.account)
				end
				return result
			end,
		},
	})
end

-- Kliknięcie zajętego slotu: Select (graj) albo Customize (zmień wygląd / przelosuj wariant), ewentualnie Delete.
openActions = function(slot: SlotSummary)
	actionsSlot = slot
	actionsTitle.Text = Theme.spaced(slot.name or "")
	setStatus(nil)
	show("actions")
end

-- Po zakupie slotu serwer potrzebuje chwili (zapis) — odpytujemy konto kilka razy.
-- Po zakupie (slot albo paczka spinów) serwer potrzebuje chwili na zapis — pytamy, aż konto się zmieni.
local function onPurchaseFinished(userId: number, _productId: number, purchased: boolean)
	if userId ~= player.UserId or not purchased then
		return
	end
	local slotsBefore = if account then account.slotsUnlocked else 0
	local spinsBefore = if account then account.variantSpins else 0
	for _ = 1, 10 do
		task.wait(1)
		local ok, summary = invoke(Names.GetAccount)
		if
			ok
			and typeof(summary) == "table"
			and (summary.slotsUnlocked > slotsBefore or summary.variantSpins > spinsBefore)
		then
			setAccount(summary)
			if creatorHandle and currentScreen == "creator" then
				creatorHandle.setSpins(summary.variantSpins)
			end
			return
		end
	end
end

-- ── Budowa ekranów ─────────────────────────────────────────────────────────

local function dialog(name: string, title: string, titleColor: Color3?): Frame
	local panel, content = Theme.panel(UDim2.fromScale(0.36, 0.42))
	panel.Name = name
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.4
	aspect.Parent = panel
	Theme.verticalList(content, 0.05)
	add(line(Theme.spaced(title), 0.14, 1, titleColor, true), content, 1)
	panel.Parent = gui
	screens[name] = panel
	return content
end

local function buildTitle()
	local root = Instance.new("Frame")
	root.Name = "Title"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1

	-- Ciemna podkładka pod kolumnę: na wąskim ekranie (telefon) przyciski leżą pod logo na przyciemnionym tle, na szerokim jest niewidoczna.
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0)
	shade.Parent = root

	-- Logo to malowana grafika (gładkie skalowanie, bez PixelImage); gdy się nie wczyta, zostaje napis z Strings.Menu.Title.
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.Image = UiV3.Brand.Logo
	logo.BackgroundTransparency = 1
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Parent = root
	local fallback =
		Theme.label(Theme.spaced(Menu.Title), UDim2.fromScale(0.3, 0.1), { heading = true, maxTextSize = 56 })
	fallback.Name = "LogoFallback"
	fallback.AnchorPoint = Vector2.new(0.5, 0)
	fallback.TextWrapped = false
	fallback.Visible = false
	fallback.Parent = root

	local tagline =
		Theme.label(Menu.Tagline, UDim2.fromScale(0.3, 0.04), { color = Theme.Colors.Muted, maxTextSize = 20 })
	tagline.Name = "Tagline"
	tagline.AnchorPoint = Vector2.new(0.5, 0)
	tagline.Parent = root

	local buttons: { TextButton } = {}
	local function addButton(text: string, onClick: () -> ()): TextButton
		local button = Theme.button(text, UDim2.fromOffset(300, 48), onClick)
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Parent = root
		table.insert(buttons, button)
		return button
	end
	addButton(Menu.Play, openSlots)
	addButton(Menu.RedeemCode, openCode)
	Theme.setEnabled(addButton(Menu.Settings, function() end), false)

	local sigil = PixelImage.label(UiV3.Sigil)
	sigil.Name = "Sigil"
	sigil.AnchorPoint = Vector2.new(0.5, 0)
	sigil.Parent = root

	-- Układ w pikselach z rozmiaru ekranu: pozycje z makiety Menu.png (kolumna na lewo), a na wąskim ekranie wyśrodkowana.
	local function layout()
		local size = root.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local compact = size.X < 820 or size.X / size.Y < 1.25
		local cx = if compact then size.X / 2 else size.X * 0.2274
		local logoW = math.min(size.X * (if compact then 0.8 else 0.365), size.Y * 0.7)
		local logoH = logoW / UiV3.Brand.LogoAspect
		local top = size.Y * (if compact then 0.1 else 0.19)

		logo.Size = UDim2.fromOffset(logoW, logoH)
		logo.Position = UDim2.fromOffset(cx, top)
		fallback.Size = UDim2.fromOffset(logoW, logoH)
		fallback.Position = logo.Position

		local taglineH = math.max(size.Y * 0.045, 18)
		local taglineY = top + logoH + size.Y * 0.03
		tagline.Size = UDim2.fromOffset(logoW, taglineH)
		tagline.Position = UDim2.fromOffset(cx, taglineY)

		local buttonW = math.max(size.X * (if compact then 0.7 else 0.245), 220)
		local buttonH = math.clamp(size.Y * 0.062, 40, 64)
		local gap = buttonH * 0.2
		local y = taglineY + taglineH + size.Y * 0.06
		for _, button in buttons do
			button.Size = UDim2.fromOffset(buttonW, buttonH)
			button.Position = UDim2.fromOffset(cx, y)
			y += buttonH + gap
		end

		local sigilPx = UiV3.SigilSize * math.max(1, size.Y // 400)
		sigil.Size = UDim2.fromOffset(sigilPx, sigilPx)
		sigil.Position = UDim2.fromOffset(cx, y + size.Y * 0.03)

		local bottom = y + size.Y * 0.03 + sigilPx + size.Y * 0.03
		shade.BackgroundTransparency = if compact then 0.35 else 1
		shade.Size = UDim2.fromOffset(math.max(logoW, buttonW) + 40, bottom - top + size.Y * 0.04)
		shade.Position = UDim2.fromOffset(cx, top - size.Y * 0.02)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	task.delay(6, function()
		if logo.Parent and not logo.IsLoaded then
			logo.Visible = false
			fallback.Visible = true
		end
	end)

	root.Parent = gui
	screens.title = root
	layout()
end

local function buildSlots()
	local root = Instance.new("Frame")
	root.Name = "Slots"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1

	-- Nagłówek: tytuł, mały podpis z nazwą gry, cienka linia.
	local title = Theme.label(Menu.ChooseSlot, UDim2.fromScale(0.6, 0.06), { heading = true, maxTextSize = 40 })
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromScale(0.08, 0.1)
	title.Parent = root
	local subtitle = Theme.label(Theme.spaced(Menu.Title), UDim2.fromScale(0.3, 0.025), {
		color = Theme.Colors.Muted,
		maxTextSize = 13,
	})
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Position = UDim2.fromScale(0.08, 0.165)
	subtitle.Parent = root
	local rule = Instance.new("Frame")
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = Theme.Colors.Border
	rule.BackgroundTransparency = 0.5
	rule.Position = UDim2.fromScale(0.08, 0.2)
	rule.Size = UDim2.new(0.42, 0, 0, 1)
	rule.Parent = root

	cardRow = Instance.new("Frame")
	cardRow.Name = "Cards"
	cardRow.BackgroundTransparency = 1
	cardRow.AnchorPoint = Vector2.new(0.5, 0)
	cardRow.Position = UDim2.fromScale(0.5, 0.25)
	cardRow.Size = UDim2.fromScale(0.84, 0.57)
	cardRow.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.026, 0)
	layout.Parent = cardRow

	pageLabel = Theme.label("", UDim2.fromScale(0.2, 0.03), { color = Theme.Colors.Muted, maxTextSize = 14 })
	pageLabel.AnchorPoint = Vector2.new(0.5, 0)
	pageLabel.Position = UDim2.fromScale(0.5, 0.83)
	pageLabel.Parent = root

	-- Podpowiedzi klawiszy w lewym dolnym rogu: [A][D] SELECT   [ENTER] CHOOSE
	local hints = Instance.new("Frame")
	hints.BackgroundTransparency = 1
	hints.Position = UDim2.fromScale(0.04, 0.91)
	hints.Size = UDim2.fromScale(0.5, 0.032)
	hints.Parent = root
	local hintLayout = Instance.new("UIListLayout")
	hintLayout.FillDirection = Enum.FillDirection.Horizontal
	hintLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hintLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hintLayout.Padding = UDim.new(0.01, 0)
	hintLayout.Parent = hints
	Theme.keyCap(Menu.PrevKey, 1).Parent = hints
	Theme.keyCap(Menu.NextKey, 2).Parent = hints
	Theme.hint(Menu.SelectHint, 3).Parent = hints
	Theme.keyCap(Menu.EnterKey, 4, 0.08).Parent = hints
	Theme.hint(Menu.ChooseHint, 5).Parent = hints

	local back = Theme.button(Menu.Back, UDim2.fromScale(0.12, 0.05), function()
		setStatus(nil)
		show("title")
	end)
	back.AnchorPoint = Vector2.new(1, 0)
	back.Position = UDim2.fromScale(0.96, 0.9)
	back.Parent = root

	root.Parent = gui
	screens.slots = root
end

local function buildCreator()
	local root = Instance.new("Frame")
	root.Name = "Creator"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	screens.creator = root
end

local function buildCode()
	local content = dialog("code", Menu.RedeemCode)
	codeBox = Theme.textBox(Menu.CodePlaceholder, UDim2.fromScale(1, 0.15))
	add(codeBox, content, 2)
	add(
		Theme.button(Menu.Redeem, UDim2.fromScale(1, 0.15), function()
			handleResult(request(Names.RedeemCode, codeBox.Text), codeReturnScreen)
		end),
		content,
		3
	)
	add(
		Theme.button(Menu.Back, UDim2.fromScale(1, 0.12), function()
			setStatus(nil)
			show(codeReturnScreen)
		end),
		content,
		4
	)
end

local function buildActions()
	local content = dialog("actions", "")
	actionsTitle = content:FindFirstChildOfClass("TextLabel") :: TextLabel
	local function actionButton(text: string, order: number, onClick: (SlotSummary) -> (), variant: string?)
		add(
			Theme.button(text, UDim2.fromScale(1, 0.13), function()
				if actionsSlot then
					onClick(actionsSlot)
				end
			end, variant),
			content,
			order
		)
	end
	actionButton(Menu.Select, 2, function(slot)
		onLoad(slot.index)
	end)
	actionButton(Menu.Customize, 3, openCustomize)
	actionButton(Menu.Delete, 4, openDelete, "danger")
	add(
		Theme.button(Menu.Back, UDim2.fromScale(1, 0.11), function()
			setStatus(nil)
			show("slots")
		end),
		content,
		5
	)
end

local function buildDelete()
	local content = dialog("delete", Menu.DeleteTitle, Theme.Colors.Accent)
	deleteHint = line("", 0.14, 2, Theme.Colors.Muted)
	deleteHint.Parent = content
	deleteBox = Theme.textBox(Menu.DeletePlaceholder, UDim2.fromScale(1, 0.15))
	add(deleteBox, content, 3)
	add(
		Theme.button(Menu.Delete, UDim2.fromScale(1, 0.15), function()
			handleResult(request(Names.DeleteCharacter, pendingSlot, deleteBox.Text), "slots")
		end, "danger"),
		content,
		4
	)
	add(
		Theme.button(Menu.Cancel, UDim2.fromScale(1, 0.12), function()
			setStatus(nil)
			show("slots")
		end),
		content,
		5
	)
end

-- A / D (strzałki, D-pad) wybierają kartę, Enter (pad: A) ją wybiera — Input Action System.
local function buildInput()
	inputContext = Instance.new("InputContext")
	inputContext.Name = "MenuContext"
	local function action(name: string, keys: { Enum.KeyCode }, onPressed: () -> ())
		local inputAction = Instance.new("InputAction")
		inputAction.Name = name
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = inputAction
		end
		inputAction.Pressed:Connect(function()
			if currentScreen == "slots" and not busy then
				onPressed()
			end
		end)
		inputAction.Parent = inputContext
	end
	action("SelectPrev", { Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft }, function()
		selectCard(selected - 1)
	end)
	action("SelectNext", { Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight }, function()
		selectCard(selected + 1)
	end)
	action("Choose", { Enum.KeyCode.Return, Enum.KeyCode.ButtonA }, function()
		choose(selected)
	end)
	inputContext.Parent = ReplicatedStorage
end

function MenuController.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Tło menu: malowana grafika Brink (Brand/Brink.png), pod nią przyciemnienie dla ekranów innych niż tytułowy.
	local background = Instance.new("ImageLabel")
	background.Name = "Background"
	background.Image = UiV3.Brand.Background
	background.ScaleType = Enum.ScaleType.Crop
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(14, 14, 25)
	background.BorderSizePixel = 0
	background.Parent = gui

	backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.35
	backdrop.BorderSizePixel = 0
	backdrop.Parent = gui

	buildTitle()
	buildSlots()
	buildCreator()
	buildCode()
	buildDelete()
	buildActions()
	buildInput()

	statusLabel = Theme.label("", UDim2.fromScale(0.6, 0.04), { maxTextSize = 18 })
	statusLabel.AnchorPoint = Vector2.new(0.5, 1)
	statusLabel.Position = UDim2.fromScale(0.5, 0.985)
	statusLabel.ZIndex = 10
	statusLabel.Parent = gui

	blur = Instance.new("BlurEffect")
	blur.Size = 14
	blur.Parent = Lighting

	MarketplaceService.PromptProductPurchaseFinished:Connect(onPurchaseFinished)
	task.spawn(function()
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		spinShop = ok and not policy.ArePaidRandomItemsRestricted
	end)

	setCoreGui(false)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = MENU_CAMERA
	end

	show("title")
	gui.Parent = player:WaitForChild("PlayerGui")
end

return MenuController
