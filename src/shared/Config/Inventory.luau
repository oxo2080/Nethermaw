--!strict
-- Stałe ekwipunku, paska szybkiego dostępu, wody i obozowisk (04 §2, 01 §6–7). Wartości startowe do balansu.

return table.freeze({
	Slots = 20, -- maks. liczba stosów w plecaku
	HotbarSlots = 6, -- klawisze 1–6

	-- Ciężar (01 §7, 04 §3): do SoftWeight bez kar, potem ruch spada liniowo do MinMoveMult przy MaxWeight; powyżej MaxWeight nie da się nic dodać.
	-- shortcut: wpływ ciężaru na narastanie Klątwy Wynurzenia dojdzie z AscensionCurseService (jeszcze go nie ma).
	SoftWeight = 25,
	MaxWeight = 40,
	MinMoveMult = 0.7,

	-- Woda: od tej warstwy napełniony bukłak jest skażony (01 §7); skażona woda zatruwa z taką szansą (wymioty).
	DirtyWaterFromLayer = 3,
	DirtyWaterVomitChance = 0.5,

	-- Obozowisko i źródła wody (CampService): odległość interakcji liczona na serwerze (z zapasem na opóźnienie).
	CampInteractDistance = 16,
	RestHoldSeconds = 3, -- tyle trzeba przytrzymać „Rest”; puszczenie przerywa odpoczynek
	CookHoldSeconds = 1,
	FillHoldSeconds = 1.5,
	PromptDistance = 10, -- z jakiej odległości widać podpowiedź
	RestCooldown = 5, -- odstęp między odpoczynkami jednego gracza (s)

	-- Wygasanie wiadomości na ekranie (sekundy).
	NoticeSeconds = 3.5,
})
