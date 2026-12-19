# Krawędź — zejście przy starej wyciągarce

19.12.2026 · Wariant V4 do oceny · [[16_Szlak_V3]]

![V3 po lewej i V4 po prawej](Brink_V3_V4.jpg)

Z placu gildii droga prowadzi na wschód, skręca przy wyciągarce, biegnie pod skalną ścianą i po drugim nawrocie schodzi do obozu. Trzy lampy wzdłuż drogi oraz jedna przy mechanizmie zastąpiły rytmiczne oznaczenia. Górna zabudowa i oba nawroty zachowują układ V3.

![Wyciągarka przy pierwszym nawrocie](../Modele/Mapa_V4/Winch.png)

## Wygląd i materiały

Z podsumowania czterech wcześniejszych analiz wykorzystano leśne trakty Wiedźmina 3 i Kingdom Come Deliverance II, skalne półki Gothica i Skyrima oraz pojedynczy ślad starej infrastruktury jako punkt orientacyjny w duchu Elden Ring, Outward i Enshrouded. Zmienna szerokość wydeptanej ziemi wyznacza cięcia we wspólnej siatce. Sąsiednie trójkąty dzielą wierzchołki. Nachylone warstwy kamienia, odsłonięte korzenie i nieregularne gałęzie rozbijają powtarzalność. W panoramie nadal widać uproszczone bryły tła.

Tekstury otoczenia użyte na życzenie właściciela, [Poly Haven CC0](https://polyhaven.com/license), mapy diffuse JPG 1K. Weryfikacja MD5 względem metadanych Poly Haven z 19.12.2026. Plik textures/SHA256.txt podaje sumy kopii lokalnych.

- [Forest Ground 03](https://polyhaven.com/a/forrest_ground_03) — trakt
- [Brown Mud 02](https://polyhaven.com/a/brown_mud_02) — pobocza
- [Rock Face](https://polyhaven.com/a/rock_face) — ściany skalne
- [Mossy Rock](https://polyhaven.com/a/mossy_rock) — omszałe półki i poszycie
- [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) — pnie i stare drewno

## Weryfikacja lokalna

Wersja odtworzona z lokalnego generatora V3 w Blenderze 5.3.1. Różni się od wcześniejszej paczki V4 rozdzielczością siatki, krawędzią traktu, drewnem i detalami wyciągarki. Porównanie korzysta z istniejących renderów V3 oraz nowych V4. Pozycje, obroty, ogniskowe i format obu kamer sprawdzone w plikach BLEND. Panorama 32 mm, Descent 23 mm, 1440 × 900. Zmieniono też oświetlenie i kolor mgły.

- Route.json zgodny bajtowo z lokalną V3. 609 punktów, 128,64 m po osi i 26,88 m spadku. Brak otwartych krawędzi wewnątrz Hillside.
- Po 5355 pomiarów w scenie i po imporcie GLB, na osi oraz 2 study na boki. Zero przekroczeń tolerancji 0,45 studa. Największa odchyłka po imporcie wyniosła około 0,158 studa. Badanie wysokości nie symuluje ruchu postaci.
- Brink.glb zawiera 282 559 trójkątów, 5 osadzonych obrazów i 34 teksturowane części z TEXCOORD_0. Wyniki w Check.json. Mgła i oświetlenie podglądu pozostają w pliku Blender.

W katalogu Modele/Mapa_V4 uruchamiaj w osobnym procesie. Pierwsze polecenie zastępuje pliki wyjściowe V4. Drugie sprawdza istniejące pliki i odświeża Check.json. Zachowaj katalog V3 obok V4.

    blender -b --factory-startup --python-exit-code 1 -P map.py
    blender -b --factory-startup --python-exit-code 1 -P check.py

## Dla Claude’a po akceptacji

1. Użyj lokalnych Modele/Mapa_V4/Brink.glb i Route.json w osobnej kopii testowej. Nie łącz wersji. Jednostka sceny BLEND odpowiada 0,28 m. GLB ma metry i pion Y. Route.json już zawiera study w osiach gry. Zweryfikuj plac na Y = 0 i obóz na Y = −96.
2. Zachowaj UV, powtarzanie tekstur i mnożniki kolorów. Sprawdź czytelność szlaku w cieniu po odtworzeniu światła. Porównaj z Descent.png i Winch.png.
3. Podziel Hillside na sektory ze wspólnymi brzegami. Nie stosuj jednej wypukłej kolizji dla stoku. Pomiń kolizje Gravel, Verge, Horizon i Ridges. Sprawdź przejście w obie strony bez skakania, kamerę przy OldWinch, skrzydła i poręcze.
4. Zmierz koszt lasu i skał na telefonie przed wyborem uproszczeń. Wdrożenie i publikacja wymagają osobnej decyzji.