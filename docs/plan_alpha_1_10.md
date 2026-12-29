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
| B18 | **Schwelbrand nach Blitzschlag** (29.12.2026): Ein Blitz trifft das nächste Holz im Umkreis von 6 m (Strauch oder toter Ast). Mit 25 % glimmt es dort weiter, zu sehen ist nur Rauch. Regnet es nicht mehr und ist es trocken genug, flammt es auf und zwei brennende Äste fallen; nach 12 bis 72 Stunden verglimmt es sonst. Der Lebensbaum leitet Blitze ab (Annahme) | Befund aus dem ersten Beobachtungslauf der 1.10: In zwei Spieljahren schlugen 24 Blitze ein, kein einziger zündete. Bei Gewitter regnet es schon vor dem ersten Blitz, also war die Trockenheit immer 0 und Muss 3 im Spiel nicht erfüllt. Dass Blitzfeuer oft erst nach Stunden bis Tagen auftauchen, beschreiben Moris u. a. 2023 (Earth Syst. Sci. Data 15, 1151–1163, doi 10.5194/essd-15-1151-2023); die Zahlen im Spiel sind Spielwerte |
| B19 | **Ausbreitung nach Bodenfeuchte, nur Trockenes verbrennt**: Feuer springt nur in Zellen mit trockener Streu (Bodenfeuchte bis 10 % voll, ab 50 % gar nicht). Von Streu und Blättern verbrennen 30 % (feucht) bis 90 % (dürr), vom Holz ein Viertel davon; eine ausgebrannte Zelle brennt zehn Spieltage nicht noch einmal | Gemessen auf „Lichtung im Jahreslauf“, Sommer, 24 h ohne Regen: Vorher brannte jedes Feuer die ganze Karte ab (229 von 256 Zellen, 6 von 6 Versuchen). Jetzt im Mittel (Median) 1 Zelle bei 40 % Bodenfeuchte, 10 bei 30 %, rund 230 bei 5 bis 20 %: groß wird ein Feuer nur in der Dürre |
| B20 | **Gefahr und Flucht**: Kommt ein Vegetationsfeuer näher als 2,5 m, bricht ein Wesen ab, was es tut, und läuft an die sicherste erreichbare Stelle (ausgebrannter Boden zählt als sicher); wer in der Flamme eines brennenden Stücks steht, tritt zwei Meter zurück. Tiere fliehen ab 6 m. Wege führen um Flammen herum (Zusatzkosten in der feinen Wegsuche). In einer brennenden Zelle Verbrennungen mit 40 % der Stärke einer Flamme (Annahme). Brennbare Stücke in der Zelle fangen Feuer, wenn die Flammen lange genug wirken (dicker Stoff: t = π/4 · kρc · (ΔT/q″)², q″ = 30 kW/m² angenommen; ein 3-cm-Ast nach 10 s) | Muss 2 und 9; Belastungslauf mit einem Dürrefeuer über die ganze Karte: ohne Flucht vor brennenden Stücken starb eines von drei Wesen, mit ihr keines (schlimmste Verbrennung 0,02) |
| B21 | **Feuer in der Natur kennenlernen, holen und erhalten**: Neugierige Wesen sehen aus 5 m Abstand zu (zusammen höchstens 60 s im Leben). Brennt am Lebensbaum noch nichts, hebt ein Wesen mit freien Händen einen brennenden Ast am kalten Ende auf und trägt ihn zur Feuerstelle; die anderen lassen ihm den Vortritt. Für jeden anderen Zweck bleibt der Ast zu heiß zum Anfassen. Wird das Feuer daheim klein (unter 1 kg Holz), holt jemand bekanntes loses Holz, vor allem bei Kälte; nur rohe Äste kommen ins Feuer, nie Werkzeug, Körbe oder Speere | Muss 3 „Wesen können Feuer zuerst in der Natur beobachten“ und Muss 4 (unterhalten); niemand bekommt Feuer geschenkt. In einem Spielstand aus dem Beobachtungslauf trug nach einem Blitz in jedem von zwei Versuchen ein Wesen von sich aus Glut heim |
| B22 | **Verbrannte Teile hinterlassen nichts Halbes**: Verbrennt der Stiel eines Hammers, fällt der Verbund auseinander und der Kopf bleibt; Lager, Bauwerk, Behälter und Hand lassen das verbrannte Stück los (`ConstructionSystem.lose_piece`). Asche einer getragenen Fackel verweht, statt alle 40 cm ein Häufchen zu bilden | Vorher blieb ein Teil mit Masse 0 im Verbund, und ein verbranntes Stück stand weiter in Lagerlisten; solche Spielstände fallen beim Laden durch die Prüfung |
| B23 | **Wegsuche ohne Ruckler** (Karten ab 16.384 Spalten): Begehbarkeit wird je Suche und Spalte nur einmal geprüft, kürzeste Wege im Cluster rechnen mit Fächern statt einer Halde (Denardo und Fox 1979), die feine Suche gibt nach 900 statt 2.500 Knoten an die hierarchische ab, fehlende Cluster entstehen auf Vorrat (einer alle 4 Takte), und eine Anfrage baut höchstens 8 je Takt und wartet sonst auf den nächsten. Tiere wachsen einmal je Sekunde statt je Takt | Gemessen auf „Seenland“, erster Spieltag, hier ohne Grafikkarte: schlechtester Takt 3.669 → 108 ms, Wegsuche 55,6 → 13,5 s, ganzer Tag 249 → 192 s. „Lichtung“ findet dieselben Wege wie bisher (400 von 400 Zufallsanfragen gleich, Prüfsummen gleich) |

## 3. Aufgabenliste mit Nachweis
| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| F1 | Verbrauch, Energie, Produkte, Wärmebilanz, Ende, Stein brennt nicht | `test_fire` F1 | erledigt |
| F2 | Feuer greift auf Nachbarstücke über (Zündtemperatur) | F2 | erledigt |
| F3 | Blitz nur bei Trockenheit | F3 | erledigt |
| F4 | Vegetationsfeuer begrenzt, Bilanzen, Regen löscht | F4 | erledigt |
| F5 | Reibungsfeuer braucht Arbeit (Hände: keine Glut; Bogenbohrer: Glut) | F5 | erledigt |
| F6 | Schlagfeuer nur mit Feuerstein und Pyrit | F6 | erledigt |
| F7 | Garen ändert Nahrung (Masse, Verdaulichkeit), Nahrungsbilanz | F7 | erledigt |
| F8 | Holzkohle-Ausbeute | F8 | erledigt |
| F9 | Wärme und Licht | F9 | erledigt |
| F10 | Verbrennungen | F10 | erledigt |
| F11 | Laufendes Feuer im Spielstand | F11 | erledigt |
| F12 | Feuer im Entscheider (wärmen, Fackel heimtragen → Feuerstelle) | F12 | erledigt |
| F13 | „Lichtung“ unverändert | F13, Prüfsummen | erledigt |
| F14 | Fundstücke: feste Plätze je Startwert, Ast mit geschlossener Bilanz, eigener Antrieb, Treibholz als gezählter Zufluss, Speichern (B15) | `tests/test_finds.gd` N1–N5 | erledigt |
| F15 | Vorhaben ohne Weg: Führt zu einem selbst gewählten Ziel kein Weg, ruht das Vorhaben 45 s (`Creature.no_way`), eine solche Pflanze gilt 300 s als unerreichbar (Fund im Gesamtlauf: 36 vergebliche Wege zu einem Strauch in fünf Sekunden) | `tests/test_finds.gd` N6, Dauerlauf A11 | erledigt |
| F16 | Flammen, Rauch, Licht aus den Daten; Fackel hochgehalten; Pause; ausgebrannt = weg (B16) | `tests/test_fire.gd` F16, Bilder `docs/bilder/alpha_1_10_feuer_nacht.png`, `alpha_1_10_buschfeuer.png` | erledigt |
| F17 | Kein Feuer unter Wasser (B17) | `tests/test_fire.gd` F17 | erledigt |
| F18 | Schwelbrand: Blitz im Regen, Rauch, Spielstand, Aufflammen mit brennenden Ästen, Verglimmen, Häufigkeit, Bilanzen (B18) | `tests/test_fire.gd` F18 | erledigt |
| F19 | Ausbreitung und Abbrand nach Bodenfeuchte, Pflanzen treiben wieder aus, Bilanzen (B19) | F19 | erledigt |
| F20 | Stücke in den Flammen, Flucht der Wesen und Tiere mit Gegenprobe (B20) | F20 | erledigt |
| F21 | Zusehen, brennenden Ast heimtragen, Feuerstelle, Brennholz nachlegen; für andere Zwecke zu heiß (B21) | F21, Bilder `docs/bilder/alpha_1_10_blitzfeuer.png`, `alpha_1_10_winterfeuer.png` | erledigt |
| F22 | Verbrannte Teile sauber ausgetragen, Spielstand danach ladbar (B22) | F22 | erledigt |
| F23 | Wegsuche: Aufschub, Vorrat, gleiche Wege, Bogen um Flammen (B23, B20) | `tests/test_world_large.gd` M7/B23, M7/B20 | erledigt |

## 4. Abweichungen und offene Punkte
- **Kochen mit heißen Steinen** (Muss 6, zweiter Teil): die Wärmeübertragung Stein → Wasser über einen Kontakt ist vorhanden,
  aber die Wesen haben noch **kein wasserdichtes Gefäß** (Hautbeutel ist kein Behälter, Töpfern kommt 1.13). Offen bis 1.13.
- **Brand von Bauwerken**: Bauwerke aus Holz brennen, wenn ihre Holzteile brennbare Stücke sind und die Zündtemperatur erreichen
  (gleiche Regel wie alle Stücke); eine eigene Einsturzfolge gibt es noch nicht.
- **Leitlinie +29 statt +34**: Oxidation und „Kochen mit heißen Steinen“ fehlen noch.
- **Bild auf der Grafikkarte nicht verifiziert:** Flammen, Rauch und Feuerschein sind mit Software-Rendering (Compatibility) geprüft; Forward+ auf GTX 1660 Ti und RTX 3080 testet der Nutzer.
- Rauch hat keine Wirkung (niemand hustet, niemand riecht ihn).
- **Früchte an brennenden Pflanzen** verbrennen nicht mit; Vorräte und liegende Portionen in den Flammen werden gar statt verkohlt.
- **Von einem Lagerfeuer** springt nichts auf die Wiese über (nur Blitz und brennende Zellen zünden Bewuchs); der Lebensbaum brennt nicht.
