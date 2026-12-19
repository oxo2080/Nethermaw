# Żywe postacie R6 — dla Claude’a

19.12.2026 · [[19_Stok_V6]] · [[18_Brama_V5]] · [[04_Rzemioslo_i_Postac]]

## Przymiarka

Otwórz [Nethermaw.html](../Modele/Living_R6/Nethermaw.html) w przeglądarce z katalogu projektu. Play → Slot 02 otwiera ćmę. Reroll uruchamia losowanie. Przeciągnij postać, użyj strzałek lub Turn, by obejrzeć plecy. Face detail przybliża twarz. Details otwiera opcje stroju, oczu, skóry, brwi, znaków i elementów rasy. Pause wyłącza ruch oraz skraca losowanie. Keep draft zachowuje jeden szkic do odświeżenia. Slot 01 to druga przykładowa przymiarka.

Odds & model gallery pozwala przymierzyć także 16 projektów z [[18_Brama_V5]]. Domyślny plik GLB na dole dotyczy linii i wariantu w bazowej stylizacji. Zmiany opcji nie przepisują pliku. Menu wykorzystuje V3 i arkusz stylów V6. Zachowaj układ folderów repo.

![Nowe przymiarki](../Modele/Living_R6/Variants.png)

[Film pokazowy](../Modele/Living_R6/Living.mp4) wykorzystuje wspólny renderer i tę samą krzywą hamowania. Ma uproszczone podpisy i ustalony wynik Goldcarapace. Po nim pokazuje Cinderstripe, Albino i Sporebell. W HTML wynik pochodzi z lokalnej symulacji.

## Zakres

- Modele/Living_R6/GLB zawiera 94 pełne poglądowe postacie z animacją Idle. 8 ras jawnych i Stoneheart, 5 linii Beastkin, 4 Insectoid. Łącznie 16 sylwetek. 36 dotychczasowych wariantów daje 64 zestawienia z liniami. 16 dodatkowych projektów daje 30 zestawień. Modele koncepcyjne mają wagę zero i brak premii. W grze zachować ukrycie Stoneheart.
- Humanoidalne zestawy według RaceSets, z podziałem Avian, Beetle i Mantis na dwa komplety. Relikty popiołu II i fryzury pochodzą z repo. Wersja pokazowa korzysta z podstawowych siatek, własnego stroju i kolorów wierzchołków próbkowanych z tekstur. Nie zawiera wszystkich korekt V2 ani pełnego ubioru i twarzy z gry. Ashwing poza ćmą zmienia wzór chityny, Frostmane u ptaka zmienia pióra. Glassfin ma jasne, nieprzezroczyste żebra. Echo-Eye ma dodatkową obwódkę, reakcja na gwizdek wymaga logiki gry.
- Wszystkie postacie oddychają, mrugają i poruszają głową, ramionami oraz końcem pasa. Lupine, Feline i Ursine poruszają uszami i ogonem. Reptilian ma ruch języka i ogona, Avian lotek i sterówek. Moth, Mantis, Beetle i Spider poruszają odpowiednio skrzydłami, lotkami lub kosami, pokrywami i odnóżami. Deepborn i Tideborn mają ruchome skrzela, Mycelian kapelusz, Florakin liście, Crystalkin kryształy, Stoneheart pulsujący rdzeń. Ruchy korzystają z lokalnych transformacji sztywnych części. Nie są gotowymi AnimationId.
- 12 fryzur i Bald, 6 kolorów włosów, 6 oczu, 6 płaszczy, 4 odcienie skóry, 2 brwi i 4 opcje znaku. Rasa i wariant mogą blokować opcję lub nadpisywać kolor. Alternatywą u Beetle są żuwaczki, u Mantis kosy.

## Claude — kolejność po zgodzie właściciela

1. Przeczytaj AGENTS.md, 00, 04, 06, tę notatkę i aktualne pliki. Zacznij od src/client/Ui/CharacterCreator.luau oraz src/client/Controllers/MenuController.luau. Zachowaj baner V3, podział kreatora V6, dotychczasowe kroki, ustawienia kont, funkcje i angielskie teksty w Strings. Nie zastępuj kreatora stroną HTML.
2. Pierwszy etap to przymiarka w ViewportFrame dla Insectoid / Moth i Beastkin / Lupine. Zachowaj właściwe ubrania, twarze i rig. Rozdziel ruchome elementy lub przygotuj osobne siatki w Blenderze. Najpierw sprawdź osie, punkty obrotu oraz kolizje włosów z czułkami. Nie wgrywaj wszystkich 94 postaci do gry. Współdziel siatki i materiał. Do publikacji potrzebna osobna zgoda.
3. Jedno źródło wyglądu dla przymiarki, slotu i postaci w świecie. Korzystaj z src/shared/Util/CharacterLook.luau, Config/Races, RaceSets, RacePiecesV2, Looks oraz rzeczywistego raceVariant. Klucz wyznaczają rasa, linia i ID wariantu. Uwzględnij wyłączone cechy. Nie zmieniaj indeksów istniejących opcji wyglądu. Porównaj te same dane w trzech widokach.
4. Losowanie zostaw w src/server/Services/SlotService.luau. Sprawdź onDraftVariant oraz onRerollVariant. Klient wysyła jedną intencję, blokuje ponowne kliknięcie, czeka na wynik i dopiero pod niego ustawia końcówkę paska. Czas przewijania 2,95 s, krzywa 1 − (1 − t)^2,4 i do 0,37 s na odsłonięcie wyniku. Nie podmieniaj bieżących statystyk ani nie pobieraj opłat na podstawie przelatujących kart. Przy błędzie przywróć potwierdzony stan. Przy zamknięciu ekranu anuluj animację i odśwież dane z serwera. Zachowaj obsługę zakupów, uprawnień, dostępności i szanse 40/30/20/10. Nowych pomysłów nie dodawaj do puli bez decyzji.
5. Kolejno rozszerz na pozostałe linie. Animuj lokalnie samą dekorację, bez zmian hitboxów. Nie zastępuj standardowej animacji całego R6. Zatrzymuj aktualizacje po zamknięciu kreatora, śmierci, respawnie i dla odległych postaci. Sprawdź starsze zapisy, dotyk, pad, obrót, podwójny klik, rozłączenie, ponowne otwarcie i FPS. Wykonaj kontrole z AGENTS.md. Nie publikuj.

## Dane techniczne

W katalogu Modele/Living_R6 plik manifest.json wiąże race, line, variant, file, concept, hidden, weight i sha256. pivots zawiera nazwę węzła, rodzica i punkt w studach względem środka tułowia. Motion.json ma 76 współdzielonych ścieżek i bindings według nazwy pliku oraz węzła. Indeksy od zera, w Luau przy odczycie tablic dodaj 1. Próbki 0–144 przy 24 kl./s, ostatnia powtarza pierwszą. Pozycja lokalna to pivot dziecka minus pivot rodzica plus delta. Dalej kwaternion x,y,z,w i skala. Układ źródłowy ma Y w górę i przód −Z. Korzeń GLB obraca model o 180° wokół Y i skaluje do metrów 0,28. Nie powtarzaj transformacji korzenia na istniejącym R6. Skala mrugnięcia i pulsu wymaga oddzielnej obsługi. Przed importem sprawdź krawędzie podzielonych skrzydeł, przecięcia przy obrocie i wysięg ogonów.

Odtwarzanie z katalogu pakietu po kolei przez node prepare.cjs, node export.cjs, node motion.cjs, Blender 5.3 w tle z verify.py, node test.cjs. Blender odczytał 94 GLB i potwierdził ruch oraz domknięcie pętli. Check.json zawiera liczbę ruchomych obiektów w przestrzeni świata. Sheets zawiera po jednym pasku na sylwetkę w kolejności z manifestu. Test Node sprawdza sumy plików, różnice obrazów między wariantami, klatki ruchu, progi prawdopodobieństw oraz sterowanie na uproszczonym DOM. Nie jest to pełny test przeglądarkowy ani playtest Studio.