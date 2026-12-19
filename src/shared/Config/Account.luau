--!strict
-- Stałe konta i slotów (04_Rzemioslo_i_Postac.md §0). Wspólne dla serwera i klienta — nic tajnego.

return table.freeze({
	MAX_SLOTS = 6,
	FREE_SLOTS = 1,
	STARTING_SPINS = 3, -- spiny wariantu dla nowego konta
	NAME_MIN = 3,
	NAME_MAX = 20,
	RESPAWN_DELAY = 5, -- sekundy od śmierci do odrodzenia
})
