# Status projektu

**Aktualny etap:** 3 + 4 — Buildy i progresja meta (zakończone razem; Paweł: „reszta działa”, poprawione kolce; dźwięki zaakceptowane 2026-12-14; wybór stylu grafiki A/B otwarty)
**Wersja:** 0.4.2
**Silnik:** Godot 4.8 stable, renderer Compatibility, GDScript z typowaniem

## Przerwa 2026-12-14 — gdzie wznowić
Paweł zakończył pracę na dziś (wracamy jutro).
- Dźwięki (0.4.2): zaakceptowane („dźwięki są spoko”).
- Styl grafiki: Paweł nie zauważył różnicy między A i B. Jutro pokazać próbkę bezpośrednio w grze: `res://scenes/dev/art_sample.tscn` z `-- --style=a` i `-- --style=b` (albo plik porównania z wątku) i poprosić o wybór. Rekomendacja: A.
- Potem: przerobienie postaci i pięter w wybranym stylu, następnie Etap 5.

## Etap 3 — kryteria
| Kryterium | Stan |
|---|---|
| 3 klasy z ultimate | ✅ Knight, Ranger, Mage |
| 40+ kart, statusy, wyzwalacze, towarzysze, karty przeklęte | ✅ 44 karty + 8 ewolucji |
| 8 ewolucji + Księga Ewolucji | ✅ |
| Wybór drzwi, elity z modyfikatorami | ✅ |
| Test jednostkowy dla każdej ewolucji | ✅ 8 testów (warunek + efekt) |
| Build > 1M w jednym trafieniu do piętra 10 (z debug), efektownie | ✅ test: ~1,2M na Goblin Kingu; nagranie GODLIKE ×4 |
| Żadna karta nie psuje gry (5 poziomów każdej karty) | ✅ test: wszystkie karty na maks. dla każdej klasy, z ultimate i elitami |

## Etap 4 — kryteria
| Kryterium | Stan |
|---|---|
| Zapis profilu, Obóz | ✅ |
| Poziom konta odblokowuje funkcje | ✅ kuźnia od 3, talenty od 5 |
| Talenty: ogólne + 3 klasy, 3 gałęzie, keystone | ✅ 108 węzłów |
| Ekwipunek: afiksy, rzadkości, zestawy, kuźnia | ✅ |
| Bestiariusz | ✅ |
| 10 przegranych runów wyraźnie wzmacnia postać | ✅ symulacja: DPS +72%, HP +69% |
| Migracja zapisu ze starszej wersji (test) | ✅ |
| Ekran ekwipunku czytelny na małym telefonie | ✅ test szerokości; ⏳ ocena Pawła na telefonie |
| Testy GUT | ✅ 93/93, bez ostrzeżeń GDScript |

## Etap 2
Zaakceptowany 2026-12-14.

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
Ocena Etapów 3 i 4 przez Pawła → poprawki → Etap 5.
