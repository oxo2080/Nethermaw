# Krawędź — zejście stokiem do Jasnego Gaju

19.12.2026 · Wariant do oceny · [[15_Jasny_Gaj_V2]] · [[01_Swiat_i_Otchlan]]

![Zejście](../Modele/Mapa_V3/Panorama.png)

## Przebieg

Gracz wychodzi z placu na wschód. Pierwszy zakręt prowadzi w prawo na niższą półkę pod miastem. Po przejściu wzdłuż skalnej ściany drugi zakręt odbija w lewo i otwiera drogę do namiotów. Wracając, gracz widzi te same lampy i drewniane poręcze. Droga jest częścią jednej siatki zbocza. Mosty, waga i świecąca brama pozostały w poprzednich wariantach.

| Punkt | X | Y | Z | Głębokość |
|---|---:|---:|---:|---:|
| Plac gildii | −55 | 0 | 0 | 0 m |
| Wschodni zakręt | 74 | −24,2 | 34 | 6,8 m |
| Środkowy odcinek | −5 | −48 | 70 | 13,4 m |
| Zachodni zakręt | −74 | −67,1 | 95 | 18,8 m |
| Obóz | 49 | −96 | 134 | 26,9 m |

Współrzędne w studach w osiach gry. Długość osi drogi wynosi 459,4 studa, czyli 128,6 m. To początek warstwy o głębokości 150 m. Dalsza propozycja to zejście przez szczelinę pod obozem do doliny potoku, gdzie ścieżka rozdziela się na dłuższe łagodne zejście i krótszą trasę po skalnych stopniach.

![Widok z drogi](../Modele/Mapa_V3/Descent.png)

## Oprawa

Przygaszona paleta, rozdrobniony żwir, ostre iglaki, szare skały i światło lamp. Drobne ziarno i nierówności materiałów są proceduralne w Blenderze. GLB ma kolory bazowe i geometrię. Mgła, światła i proceduralne wykończenie wymagają odtworzenia w silniku. Pozostawiono uproszczone kształty low poly.

## Dla Claude’a po zatwierdzeniu wariantu

> Użyj Modele/Mapa_V3/Brink.glb i Route.json w osobnej kopii testowej. Nie łącz wersji V2 i V3. Sprawdź Y placu i obozu. Dla Hillside odwzoruj powierzchnię stoku, bez jednej wypukłej bryły obejmującej całą górę. Pomiń kolizje Gravel, Verge, Horizon i Ridges. Sprawdź bieg w obie strony bez skakania, kamerę przy nawrotach, skrzydła, widoczność szlaku oraz koszt renderowania lasu na telefonie. Nie publikuj zmian.

Test w Blenderze obejmuje 5355 pomiarów wysokości w osi i po 2 study na boki z tolerancją 0,45 studa. Brak przekroczeń. Test nie symuluje fizyki postaci. Plik map.py uruchamiaj w nowej sesji, ponieważ zastępuje scenę i pliki wynikowe.
