# Lager und Bauen (Alpha 1.12)

Werte: `data/config/settlement.json` → `blueprints`, `roles`, `joint`. Bauplätze haben Rollen; Verbindungen sind Schnüre.

| Bauplan | Teile | Verbindungen | Funktion (nur aus dem Gebauten) |
|---|---|---|---|
| Lagerplatz | 4 Steine 0,12–2,5 kg an den Ecken von 2 × 2 m | – | markierter Lagerplatz (`StoragePlace`, Kapazität nach Volumen und Masse) |
| Lagergestell | 2 Pfosten (Holz ≥ 0,9 m, ≥ 25 mm), 2 Riegel (≥ 1,0 m), 1 Ablage (Matte/Netz/Haut ≥ 0,2 m²) | 4 | Ablagefläche in 0,6 m Höhe; Tragkraft = Summe der Haltekräfte ÷ g; Überlast reißt die schwächste Verbindung |
| Unterstand | 4 hohe Pfosten (≥ 1,4 m, ≥ 30 mm), 2 Balken (≥ 1,7 m), 2 Dachmatten (≥ 0,5 m²) | 4 | überdachte Fläche (höchstens 1,6 × 1,6 m) in 1,4 m: Schatten, ein Feuer darunter wird vom Regen nicht gelöscht |
| Zaun | 6 Pfosten (≥ 0,9 m), 4 Riegel, Öffnung zwischen Pfosten 3 und 4 | 8 | sperrt die Spalten zwischen gebundenen Pfosten (Wesen und Tiere), die Öffnung bleibt passierbar |

**Abstützung:** Riegel und Balken nur auf gesetzten Pfosten; Ablage und Dach nur auf zwei gesetzten und gebundenen Riegeln/Balken.
**Verbinden:** Schnur mit Reißkraft ≥ 80 N (schwächere werden mit Grund abgewiesen). **Prüfen** (`inspect_structure`): fehlende
Teile, offene und gerissene Verbindungen, Funktion. **Reparieren** (`repair_connection`): gerissene Verbindung mit neuer Schnur.
**Gestell beladen** (`put_on_shelf`). Ein Name allein verleiht keine Funktion.

## Hebel und Schlitten
- Hebel (`lever_lift`): Holzstab in der Hand, Stein ≥ 0,3 kg als Drehpunkt. Kraft am Kraftarm F = m × 9,81 × Lastarm ÷ Kraftarm;
  ein Wesen drückt 6 N je kg Körper (Annahme). Der Stab hält das Biegemoment m × g × Lastarm nur bis 40 MPa × π d³/32 (Annahme).
  Je Hub 0,2 m.
- Schlitten (`drag`): Verbund aus mindestens zwei gebundenen Holzkufen ≥ 0,8 m. Zugkraft μ × (Last + Schlitten) × g mit
  μ = 0,6 (Stein auf Erde/Gras), 0,35 (Kufen), 0,06 (Schnee ab 5 mm) – Annahmen. Zug eines Wesens 6 N je kg Körper.

## Spinnen und Weben
- Spindel = Holzstab ≤ 0,45 m + Wirtel (Stein/Ton/Knochen 10–150 g mit Loch). `spin`: Faserbündel → Garn (2 mm), Reißkraft wie
  eine Schnur × 1,3 (gleichmäßiger Drall).
- Webrahmen = vier gebundene Holzstäbe ≥ 0,4 m. `weave`: Garnstücke → Textil, Fläche = Garnlänge ÷ 800/m, Masse = Garnmasse,
  Reißkraft je Meter Breite = 400 × Garn. Ein Textil trägt bis zu dieser Kraft und reißt darüber.
