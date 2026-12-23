# Gelände und Geologie (ab Alpha 1.4)

Fachdokument zu Bodenmaterialien, Geologie, Abbau, Schüttgut, Stabilität und Wasser im Gelände. Plan, Entscheidungen E1–E10 und Nachweise: `docs/plan_alpha_1_4.md`. Dieses Dokument wächst mit den Arbeitspaketen; was noch nicht gebaut ist, steht nicht hier.

## 1. Bodenmaterialien (AP1)

### 1.1 Blocktypen
Die Welt besteht aus Zellen von 0,5 m Kantenlänge (Entscheidung D12). Jede Zelle trägt eine Blocknummer aus `data/config/voxel_palette.json`. Bestehende Nummern ändern sich nie, weil Spielstände sie speichern; Neues wird hinten angehängt (E2).

| Nr | Schlüssel | Name | Material (`data/materials/`) | seit |
|---|---|---|---|---|
| 1, 2, 7 | `soil`, `grass`, `root_bed` | Erde, Gras, Wurzelbeet | `soil` | 0.2 |
| 3, 8 | `stone`, `bedrock` | Stein (Fels), Grundgestein | `stone` | 0.2 |
| 4, 5, 6 | `wood`, `plant_fiber`, `copper` | Holz, Pflanzenfaser, Kupfer | je eigenes | 0.2 |
| 9 | `sand` | Sand | `sand` | Alpha 1.4 |
| 10 | `gravel` | Kies | `gravel` | Alpha 1.4 |
| 11 | `clay` | Lehm und Ton | `clay` | Alpha 1.4 |
| 12 | `limestone` | Kalkstein und Kreide | `limestone` | Alpha 1.4 |
| 13 | `ore_rock` | Erzgestein | `ore_rock` | Alpha 1.4 |
| 14 | `blackstone` | Schwarzstein | `blackstone` | Alpha 1.4 (D15) |
| 15 | `deepstone` | Tiefstein | `deepstone` | Alpha 1.4 (D15) |

Lehm wird wie Ton behandelt, Kreide wie Kalkstein – je ein Material für zwei verwandte Stoffe. Feuerstein, Ocker, Erz, Gold und Fossilien sind keine Blöcke, sondern Einschlüsse (E3, Abschnitt Geologie).

### 1.2 Kennwerte
Jede Materialdatei trägt neben den Wärmewerten einen Abschnitt `ground`. Für jeden Wert gilt die Regel aller Materialdateien: `reference` oder `derived` nur mit Quelle in derselben Datei, sonst `assumed` (als ungeprüft markiert) oder `game` (Spielwert). Wo eine Quelle einen Bereich nennt, steht der Bereich in der Anmerkung und ein Wert daraus wird verwendet.

| Material | Dichte [kg/m³] | Porenraum | Auflockerung | Reibungswinkel | Böschungswinkel | Bindigkeit [kPa] | Härte (Spielwert) | lose |
|---|---|---|---|---|---|---|---|---|
| Erde | 1.400 (abgeleitet, Annahme Porenraum) | 0,47 (Annahme) | 25 % | 30° | 45° (Spielwert) | 10 (Annahme) | 0,5 | nein |
| Sand | 1.555 | 0,30 | 25 % | 32° | 32° (abgeleitet) | 0 (Annahme) | 0,3 | ja |
| Kies | 1.680 | 0,35 | 25 % | 35° | 35° (abgeleitet) | 0 (Annahme) | 0,6 | ja |
| Lehm und Ton | 1.600 | 0,45 | 30 % | 20° | 60° (Spielwert) | 15 | 1,0 | nein |
| Kalkstein und Kreide | 2.560 | 0,10 | 77,5 % | 32° | – (rutscht nicht) | 10.000 | 3,0 | nein |
| Stein (Fels) | 2.700 (Annahme) | 0,01 | 77,5 % | 45° | – | 10.000 | 6,0 | nein |
| Erzgestein | 2.700 (Annahme, wie Stein) | 0,01 (Annahme) | 60 % | 45° | – | 10.000 | 6,0 | nein |
| Schwarzstein (Modell Basalt) | 2.900 | 0,01 (Annahme) | 77,5 % | 45° (Annahme) | – | 10.000 | 7,0 | nein |
| Tiefstein (Modell Gneis) | 2.690 | 0,01 (Annahme) | 77,5 % | 45° (Annahme) | – | 10.000 | 8,5 | nein |

Quellen (vollständig mit Adresse in den Materialdateien): Engineering ToolBox („Dirt and Mud – Densities“, „Soil and Rock – Bulk Factors“, „Specific Heat of Common Materials“, „Thermal Conductivity of Common Materials“), TU Bergakademie Freiberg („Useful Numbers for Geotechnical Engineers“), Pennsylvania State University („Some Useful Numbers“).

**Was die Werte bedeuten**
- **Dichte:** Masse des gewachsenen Materials je m³, Poren eingeschlossen. Daraus folgt die **Masse einer Zelle**: 0,125 m³ × Dichte – Erde 175 kg, Sand 194 kg, Stein 337,5 kg. 1 m³ Erde ist also nicht 1 m³ Stein.
- **Auflockerung:** Abgebautes Material nimmt mehr Raum ein als gewachsenes: Volumen des Schüttguts = Zellvolumen × (1 + Auflockerung). Die Masse bleibt gleich; die Schüttdichte ist entsprechend kleiner.
- **Böschungswinkel:** der steilste Hang, den das Material hält. Für loses, trockenes Korn (Sand, Kies) entspricht er etwa dem Reibungswinkel. Bindige Böden (Erde, Ton) stehen dank ihres Zusammenhalts steiler – diese beiden Werte sind **Spielwerte**, keine Messwerte. Festes Gestein hat keinen Böschungswinkel: es rutscht nicht, es bricht (Abstützung, `SupportSystem`).
- **Bindigkeit** (Kohäsion) und **Reibungswinkel** beschreiben den Zusammenhalt; sie gehen in die Stabilitätsregeln ein.
- **Härte** ist der vorhandene Spielwert der Bearbeitung (0–10) und bestimmt den Arbeitsaufwand beim Abbau.

**Technik:** `TerrainMaterials` (`scripts/world/terrain_materials.gd`) liest die Kennwerte je Blocktyp aus den Materialdateien – dort steht kein Zahlenwert im Code. `TerrainMaterials.check_ground` prüft den Abschnitt mit denselben Regeln wie die übrigen Materialwerte.

### 1.3 Grenzen
- Feuchte ändert die Kennwerte nicht: nasser Sand ist im Modell so schwer und so standfest wie trockener.
- Die Werte für Erde (Porenraum, Bindigkeit), der Böschungswinkel bindiger Böden und alle Angaben zum Erzgestein außer Auflockerung, Reibungswinkel und Bindigkeit sind Annahmen oder Spielwerte.
- Schlamm und Pilzboden (offener Punkt O12 aus Alpha 1.2) gibt es weiterhin nicht als eigene Bodentypen; sie hängen an Feuchte und Bewuchs und gehören zu Alpha 1.5.

## 2. Geologie im Generator (AP2)

### 2.1 Grundsatz
Die Geologie beschreibt, **was** im Untergrund liegt – den Geländeverlauf (Höhen, Gewässer, Bäche, Biome) ändert sie nicht. Sie folgt allein aus dem Startwert der Welt, der Spaltenkoordinate und den Spaltenwerten des Generators (Höhe, Wasser, Bach, Feuchte). Gleicher Startwert → gleiche Schichten und gleiche Funde.

- **Profil je Karte:** `geology_profile` in der Kartenvorlage wählt ein Profil aus `data/config/geology.json`; unter `geology` darf die Vorlage einzelne Werte überschreiben. Vorhanden: `keins` (Aufbau wie bis Alpha 1.3) und `schichten`.
- **Generator-Version:** Geologie gibt es im Generator `landschaft_v1` ab **Version 2**. Alle Landschaftskarten (Insel, Waldtal, Hügelland, Seenland, Weite Landschaft und die großen Karten) haben Version 2 und das Profil `schichten`. Die Karten der „Lichtung“ (Generator `lichtung_v0`) bleiben ohne Geologie.
- **Alte Spielstände:** Eine Region speichert Generator und Version. Eine Region aus Version 1 wird beim Laden wieder mit Version 1 erzeugt – ohne Geologie, ihr Grundgelände ist genau das gespeicherte. Beim erneuten Speichern bleibt sie Version 1. Eine neue Welt auf derselben Karte hat Geologie.

### 2.2 Geologiewort und Schichtaufbau
Je Spalte berechnet `GeologyModel.column_word` ein **Geologiewort** (eine Ganzzahl). Aus Wort und Säulenprofil (Höhe, Oberfläche des Bioms, Bodentiefe) folgt jede Zelle der Spalte: `GeologyModel.cell_type` ist die einzige Stelle für den Schichtaufbau. Dieselbe Funktion benutzen die Erzeugung im Hauptthread, die Erzeugung im Hintergrund (`column_cells`) und das Säulenprofil entladener Spalten einer gestreamten Welt – die drei Wege liefern Zelle für Zelle dasselbe (geprüft). Wort 0 ergibt den Aufbau bis Alpha 1.3.

Von unten nach oben:
1. **Grundgestein** (Zelle 0, nicht abbaubar).
2. **Tiefstein** (8 m) und darüber **Schwarzstein** (8 m) – die tiefen Schichten (Entscheidung D15). Ihre Oberkanten schwanken von Spalte zu Spalte um bis zu 3 Zellen (1,5 m).
3. **Gestein:** je Gebiet Stein oder Kalkstein (weites Rauschen, Wellenlänge rund 140 m). Im Stein können **Erzbänder** liegen.
4. **Deckschicht** in der Bodentiefe des Bioms: Erde, an sandigen Ufern Sand (dort einige Zellen dicker), im Bachbett Kies. Direkt unter der Oberfläche kann eine **Tonlinse** von 1–3 Zellen liegen.
5. **Oberfläche:** die des Bioms (Gras, Erde, Stein); an sandigen Ufern, am Gewässergrund und im Bachbett Sand; wo blanker Fels ansteht, Kalkstein im Kalkgebiet und Erzgestein über einem Erzband ohne Überdeckung (Aufschluss).

Das Wort belegt 30 Bits: Gestein (2), Deckschicht (2), Oberfläche (3), zusätzliche Dicke der Deckschicht (4), Tiefe und Dicke der Tonlinse (3 + 3), Tiefe und Dicke des Erzbands (4 + 3), Bachbett (1), Schwankung der Oberkanten von Schwarzstein und Tiefstein (2 + 2), tiefe Schichten vorhanden (1). Für die Erzeugung liefert `GeologyModel.column_runs` die Schichten einer Spalte als Abschnitte (wenige Aufrufe je Spalte statt einer je Zelle); der Typ jedes Abschnitts kommt aus `cell_type`. Es steht je Spalte in `VoxelData.geo` und gehört zum Grundgelände: bei gestreamten Welten geht es in die Prüfsumme des Säulenprofils ein.

### 2.3 Regeln des Profils `schichten`
| Was | Wo | Werte (`geology.json`) |
|---|---|---|
| Kalkstein statt Stein | wo das Gesteinsrauschen über der Schwelle liegt (rund ein Drittel der Fläche) | `limestone.freq`, `limestone.threshold` |
| Sand als Oberfläche und Deckschicht | Gewässergrund und Ufer bis `sand_above_m` über dem Wasserspiegel – an Seen nur dort, wo das Tonrauschen unter `sand_noise_max` liegt (sandige und schlammige Ufer wechseln sich ab) | `shore.*`; Vorgabe 0,5 m |
| Sand über Kies | im Bachbett (zugleich Seifenlagerstätte für Zinnerz und Gold) | – |
| Tonlinse | an Ufern (zwischen `shore_below_m` unter und `shore_above_m` über dem Wasserspiegel) und in feuchten Senken, wo das Tonrauschen über der Schwelle liegt; nie unter blankem Fels | `clay.*` |
| Erzband (Erzgestein) | nur im Stein, nur ab `min_above_water_m` über dem Wasserspiegel, entlang schmaler Adern (Nulllinien eines Rauschens); Tiefe 0–5 Zellen unter der Gesteinsoberkante, Dicke 1–3 Zellen | `ore.*` |

**Tiefere Karten (D15):** Mit dem Profil `schichten` ist jede Karte um `deep.extra_depth_m` = 16 m tiefer als in ihrer Vorlagendatei (64 m statt 48 m). Die Tiefe kommt unten dazu: Kartenhöhe, Grundhöhe und Wasserspiegel steigen um denselben Betrag, die Oberfläche bleibt Spalte für Spalte dieselbe (geprüft: jede Spalte liegt genau 32 Zellen höher, das Wasser ist gleich). Unter dem Gelände liegen damit rund 33 m Untergrund. Schwarzstein (Härte 7) und Tiefstein (Härte 8,5) sind härter als Stein (6): ein Steinwerkzeug bricht sie nur langsam. Eine Region aus Generator-Version 1 behält ihre Größe.

**Insel:** überschreibt `shore` – Sand bis 1,5 m über dem mittleren Wasserspiegel und an jedem Ufer. Der Strand im Bereich von Ebbe und Flut und der Meeresgrund sind damit durchgehend Sand (E10). Das Gezeitengebiet rechnet mit der Bodenhöhe, gleich aus welchem Material.

Gemessen an den Vorlagen mit ihrem Startwert (`tools/observe_geology.gd`, 19.12.2026):

| Karte | Kalkgebiet | Sandoberfläche | Tonlinsen | Erzband | Bachbett |
|---|---|---|---|---|---|
| Insel (192 m) | 40 % der Spalten | 66 % (davon 51 % Meeresgrund) | 11 % | 1,3 % | 1,1 % |
| Waldtal | 36 % | 15 % | 11 % | 2,2 % | 0,7 % |
| Seenland | 35 % | 25 % | 20 % | 1,5 % | 1,1 % |

### 2.4 Funde (Einschlüsse)
Seltene Stoffe sind keine eigenen Blöcke, sondern **Einschlüsse** (E3): ob eine Zelle einen Fund trägt, ist eine reine Funktion aus Startwert, Zellkoordinate und Blocktyp (`GeologyModel.find_at`). Nichts wird je Zelle gespeichert. Der Fund fällt beim Abbau der Zelle an – genau einmal (Abschnitt Abbau).

| Fund | Wirtsmaterial | Häufigkeit je Zelle | Physikmaterial des Stücks | Masse |
|---|---|---|---|---|
| Feuersteinknolle | Kalkstein und Kreide | 6 % | Stein | 0,3–1,2 kg |
| Fossil | Kalkstein und Kreide | 1,2 % | Kalkstein | 0,1–0,8 kg |
| Malachit (Kupfererz) | Erzgestein | 50 % | Erzgestein | 0,2–1,5 kg |
| Gediegenes Kupfer | Erzgestein | 5 % | Kupfer | 0,05–0,4 kg |
| Ocker | Lehm und Ton | 5 % | Ton | 0,1–0,6 kg |
| Zinnerz (Zinnstein) | Sand und Kies eines Bachbetts | 1,2 % | Erzgestein | 0,05–0,3 kg |
| Gediegenes Gold | Sand und Kies eines Bachbetts | 0,3 % | Erzgestein | 5–50 g |

Häufigkeiten und Massen sind Spielwerte. Feuerstein, Erze und Gold haben noch kein eigenes Physikmaterial; das Stück trägt das angegebene Modellmaterial und den Namen des Fundes. Eigene Materialien für Erze kommen mit der Verhüttung (Alpha 1.15). Erdbeben gibt es nicht.

**Streuwert:** `GeologyModel.mix` ist eine eigene Ganzzahlrechnung mit 32-Bit-Masken. Sie hängt nicht von der Godot-Version ab (Festwerte geprüft auf 4.7.2 und 4.5).

### 2.5 Werkzeuge
- `tools/observe_geology.gd -- --map=ID [--version=1]` – zählt Gestein, Deckschichten, Linsen, Erzbänder, Zellen je Blocktyp und Funde einer Karte.
- `tools/geologie_schnitt.gd -- --map=ID --z=ZELLE` – Schnittbild durch den Untergrund als PNG mit Farbtabelle.
- `tools/bild_geologie.py` – setzt Bildschirmfoto und Schnitte zum Bild `docs/bilder/alpha14_geologie.png` zusammen.

### 2.6 Grenzen
- In Schwarzstein und Tiefstein gibt es noch keine Funde.
- Die Grenze zwischen Stein und Kalkstein steht senkrecht (ein Gebiet je Spalte). Schräg einfallende Schichten gibt es nicht.
- Erzbänder und Tonlinsen sind je Spalte ein Band; in die dritte Richtung entstehen sie aus dem Nebeneinander der Spalten.
- Die Kartenvorschau im Hauptmenü zeigt weiter Biome und Gewässer, nicht die Geologie.
- Regionen aus Alpha 1.2 und 1.3 bekommen keine Geologie (siehe 2.1).

## 3. Abbau (AP3)

### 3.1 Handlung „Graben“
Die Handlung `dig` baut **eine** Geländezelle ab – mit der bloßen Hand oder mit dem Werkzeug, das das Wesen hält. Ziel ist die Zelle (`params.cell`). Technik: `DigAction`, `EarthworksSystem` (`ctx.earthworks`), Modul `world.terrain`, Werte in `data/config/terrain.json`.

**Was abgebaut werden darf:** Boden und Gestein (jeder Blocktyp mit Kennwerten, Abschnitt 1), wenn die Zelle freiliegt (mindestens eine Nachbarzelle ist Luft) und in Reichweite ist (1,2 m waagrecht; bis 1,25 m über dem Standort; **höchstens 3 Blöcke unter dem Standplatz** – Entscheidung D16). Wer tiefer graben will, muss erst hinunterkommen: über Stufen von je einem Block (Treppe), später über Leitern (Alpha 1.8) oder einen Fahrstuhl (Alpha 1.18). Abgewiesen wird mit Begründung: Grundgestein („lässt sich nicht aufbrechen“), das Wurzelbeet des Lebensbaums (geschützt), eine Zelle, auf der ein Wesen, eine Pflanze, ein Lager, ein Bauwerk oder ein Ofen steht, und Material, das für das Werkzeug zu hart ist.

**Arbeit je Zelle:** Aufwand = 400 J × Bearbeitungshärte des Materials (Spielwert). Jeder Schlag zählt mit der Schlagenergie des Schwungmodells der Werkzeuge (`ToolUseSystem.swing`) mal Wirkungsgrad:
- Boden (Sand, Erde, Kies, Ton): Wirkungsgrad = Härte des Werkzeugs / Härte des Materials, höchstens 1; ein schmales Stabende (Grabstock) gräbt um die Hälfte besser.
- Festes Gestein: dasselbe Verhältnis im Quadrat, höchstens 1.
- Unter 0,2 ist das Material für dieses Werkzeug zu hart. Ein abgenutzter Arbeitskopf arbeitet schlechter und nutzt sich beim Graben weiter ab.

Gemessen am Standardwesen (11,7 kg; `tools/observe_digging.gd`, 20.12.2026):

| Material | Masse je Zelle | Schüttvolumen | Arbeit | Hand (0,87 J je Schlag) | Holzstab (5,4 J) | Stein (5,4 J) |
|---|---|---|---|---|---|---|
| Sand | 194 kg | 0,156 m³ | 120 J | 113 s | 15 s | 23 s |
| Erde | 175 kg | 0,156 m³ | 200 J | 312 s | 25 s | 37 s |
| Kies | 210 kg | 0,156 m³ | 240 J | 450 s | 29 s | 44 s |
| Lehm und Ton | 200 kg | 0,163 m³ | 400 J | 1.247 s | 49 s | 74 s |
| Kalkstein und Kreide | 320 kg | 0,222 m³ | 1.200 J | zu hart | 489 s | 220 s |
| Stein, Erzgestein | 337,5 kg | 0,222 / 0,200 m³ | 2.400 J | zu hart | zu hart | 439 s |
| Schwarzstein | 362,5 kg | 0,222 m³ | 2.800 J | zu hart | zu hart | 697 s |
| Tiefstein | 336 kg | 0,222 m³ | 3.400 J | zu hart | zu hart | 1.248 s |

### 3.2 Arbeitsfortschritt und mehrere Wesen
Der Fortschritt steht **je Zelle** in einer dünn besetzten Liste (E4). Mehrere Wesen arbeiten am selben Eintrag; ihre Arbeit zählt zusammen. Ist die Arbeit voll, wird die Zelle **einmal** entfernt und ihr Material **einmal** erzeugt. Wer danach noch zuschlägt, findet die Zelle nicht mehr vor – seine Handlung endet mit „schon abgebaut“, ohne zweite Menge.

Bricht eine Handlung ab, bleibt die geleistete Arbeit an der Zelle stehen: zwei Minuten unverändert, danach verfällt sie je Sekunde um 0,2 % der vollen Arbeit. Eine Handlung umfasst höchstens 40 Schläge; für eine harte Zelle braucht es mehrere Handlungen.

### 3.3 Schüttgut
Die abgebaute Masse liegt danach als **Haufen** am Boden (Materialstück der Form „heap“): Masse der Zelle = Zellvolumen × Dichte, Volumen des Haufens = Masse / Schüttdichte (Zelle × (1 + Auflockerung)). Die Form ist ein Kegel mit dem Böschungswinkel des Materials (Bruchstein: 37°).
- Der Abraum einer Grabstelle sammelt sich je Material auf **einem** Haufen (Umkreis 3 m ab Haufenrand).
- Haufen verschiedener Materialien liegen nebeneinander, nicht ineinander.
- Wird die Zelle unter einem Haufen oder einem losen Gegenstand abgebaut, sinkt er auf die neue Oberfläche.
- Abgebautes Material hat Umgebungstemperatur.

### 3.4 Funde
Trägt die Zelle einen Einschluss (Abschnitt 2.4), liegt beim Abbau ein eigenes **Stück** neben dem Haufen: mit dem Namen des Fundes, der Herkunft `find:<Art>` und einer Masse aus der Spanne der Art. Der Haufen ist um diese Masse leichter – die Summe ist die Masse der Zelle. Ein Fossil ist damit ein Fundobjekt, das Wesen aufheben und tragen können wie jedes Stück.
- Nur **gewachsenes** Material trägt Funde: die Zelle muss noch der erzeugte Blocktyp sein.
- Jede Zelle liefert ihren Fund **genau einmal**: die Liste der Zellen, die schon geliefert haben, steht im Spielstand. Wieder aufgefüllt und erneut abgebaut gibt dieselbe Zelle nichts mehr.

### 3.5 Spielstand
Der Abbau selbst steht wie jede Geländeänderung in den geänderten Chunks der Region, das Schüttgut und die Funde bei den Materialstücken. Neu ist der optionale Abschnitt `world.terrain` mit `dig_work` (Arbeitsfortschritt je Zelle), `dig_finds_taken` und `dig_totals` (Zähler). Ein Spielstand ohne ihn (bis Alpha 1.3) lädt mit leerem Zustand. Das Format bleibt 6.

### 3.6 Grenzen
- Graben ist bisher eine Handlung auf Anweisung (Test, Entwicklerwerkzeug). Dass Wesen von sich aus graben, kommt mit Arbeitspaket 8.
- Ein Haufen ist ein Gegenstand, kein Gelände: er hält niemanden auf und rutscht nicht.
- Unter einem Wesen, einer Pflanze oder einem Bauwerk wird nicht gegraben; die Zelle, auf der das Wesen selbst steht, kann es nicht abbauen.
- Die Grabbewegung ist die Schlagbewegung zum Boden – eine eigene Schaufelbewegung gibt es nicht.
- Verschleiß und Zeiten sind Spielwerte, keine Messwerte der Wirklichkeit.

## 4. Tragen, Abladen, Verbauen (AP4)

### 4.1 Schüttgut tragen
- **Aufnehmen (`take_bulk`):** Das Wesen nimmt eine Ladung von einem Haufen in die Hände (Abstand zum Rand höchstens 0,8 m). Die Ladung ist ein eigenes Materialstück (Klumpen) und höchstens so schwer wie die **Tragegrenze**: mit beiden freien Händen die Summe beider Hände, mit einer freien Hand die Hälfte. Beim Standardwesen (11,7 kg) sind das 3,52 kg und 1,76 kg. Der Haufen wird um genau diese Masse leichter; die Wärmeenergie geht anteilig mit.
- Wer schon etwas in der Hand hält (auch ein Werkzeug), muss es erst ablegen. Wer mit beiden Händen trägt, kann weder graben noch stampfen noch eine zweite Ladung nehmen.
- **Abladen (`dump_bulk`, „Aufschütten“):** Die getragene Ladung wird vor dem Wesen ausgeschüttet. Sie geht mit Masse und Wärmeenergie in einem Haufen desselben Materials auf (Rand höchstens 1 m entfernt) oder bildet einen neuen Haufen. Das gilt für jeden gehaltenen losen Klumpen aus Boden oder Gestein.
- **Transport kostet Zeit:** Gemessen wurden 10,6 kg Erde über 5,5 m in drei Gängen von je rund 9 s (aufnehmen, Hinweg, abladen, Rückweg). Eine ganze Zelle Erde (175 kg) sind 50 Gänge. Körbe und andere Behälter kommen mit Alpha 1.8.

### 4.2 Verbauen und Verdichten
Die Handlung `compact` stampft aus dem Schüttgut eines Haufens **eine feste Geländezelle**. Ziel ist die leere Zelle (`params.cell`), Quelle der Haufen (Rand höchstens 1 m vom Wesen).
- **Reale Mengen:** Die Zelle verbraucht die Masse einer Zelle ihres Materials (Zellvolumen × Dichte) – Erde 175 kg, Stein 337,5 kg. Hat der Haufen weniger, entsteht keine Zelle („das Material reicht nicht“).
- **Verdichten:** Im Haufen lag diese Masse lose mit dem Schüttvolumen (Erde: 0,156 m³); fest gestampft füllt sie die Zelle (0,125 m³). Das Volumen ändert sich, die Masse nicht.
- **Arbeit:** halbe Abbauarbeit des Materials (Erde 100 J). Jeder Schlag zählt mit seiner Schlagenergie – mit einem Werkzeug in der Hand geht es schneller als mit der bloßen Hand. Der Fortschritt steht wie beim Abbau je Zelle, bleibt beim Abbruch stehen und verfällt langsam.
- **Wo:** Die Zelle braucht Halt – festen Boden darunter oder eine Wand daneben. Abgewiesen wird eine Zelle ohne Halt, eine schon feste Zelle und eine Zelle, in der ein Wesen oder eine Pflanze steht. Reichweite wie beim Graben.
- **Was entsteht:** der Blocktyp des Materials – aus Erde wird Erde (nicht Gras), aus Bruchstein wieder Stein. Aus dem Schüttgut einer Zelle wird genau eine Zelle.
- Lose Dinge, die in der neuen Zelle lägen, liegen danach auf ihr.

### 4.3 Mengenbilanz
`EarthworksSystem.ledger()` nennt, was dem Gelände entnommen und wieder verbaut wurde und wo der Rest liegt. Ohne fremde Eingriffe gilt in jedem Augenblick:

**abgebaut − verbaut = Haufen + getragene und liegende Ladungen + Funde**

Geprüft nach dem Abbau, mit einer Ladung in der Hand, nach dem Transport, nach dem Verbauen und nach dem Laden eines Spielstands – jeweils ohne Abweichung.

### 4.4 Spielstand
Der Abschnitt `world.terrain` enthält zusätzlich `dig_build` (Fortschritt angefangener Zellen). Verbaute Zellen stehen in den geänderten Chunks, Haufen und Ladungen bei den Materialstücken; eine getragene Ladung bleibt nach dem Laden in der Hand.

### 4.5 Grenzen
- Verbautes Material ist sofort festes Gelände seines Blocktyps. Einen eigenen Zustand „lose aufgeschüttet“ für Zellen gibt es nicht – lose ist Material nur als Haufen.
- Aus Bruchstein gesetzter Stein ist im Modell wieder derselbe feste Stein (kein Mauerverband, keine Fugen).
- Ein Haufen ist kein Hindernis und rutscht nicht; er kann beliebig groß werden.
- Wesen tragen, schütten und verbauen bisher nur auf Anweisung; die eigene Nutzung kommt mit Arbeitspaket 8.

## 5. Stabilität (AP5)

Zwei Regeln, keine Bodenmechanik (E6). Technik: `StabilitySystem` (`ctx.earthworks.stability`), Werte in `terrain.json` → `stability`. Bild: `docs/bilder/alpha14_stabilitaet.png`.

### 5.1 Wann geprüft wird
Geprüft wird nur dort, wo sich das Gelände **geändert** hat: jede geänderte Zelle merkt die Spalten im Umkreis von zwei Zellen zur Prüfung vor. Gewachsenes, unberührtes Gelände steht – auch ein steiler Hang des Generators. Je Takt werden höchstens 16 Spalten geprüft und höchstens 4 Zellen bewegt; ein Einsturz läuft deshalb über mehrere Takte ab. Jede Bewegung merkt ihre Umgebung erneut vor, bis alles in Ruhe ist.

### 5.2 Regel (a): loses Material rutscht
Lose sind Sand und Kies (`ground.loose` der Materialdatei). Ist die oberste Zelle einer Spalte lose, rutscht sie auf eine Nachbarspalte, wenn
- die Nachbarspalte um mehr als `allow1` Zellen tiefer liegt, oder
- die übernächste Spalte in derselben Richtung um mehr als `allow2` Zellen tiefer liegt (und die Nachbarspalte tiefer als die eigene).

`allow1 = max(1, ⌊tan φ⌋)`, `allow2 = max(1, ⌊2·tan φ⌋)` mit dem Böschungswinkel φ des Materials. Für Sand (32°) und Kies (35°) sind beide Werte 1: eine Stufe von einem Block hält, zwei Blöcke nicht, und über zwei Spalten steigt das Gelände höchstens um einen Block (rund 27° – der Böschungswinkel, abgerundet auf ganze Zellen). Von mehreren Richtungen gewinnt die tiefste Nachbarspalte.

Bindiger Boden (Erde, Ton) und Fels rutschen nicht.

### 5.3 Regel (b): Decken aus Boden
Eine Zelle aus Boden (Erde, Gras, Ton, Sand, Kies) mit **Luft darunter** ist eine Deckenzelle. Sie hält nur, wenn in ihrer Schicht – über feste Nachbarzellen erreichbar – höchstens `roof_overhang_cells` Zellen entfernt eine Zelle steht, die **von unten gestützt** ist (fester Boden oder eine Holzstütze) oder die aus Fels ist.

| Material | Überstand | Folge |
|---|---|---|
| Sand, Kies | 0 | trägt keine Decke – jede Zelle über einem Hohlraum fällt |
| Erde | 1 | ein Gang von 1 oder 2 Blöcken Breite bleibt offen; bei 3 Blöcken fällt die Mitte |
| Lehm und Ton | 2 | trägt bis 4 Blöcke; bei 5 fällt die Mitte |
| Fels (Stein, Kalkstein, Erzgestein, Schwarzstein, Tiefstein) | nicht geprüft | trägt Überhänge wie bisher (`SupportSystem`: was mit dem Grundgestein verbunden ist, hält) |

Eine Zelle, die nicht hält, fällt **senkrecht** bis auf den Boden unter ihr und liegt dort als Zelle ihres Materials (aus Gras wird Erde). Die Überstände sind Spielwerte.

### 5.4 Holzstützen
Ein **Holzstab**, der vom Boden bis zur Decke reicht (Länge mindestens Lückenhöhe − 5 cm, Lücke höchstens 4 Blöcke), stützt die Zelle über sich wie fester Boden. Ein Wesen setzt ihn mit der Handlung `place_prop` (Ziel: die Bodenzelle). Die Stütze bleibt ein Gegenstand und füllt die Zelle nicht – der Gang bleibt begehbar. Wird sie weggenommen oder verschoben, trägt sie nicht mehr, und die Decke wird neu geprüft.

Wer einen Gang breiter machen will, als die Decke trägt, setzt deshalb **zuerst** die Stütze und nimmt dann die nächste Zelle weg.

### 5.5 Gefahr für Wesen
Steht ein Wesen unter einer fallenden Deckenzelle, wird es getroffen: Schaden am Rumpf (15 % je Zelle, Spielwert), ein Ereignis mit Warnung, und es steht danach auf dem Schutt – nicht darin. Ein Wesen auf einer Spalte, die nachrutscht, sinkt mit ihr; eines, bei dem die Zelle ankommt, steht danach obenauf.

### 5.6 Masse und Spielstand
Eine Zelle, die rutscht oder fällt, wandert als Zelle: es geht keine Masse verloren und es entsteht keine. Lose Gegenstände auf der Spalte sinken mit, an der Ankunftsstelle liegen sie obenauf. Im Abschnitt `world.terrain` stehen `dig_unstable` (vorgemerkte Spalten), `dig_props` (Stützen) und `dig_stability_totals` – ein Einsturz, der beim Speichern noch läuft, läuft nach dem Laden weiter.

### 5.7 Grenzen
- Keine Kräfte, keine Lasten: die Regeln kennen nur Nachbarschaft und Abstand. Eine dicke Decke trägt so weit wie eine dünne.
- Bindiger Boden steht als senkrechte Wand beliebiger Höhe.
- Haufen rutschen nicht und zählen nicht als Gelände.
- Wasser ändert die Regeln nicht (nasser Sand rutscht wie trockener).
- Stützen gibt es nur aus Holz und nur senkrecht; Balken, Bögen und Mauerwerk kommen mit dem Bauen (Alpha 1.12).
- Fels, der den Halt verliert, löst sich wie bisher als Bruchstück (`SupportSystem`), nicht nach diesen Regeln.

## 6. Gruben, Tunnel und Wasser (AP6)

Entscheidung E7: **Wasser bleibt ein Spaltenmodell** – je Spalte eine Wasserschicht, die auf der höchsten festen Zelle liegt (`WaterSystem`). Was das Modell leisten kann, folgt jetzt dem Gelände; was es nicht kann, wird gesagt. Bild: `docs/bilder/alpha14_wasser.png` (`tools/wasser_karte.gd`, `tools/bild_wasser.py`).

### 6.1 Gruben laufen voll
Wird neben stehendem Wasser eine Spalte tiefer gegraben, fließt das Wasser über das gewöhnliche Wassermodell hinein, bis beide Spiegel gleich hoch stehen. Gemessen am See des „Seenland“: eine Uferspalte bis auf den Seegrund abgegraben steht nach 8 s auf Seehöhe (Unterschied unter 2 cm). Das Graben selbst ändert die Wassermenge der Karte nicht; das Wasser kommt aus dem See.

Wird eine Gewässerspalte zugeschüttet, wird ihr Wasser **verdrängt**, nicht vernichtet: es liegt danach auf den Nachbarspalten (Menge der Karte unverändert).

### 6.2 Das Meer folgt dem Gelände
Das Gezeitengebiet (Alpha 1.3: alle Spalten, die das höchste Hochwasser vom Kartenrand aus erreicht, mit Schwelle je Spalte) wird bei jeder Änderung einer Zelle **nachgeführt** (`TideSystem.update_column`):
- Sinkt der Boden einer Spalte (Graben), kann sie eine niedrigere Schwelle bekommen oder neu erreichbar werden; die niedrigere Schwelle breitet sich von dort aus. Ein Graben vom Strand ins Land, knapp unter das höchste Hochwasser, wird so Teil des Uferbands; eine Grube am Strand wird ein Gezeitentümpel und läuft beim nächsten Durchgang des Bands voll.
- Steigt der Boden über die Schwelle (Wall, Aufschüttung), werden genau die Spalten neu bestimmt, die das Meer bisher **über diese Spalte** erreicht hat. Jede Spalte merkt sich dafür ihren Vorgänger auf dem Weg vom Kartenrand. Eine Lagune hinter einem Riff mit einer einzigen Lücke verlässt das Gezeitengebiet ganz, wenn die Lücke zugebaut wird.
- Spalten, die das Gezeitengebiet verlassen, rechnet wieder das gewöhnliche Wassermodell; Spalten, die dazukommen, hält das Meer fest. Die Darstellung des Meers folgt.

Geprüft: nach jeder von 500 zufälligen Änderungen auf einem Küstenprofil stehen Schwellen, Gezeitengebiet, Meeresfläche und Band genau so da wie bei einer Neuberechnung; je Änderung wurden im Mittel 2,6 Spalten neu eingeordnet (höchstens 82). Deshalb braucht der Spielstand nichts davon: beim Laden wird das Gezeitengebiet auf dem **geladenen** Gelände bestimmt und ist dasselbe.

### 6.3 Gewässer des Wasserkreislaufs und Gewässernähe
Der Wasserkreislauf (Regen, Verdunstung, Bodenfeuchte) kennt „Gewässerspalten“ – in Alpha 1.3 die Spalten, die in der Ausgangslage nass waren. Eine Geländeänderung an oder neben Wasser **meldet** die Spalte (`HydrologySystem.mark_survey`); zu Beginn der nächsten Schritte des Wasserkreislaufs wird dort **nachgemessen**:
- Von der gemeldeten Spalte aus kommen zusammenhängende Spalten, die jetzt nass sind (mehr als 5 cm), zu den Gewässern – die vollgelaufene Grube gehört dann zum See, bekommt Regen und verdunstet.
- Eine gemeldete Gewässerspalte, die jetzt trocken ist (zugeschüttet), fällt heraus.
- Spalten, die das Gezeitengebiet betreten oder verlassen, werden übernommen: was zum Meer gehört, ist keine Gewässerspalte.

Gemessen wird, bis zwei Spieltage (48 Schritte) lang nichts mehr dazukommt. Ändert sich die Landfläche einer Rasterzelle (4 m), bleibt ihre Bodenfeuchte als **Menge** erhalten (die mm werden umgerechnet); fällt die Landfläche ganz weg, wird die Menge als Versickern gebucht. Danach wird die **Gewässernähe** (Klima, Pflanzen) neu bestimmt. Der geänderte Bestand der Gewässer und ein laufendes Nachmessen stehen im Abschnitt `world.climate` → `hydro` (`bodies_b64`, `survey_cols`, `survey_left`, `sea_pending`) – nur in Spielständen, in denen am Wasser gegraben oder gebaut wurde.

Bewusst nicht nachgemessen wird der Rest der Karte: ein See, den nur das Wetter austrocknet, bleibt als Gewässer geführt (er bekommt weiter Regen, der dann abfließt), und ein trockener Bachabschnitt verliert sein Bett nicht.

### 6.4 Grenzen (gekennzeichnet)
- **Hohlräume unter festem Boden bleiben trocken.** Ein Gang unter einem See oder unter dem Meeresspiegel führt kein Wasser, weil das Modell nur eine Schicht je Spalte kennt. Das wird nicht vorgetäuscht: das Ausgraben so einer Zelle schreibt das Ereignis `water_model_limit` mit Hinweis, und `EarthworksSystem.dry_void_below_water(Zelle)` nennt solche Zellen für Anzeigen.
- **Kein Grundwasser** (laut Plan optional, nicht gebaut): eine Grube im trockenen Boden bleibt trocken, bis Regen oder Nachbarwasser hineinfließt, auch unter dem Spiegel eines nahen Sees.
- Wasser in einer Grube, die mit dem Meer nur über einen Tunnel verbunden ist, steigt nicht mit der Flut.
- Wasser ändert die Stabilitätsregeln nicht (Abschnitt 5.7).

### 6.5 Abgelöste Felsverbände
Löst sich beim Abbau ein Felsverband vom Grundgestein und wird zum Bruchstück, meldet die Welt jetzt **jede** frei gewordene Zelle als Geländeänderung (vorher nur die abgebaute). Wege, Wasser und Stabilität sehen damit auch diese Lücke.

### 6.6 Gewachsene Hänge (Ergänzung zu 5.2)
Regel (a) gilt nur für **gemachte** Stufen: die lose Spalte ist höher als vom Generator erzeugt (aufgeschüttet, angerutscht), oder die Spalte, auf die es hinabgeht, ist tiefer als erzeugt (abgegraben, abgerutscht). Gewachsene steile Sandhänge stehen also auch dann, wenn daneben gegraben wird – sonst geriete an der Insel bei jeder Grube der halbe Strand ins Rutschen (gemessen: 310 Blöcke um eine Grube von 3 Blöcken; mit der Ergänzung 9). Die Versuche aus Abschnitt 5 verhalten sich unverändert.

## 7. Wege (AP7)

Technik: `NavigationService` (Spaltenraster, Alpha 1.1/1.2). Bild: `docs/bilder/alpha14_wege.png` (`tools/wege_karte.gd`, `tools/bild_wege.py`).

### 7.1 Eine Oberfläche je Spalte (E13)
Die Wegsuche kennt je Spalte eine Standhöhe: die oberste feste Zelle. Jede Änderung einer Zelle – Graben, Bauen, Rutschen, Einsturz, abgelöster Felsverband – setzt die Standhöhe ihrer Spalte sofort neu; auf großen Karten wird nur der Cluster der Spalte verworfen. Ein Wesen, dessen nächster Schritt dadurch unmöglich wird, meldet „Weg blockiert“ und plant neu (höchstens `navigation.max_replans` Mal). Gemessen: eine Wand mit einer Lücke, gebaut während ein Wesen über die Fläche geht – 38 Spaltenänderungen, eine Neuplanung, das Wesen kommt durch die Lücke ans Ziel.

### 7.2 Treppen (D16, E12)
Ein Wesen steigt einen Block hinauf und (auf großen Karten) einen hinab. Eine Grube von 3 Blöcken ohne Treppe ist eine Falle: die Wegsuche findet keinen Weg hinaus, „Gehen“ scheitert erklärt. Eine **Treppe** ist eine Folge von Stufen mit je einem Block Höhenunterschied, gegraben oder gebaut; mit zwei Stufen im Grubenrand führt der Weg Stufe für Stufe hinaus und wieder hinein. Dass Wesen beim Graben selbst Stufen anlegen, kommt mit der autonomen Nutzung (AP8).

### 7.3 Körpergröße und schmale Durchgänge
Die Klassen „klein“, „mittel“ (die Wesen) und „groß“ (2 × 2 Spalten, vorbereitet seit Alpha 1.2) gelten auch für Gegrabenes und Gebautes: durch eine Lücke von 1 Spalte (0,5 m) geht „mittel“, „groß“ nicht – es braucht 2 Spalten (1 m) oder nimmt einen anderen Weg.

### 7.4 Tunnel (Grenze bis Alpha 1.14; ab 1.15 siehe Abschnitt 11)
Ein Gang unter einer Decke ist für **keinen** Körper begehbar: die Standhöhe der Spalte ist die Decke. Kleine Tunnel bleiben damit für große Körper unpassierbar (Abnahme A9), aber auch kleine Körper gehen nicht hindurch. Mehrstöckige Wege kommen mit der Leiter (Alpha 1.8). Wesen können von der Seite in einen Hang graben, so weit sie reichen (1,2 m), aber nicht hineingehen.

### 7.5 Diagonalen auf großen Karten (Übernahme O13)
Ein diagonaler Schritt braucht begehbare Ecken. Bis Alpha 1.3 wurden die Ecken nur vom Ausgangspunkt aus geprüft; an Hangecken entstanden so Einbahn-Diagonalen (hin ja, zurück nein – auf „Hügelland“ 3.203 Paare). Auf großen Karten (hierarchische Suche) prüft die Regel die Ecken jetzt auch zum Ziel hin (`navigation.hierarchical.symmetric_diag`, Standard an): eine Diagonale ist genau dann erlaubt, wenn auch der Rückweg es ist. Zusammen mit dem gleich tiefen Ab- wie Aufstieg (Alpha 1.2, E22) gibt es keine Einbahn-Fallen mehr. Die Karte „Lichtung“ benutzt unverändert die alte Regel (Prüfsummen gleich).

## 8. Wesen graben von sich aus (AP8)

Entscheidung E8: Erdarbeiten laufen über das vorhandene Arbeits- und Entscheidungssystem (Arbeitsketten, `WorkSystem`), aus eigenem Bedarf, mit gewöhnlichen Handlungen (Graben, Verdichten, Gehen). Geplant wird aus dem Gelände vor dem Wesen (`DigPlanner`). Bild: `docs/bilder/alpha14_erdarbeit.png` (`tools/erdarbeit_bild.gd`, `tools/bild_erdarbeit.py`). Werte: `technology.json` → `work.earthwork`.

**Nur auf Karten mit Landschaft** (`terrain_work` der Kartenvorlage; „Lichtung“: aus, damit sie verhaltensgleich zu Alpha 1.3 bleibt).

### 8.1 Freigraben (Weg freimachen)
Ein Wesen ist **eingeschlossen**, wenn die Wegsuche von seinem Standplatz aus weniger als 120 Spalten erreicht (`trap_region_cols`) – etwa in einer Grube, in die es gestürzt ist, oder wenn um es herum Boden eingebrochen ist. Dann bekommt es die Option „work:escape“: Nutzwert 0,6 plus Nahrungsbedarf plus Überlebensdruck, **auch bei großem Hunger** (eingeschlossen erreicht es keine Nahrung). Es plant eine Treppe: vom Rand seines Gebiets in eine der vier Richtungen bekommt jede Spalte eine Zielhöhe, eine Stufe von höchstens einem Block je Spalte – in losem Material (Sand, Kies) eine Stufe je zwei Spalten, weil steilere Stufen nachrutschen (5.2). Was über der Zielhöhe liegt, wird abgegraben, jeweils von der vorigen Stufe aus. Gewählt wird die Treppe mit den wenigsten Zellen, die an offenes Gelände anschließt. Einen bekannten Holzstab im erreichbaren Gebiet nimmt es als Grabstock. Gemessen: Grube 3 × 3, 3 Blöcke tief in Erde – 3 Zellen, nach 87 s ist das Wesen oben.

### 8.2 Erdwall (Baumaterial gewinnen, Grube, Wall)
Wer bauen möchte (dieselbe Bauneigung wie bei der Steinreihe: beharrlich oder schon einmal selbst gebaut) und **keinen Stein kennt**, legt einen Erdwall an: drei Wandzellen auf dem Boden vor sich, das Material aus drei Zellen einer flachen Grube eine Spalte dahinter (ein Block tief – aus der kommt jeder wieder heraus). Je Zelle: Grubenzelle abgraben (das Material liegt als Haufen beim Wesen), Wandzelle aus dem Haufen stampfen. Nur bindiger Boden (Erde, Lehm, Ton) – Sand oder Kies würden als Wand sofort nachrutschen. Gemessen: 3 Zellen in 153 s mit Grabstock; halb fertig gespeichert und geladen, arbeitet das Wesen danach weiter.

### 8.3 Grenzen
- „Weg freimachen“ heißt in 1.4: sich aus einer Falle befreien. Liegt ein Ziel hinter einer Stufe (Nahrung auf einem Absatz), sucht das Wesen ein anderes Ziel, statt zu graben.
- Zwei Anlässe; Gräben, Dämme gegen Wasser und Lehm für Töpfe kommen mit ihren Zwecken (Keramik 1.10, Bauen 1.12).
- Ein Sprachmodell kann Erdarbeiten nicht vorgeben (Vorschläge mit dem Ziel „freigraben“ oder „erdwall“ oder den Schritten „dig“, „compact“, „goto“ werden abgewiesen): sie folgen aus dem Gelände, das das Wesen vor sich hat.
- Wände höher als die Reichweite (1,25 m über dem Standplatz) gräbt ein Wesen von unten nicht ab – aus so einer Falle kommt es erst mit einer Leiter (1.8).

## 9. Göttermenü und Entwicklermodus (AP9)

Im Spiel verändert der Spieler das Gelände **nur als göttlichen Eingriff**. Bild: `docs/bilder/alpha14_goetter_bloecke.png` (`tools/capture_god_blocks.gd`, `tools/bild_goetter.py`).

- **Göttermenü → „Block entfernen (Gelände)“**: nimmt die oberste Zelle der Spalte an der gewählten Position (oder vor dem ausgewählten Wesen) weg. **„Block setzen (Gelände)“**: setzt eine Zelle obenauf, Bodenart wählbar (Erde, Sand, Kies, Lehm und Ton, Stein; `mind.json` → `god.block_types`).
- Abgewiesen: unter einem Wesen (es fiele oder stünde im Block), am Lebensbaum, verankerte Zellen (Grundgestein), nicht erlaubte Bodenarten.
- Jeder Blockeingriff steht in der Liste der Eingriffe (Art, Zelle, Material, Masse) und in der Bilanz `terrain_totals` (entfernt/gesetzt, kg je Material; im Spielstand nur, wenn es Blockeingriffe gab). Wesen in Sichtweite nehmen das Ereignis `ground_changed` wahr („Boden verschwunden“ / „erschienen“) und erinnern sich daran; anders als Gaben ist es keine Belohnung.
- Das Erdbuch der Wesen (Abschnitt 4) zählt nur, was Wesen graben und verbauen – göttliche Blockeingriffe stehen getrennt.
- Was danach geschieht, folgt den Regeln: gesetzter Sand rutscht nach, eine entfernte Zelle unter einer Decke aus Erde kann einen Einsturz auslösen, Wege und Wasser folgen.

Die freie Blockbearbeitung der **Weltvorschau** (Startbildschirm → „Weltvorschau“) heißt jetzt „ENTWICKLERMODUS – Blockbearbeitung“, mit dem Hinweis, dass sie zum Prüfen der Voxelwelt dient und kein Teil des Spiels ist.

## 10. Anzeige: Block unter dem Mauszeiger, Arbeitsfortschritt (AP10)

Bild: `docs/bilder/alpha14_oberflaeche.png` (`tools/capture_block_ui.gd`, `tools/bild_oberflaeche.py`).

- **Hinweis am Mauszeiger** (Lebenssimulation, alle 0,25 s): Block und Material, Härte und Masse je Block, „lose (rutscht)“ bei Sand und Kies, „unzerstörbar“ beim Grundgestein, wie weit der Block abgegraben (bzw. eine leere Zelle verdichtet) ist und welche Wesen daran arbeiten, Zelle. Liegt der Zeiger über einem Bedienfeld, verschwindet der Hinweis.
- Das ist **Spielerwissen**: die Wesen kennen davon nur, was sie selbst erfahren. **Funde** in einem Block verrät die Anzeige nicht.
- **Arbeitsfortschritt am Block**: über jeder Zelle, an der gegraben wird, ein orangefarbener Balken, über jeder, die verdichtet wird, ein grüner; die Länge ist der Fortschritt (höchstens 48 Balken).
- Technik: `EarthworksSystem.block_info(Zelle)`, `block_text(info)`, `work_markers(n)`; `LivingWorld.block_tip_text(Strahl)`.

## 11. Stollen und Etagen (Alpha 1.15)

Technik: `NavDecks` (`scripts/world/nav_decks.gd`), `DigPlanner.tunnel_plan`/`ore_plan`/`breakout_plan`, `WorkSystem` „erz_abbauen“. Bild:
`docs/bilder/alpha115_stollen.png` (`tools/capture_mine.gd`). Prüfungen: `tests/test_tunnels.gd` (N1–N11). Fachliches: `docs/metallurgy.md` Abschnitt 6.

- **Zusätzliche Standhöhen:** Eine Spalte mit Luft unter einer Decke hat neben der Oberfläche eine oder mehrere **Etagen** (Boden, Decke). Abschnitt
  7.1 gilt weiter für die Oberfläche. Solange niemand unter Tage gräbt, ist die Liste leer und die Wegsuche rechnet genau wie vorher.
- **Schritt im Gang:** höchstens ein Block hinauf oder hinab wie an der Oberfläche; dazu muss der freie Querschnitt zwischen beiden Standplätzen so hoch
  sein wie der Körper (`Actor.body_cells`). Ein großes Tier passt nicht durch einen kleinen Gang (Abnahme A9). Diagonal nur, wenn beide Ecken frei sind.
- **Höhe entscheidet:** Greifen, Ablegen, Haufen, Abraum, Lagerplätze und Asche gelten für die Etage, auf der das Wesen steht. Etwas, das mehr als
  1,6 m höher oder tiefer liegt, ist außer Reichweite, auch wenn es genau darüber liegt.
- **Decke:** Fels trägt sich selbst; Erde und Ton halten zwischen zwei Wänden über einen Block, sonst nur mit **Holzstütze** (Schritt „prop“); unter Sand
  und Kies gräbt niemand einen Stollen. Bricht eine Decke ein, gilt dieselbe Stabilitätsregel wie in Abschnitt 5.
- **Verschüttet:** Wer keinen Ausgang mehr erreicht, gräbt sich auf dem kürzesten Weg ins Freie (Option „freigraben“).
- **Tiefe:** Ohne Treppe bleibt es bei drei Blöcken (D16); ein Stollen darf als Treppe hinabführen.
- **Schnittansicht (Taste X):** Die Darstellung über dem Kopf des ausgewählten Wesens wird weggeschnitten, Bild auf/ab verschiebt die Ebene, X schaltet
  zurück. Gelände, Wege und Spielstand bleiben unberührt.
- **Grenzen:** kein Wasser unter Tage (eine Wasserschicht je Spalte), keine Dunkelheit, keine schlechte Luft, kein Grubengas.
