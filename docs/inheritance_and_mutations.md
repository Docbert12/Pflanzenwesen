# Vererbung und Mutationen (Alpha 1.7)

Fachdokument zu Prompt 7 §3, §5, §9–11, §13, §16. Plan und Nachweise: `docs/plan_alpha_1_7.md`.
Alle Zahlen sind **Spielwerte**; Erblichkeit und Mutationschance stammen aus der Excel (Blatt 13_Vererbung_Genetik), wo
vorhanden – alle anderen Werte sind **Annahmen** und in `data/config/genetics.json` so beschrieben.

## 1. Was vererbt wird – und was nicht (Prompt 7 §3)
| Ebene | Wo | Vererbt? |
|---|---|---|
| Bauplan (Gene) | `Creature.base_genes` | **ja** – über den Lebensbaum |
| Individuelle Entwicklung | Jugendzeit (`Creature.growth`) | nein |
| Aktueller Körper | `Creature.plan` (Teile, Masse) | nein |
| Verletzungen, verlorene Teile | `Health`, entfernte Teile im Bauplan | **nein** – ein verlorener Arm ändert nie die Gene |
| Prothesen | Teile vom Typ `prosthesis` | **nein** – nie als biologischer Teil aufgenommen (Excel Z003) |
| Wissen, Erinnerungen | Gedächtnis, Verfahren | nein – Jungwesen starten leer |

## 2. Merkmale (Prompt 7 §5)
`data/config/genetics.json → traits`; Erblichkeit/Mutation aus der Excel über `excel`. Der Importer (`tools/import_definitions.py`)
schreibt zu jeder Excel-Zeile das Spielmerkmal (`game_trait`, `game_gene`) oder warnt, wenn eine Zeile nicht abgebildet ist.

| Merkmal | Gen | Bereich | Teiltypen (Aufnahme) | Wirkung | Kosten | sichtbar |
|---|---|---|---|---|---|---|
| Größe | `size_factor` (Höhe folgt) | 0,8–1,2 | Rumpf | alle Teile größer | Masse ~ Größe³ (Grundumsatz, Bewegung) | Höhe |
| Kopfblätter | `leaf_count` | 0–8 | Blatt | mehr Licht | Blattpflege 0,25 W je Blatt | Zahl der Blätter |
| Hautfarbe | `skin_color` | Farbe | Rumpf, Kopf | nur Aussehen | – | Farbe |
| Blattform | `leaf_shape` | rund/spitz/gelappt | Blatt | nur Aussehen | – | Umriss |
| Widerstandsfähigkeit | `toughness` | 0,8–1,3 (Excel 1–10 ohne Einheit, nicht übernommen) | Rumpf, Arme, Beine | Schaden ÷ Faktor | Grundumsatz × Faktor | – |
| Blattgröße | `leaf_size_mut` | 0,7–1,5 | Blatt | Blattfläche × Faktor² → Licht | Blattpflege × Faktor² | Blattgröße |
| Proportionen | `leg_factor` | 0,8–1,2 | Beine, Füße | Schrittlänge | Masse der Beine | Beinlänge |
| Blattpigment | `leaf_color` | Farbe | Blatt | nur Aussehen | – | Blattfarbe |
| Energiebedarf | `basal_factor` | 0,8–1,2 | Rumpf | Grundumsatz × Faktor | Geschwindigkeit × √Faktor | – |
| Wachstum | `growth_rate` | 0,8–1,25 | Rumpf | schneller im Baum, kürzere Jugend | Stickstoff je kg × Faktor | – |
| Arm-Anzahl | – | – | – | **nicht unterstützt** (Darstellung, Greifen, Animation fehlen) | – | – |

Die vier neuen Gene (`basal_factor`, `toughness`, `leaf_size_mut`, `growth_rate`) fehlen bei der Startbevölkerung; es gilt die
Vorgabe 1 – Stoffwechsel und Verhalten sind wie in Alpha 1.6.

## 3. Kombination (Prompt 7 §9)
Jeder Lebensbaum hat einen **Grundbauplan** (`LifeTree.base_genes`; Baum 1 aus dem Startwert der Welt, gegründete Bäume vom
Ursprungsbaum) und **aufgenommene Merkmale** (`LifeTree.traits`, je Eintrag Wert, Quelle, Teil, Zeit; höchstens 12).
Für jeden Keim (`InheritanceSystem.compose`, Startwert des Keims → bestimmt):
1. Gene der eigenen Streuung aus dem Startwert (Generator).
2. Je unterstütztem Merkmal mit der **Erblichkeit** der Wert des Grundbauplans.
3. Liegt ein aufgenommenes Merkmal vor, ersetzt es den Wert mit **Gewicht 0,35** (Quelle in der Abstammung).
4. **Mutation** (Abschnitt 4).
5. **Prüfung:** Bauplan gültig, kann gehen, greifen und Nahrung aufnehmen, Masse 6–40 kg, höchstens 8 Blätter.
   Ungültig → mit neuer Streuung **neu gezogen** (bis 4×), danach **nicht lebensfähig**: kein Keim, keine Ressourcen, Zähler
   `nonviable` im Baum, Ereignis `seed_nonviable`.

Kein Nachkomme bekommt automatisch alle Vorteile: jedes aufgenommene Merkmal wirkt nur mit seinem Gewicht (Messung: 3 Vorteile
im Vorrat → 2 von 40 Keimen bekamen alle drei), und jeder Vorteil hat seine Kosten.

## 4. Mutationen (Prompt 7 §10)
Beim Erzeugen eines Nachwuchsbauplans – nie am lebenden Körper. Je Merkmal mit Mutationschance × `rate_factor` (1):
Zahlen normalverteilt mit σ = 0,15 × Bereich innerhalb der Grenzen; ganze Zahlen ±1; Farben verschieben Farbton und
Helligkeit; Aufzählungen wechseln den Wert. Die Excel-Angabe **„20+ / 20−“ ist nicht definiert** – bis zur Klärung gilt diese
symmetrische Verteilung (in `genetics.json → mutation` änderbar).
**Entwicklermodus:** `LifeTreeModule.force_mutation(Merkmal)` merkt eine Mutation für den nächsten Keim vor (gespeichert);
Ereignis `mutation_armed`/`mutation_forced` mit Stufe „warning“, in der Abstammung „ENTWICKLERMODUS“. **Keine Strahlung** – die
Ursache „Strahlung“ kommt erst mit Alpha 1.20.

## 5. Merkmalsaufnahme über das Wurzelbeet (Prompt 7 §7)
Handlung `deposit_biological_part` (Ziel: totes Wesen in 2 m, Wurzelbeet in Reichweite, Teil-ID):
- Der Teil und alles, was daran hängt, wird vom toten Körper **entfernt** und als Biomasse ins Beet gebucht (Trockenanteil 0,25,
  Stickstoff 3 % der TM) – nicht verdoppelt.
- Übertragen werden **nur die Merkmale der Teiltypen** (ein Blatt überträgt Blattform, Blattgröße, Kopfblätter, Pigment – nicht
  Größe, Energiebedarf oder Hautfarbe).
- Abgewiesen: Prothesen und Teile aus Werkstoffen, der Rumpf, lebende Wesen.
- Die Herkunft (`source`) ist frei beschreibbar – Tiere als Quelle (1.9) brauchen kein neues Format.

**Alpha 1.9 (D22 c, D23 a):** Tierteile sind eine Quelle (Haut → Widerstandsfähigkeit, Horn → Hörner). Das Merkmal **Hörner**
(`horn_size`, 0–1) hat Vorgabe 0 und Mutation 0: es kommt nur über ein Tier in den Baum. Aufgenommene **Tiermerkmale** haben eine
Stärke (1 → 0): sie sinkt über 16 Spieltage, solange kein lebendes Wesen und kein Keimling sie trägt, und steigt sonst wieder. Die
Wahrscheinlichkeit für den Nachwuchs ist `trait_weight × Stärke`; bei 0 ist das Merkmal vergessen (Ereignis `trait_forgotten`).
Metall und Stein im Beet sind **keine** Merkmale (`docs/reproduction_and_trees.md`, Abschnitt 3a).

## 6. Sichtbar und funktional (Prompt 7 §11)
Der Bauplan entsteht aus den Genen über den bestehenden Generator (`Genome.build_plan`): Blattgröße, Beinlänge, Größe, Farben
und Blattform ändern Geometrie, Masse und Fähigkeiten; `CreatureView` und Animator bauen aus dem Bauplan. Messung in der
Simulation (`TestInheritance._t09_measured`, 120 s): Blattgröße 1,4 bindet 706 statt 360 J Licht, Blattpflege × 1,96.

**An den gebauten Netzen gemessen** (`TestInheritance._t10_view_and_animation`, Bild `docs/bilder/alpha17_merkmale.png`): alle sieben
sichtbaren Merkmale an ihren Grenzen, acht Bewegungen je Variante. **Soziale Folgen** hat ein ungewohntes Aussehen über Wahrnehmung,
Charakter und Erfahrung der Betrachter (D22, `docs/appearance_and_regard.md`).

## 7. Abstammung und Wissen (Prompt 7 §13, §16)
Die Abstammung (`LineageRegistry`) speichert je Jungwesen Ursprungsbaum, Generation, Merkmalsquellen und Mutationen; spätere
Körperänderungen (z. B. Teil ins Beet gegeben) als `changes`. Das Baumfenster (Taste B) zeigt Grundbauplan, aufgenommene Merkmale,
nicht lebensfähige Baupläne und eine **Vergleichsansicht** (Ausgang, aufgenommen, Nachkomme, Herkunft, sichtbare Veränderung,
Folge). Das ist **Spielerwissen**; Wesen lesen keine Gene – sie kennen nur, was sie wahrnehmen (sichtbare Keimlinge beim
Ansehen des Baums) oder später mitgeteilt bekommen.

## 8. Spielstand
Kein neues Format (Format 6). Abschnitt `bio.tree`: Baum mit `base_genes`, `traits`; Keim-Plätze mit `genes`, `sources`,
`mutations`, `growth_rate`; `tree_forced_mutation` nur, wenn vorgemerkt. Laden würfelt nichts neu. Migration 1.6 → 1.7: ein Baum
ohne Grundbauplan erhält den eines neuen Spiels (Startwert der Welt). Ganzzahlige Gene werden nach dem Laden wieder Ganzzahlen.
