--!strict
-- Wspólny wygląd UI (CLAUDE.md §2): ciemne półprzezroczyste panele, ramka 1 px, narożniki-klamry,
-- etykiety WIELKIMI LITERAMI z odstępami, czerwony akcent. Wersja z kodu — docelowy projekt powstanie w Figmie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiV3 = require(ReplicatedStorage.Shared.Config.UiV3)
local PixelImage = require(ReplicatedStorage.Shared.Util.PixelImage)

-- Nazwy stanów i ikon przychodzą jako napisy, więc czytamy je przez słownik (UiV3 to zamrożona tabela o stałych kluczach).
local FRAMES: { [string]: string } = UiV3.Frame :: any
local ICONS: { [string]: string } = UiV3.Icon :: any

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

-- Rozstrzelony tekst etykiet ("Play" -> "P L A Y"); Roblox nie ma odstępów między literami.
function Theme.spaced(text: string): string
	local chars = {}
	for _, code in utf8.codes(string.upper(text)) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, " ")
end

-- Skórka 9-slice (grafika V3, ramki 64×32 z marginesem 12 px): ImageLabel "Skin" jako pierwsze dziecko, z ZIndex 1.
-- Skala przekroju jest całkowita (1–3) i zależy od rozmiaru obiektu, żeby piksele ramki nie były rozmyte.
local function panelScale(size: Vector2): number
	return math.clamp(math.min(size.X, size.Y) // 200, 1, 3)
end

local function attachSkin(target: GuiObject, state: string, scaleFor: (Vector2) -> number): ImageLabel
	local skin = PixelImage.label(FRAMES[state])
	skin.Name = "Skin"
	skin.ScaleType = Enum.ScaleType.Slice
	skin.SliceCenter = UiV3.SliceCenter
	skin.ZIndex = 1
	local function refresh()
		skin.SliceScale = scaleFor(skin.AbsoluteSize)
	end
	skin:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	refresh()
	skin.Parent = target
	return skin
end

-- Wnętrze ramki dla elementów z tekstem. Skórka jako dziecko zasłoniłaby tekst rodzica (w trybie ZIndexBehavior.Sibling potomek
-- zawsze rysuje się nad rodzicem), więc przycisk i pole tekstowe mają własne tło w kolorze środka grafiki, a na to
-- nakładamy tylko obwódkę (8 kawałków 9-slice: 4 rogi i 4 krawędzie, bez środka).
local FILL_COLORS: { [string]: Color3 } = UiV3.FillColor :: any -- z Palette.json (pierwsza barwa każdej pary)

-- Kawałki: nazwa, kolumna / wiersz w siatce 3×3 (0 = lewy/górny margines, 1 = środek, 2 = prawy/dolny).
local BORDER_PIECES = {
	{ "TL", 0, 0 },
	{ "T", 1, 0 },
	{ "TR", 2, 0 },
	{ "L", 0, 1 },
	{ "R", 2, 1 },
	{ "BL", 0, 2 },
	{ "B", 1, 2 },
	{ "BR", 2, 2 },
}

-- leftInset: lewy margines UIPadding celu w pikselach; obwódka go znosi, żeby obejmowała cały element.
-- Górna i dolna krawędź to tylko 3 piksele obwódki (linia, cień, słaba linia wewnętrzna); reszta marginesu to wnętrze,
-- które zasłoniłoby tekst. Boki mają pełne 12 px, bo tam siedzi romb zaznaczenia (tekst go nie dotyka).
local EDGE = 3

local function attachBorder(target: GuiObject, state: string, leftInset: number?): Frame
	local container = Instance.new("Frame")
	container.Name = "Skin"
	container.BackgroundTransparency = 1
	container.Size = UDim2.new(1, leftInset or 0, 1, 0)
	container.Position = UDim2.fromOffset(-(leftInset or 0), 0)
	container.ZIndex = 3
	container.Active = false
	local center = UiV3.SliceCenter
	local size = UiV3.FrameSize
	-- Obszary obrazu: x = {0, center.Min.X, center.Max.X, size.X}, y analogicznie.
	local xs = { 0, center.Min.X, center.Max.X, size.X }
	local ys = { 0, center.Min.Y, center.Max.Y, size.Y }
	local pieces: { [string]: ImageLabel } = {}
	for _, piece in BORDER_PIECES do
		local name, col, row = piece[1] :: string, piece[2] :: number, piece[3] :: number
		local image = PixelImage.label(FRAMES[state])
		image.Name = name
		image.ScaleType = Enum.ScaleType.Stretch
		local y0, y1 = ys[row + 1], ys[row + 2]
		if col == 1 then -- krawędzie poziome: tylko zewnętrzne EDGE pikseli
			if row == 0 then
				y1 = EDGE
			elseif row == 2 then
				y0 = size.Y - EDGE
			end
		end
		image.ImageRectOffset = Vector2.new(xs[col + 1], y0)
		image.ImageRectSize = Vector2.new(xs[col + 2] - xs[col + 1], y1 - y0)
		image.ZIndex = 3
		image.Parent = container
		pieces[name] = image
	end
	-- Rozmiar kawałków: margines 12 px × całkowita skala; krawędzie wypełniają resztę boku.
	local function layout()
		local absolute = container.AbsoluteSize
		local scale = math.clamp(absolute.Y // 40, 1, 3)
		local mx, my = center.Min.X * scale, center.Min.Y * scale
		for _, piece in BORDER_PIECES do
			local name, col, row = piece[1] :: string, piece[2] :: number, piece[3] :: number
			local image = pieces[name]
			local x = if col == 0 then UDim.new(0, 0) elseif col == 1 then UDim.new(0, mx) else UDim.new(1, -mx)
			local thin = col == 1 -- górna / dolna krawędź
			local rowHeight = if thin then EDGE * scale else my
			local y = if row == 0 then UDim.new(0, 0) elseif row == 1 then UDim.new(0, my) else UDim.new(1, -rowHeight)
			local w = if col == 1 then UDim.new(1, -2 * mx) else UDim.new(0, mx)
			local h = if row == 1 then UDim.new(1, -2 * my) else UDim.new(0, rowHeight)
			image.Position = UDim2.new(x.Scale, x.Offset, y.Scale, y.Offset)
			image.Size = UDim2.new(w.Scale, w.Offset, h.Scale, h.Offset)
		end
	end
	container:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	container.Parent = target
	target.BackgroundTransparency = 0
	target.BackgroundColor3 = FILL_COLORS[state]
	return container
end

-- Zmiana stanu elementu z obwódką: obrazy kawałków i kolor wnętrza.
local function setBorderState(target: GuiObject, skin: Frame, state: string)
	for _, piece in skin:GetChildren() do
		if piece:IsA("ImageLabel") then
			piece.Image = FRAMES[state]
		end
	end
	target.BackgroundColor3 = FILL_COLORS[state]
end

-- Skórka na istniejącej ramce (karty slotów): tworzy ją przy pierwszym wywołaniu, potem tylko zmienia stan.
function Theme.skin(frame: GuiObject, state: string): ImageLabel
	local skin = frame:FindFirstChild("Skin") :: ImageLabel?
	if skin == nil then
		skin = attachSkin(frame, state, panelScale)
	end
	assert(skin, "skin")
	skin.Image = FRAMES[state]
	return skin
end

-- Stan przycisku z atrybutów (Disabled > Selected > Pressed > Hover > Base).
local function refreshButtonSkin(button: GuiObject)
	local skin = button:FindFirstChild("Skin") :: Frame?
	if skin == nil then
		return
	end
	local state = if button:GetAttribute("Disabled") == true
		then "Disabled"
		elseif button:GetAttribute("Selected") == true then "Selected"
		elseif button:GetAttribute("Pressed") == true then "Pressed"
		elseif button:GetAttribute("Hover") == true then "Hover"
		else (button:GetAttribute("Base") :: string? or "Default")
	setBorderState(button, skin, state)
end

-- Ikona 16×16 (UiV3.Icon) skalowana tylko całkowicie: rozmiar w pikselach = 16 × scale.
function Theme.icon(name: string, scale: number?): ImageLabel
	local size = UiV3.IconSize * math.max(1, math.floor(scale or 1))
	local icon = PixelImage.label(ICONS[name], UDim2.fromOffset(size, size))
	icon.Name = `Icon{name}`
	return icon
end

-- Panel: zewnętrzna ramka (tło, obramowanie, klamry) + wewnętrzny `content` na elementy i layout.
-- Klamry są w ramce, a nie w content, żeby UIListLayout ich nie przesuwał.
function Theme.panel(size: UDim2, position: UDim2?, anchor: Vector2?): (Frame, Frame)
	local panel = Instance.new("Frame")
	panel.Size = size
	panel.Position = position or UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	panel.BackgroundTransparency = 1
	panel.BorderSizePixel = 0
	attachSkin(panel, "Panel", panelScale)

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
	button.BorderSizePixel = 0
	button.Text = Theme.spaced(text)
	button.FontFace = Theme.HeadingFont
	button.TextColor3 = Theme.Colors.Text
	button.TextScaled = true
	button.TextWrapped = false -- długi podpis się zmniejsza, nie łamie na drugą linię
	button:SetAttribute("Base", if variant == "danger" then "Danger" else "Default")
	attachBorder(button, if variant == "danger" then "Danger" else "Default")

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 18
	constraint.MinTextSize = 8
	constraint.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local function setFlag(name: string, value: boolean)
		button:SetAttribute(name, value)
		refreshButtonSkin(button)
	end
	button.MouseEnter:Connect(function()
		setFlag("Hover", true)
	end)
	button.MouseLeave:Connect(function()
		button:SetAttribute("Pressed", false)
		setFlag("Hover", false)
	end)
	button.SelectionGained:Connect(function() -- pad / klawiatura: fokus wygląda jak najechanie
		setFlag("Hover", true)
	end)
	button.SelectionLost:Connect(function()
		setFlag("Hover", false)
	end)
	button.MouseButton1Down:Connect(function()
		setFlag("Pressed", button.Active)
	end)
	button.MouseButton1Up:Connect(function()
		setFlag("Pressed", false)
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

-- Przycisk z samą ikoną 16×16 (strzałki wyboru w kreatorze).
function Theme.iconButton(icon: string, size: UDim2, onClick: () -> ()): TextButton
	local button = Theme.button("", size, onClick)
	button.Name = icon
	local image = Theme.icon(icon)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.ZIndex = 2
	image.Parent = button
	return button
end

-- Wyłączony przycisk: nie reaguje i jest przygaszony.
function Theme.setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.TextTransparency = if enabled then 0 else 0.6
	button:SetAttribute("Disabled", not enabled)
	refreshButtonSkin(button)
end

-- Zaznaczony przycisk (wybrana opcja): skórka Selected; pola bez skórki (próbki kolorów) dostają czerwoną ramkę.
function Theme.setSelected(button: GuiObject, selected: boolean)
	if button:FindFirstChild("Skin") then -- przyciski z Theme.button: zaznaczenie to skórka ze znacznikiem rombu
		button:SetAttribute("Selected", selected)
		refreshButtonSkin(button)
		return
	end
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
	box.BorderSizePixel = 0
	attachBorder(box, "Input", 14)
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

	box.Focused:Connect(function()
		setBorderState(box, box:FindFirstChild("Skin") :: Frame, "Hover")
	end)
	box.FocusLost:Connect(function()
		setBorderState(box, box:FindFirstChild("Skin") :: Frame, "Input")
	end)

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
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
