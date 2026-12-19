# 04 — Rzemiosło i Postać

> Nazwy w nawiasach (EN) to teksty w grze — gra jest po angielsku (`CLAUDE.md` §5, `06_Slownik_PL_EN.md`).

## 0. Menu główne i sloty postaci (PRIORYTET #1)

### Przepływ
1. Gracz wchodzi do gry → **Menu główne**. Postać nie jest jeszcze zespawnowana. Kamera pokazuje scenę 3D:
   Krawędź nad rozpadliną, mgła, światła w dole. Logo **NETHERMAW**.
2. Przyciski: **PLAY**, **REDEEM CODE**, **SETTINGS**.
3. **PLAY** → **„Choose your character”** (układ wzorowany na wyborze slotów z Calamity — referencja użytkownika
   2026-12-13): nagłówek z podpisem NETHERMAW i cienką linią, **rząd 4 kart** (więcej → druga strona, „1 / 2”).
   Każda karta: cienka ramka, mały napis „SLOT n”, w środku **kreskowana ramka**. Wybrana karta ma jasną ramkę i lekko rośnie.
   **A / D** (strzałki, D-pad) wybiera kartę, **Enter** (pad: A) zatwierdza; myszka: najechanie wybiera, kliknięcie zatwierdza.
   Podpowiedzi klawiszy w lewym dolnym rogu: `[A][D] SELECT  [ENTER] CHOOSE`. Kolejność kart:
   - **Zajęte sloty** — imię, Race, Lineage (jeśli jest), Variant (kolor rzadkości), Level, Whistle, Deepest, Played.
     Enter / klik → okno z imieniem postaci: **Select** (graj; spawn docelowo w `spawnCamp`), **Customize**, **Delete**
     (potwierdzenie **wpisaniem imienia**, nieodwracalne), Back.
   - **Jedna karta z plusem** zaraz za postaciami (jeśli konto ma < 6 postaci). Gdy jest wolny slot — „+ New character / EMPTY”
     → kreator (§1); nowy gracz trafia tak do kreatora od razu przy pierwszym kliknięciu. Gdy wolnego slotu nie ma — „+ New slot / UNLOCK”
     → od razu **okno zakupu Robloxa** (Developer Product, §7). Kod na slot wpisuje się w **REDEEM CODE** w menu głównym, nie na karcie.
   - **Customize** — ten sam ekran co kreator, dwa kroki: **Appearance** (płeć, skóra, kolor włosów i oczu; darmowe, zapis przyciskiem Save)
     i **Variant** (ten sam krok co w kreatorze, niżej), losowanie zmienia wariant istniejącej postaci.
     Rasy, linii, brzemion, ubrania ani imienia tu nie zmieniamy.

### Sloty
- **Na start: 1 darmowy slot.** Maksymalnie **6 slotów** na konto.
- **Kod premierowy** (na release) daje **+1 slot za darmo** (raz na konto).
- Kolejne sloty — **płatne: Developer Product kupowany wielokrotnie, +1 slot za zakup** (decyzja użytkownika 2026-12-13)
  albo **za kod** w zakładce Redeem Code. Zakupy obsługuje `PurchaseService` (ProcessReceipt, `processedReceipts`).
- `slotsUnlocked` = ile postaci gracz może mieć naraz; nowa postać trafia do pierwszego wolnego klucza "1".."6".
- Każdy slot to **osobna postać**: własna rasa, poziom, ekwipunek, waluta, kończyny, drzewko.
  Wspólne dla konta: odblokowane sloty, wykorzystane kody, ustawienia, historia zakupów.

### Zmiana postaci i wychodzenie z gry
- Powrót do menu (zmiana slotu) — tylko na Krawędzi lub w obozowisku i **poza walką**.
- **Wyjście z gry w trakcie walki** (znacznik walki aktywny ~15 s po ostatnim ciosie) = **śmierć** z karą warstwy
  (`01_Swiat_i_Otchlan.md` §6). Ochrona przed ucieczką z przegranej walki.
- **Stan (2026-12-13):** znacznik = atrybut gracza `CombatTagUntil` (czas serwera, `Config/Combat.TAG_SECONDS`), ustawia tylko serwer (`Util/CombatTag`).
  Wyjście ze znacznikiem → kara jak za śmierć w warstwie, w której stała postać. Wyłączenie serwera nie karze. Powrót do menu w trakcie gry — jeszcze nie ma.

### Kody
- Lista kodów trzymana **na serwerze** (`ServerScriptService`, nie w ReplicatedStorage — klient nie może podejrzeć niewydanych kodów).
- Kod działa **raz na konto**; wielkość liter bez znaczenia; data ważności opcjonalna.
- Limit prób: 5 na minutę (ochrona przed zgadywaniem).
- Nagrody kodów: slot (tylko kod premierowy), w przyszłości kosmetyka / przedmioty.

### Imię postaci (zaimplementowane)
- 3–20 znaków: litery, spacje, apostrof, myślnik; zaczyna się literą. Imiona mogą się powtarzać (także między graczami).
- Przechodzi filtr tekstu Robloxa (`TextService`) — maks. jedna próba na minutę na gracza (wymóg Robloxa).
- Usuwanie: wpisane imię porównywane bez względu na wielkość liter.

---

## 1. Kreator postaci

Otwiera się z karty z plusem („New character”).

### Stan wdrożenia (2026-12-13)
- Zrobione: wszystkie kroki (Lineage tylko u Beastkin i Insectoid), opis wybranej opcji i
  „Your Character” po prawej, podgląd postaci na środku (obrót przeciąganiem). Krok **Race** pokazuje opis rasy, plusy (zielone) i minusy (czerwone).
  Krok **Variant** (osobna zakładka zaraz po rasie i linii): wariant jest losowany **przy wejściu w krok** (pierwsze losowanie darmowe, zapisane na koncie jako szkic dla tej rasy), można przelosować za spin; Finish zapisuje postać z tym wariantem.
  Serwer sprawdza wszystkie wybory (`CharacterChoices`) i filtruje imię. Okna „Your Variant” po stworzeniu już nie ma — wariant gracz widział w kreatorze.
- **Ciało R6 (2026-12-13, decyzja użytkownika):** Female = klasyczne R6 z tułowiem „ROBLOX Girl” (bundle 282), Male = klasyczne R6 — kończyny są osobnymi
  częściami (odcinanie, `02_Walka_i_Implanty.md`). Twarz = warstwy tekstur (oczy, tęczówki barwione kolorem oczu, usta, znaki), pixel-art — od 2026-12-15 jako `Texture` na 6 paskach wokół głowy (Decal na siatce Head jest rozmyty), pas v 0,15–0,85. Oczy mają wersję męską i kobiecą (2026-12-16): ten sam kształt do wyboru, a gra sama bierze wersję wg płci — męska bez rzęs i kreski, cieńsza linia, płaska powieka.
  Ubrania = klasyczne Shirt/Pants (gładkie) — od 2026-12-17 z generatora `assets/clothes/clothesgen.js` (4 zestawy startowe z detalami).
  **Cechy ras jako modele 3D (2026-12-17):** low poly + pikselowa tekstura (`assets/traits/traitgen.js`), dla rasy, linii i wariantu — np. Modliszka: trójkątna głowa z oczami złożonymi i żuwaczkami, kosy na przedramionach; Kamieniosercy: Kamień Bestii w piersi. Warianty zmieniają kolory, część dokłada własny kształt (Spined, Pearlscale, Capcrown, Moldling, Mossback, Bloomed), skórę (Paleface, Salt-Veined, Wayfarer) albo znak na twarzy (Wayfarer, Alchemist Blood, Abyss-Touched).
  **Głowy 3D (2026-12-17, decyzja użytkownika):** Chitynici (Mantis, Beetle, Spider, Moth), Gadzia i Ptasia linia oraz Kryształowcy mają całą głowę z modelu zamiast ludzkiej twarzy, **bez włosów**. Kreator pokazuje im własne sloty głowy zamiast fryzur i twarzy: Mantis — Eyes, Mandibles, Antennae, Crest; Beetle — Horn, Eyes, Mandibles; Spider — Eyes, Fangs, Fuzz; Moth — Antennae, Eyes, Ruff; Reptilian — Snout, Crest, Eyes; Avian — Beak, Crest, Eyes; Crystalkin — Shape, Crystals, Eyes (zawsze świecą). Kolor włosów = kolor akcentu (czułki, grzebienie, rogi), kolor oczu barwi oczy modelu. Te linie mają własną paletę „skóry” (pancerz, łuski, pióra), która barwi ciało i głowę; wariant z kolorem (np. Goldcarapace, Amethyst) ją nadpisuje. **Przebudowa modeli (2026-12-17, rój agentów — research w sieci + blueprinty):** głowy z płaszczyzn zamiast kul (modliszka = odwrócony trójkąt z oczami w narożnikach, żuk = ośmiokątny hełm z daszkiem, pająk = płaska twarz skakuna, ćma = futrzana główka w kryzie, gad = klin z brwią i ciężką szczęką, ptak = jajo z półką brwiową, kryształowiec = maska twarzy z kryształu); nowe opcje tylko dopisane na końcu slotów (zapisy postaci zostają ważne). Cechy ciała: uszy bryłowe z ciemnym wnętrzem, ogony omijające nogi, kosy modliszki, skrzydła ćmy z oczkami, płaszcz futra niedźwiedzia, płetwy z żebrami, liście w V, wieniec kwiatów, druzy kryształów, krater skał Kamieniosercych.
  Grafiki twarzy, włosów i ubrań może podmienić użytkownik (`assets/README.md`);
  do tego czasu: tymczasowe twarze Claude’a, voxelowe fryzury z kodu, ubrania jako kolory części ciała.
  Fryzury jako siatki „stylizowane bloki / low poly” z pikselową teksturą (od 2026-12-16): kanciaste kosmyki ze szpicami, płaskie cieniowanie; wszystkie z `assets/hair/hairgen.js`, barwione kolorem włosów. 49 fryzur (od 2026-12-16; 36–50 druga partia: 11 fryzur + 4 dodatki, dopisane na końcu, żeby numery zapisanych postaci się nie zmieniły): 1–9 dawne nazwy przerobione na siatki (bryły z kodu zostają tylko jako zapas), 10 Bald, 11 Messy, 12–29 nowe (m.in. wzorowane na anime: warkocz z anteną, kucyk wysoki, dwa kucyki, hime, wolf cut, kolce w górę, zaczesane do tyłu), 30–35 **dodatki** bez czapki (antena, warkocz, kucyk, kok, pasma przy twarzy, długi tył).
  **Druga fryzura** (`appearance.hair2`, 0 = brak): osobny wiersz „Hair 2” w kroku Appearance, nakładana na pierwszą (np. Crop + warkocz). Ten sam kolor włosów. Serwer sprawdza: 0 albo numer z listy; brak pola w starych zapisach = 0.
- **Twarz v2 (2026-12-15):** warstwy Decal 128×128 (Pixelated): 2 znaki (Marks, 20 + brak), oczy (28: 14 zwykłych, w tym „Classic”
  ze szkicu użytkownika, + 14 specjalnych ze znakiem w tęczówce, np. Starry, Feral, Abyssal z czarnymi białkami), brwi (13), nos (5), usta (14).
  Generator: `assets/faces/facegen.js`. Kolor tęczówki z palety oczu działa na każdych oczach.
- **Poprawki twarzy i kreatora (2026-12-15):** oczy i brwi zmniejszone o ~28%, znaki ściśnięte do środka — wszystko ≥ 22 px siatki projektowej od bocznych
  krawędzi płótna. Warstwy rysowane w siatce 512×512 (wyraźne, gładkie linie), zapisywane 1024×1024 najbliższym sąsiadem (boki głowy R6 się zaokrąglają). Każda warstwa twarzy ma własny ZIndex. **Własny kolor włosów i oczu:** ostatnie pole
  palety otwiera koło kolorów (odcień + nasycenie, pasek jasności); zapis jako `hairCustom` / `eyeCustom` (0xRRGGBB), kolor wariantu
  (np. Albino) dalej ma pierwszeństwo przed kolorem oczu. **Przybliżenie podglądu:** kółko myszy nad postacią albo klawisz Z (cała postać ↔ twarz).
  Poniższy opis wyglądu z brył dotyczy pierwszej wersji (R15) — cechy ras i barwy wariantów zostają, przeniesione na R6.
- **Menu w grze i powrót do menu (2026-12-20):** w świecie klawisz M (albo przycisk MENU / Select na padzie) otwiera panel „Expedition”: Resume, Change character, Main menu, Change server. Zmiana postaci i powrót do menu nie dołączają gracza ponownie — serwer (`SlotService.onLeaveToMenu`) zwalnia slot, usuwa model ze świata i zostawia zapis; odrzuca prośbę, gdy gracz jest w walce (znacznik 8 s). Panel nie zatrzymuje świata. Customize: pierwsze Cancel z niezapisanymi zmianami pyta „Discard?”. Ekran slotów: animowany jest tylko wybrany portret (Q/E obracają). Lista serwerów to `ServerListService` (MemoryStore + TeleportAsync); błąd zostawia postać na miejscu.
- **Living R6 (2026-12-19):** wygląd ma jedno źródło — `Util/SlotLook.build` (rasa, linia, wariant, wygląd, stan rozdarcia) — używane przez kreator, karty slotów (portret `Ui/SlotPortrait`) i świat, więc wylosowany wariant wygląda wszędzie tak samo. Pole `coat` (kolor kurtki, 0 = bez zmiany, 1–6 = `Appearance.CoatTints`) jest opcjonalne; zapisy bez niego działają. Losowanie wariantu w kreatorze jest animowane (pasek nazw przewija się 2,95 s, postać się obraca, wyhamowanie ląduje na wyniku z serwera, błysk w kolorze rzadkości); serwer, szanse 40/30/20/10 i zakupy bez zmian, animacja niczego nie zmienia w statystykach. Ruch pasywny cech ras: `Config/PassiveMotion` (z `Modele/Living_R6/Motion.json`). 16 nowych wariantów z pakietu to koncepcje (waga 0), nie weszły do losowania.
- **Wygląd (2026-12-13):** Body (Female/Male), 10 fryzur + 12 kolorów, 6 twarzy, 8 oczu + 8 kolorów, 6 ust, skóra.
  Wszystko z prostych brył budowanych w kodzie (`Shared/Config/Looks` + `Shared/Util/CharacterLook`), bez assetów:
  głowa to sześcian 8×8×8 „pikseli” (zaokrągloną głowę Robloxa ukrywamy), twarz to piksele 8×8 na przodzie, włosy to voxele wokół głowy.
  **Cechy ras i linii** są widoczne: uszy i ogony (Bestiokrwiści wg linii), łuski i ogon (Gadzia), pióra (Ptasia), pancerz / czułki / ostrza /
  skrzydła (Chitynici wg linii), płetwy (Toniowie), kapelusz (Grzybnicy), liście i kwiat (Listorodni), kryształy (Kryształowcy).
  **Warianty zmieniają barwy** cech (np. Albino — białe futro i czerwone oczy, Glowcap — świecący kapelusz, Lanterneye — świecące oczy,
  Abyss-Touched — jedno fioletowe oko). Rasy Toniów, Głębian, Grzybników, Listorodnych i Kryształowców mają **własne palety skóry** (po 5 odcieni).
  Podgląd w kreatorze pokazuje wariant od razu po losowaniu. Ubrania startowe: kolory koszuli / spodni / butów + dodatki (pas, naramiennik, fartuch, sakwy).
- W świecie postać wygląda tak samo jak w podglądzie (ten sam `CharacterLook`, bez avatara gracza z Robloxa).
- Płeć zmienia na razie tylko domyślną fryzurę (Female → Long, Male → Crop), nie kształt ciała.
- Klawisze: **Q / E** obrót podglądu (też przeciąganie), **Enter** następny krok, **Tab** krok wstecz (pad: L1/R1, B). Podpowiedzi w ramkach pod podglądem.
- Ekwipunek startowy zapisywany jako `{ id, count }`: Waterskin, 3× Dried Meat + przedmiot ubrania.
- Tło kreatora to na razie przyciemniona scena; wnętrze gildii — gdy powstanie mapa.

### Ekran (styl UI — `CLAUDE.md` §2)
- Tło: 3D wnętrze gildii na Krawędzi o zmierzchu, za oknem widać rozpadlinę. Postać stoi na środku sceny.
- U góry: **pasek kroków** z numerami — gracz przechodzi krok po kroku, może wracać (Tab / klik):
  **1. Rasa (Race) → [Linia (Lineage)] → 2. Wariant (Variant) → 3. Brzemiona (Burdens) → 4. Wygląd (Appearance)
  → 5. Ubranie (Outfit) → 6. Imię (Name) → 7. Potwierdź (Confirm)**.
- Po lewej: panel bieżącego kroku (karty do wyboru). Na środku: **podgląd postaci na żywo** (obrót klawiszami / myszką).
- Po prawej: panel szczegółów wybranej karty (opis, bonusy, słabości) i podsumowanie **„Your Character”**
  (rasa, linia, wariant, brzemiona, ubranie, imię).
- Na dole: podpowiedzi klawiszy w ramkach (ruch, wybór, obrót, następny krok). Przyciski **Next** / **Finish**.
- Obrazy z `ResampleMode = Enum.ResamplerMode.Pixelated`.

### Kategorie

| Kategoria | Opcje (start) | Uwagi |
|---|---|---|
| **Rasa** | 8 ras do wyboru (§1a) | Ukryta 9. rasa nie jest w menu. |
| **Linia** | tylko Bestiokrwiści i Chitynici | Wybierana (np. Wilcza, Modliszkowa). |
| **Wariant** | losowany | Nie da się go wybrać — losuje go serwer po wyborze rasy. |
| **Brzemiona** | min. 1, maks. 3 (§1b) | Trwałe na całą grę tej postaci. |
| **Płeć** | Kobieta, Mężczyzna | Zmienia bazowy model ciała i dostępne fryzury domyślne (obie listy dostępne dla obu płci). |
| **Włosy** | ~10 fryzur + paleta 12 kolorów | Własne modele/akcesoria — nie z Creator Store. |
| **Twarz** | ~6 kształtów (blizna, piegi, zmarszczki jako warianty) | |
| **Oczy** | ~8 kształtów + paleta kolorów | Kolor oczu zmienia się przy implancie oka. |
| **Usta** | ~6 kształtów | |
| **Kolor skóry** | paleta ~10 odcieni | Rasy mogą mieć własne palety (np. Kryształowcy). |
| **Ubrania startowe** | 4 zestawy: Rekrut Gildii, Zbieracz, Czeladnik Kowala, Uczeń Alchemika | Czysto kosmetyczne + 1 przedmiot startowy (patrz niżej). Brak bonusów statystyk. |

### Wygląd i uszkodzenia ubrania (decyzja 2026-12-19, do wdrożenia)

Klasyczne koszule i spodnie R6 zachowują gładkie cieniowanie. Otrzymane obrażenia zostawiają na materiale stopniowo powiększające się, schodkowe rozdarcia. Na tułowiu widać podszewkę, na rękawach i kolanach mogą powstać prześwity. To efekt wizualny, niezależny od trwałości pancerza i utraty kończyn. **Leczenie HP nie naprawia stroju. Dopiero ukończony odpoczynek przy ognisku lub odrodzenie przywraca stan początkowy.** W paczce są cztery stany 0–3. Propozycja progów i testy w [[08_Claude_Grafika_V2]].

Aktualny kierunek dla akcesoriów z „Reliktów popiołu II” zastępuje historyczny opis pełnych głów z 17 grudnia w objętych liniach. Zostają twarz i włosy, a pełną głowę zachowują Kryształowcy. Skrzydła harpii i ćmy, sterówki i ogon lamii mają docelowo 85% dawnej skali. Wysokie ozdoby mają krótsze końcówki. Skrzydła lekko składają się w biegu i walce, rozchylają przy skoku. Nie dają lotu. Styl low poly z subtelnymi detalami voxelowymi.

### Zestaw startowy wg ubrania

| Zestaw | Przedmiot startowy |
|---|---|
| Rekrut Gildii (Guild Recruit) | zardzewiały miecz |
| Zbieracz (Gatherer) | kilof + sierp |
| Czeladnik Kowala (Smith's Apprentice) | młot kowalski |
| Uczeń Alchemika (Alchemist's Apprentice) | kreda alchemiczna (bonus precyzji Kręgów Ziemnych po odblokowaniu węzła „Pierwszy Krąg”) |

Każda postać startuje też z **bukłakiem** i 3 porcjami suszonego mięsa (głód i pragnienie — `01_Swiat_i_Otchlan.md` §7).

### Walidacja (serwer)
- Klient wysyła **wybory jako ID** (np. `hair = 3`), nigdy gotowe obiekty/assety.
- Serwer sprawdza, czy każde ID istnieje w `Shared/Config/Appearance` / `Races` / `Burdens`; nieprawidłowe → odrzucenie kroku.
- Wariant losuje **serwer** — klient nie może go wybrać ani przelosować bez zakupu/przedmiotu.
- Brzemiona: 1–3, bez powtórzeń.
- Imię: długość 3–20 znaków, `TextService:FilterStringAsync`.
- Po zatwierdzeniu: zapis slotu do PlayerData, spawn na Krawędzi z Gwizdkiem Popiołu.

---

## 1a. Rasy

Każda rasa to **linia biologiczna** ukształtowana przez życie przy Otchłani. Rasa daje **pasywki** i **słabości**.
Wszystkie liczby — do balansu. Nazwy EN ras: `06_Slownik_PL_EN.md`.

### Zasady ras, linii i wariantów
- **Rasa** — wybierana darmowo w kreatorze.
- **Linia** — tylko Bestiokrwiści i Chitynici: wybierana darmowo (podrasa z innymi zdolnościami).
- **Wariant** — **losowany przez serwer**. Każda rasa ma 4 warianty.
  Wariant to: **wygląd** (kolor, znaki, detale) **+ jedna mała pasywka**, inna niż w pozostałych wariantach.
- **Rzadszy wariant ≠ silniejszy.** Rzadkość dotyczy wyglądu i nietypowości pasywki, nie jej siły.
  Wszystkie pasywki wariantów są „bocznymi ulepszeniami” rzędu ~5–10%.
- **Szanse (każda rasa):**

| Rzadkość | Szansa |
|---|---|
| Pospolity (Common) | 40% |
| Niepospolity (Uncommon) | 30% |
| Rzadki (Rare) | 20% |
| Legendarny (Legendary) | 10% |

- Ponowne losowanie wariantu: **spin** (`variantSpins` na koncie, wspólne dla postaci). **Każde konto dostaje 3 spiny na start**;
  kolejne z kodów (`reward = "spins"`), Developer Product (§7) i gry. Zużywane w kreatorze lub w Customize → krok Variant.
- **Krok Variant** (wzór: referencja użytkownika 2026-12-13): po prawej lista rzadkości z szansą (np. „LEGENDARY 10%”) i nazwą wariantu pod spodem,
  najechanie na wariant pokazuje jego pasywkę po lewej; niżej liczba spinów, przycisk **Roll - 1 Spin** i wynik („You rolled: …”).
  Pierwszy wariant dla rasy losuje się za darmo i jest zapamiętany (zamknięcie kreatora go nie zmienia).

### Lista ras

| # | Rasa | Opis | Mocne strony | Słabości |
|---|---|---|---|---|
| 1 | **Ludzie** | Najpowszechniejsi. Brak specjalnych narządów, ale ciało świetnie znosi modyfikacje. Najbardziej elastyczni. | lepsza kompatybilność z alchemią i implantami; brak narzuconej specjalizacji; łatwiejsze eksperymenty na ciele; dostęp do wszystkich Ścieżek przemiany | brak naturalnych odporności i wyjątkowych narządów |
| 2 | **Bestiokrwiści** | Dziedziczne cechy zwierząt (uszy, ogon, pazury, sierść, łuski, zmysły). Nie efekt eksperymentu — naturalna linia krwi. | zmysły i ruch zależne od linii; instynkty rozwijane w grze | linia daje konkretne predyspozycje, ale nie zdolności innych linii |
| 3 | **Głębianie** | Potomkowie osad przy wejściach do Otchłani. Przystosowani do ciemności, wilgoci i głodu przez pokolenia (nie przez Klątwę). | lepsze widzenie w mroku; wolniejszy spadek głodu i pragnienia; tolerancja warunków podziemnych; szybsza adaptacja do nowych warstw | przystosowanie **nie chroni** przed Klątwą Wynurzenia ani silnymi anomaliami |
| 4 | **Toniowie** | Humanoidalna linia z wodnych osad. Zmienione płuca, dodatkowe struktury oddechowe, błony pławne. Wyglądają głównie po ludzku. | dłużej pod wodą; szybsze pływanie; orientacja w zalanych jaskiniach; dostęp do ukrytych przejść podwodnych | szybciej tracą pragnienie; część zdolności wymaga nawodnienia; brak pełnej odporności na ciśnienie i temperaturę |
| 5 | **Chitynici** | Humanoidy z cechami owadów, chitynowy pancerz, czasem dodatkowe narządy czuciowe. Nie każdy ma skrzydła czy 6 kończyn. | naturalny pancerz; wyczuwanie drgań i ruchu; wspinaczka; zdolności linii | chityna pęka od ciężkich (obuchowych) ciosów; uszkodzony pancerz trzeba odbudować |
| 6 | **Grzybnicy** | Ciało współistnieje z kolonią grzybni, która przenika tkanki. Nie „człowiek z grzybem na głowie”. | regeneracja zależna od pożywienia; zarodniki; odporność na część toksyn; wyczuwanie otoczenia grzybnią; krótkotrwałe struktury grzybowe | wrażliwość na ogień i niektóre substancje; regeneracja tylko gdy głód > 50%; przesuszenie (pragnienie = 0) mocno osłabia |
| 7 | **Listorodni** | Tkanki współpracują z roślinną strukturą: włókna, korzenie, liście, organy magazynujące wodę i energię. | regeneracja w dobrych warunkach; pnącza i więzy; magazyn wody (wolniejsze pragnienie); zdolności zależne od światła | słaba regeneracja w ciemności i suszy (**głębiny to dla nich wyzwanie**); podatni na ogień; część zdolności wymaga przygotowania |
| 8 | **Kryształowcy** | Kości, skóra lub narządy zawierają kryształy. Ciało gromadzi i przewodzi energię — cenne dla alchemików. | naturalna ochrona wybranych części ciała; mały magazyn Esencji; interakcje z reliktami; zdolności rezonansu kryształów | cięższe ciało; ryzyko pęknięcia kryształów; odbudowa wymaga czasu lub materiałów |
| 9 | **Kamieniosercy** *(ukryta)* | Wypaczeni przez Otchłań, ale z zachowanym człowieczeństwem. Przy sercu mają **Kamień Bestii** — wyjątkowy narząd. | nietypowa anatomia; aktywowana zdolność Kamienia Bestii (krótka forma bojowa); ogromna wartość dla badaczy Otchłani | Kamień Bestii to wrażliwy punkt — jego uszkodzenie (Krytyk w klatkę) wyłącza zdolność do odpoczynku w obozie |

### Statystyki ras (liczby — decyzja użytkownika 2026-12-13: konkretne wartości, wolna ręka; do balansu)

Wartości w %. Kod: `Shared/Config/Races` (`stats`), kierunek dobry/zły: `Shared/Config/Stats`, teksty EN: `Strings.Stats`.
W kreatorze plusy są zielone, minusy czerwone; pod liczbami zostają cechy opisowe (zdolności), których nie da się zapisać liczbą.
**Na razie to tylko dane i opis** — systemy walki i przetrwania podłączą je, gdy powstaną.

| Rasa | Plusy | Minusy |
|---|---|---|
| Ludzie | +10% max Esencji, +5% XP, −25% czasu rekonwalescencji po implancie | brak naturalnych odporności (opis) |
| Bestiokrwiści | +5% szybkości ruchu, +10% max staminy | +10% tempa głodu |
| Głębianie | +25% widzenia w mroku, −15% tempa głodu, −15% tempa pragnienia | −5% max HP |
| Toniowie | +25% szybkości pływania, +100% czasu pod wodą | +25% tempa pragnienia |
| Chitynici | −15% obrażeń ciętych, +20% szybkości wspinaczki | +20% obrażeń obuchowych |
| Grzybnicy | −25% obrażeń od trucizn, +15% otrzymywanego leczenia | +20% obrażeń od ognia, +15% tempa pragnienia |
| Listorodni | +10% otrzymywanego leczenia, −20% tempa pragnienia | +20% obrażeń od ognia |
| Kryształowcy | +15% max Esencji, −10% obrażeń ciętych | −5% szybkości ruchu, +10% obrażeń obuchowych |
| Kamieniosercy | +10% max HP, −10% obrażeń postury | Kamień Bestii — wrażliwy punkt (opis) |

### Linie Bestiokrwistych

| Linia | Pasywka linii |
|---|---|
| **Wilcza** (psowata) | węch i tropienie (ślady wrogów, krwi, rud) |
| **Kocia** | skradanie, refleks, zwinność |
| **Niedźwiedzia** | większa siła i wytrzymałość |
| **Gadzia** | odporność na warunki środowiska, twardsza skóra |
| **Ptasia** | równowaga i kontrola upadku |

### Linie Chityników

| Linia | Pasywka linii |
|---|---|
| **Żukowa** | mocniejszy pancerz |
| **Modliszkowa** | szybkie i precyzyjne ataki |
| **Pajęcza** | wspinaczka i pułapki |
| **Ćmia** | rozwinięte zmysły i orientacja w ciemności |

### Warianty ras

Kolejność w każdej rasie: Pospolity / Niepospolity / Rzadki / Legendarny. U Bestiokrwistych i Chityników wariant działa
niezależnie od linii (zmienia umaszczenie / barwę pancerza).

| Rasa | Wariant (EN) | Wygląd | Pasywka |
|---|---|---|---|
| Ludzie | Krawędzianin (Brinkborn) | zwykły | +5% XP z rzemiosła |
| | Wędrowiec (Wayfarer) | ogorzała skóra, blizny | głód i pragnienie spadają 10% wolniej |
| | Krew Alchemików (Alchemist Blood) | znamię w kształcie kręgu | +5% max Esencji |
| | Muśnięty Otchłanią (Abyss-Touched) | dwukolorowe oczy | pasek Obciążenia Klątwy widoczny wcześniej (ostrzeżenie przed stopniem 1) |
| Bestiokrwiści | Pręgowany (Striped) | pręgi | +3% szybkości ruchu |
| | Bury (Dun) | gęsta, matowa sierść | −10% czasu Wychłodzenia |
| | Albinos (Albino) | biała sierść, czerwone oczy | +10% obrażeń Zabójczego Ciosu |
| | Cienioskóry (Shadowpelt) | czarna sierść, świecące oczy | +10% skuteczności skradania |
| Głębianie | Bladolicy (Paleface) | blada skóra | +5% max staminy |
| | Mokrooki (Wet-Eye) | duże, ciemne oczy | +10% zasięgu widzenia w mroku |
| | Solnożyły (Salt-Veined) | białe żyłki pod skórą | −10% obrażeń od trucizn |
| | Lampooki (Lanterneye) | oczy lekko świecą | własne słabe światło wokół postaci |
| Toniowie | Rafowiec (Reefling) | plamki koralowe | +5% szybkości pływania |
| | Mulisty (Silt) | szarozielona skóra | +10% czasu pod wodą |
| | Perłołuski (Pearlscale) | perłowe łuski na karku | powolna regeneracja HP w wodzie |
| | Świetlik Głębin (Deepglow) | świecące pasy | podwodne bestie zauważają go później |
| Chitynici | Matowy (Dullshell) | matowy pancerz | +5% trwałości pancerza chitynowego |
| | Opalizujący (Iridescent) | tęczowy połysk | −10% czasu Oszołomienia |
| | Kolczasty (Spined) | kolce na przedramionach | wróg bijący gołymi rękami dostaje małe obrażenia |
| | Złotopancerny (Goldcarapace) | złoty pancerz | pęknięty pancerz odbudowuje się 25% szybciej |
| Grzybnicy | Pleśniak (Moldling) | białe nitki grzybni | +5% leczenia z jedzenia |
| | Kapeluszowy (Capcrown) | mały kapelusz grzyba | zarodniki działają 20% dłużej |
| | Świecący (Glowcap) | bioluminescencja | własne słabe światło wokół postaci |
| | Fioletowy Rdzeń (Violet Core) | fioletowe żyłki | −20% czasu halucynacji Klątwy |
| Listorodni | Mszysty (Mossback) | mech na plecach | +5% regeneracji w świetle |
| | Jesienny (Autumnal) | czerwone liście | −5% obrażeń od ognia |
| | Kwitnący (Bloomed) | kwiaty we włosach | co 60 s w walce pnącza blokują 1 lekki cios |
| | Nocny Kwiat (Nightbloom) | ciemne płatki, blade światło | regeneracja działa (w połowie) także przy bioluminescencji |
| Kryształowcy | Kwarcowy (Quartz) | przejrzyste kryształy | +5% max Esencji |
| | Ametystowy (Amethyst) | fioletowe kryształy | kryształy mocy w ekwipunku działają 5% silniej |
| | Obsydianowy (Obsidian) | czarne kryształy | −15% szansy na pęknięcie kryształów ciała |
| | Pryzmatyczny (Prismatic) | rozszczepia światło | wyczuwa relikty w promieniu ~30 studów |
| Kamieniosercy | Szary Kamień (Greystone) | szary Kamień Bestii | +5% max HP |
| | Żyłkowany (Veined) | kamień z czerwonymi żyłami | zdolność Kamienia ładuje się 10% szybciej |
| | Krwawy Kamień (Bloodstone) | czerwony, pulsujący | 3% kradzieży życia w formie bojowej |
| | Kamień Otchłani (Abyssstone) | czarny, z gwiazdkami światła | +15% progu bezpiecznego wynurzania (Klątwa) |

### Kamieniosercy — jak zdobyć
- Nie ma ich w kreatorze. Każdy **boss od warstwy 4** ma **0,5% szansy** (osobno dla każdego gracza biorącego udział w walce)
  na upuszczenie **Surowego Kamienia Bestii (Raw Heartstone)**. Przedmiot przypisany do postaci — nie da się go oddać ani sprzedać.
- Użycie u alchemika na Krawędzi (rytuał) **zmienia rasę postaci na Kamienioserców**: nowy wariant jest losowany,
  linia i pasywki starej rasy znikają, poziom, ekwipunek i drzewko zostają.
- Kamieniosercy mogą wybrać tylko Ścieżkę Mechaniczną (§1c). Jeśli postać była już na innej ścieżce, rytuał jest niemożliwy.

---

## 1b. Brzemiona (Burdens)

Przy tworzeniu postaci gracz **musi wybrać co najmniej 1 Brzemię** (maks. 3). Każde to **trwały minus na całą grę** tej postaci
i **plus w zamian**. Nie da się ich zdjąć.
- Każde Brzemię ponad pierwsze daje dodatkowo **+5% XP** (maks. +10% przy 3 Brzemionach).

| Brzemię (EN) | Minus | Plus |
|---|---|---|
| Kruche Kości (Brittle Bones) | +30% obrażeń od upadku i broni obuchowej | +8% szybkości ruchu |
| Krótki Oddech (Short Breath) | −20% max staminy | +10% obrażeń ataków (M1) |
| Krew Otchłani (Abyssal Blood) | Obciążenie Klątwy rośnie 25% szybciej | +15% szczęścia (rzadszy łup częściej) |
| Wilczy Głód (Ravenous) | głód spada 50% szybciej | +10% max HP |
| Mgła w Oczach (Clouded Eyes) | mniejszy zasięg widzenia (mgła bliżej) | kroki wrogów w pobliżu widoczne jako znaczniki |
| Pech (Misfortune) | −15% szczęścia | +15% XP |
| Gorąca Krew (Hot Blood) | +50% obrażeń od ognia | odporność na Wychłodzenie |
| Ciężka Ręka (Heavy Hand) | −10% szybkości ataku | +15% obrażeń postury |
| Szklana Szczęka (Glass Jaw) | −15% max HP | +10% szybkości ruchu |
| Samotnik (Lone Wolf) | −15% obrażeń, gdy sojusznik jest blisko (~30 studów) | +15% obrażeń, gdy walczysz sam |
| Kruchy Umysł (Fragile Mind) | halucynacje Klątwy już od stopnia 2 | mistrzostwo inkantacji rośnie 25% szybciej |
| Naznaczony (Branded) | Gildia płaci 20% mniej za relikty | +10% max Esencji |

- Szczęście (luck) — ukryta statystyka wpływająca na szansę rzadkiego łupu z węzłów, skrzyń i potworów (nie wpływa na losowanie wariantu).

---

## 1c. Ścieżki przemiany (Ascension Paths)

Od **Gwizdka Srebra** postać może wejść na **jedną** Ścieżkę przemiany. Wybór jest **ostateczny** (reset drzewka go nie cofa).
Każda ścieżka ma **3 etapy**, zdobywane zadaniami, materiałami i przetrwaniem w głębinach.
Ścieżki **nie przywracają utraconych kończyn** — do tego są tylko implanty i krąg „Coś za Coś” (`02_Walka_i_Implanty.md`).

| Ścieżka | Jak wejść | Etap 1 | Etap 2 | Etap 3 | Cena |
|---|---|---|---|---|---|
| **Chimera** — alchemiczne przeszczepy organów bestii | Krąg Chimery (Kręgi Ziemne, strona zaawansowana) + organ bestii z warstwy 3+ | 1 przeszczep | 2 przeszczepy | 3 przeszczepy | przeszczepy wymagają **Eliksiru Zgodności** co kilka godzin gry, inaczej debuff „Odrzucenie”; Piętno Wymiany |
| **Wypaczony** — przemiana przez Otchłań | przeżyć Klątwę stopnia 5 trzy razy + mieć relikt klasy A | widzenie w ciemności | −25% narastania Obciążenia Klątwy | **Forma Otchłani**: krótka przemiana bojowa (voxelowy model, +obrażenia, +odporność) | mikstury leczą 20% słabiej; ludzie na Krawędzi boją się — ceny u NPC +20% |
| **Homunkulus** — świadomość w sztucznym ciele | Gwizdek Kości + Kamień Mędrców (relikt klasy A + kryształy krwawe) + krąg rytualny | brak głodu (zastępuje go zużycie Esencji) | regeneracja HP z Esencji | odporność na krwawienie i trucizny | +25% obrażeń od pioruna; Odbicie dwa razy silniejsze; status Heretyk |
| **Mechaniczny** — pełna droga implantów | min. 2 implanty Automail | **Rdzeń** w piersi: +max staminy, implanty bez kary ciężaru | umiejętność **Przeciążenie**: krótki zryw szybkości i obrażeń, potem przegrzanie | wszystkie implanty +1 poziom | słabości implantów (piorun, mróz) ×1,5 |

### Przykładowe przeszczepy Chimery
| Przeszczep | Efekt |
|---|---|
| Oczy Pustookiego | widzenie w ciemności |
| Płuca Topielca | długie przebywanie pod wodą |
| Gruczoł Jadu | ataki M1 zatruwają |
| Skóra Łuskowca | +obrona przed cięciem |
| Serce Biegacza | +max staminy |

### Kto może wejść na którą ścieżkę

| Rasa | Chimera | Wypaczony | Homunkulus | Mechaniczny |
|---|---|---|---|---|
| Ludzie | ✔ | ✔ | ✔ | ✔ |
| Bestiokrwiści | ✔ | ✔ | — | ✔ |
| Głębianie | ✔ | ✔ | — | ✔ |
| Toniowie | ✔ | ✔ | — | ✔ |
| Chitynici | ✔ | ✔ | — | ✔ |
| Grzybnicy | — | ✔ | — | — (grzybnia odrzuca metal) |
| Listorodni | — | ✔ | — | — (tkanka roślinna odrzuca metal) |
| Kryształowcy | — | ✔ | ✔ (kryształy przyjmują Kamień Mędrców) | ✔ |
| Kamieniosercy | — | — (już są Wypaczeni) | — | ✔ |

---

## 2. PlayerData — schemat

Zapis przez DataStoreService, **jeden klucz na konto**: `Player_<UserId>`. W środku dane konta + sloty postaci.
Sesyjna blokada (ochrona przed duplikacją przy przeskoku serwerów), autosave co ~2 min, zapis przy `PlayerRemoving`
i `game:BindToClose`. Pole `version` do migracji.

```lua
-- Konto
{
  version = 1,
  slotsUnlocked = 1,              -- 1 darmowy + kod premierowy + kupione (maks. 6)
  variantSpins = 3,               -- spiny wariantu: 3 na start, potem kody / zakup / gra
  variantDrafts = {},             -- { [raceId] = variantId }: wariant wylosowany w kreatorze, zanim postać powstanie
  redeemedCodes = {},             -- { [code] = true }
  processedReceipts = {},         -- ID zakupów już obsłużonych (ProcessReceipt nie może dać nagrody 2x)
  settings = {},
  slots = {                       -- klucze TEKSTOWE "1".."6" = Postać; brak klucza = pusty slot
                                  -- (tablica z dziurami nie zapisze się w DataStore)
    ["1"] = nil,
  },
}

-- Postać (jeden slot)
{
  name = "",
  createdAt = 0, playTime = 0,
  race = nil,                     -- ID rasy z Shared/Config/Races (§1a)
  raceLine = nil,                 -- linia (Bestiokrwiści, Chitynici), inaczej nil
  raceVariant = nil,              -- wylosowany wariant
  burdens = {},                   -- 1–3 ID Brzemion (§1b)
  ascensionPath = nil,            -- { id = "Chimera" | "Warped" | "Homunculus" | "Machine", stage = 1..3 }
  grafts = {},                    -- przeszczepy Chimery
  appearance = {
    gender = "Female" | "Male",
    hair = 1, hairColor = 1,
    face = 1, eyes = 1, eyeColor = 1, mouth = 1,
    skinTone = 1,
    outfit = "Recruit" | "Gatherer" | "Smith" | "Alchemist",
  },
  stats = { maxHP = 100, maxEssence = 50, maxStamina = 100 },
  hunger = 100, thirst = 100,     -- 01_Swiat_i_Otchlan.md §7
  whistle = "Ash",                -- Ash | Copper | Silver | Bone | Night
  limbs = {                       -- "flesh" | "lost" | "implant:<id>"
    leftArm = "flesh", rightArm = "flesh",
    leftLeg = "flesh", rightLeg = "flesh",
    leftEye = "flesh", rightEye = "flesh",
  },
  sacrifices = {},                -- oddane narządy/zmysły ("voice", "taste", …)
  marks = {},                     -- piętna: "EquivalentExchange", "Heretic", "Outlaw"
  permanentBuffs = {},            -- z kręgu poświęcenia
  knownCircles = {},              -- ID kręgów w Księdze Kręgów
  inventory = {},                 -- { id, count } lub unikalne { uid, id, durability, crystals = {} }
  equipped = { weapon = nil, armor = {}, wand = nil },
  currency = 0,
  skills = { gathering = 0, smithing = 0, brewing = 0, cooking = 0, alchemy = 0 }, -- poziomy rzemiosła (rosną od użycia)
  level = 1, xp = 0,
  skillPoints = 0,                -- nierozdane punkty drzewka (05_Drzewko_Umiejetnosci.md)
  skillTree = {},                 -- odblokowane węzły: { [nodeId] = true }
  spellMastery = {},              -- { [spellId] = liczba użyć } dla Inkantacji
  runePresets = {},               -- presety run Kręgów Gotowych: { [circleId] = { runeId, … } }
  deepestLayer = 0,
  spawnCamp = "Brink",            -- ID obozowiska; start: Krawędź (The Brink)
}
```

---

## 3. Główna pętla zbieractwa

> **Zejdź → zbierz → przeżyj powrót (Klątwa!) → przetwórz w Krawędzi → ulepsz się → zejdź głębiej.**

### Węzły surowców

| Typ | Narzędzie | Przykłady wg warstwy (1 → 6) |
|---|---|---|
| **Rudy** | kilof | miedź → żelazo → srebro → mithril → adamant → Rdzeń Paszczy |
| **Zioła** | sierp / ręce | Jasnolist, Szałwia Mgły → Grzybnia Świetlista → Krwawnik Głębin → Mięsokwiat → Oko-Mech |
| **Kości** | nóż do oprawiania | kości zwierząt → kości drapieżników → kości bestii → kości mutantów → kości pradawnych |
| **Kryształy mocy** | kilof (min. srebrny) | od warstwy 3 — patrz §6 |

Zasady:
- Węzły odnawiają się po czasie (per serwer). Rzadkie węzły pojawiają się losowo i są widoczne dla wszystkich (rywalizacja).
- **Poziom umiejętności Zbieractwa** zwiększa wydajność i szansę na rzadki drop.
- Ciężar ekwipunku: przeładowanie spowalnia i **przyspiesza narastanie Klątwy Wynurzenia** przy wspinaczce.
- Kości zdobywa się z oprawiania zabitych bestii (krótka animacja, podatny na atak).

---

## 4. Warzenie mikstur

Wykonywane przy **kociołku** (w Krawędzi, w obozowiskach lub przenośnym — przedmiot).

### Proces
1. Wlej bazę (woda / alkohol / krew bestii).
2. Dodaj 1–4 składniki (kolejność ma znaczenie).
3. Utrzymaj temperaturę (prosta minigra: wskaźnik w strefie) przez czas warzenia.
4. Wynik: mikstura o **jakości** (Zła / Zwykła / Dobra / Doskonała) zależnej od minigry i umiejętności Warzenia.

Nieznane kombinacje można testować — udane trafiają do **Notatnika Receptur**. Złe = zatruta mikstura (debuff).

### Przykładowe receptury

| Mikstura | Składniki | Efekt |
|---|---|---|
| Wywar Leczniczy | woda + Jasnolist ×2 | +HP w czasie |
| Napar Kotwicy | alkohol + Szałwia Mgły + proszek z kości | spowalnia narastanie Klątwy Wynurzenia (`01_Swiat_i_Otchlan.md`) |
| Eliksir Esencji | woda + Grzybnia Świetlista + odłamek kryształu | odnawia Esencję |
| Smar Mechanika | krew bestii + Krwawnik Głębin | czasowa odporność implantów na mróz (`02_Walka_i_Implanty.md`) |
| Oko Nocy | alkohol + Oko-Mech + kość pradawnego | widzenie w ciemności, halucynacje jako efekt uboczny |
| Bandaż Alchemiczny | woda + Jasnolist + płótno | zatrzymuje krwawienie |

---

## 5. Kowalstwo

Wykonywane przy **kuźni** (Krawędź; kuźnia gildii od Gwizdka Miedzi).

### Wykuwanie
1. Wybierz plan (broń / zbroja / narzędzie / różdżka / implant).
2. Wytop sztaby z rudy w piecu.
3. **Minigra kucia**: uderzenia młotem w rytmie — trafienia w strefę podnoszą jakość.
4. Wynik ma **jakość** (modyfikator obrażeń/obrony) i **maks. trwałość**.

### Typy przedmiotów
- **Broń ostra** (miecze, topory, sztylety) — może odcinać kończyny (`02_Walka_i_Implanty.md`).
- **Broń obuchowa** (młoty, maczugi) — łamie zamiast odcinać, więcej obrażeń postury.
- **Zbroja** (hełm, napierśnik, nagolenniki) — redukcja obrażeń i **zmniejszenie szansy na odcięcie** kończyny, którą chroni.
- **Różdżki** — rdzeń z kości/drewna + wpisany krąg (wymaga znajomości kręgu, `03_Alchemia_i_Magia.md`).
- **Implanty** — tylko kowale z wysokim poziomem lub NPC Mechanik.

### Trwałość (ograniczona)
- Każdy przedmiot ma `durability` / `maxDurability`.
- Broń traci trwałość przy trafieniach i parowaniu; zbroja — przy otrzymywanych ciosach; implanty — z czasem i od rdzy/kwasu.
- Trwałość 0 = **przedmiot złamany**: broń zadaje minimalne obrażenia, zbroja nie chroni, implant nie działa. Nie znika.
- **Naprawa** u kowala: kosztuje materiał bazowy przedmiotu. Każda naprawa **trwale obniża maks. trwałość o 5%**
  (Równoważna Wymiana) — w końcu trzeba wykuć nowy.

---

## 6. Wzmacnianie ekwipunku kryształami mocy

**Kryształy mocy** to skrystalizowana Esencja z głębin (od warstwy 3).

| Kryształ | Warstwa | Przykładowy efekt w broni | w zbroi |
|---|---|---|---|
| Rubinowy (ogień) | 3+ | podpalenie | odporność na ogień |
| Szafirowy (mróz) | 3+ | spowolnienie | odporność na mróz (ważne dla implantów) |
| Topazowy (piorun) | 4+ | łańcuch błyskawic | odporność na piorun (ważne dla implantów) |
| Krwawy | 4+ | kradzież życia | regeneracja HP |
| Pusty | 5+ | obrażenia postury | odporność na halucynacje Klątwy |
| Kryształ Paszczy (S) | 6 | unikalny | unikalny |

### Zasady
- Przedmiot ma **sloty na kryształy** zależne od jakości wykucia (Zła: 0, Zwykła: 1, Dobra: 2, Doskonała: 3).
- Osadzenie u kowala lub alchemika; kryształy mają **stopień czystości** (1–5) = siła efektu.
- **Równoważna Wymiana**: osadzenie kryształu obniża maks. trwałość przedmiotu (silniejszy kryształ = większy spadek).
- Wyjęcie kryształu niszczy go (chyba że użyje się kręgu ekstrakcji — droższego).
- Kryształy są też: rdzeniem implantów, źródłem doładowania różdżek, składnikiem mikstur i transmutacji.

---

## 7. Monetyzacja (decyzja wstępna)

Zasada: płacić można za wygodę, wygląd i ponowne losowanie. Nie za siłę, której nie da się zdobyć grając.

| Produkt | Typ (Roblox) | Uwagi |
|---|---|---|
| **Losowanie wariantu rasy** — paczki spinów (decyzja użytkownika 2026-12-13; ceny dobrane: im większa paczka, tym taniej za spin) | **5 spinów — 30 R$** (ID 3745066951), **20 — 99 R$** (3745066957), **60 — 249 R$** (3745066961). Developer Products kupowane wielokrotnie (`Products.SpinPacks`). W kroku Variant: przyciski paczek; Roll bez spinów otwiera zakup najtańszej. Okno zakupu otwiera **serwer** po sprawdzeniu PolicyService (`BuySpins`); klient chowa przyciski, gdy płatne losowania są zablokowane. | **Obowiązkowo:** sprawdzić `PolicyService:GetPolicyInfoForPlayerAsync` → `ArePaidRandomItemsRestricted` i zablokować zakup tam, gdzie to zakazane. **Pokazać szanse w %** każdego wariantu przed zakupem. |
| **Reset drzewka umiejętności** | Developer Product | Musi istnieć też darmowa droga w grze (rzadki przedmiot — `05_Drzewko_Umiejetnosci.md`). |
| **Dodatkowy slot postaci** | Developer Product kupowany wielokrotnie (+1 slot, do maks. 6) — decyzja użytkownika | Alternatywa: kod w zakładce Redeem Code (§0). Produkt „Extra Character Slot”, **100 Robux**, ID 3745035880 (`Shared/Config/Products.ExtraSlot`). |
| inne | — | do wymyślenia po drodze (np. kosmetyka) |

- Przed implementacją sprawdzić aktualne zasady Roblox dla płatnych przedmiotów losowych (narzędzie best practices w Roblox Studio MCP).
- Zakupy obsługuje serwer (`MarketplaceService.ProcessReceipt`), zapis do PlayerData musi się udać, zanim zakup zostanie potwierdzony. ID zakupu zapisujemy w `processedReceipts`, żeby nigdy nie dać nagrody dwa razy.
