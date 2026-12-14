# Status projektu

**Aktualny etap:** 2 — Vertical slice runu (**WSTRZYMANY na prośbę Pawła, 2026-12-14**)
**Wersja:** 0.1.1 (ostatnia zaakceptowana, na `main`); praca nad Etapem 2 jest na lokalnej gałęzi `etap-2-wip`

## Etap 2 — gdzie przerwano
Zrobione (kod napisany, testy jednostkowe 53/53 przechodzą):
- dane runu: 16 kart + pula z rzadkościami, RunState, atomowy zapis z kopią `.bak`, losowanie kart z rerollem,
- generator pięter z 15 segmentów Goblin Caves + test, że każde piętro da się przejść,
- 4 typy wrogów (wojownik, łucznik, bombowiec, nietoperz), kolce, kruszące się platformy, portal wyjścia,
- Goblin Shaman (piętro 5) i Goblin King (piętro 10, 2 fazy),
- gracz: efekty kart, ultimate Whirlwind; HUD z paskiem bossa i przyciskiem ULT,
- ekrany: wybór karty, podsumowanie runu, menu główne; scena runu `scenes/run/run.tscn`; nowe dźwięki.

Niezweryfikowane / do dokończenia:
- test integracyjny `tests/integration/test_run_flow.gd` (pełny run 1–10) zawiesił się przy pierwszym uruchomieniu — trzeba znaleźć przyczynę (podejrzenie: pauza drzewa podczas wyboru karty lub `await` w teście),
- scena runu i menu nie były jeszcze uruchomione ręcznie; dlatego scena startowa to nadal pokój testowy (`main_scene` przełączyć na `res://scenes/ui/main_menu.tscn` po weryfikacji),
- potem: nagranie kontrolne, APK, CHANGELOG/DECISIONS/BUILD, commit na `main`, CI, raport z §13.

**Silnik:** Godot 4.8 stable, renderer Compatibility, GDScript z typowaniem

## Etap 1 — kryteria
| Kryterium | Stan |
|---|---|
| 60 FPS na telefonie | ⏳ do sprawdzenia na fizycznym telefonie (licznik FPS w rogu ekranu) |
| Sterowanie jednym kciukiem bez pomyłek skok/ruch | ✅ testy integracyjne dotyku; ⏳ ocena Pawła na telefonie |
| Crit 350% pokazuje wszystkie tiery z różnymi efektami | ✅ (debug: „Crit" + „Pokaz tierów"; nagranie kontrolne z PC) |
| „Samo bicie goblinów jest przyjemne" | ⏳ ocena Pawła |
| Testy GUT | ✅ 36/36, bez ostrzeżeń GDScript |

## Etap 0
Zaakceptowany 2026-12-14.

## Następny krok
Ocena Etapu 1 przez Pawła → ewentualne poprawki „feel" → Etap 2 (vertical slice runu).
