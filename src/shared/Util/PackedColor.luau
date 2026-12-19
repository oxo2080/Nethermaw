--!strict
-- Kolor zapisany jako jedna liczba całkowita 0xRRGGBB (DataStore przyjmuje liczby, nie Color3).
-- Używany dla własnych kolorów włosów i oczu z koła kolorów w kreatorze.

local PackedColor = {}

local MAX = 0xFFFFFF

function PackedColor.pack(color: Color3): number
	local r = math.clamp(math.round(color.R * 255), 0, 255)
	local g = math.clamp(math.round(color.G * 255), 0, 255)
	local b = math.clamp(math.round(color.B * 255), 0, 255)
	return r * 65536 + g * 256 + b
end

function PackedColor.unpack(value: number): Color3
	return Color3.fromRGB(value // 65536 % 256, value // 256 % 256, value % 256)
end

-- Walidacja wartości z klienta: liczba całkowita w zakresie (odrzuca NaN, ułamki, ±inf, tekst).
function PackedColor.isValid(value: unknown): boolean
	return typeof(value) == "number" and value == value and value % 1 == 0 and value >= 0 and value <= MAX
end

return PackedColor
