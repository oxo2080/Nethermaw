--!strict
-- Menu podczas rozgrywki (Modele/Journey, Dokumentacja/21_Interfejs_i_Serwery.md): wznowienie, zmiana postaci, powrót do menu
-- i zmiana serwera bez ponownego dołączania. Świat NIE jest zatrzymany. Klawisz M / przycisk MENU / Select na padzie; B cofa o krok.
-- Serwer sam odrzuca wyjście w walce i poza bezpiecznym miejscem (Util/LeaveGuard) — klient tylko pokazuje powód (atrybut LeaveBlock).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local Theme = require(script.Parent.Parent.Ui.Theme)
local ConfirmDialog = require(script.Parent.Parent.Ui.ConfirmDialog)
local ServerPicker = require(script.Parent.Parent.Ui.ServerPicker)
local MenuController = require(script.Parent.MenuController)

local E = Strings.Expedition
local player = Players.LocalPlayer

local ExpeditionMenuController = {}

local gui: ScreenGui
local host: Frame -- pełnoekranowa warstwa na okno potwierdzenia
local menuButton: TextButton
local panelRoot: Frame
local mainView: Frame
local picker: ServerPicker.Picker
local resumeButton: TextButton
local changeButton: TextButton
local mainButton: TextButton
local serverButton: TextButton
local noteLabel: TextLabel
local busy = false
local previousSelection: GuiObject? = nil
local closeConfirm: (() -> ())? = nil

-- Powód blokady wyjścia: nil = wolno. Źródłem jest serwer (atrybut LeaveBlock), licznik walki z CombatTagUntil.
local function blockReason(): string?
	local block = player:GetAttribute("LeaveBlock")
	if block == "combat" then
		local untilTime = player:GetAttribute("CombatTagUntil")
		local seconds = if typeof(untilTime) == "number"
			then math.max(1, math.ceil(untilTime - Workspace:GetServerTimeNow()))
			else 1
		return string.format(E.InCombat, seconds)
	elseif block == "wild" then
		return E.AwayFromCamp
	end
	return nil
end

local function usingPad(): boolean
	return GuiService:IsTenFootInterface() or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function isOpen(): boolean
	return panelRoot.Visible
end

local function showView(view: string) -- "main" | "servers"
	mainView.Visible = view == "main"
	picker.frame.Visible = view == "servers"
	if GuiService.SelectedObject ~= nil or usingPad() then
		GuiService.SelectedObject = if view == "servers" then nil else resumeButton
	end
end

local function refreshLocks()
	local reason = blockReason()
	local locked = reason ~= nil or busy
	Theme.setEnabled(changeButton, not locked)
	Theme.setEnabled(mainButton, not locked)
	Theme.setEnabled(serverButton, not locked)
	noteLabel.Text = reason or E.Hint
	noteLabel.TextColor3 = if reason ~= nil then Theme.Colors.Accent else Theme.Colors.Muted
	picker.setLocked(reason)
end

local function setOpen(open: boolean)
	if open == isOpen() then
		return
	end
	if not open and closeConfirm ~= nil then
		closeConfirm()
		closeConfirm = nil
	end
	panelRoot.Visible = open
	if open then
		previousSelection = GuiService.SelectedObject
		showView("main")
		refreshLocks()
	else
		GuiService.SelectedObject = previousSelection
		previousSelection = nil
	end
end

local function leave(destination: string)
	if busy then
		return
	end
	busy = true
	refreshLocks()
	noteLabel.Text = E.Leaving
	local ok, result = pcall(function()
		return Remotes.getFunction(Remotes.Names.LeaveToMenu):InvokeServer()
	end)
	busy = false
	if ok and typeof(result) == "table" and result.ok then
		setOpen(false)
		MenuController.open(destination)
		return
	end
	-- Błąd: postać zostaje aktywna, panel wraca do głównego widoku z komunikatem.
	showView("main")
	refreshLocks()
	noteLabel.Text = if ok
			and typeof(result) == "table"
			and typeof(result.message) == "string"
		then result.message
		else Strings.Errors.TryAgain
	noteLabel.TextColor3 = Theme.Colors.Accent
end

local function ask(destination: string)
	if blockReason() ~= nil or busy then
		refreshLocks()
		return
	end
	closeConfirm = ConfirmDialog.show(host, {
		title = E.Title,
		body = (if destination == "slots" then E.ConfirmChange else E.ConfirmMain) .. "\n" .. E.ConfirmNote,
		confirm = E.Confirm,
		cancel = E.Cancel,
		danger = true,
		onConfirm = function()
			closeConfirm = nil
			-- Stan mógł się zmienić, gdy okno było otwarte: serwer sprawdzi jeszcze raz, ale nie wysyłamy prośby, która na pewno padnie.
			if blockReason() ~= nil then
				refreshLocks()
				return
			end
			leave(destination)
		end,
		onCancel = function()
			closeConfirm = nil
		end,
	})
end

local function buildPanel()
	local panel, content = Theme.panel(UDim2.fromScale(0.46, 0.7))
	panel.Name = "Panel"
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.0
	aspect.Parent = panel
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(280, 330)
	size.Parent = panel
	panel.Visible = false
	panel.Parent = gui
	panelRoot = panel

	local heading = Theme.label(Theme.spaced(E.Title), UDim2.fromScale(1, 0.13), { heading = true, maxTextSize = 30 })
	heading.Parent = content

	mainView = Instance.new("Frame")
	mainView.Name = "Main"
	mainView.BackgroundTransparency = 1
	mainView.Size = UDim2.fromScale(1, 0.85)
	mainView.Position = UDim2.fromScale(0, 0.15)
	mainView.Parent = content
	Theme.verticalList(mainView, 0.03)
	resumeButton = Theme.button(E.Resume, UDim2.fromScale(1, 0.16), function()
		setOpen(false)
	end)
	resumeButton.LayoutOrder = 1
	resumeButton.Parent = mainView
	changeButton = Theme.button(E.ChangeCharacter, UDim2.fromScale(1, 0.16), function()
		ask("slots")
	end)
	changeButton.LayoutOrder = 2
	changeButton.Parent = mainView
	mainButton = Theme.button(E.MainMenu, UDim2.fromScale(1, 0.16), function()
		ask("title")
	end)
	mainButton.LayoutOrder = 3
	mainButton.Parent = mainView
	serverButton = Theme.button(E.ChangeServer, UDim2.fromScale(1, 0.16), function()
		showView("servers")
		picker.load()
	end)
	serverButton.LayoutOrder = 4
	serverButton.Parent = mainView
	noteLabel = Theme.label(E.Hint, UDim2.fromScale(1, 0.18), { color = Theme.Colors.Muted, maxTextSize = 16 })
	noteLabel.LayoutOrder = 5
	noteLabel.Parent = mainView

	picker = ServerPicker.new(content, UDim2.fromScale(0, 0.15), UDim2.fromScale(1, 0.85), function()
		showView("main")
	end)
end

function ExpeditionMenuController.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "ExpeditionMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false

	buildPanel()
	host = Instance.new("Frame")
	host.Name = "Host"
	host.BackgroundTransparency = 1
	host.Size = UDim2.fromScale(1, 1)
	host.ZIndex = 100
	host.Parent = gui
	-- Mały przycisk w rogu (dotyk i mysz); klawisz M i Select na padzie robią to samo.
	menuButton = Theme.button(E.Button, UDim2.fromOffset(124, 38), function()
		setOpen(not isOpen())
	end)
	menuButton.AnchorPoint = Vector2.new(1, 0)
	menuButton.Position = UDim2.new(1, -12, 0, 12)
	menuButton.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Widoczne tylko w świecie: jest postać i główne menu jest zamknięte.
	local function refreshVisibility()
		local visible = player.Character ~= nil and not MenuController.isOpen()
		gui.Enabled = visible
		if not visible and panelRoot.Visible then
			setOpen(false)
			GuiService.SelectedObject = nil
		end
	end
	player.CharacterAdded:Connect(refreshVisibility)
	player.CharacterRemoving:Connect(function()
		task.defer(refreshVisibility)
	end)
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(refreshVisibility)
	playerGui.ChildRemoved:Connect(refreshVisibility)
	RunService.Heartbeat:Connect(function()
		if panelRoot.Visible and not busy then
			refreshLocks()
		end
	end)
	refreshVisibility()

	-- Klawisze (Input Action System): M przełącza, B (pad) cofa o jeden krok.
	local context = Instance.new("InputContext")
	context.Name = "Expedition"
	context.Parent = ReplicatedStorage
	local function bind(name: string, keyCodes: { Enum.KeyCode }, onPressed: () -> ())
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		action.Parent = context
		for _, keyCode in keyCodes do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = keyCode
			binding.Parent = action
		end
		action.Pressed:Connect(onPressed)
	end
	bind("ToggleExpedition", { Enum.KeyCode.M, Enum.KeyCode.ButtonSelect }, function()
		if gui.Enabled and closeConfirm == nil then
			setOpen(not isOpen())
		end
	end)
	bind("BackExpedition", { Enum.KeyCode.ButtonB }, function()
		if not isOpen() or closeConfirm ~= nil then
			return -- okno potwierdzenia samo obsługuje B
		end
		if picker.frame.Visible then
			if not picker.isBusy() then
				showView("main")
			end
		else
			setOpen(false)
		end
	end)
	context.Enabled = true
end

return ExpeditionMenuController
