--!strict
-- ID produktów Robloxa (04_Rzemioslo_i_Postac.md §7). Developer Products kupowane wielokrotnie.
-- Ceny są ustawione w Creator Hub; tu tylko do wyświetlenia — przy zmianie ceny zmienić w obu miejscach.

export type SpinPack = { id: number, spins: number, price: number }

return table.freeze({
	ExtraSlot = 3745035880, -- „Extra Character Slot”, 100 Robux: +1 slot postaci (do 6)
	-- Paczki spinów wariantu (płatne losowanie → PolicyService, szanse widoczne w kroku Variant). Pierwsza = najtańsza.
	SpinPacks = table.freeze({
		table.freeze({ id = 3745066951, spins = 5, price = 30 }),
		table.freeze({ id = 3745066957, spins = 20, price = 99 }),
		table.freeze({ id = 3745066961, spins = 60, price = 249 }),
	}) :: { SpinPack },
})
