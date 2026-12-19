--!strict
-- Menu główne i wybór slotu (04_Rzemioslo_i_Postac.md §0). Tylko wyświetla i prosi serwer — nic tu nie decyduje.
-- Ekrany: title → slots (rząd kart po 4, A/D wybór, Enter) → creator | delete | code | reveal.
-- Po „Load” menu znika i postać pojawia się w świecie.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Products = require(ReplicatedStorage.Shared.Config.Products)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local UiV3 = require(ReplicatedStorage.Shared.Config.UiV3)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)
local Theme = require(script.Parent.Parent.Ui.Theme)
local CharacterCreator = require(script.Parent.Parent.Ui.CharacterCreator)
local SlotsScreen = require(script.Parent.Parent.Ui.SlotsScreen)
local ServerPicker = require(script.Parent.Parent.Ui.ServerPicker)
local ConfirmDialog = require(script.Parent.Parent.Ui.ConfirmDialog)

type AccountSummary = PlayerDataTypes.AccountSummary
type ActionResult = PlayerDataTypes.ActionResult
type SlotSummary = PlayerDataTypes.SlotSummary

local Menu = Strings.Menu
local Names = Remotes.Names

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
local codeBox: TextBox
local deleteBox: TextBox
local deleteHint: TextLabel
local slotsHandle: SlotsScreen.Handle? = nil
local serverPicker: ServerPicker.Picker? = nil
local drafts: { [number]: CharacterCreator.Snapshot } = {} -- szkice nowych postaci, osobne dla każdego slotu (trwały numer)

local busy = false
local currentScreen = "title"
local codeReturnScreen = "title"
local pendingSlot = 0
local account: AccountSummary? = nil
local creatorHandle: CharacterCreator.Handle? = nil -- otwarty kreator (do odświeżenia spinów po zakupie)
local spinShop = false -- czy wolno sprzedawać spiny (PolicyService; serwer sprawdza jeszcze raz)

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
	-- Na ekranie slotów komunikat leży nad dolnym paskiem (podpowiedzi klawiszy i Back), na pozostałych przy dole.
	statusLabel.Position = if name == "slots" then UDim2.new(0.5, 0, 1, -58) else UDim2.fromScale(0.5, 0.985)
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

local openCreator: (slotIndex: number) -> ()
local openCustomize: (slot: SlotSummary) -> ()

-- ── Karty slotów ───────────────────────────────────────────────────────────

-- Odśwież ekran slotów z konta; szkice (osobne dla każdego slotu) znikają, gdy slot się zapełnił.
local function draftFlags(): { [number]: boolean }
	local flags: { [number]: boolean } = {}
	for index in drafts do
		flags[index] = true
	end
	return flags
end

local function setAccount(summary: AccountSummary?)
	if summary == nil then
		return
	end
	account = summary
	for _, slot in summary.slots do
		drafts[slot.index] = nil -- szkic dla slotu, który właśnie dostał postać, jest już zbędny
	end
	if slotsHandle ~= nil then
		slotsHandle.setAccount(summary, draftFlags())
	end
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

openCreator = function(slotIndex: number)
	setStatus(nil)
	show("creator")
	creatorHandle = CharacterCreator.open(screens.creator :: Frame, {
		restore = drafts[slotIndex],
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
			drafts[slotIndex] = nil
			setAccount(result.account)
			show("slots")
			setStatus(result.message)
		end,
		onCancel = function()
			-- Wyjście zapisuje szkic tej postaci dla tego slotu (wariant i spiny zostają, nic się nie zwraca).
			local snapshot = if creatorHandle then creatorHandle.snapshot() else nil
			drafts[slotIndex] = snapshot
			if account then
				setAccount(account)
			end
			show("slots")
			setStatus(if snapshot then Strings.Creator.DraftSaved else nil)
		end,
	})
end

-- Customize: ten sam kreator, ale tylko wygląd i ponowne losowanie wariantu za spin.
openCustomize = function(slot: SlotSummary)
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
	root.Parent = gui
	screens.slots = root
	slotsHandle = SlotsScreen.new(root, {
		enter = function(slot: SlotSummary)
			onLoad(slot.index)
		end,
		customize = function(slot: SlotSummary)
			openCustomize(slot)
		end,
		delete = openDelete,
		create = function(slotIndex: number)
			openCreator(slotIndex)
		end,
		discardDraft = function(slotIndex: number)
			ConfirmDialog.show(root, {
				title = Menu.DiscardDraftTitle,
				body = Menu.DiscardDraftBody,
				confirm = Menu.DiscardDraft,
				cancel = Menu.Cancel,
				danger = true,
				onConfirm = function()
					drafts[slotIndex] = nil
					if account then
						setAccount(account)
					end
				end,
			})
		end,
		buySlot = buySlot,
		servers = function()
			setStatus(nil)
			show("servers")
			if serverPicker then
				serverPicker.load()
			end
		end,
		back = function()
			setStatus(nil)
			show("title")
		end,
		variantText = variantText,
	})
end

local function buildServers()
	local panel, content = Theme.panel(UDim2.fromScale(0.5, 0.74))
	panel.Name = "servers"
	local limits = Instance.new("UISizeConstraint")
	limits.MinSize = Vector2.new(300, 380)
	limits.MaxSize = Vector2.new(560, 640)
	limits.Parent = panel
	panel.Parent = gui
	screens.servers = panel
	serverPicker = ServerPicker.new(content, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), function()
		setStatus(nil)
		show("slots")
	end)
	serverPicker.frame.Visible = true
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
			-- Okno potwierdzenia nad ekranem slotów ma pierwszeństwo; wybrany przycisk (pad) obsługuje Enter / A sam.
			if
				currentScreen == "slots"
				and not busy
				and slotsHandle ~= nil
				and (screens.slots :: Frame):FindFirstChild("ConfirmDialog") == nil
			then
				onPressed()
			end
		end)
		inputAction.Parent = inputContext
	end
	action("SelectPrev", { Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft }, function()
		(slotsHandle :: SlotsScreen.Handle).selectRelative(-1)
	end)
	action("SelectNext", { Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight }, function()
		(slotsHandle :: SlotsScreen.Handle).selectRelative(1)
	end)
	action("Choose", { Enum.KeyCode.Return, Enum.KeyCode.ButtonA }, function()
		if GuiService.SelectedObject == nil then
			(slotsHandle :: SlotsScreen.Handle).activate()
		end
	end)
	-- Q / E (L1 / R1): obrót postaci w podglądzie.
	action("RotateLeft", { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, function()
		(slotsHandle :: SlotsScreen.Handle).rotate(math.rad(35))
	end)
	action("RotateRight", { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 }, function()
		(slotsHandle :: SlotsScreen.Handle).rotate(-math.rad(35))
	end)
	inputContext.Parent = ReplicatedStorage
end

local function create(startScreen: string)
	gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.DisplayOrder = 100 -- nad HUD-em i panelami rozgrywki, także po powrocie z wyprawy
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
	buildServers()
	buildInput()

	statusLabel = Theme.label("", UDim2.fromScale(0.6, 0.04), { maxTextSize = 18 })
	statusLabel.AnchorPoint = Vector2.new(0.5, 1)
	statusLabel.Position = UDim2.fromScale(0.5, 0.985)
	statusLabel.ZIndex = 10
	statusLabel.Parent = gui

	blur = Instance.new("BlurEffect")
	blur.Size = 14
	blur.Parent = Lighting

	setCoreGui(false)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = MENU_CAMERA
	end

	show("title")
	gui.Parent = player:WaitForChild("PlayerGui")
	if startScreen == "slots" then
		openSlots()
	end
end

function MenuController.start()
	MarketplaceService.PromptProductPurchaseFinished:Connect(onPurchaseFinished)
	task.spawn(function()
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		spinShop = ok and not policy.ArePaidRandomItemsRestricted
	end)
	create("title")
end

-- Ponowne otwarcie menu po wyjściu z wyprawy ("title" = ekran tytułowy, "slots" = lista postaci).
function MenuController.open(screenName: string?)
	if MenuController.isOpen() then
		return
	end
	create(screenName or "title")
end

function MenuController.isOpen(): boolean
	return gui ~= nil and gui.Parent ~= nil
end

return MenuController
