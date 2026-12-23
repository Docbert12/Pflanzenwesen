# Plan Alpha 1.6 – Lebensbaum und Nachwuchs (Prompt 7, Teil 1)

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.6“ (Muss, Abnahme), Prompt 7 §1–2, §4, §6–8, §12–17, §18
(Nachwuchsteil; `design/prompts/prompt_07_lebensbaum_fortpflanzung_vererbung.txt`), Entscheidung **D20** des Nutzers
(„alle Updates bis 1.20“) und Übergabe-Prompt `docs/UEBERGABE_alpha_1_5.md` (Prompt A, Auftrag 2: „Nachwuchs nur, wenn die
Nahrung reicht“).
**Ziel:** Der Lebensbaum wird biologischer Ursprung. Er nimmt Ressourcen auf und bildet Keimlinge, die zu handlungsfähigen
Wesen heranwachsen. Ein weiterer Baum kann gegründet werden.
**Beginn:** 20.12.2026 im Chat (D11, D20). **Arbeitszweig:** `wip/alpha-1.6`. **Lieferung:** `main` und `version/alpha-1.6`.

**Nicht in 1.6** (Roadmap): Vererbung und Mutationen (1.7), Tiere als Merkmalsquelle (1.9).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.5.1** (Zweig `version/alpha-1.5.1`).

| Punkt | Befund | Quelle |
|---|---|---|
| Lebensbaum | nur Weltobjekt: Voxelmodell (`TreeGenerator`), Fußabdruck für die Wegsuche, Kronenschatten für die Photosynthese der Wesen (`ctx.shade_cols`), Kennzahlen `tree_info` (Masse je Material). Keine Ressourcen, kein Wurzelbeet, kein Nachwuchs | `life_simulation.gd`, `world_objects.gd` |
| Wesen anlegen | nur beim neuen Spiel: `PopulationSpawner.spawn` (Gene `CreatureGenerator.make_genes`, Bauplan `build_plan`, Persönlichkeit `Personality.generate`, leeres Gedächtnis); `spawn_calls` zählt Aufrufe (Laden darf nicht spawnen) | `population_spawner.gd` |
| Körper | `BodyPlan` mit Teilen und Materialien, Masse `total_mass` (≈ 15,5 kg je Wesen), Fähigkeiten `BodyCapabilities`, Verletzungen `Health`, Prothesen (Göttermenü) | `scripts/biology/` |
| Ressourcen im Boden | seit 1.5 Bodenraster mit Stickstoff und Streu (`EcologySystem`, zwei geschlossene Bilanzen); seit 1.5.1 Nahrungsbilanz mit gefangen/verdorben | `ecology_system.gd`, `resource_ledger.gd` |
| Tod | `Creature.alive`, `death` mit Ursache; Leichen bleiben als Wesen-Eintrag | `life_module.gd` |
| Profil | „Lichtung“ (statisch) ist Gleichheitsnachweis; Landschaftskarten, Insel, „Lichtung im Jahreslauf“ im Profil „kreislauf“ | Plan 1.5 E1 |

## 2. Entscheidungen (mit Grund)
Vorläufig – jede Entscheidung wird mit ihrem Arbeitspaket bestätigt oder mit Grund geändert.

| Nr | Entscheidung | Grund |
|---|---|---|
| L1 | **Nachwuchs nur im Ökosystem-Profil „kreislauf“.** Auf der „Lichtung“ (statisch) bleibt der Baum ein Weltobjekt wie bis 1.5.1 – Prüfsummen gleich | Gleichheitsnachweis (Plan 1.3 Abschnitt 5) |
| L2 | **Lebensbaum = Datensatz `LifeTree`** (Modul `bio.tree`, `scripts/biology/life_tree.gd`) mit Vorräten in kg Trockenmasse (Biomasse) und kg Stickstoff, Energiebilanz über Licht (Krone) und Erhaltung; Wasser begrenzt über die Bodenfeuchte wie bei den Pflanzen. Jede Zu- und Abfuhr gebucht (eigene Bilanz, Konsistenzprüfung) | Prompt 7 §6; Muss „Masse und Ressourcen passen zusammen“ |
| L3 | **Wurzelbeet:** Aufnahme von Stickstoff aus den Rasterzellen unter der Krone (als Abfuhr in der Stickstoffbilanz des Ökosystems gebucht) und von **eingebrachter Biomasse** (Portionen, später Pflanzenteile) mit Verarbeitungsdauer, Verlust und Rest (Rest → Streu). Nicht-biologische Stoffe (Stein, Kupfer, Prothesen) werden abgewiesen | Prompt 7 §6–7 |
| L4 | **Nachwuchs-Ablauf** in Phasen (Keim, Spross, Jungwesen): Platz reservieren → Bauplan festlegen (Grundbauplan des Baums + Spielraum der vorhandenen Gene, keine Vererbung vor 1.7) → je Phase Biomasse und Stickstoff einbauen → Keimling sichtbar → Freigabe als Wesen mit **voller Körpermasse** (Wachstum vereinfacht im Baum), danach eine Jugendzeit mit geringeren Fähigkeiten. Bei Mangel pausiert die Entwicklung, aufgebautes Gewebe bleibt | Prompt 7 §8; Roadmap „kein sofortiger Körper“ |
| L5 | **Nachwuchs nur, wenn die Nahrung reicht** (Übergabe-Prompt): ein Keim startet nur, wenn der Nahrungsbestand der Karte (Quellen + Vorrat + Fische, in kJ) je lebendem Wesen über einer Schwelle liegt | Auftrag 2 des Übergabe-Prompts; Tragfähigkeit (1.5.1) |
| L6 | **Bevölkerungsgrenze 80** (konfigurierbar): beim Limit starten keine Keime, nichts wird gelöscht, der Grund steht in der Baumansicht | Prompt 7 §15 |
| L7 | **Gründungsprojekt:** eigener Datensatz mit genau 50 gültig registrierten Opfern (jedes Wesen einmal, ein Projekt), Standort und Ressourcen getrennt geprüft, Gründung atomar. Registrierung nur über die ausdrückliche Handlung `contribute_to_founding` bzw. die gekennzeichnete Testausführung; normale Tode und die Aufnahme einer Leiche zählen nicht; kein Motiv im Verhalten (keine organisierte Opferung) | Prompt 7 §12 |
| L8 | **Abstammung** (`LineageRegistry`): je Wesen Ursprungsbaum, Generation, Geburtszeit, Quellen; Startwesen Generation 0. Spieler sieht alles, Wesen nur Wahrgenommenes | Prompt 7 §13 |
| L9 | **Format 6 bleibt;** neuer optionaler Abschnitt `bio.tree`; neue Felder der Wesen (Geburt, Baum, Generation, Jugend) nur, wenn gesetzt | wie 1.2–1.5.1 |
| L10 | **Startbevölkerung 3, Wachstum nur durch Nachwuchs bis höchstens 50** (Entscheidung D21 des Nutzers, 21.12.2026): im Profil „kreislauf“ erzeugt ein neues Spiel `life_tree.json → start_population` = 3 Wesen (Ereignis `start_population`); `population_limit` 80 → 50. Die Prüfkarte „Lichtung“ (Profil „statisch“, kein Nachwuchs) behält 50 Wesen – Gleichheitsnachweis. Offener Punkt: die Gründung eines neuen Baums verlangt 50 Opfer (Prompt 7 §12) – bei der Grenze 50 wäre das die ganze Bevölkerung (Rückfrage an den Nutzer, bis dahin unverändert). **Neues-Spiel-Dialog:** Feld „Startwesen“ (1 … 50, Standard 3) für Karten im Profil „kreislauf“; die Wahl kann nur senken (Tragfähigkeit und `initial_population` bleiben Obergrenzen), Prüfkarten ohne Feld (Prüfungen: `run_tests.gd` Dialog, `test_life_tree.gd` D21 Startzahl) | D21 |
| L11 | **Stickstoffkreislauf schließen:** gegessener und verdorbener Stickstoff kehrt an den Orten der Wesen bzw. der Vorräte in den Boden zurück; Wurzelraum des Baums bis zum 2-fachen Kronenradius (Annahme) | Erster Beobachtungslauf: Stillstand bei 6 Wesen ab Tag 23, Nachwuchs 1.127 Stunden wegen fehlendem Stickstoff pausiert – D21 (Wachstum bis 50) wäre unerreichbar |

## 3. Aufgabenliste mit Nachweis

### 3.1 Muss-Punkte (Roadmap Alpha 1.6)
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| M1 | Baumressourcen: Licht + Bodenstoffe (1.5) + Wurzelbeet; Ressourcen- getrennt von Merkmalsaufnahme; Kupfer, Stein, Prothesen nie Biomasse | **erledigt** | `TestLifeTree._t02_tree_model`, `_t05_root_bed` | AP1, AP2 |
| M2 | Nachwuchs-Ablauf (§8): Voraussetzungen → Platz → Bauplan → Ressourcen je Phase → Keimling sichtbar → Wachstum → Freigabe; Pause bei Mangel | **erledigt** | `_t03_offspring` | AP3 |
| M3 | Jungwesen erben kein Wissen (Beobachtung, Unterricht) | **erledigt** | `_t03_offspring` (leerer Erfahrungsspeicher, Jugendzeit) | AP3 |
| M4 | Bevölkerungsgrenze konfigurierbar (**50** nach D21, vorher 80), Pause ohne Löschung, Grund angezeigt | **erledigt** | `_t04_shortage_and_limit` | AP4 |
| M5 | Gründungsprojekt weiterer Lebensbaum: genau 50 Opfer, einmal, ein Projekt; Standort und Ressourcen getrennt; atomar; Testausführung gekennzeichnet; keine organisierte Opferung | **erledigt** | `_t06_founding` | AP5 |
| M6 | Abstammung als Grundgerüst (§13), neue Handlungen (§14), Baumfenster (§16), Speichern (§17) | **erledigt** | `_t03_offspring`, `_t06_founding`, `_t07_save_load`; Baumfenster Taste B | AP3–AP6 |

### 3.2 Abnahme (Roadmap; Prompt 7 §18, Nachwuchsteil)
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| A1 | Neues Spiel (D21, ersetzt §18.1): im Profil „kreislauf“ genau `start_population` (3) Wesen, auf der „Lichtung“ weiter 50 | **erledigt** | `_t02_tree_model`, `_t03_offspring`, `_t09_start_choice`, Dialogprüfung in `tests/run_tests.gd` | AP3 |
| A2 | Nachwuchs verbraucht reale Ressourcen; Masse und Ressourcen passen zusammen, kein sofortiger Körper (§18.2) | **erledigt** | `_t03_offspring` „A2 Masse und Ressourcen“ | AP3 |
| A3 | Ressourcenmangel verhindert ungültiges Wachstum (§18.3) | **erledigt** | `_t04_shortage_and_limit` „A3 Ressourcenmangel“ | AP3 |
| A4 | Ungeeignete Materialien werden nicht zu Biomasse; ein eingebrachter Teil wird nicht dupliziert (§18.4–5) | **erledigt** | `_t05_root_bed` „A4 Ungeeignete Stoffe“ | AP2 |
| A5 | Nachkommen erhalten keine fremden Erinnerungen (§18.10) | **erledigt** | `_t03_offspring` „M3/A5“ | AP3 |
| A6 | Normale Tode zählen nicht; ein Opfer höchstens einmal und nur für ein Projekt; 49 Opfer kein Baum; 50 + Voraussetzungen genau ein Baum; fehlende Ressourcen verhindern die Gründung (§18.11–15) | **erledigt** | `_t06_founding` (6 Prüfungen) | AP5 |
| A7 | Speichern mitten in einer Entwicklung erhält alle Zwischenzustände (§18.16) | **erledigt** | `_t07_save_load` | AP6 |
| A8 | Limit pausiert neue Entwicklung ohne Löschung (§18.17) | **erledigt** | `_t04_shortage_and_limit` „A8 Bevölkerungsgrenze“ | AP4 |
| A9 | Bisherige Funktionen nutzbar (§18.18); „Lichtung“ bitgleich | **erledigt** | 1.246/1.246 (3.111,3 s) auf Godot 4.7.2, 1.246/1.246 (2.854,8 s) auf 4.5; Prüfsummen gleich | laufend |
| A10 | Beobachtungslauf über 2 Spieljahre mit Bevölkerungsverlauf als Messwert | **erledigt** | Start 3 Wesen, 10 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten), mittlerer Hunger am Ende 0,50, Vorrat am Ende 2.505 kJ (`docs/test_reports/alpha16_zwei_jahre.csv`, Bild `docs/bilder/alpha16_bevoelkerung.png`) | AP7 |

### 3.3 Übernommen aus Alpha 1.5.1 und früher
| Nr | Punkt | Status |
|---|---|---|
| Ü1 | 1.5.1 O1/Ü3: mehrere Spieljahre beobachten | **erledigt** auf „Lichtung im Jahreslauf“ (2 Jahre, A10); Landschaftskarte nicht gemessen (Rechenzeit des Wassers) |
| Ü2 | 1.5.1 O4: Stickstoff geernteter Nahrung verlässt den Kreislauf | **erledigt** (L11) |
| Ü3 | 1.5.1 O5: Rechenzeit Wasser und Standardkarte; O6: Fischen trägt kaum bei | offen → 1.21 bzw. 1.9 |
| Ü4 | Grafikkarte, Windows-Build, Bedienung von Hand, echtes Ollama | **nicht verifiziert** – Test beim Nutzer |
| O1 | Gründung eines weiteren Baums braucht 50 Opfer – bei der Grenze 50 die ganze Bevölkerung | **Frage an den Nutzer** |
| O2 | Nach dem geschlossenen Stickstoffkreislauf begrenzt die Biomasse des Baums den Nachwuchs (Lichtaufnahme der Krone) | beobachten; Wachstum bis 50 dauert mehrere Spieljahre |

## 4. Arbeitspakete
| AP | Inhalt | Status |
|---|---|---|
| AP0 | Bestandsprüfung, echte Prüflinge aus 1.5.1 (`tests/test_save_fixtures.gd`), Prüfdatei, Plan | **erledigt** |
| AP1 | **Baum als Datensatz** mit Vorräten, Licht, Erhaltung, Bodenstickstoff unter der Krone, Bilanz (M1) | **erledigt** |
| AP2 | **Wurzelbeet:** Biomasse einbringen (Handlung `bring_biomass_to_bed`), Verarbeitung, Verlust, Rest; Abweisung nicht-biologischer Stoffe (M1, A4) | **erledigt** |
| AP3 | **Nachwuchs** (M2, M3, A1–A3, A5): Plätze, Phasen, Keimling sichtbar, Freigabe, Jugendzeit, Abstammung | **erledigt** |
| AP4 | **Bevölkerungsgrenze** (M4, A8) | **erledigt** |
| AP5 | **Gründungsprojekt** (M5, A6) mit gekennzeichneter Testausführung | **erledigt** |
| AP6 | **Baumfenster, Speichern** (M6, A7) | **erledigt** |
| AP7 | **Abnahme und Lieferung** | **erledigt** (23.12.2026) |
