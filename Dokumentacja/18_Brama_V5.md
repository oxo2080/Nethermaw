# V5 — Brama przeciwwag i kreator

19.12.2026 · Wariant do oceny · [[17_Szlak_V4]] · [[04_Rzemioslo_i_Postac]]

![Widok w stronę miasta](../Modele/Mapa_V5/Pass.png)

## Co widać w filmach Calamity

Obejrzałem próbki obrazu z lokalnych kopii obu nagrań. Podane czasy pozwalają wrócić do kadrów. Ze zdjęć można odczytać kompozycję, ale nie podział na części w Studio, materiały źródłowe ani kolizje.

| Nagranie i czas | Obserwacja | Zastosowanie w Nethermaw |
|---|---|---|
| People keep saying… 0:06, 0:18, 0:56 | Stopnie, kolejne bramy i iglaki prowadzą wzrok do budynku. Duże, proste powierzchnie mają fakturę. | Koło bramy kadruje wieżę Gildii. Schody biegną przy filarach, środek pozostaje gładki dla ruchu. |
| Ten sam film 0:12, 0:25 i 1:02 | Wózek i drewno przy ścianach, przejrzysty środek drogi, dachy ponad placem. | Narzędzia przy nawrocie, pusta oś traktu. Kolejna próba może dodać przejście po dachach. |
| 0:30–0:34 | Po lewej kategorie i kafle, po prawej duża postać. Zmieniają się włosy, usta i strój. | Miniatury rzeczywistej fryzury na wybranym modelu. |
| The ONLY Leveling Guide… 0:20–0:32 | Oświetlony awatar pośrodku, ciemne karty po bokach, etapy u góry. | Wybór po lewej, postać w kręgu, po prawej szanse i premia. |
| 1:03, 1:24, 1:34–1:56, 2:23 | Panele statystyk i ekwipunku, areny z szerokich półek, wielkie pnie, chłodna perspektywa powietrzna. | Tarasy skalne i cisy nadają skalę. Do HUD warto przenieść oszczędne obramowania i zostawić wolny środek walki. |

Pełnego menu startowego ani reguł losowania nie ustalałem z tych ujęć. Menu bazuje na GDD, krąg na kole bramy. Nie wyciągałem zasobów z filmów.

## Pliki i testy

- W folderze Modele/Mapa_V5 są Brink.blend, Brink.glb, Route.json, Check.json i trzy rendery. Generator map.py korzysta z pięciu plików CC0 w Mapa_V4/textures, pochodzenie w [[17_Szlak_V4]]. Blender 5.3 w tle, najpierw map.py, potem check.py. Roughness 0,96, Specular IOR Level 0,06 w Blenderze. Podgląd mgły, kamery i lampy pozostają w scenie. Sprawdzić światło osobno po imporcie.
- Eksport ma 290 431 trójkątów, 43 teksturowane prymitywy z UV i pięć osadzonych obrazów. Obrys terenu bez wewnętrznych otwartych krawędzi. Route.json identyczny bajtowo z V3 i V4. 609 punktów, długość 128,64 m, spadek 26,88 m. Przed eksportem i po imporcie po 5355 promieni na osi i 2 study na boki. Maksymalna różnica po imporcie 0,158 studa przy tolerancji 0,45. Test nie obejmuje bocznych schodów, kolizji kapsuły, wydajności ani zachowania kamery gracza.
- UI/Nethermaw.html otwiera się lokalnie razem ze style.css, R*.png oraz ../Pass.png. Play → Slot 02 → wybór rasy, włosów i Reroll. Keep draft zachowuje jeden szkic do przeładowania. Slot 01 to przykładowa karta, dwa dalsze są dekoracyjne. Kod BRINK demonstruje tylko komunikat. Settings pozwala skrócić ruch. Portrety R6 z portraits.py wykorzystują trzy fryzury z assets/hair i uproszczone cechy. To wycinek kreatora bez pełnego przepływu brzemion, imienia i stroju.
- node Modele/Mapa_V5/UI/test.cjs sprawdza składanie sześciu widoków, 36 kombinacji i po 100 kontrolowanych losowań w obu trybach ruchu na zastępczych elementach DOM. Nie jest to test wizualny. Uruchomienie lokalnego HTML w przeglądarce testowej było zablokowane. Sprawdzić szczególnie szerokości 390, 850 i 1366 px.
- UI/Spin.mp4, Menu_Concept.png i Creator_Concept.png to osobne ilustracje koncepcji z spin.ps1. Film 1280 × 720, 24 kl./s, 4,5 s ma ustalony finał Shadowpelt. HTML losuje wynik przed animacją, zmienia portret i hamuje przez 2,9 s. Startowe warianty w demie ustawiono do prezentacji.

![Koncepcja kreatora](../Modele/Mapa_V5/UI/Creator_Concept.png)

## Dla Claude’a

Po akceptacji zachowaj pełny przepływ z GDD 04. Rasa i linia są wyborem. Pierwszy wariant pobierz ze szkicu serwera. Kolejne wyniki i koszty muszą pochodzić z serwera, z blokadą podwójnego kliknięcia i przywróceniem stanu po przerwaniu animacji. Nie przenoś Math.random ani kodu BRINK do gry. Szanse 40/30/20/10 i opisy czytaj z Races oraz Strings. Pokazuj prawdziwy model R6, także dedykowane głowy. W prototypie Beastkin ma tylko linię Lupine. Przed decyzją o imporcie sprawdź koszt lasu i widoczność gracza pod przeciwwagami. W tej iteracji nie zmieniono Studio, src ani balansu.

## Propozycje wariantów do dyskusji

Najpierw jako alternatywne wyglądy bez zmian szans i statystyk. Nazwy robocze, bez wpisu do słownika do czasu decyzji.

| Rasa | Wariant A | Wariant B |
|---|---|---|
| Human | Coal Scribe — linie węgla na palcach układają się w mapę | Bellmarked — ślad pękniętego dzwonu za uchem |
| Beastkin | Frostmane — jasne końce sierści i szron na uszach | Cinderstripe — pręgi jak spękany żar |
| Deepborn | Echo-Eye — drugi pierścień źrenicy reaguje na gwizdek | Inkvein — ciemne żyły wychodzą spod kołnierza |
| Tideborn | Glassfin — przejrzyste płetwy z jasnymi żebrami | Brinecrest — grzebień z kryształów soli |
| Insectoid | Lacquerwing — karminowe brzegi pancerza | Ashwing — wzór popiołu na skrzydłach ćmy |
| Mycelian | Sporebell — małe owocniki w kształcie dzwonków | Foxfire — turkusowe blaszki kapelusza |
| Florakin | Thornwake — ciernie owijają jedno ramię | Winterbud — zamknięte białe pąki |
| Crystalkin | Smokeglass — grafit z miedzianym rdzeniem | Faultline — złota szczelina przecina maskę |

## Pierwsza wyprawa do prototypowania — pusty kosz

Przy bramie gracz słyszy trzy uderzenia. Przy wyciągarce znajduje zerwaną linkę sygnałową. Po naprawie z dołu wraca odpowiedź, choć w koszu leży tylko gwizdek. Nagrodą jest trop zaginionej ekipy i możliwość odesłania jednej paczki. Droga piesza pozostaje otwarta.

1. Inspiracja Made in Abyss — kosz transportuje próbki. Gracz nadal musi sam zaplanować powrót i uwzględnić Klątwę Wynurzenia.
2. Inspiracja Fullmetal Alchemist BH — na wadze warsztatu widać, ile metalu brakuje do zapadki. Można rozłożyć zapasowy grot albo poszukać złomu pod schodami. Oba wybory zużywają faktyczny materiał.
3. Inspiracja motywem wszechstronnego bohatera z Jack of All-Trades — tropiciel znajduje linę, kowal naprawia ząb, alchemik usuwa rdzę. Samotny gracz może wykonać wszystkie czynności podstawowymi narzędziami, specjalizacja oszczędza czas.
4. Czytelność starcia — kiedy kosz rusza, wrogowie nadchodzą z jednego widocznego tarasu. Drganie przeciwwagi i głuchy stuk poprzedzają wejście przeciwnika. Zostawić otwarte wyjście na szlak.
