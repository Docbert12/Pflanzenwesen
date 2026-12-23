# Erz, Verhüttung, Legierungen, Metallwerkzeuge, Bergbau (Alpha 1.15)

Plan und Entscheidungen: `docs/plan_alpha_1_15.md` (V1–V28). Werte: `data/config/metallurgy.json`, Stoffe in `data/materials/`.
Alle Werte ohne Quelle sind Annahmen und als `unverified: true` gekennzeichnet.

## 1. Überblick
| Schritt | Was geschieht | Wo |
|---|---|---|
| Erz finden | Fund beim Graben: Malachit, gediegenes Kupfer, Silber (Erzgestein), Bleiglanz, Galmei (Kalkstein), Zinnstein, Gold (Bachbett). Der Mineralanteil ist eine reine Funktion der Zelle. | `GeologyModel`, `EarthworksSystem`, `OreSystem` |
| Zerkleinern | gewöhnliche Schläge; Arbeit nach der Form des Bondschen Gesetzes, m · c · (1/√K₂ − 1/√K₁) | `OreSystem.crush` |
| Waschen | Trennkriterium aus den Dichten; bei jedem Waschgang geht auch Mineral verloren (Trübe wird gebucht) | `OreSystem.wash` |
| Rösten, Glühen | Malachit → Kupferoxid + CO₂ + H₂O; Bleiglanz + O₂ → Bleioxid + SO₂; Galmei → Zinkoxid + CO₂ | `OreSystem.calcine_step` |
| Verhütten | Oxid + Holzkohle → Metall + CO₂, im Tiegel oder offen in der Glut | `SmeltSystem._reduce_step` |
| Trennen | Metall sammelt sich unter der Schlacke, ein Teil bleibt als Körner darin | `SmeltSystem._separate` |
| Legieren | flüssige Metalle im selben Tiegel mischen sich; Zink kommt als Dampf ins feste Kupfer (Zementation) | `SmeltSystem._mix_step`, `_zinc` |
| Gießen | zweiteilige Form aus zwei gebrannten Hälften | `MetalCraft.join_mold`, `on_cast`, `open_mold` |
| Bearbeiten | dengeln (verfestigt, schärft, reißt irgendwann), weichglühen, löten, Rohr biegen, schäften | `MetalCraft`, `SmeltSystem.anneal_step` |

**Bilanz:** Stücke + Gase + Trübe + Zinkverlust − Luftsauerstoff bleibt gleich; die Reaktionswärme steht in der Wärmebilanz
(`KilnSystem._sync_store`). Geprüft in E4–E9, E15, E16.

## 2. Erz als Stück
`lithic.ore = {m, min, ox, met, gan}`: Erzart und Massenanteile von Mineral, Oxid, schon reduziertem Metall und taubem Gestein;
`lithic.grain_mm`: Korngröße. Altbestände (Funde aus Spielständen vor 1.15) werden beim Laden angehoben (`OreSystem.upgrade_find`).

## 3. Legierung = Stück mit Anteilen
`lithic.alloy = {cu, sn, zn, pb, …}` in Massenanteilen. `AlloySystem.definition` berechnet daraus eine `MaterialDefinition`: Dichte,
Wärmekapazität, Schmelzwärme, Beginn und Ende des Schmelzens, Härte, Fließspannung, Kaltverformbarkeit, Sprödigkeit, Farbe. Alle Systeme
rechnen mit dieser Definition – eine Legierung braucht keine Sonderfälle.

| Größe | Modell | Grundlage |
|---|---|---|
| Bronze, Schmelzbereich | linear zwischen Stützstellen; 10 % Zinn: 830–1000 °C | Getty, Fig. 132; NIST (Cu–Sn) |
| Bronze, Härte | 10 % Zinn: 106,5 HV gegossen, 169 HV geschmiedet; H = 3 · (HV/50)^(1/3) auf der Skala des Spiels | Tanaka 2014 |
| Messing | 30 % Zink: 910–965 °C, geglüht 85 HV | Austral Wright, C26000 |
| Weichlot | Eutektikum 62 % Zinn, 183 °C | NIST (Pb–Sn) |
| Zementation | höchstens 32 % Zink mit Deckel, offen höchstens 28 %; unter 900 °C kaum | Haedecke 1973 (nach HMS Journal), Doridot |

**Grenzen:** Kupfer mit Gold oder Silber mischt sich im Modell nicht; Kupfer und Blei bleiben getrennt (wie in der Natur); Erstarren mit
Seigerung und Mischungswärme fehlen; Arsenkupfer gibt es nicht.

## 4. Verhütten
- **Kein Metall ohne Erz, Holzkohle und Temperatur** (Prüfung E6). Geschwindigkeit = per_h · (T − T₀)/100 je Spielstunde, höchstens 1,5; feines
  Korn reagiert schneller: 1/(1 + K/10 mm).
- **Ausbeute:** 60 % sammeln sich, mit Zuschlag (Sand oder Kalkstein) 20 % mehr, je 100 K Überhitzung 10 % mehr, höchstens 95 %. Der Rest steckt als
  Körner in der Schlacke und lässt sich nach dem Zerschlagen lesen.
- **Offen in der Glut** (ab 0,15 kg glühender Holzkohle im Umkreis von 0,6 m einer Brennstelle): halbe Geschwindigkeit, ein Viertel des Metalls
  verbrennt wieder; Ergebnis ist ein Schlackenkuchen mit Metallkörnern. Blei und Zinn schmelzen schon in der Grube – so kann ein Wesen das Verhütten
  zufällig entdecken.
- **Holzkohle** wird als reiner Kohlenstoff gerechnet (Näherung). Im Tiegel brennt sie nicht, weil keine Luft hinzukommt.

## 5. Metallköpfe
Ein Guss trägt Kanten und Spitze wie ein Steinstück (`lithic.edges`, `lithic.tip_deg`); was er kann, leitet `LithicForm` aus der Geometrie ab.
Füllgrad unter 90 % ergibt einen unvollständigen Guss. Bronze lässt sich besser gießen als reines Kupfer (Gussfehler). Eine Form hält sechs Güsse.
- **Dengeln:** Schläge auf die Schneide verfestigen (Kaltverfestigung) und schärfen; über der Kaltverformbarkeit entstehen Risse. Weichglühen baut die
  Verformung ab.
- **Pickel:** Eine Spitze bündelt den Schlag im Gestein (Wirkungsgrad × 1,4, Annahme). Gemessen (E12): Bronzepickel Wirkungsgrad 0,58; ein Block
  Stein geht schneller als mit der Geweihpicke.
- **Löten:** Weichlot am Feuer, Messing als Hartlot nur in einer heißen Brennstelle. Die Verbindung löst sich über dem Schmelzbeginn des Lots.
- **Metallrohr:** dünnes Blech um einen Stab; damit lässt sich Glas blasen (dünne Wand, viel Hohlraum).

## 6. Bergbau
- **Etagen der Wegsuche** (`NavDecks`): Spalten mit Gang haben zusätzliche Standhöhen. Ein Körper passt nur hindurch, wenn die lichte Höhe reicht.
  Ohne Gänge rechnet die Wegsuche genau wie vorher.
- **Stollenplan** (`DigPlanner.tunnel_plan`): ein Block breit, so hoch wie der Körper, waagerecht oder als Treppe. Fels trägt; Erde und Ton halten
  zwischen zwei Wänden, sonst nur mit Holzstütze; unter Sand und Kies gibt es keinen Stollen.
- **Aus eigenem Bedarf** (`WorkSystem` „erz_abbauen“): Anlass ist offen liegendes Erz in Sicht und ein Werkzeug, das Gestein löst. Geplant wird nur der
  nächste Abschnitt aus dem, was zu sehen ist; das Wesen kennt kein verborgenes Erz. Höchstens zehn Blöcke je Kette.
- **Verschüttet:** Wer unter Tage keinen Ausgang erreicht, gräbt sich ins Freie.
- **Ansicht:** Taste X schneidet den Berg über dem ausgewählten Wesen weg; Bild auf/ab verschiebt die Ebene.
- **Grenzen:** Unter Tage gibt es kein Wasser (eine Wasserschicht je Spalte, `docs/terrain.md` Abschnitt 6) und keine Dunkelheit oder schlechte Luft.

## 7. Verhalten und Wissen
- **Optionen** (`MetalBehavior`, nur wenn es Erz gibt): Erz zerschlagen, ins Feuer legen, waschen, Metallkörner lesen, Kopf schäften. Höchstens zweimal je
  Spieltag und Art.
- **Arbeitskette „Erz verhütten und gießen“** (`SmeltWork`): Erz zerschlagen → Tiegel beschicken → in den Ofen → Holz und Glut → Luft, bis das Metall
  fließt → Schlacke abziehen → Stiel einstecken → gießen → Form öffnen. Anlass ist, dass Erz, Holzkohle, Tiegel und Ofen mit Luftwerkzeug bereitliegen.
- **Wissen** (`MetalLore`): Wer es tut, hat es selbst getan; wer in Sichtweite ist, hat zugesehen. Kein Schlüssel schaltet etwas frei.
- **Chronik:** Erz zerkleinern, Erzwäsche, Erz rösten, Kupferverhüttung, Zinn- und Bleigewinnung, Schlacke abtrennen, Zinnbronze, Messingherstellung mit
  Galmei, Zweischalige Gussform, Bronzeguss, Bronzemeißel, Bronzemesser, Bronzepickel, Kupferaxt mit Schaftloch, Barren, Glühen von Kupfer, Löten von
  Gold, Glasblasen, Kupferbergbau, Bergbau mit Holzausbau – immer am Ergebnis erkannt.
- **Hitze am Griff:** Schlacke abziehen, Stiel einstecken und Gießen geschehen von einem Platz 0,8 m neben der Ofenmitte aus; ein Holzstab ab 0,45 m Länge bleibt
  am Griff kühl, solange er unter 480 K hat (Holz zersetzt sich noch nicht; Annahme wie bei der Fackel).
- **Göttermenü:** „Gießerei hinstellen“ stellt Ofen, Blasebalg, Tiegel, Form, Erz und Holzkohle hin (die Chronik nennt das geschenkte Gerät); dazu lassen sich Metalle, Erze und Holzkohle platzieren.

## 8. Quellen
| Wert | Quelle |
|---|---|
| Bronze 10 % Zinn: flüssig ab rund 1000 °C, fest unter rund 830 °C | Getty, Guidelines for the Technical Examination of Bronze Sculpture, Fig. 132 – https://www.getty.edu/publications/bronze-guidelines/visual-atlas/132/ |
| Kupfer–Zinn, Punkte des Zustandsbilds | NIST – https://www.metallurgy.nist.gov/phase/solder/cusn.html |
| Blei–Zinn, Eutektikum | NIST – https://www.msed.nist.gov/phase/solder/pbsn.html |
| Härte von Bronze mit 10 % Zinn, gegossen und geschmiedet | Tanaka 2014, ISIJ International 54(5), 1167–1171 – https://www.jstage.jst.go.jp/article/isijinternational/54/5/54_1167/_html/-char/en |
| Messing 70/30: Schmelzbereich, Dichte, Härte, Glühen | Austral Wright – https://www.australwright.com.au/technical-data/alloys/copper-brass/c26000-70-30-brass/ |
| Zementation: Grenze 32 %, Temperaturen | HMS Journal (Haedecke 1973) – https://hmsjournal.org/index.php/home/article/download/235/224/224 und …/137/134/134; offener Tiegel: https://core.ac.uk/download/224200456.pdf |
| Schmelzpunkte und Schmelzwärmen | HyperPhysics – https://hyperphysics.gsu.edu/hbase/tables/phase.html; Engineering ToolBox – https://www.engineeringtoolbox.com/fusion-heat-metals-d_1266.html |
| Dichten Zinnstein, Bleiglanz | AusIMM, Mineral densities – https://www.ausimm.com/globalassets/insights-and-resources/minerals-processing-toolbox/mineraldens.pdf; EBSCO Research Starters |
| Bildungsenthalpien CuO, PbO, PbS, SnO₂, ZnO, CO₂, SO₂ | eCampusOntario, Appendix G; Engineering ToolBox (CODATA); Alloprof |
| **nicht nachgeschlagen** (Annahme): Bildungsenthalpien von Malachit, Zinkspat, Wasserdampf, Zinkdampf | – |

Reaktionstemperaturen und Geschwindigkeiten, Ausbeuten, Waschverluste, Formhaltbarkeit und der Pickelbonus sind Spielwerte.
