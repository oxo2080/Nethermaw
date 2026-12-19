# 02 — Walka i Implanty

## 1. Filozofia walki (inspiracja: Deepwoken)

Walka jest **wolna, ciężka i karząca błędy**. Liczy się czytanie przeciwnika, timing i zarządzanie posturą,
a nie klikanie. Każde trafienie ostrą bronią może mieć **trwałe konsekwencje** (utrata kończyny).

Cała logika walki jest **autorytatywna po stronie serwera** (`CombatService`). Klient wysyła intencje
(„atak”, „parry”, „dodge”, „feint”) z sygnaturą czasu; serwer rozstrzyga z kompensacją opóźnienia.

---

## 2. Podstawowe akcje

Wszystkie czasy to wartości startowe do balansu.

| Akcja | Klawisz | Opis |
|---|---|---|
| **Atak (M1)** | LPM | Kombo 3–4 ciosów (zależnie od broni). Ostatni to **Kopnięcie Kończące**: odrzuca przeciwnika i kończy serię — **nie ma nieskończonych komb**. Po kopnięciu krótki odpoczynek. |
| **Atak w biegu** | LPM podczas sprintu | Doskok z większym zasięgiem; dłuższy zamach i dłuższy odpoczynek po ataku. Dobry na otwarcie walki. |
| **Cios Mocy** | R | **Unikalny atak każdej broni** (np. duże obrażenia postury, zryw, krótki pancerz na czas ataku, atak dystansowy). Własny cooldown broni. Prawie nigdy nie da się go zfeintować — trzeba się zdecydować. |
| **Parry** | F (krótko) | Okno parowania ~0,2 s na **początku** wciśnięcia (tap lub przytrzymanie — bez różnicy). Działa z każdej strony. **Udane:** atak wroga przerwany, wróg krótko ogłuszony i dostaje obrażenia postury, parujący **odzyskuje** posturę, cooldown parry się resetuje i przez ~0,3 s parujący automatycznie paruje kolejne ciosy (ochrona przed szybkimi seriami). **Nieudane:** cooldown ~1,2 s. |
| **Blok** | F (przytrzymanie po oknie parry) | Chroni **tylko z przodu**. Zamiast HP zbiera posturę. Jeśli gracz próbuje parować tuż po trafieniu — **Drżący Blok**: przez ~0,9 s nie może blokować (czerwona poświata na pasku postury). |
| **Unik** | Q | Zryw w wybranym kierunku z klatkami nietykalności (~0,25 s). Cooldown. **Anulowanie uniku** (PPM w trakcie) skraca odpoczynek i daje drugi unik. W powietrzu — zryw powietrzny (też liczony jako unik). |
| **Feint** | PPM w trakcie zamachu | Przerywa własny atak przed trafieniem, żeby wyłudzić parry. Cooldown. Zamach można też zamienić w czar (feint w czar). Feint bez wzoru jest najgroźniejszy — wróg uczy się rytmu. |
| **Odrzut** | G | Wymaga min. 1/3 paska **Rytmu** (§3a). Odpycha wszystkich wokół i przerywa ich kombo — wyjście z zaduszenia w walce z kilkoma wrogami. **Sparowany, zablokowany lub chybiony → rzucający jest ogłuszony.** Nie działa podczas Złamania Gardy. |
| **Zabójczy Cios** | LPM z kucania, od tyłu | Atak z ukrycia: NPC — ogromne obrażenia (słabsze mogą zginąć od razu); gracze — 15–25% max HP. |
| **Sprint / ślizg** | Shift / C | Mobilność, zużywa staminę. Ślizgiem przechodzi się pod atakami oznaczonymi glifem „dołem” (§3b). |
| **Czar / krąg** | patrz `03_Alchemia_i_Magia.md` | Magia w walce. Trafienie rzucającego przerywa czar w trakcie rzucania. |
| **Noś** | B | Podnosi powalonego gracza (§4a). |
| **Dobij** | V | Dobija powalonego gracza (§4a). |

### Zasady przepływu walki
- **Trafienie ogłusza na chwilę**: spowolnienie, brak uniku, przerwanie ataku i czaru w trakcie rzucania.
- Trafiony nie może atakować (M1) przez czas **dłuższy** niż nie może zrobić uniku → z cudzego kombo ucieka się unikiem,
  parowaniem lub Odrzutem, nie kontratakiem.
- Wysokie obrażenia spowalniają: im mniej HP, tym wolniej się poruszasz.

> Wejście realizujemy przez **Input Action System** (InputContext/InputAction) — sprawdzić aktualne API przed implementacją.
> Klawisze da się zmieniać w ustawieniach.

---

## 3. Postura i Złamanie Gardy

- Pasek **Postury** jest osobny od HP. **Napełnia się** — pełny pasek jest zły.
- Rośnie od: blokowania ciosów (zależnie od **ciężaru broni** atakującego, nie od jej obrażeń), bycia sparowanym, Ciosów Mocy.
- Spada (regeneruje się), gdy gracz **nie blokuje i nie sprintuje**, po **udanym parry** i dzięki niektórym węzłom drzewka.
- Odporność nie może zmniejszyć otrzymanych obrażeń postury poniżej 50% wartości ataku. Bonusy do zadawanych obrażeń postury mają limit.
- **Złamanie Gardy** (Posture Break): gdy zablokowany cios przepełni pasek —
  - ogłuszenie ~1 s, brak Odrzutu,
  - następny cios przeciwnika to **Krytyk** (zwiększone obrażenia + szansa na odcięcie kończyny przy ostrej broni, §5),
  - po wyjściu z ogłuszenia postura spada do 50%.
- Niektóre ataki (oznaczone glifem) łamią gardę od razu, niezależnie od postury.

## 3a. Rytm

- Pasek **Rytmu** rośnie przy **trafianiu i byciu trafionym**, powoli spada z czasem; poza walką się zatrzymuje.
- Rytm przyspiesza **regenerację Esencji w walce** (bez Rytmu Esencja w walce odnawia się bardzo wolno).
- Przy min. 1/3 paska można użyć **Odrzutu** (G).

## 3b. Glify ostrzegawcze (telegrafy)

Groźne ataki (bossy, elity, Ciosy Mocy, wybrane czary) mają **pikselowy glif** nad atakującym, **kolorowy kontur** i wyraźny dźwięk.
Glif mówi, **jak się bronić**:

| Glif | Obrona |
|---|---|
| **Tylko unik** | blok łamie gardę, parry nie działa |
| **Tylko parry** | nie da się zablokować ani uniknąć |
| **Parry lub blok** | blok tylko przy wystarczającym zapasie postury |
| **Blok lub unik** | nie da się sparować; duże obrażenia postury |
| **Dołem** | ślizg lub kucnięcie pod atakiem |
| **Górą** | przeskoczenie |
| **Uciekaj** | jedyna obrona — fizycznie odejść z obszaru |
| **Łamie gardę** | blok = natychmiastowe Złamanie Gardy |

- **Kolor = żywioł**: ogień — pomarańcz, mróz — błękit, piorun — żółty, krew — czerwień, życie/ciało — zieleń,
  metal — szary, Otchłań — fiolet, bez żywiołu — biały.
- Ustawienie dostępności: **proste glify** (tylko kolorowy kontur).

---

## 4. Stamina, HP, statusy

- **Stamina**: sprint, unik, Ataki w biegu, feint. Pusta stamina = brak uniku.
- **HP**: leczenie głównie miksturami i odpoczynkiem w obozowisku (szybsza regeneracja przy ognisku, wolniejsza w walce).

| Status | Skutek | Typowe źródło |
|---|---|---|
| **Krwawienie** | obrażenia w czasie; ślady krwi przyciągają bestie | ostra broń, Klątwa st. 4 |
| **Podpalenie** | obrażenia w czasie ~10 s; unik gasi szybciej | ogień, Rubinowy kryształ |
| **Wychłodzenie** | spowolnienie ruchu; implanty zamarzają (`§6`) | mróz, Szafirowy kryształ |
| **Porażenie** | dłuższe ogłuszenie po trafieniu, zdejmuje pancerz ataku; paraliż implantu | piorun, Topazowy kryształ |
| **Oszołomienie** | mocne spowolnienie, krótsze klatki uniku | uderzenie o ścianę po Kopnięciu Kończącym, obuchy |
| **Złamanie** | debuff kończyny (wolniejsze ataki / ruch) | Krytyk bronią obuchową (§5) |
| **Rozbita zbroja** | zbroja przestaje chronić | trwałość zbroi = 0 (`04_Rzemioslo_i_Postac.md` §5) |

## 4a. Powalenie, noszenie i dobicie

- **HP = 0 → Powalenie**: postać leży i może się tylko wolno czołgać. Potwory dobijają powalonych same.
- **Noś (B)** — sojusznik (lub wróg) podnosi powalonego i niesie go (noszący jest wolniejszy, nie może atakować ani robić uniku).
  Sojusznik może zanieść rannego do obozowiska. Noszony wyrywa się, jeśli noszący zostanie trafiony.
- **Dobij (V)** — kilkusekundowa animacja egzekucji. Trafienie dobijającego ją przerywa. Udane dobicie = **śmierć** z karą warstwy
  (`01_Swiat_i_Otchlan.md` §6).
- Jeśli nikt nie dobije: po ok. **30 s** powalony wstaje z niskim HP.
- **Na Krawędzi (strefa bezpieczna) nie da się nikogo nosić ani dobijać.**

---

## 5. Trwała utrata kończyn

Przeciwnicy z **ostrą bronią** (miecze, topory, pazury bestii, ostrza alchemiczne) mogą **trwale odciąć kończynę**.

### Kończyny i ich skutki

| Kończyna                                      | Skutek utraty                                                                                       |
| --------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| **Lewa ręka**                                 | Brak broni dwuręcznych, brak bloku tarczą, wolniejsze rysowanie Kręgów Ziemnych (jedną ręką). |
| **Prawa ręka**                                | Broń w lewej ręce (−25% obrażeń, gorszy timing parry) do czasu treningu/implantu.                   |
| **Lewa noga / prawa noga**                    | −40% szybkości ruchu, brak sprintu i ślizgu, dodge na krótszy dystans. Utrata obu = tylko pełzanie. |
| **Oko** (od klątwy / reliktów / „Coś za Coś”) | Zawężone pole widzenia po jednej stronie ekranu.                                                    |

### Zasady odcinania
- Szansa na odcięcie: tylko z **Krytyka** (po Złamaniu Gardy) lub z wybranych ataków bossów/elit.
- Bazowa szansa przy krytyku: 25% (broń ostra), 0% (broń obuchowa — zamiast tego **złamanie**: tymczasowy debuff).
- Ochrona: zbroja zmniejsza szansę (patrz `04_Rzemioslo_i_Postac.md`, trwałość zbroi).
- Utrata kończyny jest **zapisywana w PlayerData** (`limbs.<nazwa> = "lost" | "flesh" | "implant:<id>"`).
- Wizualnie: kończyna znika z modelu (Transparency/odłączenie), opcjonalnie efekt krwi pixel-art.
- **Nie da się jej odzyskać leczeniem.** Są tylko dwie drogi — poniżej.

---

## 6. Droga 1 — Implanty mechaniczne (Automail, inspiracja: FMA)

Mechaniczne protezy wykonywane przez **Mechaników** na Krawędzi (NPC lub gracze z wysokim kowalstwem).

### Proces
1. Zdobyć plan implantu (zakup / łup / Księga Kręgów).
2. Dostarczyć materiały (stal, mithril, kości bestii, kryształ mocy jako rdzeń).
3. **Zabieg montażu** — bolesny: gracz jest unieruchomiony, debuff „Rekonwalescencja” na kilka minut (−50% max HP).
4. Implant wymaga **konserwacji**: ma trwałość jak broń (naprawa u kowala/mechanika).

### Zalety
- Pełne przywrócenie funkcji kończyny + bonusy (np. +obrażenia postury pięścią, wbudowane ostrze, slot na różdżkę).
- **Implanty magiczne**: niektóre mają wbudowany krąg — można rzucać zwykłą magię przez implant (`03_Alchemia_i_Magia.md`).
- Implant oka: widzenie w ciemności / zastąpienie wzroku utraconego przez klątwę.

### Słabości (obowiązkowe)

| Żywioł | Skutek dla nosiciela implantu |
|---|---|
| **Piorun** | Przewodzi: +50% obrażeń od pioruna, trafienie = krótki paraliż implantu (kończyna „martwa” na 2 s). |
| **Mróz** | Metal zamarza: w zimnych strefach i po trafieniu mrozem spowolnienie ataków/ruchu, odmrożenia w miejscu styku (obrażenia w czasie). Warstwy zimne wymagają izolacji implantu. |
| **Rdza / kwas** | Szybsza utrata trwałości. |
| **Brak konserwacji** | Trwałość 0 = implant przestaje działać, zachowuje się jak brak kończyny. |

### Poziomy implantów

| Poziom               | Materiał                               | Uwagi                                  |
| -------------------- | -------------------------------------- | -------------------------------------- |
| Prymitywny           | żelazo, drewno                         | tani, ciężki (−ruch), szybko się psuje |
| Standardowy Automail | stal                                   | pełna funkcja, typowe słabości         |
| Lekki Automail       | mithril                                | +szybkość, słabość na mróz zmniejszona |
| Pradawny             | adamant + kość pradawnego + kryształ S | bonusy specjalne, wymaga Gwizdka Kości |

---

## 7. Droga 2 — Zakazany krąg „Coś za Coś”

Alchemiczna regeneracja oparta na **Równoważnej Wymianie** (`03_Alchemia_i_Magia.md`). Zakazana przez gildię —
użycie wykryte przez NPC = status „Heretyk”.

**Zasada: aby odzyskać ciało, musisz oddać ciało.**

### Opcje zapłaty
1. **Własny narząd lub kończyna** — oddajesz coś innego, by odzyskać to, co utraciłeś.
   - np. oddajesz **oko**, aby odzyskać **rękę**; oddajesz **głos** (brak emotek dźwiękowych; inkantacje tylko z mistrzostwem bezgłośnym — `05_Drzewko_Umiejetnosci.md`) za **nogę**.
   - Lista narządów do poświęcenia: oko, słuch (jedno ucho), głos, smak (mikstury działają słabiej), lata życia (−max HP na stałe), pamięć (utrata wybranych poznanych kręgów).
2. **Kończyna sojusznika** — sojusznik **dobrowolnie** (potwierdzenie w UI po jego stronie) oddaje swoją kończynę.
3. **Życie sojusznika** — sojusznik **dobrowolnie** poświęca postać — jego postać **umiera permanentnie** (jedyna trwała śmierć w grze, `01_Swiat_i_Otchlan.md` §6). Zwraca **wszystkie** utracone kończyny i daje znamię „Krwawej Wymiany”.

### Zasady techniczne
- Krąg trzeba narysować na ziemi (Księga Kręgów: strona zakazana, zdobywana w warstwie 4+).
- Wszyscy uczestnicy muszą stać w kręgu. Serwer weryfikuje **zgodę** każdej osoby, która coś traci — bez zgody krąg zawodzi.
- Odzyskana kończyna jest „z ciała” (`flesh`), ale nosi **Piętno Wymiany**: widoczny tatuaż kręgu pixel-art,
  niektóre NPC odmawiają handlu, relikty klasy S reagują na nosiciela.
- **Odbicie (Rebound)**: przy niepełnej wymianie (np. przerwanie rytuału, śmierć uczestnika w trakcie)
  krąg zabiera **więcej** niż miał — losowa dodatkowa kończyna/narząd przywołującego.
