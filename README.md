# Jenseits des Nordwindes

**Ein Reich in Hyperborea.** Aufbauspiel mit selbst gelenkten Schlachten, Version 0.2: *Vom Dorf zur Stammesburg*. Deutsch und Englisch, für Windows.

![Titelbild: Elche ziehen Holz über das Eis zur Großen Halle](docs/titel.jpg)

Fünf Familien tragen ihre Glut einen Fluss hinauf. Aus dem ersten Blockhaus wird über viele Jahre eine Stammesburg mit Wall, Versammlung und Großer Halle, und aus der Stammesburg ein kleines Reich mit mehreren Städten. Ein Jahr dauert zwanzig Minuten, und jeder Winter will überstanden werden.

| | |
|---|---|
| ![Die Stadt im Sommer](docs/sommer.jpg) | ![Winterabend zwischen den Häusern](docs/winter.jpg) |
| ![Vierhundert gegen vierhundert auf dem Eis, aus der Belastungsprobe](docs/schlacht.jpg) | ![Das Uferheiligtum auf seiner Kuppe](docs/heiligtum.jpg) |

- **Wirtschaft:** 59 Gebäude und 51 Waren in geschlossenen Ketten, vom Flachs bis zum Mantel und vom Sumpferz bis zum Schwert. Eine Ware erscheint erst, wenn der passende Betrieb steht.
- **Volk:** vier Stände mit eigener Stimmung, eine Versammlung, die über Gesetze abstimmt, vier Feste im Jahr und sechs alte Götter.
- **Wissen:** hundert Erfindungen für Meister, die daran arbeiten.
- **Reich:** eine Karte mit sechzehn Bauplätzen, die alle anders aussehen, dazu Nachbarn, mit denen man handelt, streitet oder Hochzeit feiert. Zwei alte Orte warten darauf, dass jemand hingeht.
- **Heer:** Speerträger, Bogenschützen, Schwertleute und Reiter. Gekämpft wird am Wall, auf dem Eis, gegen Schiffe und auf offenem Feld.

Dazu gehören ein **Stimmungstest** (Sommerabend und Winternacht) und eine **Belastungsprobe** mit 500 Häusern und 800 Figuren, die die Bilder pro Sekunde misst.

## Spielen

Das fertige Spiel ist ein Ordner ohne Installation: entpacken, `Jenseits des Nordwindes.exe` doppelklicken. Die Datei ist nicht signiert, deshalb kann Windows beim ersten Start warnen („Weitere Informationen“, dann „Trotzdem ausführen“). Nötig sind Windows 10 oder 11 (64 Bit) und eine Grafikkarte mit Vulkan oder Direct3D 12.

| Eingabe | Wirkung |
|---|---|
| W A S D, Mausrad, Q und E | Kamera bewegen, näher und ferner, drehen |
| F1 bis F4 | Erfindungen, Versammlung, Nachbarn, Reichskarte |
| Linksklick, Rahmen ziehen | Gebäude oder Kämpfer auswählen |
| Rechtsklick | hingehen oder angreifen |
| rechte Maustaste ziehen | Reihe aufstellen |
| G | zu den Waffen rufen, nach Hause schicken |
| F, H, R | Formation, Halten, Zurück |
| Strg und Zahl, später die Zahl | Trupp merken und wieder auswählen |
| Leertaste, Tab | Pause, doppelte Geschwindigkeit |
| F5, F9 | schnell speichern, laden |

Alles Weitere steht im Spiel unter „Steuerung“. Gesichert wird außerdem zu Beginn jeder Jahreszeit.

## Zahlen und Texte ändern

Preise, Zeiten, Kampfwerte und alle Texte stehen in einfachen Textdateien. Sie liegen auch im fertigen Spiel offen neben der `.exe`: ändern, speichern, neu starten.

| Datei | Inhalt |
|---|---|
| `data/buildings.json` | Kosten, Größe, Rezepte und Leistung der Gebäude |
| `data/goods.json` | Waren und ihre Gruppen |
| `data/rules.json` | Jahreszeiten, Vorräte am Anfang, Bedürfnisse, Feste, Händler, Angriff |
| `data/units.json` | alle Kämpfer |
| `data/inventions.json`, `data/laws.json`, `data/gods.json` | Erfindungen, Gesetze, Götter und was sie bewirken |
| `data/peoples.json`, `data/plots.json`, `data/places.json` | Nachbarn, Bauplätze und alte Orte auf der Reichskarte |
| `lang/de.json`, `lang/en.json` | alle Texte, eine Datei je Sprache |

## Entwickeln

Gebaut mit [Godot 4.8](https://godotengine.org) in GDScript: Ordner im Editor öffnen und starten.

| Ordner | Inhalt |
|---|---|
| `src/sim` | die Regeln ohne Grafik: Land, Stadt, Schlacht, Reich, Rat der Alten |
| `src/world`, `shaders` | die 3D-Welt: Bauteile, Gelände, Wasser, Wald, Licht, Figuren |
| `src/ui`, `src/*.gd` | Oberfläche, Maus und Tasten, Titelbild, Enden, Klang |
| `tests` | Prüfungen und Bildschirmfotos |
| `tools` | Export sowie die Skripte, die Figuren, Bäume, Karte, Klänge und Symbole erzeugen |

```bash
sh tests/all.sh
```

prüft Regeln, Texte, Spielstände, mehrere Jahre und die Bedienung mit echten Maus- und Tasteneingaben.

```bash
sh tests/battle.sh 40
```

spielt die Schlachttabelle aus dem Konzept nach, je Aufstellung vierzig Mal.

```bash
sh tools/export.sh
```

baut den Ordner für Windows und sein ZIP nach `build/`.

## Herkunft

Gebäude, Karte, Zeichen und Klänge entstehen aus Code in diesem Projekt. Die Oberflächen von Holz, Stein, Boden, Rinde und Blättern sind aus Fotos von [Poly Haven](https://polyhaven.com) und [ambientCG](https://ambientcg.com) zusammengesetzt, die Körper der Menschen beruhen auf Grundformen von [MakeHuman](http://www.makehumancommunity.org). Alle drei geben ihre Sachen als CC0 frei. Die Schriften sind Alegreya Sans und eine angepasste Metamorphous (beide SIL Open Font License, Texte in `assets/fonts`).
