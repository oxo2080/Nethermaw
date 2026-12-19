--!strict
-- Stałe walki (02_Walka_i_Implanty.md). Wszystkie czasy w sekundach, wartości startowe do balansu.

export type ComboStep = { damage: number, windup: number, recovery: number, knockback: number? }
export type Weapon = {
	staminaCost: number, -- koszt jednego zamachu
	range: number, -- zasięg w studach przed postacią
	halfAngle: number, -- połowa kąta „stożka” trafienia (stopnie)
	comboWindow: number, -- tyle czasu po ciosie na kolejny cios serii, inaczej seria się zeruje
	combo: { ComboStep }, -- ostatni krok to Kopnięcie Kończące
}

return table.freeze({
	TAG_SECONDS = 15, -- znacznik walki trwa tyle po ostatnim ciosie; wyjście z gry w tym czasie = śmierć
	TICK_SECONDS = 0.1, -- jak często serwer odświeża atrybuty widoczne dla klienta (stamina, rytm)

	-- Pięści są domyślne; założona broń z ekwipunku (Items.weaponId) wybiera wpis stąd (Cios Mocy będzie per broń).
	DefaultWeapon = "Fists",
	Weapons = table.freeze({
		Fists = {
			staminaCost = 4,
			range = 6,
			halfAngle = 55,
			comboWindow = 1.1,
			combo = {
				{ damage = 6, windup = 0.22, recovery = 0.3 },
				{ damage = 6, windup = 0.22, recovery = 0.3 },
				{ damage = 7, windup = 0.25, recovery = 0.35 },
				{ damage = 9, windup = 0.3, recovery = 0.8, knockback = 45 }, -- Kopnięcie Kończące: odrzuca, po nim odpoczynek
			},
		},
		-- Zardzewiały miecz (broń startowa Rekruta): wolniejszy i droższy w staminie niż pięści, ale dłuższy zasięg i mocniejszy.
		RustySword = {
			staminaCost = 6,
			range = 7,
			halfAngle = 50,
			comboWindow = 1,
			combo = {
				{ damage = 9, windup = 0.3, recovery = 0.38 },
				{ damage = 9, windup = 0.3, recovery = 0.38 },
				{ damage = 11, windup = 0.34, recovery = 0.42 },
				{ damage = 13, windup = 0.4, recovery = 0.9, knockback = 40 },
			},
		},
	}) :: { [string]: Weapon },

	Stamina = table.freeze({
		regenPerSecond = 14,
		regenDelay = 1.2, -- po każdym wydatku staminy regeneracja rusza dopiero po tym czasie
	}),

	Rhythm = table.freeze({
		max = 100,
		perHit = 8, -- przyrost za trafienie i za bycie trafionym (blok liczy się tylko atakującemu)
		decayDelay = 3, -- po tylu sekundach bez kontaktu Rytm zaczyna spadać
		decayPerSecond = 4,
		knockbackCost = 100 / 3, -- Odrzut wymaga min. 1/3 paska (02 §3a)
	}),

	Dodge = table.freeze({
		staminaCost = 15,
		iframes = 0.25, -- klatki nietykalności (02 §2)
		duration = 0.4, -- tyle trwa cały unik; w tym czasie nie da się atakować
		cooldown = 1,
		speed = 55, -- prędkość zrywu, wykonuje ją klient po potwierdzeniu serwera
		launchSeconds = 0.22, -- jak długo klient trzyma prędkość zrywu
	}),

	Block = table.freeze({
		staminaPerDamage = 2, -- blok pochłania obrażenia kosztem staminy, nie HP
		guardBreakStun = 1, -- Złamanie Gardy: ogłuszenie i Krytyk w następny cios (02 §3)
		reenterStamina = 10, -- tyle staminy trzeba mieć, by wrócić do Bloku, gdy klawisz jest dalej wciśnięty
	}),

	Feint = table.freeze({
		staminaCost = 5,
		recovery = 0.2,
	}),

	HitStun = 0.3, -- trafienie przerywa zamach i blokuje akcje na chwilę
	CriticalMultiplier = 1.5,
	CriticalWindow = 3, -- sekundy, przez które po Złamaniu Gardy czeka Krytyk -- Krytyk po Złamaniu Gardy

	Knockback = table.freeze({ -- Odrzut (G)
		radius = 12,
		stun = 0.6, -- ogłuszenie odepchniętych
		selfStun = 1, -- kara dla rzucającego, gdy nikogo nie ruszył albo wszystko zablokowano
		force = 60,
	}),

	-- Warstwy, na których gracze nie ranią graczy. Założenie: Krawędź to „strefa bezpieczna” (01 §2); zasad PvP w GDD nie ma.
	PvpSafeLayers = table.freeze({ [0] = true }) :: { [number]: boolean },

	-- Limit zapytań na gracza: ratePerSec żetonów na sekundę, `burst` naraz.
	IntentRate = 12,
	IntentBurst = 12,
})
