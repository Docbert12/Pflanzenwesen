# Plan Alpha 1.9 – Ökosystem II: Tiere, Jagd, tierische Werkstoffe

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.9“ (Muss 1–11, Abnahme), Prompt 8 §3–4, §7–10, §15–20
(`design/prompts/prompt_08_oekosystem_tiere_landwirtschaft.txt`), Prompt 7 §7 (Merkmale von Tieren), Excel `species`
(Blatt „06_Kreaturen“), Entscheidung **D20** („alle Updates bis 1.20“).
**Ziel:** Wildtiere mit eigenem Körper und Verhalten, Nahrungsketten; die Wesen fliehen, verteidigen sich, jagen und nutzen
tierische Werkstoffe.
**Beginn:** 21.12.2026 im Chat (D11, D20), als Entwurf auf `wip/alpha-1.8` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.9`.
**Lieferung:** `main` und `version/alpha-1.9`.

**Nicht in 1.9** (Roadmap): Zähmung, Zucht durch Wesen, Lastentragen, Landwirtschaft (1.11), Trinken als eigener Bedarf
(Wasser kommt bei Pflanzenwesen und Tieren weiter mit der Nahrung, Plan 1.3 P2), Reiten.

## 1. Bestandsprüfung (Prompt 8 §1, §3)

| Punkt | Befund | Quelle |
|---|---|---|
| Akteure | nur `Creature` (Pflanzenwesen): Körper, Stoffwechsel, Gesundheit, Bewegung, Geist in einer Klasse | `scripts/agents/creature.gd` |
| Bewegung | `Locomotion` auf `Creature` getippt; Wegsuche, Ausweichen nur unter Wesen | `locomotion.gd` |
| Handlungen | `ActionExecutor`/`ActionValidator` suchen den Handelnden mit `ctx.creature` | `action_executor.gd`, `action_validator.gd` |
| Stoffwechsel | `Metabolism` ist allgemein (Licht, Blätter = 0 möglich); Werte aus `life.json` | `scripts/biology/metabolism.gd` |
| Körper | `BodyPlan` allgemein; `capabilities()` und `BodyCapabilities` nur für den Zweibeiner | `body_plan.gd` |
| Pflanzen | Ökosystem mit zwei geschlossenen Bilanzen; kein Abweiden von Blättern | `ecology_system.gd` |
| Nahrung | Nahrungsbilanz geschlossen; kein Fleisch | `resource_ledger.gd`, `ecology.json → foods` |
| Excel | 108 Einträge: 45 Pflanzen-, 30 Allesfresser, 16 Fleischfresser (je Familie Stufen L1 … L12: 3 oder 4 Einträge), 15 Pilzwesen, Mutterbaum, Setzling; Körperteile KT001–KT0xx; Werte Größe, LP, Angriff, Verteidigung, Tempo, Tragkraft, Erfahrungspunkte | `data/generated/excel/species.json`, `body_parts.json` |
| Pilzwesen | Körperteile KT005 (Pilzkopf) + KT015 (Beinprothese) – kein beschriebener Körperbau | Excel |
| Werfen, Schneiden | Wurf mit Schaden an Wesen, Speer, Schneiden mit Härteunterschied (1.8) | `throw_system.gd`, `abrasion_system.gd` |
| Zonen | A/B/C; Bestandsmodelle für Tiere ausdrücklich für 1.9 vorgesehen | `zones_module.gd` |

## 2. Entscheidungen (mit Grund)

| Nr | Entscheidung | Grund |
|---|---|---|
| T1 | **Gemeinsame Akteursbasis `Actor`** (`scripts/agents/actor.gd`): Körper, Stoffwechsel, Gesundheit, Bewegung, Handlungsfelder; `Creature` und neues `Animal` erben davon. `ctx.actor(id)`; `Locomotion`, `ActionValidator`, `ActionExecutor` arbeiten auf `Actor`. Je Handlung eine Liste erlaubter Akteure (`actors`, Vorgabe nur Pflanzenwesen) | Muss 1 „keine Parallelimplementierung“; reine Umschichtung, Prüfsummen „Lichtung“ gleich |
| T2 | **Tiere in eigenem Modul `ecology.animals`** (`AnimalsModule`, `ctx.animals`, `AnimalSystem`), optionaler Spielstandabschnitt; nur Profil „kreislauf“ und nur Karten mit `animals` in der Kartenvorlage | Gleichheitsnachweis; Format 6 bleibt |
| T3 | **Arten aus den Excel-Familien** in `data/config/animals.json`: Spielart = Familie (z. B. „Grasfresser“ = KR049–KR051), Stufen = Excel-Einträge der Familie (L1, L6, L12 bzw. L1, L4, L8, L12 – höchstens 10), Größe, Tempo, LP, Angriff, Verteidigung je Stufe aus der Excel; Körperbau, Stoffwechsel, Verhalten als Annahmen | Prompt 8 §3, §9; Excel maßgeblich für Namen und Werte |
| T4 | **Körper:** Vierbeiner-Bauplan (Rumpf, Hals, Kopf, vier Beine aus zwei Abschnitten, Schwanz) aus `BodyPlan`; Masse = Modellvolumen × Dichte von **Tiergewebe** (Skelettmuskel 1.059,7 kg/m³, Mendez & Keys 1960). Fähigkeiten: Gehen mit mindestens drei Beinen | gemeinsames Körpermodell; Quelle für die Dichte |
| T5 | **Stoffwechsel** mit derselben `Metabolism`-Klasse und denselben Spieleinheiten wie die Wesen; Grundumsatz ∝ Masse^0,75 (so gewählt, dass ein 14,5-kg-Tier so viel braucht wie ein Wesen gleicher Masse) | Kleiber-Form; Vergleichbarkeit (Annahme) |
| T6 | **Fressen nur echte Mengen:** Blätter abweiden (`EcologySystem.graze`, gebucht als `grazed_dm`/`n_grazed`), Nahrungsquellen und Fleisch über Reservierungen (`ActionExecutor`), Nahrungsbilanz mit Posten „von Tieren gefressen“ (`animal_eaten_kg`) und „aus Kadavern“ (`from_carcass_kg`); Kot zurück in den Boden (`dung_dm`) | Prompt 8 §5, §8; kein Bissen doppelt |
| T7 | **Masse der Tiere = Körperbau.** Wachstum, Stufen und Geburt kosten gespeicherte Energie (`growth_j_per_kg`), die nur aus gefressener Nahrung kommt; Tierbilanz: Anfangsmasse + Geburten + Wachstum = lebende Masse + Kadaver | Prompt 8 §9 „keine Masse durch Levelanstieg“ |
| T8 | **Stufen:** Fortschritt nur aus tatsächlich gefressener Menge (kg Pflanzen, kg Fleisch; Schwellen aus den Excel-Erfahrungspunkten × `xp_kg`), eine Mindestmenge je Bissen zählt; der Wechsel braucht zusätzlich die Wachstumsenergie | Prompt 8 §9 |
| T9 | **Ein Entscheider je Tier** (`AnimalBehavior`): Flucht > Fressen (Weiden, Fleisch, Aas) > Jagen (nur Fleisch- und Allesfresser) > Fortpflanzung > Ruhen/Umherziehen im Revier; Gründe sichtbar (Inspektor) | Prompt 8 §7, §18 |
| T10 | **Wahrnehmung** mit Sichtweite je Art, ohne globales Wissen; Verfolgung höchstens `chase_max_s`; Angriff in Reichweite über das vorhandene Schadensmodell (`Health.damage_part`) | Prompt 8 §8 |
| T11 | **Fortpflanzung:** reif, gesund, genug Energie, Partner der Art in Sichtweite (zweigeschlechtlich), Tragzeit, Platz (Dichte); Nachkommen mit neuen IDs, eigenen Genen (Größe, Tempo über `MutationSystem`), Abstammung | Prompt 8 §10 |
| T12 | **Grenzen:** ökologisch (Nahrung, Dichte im Revier) getrennt von technisch (`max_animals` je Karte): an der technischen Grenze keine neuen Geburten, protokolliert; nie Löschen | Prompt 8 §17 |
| T13 | **Tod und Kadaver:** Teile aus der Körpermasse nach festen Anteilen je Art (Fleisch, Fett, Innereien als Nahrung; Knochen, Haut, Sehne, Geweih/Horn als Werkstoff), Summe = Körpermasse; Reste zersetzen sich (Boden); Aasfresser fressen am Kadaver | Muss 6 |
| T14 | **Fernsimulation:** in Zone C werden nahe Tiere einer Art zu einer **Herde** (Anzahl, Masse, Energie, Lage) zusammengefasst und mit einem Bestandsmodell weitergerechnet; beim Aufstieg wieder Einzeltiere | Muss 5 |
| T15 | **Wesen und Tiere:** Gefahr aus Wahrnehmung (Fleischfresser in Sicht, Angriff) → Option Flucht; Verteidigung (Schlag, Wurf); Jagd (Werfen, Speer aus 1.8); Zerlegen mit Schneide (Funktion „schneiden“) | Muss 7 |
| T16 | **Tierische Werkstoffe:** Knochen/Geweih → Ahle, Nadel (Spitze + Öhr), Picke über Schaben/Bohren (1.8); Haut schaben; Sehne → Schnur (FiberSystem); **Nähen** (Nadel + Schnur + Hautstücke); **Körperhülle** mindert den Kälteaufschlag im Stoffwechsel | Muss 8 |
| T17 | **Bogen:** Bogenstab (Holzstab) + Sehne; Zugkraft aus Biegebalken (k = 48·E·I/L³), Energie ½·k·x², Pfeil v = √(2·η·E/m); Flug über das Wurfmodell | Muss 9 |
| T18 | **Merkmale von Tieren** über das Wurzelbeet: nur Merkmale, deren Teiltyp der Tierteil trägt (z. B. Haut → Widerstandsfähigkeit), mit Herkunft „Tier“; Bein ≠ Laufen des Tiers | Muss 10, Prompt 8 §16 |
| T19 | **Pilzwesen:** importiert, Körperform **offen** (Pilzkopf + Beinprothese beschreibt keinen Körper) – ausdrücklich gekennzeichnet, nicht spielbar | Muss 11, Prompt 8 §3 |
| T21 | **Raubtiere und Pflanzenwesen am Spielbeginn** (Befund aus 1.13/1.14: ein Schattenwolf tötet auf „Seenland“ in 130 s 3 von 10 Wesen). Ursache: ein totes Pflanzenwesen wird kein Kadaver mit Fleisch – der Jäger bleibt hungrig und jagt sofort das nächste. Lösung: (a) der Jäger merkt nach `taste_bites` (2) Bissen, dass Wesen kein Fleisch geben, und jagt sie `taste_memory_days` (8) Spieltage nicht mehr (eigene Erfahrung, im Spielstand); (b) Tiere gehen als Beute vor; (c) Reviere von Jägern der Wesen liegen beim Start mindestens `predator_min_m` (50 m = Revier 30 + Sicht 14 + Umkreis der Wesen 6) vom Lebensbaum. Werte sind Annahmen. Raubtiere bleiben gefährlich: Bisse verletzen, wer ins Revier wandert, muss fliehen | D21: mit 3 Startwesen wäre der Befund das Ende der Bevölkerung |
| T22 | **Tierteile im Körper (D22 c):** Knochen, Geweih und Haut als Einbau über dieselbe Liste wie Stein und Kupfer (`creature_defaults.json → inlays`), eigene Stelle „Hörner“; Bisse sind mechanischer Schaden, Einlagen und gewachsene Hörner fangen sie ab (`BodyPlan.guard_on`) | eine Einbauregel für alle Materialien |
| T23 | **Horn wird vererbbar (D22 c):** neues Merkmal `hoerner` (Gen `horn_size`, 0–1), entsteht **nie von selbst** (Vorgabe 0, keine Mutation), nur aus Horn oder Geweih eines Tieres im Wurzelbeet; gewachsenes Horn ist lebendes Gewebe, kein Fremdteil. Zwei Arten tragen Hörner (Wiesenläufer, Waldkuh; Annahme – die Excel nennt keine) | Wunsch des Nutzers; Prompt 7 §7 (nur unterstützte Körperstruktur: Darstellung, Masse, Schutz und Animation sind jetzt vorhanden) |
| T24 | **Kleidung ist zu sehen:** Die getragene Körperhülle färbt Rumpf, Oberarme und Oberschenkel und fällt anderen auf (`BodyPlan.wrap`, `Creature.refresh_look`); das lose Stück wird beim Tragen nicht zusätzlich gezeichnet | bisher war sie unsichtbar |
| T25 | **Kupfer im Lebensbaum (D23 a):** `TreeMinerals` – Kupfer, Stein und Feuerstein im Wurzelbeet werden **nie Biomasse** (Prompt 7 §6) und nie ein Gen (Prompt 7 §3), sondern ein eigener Vorrat (höchstens 60 kg). Jeder neue Keim legt daraus dünne Platten zurück (Brust, Arme, Stirn, Beine – paarweise, höchstens 45 % der lebenden Masse), bei der Freigabe sitzen sie im Körper. Leerer Vorrat → wieder normale Wesen. Bilanz je Material geschlossen | Wunsch des Nutzers „gibt Kupfer in den Baum, um nur seinesgleichen zu produzieren“ ohne Verstoß gegen Prompt 7 |
| T26 | **Zurück zum Ursprung (D23 a):** Aufgenommene **Tiermerkmale verblassen** in 16 Spieltagen, solange kein lebendes Wesen sie trägt (seltener in Nachkommen, am Ende vergessen); ein noch nie vererbtes Merkmal hat vorher 32 Tage Zeit. Merkmale von Wesen (1.7) verblassen nicht | Wunsch des Nutzers „zurück zum Ursprung führen“ |
| T27 | **Volle Bissen im Vorrat** (`FoodStoreSystem.join_small`): Eine Wildgetreidepflanze gibt nur wenige Gramm Körner. Im Beobachtungslauf zu 1.8 lagen dadurch 1.183 winzige Portionen im Vorrat (Median 6 g), und wer daraus aß, holte jede einzeln. Jetzt werden kleine Portionen derselben Nahrung im selben Zustand beim Einlagern zu Bissen zusammengelegt, und aus dem Vorrat nimmt ein Wesen eine Handvoll. Masse, Energie und Nährstoffe bleiben genau erhalten | Körner lassen sich zusammenschütten; ein Wesen mit vollem Vorrat soll nicht hungern, weil es krümelweise isst; Rechenzeit |
| T28 | **Rechenzeit:** Ruhende Stücke werden in Wärme- und Phasenmodell übersprungen (ein Vergleich statt einer Rechnung, bitgleich); fast umgebungswarme Stücke tauschen in Welten mit Jahreszeiten jede Sekunde statt in jedem Takt Wärme aus (`ThermalSystem.calm_interval_s`, exakte Lösung mit der ganzen Zeit) | gemessen auf „Seenland“: 1,86 → 0,38 ms je Takt; mit den vielen Stücken ab 1.10 wächst der Anteil sonst weiter |
| T29 | **Ruhiger See:** Der Beobachtungslauf auf „Seenland“ zeigte, dass das Wassermodell 80 % der Rechenzeit brauchte, weil ein See mit Bachzulauf nie zur Ruhe kam. Drei Änderungen, nur in Welten mit Wasserkreislauf: (1) Der Wasserkreislauf weckt nur Spalten am Rand eines Beckens (`HydrologySystem.edge`), denn gleichmäßige Buchungen ändern im Becken keinen Spiegelunterschied; (2) das überspülte Ufer auf Seehöhe wird wie der See gebucht (`shore_of`; Regen darauf zählt als Wasser, nicht als Bodenfeuchte); (3) Ruheschwelle 1 mm statt 0,01 mm. Gewählt nach Messungen mit 0,1 / 0,5 / 1 / 2 mm. Der Zustand bleibt reine Funktion der Simulationszeit: geladenes Spiel = ununterbrochenes Spiel, bitgleich. **Nachtrag 28.12.:** Der Gesamtlauf fand eine Lücke (A14/Ü2): Am Rand der überspülten Fläche schlief Wasser mit Gefälle, ein geladenes Spiel rechnete dort weiter. Jetzt wachen Rand und versickerte Filme mit; Regel „kein Paar schläft mit Gefälle“ wird geprüft. **Nachtrag 2 (28.12.2026):** Der vollständige Lauf auf Godot 4.5 zeigte noch einen Unterschied in der letzten Stelle: Der JSON-Leser der Engine verliert die letzten Ziffern kleiner Zahlen (0,0003 … verliert rund 100 Einheiten der letzten Stelle). Wetter und Wasserkreislauf stehen deshalb zusätzlich als Bytes im Abschnitt `world.climate` (`exact_b64`, `SaveManager.with_exact`/`from_exact`). Andere Abschnitte bleiben, wie sie sind; dort sind Abweichungen in der letzten Stelle nach dem Laden möglich (nicht geprüft). |
| T30 | **Stellen ohne Weg:** Findet ein Tier zu Futter, Beute oder Partner keinen Weg, merkt es sich die Stelle für sechs Spielstunden (`Animal.no_way`; `animals.json` `no_way_s`, `no_way_radius_m`, `no_way_max`, Annahmen) und wählt etwas anderes. Ohne das stand es bis zum Verhungern vor dem Futter am anderen Ufer. |
| T31 | **Tiere überleben ein Jahr:** Der Beobachtungslauf (64 Tage, „Seenland“) endete für die Tiere am Tag 32: 26 von 27 verhungerten. Ursache (gemessen): Startbestand mit Tieren bis 640 kg auf 1,7 ha, Bedarf rund 28 kg Blätter am Tag bei 24 kg Bestand; im Winter kein Futter. Lösung: Start nur mit der ersten Stufe (`start.stage_weights` [1,0]), Geschlechter abwechselnd; hungrige Pflanzen- und Allesfresser fressen dürres Gras und Laub aus der Streu des Ökosystems (`EcologySystem.graze_litter`, ein Rest von 50 g/m² bleibt liegen; verdaulich 0,25 statt 0,6; 40 g Nährstoffe je kg; Annahmen). Herden in der Ferne ebenso. Größere Tiere entstehen weiter durch Wachstum und Stufen. | Verhungern alle Tiere im ersten Jahr, gibt es keine Nahrungskette; die Streu ist im Modell da (3,9 t auf der Karte) und wird sonst nur zersetzt |
| T32 | **Kartenrand:** Für Karten, die ein Ausschnitt sind, geht die Landschaft hinter dem Rand weiter. Zuzug: Alle 6 Spielstunden je Art mit der Wahrscheinlichkeit 1 − e^(−Rate × fehlende Tiere × Zeit), Maß ist der Startbestand der Karte (`wanted`, im Spielstand); Zufall nur aus Welt, Art und Zeit, kein eigener Zustand. Abzug: Hunger über 90 % und nichts zu fressen in Sicht → zum nächsten Rand und fort. Masse in der Tierbilanz (`arrived_kg`, `left_kg`), Protokoll `animal_arrived`/`animal_left`. Inseln: kein begehbarer Rand, also weder noch. | Auf 1,7 ha kann ein einzelner Wolf keine Beute auf Dauer finden; ohne Austausch mit der Umgebung verschwindet jede kleine Teilpopulation für immer |
| T33 | **Flucht mit Ausweg:** Endet der gerade Fluchtweg im Wasser oder an einem Steilhang, wählt das Tier die erste begehbare Richtung schräg an der Gefahr vorbei (bis 100°, auch kürzere Strecken); Stellen ohne Weg gelten auch auf der Flucht (`no_way`) | Dauerlauf A11: zwei Grasfresser standen am Ufer und forderten 86-mal denselben unmöglichen Weg an, statt zu fliehen |
| T34 | **Vorgemerkt für 1.11 (Tierhaltung):** Im zweiten Jahr wachsen die Grasfresser auf Stufe 2 (rund 100 kg) und brauchen mehr, als 1,7 ha hergeben; 25 von 27 toten Tieren verhungerten, meist im Frühling und Sommer des zweiten Jahres. Frisches Gras machte nur 22 kg der gefressenen 3,4 t Trockenmasse aus, der Rest war Streu | Abwandern schon bei anhaltendem Hunger, Zuzug und Futterangebot aufeinander abstimmen; gehört zu Weide und Haltung, nicht in eine bereits geprüfte 1.9 |
| T20 | Spielstand: keine Formatänderung; Prüflinge 1.8 laden ohne Migration | Format 6 |

## 3. Aufgabenliste mit Nachweis
Prüfungen in `tests/test_animals.gd` (Z1–Z28), sonst wie angegeben.

| Nr | Aufgabe (Roadmap „Muss“) | Nachweis | Status |
|---|---|---|---|
| M1 | Gemeinsame Akteursbasis, ein Executor, Handlungen je Akteur | Z1 | erledigt |
| M2 | Ein Pflanzenfresser vollständig: suchen, weiden, Stoffwechsel, Flucht, Fortpflanzung, Tod | Z4–Z8, Z10 | erledigt |
| M3 | Allesfresser und Fleischfresser: Jagd, Fressen am Kadaver | Z7, Z11 | erledigt |
| M4 | Arten aus der Excel mit Stand „importiert / darstellbar / spielbar“; Pilzwesen offen | Z2, Z21, `docs/species_status.md` | erledigt |
| M5 | Entwicklungsstufen nur nach gefressener Menge, Wachstum kostet Energie | Z9 | erledigt |
| M6 | Nahrung ohne doppelten Bissen, Bilanzen geschlossen | Z4, Z5, Z11, Z15 | erledigt |
| M7 | Dichte, Revier, technische Grenze ohne Löschen | Z8, Z22 | erledigt |
| M8 | Fernsimulation: Herden in Zone C und zurück | Z20 | erledigt |
| M9 | Tod und Kadaver: Teile ergeben die Körpermasse, Zerfall in den Boden | Z10 | erledigt |
| M10 | Wesen und Tiere: Gefahr, Flucht, Verteidigung, Jagd, Zerlegen, Fleisch essen | Z13–Z15 | erledigt |
| M11 | Tierische Werkstoffe: Ahle, Nadel mit Öhr, Picke, Haut schaben, Sehnenschnur, Nähen, Körperhülle | Z16, Z17 | erledigt |
| M12 | Bogen mit Federmodell, Pfeilflug | Z18 | erledigt |
| M13 | Merkmale aus Tierteilen mit Herkunft, Tierteile im Körper, Hörner (D22 c) | Z19, Z23 | erledigt |
| M14 | Kupfer und Stein im Lebensbaum, Verblassen (D23 a) | Z24 | erledigt |
| M15 | Raubtiere schützen die Startbevölkerung nicht vor Gefahr, aber vor dem Auslöschen (T21) | Z22; Beobachtungslauf auf „Seenland“ | erledigt: in zwei Spieljahren kein Biss auf ein Wesen, 3 → 16 Wesen, keine Toten |
| M16 | Volle Bissen im Vorrat (T27) | `tests/test_food_supply.gd` B3 „Kleine Portionen“, „Handvoll“ | erledigt |
| M17 | Rechenzeit: ruhende Stücke (T28), Takt mit Tieren und 50 Wesen | `tests/test_suite.gd` „Ruhendes Stück …“, Z25 | erledigt |
| M19 | Ruhiger See, überspültes Ufer, geladen = ununterbrochen (T29) | `tests/test_climate.gd` „M9 See im Regen kommt zur Ruhe“ und folgende (6 Prüfungen, darunter „Kein schlafendes Gefälle“); `tests/test_terrain.gd` A14/Ü2 | erledigt |
| M20 | Tier lässt von unerreichbarem Futter ab (T30) | Z26 | erledigt |
| M21 | Tiere überleben Winter und Jahr: Startbestand passt zur Karte, Winterfutter (T31) | Z27; Beobachtungslauf | erledigt: 23 von 25 Tieren leben nach dem ersten Jahr; im zweiten Jahr bleiben 7 (T34) |
| M22 | Zu- und Abwanderung am Kartenrand, Bilanz geschlossen, Inseln ausgenommen (T32) | Z28; Beobachtungslauf | erledigt: 10 zugezogen, 10 fortgezogen |
| M23 | Ein Tier mit dem Rücken zum Wasser weicht seitlich aus (T33) | Z7, Dauerlauf A11 | erledigt |
| M18 | Spielstand mit Tieren, Kadavern, Trächtigkeit; Prüflinge aus 1.8 | Z12; `tests/test_save_fixtures.gd` (4 Prüflinge aus 1.8) | erledigt |
| B1 | Beobachtungslauf mit 3 Wesen über zwei Spieljahre auf „Seenland“ (Karte mit Raubtieren) | `tools/oekologie_jahr.gd` | bei der Lieferung |

## 4. Arbeitspakete

| AP | Inhalt | Status |
|---|---|---|
| AP0 | Plan, Prüflinge aus 1.8 | **erledigt** (23.12.2026) |
| AP1 | Akteursbasis, ein Pflanzenfresser vollständig (Suche, Weiden, Stoffwechsel, Flucht, Fortpflanzung, Tod), Modul, Spielstand | **erledigt** |
| AP2 | Allesfresser, Fleischfresser, Jagd unter Tieren, Kadaver, Aas, Zersetzung | **erledigt** |
| AP3 | alle kompatiblen Excel-Familien, Stufen, Übersicht „importiert / darstellbar / spielbar“, Pilzwesen offen | **erledigt** |
| AP4 | Populationsdynamik, Dichte, Revier, technische Grenze, Herden in der Ferne | **erledigt** |
| AP5 | Wesen und Tiere: Gefahr, Flucht, Verteidigung, Jagd, Zerlegen | **erledigt** |
| AP6 | Tierische Werkstoffe, Nähen, Körperhülle | **erledigt** |
| AP7 | Bogen, Merkmale von Tieren | **erledigt** |
| AP9 | Tierteile im Körper, Hörner, sichtbare Kleidung (D22 c), Kupfer im Lebensbaum, Verblassen (D23 a) | **erledigt** (23.12.2026): Z17 (sichtbare Hülle), Z23 (4 Prüfungen), Z24 (6 Prüfungen), V11 mit Hörnern; Bild `docs/bilder/alpha19_tierteile_und_kupfer.png` |
| AP8 | Darstellung, Inspektor, Beobachtungslauf, Leistung, Lieferung | **erledigt**, geliefert 29.12.2026 |
