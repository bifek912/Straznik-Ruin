# Strażnik Ruin — souls-like z jednym bossem (Godot 4)

Rycerz kontra Gorgath, olbrzym z młotem: 2400 HP, dwie fazy, ataki do unikania rolką.

## Jak otworzyć projekt (Windows)

1. Pobierz darmowego **Godota 4.6** (wersja standardowa, nie .NET) z https://godotengine.org/download/windows/
2. Rozpakuj ten zip, uruchom Godota → **Import** → wskaż plik `project.godot`.
3. **F5** uruchamia grę na PC (klawiatura + mysz albo pad).

## Sterowanie

| Akcja | Telefon | PC | Pad |
|---|---|---|---|
| Ruch | lewy kciuk (gałka pojawia się tam, gdzie dotkniesz) | WASD | lewa gałka |
| Atak (combo 3 ciosy) | ATAK | LPM / J | RB |
| Mocny atak | MOCNY | PPM / K | RT |
| Rolka (nietykalność ~0,4 s) | UNIK | Spacja / Shift | B |
| Leczenie (4 flaszki) | LECZ | E / R | X |
| Namierzanie bossa | CEL | Q / Tab | prawa gałka (wciśnięcie) |
| Kamera bez namierzania | przeciągnij palcem po prawej | mysz | — |

## Co gdzie jest

| Plik | Co zmieniasz |
|---|---|
| `scripts/boss_attacks.gd` | **Ataki bossa**: czasy zamachu, obrażenia, zasięgi, combo. Tu dodajesz nowe ciosy. |
| `scripts/boss.gd` | AI bossa, HP, fazy, przewracanie (poise), skok, szarża |
| `scripts/boss_model.gd` | Animacje bossa (pozy dla każdego ataku) |
| `scripts/player.gd` | Rycerz: HP, stamina, rolka, combo, leczenie |
| `scripts/knight_model.gd` | Animacje rycerza |
| `scripts/camera_rig.gd` | Kamera i namierzanie |
| `scripts/touch_controls.gd` | Przyciski na telefonie (pozycje, rozmiary) |
| `scripts/hud.gd` | Paski życia, napisy |
| `scripts/main.gd` | Przebieg gry: tytuł → walka → śmierć/wygrana |
| `scripts/fx.gd`, `shockwave.gd`, `ground_indicator.gd` | Efekty, fala uderzeniowa, czerwone znaczniki |
| `scenes/*.tscn` | Sceny: arena, rycerz, boss, HUD — edytujesz w edytorze |
| `audio/*.wav` | Dźwięki i muzyka — podmień na własne o tych samych nazwach |

Najszybsze zmiany: zaznacz węzeł **Boss** lub **Player** w scenie `main.tscn` i zmieniaj wartości w Inspektorze (HP, prędkości, obrażenia, czasy rolki itd.).

## Pomysły na rozbudowę

- **Prawdziwe modele i animacje**: zaimportuj postać (np. z Mixamo jako .glb), wstaw ją zamiast węzła `Model` i zamiast `knight_model.gd` użyj AnimationPlayera. Stan rycerza odczytasz z `player.state`, `player.state_time` i `player.current_attack`.
- **Nowy atak bossa**: skopiuj wpis w `boss_attacks.gd`, zmień nazwę i liczby, a w `boss_model.gd` dopisz pozę w `_attack_pose()`.
- **Trzecia faza**, blok tarczą, parowanie, kolejni bossowie, menu, zapis najlepszego czasu w `user://`.

## Aplikacja na iPhone'a (bez Maca)

Gra jest hostowana na GitHub Pages z folderu `docs/` tego repozytorium:
**https://bifek912.github.io/Straznik-Ruin/**

Instalacja na iPhonie: otwórz link w **Safari** → Udostępnij → **Do ekranu początkowego**. Gra startuje z ikony na pełnym ekranie. Po drugim uruchomieniu działa też bez internetu.

Jak wrzucić nową wersję po zmianach:

1. Godot: **Projekt → Eksportuj** → preset **„Web - GitHub Pages (aplikacja)”** → Eksportuj projekt (zapisuje do `docs/`). Za pierwszym razem Godot zaproponuje pobranie szablonów eksportu.
2. Zrób commit i push (np. GitHub Desktop). Po 1–2 minutach strona się zaktualizuje.
3. Na telefonie zamknij i otwórz grę dwa razy, żeby pobrała nową wersję.

Drugi preset, „Web (iPhone / przeglądarka)”, służy do wersji w artefakcie Claude (umie wczytać spakowane pliki `*.gz.b64.txt`).

## Android

Godot eksportuje też prawdziwą aplikację .apk na Androida (bez Maca): dodaj preset Android w oknie eksportu i postępuj według instrukcji Godota (Android SDK + klucz debug).

## Folder tools/

`tools/build_scenes.gd` wygenerował sceny z prostych brył, a `tools/make_audio.py` dźwięki. Nie są potrzebne do gry. Uwaga: ponowne uruchomienie `build_scenes.gd` nadpisze sceny i zmiany zrobione w edytorze.
