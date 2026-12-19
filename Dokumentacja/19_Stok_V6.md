# V6 — półki skalne i kreator

19.12.2026 · Kierunek po uwagach właściciela do [[18_Brama_V5]]

Z Calamity interesuje nas rzeźba terenu. Wariant V6 wychodzi z V4 i pomija bramę. Zostają wyciągarka, zakosy i punkt startowy. Menu wraca do ilustracji z wędrowcem i logo z Modele/Nethermaw_V3/Brand. Warianty V3–V5 pozostają do porównań.

![V4 po lewej i V6 po prawej](../Modele/Mapa_V6/V4_V6.jpg)

W Modele/Mapa_V6 znajdują się Brink.blend, Brink.glb, Route.json, Check.json i rendery. W Blenderze 5.3 map.py korzysta z pięciu tekstur CC0 z Mapa_V4/textures. Skrypt tworzy ciągłą siatkę z tarasami, nieregularnym poboczem i niewielkimi zmianami wysokości na trasie. Kamienne występy i łupki są oddzielną dekoracją. Przy odtwarzaniu uruchom map.py w pustym procesie Blendera w tle, następnie check.py w drugim procesie. Oba skrypty operują na bieżącej scenie.

Kontrola GLB dała 243 861 trójkątów, pięć osadzonych obrazów, 43 teksturowane prymitywy z UV. 609 punktów trasy jak w V3–V5. Po 5355 pomiarów przed eksportem i po imporcie. Maksymalne odchylenie po imporcie 0,205 studa przy limicie 0,45. Brak otwartych krawędzi wewnątrz terenu. To kontrola wysokości, do testu w Studio po osobnej decyzji pozostają ruch, kolizje i wydajność.

![Makieta kreatora](../Modele/Mapa_V6/UI/Appearance.png)

## Dla Claude’a

- Wzór menu to Menu.png z Nethermaw_V3. Utrzymaj po lewej logo i trzy akcje, po prawej latarnię. W kreatorze jeden panel, turkusowy wybór, duża postać i przybliżenie twarzy. Szanse rozwijane, bez dużego koła. Przelosowanie zmienia portret, barwę i podpis.
- UI/Nethermaw.html → Play → Slot 02. Zostaw foldery V3 i V6 w repo w tym samym układzie. UI/portraits.py odtwarza 36 podglądów z fryzurami assets/hair. Makieta Appearance.png jest osobną ilustracją układu. Demo używa trzech ras, po jednej linii dla Beastkin i trzech fryzur. Szkic wygasa po przeładowaniu, kod BRINK jest demonstracyjny.
- node Modele/Mapa_V6/UI/test.cjs sprawdza składanie widoków i logikę losowania na uproszczonym DOM. Nie potwierdza działania przeglądarki ani wyglądu mobilnego. Do sprawdzenia na telefonie pozycja postaci i przewijanie panelu.
- Wdrożenie czeka na decyzję. Użyj prawdziwych modeli R6 i wyniku z serwera. Zachowaj zasady i pełny przepływ z [[04_Rzemioslo_i_Postac]]. Nie przenoś lokalnego losowania ani przykładowego kodu. Bez zmian mechaniki, Studio, publikacji ani src.