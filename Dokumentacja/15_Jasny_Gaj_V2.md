# Jasny Gaj — Brama Słońca

19.12.2026 · Projekt w Blenderze · Poprzednia wersja [[14_Mapa_Krawedz]]

![Widok z obozu na zachód](../Modele/Mapa_V2/Passage.png)

## Co wynika z filmu

Referencją był przesłany poradnik „The ONLY Leveling Guide You NEED In 3 Minutes! Calamity”. Analiza dotyczy obrazu.

| Fragment | Obserwacja | Decyzja dla Nethermaw |
|---|---|---|
| 0:03–0:11 | Potężne pnie i stożkowe iglaki w chłodnym tle dają poczucie skali. | Warstwowe korony, odsłonięte korzenie i niższe iglaki na tarasach. |
| 1:10 i 1:31 | Ciemne, półprzezroczyste okna skupiają wzrok na statystykach i przedmiotach. | Pomysł do kolejnej makiety UI — przyciemniać otoczenie po otwarciu ekwipunku, zostawić środek widoku wolny w walce. |
| 1:52–2:06 | Jasne powierzchnie mocno odcinają się od boków skalnych półek. | Zastosować kontrast trawa–skała i stopnie o różnych wysokościach. Zostawić szeroką drogę do walki. |
| 2:24 | Kwiaty, świetlne drobiny i bramy na drugim planie pomagają odczytać głębię. | Żółte i błękitne kwiaty po bokach drogi, ciepły pył oraz przerwany pierścień z kryształem. Znak rombu łączy bramę z wagą i gildią. |

## Droga od ogniska

Z obozu gracz obchodzi ogień od północy, idzie pod łukiem i dochodzi do skraju polany. Nowy fragment ma około 101 studów długości. Zachowuje poziom Y = −36. Następny odcinek może schodzić za zachodnim lasem. Brama jest punktem orientacyjnym, jej działanie nie zostało ustalone.

![Powrót do obozu](../Modele/Mapa_V2/Meadow.png)
![Układ terenu](../Modele/Mapa_V2/Plan.png)

## Dla Claude’a po zgodzie na test

> Pracuj w kopii testowej. Użyj Modele/Mapa_V2/Brink.glb i Route.json. Sprawdź szerokość mostu 11,5 studa i poziom placu Y = 0. Wyłącz kolizje dekoracji Flowers, GrassTufts i Pollen. Dla trasy przygotuj proste kolizje. Sprawdź przejście w obu kierunkach z szerokimi skrzydłami i kamerą na telefonie. Porównaj widoczność ogniska i rombu z Meadow.png oraz Passage.png. Oświetlenie i mgłę odtwórz osobno. Przetestuj koszt kwiatów i zastąp statyczny pył lekkim efektem cząsteczkowym, jeżeli będzie potrzebny ruch. Bez publikacji.

## Stan techniczny

Brink.blend zawiera pięć kamer. GLB po ponownym imporcie ma 80 126 trójkątów, w tym 15 144 w grupie Flowers. To pierwsza grupa do uproszczenia przy optymalizacji. Model wykorzystuje proste kolory materiałów. Brakuje jeszcze drobnej faktury kamienia, kory i trawy widocznej w filmie. Oświetlenie, kamery i mgła należą do sceny Blendera. Generator map.py nadpisuje wyniki w swoim katalogu.

1776 pomiarów wysokości w Blenderze bez odchylenia powyżej 0,45 studa na osi i po obu stronach w odległości 2 studów. Test nie obejmuje ruchu postaci, pracy kamery, wydajności ani zachowania fizyki w grze.
