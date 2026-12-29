# Plan Alpha 1.17 – Große Welt II: Boote, Weltkarte und Inselwelt

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 7 „1.17 Große Welt II“ und Abschnitt 8.4 (Weltkarte → Region); Weltarchitektur-Prompt §13;
Entscheidungen **D3** (Weltkarten), **D13** (Insel im Meer, Inselwelt), **D19** (Segeln), **D20**.
**Ziel:** Wesen kommen aus eigener Kraft übers Wasser – mit Booten aus wirklichen Stücken. Die Welt besteht aus mehreren Inseln auf einer
Weltkarte mit verschiedenen Breiten und Jahreszeiten; der Spieler wechselt zwischen ihnen, sie treiben Handel oder greifen einander an.
**Beginn:** 28.12.2026 im Chat (D11), auf `wip/alpha-1.16` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.17`.
**Lieferung:** `main` und `version/alpha-1.17` (nach 1.16).

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Karte „Insel“, Meer, Gezeiten, Fernmeer hinter dem Kartenrand | vorhanden, 192 × 192 m | 1.3 (D13 a) |
| Wasser je Spalte, Seen, Bäche, Tiefe in der Navigation | `WaterSystem`, `NavigationGrid.water_depth`; Wesen waten bis zur Grenztiefe, niemand schwimmt | 1.2–1.4 |
| Wind und Windrichtung | `WeatherSystem.wind_m_s`, `wind_dir_deg` (Richtung, aus der er kommt) | 1.3 |
| Holzstäbe, Schnur, Tuch, Matte, Haut, Schneiden, Abtrag | vorhanden | 1.8, 1.9, 1.12 |
| Treibholz, Äste | `NatureFinds` (nach dem Einmischen von 1.10) | 1.10 B15 |
| Ziehen schwerer Lasten | `HeavyWork.drag` (Reibung, Zugkraft) | 1.12 |
| Verbünde aus Teilen mit Rollen | `Assembly`, `ConstructionSystem` | Prompt 6, 1.8 |
| Kartenvorlagen, Breite, Klimaprofil je Karte | `data/maps/*.json`, `latitude_deg`, `climate` | 1.1–1.3 |
| Tausch, Konflikte, Gruppen | `TradeSystem` (1.12), `ConflictSystem`, `SocietySystem` (1.14) | 1.12, 1.14 |
| Spielstand | eine Datei je Welt, Abschnitte je Modul, Migration | 1.1, E12 |

Lücken, die 1.17 schließt: keine Boote, keine Weltkarte, nur eine Insel je Spiel, keine Reise zwischen Welten.

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| B1 | **Ein Boot ist ein Verbund aus wirklichen Stücken** und wird an seinen Teilen erkannt: Floß = mindestens drei gebundene Stämme, Einbaum = ausgehöhlter Stamm. Kein Typ „Boot“ in den Daten | keine Parallelsysteme; Funktion folgt aus der Geometrie |
| B2 | **Schwimmen nach Archimedes:** verdrängte Masse = Gesamtmasse. Ein Floß liegt ab 92 % Eintauchen unter Wasser, ein Einbaum läuft voll, wenn das Freibord kleiner wird als 3 cm und der halbe Seegang | Roadmap „Auftrieb“ |
| B3 | **Fahrt aus Leistung und Widerstand:** P·η = K·v³. Hände, flaches Holz (Paddel) und Stange unterscheiden sich nur im Wirkungsgrad | nachrechenbar |
| B4 | **Segel** nach scheinbarem Wind mit Beiwerten; Seitenkraft gegen Rumpf und Kielbrett ergibt Abdrift. Hoch am Wind geht nur mit Seitenwiderstand; sonst wird gekreuzt | D19 |
| B5 | **Aushöhlen** mit dem Abtragsgesetz der 1.8: Späne sind wirkliche Masse, die Schneide wird stumpf, der Fortschritt bleibt im Stamm. Arbeitszeit ist ein Spielwert | Stoffbilanz |
| B6 | **Niemand schwimmt.** Wer an Bord ist, hat nur Optionen der Fahrt; läuft ein Boot voll, kommt die Besatzung ans nächste Ufer, die Ladung bleibt liegen | Verluste aus Regeln, nicht aus Versehen |
| B7 | **Wasserwege** auf einem Raster von 1 m (über 60 m: 2 m) mit Tiefe ≥ Tiefgang + 3 cm; Anlegen an der nächsten tiefen Stelle beim Ziel | kein Boot über Land |
| B8 | **Verhalten** ohne Freischalter: Floß aus Stämmen und Schnur am Ufer, Einbaum aus dickem Stamm und hackender Schneide, Segel aus Stange, Tuch, Schnur; Ausfahrt aus Neugier oder zu Nahrung, die zu Fuß nicht erreichbar ist | kein Technologiebaum |
| B9 | **Große Stücke werden gröber gezeichnet** (höchstens rund 20.000 Zellen): ein einziger Stamm brauchte vorher Sekunden | Rechenzeit |
| W1 | **Weltkarte aus dem Startwert** (Raster 96 × 48 Felder zu 60 m, Breite 65° Nord bis 65° Süd): Höhe, Meer, Klimazone. Kontinente sind Kulisse, spielbar sind 14 Inseln; zwischen Nachbarn liegen 0,2 bis 0,7 km Meer | Roadmap 8.4 nannte 256-m-Felder. Gerechnet: Ein Wesen paddelt im Tagesmittel 0,10 bis 0,16 m/s; bei 500-m-Feldern dauerte die kürzeste Überfahrt Monate, bei 60 m 2 bis 8 Spieltage |
| W2 | **Jede Insel ist eine eigene Kartenvorlage**, abgeleitet von „Insel“: eigener Startwert, eigene Breite, eigenes Klima. Südlich des Äquators liegen die Jahreszeiten ein halbes Jahr versetzt | D13 b |
| W3 | **Eine Welt = ein Ordner** mit `welt.json` (Weltkarte, Inseln, Reisen, Verträge) und einem Spielstand je Insel im bisherigen Format 6 | E12: Spielstand bleibt eine Datei je Karte |
| W4 | **Gemeinsame Weltzeit.** Auch eine später begonnene Insel startet zur aktuellen Weltzeit | sonst sind Reisen nicht eindeutig |
| W5 | **Fernsimulation = dasselbe Modell mit grobem Takt** (0,25 s statt 1/60 s), ohne Darstellung, in einem **eigenen Prozess** (derselbe Programmaufruf ohne Fenster), damit das Bild nicht stockt. Verständigung über zwei Dateien (Auftrag, Stand). Geht der eigene Prozess nicht, rechnet das Spiel beim Wechsel selbst nach, mit Anzeige. Höchstens drei Inseln im Speicher | „nur die bespielte Insel wird genau gerechnet“ (D13), ohne ein zweites, vereinfachtes Modell. Ein grober Schritt einer 192-m-Insel dauert 27 bis 57 ms und passt nicht zwischen zwei Bilder |
| W6 | **Reise:** Boot, Besatzung und Ladung verlassen die Karte am Rand, sind auf der Weltkarte unterwegs (Zeit aus Entfernung, Fahrt und Wetter) und kommen an der anderen Insel an. Nummern werden neu vergeben; was sich auf Dinge der alten Insel bezieht, bleibt dort und gilt nach der Rückkehr wieder | keine doppelten Nummern, nichts erfunden |
| W7 | **Handel und Kampf** über die vorhandenen Systeme (Tausch 1.12, Konflikte 1.14); Fremde sind Fremde: niemand kennt sie vorher | keine Parallelsysteme |
| W8 | **Fairness (Vorschlag, einstellbar):** gleiche Uhr und gleiches Modell für alle; junge Inseln (erstes Jahr oder unter 8 Wesen) werden nicht angegriffen; Überfälle nur, wenn der Entwicklungsstand höchstens doppelt so hoch ist | offene Frage des Nutzers in D13 – **er entscheidet** |
| W9 | **Horizont:** Eine andere Insel kennt nur, wer sie bei Tag und klarem Wetter vom Ufer der zugewandten Seite gesehen hat (Entfernung geschätzt, ± 25 %) oder dort war | kein Kartenwissen für Wesen |
| W10 | **Reise als eigener Entschluss** (`SeaBehavior`): Grund aus Persönlichkeit und Lage (erkunden, tauschen, siedeln bei Überfüllung, überfallen), Vorrat nach eigener Schätzung verladen, Freunde fahren mit, vom Kartenrand hinaus. Als Gast normales Leben für 2 bis 5 Tage, dann Heimfahrt; Siedler bleiben | kein Technologiebaum, ein Entscheider |
| W11 | **Überfahrt in Schritten gerechnet** (`SeaLeg`): Wetter der Klimazone, Paddel und Segel, Stoffwechsel und Essen aus der Ladung, Seegang gegen Freibord. Wer zu wenig mitnimmt, verhungert; ein flacher Einbaum kann im Sturm volllaufen | Folgen aus Regeln, nicht aus Würfeln |
| W12 | **Genau einmal:** Eine Abfahrt steht im Spielstand der Insel, bevor die Reisedatei entsteht; die Datei verschwindet erst, wenn die Ankunftsinsel gespeichert ist | Abbruch an jeder Stelle verliert und verdoppelt nichts |
| W13 | **Eine unberührte Insel beginnt mit der Ankunft des ersten Boots:** leer, zur Weltzeit der Ankunft | kein Nachholen von Jahren, in denen niemand dort war |
| W14 | **Tausch aus eigenem Antrieb** (`TradeBehavior`) auf jeder Karte mit Ökosystem: Das Tauschsystem gab es seit 1.12, aber kein Wesen nutzte es von selbst | ohne Handel im Alltag gäbe es auch keinen zwischen Inseln |
| W15 | **Eine Windrichtung für alle:** `WeatherSystem.blows_to()` ist die einzige Umrechnung | Samen flogen bisher gegen den Wind (Nord und Süd vertauscht), Feuer lief in eine andere Richtung |

## 3. Arbeitspakete
| AP | Inhalt | Stand |
|---|---|---|
| 1 | Boote: Physik, Floß, Einbaum, Segel, Kiel, Paddel, Wasserwege, Ladung, Verhalten, Darstellung, Tests | gebaut 28.12.2026 |
| 2 | Weltkarte: Erzeugung, Klima je Breite, Inseln, Vorlagen, Bild | gebaut 28.12.2026 |
| 3 | Inselwelt: Ordner, gemeinsame Zeit, Fernrechner, Wechsel, spätere Inseln | gebaut 29.12.2026 |
| 4 | Reisen: Horizont, Vorbereitung, Auslaufen, Überfahrt, Ankunft, Rückkehr, Besiedeln | gebaut 29.12.2026 |
| 5 | Handel und Kampf zwischen Inseln, Fairness (Vorschlag) | gebaut 29.12.2026 |
| 6 | Oberfläche: Weltfenster (Taste N), Inselwelt im Startbildschirm, Göttermenü „Boot hinstellen“ | gebaut 29.12.2026 |
| 7 | Abnahme: Beobachtungslauf, vollständige Tests, Doku, Lieferung | offen |

## 4. Nachweise
| Nr | Aufgabe | Nachweis (`tests/test_boats.gd`) |
|---|---|---|
| B1–B3 | Auftrieb, Floß aus wirklichen Teilen, Einsteigen, Plätze, Tragkraft | B1, B2, B3 |
| B4 | Fahrt = Leistung ÷ Widerstand, Muskelarbeit kostet Energie | B4 |
| B5 | Einbaum: Masse als Späne, stumpfe Schneiden, schneller als ein Floß | B5 |
| B6 | Segel: vor dem Wind, quer, kreuzen mit Kiel, Flaute | B6 |
| B7 | Wasserwege nie über Land | B7 |
| B8 | Speichern mitten in der Fahrt | B8 |
| B9 | Von sich aus: Floß, Einbaum, Segel, Paddel, Ausfahrt und Rückkehr | B9, B14, B15 |
| B10 | „Lichtung“ unverändert | B10, Prüfsummen |
| B11 | Volllaufen: niemand und nichts geht verloren | B11 |
| B12, B13 | Darstellung, Ladung | B12, B13 |
| B16 | Göttermenü „Boot hinstellen“ | B16 |
| | **Weltkarte und Inselwelt** | `tests/test_archipelago.gd` |
| W1, W2 | Gleicher Startwert = gleiche Welt; jede Insel eine gültige Vorlage; Jahreszeiten, Wärme und Tageslänge nach Breite | I1, I2 |
| W3, W4 | Spätere Insel startet zur Weltzeit, Ordner der Welt | I3 |
| W5 | Fernrechnung: grob = fein (Nahrung nach zwei Spielstunden 0,03 % verschieden), Boote dazwischen, höchstens drei im Speicher, eigener Prozess, Wechsel | I9, I10, I15 |
| W6, W12 | Überfahrt ohne Verlust, Wissen ruht und gilt nach der Rückkehr, Abbruch nach jedem Schritt | I5, I6, I7 |
| W9 | Horizont | I4 |
| W10, W13 | Reise, Mitfahrer, Gast, Heimfahrt, Siedler | I11, I12, I15 |
| W11 | Auf See | I8 |
| W7, W8, W14 | Tausch, Überfall nur nach der Regel | I13, I14 |

## 5. Prüfsummen „Lichtung“
Sollwerte Plan 1.3 Abschnitt 5. Nach AP1 (28.12.2026 22:55) und nach AP2–AP6 (29.12.2026 01:11): Spiel, Werkstatt und Kette gleich.

## 6. Offen und Folgerungen
- **Rudersteuerung, Kentern, Strömung:** ein Boot fährt in Fahrtrichtung, kippt nicht und wird von Bächen nicht getrieben (Annahme, vereinfacht).
- **Schwere Stämme:** ein Wesen zieht höchstens rund 12 kg; dickere Stämme verarbeitet es dort, wo sie liegen (Einbaum). Rollen kommen in 1.18.
- **Fairness (W8)** ist ein Vorschlag: der Nutzer entscheidet. Alles steht in `voyages.json → fairness` und lässt sich abschalten.
- **Tiere** gibt es auf den Inseln der Welt noch nicht (auch nicht auf der Karte „Insel“). Sie kämen nur mit Booten dorthin – Zähmung und Laderaum gibt es, das Verhalten dafür nicht.
- **Luftwärme auf See** ohne Ortseinfluss; Strömungen gibt es nicht (Annahmen).
- **Treibholzstämme** (bis 26 cm dick) kommen mit dem Einmischen von 1.10 in `NatureFinds` dazu.

## 7. Protokoll
- **28.12.2026 21:45–22:55, AP1 (Boote):** `BoatPhysics`, `BoatSystem`, `BoatAction`, `BoatBehavior`, Modul `technology.boats`, Darstellung, Karte `pruefsee`, 42 Prüfungen bestanden (Godot 4.7.2; 4.5 noch nicht gelaufen). Gefunden und behoben: Schneiden wurden beim Aushöhlen hundertfach zu schnell stumpf (Späne statt Staub: Volumen und Abnutzung getrennt); Stämme über 12 kg kann ein Wesen weder tragen noch ziehen (Option prüft das); Zeichnen großer Stücke dauerte Sekunden. Prüfsummen „Lichtung“ gleich. Bild `docs/bilder/alpha_1_17_boote.png` (gestellt, mit dem echten Bootssystem gebaut).
- **29.12.2026 00:00–01:15, AP2–AP6 (Weltkarte, Inselwelt, Reisen, Handel, Oberfläche):** `WorldMap`, `WorldStore`, `Archipelago`, `SeaLeg`, `CargoTransfer`, `FarRunner`, `FarMain`, `WorldSession`, `SeaBehavior`, `TradeBehavior`, `WorldPanel`, `WorldDialog`, `BoatKit`, Modul `world.archipelago`; 51 Prüfungen der Inselwelt und 45 der Boote bestanden (Godot 4.7.2; 4.5 noch nicht gelaufen). Gefunden und behoben: Eine Überfahrt war bei 500 und 250 m je Feld nicht zu schaffen (Vorrat und Zeit nachgerechnet, jetzt 60 m); wer Vorrat zusammentrug, nahm ihn aus dem Boot wieder heraus und verlud dieselbe Portion mehrfach (Ladung ist jetzt eindeutig, Nahrung in Booten zählt beim Sammeln nicht); wer zu einem Ausflug an Bord war, stach nachts in See; Verreiste zählten als Gestorbene. Prüfsummen „Lichtung“ gleich.
