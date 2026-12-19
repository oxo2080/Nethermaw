--!strict
-- Stałe przesunięcie pionowe nasad czułków V2 (Modele/Dopasowanie_R6/Fit.json, pole quickY; Dokumentacja/22_Mocowania_R6.md).
-- Działa przy KAŻDEJ fryzurze (także z włosami) i ZASTĘPUJE Config/BaldFitV3 dla tych trzech siatek — nie sumować.
-- Dodawane do środka z Config/RacePiecesV2 jeden raz, tylko dla szablonów V2 (nie dla awaryjnych RacePieces), bez zmiany rozmiaru.
return table.freeze({
	["01_Hat_Diadem"] = -0.152,
	["02_Hat_Czulki"] = -0.2242,
	["04_Hat_Zuwaczki"] = -0.2242,
	["06_Hat_Pierzaste_czulki"] = -0.2242,
	["07_Hat_Korona_Tkacza"] = -0.2766,
	["08_Hat_Zuwaczki"] = -0.1492,
	["09_Hat_Czulki"] = -0.1492,
})
