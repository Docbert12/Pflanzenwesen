# Plan Alpha 1.10 – Feuer

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.10“ (Muss 1–9, Abnahme), Prompt 12 §3, §6–8, §17 (**vorgezogen**,
nur Verbrennung und Oxidation), Leitlinien-Zwischenschritt „Feuer, Ton und eigener Ofen“ (Teil Feuer, Holzkohle), Blitz aus 1.3,
Entscheidung **D20**.
**Ziel:** Feuer wird physikalisch: Blitz oder Reibung zündet, es braucht Brennstoff und Luft, gibt Wärme und Licht ab, gart Nahrung
und kann sich ausbreiten.
**Beginn:** 21.12.2026 im Chat, als Entwurf auf `wip/alpha-1.9`. **Arbeitszweig:** `wip/alpha-1.10`. **Lieferung:** `main` und
`version/alpha-1.10`.

**Nicht in 1.10:** Ofen mit Luftzufuhr (1.13), Verhütten (1.15), allgemeines Reaktionssystem.

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Materialdaten | `combustion` mit `combustible`, `decomposition_onset_k`, `simulated: false` – kein Brennwert, keine Zündtemperatur | `data/materials/*.json` |
| Wärme | `ThermalSystem`: Kontakte, Heizungen, Senken, Umgebung, Bilanz (`ledger`) | `scripts/physics/thermal_system.gd` |
| Blitz | Wetter erzeugt Blitze (Ereignis, Licht, Schall), zündet noch nicht | `climate_module.gd`, `weather_system.gd` |
| Kälte | wirkt über den Stoffwechsel-Faktor (Q10) und die Photosynthese (1.3); Körperhülle seit 1.9 | `life_module.gd` |
| Wahrnehmung | Reichweite unabhängig von Tag und Nacht | `perception.gd` |
| Nahrung | Portionen (`FoodItem`) ohne Zustand „gar“, Verderb seit 1.5.1 | `food_item.gd`, `food_store_system.gd` |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| B1 | **Brennstoffdaten in den Materialdateien** (`combustion`: Brennwert, Zündtemperatur, Aschegehalt, Abbrand je m², Kohleausbeute) für Holz, Pflanzenfaser, Pflanzengewebe, Fett; neue Stoffe Holzkohle, Asche, Pyrit – Werte als Annahmen gekennzeichnet | eine Quelle der Wahrheit (Muss 1 „vorhandene Materialdaten nutzen“) |
| B2 | **Verbrennung als begrenzte Reaktion** (`FireSystem`): Abbrand ∝ Oberfläche × Luft, Energie = Masse × Brennwert, aufgeteilt auf das Stück (bis Flammentemperatur), Strahlung auf Nachbarstücke (Fläche ÷ 4πr²) und Umgebung; Quelle `ThermalSystem.fire_energy_j` – die Wärmebilanz bleibt geschlossen | Prompt 12 §6 |
| B3 | **Atmosphärenreservoir** nur gebucht (Sauerstoff unbegrenzt, CO₂/H₂O/Gase als Zähler); Stöchiometrie Holz ≈ CH₁,₄O₀,₆ | Prompt 12 §7, dokumentiert |
| B4 | **Feuer endet ohne Voraussetzungen:** kein Brennstoff, Regen (offen), Rest unter `min_kg` | Abnahme |
| B5 | **Vegetationsfeuer** je Rasterzelle des Ökosystems (Streu, Blätter, Holz), Ausbreitung nach Trockenheit (Stunden seit Regen × Jahreszeit) und Wind, höchstens `max_cells`; Regen löscht; Buchung als Abfuhr (`burned_dm`), Stickstoff teils entwichen, teils in den Boden | Muss 3, Bilanzen geschlossen |
| B6 | **Blitz zündet nur trockenen Brennstoff** (Trockenheit ≥ `min_dryness`) | Abnahme |
| B7 | **Feuerbohrer** mit Reibleistung P = μ·F·v aus dem Körper des Wesens, Bohrmehl mit Wärmekapazität und Verlust: mit den Händen bleibt ein 14,5-kg-Wesen unter der Glut; mit dem Bogen (1.9) als **Bogenbohrer** entsteht Glut nach rund 40 s – Arbeit aus dem Stoffwechsel | Muss 5, Abnahme „Reibungsfeuer braucht Arbeit“ |
| B8 | **Schlagfeuer**: Feuerstein auf Pyrit (Pyrit als Fund im Erzgestein), Funke entzündet Zunder mit Wahrscheinlichkeit je Schlag | Muss 5 |
| B9 | **Garen/Rösten**: Portionen im Umkreis eines Feuers werden gar; Wasser verdampft (Nahrungsbilanz „verdampft“), Energie bleibt; gegart verdaulicher (+10 % Verdauungsgrad) und hält länger (Verderb halbiert) | Muss 6 |
| B10 | **Holzkohle**: brennt Holz unter einer Erdabdeckung (zwei feste Zellen darüber), verkohlt es mit `char_yield` (25 %) statt zu verbrennen | Muss 8 |
| B11 | **Wärme** als zusätzliche Temperatur für Stoffwechsel und Photosynthese (Strahlung ÷ 4πr²), **Licht** nachts für die Wahrnehmung (nur Karten mit Jahreslauf: nachts 60 % Sichtweite, im Feuerschein voll) | Muss 7; „Lichtung“ unverändert |
| B12 | **Verbrennungen** in der Flamme über `Health.damage_part` (Wesen und Tiere); Pflanzen brennen über das Vegetationsfeuer | Muss 9 |
| B13 | **Feuer im Entscheider der Wesen** (`FireBehavior`): ans Feuer setzen (kalt), Portion zum Garen hinlegen, nachlegen, Fackel am Feuer entzünden und heimtragen → Feuerstelle; Feuer gesehen wird gemerkt (`tech.fire`) | Muss 3, 4 |
| B14 | Modul `technology.fire`, optionaler Abschnitt; ohne Feuer nur `{"fire_on": false}`; laufende Feuer im Spielstand | Abnahme, Format 6 |
| B15 | **Holz und Steine in der Natur** (28.12.2026): Lesesteine, Feuersteinknollen, tote Äste zu Beginn eines neuen Spiels; Wesen brechen Äste, wenn ein Stab fehlt; Treibholz an Küsten | Befund aus den Beobachtungsläufen: Nach 14 Spieltagen lagen auf „Seenland“ nur Faserbündel als Stücke in der Welt; ohne Holz und Stein kann kein Feuer und kein Werkzeug von selbst entstehen (Leitgedanke D1, Roadmap 9.1 „Anlässe kommen aus der Welt“) |
| B16 | **Flammen, Rauch und Feuerschein** (29.12.2026, `FireViews`): Brennende Stücke, die höchstens 0,5 m auseinanderliegen, sind ein Feuer. Die Flammenhöhe folgt aus der Leistung nach Heskestad (1984): L = 0,235 · Q^0,4 − 1,02 · D (Q in kW, D = Durchmesser der Brandfläche in m), gezeichnet zwischen 8 cm und 3 m. Der Rauch zieht mit dem Wind des Wetters; unter einer Erdabdeckung (Holzkohle) gibt es nur Rauch. Eine brennende Fackel wird hochgehalten (`WorkPose.torch_hold`), die Flamme sitzt am freien Ende. Höchstens 48 Feuer und 5 Lichter in 80 m Umkreis; in der Pause steht alles still | Bis dahin war Feuer im Spiel nicht zu sehen; keine zweite Wahrheit: Quelle ist `FireSystem` |
| B17 | **Unter Wasser brennt nichts** (29.12.2026): Stücke und Streu unter dem Wasserspiegel lassen sich nicht anzünden; ein brennendes Stück, das ins Wasser fällt, geht aus | Befund beim Aufnehmen der Bilder: Streu auf dem Grund des Teichs fing Feuer |

## 3. Aufgabenliste mit Nachweis
| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| F1 | Verbrauch, Energie, Produkte, Wärmebilanz, Ende, Stein brennt nicht | `test_fire` F1 | Entwurf |
| F2 | Feuer greift auf Nachbarstücke über (Zündtemperatur) | F2 | Entwurf |
| F3 | Blitz nur bei Trockenheit | F3 | Entwurf |
| F4 | Vegetationsfeuer begrenzt, Bilanzen, Regen löscht | F4 | Entwurf |
| F5 | Reibungsfeuer braucht Arbeit (Hände: keine Glut; Bogenbohrer: Glut) | F5 | Entwurf |
| F6 | Schlagfeuer nur mit Feuerstein und Pyrit | F6 | Entwurf |
| F7 | Garen ändert Nahrung (Masse, Verdaulichkeit), Nahrungsbilanz | F7 | Entwurf |
| F8 | Holzkohle-Ausbeute | F8 | Entwurf |
| F9 | Wärme und Licht | F9 | Entwurf |
| F10 | Verbrennungen | F10 | Entwurf |
| F11 | Laufendes Feuer im Spielstand | F11 | Entwurf |
| F12 | Feuer im Entscheider (wärmen, Fackel heimtragen → Feuerstelle) | F12 | Entwurf |
| F13 | „Lichtung“ unverändert | F13, Prüfsummen | Entwurf |
| F14 | Fundstücke: feste Plätze je Startwert, Ast mit geschlossener Bilanz, eigener Antrieb, Treibholz als gezählter Zufluss, Speichern (B15) | `tests/test_finds.gd` N1–N5 | erledigt |
| F15 | Vorhaben ohne Weg: Führt zu einem selbst gewählten Ziel kein Weg, ruht das Vorhaben 45 s (`Creature.no_way`), eine solche Pflanze gilt 300 s als unerreichbar (Fund im Gesamtlauf: 36 vergebliche Wege zu einem Strauch in fünf Sekunden) | `tests/test_finds.gd` N6, Dauerlauf A11 | erledigt |
| F16 | Flammen, Rauch, Licht aus den Daten; Fackel hochgehalten; Pause; ausgebrannt = weg (B16) | `tests/test_fire.gd` F16, Bilder `docs/bilder/alpha_1_10_feuer_nacht.png`, `alpha_1_10_buschfeuer.png` | erledigt |
| F17 | Kein Feuer unter Wasser (B17) | `tests/test_fire.gd` F17 | erledigt |

## 4. Abweichungen und offene Punkte
- **Kochen mit heißen Steinen** (Muss 6, zweiter Teil): die Wärmeübertragung Stein → Wasser über einen Kontakt ist vorhanden,
  aber die Wesen haben noch **kein wasserdichtes Gefäß** (Hautbeutel ist kein Behälter, Töpfern kommt 1.13). Offen bis 1.13.
- **Brand von Bauwerken**: Bauwerke aus Holz brennen, wenn ihre Holzteile brennbare Stücke sind und die Zündtemperatur erreichen
  (gleiche Regel wie alle Stücke); eine eigene Einsturzfolge gibt es noch nicht.
- **Leitlinie +29 statt +34**: Oxidation und „Kochen mit heißen Steinen“ fehlen noch.
- **Bild auf der Grafikkarte nicht verifiziert:** Flammen, Rauch und Feuerschein sind mit Software-Rendering (Compatibility) geprüft; Forward+ auf GTX 1660 Ti und RTX 3080 testet der Nutzer.
- Rauch und Flammen haben im Bild keine Wirkung auf die Simulation (Rauch bleibt ohne Folgen).
