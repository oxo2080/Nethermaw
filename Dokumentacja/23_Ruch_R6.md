# 23 — Ruch R6 zależny od anatomii

20.12.2026 • Studium lokalne w Modele/Motion_R6. Stan gry opisują 00 i 22. Brak zmian w Studio, src, wagach losowania i opublikowanych assetach. Ten pakiet odpowiada na §6 dokumentu 13.

## Oglądanie

Otwórz Nethermaw.html z repo. Wybierz linię, wariant i ruch. Przeciągnij postać, aby obejrzeć plecy. Suwak zatrzymuje ruch, Replay wraca na początek. Podgląd korzysta z sąsiednich Living_R6 i Nethermaw_V3/Brand. Showcase.mp4 działa osobno.

94 zestawienia na 16 sylwetkach z 9 ras. 64 bazowe (w tym 4 ukryte Stoneheart), 30 koncepcyjnych. Warianty barwne tej samej budowy współdzielą ruch. Dobór siatek pochodzi z Living_R6/rig.js. To uproszczone modele pokazowe. Warianty koncepcyjne zostają poza pulą.

## Co obserwować

| Linia | Spoczynek i reakcje |
|---|---|
| Lupine, Feline | Uszy reagują po kolei. Ruch przechodzi przez osiem części ogona. U kota około 7,5 s drga sama końcówka. |
| Ursine | Cięższy krok, ruch uszu. Futro Ursine_2 zostaje sztywne. |
| Moth | Dwa krótkie ruchy skrzydeł około 2,3 s. Czułki pracują niezależnie. |
| Mantis | Czułki badają otoczenie, lotki i płatki reagują na ruch. Alternatywne sierpy otwierają się w skoku. |
| Beetle | Pokrywy pozostają zamknięte do skoku. Wąsy 04 i 08 bez nowych ścieżek. |
| Spider | Pojedyncze wyciągnięcie dodatkowego ramienia, osobne dla każdej strony. Korona i kokon nieruchome względem ciała. |
| Avian | Krótkie poprawienie skrzydeł, praca sterówek w ruchu. Pióropusz sztywny. |
| Reptilian | Dwa szybkie wysunięcia języka po 4 s. Ogon reaguje przy zmianie kroku. |
| Tideborn | Krótkie rozchylenie skrzeli, po czym powrót do spoczynku. |
| Florakin, Mycelian | Liście i zwisające dzwonki reagują na kroki i lądowanie. Kapelusz pozostaje sztywny. |
| Human, Deepborn, Crystalkin, Stoneheart | Ruch ciała i wzroku. Brak lokalnej animacji ozdób, kryształów i rdzenia. Bez pulsowania i oddychania całym modelem. |

## Dla Claude’a — kolejność integracji po zgodzie na kod gry

1. Zacznij od wyłączenia starych ogólnych kołysań w generatorze assets/living/gen_passive_motion.js. Wyczyść transformację po zmianie wariantu. Brak ścieżki oznacza powrót do pozycji bazowej. Nie poruszaj całym zrośniętym modelem w zastępstwie brakującego segmentu. Nie uśredniaj L/R i nie mnoż ruchu ogona.
2. Pilotaż na Feline, Moth i Beetle. Użyj Parts.json oraz pojedynczych Parts/*.glb. Każdy plik ma jedną siatkę w studach, kolor w COLOR_0 i pomocniczy węzeł Attachment_<nazwa>. Po imporcie sprawdź osie, rozmiar i punkt obrotu. Węzeł pomocniczy może wymagać utworzenia Attachment w Studio. Pole attachment jest wektorem od środka obwiedni do pivotu w osiach źródła. Pivot względem środka tułowia, +Y góra, przód −Z. Dla łańcucha odejmij pivot rodzica. Pełne GLB mają dodatkowy korzeń ze skalą 0,28 i obrotem o 180° względem Y, którego nie stosuj do danych Parts.
3. Połącz model przez pole model w Parts.json z file w manifest.json. Elementy _Mount, _L i _R stanowią komplet. Zastosuj korektę HatFitV4 raz na wspólnej podstawie zgodnie z 22. Nie dodawaj ponownie quickY po użyciu już skorygowanego modelu. Ta paczka korzysta z geometrii Living_R6 sprzed korekty. Wąsy 04/08 i pióropusze 03/05 nadal wymagają osobnego sprawdzenia dopasowania.
4. GLB/*.glb zawiera hierarchię i cztery klipy na obiektach. Do odtwarzania proceduralnego czytaj manifest.json → clips[nazwa].map[węzeł][kanał] → Tracks.json.tracks[indeks]. Indeksy od zera, w Luau dodaj 1. Próbki co 1/24 s z ostatnią klatką włącznie. Rotation to pełny lokalny kwaternion [x,y,z,w], rest to bazowe obroty. Jeżeli pozycja bazowa zawiera już rest, wylicz różnicę względem rest. Translation to przesunięcie względem pivotu lokalnego, scale dotyczy oczu makiety. Dla alternatywnych sierpów użyj extras z Parts.json w miejsce lotek lub płatków. Nie podłączaj wszystkich 330 części naraz.
5. Idle 12 s. W grze rozsuń czas rozpoczęcia gestów między graczami. Walk i Run są w miejscu, tempo dopasuj do prędkości. Jump 1,25 s zawiera pokazowy łuk wysokości. W świecie zostaw przemieszczenie fizyce, wyzwól lądowanie przy kontakcie z ziemią. Nie dodawaj wysokości z Torso i nóg do ruchu gracza. Przejścia pomiędzy stanami wymagają mieszania. Nie nakładaj dwóch sterowników na jeden staw. GLB nie zawierają gotowych Roblox AnimationId.
6. Sprawdź Male i Female na ruchomym R6, obrót głowy, brak włosów i Puff, skok, lądowanie, zmianę slotu, respawn i portret. Obejrzyj od tyłu i z boku. Sprawdź synchronizację stóp przy różnych prędkościach i przenikanie skrzydeł przez plecak. Dopiero po akceptacji rozszerz na pozostałe linie. Bez publikacji.

## Odtwarzanie i testy

W Modele/Motion_R6 uruchom node export.cjs, następnie node verify.cjs. Blender 5.3 w tle z opcjami --factory-startup --python-exit-code 1 -P check.py. Skrypt resetuje scenę, użyj wyłącznie osobnego procesu. Film generuje showcase.ps1 z Node i FFmpeg na Windows.

Sprawdzono 94 ponowne importy GLB z czterema akcjami, 330 importów części, wymiary, sumy SHA-256, domknięcie klipów i kwaterniony. Test 15 424 póz sprawdza dolne wierzchołki stóp w funkcjach źródłowych, bez przesuwania świata. Nie mierzy poślizgu poziomego ani interpolacji silnika. Test skryptu podglądu z zastępczym DOM w Node wyrenderował 376 kombinacji. Obejrzano kadry filmu. Pełna obsługa w przeglądarce, zachowanie w Studio i rzeczywiste mocowanie po imporcie czekają na próbę.


## Aktualizacja dla Claude’a po podziale czółek 20.12.2026

**Pierwszy krok przy małym limicie** — sprawdź tylko ćmę 06 w podglądzie oraz w świecie na obu sylwetkach po uzyskaniu zgody. Zachowaj istniejący wariant awaryjny. Nie importuj całego katalogu. Zgoda na upload nadal potrzebna.

- Stan konfiguracji odczytany z repo zapisano w Modele/Dopasowanie_R6/Plan.json. Spośród 11 pełnych GLB tylko 03_Hat_Pioropusze, 05_Hat_Pioropusze, 04_Hat_Wasy i 08_Hat_Wasy są przewidziane przez RacePiecesFit. Pozostałe siedem ma korektę na V2 w HatFitV4. Nie wgrywaj ich w całości przy tej konfiguracji.
- Do ruchomych czółek 02, 06 i 09 preferuj Modele/Dopasowanie_R6/Split zamiast odpowiednich siatek Hat z Motion_R6/Parts. Dla ćmy wybierz tylko 06_Hat_Pierzaste_czulki_Mount.glb, 06_Hat_Pierzaste_czulki_L.glb oraz 06_Hat_Pierzaste_czulki_R.glb. Wszystkie trzy zastępują jeden pełny kapelusz. Nie dubluj go. Jeśli brakuje choć jednej części, użyj całego starego zestawu z dotychczasową korektą.
- Split.json zawiera wymiary, środki i pivoty w studach względem HatAttachment. Siatki zachowują współrzędne pełnego GLB w metrach (0,28 m/stud), UV, normalne i oryginalny PNG. Zweryfikuj orientację po imporcie. Dla tej geometrii dodatkowe Y wynosi zero. Nie stosuj HatFitV4, BaldFitV3 ani współrzędnych tułowia z Parts.json. Podstawa sztywno na głowie. Dla każdego boku pozycja środka względem HatAttachment wynosi pivot + obrót × (center − pivot). Przesunięcie pivotu względem środka to pivotFromCenter. Pole rotations wskazuje od zera ścieżki xyzw z Motion_R6/Tracks.json. Po nowym eksporcie Motion_R6 uruchom ponownie split.py i verify_split.py, bo numery mogą się zmienić.
- Test lokalny w Blenderze 5.3.1 objął 9 importów i 2176 próbek Idle/Walk/Run/Jump. W każdej próbce trójkąty u nasady przecinały podstawę. Nie dowodzi to dopasowania do każdej głowy i fryzury w Robloxie. Sprawdź również sztywną podstawę przy obrocie głowy. Wideo Detail.mp4 pokazuje uproszczone głowy z wierzchem na poziomie HatAttachment, przybliżone kolory i pierwsze 8 sekund Idle. Od lewej 02, 06, 09.
- Odtwarzanie lokalne w Modele/Dopasowanie_R6 — Blender w osobnym procesie w tle z opcjami --factory-startup --python-exit-code 1 -P verify_split.py (resetuje scenę i uruchamia split.py), potem node detail.cjs z FFmpeg.
