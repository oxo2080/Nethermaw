--!strict
-- Podarcie ubrań od otrzymanych obrażeń (Dokumentacja/08, §2). Czysto wizualne: nie zmienia statystyk.
-- Progi to propozycja do testów balansu (do poprawienia przez właściciela).
return {
	-- Skumulowana utracona część maks. HP (suma strat ÷ maks. HP w chwili trafienia), od której obowiązuje stan 1, 2 i 3.
	Thresholds = { 0.20, 0.45, 0.75 },
	MaxState = 3,
}
