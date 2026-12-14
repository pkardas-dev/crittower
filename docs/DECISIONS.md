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
