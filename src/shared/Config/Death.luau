--!strict
-- Kara za śmierć zależna od warstwy (01_Swiat_i_Otchlan.md §6). Wartości do balansu.
-- currencyLoss: część noszonej waluty; packShare: część stosów z plecaka do torby; relics: czy wypadają relikty.

export type Penalty = { currencyLoss: number, packShare: number, relics: boolean }

local NONE: Penalty = { currencyLoss = 0, packShare = 0, relics = false }
local SHALLOW: Penalty = { currencyLoss = 0.1, packShare = 0, relics = false }
local MIDDLE: Penalty = { currencyLoss = 0, packShare = 0.3, relics = false }
local DEEP: Penalty = { currencyLoss = 0, packShare = 0.6, relics = true }

return table.freeze({
	ByLayer = table.freeze({
		[0] = NONE, -- Krawędź: strefa bezpieczna
		[1] = SHALLOW,
		[2] = SHALLOW,
		[3] = MIDDLE,
		[4] = MIDDLE,
		[5] = DEEP,
		[6] = DEEP,
	}) :: { [number]: Penalty },
})
