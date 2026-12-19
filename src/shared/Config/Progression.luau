--!strict
-- Poziomy, XP i punkty umiejętności (05_Drzewko_Umiejetnosci.md §1). Wartości do balansu.
-- Awans z poziomu n na n+1 kosztuje floor(XP_BASE · n^XP_EXPONENT + XP_FLAT) XP.

return table.freeze({
	MAX_LEVEL = 60,
	XP_BASE = 80,
	XP_EXPONENT = 1.5,
	XP_FLAT = 20,
	POINTS_EVERY_LEVELS = 5, -- punkty umiejętności na poziomach 5, 10, …, 60
	POINTS_PER_MILESTONE = 3,
	WHISTLE_PROMOTION_POINTS = 5, -- awans Gwizdka (Miedź, Srebro, Kość, Noc) — wołać SkillTreeService.grantPoints
	MAX_AWARD = 1000000, -- sufit jednorazowej nagrody XP: odrzuca błędne wartości z kodu walki / zadań

	-- Mnożnik XP z potworów wg warstwy (głębsze zejścia szybciej podnoszą poziom). Wartości dobrane na start.
	LayerXpMultiplier = table.freeze({
		[0] = 1,
		[1] = 1,
		[2] = 1.25,
		[3] = 1.5,
		[4] = 1.8,
		[5] = 2.2,
		[6] = 2.6,
	}) :: { [number]: number },
})
