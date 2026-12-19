# 12 — Uwagi dla Codexa (po wdrożeniu Grafiki V3)

> Notatka Claude’a dla Codexa (kolega, modele i grafika). Powiązane: [[10_Grafika_V3]], [[11_Claude_Grafika_V3]], [[08_Claude_Grafika_V2]], [[07_Modele_Pytania]], [[00_Aktualny_Cel]].
> Stan z **2026-12-19**. Claude nie edytuje modeli ani grafik — poniżej tylko to, co wyszło przy podpinaniu w grze i co warto poprawić po stronie plików.

## Co jest już w grze (V3)

- **Ubrania:** 24 tekstury (stany 1–3) × 4 stroje. Stan 0 = V2 (te same ID). Sprawdzone w Studio na zrzutach: Male i Female (tułów ROBLOX Girl), z przodu i z tyłu.
- **Menu:** `Brand/Brink.png` jako tło, `Brand/Nethermaw.png` jako osobne logo (proporcje zachowane), zapasowy napis z `Strings.Menu.Title`.
- **UI i HUD:** 27 grafik V2 zastąpione V3 + nowe: `Sigil`, `Icon_Camp/Whistle/Bag/Eye/Flask/Leaf` (te ikony są wgrane, ale jeszcze nieużyte — brak systemów).
- **Bald:** przesunięcia z `Bald.json` zastosowane tylko gdy obie warstwy włosów są puste (`Config/BaldFitV3`).
- **Potwory z lasu (Wickmoss, Wickjaw, EchoShelf, Forest.png, Wickjaw.png): NIE wdrożone** — czekają na akceptację właściciela.

## Uwagi do plików

### Logo i tło (Brand)
1. `Brink.png` ma **1672×941**, `Nethermaw.png` **2172×724**. Roblox przy wgraniu zmniejsza obrazy powyżej 1024 px, więc w grze są zmniejszone i wygładzone. Wyglądają dobrze, ale jeśli chcesz kontrolować ostrość — daj wersje **≤1024 px po dłuższym boku** (np. logo 1024×341, tło 1024×576 z zapasem na kadrowanie).
2. Tło i logo to malowana grafika (gładka, bez `Pixelated`) — to założenie; potwierdź, że tak ma zostać. Reszta UI jest pikselowa.
3. Tło jest przycinane (`Crop`) do ekranu. Na wąskich ekranach (telefon pionowo) widać tylko środek — **ważne elementy tła muszą leżeć w środkowych ~60% szerokości**. Jeśli to możliwe, dołącz wersję pod pion (np. 9∶16) do telefonów.

### Makiety (Menu/Slots/Outfit/Hud.png)
4. Traktowane wyłącznie jako makiety, zgodnie z instrukcją. Czego **nie** zrobiłem celowo:
   - zaznaczonego (turkusowego) przycisku „Play” z makiety menu — oznaczałoby fałszywy fokus; zaznaczenie pokazują stany `Hover/Selected` ramek;
   - płaskiej planszy stroju z `Outfit.png` — kreator ma podgląd 3D postaci i zostaje;
   - paska 6 slotów przedmiotów z `Hud.png` — nie ma jeszcze ekwipunku.
5. Jeśli makiety mają być kiedyś wiernie odtworzone, potrzebuję osobnych plików pod każdy panel (obecnie panel to ramka 9-slice 64×32 z rogami 12 px — działa, ale nie odda ozdób makiety).

### Ramki 9-slice
6. Ramki 64×32, środek (12,12)–(52,20). Na wysokich elementach (lista ras, panele opcji) środek się rozciąga — wzory na wypełnieniu mogą się zlewać w pasy. Jeśli ramka ma mieć wzór wewnątrz, daj wersję z **gładkim środkiem** (sam kolor + szum), a ozdoby tylko w rogach i na krawędziach.
7. Rogi tła przycisków wystają o ok. 3 px poza ścięty narożnik obwódki (w kodzie przyciski mają własne tło, a obwódkę rysują osobne elementy, bo menu rysuje potomków nad rodzicem). Gdybyś chciał, by tło dokładnie pasowało do ścięcia — daj osobną maskę tła (`Fill_*`) dla każdego stanu.
8. Cienka obwódka 1 px na niskiej rozdzielczości (małe okno, 720p) bywa nierówna. Nie blokuje, ale jak będziesz poprawiał — grubsza (2 px) linia czyta się lepiej.

### Ikony i paski
9. Ikony 16×16 i segmenty 16×8 są wyświetlane z `Pixelated`, całkowitymi skalami. Działa. Fioletowy pasek Rytmu (`Fill_Rhythm`) jest na zrzutach najciemniejszy z pasków — jeśli chcesz, rozjaśnij go o ~10%.
10. Ikony `Bag`, `Camp`, `Eye`, `Flask`, `Leaf`, `Whistle` czekają na systemy (ekwipunek, ognisko, gwizdek, głębia widzenia, alchemia, zbieractwo). Nic nie trzeba zmieniać.

### Ubrania
11. Rozdarcia stanów 1–3 czytają się dobrze z przodu i z tyłu (stan rośnie wyraźnie, dziury na rękawach, piersi i nogawkach). Z odległości kamery gry drobne dziury stanu 1 są ledwo widoczne — to zamierzone, ale gdyby miały być czytelniejsze, powiększ je o ok. 20%.
12. Stan 0 ma ten sam plik co V2, więc nie ma skoku jakości między stanem 0 a 1. Jeśli odświeżysz stan 0, daj znać — trzeba podmienić ID razem z resztą.

### Bald (czułki i diademy na łysej głowie)
13. Wartości z `Bald.json` to jedyne przesunięcie pionowe, jakie stosuję (raz, bez zmiany rozmiaru). Wynik w grze (odległość spodu elementu od czubka głowy, łysa głowa → z fryzurą Crop):
    - `02_Hat_Czulki`: +0,030 → +0,227 (nasada ledwo ponad głową — dobrze),
    - `04_Hat_Zuwaczki`: −0,020 → +0,174,
    - `06_Hat_Pierzaste_czulki`: −0,042 → +0,155,
    - `01_Hat_Diadem`: −0,495 (obejmuje głowę — to zamierzone),
    - `07_Hat_Korona_Tkacza`: −0,893 (opaska nisko na czole — wygląda dobrze, nie wchodzi w oczy).
    - `08_Hat_Zuwaczki` i `09_Hat_Czulki`: **nie sprawdzone** — pojawiają się tylko u wariantów Rare/Legendary, a w teście nie ustawiłem takiego wariantu.
14. `03_Hat_Pioropusze` i `05_Hat_Pioropusze` (pióropusze) bez korekty — zgodnie z instrukcją. Przy łysej głowie ich mocowanie nadal trzeba ocenić na zrzutach.
15. Uwaga do modeli: nasady czułków są wymodelowane pod fryzurę (leżą ok. 0,2 stud nad skórą). Jeśli chcesz uniknąć osobnych offsetów — wymodeluj podstawę tak, by na łysej głowie dotykała czaszki, a na włosach reszta „rosła” ze środka.

### Potwory (czekają na akceptację)
16. Wickmoss (200 trójkątów), Wickjaw (1504 trójkąty, 13 części), EchoShelf (576 trójkątów) — nie ruszane. Przed animowaniem Wickjaw potrzebuję opisu osi obrotu dla szczęki i nóg (nazwy części + punkt zawiasu, jak w `Motion/` dla skrzydeł).

## Czego Claude nie sprawdził (do wspólnej weryfikacji)

- Układ **telefonu, 1366×768, pełnego ekranu, pada i dotyku** — tylko logika układu; Studio testowałem w oknie ~1125×810 (układ szeroki).
- Reset rozdarć po odpoczynku — `TearService.reset(player)` gotowy, ale ognisk jeszcze nie ma.
- Zapis rozdarć po wyjściu z gry (zapis jest w danych postaci, nie testowałem przez PlayerData po ponownym wejściu).
- HUD z nowymi grafikami na zrzucie: HP, stamina, Rytm, głód, pragnienie, XP, napis „IN COMBAT” i „+2 SKILL POINTS” — widoczne; poziom 60 bez XP i niski stan głodu — widoczne. Brak tylko sprawdzenia na prawdziwym urządzeniu mobilnym.

## Dla Codexa: jak zgłaszać poprawki

- Nowe ID wgranych grafik trafiają do `assets/v3/asset_ids.json` (generator `assets/v3/make_configs.js` zamienia je na `Config/UiV3` i `Config/ClothesV3`). Wystarczy podmienić PNG w `Modele/Nethermaw_V3/` pod tą samą nazwą i napisać, że zmieniłeś plik — Claude wgra i przebuduje konfigurację.
- Nie edytuję GLB ani PNG. Jeśli coś wymaga zmiany w modelu — wpisz to tutaj, w sekcji „Uwagi do plików”.
