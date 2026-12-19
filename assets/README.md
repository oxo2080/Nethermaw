# assets — pliki graficzne postaci

Tu wrzucasz swoje pliki. Claude je wgrywa do Robloxa i podpina w kodzie.
Rojo tego folderu nie synchronizuje — to tylko źródła.

## Styl
- **Twarze (oczy, usta, znaki)** i **włosy** — pixel-art / voxel. W grze: `ResampleMode = Pixelated`, więc piksele zostają ostre.
- **Ubrania (Shirt / Pants)** — gładkie, cieniowane. W grze bez zmiany wygładzania (Default).
- Ciała: Female = klasyczne R6 z tułowiem „ROBLOX Girl”, Male = klasyczne R6.

## faces/ — twarze (tekstury na przodzie głowy R6)
**Jak twarz trafia na głowę (2026-12-15):** Decal na siatce Head Roblox pokazuje w ok. 128 px (rozmyte z bliska), więc `CharacterLook`
kładzie warstwy jako `Texture` na 6 niewidocznych paskach ułożonych po walcu głowy (promień 0,6). Mapowanie jak zwykła twarz R6:
`u = 0,5 − x/1,2`, `v = 0,5 − y/1,2`. Paski zajmują **v 0,15–0,85**, więc cała treść warstwy musi leżeć w tym pasie
(w 512: y ≈ 80–432; w 1024: y ≈ 160–864). `facegen.js` sprawdza to sam (VERTICAL FAIL), tak jak boczny margines.
### Rysowanie ręczne w 512 px (opcjonalne — od 2026-12-15 twarze rysuje generator z detalami 512, patrz niżej; ręczne warstwy w `user512/` mają pierwszeństwo)
1. Otwórz w Photopea **`faces/template/twarz_512.psd`** (512×512). Warstwy:
   - `_PROWADNICE` — czerwone pasy = boczny margines **88 px** (oczy, tęczówki, brwi i znaki nie mogą tam wchodzić);
     linie: żółta = brwi (y 126), zielona = oczy (y 180), pomarańczowa = nos (y 300), różowa = usta (y 368), turkusowa = oś symetrii;
   - `_PODKLAD` — obecna twarz z generatora (35%) do odrysowania proporcji; `_SKORA` — tło tylko do podglądu;
   - puste warstwy do rysowania: `face_`, `nose_`, `mouth_`, `eyes_`, `irisL_`, `irisR_`, `brows_` (+ `Nazwa`).
2. Każdą warstwę eksportuj osobno jako PNG **512×512 z przezroczystym tłem** (ukryj `_SKORA`, `_PODKLAD`, `_PROWADNICE`)
   do **`faces/user512/`** jako `<warstwa>_<Nazwa>.png`, np. `eyes_Sharp.png`, `irisL_Sharp.png`, `irisR_Sharp.png`.
   - Ta sama nazwa co istniejący wariant = podmiana (lista nazw: `make_facetextures.js`); `Classic` = pierwsza pozycja (domyślne oczy/brwi).
   - Nowa nazwa = nowy wariant (trzeba go dopisać do `Config/Looks`, `Strings`, `make_facetextures.js` — na końcu list).
   - Tęczówki rysuj w **odcieniach szarości** (gra barwi je kolorem oczu); biały odblask można dać w `eyes_`.
3. `node assets/faces/import_user.js` — sprawdza rozmiar, przezroczystość, margines, nazwy; przy błędzie nic nie zapisuje.
   Potem upload wypisanych plików, `merge_ids.js`, `make_facetextures.js`. `facegen.js` nie nadpisuje warstw z `user512/`.
   Szablon odtwarza `node assets/faces/make_template.js` (prowadnice + podkład), PSD składane w Photopea.

### Generator (obecna grafika w grze)
- **Układ pionowy (2026-12-16):** oczy i brwi 5 px (siatka 128) niżej, nos 3 px i usta 5 px wyżej niż w pierwotnym rysunku — krótszy pas policzków. Stałe `EYE_DY`, `NOSE_DY`, `MOUTH_DY` w `facegen.js`; znaki przy ustach (MouthScar, Mole) idą razem z ustami.
- **Oczy męskie (2026-12-16):** każde oko ma wersję `<warstwa>_<Nazwa>_M` (bez pojedynczych rzęs, kreski i pogrubienia w kąciku, cieńsza górna linia, łuk powieki spłaszczony o 30%) — `maleSpec` w `facegen.js`, podgląd par `preview_eyes_male.png`. W `FaceTextures` jako `Eyes.<Nazwa>.male`; `CharacterLook` wybiera je dla płci Male.
- Usta i nos (2026-12-15): linia warg zwężona na końcach, półprzezroczysty kolor i cień dolnej wargi, odblask, zęby z cieniem; nos z cieniem boku, odblaskiem czubka, nozdrzami. Znaki z czoła (Sigil, Crescent) i brody (MouthScar) przesunięte do pasa v 0,15–0,85.
- Detale pod 512 (2026-12-15): tęczówka z ciemną obwódką, promieniami i jaśniejszym dołem, okrągłe odblaski, cień powieki w dwóch tonach, różowy kącik oka, pojedyncze rzęsy w kąciku (`strands: false` wyłącza), fałd powieki (automatyczny; `crease: false` wyłącza, np. Monolid), brwi zwężające się ku ogonowi z włoskami. Classic = nowy rysunek na wzór pierwszego szkicu użytkownika (migdałowe oko, groźne brwi).
- PNG z **przezroczystym tłem**, rysowane w **512×512** (decyzja użytkownika 2026-12-15 po porównaniu 64 / 256; współrzędne kształtów w siatce projektowej 128, gęstość `S = 4` w `facegen.js`), zapisywane **1024×1024** (powiększenie ×2 najbliższym sąsiadem); margines boczny min. **88 px w 512** (= 22 px siatki projektowej) (decyzja 2026-12-15; 256 też zadziała, ale na głowie ~1,2 studa piksele będą niewidoczne).
- Generator wariantów: `node assets/faces/facegen.js` → `assets/faces/v2/` + podglądy `preview_eyes`, `preview_special`, `preview_brows_mouths`, `preview_marks`, `preview_variants` (kształty w kodzie, łatwo dodać nowe). Oczy specjalne: znak w tęczówce — ciemne piksele barwią się kolorem oczu, białe (dziury w tęczówce + biel w `eyes_`) świecą. Znaki `face_` są w kolorze, bez barwienia. Poprawiony szkic użytkownika: `faces/twarz_poprawiona.psd`.
- **Margines:** oczy, brwi i znaki min. 22 px siatki projektowej (88 px w 512) od lewej i prawej krawędzi (boki głowy R6 są zaokrąglone — przy krawędzi tekstura się „łamie”).
  Generator pilnuje tego sam (samosprawdzenie MARGIN). Po zmianach: `node assets/faces/facegen.js`, upload, `node assets/faces/merge_ids.js`, `node assets/faces/make_facetextures.js`.
- Warstwa skóry (tło) NIE idzie do gry — kolor skóry daje ciało. Najlepiej PSD z warstwami jak w `faces/user/` (pierwszy szkic użytkownika).
- Cała twarz zajmuje cały obraz (jak klasyczne twarze Robloxa: oczy ok. 40% wysokości, usta ok. 65%).
- Każda warstwa osobno, nazwy plików:
  - `eyes_<Nazwa>.png` — białka, rzęsy, brwi, obwódka (bez koloru tęczówki),
  - `irisL_<Nazwa>.png` i `irisR_<Nazwa>.png` — **same tęczówki, na biało/szaro** (gra barwi je kolorem oczu; L = lewe oko na obrazie),
  - `mouth_<Nazwa>.png` — usta,
  - `brows_<Nazwa>.png` — brwi (osobno, żeby łączyć z różnymi oczami), `nose_<Nazwa>.png` — nos,
  - `face_<Nazwa>.png` — znaki: blizny, piegi, zmarszczki, zarost.
- Jeśli chcesz tęczówkę z detalem (np. odblask) — biały odblask w pliku `eyes_`, a tęczówka w `iris` w odcieniach szarości.

## hair/ — włosy (akcesorium na głowie)
- Model z Blockbench: zapisz `.bbmodel` i wyeksportuj **`.glb`** (glTF binarny) z wbudowaną teksturą.
- Tekstura niskiej rozdzielczości (16×16 / 32×32 / 64×64), **w odcieniach szarości** — gra barwi włosy kolorem z kreatora.
  Ciemniejsze piksele = cień, jaśniejsze = pasemka.
- Środek modelu = środek głowy R6, przód = −Z (Blockbench: „north”). Głowa R6 ma ok. 1,2 × 1,2 × 1,2 studa.
- Nazwa: `hair_<Nazwa>.glb` (np. `hair_WolfCut.glb`). Obie płcie mogą nosić każdą fryzurę.

### Generator `hairgen.js` — stylizowane bloki / low poly (fryzura **Messy**, 2026-12-16)
- `node assets/hair/hairgen.js [Nazwa] [big]` → `hair_<Nazwa>.glb` (do gry), `.bbmodel` (Blockbench: siatka + głowa R6 jako zablokowane odniesienie bez eksportu), `.png` (atlas 64×64), `preview_<Nazwa>.png` (5 widoków z twarzą; `big` = 2 zbliżenia), `hair_meta.json` (trójkąty, środek ramki).
- Jednostka = 1/16 głowy (głowa 16×16×16 jak w Blockbench, 1 j. = 0,075 studa). Głowa R6 = zaokrąglony walec (r 8, zaokrąglenie 4) — zgodny z `head.mesh` i `r6_head.bbmodel` (od użytkownika).
- **Kosmyk** = bryła o prostokątnym przekroju (5 przekrojów, płaskie cieniowanie), szeroka do ok. 55% długości, potem szpic. Ścieżka: łuk Beziera we współrzędnych głowy `[θ, φ, odsunięcie]` (θ: 0 = przód, 90 = +X; φ: 0 = środek, 90 = czubek) — kosmyk przylega do głowy. „Góra” przekroju przenoszona z przekroju na przekrój (inaczej sterczące kolce się skręcają i powstają odwrócone trójkąty).
- Warstwy Messy (dłuższa, 2026-12-16): bryła (20 kosmyków od czubka; przód pod grzywką, boki jako pasma przy policzkach do φ −20°, tył do karku φ −48°), grzywka (9 szpiców: nad oczami kończą się na brwiach, między oczami i przy skroniach niżej), druga warstwa boki/tył, kolce zaczesane do tyłu; pod spodem przyciemniona kanciasta czapka — jej brzeg musi kończyć się **nad** końcami kosmyków (inaczej „opaska” nad brwiami i szare łaty).
- Tekstura (szarości, barwione w grze): 8 wariantów pasma 8×32 px — ciemna obwódka ścianki, jasna smuga, ciemna linia, ciemniejsza nasada, poprzeczny połysk; czapka 64×32.
- Podgląd rysuje jak Roblox (bez tylnych stron trójkątów); `NOCULL=1` rysuje obie — różnica musi wynosić 0 px. Kolejność wierzchołków kosmyków wynika z układu (T, N, S = T×N), nie z testu geometrycznego (ten zawodził na długich, wygiętych kosmykach na karku).
- **W grze:** szablon `ReplicatedStorage/Assets/Hair/<Nazwa>` (MeshPart + SurfaceAppearance: ColorMap, `ResampleMode = Pixelated`; `DoubleSided`; zapisany w miejscu, Rojo go nie dotyka). `CharacterLook` klonuje go, barwi `SurfaceAppearance.Color` i ustawia na `Looks.Hairstyles[].meshOffset` (= `hair_meta.json` → center).
- **Import .glb obraca siatkę o 180° wokół Y** (sprawdzone na wierzchołkach przy każdym imporcie) — `CharacterLook` odwraca to stałą `MESH_IMPORT_TURN`. Nowa fryzura: wgraj `.glb` (Open Cloud, Model) → wstaw → szablon jak `Messy` (bez pakietu) → wpis w `Looks.Hairstyles` + `Strings.Looks.Hair` + słownik.
- **Wszystkie fryzury (2026-12-16):** `node assets/hair/hairgen.js` → pliki każdej fryzury + arkusze `preview_sheet_N.png` (przód, ¾, tył, z tułowiem; dodatki pokazane na Crop); `node hairgen.js Nazwa [big]` → jedna; `pack` → `hair_pack.glb` (wszystkie poza Messy w jednym pliku = jeden upload; Roblox robi z niego Model z osobnymi MeshPartami `Hair_<Nazwa>`, każdy obrócony o 180° jak pojedynczy import — sprawdzane na wierzchołkach polem `check` z `hair_meta.json`).
- Klocki do projektowania: `body` (kosmyki od czubka, długość wg strony głowy), `fringe` (grzywka), `spikes` (kolce), `gather` (zebrane do punktu po wielkim kole), `combBack` (prosto do tyłu), `tail`/`tieAt` (kucyk, gumka), `braid` (warkocz z soczewek), `ahoge`, `locks` (pasma przed ramionami), `tuck` (długie włosy za ramiona), kulki (`balls`, kok). Generator sprawdza, czy włosy nie wchodzą w tułów R6.
- **Czapka min. 0,3 j. nad głową** — przy 0,12 w grze przebija skóra (sprawdzone na zrzucie). Szablony mają `DoubleSided` (cienkie paski na krawędziach pasm).
- Druga fryzura (`hair2`) w grze jest powiększona o 2,5% (`HAIR2_SCALE` w `CharacterLook`), żeby czapki dwóch siatek nie migotały.
- Wgrane: pakiet 78568927279907 (33 fryzury), poprawka Buzz/Mohawk/Undercut 100757711686857; pakiet 77810233783997; **obecny: pakiet 133173789993363 — wszystkie 49 fryzur** (`pack` pakuje wszystkie).
- **Koki** (`coil`): pasma owinięte spiralą wokół środka koka (normalna promieniowo od środka, `st.center`) + mały rdzeń pod spodem — nie gładkie kule. **Puff**: kopuła z krótkich zakręconych kępek.
- **Czapka:** siatka 48×16; generator sprawdza 7 punktów w KAŻDYM trójkącie czapki (min. 0,12 j. nad głową) — przy rzadszej siatce płaskie trójkąty zapadały się pod zaokrąglenie głowy i w grze przebijała skóra (zgłasza `PROBLEMY`, kod wyjścia 1).
- Podgląd arkuszy ma kadr z zapasem u góry (wysokie kolce nie są ucinane).
- **Tekstura (2026-12-16):** wiersze pasma = wysokość na głowie (`VH`, UV v liczone z pozycji wierzchołka w `heightUV`), więc połysk w stylu anime układa się w jeden ząbkowany pas dookoła głowy, a niżej włosy ciemnieją. Gumki (`capTex`) mają własne UV.
- Nowe fryzury dopisujemy na **końcu** listy w `Looks` (numery zapisanych postaci).
- Messy (v4): model 106307125699453 (siatka 112087808820334, tekstura 119990683578310), 2108 trójkątów, szablon bez `DoubleSided` (niepotrzebne przy poprawnej kolejności). Wcześniejsze, nieużywane: voxelowa 100954259435181, v2 108520826354610, v3 79730055514470.

## clothes/ — ubrania (klasyczne Shirt / Pants)
- Szablon Robloxa **585 × 559 px** (Shirt i Pants mają ten sam układ: tułów / ręce / nogi).
- `shirt_<Zestaw>.png` i `pants_<Zestaw>.png`, zestawy startowe: `Recruit`, `Gatherer`, `Smith`, `Alchemist`.
- Na R6 Woman tułów jest zaokrąglony — klasyczne ubrania i tak się na nim układają.
- **Generator (2026-12-17):** `node assets/clothes/clothesgen.js` → 8 szablonów + `preview.png`. Rysuje gładko (szum splotu, fałdy, cień od góry i z brzegów ścian), bez pikselizacji. Detale: Recruit = pikowana przeszywanica, pas z klamrą, nakolanniki; Gatherer = pas torby na skos, podwinięte rękawy, kieszenie; Smith = skórzany fartuch z kieszenią i nitami, gołe przedramiona (przezroczyste rękawy → kolor skóry); Alchemist = szata ze złotą lamówką, pas z fiolkami. Wszystkie: buty z cholewką i sznurowaniem.
- Wgrywane jako **Image** (lokalny serwer + `upload_image`), ID w `Config/Looks.Outfits` (`shirtTemplate` / `pantsTemplate`) — Shirt/Pants przyjmują ID obrazu (sprawdzone w grze).

## traits/ — modele 3D cech ras, linii i wariantów
- **Generator (2026-12-17):** `node assets/traits/traitgen.js` → `traits_pack.glb` (wszystkie części w jednym pliku), `traits_meta.json` (rozmiar + wierzchołek kontrolny), `src/shared/Config/TraitMeshes.luau` (część R6, klucz koloru, przesunięcie — plik wygenerowany, nie edytować) i podglądy `preview_<Cecha>.png`. `node traitgen.js Mantis` → tylko podgląd.
- Styl jak włosy: kanciaste bryły low poly + tekstura 64×64 w szarościach (4 komórki: sierść, chityna, kryształ, błona/liść; ciepłe cienie). Kolor nadaje gra (`SurfaceAppearance.Color` z `Looks.FeatureColors`, warianty nadpisują `colors`; `glow` → Neon bez tekstury). Sierść i pióra mają drugą wersję `*_Striped` (wariant Striped).
- Współrzędne w studach, środek tułowia R6 = (0,0,0), przód = −Z. Głowa: zaokrąglony walec r 0,6, czubek y 2,1 (`HEAD_TOP`). Uszy i grzebienie zaczynają się lekko w głowie (nie wiszą przy Bald) i wystają ponad włosy.
- Jest: uszy/ogony Lupine, Feline, Ursine; grzebień i ogon Reptilian; pióra Avian; Mantis (wielkie oczy złożone, płytki policzkowe, żuwaczki, kosy na przedramionach), Beetle (róg, żuwaczki, pokrywy skrzydeł), Spider (kły, 4 oczka, odnóża na plecach), Moth (pierzaste czułki, kołnierz, skrzydła); płetwy Tideborn; kapelusz z blaszkami i kropkami + grzybki na barku Mycelian; liście, kwiat i pnącze Florakin; kryształy Crystalkin; Kamień Bestii Stoneheart; warianty z kształtem: Spined, Pearlscale, Capcrown, Moldling, Mossback, Bloomed.
- Wgrywanie jak włosy: Open Cloud `/assets/v1/assets` (Model) → `insert_asset` do ServerStorage → szablony w `ReplicatedStorage/Assets/Traits/Trait_<Cecha>_<n>` (SurfaceAppearance Pixelated, TextureID pusty). Sprawdzenie po imporcie: rozmiar = `meta.size`, wierzchołek najdalej w kierunku (−0,31; 0,83; −0,47) = (−c1, c2, −c3) z `meta.check` (obrót 180° wokół Y, jak włosy). Kod nakłada: `part.CFrame * CFrame.new(offset) * MESH_IMPORT_TURN`.
- **Głowy 3D (2026-12-17):** `head(id, base, slots)` w `traitgen.js` — podstawa + sloty z opcjami (`opt(id, ...części)`, `NONE` = brak siatek). Siatki `H_<Głowa>_Base_<n>`, `H_<Głowa>_<Slot><Opcja>_<n>`; `TraitMeshes.Heads`. Klucze: czaszka (chitin / scale / feather / wing / crystal) = paleta skóry linii, `eye` = kolor oczu, `eyeGlow` = kolor oczu + Neon, `accent` = kolor włosów, `pupil` / `maw` / `beak` stałe. Podgląd `preview_head_<Głowa>.png`: wiersz na każdą opcję najdłuższego slotu × 4 ujęcia (przód, 3/4, bok, tył). Tekstura 128×128, komórki 32×32: sierść, chityna, kryształ / błona, łuska, gładki pancerz / pióra, szlif (gem), skała (rock) / inner (ciemne wnętrze ucha, koniec ogona); w paczce zapisana ×4 najbliższym sąsiadem (512×512), bo Roblox kompresuje mapy SurfaceAppearance blokami 4×4. Pomoce: `hull`, `slab`, `box`, `rock`, `shard`, `druse` (kryształy), `earBlock`, `tail`, `leaf3`, `flower`, `finRibbed` (cechy), `rayHit`/`eyeStick`/`surfLock` (oczy i futro przyklejone do czaszki), `prof`/`OCT`/`RIDGE`/`quill` (gad, ptak), `octLoft` (żuk). Aktualna paczka: **Trait Pack 8 (79019828222734)**, 212 siatek. Formatowanie: `stylua src` trzeba puścić dwa razy po wygenerowaniu `TraitMeshes.luau`.
- Obecny pakiet: Trait Pack 8 (zob. atrybut `Source` szablonów). Gdy szablonu brak, `CharacterLook` ostrzega i rysuje stare bryły z `Looks.Features`.
- Włosy: Hair Pack 5 (134043394453454) — mocniejsze ciepłe cienie (G −16%, B −34% w najciemniejszych miejscach), żeby blond nie szedł w oliwkowy.

## Co dalej z plikiem
Daj znać, że coś wrzuciłeś. Claude: wgrywa (Image / Model), wpisuje ID do `src/shared/Config/FaceTextures.luau`
albo `Looks.luau`, dopisuje nazwę do `06_Slownik_PL_EN.md` i `Strings`, sprawdza w Studio.

**Uwaga:** żeby Claude mógł wgrać `.glb`, folder `C:\Nethermaw\Nethermaw\assets` musi być zatwierdzony w Roblox Studio:
Assistant Settings → MCP Permissions → approved upload directories.

Obecne pliki w `faces/` i `hair/` to tymczasowe wersje Claude'a — możesz je nadpisać.
