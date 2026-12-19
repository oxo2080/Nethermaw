# 02 — Walka i Implanty

## 1. Filozofia walki

Walka jest **wolna, ciężka i karząca błędy**. Liczy się pozycjonowanie, czytanie przeciwnika, zarządzanie staminą i wygrywanie starć (Clash), a nie bezmyślne klikanie. Każde trafienie ostrą bronią może mieć **trwałe konsekwencje** (utrata kończyny).

Cała logika walki jest **autorytatywna po stronie serwera** (`CombatService`). Klient wysyła intencje („atak”, „blok”, „dodge”, „feint”) z sygnaturą czasu; serwer rozstrzyga z kompensacją opóźnienia.

---

## 2. Podstawowe akcje

Wszystkie czasy to wartości startowe do balansu.

| Akcja | Klawisz | Opis |
|---|---|---|
| **Atak (M1)** | LPM | Uderzenia kierunkowe zależące od ruchu (np. cięcie, pchnięcie). Ostatni cios w serii to **Kopnięcie Kończące**: odrzuca przeciwnika. Po kopnięciu krótki odpoczynek. |
| **Atak w biegu** | LPM podczas sprintu | Doskok z większym zasięgiem; dłuższy zamach i dłuższy odpoczynek po ataku. Dobry na otwarcie walki. |
| **Cios Mocy** | R | **Unikalny atak każdej broni** (np. zryw, krótki pancerz na czas ataku, potężne przełamanie gardy). Własny cooldown broni. Prawie nigdy nie da się go zfeintować. |
| **Starcie (Clash)** | Pasywne (Zderzenie) | Następuje automatycznie, gdy ataki dwóch postaci uderzą w siebie w tym samym momencie. Aktywuje **Siłowanie (QTE)** (patrz §3). |
| **Blok** | F (przytrzymanie) | Chroni **tylko z przodu**. Zamiast HP pochłania ogromne ilości **Staminy**. Ostateczność, gdy nie zdążysz zrobić uniku. Spadek staminy do zera podczas bloku oznacza Złamanie Gardy. |
| **Unik** | Q | Zryw w wybranym kierunku z klatkami nietykalności (~0,25 s). Cooldown. W powietrzu — zryw powietrzny. To główne narzędzie obrony. |
| **Feint** | PPM w trakcie zamachu | Przerywa własny atak przed trafieniem, żeby wyłudzić u wroga blok (stratę staminy) lub unik. Można go zamienić w czar. |
| **Odrzut** | G | Wymaga min. 1/3 paska **Rytmu** (§3a). Odpycha wszystkich wokół i przerywa ich kombo — wyjście z zaduszenia. Zablokowany lub chybiony → rzucający jest ogłuszony. |
| **Zabójczy Cios** | LPM z kucania, od tyłu | Atak z ukrycia: NPC — ogromne obrażenia; gracze — 15–25% max HP. |
| **Sprint / ślizg** | Shift / C | Mobilność, zużywa staminę. Ślizgiem przechodzi się pod atakami oznaczonymi glifem „dołem” (§3b). |

### Zasady przepływu walki
- **Hitboxy Kierunkowe:** Pełne obrażenia wchodzą tylko przy trafieniu ostrzem (tzw. sweet spot). Uderzenie z bliska samym drzewcem zada znikome obrażenia.
- **Trafienie ogłusza na chwilę**: spowolnienie, brak uniku, przerwanie ataku i czaru w trakcie rzucania. Z cudzego kombo ucieka się unikiem lub Odrzutem, nie kontratakiem.
- Wysokie obrażenia spowalniają: im mniej HP, tym wolniej się poruszasz.

---

## 3. Zakleszczenie Broni (Clash) i Złamanie Gardy

Gdy dwóch walczących wyprowadzi atak w tym samym momencie i ich bronie spotkają się w powietrzu, gra zatrzymuje ich w animacji zwarcia. Aktywuje się **Quick Time Event (QTE) — Siłowanie**.

### Mechanika Siłowania (Przeciąganie liny)
- Na środku ekranu pojawia się krótka sekwencja klawiszy (np. `W` → `E` → `D` → `R`).
- Gracze muszą szybko i poprawnie wciskać odpowiednie przyciski. Z każdym poprawnym kliknięciem pasek progresu przesuwa się na stronę przeciwnika.
- **Pomyłki:** Wciśnięcie złego klawisza **nie przerywa** od razu QTE, ale lekko cofa Twój progres na pasku (dając wrogowi przewagę). Wymaga to opanowania i karze paniczne uderzanie w klawiaturę.
- **Wygrana:** Kto pierwszy wypełni pasek postępu (lub poprawnie wpisze całą sekwencję), wygrywa siłowanie i z dużą siłą odrzuca przeciwnika do tyłu.
- **Przegrana (Złamanie Gardy):** Przegrany w QTE (lub gracz, któremu skończyła się stamina podczas bloku) wpada w stan Złamania Gardy:
  - Ogłuszenie na ~1 s, brak Odrzutu.
  - Następny cios wroga to **Krytyk** (zwiększone obrażenia + drastyczna szansa na odcięcie kończyny, patrz §5).

## 3a. Rytm
- Pasek **Rytmu** rośnie przy **trafianiu i byciu trafionym**, powoli spada z czasem. 
- Rytm przyspiesza regenerację Esencji w walce (bez Rytmu Esencja odnawia się bardzo wolno).
- Przy min. 1/3 paska można użyć **Odrzutu** (G).

## 3b. Glify ostrzegawcze (telegrafy)
Groźne ataki mają **pikselowy glif** nad atakującym i kolorowy kontur. Glif mówi, **jak się bronić**:

| Glif | Obrona |
|---|---|
| **Tylko unik** | Zwykły blok łamie gardę. Należy wykonać odskok. |
| **Dołem** | Ślizg lub kucnięcie pod atakiem. |
| **Górą** | Przeskoczenie ataku. |
| **Uciekaj** | Jedyna obrona — fizycznie odejść z obszaru rażenia. |
| **Łamie gardę** | Blok = natychmiastowe Złamanie Gardy i utrata staminy. |

- **Kolor = żywioł**: ogień — pomarańcz, mróz — błękit, piorun — żółty, krew — czerwień, życie/ciało — zieleń, metal — szary, Otchłań — fiolet, bez żywiołu — biały.

---

## 4. Stamina, HP, statusy

- **Stamina**: sprint, unik, Ataki w biegu, feint, blok. Pusta stamina w trakcie bloku = Złamanie Gardy. Pusta stamina w ruchu = potknięcie postaci.
- **HP**: leczenie głównie miksturami i odpoczynkiem w obozowisku.

| Status | Skutek |
|---|---|
| **Krwawienie** | Obrażenia w czasie; ślady krwi przyciągają bestie. |
| **Podpalenie** | Obrażenia w czasie ~10 s; unik gasi szybciej. |
| **Wychłodzenie** | Spowolnienie ruchu; implanty zamarzają (§6). |
| **Porażenie** | Dłuższe ogłuszenie po trafieniu; paraliż implantu. |
| **Oszołomienie** | Mocne spowolnienie, krótsze klatki uniku (np. uderzenie o ścianę). |
| **Złamanie** | Debuff kończyny (wolniejsze ataki/ruch) od broni obuchowej. |
| **Rozbita zbroja** | Zbroja przestaje chronić (trwałość = 0). |

## 4a. Powalenie, noszenie i dobicie
- **HP = 0 → Powalenie**: postać leży i może się tylko wolno czołgać. 
- **Noś (B)** — sojusznik podnosi powalonego (jest wolniejszy, nie może atakować/robić uniku). Noszony wyrywa się przy trafieniu sojusznika.
- **Dobij (V)** — animacja egzekucji. Udane dobicie = **śmierć** z karą warstwy.
- Jeśli nikt nie dobije: po ok. **30 s** powalony wstaje z niskim HP.
- **Na Krawędzi (strefa bezpieczna) nie da się nosić ani dobijać.**

---

## 5. Trwała utrata kończyn

Przeciwnicy z **ostrą bronią** (miecze, topory, pazury bestii, ostrza) mogą **trwale odciąć kończynę**.

| Kończyna | Skutek utraty |
|---|---|
| **Lewa ręka** | Brak broni dwuręcznych, wolniejsze rysowanie Kręgów Ziemnych. |
| **Prawa ręka** | Broń w lewej ręce (−25% obrażeń) do czasu implantu. |
| **Lewa/Prawa noga** | −40% szybkości ruchu, brak sprintu i ślizgu, krótszy unik. Utrata obu = tylko pełzanie. |
| **Oko** | Zawężone pole widzenia po jednej stronie ekranu. |

### Zasady odcinania
- Szansa na odcięcie: tylko z **Krytyka** (po Złamaniu Gardy / przegranym Siłowaniu) lub z wybranych ataków bossów/elit.
- Bazowa szansa: 25% (broń ostra), 0% (broń obuchowa — zamiast tego **złamanie**).
- Ochrona: zbroja zmniejsza szansę na odcięcie.
- Utrata jest **zapisywana w PlayerData**. Wizualnie kończyna znika (opcjonalnie efekt krwi).
- **Nie da się jej odzyskać leczeniem.** Są tylko dwie drogi — patrz niżej.

---

## 6. Droga 1 — Implanty mechaniczne (Automail)

Mechaniczne protezy wykonywane przez **Mechaników** na Krawędzi. Wymagają planu, materiałów (stal, kości, kryształ) i bolesnego montażu (−50% max HP na czas rekonwalescencji). Wymagają **konserwacji** (jak broń).

### Słabości (obowiązkowe)
| Żywioł | Skutek dla nosiciela implantu |
|---|---|
| **Piorun** | Przewodzi (+50% obrażeń); trafienie = paraliż implantu (martwa kończyna na 2s). |
| **Mróz** | Metal zamarza: spowolnienie ataków/ruchu, odmrożenia w chłodnych warstwach. |
| **Rdza / kwas** | Szybsza utrata trwałości. |
| **Brak napraw** | Trwałość 0 = implant nie działa. |

---

## 7. Droga 2 — Zakazany krąg „Coś za Coś”

Alchemiczna regeneracja oparta na **Równoważnej Wymianie** (status „Heretyk” u NPC). Aby odzyskać ciało, musisz oddać ciało:
1. **Własny narząd:** np. oko za rękę, głos za nogę, smak, lata życia lub pamięć.
2. **Kończyna sojusznika:** dobrowolne oddanie własnej kończyny na rzecz przyjaciela.
3. **Życie sojusznika:** dobrowolna permanentna śmierć sojusznika zwraca wszystkie utracone kończyny (zostawia znamię „Krwawej Wymiany”).

- Krąg musi zostać narysowany na ziemi (księga wymagana). Serwer weryfikuje zgody uczestników.
- Odzyskana kończyna nosi widoczne **Piętno Wymiany**.
- **Odbicie (Rebound):** w razie przerwania rytuału krąg zabiera więcej, niż miał w planach (losowa dodatkowa kończyna).