--!strict
-- Każdy obraz pixel-art w UI tworzymy tędy (CLAUDE.md §2): wygładzanie wyłączone.
-- Uwaga: właściwość to ResampleMode, ale enum to Enum.ResamplerMode (z „r”).

local PixelImage = {}

-- Wyłącza wygładzanie na istniejącym obrazie (np. zrobionym w Studio) i go zwraca.
function PixelImage.apply<T>(image: T): T
	local gui = image :: any
	gui.ResampleMode = Enum.ResamplerMode.Pixelated
	return image
end

local function setup(gui: ImageLabel | ImageButton, imageId: string, size: UDim2?)
	gui.Image = imageId
	gui.Size = size or UDim2.fromScale(1, 1)
	gui.BackgroundTransparency = 1
	gui.BorderSizePixel = 0
	gui.ScaleType = Enum.ScaleType.Fit -- skalowanie bez rozciągania proporcji
	gui.ResampleMode = Enum.ResamplerMode.Pixelated
end

-- Obraz bez interakcji (ikony, ramki, tła).
function PixelImage.label(imageId: string, size: UDim2?): ImageLabel
	local label = Instance.new("ImageLabel")
	setup(label, imageId, size)
	return label
end

-- Obraz-przycisk (np. ikona w ekwipunku).
function PixelImage.button(imageId: string, size: UDim2?): ImageButton
	local button = Instance.new("ImageButton")
	setup(button, imageId, size)
	button.AutoButtonColor = false
	return button
end

return PixelImage
