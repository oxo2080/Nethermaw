# 13 — Wymagania dla Codexa: ekwipunek, przedmioty, ognisko

> Stan na 2026-12-19. Claude zrobił **kod** (ekwipunek, pasek, jedzenie, picie, ognisko, odpoczynek). Gra działa już z grafiką zastępczą
> (skróty nazw w ramkach, szare części). Ten plik to **lista grafik, modeli i animacji do dorobienia** oraz dokładnie to, gdzie je podpiąć.
> Zasada: Claude nie edytuje modeli. Gdy pliki pojawią się w repo (`Modele/`), Claude wgrywa je i uzupełnia **jedyny plik konfiguracji** [[../src/shared/Config/ItemArt.luau|Config/ItemArt]] (ikony, modele w ręku, chwyty).
> Styl i zasady: `CLAUDE.md` §2–3 (pixel-art / voxel / low poly, bez darmowych assetów z Toolboxa).

## 1. Ikony przedmiotów (UI)

- **Rozmiar:** 32×32 px, PNG z przezroczystym tłem, ostre piksele (w grze idzie przez `PixelImage`, `ResampleMode = Pixelated`).
- **Nazwa pliku = ID przedmiotu** z `Config/Items`. Ikona wypełnia ~28×28, margines 2 px.
- **Paleta:** ta sama co HUD V3 (ciemna, nasycone akcenty); przedmioty z efektem w kolorze (jedzenie ciepłe, woda błękit).

| ID | Nazwa w grze | Rodzaj | Uwagi do rysunku |
|---|---|---|---|
| `RustySword` | Rusty Sword | broń | zardzewiały miecz, lekko pochylony |
| `Pickaxe` | Pickaxe | narzędzie | kilof górniczy |
| `Sickle` | Sickle | narzędzie | sierp do ziół |
| `SmithHammer` | Smith's Hammer | narzędzie | młot kowalski |
| `AlchemyChalk` | Alchemy Chalk | narzędzie | kreda (biała, kanciasta) |
| `Waterskin` | Waterskin | pojemnik | bukłak; potrzebne **dwie wersje**: `Waterskin` (czysta woda, błękitna kropla) i `Waterskin_Dirty` (brunatna) — dziś kod koloruje tylko licznik łyków |
| `DriedMeat` | Dried Meat | jedzenie | suszone mięso |
| `RawMeat` | Raw Meat | jedzenie | surowe mięso (różowe) |
| `CookedMeat` | Cooked Meat | jedzenie | upieczone mięso (brąz, para) |
| `Mushroom` | Mushroom | jedzenie | blady grzyb jaskiniowy |
| `Brightleaf` | Brightleaf | materiał | liść zioła |
| `BeastBone` | Beast Bone | materiał | kość zwierzęca |

Podpięcie: `ItemArt.Icons[id] = "rbxassetid://..."`. Skrót nazwy w slocie znika sam, gdy ikona jest.

## 2. Modele w ręku (3D)

- **Format:** MeshPart/Model low poly, jak reszta paczek. **Skala R6** (patrz `Skala_R6.png`), pivot w miejscu chwytu.
- **Miejsce w grze:** `ReplicatedStorage/Assets/Items/<NazwaModelu>`; nazwa wpisana w `ItemArt.Models[id]`.
- **Chwyt:** kod przyczepia model do `RightGripAttachment` prawej ręki (WeldConstraint). Offset (CFrame względem uchwytu) w `ItemArt.Grips[id]`.
  Proszę podać dla każdego modelu **kierunek ostrza/główki** i punkt chwytu, albo dostarczyć model już ustawiony względem `RightGripAttachment`.
- **Potrzebne w ręku teraz:** `RustySword` (zakładana z ekwipunku, zmienia broń w walce na `RustySword`).
  Dalej (gdy dojdzie kuźnia/zbieractwo): `Pickaxe`, `Sickle`, `SmithHammer`. Jedzenie i bukłak w ręku — opcjonalnie.
- **Animacje broni:** dziś walka używa wspólnych ciosów pięści; potrzebne **animacje M1 ×4, blok, unik, zamach przy mieczu** (R6, `AnimationId` do `Config/Combat.Weapons.RustySword`). Do czasu ich powstania miecz działa bez animacji.

## 3. Obozowisko (ognisko)

Kod nie wymaga konkretnego modelu: **każdy Model/Part z tagiem `Campfire` i atrybutem `CampId`** dostaje trzy akcje (Rest E, Cook R). `CampId` ∈
`Brink`, `BrightGrove`, `DuskWood`, `RootCathedral`, `RottenDepths`, `Marrow` (`Config/Camps`; Marrow = warstwa 5, warstwy 6 nie ma obozu).

Potrzebne:
- **Model ogniska** (po jednym wariancie na warstwę, spójnym z biomem) z **kotwicą** (PrimaryPart lub największy Part) i opcjonalną częścią **`Spawn`** (pusty Part: tu odradza się gracz).
- **VFX ognia:** płomień + iskry (pikselowe cząsteczki, kolor wg warstwy), światło (`PointLight`), dźwięk trzaskania.
- **Garnek / ruszt** na ogniu (pieczenie i gotowanie wody są przy tym samym ogniu).
- **Animacja odpoczynku** (siedzenie przy ogniu, 3 s) i **animacje akcji:** pieczenie, picie z bukłaka, jedzenie, nabieranie wody (kucnięcie). Dziś brak animacji — gracz stoi.
- **Dźwięki:** jedzenie, picie, nabieranie wody, odpoczynek, rozdarcie ubrań naprawione.

## 4. Źródło wody

Każdy Part/Model z tagiem **`WaterSource`** dostaje akcję „Fill waterskin” (T, przytrzymanie 1,5 s). Od warstwy 3 woda jest **skażona** (brunatna, wymaga zagotowania przy ogniu);
atrybut `Dirty` = `true`/`false` na elemencie wymusza stan niezależnie od głębokości.

Potrzebne: model/tekstura strumienia lub kałuży w dwóch wariantach (czysta, skażona — brunatna, z pianą), dźwięk wody. Mapa jest po stronie Codexa.

## 5. UI do dorobienia (dziś: proste ramki z obrysem 1 px)

- **Pasek szybkiego dostępu (6 slotów):** ramka slotu, ramka zaznaczenia, tło „założone” (miecz w ręku), cyfra 1–6 w kwadracie (jak klawisze w HUD). Rozmiar slotu 22×22 j.UI (jednostka = piksel po skali HUD).
- **Panel ekwipunku:** tło V3 (9-slice 64×32, margines 12) — dziś używa `Theme.panel`; siatka 5×4, ikony wagi/slotów, podświetlenie wybranego.
- **Ikona wagi** (16×16) i ostrzeżenie „Heavy” (waga > 25 spowalnia, > 40 blokuje).
- **Toast wiadomości** (górny środek ekranu, dziś zwykły tekst) — rozwijana ramka z ikoną.
- **Podpowiedzi klawiszy** w stylu HUD: I (ekwipunek), 1–6, E/R/T przy ognisku.

## 6. Co jest w kodzie (żeby nie dublować)

| Mechanika | Gdzie | Uwagi |
|---|---|---|
| Rejestr przedmiotów (rodzaj, waga, stos, efekt) | `Config/Items` | liczby balansu do ustawienia przez właściciela |
| Reguły plecaka (stosy, waga, pasek, jedzenie, woda) | `Util/InventoryRules` (+samotest) | sloty 20, pasek 6, waga miękka 25 / maks. 40, ruch do −30% |
| Serwis ekwipunku, walidacja akcji | `Services/InventoryService` | Use, UseHotbar, Equip, SetHotbar, Move, Discard; `give()` pod łup i nagrody |
| Obozowiska i woda | `Services/CampService`, `Util/CampRegistry` | odpoczynek = pełne HP/stamina, naprawa ubrania, punkt odrodzenia |
| UI | `Controllers/InventoryController` | pasek, panel (I), toast |
| Art | `Config/ItemArt` | **jedyne miejsce, które trzeba zmienić po dostarczeniu grafik** |

## 8. Living R6 — czego brakuje, żeby ruch pasywny był pełny (2026-12-19)

Kod animacji (`Config/PassiveMotion`, `Util/PassiveMotion`) czyta ścieżki z `Modele/Living_R6/Motion.json`, ale **modele w grze (`Assets/RacePieces*`, `Traits`) są pojedynczymi zrośniętymi siatkami**, więc ruch jest sztywny i symetryczny. Prośby do Codexa:

1. **Beastkin (Lupine, Feline, Ursine):** uszy jako dwie osobne siatki (L, R) z pivotem u nasady; ogon jako 3–4 segmenty (lub jedna siatka z pivotem u nasady plus druga dla końcówki).
2. **Pokrywy, płatki, czułki, kosy i grzebienie** (Beetle, Mantis, Moth, Florakin): osobne siatki lewa/prawa tam, gdzie ścieżka ma osobne węzły dla stron.
3. **Stoneheart:** puls kamienia wymaga skali — albo osobna siatka kamienia, albo zgoda na animację przez emisję (kod nie skaluje siatek).
4. **Pivoty:** każdy ruchomy element z punktem zaczepienia (Attachment) o nazwie z `manifest.json` (`pivots`), współrzędne względem środka tułowia, przód −Z.
5. Dla ras bez ruchu (Human, Deepborn, Crystalkin) wystarczy decyzja, czy mają coś animować (np. oddech, połysk kryształu).

Po dostarczeniu zmienię tylko `assets/living/gen_passive_motion.js` (mapa nazw siatek na węzły) i wygeneruję `PassiveMotion.luau` ponownie.

## 7. Decyzje wymagające akceptacji właściciela/Codexa

1. Czy bukłak ma dwie ikony (czysty/skażony), czy jedną + kolor? (kod obsługuje oba)
2. Czy modele w ręku mają być osobnymi MeshPart (kod przypina) czy częścią animacji walki?
3. Czy ognisko ma stały wygląd na warstwie, czy kilka wariantów (np. rozbity obóz kontra studnia)?
