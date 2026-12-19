# CLAUDE.md — Nethermaw (Roblox)

Ten plik to **instrukcja obowiązkowa** dla Claude przy każdej pracy nad grą Nethermaw.
Nethermaw to mroczny RPG/eksploracja na Robloxie: schodzenie w głąb przeklętego lasu-otchłani,
walka w stylu Deepwoken, alchemia z Równoważną Wymianą, implanty i rzemiosło.

---

## 1. ZASADA ZERO-PAMIĘCI (obowiązkowa, bez wyjątków)

Claude **nie pamięta niczego** między sesjami. Jedynym źródłem prawdy są pliki w tym folderze.

> **Dokumentacja (GDD `01`–`06` i `00_Aktualny_Cel.md`) leży w folderze `Dokumentacja/`.** Wszystkie nazwy plików niżej odnoszą się do tego folderu, np. `Dokumentacja/00_Aktualny_Cel.md`.

### Na początku KAŻDEJ nowej sesji — zanim napiszesz choć linijkę kodu:
1. Przeczytaj **`CLAUDE.md`** (ten plik).
2. Przeczytaj **`00_Aktualny_Cel.md`** — aktualny priorytet, lista zadań, ostatnie zmiany.
3. Przeczytaj **odpowiedni plik GDD** dla zadania:

| Zadanie dotyczy… | Plik |
|---|---|
| świata, biomów, głębokości, Klątwy Wynurzenia, Gwizdków, reliktów | `01_Swiat_i_Otchlan.md` |
| walki, parowania, postury, odcinania kończyn, implantów, kręgu „Coś za Coś” | `02_Walka_i_Implanty.md` |
| alchemii, Równoważnej Wymiany, kręgów, rzucania czarów, różdżek | `03_Alchemia_i_Magia.md` |
| kreatora postaci, ras, zbieractwa, mikstur, kowalstwa, kryształów mocy, PlayerData, monetyzacji | `04_Rzemioslo_i_Postac.md` |
| drzewka umiejętności, punktów, węzłów, mistrzostwa inkantacji, resetu | `05_Drzewko_Umiejetnosci.md` |
| śmierci i kar, skali świata, architektury mapy, głodu i wody | `01_Swiat_i_Otchlan.md` (§2, §6, §7) |
| menu głównego, slotów postaci, kodów | `04_Rzemioslo_i_Postac.md` (§0) |
| **każdego tekstu widocznego w grze** (nazwy, UI) | `06_Slownik_PL_EN.md` |

Jeśli zadanie dotyka kilku systemów — przeczytaj wszystkie powiązane pliki.

### Po zakończeniu pracy (przed końcem sesji):
1. Zaktualizuj **`00_Aktualny_Cel.md`**:
   - odhacz ukończone zadania (`[x]`),
   - dopisz wpis do **Dziennika postępów** (data, co zrobiono, które pliki/skrypty powstały lub się zmieniły),
   - dopisz nowo odkryte zadania / problemy / otwarte pytania,
   - ustaw **następny priorytet**.
2. Jeśli w trakcie pracy zmieniono projekt mechaniki — zaktualizuj też właściwy plik GDD (01–05).
   Kod i GDD nie mogą sobie przeczyć.

> Nie zgaduj. Jeśli czegoś nie ma w plikach — zapytaj użytkownika albo zapisz to jako otwarte pytanie w `00_Aktualny_Cel.md`.

---

## 2. Reguły graficzne

- **Referencja stylu: „Calamity” — gra na Robloxie (JJK), NIE mod do Terrarii.** Inspirujemy się, nie kopiujemy
  (żadnych ich assetów, nazw, UI 1:1). Na czym polega ten styl:
  - **Otoczenie** — zwykła geometria 3D Robloxa z brudnymi, zużytymi teksturami (drewno, kamień, płytki, rdza),
    ciężki, nastrojowy klimat: mgła, mało światła, mocne kolorowe źródła światła (u nas: bioluminescencja głębin).
    Otoczenie NIE jest w całości pixel-artem.
  - **Potwory, przywołańce, bossy** — **modele voxelowe z pikselowymi teksturami niskiej rozdzielczości**
    (widoczny „szum” pikseli, ostre krawędzie bloków, ograniczona paleta). To one najbardziej „niosą” pixel-art.
  - **VFX** — pikselowe cząsteczki, voxelowe kłęby dymu/pyłu, poświaty w kolorze żywiołu; tekstury flipbooków w niskiej rozdzielczości.
  - **Postać gracza** — **R6** (odcinanie kończyn): Female = klasyczne R6 z tułowiem „ROBLOX Girl”, Male = klasyczne R6.
    Twarz (Decale: oczy, tęczówki, usta, znaki) i włosy — pixel-art / voxel (`Pixelated`). Ubrania — klasyczne Shirt/Pants,
    gładkie i cieniowane (wygładzanie domyślne). Grafiki postaci robi użytkownik — formaty w `assets/README.md`.
  - **UI** — ciemne, półprzezroczyste panele; cienkie jasne obramowania 1 px z narożnikami-klamrami;
    małe etykiety WIELKIMI LITERAMI z dużym odstępem między literami; jeden kolor akcentu ostrzegawczego (czerwień);
    paski podzielone na segmenty (HP u góry pośrodku, XP/poziom na dole); podpowiedzi klawiszy w kwadratowych ramkach;
    tracker zadań po lewej z checkboxami; hotbar pośrodku na dole z numerami; pikselowe ikony statusów w lewym dolnym rogu.
  - Paleta głębin: fiolety, karmazyny, zgniłe zielenie, turkus bioluminescencji; świecące akcenty na bossach i reliktach.
- **Każda tekstura/obraz pixel-art MUSI mieć wyłączone wygładzanie:**
  ```lua
  imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
  ```
  (Uwaga: właściwość nazywa się `ResampleMode`, ale typ enuma to **`Enum.ResamplerMode`** — z „r”.
  `Enum.ResampleMode` nie istnieje i wyrzuci błąd.)
  Dotyczy każdego obiektu, który ma tę właściwość (`ImageLabel`, `ImageButton` itd.).
  Tworząc UI w kodzie, ustawiaj ją zawsze w helperze tworzącym obraz, a nie ręcznie w każdym miejscu.
  Helper: **`Shared/Util/PixelImage`** (`PixelImage.label(id, size)`, `PixelImage.button(id, size)`, `PixelImage.apply(obraz)`).
- Tekstury rysujemy w niskiej rozdzielczości (16×16, 32×32, 64×64) i skalujemy całkowitymi wielokrotnościami.
  Wyjątek (decyzja użytkownika 2026-12-15): warstwy twarzy postaci rysujemy w 512×512 (zapis 1024, najbliższy sąsiad) — `assets/faces/facegen.js`.
- Ikony przedmiotów, kręgi alchemiczne, HUD, kreator postaci — wszystko w tym samym stylu.
- Tekstury 3D też mają `ResampleMode` (sprawdzone w dokumentacji 2026-12-13): **`Decal.ResampleMode`** i **`SurfaceAppearance.ResampleMode`**
  (`MeshPart.TextureID` go nie ma — pixelowe modele teksturujemy przez SurfaceAppearance). Wyjątek: ubrania Shirt/Pants zostają gładkie.
- **Decal na siatce Head (głowa R6) Roblox wyświetla w ok. 128 px** (sprawdzone w Studio 2026-12-15) — twarz kładziemy jako `Texture` na paskach wokół głowy (`Util/CharacterLook`), nie jako Decal na Head.

### Narzędzia graficzne
| Narzędzie | Do czego | Stan |
|---|---|---|
| **Figma** | projekt UI: HUD, kreator postaci, drzewko, Księga Kręgów, ekwipunek | **podłączona** (konektor Figma, 2026-12-13) |
| **Blockbench** | voxelowe/pikselowe modele potworów i przywołańców, ich animacje, modele VFX; eksport do Robloxa (FBX/glTF) | **dodany** w `.mcp.json` (HTTP `localhost:3000/bb-mcp`); wtyczka `C:\Nethermaw\Tools\mcp.js` (jasonjgardner/blockbench-mcp-plugin v1.10.1) — Blockbench musi być otwarty z wtyczką. Fryzury: `assets/hair/hairgen.js` (stylizowane bloki / low poly, jednostka 1/16 głowy, `.glb` do gry, `.bbmodel` do edycji), import `.glb` przez Open Cloud obraca siatkę o 180° wokół Y — opis w `assets/README.md`. Cechy ras: `assets/traits/traitgen.js` (ten sam styl, pakiet + `Config/TraitMeshes`). Ubrania: `assets/clothes/clothesgen.js` (gładkie szablony 585×559) |
| **Photopea** | tekstury, detale, flipbooki VFX (zastępuje planowany Photocraft) | **dodana** w `.mcp.json` (`npx -y photopea-mcp-server`, 2026-12-13) |

Kiedy narzędzie zostanie podłączone, dopisz tu, jak go używamy (format eksportu, rozdzielczości, nazewnictwo plików).

## 3. Zakaz darmowych modeli

- **ZAKAZ używania darmowych modeli, skryptów, pluginów-assetów i paczek z Creator Store (Toolbox).**
- Wszystkie modele, tekstury, animacje i dźwięki są tworzone przez zespół lub generowane/wykonane na potrzeby projektu.
- Powód: bezpieczeństwo (backdoory w free modelach), spójność stylu, prawa autorskie.
- **Jedyny wyjątek — biblioteki kodu z otwartym źródłem z GitHuba** (nigdy z Toolboxa), pod warunkiem że:
  kod jest **przeczytany w całości** przed dodaniem, przypięty do konkretnego commita, leży w `src/server/Packages/`
  (lub `src/shared/Packages/`) z nagłówkiem: źródło + commit + licencja, a licencja jest w `third_party/<nazwa>/`.
  Bibliotek nie edytujemy. Obecnie: **ProfileStore** (loleris, Apache-2.0) — zapis danych graczy.
- **Wyjątek — oficjalna część ciała R6 od Robloxa** (decyzja użytkownika 2026-12-13): **ROBLOX Girl - Torso** (asset 48474356, z pakietu „ROBLOX Girl”,
  bundle 282; twórca Roblox, darmowy, bez skryptów — sama siatka CharacterMesh) dla postaci Female. Male = klasyczne R6 bez dodatków.
  Ładowane przez `HumanoidDescription` (`Config/Looks.Bodies`). Nic innego z Marketplace.

## 4. Architektura kodu (Luau)

Kod jest **modularny** — logika w `ModuleScript`, cienkie skrypty startowe tylko je wywołują.

```
ReplicatedStorage/
  Shared/            -- ModuleScripty wspólne dla klienta i serwera
    Config/          -- stałe balansu (obrażenia, czasy, tabele głębokości, receptury)
    Types/           -- definicje typów Luau
    Util/            -- helpery (np. tworzenie obrazów z ResampleMode = Pixelated)
  Remotes/           -- RemoteEvent / RemoteFunction (tworzone przez serwer)
  Assets/            -- własne modele, UI, animacje

ServerScriptService/
  Main.server.luau   -- jedyny bootstrap serwera, ładuje serwisy
  Services/          -- ModuleScripty serwerowe: PlayerDataService, CombatService,
                     -- AscensionCurseService, AlchemyService, CraftingService, LimbService…

StarterPlayer/StarterPlayerScripts/
  Main.client.luau   -- bootstrap klienta, ładuje kontrolery
  Controllers/       -- UI, input, rysowanie kręgów, kamera, efekty halucynacji
```

### Rojo — kod w plikach, nie w Studio
- **Cały kod Luau żyje w `src/`** i jest synchronizowany do Studio przez **Rojo** (`default.project.json`):

| Folder w repo | Miejsce w Studio |
|---|---|
| `src/shared/` | `ReplicatedStorage/Shared` |
| `src/server/` | `ServerScriptService` (np. `Main.server.luau`, `Services/`, `Packages/` — biblioteki zewnętrzne) |
| `src/client/` | `StarterPlayer/StarterPlayerScripts` (np. `Main.client.luau`, `Controllers/`) |

- Nazwy plików: `X.server.luau` = Script, `X.client.luau` = LocalScript, `X.luau` = ModuleScript, folder = Folder.
- **Nie edytuj skryptów bezpośrednio w Studio** — Rojo je nadpisze. Mapa, modele i ustawienia (Workspace, Lighting…)
  robimy w Studio; Rojo ich nie dotyka.
- Praca: użytkownik uruchamia `rojo serve` (w folderze projektu) i w Studio klika **Rojo → Connect**.
- Narzędzia (przez Rokit, wersje w `rokit.toml`, pliki w `C:\Users\oliwe\.rokit\bin`): `rojo`, `selene`, `stylua`.
- Biblioteki w `Packages/` są wyłączone z lintu i formatowania (`selene.toml` exclude, `.styluaignore`).
- **Sprawdzenie przed oddaniem kodu:** `stylua --check src`, `selene src`, `rojo build default.project.json -o <plik tymczasowy>`.
  Testy w grze: narzędzia Roblox Studio MCP (playtest, konsola).

Zasady:
- **Serwer jest autorytatywny.** Klient wysyła tylko intencje (np. „parry”, „narysowany krąg: lista punktów”);
  serwer waliduje (zasięg, cooldown, posiadane zasoby, poprawność kręgu) i decyduje o wyniku.
- Każdy `RemoteEvent` waliduje typy i wartości argumentów po stronie serwera. Nigdy nie ufaj klientowi.
- Wszystkie liczby balansu trzymaj w `ReplicatedStorage/Shared/Config`, nie rozrzucone po kodzie.
- `--!strict` na górze każdego modułu, gdzie to możliwe.
- Dane gracza zapisujemy przez DataStoreService z kluczem opartym o **UserId** (`"Player_" .. userId`).
  Jeden klucz = całe konto: dane konta + wszystkie sloty postaci (schemat: `04_Rzemioslo_i_Postac.md` §2).
  Przy każdym zapisie podawaj `{player.UserId}` jako userIds (SetAsync / zwrot z UpdateAsync) — wymagane do automatycznego
  usuwania danych na żądanie gracza (RTBF). Szablon `Player_{UserId}` trzeba zarejestrować w Creator Hub > Data Stores Manager.
- Przed pisaniem kodu Roblox sprawdzaj aktualne API (narzędzia Roblox Studio MCP: skills / best practices),
  bo API się zmienia — np. nowy Input Action System, Audio API, Server Authority.

## 5. Język

- **Gra jest po angielsku.** Każdy tekst widoczny dla gracza (UI, nazwy przedmiotów, ras, umiejętności, dialogi NPC,
  komunikaty) — po angielsku. Wyjątek: formuły inkantacji są w wymyślonej Mowie Głębi (`05_Drzewko_Umiejetnosci.md` §2).
- **Dokumentacja (GDD, 00) i komentarze w kodzie — po polsku.** Identyfikatory w kodzie — po angielsku.
- Nazwy w GDD są **polskimi nazwami roboczymi**. Nazwa, którą widzi gracz, jest w **`06_Slownik_PL_EN.md`**.
  Wprowadzając nowe pojęcie do GDD, od razu dopisz je do słownika z nazwą angielską.
- Wszystkie teksty dla gracza trzymamy w jednym miejscu (`ReplicatedStorage/Shared/Config/Strings`), nie wpisane w kod UI —
  łatwiej poprawiać i ewentualnie kiedyś dodać tłumaczenia.

## 6. Styl pracy

- Dokumentacja i komentarze po polsku; identyfikatory w kodzie po angielsku; tekst w grze po angielsku (§5).
- Małe, kompletne kroki. Po każdym kroku — wpis w `00_Aktualny_Cel.md`.
