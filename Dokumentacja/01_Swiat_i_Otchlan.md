# 01 — Świat i Otchłań

## 1. Koncepcja

**Nethermaw** („Paszcza Nether”) to gigantyczna rozpadlina porośnięta prastarym lasem, który rośnie *w dół* —
korzenie, pnie i grzybnie tworzą piętra schodzące w ciemność. Na powierzchni leży miasto eksploratorów,
**Krawędź**. Każdy schodzi w dół po relikty, wiedzę i sławę. Nie każdy wraca.

**Zasada przewodnia: „Im głębiej w las, tym gorzej.”**
Głębokość zwiększa jednocześnie: mrok, wrogość fauny, wartość łupu, siłę Klątwy Wynurzenia i dziwność świata.

---

## 2. Progresja mroku — warstwy

| # | Nazwa | Głębokość | Klimat i wygląd | Zagrożenia | Łup |
|---|---|---|---|---|---|
| 0 | **Krawędź** (miasto) | 0 m | Ciepłe światło, targ, kuźnie, gildia Gwizdków. Bezpieczna strefa. | brak | handel, zadania |
| 1 | **Jasny Gaj** | 0–150 m | Słońce przebija się przez korony, zieleń, motyle, strumienie. | dzikie zwierzęta, bandyci | pospolite zioła, miedź, kości zwierząt |
| 2 | **Zmierzchowy Bór** | 150–400 m | Światło przygasa, mgła przy ziemi, pnie pokryte porostem. Pierwsze świecące grzyby. | drapieżniki stadne, pułapki korzeni | żelazo, rzadkie zioła, pierwsze relikty |
| 3 | **Korzenna Katedra** | 400–900 m | Ogromne korzenie tworzą sklepienia; jedyne światło to bioluminescencja. Cisza dzwoniąca w uszach. | pajęczaki, „pustoocy” (oślepieni eksploratorzy), mini-bossy | srebro, kości bestii, kryształy mocy (słabe) |
| 4 | **Gnijące Głębie** | 900–1800 m | Fiolet i zgniła zieleń, drzewa jak żebra, oddychające ściany. Pierwsze halucynacje środowiskowe. | mutanty, roje, boss warstwy | mithril, kryształy mocy, relikty klasy B |
| 5 | **Szpik** | 1800–3500 m | Karmazyn i czerń. Las z mięsa i kości. Grawitacja i dźwięk zachowują się dziwnie. | koszmarne istoty, elity | adamant, kości pradawnych, relikty klasy A |
| 6 | **Paszcza** | 3500 m+ | Absolutna ciemność rozświetlana tylko pulsującymi „oczami” w ścianach. Świat ma wolę. | bossy-koszmary, istoty nienazwane | relikty klasy S, zakazane kręgi |

### Zasady progresji
- **Oświetlenie** (`Lighting`, `Atmosphere`) interpoluje się płynnie wraz z głębokością gracza (lokalnie, na kliencie).
- **Paleta pixel-art** każdej warstwy jest zdefiniowana w `Shared/Config/Layers` — tekstury z warstwy 1 nie pojawiają się w 5.
- **Nasilenie wrogów** = bazowy poziom warstwy × modyfikator głębokości w obrębie warstwy.
- **Brak mapy w głębinach**: od warstwy 3 minimapa przestaje działać; od warstwy 5 kompas wariuje.
- Każda warstwa ma **obozowisko** (punkt odpoczynku/zapisu odrodzenia), z wyjątkiem warstwy 6.
- Każda warstwa od 2 ma **zalane jaskinie i podwodne przejścia** (skróty, ukryte relikty) — dla Toniów łatwe,
  dla innych ryzykowne (`04_Rzemioslo_i_Postac.md` §1a). Głęboka ciemność warstw 3+ osłabia Listorodnych, wzmacnia Głębian.

### Architektura świata (decyzja)
- **Jedna spójna, pionowa mapa** z `StreamingEnabled` — bez ekranów ładowania między warstwami.
- **20 graczy na serwer.**
- **Skala:** 1 stud ≈ 0,28 m. Głębokości w tym pliku są w metrach gry; w configu przeliczamy na study
  (3500 m ≈ 12 500 studów). Progi Klątwy (m / 30 s) też przeliczamy w configu.
- **Uwaga — `Workspace.FallenPartsDestroyHeight`:** domyślnie −500. Wszystko poniżej (także postacie graczy) jest usuwane.
  Krawędź stoi na Y = 0, a mapa schodzi w dół, więc trzeba ustawić tę wartość poniżej dna mapy (np. −14 000).
  Przy implementacji sprawdzić w Studio, czy wartość nie jest ograniczona. Jeśli jest — przesunąć całą mapę w górę
  (Krawędź na wysokim Y, dno powyżej limitu).
- **Stan (2026-12-13):** ustawione `FallenPartsDestroyHeight = −14 000` — Studio nie ogranicza wartości, działa też w grze. Krawędź zostaje na Y = 0.
  `StreamingEnabled` włączone, `serverSize = 20`. Warstwa z wysokości: `Shared/Config/Layers.layerAt(y)` (Krawędź = Y ≥ 0, do czasu stref na mapie).

---

## 3. Klątwa Wynurzenia (inspiracja: Made in Abyss)

Otchłań **karze za wchodzenie w górę**. Schodzenie jest bezpieczne (fizycznie) — powrót już nie.

### Mechanika
- Serwer śledzi **przyrost wysokości** gracza w oknie czasowym (np. ostatnie 30 s).
- Jeśli gracz wzniesie się o więcej niż **próg bezpieczny** (zależny od warstwy) w tym oknie — narasta **Obciążenie Klątwy**.
- Powolne wchodzenie (z przerwami) nie wywołuje klątwy lub wywołuje słabą. **Szybkie** — tak.
- Obciążenie zanika powoli, gdy gracz stoi lub schodzi.
- Siła efektów rośnie z **warstwą, w której zaczęło się wynurzanie**.

| Warstwa | Próg bezpieczny (m / 30 s) | Maks. stopień |
|---|---|---|
| 1 | 40 | 1 |
| 2 | 25 | 2 |
| 3 | 15 | 3 |
| 4 | 10 | 4 |
| 5 | 6 | 5 |
| 6 | 3 | 6 (śmierć / utrata człowieczeństwa) |

### Stopnie Klątwy

| Stopień                        | Efekty                                                                                                                                    |
| ------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------- |
| 1 — **Zawroty**                | Kołysanie kamery, lekkie rozmycie, nudności (spowolnienie o 10%).                                                                         |
| 2 — **Mdłości i szum**         | Wymioty (krótkie ogłuszenie), szum w uszach (wyciszenie dźwięku), drżenie celowania.                                                      |
| 3 — **Halucynacje**            | Fałszywe dźwięki kroków, fantomowi wrogowie (tylko na kliencie), migotanie UI, fałszywe ikony przedmiotów.                                |
| 4 — **Krwawienie**             | Krwotok z oczu, nosa i uszu: obrażenia w czasie, ślady krwi przyciągające bestie.                                                         |
| 5 — **Ślepota**                | Ekran prawie czarny z wąskim, drgającym polem widzenia; utrata zmysłu (losowo: wzrok, słuch lub czucie). Możliwe trwałe obrażenie organu. |
| 6 — **Utrata człowieczeństwa** | **Śmierć** z karą warstwy 6 (§6). Bez przemiany.                                                                                          |

### Łagodzenie
- **Mikstury** (np. Napar Kotwicy) spowalniają narastanie obciążenia — patrz `04_Rzemioslo_i_Postac.md`.
- **Relikty** chroniące przed klątwą (rzadkie).
- **Implanty sensoryczne** mogą zastąpić utracony zmysł — patrz `02_Walka_i_Implanty.md`.
- **Windy/liny gildii** między obozowiskami warstw 1–3 — płatne, powolne, ale bezpieczne.

---

## 4. Rangi eksploratorów — Gwizdki

Gildia na Krawędzi wydaje **Gwizdki**: dowód rangi i zgoda na schodzenie głębiej.
Ranga jest zapisana w PlayerData. Gwizdek ma wygląd pixel-art i wydaje unikalny dźwięk (sygnał dla drużyny).

| Gwizdek | Wymagania awansu | Dozwolona głębokość | Przywileje |
|---|---|---|---|
| **Gwizdek Popiołu** (rekrut) | start | warstwy 1–2 | podstawowy ekwipunek, zadania gildii |
| **Gwizdek Miedzi** | 3 relikty klasy C, zabójstwo bestii warstwy 2 | do warstwy 3 | dostęp do kuźni gildii, Księga Kręgów (strony podstawowe) |
| **Gwizdek Srebra** | relikt klasy B, mini-boss warstwy 3 | do warstwy 4 | windy gildii, rzadkie receptury |
| **Gwizdek Kości** | boss warstwy 4, przetrwanie klątwy stopnia 4 | do warstwy 5 | czarny rynek reliktów, zaawansowane implanty |
| **Gwizdek Nocy** (legenda) | relikt klasy S, boss warstwy 5 | bez limitu | własne obozowisko, uczniowie, zakazane kręgi |

- Zejście poniżej dozwolonej warstwy **jest możliwe**, ale gildia odbiera nagrody za relikty z tych głębin
  i nakłada status „Wyjęty spod prawa” (łowcy nagród NPC / PvP bez kary).

---

## 5. Relikty

Relikty to przedmioty z głębin o nadnaturalnych właściwościach — główny cel eksploracji.

| Klasa | Gdzie | Przykłady |
|---|---|---|
| **C** | warstwy 1–2 | Wieczna Hubka (ogień bez paliwa), Kamień Ciszy (wycisza kroki) |
| **B** | warstwy 3–4 | Kompas Krwi (wskazuje najbliższą istotę żywą), Rękawica Echa (powtarza ostatni ruch) |
| **A** | warstwa 5 | Serce Korzenia (regeneracja w zamian za zieleniejącą skórę), Oko Pustookiego (widzenie w ciemności, ślepota na światło) |
| **S** | warstwa 6 | Kości Paszczy (niepowtarzalne, jeden na serwer), relikty zmieniające zasady klątwy |

Zasady:
- Relikty **mają koszt** — prawie każdy ma wadę (Równoważna Wymiana, patrz `03_Alchemia_i_Magia.md`).
- Relikty można: używać, sprzedać gildii (waluta + punkty rangi), oddać do alchemika jako składnik transmutacji.
- Relikty klasy A/S nie stackują się i mają unikalne ID (zapis w PlayerData).
- Przy śmierci w głębinach relikt **zostaje w miejscu śmierci** (możliwy do odzyskania przez innych).

---

## 6. Śmierć i kara (decyzja)

Śmierć **nie jest permanentna**. Kara rośnie z głębokością, żeby nie zniechęcać nowych graczy:
na płytkich warstwach śmierć prawie nic nie kosztuje, w głębinach — dużo.

- Po śmierci gracz odradza się w ostatnim odwiedzonym obozowisku (`spawnCamp` w PlayerData).
- Upuszczone przedmioty lądują w **torbie** w miejscu śmierci. Torbę może zabrać każdy (także inni gracze).

| Warstwa śmierci | Kara (wartości do balansu) |
|---|---|
| 0 (Krawędź) | brak (strefa bezpieczna) |
| 1–2 | **brak utraty przedmiotów**; tylko utrata ok. 10% noszonej waluty |
| 3–4 | wypada **część plecaka** (ok. 30% stosów, losowo); założony sprzęt zostaje, ale traci trwałość |
| 5–6 | wypada **większość plecaka** (ok. 60%) + wszystkie relikty; założony sprzęt traci dużo trwałości |

- **Stan wdrożenia (2026-12-13):** działa utrata waluty w warstwach 1–2 (`Config/Death`, `Util/DeathPenalty`) przy śmierci i przy wyjściu z gry w walce.
  Torby z przedmiotami, odrodzenia w `spawnCamp` i utraty trwałości jeszcze nie ma.
- Kończyny utracone w walce **nie wracają** po śmierci (`02_Walka_i_Implanty.md`).
- **Jedyna trwała śmierć postaci** to dobrowolne poświęcenie życia w kręgu „Coś za Coś” lub w Kręgu Poświęcenia Sojusznika
  (`02_Walka_i_Implanty.md` §7, `03_Alchemia_i_Magia.md` §4). Rytuał wymaga zgody poświęcanego.

---

## 7. Przetrwanie: głód i pragnienie (decyzja)

Długie zejścia w głąb wymagają zapasów. Dwa paski w lewym dolnym rogu HUD (pikselowe ikony): **Głód** i **Pragnienie** (0–100).

### Spadek
- Oba paski spadają powoli z czasem. **Głębiej spadają szybciej** (mnożnik warstwy: warstwa 1 ×1,0 … warstwa 6 ×2,0).
- Sprint, walka i pływanie przyspieszają spadek.
- **Wymioty** (Klątwa Wynurzenia stopnia 2, zatruta mikstura): −50% obu pasków.
- Rasy i Brzemiona zmieniają tempo (Głębianie, Toniowie, Listorodni, Wilczy Głód — `04_Rzemioslo_i_Postac.md` §1a–1b).

### Skutki niskich pasków

| Stan | Skutek |
|---|---|
| Głód < 25% (status **Głodny**) | brak naturalnej regeneracji HP |
| Pragnienie < 25% (status **Spragniony**) | rozmyty obraz, wolniejsza regeneracja staminy |
| Głód = 0 | powolna utrata HP, −max HP do czasu najedzenia |
| Pragnienie = 0 | spowolnienie ruchu, −max staminy |
| Oba = 0 | utrata HP przyspiesza; w końcu Powalenie i śmierć |

**Liczby w kodzie (wartości startowe, `Config/Survival`):** pełny głód znika w 45 min, pragnienie w 30 min; mnożnik warstwy ×1,0 / 1,2 / 1,4 / 1,6 / 1,8 / 2,0 (warstwy 1–6), ×1,5 w walce i w wodzie; Głód 0: −0,5 HP/s i −20% max HP, oba 0: −1,5 HP/s; Pragnienie < 25%: regeneracja staminy ×0,6, = 0: −20% max staminy i ruchu; poza walką, gdy nie jesteś Głodny, HP regeneruje się 0,3/s; po śmierci paski wracają przynajmniej do 50.

### Jedzenie i woda
- **Jedzenie**: mięso z oprawionych bestii, grzyby, zioła, prowiant z Krawędzi. Surowe mięso daje mało i może zatruć —
  lepiej **upiec przy ognisku** w obozowisku (Gotowanie — `05_Drzewko_Umiejetnosci.md` §5). Głębsze warstwy mają pożywniejsze, ale ryzykowne jedzenie.
- **Woda**: **bukłak** (każda postać zaczyna z jednym), napełniany w strumieniach. Od warstwy 3 woda jest **skażona** —
  trzeba ją przegotować przy ognisku albo użyć mikstury oczyszczającej. Toniowie mogą pić skażoną wodę z mniejszym ryzykiem.
- Jedzenie ma wagę — zapasy konkurują o miejsce z łupem (wpływ ciężaru na Klątwę: `04_Rzemioslo_i_Postac.md` §3).

**W kodzie (2026-12-19, wartości startowe w `Config/Items` i `Config/Inventory`):** plecak 20 slotów, pasek 6 slotów (klawisze 1–6, panel na I); waga miękka 25 / maks. 40 spowalnia ruch do −30%. Bukłak 4 łyki po 25 pragnienia; surowe mięso daje 8 sytości i zatruwa z szansą 35%, upieczone 35 sytości i leczy 8 HP; skażona woda wywołuje wymioty z szansą 50%. Obozowisko to model z tagiem `Campfire` i atrybutem `CampId`: **Rest** (E, przytrzymanie 3 s: pełne HP i stamina, naprawa ubrania, obozowisko staje się `spawnCamp`), **Cook** (R: surowe mięso → upieczone, skażona woda w bukłaku → czysta). Źródło wody to element z tagiem `WaterSource` (**Fill** na T; atrybut `Dirty` wymusza stan, domyślnie skażona od warstwy 3). Brak jeszcze: torby po śmierci, upuszczania przedmiotów, powiązania wagi z Klątwą i odporności Toniów.
