# Changelog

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
