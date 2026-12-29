# Plan Alpha 1.18 – Mechanik II: Rollen, Rad, Wagen, Winde, Flaschenzug, Fahrstuhl

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 7 „1.18 Mechanik II“, Prompt 12 §11; Entscheidungen **D16** (Fahrstühle in die Tiefe), **D20**.
**Ziel:** Schwere Lasten bewegen sich mit wirklichen Vorrichtungen. Kraft und Weg tauschen sich aus, Energie entsteht nie. In tiefe Schächte
und hohe Bauten kommt man mit einem Fahrstuhl aus Plattform, Seil und Winde oder Flaschenzug.
**Beginn:** 29.12.2026 im Chat (D11), auf `wip/alpha-1.17` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.18`.
**Lieferung:** `main` und `version/alpha-1.18` (nach 1.17).

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Hebel (Drehpunkt, Biegebruch des Stabs), Schlitten (Reibung), Ziehen | `HeavyWork` | 1.12 |
| Schnur mit Reißkraft, Seil aus mehreren Schnüren | `FiberSystem.twist_cord`; dicke Seile fehlen | 1.8 |
| Leitern mit senkrechtem Weg in der Wegsuche | `LadderSystem`, `NavigationService.add_link` | 1.8 |
| Stollen, Etagen der Wegsuche, Grabtiefe höchstens drei Blöcke | `NavDecks`, `DigPlanner`, D16 | 1.4, 1.15 |
| Bauvorlagen mit Rollen und Verbindungen, gemeinsame Projekte | `BuildingSystem`, `ProjectSystem` | 1.12 |
| Loch bohren, Schaftloch, Zapfen | `lithic.holes`, `MaterialProcessSystem` | 1.8, 1.15 |
| Lasttiere mit Geschirr | `PackAnimal` | 1.11 |

Lücken, die 1.18 schließt: nichts rollt, nichts dreht sich, nichts wird senkrecht gehoben; ein tiefer Schacht ist nur mit Leitern erreichbar.

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| M1 | **Vorrichtungen werden an ihrer Geometrie erkannt**, nicht an einem Namen: ein Rad ist eine Holzscheibe (Länge höchstens 0,4 × Durchmesser) mit einem Loch in der Mitte; eine Achse ein Rundstab, der hineinpasst; eine Trommel ein dicker Rundstab in zwei Lagern | keine Parallelsysteme, wie Boot, Leiter und Schlitten |
| M2 | **Rollwiderstand** F = N · (δ_Last + δ_Boden) / D für Rollen, F = N · (μ_Lager · r_Achse + δ_Boden) / r_Rad für Räder; dazu die Hangabtriebskraft | nachrechenbar; große Räder rollen leichter, weicher Boden schwerer |
| M3 | **Ein Wagen steigt keine Stufe:** Ein Rad kommt nur über Hindernisse, die niedriger sind als sein Halbmesser, mit stark wachsender Kraft. Blockstufen (0,5 m) sind für Wagen eine Wand; sie brauchen ebene Wege oder Rampen | Prompt 12 §11 „Blockade“ |
| M4 | **Winde:** F_Hand · R_Kurbel · η = F_Last · r_Trommel. Seil, Balken und Lager haben Grenzen; lässt man los, hält nur eine Sperre | Energie bleibt erhalten, Verluste gebucht |
| M5 | **Flaschenzug:** n tragende Seilstränge, jede Rolle mit Wirkungsgrad; ein Seil über einen glatten Ast hat 40 %, eine drehende Rolle 90 % (Annahmen) | Übersetzung aus der Zahl der Stränge |
| M6 | **Gekoppeltes Drehsystem:** zwei Räder über Seil oder Zapfen; Drehmoment und Drehzahl nach den Halbmessern | Prompt 12 §11 |
| M7 | **Fahrstuhl (D16)** = Bock über dem Schacht, Plattform, Seil und Winde oder Flaschenzug. Er verbindet Sohle und Rand in der Wegsuche. Oben kurbelt jemand, oder wer auf der Plattform steht, zieht sich mit dem Flaschenzug selbst hoch. Die Fahrzeit folgt aus Gewicht, Höhe und Muskelleistung | D16: in die Tiefe nur über Treppen, Leitern oder Fahrstühle |
| M8 | **Seil reißt, Plattform fällt:** Überlast, Verschleiß und ein geschwächter Balken führen zum Bruch; der Fallschaden folgt aus der Höhe | keine unsichtbare Sicherheit |
| M9 | **Bauen über die vorhandenen Bauvorlagen** (1.12): Vorlage „Hebewerk“ mit Beinen, Balken, Trommel, Kurbel, Seil, Plattform | gemeinsame Projekte funktionieren ohne neuen Code |
| M10 | **Verhalten aus Bedarf:** schwere Last, die niemand ziehen kann → Rollen unterlegen; oft getragene Lasten → Karren; tiefer Schacht mit Erz → Hebewerk. Kein Freischalter | kein Technologiebaum |

## 3. Arbeitspakete
| AP | Inhalt | Stand |
|---|---|---|
| 1 | Physik: Rollen, Rad und Achse, Hindernis, Winde, Flaschenzug, Drehsystem; Tests gegen Handrechnung | **erledigt** (M1) |
| 2 | Teile: Scheibe schneiden, Loch, Achse, Radsatz; Karren und Wagen; Ziehen mit und ohne Tier; Rampe, Rollen, Verschleiß | **erledigt** (M2–M9) |
| 3 | Seil, Trommel, Kurbel, Rolle; Hebewerk als Bauvorlage; Heben von Lasten | **erledigt** (M10, M11, M14) |
| 4 | Fahrstuhl: Schacht, Plattform, Fahrt, Wegsuche, Bruch und Fall | **erledigt** (M12, M13, M15) |
| 5 | Verhalten, Chronik, Göttermenü, Darstellung | **erledigt** (M16–M22, Szenen `tools/mechanics_scene.gd`) |
| 6 | Abnahme: Beobachtungslauf, vollständige Tests, Doku, Lieferung | offen |

## 4. Prüfsummen „Lichtung“
Sollwerte Plan 1.3 Abschnitt 5.

## 5. Protokoll
| Zeit | Was |
|---|---|
| 29.12. 01:10 | AP1: Plan, `MechanicsPhysics`, Prüfung M1 (9 von 9) |
| 29.12. 03:15 | AP2: `MechanicsSystem` (Rad, Karren, Gespann, Rampe, Verschleiß, Rollen), Wegklasse „wagen“, Modul `technology.mechanics`, zehn Handlungen, Darstellung. Prüfungen M1–M9: 40 von 40; Wegsuche der großen Karte (`test_world_large _t14`) 13 von 13; „Lichtung“ gleich |
| 29.12. 04:10 | AP3 und AP4: Baupläne „aufzug“ und „winde“, `MechanicsSystem.lift_spec/ride/crank/break_lift`, Fahrt in `Locomotion`, Darstellung. Prüfungen M1–M15: 64 (ein Lauf 62 von 63, die eine – M2, dünner Stamm – an die kleinen Scheiben angepasst und mit 5 von 5 wiederholt); Module 71 von 71, Bauen 34 von 34, Stollen 27 von 27, Leiter 8 von 8; „Lichtung“ gleich |

| 29.12. 06:45 | AP5: `MechanicsBehavior` (Karren bauen, Fuhre, Rampe, Aufzug vorschlagen, Teile dafür machen, Winde kurbeln) im einen Entscheider; Stämme gehen auf Rollen zum Wasser; Chronik (Rollen, Wagen, Rampe, Seilrolle, Flaschenzug, Haspel); Göttermenü „Karren hinstellen“ und „Fahrstuhl hinstellen“. Prüfungen M16–M22. Zwei Szenen mit dem vollen Entscheider: Zwei Wesen, die an einem Schacht gescheitert sind, bauen aus herumliegendem Holz und Fasern in 1070 s (1,8 Spieltage) einen Seilaufzug; ein Wesen bringt fünf Steine in 169 s mit dem Karren ins Lager und legt sich dafür eine Rampe. Mechanik 87 von 87, Bauen 37 von 37, Module 71 von 71 (4.7.2); „Lichtung“ gleich |

### Befunde
| Nr | Befund | Folge |
|---|---|---|
| M11 | Die weite Suche (seit 1.2) legt je Randabschnitt eines Suchfelds nur die beiden Enden als Durchgang an. Liegt mitten im Abschnitt eine zu hohe Stufe, fehlt der eine Teil: 30 Spalten freier Weg galten als „unerreichbar“ | Abschnitte werden an solchen Stufen geteilt (`NavClusters._build_border`), Prüfung M9 |
| M12 | Die lokale Kostensuche kannte Leitern nicht; ein Schacht mit Leiter war nur bis 24 Spalten Entfernung erreichbar | `NavigationService.dijkstra_local` kennt Verbindungen; Prüfung M9 |
| M13 | Ein Wesen (12 kg) zieht rund 73 N: auf Erde sind das 12 kg über den Boden, 21 kg auf dem Schlitten, 36 kg auf Rollen und rund 45 kg mit einem Karren von 24 cm Raddurchmesser. Auf Sand trägt der Karren kaum mehr als der Schlitten | so gewollt; Tiere (106 kg, 528 N) und Mitschieben lohnen sich |
| M14 | Ausleger statt Bock: ein Bock braucht festen Boden auf beiden Seiten des Schachts und taugt nicht vor einer Wand. Der Ausleger steht nur auf dem Rand (vorderer Pfosten am Rand, hinterer dahinter), sein Moment ist Last × 32 cm | Tragkraft bei 5 cm Holz 78 kg, bei 6 cm 135 kg (Sicherheit 2) |
| M15 | Ein Seil über einen glatten Balken (ohne Rolle) lässt nur 39 % der Kraft durch: allein käme kein Wesen hoch (106 N nötig, 73 N möglich) | der Aufzug verlangt zwei Rollen |
| M16 | Ziel am Fuß einer Leiter galt waagerecht gemessen als erreicht | `Locomotion.hanging` in `MoveToAction` |
| M17 | Verbaute Pfosten und Balken wurden seit 1.12 liegend gezeichnet | `BuildingSystem.part_transform` |
| M18 | Nach AP4 wich die Prüfsumme „spiel“ der „Lichtung“ ab: Die neue Regel „wer mehr als 1,2 m höher oder tiefer steht, ist kein Hindernis“ griff auch dort, wo es keine Stockwerke gibt | sie gilt nur auf Karten mit Leitern, Aufzügen oder Gängen; danach alle drei Prüfsummen gleich |
| M19 | In der ersten Szene mit vollem Entscheider pendelte ein Wesen zwischen „Teil für den Aufzug machen“ und „Aufgabe am Bau“ und legte jedes Mal weg, was es in der Hand hatte; ein zweites verarbeitete dieselben Fasern | Rolle, Seil und Plattform macht, wer die Aufgabe hat (`ProjectBehavior._fetch` → `MechanicsBehavior.make_step`); wer nichts zu tun hat, darf vorarbeiten; `tech["lift_make"]` zeigt anderen, woran jemand arbeitet und was er dafür braucht |
| M20 | Pfosten über rund 1,8 kg blieben liegen, weil das Aufheben für ein Projekt immer eine Hand verlangte; wer weit weg stand, meldete sofort „fehlt“; fehlende Schnur drehte niemand | in 1.12 behoben und eingemischt (Prüfung 3) |
| M21 | Eine Graspflanze gibt nur rund 5 g Fasern, ein Seil für 3 m Tiefe braucht 230 g; ein Wesen merkt sich höchstens 24 Dinge | Halme werden beim Sammeln gleich in das Bündel in der Hand gelegt (`fiber_work` mit `add`), Prüfung M19 |
| M22 | Gewichte im Entscheider: Mit 0,18–0,26 kam der Wunsch nach einem Aufzug nie gegen das Erkunden (0,45 × Neugier) an | auf die Höhe anderer Bauarbeiten gesetzt (0,4–0,5); Spielwerte |
| M23 | Pfosten von 1,4 m und mehr geben die Sträucher der Karten nicht her (Äste höchstens 1,2 m). Ohne Treibholz, tote Bäume oder Hilfe des Spielers entsteht kein Aufzug | bekannt; Bäume fällen ist kein Teil von 1.18 |
