# Weltausbau – Vermessung und Weg zur großen Welt

**Stand:** Alpha 1.2 (04.12.2026; Vermessung Alpha 1.1 vom 28.11.2026 in den Abschnitten 1–7, Alpha 1.2 in den Abschnitten 8–21). Auftrag: Zusatz Weltarchitektur §2 („Welt zuerst vermessen“), Roadmap Abschnitt 6 (Alpha 1.1, Muss 1) und Abschnitt 8.
Dieses Dokument hält fest, **was heute gemessen ist**, wo die Engpässe liegen und was daraus für Alpha 1.2 (große, gestreamte Welt) folgt. Zahlen ohne Grafikkarte stammen aus der Arbeitsumgebung der KI (2 Prozessorkerne, kein Grafikprozessor). **Bildzeiten auf einer Grafikkarte sind nicht verifiziert** – sie misst der Nutzer ab Alpha 1.2 mit der Messszene.

## 1. So wird gemessen
```
godot --headless --path . -s res://tools/benchmark_world.gd -- [--map=lichtung] [--secs=120] [--seed=N]
```
Der Bericht steht danach in `user://benchmark_report.txt` (Windows: `%APPDATA%\Godot\app_userdata\Pflanzenwesen\`). Ohne `--headless` läuft dieselbe Messung mit Grafikkarte. Im Spiel zeigt die Leistungsanzeige (F3) zusätzlich die Simulationszeit je Modul.

## 2. Ist-Zustand der Welt (Karte „Lichtung“, wie v0.6.x)
| Größe | Wert |
|---|---|
| Karte | 64 × 32 × 64 Zellen à 0,50 m = 32 × 16 × 32 m, Fläche 1.024 m² |
| Zellen | 131.072, ein Byte je Zelle (dichtes Feld, 0,13 MB) |
| Chunks | 16 Stück à 16 × 32 × 16 Zellen (Netz und Kollision je Chunk) |
| Wasser | Spaltenmodell, 4.096 Spalten, Schritt alle 0,1 s |
| Navigation | Spaltenraster 64 × 64, A* mit höchstens 2.500 Knoten je Suche, höchstens 4 Suchen je Takt |
| Weltobjekte | Lebensbaum (ein Modell), 66 Pflanzen und Pilze (46 + 20 zusätzliche Nahrungsstandorte) |

## 3. Messwerte (Godot 4.7.2, headless, 2 Kerne, Startwert 12345)
| Vorgang | Messwert |
|---|---|
| Neues Spiel gesamt (Gelände, Netze, Kollision, Baum, Pflanzen, Navigation, 50 Wesen) | 764 ms |
| Geländeerzeugung, nur Daten | 15,9 ms |
| Netz + Kollision aller 16 Chunks | 154 ms, also 9,6 ms je Chunk (8.192 Zellen) |
| 20 Geländeänderungen (Daten, Wasser, Abstützung, Navigation) | 0,62 ms; danach 2 Chunks neu: 14,6 ms |
| Navigation aufbauen (4.096 Spalten) | 11,0 ms |
| Wegsuche quer über die Karte (100 zufällige Strecken) | Ø 8,5 ms, längste 44 ms, Ø 318 Knoten |
| Wasser, ein Schritt über alle Spalten | 2,48 ms |
| Simulationstakt mit 50 Wesen (1/60 s) | Ø 2,95 ms, Median 2,52 ms, 99 % unter 6,41 ms, längster 13,3 ms |
| Arbeitsspeicher (statisch) | 111 MB mit Welt und 50 Wesen (69 MB vor der Welt) |
| Objekte / Knoten / Entitäten | 2.923 / 297 / 194 |
| Spielstand Format 6 | 1.132 kB; Speichern 135 ms (mit Kontrolllesen), Lesen und Prüfen 33 ms |

**Simulationszeit je Modul** (Ø je Takt, 120 s Spielzeit, 50 Wesen):

| Modul | Ø je Takt | Anteil |
|---|---|---|
| actions (Handlungen, Bewegung, Wegsuche) | 0,96 ms | 41 % |
| mind.perception (Wahrnehmung, Lernen) | 0,61 ms | 26 % |
| life (Stoffwechsel, Photosynthese) | 0,51 ms | 22 % |
| mind.decision | 0,10 ms | 4 % |
| alle übrigen Module zusammen | 0,17 ms | 7 % |
| außerhalb der Module (Uhr, Wärme und Phasen der Weltmassen) | 0,60 ms | – |

Vergleich vor und nach dem Umbau zu Modulen (gleicher Startwert, 300 s bzw. 120 s): 2,89 ms je Takt vorher, 2,95 ms nachher. Der Zustand nach 120 s ist **bitgleich** (Abschnitt 6).

## 4. Was das für die 20-fache Fläche bedeutet (Hochrechnung, keine Messung)
Die Standardkarte von Alpha 1.2 soll etwa 143 × 143 m groß werden (20-fache Fläche, Roadmap Alpha 1.2). Hochgerechnet aus den Messwerten oben, **wenn nichts geändert würde**:

| Größe | heute | 20-fache Fläche, 48 m hoch, 0,5 m | dasselbe mit 0,25-m-Zellen |
|---|---|---|---|
| Zellen | 0,13 Mio. | etwa 7,9 Mio. | etwa 63 Mio. |
| dichtes Zellfeld | 0,13 MB | 7,9 MB | 63 MB |
| Netz + Kollision aller Chunks | 0,15 s | etwa 9 s | etwa 74 s |
| Wasserschritt über alle Spalten | 2,5 ms | etwa 50 ms | etwa 200 ms |
| Wegsuche quer über die Karte | Ø 8,5 ms | Knotenlimit 2.500 reicht nicht mehr; ohne Limit etwa 20-fach | – |
| Navigation aufbauen | 11 ms | etwa 220 ms | etwa 880 ms |

**Folgerungen für Alpha 1.2 (verbindlich als Ausgangspunkt, dort neu zu messen):**
1. **Netze und Kollision nicht für die ganze Karte auf einmal.** Chunks nach Bedarf (Kamera, aktive Akteure) laden; Netze im Hintergrund (`WorkerThreadPool`), Übergabe im Hauptthread mit Budget je Bild. Ungeladene Bereiche stellt ein Höhenfeld dar und sie gelten **nicht** als Luft.
2. **Wasser nur dort rechnen, wo es sich bewegt** (aktive Spalten statt aller Spalten). Ein Schritt über alle Spalten wäre bei der großen Karte allein teurer als das Ziel von 8 ms je Simulationsbild.
3. **Wegsuche hierarchisch** (Chunk-Portale für die Strecke, lokales A* im Chunk). Das feste Knotenlimit von 2.500 passt nur zur kleinen Karte.
4. **Zellgröße 0,25 m** ist mit einem dichten Feld und GDScript-Netzen voraussichtlich nicht tragfähig (8-fache Zellzahl). Der Vergleich 0,50 m gegen 0,25 m wird in 1.2 gemessen; ist das feine Profil nicht tragfähig, bleibt es experimentell (Zusatz Weltarchitektur §4).
5. **Wesen-Simulation skaliert mit der Zahl der Wesen, nicht mit der Kartengröße** (Handlungen, Wahrnehmung, Stoffwechsel = 89 % der Modulzeit). Mit 50 Wesen bleibt sie auf der großen Karte bei rund 3 ms, solange die Wegsuche begrenzt ist.
6. **Kompakter Chunk-Speicher** (homogen, Palette plus Bits oder Lauflängen) lohnt sich für Arbeitsspeicher und Spielstand; im Spielstand stehen schon seit Alpha 1.1 nur die Änderungen je Chunk.

## 5. Was Alpha 1.1 dafür vorbereitet hat
| Baustein | Stand |
|---|---|
| **Kartenvorlagen** `data/maps/<id>.json` | Größe, Zellgröße, Startwert, Generator und Generatorversion, geografische Breite, Meer, Biome, Startgebiet, Geologieprofil. „Lichtung (klein, wie v0.6)“ ist die bisherige Welt. Auswahl im Neues-Spiel-Dialog. |
| **`WorldAccess`** (`ctx.terrain`) | einziger Geländezugriff außerhalb der Welt-Schicht: `size_cells`, `cell_size`, `is_loaded`, `type_at`, `material_at`, `is_solid`, `surface_height`, `water_depth_m`, `raycast`, `set_material` (einziger Schreibweg). Ein Test durchsucht alle Skripte außerhalb von `scripts/world` nach direkten Zugriffen auf die Zelldaten. |
| **Keine feste Kartengröße** | Prüfkarte 48 × 32 × 80 Zellen (nicht quadratisch): neues Spiel, 60 s mit 50 Wesen, Speichern und Laden – getestet. |
| **Chunk-Deltas im Spielstand** | je Region nur die gegenüber dem Generator geänderten Zellen, je Chunk (`RegionStore`). Das Grundgelände entsteht beim Laden aus Vorlage + Startwert + Generatorversion und wird per Prüfsumme kontrolliert. |
| **Module mit Zeitmessung** | jedes Teilsystem ist ein `SimModule`; das Register misst die Zeit je Modul. Neue Module (Klima, Ökologie …) hängen sich über Abhängigkeiten ein. |
| **Zufallsströme je Modul** | `ctx.rng_streams.stream("<modul-id>")` aus Weltstartwert + ID; ein neues Modul verschiebt bestehende Abläufe nicht (getestet). |
| **Zonen A/B/C** | im Modulvertrag vorgesehen (`tick(dt, zone)`), heute läuft alles in Zone A. Die Zonen selbst kommen mit 1.2. |

## 6. Nachweis „Umbau ohne Verhaltensänderung“
`tools/state_hash.gd` startet ein Spiel mit festem Startwert, lässt es N Sekunden laufen und bildet Prüfsummen über den Zustand je Bereich (Wesen mit Geist und Wissen, Nahrung, Gegenstände, Bilanz, Soziales, Arbeit, Versuche, Gespräche, Eingriffe). Gemessen wurde **vor** jeder Codeänderung von Alpha 1.1 (Stand v0.6.1) und **nach** dem Umbau, je 120 s:

| Lauf | Gesamtprüfsumme vorher | nachher |
|---|---|---|
| normales Spiel, 50 Wesen | `8a47aa1594d43d4b77048e00` | identisch |
| Testwerkstatt (Verhalten an) | `dfcaaad48d16ffd95d1ff9b5` | identisch |
| Testszene Werkzeugkette (Verhalten an) | `590346b6a35bfeae34110cce` | identisch |

*Berichtigt am 03.12.2026:* Die Beschriftung der Zeilen „Testwerkstatt“ und „Testszene Werkzeugkette“ war vertauscht. `tools/state_hash.gd` liefert im Modus `werkstatt` `dfcaaad48d16ffd95d1ff9b5` und im Modus `kette` `590346b6a35bfeae34110cce`. Die Werte selbst sind unverändert und mit Alpha 1.1 nachgemessen (`docs/plan_alpha_1_2.md` Abschnitt 5).

Gelände (`b54f34964bfa264b…`) und Wassermenge (90,5 m³) sind ebenfalls gleich. Der Umbau zu Modulen hat das Verhalten also nicht verändert, auch nicht in der Reihenfolge der Zufallszahlen.

## 7. Offen (wandert in die Aufgabenliste von Alpha 1.2)
- Bildzeit, Netz- und Kollisionsdauer **auf einer Grafikkarte** (GTX 1660 Ti, RTX 3080): nicht verifiziert – Test beim Nutzer mit der Messszene aus 1.2.
- Speicherlayout als Ordner mit einer Datei je Region und Chunk (Roadmap 8.8): Alpha 1.1 legt Kopf, Modulabschnitte und Region noch in **eine** Datei. Der Aufbau ist derselbe; getrennte Dateien lohnen erst mit gestreamten Chunks (1.2).
- Blockgrößenvergleich 0,50 m gegen 0,25 m: Alpha 1.2.

## 8. Alpha 1.2 – Speicher-Chunks (AP1, 03.12.2026)
`VoxelData` legt die Zellen seit AP1 in **Speicher-Chunks** ab (Kantenlänge 2^n, festgelegt **16 × 16 × 16**). Ein Chunk ist **homogen** (ein Typ, kein Zellfeld) oder **dicht** (4.096 Bytes im gemeinsamen Pool). Für ungeladene Chunks und den Spielstand gibt es eine **kompakte Form** (`pack_chunk`/`unpack_chunk`: homogen = 1 Byte, sonst Lauflängenpaare). Die Schnittstelle (`get_cell`, `set_cell`, `column_top`, `hash_sha256`, `count_by_type` …) ist unverändert; die Prüfsumme läuft wie bisher über alle Zellen in der Reihenfolge x, y, z und ist bitgleich zu Alpha 1.1. `cells` gibt es nur noch als Verträglichkeitszugang (dichte Kopie). Der Netzbau holt seinen Quader mit `copy_box`, das Speichern vergleicht über `to_dense()`.

Messung `tools/measure_chunk_store.gd -- --gross` (Godot 4.7.2, headless, 2 Kerne). „Dicht“ ist das Feld von Alpha 1.1 mit Zugriff ohne Funktionsaufruf, also eine Untergrenze:

| Gelände | Ablage | Speicher (Pool + Index) | homogene Chunks | kompakte Form | get_cell | set_cell | Oberkante aller Spalten | Quader 16×32×16 | Prüfsumme |
|---|---|---|---|---|---|---|---|---|---|
| Lichtung 64×32×64 | dicht | 128 kB | – | – | 155 ns | – | 3,3 ms | – | 0,4 ms |
| | 8³ | 77 + 2 kB | 39 % | 14 kB | 349 ns | 382 ns | 3,8 ms | 0,55 ms | 6,9 ms |
| | **16³** | 120 + 0 kB | 6 % | 11 kB | 361 ns | 374 ns | 5,0 ms | 0,34 ms | 3,8 ms |
| | 32³ | 128 + 0 kB | 0 % | 10 kB | 373 ns | 372 ns | 4,7 ms | 0,34 ms | 2,4 ms |
| 288×96×288 (144 × 48 m) | dicht | 7.776 kB | – | – | 252 ns | – | 183 ms | – | 23 ms |
| | 8³ | 2.148 + 121 kB | 72 % | 434 kB | 353 ns | 1.008 ns | 116 ms | 0,59 ms | 412 ms |
| | **16³** | 3.660 + 15 kB | 53 % | 374 kB | 381 ns | 682 ns | 120 ms | 0,36 ms | 214 ms |
| | 32³ | 5.184 + 1 kB | 33 % | 351 kB | 417 ns | 601 ns | 110 ms | 0,35 ms | 127 ms |

**Entscheidung (Plan E5):** Speicher-Chunks **16³**. Sie halbieren den Speicher der großen Welt (47 % des dichten Feldes), Zugriffe kosten so viel wie bei 32³, und der Index bleibt klein (8³: 121 kB Index, langsames `set_cell` beim Aufteilen). Die kompakte Form ist bei allen Größen etwa 20-mal kleiner als das dichte Feld und wird für ungeladene Chunks (AP3) und den Spielstand (AP5) benutzt. Die Darstellungs-Chunks bleiben vorerst 16 × 32 × 16 (`world.json`); ihre Größe wird mit dem Streaming (AP3) gemessen. Ein Zellzugriff ist durch den Funktionsaufruf etwa doppelt so teuer wie der Rohzugriff im dichten Feld; die Simulation von „Lichtung“ ist davon nicht messbar langsamer (Vermessung AP1 im Plan).

## 9. Alpha 1.2 – Generator „landschaft_v1“ (AP2, 03.12.2026)
Neuer Generator neben `lichtung_v0` (Plan E1). Die Karte „Lichtung“ und alle alten Spielstände benutzen weiter `lichtung_v0` und bleiben bitgleich (Prüfsummen E3 unverändert). Code: `scripts/world/landscape_generator.gd` (`LandscapeGenerator`), Aufruf über `WorldGenerator.generate`, wenn die Vorlage `"generator": "landschaft_v1"` nennt.

**Pipeline** (je Spalte rein aus Startwert, Generatorversion, Parametern und Spaltenkoordinate; je Speicher-Chunk 16 × 16 Spalten):
1. **Höhe** in Metern: weite Wellen (Simplex, Wellenlänge ≈ 70 m) + **Höhenzüge** (gratförmiges Rauschen, nur wo eine zweite, sehr weite Rauschmaske es zulässt) + Feinrelief − **Täler** entlang der Nulllinien eines Talrauschens.
2. **Gewässer:** Spalten unter dem Wasserspiegel (`water_level_m`) sind **Seen** (Wassersäule bis zum Spiegel); in der Mitte der Täler liegen **Bäche** (Rinne 0,75 m tief, mit Wasser gefüllt), nur wo das Ufer mindestens 0,5 m über dem Seespiegel liegt.
3. **Biome** aus den importierten Excel-Definitionen (Blatt „10_Biome_Gelände“: Wald, Wiese, Berg, Seeufer, Pilzwald): Bewertung je Biom aus Feuchte (Rauschen, am Wasser höher) gegen „Feuchtigkeit“, Höhe über dem Seespiegel gegen „Höhe_min/max“ (Excel-Einheit × 0,3 m, Annahme E6) und dem Anteil in der Vorlage. Seegrund ist Seeufer. Bodenmaterial nach „Boden_Material“: Erde_Gras/Gras → Gras, Stein → Stein, Schlamm und Pilz_Boden → Erde (wie bisher; eigene Palettentypen nur mit Entscheidung).
4. **Startvegetation** je Chunk aus einem eigenen Zufallsstrom (Startwert, Generatorversion, Region, Chunk): vorhandene Pflanzenarten (Gras, Farn, Busch, rote und braune Pilze) mit Dichte und Mischung je Biom (Pilzwald überwiegend Pilze, Berg spärlich).
5. **Startgebiet** (Weltarchitektur §13): vor der Erzeugung einmal auf einem groben Raster gesucht – Biom der Vorlage (`start_area.biome`), möglichst eben, über dem Wasser, nicht am Rand, bei `near_water` nahe einem See, ohne See im Radius. Dort wird eingeebnet, Bäche werden ferngehalten, der Lebensbaum steht in der Mitte auf dem Wurzelbeet.

**Reihenfolge egal (A8):** Zeilenweise, rückwärts oder zufällig erzeugt ergibt dieselben Zellen, Höhen, Biome, Wassermengen und Pflanzen; ein einzelner Chunk allein erzeugt gleicht dem Chunk der ganzen Karte (`TestWorldLarge._t05`). Damit kann das Streaming (AP3) Chunks in beliebiger Reihenfolge und in Hilfsthreads erzeugen.

**Zellgröße:** Alle Längen sind Meter. Dieselbe Vorlage mit 0,25-m-Zellen ergibt dieselbe Landschaft feiner aufgelöst (Höhe Ø ≤ 0,35 m Abweichung, ≥ 85 % gleiche Biome; Test `_t05`) – Grundlage für den Blockgrößenvergleich (AP11).

**Generatorversion:** Vorlagen und Regionen tragen Generator und Version (`MapTemplate.GENERATOR_VERSIONS`). Eine Vorlage mit nicht vorhandener Version wird abgewiesen; eine gespeicherte Region, deren Generator oder Version nicht zur Vorlage passt, wird beim Laden abgewiesen („world_mismatch“) statt mit einem anderen Generator neu erzeugt (Weltarchitektur §15).

**Probe** (`tools/probe_landscape.gd`, Vorlage im Speicher 96 × 24 × 96 m, Zellen 0,5 m, Startwert 12345, Godot 4.7.2, 2 Kerne): Erzeugung 0,69 s für 192 × 48 × 192 Zellen; Biome Wald 37 %, Wiese 19 %, Berg 15 %, Pilzwald 15 %, Seeufer 15 % (Vorlage 35/30/10/15/10); 177 Pflanzen; 2.152 Seespalten und 604 Bachspalten; Startgebiet 6 m vom See. Übersicht (Biomfarben, Wasser blau, Startgebiet rot): `docs/bilder/landschaft_v1_probe.png`. Hochrechnung Standardkarte 144 × 48 × 144 m: etwa 4–5 s am Stück – deshalb Erzeugung je Chunk im Hintergrund (AP3).

## 10. Alpha 1.2 – Streaming der Chunk-Spalten (AP3a, 03.12.2026)
Code: `scripts/world/chunk_streamer.gd` (`ChunkStreamer`), `scripts/world/voxel_data.gd` (Zustand UNLOADED, Säulenprofil, Zurücklegen). Entscheidung: Plan E7.

- **Einheit:** die Chunk-Spalte – alle Speicher-Chunks (16³) einer x/z-Position, also 16 × 16 Zellen über die ganze Höhe. Der Generator `landschaft_v1` erzeugt ohnehin spaltenweise.
- **Entladen ist nie Luft (M1d):** Jede Spalte hat ein **Säulenprofil** (erste Luftzelle, Oberflächentyp, Bodentiefe). Eine entladene Zelle ergibt sich daraus mit demselben Schichtaufbau wie im Generator (Grundgestein – Stein – Erde – Oberfläche). Für unveränderte Spalten ist das **zellgenau**: Eine ganz entladene Karte hat dieselbe Prüfsumme wie die vollständig erzeugte. Lesen (Wesen, Navigation, Wasser, Netze, Prüfsumme, Spielstand) braucht deshalb kein Laden. Nur Schreiben verlangt eine geladene Spalte (`VoxelWorld.set_voxel` lädt sie vorher).
- **Änderungen gehen nicht verloren (A3, A9):** `VoxelData` markiert je Chunk, ob er seit der Erzeugung bzw. dem Laden geändert wurde. Beim Entladen werden geänderte Chunks kompakt zurückgelegt (Lauflängen) und das Profil der Spalte aus den tatsächlichen Zellen bestimmt (Höhe, Oberfläche). Beim Laden schreibt der Generator die Spalte neu, dann werden die zurückgelegten Chunks darübergelegt. Vor dem Speichern werden zurückgelegte Änderungen geladen.
- **Interessenpunkte (M1c):** Kamera (Laderadius 48 m, Vorladen durch einen zweiten Punkt 24 m in Blickrichtung, Spalten vor der Kamera mit besserer Priorität) und lebende Wesen (Radius 12 m). Entladen erst, wenn eine Spalte von allen Punkten weiter als der Entladeradius (64 m, Wesen 28 m) entfernt ist. Budget: 4 Ladevorgänge und 8 Entladevorgänge je Aufruf, nah zuerst. Werte in `ChunkStreamer.DEFAULTS`, je Vorlage über `streaming` überschreibbar.
- **Wer ruft:** `VoxelWorld._process` (Spielszene: Kamera + Wesen, Laden und Entladen je Bild), `LifeSimulation.step` → `VoxelWorld.stream_sim_tick` (jede Sekunde Simulationszeit: nur Laden um die Wesen; gilt auch ohne Szenenbaum, z. B. in Tests).
- **Nicht gestreamt:** „Lichtung“ (`lichtung_v0`) bleibt vollständig geladen; Verhalten und Prüfsummen wie Alpha 1.1.
- **Messung** (Godot 4.7.2, headless, 2 Kerne; Notizen der Tests `_t08`/`_t09`): Laden einer Spalte 16 × 16 × 48 Zellen Ø ≈ 5 ms, höchstens ≈ 6 ms (Generator + Zurücklegen). Neues Spiel 96 × 24 × 96 m: 89 von 144 Spalten geladen (Startgebiet 48 m + Wesen), 90 Ladevorgänge zusammen ≈ 0,38 s.
- **Noch offen (AP3b):** Darstellungs-Chunks werden noch alle angelegt und sofort gebaut; Generator und Netze laufen noch im Hauptthread. → Darstellung und Netze: erledigt in AP3b (Abschnitt 11); Generator im Hintergrund: AP3c.

## 11. Alpha 1.2 – Streaming der Darstellung (AP3b, 04.12.2026)
Code: `scripts/world/voxel_world.gd` (`update_render_set`, `render_tick`, `finish_render`, `render_summary`), `scripts/world/voxel_chunk.gd` (`make_job`, `run_job`, `apply_job_result`), `scripts/rendering/voxel_mesher.gd` (`build_arrays`, `finish`), `scripts/world/voxel_data.gd` (`box_is_air`). Entscheidung: Plan E8.

- **Nur im Sichtbereich:** Gestreamte Welten (`landschaft_v1`) legen Darstellungs-Chunks (Netz + Kollision) nur bis 48 m um die Kamera an und geben sie jenseits von 64 m wieder frei (Hysterese). Ohne Kamera (Simulationspfad) bleiben die Chunks um das Startgebiet. Neue Spiele bauen den Sichtbereich um das Startgebiet sofort und vollständig (erstes Bild). „Lichtung“ legt wie bisher alle 16 Chunks an.
- **Netze im Hintergrund (M6a):** Für jeden veränderten Chunk nimmt der Hauptthread einen **Schnappschuss** der Zellen mit einer Randzelle je Seite (Chunk-Nachbarn) und übergibt ihn mit Farben, Festigkeit und Kollisionsangaben an den `WorkerThreadPool`. Der Auftrag (`VoxelMesher.build_arrays`) liest weder `VoxelData` noch die Palette und erzeugt nur Felder; sein Ergebnis ist **gleich** dem Netzbau im Hauptthread (Test `_t10`, auch über ungeladenen Spalten mit Säulenprofil).
- **Übergabe mit Budget (M6b):** Netz (`ArrayMesh`) und Kollisionsform entstehen im Hauptthread, höchstens 2 je Bild (`max_commits_per_frame`), höchstens 4 Aufträge gleichzeitig (`max_jobs_in_flight`); Reihenfolge nach Abstand, vor der Kamera halbiert. Wird ein Chunk freigegeben, während sein Auftrag läuft, wird das Ergebnis verworfen. Ändert sich ein Chunk während seines Auftrags, wird er danach erneut gebaut. Werte in `ChunkStreamer.DEFAULTS` (`render_radius_m`, `render_release_m`, `max_jobs_in_flight`, `max_commits_per_frame`, `threaded`), je Vorlage über `streaming` überschreibbar; `threaded = false` rechnet dieselben Aufträge im Hauptthread (Rückfall).
- **Leere Bereiche:** `VoxelData.box_is_air` erkennt ohne Kopie, dass ein Quader nur Luft enthält (homogene Luft-Chunks; entladene Spalten über das Profil). Solche Darstellungs-Chunks bekommen sofort ein leeres Netz. Auf der 96-m-Probe waren das 93 von 201 gebauten Chunks.
- **Messung** (`tools/measure_render_chunks.gd`, Landschaft 144 × 48 × 144 m = 288 × 96 × 288 Zellen, Sichtbereich 48 m um das Startgebiet, Godot 4.7.2, headless, **2 Kerne**, 04.12.2026; ohne Überspringen leerer Chunks):

| Chunkmaß | Chunks gesamt | im Sichtbereich | davon leer | Schnappschuss Ø / max ms (Hauptthread) | Auftrag Ø / max ms (Hintergrund) | Übergabe Ø / max ms (Hauptthread) | Flächen Ø |
|---|---|---|---|---|---|---|---|
| 16 × 16 × 16 | 1.944 | 594 | 453 | 0,49 / 1,40 | 1,03 / 6,25 | 0,10 / 0,88 | 68 |
| **16 × 32 × 16** | 972 | 297 | 198 | 0,90 / 1,80 | 2,11 / 11,79 | 0,21 / 1,25 | 137 |
| 32 × 16 × 32 | 486 | 180 | 129 | 1,21 / 1,95 | 4,29 / 25,86 | 0,49 / 3,93 | 272 |
| 32 × 32 × 32 | 243 | 90 | 60 | 2,23 / 2,51 | 8,27 / 34,36 | 0,96 / 4,43 | 544 |

  Ergebnis: Je Bild kostet die Darstellung im Hauptthread bei 16 × 32 × 16 höchstens etwa 4 Schnappschüsse + 2 Übergaben ≈ 4–6 ms im ungünstigsten Fall, meist unter 1 ms (Testlauf: Ø 0,6 ms je `render_tick`). 32er-Chunks verlängern die Übergabe auf bis 4,4 ms und lassen neue Bereiche später erscheinen. Den ganzen Sichtbereich baut die Arbeitsumgebung in ≈ 0,7 s; mit 2 Kernen bringt der Pool hier kaum Wanduhrzeit (der Hauptthread wartet in der Messung), sein Zweck ist, den Hauptthread frei zu halten. **Bildzeiten auf einer Grafikkarte sind nicht gemessen** (Test beim Nutzer, AP11).
- **Noch offen (AP3c):** Laden der Spalten (Generator) läuft noch im Hauptthread (Ø ≈ 5 ms je Spalte, Budget 4 je Bild). → erledigt in AP3c (Abschnitt 12).

## 12. Alpha 1.2 – Erzeugung der Spalten im Hintergrund (AP3c, 04.12.2026)
Code: `scripts/world/landscape_generator.gd` (`column_cells`, `column_layers`, `job_plan`), `scripts/world/voxel_data.gd` (`install_column`), `scripts/world/chunk_streamer.gd` (`update_async`, `wait_gen_jobs`, `finish_async`), `scripts/world/voxel_world.gd` (`_process`). Entscheidung: Plan E9.

- **Auftrag ohne Weltzugriff (M6a):** Ein Auftrag erzeugt die Speicher-Chunks einer Chunk-Spalte als reine Felder – je Chunk ein Typ (homogen) oder 4.096 Bytes in Pool-Reihenfolge. Er bekommt einen **eigenen Plan** (`job_plan`: neue `FastNoiseLite`-Objekte mit denselben Einstellungen, tiefe Kopien von Biomtabelle, Werten und Startgebiet) und liest weder `VoxelData` noch die Palette. Schichtaufbau und Oberfläche kommen aus derselben Funktion wie beim Laden im Hauptthread (`column_layers`); das Ergebnis ist zellgleich (Test `_t11`: jede Spalte in zufälliger Reihenfolge, gleiche Prüfsumme, gleich viele homogene und dichte Chunks).
- **Übergabe mit Budget (M6b):** `ChunkStreamer.update_async` sammelt fertige Aufträge ein, übergibt höchstens `max_loads_per_update` (4) je Bild nach Priorität (nah, vor der Kamera bevorzugt) und vergibt danach neue Aufträge, höchstens `max_gen_jobs_in_flight` (4) gleichzeitig. Die Übergabe (`VoxelData.install_column`) hängt dichte Chunks als Ganzes an den Pool und legt zurückgelegte Änderungen darüber (A3). Ist eine Spalte inzwischen geladen (z. B. sofort vor einer Änderung) oder nicht mehr gewünscht, wird das Ergebnis verworfen. Freie Pool-Abschnitte werden nicht Zelle für Zelle wiederverwendet; sind es mehr als die Hälfte des Pools, packt `compact()` ihn neu (Test: 24 Wechsel im Kreis, Pool höchstens 42 % des dichten Felds).
- **Nur in der Spielszene:** Der Simulationspfad (Wesen laden jede Sekunde ihre Umgebung), Tests und Prüfsummen laden weiterhin synchron und damit reproduzierbar; `gen_threaded = false` rechnet dieselben Aufträge im Hauptthread (Rückfall).
- **Messung** (Test `_t11`, Landschaft 48 × 24 × 48 m, Spalte 16 × 16 × 48 Zellen, Godot 4.7.2 headless, 2 Kerne, 04.12.2026): synchrones Laden im Hauptthread Ø 4,7 ms je Spalte; im Hintergrund Auftrag Ø 2,7 ms (max 2,9 ms, schneller, weil er Felder statt einzelner `set_cell`-Aufrufe schreibt), **Übergabe im Hauptthread Ø 0,02 ms (max 0,1 ms)**. Spielwelt 96 × 24 × 96 m, Kamera in die ferne Ecke: 9 Spalten im Hintergrund erzeugt, Übergabe zusammen 0,24 ms, 50 Wesen leben weiter. Die Standardkarte (Spalten mit 96 Zellen Höhe) wird mit AP4/AP11 gemessen.


## 13. Alpha 1.2 – Kartenvorlagen und Standardkarte (AP4, 04.12.2026)
Dateien: `data/maps/weite_landschaft.json`, `waldtal.json`, `seenland.json`, `huegelland.json`, `tal_256.json`, `experimentell_512.json`; Code `scripts/world/map_preview.gd` (`MapPreview`: Kennzahlen und Vorschau), Neues-Spiel-Dialog `scripts/ui/main_menu.gd`; Messwerkzeug `tools/probe_maps.gd`. Entscheidungen: Plan E10, E11.

- **„20-mal größer“ als Fläche (Weltarchitektur §3, A1):** Lichtung 32 × 32 m = 1.024 m². Seiten × √20 = 143,1 m, aufgerundet auf ganze Speicher-Chunks (16 Zellen = 8 m): **144 × 144 m = 20.736 m² = 20,25-fache Fläche**. Höhe getrennt festgelegt: **48 m** (96 Zellen) – Grundhöhe 17,5 m, Seespiegel 15,5 m, darüber Höhenzüge bis etwa 30 m, darunter Gestein für Gruben und Untergrund (1.4). Startpopulation 50.
- **Blockgröße und physische Größe (A2):** Alle Vorlagen: Zellen × 0,5 m = Größe in m auf allen Achsen, alle Seiten auf Chunkgrenzen. Die erzeugte Standardwelt hat 288 × 96 × 288 Zellen = 7,96 Mio. Zellen in 1.944 Speicher-Chunks (324 Chunk-Spalten).
- **Vorlagen zur Wahl (M10a, E4):** gleiche Größe, eigene Startwerte, Biomanteile und Generatorwerte. Anteile in der Vorschau (Startwert der Vorlage): Weite Landschaft Wiese 31 %, Wald 28 %, Berg 18 %, Pilzwald 12 %, Seeufer 7 %, Wasser 5 %; **Waldtal** Wald 36 %, Wiese 19 %, Wasser 15 % (tiefes, breites Tal mit Bach und See); **Seenland** Wiese 38 %, Seeufer 27 %, Wasser 17 %; **Hügelland** Wald 32 %, Berg 31 % (hohe Höhenzüge, wenig Wasser). Der Test `_t12` verlangt: Waldtal hat den meisten Wald, Seenland das meiste Wasser und Ufer, Hügelland den meisten Berg.
- **Vorschau im Dialog:** `MapPreview.render` rechnet nur Spaltenwerte (`LandscapeGenerator.column` auf einem Raster von höchstens 96 × 96 Punkten, ohne Zellen und ohne Palette) – dieselben Werte wie die Welt, das Startgebiet in der Vorschau ist die Spalte des Lebensbaums. Dauer headless: Lichtung 52 ms (ganze kleine Karte erzeugt), 144-m-Karten ≈ 0,12 s, Tal 256 m 0,21 s, 512 m 0,7 s. Ein anderer Startwert im Dialog erneuert die Vorschau.
- **Erste Messung neues Spiel** (`tools/probe_maps.gd -- --spiel --secs=5|10`, Godot 4.7.2 headless, 2 Kerne, 04.12.2026):

| Vorlage | neues Spiel | davon (Standardkarte) | Speicher-Pool / dicht | Takt mit 50 Wesen |
|---|---|---|---|---|
| Weite Landschaft 144 m | 8,0 s | Erzeugung (Profil aller 82.944 Spalten + Laden um den Start) 4,3 s, Pflanzen und Objekte 1,8 s, dichte Kopie + Prüfsumme des Grundgeländes 1,8 s, Navigation 0,07 s | 1,23 MB / 7,96 MB (15 %) | Ø 3,75 ms (10 s) |
| Waldtal | 8,5 s | | 1,31 MB / 7,96 MB | Ø 3,94 ms (5 s) |
| Seenland | 7,6 s | | 1,29 MB / 7,96 MB | Ø 3,25 ms (5 s) |
| Hügelland | 8,6 s | | 1,54 MB / 7,96 MB | Ø 3,81 ms (5 s) |
| Tal 256 m | 21,4 s | | 1,40 MB / 25,2 MB | Ø 7,56 ms (5 s) |

  Die Ladezeit ist für AP4 tragbar, aber der größte Posten für größere Karten: Das Profil aller Spalten wird in GDScript gerechnet, und `LifeSimulation.base_cells` ist noch eine dichte Kopie (AP5: Vergleich je Chunk gegen die Generatorausgabe). Der höhere Takt auf „Tal 256 m“ ist noch nicht aufgeschlüsselt (AP6 Navigation, AP11 Messszene). Die Vorlage „experimentell 512 m“ ist nicht gelistet; das neue Spiel darauf wurde in AP4 nicht gemessen (AP11).

## 14. Alpha 1.2 – Spielstand nur aus geänderten Chunks (AP5, 04.12.2026)
- **Speichern:** Für gestreamte Welten vergleicht `RegionStore.deltas_streamed` nur die seit der Erzeugung geänderten Speicher-Chunks (geladen oder zurückgelegt, `VoxelData.changed_chunk_indices`) mit der Generatorausgabe ihrer Spalte (`LandscapeGenerator.column_cells`). Es gibt keine dichte Kopie der Welt mehr (`LifeSimulation.base_cells` leer) und das Speichern lädt nichts nach. Das Grundgelände wird über die Prüfsumme des Säulenprofils kontrolliert (zellgenau, E7), das Ergebnis über die Prüfsumme der abweichenden Chunks (Plan E12).
- **Laden:** nur die Spalten mit Änderungen werden geladen und die Zellen gesetzt (`apply_deltas_streamed`, erst prüfen, dann schreiben).
- **Messung** (`TestWorldLarge._t13`, Standardkarte 288 × 96 × 288 Zellen, 14 geänderte Zellen in 7 Darstellungs-Chunks, 2 davon entladen, headless, 2 Kerne, Godot 4.7.2): neues Spiel 6,0 s (AP4: ≈ 8 s), Speichern 0,10 s, Laden 6,2 s (fast nur Neuerzeugung), Datei 1.341 kB – davon ≈ 0,86 MB das Wasser aller 82.944 Spalten als float64 (`water_b64`, AP7).
- **Folgerung:** Der Spielstand wächst mit den Änderungen, nicht mit der Kartengröße – bis auf das Wasser (AP7). Die Ladezeit bestimmt das Profil aller Spalten (≈ 4,3 s, AP11).

## 15. Alpha 1.2 – Hierarchische Navigation (AP6, 04.12.2026)
**Verfahren** (`NavigationService`, `NavClusters`, HPA*): Die Karte wird in Cluster zu 16 × 16 Spalten geteilt (eine Spalte von Speicher-Chunks). Jeder zusammenhängende Abschnitt einer Clustergrenze, über den ein Schritt möglich ist, wird zum Portal (Mitte; ab 7 Spalten Länge beide Enden), mit gerichteten Kanten nach Stufenhöhe (hinauf 1, hinab 2 Zellen). Innenkanten zwischen den Portalen eines Clusters kommen aus lokalen Dijkstra-Suchen (gleiche Schritt-, Ecken- und Kostenregeln wie die feine Suche). Grenzen und Innenkanten entstehen **bei Bedarf** und bleiben je Cluster zwischengespeichert; eine Geländeänderung verwirft nur die vier Grenzen des Clusters und die Innenkanten von höchstens fünf Clustern. Ein Weg wird abstrakt gesucht (Start und Ziel über lokale Suchen angebunden) und dann Abschnitt für Abschnitt mit lokaler A*-Suche zum Spaltenweg verfeinert. Kurze Wege (≤ 24 Spalten = 12 m) sucht weiter die feine Suche mit Knotenlimit 2.500; scheitert sie am Limit, übernimmt die hierarchische.
**Wegkosten:** Grundschritt 1 bzw. √2 + 0,5 je Stufe + 4 je m Wassertiefe der Zielspalte (nur große Karten; „Lichtung“ unverändert ohne Wasserkosten, E3).
**Körpergrößenklassen (vorbereitet, WA §12):** klein (1 Spalte, Kopffreiheit 1 Zelle, Wasser ≤ 0,1 m), mittel (= Wesen heute: 1 Spalte, 2 Zellen, Stufen und Wasser aus `locomotion`), groß (2 × 2 Spalten, 4 Zellen, Fußabdruck höchstens eine Stufe uneben, Wasser ≤ 0,5 m). Je Klasse ein eigener Zwischenspeicher.

**Messung** (`tools/measure_navigation.gd -- --pairs=6`, Standardkarte „Weite Landschaft“, Startwert 777, 288 × 288 Spalten, Godot 4.7.2 headless, 2 Kerne):

| Weg (Spalten) | Luftlinie | fein, Limit 2.500 | hierarchisch kalt | warm | Schritte | Kosten / Optimum |
|---|---|---|---|---|---|---|
| (122,154) → (216,9) | 86 m | Abbruch am Limit, 54 ms | 356 ms | 16 ms | 154 | 1,033 |
| (187,33) → (132,234) | 104 m | Abbruch, 55 ms | 486 ms | 19 ms | 204 | 1,038 |
| (77,204) → (0,4) | 107 m | Abbruch, 53 ms | 598 ms | 23 ms | 223 | 1,059 |
| (174,73) → (21,220) | 106 m | Abbruch, 55 ms | 441 ms | 21 ms | 179 | 1,030 |
| (175,71) → (232,286) | 111 m | Abbruch, 55 ms | 894 ms | 25 ms | 235 | 1,042 |
| (13,242) → (236,13) | 160 m | Abbruch, 55 ms | 793 ms | 29 ms | 268 | 1,043 |

Mittel: kalt 595 ms (alle Cluster entlang des Wegs werden erst gebaut), warm 22 ms. Die feine Suche ohne Limit (Optimum) braucht 209–661 ms und 5.400–17.900 Knoten. Alle Wege sind Schritt für Schritt gültig (`check_path`), höchstens 6 % länger als das Optimum. Vor AP6 fand **kein** Wesen einen Weg über mehr als etwa 25 m (Knotenlimit).
**Grenzen:** Der erste weite Weg durch unbekannte Cluster kostet einige 100 ms im Takt (Kandidat für AP9/AP11: Cluster im Hintergrund oder über mehrere Takte bauen). Diagonale Schritte über Clusterecken sind keine Portale (Wege dadurch etwas länger). Wasser meldet Änderungen noch nicht (`on_water_changed` für AP7); veraltete Zwischenspeicher werden bei der Verfeinerung erkannt und einmal neu gesucht. Körpergrößenklassen „klein“ und „groß“ benutzt noch kein Wesen.

## 16. Alpha 1.2 – Wasser als Modul (AP7, 04.12.2026)
- **Simulationspfad:** Das Modul `world.water` (nach `ecology.food`, wie bis 1.1 die Physikphase nach der Lebenssimulation) rechnet das Wasser in festen Schritten von 0,1 s Simulationszeit. Spielszene, Werkzeuge und Tests sehen dasselbe Wasser; Pause hält es an, Zeitraffer beschleunigt es (bis 1.1: Echtzeit, nur in der Spielszene). Die Schrittzahl folgt aus der Simulationszeit – ein geladener Spielstand rechnet bitgleich weiter (Plan E15). Die Weltvorschau (ohne Lebenssimulation) rechnet weiter selbst.
- **Aktive Spalten:** Gerechnet werden nur Paare, an denen eine Spalte beteiligt ist, die im letzten Schritt Wasser getauscht hat oder deren Boden sich geändert hat. Die Buchungsreihenfolge ist dieselbe wie über alle Spalten, das Ergebnis bitgleich (`TestWorldLarge._t15`, 60 Schritte Standardkarte).
- **Navigation:** Spalten, deren Tiefe eine Grenze der Körpergrößenklassen (0,1/0,25/0,5 m) kreuzt, meldet das Modul an `NavigationService.on_water_changed` (betroffene Cluster werden verworfen).

**Messung** (Godot 4.7.2 headless, 2 Kerne, Standardkarte „Weite Landschaft“, Startwert 777, 82.944 Spalten, 5.384 nass):

| Zeitpunkt | nasse Spalten (> 1 mm) | aktive Spalten | bewegt je Schritt | Ø je Schritt (aktive Spalten) |
|---|---|---|---|---|
| 10 s | 5.859 | 4.029 | 3,71 m³ | 3,9 ms |
| 60 s | 6.133 | 5.804 | 1,07 m³ | 6,2 ms |
| 120 s | 6.285 | 6.145 | 0,57 m³ | 6,9 ms |
| 300 s | 6.342 | 6.735 | 0,23 m³ | 7,7 ms |

Rechnung über alle Spalten: Ø 40,2 ms je Schritt (`_t15`: aktive Spalten Ø 3,4 ms in den ersten 6 s). Je 0,1 s Simulationszeit ein Schritt → auf der Standardkarte ≈ 0,6–1,3 ms je Simulationsbild (60 Hz). Lichtung: der See ist von Anfang an in Ruhe, nach dem ersten Schritt ist keine Spalte mehr aktiv (0,01 ms).
**Beobachtung:** Die Bäche aus `landschaft_v1` laufen nicht leer, sondern gleichen ihren Spiegel in der Rinne aus und füllen Senken (nasse Spalten +18 % nach 5 min); die Gesamtmenge bleibt erhalten (rel. < 1e-12). Feine Ausgleichsflüsse halten ≈ 6.000–6.700 Spalten aktiv.
**Grenzen:** keine Quellen, kein Regen, keine Verdunstung (Klima, 1.3) – Bäche fließen nicht dauerhaft. Wasser im Spielstand für alle Spalten (≈ 0,86 MB auf der Standardkarte); eine dünn besetzte Form wäre eine Änderung des Regionsabschnitts mit Migration (offen). Kandidaten für weniger aktive Spalten: Zone C seltener rechnen (AP9) oder Ruheschwelle (Modelländerung).


## 17. Alpha 1.2 – Erkundungswissen und Startgebiet (AP8, 04.12.2026)
- **Modul `mind.exploration`** (`ExplorationModule`, Plan E16): je Wesen ein Raster aus Gebieten zu 8 m (ein Navigationscluster) mit Zustand unbekannt / mitgeteilt / gesehen und eine Liste von Orten (Nahrung, Wasser, Lebensbaum, mitgeteilte Erlebnisse, höchstens 48). Abgetastet wird einmal je Sekunde geometrisch (Wahrnehmungskreis), ohne Zufall und ohne Sichtstrahlen. Speicher je Wesen: 1 Byte je Gebiet (Standardkarte 18 × 18 = 324 Byte, „experimentell 512 m“ 64 × 64 = 4 kB) plus Orte; eigener optionaler Abschnitt im Spielstand.
- **Mitgeteilt** wird nur, was die vorhandenen Gespräche ohnehin sagen (Hörensagen über Nahrungsquellen und Erlebnisse mit Ort). Ein mitgeteiltes Gebiet wird nie „gesehen“, bis das Wesen selbst dort war.
- **Planung nur über Bekanntes** (nur große bzw. gestreamte Karten, wenn die Navigation hierarchisch sucht): Ziel bekannt oder am Rand des Bekannten, Weg quert höchstens 2 unbekannte Gebiete. Erkunden geht mit Wahrscheinlichkeit 0,3 + 0,5 × Neugier an den Rand des Bekannten, Nahrungssuche zuerst zu einem erinnerten Nahrungsort (der Ort bleibt über das kurze Nahrungsgedächtnis von 120 s hinaus, bis das Wesen vor Ort sieht, dass dort nichts mehr ist).
- **Startgebiet:** Auf großen Karten nimmt `PopulationSpawner` nur Plätze mit Weg zum Lebensbaum; die Startgruppe hängt damit zusammen (Weltarchitektur §13).
- **Messung** (`TestWorldLarge._t16`, Landschaft 96 × 24 × 96 m, 50 Wesen): nach 3 s kennt kein Wesen mehr als 13 von 144 Gebieten; nach 23 s sind im Mittel 15,2 Gebiete gesehen, 36 Gänge an den Rand, 2 Ziele und 2 Wege wegen Unbekanntem abgewiesen. Karte „Lichtung“: Wissen wird nur aufgezeichnet, Prüfsummen E3 unverändert.

## 18. Alpha 1.2 – Simulationszonen A/B/C (AP9, 04.12.2026)
- **Modul `sim.zones`** (`ZonesModule`, Plan E17), läuft direkt nach `core`: Zone je Wesen nach waagerechtem Abstand zum Fokus (Kamera der Spielszene, sonst ausdrückliche Messpunkte `set_focus`): **A** bis 48 m, **B** bis 96 m, **C** darüber; Absteigen erst 4 m jenseits der Grenze. Kritische Vorgänge (laufende Arbeitskette; `raise_area` für spätere Vorgänge) heben auf A. Parameter `life.json` → `zones`.
- **Was seltener läuft:** nur Akteur-Module mit `tick_hz` > 0 für die Zone – Wahrnehmung, Technik-Wahrnehmung, Siedlung, Entscheidung (B 4 Hz, C 1 Hz, Raster je Wesen mit Phase aus der ID, damit nicht alle im selben Bild nachdenken). Sie bekommen die aufgelaufene Zeit. **Körper und Stoffwechsel, Handlungen, Bewegung und Wasser laufen in jeder Zone jedes Bild** mit denselben Formeln: gleiche Zeit-, Stoff- und Energiebilanz, nichts verschwindet außerhalb der Kamera (A12). Aufstieg holt im selben Bild nach.
- **Wann Zonen wirken:** nur auf gestreamten Karten und nur mit Fokus. Ohne Fokus (Simulationspfad, Tests, Werkzeuge, 10-Minuten-Lauf) und auf der Lichtung ist alles A – Prüfsummen „Lichtung“ unverändert (E3). Die Zone hängt von der Kamera ab und ist deshalb in der Spielszene nicht wiederholbar; derselbe Fokusverlauf ergibt aber denselben Zustand (geprüft).
- **Spielstand:** eigener optionaler Abschnitt (Zone, aufgelaufene Zeit, nächster Takt je Wesen, Anhebungen); kein neues Format.
- **Prüfungen** (`TestWorldLarge._t17`, Landschaft 96 m, 50 Wesen): in Zone C 240 Körper-Aufrufe in 4 s und 4 Geist-Aufrufe (1 Hz); übergebene + aufgelaufene Zeit des Geistes = Simulationszeit je Wesen (±1e-6 s); alle Wesen, Nahrungsquellen und Gegenstände vorhanden, Prüfung (Nahrungs- und Energiebilanz) ohne Befund; Wesen in C bewegen sich weiter (27 von 50 in 4 s); Anhebung und Arbeitskette → A; Hysterese; Übergänge A → B → C → A in zwei Welten gleich.
- **Messung** (`tools/measure_zones.gd`, Standardkarte, 50 Wesen, je 10 s, 2 Kerne): Geist-Module Ø 0,71 ms je Takt in A → 0,49 ms in B → 0,34 ms in C; Körper unverändert Ø 0,45 ms. Der Takt insgesamt (Ø 5,6–12 ms) wird von **Handlungen und Wegsuche** bestimmt (Ø 1,0–6,5 ms je Phase, einzelne Takte bis 2,3 s beim ersten weiten Weg, wenn Navigationscluster entstehen). Die Zonen sparen heute also wenig: Wahrnehmung und Entscheidung haben ohnehin eigene Intervalle, und die teuren Teile laufen bewusst überall in voller Auflösung (Bilanz). Kandidaten für AP11/AP12: Cluster der Navigation vorbauen bzw. verteilen (Spitzen), Wegsuchen in Zone C seltener; Bestandsmodelle (Biomasse, Herden, Zeitblöcke) ab 1.5/1.9.

## 19. Alpha 1.2 – Oberfläche und Fernsicht (AP10, 04.12.2026)
Entscheidung E18 (`docs/plan_alpha_1_2.md`).
- **Fernsicht (M6c):** `FarTerrain` – Höhenfeld-Kacheln über die ganze Karte. Eine Kachel = eine Darstellungs-Spalte (16 × 16 Zellen = 8 × 8 m), Raster 2 Zellen (1 m); große Karten gröber (höchstens 192 Rasterpunkte und 32 Kacheln je Seite: 512 m → Raster 4 Zellen, Kacheln 32 Zellen). Ecken auf der Oberkante der Spalte (`column_top`, ungeladen aus dem Säulenprofil, also ohne Laden), Farbe = Oberflächentyp, 0,3 m abgesenkt, keine Kollision. Kachel aus, sobald alle Darstellungs-Chunks darunter gebaut sind; jenseits von 192 m aus. Geänderte Kacheln werden mit Budget (4 je Bild) neu gebaut.
- **Messung (headless, 2 Kerne):** Standardkarte 324 Kacheln, Aufbau ≈ 70 ms beim Start; Landschaft 96 m 144 Kacheln ≈ 35–40 ms. Übersichtskarte beim ersten Öffnen: Standardkarte 144 × 144 Bildpunkte ≈ 240 ms (Biome über `LandscapeGenerator.column`), Landschaft 96 m (96 × 96) ≈ 100 ms; danach alle 2 s Höhe und Wasser nachgeführt.
- **Bildschirmfotos** (`tools/capture_large_world.gd`, xvfb, Software-Rendering llvmpipe): nah genaue Voxel, dahinter die Fernsicht bis zum Kartenrand; nach einem Sprung über die Karte lädt die neue Gegend, die alte wird wieder Fernsicht. Bildzeiten mit Software-Rendering (≈ 300–400 ms) sind **nicht** aussagekräftig – Grafikkarte: Test beim Nutzer (AP11, Ü1).
- **Kamera auf gestreamten Welten:** Sichtweite der Kamera = Fernsicht + 60 m (252 m), Zoom bis 120 m, Tiefendunst von 86 bis 212 m. „Lichtung“ unverändert (200 m, Zoom bis 60 m, kein Dunst).
- **Offen für AP11:** Das Wassernetz zeichnet weiter alle Spalten der Karte neu, sobald sich Wasser bewegt (höchstens alle 0,2 s) – messen und ggf. auf den Sichtbereich beschränken.

## 20. Alpha 1.2 – Messszene, Blockgrößenvergleich, Obergrenze (AP11, 04.12.2026)
Entscheidungen E19 (Blockgröße) und E20 (Wassernetz) in `docs/plan_alpha_1_2.md`.

**Messszene „Leistungsprobe“ (M12, W17, A7)** – Startbildschirm → „Leistungsprobe (Messszene)“. Je Profil ein neues Spiel in der echten Spielszene, dann feste Kamerafahrt: Start 15 s (am Lebensbaum), Flug 40 s (Acht über die Karte, lädt und entlädt Chunk-Spalten), Übersicht 12 s (weit herausgezoomt), nach 3 s Aufwärmen; Bildsynchronisation während der Messung aus. Profile: Lichtung, Weite Landschaft 0,50 m, Weite Landschaft 0,25 m (experimentell), Tal 256 m, experimentell 512 m; Messreihen „Standardmessung“ (die ersten vier), „Blockgrößenvergleich“, „Nur Standardkarte“, „Große Messvorlagen“. Bericht `user://benchmark_report.txt`: Hardware (Prozessor, Grafikkarte, Treiber-API), Weltgröße, Sichtweite (genau 48 m, Fernsicht 192 m), je Phase **Grafik** (Bildzeit Ø/Median/95/99 %/längstes, Grafikkarte, Zeichnen auf dem Prozessor, Hauptthread, Zeichenaufrufe, Dreiecke, Videospeicher) und **Simulation** (Takt Ø, Spitze, teuerste Module) getrennt, dazu Darstellungs-Chunks, geladene Chunk-Spalten, Netz- und Kollisionsaufträge (Dauer im Hintergrund, längste Übergabe), Spalten geladen/entladen; am Ende die Vergleichstabelle 0,50/0,25 m. Speichern ist in der Messszene aus.

**Arbeitsumgebung (headless, 2 Kerne, keine Grafikkarte)** – `tools/measure_block_size.gd` (je 30 s Simulation, 50 Wesen, Startwert der Vorlage). Bildzeiten fehlen hier bewusst; Netz und Kollision sind die Kosten im Hauptthread bzw. im Hintergrund ohne Grafikkarte.

| Größe | Weite Landschaft 0,50 m | Weite Landschaft 0,25 m | Faktor | Tal 256 m (0,50 m) | 512 m (0,50 m) |
|---|---|---|---|---|---|
| Zellen | 288 × 96 × 288 = 8,0 Mio. | 576 × 192 × 576 = 63,7 Mio. | 8,0× | 512 × 96 × 512 = 25,2 Mio. | 1024 × 96 × 1024 = 100,7 Mio. |
| neues Spiel | 5,9 s | 28,5 s | 4,9× | 11,6 s | 34,9 s |
| Zellspeicher (Pool + Index + Profil) | 1,7 MB | 6,9 MB | 4,2× | 2,8 MB | 7,6 MB |
| Prozess nach neuem Spiel | +158 MB | +280 MB | 1,8× | +403 MB | +1.416 MB |
| Darstellungs-Chunks im Sichtbereich (48 m) | 336 | 2.940 | 8,8× | 405 | 423 |
| Netz + Kollision Sichtbereich am Stück (Hauptthread) | 1,8 s (Ø 5,3 ms je Chunk) | 14,8 s (Ø 5,0 ms) | 8,4× | 2,2 s | 2,3 s |
| Netzauftrag im Hintergrund Ø / längste Übergabe | 6,8 / 1,4 ms | 8,2 / 1,8 ms | 1,2× | 6,5 / 5,3 ms | 6,5 / 1,2 ms |
| Wasser je Schritt (0,1 s) | 3,6 ms | 11,0 ms | 3,1× | 10,7 ms | 45,9 ms |
| Wassernetz vollständig neu zeichnen | 30 ms | – | – | – | 515 ms |
| Wegsuche ≤ 40 m Ø / längste | 60 / 362 ms | 200 / 1.571 ms | 3,3× | 60 / 256 ms | 51 / 568 ms |
| Takt 50 Wesen Ø / 99 % / längster | 5,9 / 23 / 88 ms | 8,5 / 35 / 40 ms | 1,4× | 15,2 / 54 / 415 ms | 58 / 253 / 286 ms |
| teuerstes Modul | Wasser Ø 1,6 ms | Wasser Ø 4,0 ms | | Wasser Ø 5,8 ms | Wasser Ø 27 ms |
| Wesen > 2 m bewegt (30 s) | 27 | 32 | | 29 | 30 |
| Spielstand | 1,9 MB | 4,6 MB | 2,4× | 3,9 MB | 12,8 MB |

**Blockgröße (M5, W4, E19):** Das Profil 0,25 m funktioniert – gleiche physische Karte, Gelände in Metern gleich (Prüfung `_t19`), 50 Wesen leben und bewegen sich, Bilanz ohne Befund. **Tragfähig ist es hier nicht:** Der Engpass ist die Darstellung – 8,8-mal so viele Darstellungs-Chunks im Sichtbereich, Netzbau in GDScript (Ø 5 ms je Chunk), mit dem Budget von 2 Übergaben je Bild dauert es mindestens 1.470 Bilder, bis der Sichtbereich steht; dazu das neue Spiel (28,5 s), Wasser (3,1×), Wegsuche (3,3×, längste 1,6 s) und der Takt über dem Ziel von 8 ms. **0,50 m bleibt Standard, 0,25 m ist experimentell** (nur Messvariante, nicht im Dialog). Wird 0,25 m gebraucht (Bau in 1.4), sind die Kandidaten: gröbere Darstellungs-Chunks für das feine Profil, Netzbau nativ (GDExtension, erst nach Messung beim Nutzer, Weltarchitektur §5), Wasser und Navigation auf einem gröberen Raster. Bildzeiten misst der Nutzer; danach wird E19 überprüft.

**Obergrenze für 1.17 (M4):** Heute tragfähig ist die **Standardkarte 144 m** (Takt Ø 5,9 ms). **256 m** liegt über dem Ziel (Ø 15 ms), Ursache ist fast nur das Wasser (alle wasserführenden Spalten bleiben durch feine Ausgleichsflüsse aktiv). **512 m** ist ohne Umbau nicht tragfähig: Wasser 27 ms je Takt, neues Spiel 35 s, +1,4 GB (Felder für Wasser und Navigation über alle Spalten). Für Weltkarte und Regionen (1.17) heißt das: Regionen bis etwa 256 m mit Wasser-Ruheschwelle bzw. Wasser in Zone C seltener; größere Flächen nur als mehrere Regionen.

**Wassernetz (E20):** Vorher wurde die ganze Wasseroberfläche alle 0,2 s neu gezeichnet, solange sich irgendwo Wasser bewegte (Standardkarte 30 ms, 512 m 515 ms – sichtbares Ruckeln). Jetzt Kacheln zu 32 × 32 Spalten; neu nur Kacheln mit sichtbar geänderten Spalten (≥ 5 mm). Spielszene „Weite Landschaft“ (headless): in den ersten 25 s Ø 21 Kacheln je Neuzeichnen, von 25 bis 65 s Ø 9 Kacheln, zuletzt 5 ms; die Wassermengen und der Simulationspfad sind unverändert.

## 21. Alpha 1.2 – Ergebnis, gemessene Leistung, offene Grenzen (AP12, 04.12.2026)
**Startbare größere Welt:** Standardkarte „Weite Landschaft“ 144 × 48 × 144 m (288 × 96 × 288 Zellen à 0,50 m, 20.736 m² = 20,25-fache Fläche der Lichtung), dazu „Waldtal“, „Seenland“, „Hügelland“ (gleich groß) und „Tal 256 m“; gestreamt, mit Fernsicht und Übersichtskarte. Die Lichtung ist unverändert (Prüfsummen = Alpha 1.1).

**10-Minuten-Lauf mit 50 Wesen auf der Standardkarte** (`TestWorldLarge._t20`, vollständiger Testlauf, headless, 2 Kerne, kein Fokus = alle Wesen in Zone A, also der ungünstigste Fall): 50 → 50 Wesen, 200 → 200 Nahrungsquellen, jede Minute Bilanzprüfung ohne Befund, keine feststeckenden Handlungen, Wasser 2.118,5 m³ erhalten, Speicher +18,7 MB. **Takt Ø 8,64 ms, 99 % 37,5 ms, längster 2,29 s** (der erste weite Weg baut Navigationscluster); Wasser Ø 4,0 ms je Aufruf. In den vollständigen Lieferläufen (AP12b): 4.7.2 Ø 9,48 ms, 99 % 41,8 ms, längster 2,22 s; 4.5 Ø 9,25 ms, 99 % 39,9 ms, längster 2,31 s (Schwankung der Arbeitsumgebung). Der Richtwert ≤ 8 ms je Bild (Roadmap 8.9) gilt für die GTX 1660 Ti des Nutzers; in der Arbeitsumgebung wird er knapp überschritten – Messung beim Nutzer mit der Messszene.

**Gefundener und behobener Fehler (AP12a):** Einbahn-Fallen in Bachbetten (senkrechte 1-m-Wände, hinab 2 Zellen erlaubt, hinauf 1). Behoben durch Bachböschungen im Generator (E21) und Abstieg ≤ Aufstieg auf großen Karten (E22); Werkzeug `tools/probe_traps.gd`.

**Offene Grenzen (weiter in `docs/plan_alpha_1_2.md` Abschnitt 6):**
- **Wasser** ist der teuerste Dauerposten großer Karten (feine Ausgleichsflüsse halten ≈ 6.000–7.000 Spalten aktiv; 256 m Ø 5,8 ms, 512 m Ø 27 ms je Takt). Kandidaten: Ruheschwelle (Modelländerung mit Vergleich), Wasser in Zone C seltener. Quellen, Regen, Verdunstung kommen mit dem Klima (1.3).
- **Spitzen beim ersten weiten Weg** (Bau der Navigationscluster bis ≈ 2,3 s in einem Takt): Cluster im Hintergrund vorbauen oder die abstrakte Suche über Takte verteilen.
- **Neues Spiel** großer Karten: Profil aller Spalten im Hauptthread (Standard ≈ 6 s, 512 m ≈ 35 s) – Kandidat `WorkerThreadPool`.
- **Speicher 512 m** +1,4 GB (Wasser- und Navigationsfelder über alle Spalten) – mit Regionen (1.17); tragfähige Obergrenze heute 144 m.
- **Spielstand:** Wasser aller Spalten im Spielstand (Standardkarte ≈ 0,86 MB von 1,3–1,9 MB); dünn besetzt erst mit einer Abschnittsänderung samt Migration. Ordner je Region mit 1.17.
- **Blockgröße 0,25 m** experimentell (E19), Entscheidung nach der Messung auf der Grafikkarte.
- **Bildzeiten auf Grafikkarte, Windows-Build unter Windows, Dialog und Übersichtskarte von Hand:** nicht verifiziert – Test beim Nutzer.
- Hügelland: 6 Spalten an Diagonalecken bleiben Einbahn-Stellen (die Diagonalregel prüft die Ecken nur vom Ausgangspunkt) – harmlos, vermerkt.
