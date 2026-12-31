# Jenseits des Nordwindes

**Ein Reich in Hyperborea.** Aufbauspiel mit selbst gelenkten Schlachten, hier die erste spielbare Version: *Ein Fluss, ein Winter*. Deutsch und Englisch, für Windows.

![Titelbild: Elche ziehen Holz über das Eis zur Großen Halle](docs/titel.jpg)

Fünf Familien, sechzig Holz, vierzig Brote und ein Jahr von zwanzig Minuten. Im Sommer ziehen Familien den Fluss herauf, im Spätsommer tauscht ein Händler Eisen gegen Pelze, im Spätherbst melden Späher fremde Reiter. Im Winter trägt das Eis nicht nur euch. Gewonnen hat, wer noch ein Herdfeuer brennen hat, wenn der Fluss aufbricht.

| | |
|---|---|
| ![Das Dorf im Sommer](docs/sommer.jpg) | ![Speerträger halten die Reihe gegen Reiter mit Fackeln](docs/schlacht.jpg) |
| ![Das Eis bricht bei Sonnenaufgang](docs/eisbruch.jpg) | Dazu gehören ein **Stimmungstest** (Sommerabend und Winternacht) und eine **Belastungsprobe** mit 500 Häusern und 800 Figuren, die die Bilder pro Sekunde misst. |

## Spielen

Das fertige Spiel ist ein Ordner ohne Installation: entpacken, `Jenseits des Nordwindes.exe` doppelklicken. Die Datei ist nicht signiert, deshalb kann Windows beim ersten Start warnen („Weitere Informationen“, dann „Trotzdem ausführen“). Nötig sind Windows 10 oder 11 (64 Bit) und eine Grafikkarte mit Vulkan oder Direct3D 12.

| Eingabe | Wirkung |
|---|---|
| W A S D, Mausrad, Q und E | Kamera bewegen, näher und ferner, drehen |
| Linksklick, Rahmen ziehen | Gebäude oder Kämpfer auswählen |
| Rechtsklick | hingehen oder angreifen |
| rechte Maustaste ziehen | Reihe aufstellen |
| G | Speerträger zu den Waffen rufen, nach Hause schicken |
| F, H, R | Formation, Halten, Zurück |
| Strg und Zahl, später die Zahl | Trupp merken und wieder auswählen |
| Leertaste, Tab | Pause, doppelte Geschwindigkeit |
| F5, F9 | schnell speichern, laden |

Alles Weitere steht im Spiel unter „Steuerung“. Gesichert wird außerdem zu Beginn jeder Jahreszeit.

## Zahlen und Texte ändern

Preise, Zeiten, Kampfwerte und alle Texte stehen in einfachen Textdateien. Sie liegen auch im fertigen Spiel offen neben der `.exe`: ändern, speichern, neu starten.

| Datei | Inhalt |
|---|---|
| `data/buildings.json` | Kosten, Größe und Leistung der Gebäude |
| `data/rules.json` | Jahreszeiten, Vorräte am Anfang, Händler, Angriff |
| `data/units.json` | Speerträger, Bogenschützen, Reiter |
| `lang/de.json`, `lang/en.json` | alle Texte, eine Datei je Sprache |

## Entwickeln

Gebaut mit [Godot 4.8](https://godotengine.org) in GDScript: Ordner im Editor öffnen und starten.

| Ordner | Inhalt |
|---|---|
| `src/sim` | die Regeln ohne Grafik: Land, Dorf, Schlacht, Rat der Alten |
| `src/world`, `shaders` | die 3D-Welt: Bauteile, Gelände, Fluss, Licht, Figuren |
| `src/ui`, `src/*.gd` | Oberfläche, Maus und Tasten, Titelbild, Enden, Klang |
| `tests` | Prüfungen und Bildschirmfotos |
| `tools` | Export sowie die Skripte, die Klänge, Blätter und Symbole erzeugen |

```bash
sh tests/all.sh
```

prüft Regeln, Texte, Spielstände, ein ganzes Jahr und die Bedienung mit echten Maus- und Tasteneingaben.

```bash
sh tests/battle.sh 40
```

spielt die Schlachttabelle aus dem Konzept nach, je Aufstellung vierzig Mal.

```bash
sh tools/export.sh
```

baut den Ordner für Windows und sein ZIP nach `build/`.

Alle Modelle, Bilder und Klänge entstehen aus Code in diesem Projekt. Die Schriften sind Alegreya Sans und eine angepasste Metamorphous (beide SIL Open Font License, Texte in `assets/fonts`).
