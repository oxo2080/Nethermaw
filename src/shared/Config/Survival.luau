--!strict
-- Głód i pragnienie (01_Swiat_i_Otchlan.md §7). GDD podaje progi i skutki, ale nie tempo ani siłę kar — te liczby to wartości
-- startowe do balansu. Paski 0–100 w danych postaci (hunger, thirst).

return table.freeze({
	TICK_SECONDS = 1, -- jak często serwer przelicza przetrwanie

	-- Czas, w którym pełny pasek spadłby do zera przy mnożniku 1 (minuty gry).
	HungerMinutes = 45,
	ThirstMinutes = 30,

	LowThreshold = 25, -- poniżej tej wartości: status Głodny / Spragniony

	-- Mnożnik tempa wg warstwy (01 §7: warstwa 1 ×1,0 … warstwa 6 ×2,0). Krawędź (0) nie jest w GDD — przyjęte ×1.
	LayerDrain = table.freeze({
		[0] = 1,
		[1] = 1,
		[2] = 1.2,
		[3] = 1.4,
		[4] = 1.6,
		[5] = 1.8,
		[6] = 2,
	}) :: { [number]: number },
	CombatDrain = 1.5, -- w walce (znacznik walki) paski spadają szybciej
	SwimDrain = 1.5, -- w wodzie też; sprintu jeszcze nie ma w kodzie

	-- Skutki niskich pasków.
	NaturalRegenPerSecond = 0.3, -- HP/s poza walką, gdy nie jesteś Głodny (liczba nie z GDD)
	StarvingHpLossPerSecond = 0.5, -- Głód = 0
	BothEmptyHpLossPerSecond = 1.5, -- oba = 0: utrata HP przyspiesza
	StarvingMaxHealthMult = 0.8, -- Głód = 0: −max HP
	ThirstyStaminaRegenMult = 0.6, -- Pragnienie < 25%: wolniejsza regeneracja staminy
	DehydratedMaxStaminaMult = 0.8, -- Pragnienie = 0: −max staminy
	DehydratedMoveMult = 0.8, -- Pragnienie = 0: spowolnienie ruchu
	VomitFraction = 0.5, -- wymioty: −50% obu pasków (01 §7)
	RespawnFill = 50, -- po śmierci paski wracają przynajmniej do tej wartości (GDD nie mówi; bez tego śmierć z głodu zapętlałaby się)

	BaseWalkSpeed = 16, -- domyślna prędkość Humanoida; statystyka WalkSpeed ras i Brzemion mnoży tę wartość
})
