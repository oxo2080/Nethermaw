--!strict
-- Zmiana serwera (Dokumentacja/21_Interfejs_i_Serwery.md). Rejestr serwerów w MemoryStore: każdy serwer co PublishSeconds zapisuje
-- liczbę graczy, wpis wygasa po TtlSeconds. Liczby do ustawienia przez właściciela.
return table.freeze({
	MapName = "NethermawServers_v1",
	ListSize = 12, -- ile serwerów pokazać
	TtlSeconds = 60,
	PublishSeconds = 20,
	ChangeCooldown = 8, -- minimalna przerwa między próbami zmiany serwera (s)
	AttemptTimeout = 20, -- po tylu sekundach bez wyniku próba uznawana za nieudaną i odblokowywana (s)
	FullAt = 0.9, -- od tego udziału MaxPlayers serwer uznajemy za pełny
	-- Wyjście z wyprawy (zmiana postaci, menu główne, zmiana serwera z gry) tylko w bezpiecznym miejscu i poza walką.
	LeaveCampRadius = 60, -- w tej odległości (study) od obozowiska wolno wyjść
	LeaveSafeLayers = table.freeze({ [0] = true }), -- warstwy, na których wolno wyjść wszędzie (0 = Krawędź)
	LeaveCheckSeconds = 0.5, -- jak często serwer odświeża atrybut LeaveBlock gracza (UI go czyta)
})
