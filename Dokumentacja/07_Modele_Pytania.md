# Modele Nethermaw — decyzje artystyczne

**Ustalone 19.12.2026** — low poly z delikatnymi elementami voxelowymi. Zachowujemy kanciaste sylwetki i czytelne tekstury. W walce gracz musi widzieć przeciwnika, jego broń i sygnały ataków. Modele powstają poza Studio. Claude zajmuje się kodem i integracją.

Wpisz literę lub własny pomysł przy **Odpowiedź**. Na początek wystarczą pytania 1–3. Puste pole oznacza otwartą decyzję.

## 1. Ile miejsca mogą zajmować skrzydła?

![[Skala_R6.png]]

Od góry widać śnieżną harpię, ćmę żałobną, złotą lamię i morską harpię. W obu kolumnach są te same przymiarki głowy i szyi. Render z Blendera, kadr 16∶9, pionowe pole widzenia 70°, odległość 10 studów od punktu celowania. To przykładowa kamera. W grze trzeba jeszcze sprawdzić zbliżenie przy ścianie i widoczność przeciwnika w zwarciu.

- A — obecna rozpiętość. Śnieżna harpia ma 8,24 studa.
- B — skrzydła w skali 75%, ogon i sterówki 80%. Śnieżna harpia ma 6,18 studa. **Polecam B** dla obu harpii i ćmy. Widać więcej po bokach, a wzory na skrzydłach pozostają czytelne.
- C — pośrednio, np. 85%. Możesz podać osobny wybór dla każdej postaci.

**Odpowiedź 1** — C

## 2. Jak ma układać się ogon lamii?

- A — wysoki łuk jak po lewej.
- B — mniejszy łuk jak po prawej.
- C — zachować grubość, poprowadzić końcówkę niżej, poniżej barku. **Polecam C**, żeby odciążyć widok po lewej stronie. Do sprawdzenia przy biegu.

**Odpowiedź 2** — Decyzja w rozmowie z 19.12.2026 — zmniejszyć cały ogon do 85%.

## 3. Co z rogami, koronami i czułkami?

- A — zachować obecną wysokość.
- B — skrócić o około 15% tylko wysokie końcówki, zwłaszcza u Jelonka i Modliszki. Zostawić podstawy dopasowane do włosów. **Polecam B**.
- C — przygotować osobne krótkie i długie warianty do kreatora.

**Odpowiedź 3** — B (dojda do tego animacje)

## 4. Jak skrzydła powinny zachowywać się w ruchu?

- A — stale w mniejszej wersji. Najprostszy pierwszy test.
- B — lekko złożone w walce i podczas biegu, rozchylone przy skoku. **Polecam B** docelowo. Wymaga ruchomych części i współpracy z Claude’em. Sam ruch nie daje zdolności lotu.
- C — złożone wzdłuż pleców jak płaszcz. Mogą wtedy zasłaniać broń noszoną na plecach.

**Odpowiedź 4** — B

## 5. Gdzie najbardziej podkreślić voxelowy styl?

- A — **polecam** drobne schodki na końcach piór, łuski ogona i pikselowe plamki na chitynie. Zachować gładkie ubrania.
- B — większe, wyraźnie kanciaste segmenty na całych skrzydłach i ogonach.
- C — zachować obecną geometrię, zmienić głównie tekstury.

**Odpowiedź 5** — A

## 6. Co przygotować po dopasowaniu rozmiarów?

- A — **polecam** przymiarkę z mieczem, plecakiem i bukłakiem na obu tułowiach R6. Sprawdzimy, gdzie da się nosić sprzęt obok skrzydeł i ogona.
- B — pierwszy zestaw ekwipunku eksploratora Krawędzi, z miejscem na Gwizdek i fiolki.
- C — pierwszy potwór Jasnego Gaju z czytelną pozą przed atakiem.

**Odpowiedź 6** — A

**Inne uwagi** — na pewno będzie trzeba było zrobić animacje do tych modeli

## Realizacja

Rozmiar skrzydeł, sterówek i ogona to 85% oryginału. Warianty przymiarek, klipy poglądowe skrzydeł, ubrania, włosy i UI są w `Modele/Nethermaw_V2/`. Wdrożenie i pozostałe animacje opisuje [[08_Claude_Grafika_V2]].
