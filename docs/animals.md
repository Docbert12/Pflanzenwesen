# Tiere, Jagd und tierische Werkstoffe (Alpha 1.9)

Plan: `docs/plan_alpha_1_9.md` (Entscheidungen T1–T20). Werte: `data/config/animals.json` (Spielwerte und Annahmen,
`unverified: true`), Werkstoffe `data/materials/{animal_tissue,bone,antler,hide,sinew,fat}.json`, Bogen `technology.json → bow`.
Artenübersicht (erzeugt): `docs/species_status.md`. Prüfungen: `tests/test_animals.gd` (Z1–Z28).

## 1. Gemeinsame Akteursbasis
`Actor` (`scripts/agents/actor.gd`) enthält Körper (`BodyPlan`), Gesundheit (`Health`), Stoffwechsel (`Metabolism`), Lage,
Weg, Fähigkeiten und Handlungsfelder – einmal für alle Akteure. `Creature` (Pflanzenwesen) und `Animal` (Tier) erben davon.
`ctx.actor(id)` findet beide; `Locomotion`, `ActionValidator` und `ActionExecutor` arbeiten auf `Actor`. Jede Handlung nennt,
welche Akteure sie ausführen dürfen (`actors` in `ActionDefinition.TYPES`, Vorgabe nur Pflanzenwesen): Tiere gehen (`move_to`),
warten, weiden (`graze`), fressen (`feed`) und beißen (`bite`). Je Akteur gibt es genau einen Entscheider: den Geist der Wesen
bzw. `AnimalBehavior`.

## 2. Arten, Körper, Stufen
- **Arten:** eine Spielart je Excel-Familie (z. B. „Grasfresser“ = KR049, KR050, KR051); die Einträge der Familie sind die
  **Stufen** (L1, L6, L12 bzw. L1, L4, L8, L12; höchstens 10). Größe, Tempo, Lebenspunkte, Angriff, Verteidigung, Tragkraft und
  Erfahrungspunkte je Stufe aus der Excel. Status `spielbar` / `darstellbar` / `importiert` mit Grund (`species_status.md`).
- **Körper:** Vierbeiner aus dem gemeinsamen `BodyPlan` (Rumpf, Hals, Kopf, vier Beine aus zwei Abschnitten, Schwanz, bei
  manchen Arten Hörner). Maße relativ zur Körperlänge der Stufe × Größe des Individuums × Gen `size_factor`. Masse =
  Modellvolumen × 1.059,7 kg/m³ (Skelettmuskel, Mendez & Keys 1960). Gehen ab drei Beinen.
- **Stufen** wechseln nur nach **tatsächlich gefressener Menge** (Erfahrungspunkte der nächsten Stufe × `growth.stage_xp_kg`
  kg Pflanzen bzw. Fleisch; Bissen unter `min_bite_kg` zählen nicht). Die neue Stufe beginnt bei der heutigen Körperlänge und
  wächst danach **bezahlt** weiter: jedes kg Körper kostet `growth_j_per_kg` Energie aus dem Speicher. Kein Stufenwechsel
  erzeugt Masse.

## 3. Stoffwechsel und Fressen
Dieselbe `Metabolism`-Klasse und dieselben Spieleinheiten wie bei den Wesen; Grundumsatz `1,95 · Masse^0,75` W (ein 14,5-kg-Tier
braucht so viel wie ein Wesen gleicher Masse). Futter:
- **Weiden:** Blätter von Pflanzen der Formen der Art (`EcologySystem.graze`, höchstens die Hälfte der Blätter je Bissen);
  Abfuhr aus dem Ökosystem (`exported_dm`, Anzeige `grazed_dm`). Energie 60 kJ je kg Trockenmasse (wie Wildkohl).
- **Dürres Gras und Laub** (seit T31): Findet ein hungriges Pflanzen- oder Allesfresser-Tier nichts Grünes in Sicht (ab 50 % Hunger) oder ist es sehr
  hungrig (ab 75 %), frisst es Streu vom Boden (`EcologySystem.graze_litter`; ein Rest von 50 g/m² bleibt liegen). Gleiche Energie je kg wie Blätter,
  aber nur ein Viertel verdaulich, 40 g Nährstoffe je kg (Annahmen). Der Rest geht als Kot zurück in die Streu.
- **Nahrungsquellen** (Früchte, Knollen, Körner, Pilze) und **Portionen**: über die Reservierungen des `ActionExecutor` – kein
  Bissen doppelt. Nahrungsbilanz mit dem Posten **„von Tieren gefressen“** (`animal_eaten_kg`).
- **Aas und Kadaver:** Fleisch, Fett, Innereien direkt am Kadaver (Kadaverbilanz „gefressen“).
- **Kot:** der nicht verdaute Anteil geht als Trockenmasse und Stickstoff in die Streu (Zufuhr `added_dm`, Anzeige `dung_dm`).

## 4. Verhalten (`AnimalBehavior`)
Wahrnehmung in der Sichtweite (mit Sichtlinie über den Boden, ohne globales Wissen), Erinnerung an höchstens 8 Futterplätze und
12 Individuen (Gefahr, Halbwertszeit). Reihenfolge: **Flucht** (Jäger dieser Art in Fluchtweite, Wesen sehr nah je nach Mut,
wer angegriffen hat) > **Fressen** (Aas, Nahrungsquellen, Weiden, erinnerter Futterplatz) > **Jagd** (Fleisch- und Allesfresser;
Beute bis `hunt_max_mass_frac` der eigenen Masse; Verfolgung höchstens `chase_max_s`; Biss in Reichweite über `Health.damage_part`,
Schaden aus Angriff und Verteidigung der Stufen) > **Paarung** > **Ruhen/Umherziehen** im Revier. Beute sind zuerst Tiere, Pflanzenwesen nur, wenn kein passendes Tier in Sicht ist; nach
zwei Bissen in ein Pflanzenwesen (Pflanzengewebe, kein Fleisch) meidet der Jäger Wesen 8 Spieltage lang (`taste_*`). Reviere solcher
Jäger liegen beim neuen Spiel mindestens 50 m vom Lebensbaum (`start.predator_min_m`; Plan T21, Prüfungen Z22). Der Grund steht in
`behavior_reason` (Tierinspektor, Taste L).
- **Flucht mit Ausweg (seit T33):** Endet der gerade Fluchtweg im Wasser oder an einem Steilhang, weicht das Tier schräg aus (bis 100° zur Seite, auch auf kürzere
  Strecken). Findet es keine begehbare Richtung, bleibt es stehen; der Grund sagt „kein Ausweg“.
- **Kein Weg (seit T30):** Führt zu Futter, Beute oder Partner kein Weg (Wasser, Steilhang), merkt sich das Tier die Stelle für sechs
  Spielstunden (`no_way`, höchstens 16 Stellen, je 2 m Umkreis) und wählt etwas anderes; ein gemerkter Futterplatz ohne Weg wird vergessen.
  Werte in `animals.json` → `behavior` (Annahmen).

## 5. Fortpflanzung und Grenzen
Zweigeschlechtlich; beide reif (`mature_size`), gesund, Speicher über `energy_min`, Partner in Reichweite; Tragzeit
`gestation_days`; Wurf 1–2. Jedes Junge kostet die Mutter `Masse × growth_j_per_kg × newborn_cost_factor` Energie (sonst keine
Geburt). Junge: neue ID, eigene Gene (Mittel der Eltern + Mutation, `AnimalGenetics`), Abstammung (Eltern, Generation).
**Grenzen getrennt:** ökologisch über Nahrung und Dichte (`crowd_per_ha` Tiere der Art im Umkreis von 1 ha), technisch über
`population.max_animals` – dann keine neuen Paarungen, gezählt und protokolliert; es wird nie ein Tier gelöscht.

**Kartenrand (seit T32):** Eine Karte ohne Meer ringsum ist ein Ausschnitt. Fehlen Tiere gegen den Startbestand der Karte, kommen mit der Zeit
welche über den Rand herein (je fehlendem Tier und Tag 2 % bei Pflanzen-, 3 % bei Alles-, 8 % bei Fleischfressern; nie näher als 16 m an einem Wesen).
Ein Tier mit mehr als 90 % Hunger, das in Sicht nichts findet, geht zum nächsten Rand und zieht fort. Beides wird protokolliert und in der
Massenbilanz gebucht (`arrived_kg`, `left_kg`). Auf Inseln gibt es keinen begehbaren Rand und damit keines von beiden. Werte: `animals.json → migration`.

**Startbestand (seit T31):** Dichte je Hektar und Biom × Fläche; nur die erste Stufe der Art, Geschlechter abwechselnd, ein Viertel Jungtiere.

## 6. Tod, Kadaver, Zerfall
Ein totes Tier wird ein **Kadaver** mit Teilen aus der Körpermasse: Fleisch 42 %, Fett 6 %, Innereien 15 %, Knochen 15 %,
Haut 8 %, Sehne 2 %, Rest 12 % (Annahme), Hörner mit ihrer eigenen Masse – Summe = Körpermasse. Teile verlassen den Kadaver nur
durch Fressen, Zerlegen oder Zerfall (über `decay_days`, Werkstoffe dreimal langsamer; Trockenmasse und Stickstoff in die Streu,
Anzeige `carcass_dm`).

**Bilanzen (alle geschlossen, `AnimalSystem.audit`):** Tiermasse (Anfang + Geburten + Wachstum + Zuzug = lebend + zu Kadavern + Abzug),
Kadaver (zu Kadavern = Rest + gefressen + zerlegt + zerfallen), Nahrungsbilanz, Ökosystem (Abweiden = Abfuhr, Kot und Reste =
Zufuhr), Energiebilanz jedes Tiers.

## 7. Fernsimulation: Herden
In Zone C (weiter als Zone B von jedem Fokuspunkt) werden nahe Tiere einer Art eine **Herde**: kein Wahrnehmen, Entscheiden und
Gehen je Tier, sondern ein Bestandsschritt je `herd.step_s` – Stoffwechsel jedes Mitglieds, gemeinsames Weiden um die
Herdenmitte (gebucht), Verhungern, Reißen eines Mitglieds einer nahen Beuteherde durch eine Fleischfresser-Herde. Geburten nur
bei Einzeltieren. Kommt die Kamera näher, werden alle wieder Einzeltiere an ihrer gespeicherten Lage.

## 8. Pflanzenwesen und Tiere (`AnimalEncounter`)
Optionen im Entscheider der Wesen (kein zweiter Entscheider), nur wenn Tiere aktiv sind:
- **Flucht** vor Tieren, die Wesen jagen, oder vor einem Tier, das angegriffen hat (Gefahr gemerkt in `tech.threats`);
- **Jagd**: hungrig, etwas Werfbares oder Spitzes in der Hand, ein Tier passender Größe in Sicht → nähern, **werfen** (Wurf aus
  1.8, Treffer auf Tiere mit deren Höhe) oder in Reichweite **zustoßen** (`attack_animal`, Wucht aus dem Schwung); Erfolgsrate aus
  eigener Erfahrung;
- **Zerlegen** (`butcher`) mit einer Schneide (Funktion „schneiden“): Fleisch, Fett, Innereien als Portionen (Nahrungsbilanz
  „aus Kadavern“), Knochen, Haut, Sehne, Horn als Werkstoff-Stücke mit genau ihrer Masse. Wesen essen Fleisch wie seit 1.5.1 Fisch.

## 9. Tierische Werkstoffe (`AnimalCraft`)
- **Knochen spalten** (Schlagstein, `hide_work` op `split`): der Stab wird der Länge nach in Splitter geteilt (Masse bleibt).
- **Ahle**: Splitter angespitzt (Schaben aus 1.8) → Funktion „stechen“; **Nadel**: dünn (≤ 6 mm), Spitze ≤ 35° und ein
  gebohrtes Öhr → „nähen“; **Picke**: kräftiger Knochen-/Geweihstab mit Spitze → „picken“.
- **Haut schaben** mit dem Schaber: ab 5 % abgeschabter Masse sauber (Funktion „haut“).
- **Sehnenschnur**: wie Pflanzenschnur gedreht, mit der Zugfestigkeit der Sehne (Annahme 100 MPa) – fester.
- **Nähen** (Nadel in der Hand, Schnur lang genug für die Nähte, saubere Häute): Verbund „Körperhülle“ (Methode „naht“).
  Bedeckung = Hautfläche ÷ Körperoberfläche, Dämmung aus Hautdicke × 0,025 K·m²/W je mm (Annahme).
- **Tragen**: die Körperhülle hebt die wirksame Temperatur für Stoffwechsel und Photosynthese um
  Dämmung × (Grundumsatz ÷ Körperoberfläche) × Bedeckung (Vereinfachung: wärmt das ganze Wesen, auch die Blätter).

## 10. Bogen (`BowSystem`)
Bogenstab (Holzstab ≥ 0,8 m) + Schnur (≥ 0,9 × Länge) = Verbund „Bogen“ (Methode „bogensehne“). Federsteifigkeit als mittig
belasteter Biegebalken `k = 48 · E · I / L³`, `I = π d⁴ / 64`, E = 10 GPa (Größenordnung Holz, Annahme). Auszug höchstens
35 % der Länge und höchstens Zugkraft des Wesens ÷ k; Energie `½ k x²`; hält die Schnur `k · x` nicht, reißt sie. Pfeil (Stab mit
Spitze): `v = √(2 · 0,7 · E / (m_Pfeil + 0,1 · m_Bogen))`, Flug, Treffer und Schaden über `ThrowSystem.launch` (wie der Speer).

## 11. Merkmale von Tieren
Ein Tierteil (Werkstoff-Stück aus dem Zerlegen) im Wurzelbeet wird Biomasse (verschwindet, nicht verdoppelt). Merkmal nur nach
`animals.json → uptake`: Haut → Widerstandsfähigkeit (Wert nach der Stufe des Tieres im Bereich des Merkmals), Herkunft „Tier“.
**Horn oder Geweih → Hörner** (seit der Entscheidung D22 c): neues Merkmal `hoerner`, Länge nach dem Angriff der Tierstufe; es
entsteht nie von selbst. Gewachsene Hörner sind lebendes Gewebe am Kopf, sichtbar, fangen 30 % der Stöße und Bisse dort ab und
fallen anderen auf. Knochen, Sehne: kein passendes Merkmal der Pflanzenwesen – gemeldet, nie aktiviert.
Tiermerkmale **verblassen** in 16 Spieltagen, wenn kein lebendes Wesen sie mehr trägt (D23 a, `docs/reproduction_and_trees.md`).

Hörner tragen Wiesenläufer und Waldkuh (`animals.json → species → proportions.horn_len`, Annahme; die Excel nennt keine). Knochen,
Geweih und Haut lassen sich auch in ein Wesen einbauen (Göttermenü, `docs/appearance_and_regard.md`).

## 12. Grenzen und offene Punkte
- Kein Trinken (Wasser kommt mit der Nahrung, wie bei den Wesen).
- Algen-, Moos- und Rindenfresser sowie Baumkletterer sind darstellbar, aber nicht spielbar (Grund in `species_status.md`);
  Pilzwesen: Körperform offen.
- Herden bekommen keine Jungen; Fleischfresser jagen fern nur Mitglieder von Beuteherden.
- Wurf und Pfeil ohne Luftwiderstand.
- Zähmung, Zucht durch Wesen, Lastentragen: Alpha 1.11.
