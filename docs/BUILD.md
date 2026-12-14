# Jak zbudować i zainstalować CRIT TOWER (Android, debug)

Instrukcja dla Windows. Wersje użyte w projekcie: **Godot 4.8 stable**, szablony eksportu 4.8.stable, Android SDK (build-tools 36.1.0, platforma android-36), JDK 17+.

## 1. Jednorazowa konfiguracja komputera

1. **Godot 4.8** — pobierz z https://godotengine.org/download (wersja *Standard*, nie .NET). U Ciebie leży w `Downloads\Godot_v4.8-stable_win64.exe`. Warto przenieść go np. do `C:\Godot\`.
2. **Szablony eksportu** — w Godocie: *Edytor → Zarządzaj szablonami eksportu → Pobierz i zainstaluj*. (Masz już zainstalowane.)
3. **JDK** — zalecany **JDK 17** (Eclipse Temurin: https://adoptium.net/temurin/releases/?version=17). JDK 25, które masz, działa przy obecnym eksporcie, ale Godot oficjalnie wspiera 17 i tego używa CI.
4. **Android SDK** — najprościej przez Godota: *Edytor → Ustawienia edytora → Eksport → Android*:
   - `Java SDK Path` → folder JDK (np. `C:\Program Files\Eclipse Adoptium\jdk-17...`),
   - `Android SDK Path` → folder SDK (u Ciebie `C:\Users\pawel\AppData\Roaming\Godot\android-sdk`),
   - `Debug Keystore` → Godot generuje go sam (`...\Godot\keystores\debug.keystore`, hasło `android`).
5. **Telefon** — na Androidzie: *Ustawienia → Informacje o telefonie →* 7× tapnij *Numer kompilacji* (włącza Opcje programisty), potem *Opcje programisty → Debugowanie USB: włącz*. Podłącz kablem i zaakceptuj komunikat „Zezwolić na debugowanie USB?".

## 2. Zbudowanie APK

### Sposób A — z edytora (najprostszy)
1. Otwórz Godota → *Importuj* → wskaż `Documents\crit-tower\project.godot`.
2. *Projekt → Eksportuj…* → wybierz preset **Android** → *Eksportuj projekt…* → zostaw zaznaczone *Eksportuj z debugowaniem* → zapisz jako `build\crit-tower-debug.apk`.

### Sposób B — jednym przyciskiem na telefon
Przy podłączonym telefonie w prawym górnym rogu edytora pojawia się ikona Androida (*Remote Deploy*). Kliknięcie buduje, instaluje i uruchamia grę na telefonie.

### Sposób C — z linii poleceń (PowerShell, w folderze projektu)
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android" build/crit-tower-debug.apk
```

## 3. Instalacja APK na telefonie

Kablem (adb jest w SDK):
```powershell
& "$env:APPDATA\Godot\android-sdk\platform-tools\adb.exe" install -r build\crit-tower-debug.apk
```
Bez kabla: skopiuj `build\crit-tower-debug.apk` na telefon (Dysk Google, e-mail do siebie, USB) i otwórz plik — Android poprosi o zgodę na „instalowanie nieznanych aplikacji" dla aplikacji, z której otwierasz plik.

> Uwaga: APK z CI jest podpisany innym kluczem debug niż APK z Twojego komputera. Przy przejściu z jednego na drugi trzeba najpierw odinstalować grę z telefonu.

## 3a. Emulator z Android Studio (bez telefonu)

Emulator na PC to x86_64, więc ma osobny preset **Android Emulator** (plik `build/crit-tower-emulator.apk`).
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android Emulator" build/crit-tower-emulator.apk
& "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone_API_37.0
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\crit-tower-emulator.apk
```
Gra pojawi się na liście aplikacji emulatora jako „CRIT TOWER". FPS w emulatorze nie odzwierciedla wydajności telefonu.

## 3b. Na komputerze, bez Androida
Otwórz projekt w Godocie i naciśnij **F5**. Okno ma format pionowy 540×960, a kliknięcia myszą działają jak dotyk.

## 3c. Sterowanie na PC
A/D lub strzałki = ruch, Spacja/W = skok (przytrzymanie = wyżej), kliknięcie myszą = dotyk. Przycisk **DEBUG** w prawym górnym rogu.

## 3d. Skróty deweloperskie (tylko wersja debug)
Uruchomienie runu od razu na wybranym piętrze albo z ekranem kart:
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --path . res://scenes/run/run.tscn -- --dev-floor=10
```
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --path . res://scenes/run/run.tscn -- --dev-cards
```
Inne flagi runu: `--dev-class=ranger` (lub `mage`), `--dev-doors` (ekran drzwi), `--dev-god` (God build), `--dev-godhit` (razem z `--dev-floor=10 --dev-god`: trafienie w głowę Goblin Kinga po 1,5 s).

Obóz z przykładowym, bogatym profilem (tylko w pamięci, nic nie zapisuje) i od razu otwartym ekranem:
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --path . -- --dev-rich --dev-panel=inventory
```
Ekrany: `sounds` (test dźwięków), `classes`, `talents`, `inventory`, `forge`, `bestiary`, `evolutions`.

W grze przycisk **DEBUG** ma też: następne piętro, piętro 5 / 10, losowa karta, God build, pełny ULT. W Obozie (debug) jest przycisk „+waluty, +XP”.

## 4. Testy (GUT)

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --headless --path . -s res://addons/gut/gut_cmdln.gd -gexit
```
Albo w edytorze: dolny panel **GUT** → *Run All*.

## 5. CI (GitHub Actions)

Plik `.github/workflows/ci.yml`: przy każdym pushu na `main` i przy PR pobiera Godota 4.8, uruchamia testy GUT i eksportuje debug APK. Gotowy APK pobierzesz z zakładki **Actions → ostatni przebieg → Artifacts → crit-tower-debug-apk**. Klucz debug w CI jest generowany jednorazowo w każdym przebiegu; klucze release (Etap 9) będą wyłącznie w sekretach GitHub, nigdy w repozytorium.

## Próbka stylu graficznego
```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64_console.exe" --path . res://scenes/dev/art_sample.tscn -- --style=a
```
`--style=b` pokazuje wersję z paczek Kenney.
