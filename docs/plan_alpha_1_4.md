# Plan Alpha 1.4 – Gelände und Geologie

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.4“ (Muss 1–10, Abnahme), Zusatz Weltarchitektur §6–12, §14, §16–17 (`design/prompts/prompt_zusatz_weltarchitektur_abbau_bauen.txt`), Prompt 6B (Graben und Verdichten vorbereitet), Entscheidungen D11 (alle Versionen nacheinander im Chat, am Ende jedes Abschnitts ein Bild), D12 (Blockgröße bleibt 0,5 m), D13 (die Spielwelt ist eine Insel).
**Ziel:** Wesen graben, tragen und bauen mit echten Erdmengen. Der Untergrund hat Schichten mit Ton, Sand, Feuerstein, Kalk, Ocker und Erz.
**Beginn:** 19.12.2026 im Chat, direkt nach der Lieferung von Alpha 1.3. **Arbeitszweig:** `wip/alpha-1.4`. **Lieferung:** nach `docs/AUTOLAUF.md` Abschnitt 5 auf `main` und `version/alpha-1.4`.

**Nicht in 1.4** (Roadmap): Ton formen oder brennen (1.13), Verhütten (1.15), Behälter aus Geflecht (1.8), Erdbeben.

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.3** (Commit `6f5ac4a`, Zweig `version/alpha-1.3`; `main` mit zwei Nachträgen zur Lieferung).

| Punkt | Befund | Quelle |
|---|---|---|
| Ausgangstests | Lieferläufe von Alpha 1.3 am selben Abend, Kopien des Lieferstands: **934/934** auf Godot 4.7.2 (1.412,6 s) und **934/934** auf Godot 4.5 (1.434,5 s); Szenenlauf 10/10 auf beiden; Python-Tests 39/39 | `docs/test_results.md`, Protokoll 19.12.2026 21:45 |
| Prüflinge Format 6 aus Alpha 1.3 | in AP0 aus **unverändertem** Spielcode erzeugt: `tests/fixtures/save_v6_alpha13.json` (Lichtung, 90 s, Göttermenü-Material), `…_werkstatt.json` (laufender Heizversuch), `…_werkzeugkette.json` (Kette „bauen“ nach 40 s), `…_insel.json` (Insel mit Jahreslauf und Gezeiten, 60 s) | `tools/make_save_fixture.gd`, `make_workshop_fixture.gd`, `make_work_chain_fixture.gd`; Ladeprüfung `TestTerrain._t01_fixtures_alpha13` (16 Prüfungen) |
| Prüfsummen „Lichtung“ | gelten weiter (Plan 1.3 Abschnitt 5): Spiel `8a47aa1594d43d4b77048e00`, Testwerkstatt `dfcaaad48d16ffd95d1ff9b5`, Werkzeugkette `590346b6a35bfeae34110cce` (`tools/state_hash.gd -- 120 spiel|werkstatt|kette`) | bestätigt auf dem Lieferstand 1.3 |
| Blocktypen | 9 Typen in `data/config/voxel_palette.json`: Luft, Erde, Gras, Stein, Holz, Pflanzenfaser, Kupfer, Wurzelbeet, Grundgestein. Kein Sand, Kies, Ton, Kalk, Erz | Palette |
| Materialdaten | 8 Dateien in `data/materials/` (Erde, Stein, Holz, Kupfer, Keramik, Pflanzenfaser, Pflanzengewebe, Wasser) mit Quellen; Erde 1.400 kg/m³ (abgeleitet), Bearbeitungshärte als Spielwert. Porosität, Bindigkeit, Böschungswinkel fehlen | `data/materials/*.json` |
| Gelände ändern | `VoxelWorld.set_voxel(c, t)` setzt eine Zelle, prüft die Abstützung, meldet `terrain_changed`; die Navigation hört darauf (`NavigationService.on_terrain_changed`). Bisher nur vom Entwicklerwerkzeug und der Szene „Welt“ benutzt, nicht von Wesen | `scripts/world/voxel_world.gd`, `life_simulation.gd` |
| Abstützung | `SupportSystem`: eine feste Zelle hält, wenn sie über 6 Nachbarn mit Grundgestein verbunden ist; lose Verbände bis 256 Zellen werden zu Bruchstücken. Material, Festigkeit und Lasten spielen keine Rolle. Kein Böschungswinkel, keine Stützen | `scripts/world/support_system.gd` |
| Graben, Verdichten | nur vorbereitet: `PREP_dig`, `PREP_compact` in `data/config/inventions_activated.json` mit Begründung „Abbau mit Mengenbilanz fehlt“; Bewegungen `dig` und `compact` vorhanden | Prompt 6B |
| Tragen, Ablegen | Handlungen `pick_up`, `drop`, `deposit_in_storage`; Materialstücke (`material_pieces`) mit Masse; Lager, Bauteile (`place_building_part`). Kein Schüttgut | `scripts/actions/implementations/` |
| Geologie im Generator | `landschaft_v1` setzt Erde, Gras, Stein nach Höhe und Biom; Vorlagen tragen `geology_profile: "keins"` – der Anschluss ist da, ein Profil nicht | `landscape_generator.gd`, `data/maps/*.json` |
| Wasser | Spaltenmodell (eine Wassermenge je Spalte über dem Boden). Unterirdische Hohlräume kann es nicht darstellen. `WaterSystem.update_column` passt den Boden einer Spalte an | `water_system.gd` |
| Gezeiten, Wasserkreislauf | Gezeitengebiet, Gewässer des Wasserkreislaufs und Gewässernähe stammen aus der Ausgangslage der Karte; Geländeänderungen werden nicht nachgeführt | Plan 1.3 Abschnitt 6, P4 und P6 |
| Spielstand | Format 6 speichert nur geänderte Chunks (Unterschied zur erzeugten Welt) – Abbau und Bau sind damit schon speicherbar | `docs/save_format.md` |
| Navigation und Körpergröße | Größenklassen mit Breite, Durchgangshöhe, Stufenhöhe; hierarchische Navigation auf großen Karten | `navigation_service.gd`, `nav_clusters.gd` |

## 2. Entscheidungen (mit Grund)
Vorläufig – jede Entscheidung wird mit ihrem Arbeitspaket bestätigt oder mit Grund geändert.

| Nr | Entscheidung | Grund |
|---|---|---|
| E1 | **Die „Lichtung“ bleibt der Gleichheitsnachweis.** Sie behält `geology_profile: "keins"` und bekommt in der Vorlage `terrain_work: false` – ihre Wesen graben nicht von sich aus. Die Prüfsummen aus Plan 1.3 Abschnitt 5 müssen nach jedem Arbeitspaket identisch sein. Geologie und Grabtätigkeit gibt es auf den Landschaftskarten und der Insel | wie Klimaprofil in 1.3 (E1): Neues darf Altes nicht unbemerkt ändern; ohne festen Vergleich wäre jede Änderung am Verhalten ungeprüft |
| E2 | **Neue Blocktypen werden hinten angehängt** (Nummern ab 9): Sand, Kies, Lehm/Ton, Kalkstein/Kreide, Erzgestein. „Stein“ bleibt der Fels. Bestehende Nummern ändern sich nicht | alte Spielstände speichern Blocknummern; angehängte Typen brauchen keine Migration |
| E3 | **Seltene Funde sind Einschlüsse, keine eigenen Blöcke:** Feuersteinknollen (in Kreide), Ocker (im Ton), gediegenes Kupfer und Malachit (im Erzgestein), Zinnerz und Gold (im Flusssand), Fossilien (im Kalk). Ob eine Zelle einen Fund trägt, folgt allein aus Startwert der Welt und Zellkoordinate; der Fund entsteht beim Abbau der Zelle, genau einmal | spart Speicher (nichts je Zelle zu speichern), ist reproduzierbar, und eine abgebaute Zelle kann nicht zweimal liefern |
| E4 | **Arbeitsfortschritt je Block** in einer dünn besetzten Liste (Zelle → geleistete Arbeit). Mehrere Wesen arbeiten am selben Eintrag; ist die Arbeit voll, wird die Zelle einmal entfernt und das Schüttgut einmal erzeugt. Abgebrochene Arbeit bleibt erhalten und verfällt langsam | Weltarchitektur §7: keine doppelten Mengen, dokumentierte Regel bei Abbruch |
| E5 | **Schüttgut ist ein Haufen mit Masse und Volumen**, kein getragener Würfel. Masse = Zellvolumen × Dichte des gewachsenen Materials; das Schüttvolumen ist größer (Auflockerung), Verdichten macht es wieder kleiner – die Masse bleibt. Ein Wesen trägt Teilmengen nach seiner Tragfähigkeit; eine Zelle zu füllen verbraucht die Masse einer Zelle | Weltarchitektur §8, §9; ein Erdblock von 0,125 m³ wiegt 175 kg und ist für ein 0,85 m großes Wesen nicht in einem Stück tragbar |
| E6 | **Stabilität in zwei Regeln:** (a) loses Material rutscht, wenn der Höhenunterschied zu einer Nachbarspalte größer ist als der Böschungswinkel des Materials erlaubt (in ganzen Zellen, je Schritt begrenzte Menge, Masse bleibt); (b) Decken aus Erde tragen nur eine kleine Spannweite, Holzstützen verlängern sie; Fels trägt Überhänge wie bisher (`SupportSystem`). Keine Bodenmechanik | Weltarchitektur §10: klar begrenzte Regeln, Masse und Hindernisse erhalten |
| E7 | **Wasser bleibt ein Spaltenmodell.** Eine Grube unter dem Wasserspiegel läuft über das vorhandene Modell voll. Tunnel und Hohlräume unter festem Boden führen kein Wasser – das wird als Grenze gekennzeichnet, nicht vorgetäuscht. Gezeitengebiet, Gewässer des Wasserkreislaufs und Gewässernähe werden nach Geländeänderungen neu bestimmt | Weltarchitektur §11: keine behauptete Tunnelflutung; Plan 1.3 P4 und P6 |
| E8 | **Autonome Nutzung über das vorhandene Arbeits- und Entscheidungssystem**, aus eigenem Bedarf: Weg freimachen, Baumaterial gewinnen, Grube, Wall. Ollama darf nur vorschlagen | Weltarchitektur §14, Roadmap Muss 8 |
| E9 | **Format 6 bleibt, keine Migration.** Neu ist ein optionaler Abschnitt für den Arbeitsfortschritt; Abbau und Bau stehen wie bisher in den geänderten Chunks; Schüttgut sind Materialstücke. **AP2:** Die Geologie ist Generator-Version 2 von `landschaft_v1`; eine Region aus Version 1 wird beim Laden mit Version 1 erzeugt (ohne Geologie) und bleibt Version 1 | Bestandsprüfung: geänderte Chunks und Materialstücke werden schon gespeichert. Eine Region speichert nur die Unterschiede zum erzeugten Gelände – mit neuer Geologie darunter wäre ein alter Spielstand eine andere Welt |
| E11 | **Tiefe Schichten (D15, 19.12.2026):** über dem Grundgestein liegt Tiefstein, darüber Schwarzstein, darüber das Gestein des Gebiets. Die Karte wird dafür **unten** um 16 m verlängert: Kartenhöhe, Grundhöhe und Wasserspiegel steigen um denselben Betrag, die Oberfläche bleibt Spalte für Spalte dieselbe. Die Tiefe gehört zum Geologieprofil (Generator-Version 2); Regionen aus Version 1 behalten ihre Größe | Wunsch des Nutzers; eine Region speichert ihre Größe – nur so bleiben Spielstände aus 1.2 und 1.3 ladbar |
| E12 | **Grabtiefe und Treppen (D16, 20.12.2026):** Ein Wesen gräbt von seinem Standplatz aus höchstens 3 Blöcke tief (gemessen an der Standhöhe; die Zelle unter den eigenen Füßen baut es nicht ab). Die Wegsuche lässt Wesen einen Block hinauf- und hinabsteigen – eine Treppe ist deshalb eine Folge von Stufen mit je einem Block Höhenunterschied, gegraben oder gebaut. Die Grabplanung der Wesen (AP8) legt bei jeder Grube tiefer als ein Block Stufen an und lässt keinen Arbeitsplatz ohne Rückweg entstehen. Leitern und Fahrstühle brauchen senkrechte Wege in der Wegsuche und kommen mit Fasern (1.8) und Winde (1.18) | Wunsch des Nutzers; ohne die Grenze gäbe es Schächte beliebiger Tiefe von oben |
| E13 | **Eine Oberfläche je Spalte bleibt (AP7, 20.12.2026).** Die Wegsuche bleibt das Spaltenraster aus Alpha 1.1/1.2: je Spalte eine Standhöhe (oberste feste Zelle). Gänge unter einer Decke (Tunnel) sind deshalb für **keinen** Körper begehbar – kleine Tunnel bleiben für große Körper unpassierbar (A9), aber auch kleine gehen nicht hindurch; das wird als Grenze gekennzeichnet. Die Körpergröße wirkt an offenen Durchgängen: „groß“ (2 Spalten breit) passt nicht durch eine Lücke von 1 Spalte. Mehrstöckige Wege (Tunnel begehbar, senkrechte Wege) kommen mit der Leiter in Alpha 1.8 | Eine mehrstöckige Wegsuche ändert Wegsuche, Cluster, Fortbewegung, Wahrnehmung und Darstellung zugleich; Leitern (1.8) brauchen sie ohnehin. Bis dahin graben Wesen offene Gruben mit Treppen (E12) |
| E10 | **Sand am Strand der Insel** kommt aus der Geologie (Sand an Ufern). Das Gezeitengebiet rechnet mit dem Boden, gleich aus welchem Material | D13, Plan 1.3 P11 |

## 3. Aufgabenliste mit Nachweis
Status: **offen** · **teilweise** · **erledigt**. „Erledigt“ nur mit Nachweis (Test, Messung oder Bild). Nichts wird stillschweigend gestrichen.

### 3.1 Muss-Punkte (Roadmap Alpha 1.4)
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| M1a | Blockmaterialien in `data/materials/` mit Quellen oder Annahmen: Erde, Lehm/Ton, Sand, Kies, Kalkstein/Kreide, Fels, Erzgestein | **erledigt** | `data/materials/sand.json`, `gravel.json`, `clay.json`, `limestone.json`, `ore_rock.json`, dazu `blackstone.json`, `deepstone.json` (D15); `soil.json` und `stone.json` um den Abschnitt `ground` ergänzt; `TestTerrain._t02_block_materials` (Prüfungen „M1a“) | AP1; jede Quelle am 19.12.2026 nachgeschlagen |
| M1b | je Material: Dichte, Porosität, Festigkeit, Bindigkeit, Böschungswinkel | **erledigt** | Abschnitt `ground` je Materialdatei, `TerrainMaterials`; Prüfungen „M1b“ (Kennwerte, Auflockerung, Böschungswinkel, Härte, Gegenprobe) | AP1; Böschungswinkel von Erde und Ton sind Spielwerte, Festigkeit = Bearbeitungshärte (Spielwert) |
| M1c | 1 m³ Erde ≠ 1 m³ Stein (Masse je Zelle aus dem Material) | **erledigt** | Prüfung „M1c“: Zelle Erde 175 kg, Stein 337,5 kg, Sand 194,4 kg | AP1 |
| M2a | Geologie im Generator: Schichtenfolge nach Biom und Höhe | **erledigt** | `GeologyModel` (Geologiewort je Spalte, `cell_type`), `data/config/geology.json`; `TestTerrain._t03_geology_rules`, `_t04_geology_world` (Prüfungen „M2a“: Schichtaufbau, ein Ergebnis auf drei Wegen, Schichtenfolge je Spalte, Vorlagenprüfung) | AP2; Grenze Stein/Kalk steht senkrecht |
| M2b | Feuersteinknollen in Kreide, Tonlinsen an Seeufern, Sand an Ufern, Ocker | **erledigt** | Prüfungen „M2b“: Sand nur an Ufern, Gewässergrund und im Bachbett; Tonlinsen am Ufer 25,6 % der Spalten, sonst 4,9 %; Feuerstein nur im Kalkstein, Ocker nur im Ton | AP2; Ocker als Einschluss im Ton |
| M2c | Kupfererz (Malachit) und gediegenes Kupfer in Felsgebieten, Zinnerz selten (Flusssand), gediegenes Gold selten (Flusssand) | **erledigt** | Prüfungen „M2c“ (Erzband nur im Stein und im höheren Gelände, unter 8 % der Spalten) und „M2b–M2d“ (Häufigkeit: Zinnerz 1,2 %, Gold 0,3 % der Zellen von Sand und Kies im Bachbett) | AP2 |
| M2d | Fossilien in Kalk als Fundobjekte; Erdbeben nicht | **erledigt** | Fundart „Fossil“ im Kalkstein (`_t03`); beim Abbau entsteht das Stück: Prüfung „A13 Fossilien sind Fundobjekte“ (`_t06_dig_finds`) | AP2, AP3; Erdbeben gibt es nicht |
| M2e | **D15:** Schwarzstein, Tiefstein und Grundgestein unter dem Gestein; Karten 16 m tiefer | **erledigt** | `data/materials/blackstone.json`, `deepstone.json`, Blocktypen 14 und 15, `geology.json` → `deep`; Prüfungen „D15“ (Schichtaufbau, Abschnitte, jede Spalte: Tiefstein 16–19 Zellen, Schwarzstein 13–19 Zellen, nie in anderer Reihenfolge) und „E9/D15“ (jede Spalte genau 32 Zellen höher, Wasser gleich) | AP2; Funde in den tiefen Schichten gibt es noch nicht |
| M3e | **D16:** Grabtiefe höchstens 3 Blöcke unter dem Standplatz; tiefer nur über Stufen (Treppen in 1.4; Leitern → 1.8, Fahrstuhl → 1.18) | teilweise | Regel `dig.reach_below_cells` = 3, Prüfung „D16 Grabtiefe“ (`_t05_dig`) | Regel in AP3 erledigt; Stufen begehbar und von den Wesen selbst angelegt: AP7, AP8 |
| M3a | Handlungen `dig` und `compact` aktivieren (aus 6B vorbereitet) | **erledigt** | `dig` (AP3) und `compact` (AP4) aktiv: `DigAction`, `CompactAction`, `ACT_dig` und `ACT_earthwork` in `inventions_activated.json`, Posen „dig“ und „compact“ freigegeben; Prüfungen „M3a“ in `_t05_dig` und `_t08_carry_build` | AP3, AP4 |
| M3b | Schüttgut aufnehmen und tragen (Hände), aufschütten, platzieren | **erledigt** | `take_bulk`, `dump_bulk`, `compact`; Prüfungen „M3b Schüttgut aufnehmen“, „A3 Transport …“, „M3b/M4c Bruchstein“ (`_t08_carry_build`) | AP4; Tragen mit den Händen, Behälter → 1.8 |
| M3c | Arbeitsfortschritt je Block: zwei Wesen erzeugen nie doppelte Mengen | **erledigt** | Prüfungen „M3c Arbeit je Zelle“, „A2/M3c Zwei Wesen an derselben Zelle“, „E4 Abgebrochene Arbeit“ | AP3 |
| M3d | Werkzeugeinfluss (Grabstock, Hammer) | **erledigt** | Prüfungen „M3d Werkzeugeinfluss Grabstock“ (Hand 384 Schläge in 312 s, Stab 25 Schläge in 25 s), „M3d Werkzeugeinfluss Hammer“, „M3d Verschleiß“; Tabelle `docs/terrain.md` 3.1 | AP3; „Hammer“ = Stein in der Hand oder Verbund mit Steinkopf |
| M4a | Abbau → Schüttgut mit gleicher Masse | **erledigt** | Prüfungen „M4a Abbau → Schüttgut mit gleicher Masse“, „M4a Zweite Zelle“, „M4a/A12 Massenbilanz des Abbaus“ (13 Zellen aus sechs Materialien, 3.609,4 kg = Haufen + Funde) | AP3 |
| M4b | Verdichten ändert das Volumen, nicht die Masse | **erledigt** | Prüfung „A6/M4b Verdichten ändert das Volumen, nicht die Masse“: 175 kg, lose 0,15625 m³ → Zelle 0,125 m³ | AP4 |
| M4c | Platzieren verbraucht reale Mengen | **erledigt** | Prüfungen „A4/M4c Verbauen verbraucht reale Mengen“, „A4/M4c Platzieren“ | AP4 |
| M5a | Böschungswinkel je Material, Überhänge | **erledigt** | `StabilitySystem`; Prüfungen „M5a/A7 Loses Material rutscht“, „M5a Böschungswinkel je Material“, „M5a/A7 Decke aus Erde“, „M5a Überhänge je Material“ (`_t09_stability`) | AP5 |
| M5b | Tunnel brauchen Abstützung (Holzstützen) | **erledigt** | Handlung `place_prop`, Prüfung „M5b Holzstütze“ | AP5; Wesen setzen Stützen bisher auf Anweisung |
| M5c | Stabilitätsmodell dokumentiert | **erledigt** | `docs/terrain.md` Abschnitt 5, Bild `docs/bilder/alpha14_stabilitaet.png` (`tools/stabilitaet_schnitt.gd`) | AP5 |
| M6 | Gruben, Tunnel und Wasser: Spaltenmodell erweitert, Grundwasser optional, Grenzen gekennzeichnet | **erledigt** | `TideSystem.update_column`, `HydrologySystem.survey`, `EarthworksSystem.dry_void_below_water`; Prüfungen „M6/A10 Grube am See“, „M6/Ü2 Grube am Strand“, „M6/Ü2 Zuschütten“, „M6/E7 Grenze des Wassermodells“ (`_t10_water`); Doku `docs/terrain.md` Abschnitt 6 | AP6; Grundwasser (optional) nicht gebaut – als Grenze dokumentiert |
| M7 | Navigation aktualisiert betroffene Wege; kleine Tunnel bleiben für große Körper unpassierbar | **erledigt** | Standhöhe je Spalte sofort neu, Neuplanung unterwegs; Prüfungen „A8/M7 Wand mit einer Lücke …“, „A8/M7 Große Karte …“, „A9/M7 Schmaler Durchgang und Körpergröße“, „A9/E13 Tunnel“ (`_t11_navigation`); Doku `docs/terrain.md` Abschnitt 7 | AP7; Tunnel für keinen Körper begehbar (E13) |
| M8 | Autonome Nutzung aus eigenem Bedarf: Weg freimachen, Graben, Wall, Grube, Baumaterial gewinnen; Ollama nur Vorschlag | **erledigt** | `DigPlanner` (Freigraben: Treppe aus einer Falle; Erdwall: Grube 1 Block tief + Wand), Ziele „freigraben“/„erdwall“ und Schritte „dig“/„compact“/„goto“ in `WorkSystem`, Option „work:escape“ im Entscheider; Prüfungen `_t12_autonomy` (Lichtung ohne Erdarbeiten, Freigraben 3 Zellen in 87 s, Bedarf Erdwall, Erdwall mit Speichern/Laden, Modellvorschläge abgewiesen); Doku `docs/terrain.md` Abschnitt 8 | AP8; „Weg freimachen“ = sich aus einer Falle befreien; Ollama kann Erdarbeiten nicht vorgeben |
| M9 | Göttermenü: Blockbearbeitung des Spielers als göttlicher Eingriff bzw. Entwicklermodus gekennzeichnet | **erledigt** | Göttermenü: Eingriffe „Block entfernen“/„Block setzen“ (`GodCommands`, `InterventionSystem`, Ereignis `ground_changed`, Bilanz `terrain_totals`); Weltvorschau als „ENTWICKLERMODUS“ gekennzeichnet; Prüfungen `_t13_god_blocks`; Doku `docs/terrain.md` Abschnitt 9 | AP9 |
| M10 | Oberfläche: Materialanzeige beim Zeigen auf Blöcke (Spielerwissen), Arbeitsfortschritt am Block | **erledigt** | Hinweis am Mauszeiger (`LivingWorld._refresh_block_tip`, `EarthworksSystem.block_info`/`block_text`), Balken für den Arbeitsfortschritt (`_refresh_work_marks`, `work_markers`); Prüfungen `_t14_block_ui`; Bild `docs/bilder/alpha14_oberflaeche.png` | AP10; Funde werden nicht verraten |

### 3.2 Abnahme (Roadmap Alpha 1.4; Weltarchitektur §17 Punkte 3–12)
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| A1 | §17.3 Abbau verändert sichtbare Geometrie und Kollision | **erledigt** | Prüfung „A1 Abbau verändert Geometrie und Kollision“ | AP3; Wegsuche nach Abbau: AP7 |
| A2 | §17.4 Zwei Wesen erzeugen aus einem Block nicht doppelte Materialmengen | **erledigt** | Prüfung „A2/M3c Zwei Wesen an derselben Zelle“: 337,5 kg Stein genau einmal | AP3 |
| A3 | §17.5 Transport benötigt Zeit und Tragfähigkeit | **erledigt** | Prüfungen „A3 Tragfähigkeit“, „A3 Transport benötigt Zeit und Tragfähigkeit“: 10,6 kg über 5,5 m in drei Gängen von je rund 9 s | AP4 |
| A4 | §17.6 Platzieren verbraucht reale Mengen | **erledigt** | Prüfungen „A4/M4c …“: mit 164,4 kg im Haufen entsteht keine Zelle Erde (175 kg) | AP4 |
| A5 | §17.7 Abbau, Transport und Wiederaufbau erhalten Masse | **erledigt** | Prüfungen „A5 Massenerhaltung …“ (Ladung in der Hand, nach Transport), Bilanz in „A6“, „A14“ und „Bruchstein“; `EarthworksSystem.ledger()` | AP4; Abweichung 0 kg |
| A6 | §17.8 Verdichtung erhält Masse bei veränderlichem Volumen | **erledigt** | Prüfung „A6/M4b …“ | AP4 |
| A7 | §17.9 Instabile Bereiche reagieren nach dem dokumentierten Modell | **erledigt** | Prüfungen „A7 …“ in `_t09_stability`: Rutschen, Einsturz, Spielstand, „A7 Einsturz gefährdet Wesen“ (Schaden am Rumpf 0,15) | AP5 |
| A8 | §17.10 Terrainänderungen aktualisieren Wege | **erledigt** | „A8/M7 Wand mit einer Lücke …“ (Wesen plant unterwegs neu und kommt an), „A8/M7 Große Karte (hierarchische Suche) …“, „E12/D16 Grube … ohne Treppe / Treppe aus zwei Stufen“ | AP7 |
| A9 | §17.11 Kleine Tunnel bleiben für große Körper unpassierbar | **erledigt** | „A9/M7 Schmaler Durchgang und Körpergröße“ (groß nicht durch 1 Spalte), „A9/E13 Tunnel“ | AP7; E13 |
| A10 | §17.12 Wasser verhält sich innerhalb seines dokumentierten Modells konsistent | **erledigt** | `_t10_water`: Wassermenge beim Graben und Zuschütten unverändert, Buchungsfehler des Wasserkreislaufs nahe null, Spielstand gleich (Wasserstände, Pegel, Buchungen), Konsistenzprüfung ohne Befund | AP6 |
| A11 | Geologie reproduzierbar (gleicher Startwert → gleiche Schichten und Funde) | **erledigt** | Prüfungen „A11“: gleiche Geologiewörter und Zellen, anderer Startwert andere Geologie; Streuwert mit Festwerten, gleich auf Godot 4.7.2 und 4.5 | AP2 |
| A12 | Erz, Ton, Sand und Feuerstein abbaubar und als Material vorhanden | **erledigt** | Prüfungen „A12 …“ in `_t06_dig_finds`: Haufen aus Sand, Ton, Kalkstein, Erzgestein; Stücke Feuerstein, Malachit, gediegenes Kupfer, Ocker | AP3 |
| A13 | Fossilien sind Fundobjekte | **erledigt** | Prüfung „A13 Fossilien sind Fundobjekte“ | AP3 |
| A14 | Abbau im Spielstand erhalten | **erledigt** | Abbau: `_t07_dig_save`, `_t06`; Bau: Prüfungen „A14 Bau im Spielstand erhalten“ und „A14 Nach dem Laden abladen“ (`_t08_carry_build`) | AP3, AP4 |
| A15 | 50 Wesen mit Grabtätigkeit ohne Leistungseinbruch | **erledigt** | Prüfung „A15/Ü4 50 Wesen auf ‚Weite Landschaft‘ …“ (`_t15_dig_load`): gleiche Welt mit und ohne Erdarbeiten über 60 s – Ø 6,60 ms → 7,57 ms je Takt (+0,97 ms; Grenze +25 % bzw. +2 ms, unter 16,7 ms), Modul „Erdarbeiten“ 0,007 ms | AP11; Messung auf dem Prüfrechner (2 Kerne, kein Grafikchip), Software ohne Darstellung |
| A16 | „Lichtung“ verhaltensgleich zu Alpha 1.3 (E1) | **erledigt** | Prüfsummen „Lichtung“ nach jedem Arbeitspaket und im Lieferstand identisch mit Alpha 1.3 (Spiel, Testwerkstatt, Werkzeugkette) | alle AP |

### 3.3 Übernommen aus Alpha 1.3 (`docs/plan_alpha_1_3.md` Abschnitt 6) und früher
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| Ü1 | P1: Bevölkerung verhungert ohne nachwachsende Nahrung | offen | – | → 1.5; Entscheidung des Nutzers steht aus |
| Ü2 | P4, P6: Gezeitengebiet, Gewässer des Wasserkreislaufs und Gewässernähe nach Geländeänderungen neu bestimmen | **erledigt** | „Ü2/E7 Gezeitengebiet folgt dem Gelände“ (500 Änderungen = Neuberechnung), „Ü2 Lagune“, „Ü2 Wall am Strand“, „Ü2 Gezeitengebiet und Rutschen zusammen“, „Ü2 Wasserkreislauf misst nach“ (Gewässernähe neu), „A14/Ü2 Spielstand …“ (zweimal) | AP6 |
| Ü3 | P11: Strand ohne eigenes Material (Sand) | **erledigt** | Prüfung „Ü3/E10 Strand der Insel“: Meeresgrund 27.603/27.603 und Strand 4.882/4.882 Spalten Sand, Hochland 0/3.123; Bild `docs/bilder/alpha14_geologie.png` | AP2 |
| Ü4 | P10: Leistung – rund 3 ms je Takt außerhalb der Module, fließende Bäche halten Wasserspalten aktiv | **erledigt** (soweit Grabtätigkeit) | Messung in `_t15_dig_load`: Zuwachs durch 20 grabende Wesen +0,97 ms, davon Handlungen +0,3 ms, Wahrnehmung von Gegenständen (neue Grabstöcke) +0,34 ms, Erdarbeiten 0,007 ms, Wasser ±0; längste Takte (rund 240 ms) gleich ohne Erdarbeiten – sie stammen aus dem Streamen und dem Aufbau der Navigationscluster (Ü11) | AP11; der Rest von P10 (Zeit außerhalb der Module, aktive Bachspalten) bleibt Kandidat |
| Ü5 | P7: Verhalten der Wesen am Strand über viele Gezeiten nicht verifiziert | offen | – | Beobachtung, sobald Wesen länger leben (1.5) |
| Ü6 | P2, P3: Wasserhaushalt der Wesen, Eis auf Gewässern | offen | – | → 1.5 bzw. später |
| Ü7 | P5: Beobachtungslauf über ein ganzes Spieljahr | offen | – | → 1.5 |
| Ü8 | P8: Inselwelt (D13 b) | offen | – | → 1.17 |
| Ü9 | 1.2 O13, O14: Einbahn-Spalten im Hügelland, Klettern und Graben | **erledigt** | O13: symmetrische Diagonalregel (AP7, 3.203 → 0); Graben zum Befreien: „M8/Ü9/E12 Eingeschlossen in einer Grube …“ (AP8) | AP7, AP8 |
| Ü10 | 1.2 O12: eigene Bodentypen Schlamm und Pilzboden | offen | – | in AP1 geprüft: beide hängen an Feuchte und Bewuchs → 1.5 |
| Ü11 | 1.2 O7, O8: Spitzen beim Bau der Navigationscluster, neues Spiel großer Karten im Hauptthread | offen | – | Kandidaten, nicht Teil von 1.4 |
| Ü12 | Nicht verifiziert – Test beim Nutzer: Grafikkarte, Windows-Build, Bedienung von Hand, Ollama | offen | – | bleibt beim Nutzer |

### 3.4 Querschnitt und Lieferung
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| Q1 | Prüflinge Format 6 aus **unverändertem** Alpha-1.3-Code (Lichtung, Werkstatt, Werkzeugkette, Insel) mit Ladeprüfung | **erledigt** | `tests/fixtures/save_v6_alpha13*.json` (4 Prüflinge), `TestTerrain._t01_fixtures_alpha13` (16 Prüfungen) | AP0 |
| Q2 | Prüfsummen „Lichtung“ nach jedem Arbeitspaket | **erledigt** | Abschnitt 5; nach jedem Arbeitspaket gleich | alle AP |
| Q3 | Vollständige Tests 4.7.2 und 4.5, Szenenstarts, Python-Tests bei der Lieferung | **erledigt** | 1.062/1.062 auf 4.7.2 (1.729,3 s) und 4.5 (1.750,2 s), Szenen 10/10, Python 39/39 (`docs/test_results.md`) | AP12 |
| Q4 | Versionsvergleich gegen `version/alpha-1.3`, jede Entfernung begründet | **erledigt** | `reports/versionsvergleiche/versionsvergleich_alpha-1.3_zu_alpha-1.4.md`: nichts entfernt, vier geänderte Prüftexte begründet | AP12 |
| Q5 | Definitionsfingerabdruck `alpha-1.4` | **erledigt** | `SaveSchema.SHIPPED_DEFINITIONS["alpha-1.4"]` | AP12 |
| Q6 | Neues Fachdokument `docs/terrain.md` (Materialien, Geologie, Abbau, Stabilität, Wasser, Grenzen) | **erledigt** | Abschnitte 1 (Bodenmaterialien), 2 (Geologie), 3 (Abbau), 4 (Tragen, Abladen, Verbauen), 5 (Stabilität), 6 (Gruben, Tunnel und Wasser), 7 (Wege), 8 (Wesen graben von sich aus), 9 (Göttermenü), 10 (Anzeige) | ab AP1 laufend |
| Q7 | Doku: README, CHANGELOG, HANDOVER, Roadmap, `docs/test_results.md`, `docs/architecture.md`, `docs/save_format.md`, `docs/implementation_status.md` | **erledigt** | README, CHANGELOG, HANDOVER, Roadmap (Status, Änderungsprotokoll), `docs/test_results.md`, `docs/architecture.md`, `docs/implementation_status.md`, `docs/save_format.md` | AP12 |
| Q8 | Leitlinie nachziehen (+42 laut Alpha-Plan) | **erledigt** | A 100 → 133 (+33 statt +42: Stollen und Schüttgut im Behälter auf 1.8 verschoben, Roadmap-Änderungsprotokoll) | AP12 |
| Q9 | ZIP, Windows-Build, Bilder; am Ende jedes Abschnitts ein Bild für den Nutzer (D11) | **erledigt** | Bilder je Abschnitt (`docs/bilder/alpha14_*.png`), ZIP und Windows-Build bei der Lieferung | alle AP |

## 4. Arbeitspakete
Jedes AP endet mit: neuen Prüfungen für das Neue (`tests/test_terrain.gd`, Einzelstart `tools/run_terrain_tests.gd`), vollständigem Testlauf auf einer Kopie (`tools/volllauf_schnappschuss.sh`), Prüfsummen „Lichtung“, Status in Abschnitt 3, CHANGELOG, Protokollzeile, Push auf `wip/alpha-1.4`, einem Bild für den Nutzer.

| AP | Inhalt | Voraussetzung | Status | Lauf / Commit |
|---|---|---|---|---|
| AP0 | **Ausgangsbasis:** Bestandsprüfung (Abschnitt 1), Prüflinge Format 6 aus Alpha 1.3 mit Ladeprüfung (Q1), dieser Plan | – | **erledigt** (19.12.2026) | Chat; Ausgangstests = Lieferläufe 1.3 (934/934 auf beiden Versionen), Prüflinge 16/16 |
| AP1 | **Blockmaterialien** (M1): Materialdateien mit Quellen, neue Blocktypen (E2), Masse je Zelle aus dem Material | AP0 | **erledigt** (19.12.2026) | Chat; Gelände-Tests 25/25, Modultests 71/71, Prüfsummen gleich; Volllauf siehe Protokoll |
| AP2 | **Geologie im Generator** (M2, A11, Ü3): Geologieprofile je Vorlage, Schichten, Tonlinsen, Sand an Ufern, Einschlüsse (E3); „Lichtung“ unverändert | AP1 | **erledigt** (19.12.2026) | Chat; Gelände-Tests siehe Protokoll, Prüfsummen gleich; Bild `docs/bilder/alpha14_geologie.png` |
| AP3 | **Abbau** (M3a, M3c, M3d, M4a, A1, A2, A12–A14): Handlung `dig`, Arbeitsfortschritt je Block (E4), Werkzeugeinfluss, Schüttgut mit gleicher Masse, Funde | AP2 | **erledigt** (20.12.2026) | Chat; Gelände-Tests und Volllauf siehe Protokoll; Bild `docs/bilder/alpha14_abbau.png` |
| AP4 | **Tragen, Aufschütten, Platzieren, Verdichten** (M3b, M4b, M4c, A3–A6): Haufen (E5), Teilmengen nach Tragfähigkeit, Zelle füllen, `compact` | AP3 | **erledigt** (20.12.2026) | Chat; Gelände-Tests und Volllauf siehe Protokoll; Bild `docs/bilder/alpha14_erdbau.png` |
| AP5 | **Stabilität und Einsturz** (M5, A7): Böschungswinkel, Spannweite von Erddecken, Holzstützen (E6) | AP4 | **erledigt** (20.12.2026) | Chat; Gelände-Tests und Volllauf siehe Protokoll; Bild `docs/bilder/alpha14_stabilitaet.png` |
| AP6 | **Gruben, Tunnel und Wasser** (M6, A10, Ü2): Gruben laufen voll, Grenzen gekennzeichnet, Gezeitengebiet und Wasserkreislauf folgen dem Gelände (E7) | AP3 | **erledigt** (20.12.2026) | Chat; Bild `docs/bilder/alpha14_wasser.png` |
| AP7 | **Navigation** (M7, A8, A9, Ü9): Wege nach Geländeänderung, Tunnel und Körpergröße | AP3 | **erledigt** (20.12.2026) | Chat; Bild `docs/bilder/alpha14_wege.png` |
| AP8 | **Autonome Nutzung** (M8): Weg freimachen, Baumaterial gewinnen, Grube, Wall über Arbeits- und Entscheidungssystem (E8) | AP4, AP7 | **erledigt** (20.12.2026) | Chat; Bild `docs/bilder/alpha14_erdarbeit.png` |
| AP9 | **Göttermenü und Entwicklermodus** (M9): Blockbearbeitung des Spielers gekennzeichnet | AP3 | **erledigt** (20.12.2026) | Chat; Bild `docs/bilder/alpha14_goetter_bloecke.png` |
| AP10 | **Oberfläche** (M10): Material beim Zeigen auf einen Block, Arbeitsfortschritt am Block | AP3 | **erledigt** (20.12.2026) | Chat; Bild `docs/bilder/alpha14_oberflaeche.png` |
| AP11 | **Leistung** (A15, Ü4): 50 Wesen mit Grabtätigkeit, Messung je Modul | AP8 | **erledigt** (20.12.2026) | Chat; Messung in den Gelände-Tests (kein eigenes Bild – Zahlen im Protokoll) |
| AP12 | **Abnahme und Lieferung** (Q3–Q9) | alle | **erledigt** (20.12.2026) | Lieferläufe 1.062/1.062 auf 4.7.2 und 4.5, Szenen 10/10, Python 39/39, Versionsvergleich, Leitlinie A 133 |

## 5. Vergleichsläufe „Lichtung“ (E1)
Sollwerte wie in `docs/plan_alpha_1_3.md` Abschnitt 5 (unverändert seit Alpha 1.2):

| Lauf | Prüfsumme nach 120 s |
|---|---|
| `tools/state_hash.gd -- 120 spiel` | `8a47aa1594d43d4b77048e00` |
| `tools/state_hash.gd -- 120 werkstatt` | `dfcaaad48d16ffd95d1ff9b5` |
| `tools/state_hash.gd -- 120 kette` | `590346b6a35bfeae34110cce` |

Bestätigt auf dem Lieferstand von Alpha 1.3 (19.12.2026), nach AP0 bis AP11 und im Lieferstand.

## 6. Offene Punkte
Wird mit den Arbeitspaketen gefüllt.

| Nr. | Punkt | Wohin |
|---|---|---|
| O1 | Tunnel sind für keinen Körper begehbar (eine Oberfläche je Spalte, E13); mehrstöckige Wegsuche | 1.8 (mit der Leiter) |
| O2 | Hohlräume unter festem Boden führen kein Wasser (E7); kein Grundwasser | später (Wassermodell) |
| O3 | Wasser in einer Grube, die nur über einen Tunnel mit dem Meer verbunden ist, steigt nicht mit der Flut | später (Wassermodell) |
| O4 | „Weg freimachen“ heißt in 1.4: sich aus einer Falle befreien (eingeschlossen). Ein Ziel, das hinter einer Stufe liegt (Nahrung auf einem Absatz), führt noch nicht zum Graben, sondern zu einem anderen Ziel | später (mit Zielplanung) |
| O5 | Erdarbeiten aus eigenem Bedarf kennen zwei Anlässe (Freigraben, Erdwall); Gräben, Dämme gegen Wasser und Lehmgewinnung für Töpfe folgen mit ihren Zwecken | 1.10 (Keramik), 1.12 (Bauen) |
