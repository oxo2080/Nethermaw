# Nethermaw — od wyboru postaci do powrotu z wyprawy

19.12.2026 · badanie pięciu obszarów · prototyp UX do oceny · [[20_Zywe_R6]]

[Otwórz prototyp lokalny](../Modele/Journey/Nethermaw.html). Plik korzysta ze wspólnych zasobów w sąsiednich katalogach Living_R6, Mapa_V6 i Nethermaw_V3. Dwa przykładowe sloty są zajęte, trzeci dostępny, czwarty zamknięty. To przykład rozwiniętego konta. W grze nadal jeden darmowy slot na start i maksymalnie sześć. Demo obejmuje jedną stronę. Po przeładowaniu dane testowe znikają.

## Decyzja dla właściciela

Proponuję krótki powrót do gry. Play otwiera listę postaci, z ostatnim slotem i dużym podglądem. Enter world prowadzi na wyprawę. Wyboru serwera nie dokładamy jako obowiązkowego kroku. W menu wyprawy Change character prowadzi prosto do slotów, Main menu wraca do ilustracji z latarnią. Sama zmiana postaci nie wymaga zmiany instancji. W prototypie dostęp do zmiany serwera ma taki sam warunek jak zmiana postaci. To propozycja do zatwierdzenia.

## Co sprawdziliśmy w innych grach

| Źródło i obserwacja | Wniosek dla Nethermaw |
|---|---|
| [World of Warcraft, Warbands](https://worldofwarcraft.blizzard.com/en-us/news/24119590/the-war-within-pre-expansion-content-update-notes) pokazuje do czterech bohaterów w scenie. [Guild Wars 2 Wiki](https://wiki.guildwars2.com/wiki/Character_selection_screen) opisuje poziom, rasę i obecną lokację. | Zachować cztery karty z GDD. Na kartach migawki, animowany tylko wybrany model. Osobno Return to i Deepest. Unikamy pomylenia rekordu ze spawnCamp. |
| [FFXIV, zapis wyglądu](https://na.finalfantasyxiv.com/uiguide/faq/faq-cbkup/bkup_looks.html) pozwala przenieść wygląd między procesami tworzenia i edycji. [Instrukcja](https://na.finalfantasyxiv.com/game_manual/start/) pokazuje zmianę tła. | Zapisz wygląd niezależnie od slotu. W demie jedno ustawienie zgodne z rasą i linią. Przełącz widok twarzy, pleców i zabarwienie światła bez utraty pozy. |
| [Baldur’s Gate 3, Magic Mirror](https://baldursgate3.game/news/patch-3-mac-support-magic-mirror-more_93) rozdziela kosmetykę i trwałe cechy. | Customize istniejącego zapisu ograniczyć do wyglądu i wariantu. Pokazać osobny koszt losowania. W demie przymiarka jest darmowa. |
| [ESO](https://help.elderscrollsonline.com/app/answers/detail/a_id/2525/~/how-do-i-log-out-of-the-game) wraca po potwierdzeniu do wyboru postaci. [FFXIV](https://na.finalfantasyxiv.com/game_manual/view/) daje powrót do ekranu tytułowego. | Dwie jawne akcje powrotu z ekspedycji. W obu pokazać miejsce kolejnego wejścia. Nie wyłączać klienta. |
| [FFXIV, World Visit](https://na.finalfantasyxiv.com/lodestone/playguide/contentsguide/worldvisit/) wyłącza przeciążone cele i sygnalizuje moment rozpoczęcia transferu. | Current i Full są nieaktywne. Open only zachowuje bieżący serwer jako punkt odniesienia. Po błędzie utrzymać slot, filtr oraz możliwość ponowienia. |
| [Xbox XAG 112](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/112) pokazuje stałe podpowiedzi w Sea of Thieves. [XAG 113](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/113) omawia fokus okna Forza Horizon 4. | Jedno miejsce na cofanie, jasna obwódka fokusu i oddzielny symbol wyboru. Przy ryzykownej akcji domyślnie Cancel. |

## Jak przetestować demo

1. Play → A / D → Enter world. Sprawdź imię i miejsce powrotu. Q / E obraca wybraną postać. Przycisk Neutral przełącza filtry Campfire i Depths.
2. Slot 03 → Origin → Variant → Burdens → Appearance → Outfit → Name → Review. Wybierz 1–3 brzemiona. Wycofaj się o krok. Powrót do tej samej rasy zachowuje lokalny wynik losowania. Save look przenosi kosmetykę, bez wariantu i cech mechanicznych.
3. Na pierwszym slocie wybierz Customize. Zmień kolor, wyjdź i anuluj odrzucenie zmian. Następnie odrzuć je. Drugi slot i jego wygląd mają pozostać bez zmian. Manage → Delete wymaga imienia. Anuluj. Usunięcie działa tylko na dane demonstracyjne.
4. Enter world → Leave camp → Test combat → Expedition menu. Przez 15 s widać licznik, potem wymóg powrotu. Resume → Return to camp → Expedition menu → Change character. Wróć do tego samego slotu. Osobno przetestuj Main menu. Otwarcie panelu nie zatrzymuje czasu.
5. Change server → Open only → Simulate next transfer failure → Join. Po błędzie sprawdź nazwę aktualnej instancji, slot, filtr i Retry. Gdy zaczynasz z listy postaci, wracasz do listy, a z wyprawy do obozu. Cały transfer jest symulacją. Pełny serwer i obecny są niedostępne do wyboru.
6. Settings → Reduce motion pomija animację losowania. Kod BRINK jednorazowo odblokowuje czwarty przykładowy slot w sesji. Bez transakcji.

## Dla Claude’a — kolejność po akceptacji

- Najpierw porównaj bieżące zmiany w CharacterCreator, CharacterLook i WingController. Nie nadpisuj równoległej pracy. Zachowaj GDD 04, istniejące kroki, zakup slotów i drugi ekran dla slotów 5–6. Puste miejsce, odblokowanie oraz usuwanie muszą mieć inne akcje. Rozdziel identyfikator slotu i pozycję karty. Po usunięciu wybierz pierwszy dostępny slot bez przenumerowania zapisów.
- Najpierw wdrażaj wybór postaci, powrót do tego samego slotu i niezależne szkice. W grze sloty ładuj z istniejącego stanu. Współdziel renderowanie postaci z CharacterLook. Zapis kosmetyki, szkic wariantu i ponowne losowanie są oddzielnymi operacjami serwera. Cofnięcie ekranu nie zwraca wcześniej wydanych spinów. Komunikuj koszt przed żądaniem. Ukryte rasy i projekty koncepcyjne nie trafiają do zwykłego kreatora.
- Kolejny etap to powrót do menu bez teleportacji. Serwer ponownie weryfikuje miejsce, aktywną postać i znacznik walki przy potwierdzaniu. Rozstrzygnij z właścicielem reguły dla powalenia, handlu i niesienia. Przy błędzie pozostaw aktywną postać. Nie stosuj zatrzymania świata. Esc w HTML jest wyłącznie skrótem demonstracyjnym. W Robloxie szanuj systemowe menu.
- Zmiana serwera dopiero po stabilnym powrocie. [Creator Hub, teleports](https://create.roblox.com/docs/projects/teleport) opisuje TeleportAsync, ServerInstanceId i TeleportInitFailed. Cel sprawdza serwer. Obsłuż zarówno błąd wywołania, jak i późne niepowodzenie. Zachowaj blokadę sesji i zasady zapisu profilu. Nie ufaj danym postaci przesłanym przez klienta. Nie obiecuj zmierzonego pingu, konkretnego regionu lub wolnego miejsca bez danych. Do decyzji pozostają przeskoki drużynowe i dopuszczenie zmiany serwera tylko w obozie.
- Sprawdź [sterowanie padem](https://create.roblox.com/docs/input/gamepad) oraz [układ dotykowy](https://create.roblox.com/docs/ui/position-and-size). Na padzie A wybiera, B cofa o jeden krok. Po zamknięciu dialogu oddaj fokus wywołującemu. Na ekranach 390 × 844 i 844 × 390 sprawdź obrót postaci, klawiaturę ekranową, przewijanie brzemion oraz domyślne strefy ruchu i skoku. Sprawdź również 1366 × 768 oraz długie imiona.
- Nie przenoś do gry demonstracyjnych identyfikatorów, lokalnego losowania, kodu BRINK, przykładowych serwerów i przycisków testowych. Teksty dla gracza po angielsku w Strings. Nie publikuj bez zgody.

## Granice weryfikacji

Uruchom node Modele/Journey/test.cjs. Testuje logikę JS i działający renderer na uproszczonym DOM, bez prawdziwego klienta. build.cjs odświeża view.js i Nethermaw.html na podstawie Living_R6 i Strings. Pliki edytowane ręcznie to journey.js i journey.css. Brak testu wizualnego w przeglądarce, na telefonie i padzie. Podgląd wyprawy korzysta z renderu stoku V6. Stroje odwzorowane przez kolor, oświetlenie przez filtry. Imiona w wersji gry muszą przejść istniejącą walidację i filtr serwera. Brak połączenia z kontem, zapisami i prawdziwymi serwerami.
