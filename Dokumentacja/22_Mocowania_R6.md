# Osadzenie czółek i ozdób głowy — 19.12.2026

Właściciel zgłasza lewitowanie na Male i Female. Zestaw próbny jest w Modele/Dopasowanie_R6. Bez zmian src, Studio i opublikowanych zasobów.

![Po lewej V2 bez korekty, po prawej zmienione nasady](../Modele/Dopasowanie_R6/Before_After.png)

Od góry Modliszka, Ćma i Orchidea. W renderze wyłączono włosy, żeby pokazać położenie względem głowy. Lewa strona to położenie domyślne V2 przy aktywnej warstwie włosów. Nie reprezentuje wariantu Bald z włączonym BaldFitV3.

## Dla Claude’a

W chwili sprawdzenia CharacterLook stosuje BaldFitV3 tylko przy pustych obu warstwach włosów i obecnym szablonie V2. RaceSets.HAT leży 0,6 studa nad środkiem Head. Looks.Bodies różnicuje tułów, głowa ma wspólne mocowanie. Nie wprowadzaj przesunięcia zależnego od płci dla czółek.

**Wybierz jedną metodę na dany szablon. Nie sumuj korekt.**

1. Szybki test z obecnymi modelami. W ścieżce V2 w src/shared/Util/CharacterLook.luau zastosuj stałe przesunięcie Y z kolumny quickY zamiast baldDrop dla trzech czółek, także z włosami. Pozostałe elementy zachowują aktualną ścieżkę. Nie nakładaj tych liczb na awaryjne RacePieces. Korektę zastosuj przed wywołaniem PassiveMotion.joint. Zachowaj slotDef.attach, meta.center, meta.size, MESH_IMPORT_TURN i obecny pivot. Nie poprawiaj osobno w kreatorze i ponownie na serwerze.
2. Jeśli gęste włosy zasłaniają ozdoby, preferuj poprawione siatki GLB z Modele/Dopasowanie_R6. Zachowują końcówki poza promieniem 1,42 studa od środka głowy. Po zgodzie zaimportuj jako osobny komplet, użyj center i size z Fit.json. Dla tej geometrii dodatkowe Y wynosi zero, także przy Bald. quickY odnosi się tylko do poprzedniego źródła z pola source. Pióropusze 03/05 i wąsy 04/08 wymagają dopasowania bocznego, samo opuszczenie nie wystarcza. Wąsy 04 i 08 bazują na oryginalnym RacePieces, pozostałe na V2.

| Szablon V2 | Największy odstęp w cyklu bez korekty | quickY zamiast baldDrop |
|---|---:|---:|
| 02_Hat_Czulki | 0,164 | −0,2242 |
| 06_Hat_Pierzaste_czulki | 0,164 | −0,2242 |
| 09_Hat_Czulki | 0,089 | −0,1492 |

## Sprawdzenie i granice

fit.py sprawdza każdą stronę głowy w 49 próbkach ścieżki 2 z Config/PassiveMotion, pivot (0, 0.51, 0). Przybliżenie głowy to zaokrąglony walec z wcześniejszego BaldFitV3. Po korekcie w każdej próbce co najmniej jeden punkt po każdej stronie wchodzi w bryłę na około 0,06 studa lub głębiej. Sprawdzono ponowny import 11 siatek w Blenderze, wymiary, UV i obecność materiałów. To nie jest pomiar w Studio ani pełna kontrola przecięć z każdą fryzurą.

audit.py sprawdza dziewięć kołnierzy względem prostopadłościanu klasycznego tułowia 2 × 2 × 1. Wszystkie mają punkt wewnątrz. Torso.json zawiera minimalną wartość największej odległości od płaszczyzn ograniczających. Nie wynika z tego przyleganie całego brzegu do ubrania. Nie dopasowywać w ciemno do Female, brak lokalnej dokładnej siatki ROBLOX Girl Torso. Porównać model z gry i ViewportFrame przy neutralnej pozie, ruchu i obrocie kamery. Osobno sprawdzić Bald, Crop, Messy, Spiky i dwie warstwy włosów na obu sylwetkach. Dla pozostałych zgłoszeń zebrać linię, wariant, fryzurę, nazwę elementu oraz widok z boku.

## Integracja w kodzie (Claude, 20.12.2026)

`Config/RacePiecesFit` (generowany z Fit.json) zawiera środek i rozmiar czterech poprawionych siatek: 03/05 Pióropusze, 04/08 Wąsy. `CharacterLook` szuka szablonu w `Assets/RacePiecesFit/<nazwa>`; jeśli jest, używa środka i rozmiaru z pliku z dodatkowym Y = 0 (bez HatFitV4 i BaldFitV3, także przy łysej głowie). Jeśli szablonu nie ma, zostaje dotychczasowa ścieżka. Wgranie GLB z `Modele/Dopasowanie_R6/GLB` do Robloxa wymaga zgody właściciela (upload jest trwały). Sprawdzone na kopii szablonu V2: rozmiar i położenie względem głowy zgadzają się z Fit.json.
