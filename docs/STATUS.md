# Status projektu

**Aktualny etap:** 2 — Vertical slice runu (zakończony, czeka na ocenę Pawła)
**Wersja:** 0.2.0
**Silnik:** Godot 4.8 stable, renderer Compatibility, GDScript z typowaniem

## Etap 2 — kryteria
| Kryterium | Stan |
|---|---|
| Goblin Caves: 10 pięter z segmentów, 4 typy wrogów, pułapki, wyjście | ✅ |
| Karty: wybór 1 z 3, 15+ kart, rzadkości, reroll | ✅ 16 kart |
| Mini-boss na 5, Goblin King na 10 z 2 fazami | ✅ |
| HUD: HP, ULT, piętro, złoto runu | ✅ |
| Ekran śmierci/zwycięstwa z największym trafieniem | ✅ |
| Pełny run 1→10 bez błędów | ✅ test integracyjny; ⏳ ręczna gra Pawła |
| Każdy run jest inny | ✅ test generatora (różne ziarna → różne piętra) |
| Stan runu przetrwa zamknięcie aplikacji | ✅ test wznowienia; ⏳ sprawdzić na telefonie |
| Testy GUT | ✅ 57/57, bez ostrzeżeń GDScript |

## Etap 1
Zaakceptowany 2026-12-14 (z poprawką 0.1.1).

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
Ocena Etapu 2 przez Pawła → poprawki → Etap 3.
