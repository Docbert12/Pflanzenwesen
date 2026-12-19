# Gelände und Geologie (ab Alpha 1.4)

Fachdokument zu Bodenmaterialien, Geologie, Abbau, Schüttgut, Stabilität und Wasser im Gelände. Plan, Entscheidungen E1–E10 und Nachweise: `docs/plan_alpha_1_4.md`. Dieses Dokument wächst mit den Arbeitspaketen; was noch nicht gebaut ist, steht nicht hier.

## 1. Bodenmaterialien (AP1)

### 1.1 Blocktypen
Die Welt besteht aus Zellen von 0,5 m Kantenlänge (Entscheidung D12). Jede Zelle trägt eine Blocknummer aus `data/config/voxel_palette.json`. Bestehende Nummern ändern sich nie, weil Spielstände sie speichern; Neues wird hinten angehängt (E2).

| Nr | Schlüssel | Name | Material (`data/materials/`) | seit |
|---|---|---|---|---|
| 1, 2, 7 | `soil`, `grass`, `root_bed` | Erde, Gras, Wurzelbeet | `soil` | 0.2 |
| 3, 8 | `stone`, `bedrock` | Stein (Fels), Grundgestein | `stone` | 0.2 |
| 4, 5, 6 | `wood`, `plant_fiber`, `copper` | Holz, Pflanzenfaser, Kupfer | je eigenes | 0.2 |
| 9 | `sand` | Sand | `sand` | Alpha 1.4 |
| 10 | `gravel` | Kies | `gravel` | Alpha 1.4 |
| 11 | `clay` | Lehm und Ton | `clay` | Alpha 1.4 |
| 12 | `limestone` | Kalkstein und Kreide | `limestone` | Alpha 1.4 |
| 13 | `ore_rock` | Erzgestein | `ore_rock` | Alpha 1.4 |

Lehm wird wie Ton behandelt, Kreide wie Kalkstein – je ein Material für zwei verwandte Stoffe. Feuerstein, Ocker, Erz, Gold und Fossilien sind keine Blöcke, sondern Einschlüsse (E3, Abschnitt Geologie).

### 1.2 Kennwerte
Jede Materialdatei trägt neben den Wärmewerten einen Abschnitt `ground`. Für jeden Wert gilt die Regel aller Materialdateien: `reference` oder `derived` nur mit Quelle in derselben Datei, sonst `assumed` (als ungeprüft markiert) oder `game` (Spielwert). Wo eine Quelle einen Bereich nennt, steht der Bereich in der Anmerkung und ein Wert daraus wird verwendet.

| Material | Dichte [kg/m³] | Porenraum | Auflockerung | Reibungswinkel | Böschungswinkel | Bindigkeit [kPa] | Härte (Spielwert) | lose |
|---|---|---|---|---|---|---|---|---|
| Erde | 1.400 (abgeleitet, Annahme Porenraum) | 0,47 (Annahme) | 25 % | 30° | 45° (Spielwert) | 10 (Annahme) | 0,5 | nein |
| Sand | 1.555 | 0,30 | 25 % | 32° | 32° (abgeleitet) | 0 (Annahme) | 0,3 | ja |
| Kies | 1.680 | 0,35 | 25 % | 35° | 35° (abgeleitet) | 0 (Annahme) | 0,6 | ja |
| Lehm und Ton | 1.600 | 0,45 | 30 % | 20° | 60° (Spielwert) | 15 | 1,0 | nein |
| Kalkstein und Kreide | 2.560 | 0,10 | 77,5 % | 32° | – (rutscht nicht) | 10.000 | 3,0 | nein |
| Stein (Fels) | 2.700 (Annahme) | 0,01 | 77,5 % | 45° | – | 10.000 | 6,0 | nein |
| Erzgestein | 2.700 (Annahme, wie Stein) | 0,01 (Annahme) | 60 % | 45° | – | 10.000 | 6,0 | nein |

Quellen (vollständig mit Adresse in den Materialdateien): Engineering ToolBox („Dirt and Mud – Densities“, „Soil and Rock – Bulk Factors“, „Specific Heat of Common Materials“, „Thermal Conductivity of Common Materials“), TU Bergakademie Freiberg („Useful Numbers for Geotechnical Engineers“), Pennsylvania State University („Some Useful Numbers“).

**Was die Werte bedeuten**
- **Dichte:** Masse des gewachsenen Materials je m³, Poren eingeschlossen. Daraus folgt die **Masse einer Zelle**: 0,125 m³ × Dichte – Erde 175 kg, Sand 194 kg, Stein 337,5 kg. 1 m³ Erde ist also nicht 1 m³ Stein.
- **Auflockerung:** Abgebautes Material nimmt mehr Raum ein als gewachsenes: Volumen des Schüttguts = Zellvolumen × (1 + Auflockerung). Die Masse bleibt gleich; die Schüttdichte ist entsprechend kleiner.
- **Böschungswinkel:** der steilste Hang, den das Material hält. Für loses, trockenes Korn (Sand, Kies) entspricht er etwa dem Reibungswinkel. Bindige Böden (Erde, Ton) stehen dank ihres Zusammenhalts steiler – diese beiden Werte sind **Spielwerte**, keine Messwerte. Festes Gestein hat keinen Böschungswinkel: es rutscht nicht, es bricht (Abstützung, `SupportSystem`).
- **Bindigkeit** (Kohäsion) und **Reibungswinkel** beschreiben den Zusammenhalt; sie gehen in die Stabilitätsregeln ein.
- **Härte** ist der vorhandene Spielwert der Bearbeitung (0–10) und bestimmt den Arbeitsaufwand beim Abbau.

**Technik:** `TerrainMaterials` (`scripts/world/terrain_materials.gd`) liest die Kennwerte je Blocktyp aus den Materialdateien – dort steht kein Zahlenwert im Code. `TerrainMaterials.check_ground` prüft den Abschnitt mit denselben Regeln wie die übrigen Materialwerte.

### 1.3 Grenzen
- Feuchte ändert die Kennwerte nicht: nasser Sand ist im Modell so schwer und so standfest wie trockener.
- Die Werte für Erde (Porenraum, Bindigkeit), der Böschungswinkel bindiger Böden und alle Angaben zum Erzgestein außer Auflockerung, Reibungswinkel und Bindigkeit sind Annahmen oder Spielwerte.
- Schlamm und Pilzboden (offener Punkt O12 aus Alpha 1.2) gibt es weiterhin nicht als eigene Bodentypen; sie hängen an Feuchte und Bewuchs und gehören zu Alpha 1.5.
