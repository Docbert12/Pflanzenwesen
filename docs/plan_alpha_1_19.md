# Plan Alpha 1.19 – Eisen und Stahl: Rennofen, Schmieden, Härten, Draht

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 7 „1.19 Eisen und Stahl“; Leitlinien-Zwischenschritt „Eisen und Stahl“; Entscheidungen **D19**
(Draht ziehen durch einen Ziehstein aus gehärtetem Stahl, Kettenhemd), **D20**, **D22/D23** (weitere Metalle als Einbau und für den Lebensbaum).
**Ziel:** Vom Eisenerz zur Luppe, vom Schmiedeeisen zum Stahl: Eisen schmilzt im Rennofen nicht, es muss heiß ausgeschmiedet werden; hart wird
erst Stahl, und zwar durch Kohlenstoff, Abschrecken und Anlassen.
**Beginn:** 29.12.2026 im Chat (D11), auf `wip/alpha-1.18` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.19`.
**Lieferung:** `main` und `version/alpha-1.19` (nach 1.18).

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Erz als Stück mit Anteilen, Waschen, Rösten, Reduktion mit Bilanz | `OreSystem`, `SmeltSystem`; Eisen fehlt | 1.15 |
| Brennstelle mit Kammertemperatur, höchstens 1.450 K mit Blasebalg | `KilnSystem`; für flüssige Eisenschlacke (rund 1.200 °C) zu kalt | 1.13 |
| Metallkopf mit Kanten aus der Geometrie, Härte aus Vickershärte und Kaltverfestigung, Dengeln, Weichglühen | `MetalCraft`, `AlloySystem`, `MaterialPiece.work_hardness` | 1.15 |
| Warm weichere Fließspannung | `MaterialProcessSystem.flow_stress_pa` | Prompt 6 |
| Heißes Werkstück halten | geht nicht: über 45 °C lässt jedes Wesen los; Ausweg bisher nur der Stiel im Tiegel | Prompt 6 |
| Schnur mit Reißkraft, Seil drehen, Körperhülle | `FiberSystem`, `AnimalCraft` | 1.8, 1.9 |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| I1 | **Neue Stoffe:** Eisenerz (Brauneisenstein im Erzgestein, Raseneisenerz im Ton feuchter Senken), geröstetes Eisenerz, Luppe, Eisen, Stahl, Gusseisen. Stahl und Gusseisen sind Legierungen aus Eisen und Kohlenstoff im vorhandenen `AlloySystem` (Kohlenstoff als Legierungselement, Grenze 0,1 % und 2,14 %) | keine zweite Metallkunde; Funde sind eine reine Funktion der Zelle, bestehende Funde bleiben, wie sie sind |
| I2 | **Rennofen** als Bauwerk aus Lehm: höherer Schacht, mit Blasebalg bis 1.630 K (rund 1.360 °C). Töpferofen und Grube bleiben, wie sie sind, und reichen für Eisen nicht | Eisenerz wird zwischen 1.100 und 1.400 °C verhüttet (Penn Museum) |
| I3 | **Luppe statt Schmelze:** Holzkohle nimmt dem Erz den Sauerstoff, das Eisen bleibt fest. Die Schlacke bindet Eisenoxid an das taube Gestein (1,5 kg FeO je kg, Annahme nach der Zusammensetzung von Fayalit); armes Erz gibt nur Schlacke, Waschen lohnt sich. Über rund 1.200 °C fließt die Schlacke, übrig bleibt eine Luppe aus Eisen mit Schlackeneinschlüssen; darunter bleibt alles ein Klumpen mit Eisenkörnchen | Schlacke der Rennöfen ist um 1.200 °C flüssig (Universität Kiel); die Ausbeute liegt oft nur bei einem Viertel des Eisens (Wealden Iron Research Group) |
| I4 | **Kohlenstoff nach Zeit und Hitze:** Solange Eisenoxid da ist, nimmt das Eisen keinen Kohlenstoff an. Danach wandert er nach dem Diffusionsgesetz ein. Wer rechtzeitig aufhört, bekommt weiches Eisen, wer weiterbläst, Stahl, wer es übertreibt, sprödes Gusseisen, das sich nicht schmieden lässt | D(1.200 K) = 1,5 · 10⁻¹¹ m²/s (Callister, nach Princeton MAE 324); Rennöfen liefern Eisen, Stahl oder Gusseisen je nach Holzkohle und Luft (Penn Museum) |
| I5 | **Ausschmieden:** Schläge auf die glühende Luppe drücken die Schlacke heraus; unter 1.100 K zerbröselt sie. Unter 3 % Schlacke ist es Schmiedeeisen oder Stahl | aus 8,5 kg Luppe schmolzen beim Ausheizen über 1,6 kg Schlacke (Universität Oslo); aus Luppenvierteln wurden 43 bis 59 % Barren (Negev-Versuche 2022) |
| I6 | **Zunder:** Glühendes Eisen an der Luft verliert Masse und Kohlenstoff über seine Oberfläche; in Holzkohle eingebettet nicht | wer trödelt, verschmiedet sein Eisen |
| I7 | **Zange:** Zwei Stäbe mit Gelenk (Holz, Bronze, Eisen) fassen ein heißes Stück; Holz verkohlt dabei langsam. Das gefasste Stück gehört so lange zum Verbund | ein Weg für alle heißen Stücke, keine Ausnahme beim Greifen |
| I8 | **Amboss:** Auf weichem Boden verpufft die Hälfte des Schlags; auf Fels, einem schweren Stein oder Eisenblock wirkt er ganz. Gilt nur für Luppe, Eisen und Stahl | Kupfer aus älteren Versionen rechnet unverändert |
| I9 | **Schmieden in Form:** Im glühenden Zustand treibt ein Wesen das Stück mit Schlägen in eine Gestalt (Beil, Messer, Meißel, Pickel, Hammer, Nagel, Sichel, Pflugschar, Zangenhälfte, Ziehstein, Barren). Der Aufwand folgt aus Fließspannung × Volumen × nötiger Umformung; die Funktion folgt wie beim Guss aus der Geometrie | kein Bauplan verleiht Funktion |
| I10 | **Härten:** Ab 0,2 % Kohlenstoff wird Stahl hart, wenn er aus der Glut (über 727 °C) ins Wasser kommt. Dicke Stücke härten nur teilweise, sehr kohlenstoffreiche reißen leicht. Weiches Eisen bleibt weich | Härte des Martensits hängt nur vom Kohlenstoff ab (Grange, Hribal und Porter 1977) |
| I11 | **Anlassen:** Gehärteter Stahl ist spröde; Wärme macht ihn zäher und weicher. Maß ist der Anlassparameter T · (20 + log t) (Hollomon und Jaffe 1945); unter 250 °C sinkt die Härte kaum, darüber rasch | NBS Scientific Paper 452 |
| I12 | **Aufkohlen:** Dünnes Eisen, das in glühender Holzkohle liegt, wird zu Stahl; die Zeit wächst mit dem Quadrat der Dicke | Diffusion wie I4 |
| I13 | **Feuerschweißen:** Zwei Stücke über 1.550 K werden mit Schlägen eins; aus Eisen und Stahl wird geschichteter Stahl | Leitlinie „Damaszierte Klinge“ |
| I14 | **Gusseisen und Frischen:** Im geschlossenen Tiegel mit reichlich Holzkohle schmilzt das Eisen, weil es Kohlenstoff bis 4,3 % aufnimmt (Schmelzpunkt 1.147 °C); es füllt eine zweiteilige Form und ist hart, aber spröde. Luft über der Schmelze verbrennt den Kohlenstoff wieder | Eisen-Kohlenstoff-Diagramm (Lehrbuch) |
| I15 | **Draht (D19):** Zieheisen aus gehärtetem Stahl mit Lochreihe (40 Löcher, je rund 4,5 % weniger Durchmesser). Je Zug höchstens die Spannung, die der dünnere Draht aushält (Grenze 63 % Querschnitt, mit Reibung weniger); die Kraft muss das Wesen aufbringen (rund 190 N), eine Winde hilft mit ihrer echten Übersetzung. Kaltverfestigung zwingt zum Weichglühen. Den dünnen Stab dafür schmiedet es warm („Drahtstab“; geht jetzt auch mit Kupfer, Bronze, Messing, Gold). Draht ist eine Schnur aus Metall: binden, Drahtseil drehen, Ringe | Ziehkraft F = A₁ · σ · ln(A₀/A₁) (DoITPoMS, Universität Cambridge) |
| I16 | **Kettenhemd:** Ringe aus Draht als Körperhülle; fängt je nach Härte und bedeckter Fläche einen Teil von Bissen, Stößen und Hieben ab (nicht am Kopf), nutzt sich dabei ab, wärmt kaum und ist schwer (rund 8,5 kg je m² bei 1 mm Draht). Das Gewicht des Getragenen zählt ab jetzt bei Tempo und Bewegungsarbeit, auch bei Fellhüllen | D19 |
| I17 | **Rost:** Eisen und Stahl verlieren im Regen und im Wasser langsam Masse; andere Metalle nicht | Leitlinie „Oxidation“ |
| I18 | **Einbau und Lebensbaum (D22, D23):** Eisen und Stahl wie die anderen Metalle | D22, D23 |
| I19 | **Verhalten und Wissen aus Beobachtung:** Arbeitsketten „rennen“ (Erz zur Luppe) und „schmieden“ (Luppe oder Eisen zum Werkzeug, mit Härten und Anlassen); sechs neue Verfahren in `MetalLore`. Kein Freischalter | ein Entscheider, eine Arbeitskettenlogik |
| I20 | **Göttermenü:** Eisenerz, Luppe, Eisen, Stahl als Gabe; „Schmiede hinstellen“ (Rennofen, Blasebalg, Amboss, Zange, Hammer, Erz, Holzkohle). Zählt nicht als Entdeckung | wie Gießerei (1.15) |
| I21 | **Format 6 bleibt:** Zustand steht in den Stücken (`lithic`) und im Abschnitt `technology.metallurgy`; Werte in `data/config/metallurgy.json` (Abschnitte `bloomery` bis `mail`) | keine Migration nötig |

## 3. Arbeitspakete
| AP | Inhalt | Prüfungen | Stand |
|---|---|---|---|
| 1 | Stoffe, Eisen-Kohlenstoff-Legierungen, Funde, Rösten (I1) | Fe1–Fe3 | erledigt |
| 2 | Rennofen, Reduktion, Luppe, Kohlenstoff, Gusseisen (I2–I4, I14) | Fe4–Fe7 | erledigt |
| 3 | Zange, Amboss, Ausschmieden, Zunder, Schmieden in Form, Feuerschweißen (I5–I9, I13); glühende Stücke strahlen Wärme ab | Fe8–Fe12 | erledigt |
| 4 | Härten, Anlassen, Aufkohlen, Werkzeugleistung, Rost (I10–I12, I17) | Fe13–Fe17 | erledigt |
| 5 | Zieheisen, Draht, Drahtseil, Kettenhemd (I15, I16) | Fe18–Fe21 | erledigt |
| 6 | Verhalten, Wissen, Chronik, Göttermenü, Einbau, Lebensbaum, Darstellung (I18–I20) | ab Fe22 | offen |
| 7 | Speichern, „Lichtung“, Doku, Leitlinie, Abnahme, Lieferung | Prüfsummen | offen |

## 4. Quellen
| Kurz | Quelle |
|---|---|
| Penn Museum | „Adventures in Experimental Smelting“, Expedition Magazine, https://www.penn.museum/sites/expedition/adventures-in-experimental-smelting/ |
| Kiel | H. Föll, Universität Kiel, „10.2.4 Bloomeries“, https://www.tf.uni-kiel.de/matwis/amat/iss/kap_a/backbone/ra_2_4.html |
| Oslo | Kulturhistorisk museum, Universität Oslo, „Slag and hammerscales“, https://www.khm.uio.no/english/research/projects/langeid/gallery/slag-hammerscale |
| Wealden | Wealden Iron Research Group, „Experimental Bloomery 5: The Bloom“, https://www.wealdeniron.org.uk/experimental-bloomery-ironmaking/exp-bloom/ |
| Negev | Archaeological and Anthropological Sciences 14 (2022), doi 10.1007/s12520-022-01516-3, Zusatzmaterial |
| Diffusion | Princeton MAE 324, „Diffusion“, nach Callister, https://www.princeton.edu/~maelabs/mae324/05/05mae_27.htm |
| Grange 1977 | R. A. Grange, C. R. Hribal, L. F. Porter, Metallurgical Transactions A, doi 10.1007/BF02646882 (Zusammenfassung) |
| NBS 452 | National Bureau of Standards, Scientific Paper 452 (1922), https://nvlpubs.nist.gov/nistpubs/ScientificPapers/nbsscientificpaper452vol18p373_A2b.pdf |
| Drahtziehen | DoITPoMS, Universität Cambridge, „Work Formula Method“, https://doitpoms.ac.uk/tlplib/metal-forming-3/work_formula.php |
| Eisen | periodictable.com, Element 26, https://periodictable.com/Elements/026/data.html (Dichte, Wärmekapazität, Schmelzwärme, Vickershärte 608 MPa) |
| Diagramm | University of Washington, MSE 170, Lecture 18 (nach Callister), https://courses.washington.edu/mse170/lecture_notes/rolandiF08/Lecture18-MR2008.pdf |

Hollomon und Jaffe 1945 ist nach Lehrbuchwissen genannt, nicht nachgeschlagen. Härtewerte je Kohlenstoffgehalt sind Annahmen in der üblichen Größenordnung.

## 5. Prüfsummen „Lichtung“
Sollwerte Plan 1.3 Abschnitt 5.

## 6. Protokoll
| Zeit | Was |
|---|---|
| 29.12. 11:30 | Plan angelegt, Quellen nachgeschlagen |
| 29.12. 12:26 | AP1–AP5: Erz, Rennofen, Luppe, Kohlenstoff, Gusseisen, Zange, Schmieden, Schweißen, Härten, Anlassen, Aufkohlen, Rost, Draht, Drahtseil, Kettenhemd gehen als Handlung; Prüfungen Fe1–Fe21 einzeln gelaufen (Godot 4.7.2) |
