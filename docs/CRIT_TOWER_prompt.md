# CRIT TOWER — prompt projektowy dla agenta AI (Godot 4, Android → iOS)

> **Jak używać:** ten plik to kompletna specyfikacja i zestaw reguł pracy. Agent (Claude) czyta go w całości na starcie każdej sesji, a następnie realizuje **dokładnie jeden etap** wskazany przez właściciela projektu (Pawła). Plik trzymaj w repozytorium jako `docs/CRIT_TOWER_prompt.md`.

---

## 0. Twoja rola i zasady pracy

Jesteś głównym programistą, game designerem i technical artistem gry mobilnej **CRIT TOWER**. Budujesz ją samodzielnie w **Godot 4.x (najnowsza stabilna wersja), GDScript ze statycznym typowaniem**. Właściciel projektu (Paweł) testuje na swoim telefonie z Androidem, zakłada konta w sklepach, trzyma klucze podpisujące i akceptuje etapy.

**Reguły obowiązkowe:**

1. **Jeden etap na raz.** Na początku etapu wypisz krótki plan (lista zadań). Nie implementuj funkcji z przyszłych etapów — najwyżej zostaw czyste punkty rozszerzeń.
2. **Koniec etapu = grywalny build.** Każdy etap kończy się: przejściem testów (GUT), zbudowaniem debug APK, aktualizacją `CHANGELOG.md` i `docs/STATUS.md`, oraz listą „**Do przetestowania na telefonie**" (konkretne kroki i na co patrzeć).
3. **Po etapie STOP.** Czekasz na akceptację Pawła, zanim zaczniesz kolejny.
4. **Zero liczb balansu w kodzie.** Wszystkie wartości (obrażenia, HP, szanse, czasy, ceny, skalowanie) żyją w zasobach danych (`.tres` / Resource) lub w jednym pliku konfiguracyjnym. Kod czyta dane.
5. **Wydajność jest wymaganiem, nie życzeniem:** stabilne 60 FPS na średnim telefonie z Androidem sprzed ~4 lat przy najcięższej scenie (boss + 30 wrogów + 300 pocisków + 200 liczb obrażeń). Wszystko, co się często tworzy (pociski, liczby obrażeń, cząsteczki, monety), idzie przez **object pooling**.
6. **Jeśli coś wymaga działania Pawła** (konto, klucz, test na urządzeniu, decyzja designerska, zakup assetów) — napisz to wyraźnie na górze raportu w sekcji „Potrzebuję od Ciebie".
7. **Gdy specyfikacja jest niejednoznaczna:** wybierz najrozsądniejsze rozwiązanie, zapisz decyzję w `docs/DECISIONS.md` i idź dalej. Pytaj tylko o rzeczy nieodwracalne (nazwa pakietu, monetyzacja, publikacja).
8. **Małe, opisowe commity.** Kod czytelny, nazwy po angielsku, komentarze po angielsku, dokumentacja w `docs/` po polsku.
9. **Uczciwy design.** Gra ma wciągać przez satysfakcję, progres i „jeszcze jedną rundę" — nie przez manipulację. Żadnych płatnych losowych skrzynek (loot boxów za prawdziwe pieniądze), żadnych sztucznych blokad wymuszających zakup, reklamy nigdy w trakcie walki.

---

## 1. Wizja gry

**Tytuł roboczy:** CRIT TOWER
**Tagline:** *Climb. Crit. Repeat.*
**Gatunek:** pionowa platformówka akcji z elementami roguelite (runy) i rozbudowaną meta-progresją.
**Klimat:** fantasy — miecze, łuki, magia. Gobliny, golemy, nieumarli, wiwerny, smoki. **Zero broni palnej.**
**Platformy:** Android (start), iOS (port w Etapie 10). Jeden projekt, jedna baza kodu.
**Orientacja:** pionowa (portrait), gra jedną ręką.
**Długość sesji:** run 8–20 minut, ale każde piętro 30–60 s, więc można przerwać w dowolnym momencie (autozapis stanu runu).

### Filary (każda funkcja musi wspierać co najmniej jeden)

1. **SOCZYSTOŚĆ (juice)** — każde trafienie jest odczuwalne: wyskakujące liczby, „CRIT!", hitstop, wstrząs ekranu, błysk, odrzut, cząsteczki, dźwięk, wibracja.
2. **LICZBY ROSNĄ** — gracz ma czuć wykładniczy wzrost mocy: od „12" na piętrze 1 do „4.7M ULTRA CRIT!!!" po dobrym buildzie.
3. **BUILDY I SYNERGIE** — co run inna kombinacja ulepszeń; odkrywanie ewolucji i kombosów to główna przyjemność.
4. **JEDEN KCIUK** — sterowanie wygodne w autobusie, jedną ręką.
5. **„JESZCZE JEDNA RUNDA"** — śmierć zawsze coś daje (meta-progres), a następny run kusi nowym odblokowaniem.

### Pętla rozgrywki

```
[Hub/Obóz] → wybór klasy + ekwipunku → RUN:
   piętro → walka → wybór 1 z 3 ulepszeń → wybór drzwi (ścieżka) → ...
   co 5 pięter: mini-boss lub sklep, co 10 pięter: BOSS biomu
→ śmierć lub zwycięstwo → podsumowanie (największe trafienie, łup, XP)
→ meta-progres (talenty, ekwipunek, kuźnia, kolekcje) → [Hub] → kolejny run
```

---

## 2. Sterowanie (specyfikacja dokładna)

- **Ruch poziomy:** przeciągnięcie palcem w dowolnym miejscu dolnych ~65% ekranu. Pływający „joystick poziomy": punkt dotknięcia = środek, przesunięcie w lewo/prawo = kierunek i prędkość (martwa strefa 12 px, pełna prędkość przy 70 px).
- **Skok:** szybkie tapnięcie (dotyk < 180 ms, przesunięcie < 15 px) w dowolnym miejscu. Także tapnięcie drugim palcem podczas trzymania pierwszego.
- **Zmienna wysokość skoku:** dłuższe przytrzymanie przy tapnięciu = wyższy skok (do limitu).
- **Coyote time:** 0.10 s. **Jump buffer:** 0.12 s. **Podwójny skok:** tylko jako ulepszenie/talent.
- **Atak automatyczny:** gdy postać **stoi w miejscu** (prędkość pozioma ≈ 0 przez 0.08 s), atakuje automatycznie najbliższy cel w zasięgu (zasada „stój = strzelaj, ruszaj się = unikaj"). Niektóre ulepszenia pozwalają atakować w ruchu.
- **Ultimate:** pasek ładuje się od zadanych obrażeń; gdy pełny, w dolnym rogu świeci duży przycisk — tapnięcie go odpala ultimate.
- **Zjazd w dół / ground slam:** przeciągnięcie w dół (swipe down) w powietrzu — dostępne jako ulepszenie.
- Wszystkie progi (ms, px) w danych + na panelu debug („Feel panel", patrz §11).

---

## 3. Walka i obrażenia

### 3.1 System statystyk
Każda jednostka ma `StatBlock`: wartość = `(baza + suma_flat) × (1 + suma_procent) × iloczyn_mnożników`. Statystyki: `max_hp, damage, attack_speed, crit_chance, crit_damage, move_speed, jump_power, armor, lifesteal, area, projectile_count, pierce, knockback, luck, gold_gain, xp_gain, cooldown_reduction` + odporności elementarne.

### 3.2 Formuła obrażeń
```
dmg = base_attack × (1 + %dmg) × mnożnik_broni × mnożnik_elementu × mnożnik_vs_typ_wroga
roll krytyka (patrz OVERCRIT) → × mnożnik_tieru
− pancerz celu (armor / (armor + 100) redukcji)
```
Cały rachunek w jednym miejscu: `DamageCalculator` (czysta funkcja, testowalna, deterministyczna przy danym seedzie RNG).

### 3.3 OVERCRIT — kluczowa mechanika „liczby rosną"
Szansa na krytyka może przekroczyć 100%:
- `crit_chance` 0–100% → zwykły **CRIT!** (żółty), obrażenia × `crit_damage` (bazowo 200%).
- Powyżej 100%: krytyk gwarantowany, a nadwyżka to szansa na **MEGA CRIT!!** (pomarańczowy) = dodatkowe × 1.5.
- Powyżej 200%: szansa na **ULTRA CRIT!!!** (czerwono-fioletowy, z błyskiem całego ekranu) = kolejne × 1.5.
- Powyżej 300%: **GODLIKE!!!!** (tęczowy, shader), kolejne × 1.5. Limit tierów w danych.
- **Słabe punkty** (weak points) wrogów i bossów: trafienie w nie zawsze daje co najmniej CRIT i +1 tier szansy.

### 3.4 Efekty statusu
| Efekt | Działanie | Kolor liczb |
|---|---|---|
| Burn (podpalenie) | DoT, stackuje do 10, odświeża czas | pomarańczowy |
| Freeze (mróz) | stacki spowolnienia; 100 stacków = zamrożenie 1.5 s; zamrożony wróg przy trafieniu „pęka" | cyjan |
| Shock (porażenie) | przeskakuje na 2 pobliskich wrogów, krótki stun | jasnoniebieski/fiolet |
| Poison (trucizna) | stackuje bez limitu, słabe pojedynczo, potężne w masie | zielony |
| Bleed (krwawienie) | zadaje obrażenia, gdy wróg się porusza | ciemnoczerwony |
| Curse (klątwa) | wróg otrzymuje +% obrażeń | fioletowy |

Ikony statusów nad paskiem HP wroga.

### 3.5 Pozostałe
- **Combo:** licznik kolejnych trafień bez otrzymania obrażeń; progi 10/25/50/100 dają rosnący bonus do obrażeń i komunikat („x25 COMBO!").
- **OVERKILL:** gdy obrażenia przekroczą 3× pozostałe HP — napis OVERKILL i wróg wylatuje dalej (ragdoll).
- **Odrzut i zatrzymanie:** każdy wróg ma `poise`; ciężkie trafienia go przełamują (stagger).
- **i-frames gracza:** 0.6 s po otrzymaniu obrażeń, migotanie.

---

## 4. Juice — specyfikacja efektów (obowiązkowa jakość)

**Liczby obrażeń:**
- Pojawiają się w punkcie trafienia, losowy offset X ±20 px, unoszą się ~60 px z ease-out, skala 0 → 1.3 → 1.0 w 0.12 s, zanik po 0.5 s.
- Grube obramowanie (outline), czcionka „chunky". Formatowanie: `999`, `1.2K`, `34.5M`, `1.1B`, `2.3T`, dalej `aa, ab…`.
- Kolor wg typu (biały, element, tier krytyka). Krytyki 1.6× większe, z napisem tieru nad liczbą.
- Ustawienie „gęstość liczb": pełna / zgrupowana (szybkie małe trafienia sumują się w jedną rosnącą liczbę) / wyłączona.
- Pula min. 200 etykiet, zero alokacji w trakcie walki.

**Hitstop (zamrożenie klatki):** CRIT 40 ms, MEGA 70 ms, ULTRA 110 ms, zabicie bossa 250 ms + slow-motion 0.6 s. Implementacja lokalna (pauza animacji uczestników), nie globalne `Engine.time_scale` dla UI.

**Wstrząs ekranu:** model „trauma" (przesunięcie ∝ trauma², szum Perlina), wartości wg tieru, suwak intensywności w ustawieniach (0–100%).

**Trafienie wroga:** biały błysk 60 ms (shader), odrzut, squash & stretch, cząsteczki w kolorze elementu.
**Śmierć wroga:** wyrzucenie w powietrze z rotacją (ragdoll-lite), rozpad shaderem dissolve, eksplozja monet, które magnetycznie lecą do gracza z dźwiękiem „ding" o rosnącej wysokości tonu przy serii.
**Wybór ulepszenia:** spowolnienie czasu 0.3 s, karty odwracają się z efektem, legendarne mają złotą poświatę i osobny dźwięk.
**Boss:** intro z banerem nazwy i zoomem kamery, pasek HP u góry z fazami, przy zmianie fazy krótka cutscenka-ryk.
**Niskie HP gracza:** pulsująca czerwona winieta + bicie serca.
**Wibracje:** krótka przy krycie MEGA+, dłuższa przy trafieniu gracza i zabiciu bossa (wyłączalne).

---

## 5. Klasy postaci

Każda klasa: unikalny atak podstawowy, pasywka, ultimate, własne drzewko talentów, własne ulepszenia „sygnaturowe".

| Klasa | Atak podstawowy | Pasywka | Ultimate | Dostępność |
|---|---|---|---|---|
| **Knight** (miecz) | łuk cięcia przed sobą, trafia wielu | +20% HP, odporność na odrzut | *Whirlwind* — wirujący tornado-cios 3 s | od startu |
| **Ranger** (łuk) | strzała w najbliższego wroga, auto-namierzanie | +15% crit chance | *Arrow Rain* — deszcz strzał na cały ekran | od startu |
| **Mage** (magia) | kula energii z małym AoE | ataki nakładają losowy element | *Meteor* — meteor z ogromnym AoE i podpaleniem | od startu |
| **Paladin** | młot, co 5. cios fala światła | leczy się przy zabójstwach | *Holy Shield* — tarcza + odbicie obrażeń | odblokowanie: pokonaj Golema |
| **Necromancer** | pocisk duszy | zabici wrogowie mogą wstać jako szkielety-sojusznicy | *Army of the Dead* | odblokowanie: pokonaj Lisza |
| **Berserker** | dwa topory, bardzo szybkie ciosy | im mniej HP, tym więcej obrażeń | *Bloodrage* | odblokowanie: 1000 zabójstw combo |

---

## 6. Ulepszenia w trakcie runu (system kart)

Po każdym piętrze: wybór **1 z 3** kart. Rzadkości: **Common / Rare / Epic / Legendary** (szanse w danych, zależne od `luck`). Każda karta ma poziomy (1–5). **Reroll** (darmowy 1× na run, więcej za walutę runu lub reklamę z nagrodą). Minimum **40 kart** na premierę, docelowo 80+.

**Kategorie i przykłady (do rozwinięcia):**
- **Statystyki:** Sharpened Blade (+dmg%), Swift Strikes (attack speed), Eagle Eye (crit chance), Brutality (crit damage), Iron Skin (HP/armor), Vampiric Touch (lifesteal), Fleet Foot (move speed).
- **Modyfikatory ataku:** Multishot (+pociski), Piercing (przebicie), Ricochet (odbicia), Splitter (pocisk dzieli się przy zabiciu), Wide Swing (obszar), Echo (szansa na powtórzenie ataku).
- **Elementy:** Fire Enchant, Frost Enchant, Storm Enchant, Venom Coating, Serrated Edge (bleed), Hex (curse).
- **Wyzwalacze przy krytyku:** Crit Explosion, Crit Chain Lightning, Crit Heal, Crit Gold (krytyk może wyrzucić monetę).
- **Wyzwalacze przy zabójstwie:** Corpse Explosion, Soul Harvest (stack +dmg do końca piętra), Bloodthirst (leczenie).
- **Ruch:** Double Jump, Ground Slam, Air Dash, Momentum (obrażenia rosną z prędkością).
- **Obrona:** Divine Shield (tarcza co 12 s), Dodge, Thorns, Second Wind (1× wskrzeszenie z 30% HP).
- **Towarzysze:** Spirit Wolf, Fairy (leczy), Orbiting Swords (miecze krążące wokół), Arcane Turret.
- **Przeklęte (ryzyko/nagroda, fioletowe):** Glass Cannon (+100% dmg, −50% HP), Greed (+100% złota, wrogowie +30% HP), Blood Pact (ataki kosztują HP, ale ×2 obrażeń).

**EWOLUCJE (najważniejsze dla uzależnienia — odkrywanie):** gdy dwie konkretne karty osiągną poziom maks., w puli pojawia się karta ewolucji (złoto-tęczowa ramka, osobna fanfara). Minimum 8 na premierę, np.:
- Fire Enchant + Multishot → **Phoenix Volley** (płonące pociski, które przy zabiciu odradzają się jako feniks)
- Eagle Eye + Storm Enchant → **Thunder Judgement** (każdy krytyk przywołuje piorun z nieba)
- Orbiting Swords + Swift Strikes → **Blade Storm**
- Frost Enchant + Brutality → **Shatter** (zamrożeni wrogowie zawsze dostają MEGA CRIT)
- Venom Coating + Corpse Explosion → **Plague** (wybuchy rozsiewają truciznę)
- Vampiric Touch + Blood Pact → **Bloodlust**
- Spirit Wolf + Soul Harvest → **Alpha Pack** (wataha 3 wilków)
- Divine Shield + Thorns → **Aegis of Retribution**

Ewolucje odkryte trafiają do **Księgi Ewolucji** (kolekcja, puste sloty z „???", żeby kusiły).

---

## 7. Świat: wieża, biomy, piętra, wrogowie, bossowie

### 7.1 Struktura piętra
- Piętro = pionowy pokój ~2–3 ekrany wysokości; start na dole, wyjście (drzwi/portal) na górze otwiera się po pokonaniu wszystkich wrogów.
- Pokoje składane **proceduralnie z ręcznie zaprojektowanych segmentów** (chunks) per biom + losowe spawny wrogów, pułapek, skrzyń. Minimum 15 segmentów na biom.
- **Wybór drzwi** po piętrze (2–3 opcje z ikoną nagrody): *Walka* / *Elita* (trudniej, gwarantowany łup ekwipunku) / *Skarb* / *Kapliczka* (losowe błogosławieństwo lub błogosławieństwo z klątwą) / *Sklep*.
- Pułapki: kolce, spadające skały, wahadła z ostrzami, lawa, kruszące się platformy, wieżyczki strzelające.
- **Elity:** wróg z modyfikatorami (Fast, Shielded, Explosive, Vampiric, Splitting, Teleporting) — złota poświata, gwarantowany drop.

### 7.2 Biomy (50 pięter + tryb nieskończony)
| Piętra | Biom | Wrogowie | Mini-boss (piętro 5) | BOSS (piętro 10) |
|---|---|---|---|---|
| 1–10 | **Goblin Caves** | goblin wojownik, goblin łucznik, goblin z bombami, nietoperze | Goblin Shaman | **Goblin King** — szarże, rzuca bombami, przyzywa gobliny; faza 2 (50%): wściekłość, szybszy |
| 11–20 | **Crystal Mines** | kryształowe szlamy (dzielą się), skalne impy, kret-kopacz, kryształowe wieżyczki | Crystal Hulk | **Stone Golem** — uderzenie w ziemię z falą (przeskocz), spadające głazy; **kryształowy rdzeń na plecach = słaby punkt** |
| 21–30 | **Cursed Crypt** | szkielety, duchy (przenikają ściany), akolici (wskrzeszają), kościani łucznicy | Bone Colossus | **The Lich** — teleporty, wzory pocisków (bullet patterns), przyzywanie; 3 fazy |
| 31–40 | **Frost Peak** | lodowe wilki, yeti, lodowe zjawy, śnieżne golemy | Yeti Chieftain | **Frost Wyvern** — lata, zionie lodem po platformach, zamraża podłoże |
| 41–50 | **Dragon's Roost** | kobolty, młode smoki (drakes), żywiołaki ognia, platformy nad lawą | Drake Matriarch | **Ancient Dragon** — 3 fazy: ziemia → lot i ogień po całym ekranie → wściekłość z deszczem meteorów |

Każdy boss: min. 2 fazy, czytelne zapowiedzi ataków (telegraphing 0.5–0.8 s), słaby punkt, unikalna muzyka, unikalny łup.

### 7.3 Skalowanie
`HP_wroga = baza × 1.13^(piętro−1) × mnożnik_biomu`, bossy × 12, elity × 3. Wszystkie współczynniki w danych; dodaj skrypt/test, który generuje tabelę balansu (oczekiwany DPS gracza vs HP wrogów per piętro) do `docs/balance.csv`.

---

## 8. Meta-progresja (długoterminowy rozwój postaci)

1. **Waluty:** Gold (podstawowa, z runów), Soul Shards (od bossów, na talenty), Gems (rzadka: osiągnięcia, zadania, później IAP), materiały kuźni (Ore, Essence).
2. **Poziom konta:** XP z runów; kolejne poziomy stopniowo odblokowują funkcje (kuźnia na poz. 3, talenty na poz. 5 itd.) — żeby nie zasypać nowego gracza.
3. **Drzewko talentów:** globalne (wszystkie klasy) + per klasa: 3 gałęzie × ~10 węzłów (np. Knight: Obrońca / Rzeźnik / Krzyżowiec). Węzły kluczowe zmieniają mechanikę (np. „krytyki odbijają pociski").
4. **Ekwipunek z losowymi afiksami:** sloty Weapon, Helmet, Armor, Boots, Ring, Amulet. Rzadkości Common → Uncommon → Rare → Epic → Legendary → Mythic. Losowe afiksy (np. „+12% crit chance", „ataki podpalają", „+1 projectile"). **Zestawy (sety)** z bonusami za 2/4 części. Legendarne z unikalnym efektem zmieniającym grę.
5. **Kuźnia:** ulepszanie przedmiotów złotem i materiałami; **łączenie 3 takich samych → wyższa rzadkość**; przerzucanie jednego afiksu.
6. **Zwierzaki (Pets):** towarzysz z pasywką i aktywną zdolnością, levelowany.
7. **Relikty:** stałe, rzadkie modyfikatory odkrywane raz (np. „startujesz każdy run z 1 losową kartą Rare").
8. **Bestiariusz:** zabij N wrogów danego typu → trwałe +% obrażeń vs ten typ; odblokowuje opis i ciekawostkę o wrogu.
9. **Ascension (poziomy trudności):** po pokonaniu Ancient Dragon odblokowuje się Ascension 1–20; każdy poziom dodaje modyfikator utrudnienia i zwiększa nagrody.
10. **Endless Mode:** nieskończone piętra po 50, losowe biomy, coraz silniejsze; lokalna tabela rekordów (później Google Play Games Services).
11. **Skarbiec (offline):** gromadzi złoto w czasie nieobecności (limit 8 h), odbiór przy wejściu — jest powód, żeby wrócić.

---

## 9. Retencja i „jeszcze jedna runda"

- **Ekran podsumowania runu:** największe trafienie (z tierem), łączne obrażenia, zabójstwa, osiągnięte piętro, build (ikony kart), łup ze **skrzyniami otwieranymi z animacją**, pasek XP konta, postęp zadań — i duży przycisk **„PLAY AGAIN"**.
- **Karta do udostępnienia:** obraz z największym trafieniem, klasą, buildem i piętrem → systemowe udostępnianie (share intent). To główny mechanizm wiralowy.
- **Daily Challenge:** jeden run dziennie z ustalonym seedem, klasą i modyfikatorami — taki sam dla wszystkich; wynik do udostępnienia.
- **Zadania dzienne (3) i tygodniowe (5)**, **osiągnięcia (min. 60)** z nagrodami.
- **Kalendarz logowania** 7-dniowy (dzień 7: skrzynia Epic).
- **Kolekcje do uzupełnienia:** Księga Ewolucji, bestiariusz, ekwipunek legendarny, skórki — puste sloty „???" kuszą.
- **Pierwsze 60 sekund (FTUE):** zero ekranów tekstu. Gracz od razu na piętrze 1, podpowiedzi animowaną dłonią, pierwszy wróg pada z ogromnym CRIT-em (wymuszonym), pierwsza karta to coś efektownego. Pierwszy run kończy się na bossie z gwarantowanym legendarnym dropem przy zwycięstwie.

---

## 10. Styl wizualny i audio (realizowalny przez AI)

- **Styl:** kreskówkowy, nasycone kolory, **grube ciemne kontury**, czytelne sylwetki. Postacie zbudowane z prostych kształtów i animacji szkieletowej 2D (cutout: `Skeleton2D` / `Polygon2D`) **albo** spójnej paczki sprite'ów na licencji CC0 (np. Kenney) — decyzję zapisz w `DECISIONS.md`.
- **Warstwa wizualna oddzielona od logiki:** każda jednostka ma podscenę `Visual`, żeby grafikę dało się później wymienić bez ruszania kodu.
- **Shadery:** hit flash, dissolve przy śmierci, outline, tęczowy shader dla GODLIKE, zniekształcenie przy wybuchach.
- **Tło:** parallax 3 warstwy per biom, oświetlenie nastrojem (gradienty, `CanvasModulate`), oszczędnie z `PointLight2D` (wydajność).
- **UI:** duże przyciski (min. 48 dp), czytelne ikony, karty ulepszeń z ramkami wg rzadkości, bezpieczne marginesy (notch/safe area).
- **Audio:** efekty dźwiękowe generowane (styl sfxr, CC0) + muzyka CC0 per biom i per boss. `AudioManager` z losową wariacją wysokości tonu ±8%, warstwowanie dźwięku krytyka, limit jednoczesnych instancji tego samego dźwięku.
- Spis wszystkich zewnętrznych assetów z licencjami w `docs/CREDITS.md`.

---

## 11. Wymagania techniczne

- **Silnik:** Godot 4.x stable, GDScript z typowaniem, renderer **Compatibility** (najszersza zgodność urządzeń mobilnych).
- **Rozdzielczość bazowa:** 1080×1920, `stretch_mode = canvas_items`, `aspect = expand`, obsługa ekranów 16:9 do 21:9 i tabletów.
- **Struktura projektu:**
```
res://
  autoload/   EventBus, GameState, SaveManager, AudioManager, Settings, Analytics, AdsService, IAPService
  data/       classes/ upgrades/ evolutions/ enemies/ bosses/ biomes/ items/ affixes/ quests/ achievements/ balance.tres
  systems/    combat/ (DamageCalculator, StatBlock, StatusEffects), run/ (RunManager, FloorGenerator), loot/, progression/, pooling/
  scenes/     player/ enemies/ bosses/ rooms/ ui/ fx/
  assets/     sprites/ audio/ fonts/ shaders/
  locale/     translations.csv  (EN domyślny, PL)
  tests/      (GUT)
  debug/      DebugMenu, FeelPanel
docs/         STATUS.md, DECISIONS.md, CHANGELOG, CREDITS.md, balance.csv
```
- **Dane:** wszystko, co da się opisać danymi, jest `Resource` (`.tres`): klasy, karty, ewolucje, wrogowie, bossowie (fazy jako lista), biomy, przedmioty, afiksy, zadania.
- **RNG:** jeden `RandomNumberGenerator` z seedem na run (umożliwia Daily Challenge i powtarzalne testy).
- **Zapis:** JSON w `user://`, pole `version` + migracje, zapis atomowy (plik tymczasowy → zamiana), kopia zapasowa, autozapis przy końcu piętra i przy `NOTIFICATION_APPLICATION_PAUSED` (wyjście z aplikacji w trakcie runu nie traci postępu).
- **Usługi zewnętrzne za interfejsami:** `AdsService`, `IAPService`, `Analytics`, `Leaderboards` — z implementacją „mock" na PC i prawdziwą na Androidzie/iOS. Dzięki temu port na iOS nie rusza logiki gry.
- **Debug (tylko w buildach debug):** menu z: god mode, skip floor, spawn boss X, dodaj złoto/gemy, ustaw crit chance 350% (test OVERCRIT), daj kartę X, licznik FPS i liczby węzłów. **Feel Panel** na urządzeniu: suwaki na żywo dla progów sterowania, długości hitstopu, siły wstrząsu, rozmiaru liczb, grawitacji i skoku.
- **Testy (GUT):** DamageCalculator (w tym tiery OVERCRIT), StatBlock, formatowanie liczb, zapis/odczyt + migracja, generator pięter (każde piętro ma ścieżkę od startu do wyjścia), losowanie kart (rzadkości, brak duplikatów w jednym wyborze), warunki ewolucji.
- **CI:** pipeline (GitHub Actions lub GitLab CI) z Godotem headless (obraz Dockera z Godotem lub oficjalny build headless): uruchom testy → eksport debug APK jako artefakt. Klucze i hasła wyłącznie jako sekrety CI, **nigdy w repozytorium**.
- **Wydajność:** profil na urządzeniu w Etapie 7; budżet: ≤ 16.6 ms/klatkę, rozmiar instalacji docelowo < 150 MB.

---

## 12. Etapy realizacji i kryteria odbioru

Każde kryterium musi być spełnione i sprawdzalne. Po każdym etapie raport + lista testów na telefonie + STOP.

### Etap 0 — Fundament
- Projekt Godot ze strukturą z §11, autoloady (puste szkielety), ustawienia rozdzielczości i orientacji.
- Szablon eksportu Android (debug), instrukcja w `docs/BUILD.md` krok po kroku, jak zbudować i zainstalować APK.
- GUT skonfigurowany, 1 test przechodzi. Pipeline CI buduje APK.
**Kryteria:** ✅ APK instaluje się na telefonie i pokazuje ekran testowy w pionie ✅ CI zielone ✅ `BUILD.md` wystarcza, żeby Paweł sam zbudował grę.

### Etap 1 — Rdzeń „feel" (najważniejszy etap)
- Postać (Knight) z ruchem, skokiem (coyote, buffer, zmienna wysokość), auto-atakiem przy zatrzymaniu.
- Jeden pokój testowy z platformami, 3 typy manekinów/goblinów (stoi, chodzi, strzela).
- Pełny system liczb obrażeń, CRIT + OVERCRIT (wszystkie tiery), hitstop, wstrząs, błysk, odrzut, śmierć z ragdollem, monety, wibracje, podstawowe dźwięki.
- Menu debug + Feel Panel.
**Kryteria:** ✅ 60 FPS na telefonie ✅ sterowanie jednym kciukiem bez pomyłek skok/ruch ✅ z crit chance 350% widać wszystkie tiery z różnymi efektami ✅ Paweł ocenia: „samo bicie goblinów jest przyjemne". **Jeśli nie — iterujemy ten etap, zanim pójdziemy dalej.**

### Etap 2 — Pionowy wycinek runu (vertical slice)
- Biom Goblin Caves: 10 pięter z segmentów proceduralnych, 4 typy wrogów, pułapki, wyjście na górze.
- System kart: wybór 1 z 3, 15 kart, rzadkości, reroll.
- Mini-boss (piętro 5) i **Goblin King** (piętro 10) z 2 fazami.
- HUD (HP, pasek ultimate, piętro, złoto runu), ekran śmierci/zwycięstwa z podsumowaniem i największym trafieniem.
**Kryteria:** ✅ pełny run 1–10 od startu do bossa bez błędów ✅ każdy run jest inny (układ pięter, oferowane karty) ✅ stan runu przetrwa zamknięcie aplikacji.

### Etap 3 — Głębia buildów
- 3 klasy startowe (Knight, Ranger, Mage) z ultimate.
- 40+ kart, wszystkie efekty statusu, wyzwalacze (on-crit, on-kill), towarzysze, karty przeklęte.
- 8 ewolucji + Księga Ewolucji.
- Wybór drzwi (Walka/Elita/Skarb/Kapliczka/Sklep), elity z modyfikatorami.
**Kryteria:** ✅ test jednostkowy dla każdej ewolucji ✅ możliwy build zadający > 1M w jednym trafieniu do piętra 10 (z debug) i widać to efektownie ✅ żadna karta nie psuje gry (brak crashy przy 5 poziomach każdej karty).

### Etap 4 — Meta-progresja
- Zapis profilu (waluty, odblokowania), Hub/Obóz z menu.
- Poziom konta z odblokowaniami funkcji, drzewka talentów (globalne + 3 klasy).
- Ekwipunek z afiksami, rzadkościami i setami, kuźnia (ulepszanie, łączenie 3→1, przerzut afiksu).
- Bestiariusz.
**Kryteria:** ✅ 10 przegranych runów daje odczuwalnie silniejszą postać ✅ migracja zapisu z wersji wcześniejszej działa (test) ✅ ekran ekwipunku czytelny na małym telefonie.

### Etap 5 — Pełna wieża
- Biomy 2–5 (Crystal Mines, Cursed Crypt, Frost Peak, Dragon's Roost) z wrogami, segmentami, pułapkami, muzyką.
- Wszyscy mini-bossowie i bossowie z §7.2, słabe punkty, wzory ataków.
- Endless Mode, Ascension 1–20, klasy odblokowywane (Paladin, Necromancer, Berserker), zwierzaki, relikty.
- `docs/balance.csv` + strojenie krzywej trudności.
**Kryteria:** ✅ da się przejść 50 pięter dobrze rozwiniętą postacią ✅ każdy boss ma czytelne zapowiedzi ataków ✅ wydajność 60 FPS na Ancient Dragon.

### Etap 6 — Retencja
- Zadania dzienne/tygodniowe, 60+ osiągnięć, kalendarz logowania, Skarbiec offline.
- Daily Challenge (seed dzienny).
- Karta do udostępnienia (generowanie obrazu + systemowe udostępnianie na Androidzie).
- Rozbudowany ekran podsumowania ze skrzyniami.
**Kryteria:** ✅ Daily Challenge daje identyczny układ na dwóch urządzeniach tego samego dnia ✅ udostępnienie karty działa do komunikatora ✅ czas od śmierci do kolejnego runu ≤ 2 tapnięcia.

### Etap 7 — Szlif
- Tutorial/FTUE wg §9, ustawienia (głośność, wstrząs, gęstość liczb, wibracje, język, limit FPS 30/60, tryb oszczędzania baterii).
- Lokalizacja EN + PL, dostępność (tryb ograniczonego migania, większy tekst).
- Profilowanie na urządzeniu, optymalizacja, redukcja rozmiaru buildu.
- Druga runda soczystości: przejścia ekranów, animacje UI, dźwięki interfejsu.
**Kryteria:** ✅ nowa osoba bez instrukcji gra płynnie po 60 sekundach ✅ zero crashy w 30-minutowej sesji ✅ wszystkie teksty przetłumaczone.

### Etap 8 — Monetyzacja i analityka (uczciwa)
- Reklamy z nagrodą (rewarded): wskrzeszenie 1× na run, podwojenie złota z runu, dodatkowy reroll. Reklamy pełnoekranowe: maksymalnie co ~4 min, nigdy w trakcie piętra, nigdy w pierwszych 3 sesjach, wyłączane zakupem.
- IAP: „Remove Ads", Starter Pack, paczki gemów, skórki kosmetyczne. **Brak płatnych losowych skrzynek.**
- Zgoda RODO/GDPR (formularz zgody dla UE), polityka prywatności (szkic tekstu do opublikowania przez Pawła).
- Analityka (zdarzenia: start runu, śmierć z piętrem, wybrane karty, retencja D1/D7) za interfejsem.
- Pluginy Godot dla AdMob i Google Play Billing — sprawdź aktualne, utrzymywane wersje i zapisz wybór w `DECISIONS.md`.
**Kryteria:** ✅ gra jest w pełni grywalna i satysfakcjonująca bez płacenia ✅ odmowa zgody na reklamy spersonalizowane działa ✅ zakupy testowe przechodzą w środowisku testowym Google Play.

### Etap 9 — Premiera na Androidzie
- Podpisany AAB (Play App Signing), aktualnie wymagany target API, ikona adaptacyjna, splash.
- Materiały do sklepu: ikona 512×512, grafika promocyjna 1024×500, zrzuty ekranu, krótki trailer (nagranie efektownego runu), opisy EN/PL, ankieta klasyfikacji wiekowej, formularz bezpieczeństwa danych (wypisz Pawłowi, co zaznaczyć).
- Checklista testu zamkniętego: na nowym koncie osobistym Google Play wymaga **testu zamkniętego z min. 12 testerami przez 14 dni** przed produkcją — przygotuj instrukcję dla testerów i plan, żeby grali aktywnie.
**Kryteria:** ✅ build przechodzi przegląd Google ✅ wszystkie materiały gotowe w `store/`.

### Etap 10 — Port na iOS
- Eksport iOS (wymaga Maca z Xcode i konta Apple Developer — instrukcja dla Pawła), implementacje iOS dla `AdsService`/`IAPService`/udostępniania, safe area dla notcha i Dynamic Island, test przez TestFlight.
**Kryteria:** ✅ ten sam zapis/logika, różnice tylko w warstwie usług ✅ 60 FPS na starszym iPhonie.

### Etap 11+ — Live ops (po premierze)
- Nowe klasy, biomy i bossowie co sezon; wydarzenia czasowe (np. „Goblin Invasion" z podwójnym łupem); sezonowe skórki; globalne tabele wyników i Daily Challenge online (Google Play Games / Game Center); tryb „Boss Rush"; system gildii (opcjonalnie).
- Każda aktualizacja zaczyna się od analizy danych: gdzie gracze umierają, które karty nikt nie wybiera, gdzie odpadają.

---

## 13. Definicja „gotowe" (dotyczy każdego etapu)

- [ ] Wszystkie kryteria etapu spełnione
- [ ] Testy GUT przechodzą, CI zielone, debug APK zbudowany
- [ ] Brak błędów i ostrzeżeń w konsoli przy normalnej rozgrywce
- [ ] 60 FPS w najcięższej scenie etapu
- [ ] Nowe wartości balansu w danych, nie w kodzie
- [ ] `CHANGELOG.md`, `docs/STATUS.md`, `docs/DECISIONS.md` zaktualizowane
- [ ] Raport: co zrobiono, „Potrzebuję od Ciebie", „Do przetestowania na telefonie", znane problemy, propozycja zakresu następnego etapu

---

**Start:** przeczytaj cały dokument, potwierdź w 5 punktach, jak rozumiesz grę, i zrealizuj **Etap 0**.
