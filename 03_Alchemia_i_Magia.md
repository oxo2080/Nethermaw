# 03 — Alchemia i Magia

## 1. Prawo Równoważnej Wymiany (inspiracja: FMA)

> „Aby coś zyskać, trzeba oddać coś o równej wartości.”

To **naczelne prawo** całej magii Nethermaw. Nic nie bierze się z niczego.

- Każde zaklęcie/transmutacja ma **koszt**: materiały, Esencję (mana), staminę, HP, lub — w zakazanych kręgach — ciało i życie.
- **Masa i rodzaj** muszą się zgadzać: z kamienia zrobisz kamienną ścianę, nie żelazny miecz.
  Ze ściany gliny wielkości 2×2 m nie zrobisz ściany 4×4 m.
- Transmutacja materii otoczenia (ziemia, kamień, woda, drewno) zużywa ten materiał — teren jest fizycznie zmieniany i odbudowuje się po czasie.
- Brak pokrycia kosztu = **Odbicie (Rebound)**: krąg zabiera brakującą wartość z rzucającego (HP → postura → w skrajnym przypadku kończyna).

### Zasoby magiczne
- **Esencja** — pasek many, regeneruje się powoli; zwiększana przez kryształy mocy i relikty.
- **Materiały** — z ekwipunku lub z otoczenia (zależnie od kręgu).
- **Ciało** — tylko kręgi zakazane.

---

## 2. Anatomia kręgu

Każdy krąg składa się z:
1. **Okręgu zewnętrznego** — „zamyka” przepływ. Bez zamkniętego okręgu nic nie działa.
2. **Figury wewnętrznej** — określa **żywioł/rodzaj** (trójkąt = ogień, trójkąt odwrócony = woda, kwadrat = ziemia/kamień, pięciokąt = metal, sześciokąt = życie/ciało, gwiazda = wiązanie/energia).
3. **Run** (opcjonalne, w Księdze Kręgów) — modyfikatory: zasięg, kształt efektu, siła.

Kręgi są w stylu **pixel-art**: rysowany ślad jest rasteryzowany do siatki pikseli i świeci w kolorze żywiołu.

---

## 3. Trzy sposoby rzucania czarów (strony drzewka Magii)

Każdy sposób to osobna **strona gałęzi Magia i Alchemia** w drzewku umiejętności.
Węzły, koszty punktów i mistrzostwo inkantacji: `05_Drzewko_Umiejetnosci.md`.

### Strona I — Kręgi Ziemne
Najpotężniejsza i najwolniejsza forma. Gracz klęka i rysuje krąg na podłożu **ręcznie**.

- Gracz wchodzi w tryb rysowania (klawisz), kamera przechodzi w widok z góry na obszar przed postacią.
- Rysuje myszką (lub palcem na dotyku) okrąg i figurę.
- Klient wysyła **listę punktów** (uproszczoną, max N punktów) na serwer.
- Serwer **rozpoznaje kształt** (dopasowanie do wzorców: zamkniętość okręgu, liczba wierzchołków figury, tolerancja błędu).
- **Jakość rysunku = siła**: precyzyjny krąg → bonus do mocy (do +30%, z węzłem Kreda Mistrza do +45%); niechlujny → słabszy efekt lub Odbicie.
- Można narysować krąg **nieznany** (eksperymentowanie) — jeśli kształt pasuje do istniejącego wzorca, gracz go **odkrywa** i trafia on do Księgi Kręgów.
- Tylko tą stroną rzuca się **kręgi zakazane** (`02_Walka_i_Implanty.md` §7, niżej §4).

Przykładowe kręgi ziemne: Ściana Kamienna, Kolce z Ziemi, Transmutacja Broni (z metalu w otoczeniu), Krąg Uzdrowienia, Pułapka Korzeni.

### Strona II — Kręgi Gotowe
Szybka, elastyczna forma bez rysowania. Dobra na telefon i pad.

- Poznane kręgi (odkryte, kupione, znalezione jako zwoje/relikty) trafiają do **Księgi Kręgów** (UI, pixel-art).
  Księga ma strony: podstawowe (Gwizdek Miedzi), zaawansowane, zakazane (warstwa 4+).
- Wybrany krąg **pojawia się przed postacią** w powietrzu i działa od razu — bez rysowania, ze **stałą jakością** (bez bonusu precyzji).
- **Modyfikacja runami**: krąg ma 1–3 sloty na runy (Zasięg, Kształt, Siła…). Każda runa zmienia efekt i podnosi koszt Esencji.
- Zestawy run zapisuje się w Księdze jako **presety** poza walką; w walce wybiera się gotowy preset.
- Z węzłem „Rzut w Biegu” można rzucać bez zatrzymywania się.

### Strona III — Inkantacje
Czary **bez kręgów**, rzucane słowem.

- Początkujący **wypowiada formułę na głos**: tekst w dymku nad głową + głos/dźwięk. Przeciwnicy widzą i słyszą, co nadchodzi.
- **Mistrzostwo czaru** (osobno dla każdego czaru, rośnie przez używanie) skraca formułę: pełna → skrócona → szept → **bezgłośnie**.
- Utrata **głosu** (krąg „Coś za Coś”) = można rzucać tylko czary z mistrzostwem bezgłośnym.
- Mniejsza moc niż kręgi, ale nie wymaga materiałów ani miejsca na rysunek.

### Różdżki i implanty magiczne (przedmioty, poza drzewkiem)
Najprostsza magia, dla każdego — nie wymaga punktów w drzewku.

- **Różdżki** to przedmioty z **wpisanym na stałe kręgiem** (wykute przez kowala/alchemika, patrz `04_Rzemioslo_i_Postac.md`).
- Użycie: klawisz/klik. Koszt: Esencja + **ładunki** różdżki (doładowanie kryształem mocy).
- **Implanty magiczne** (Automail z wbudowanym kręgiem) działają jak różdżka przypięta do ciała:
  nie da się ich wytrącić, ale mają słabości implantów (piorun, mróz).
- Węzeł „Rezonans Różdżki” (strona Inkantacji) je wzmacnia.

### Porównanie

| | Kręgi Ziemne (I) | Kręgi Gotowe (II) | Inkantacje (III) | Różdżka/implant |
|---|---|---|---|---|
| Szybkość | wolno | szybko | średnio → szybko z mistrzostwem | natychmiast |
| Moc | wysoka | średnia | niska–średnia | niska–średnia |
| Umiejętności gracza | precyzja rysunku | dobór run i presetów | mistrzostwo czarów | brak |
| Koszt | materiały + Esencja | Esencja (+ za runy) | Esencja | Esencja + ładunki |
| Czytelność dla wroga | widać rysunek | widać krąg przed postacią | formuła słyszalna, z mistrzostwem — nic | widać różdżkę |
| Elastyczność | każdy poznany krąg + zakazane | poznane kręgi + runy | pula czarów inkantacyjnych | jeden krąg na przedmiot |

---

## 4. Krąg Poświęcenia Sojusznika

Najmroczniejsza forma Równoważnej Wymiany — wymiana życia/ciała jednej osoby na **trwałą moc** drugiej.
(Pokrewny kręgowi „Coś za Coś” z `02_Walka_i_Implanty.md`, ale służy **wzmocnieniu**, nie regeneracji.)

### Zasady
- Krąg zakazany, sześciokąt + gwiazda, rysowany na ziemi (tylko Strona I — Kręgi Ziemne, z węzłem „Zakazane Strony”).
- **Poświęcany sojusznik musi wyrazić zgodę** w UI po swojej stronie (serwer weryfikuje). Bez zgody krąg nie zadziała —
  nie da się poświęcić gracza wbrew jego woli.
- Stawka zależy od tego, co sojusznik oddaje:

| Ofiara sojusznika | Nagroda dla przywołującego |
|---|---|
| Kończyna lub narząd | **Permanentny buff** (np. +10% max Esencji, +odporność na klątwę o 1 stopień, +siła postury) |
| Życie (permanentna śmierć postaci sojusznika — jedyna trwała śmierć w grze, patrz `01_Swiat_i_Otchlan.md` §6) | **Nowy unikalny skill** (np. „Echo Poległego” — przywołanie cienia sojusznika, który walczy przez 15 s; lub krąg, którego nie da się zdobyć inaczej) |

- Każde użycie daje przywołującemu **Piętno Wymiany** (widoczne, wpływa na NPC i relikty).
- Limit: jeden buff każdego typu na postać; maks. 3 poświęcenia życia na postać (dalej — Odbicie zabiera przywołującego).
- Logi rytuałów zapisywane po stronie serwera (moderacja nadużyć, np. wymuszanie zgody na nowych graczach).

---

## 5. Implementacja — notatki

- `AlchemyService` (serwer): rozpoznawanie kształtów, sprawdzanie kosztów, rozstrzyganie Odbicia, efekty.
- `CircleDrawController` (klient, Strona I): zbieranie punktów, rysowanie podglądu pixel-art (`ResampleMode = Enum.ResamplerMode.Pixelated`).
- `SpellbookController` (klient, Strona II): Księga Kręgów, presety run, wyświetlanie kręgu przed postacią.
- `IncantationController` (klient, Strona III): dymek z formułą, głos/dźwięk zależny od poziomu mistrzostwa.
- Mistrzostwo inkantacji liczy **serwer** (`spellMastery` w PlayerData) — klient nie może go zgłaszać.
- Dymek formuły tworzy serwer (inni gracze muszą go widzieć); tekst formuły pochodzi z configu, nie od gracza.
- Wzorce kręgów i ich koszty w `Shared/Config/Circles`.
- Rozpoznawanie: normalizacja punktów (skala, środek), test zamknięcia okręgu, liczba narożników figury
  (np. algorytm $1 Unistroke Recognizer lub prosty detektor narożników) — dobrać na etapie implementacji.
- Limit punktów i częstotliwości wysyłania — ochrona przed spamem Remote.
