# Plan Alpha 1.15 – Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt „Alpha 1.15“; Leitlinien-Zwischenschritt „Erz und Legierungen“; Prompt 12 §5–6
(Material- und Reaktionsdefinitionen, vorgezogen für die Reduktion); Entscheidungen **D19** (Messing, Löten, Glasblasen mit
Metallrohr), **D20**, **D22/D23** (weitere Metalle als Einbau und für den Lebensbaum).
**Ziel:** Vom Erz zum Metall und zur Legierung: erkennen, abbauen, aufbereiten, verhütten, legieren, gießen – bis zum Pickel, der
Gestein schneller löst als Geweih, und zu Stollen, in denen Wesen gehen.
**Beginn:** 23.12.2026 im Chat (D11), auf `wip/alpha-1.14` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.15`.
**Lieferung:** `main` und `version/alpha-1.15` (nach 1.14).

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Erze | Malachit, Zinnerz, Gold als Funde, aber mit dem Modellmaterial Erzgestein; gediegenes Kupfer als Kupfer | 1.4 |
| Schmelzen, Gießen | Reinmetall mit Schmelzpunkt, Tiegel, offene Form, Ofen mit Blasebalg über 1.358 K | Prompt 6/6B, 1.13 |
| Holzkohle, Feuer | `charcoal` mit Brennwert, Feuer mit Leistung; Feuersetzen | 1.10 |
| Kanten und Funktionen | `LithicForm` leitet schneiden, hacken, stechen, picken aus der Geometrie ab | 1.8, 1.9 |
| Graben | Wirkungsgrad aus dem Härteverhältnis (Gestein: Quadrat) | 1.4 |
| Wegsuche | eine Oberfläche je Spalte (E13), Leitern als Verbindungen | 1.2, 1.4, 1.8 |
| Reaktionen mit Bilanz | Kalkbrennen, Glas: Reaktionswärme gespeichert, Gase gebucht | 1.13 |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| V1 | **15 neue Stoffe:** Zinn, Blei, Gold, Silber, Bronze, Messing, Weichlot; Malachit, geröstetes Kupfererz, Zinnstein, Bleiglanz, geröstetes Bleierz, Galmei, gebrannter Galmei; Schlacke. Werte mit Quelle, wo nachgeschlagen, sonst `unverified: true` | keine erfundenen Quellen |
| V2 | **Schmelzbereich** im Enthalpiemodell (`MaterialDefinition.melting_range_k`): Flüssiganteil wächst linear zwischen Solidus und Liquidus; Reinmetalle rechnen unverändert | Legierungen schmelzen nicht an einem Punkt |
| V3 | **Legierung = Stück mit Massenanteilen** (`lithic.alloy`), Eigenschaften je Zusammensetzung **berechnet** (`AlloySystem.definition`): Dichte, Wärmekapazität, Solidus/Liquidus, Härte, Fließspannung, Kaltverformbarkeit, Sprödigkeit ab 20 % Zinn, Farbe | Roadmap „Eigenschaften folgen dem Anteil“; alle Systeme rechnen über dieselbe `MaterialDefinition` |
| V4 | **Härte** aus der Vickershärte: H = 3 · (HV/50)^(1/3); Kaltverfestigung HV · (1 + g · (1 − e^(−ε/0,5))); Bronze mit 10 % Zinn 106,5 HV gegossen und 169 HV geschmiedet (Tanaka 2014) | Quelle für die Größenordnung |
| V5 | **Erz = Stück mit Anteilen** Mineral, Oxid, Metall, taubes Gestein und Korngröße (`lithic.ore`); der Mineralanteil eines Fundes ist eine reine Funktion der Zelle; Altbestände werden beim Laden angehoben (`OreSystem.upgrade_find`) | Aufbereitung braucht einen Gehalt |
| V6 | **Zerkleinern** über die vorhandenen Schläge (Form des Bondschen Gesetzes, Betrag Spielwert); **Waschen** nach dem Trennkriterium aus den Dichten, Verlust an Mineral, Trübe gebucht | keine Sonderhandlung für Schläge |
| V7 | **Rösten/Glühen** nach der eigenen Temperatur mit Stöchiometrie und Reaktionswärme: Malachit, Bleiglanz (braucht Luft, gibt SO₂ und Wärme ab), Galmei | Bilanz |
| V8 | **Verhütten** im Tiegel mit Holzkohle: Oxid + C → Metall + CO₂; Geschwindigkeit nach Temperatur und Korn; Kohle im Tiegel brennt nicht (keine Luft) | Abnahme „kein Metall ohne Erz, Holzkohle und Temperatur“ |
| V9 | **Trennen:** über dem Schmelzpunkt sammelt sich das Metall, ein Teil bleibt als Körner in der **Schlacke**; Zuschlag (Sand, Kalkstein) und Überhitzung verbessern die Ausbeute | Schlacke, Ausbeute |
| V10 | **Offen in der Glut** (ohne Tiegel): langsamer, Verlust, Ergebnis Schlackenkuchen mit Metallkörnern, die nach dem Zerschlagen gelesen werden | mögliche Zufallsentdeckung |
| V11 | **Mischen** erst, wenn alle Metalle im Tiegel flüssig sind; Kupfer und Blei mischen sich nicht; Gold und Silber mit Kupfer nicht modelliert | Physik, ehrliche Grenze |
| V12 | **Messing (D19)** durch Zementation: Zinkdampf aus Galmei und Holzkohle in festes Kupfer; mit Deckel bis 32 % (Haedecke 1973), offen bis 28 %; der Rest entweicht (gebucht) | Quellen in `docs/metallurgy.md` |
| V13 | **Zweiteilige Gussform** aus zwei gebrannten Hälften (Beil, Meißel, Messer, Pickel, Rohling), sechs Güsse; Gussfehler aus Zusammensetzung und Füllgrad | Roadmap Muss |
| V14 | **Metallkopf** trägt Kanten/Spitze wie ein Steinstück; Funktion aus der Geometrie | eine Quelle der Wahrheit |
| V15 | **Schaftloch** statt Faserwicklung (Verbindung `schaftloch`) | gegossene Köpfe |
| V16 | **Dengeln und Weichglühen:** Schläge auf die Schneide verfestigen und schärfen, über der Kaltverformbarkeit Risse; Glühen baut die Verformung ab | Roadmap Muss |
| V17 | **Picken:** eine Spitze (Geweih, Knochen, Metall) bündelt den Schlag im Gestein (× 1,4); zusammen mit der Härte ist der Bronzepickel schneller als Geweih | Abnahme |
| V18 | **Löten (D19):** Weichlot am Feuer, Hartlot (Messing) in heißer Brennstelle; stoffschlüssige Verbindung `loetung`, löst sich über dem Schmelzbeginn des Lots | D19 |
| V19 | **Metallrohr** aus dünnem Blech um einen Stab; damit **Glasblasen** (dünnwandiges Gefäß) | D19 |
| V20 | **Mehrstöckige Wegsuche:** zusätzliche Standhöhen („Etagen“) in Spalten mit Gang unter einer Decke; ohne Gänge rechnet alles wie bisher | S13 aus 1.8 |
| V21 | **Weitere Metalle für D22/D23:** Bronze, Messing, Zinn, Blei, Gold, Silber als Einbau und für den Lebensbaum | D22, D23 |
| V23 | **Schnittansicht** (Taste X, `SectionView`): Darstellung über dem Kopf des ausgewählten Wesens weggeschnitten, Bild auf/ab verschiebt die Ebene; Gelände und Spielstand bleiben unberührt | Wesen unter Tage waren sonst nicht zu sehen |
| V24 | **Bergbau aus eigenem Bedarf** (`WorkSystem` „erz_abbauen“): Anlass ist offen liegendes Erz in Sicht und ein Werkzeug, das Gestein löst; geplant wird nur der nächste Abschnitt aus dem Sichtbaren, höchstens 10 Blöcke je Kette | kein Wissen über verborgenes Erz |
| V25 | **Verschüttet:** Wer unter Tage keinen Ausgang erreicht, gräbt sich ins Freie (`DigPlanner.breakout_plan`, Option „freigraben“) | wie das Freigraben aus Gruben (1.4) |
| V26 | **Metallkunde aus Beobachtung** (`MetalLore`): sieben Verfahren (Waschen, Rösten, Verhütten, Legieren, Glühen, Löten, Schäften/Formguss) werden nur gewusst, wenn ein Wesen den Vorgang gesehen oder selbst ausgeführt hat; Verhalten (`MetalBehavior`) bietet daraus Versuche an; die Arbeitskette „verhuetten“ (`SmeltWork`) führt den ganzen Weg vom Zerschlagen bis zum geöffneten Guss aus | kein Technologiebaum, ein Entscheider, eine Arbeitskettenlogik |
| V27 | **Göttermenü:** Erze und neue Metalle als Gabe; „Gießerei hinstellen“ (`FoundryKit`) stellt Ofen, Blasebalg, Tiegel, zweiteilige Form, Erz, Holzkohle und Holz auf ebener Fläche hin; Eingriffe zählen nicht als Entdeckung | Test und Eingriff ohne neue Regel |
| V28 | **Hitze am Griff:** Wer am Ofen arbeitet, steht 0,8 m von der Mitte (`SmeltWork._stand_at`); ein Holzstab ab 0,45 m Länge bleibt am Griff kühl, solange er unter 480 K hat (wie bei der Fackel seit 1.10) | gefunden im Bildlauf: „Griff zu heiß – losgelassen“ |
| V22 | Format 6 bleibt; neuer optionaler Abschnitt `technology.metallurgy` (Lichtung `{"metallurgy_on": false}`); Definitionsdatei `metallurgy.json` | Spielstandformat |

## 3. Arbeitspakete und Aufgabenliste
| AP | Inhalt | Prüfungen | Status |
|---|---|---|---|
| AP1 | Stoffe, Schmelzbereich, Legierungen (V1–V4) | E1, E2, E8 | **erledigt** (23.12.2026) |
| AP2 | Erze, Funde, Aufbereitung, Rösten (V5–V7) | E3, E4, E5 | **erledigt** |
| AP3 | Verhütten, Schlacke, Zementation (V8–V12) | E6, E7, E9 | **erledigt** |
| AP4 | Gießen in zweiteiligen Formen, Schäften, Dengeln, Glühen, Picken (V13–V17) | E10, E11, E12 | **erledigt** |
| AP5 | Löten, Metallrohr, Glasblasen (V18–V19) | E13, E14 | **erledigt** (23.12.2026) |
| AP6 | Mehrstöckige Wegsuche und Stollen (V20), Schnittansicht (V23) | N1–N11 (27/27) | **erledigt** (23.12.2026) |
| AP7 | Verhalten, Wissen, Chronik, Göttermenü, Metalle für D22/D23 (V21, V26–V28) | E15–E19 | **erledigt** (23.12.2026) |
| AP8 | Speichern, „Lichtung“, Doku, Leitlinie | E20, E21, Prüfsummen | offen |

## 4. Abweichungen und offene Punkte
- Reaktionswärmen: Bildungsenthalpien von Malachit, Zinkspat, Wasserdampf und Zinkdampf sind Lehrbuchwerte ohne nachgeschlagene Quelle.
- Holzkohle wird bei der Reduktion als reiner Kohlenstoff gerechnet.
- Mischungswärme und Erstarren mit Seigerung sind nicht modelliert; Kupfer mit Gold oder Silber bleibt getrennt.
