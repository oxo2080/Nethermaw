# Nethermaw V3 — ślady wyprawy

19.12.2026 • projekt do oceny. Materiały są w `Modele/Nethermaw_V3/`. Otwórz `Przymiarka.html` lokalnie w przeglądarce. Podgląd porównuje V2 i V3, pozwala zmieniać stroje, przyjmować obrażenia, leczyć się i odpoczywać. Nie korzysta z danych gracza.

## Kierunek

Korzenie przypominające szczęki otaczają turkusową kroplę. Znak łączy dwie cechy świata — las rosnący w dół i niebezpieczną głębię. Jasna kość oznacza litery i czytelne krawędzie, zużyty mosiądz wyznacza ramy, turkus wskazuje aktywny wybór, czerwień ostrzega. Ten sam motyw wraca w małym znaku, narożnikach i na pancerzu żuka.

| Materiał | Decyzja | Co jeszcze ocenić |
|---|---|---|
| Menu.png | Logo i przyciski w cieniu po lewej. Latarnia po prawej przyciąga wzrok do drogi w dół. | Na telefonie umieścić przyciski na przyciemnionym tle pod logo. |
| Slots.png | Osobne stany zajętego, wolnego i zamkniętego miejsca. | W grze zachować dane postaci, ochronę usuwania i faktyczne ceny. |
| Outfit.png | Wybór po lewej, postać po prawej. | Płaski strój na planszy zastępuje na czas projektu obecny podgląd 3D. |
| Hud.png | HP, stamina i rytm u góry. Przetrwanie po lewej, XP i poziom przy dolnej krawędzi. | Pasek sześciu przedmiotów jest propozycją. Ikony w nim ilustrują układ. |
| Clothes/Stages.png | Wiersze od góry — rekrut, zbieracz, kowal, alchemik. Kolumny od lewej — stany 0–3. | Sprawdzić tył, boki, zgięcia rąk, oba tułowia i bardzo jasne oraz ciemne odcienie skóry. |

### Ubrania

W V2 identyczne jasne skosy powtarzały się na ubraniach jak deseń. V3 zostawia czysty strój bez zmian. Najpierw zbiera się brud i wycierają się włókna. Później pęka szew, a ubytek rośnie w tym samym miejscu. Przy ostatnim progu zostają pojedyncze nitki. Na torsie przebija ciemna podszewka. Na rękawach i kolanach są niewielkie prześwity. To tekstury, bez wycinania geometrii. Progi pozostają zgodne z Tear — 20%, 45%, 75% skumulowanych obrażeń. Leczenie nie usuwa śladów. Docelowy reset przy ognisku czeka na system odpoczynku.

## Propozycja spotkania w Zmierzchowym Borze

W `Forest/` są trzy autorskie modele GLB i wspólna plansza Forest.png. To prototypy statyczne, bez zachowań, animacji i statystyk. Nazwy i mechaniki do decyzji właściciela.

1. **Knotnica / Wickmoss** rośnie na wilgotnych pniach. Gracz uczy się rozpoznawać trzy jasne końce. Na ziemi można zebrać z niej knot do lampy. Wersja modelowa ma 200 trójkątów.
2. **Rogacz knotnik / Wickjaw** nosi podobną narośl. Kiedy gracz podejdzie, końce rozświetlają się kolejno, żuk przykuca i rozwiera żuwaczki. Gracz może sprowokować szarżę w pień i zaatakować odsłonięty bok. Dźwięk chityny oraz ruch odnóży zapowiadają atak również bez koloru. Model ma 1504 trójkąty i 13 części. Przed animowaniem ustawić osie szczęk i nóg.
3. **Wachlarz echa / Echo Shelf** reaguje na drgania. Po uderzeniu w pień turkusowa fala biegnie do następnej kępy i na moment odsłania bezpieczne przejście. Hałas może też zwabić żuka. Model ma 576 trójkątów.

Pierwszy test powinien odpowiedzieć na pytanie, czy gracz odróżnia roślinę od przynęty przed atakiem. Jeśli ginie bez ostrzeżenia, najpierw wydłużyć ruch szczęk i dodać odgłos. Jeśli żuk jest zawsze oczywisty, zmniejszyć stały blask oczu. Nie wprowadzać nowych nagród ani zmian ekonomii na etapie testu.

## Dalsze pomysły do wyboru

- [ ] Tło menu zmienia się wraz z najgłębszą odkrytą warstwą wybranego slotu. Logo i przyciski pozostają nieruchome.
- [ ] Przy ognisku po odpoczynku przez sekundę widać jasne ściegi. Później wraca czysta tekstura, bez osobnej waluty.
- [ ] Pierwszy pokonany rogacz odblokowuje w dzienniku szkic żuwaczek i wskazówkę o szarży w pień.

## Źródła i wnioski czterech zespołów badawczych

- [Roblox Classic Clothing](https://create.roblox.com/docs/avatar/classic-clothing) i [Saint11](https://saint11.art/pixel_art_articles/article2/) — szablon zachowuje zgodność z krojem R6, a ubytki powstają z grup pikseli zamiast jednolitego obrysu.
- [Xbox XAG 102](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102) i [XAG 112](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/112) — kontrast, kolejność nawigacji i rozróżnienie fokusu od zaznaczenia.
- [Steamworks Library Assets](https://partner.steamgames.com/doc/store/assets/libraryassets) i [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/app-icons) — tło oddzielone od napisu, osobny uproszczony znak. Inspiracje, nie wymogi Robloxa.
- [PTES — jelonek rogacz](https://stagbeetles.ptes.org/about-stag-beetles/) i [Woodland Trust — grzyb przypominający knot](https://www.woodlandtrust.org.uk/trees-woods-and-wildlife/fungi-and-lichens/candlesnuff-fungus) — żuwaczki i kontrast jasnych końcówek z ciemną nasadą.
- [Przykład siatki żuka](https://sketchfab.com/3d-models/stag-beetle-lowpolys-3d-19c30d00b3eb452c9dab65b74f7bec5b) i [przykład uproszczonych grzybów](https://sketchfab.com/3d-models/stylized-mushrooms-low-poly-33e4073b371a4fbd93e65bfb16473032) posłużyły do porównania złożoności. Nie importowano cudzych modeli. Geometrię tworzy wick.py w Blenderze. Logo i tło wygenerowano dla Nethermaw.

Integrację opisuje [[11_Claude_Grafika_V3]].
