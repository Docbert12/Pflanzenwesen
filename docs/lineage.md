# Abstammung (Alpha 1.6, Grundgerüst)

`scripts/biology/lineage_registry.gd` (`LineageRegistry`), gehalten vom Modul `bio.tree`, im Spielstand im Abschnitt
`bio.tree` (`tree_lineage`). Prompt 7 §13; Plan `docs/plan_alpha_1_6.md` (L8).

## Eintrag je Wesen

| Feld | Bedeutung |
|---|---|
| `tree` | Ursprungsbaum (Nummer; 1 = Baum der Karte) |
| `generation` | 0 = Startbevölkerung; Jungwesen eines Baums = Generation des Baums (Baum der Karte 1, ein gegründeter Baum eins mehr als sein Ursprungsbaum) |
| `born_t` | Geburtszeit (Simulationszeit, 0 für die Startbevölkerung) |
| `plan` | Herkunft des Bauplans (Startwert; ab 1.7 Grundbauplan + Merkmale) |
| `sources` | biologische Quellen, soweit nachvollziehbar (ab 1.7 aufgenommene Merkmale) |
| `changes` | spätere eigene Körperänderungen und Ereignisse (z. B. Opfer für ein Gründungsprojekt), höchstens 20 |
| `name` | Anzeigename bei der Geburt |

Einträge bleiben nach dem Tod bestehen (historische Referenz), auch wenn das Wesen nicht mehr aktiv ist. Die
Startbevölkerung wird beim ersten Takt eines neuen Spiels eingetragen.

## Wissen

Der Spieler sieht die vollständige Abstammung im Baumfenster (Taste B). **Wesen** haben keinen Zugriff darauf: sie kennen
nur, was sie wahrgenommen haben (z. B. einen Keimling am Baum über `inspect_tree`), keine verborgenen Eigenschaften.
Eltern-Wesen und Verwandtschaft gibt es erst mit der Vererbung (Alpha 1.7).
