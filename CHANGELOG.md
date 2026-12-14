# Changelog

## [0.4.2] — 2026-12-14 — Mini-etap: dźwięk i próbka grafiki
### Dodano
- Nagrane dźwięki CC0 zamiast generowanych (cięcie, trafienia, monety, skok, obrażenia, śmierć goblinów, strzały, czary, wybuchy, ryk bossa, karty, kliknięcia, zwycięstwo i porażka). Każdy dźwięk ma kilka wariantów losowanych przy odtwarzaniu.
- Warstwowy dźwięk krytyka: CRIT = uderzenie + metaliczny dźwięk, MEGA dokłada dzwon, ULTRA kruszenie skały i gong, GODLIKE wybuch, gong i wszystko pod spodem.
- Muzyka: zapętlony motyw jaskini w Obozie i na piętrach, motyw walki na piętrach z bossem i mini-bossem; płynne przejścia między utworami.
- Kliknięcie przy każdym przycisku.
- Debug: ekran „test dźwięków” w Obozie (każdy dźwięk i utwór do odsłuchania).
- Próbka stylu graficznego: to samo piętro z Knightem i goblinami w dwóch stylach (`scenes/dev/art_sample.tscn`).
- `docs/CREDITS.md` ze spisem paczek i licencji.

## [0.4.1] — 2026-12-14 — Poprawka po teście Pawła
### Zmieniono
- Kolce ranią dopiero przy lądowaniu na nich lub staniu na nich. Przeskakiwanie przez platformę z kolcami od dołu i przelatywanie obok nich jest bezpieczne (test `test_spikes`).

## [0.4.0] — 2026-12-14 — Etapy 3 i 4: buildy i progresja meta
### Dodano (Etap 3: głębia buildów)
- Trzy klasy do wyboru przed runem: **Knight** (miecz, +20% HP, odporność na odrzut, ULT Whirlwind), **Ranger** (strzały z namierzaniem, +15% szansy na krytyka, ULT Arrow Rain), **Mage** (kule z wybuchem, każdy pocisk ma losowy żywioł, ULT Meteor).
- Efekty statusu: podpalenie, mróz (spowolnienie, potem zamrożenie), porażenie (przeskakuje na sąsiadów, ogłusza), trucizna, krwawienie (rani przy ruchu), klątwa (+obrażenia otrzymywane). Ikony statusów nad wrogami, kolorowe liczby obrażeń z czasem.
- 44 karty (było 16), w tym karty tylko dla klas strzelających (Multishot, Piercing, Ricochet, Splitter), wyzwalacze przy krytyku (wybuch, łańcuch błyskawic, złoto, leczenie) i przy zabójstwie (wybuch zwłok, Bloodthirst, Soul Harvest), ruch (Air Dash, Ground Slam, Momentum), obrona (Dodge, Thorns, Second Wind), towarzysze (Spirit Wolf, Fairy, Orbiting Swords, Arcane Turret) i karty przeklęte (Greed, Blood Pact, Glass Cannon). Nowa legenda Critical Mass zwiększa mnożnik kolejnych tierów krytyka.
- 8 ewolucji (dwie karty na maks. poziomie → ewolucja zajmuje pierwsze miejsce w wyborze, złota ramka): Phoenix Volley, Thunder Judgement, Blade Storm, Shatter, Plague, Bloodlust, Alpha Pack, Aegis.
- **Księga Ewolucji** w Obozie: odkryte ewolucje z przepisem, reszta jako „???”.
- Wybór drzwi między piętrami: Walka, Elita (lepsze karty, łup), Skarb (złoto + rzadka karta + przedmiot), Kapliczka (błogosławieństwo albo przeklęty dar), Sklep (karty i leczenie za złoto).
- Elity z modyfikatorami: szybka, z tarczą, wybuchowa, wampiryczna, dzieląca się, teleportująca; od piętra 6 po dwa modyfikatory.
- OVERCRIT ponad GODLIKE: każde pełne 100% szansy ponad limit tierów to kolejny mnożnik (napis „×N”).
- Debug: przycisk **God build** (wszystkie karty buildu „milion” + crit 350%). Skok na głowę Goblin Kinga zadaje ok. 1,2M w jednym trafieniu.
### Dodano (Etap 4: progresja meta)
- Profil gracza zapisywany na stałe (`user://profile.json`): waluty (złoto, odłamki dusz, ruda, esencja, klejnoty), XP konta, talenty, przedmioty, bestiariusz, odkryte ewolucje, rekordy.
- Nagrody po każdym runie, także przegranym: XP, złoto z runu, odłamki dusz, ruda, esencja i przedmioty. Ekran końca runu pokazuje nagrody i łup.
- **Obóz** zamiast menu: poziom konta z paskiem XP, waluty, WYPRAWA (wybór klasy), KONTYNUUJ oraz ekrany Talenty, Ekwipunek, Kuźnia, Bestiariusz i Księga Ewolucji. Zablokowane funkcje pokazują wymagany poziom (kuźnia od poz. 3, talenty od poz. 5).
- Drzewka talentów: ogólne + po jednym dla każdej klasy, w każdym 3 gałęzie po 9 węzłów; węzeł wymaga węzła pod nim; ostatni węzeł gałęzi daje kartę na start każdego runu.
- Ekwipunek: 6 slotów, 12 baz, 6 rzadkości (Zwykły…Mityczny) z 0–5 afiksami, 2 zestawy (bonus za 2 i 4 części), 6 unikatów z efektami kart. Przedmioty wypadają z elit, skrzyń, bossów i na koniec runu.
- Kuźnia: ulepszanie (złoto + ruda, do +10), łączenie 3 takich samych w 1 wyższej rzadkości, przerzut jednego afiksu (esencja).
- Bestiariusz: zabójstwa danego typu dają +5% obrażeń przeciw niemu przy 10, 50 i 200 zabójstwach oraz odblokowują opis.
- Migracja zapisu do wersji 2 (stary run z 0.2.0 dostaje klasę Knight; stary profil z płaskimi walutami jest przenoszony).
### Testy
- 91 testów GUT (było 57), wszystkie bez ostrzeżeń: test dla każdej ewolucji, hit > 1M na piętrze 10, każda karta na maks. poziomie dla każdej klasy, elity, statusy, drzwi, talenty, przedmioty, kuźnia, bestiariusz, migracja zapisu, ekrany Obozu oraz symulacja 10 przegranych runów (DPS 29 → 50, efektywne HP 120 → 203).

## [0.2.0] — 2026-12-14 — Etap 2: Vertical slice runu
### Dodano
- Menu główne: NOWY RUN, KONTYNUUJ (gdy jest zapisany run), pokój testowy (tylko debug).
- Run przez Goblin Caves: 10 pięter z 15 ręcznie zrobionych segmentów (start, 2–4 losowe segmenty, wyjście), losowanych z ziarna runu. Test sprawdza, że każde piętro da się przejść.
- Wrogowie: wojownik, łucznik, bombowiec (rzuca bomby z czerwonym kręgiem zasięgu), nietoperz (lata). HP i obrażenia rosną z piętrem (×1,13 i ×1,06 na piętro).
- Pułapki: kolce i kruszące się platformy. Portal wyjścia otwiera się po zabiciu wszystkich wrogów.
- Mini-boss Goblin Shaman (piętro 5: salwy, przywoływanie, teleport) i Goblin King (piętro 10: szarża, bomby, przywoływanie, druga faza od 50% HP z rykiem). Słaby punkt na głowie, intro z przybliżeniem kamery, pasek HP bossa.
- Karty: wybór 1 z 3 po każdym piętrze, 16 kart w 4 rzadkościach + karta przeklęta, poziomy kart, przelosowanie (1 darmowe na run, potem za złoto 25, 50, 75…).
- Ultimate Knighta: Whirlwind (ładuje się trafieniami, przycisk ULT).
- HUD: HP, złoto, piętro, liczba wrogów, pasek ULT, pasek bossa, banery.
- Ekran końca runu: zwycięstwo lub porażka, największe trafienie z tierem, obrażenia, zabójstwa, złoto, czas, build; GRAJ PONOWNIE i Menu.
- Zapis runu na początku każdego piętra i przy wyjściu z aplikacji (atomowy zapis z kopią `.bak`). Wznowienie zaczyna to samo piętro od nowa.
- Nowe dźwięki: wybuch, ryk bossa, karty, portal, zwycięstwo, porażka.
- Debug: skok na następne piętro, piętro 5 i 10, losowa karta, pełny ULT, nowi wrogowie.
- Testy: 57 (w tym test integracyjny przechodzący cały run 1–10, wznowienie i śmierć).

## [0.1.1] — 2026-12-14 — Strojenie po ocenie Pawła
### Zmieniono
- Szybszy ruch Knighta (620 → 820) i szybsze przyspieszenie.
- Wyższy skok (1750 → 1900) i wyższy minimalny skok przy krótkim tapnięciu (62% → 80%): każde tapnięcie sięga platformy piętro wyżej (~275 px, pełny skok ~430 px).

## [0.1.0] — 2026-12-14 — Etap 1: Rdzeń „feel"
### Dodano
- Knight: ruch (pływający poziomy joystick w dolnych 65% ekranu), skok tapnięciem (także drugim palcem), coyote time, jump buffer, zmienna wysokość skoku, auto-atak mieczem przy bezruchu.
- Pokój testowy (1,5 ekranu wysokości, platformy jednokierunkowe) z 3 typami goblinów: manekin (stoi), wojownik (chodzi, obrażenia kontaktowe), łucznik (strzela z zapowiedzią).
- `StatBlock`, `DamageCalculator` z OVERCRIT (CRIT / MEGA / ULTRA / GODLIKE), słabe punkty, pancerz, OVERKILL.
- Liczby obrażeń z pulą 200 etykiet (formaty K/M/B/T/aa…), kolory i napisy tierów, tęczowy shader GODLIKE, tryby pełne/zgrupowane/wyłączone.
- Juice: lokalny hitstop, wstrząs „trauma" z szumem, biały błysk (shader), odrzut, squash & stretch, śmierć z wyrzutem i rotacją + dissolve, monety lecące magnetycznie do gracza z rosnącym tonem, błysk ekranu przy ULTRA+, wibracje, generowane dźwięki (sfxr-style).
- Menu debug (god mode, crit 50–350%, mnożnik obrażeń, pokaz tierów, spawn/zabij wrogów, złoto, FPS i liczba węzłów) oraz Feel Panel z suwakami na żywo.
- 30 nowych testów GUT (łącznie 36); CI traktuje ostrzeżenia GDScript jako błędy.

## [0.0.1] — 2026-12-14 — Etap 0: Fundament
### Dodano
- Struktura projektu wg specyfikacji (§11), autoloady: EventBus, GameState, SaveManager, AudioManager, Settings, Analytics, AdsService, IAPService.
- Interfejsy usług (Ads/IAP/Analytics) z implementacjami mock.
- Ekran testowy (pion): tytuł, informacje o ekranie/safe area/FPS, znaczniki dotyku.
- GUT 9.7.1 + 6 testów konfiguracji projektu.
- Preset eksportu Android (debug), `docs/BUILD.md`.
- CI GitHub Actions: testy + debug APK jako artefakt.
