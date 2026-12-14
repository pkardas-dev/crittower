# Decyzje projektowe

Format: data — decyzja — uzasadnienie.

- **2026-12-14 — Godot 4.8 stable.** Najnowsza stabilna wersja zainstalowana przez Pawła; CI używa tej samej wersji.
- **2026-12-14 — GUT 9.7.1** (`addons/gut`, w repozytorium). Najnowsze wydanie GUT; oficjalnie celuje w Godot 4.7, ale wszystkie testy przechodzą na 4.8. Zaktualizujemy, gdy pojawi się wydanie dla 4.8.
- **2026-12-14 — Nazwa pakietu `com.pawelkardas9904.crittower`** (wzięta z nazwy presetu utworzonego przez Pawła). Jest nieodwracalna po publikacji w Google Play — **potwierdzona przez Pawła 2026-12-14**.
- **2026-12-14 — Drugi preset `Android Emulator` (x86_64)** dla emulatora Android Studio; `build/crit-tower-emulator.apk`.
- **2026-12-14 — Preset eksportu nazywa się `Android`**, wyjście `build/crit-tower-debug.apk`, tylko arm64-v8a (wszystkie współczesne telefony; mniejszy APK). Z eksportu wyłączone `addons/gut`, `tests`, `docs`.
- **2026-12-14 — Uprawnienie VIBRATE włączone** już teraz (wibracje w Etapie 1).
- **2026-12-14 — Usługi zewnętrzne jako fasady + backendy.** Autoloady `AdsService`, `IAPService`, `Analytics` trzymają obiekt backendu (`AdsBackend`, `IAPBackend`, `AnalyticsBackend` w `systems/services/`); na PC działa implementacja `Mock*`. Platformowe backendy dojdą w Etapach 8 i 10 bez zmian w logice gry.
- **2026-12-14 — Dane balansu:** globalne wartości w `data/balance.tres` (typ `GameConfig`), reszta w typowanych zasobach w `data/*`.
- **2026-12-14 — CI: GitHub Actions** z oficjalnym buildem Godota (Linux) i JDK 17; klucz debug generowany w każdym przebiegu.
- **2026-12-14 — Okno na PC 540×960** (override tylko dla okna edytora/desktopu), żeby podgląd pionowy mieścił się na monitorze; rozdzielczość bazowa pozostaje 1080×1920.

## Etap 1

- **2026-12-14 — Skok rozpoznawany przy puszczeniu palca.** Ten sam palec może zacząć ruch albo skok, więc tap (< 180 ms, < 15 px) wykrywamy przy oderwaniu; wysokość skoku rośnie z czasem dotyku (od `min_jump_strength` do 100% przy 180 ms). Opóźnienie skoku = długość tapnięcia (zwykle 60–120 ms). Drugi palec i klawiatura działają tak samo. Jeśli opóźnienie będzie przeszkadzać, alternatywa: skok natychmiast przy dotyku w górnej części ekranu.
- **2026-12-14 — Atak także w powietrzu**, gdy gracz nie steruje w poziomie (prędkość pozioma ≈ 0 przez 0,08 s). Ułatwia walkę z łucznikami na platformach.
- **2026-12-14 — Crit 350% pokazuje tylko ULTRA i GODLIKE** (zgodnie z regułą OVERCRIT: każde pełne 100% gwarantuje tier). Żeby zobaczyć wszystkie tiery, menu debug ma przełącznik crit 50/150/250/350% i przycisk „Pokaz tierów" (CRIT → MEGA → ULTRA → GODLIKE po kolei).
- **2026-12-14 — Słaby punkt** = +100% szansy na krytyka i minimum CRIT (zaimplementowane w `DamageCalculator`, użyte od bossów).
- **2026-12-14 — Hitstop lokalny:** zamraża tylko atakującego i trafionych wrogów (każda jednostka ma własny licznik). UI, liczby, kamera i pociski działają dalej. Bez `Engine.time_scale`.
- **2026-12-14 — Grafika z kształtów (Polygon2D + grube kontury Line2D)** jako placeholder; każda jednostka ma podscenę `Visual` (`KnightVisual`, `GoblinVisual` dziedziczą `UnitVisual`), więc wymiana na sprite'y/cutout nie rusza logiki. Ostateczny wybór stylu (cutout vs paczka CC0) przed Etapem 5.
- **2026-12-14 — Dźwięki generowane w kodzie** (`SfxSynth`, styl sfxr) przy starcie gry — zero zewnętrznych plików na tym etapie.
- **2026-12-14 — Czcionka liczb:** systemowa, najgrubsza dostępna (`SystemFont`, waga 900: Arial Black / Roboto Black). Docelowa czcionka CC0 w Etapie 7.
- **2026-12-14 — Wrogowie w pokoju testowym odradzają się** po 2 s (wartość w `balance.tres`), żeby można było bić bez końca.
- **2026-12-14 — Gracz i wrogowie nie zderzają się fizycznie** (przenikają się); obrażenia kontaktowe liczone z nakładania prostokątów.
- **2026-12-14 — Dodatkowy autoload niepotrzebny:** stan sesji i uchwyty do danych trzyma `GameState` (`config`, `crit`, `feel`, `controls`, `run_rng`, `fx_rng`).
- **2026-12-14 — CI: ostrzeżenia GDScript jako błędy** (`tools/strict_warnings.cfg` kopiowany do `override.cfg` tylko w CI).
- **2026-12-14 — Strojenie po teście Pawła:** ruch 820, skok 1900, min. siła skoku 0,8. Zasada projektowania pięter: odstęp pionowy między platformami ≤ 250 px, żeby nawet najkrótszy tap dawał wejście piętro wyżej.

## Etap 2

- **2026-12-14 — Piętro = pionowy stos segmentów** (start, 2–4 losowe z 15, wyjście), segment ma 660 px wysokości i 3 rzędy platform. Kolejność i wrogowie zależą od ziarna runu i numeru piętra, więc wznowione piętro jest identyczne. Test BFS sprawdza przejście dla wielu ziaren.
- **2026-12-14 — Wznowienie zaczyna piętro od nowa** ze stanem z jego początku (HP, złoto, ULT, RNG). Zapis przy pauzie aplikacji zapisuje ten sam stan, więc wyjście z gry w trakcie piętra nic nie daje ani nie zabiera.
- **2026-12-14 — Wrogowie w runie nie odradzają się;** portal otwiera się po zabiciu wszystkich (przywołańce bossa się nie liczą i giną razem z nim).
- **2026-12-14 — Wybór karty pauzuje grę** (krótkie spowolnienie 0,35 s, potem `SceneTree.paused`); ekrany kart i podsumowania oraz `AudioManager` działają w trybie `ALWAYS`.
- **2026-12-14 — Reroll:** 1 darmowy na run, potem 25 złota + 25 za każdy kolejny (wartości w `balance.tres`).
- **2026-12-14 — Nazwy kart po angielsku** (jak w specyfikacji §6), opisy i rzadkości po polsku. Do ujednolicenia przy lokalizacji (Etap 7).
- **2026-12-14 — Śmierć bossa:** hitstop 0,25 s + spowolnienie 0,6 s przez `Engine.time_scale` (wyjątek od lokalnego hitstopu, bo to moment całej sceny).
- **2026-12-14 — Ultimate Knighta = Whirlwind** (3 s wirowania z obrażeniami co 0,15 s w promieniu 280 px), ładowany trafieniami; krytyki ładują mocniej.


## Etapy 3 i 4

- **2026-12-14 — Etapy 3 i 4 zrobione razem** na prośbę Pawła, z jednym wspólnym raportem.
- **2026-12-14 — Ground Slam bez gestu:** uderzenie odpala się samo przy lądowaniu z dużej wysokości (brak przeciągnięcia w dół, żeby nie mylić z ruchem).
- **2026-12-14 — Air Dash** to tapnięcie skoku w powietrzu, gdy nie ma już podwójnego skoku.
- **2026-12-14 — Skarb, Kapliczka i Sklep to wydarzenia między piętrami;** po nich zawsze jest zwykła walka. Drzwi nie pojawiają się przed piętrem mini-bossa i bossa.
- **2026-12-14 — Gotowa ewolucja zawsze zajmuje pierwsze miejsce w wyborze** (spec: „gwarantowane w następnym wyborze”).
- **2026-12-14 — OVERCRIT ponad GODLIKE:** każde pełne 100% szansy na krytyka powyżej limitu tierów mnoży jeszcze raz przez krok tieru. Razem z Critical Mass (+0,5 do kroku) daje drogę do miliona. Build „God build” w debug: ~1,2M na głowie Goblin Kinga.
- **2026-12-14 — Bossy dostają 25% siły statusów** (żeby mróz i porażenie nie blokowały bossa).
- **2026-12-14 — Nazwy kart i ewolucji po angielsku** jak dotąd; teksty, talenty, przedmioty po polsku.
- **2026-12-14 — Profil osobno od runu:** `user://profile.json`, wersja zapisu 2 wspólna dla obu plików; migracja w `SaveManager.migrate`.
- **2026-12-14 — Przegrany run też płaci:** XP, odłamki dusz za piętra, ruda, przedmiot co 3 piętra. Symulacja 10 przegranych runów w teście pilnuje, żeby postać wyraźnie rosła.
- **2026-12-14 — Talenty:** 9 węzłów na gałąź (8 zwykłych po 3 poziomy + keystone), koszt w odłamkach dusz rośnie z poziomem; keystone daje kartę na start runu. Spec mówił o ~10 węzłach.
- **2026-12-14 — Przedmioty to słowniki w profilu** (baza, rzadkość, poziom, afiksy, zestaw, unikat), dane w `data/meta/items.tres`. Afiksy mogą dodawać efekty kart (np. podpalenie), sumowane z kartami.
- **2026-12-14 — Odblokowania jak w spec:** ekwipunek i bestiariusz od razu, kuźnia od poz. 3, talenty od poz. 5. Krzywa XP ustawiona tak, że poziom 5 przychodzi po ok. 8–10 słabych runach; do tego czasu odłamki dusz się zbierają. Liczby w `data/meta/meta.tres`.
- **2026-12-14 — Klejnoty (gems)** są w profilu, ale jeszcze nic nie kosztują; sklep i monetyzacja w późniejszych etapach.
- **2026-12-14 — Kolce ranią tylko stojącego na nich bohatera** (na ziemi, nie lecącego w górę, stopy przy podstawie kolców). Wcześniej raniło każde nachodzenie na siebie, także przy skoku od dołu przez platformę.

## Mini-etap: dźwięk i grafika

- **2026-12-14 — Dźwięki nagrane z paczek CC0** (Kenney i rubberduck z OpenGameArt) zamiast generowanych; generowane zostają jako zapas dla brakujących (np. zapowiedź ataku). Mapowanie id → pliki, głośność i warstwy w `data/audio/sound_bank.tres` (generowane przez `tools/datagen/gen_audio.py`). Paczki pobrane z OpenGameArt, bo strona Kenney nie pozwala pobierać skryptem.
- **2026-12-14 — Muzyka:** motyw jaskini (beardalaxy, CC0) i motyw walki z bossem (cynicmusic, CC0, mp3 3 MB zamiast 21 MB wav).
- **2026-12-14 — Styl graficzny do wyboru przez Pawła:** A — własne kształty jako gruby komiks (spec: kontury, nasycone kolory), B — paczki Kenney (płaskie, bez konturów, brak rycerza i goblinów w paczkach: zastępczo poszukiwacz przygód i zombie).
