# Generatory danych

Skrypty, z których powstały pliki `.tres` z kartami i z danymi meta. Uruchamiaj z katalogu projektu, z katalogiem projektu jako argumentem:

```powershell
python tools/datagen/gen_meta.py .
```

- `gen_meta.py` — `data/meta/items.tres` (bazy, afiksy, zestawy, unikaty) i `data/meta/talents.tres` (drzewka talentów). Nadpisuje oba pliki.
- `gen_cards.py` — karty Etapu 3 i ewolucje w `data/upgrades/` oraz ich wpisy w `upgrade_pool.tres`. Uruchomiony drugi raz dopisze karty do puli ponownie; po zmianie sprawdź pulę (test `test_pool_size_and_evolutions`).

Po zmianie danych uruchom testy GUT.
