--!strict
-- Kara za śmierć na danych postaci (01_Swiat_i_Otchlan.md §6, liczby w Config/Death).
-- Wołana przy śmierci postaci i przy wyjściu z gry w walce (to też liczy się jako śmierć).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Death = require(ReplicatedStorage.Shared.Config.Death)

export type Result = { layer: number, currencyLost: number }

local DeathPenalty = {}

-- Zmienia dane postaci na miejscu.
-- shortcut: torby z przedmiotami jeszcze nie ma (packShare, relics) — przedmioty zostają w plecaku.
-- Dodać razem z torbą w świecie (00: „Śmierć i kary zależne od warstwy”).
function DeathPenalty.apply(character: { currency: number }, layer: number): Result
	local penalty = Death.ByLayer[layer] or Death.ByLayer[0]
	local lost = math.floor(character.currency * penalty.currencyLoss)
	character.currency -= lost
	return { layer = layer, currencyLost = lost }
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function DeathPenalty.selfTest(): number
	local failures = 0
	local function check(currency: number, layer: number, expected: number)
		local character = { currency = currency }
		DeathPenalty.apply(character, layer)
		if character.currency ~= expected then
			failures += 1
			warn(`[DeathPenalty] {currency} @ layer {layer}: {character.currency}, expected {expected}`)
		end
	end
	check(100, 0, 100) -- Krawędź: bez kary
	check(100, 1, 90)
	check(105, 2, 95) -- 10% z 105 = 10 (w dół)
	check(5, 1, 5) -- 0,5 → 0
	check(100, 3, 100) -- głębiej waluta zostaje (wypada plecak — jeszcze bez torby)
	check(100, 99, 100) -- nieznana warstwa = brak kary
	return failures
end

return DeathPenalty
