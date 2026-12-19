# 05 — Drzewko Umiejętności

> Nazwy w grze (EN): `06_Slownik_PL_EN.md`. Wszystkie liczby — wartości startowe do balansu.

## 1. Zasady ogólne

- Drzewko obejmuje **całą postać**: magię, walkę, ciało i rzemiosło. Jest zapisane w danych slotu (`skillTree`).
- Węzły odblokowuje się za **Punkty Umiejętności**. Węzeł wymaga odblokowania węzła poprzedzającego w tej samej ścieżce.
- **Rasy nie mają własnych węzłów** — drzewko jest wspólne dla wszystkich. Rasy różnią się pasywkami (`04_Rzemioslo_i_Postac.md` §1a),
  a unikalne zdolności dają Ścieżki przemiany (§1c tamże).
- **Źródło punktów:**
  - **Maks. poziom postaci: 60.**
  - **+3 punkty co 5 poziomów** (poziomy 5, 10, …, 60) → 12 × 3 = **36 pkt**.
  - **+5 punktów za każdy awans Gwizdka** (Miedź, Srebro, Kość, Noc) → 4 × 5 = **20 pkt**.
  - **Razem maks. 56 punktów.**
- **Koszt węzłów:** każda ścieżka / strona kosztuje w całości **12–14 pkt** (węzły po 1–4 pkt, droższe im dalej).
  56 pkt ≈ **4 pełne ścieżki** z 12 dostępnych (≈ 1,5 gałęzi). Buildy muszą się różnić.
- **Reset drzewka:** płatny (Robux — `04_Rzemioslo_i_Postac.md` §7) **albo** darmowy przedmiotem **Łza Paszczy**
  (rzadki łup z bossów od warstwy 4). Darmowa droga jest obowiązkowa — reset nie może być pay-to-win.
  Reset nie cofa Ścieżki przemiany ani Brzemion.
- Serwer waliduje każde odblokowanie (wymagania, liczba punktów). Klient tylko prosi.

### Krzywa XP

XP potrzebne na awans z poziomu *n* na *n+1*: **`floor(80 · n^1.5 + 20)`**.

| Awans | XP na ten awans | Suma XP od zera |
|---|---|---|
| 1 → 2 | 100 | 100 |
| 4 → 5 | 660 | 1 441 |
| 9 → 10 | 2 180 | 9 061 |
| 19 → 20 | 6 645 | 54 080 |
| 29 → 30 | 12 513 | 151 791 |
| 39 → 40 | 19 504 | 314 522 |
| 49 → 50 | 27 460 | 552 571 |
| 59 → 60 | 36 275 | 874 977 |

- Poziom 5 (pierwsze 3 punkty) ma przyjść **w pierwszej godzinie gry** — XP z potworów warstwy 1 ok. 30–60, zadania Gildii więcej.
- XP z potworów rośnie z warstwą (mnożnik warstwy w `Shared/Config/Layers`), więc głębsze zejścia szybciej podnoszą poziom.
- Źródła XP: zabójstwa, zadania Gildii, odkrycie nowego miejsca, rzemiosło (mniej), przeżycie Klątwy wyższego stopnia (bonus).
- Brzemiona mogą zmieniać XP (`04_Rzemioslo_i_Postac.md` §1b).

### Gałęzie

| Gałąź | Strony / ścieżki | Koszt całej gałęzi | Plik ze szczegółami mechanik |
|---|---|---|---|
| **Magia i Alchemia** | I. Kręgi Ziemne · II. Kręgi Gotowe · III. Inkantacje | 42 | `03_Alchemia_i_Magia.md` |
| **Walka** | Ostrza · Obuchy · Obrona | 36 | `02_Walka_i_Implanty.md` |
| **Ciało i Implanty** | Wytrzymałość · Automail · Zmysły | 36 | `02_Walka_i_Implanty.md` |
| **Rzemiosło** | Zbieractwo · Kowalstwo · Warzenie i Gotowanie | 36 | `04_Rzemioslo_i_Postac.md` |

---

## 2. Gałąź: Magia i Alchemia

Trzy strony odpowiadają trzem sposobom rzucania czarów. Każdą można rozwijać niezależnie.
Wszystkie podlegają **Równoważnej Wymianie** (koszt Esencji, materiałów, Odbicie — `03_Alchemia_i_Magia.md`).

> **Różdżki i implanty magiczne** to przedmioty, nie strona drzewka: działa nimi każdy, nawet bez punktów w magii.
> Strona III (Inkantacje) je wzmacnia.

### Strona I — Kręgi Ziemne (precyzja i moc) — 14 pkt

Rysowanie kręgów ręcznie na ziemi. Najpotężniejsze, najwolniejsze. Dla graczy, którzy chcą się wykazać ręką.

| # | Węzeł | Koszt | Efekt |
|---|---|---|---|
| 1 | **Pierwszy Krąg** | 1 | Odblokowuje rysowanie kręgów na ziemi (myszką / palcem). |
| 2 | **Pewna Ręka** | 1 | Większa tolerancja błędu rysunku przy rozpoznawaniu kształtu. |
| 3 | **Szybki Szkic** | 2 | −25% czasu rysowania. |
| 4 | **Eksperymentator** | 2 | Przy nieudanym kręgu podpowiedź, jak blisko był znanego wzorca; łatwiejsze odkrywanie nowych kręgów. |
| 5 | **Krąg Rozszerzony** | 2 | +50% obszaru działania kręgów ziemnych. |
| 6 | **Kreda Mistrza** | 3 | Maks. bonus precyzji rośnie z +30% do +45%. |
| 7 | **Zakazane Strony** | 3 | Pozwala rysować kręgi zakazane („Coś za Coś”, Poświęcenie Sojusznika, Krąg Chimery). Wymaga też strony z warstwy 4+. |

### Strona II — Kręgi Gotowe (elastyczność, modyfikacje) — 14 pkt

Zamiast rysowania: krąg z Księgi Kręgów **pojawia się przed postacią** (pixel-art, w powietrzu) i działa od razu.
Siła tej strony to **modyfikacja kręgu runami**. Dobra na telefon i pad.

| # | Węzeł | Koszt | Efekt |
|---|---|---|---|
| 1 | **Otwarta Księga** | 1 | Odblokowuje rzucanie znanych kręgów z Księgi przed sobą. 1 slot na runę. |
| 2 | **Runa Zasięgu** | 1 | Runa: +zasięg / dalszy punkt aktywacji. |
| 3 | **Runa Kształtu** | 1 | Runa: zmiana kształtu efektu (kula / stożek / linia / ściana). |
| 4 | **Drugi Pierścień** | 2 | 2. slot na runę. |
| 5 | **Runa Siły** | 2 | Runa: +moc kosztem +Esencji. |
| 6 | **Rzut w Biegu** | 2 | Rzucanie kręgów gotowych bez zatrzymywania się. |
| 7 | **Trzeci Pierścień** | 2 | 3. slot na runę. |
| 8 | **Łańcuch Kręgów** | 3 | Dwa kręgi rzucone szybko po sobie łączą efekty (np. woda + piorun). |

- Zestaw run do kręgu ustawia się w Księdze **poza walką** (presety). W walce wybiera się gotowy preset.
- Każda runa zwiększa koszt Esencji kręgu (Równoważna Wymiana).

### Strona III — Inkantacje (czary bez kręgów, mistrzostwo) — 14 pkt

Czary rzucane samym słowem i wolą. Na początku postać **głośno wypowiada formułę** w wymyślonym języku — Mowie Głębi (niżej),
którą przeciwnicy słyszą i widzą w dymku nad głową — mogą rozpoznać czar i zareagować. Mistrzostwo stopniowo zabiera im tę informację.

| # | Węzeł | Koszt | Efekt |
|---|---|---|---|
| 1 | **Pierwsze Słowo** | 1 | Odblokowuje inkantacje i czary kręgu 1. |
| 2 | **Dykcja** | 1 | −20% czasu wypowiadania formuł. |
| 3 | **Nowe Słowa** | 2 | Odblokowuje czary kręgu 2. |
| 4 | **Szept** | 2 | Pozwala czarom osiągnąć mistrzostwo 2 (szept). |
| 5 | **Rezonans Różdżki** | 2 | Różdżki i implanty magiczne: −ładunki, +moc. |
| 6 | **Cicha Wola** | 3 | Pozwala czarom osiągnąć mistrzostwo 3 (bezgłośnie). |
| 7 | **Podwójna Formuła** | 3 | Rzucenie dwóch czarów inkantacyjnych jedną formułą. |

#### Pula czarów inkantacyjnych

| Krąg czaru | Czar (EN) | Żywioł | Efekt |
|---|---|---|---|
| 1 (Pierwsze Słowo) | Iskra (Spark) | ogień | mały pocisk, krótkie Podpalenie |
| 1 | Podmuch (Gust) | wiatr | odpycha wroga, przerywa jego zamach |
| 1 | Światło (Lumen) | światło | kula światła lecąca za postacią — **oświetla mrok głębin** |
| 1 | Zasklepienie (Seal Wound) | życie | zatrzymuje Krwawienie, małe leczenie |
| 2 (Nowe Słowa) | Lodowa Igła (Frost Needle) | mróz | pocisk, Wychłodzenie |
| 2 | Łańcuch Iskier (Arc Chain) | piorun | przeskakuje na 2–3 bliskie cele, Porażenie |
| 2 | Korzenie (Bind Roots) | życie | unieruchamia wroga na ~1 s |
| 2 | Krwawy Cierń (Blood Thorn) | krew | kosztuje trochę HP rzucającego, silne Krwawienie |
| 3 (zwoje z warstw 4+) | Szept Otchłani (Abyss Whisper) | Otchłań | wróg widzi fałszywe sylwetki (krótkie halucynacje) |
| 3 | Ciężar (Burden of Stone) | ziemia | przygniata — spowalnia i blokuje skok |
| 3 | Echo (Echo) | — | powtarza ostatni rzucony czar z 50% mocy |
| 3 | Zgaśnięcie (Snuff) | Otchłań | gasi światła wokół — strefa ciemności |

- Czary kręgu 3 **nie są w drzewku**: zdobywa się je jako zwoje (łup z warstw 4+). Wymagają węzła **Nowe Słowa**.

#### Mistrzostwo czaru (osobno dla każdego czaru)
Mistrzostwo rośnie **przez używanie** danego czaru (licznik w danych slotu: `spellMastery`).
Rzucenie w walce (trafienie wroga lub obrona) liczy się jako 1 użycie; rzucenie poza walką — jako 0,25 (ochrona przed farmieniem).

| Poziom | Formuła | Co widzi przeciwnik | Wymaga |
|---|---|---|---|
| 0 — Nowicjusz | pełna formuła, długi czas rzucania | pełny tekst w dymku + głos | Pierwsze Słowo |
| 1 — Biegły | skrócona formuła | skrócony tekst + głos | **50** użyć czaru |
| 2 — Szept | jedno słowo, szept | dymek widoczny tylko z bliska | **150** użyć + węzeł **Szept** |
| 3 — Mistrz | brak — bezgłośnie | nic (tylko efekt czaru) | **400** użyć + węzeł **Cicha Wola** |

#### Mowa Głębi (Deepspeak) — język inkantacji

Formuły są w **wymyślonym języku**, nie po angielsku. To świadoma mechanika: gracze z czasem **uczą się słów**
i po pierwszym wyrazie rozpoznają, jaki czar nadchodzi — tak działa kontra na inkantacje.
Mistrzostwo skraca formułę, więc zostawia przeciwnikowi coraz mniej czasu i informacji.

**Zasady języka**
- Szyk: **[żywioł] [czasownik] [dopełnienie / wzmocnienie], nehr.**
- Każda pełna formuła kończy się słowem **„nehr”** („niech się stanie”) — zamyka czar. Krótsze formy go pomijają.
- Brzmienie: twarde spółgłoski, krótkie sylaby, apostrof = krótka pauza (*ush'ra*).
- Formuła jest w dymku nad głową jako tekst (pikselowa czcionka) i odtwarzana dźwiękiem (głos postaci / szept).

**Słownik**

| Słowo | Znaczenie | | Słowo | Znaczenie |
|---|---|---|---|---|
| vahr | ogień | | ka | uderz / leć |
| skeil | mróz | | sen | wiąż |
| thoun | piorun | | hal | zamknij / zasklep |
| aeth | wiatr | | drav | pchnij |
| lume | światło | | sai | bądź / trwaj |
| veyn | życie, ciało | | ol | zgaś |
| hrae | krew | | gol | przygnieć |
| dur | ziemia, kamień | | rhe | powtórz |
| nahl | Otchłań | | ush'ra | szeptać / zwodzić |
| thurn | cierń, igła | | ithra | znowu / jeszcze raz |
| oru | wokół / ty (cel) | | mahr | ciężar |
| ilu | mały | | nehr | niech się stanie (zamknięcie) |

**Formuły czarów**

| Czar | Nowicjusz (pełna) | Biegły | Szept |
|---|---|---|---|
| Iskra (Spark) | *Vahr ilu ka, nehr.* | *Vahr ka.* | *Vahr.* |
| Podmuch (Gust) | *Aeth oru drav, nehr.* | *Aeth drav.* | *Aeth.* |
| Światło (Lumen) | *Lume sai ithra, nehr.* | *Lume sai.* | *Lume.* |
| Zasklepienie (Seal Wound) | *Veyn hal oru, nehr.* | *Veyn hal.* | *Hal.* |
| Lodowa Igła (Frost Needle) | *Skeil thurn ka, nehr.* | *Skeil ka.* | *Skeil.* |
| Łańcuch Iskier (Arc Chain) | *Thoun ka, ka, ka, nehr.* | *Thoun ka-ka.* | *Thoun.* |
| Korzenie (Bind Roots) | *Dur sen oru, nehr.* | *Dur sen.* | *Sen.* |
| Krwawy Cierń (Blood Thorn) | *Hrae thurn veyn-ka, nehr.* | *Hrae thurn.* | *Hrae.* |
| Szept Otchłani (Abyss Whisper) | *Nahl ush'ra oru, nehr.* | *Nahl ush'ra.* | *Ush.* |
| Ciężar (Burden of Stone) | *Dur gol mahr, nehr.* | *Dur gol.* | *Gol.* |
| Echo (Echo) | *Rhe, rhe ithra, nehr.* | *Rhe-rhe.* | *Rhe.* |
| Zgaśnięcie (Snuff) | *Nahl ol lume, nehr.* | *Nahl ol.* | *Ol.* |

Na poziomie Mistrz (3) czar jest bezgłośny — brak dymku i dźwięku.
Nowe czary układamy z tego słownika; nowe słowa dopisujemy tutaj.

#### Utrata głosu
Jeśli postać poświęciła **głos** w kręgu „Coś za Coś” (`02_Walka_i_Implanty.md`), może rzucać **tylko czary z mistrzostwem 3**.
To świadomie wysoka cena dla maga inkantacji.

---

## 3. Gałąź: Walka — 36 pkt

Każda ścieżka: 5 węzłów, koszty **1 / 2 / 2 / 3 / 4** = 12 pkt.

| Ścieżka | 1 (1 pkt) | 2 (2 pkt) | 3 (2 pkt) | 4 (3 pkt) | 5 (4 pkt) |
|---|---|---|---|---|---|
| **Ostrza** | +5% obrażeń bronią ostrą | Krwawienie po Kopnięciu Kończącym | +1 cios w kombo M1 | +10% szansy na odcięcie kończyny przy Krytyku | **Cięcie Kata**: Krytyk bronią ostrą ignoruje część zbroi |
| **Obuchy** | +10% obrażeń postury | Złamania trwają 50% dłużej | Kopnięcie Kończące o ścianę = Oszołomienie | Cios Mocy obuchem nie może być przerwany trafieniem | **Łamacz**: Złamanie Gardy u wroga trwa 30% dłużej |
| **Obrona** | +10% regeneracji postury | Okno parry +0,03 s | Unik kosztuje 20% mniej staminy | Udane parry daje trochę Rytmu | **Żelazna Wola**: raz na walkę przeżycie ciosu, który by powalił (1 HP) |

## 4. Gałąź: Ciało i Implanty — 36 pkt

| Ścieżka | 1 (1 pkt) | 2 (2 pkt) | 3 (2 pkt) | 4 (3 pkt) | 5 (4 pkt) |
|---|---|---|---|---|---|
| **Wytrzymałość** | +5% max HP | −25% czasu Krwawienia | głód i pragnienie spadają 15% wolniej | +1 do progu bezpiecznego wynurzania (Klątwa) | **Twarda Skóra**: −10% wszystkich otrzymanych obrażeń |
| **Automail** | −30% czasu Rekonwalescencji | −20% utraty trwałości implantów | −25% słabości implantów na piorun i mróz | umiejętność implantu: wyrzut ostrza / hak | **Synchronizacja**: implanty dają +5% szybkości ataku |
| **Zmysły** | +10% zasięgu widzenia w mroku | −20% czasu halucynacji Klątwy | wróg za ścianą słyszalny jako znacznik (krótko, po hałasie) | wyczuwanie pułapek | **Szósty Zmysł**: glify ostrzegawcze pojawiają się nieco wcześniej |

## 5. Gałąź: Rzemiosło — 36 pkt

| Ścieżka | 1 (1 pkt) | 2 (2 pkt) | 3 (2 pkt) | 4 (3 pkt) | 5 (4 pkt) |
|---|---|---|---|---|---|
| **Zbieractwo** | +20% wydajności węzłów | szybsze oprawianie kości | +10% szansy na rzadki surowiec | widzenie rzadkich węzłów z daleka | **Oko Poszukiwacza**: szansa na podwójny łup z węzła |
| **Kowalstwo** | lepsza strefa trafienia w minigrze kucia | −50% utraty maks. trwałości przy naprawie | +1 slot na kryształ w wykuwanych przedmiotach | wykuwanie implantów | **Mistrzowska Kuźnia**: szansa na jakość o stopień wyższą |
| **Warzenie i Gotowanie** | łatwiejsza minigra temperatury | potrawy z ogniska dają krótki buff | +1 jakość mikstur | warzenie w obozowisku bez kociołka | **Alchemik Polowy**: szansa na 2 mikstury z jednego warzenia |
