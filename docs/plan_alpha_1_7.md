# Plan Alpha 1.7 – Vererbung und Mutationen (Prompt 7, Teil 2)

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.7“ (Muss, Abnahme), Prompt 7 §3, §5, §9–11, §13, §16–18
(`design/prompts/prompt_07_lebensbaum_fortpflanzung_vererbung.txt`), Excel `genetics` (6), `breeding` (2), `body_parts`,
Entscheidung **D20** des Nutzers („alle Updates bis 1.20“).
**Ziel:** Nachkommen unterscheiden sich sichtbar und funktional. Mutationen haben Nutzen **und** Kosten.
**Beginn:** 20.12.2026 im Chat (D11, D20), als Entwurf auf `wip/alpha-1.6` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.7`.
**Lieferung:** `main` und `version/alpha-1.7`.

**Nicht in 1.7** (Roadmap): Strahlung als Ursache (1.20), Tiere als Merkmalsquelle (1.9, Herkunftsstruktur vorbereitet),
Wasserhaushalt der Wesen (Plan 1.3 P2 – deshalb kosten größere Blätter Blattpflege, nicht Wasser).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.6** (Lebensbaum, Wurzelbeet, Keimlinge, Abstammung, Gründung).

| Punkt | Befund | Quelle |
|---|---|---|
| Gene | `Creature.base_genes` aus `CreatureGenerator.make_genes` (Höhe, Größenfaktor, Rumpf, Arme, Beine, Haut- und Blattfarbe, Blattform, -zahl, -größe); der Bauplan entsteht nur aus Genen + Startwert | `creature_generator.gd` |
| Nachwuchs 1.6 | jeder Keim bekam eigene Gene aus seinem Startwert („Grundbauplan des Baums“ nur als Text) – keine Vererbung, keine Mutation | `reproduction_system.gd` |
| Excel | 6 Merkmale (`genetics`): Größe, Kopfblätter, Hautfarbe, Arm-Anzahl, Blattform, Widerstandsfähigkeit mit Erblichkeit und Mutationschance; „20+ / 20−“ ohne Definition; `breeding` Z003 „Prothese nicht vererbt“ (Designnotiz P4) | `data/generated/excel/genetics.json`, `breeding.json` |
| Körper | Prothesen sind Teile vom Typ `prosthesis` (Holz, Kupfer); Verletzungen in `Health`; ein verlorener Teil ändert den Bauplan, nicht die Gene | `body_plan.gd`, `health.gd` |
| Darstellung | `CreatureView` baut aus dem Bauplan, der Animator aus den Teilgrößen – alle Varianten des Zweibeiners sind darstellbar | `scripts/world/creature_view.gd` |

## 2. Entscheidungen (mit Grund)

| Nr | Entscheidung | Grund |
|---|---|---|
| G1 | **Merkmale in `data/config/genetics.json`**, Erblichkeit und Mutationschance aus der Excel, wo vorhanden (sonst Annahme). Jedes Merkmal hat Gen, Bereich, Struktur, Teiltypen, Wirkung, Kosten, Sichtbarkeit, Status | Prompt 7 §5; eine Quelle der Wahrheit (Excel bleibt Quelle für die Raten) |
| G2 | **Arm-Anzahl nicht unterstützt** – mit Grund geführt, nie aktiviert | Prompt 7 §11: erst mit Darstellung, Greifen, Animation |
| G3 | **Standardverteilung statt „20+ / 20−“:** normal, symmetrisch, σ = 0,15 × Bereich, `rate_factor` 1 | Prompt 7 §5 – keine erfundene Regel |
| G4 | **Kombination:** je Merkmal mit Erblichkeit der Wert des Grundbauplans des Baums, sonst eigene Streuung des Keims; ein aufgenommenes Merkmal ersetzt den Wert mit Gewicht 0,35; danach Mutation | Prompt 7 §9 „nicht beliebig alle Vorteile“ |
| G5 | **Ungültige Baupläne** (Hierarchie, Gehen, Greifen, Nahrung, Masse 6–40 kg, ≤ 8 Blätter) werden **neu gezogen** (bis 4×), danach **nicht lebensfähig**: kein Keim, keine Ressourcen gebucht, gezählt (`nonviable`) | Prompt 7 §9 verlangt die Festlegung |
| G6 | **Merkmalsaufnahme je Körperteil:** `deposit_biological_part` gibt einen abtrennbaren biologischen Teil eines toten Wesens ins Beet; übertragen werden nur die Merkmale der Teiltypen (Blatt → Blattmerkmale). Prothesen, Werkstoffe, Rumpf und Lebende abgewiesen | Prompt 7 §7, §18.4–7 |
| G7 | **Neue Gene nur bei Nachkommen:** `basal_factor`, `toughness`, `leaf_size_mut`, `growth_rate` fehlen bei der Startbevölkerung → Vorgabe 1, Verhalten wie 1.6, „Lichtung“ bitgleich | Gleichheitsnachweis |
| G8 | **Kosten je Vorteil:** Energiebedarf ↓ → langsamer (× √Faktor); Widerstandsfähigkeit ↑ → Grundumsatz ×; Blattgröße ↑ → Blattpflege × Faktor²; Wachstum ↑ → mehr Stickstoff je kg | Roadmap „Nutzen und Kosten“ |
| G9 | **Entwicklermodus:** `LifeTreeModule.force_mutation(Merkmal)` – nächster Keim mutiert dieses Merkmal, Ereignis „warning“ und Abstammung „ENTWICKLERMODUS“; keine Strahlung | Prompt 7 §10 |
| G10 | **Spielstand:** keine Formatänderung; Baum-Datensatz bekommt `base_genes`, `traits`; Keim-Plätze tragen Gene, Quellen, Mutationen; Migration 1.6 → 1.7: Bäume ohne Grundbauplan erhalten den eines neuen Spiels | Prompt 7 §17 |
| G11 | **Importer** bildet jede Excel-Zeile `genetics` auf das Spielmerkmal ab (`game_trait`, `game_gene`) oder warnt | Prompt 7 §5 „Importer erweitern“ |
| G12 | **D22 kommt in 1.7** (Wunsch des Nutzers vom 23.12.2026, 11:49, während der Abnahme): Anderssein und Fremdteile aus Stein, Kupfer, Holz. Tierteile → 1.9, selbst einbauen → 1.14 | 1.7 ist die Version der sichtbaren Unterschiede; vor 1.9 gibt es keine Tiere |
| G13 | **Keine eingebaute Bewertung:** Merkmale haben Auffälligkeit, aber kein Vorzeichen; die Richtung kommt nur vom Betrachter (Neugier − Vorsicht, Hunger) und aus Erfahrungen | Prompt 4 §4, 7 §11, 10 §2 und §10 |
| G14 | **„Anders“ = anders als das, was dieses Wesen gesehen hat** (gleitendes Gewohnheitsbild) statt fester Norm; häufig Gewordenes ist normal | sonst wäre eine Norm eingebaut |
| G15 | **Haltung getrennt vom Vertrauen**, gespeichert in der vorhandenen Beziehung (`RelationshipStore`), Verhalten nur als Optionen des `DecisionSystem` | keine zweite Beziehungsverwaltung, kein zweiter Entscheider |
| G16 | **Fremdteile leben nicht:** Grundumsatz, Speicher und Kraft nur aus lebendem Gewebe; gilt auch für Prothesen. Ältere Spielstände werden umgerechnet | ein Kupferteil machte sonst hungrig, weil der Speicher mitwuchs |
| G17 | **Schutz aus Materialdaten** (Härte, Bruchverhalten), nur gegen mechanischen Schaden; Teile zerbrechen und fallen als Stück ab | kein Materialname entscheidet; Masse bleibt erhalten |
| G18 | Profil „statisch“: nur Fremdteile fallen auf; ohne Fremdteile tut das System nichts | Gleichheitsnachweis „Lichtung“ |

## 3. Aufgabenliste mit Nachweis

| Nr | Aufgabe | Stand | Nachweis | AP |
|---|---|---|---|---|
| V1 | Merkmalsdefinitionen, nicht unterstützte bleiben aus | **erledigt** | `TestInheritance._t01_traits` | AP1 |
| V2 | Kombination Grundbauplan + aufgenommene Merkmale, bestimmt, keine automatische Verbesserung | **erledigt** | `_t02_compose` | AP1 |
| V3 | Mutationen mit Rate, Grenzen, Entwicklermodus | **erledigt** | `_t03_mutation` | AP2 |
| V4 | Merkmalsaufnahme über Körperteile; nicht dupliziert; Arm-Verlust und Prothese nicht vererbt (§18.4, 6, 7) | **erledigt** | `_t04_part_uptake` | AP3 |
| V5 | Sichtbar und funktional (§18.8) | **erledigt** | `_t05_visible_functional` | AP3 |
| V6 | Ungültige Kombinationen kontrolliert (§18.9) | **erledigt** | `_t06_invalid` | AP2 |
| V7 | Speichern/Laden, Migration 1.6 → 1.7 | **erledigt** – am echten Prüfling `save_v6_alpha16_jahreslauf.json` | `_t07_save_load`, `tests/test_save_fixtures.gd` | AP4 |
| V8 | Startbevölkerung unverändert, „Lichtung“ bitgleich | **erledigt**, Prüfsummen gleich | `_t08_start_population`, `tools/state_hash.gd` | laufend |
| V9 | Mutation messbar in der Simulation | **erledigt**: Blattgröße 1,4 → 706 statt 360 J Licht in 120 s, Blattpflege × 1,96 | `_t09_measured` | AP3 |
| V10 | Vergleichsansicht (§16), Abstammung mit Merkmalen und Mutationen (§13) | **erledigt** – Baumfenster (B); Bedienung von Hand nicht verifiziert | `TreeInspector.compare_text` | AP4 |
| V11 | Sichtbare Unterschiede in `CreatureView`/Animator, Bild | **erledigt**: 7 sichtbare Merkmale an ihren Grenzen in den gebauten Netzen gemessen, 8 Bewegungen je Variante ohne Ablehnung | `_t10_view_and_animation` (10 Prüfungen), Bild `docs/bilder/alpha17_merkmale.png` (`tools/capture_inheritance.gd`) | AP4 |
| V12 | Wissen der Wesen: nur Wahrgenommenes (keine Gene) | **erledigt** (Wesen lesen keine Gene; `inspect_tree` zeigt nur sichtbare Keimlinge) | Durchsicht des Codes, keine eigene Prüfung | AP4 |
| V13 | Keine eingebaute Bewertung; „Lichtung“ unverändert | **erledigt**: 400 Betrachter, 128 Bewunderung, 144 Abscheu, 128 ohne Haltung, Mittel −0,010 | `TestAppearance._t01_no_rating`, `_t11_lichtung`, Prüfsummen | AP6 |
| V14 | Gewohnheitsbild, Gewöhnung, Neugeborene ohne Vorurteil | **erledigt** | `_t02_norm` | AP6 |
| V15 | Nur Sichtbares | **erledigt** | `_t03_visible_only` | AP6 |
| V16 | Teile einbauen und ausbauen (Göttermenü), Masse, Kosten | **erledigt** | `_t04_build_in`, Szenentest in `run_tests.gd` | AP6 |
| V17 | Schutz, Abnutzung, Bruch | **erledigt** | `_t05_shield` | AP6 |
| V18 | Nicht vererbt, nie Biomasse | **erledigt** – dabei behoben: Metall an einem ins Beet gegebenen Teil verschwand | `_t06_not_inherited` | AP6 |
| V19 | Zwei Charaktere, ein Anblick; Gesten von selbst; Selbstwahrnehmung; keine Gewalt | **erledigt** | `_t07_two_characters`, Bild `alpha17_anderssein.png` (gestellt) | AP6 |
| V20 | Erfahrung überwiegt, Einfluss anderer nach Vertrauen, Selbstbild, Bedürfnisse zuerst | **erledigt** | `_t08_experience`, `_t09_social_and_self`, `_t10_needs_first` | AP6 |

## 4. Arbeitspakete
| AP | Inhalt | Stand |
|---|---|---|
| AP0 | Prüflinge aus 1.6, Plan | erledigt |
| AP1 | Merkmale, Kombination, Importer | erledigt |
| AP2 | Mutation, Entwicklermodus, ungültige Baupläne | erledigt |
| AP3 | Merkmalsaufnahme, Wirkungen in Stoffwechsel/Gesundheit/Entwicklung | erledigt |
| AP4 | Ansichten, Bild, Speichern, Doku | erledigt |
| AP6 | Anderssein und Fremdteile (D22), vor der Lieferung eingeschoben | erledigt |
| AP5 | Lieferung: Beobachtungslauf über zwei Spieljahre (3 → 17 Wesen, keine Toten, ein Lauf; `docs/test_reports/alpha17_zwei_jahre.csv`, `docs/bilder/alpha17_bevoelkerung.png`), Gesamtläufe 1.331/1.331 auf Godot 4.7.2 und 4.5, Szenen 10/10, Python 40/40 | **erledigt** (23.12.2026) |

## 5. Offene Punkte
| Nr | Punkt | Wohin |
|---|---|---|
| O1 | Wasserbedarf größerer Blätter (Roadmap-Beispiel) – kein Wasserhaushalt der Wesen | später (Plan 1.3 P2) |
| O2 | Tiere als Merkmalsquelle (Herkunft `source` ist frei beschreibbar vorbereitet) | 1.9 |
| O3 | Befund aus V11, älter als 1.7: Durch das Runden auf ganze Voxel stehen die Fußsohlen in der Darstellung bis etwa 3 cm über dem Boden (40 Startkörper: 10–32 mm) – reine Anzeige | 1.23 (Grafik und Animation) |
| O4 | Haltungen zu Merkmalsgruppen; Gespräche über das Aussehen; Wesen bauen Teile selbst ein | 1.14 |
| O5 | Tierteile als Einbau und Merkmalsquelle (D22 c) | 1.9 |
| O6 | Wärmeleitung von Metall am Körper bei Kälte und Hitze | später, nicht zugeordnet |
