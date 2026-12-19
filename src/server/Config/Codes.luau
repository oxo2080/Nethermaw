--!strict
-- Kody nagród (04_Rzemioslo_i_Postac.md §0). TYLKO na serwerze — klient nie może podejrzeć niewydanych kodów.
-- Klucz = kod WIELKIMI LITERAMI. reward: "slot" (+1 slot postaci) albo "spins" (+amount spinów wariantu).
-- expiresAt: os.time() albo nil (bez końca).

export type Code = { reward: "slot" | "spins", amount: number?, expiresAt: number? }

-- shortcut: kod premierowy jest aktywny już teraz, do testów; przed premierą ustawić docelowy kod i ewentualną datę końca.
local CODES: { [string]: Code } = {
	NETHERMAW = { reward = "slot" },
}

return table.freeze(CODES)
