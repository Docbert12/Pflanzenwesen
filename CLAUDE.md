# Pflanzenwesen – Hinweis für KI-Sitzungen

Vor jeder Arbeit **`docs/HANDOVER.md` lesen** (Stand, feste Regeln, Ablauf eines Prompts, Werkzeuge, Stolperfallen).
Danach **`docs/ROADMAP_ALPHA.md` lesen** (Entscheidungen des Nutzers, Plan Alpha 1.1 … 1.21, Zielarchitektur) und den Abschnitt der anstehenden Alpha-Version als Auftrag nehmen; die Prompt-Texte in `design/prompts/` bleiben für ihre Inhalte verbindlich.
Am Ende jedes Prompts bzw. jeder Alpha-Version HANDOVER, CHANGELOG, ROADMAP_ALPHA (Status), Leitlinie (HANDOVER Schritt 4a) und Tests aktualisieren und `tools/compare_versions.py` gegen die letzte Version ausführen.
**Dauerlauf (seit 03.12.2026, Entscheidung D8):** Regeln in `docs/AUTOLAUF.md`. Eine Sitzung, die von der geplanten Aufgabe „Pflanzenwesen Dauerlauf“ gestartet wurde, folgt ihnen genau. Eine Sitzung im Chat prüft vor dem ersten Push die Sperre (`bash tools/autolauf_sperre.sh pruefen`) und pusht nicht, solange ein Lauf arbeitet.
Antworten an den Nutzer auf Deutsch.
