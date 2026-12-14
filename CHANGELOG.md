# Changelog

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
