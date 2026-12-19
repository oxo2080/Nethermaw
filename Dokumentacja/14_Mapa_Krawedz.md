# Krawędź — pierwsze zejście

19.12.2026 · Aktualny wariant w Blenderze — [[16_Szlak_V3]] · [[00_Aktualny_Cel]] · [[01_Swiat_i_Otchlan]] · [[03_Alchemia_i_Magia]]

Poniższy opis dotyczy V1. Wersja [[15_Jasny_Gaj_V2]] zachowuje mosty. W V3 zejście prowadzi po stoku.

![Widok kotliny](../Modele/Mapa_V1/Panorama.png)

## Kierunek

Z Made in Abyss bierzemy wrażenie wysokości. Przy zejściu widać kolejną półkę, a przy powrocie szczyt wieży wskazuje miasto. Z Fullmetal Alchemist Brotherhood bierzemy koszt przemiany materii. Waga przy rozwidleniu pokazuje tę zasadę przez dwa szale i ładunek kryształów. Własny znak stacji to romb między pierścieniami. Powtarza się na sztandarach gildii. Mosiądz, drewno i jasny tynk łączą miasto z maszyną. Kanciaste skrzynie, bruk i deski dają delikatny efekt voxelowy.

## Trasa

Współrzędne w studach w osiach gry. Jeden stud odpowiada 0,28 m. W Blenderze pionem jest Z. Przeliczenie na grę to (X, Z, −Y).

| Miejsce | X | Y | Z |
|---|---:|---:|---:|
| Plac gildii, proponowany start na poziomie gruntu | -55 | 0 | 0 |
| Pierwszy most | -18 | 0 | 0 |
| Wejście na stację | 34 | -18 | 0 |
| Środek wagi | 45 | -18 | 0 |
| Drugi most | 45 | -18 | 11 |
| Skraj Jasnego Gaju | 45 | -36 | 57 |
| Obóz | 45 | -36 | 83 |

Około 189 studów marszu i 10,08 m różnicy wysokości. Jasny Gaj sięga do 150 m głębokości, więc to dopiero wejście. Mosty mają 11,5 studa szerokości razem z poręczami. Budynki to fasady, woda i ogień są statyczne. Ognisko nie resetuje jeszcze rozdarć.

## Propozycje do oceny

- **Skrót z przeciwwagą.** Z obozu widać zerwany kamienny łuk. Gracz kładzie na wadze gruz tego samego rodzaju i o masie brakujących stopni. Gruz znika z szali, a schody do bocznej półki powstają z tej samej materii. Rozłożenie schodów oddaje gruz. Podstawowe zejście pozostaje dostępne. W V1 stoi sama waga.
- **Wickjaw w Zmierzchowym Borze.** Zostawić czytelną sylwetkę żuka i rogi klinujące się w drzewie. Dodać asymetryczne płytki rudy na pancerzu. Po zderzeniu odpada jedna płytka i odsłania świecącą grzybnię. Żuk odbudowuje ją dopiero po zebraniu minerału. To pomysł na następny model. Wickmoss i Echo Shelf również zostają w drugiej warstwie.
- **Następny fragment.** Poprowadzić ścieżkę za wodospad. Z wnętrza skały pokazać przez szczelinę światła miasta wysoko nad graczem. Zanim powstanie kolejna osada, sprawdzić, czy gracz umie wrócić bez strzałki HUD.

## Dla Claude’a po zgodzie na test

> Użyj osobnego miejsca testowego. Pliki są w Modele/Mapa_V1. Zaimportuj Brink.glb i sprawdź szerokość mostu oraz różnicę wysokości według Route.json. GLB ma już skalę metryczną. Ustaw poziom placu na Y = 0. Pomiń Depth, FarCliffs i DistantRim w kolizjach. Dla każdej platformy oraz obu pochylni przygotuj osobne proste kolizje. Sprawdź wejście i zejście bez skoku, krawędzie, powrót, kamerę przy rogach i skrzydłach oraz widok na telefonie. Odeślij zrzuty z placu, stacji i obozu. Bez publikacji, aktywowania potworów ani zmian zapisu postaci.

## Kontrola

Brink.blend zawiera kamery, światła i mgłę. Brink.glb zawiera geometrię i materiały. Generator map.py uruchamiaj w nowej sesji Blendera, ponieważ zastępuje scenę i pliki wynikowe. Wersję po ręcznych poprawkach zapisz pod inną nazwą.

Test w Blenderze sprawdził 1158 pionowych promieni na osi trasy i 2 study po obu stronach. Brak odchyleń od poziomu trasy większych niż 0,45 studa. Do sprawdzenia w silniku pozostają fizyka, kamera, wydajność oraz kolizje poza trasą.
