# Speicherformat (Formatversion 6, seit Alpha 1.1; unverändert in Alpha 1.2)

Dateien: `scripts/persistence/save_manager.gd`, `save_schema.gd`, `save_migrations.gd`.

## Format 6 auf einen Blick (Alpha 1.1)
Die Datei besteht weiter aus Kopfzeile + Nutzdaten (siehe „Dateiaufbau“). Neu ist der **Aufbau der Nutzdaten**:

```
{
  "format_version": 6,
  "meta":    { game_version, definitions (Fingerabdruck), saved_at_real, map_id, seed, module_order, migrations },
  "modules": { "<modul-id>": { "v": <Abschnittsversion>, … }, … },
  "regions": { "main": { "v": 1, map_id, seed, generator, generator_version, cell_size_m, size, chunk_size,
                         base_hash, current_hash, changed_cells, chunks: { "cx,cy,cz": {n, bytes, data} },
                         water_b64, water_total_m3, world_objects } }
}
```

**Generator-Version der Region (Alpha 1.4):** `generator` und `generator_version` nennen, womit das Grundgelände erzeugt wurde. Der Generator `landschaft_v1` hat die Versionen 1 (bis Alpha 1.3, ohne Geologie) und 2 (mit Geologie, `docs/terrain.md` Abschnitt 2). Beim Laden wird die Welt mit der Version **der Region** erzeugt – eine Region aus Version 1 bleibt ohne Geologie, ihr Grundgelände ist genau das gespeicherte (`base_hash`), und beim erneuten Speichern bleibt sie Version 1. Eine Version, die der Generator nicht mehr kennt, wird wie bisher abgewiesen. Das Format ist unverändert 6; es gibt keine Migration.

| Abschnitt (Modul) | Inhalt (Schlüssel wie bis Format 5) |
|---|---|
| `core` | `time_s`, `tick_count`, `registry_next_id`, `sim_rng`, `dev_mode`, `population_initial`, **`rng_streams`** (Zufallsströme je Modul, neu) |
| `actors` | `creatures` (jedes Wesen als Ganzes: Körper, Stoffwechsel, Geist, Pläne, praktisches Wissen), `observation_stats` |
| `actions` | `actions` (laufende Handlungen, Zähler, letzte 50 Ergebnisse) |
| `ecology.food` | `foods`, `items`, `ledger`, `food_rng`, `next_refill_t`, `refill_enabled` |
| `technology` | `material_pieces`, `assemblies`, `heaters`, `experiments`, `thermal` |
| `settlement` | `storages`, `structures` |
| `work` | `work`, `workshop` |
| `social` | `social` |
| `god` | `interventions` |
| `communication` | `communication`, `ai_note` |
| `sim.zones` (Alpha 1.2, optional) | `zones`: `active`, je Wesen Zone, aufgelaufene Zeit, nächster Takt; angehobene Bereiche (`raises`) |
| `mind.exploration` (Alpha 1.2, optional) | `exploration`: Raster (`area_m`, `nx`, `nz`), je Wesen Gebiete (Base64, 0 unbekannt / 1 mitgeteilt / 2 gesehen), Orte, Stand des Hörensagens |

| `time.sky` (Alpha 1.3, optional) | `climate_profile` (`gleichmaessig` oder `jahreslauf`), `calendar` (Tage je Jahreszeit, Namen der Jahreszeiten, Starttag), `sky` (Breite, Achsneigung, Mondumlauf, Werte für Licht und Sterne) – die Werte **dieser Welt** |
| `world.climate` (Alpha 1.3, optional) | `exact_b64` (ab Alpha 1.9, optional: alle Zahlen des Abschnitts je Unterabschnitt als Float64-Bytes, Schlüssel aufsteigend; ersetzt beim Laden die gelesenen Zahlen, wenn sie zum Text passen), `temperature` (Werte des Temperaturmodells), `weather` (Wetterlage, Bewölkung, Regen, Wind, Zähler, nächster Wechsel), `hydro` (Werte, Bodenfeuchte je Rasterzelle als Base64, Schneedecke, Buchung), `organisms` (Wirkung der Temperatur auf Lebewesen); nur auf Karten mit Meer zusätzlich `tide` (Werte, Stelle im Durchgang, Buchung) |
| `mind.sky` (Alpha 1.3, optional) | `sky_sense`: je Wesen letzte Wahrnehmung von Himmel und Wetter und Zähler für die Vermutungen |
| `world.terrain` (Alpha 1.4, optional) | Erdarbeiten: `dig_work` (Arbeitsfortschritt je Zelle), `dig_finds_taken` (Zellen, deren Fund geborgen ist), `dig_totals` (Erdbuch), `dig_build` (Fortschritt beim Verdichten), `dig_unstable` (vorgemerkte Spalten der Stabilität), `dig_props` (Holzstützen), `dig_stability_totals`. Die Schlüssel beginnen alle mit `dig_`, weil `SaveManager.flat` alle Abschnitte nebeneinanderlegt |
| `ecology.plants` (Alpha 1.5, optional) | Ökosystem, Schlüssel `eco_*`: Profil, Raster, Bodenstickstoff, Streu und Streustickstoff (Base64, Float64), Pflanzen, nächste ID, letzter Abschnitt, Schritte, Nahbereich (Base64), Buchung, Anfangsbestand, Samenbank, Zufallsstrom, Todesursachen; nur wenn je eingeschaltet: `eco_sandbox`, `eco_sandbox_log`. Im Profil `statisch` nur `{"eco_profile": "statisch"}` |
| `ecology.fish` (Alpha 1.5.1, optional) | Fischbestand: `fish_on`, `fish_stock` (je Gewässer [ID, Bestand kg]; die Gewässer selbst werden beim Laden aus dem Wasser der Ausgangslage neu bestimmt), `fish_book` (Zuwachs, Tod, Fang), `fish_start_kg`, `fish_done_h` (letzte gerechnete Spielstunde), `fish_skill` (je Wesen [ID, Versuche, Fänge]). Im Profil `statisch` nur `{"fish_on": false}` |
| `bio.tree` (Alpha 1.6, optional) | Lebensbäume: `tree_on`, `tree_trees` (Vorrat, Krone, Plätze mit Keimlingen und Bauplan, Beet, Buchungen), `tree_lineage` (Abstammung), `tree_projects` (Gründungsprojekte mit gezählten Opfern), `tree_next_project`, `tree_done_h`, `tree_born`, `tree_founders`, `tree_food_n` (Stickstoff in geernteter Nahrung). Im Profil `statisch` nur `{"tree_on": false}` |

Module ohne Zustand (`technology.tools`, `life`, `mind.perception`, `technology.perception`, `mind.decision`, ab Alpha 1.2 auch `world.water` – die Wassermengen stehen weiter in der Region, `water_b64`) schreiben keinen Abschnitt. `time.sky` schreibt seit Alpha 1.3 einen (Zeile oben).

**Alpha 1.8:** Die Formatversion bleibt **6**, keine Migration. Neu und nur geschrieben, wenn belegt: an Stücken `lithic` (Kanten, Narben, Spitze, Politur, Bohrlöcher, Farbe; bei Schnur, Korb, Matte und Netz Qualität und Reißkraft) und die Formen `flake`, `cord`, `basket`, `mat`, `net`; im Abschnitt `technology` `chronicle` (Einträge der Erfindungs-Chronik) und `ladders` (aufgestellte Leitern mit ihren zwei Spalten; der Weg wird beim Laden wiederhergestellt); bei den Wesen in `mind.tech` Bedarfe (`needs`), Wurfübung und Vorratsgänge, in `mind.social` die Bemalung (`paint`). Prüflinge aus 1.7 laden unverändert (`tests/test_save_fixtures.gd`).

**Alpha 1.9:** Die Formatversion bleibt **6**, keine Migration. Neu und nur geschrieben, wenn belegt: der Abschnitt `ecology.animals` (Tiere, Kadaver, Herden; je Tier `taste` und `no_way`), am Lebensbaum `minerals` und verblassende Merkmale, im Hauptbuch `animal_eaten_kg` und `from_carcass_kg`, bei den Wesen gemerkte Angreifer, Jagdzähler und Kleidung. Die Ruheschwelle des Wassermodells (`world.climate.hydro.params.rest_mm`) wird beim Laden aus der jetzigen Konfiguration genommen, weil sie zur Rechnung gehört und nicht zur Welt. Prüflinge aus 1.8 laden unverändert (`tests/test_save_fixtures.gd`).

**Alpha 1.10:** Die Formatversion bleibt **6**, keine Migration. Neu und nur geschrieben, wenn belegt: der Abschnitt `technology.fire` (laufende Feuer brennen nach dem Laden weiter), an Portionen `cooked`, im Hauptbuch `cooking_loss_kg`, in der Wärmebilanz `fire_energy_j`. Prüflinge aus 1.9 laden unverändert (`tests/test_save_fixtures.gd`).

**Alpha 1.7:** Die Formatversion bleibt **6**. Neu in `bio.tree`: `base_genes` und `traits` je Baum, Keim-Plätze mit Genen, Quellen, Mutationen (ein Baum aus 1.6 bekommt beim Laden den Grundbauplan eines neuen Spiels). Neu bei den Wesen, nur wenn belegt: `mind.looks` (Gewohnheitsbild, Selbstbild), `mind.relations[id].regard` und `.shown_me`, Körperteile vom Typ `inlay` (`slot`, `shield`, `wear`). Wesen mit Prothesen aus Spielständen bis 1.6: `energy_capacity_j` und `nutrient_capacity_g` werden auf das lebende Gewebe umgerechnet, der Überschuss ist `overflow`. Geprüft mit echten Prüflingen aus 1.6 (`save_v6_alpha16*.json`, darunter `save_v6_alpha16_prothese.json`).

**Alpha 1.6:** Die Formatversion bleibt **6**, keine Migration. Neu: der optionale Abschnitt `bio.tree` (oben); Wesen mit Geburt, Baum, Generation und Jugendzeit nur, wenn gesetzt; `eco_book` mit `n_returned`. Spielstände aus 1.5.1 laden ohne Nachwuchs. Geprüft mit echten Prüflingen (`tests/test_save_fixtures.gd`).

**Alpha 1.5.1:** Die Formatversion bleibt **6**, keine Migration. Neu: der optionale Abschnitt `ecology.fish` (oben); optionale Felder nur, wenn es etwas zu speichern gibt: `ecology.food` → `ledger`: `caught_kg` (gefangener Fisch), `spoiled_kg` (verdorbener Vorrat); `settlement` → `storages[]`: `kind` (nur bei `"nahrung"`); im Abschnitt `ecology.plants` ist ein leerer Nahbereich `eco_near_b64 = ""` (Plan 1.5, O8). Ein Spielstand aus Alpha 1.5 lädt unverändert: ohne `ecology.fish` gibt es auf seiner Karte keine Fische (`fish_on` fehlt → aus), so wie gespeichert. Geprüft mit echten Prüflingen aus Alpha 1.5 (`tests/fixtures/save_v6_alpha15*.json`; `TestFoodSupply._t01_fixtures_alpha15`).

**Alpha 1.5:** Die Formatversion bleibt **6**, es gibt **keine Migration**. Neu ist der optionale Abschnitt `ecology.plants` (oben). Ein Spielstand ohne diesen Abschnitt (alles bis Alpha 1.4) lädt im Profil **`statisch`** – die Nahrung wächst nicht nach, so wie er gespeichert wurde, auch wenn seine Kartenvorlage inzwischen `kreislauf` vorgibt. Geprüft mit echten Prüflingen aus Alpha 1.4 (`tests/fixtures/save_v6_alpha14*.json`: Lichtung, Weite Landschaft mit Blockeingriffen und laufendem Erdwall, Insel mit Gezeiten; `TestEcology._t01_fixtures_alpha14`). Optionale Felder nur, wenn es etwas zu speichern gibt: `ecology.food` → `ledger`: `grown_kg`, `to_litter_kg`; `god` → `interventions.sandbox` (Sandbox-Ergänzungen je Art). Zahlen laufen über JSON und werden nicht immer bitgenau zurückgelesen: ein geladener Spielstand rechnet gleich bis auf Rundung weiter (relativ 10⁻¹²); die Raster stehen bitgenau als Base64 im Spielstand. `ecology.json` gehört zum Definitionsfingerabdruck.

**Alpha 1.4:** Die Formatversion bleibt **6**, es gibt **keine Migration**. Neu ist der optionale Abschnitt `world.terrain` (oben); abgebaute und gebaute Zellen stehen wie bisher als Chunk-Deltas in der Region, Schüttgut als Materialstücke (Form „heap“). Dazu optionale Felder, die nur geschrieben werden, wenn es etwas zu speichern gibt – ältere Spielstände bleiben damit Byte für Byte gleich: `world.climate` → `hydro`: `bodies_b64` (geänderter Bestand der Gewässer), `survey_cols`, `survey_left` (laufendes Nachmessen), `sea_pending` (noch nicht übernommene Änderungen des Gezeitengebiets); `work` → `last_wall_t` (Abklingzeit des Erdwalls); `god` → `interventions.terrain` (Bilanz der Blockeingriffe). Beim Laden wird das Gezeitengebiet auf dem **geladenen** Gelände bestimmt (vor dem Wasserkreislauf). Eine Region nennt ihre Generator-Version; Regionen aus Alpha 1.3 entstehen mit Version 1 (ohne Geologie, alte Größe) neu.

**Alpha 1.3:** Die Formatversion bleibt **6**, es gibt **keine Migration**. Neu sind die drei optionalen Abschnitte oben. Ein Spielstand ohne `time.sky` (alles bis Alpha 1.2) lädt im Klimaprofil **`gleichmaessig`** – ohne Jahreszeiten, Wetter und Wasserkreislauf, also so, wie er gespeichert wurde, auch wenn seine Kartenvorlage inzwischen `jahreslauf` vorgibt. Geprüft mit echten Prüflingen aus Alpha 1.2 (`tests/fixtures/save_v6_alpha12*.json`: Lichtung, Testwerkstatt, Testszene Werkzeugkette, Waldtal; `TestClimate._t05_fixtures_alpha12`, Datum im Spielstand `_t04_save_date`). Das Gezeitengebiet einer Karte mit Meer entsteht beim Laden neu aus dem Gelände; gespeichert wird nur der Zustand der Gezeiten.

**Alpha 1.2:** Die Formatversion bleibt **6**, es gibt **keine Migration**. Neu sind nur die zwei optionalen Abschnitte oben (ältere Spielstände laden mit dem Startzustand dieser Module) und bei gestreamten Welten die Felder `hash_mode` und `changed_store_chunks` in der Region (siehe Regeln). Spielstände aus Alpha 1.1 (echte Prüflinge `tests/fixtures/save_v6_alpha11*.json`) und Format 1–5 laden unverändert; `SHIPPED_DEFINITIONS` enthält jetzt v0.6.1, alpha-1.1 und alpha-1.2.

**Regeln:**
- **Abschnittsversion je Modul** (`"v"`). Beim Laden hebt jedes Modul seinen Abschnitt selbst an (`SimModule.migrate_section`). Die Formatversion 6 bleibt, solange der Kopf sich nicht ändert.
- **Neues Modul, alter Spielstand:** Fehlt der Abschnitt eines Moduls, das seinen Abschnitt als optional kennzeichnet (`section_optional`), lädt der Spielstand mit dem Startzustand dieses Moduls. Es wird nichts erfunden.
- **Kein Teil-Laden:** Abschnitt eines unbekannten Moduls (`unknown_module`), neuere Abschnittsversion (`newer_format`), fehlender Pflichtabschnitt (`invalid`) → der Spielstand wird abgewiesen, bevor irgendetwas geladen ist. Abschnitte werden zuerst alle geprüft und angehoben, dann geladen.
- **Chunk-Deltas:** In der Region stehen nur die gegenüber dem Generator geänderten Zellen, je Chunk als Paare (lokaler Index, Typ), 32-Bit, mit Deflate gepackt und als Base64 abgelegt. Das Grundgelände entsteht beim Laden aus Kartenvorlage + Startwert + Generatorversion; `base_hash` muss stimmen (sonst `world_mismatch`), nach dem Anwenden auch `current_hash`.
- **Ladereihenfolge** (`SimModule.load_order`): Region → `core` → `ecology.food` → `ecology.plants` (Alpha 1.5, direkt nach den Nahrungsquellen, an die es seine Pflanzen bindet) → `ecology.fish` (Alpha 1.5.1) → `ecology.animals` (Alpha 1.9) → `actors` → `technology` → `settlement` → `work` → `social` → `communication` → `god` → `actions`; danach Nacharbeit (`after_load`): nächste freie ID, Pläne der KI, Wärmekontakte und laufende Versuche, Arbeitsketten, Gehaltenes und Positionen; zuletzt die Konsistenzprüfung.
- **Flache Sicht:** `SaveManager.snapshot(life)` bzw. `SaveManager.flat(document)` liefert alle Abschnitte nebeneinander unter den alten Schlüsseln (`creatures`, `foods`, `simulation`, `world` …) – für Vergleiche, Tests und das Menü.
- **Definitionen:** Der Fingerabdruck umfasst jetzt auch `data/maps/`. Ein Spielstand wird geladen, wenn sein Fingerabdruck dem aktuellen entspricht **oder** dem einer ausgelieferten Vorversion (`SaveSchema.SHIPPED_DEFINITIONS`: v0.6.1, alpha-1.1 …). Unbekannte Fingerabdrücke bedeuten veränderte Definitionen → abgewiesen (`definitions_changed`) wie bisher.
- **Gestreamte Welten (Alpha 1.2, AP5):** Bei Welten eines Chunk-Generators (`landschaft_v1`) steht in der Region zusätzlich `"hash_mode": "profil+chunks"` und `changed_store_chunks`. Dann gilt: `base_hash` = Prüfsumme des **Säulenprofils** direkt nach der Erzeugung (beschreibt das Grundgelände zellgenau, `VoxelData.profile_hash`), `current_hash` = Prüfsumme der **abweichenden Speicher-Chunks** (16³, aufsteigend nach Index; `RegionStore.store_chunks_hash`). Beim Speichern werden nur die seit der Erzeugung geänderten Speicher-Chunks (geladen oder zurückgelegt) mit der Generatorausgabe ihrer Spalte verglichen (`RegionStore.deltas_streamed`) – ohne dichte Kopie der Welt und **ohne etwas zu laden**. Die Chunk-Deltas haben denselben Aufbau wie bei der Lichtung (Schlüssel = Darstellungs-Chunk `chunk_size`). Beim Laden werden nur die betroffenen Spalten geladen und die Zellen gesetzt (`apply_deltas_streamed`; erst alles geprüft, dann geschrieben). Eine Region mit `hash_mode`, deren Welt nicht gestreamt ist (oder umgekehrt), wird abgewiesen (`world_mismatch`). Regionen ohne `hash_mode` (Lichtung, alle Spielstände bis Alpha 1.1) laden unverändert. Abschnittsversion bleibt 1: das Feld ist neu und nur bei Welten vorhanden, die es vor Alpha 1.2 nicht gab.
- **Alte Welten behalten ihre Größe:** Weicht die gespeicherte Größe von der Vorlage ab, wird der Spielstand abgewiesen (`world_mismatch`), nie skaliert. Eine ausdrückliche Erweiterung bestehender Welten gibt es in Alpha 1.2 noch nicht (Plan E13, → Alpha 1.17).
- **Eine Datei (Plan E12):** Kopf, Abschnitte und Region liegen weiter in einer Datei. Der in der Roadmap (8.8) skizzierte Ordner mit einer Datei je Region und Chunk ist für Alpha 1.2 begründet zurückgestellt: Es werden ohnehin nur geänderte Chunks gespeichert (Standardkarte mit 14 geänderten Zellen: Speichern 0,1 s); der Ordner lohnt erst mit mehreren Regionen (Alpha 1.17). Den größten Teil der Datei einer großen Welt macht heute das Wasser aus (`water_b64`, alle Spalten; Standardkarte 82.944 × 8 Bytes ≈ 0,86 MB Base64) – das gehört zu AP7 (Wasser mit aktiven Spalten).

Die folgenden Abschnitte beschreiben Schreiben, Laden und Ladeverhalten; sie gelten unverändert. Wo dort von Feldern der Datei die Rede ist (`creatures`, `world` …), stehen diese seit Format 6 in den oben genannten Abschnitten.

## Ablage
- Spielstand: `user://saves/spielstand.json`. Unter Windows liegt `user://` bei `%APPDATA%\Godot\app_userdata\Pflanzenwesen\`.
- Vorherige gültige Speicherung: `user://saves/spielstand.json.bak`.
- Während des Schreibens entsteht kurz `spielstand.json.tmp`.

## Dateiaufbau
```
Zeile 1:  {"magic":"pflanzenwesen_save","format_version":1,"sha256":"<Prüfsumme Zeile 2>","bytes":…}
Zeile 2:  Nutzdaten als JSON (Schlüssel sortiert, volle Gleitkommagenauigkeit)
```
Die Prüfsumme deckt abgeschnittene und veränderte Dateien auf.

## Schreiben
1. Die Momentaufnahme entsteht **zwischen zwei Takten**. Während eines Takts wird Speichern abgewiesen (`LifeSimulation.stepping`).
2. Die Daten werden in die `.tmp`-Datei geschrieben, die danach **erneut gelesen und vollständig geprüft** wird (Kopfzeile, Prüfsumme, Pflichtfelder).
3. Die bisherige `spielstand.json` wird zu `.bak`. Eine ältere `.bak` wird vorher entfernt.
4. Die `.tmp`-Datei wird in `spielstand.json` umbenannt.

Scheitert Schritt 2, bleibt die alte Datei unberührt. Scheitert Schritt 4, liegt die vorherige Speicherung als `.bak` vor.

## Inhalt
| Feld | Inhalt |
|---|---|
| `format_version` | Speicherformat (5) |
| `game_version` | Programmversion (`application/config/version`) |
| `definitions` | Fingerabdruck aller Definitionsdateien: Gesamt-SHA-256 + SHA-256 je Datei |
| `saved_at_real` | reale Uhrzeit – **nur zur Anzeige** |
| `simulation` | Simulationszeit, Taktzahl, nächste freie Entitäts-ID, Zufallszustände (Simulation, Nahrung; als Text wegen 64 Bit), nächster Nachfüllzeitpunkt, Testoption, Entwicklermodus |
| `world` | Startwert, Größe, Prüfsumme des Grundgeländes, **Terrainänderungen** als Liste `[Zellindex, Typ]` gegenüber dem Grundgelände, Prüfsumme des aktuellen Geländes, **Wasser** (m³ je Spalte, Base64 von float64), Anzahl nicht gespeicherter Bruchstücke |
| `world_objects` | IDs der Weltmassen (Baum, Pflanzen) und **Lebensbaumzustand** (Startwert, Höhe, Position, Wurzelbeet, belegte Spalten; statisch) |
| `foods` | Nahrungsquellen: ID, Art, Excel-Nahrung, Position, **Restmenge**, Startmenge, Energie/Nährstoffe je kg, Pflanzen-Startwert, nachgefüllte Menge |
| `items` | Portionen: ID, Masse, Eigenschaften, Träger-ID oder Bodenposition, Herkunft |
| `creatures` | je Wesen (lebend **und tot**): ID, Name, **Körperplan** (alle Teile mit Status, **Prothesen**), Grundgene, Startwert, **Verletzungen** (Schaden je Teil, Mangelschaden), **Stoffwechsel** (Speicher, Kapazität, Bilanzsummen), Position, Blickrichtung, Tod (Zeit, Ursache, Ort), **getragener Gegenstand**, Wahrnehmungsspeicher, verworfene Ziele, Verhaltenszustand + Grund, **Ziel**, letztes Ergebnis, Zufallszustand, nächste Wahrnehmung/Entscheidung, Erkundungszähler, Verhalten an/aus, Statistik |
| `actions` | laufende Handlungen (ohne Weg), nächste Aktions-/Reservierungs-ID, Zähler, letzte 50 Ergebnisse. **Reservierungen werden nicht gespeichert.** |
| `ledger` | Nahrungsbilanz (Start, Nachfüllung, **göttliche Gaben `god_kg`**, entnommen, gegessen, assimiliert, Abfall) |
| `creatures[].mind` | **(neu in 2)** Persönlichkeit, Erinnerungen, Überzeugungen (α, β, Belege), gerichtete Beziehungen, offene Lern-Erwartungen, Zielbindung, letzte Entscheidung mit Beiträgen, soziale Wartezeiten und Bitten-Eingang, wahrgenommene Eingriffe, Zielvorschläge, `mind_since_t` |
| `social` | **(neu)** offene/abgeschlossene Bitten (Weltseite), Zähler |
| `interventions` | **(neu)** Eingriffsprotokoll mit IDs, Spielerabsicht (nur Diagnose), Beobachterliste, Summen, sichtbare Leuchtzeichen |
| `material_pieces` | Materialstücke (seit 2 aus Eingriffen). **Erweitert in 4:** Form, Maße, Hohlraum, **Wärmeenergie** (Temperatur und Phase folgen daraus), Masse, Position, Träger, Verbund, Rolle, Behälter, **Verformung ε, Schaden, Verschleiß**, Testausrüstung, Herkunft, Verlauf |
| `assemblies` | **(neu in 4)** zusammengesetzte Gegenstände: Bauteil-IDs, Abstände, **Verbindungen** (Methode, Teile, Bindemittel, Belastbarkeit, Verschleiß, Schläge, Passung, Geschick), Griff-/Kopfteil, Träger, Bezeichnung |
| `heaters` | **(neu in 4)** Testheizungen (Leistung, Position, eingesetzter Behälter) |
| `thermal` | **(neu in 4)** Wärmebilanz: Umgebungs- und Körperenergie, **Wärmekontakte** (Leitwerte, z. B. Tiegel↔Probe, Guss↔Form, Griff), Heizungen mit zugeführter Energie |
| `experiments` | **(neu in 4)** Versuchsprotokolle (Ausgangslage Simulation und Wahrnehmung, Schritte geplant/ausgeführt, Aufwand, Ergebnisse, Fehlschläge, Herkunft), nächste ID, Statistik |
| `workshop` | **(neu in 4)** nur in der Testwerkstatt: Rollen → IDs der Testausrüstung; im normalen Spiel leer |
| `creatures[].held_object_id`, `creatures[].mind.tech` | **(neu in 4)** gehaltener Gegenstand; **Verfahrenswissen** (Stufe, Herkunft, Voraussetzungen, Schritte, Materialbereich, eigene/beobachtete/gehörte Fälle mit Quellen, Sicherheit, Versionen), Hypothesen, bekannte Gegenstände (wahrgenommene Eigenschaften), Versuchsbudget, **Unterrichtsfortschritt** (angeboten, erklärt, gelehrt, zusehend) |
| `storages` | **(neu in 5)** Lagerplätze: Position, Größe, Kapazität (kg, m³), Inhalt (Stück-IDs), Herkunft, Verlauf |
| `structures` | **(neu in 5)** Baustellen/Einzelbauwerke: Bauplan, Position, Richtung, Plätze mit Bauteil-ID, Initiator, Status, Verlauf |
| `work` | **(neu in 5)** Arbeitsketten (Ziel, Herkunft, autonom, Schritte mit Status, Werkzeug, Zielobjekt, Bestimmung, erzeugte/abgelieferte Stücke, Masse, Abweisungen, Abbruch-/Pausegrund, Verlauf), offene Kette je Wesen, Abklingzeiten, Statistik, geprüfte Modellvorschläge, ausstehendes Ablegen |
| `material_pieces[].storage_id/structure_id`, `creatures[].hold_mode/hold_side` | **(neu in 5)** eingelagert in / verbaut in; Halten mit einer oder beiden Händen und Seite |
| `observation_stats` | Zähler der Ereignisverteilung (nur Leistung/Diagnose) |
| `creatures[].mind.ai` | **(neu in 3)** angenommener Plan (Schritte mit Status/Ergebnis, Quelle Ollama/SIMULIERT, Unsicherheit, Modellbegründung), letzte 5 Pläne mit Ergebnis, gesperrte gescheiterte Plansignaturen, Modelldeutungen (≤ 8), **Hörensagen** mit Sprecher, Ursprung, Kette, Vertrauen beim Hören, Status, Widersprüchen; leer gesehene Quellen, Gesprächs-Wartezeiten, Mindestabstand bis zur nächsten Anfrage, Fehlschlagserie, letzte Anfrage (nur Diagnose) |
| `communication` | **(neu in 3)** Gesprächsprotokoll (≤ 200 Äußerungen), nächste Äußerungs-ID, Zähler |
| `ai_note` | **(neu in 3)** Klartext: was gespeichert ist und was nicht |
| `material_pieces[].lithic` | **(neu in Alpha 1.8, Format 6 bleibt)** nur wenn belegt: Steinbearbeitung (Kanten mit Winkel, Länge, Retusche; Spitze; Narben), Faser- und Schnurwerte (Qualität, Durchmesser, Reißkraft), Geflecht (Art, Hohlraum), Farbschicht; Ganzzahlen werden beim Laden normalisiert |
| `technology.chronicle` | **(neu in Alpha 1.8, optional)** Erfindungs-Chronik: Einträge (Name, Erkenner oder eigene Erfindung, Wesen, Zeit, Herkunft, Ablauf, Spielername), nächste ID |
| `technology.ladders` | **(neu in Alpha 1.8, optional)** aufgestellte Leitern: Verbund-ID, untere und obere Spalte; beim Laden werden die Leiterwege der Wegsuche neu gesetzt |
| `ecology.animals` | **(neu in Alpha 1.9, optional)** `animals_on`, Karte, Tiere (Art, Geschlecht, Geburt, Stufe und Fortschritt, Gene, Mut, Größe, Jugend, Körperplan, Gesundheit, Stoffwechsel, Lage, Richtung, Tod, Futterplätze, Gefahr je Individuum, Fortpflanzungszustand, Eltern, Generation, Revier, Verhalten mit Grund, Ziel, Bücher, Zufallszustand, Herde, Erfahrung mit Beute `taste`, Stellen ohne Weg `no_way`), Kadaver (Teile, Anfangsteile, Lage, Stufe, zerlegt), Bücher und Zähler, Herden (Mitglieder, Mitte, letzter Schritt), Startbestand der Karte als Maß für den Zuzug `animals_wanted` und Zeit der letzten Prüfung `animals_mig_t` (T32). Ohne Tiere nur `{"animals_on": false}` |
| `bio.tree.tree_trees[].minerals` | **(neu in Alpha 1.9, nur wenn je etwas aufgenommen wurde)** Metall und Stein im Baum: `stock`, `in`, `out` je Material in kg; Keim-Plätze tragen Zurückgelegtes als `inlays` (Stelle, Material, kg); Bilanz beim Laden geprüft |
| `bio.tree.tree_trees[].traits[].strength`, `.used` | **(neu in Alpha 1.9)** Stärke eines verblassenden Tiermerkmals, schon einmal vererbt – nur wenn belegt |
| `ledger.animal_eaten_kg`, `ledger.from_carcass_kg` | **(neu in Alpha 1.9)** von Tieren gefressen; Portionen aus Kadavern – nur gespeichert, wenn nicht 0 |
| `technology.fire` | **(neu in Alpha 1.10, optional)** `fire_on`; brennende Stücke (`burning`: Stück, Beginn, abgedeckt, Grund, Holzkohlestück, Regenschutz), brennende Rasterzellen (`cells`: Zelle, Beginn, verbrannte Trockenmasse, Grund), Stunden seit dem letzten Regen, Bücher (`fire_book`: verbrannt, Asche, Gase, Energie, Zündungen). Solange nie etwas gebrannt hat, nur `{"fire_on": false}` |
| `food_items[].cooked` | **(neu in Alpha 1.10)** gegart 0–1, nur wenn > 0 |
| `ledger.cooking_loss_kg`, `thermal.fire_energy_j` | **(neu in Alpha 1.10)** beim Garen verdampftes Wasser; durch Verbrennung freigesetzte Energie – nur wenn nicht 0 |
| `creatures[].mind.tech.threats/hunt_tries/hunt_kills/worn/bow_count` | **(neu in Alpha 1.9)** gemerkte Angreifer, Jagdversuche und -erfolge, getragene Körperhülle, Übung mit dem Bogen |
| `creatures[].mind.tech.needs/throw_count/store_trips/fiber_counts` | **(neu in Alpha 1.8)** Bedarfe der Problemlöse-Schleife (Stärke, Zeit, Grund), Wurfübung, Gänge zum Vorrat je Jahreszeit, Flechtzähler; seit 1.8 werden solche zusätzlichen Einträge beim Laden übernommen |

**Nicht gespeichert (Format 3):** offene Modellanfragen, Netzwerkverbindungen, Warteschlange, Modellname, Dienstadresse, Zugangsschlüssel. Modell und Adresse sind Anwendungseinstellungen (`user://ai_settings.json`); ein Spielstand lädt ohne Modell und ohne Ollama.

Es werden keine Node-Referenzen gespeichert, nur Daten. Darstellung, Netze, Kollision und Wege werden beim Laden neu erzeugt.

## Laden
1. Kopfzeile, Prüfsumme, JSON → sonst **„beschädigt“** (Code `corrupt`) mit verständlicher Meldung. Im Menü erscheint dann „Sicherung laden“, falls eine gültige `.bak` existiert.
2. Formatversion über `SaveMigrations.migrate`:
   - größer als 4 → **abgewiesen** (`newer_format`), nicht ungeprüft geladen;
   - 1, 2 oder 3 → Migration (siehe unten); kleiner als 1 → ungültig;
   - fehlende Migrationsstufe → abgewiesen (`no_migration`).
3. Pflichtfelder und Typen prüfen (`invalid`).
4. **Definitionsfingerabdruck** vergleichen (siehe unten) → bei Abweichung abgewiesen (`definitions_changed`), mit Liste der geänderten Dateien.
5. Laden geht nur in eine **frische** Welt: leeres Register, kein laufendes Spiel. Sonst wird abgewiesen (`not_fresh`); so entsteht keine doppelte Registrierung. In der Szene erzeugt „Laden“ deshalb immer eine neue Szeneninstanz.
6. Welt aus dem Startwert neu erzeugen. Prüfsumme des Grundgeländes und IDs der Weltobjekte müssen übereinstimmen, sonst `world_mismatch` (Weltgenerator geändert).
7. Terrainänderungen anwenden; anschließend aktuelle Gelände-Prüfsumme kontrollieren, Netze neu bauen, Navigation neu berechnen, Wasser übernehmen.
8. Uhr und Zufallszustände setzen. Nahrung, Portionen und Wesen werden **mit ihren gespeicherten IDs** registriert. Der `PopulationSpawner` wird **nie** aufgerufen; das ist mit einem Zähler getestet.
9. Handlungen nach dem Ladeverhalten (siehe unten).
9a. **(neu in 3)** Modellanbindung: neue Sitzungsnummer, Warteschlange leer, offene Anfragen der alten Welt abgebrochen bzw. ihre Antworten verworfen; eine beim Speichern offene Anfrage erscheint beim Wesen als „beim Laden verworfen“. **Angenommene Pläne werden neu geprüft** (Nahrungsziele noch bekannt, Zielwesen leben); ungültige scheitern mit Grund. Pläne halten keine Reservierungen – diese hängen nur an Handlungen (siehe unten).
9b. **(neu in 4)** Gegenstände: Materialstücke werden als physikalische Objekte mit ihrer Wärmeenergie registriert, danach Verbünde, Testheizungen, Wärmekontakte und Bilanzposten. **Laufende Versuche** werden als „unterbrochen“ abgeschlossen. Das geschieht ohne rückwirkende Auswertung und ohne Fortsetzung mit veralteten Annahmen. Laufende Technik-Handlungen werden kontrolliert abgebrochen (siehe unten). Gehaltene Gegenstände werden mit dem Halter abgeglichen.
10. Konsistenzprüfung (`audit`, einschließlich `ConstructionSystem.audit`). Geprüft wird: kein Teil doppelt, kein Teil gleichzeitig einzeln und im Verbund, Verbindungen verweisen auf vorhandene Teile, höchstens ein Träger, Inhalte in genau einem Behälter, Masse nicht negativ. Bei Befund wird das Spiel nicht gestartet (`inconsistent`).

**Keine Offline-Zeit:** Die Simulationszeit ist exakt die gespeicherte; `saved_at_real` wird nie verrechnet (getestet).

## Ladeverhalten laufender Handlungen
| Handlung | Beim Laden | Grund |
|---|---|---|
| `move_to` | **fortgesetzt, Weg neu geplant** (Neuplanungszähler 0) | Wege werden nicht gespeichert; das Terrain könnte anders sein |
| `wait` | **fortgesetzt** mit gespeicherter Restdauer | keine Ressourcen beteiligt |
| `eat` getragener Portion | **fortgesetzt** | Portion gehört dem Wesen, keine Reservierung |
| `eat` direkt an der Quelle | **kontrolliert abgebrochen** | hing an einer Reservierung |
| `pick_up` | **kontrolliert abgebrochen** | hing an einer Reservierung |
| `drop` | **kontrolliert abgebrochen** | kurz, nicht unterbrechbar; das Wesen entscheidet neu |
| `raise_arms` | **fortgesetzt** | keine Ressourcen beteiligt |
| `request_food`, `decline_request` | **kontrolliert abgebrochen** | Geste kurz; die offene Bitte selbst ist gespeichert und verfällt regulär |
| `offer_food`, `give_food` | **kontrolliert abgebrochen** | hingen an einer Reservierung der getragenen Portion; die Portion bleibt beim Geber |
| `talk` | **kontrolliert abgebrochen** | die Äußerung war noch nicht zugestellt; sie erscheint als „abgebrochen“ |
| `inspect_object`, `equip_tool`, `strike_target`, `deform_material`, `connect_parts`, `disconnect_parts`, `place_in_heater`, `pour_into_mold`, `demonstrate_procedure`, `practice_procedure` | **kontrolliert abgebrochen** | hingen an Reservierungen; **der Zwischenstand bleibt**: ausgeführte Schläge, verbrauchte Energie, eine bereits stehende Verbindung, ein Tiegel in der Heizung (heizt weiter). Ein nicht abgeschlossenes Verbinden hat noch keine Fasern verbraucht |

- Prüft eine fortgesetzte Handlung beim Laden nicht mehr gültig (z. B. fehlende Fähigkeit), wird sie ebenfalls abgebrochen.
- Abbrüche erscheinen im Ereignisprotokoll (`action_cancelled_on_load`) und im letzten Ergebnis des Wesens (`cancelled_on_load`). Das Wesen entscheidet sofort neu.
- **Reservierungen:** Alle werden beim Laden **freigegeben**, keine wird wiederhergestellt. Die freie Menge jeder Quelle ist danach gleich ihrer Restmenge (getestet).

## Geänderte Excel-Definitionen (Strategie)
**Streng:** Jede Änderung einer Definitionsdatei führt zur Abweisung. Das betrifft:
- `data/generated/excel/*.json` (außer `_manifest.json` mit Zeitstempel),
- `data/materials/*.json`,
- `data/config/life.json`, `mind.json`, `world.json`, `voxel_palette.json`, `creature_defaults.json`, `material_mapping.json`, `technology.json` (seit 4),
- `data/settings/simulation.json`.

Die Meldung nennt die geänderten Dateien.

**Gründe:**
- Werte wie Nährwert, Materialdichte oder Körperproportionen stecken bereits in gespeicherten Zuständen (Energie, Masse).
- Eine stille Übernahme würde Bilanzen und Körper inkonsistent machen.

**Nicht enthalten:** `implementation_status.json` (nur beschreibend) sowie `data/settings/ai.json` und `data/ai/*` (Anwendungseinstellungen bzw. Schnittstelle zum Modell; ändern keine gespeicherten Zustände).

**Später möglich:** Eine echte Migration (`MIGRATIONS[1] = …`) oder eine Einteilung in verträgliche und unverträgliche Änderungen. Beides ist bewusst noch **nicht** gebaut.

**Folge für dich:** Nach einem erneuten Excel-Import mit inhaltlichen Änderungen sind alte Spielstände nicht mehr ladbar. Das ist so gewollt.

### Abschnitt `culture.writing` (Alpha 1.16, optional)
Ohne Schrift, Maße und Papier `{"writing_on": false}`. Sonst `writing_on: true` und je Teil ein Unterabschnitt: `symbols` (Zeichensysteme mit Gründer, Zeit und Zeichen:
Form als Strichmuster, Bedeutung, Präger, Verwendungen), `documents` (Aufzeichnungen: Zeichensystem, Autor, Ursprung und Kette, Träger mit Stücknummer, Platzzahl und
Verfahren, Abschnitte mit Zeichenfolge, Lesbarkeit je Zeichen, Platz, Quelle, Fehlern, Bezugsnummern; unfertige Abschnitte mit `open`), `collections` (Lagerplatz, Ordnung,
Beteiligte, Zugang), `measures` (Zähler), `paper` (Wasserbuch, Zähler) und `acc` (Rest des Rechentakts). Am Stück stehen nur Eigenschaften des Stoffs: `lithic.wet`,
`gsm`, `quality`, `press`, `soak_t`, `pulp`, `ruler` (Einheit, Anzahl, Erbauer), Waagen als Verbund mit den Armlängen in der Verbindung.
Im Geist des Wesens (`tech`, nur wenn belegt): `signs` (Kenntnis je System und Zeichen mit Herkunft), `records` (Gelesenes mit Aussage, Quelle, Sicherheit), `written`,
`seen_writing`, `sign_guesses`, `sign_lessons`, `signs_shown`, `collections`, `catalogs`, `calendar`, `day_count`, `measured`, `weighed`, `own_ruler`, `warnings`,
`writing_budget`; in `threats` zusätzlich `pos`. Laufendes Schreiben und Abschreiben steht im Zustand der Handlung (`write_record`, `copy_record`) und wird fortgesetzt.
**Beim Laden** wird nichts ergänzt: fehlt ein Träger, meldet die Prüfung es; Zeichen, Fläche und Kenntnisse bleiben, wie sie waren. Ältere Spielstände haben den Abschnitt nicht
und laden ohne Schrift. Keine Migration, Format 6 bleibt.

### Abschnitt `technology.metallurgy` (Alpha 1.15, optional)
Ohne Metallurgie `{"metallurgy_on": false}`. Sonst `book` (Zähler für Verhüttungen, Legierungen, Güsse, Glühen; Massen von Metall, Schlacke, Zuschlag, Trübe,
Metallkörnern, Holzkohle, Gasen, Zinkverlust und Luftsauerstoff; Zerkleinerungsarbeit und Reaktionswärme) und `acc` (Rest des Rechentakts). Die Stoffangaben selbst stehen am Stück: `lithic.ore` (Erzart, Anteile), `lithic.grain_mm`, `lithic.alloy`
(Massenanteile; die Eigenschaften werden beim Laden neu berechnet), Metallköpfe `lithic.kind = "metallkopf"` mit `tool`, `edges`, `tip_deg`, `socket`, zweiteilige
Formen `lithic.product = "gussform2"` mit Zahl der Güsse, Rohre `lithic.pipe`. Nur wenn belegt: `work.last_mine_t`,
`work.last_smelt_t`, im Schritt einer Kette `floor` (Etage). Die **Etagen der Wegsuche** werden nicht gespeichert, sondern beim Laden aus dem Gelände bestimmt.
**Ältere Spielstände:** Funde (Malachit, Zinnerz, Gold) lagen bis 1.14 als Erzgestein im Spielstand; sie werden beim Laden auf die eigenen Stoffe angehoben, Masse und Lage
bleiben gleich (`OreSystem.upgrade_find`). Keine Migration, Format 6 bleibt.

### Abschnitt `society` (Alpha 1.14, optional)
Ohne sozialen Vorgang `{"society_on": false}`. Sonst `society_on: true` und je System ein Unterabschnitt: `groups` (Gemeinschaften,
Mitglieder mit Eintritt/Art/Einladendem, Einladungen, Streitfälle, Protokoll), `norms` (Regeln mit Bekanntheit je Wesen: Quelle,
Sicherheit, richtig verstanden, Kette; Verstöße), `reputation` (Sicht je Beobachter, Haltungen zu Merkmalsgruppen), `leadership`
(Anerkennung je Mitglied, Vorschläge mit Antworten), `religion` (Deutungen mit Quellen, Vertretern, Zweiflern; persönliche
Sicherheit), `rituals` (Definitionen, Ausführungen, Opfergaben), `conflicts` (Schritte, Ende), `confinement` (Tore mit Stück,
Zustand, Riegel; Fälle mit Ursache und Verlauf), `coercion` (Forderungen mit Entscheidungen, behaupteter Besitz), `honesty`
(Täuschungen als Weltfakt), `care` (Wunden mit Zustand, Vorgänge); nur wenn belegt (D23): `leadership.influence` (Einfluss je
Gemeinschaft und Wesen), `ideals` (Linien: Art, Körpermale, Stellungnahmen, Geopferte, Verlauf), `sacrifices` (Fälle: Ziel, Beteiligte,
Phase, Verlauf); beim Wesen `death.im_baum` und `death.kg_im_baum`. Laden nach allen anderen Abschnitten (`after_load_order` 120):
geschlossene Tore sperren ihre Spalte wieder, fehlende Torstücke/Projekte/Wesen werden gemeldet, nichts wird neu sanktioniert
oder als Opfer gezählt. Ältere Spielstände ohne Abschnitt: leeres Modul (keine Migration nötig, Format 6 bleibt).

## Migrationen
`SaveMigrations.MIGRATIONS = {1: "_migrate_1_to_2", 2: "_migrate_2_to_3", 3: "_migrate_3_to_4", 4: "_migrate_4_to_5"}`. Stufen werden nacheinander angewendet (1 → 2 → 3 → 4 → 5); nur die **letzte** Stufe vergleicht mit den aktuellen Definitionen, die Zwischenstufen setzen den Fingerabdruck der jeweils ausgelieferten Version; fehlt eine, wird abgewiesen. Vor jeder Migration entsteht eine unveränderte Kopie `spielstand.json.vN.vor_migration` (N = Ausgangsformat).

### Format 1 (v0.3.0) → Format 2 (v0.4.0)
**Vor dem Laden** legt `SaveManager.load_into` eine unveränderte Kopie `spielstand.json.v1.vor_migration` an. Gelingt das nicht, wird nichts geladen.

**Voraussetzungen:**
- Der Spielstand wurde mit den **unveränderten Definitionen von v0.3.0** gespeichert (Fingerabdruck in `V1_KNOWN_DEFINITIONS`).
- Die aktuellen Definitionen sind die **mit v0.4.0 ausgelieferten** (`V2_SHIPPED_DEFINITIONS`; ein Test prüft, dass dieser Wert stimmt).

Andernfalls wird nicht migriert (`definitions_changed`): Der Spielstand bleibt unangetastet, eine stille Übernahme gibt es nicht. Hintergrund: In v0.4.0 kamen `mind.json` und eine Armfunktion („Arme heben“) in `life.json` hinzu, und die Statusangaben wurden neu importiert. Genau diese bekannten Änderungen deckt die Migration ab.

**Ablauf:**
- **Persönlichkeit:** Jedes Wesen erhält Persönlichkeitswerte aus seinem Körper-Startwert, mit derselben Funktion wie bei „Neues Spiel“, also reproduzierbar.
- **Erinnerungen, Überzeugungen, Beziehungen:** Sie bleiben **leer**. Es werden **keine historischen Erinnerungen erfunden**. `mind_since_t` = gespeicherte Simulationszeit; die Vergangenheit davor bleibt unbekannt (im Beobachtungsfenster: „bekannt seit t = …“).
- **Unverändert übernommen:** Körper, Verletzungen, Prothesen, Stoffwechsel, Positionen, Nahrung, Bilanz, Gelände, Wasser, Handlungen und Zufallszustände.
- **Neue, leere Bereiche:** soziale Bitten, Eingriffsprotokoll, Materialstücke, `god_kg = 0`.
- **Vermerk:** `migration` mit Herkunftsversion und altem Fingerabdruck.

**Getestet** mit einem echten Spielstand aus v0.3.0 (`tests/fixtures/save_v1_prompt03.json`: 50 Wesen, Prothese, Verletzung, ein totes Wesen):
- Laden gelingt, das Original ist gesichert;
- Körper und Zustände sind gleich, die Persönlichkeit ist reproduzierbar, der Geist ist leer;
- die Bilanz ist geschlossen, der Spawner wurde nicht aufgerufen;
- die Simulation läuft weiter.

Ein Format-1-Stand mit verändertem Fingerabdruck wird abgewiesen.

Seit 0.5.0 setzt die Stufe 1→2 den Fingerabdruck auf den von v0.4.0 (`V2_SHIPPED_DEFINITIONS`); die Stufe 2→3 übernimmt danach. Ein v0.3.0-Stand läuft so durch beide Stufen.

### Format 2 (v0.4.0) → Format 3 (v0.5.0)
**Voraussetzungen:** Spielstand mit den ausgelieferten v0.4.0-Definitionen (`V2_KNOWN_DEFINITIONS`) und aktuelle Definitionen = ausgelieferte v0.5.0-Definitionen (`V3_SHIPPED_DEFINITIONS`, per Test geprüft). Geändert hat sich `mind.json` (neue Abschnitte `plans`, `ai_triggers`, `communication`, `hearsay`).

**Ablauf:** Jedes Wesen erhält leere Plan-/Gesprächsdaten (kein Plan, kein Hörensagen, keine Modellnotizen, keine Wartezeiten); neues leeres Gesprächsprotokoll; Vermerk `migration_2_3`. **Nichts wird erfunden.** Alles andere – Körper, Geist (Persönlichkeit, Erinnerungen, Vermutungen, Beziehungen), Welt, Handlungen – bleibt unverändert.

**Getestet** mit einem echten Spielstand aus v0.4.0 (`tests/fixtures/save_v2_prompt04.json`, vor jeder Codeänderung mit `tools/make_save_fixture.gd` erzeugt: 50 Wesen, 90 s gespielt): lädt, Original gesichert, Spawner nicht aufgerufen, Erinnerungen und Persönlichkeit identisch, keine erfundenen Pläne/Gespräche, Prüfung ohne Befund, Simulation läuft weiter. Ein Format-2-Stand mit verändertem Fingerabdruck wird abgewiesen.

### Format 3 (v0.5.x) → Format 4 (v0.6.0)
**Voraussetzungen:** Spielstand mit den ausgelieferten v0.5.x-Definitionen (`V3_KNOWN_DEFINITIONS`), aktuelle Definitionen = ausgelieferte v0.6.0-Definitionen (`V4_SHIPPED_DEFINITIONS`, per Test geprüft). Geändert haben sich:
- Materialdateien: neuer Abschnitt `working`, neue Materialien `plant_fiber` und `ceramic`;
- neue Datei `technology.json`;
- `mind.json`: Auslöserpriorität `experiment`, Göttermenü-Material `plant_fiber`.

**Ablauf:**
- Materialstücke erhalten die Wärmeenergie bei Umgebungstemperatur (293,15 K), ihre Würfelmaße und leere Werte für Träger, Verbund, ε, Schaden und Verschleiß. Die **Masse bleibt exakt**.
- Jedes Wesen erhält `held_object_id = 0` und **leeres** Verfahrenswissen: keine Verfahren, keine Hypothesen, keine bekannten Gegenstände.
- Neu und leer: Verbünde, Heizungen, Versuche (Statistik mit Nullen), Wärmebereich.
- Vermerk `migration_3_4`.

**Keine rückwirkend geschenkten Entdeckungen.**

**Getestet** mit einem echten Spielstand aus v0.5.1 (`tests/fixtures/save_v3_prompt05.json`). Er wurde vor jeder Codeänderung mit `tools/make_save_fixture.gd --mit-material` erzeugt: 50 Wesen, 90 s gespielt, Materialstücke aus dem Göttermenü. Ergebnisse:
- lädt, das Original ist gesichert (`.v3.vor_migration`), der Spawner wurde nicht aufgerufen;
- Materialstücke sind massengleich bei 293,15 K;
- es gibt kein Wissen, keine Werkzeuge und keine Versuche;
- die Simulation läuft weiter, auch mit eigenen Versuchen an den migrierten Stücken, und die Prüfung ist ohne Befund.

v1- und v2-Prüflinge laufen durch die ganze Kette 1→2→3→4.

Seit 0.6.1 prüft die Stufe 3→4 die aktuellen Definitionen nicht mehr (sie setzt den Fingerabdruck auf `V4_SHIPPED_DEFINITIONS`); die Stufe 4→5 übernimmt danach.

### Format 4 (v0.6.0) → Format 5 (v0.6.1)
**Voraussetzungen:** Spielstand mit den ausgelieferten v0.6.0-Definitionen (`V4_KNOWN_DEFINITIONS`), aktuelle Definitionen = ausgelieferte v0.6.1-Definitionen (`V5_SHIPPED_DEFINITIONS`, per Test geprüft). Geändert haben sich `technology.json` (Abschnitte `motion`, `storage`, `structures`, `containers`, `work`, `hands.carry_two_max_width_m`), `mind.json` (Auslöserpriorität `work`), die neu importierten Excel-Definitionen (Importkonfiguration: Voxeltyp-Verweise, Projektentscheidungen, Statusnotizen) und `implementation_status.json`.

**Ablauf:** Materialstücke erhalten `storage_id = 0`, `structure_id = 0`; Wesen erhalten `hold_mode = "one"`, wenn sie etwas halten (sonst leer), und `hold_side`; neu und leer: Lager, Bauwerke, Arbeitsketten. Vermerk `migration_4_5`. **Nichts wird erfunden** (keine Lager, keine Baustellen, keine Ketten).

**Getestet** mit zwei echten v0.6.0-Spielständen, die vor jeder 6B-Codeänderung erzeugt wurden: `tests/fixtures/save_v4_prompt06.json` (normales Spiel, 50 Wesen, Göttermenü-Material) und `tests/fixtures/save_v4_prompt06_werkstatt.json` (Testwerkstatt mit Verbünden, Heizung, Versuchen; `tools/make_workshop_fixture.gd`). Beide laden, das Original ist gesichert (`.v4.vor_migration`), Stücke, Masse, Verbünde und Wesen sind unverändert, danach wird im Format 5 gespeichert und unverändert wieder geladen; Prüfung ohne Befund. v1-, v2- und v3-Prüflinge laufen durch die ganze Kette.

**Für spätere Versionen:** `V5_SHIPPED_DEFINITIONS` bei Definitionsänderungen neu eintragen (`tools/print_definitions_fingerprint.gd`) und eine Stufe 5→6 ergänzen.

### Format 5 (v0.6.1) → Format 6 (Alpha 1.1)
- **Voraussetzung:** Spielstand mit den ausgelieferten Definitionen von v0.6.1. Die aktuellen Definitionen dürfen neuer sein (ab Format 6 heben die Module ihre Abschnitte selbst an).
- **Reine Umordnung:** Die flache Datei wird in Kopf, Modulabschnitte (alle Version 1) und die Hauptregion zerlegt. Kein Inhalt wird erfunden oder verworfen; frühere Migrationsvermerke wandern nach `meta.migrations`.
- **Welt:** Karte „lichtung“ (Generator `lichtung_v0`, Version 1). Die Liste der Terrainänderungen wird in Chunk-Deltas (Chunks 16 × 32 × 16) umgerechnet.
- **Zufallsströme je Modul:** leer (gab es nicht).
- **Getestet mit drei echten Spielständen aus v0.6.1**, erzeugt vor jeder Codeänderung von Alpha 1.1: normales Spiel (50 Wesen, mit Göttermaterial), Testwerkstatt (laufender Heizversuch), Testszene Werkzeugkette **mitten in einer Kette** (`tests/fixtures/save_v5_v061*.json`). Geprüft: Inhalt unverändert, Zeit, IDs, Zufallszustände, Gelände und Wasser erhalten, Original gesichert (`….v5.vor_migration`), die laufende Kette wird nach dem Laden zu Ende geführt, danach Speichern im Format 6 und erneutes Laden ohne Migration.
- Das Ladeverhalten ist unverändert: laufende Handlungen werden fortgesetzt, neu geplant oder kontrolliert abgebrochen; laufende Versuche werden als „unterbrochen“ beendet.

## Bekannte Grenzen
- **Bruchstücke** (abgelöste Terrainteile als Godot-Körper) werden nicht gespeichert. Ihre Anzahl steht in `fragments_not_saved`. In der Lebenssimulation gibt es keine Terrainbearbeitung durch den Spieler, daher entstehen dort keine.
- **Ereignisprotokoll:** Es wird nicht gespeichert, nach dem Laden beginnt es neu mit `game_loaded`. Die letzten 50 Handlungsergebnisse bleiben erhalten.
- **Spielstand:** Es gibt genau einen Spielstand (keine Spielstandauswahl). Die Testwerkstatt speichert getrennt unter `user://saves/werkstatt.json`.
- **Laufende Versuche** werden beim Laden nicht fortgesetzt, sondern als „unterbrochen“ abgeschlossen. Der physikalische Zustand (z. B. Tiegel in der Heizung) läuft weiter.
- **Laufende Arbeitsketten** werden nach dem Laden **fortgesetzt**: Die vor dem Speichern laufende Handlung wird wie jede Handlung abgebrochen, der aktuelle Schritt wird aus dem Weltzustand neu geprüft (nichts wird doppelt ausgeführt). Die Testszene Werkzeugkette speichert getrennt unter `user://saves/werkzeugkette.json`.

### Abschnitte `technology.boats` und `world.archipelago` (Alpha 1.17, optional)
Formatversion bleibt **6**, keine Migration; ältere Spielstände laden ohne diese Abschnitte.
- `technology.boats`: `boats` = Nummer des Verbunds (oder Stamms) → `pos` [x, z], `y`, `heading`, `v`, `crew`, `load` (Nummern der Ladung), `path`, `i`, `by`, `t`; `stats`. Der Rumpf selbst steht im Verbund und in den Stücken (`lithic.canoe`, `lithic.hollow_m3`).
- `world.archipelago`: außerhalb einer Inselwelt nur `{"world_on": false}`; sonst `slug`, `nr`, `seed`, `small`, `started_t`, `next_voyage`, `outbox` (abgefahrene Reisen, deren Datei noch fehlt), `received` (Kennungen angekommener Reisen), `contacts`, `stats`.
- Je Wesen in `mind.tech`, nur wenn belegt: `islands` (Heimat, bekannte Inseln, Nummern auf anderen Inseln, ruhendes Wissen), `sea` (laufende Reise), `aboard`, `trip`, `sea_look_t`, `sea_last_t`, `trade_t`. Ein verreistes Wesen bleibt mit `alive: false` und `death.verreist` stehen und bekommt bei der Rückkehr seine Nummer wieder.

### Ordner einer Inselwelt (Alpha 1.17)
`user://saves/welten/<name>/`: `welt.json` {`name`, `slug`, `seed`, `small`, `time_s`, `played`, `islands`}, je Insel `insel_NN.json` (Format 6, wie jeder Spielstand) und `insel_NN.stand.json` (Kurzfassung), `post/reise_<Insel>_<Nr>.json` (Boot, Besatzung, Ladung, Zeiten, Protokoll) und `fern/ziel.json`, `fern/stand.json`. Alle Dateien werden erst neben die alte geschrieben und dann umbenannt.
