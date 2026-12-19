--!strict
-- Okno potwierdzenia (odrzucenie zmian, losowanie za spin, wyjście z gry). Domyślnie zaznaczone jest Cancel (pad: GuiService.SelectedObject),
-- Escape / B zamyka jak Cancel, a po zamknięciu fokus wraca tam, gdzie był. Okno przykrywa cały rodzic i blokuje kliknięcia pod sobą.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

export type Options = {
	title: string,
	body: string,
	confirm: string,
	cancel: string,
	danger: boolean?,
	onConfirm: () -> (),
	onCancel: (() -> ())?,
}

local ConfirmDialog = {}

-- Zwraca funkcję zamykającą okno (bez wywoływania onCancel).
function ConfirmDialog.show(parent: GuiObject, options: Options): () -> ()
	local previousSelection = GuiService.SelectedObject
	local overlay = Instance.new("TextButton") -- przycisk, żeby pochłaniał kliknięcia
	overlay.Name = "ConfirmDialog"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 100
	overlay.Parent = parent

	local panel, content = Theme.panel(UDim2.fromScale(0.5, 0.36))
	local limits = Instance.new("UISizeConstraint")
	limits.MinSize = Vector2.new(300, 230)
	limits.MaxSize = Vector2.new(480, 320)
	limits.Parent = panel
	panel.Parent = overlay
	Theme.verticalList(content, 0.04)

	local title = Theme.label(
		Theme.spaced(options.title),
		UDim2.fromScale(1, 0.18),
		{ heading = true, maxTextSize = 22, color = if options.danger then Theme.Colors.Accent else nil }
	)
	title.LayoutOrder = 1
	title.Parent = content
	local body = Theme.label(options.body, UDim2.fromScale(1, 0.42), { color = Theme.Colors.Muted, maxTextSize = 16 })
	body.LayoutOrder = 2
	body.Parent = content

	local closed = false
	local connection: RBXScriptConnection? = nil
	local function close()
		if closed then
			return
		end
		closed = true
		if connection then
			connection:Disconnect()
		end
		overlay:Destroy()
		local previous = previousSelection
		if previous ~= nil and previous:IsDescendantOf(game) then
			GuiService.SelectedObject = previous
		else
			GuiService.SelectedObject = nil
		end
	end
	local function cancel()
		close()
		if options.onCancel then
			options.onCancel()
		end
	end

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 0.22)
	row.LayoutOrder = 3
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.04, 0)
	layout.Parent = row
	local cancelButton = Theme.button(options.cancel, UDim2.fromScale(0.48, 1), cancel)
	cancelButton.Name = "Cancel"
	cancelButton.LayoutOrder = 1
	cancelButton.TextWrapped = false -- długi podpis się zmniejsza zamiast łamać na dwie linie
	cancelButton.Parent = row
	local confirmButton = Theme.button(options.confirm, UDim2.fromScale(0.48, 1), function()
		close()
		options.onConfirm()
	end, if options.danger then "danger" else nil)
	confirmButton.Name = "Confirm"
	confirmButton.LayoutOrder = 2
	confirmButton.TextWrapped = false
	confirmButton.Parent = row
	row.Parent = content

	connection = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			cancel()
		end
	end)
	if
		UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		or UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	then
		GuiService.SelectedObject = cancelButton -- bezpieczniejsza akcja jest domyślna
	end
	return close
end

return ConfirmDialog
