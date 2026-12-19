--!strict
-- Wspólny wygląd UI (CLAUDE.md §2): ciemne półprzezroczyste panele, ramka 1 px, narożniki-klamry,
-- etykiety WIELKIMI LITERAMI z odstępami, czerwony akcent. Wersja z kodu — docelowy projekt powstanie w Figmie.

local TweenService = game:GetService("TweenService")

local Theme = {}

Theme.Colors = table.freeze({
	Panel = Color3.fromRGB(10, 10, 14),
	Border = Color3.fromRGB(205, 205, 215),
	Text = Color3.fromRGB(232, 232, 238),
	Muted = Color3.fromRGB(140, 140, 152),
	Accent = Color3.fromRGB(205, 52, 60),
	Button = Color3.fromRGB(22, 22, 28),
	ButtonHover = Color3.fromRGB(40, 40, 50),
	Success = Color3.fromRGB(120, 200, 140),
})

Theme.HeadingFont = Font.fromEnum(Enum.Font.Arcade)
Theme.BodyFont = Font.fromEnum(Enum.Font.Code)

local PRESS_INFO = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HOVER_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad)

-- Rozstrzelony tekst etykiet ("Play" -> "P L A Y"); Roblox nie ma odstępów między literami.
function Theme.spaced(text: string): string
	local chars = {}
	for _, code in utf8.codes(string.upper(text)) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, " ")
end

-- Narożniki-klamry: dwie kreski w każdym rogu, lekko poza krawędzią panelu.
local function addBrackets(frame: GuiObject)
	local LENGTH, THICKNESS, OUTSET = 10, 2, 3
	for _, corner in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local dx = if corner.X == 0 then -OUTSET else OUTSET
		local dy = if corner.Y == 0 then -OUTSET else OUTSET
		for _, horizontal in { true, false } do
			local line = Instance.new("Frame")
			line.Name = "Bracket"
			line.BorderSizePixel = 0
			line.BackgroundColor3 = Theme.Colors.Border
			line.AnchorPoint = corner
			line.Position = UDim2.new(corner.X, dx, corner.Y, dy)
			line.Size = if horizontal then UDim2.fromOffset(LENGTH, THICKNESS) else UDim2.fromOffset(THICKNESS, LENGTH)
			line.Parent = frame
		end
	end
end

-- Panel: zewnętrzna ramka (tło, obramowanie, klamry) + wewnętrzny `content` na elementy i layout.
-- Klamry są w ramce, a nie w content, żeby UIListLayout ich nie przesuwał.
function Theme.panel(size: UDim2, position: UDim2?, anchor: Vector2?): (Frame, Frame)
	local panel = Instance.new("Frame")
	panel.Size = size
	panel.Position = position or UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Theme.Colors.Panel
	panel.BackgroundTransparency = 0.15
	panel.BorderSizePixel = 0

	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Colors.Border
	stroke.Transparency = 0.55
	stroke.Thickness = 1
	stroke.Parent = panel

	addBrackets(panel)

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.05, 0)
	padding.PaddingBottom = UDim.new(0.05, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = content

	return panel, content
end

-- Pionowy układ elementów w content (kolejność = LayoutOrder).
function Theme.verticalList(parent: Instance, gapScale: number?): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(gapScale or 0.03, 0)
	layout.Parent = parent
	return layout
end

function Theme.label(
	text: string,
	size: UDim2,
	options: { heading: boolean?, color: Color3?, maxTextSize: number? }?
): TextLabel
	local opts = options or {}
	local label = Instance.new("TextLabel")
	label.Size = size
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = if opts.heading then Theme.HeadingFont else Theme.BodyFont
	label.TextColor3 = opts.color or Theme.Colors.Text
	label.TextScaled = true
	label.TextWrapped = true

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = opts.maxTextSize or 24
	constraint.MinTextSize = 8
	constraint.Parent = label
	return label
end

-- Przycisk z hoverem i „pop” przy kliknięciu. variant "danger" = czerwony akcent.
function Theme.button(text: string, size: UDim2, onClick: () -> (), variant: string?): TextButton
	local button = Instance.new("TextButton")
	button.Name = string.gsub(text, "%s", "") -- nazwa dla testów (instance_path) i Explorera
	button.Size = size
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.Colors.Button
	button.BorderSizePixel = 0
	button.Text = Theme.spaced(text)
	button.FontFace = Theme.HeadingFont
	button.TextColor3 = if variant == "danger" then Theme.Colors.Accent else Theme.Colors.Text
	button.TextScaled = true

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 18
	constraint.MinTextSize = 8
	constraint.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = if variant == "danger" then Theme.Colors.Accent else Theme.Colors.Border
	stroke.Transparency = 0.45
	stroke.Parent = button

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.2, 0)
	padding.PaddingBottom = UDim.new(0.2, 0)
	padding.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = button

	button.MouseEnter:Connect(function()
		TweenService:Create(button, HOVER_INFO, { BackgroundColor3 = Theme.Colors.ButtonHover }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, HOVER_INFO, { BackgroundColor3 = Theme.Colors.Button }):Play()
	end)
	button.Activated:Connect(function()
		if not button.Active then
			return
		end
		TweenService:Create(scale, PRESS_INFO, { Scale = 0.94 }):Play()
		task.delay(0.08, function()
			TweenService:Create(scale, RELEASE_INFO, { Scale = 1 }):Play()
		end)
		onClick()
	end)
	return button
end

-- Wyłączony przycisk: nie reaguje i jest przygaszony.
function Theme.setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.TextTransparency = if enabled then 0 else 0.6
end

-- Zaznaczony przycisk (wybrana opcja): pełna czerwona ramka.
function Theme.setSelected(button: GuiObject, selected: boolean)
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if selected then Theme.Colors.Accent else Theme.Colors.Border
		stroke.Transparency = if selected then 0 else 0.45
		stroke.Thickness = if selected then 2 else 1
	end
end

-- Wiersz „ETYKIETA ........ wartość” (karty slotów, podsumowanie postaci).
function Theme.row(labelText: string, valueText: string, size: UDim2, valueColor: Color3?): Frame
	local row = Instance.new("Frame")
	row.Name = labelText
	row.Size = size
	row.BackgroundTransparency = 1

	local label =
		Theme.label(Theme.spaced(labelText), UDim2.fromScale(0.45, 1), { color = Theme.Colors.Muted, maxTextSize = 14 })
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = false -- „VARIANT” w jednej linii; TextScaled zmniejszy czcionkę
	label.Parent = row

	local value = Theme.label(valueText, UDim2.fromScale(0.55, 1), { color = valueColor })
	value.Name = "Value"
	value.Position = UDim2.fromScale(0.45, 0)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.Parent = row

	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Theme.Colors.Border
	line.BackgroundTransparency = 0.85
	line.AnchorPoint = Vector2.new(0, 1)
	line.Position = UDim2.fromScale(0, 1)
	line.Size = UDim2.new(1, 0, 0, 1)
	line.Parent = row
	return row
end

-- Kreskowana ramka wewnątrz karty slotu (Roblox nie ma przerywanej linii — składamy ją z kresek)
-- + krótkie znaczniki w połowie każdego boku. Zwraca wnętrze ramki na zawartość.
function Theme.dashedFrame(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Dashed"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.fromScale(0.5, 0.07)
	frame.Size = UDim2.fromScale(0.88, 0.89)
	frame.Parent = parent

	local function dash(position: UDim2, size: UDim2)
		local piece = Instance.new("Frame")
		piece.BorderSizePixel = 0
		piece.BackgroundColor3 = Theme.Colors.Border
		piece.BackgroundTransparency = 0.25
		piece.Position = position
		piece.Size = size
		piece.Parent = frame
	end
	local ACROSS, DOWN = 18, 26 -- liczba kresek na bokach poziomych / pionowych
	for i = 0, ACROSS - 1 do
		local x = i / ACROSS
		dash(UDim2.fromScale(x, 0), UDim2.new(0.55 / ACROSS, 0, 0, 1))
		dash(UDim2.new(x, 0, 1, -1), UDim2.new(0.55 / ACROSS, 0, 0, 1))
	end
	for i = 0, DOWN - 1 do
		local y = i / DOWN
		dash(UDim2.fromScale(0, y), UDim2.new(0, 1, 0.55 / DOWN, 0))
		dash(UDim2.new(1, -1, y, 0), UDim2.new(0, 1, 0.55 / DOWN, 0))
	end
	dash(UDim2.new(0.5, 0, 0, -3), UDim2.fromOffset(1, 7))
	dash(UDim2.new(0.5, 0, 1, -4), UDim2.fromOffset(1, 7))
	dash(UDim2.new(0, -3, 0.5, 0), UDim2.fromOffset(7, 1))
	dash(UDim2.new(1, -4, 0.5, 0), UDim2.fromOffset(7, 1))

	local content = Instance.new("Frame")
	content.Name = "Inner"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.Parent = frame
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.04, 0)
	padding.PaddingBottom = UDim.new(0.04, 0)
	padding.PaddingLeft = UDim.new(0.07, 0)
	padding.PaddingRight = UDim.new(0.07, 0)
	padding.Parent = content
	return content
end

Theme.RarityColors = table.freeze({
	Common = Color3.fromRGB(200, 200, 205),
	Uncommon = Color3.fromRGB(110, 200, 130),
	Rare = Color3.fromRGB(90, 160, 230),
	Legendary = Color3.fromRGB(230, 170, 60),
})

function Theme.textBox(placeholder: string, size: UDim2): TextBox
	local box = Instance.new("TextBox")
	box.Size = size
	box.BackgroundColor3 = Theme.Colors.Button
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = ""
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Theme.Colors.Muted
	box.TextColor3 = Theme.Colors.Text
	box.FontFace = Theme.BodyFont
	box.TextScaled = true

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 20
	constraint.MinTextSize = 8
	constraint.Parent = box

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Theme.Colors.Border
	stroke.Transparency = 0.55
	stroke.Parent = box

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.04, 0)
	padding.PaddingTop = UDim.new(0.15, 0)
	padding.PaddingBottom = UDim.new(0.15, 0)
	padding.Parent = box
	return box
end

-- Podpowiedź klawisza: kwadratowa ramka z nazwą klawisza (CLAUDE.md §2) i opis obok.
function Theme.keyCap(text: string, order: number, widthScale: number?): TextLabel
	local box =
		Theme.label(string.upper(text), UDim2.fromScale(widthScale or 1, 1), { heading = true, maxTextSize = 14 })
	if widthScale == nil then
		box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	end
	box.BackgroundColor3 = Theme.Colors.Text
	box.BackgroundTransparency = 0
	box.TextColor3 = Theme.Colors.Panel
	box.LayoutOrder = order
	return box
end

function Theme.hint(text: string, order: number): TextLabel
	local label =
		Theme.label(Theme.spaced(text), UDim2.fromScale(0.2, 1), { color = Theme.Colors.Muted, maxTextSize = 14 })
	label.TextWrapped = false
	label.TextScaled = false -- stały rozmiar; TextScaled bez zawijania zmniejsza tekst za mocno
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	return label
end

return Theme
