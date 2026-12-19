--!strict
-- Ruch pasywny dekoracji ras w grze (Controllers/PassiveMotionController, Util/PassiveMotion). Dane ścieżek: Config/PassiveMotion.
return table.freeze({
	ActiveDistance = 80, -- dalej niż tyle studów od kamery dekoracje stoją w spoczynku (oszczędza CPU)
	ScanInterval = 1, -- co ile sekund klient sprawdza, czy postać dostała nowy wygląd (folder Look)
	PhaseStep = 0.37,
	-- Losowanie wariantu (20_Zywe_R6.md): do odpowiedzi serwera pasek kręci się ze stałą prędkością, potem wyhamowuje.
	Draw = table.freeze({
		SearchSpeed = 12, -- nazw na sekundę, zanim przyjdzie wynik
		SpinSpeed = 5.2, -- rad/s obrotu podglądu postaci w tej samej fazie
		ScrollSeconds = 2.95, -- całkowity czas przewijania od kliknięcia
		MinDecelSeconds = 1.4, -- wyhamowanie trwa co najmniej tyle (gdy serwer odpowiedział późno)
		Ease = 2.4, -- krzywa wyhamowania: 1 - (1 - t)^Ease
		RevealSeconds = 0.37, -- błysk przy pokazaniu wyniku
		TimeoutSeconds = 20, -- brak odpowiedzi serwera: przywracamy poprzedni stan
	}), -- przesunięcie fazy między postaciami (s na jednostkę UserId), żeby nie machały jednocześnie
})
