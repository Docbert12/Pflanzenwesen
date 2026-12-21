# Siedlungen und Projekte (Alpha 1.12)

Plan: `docs/plan_alpha_1_12.md`. Werte: `data/config/settlement.json`. Prüfungen: `tests/test_settlement.gd`.

Eine **Siedlung** ist ein Ort mit Aktivitäten und beteiligten Wesen. Die Siedlungsübersicht (Taste O) bündelt Lager, Bauwerke,
Feuer und Felder im Umkreis von 12 m zu Bereichen – das ist Spielerwissen; die Wesen bekommen dadurch nichts dazu.

**Projekte:** Ein Wesen schlägt ein Bauwerk vor (`propose_project`): eine Baustelle nach Bauplan entsteht und das Ereignis ist in
15 m wahrnehmbar. Wer es wahrnimmt, kennt das Projekt. Aufgaben entstehen aus dem Bauzustand: „setzen“ (freier Platz mit erfüllter
Abstützung), „binden“ (zwei gesetzte Teile ohne Verbindung), „reparieren“ (gerissene Verbindung). Ein Wesen nimmt freiwillig eine
Aufgabe an (`accept_project_task`; Entscheider-Option „mithelfen“ nach Bedarf, Vertrauen zum Initiator, Entfernung,
Hilfsbereitschaft). Es sucht ein passendes Teil in Sicht, reserviert es, holt es (`collect_for_project`), trägt es und setzt es
(`place_building_part`) bzw. holt eine Schnur und bindet (`connect_building_parts`). Ohne Fortschritt läuft eine Aufgabe nach 240 s
ab; fehlt Material, meldet das Wesen den Bedarf und nach 600 s ohne Fortschritt pausiert das Projekt mit Grund. Stirbt ein
Beteiligter, werden seine Aufgaben frei; der Baufortschritt bleibt.

**Eigener Anlass:** satt, nahe dem Lebensbaum kein Lager, mindestens vier passende Steine in Sicht → Vorschlag „Lagerplatz“
(Abklingzeit 30 Spielminuten).

**Übung:** jede gesetzte Verbindung oder jedes Teil zählt; Bauzeit × max(0,65; 1 − 0,06 × log₂(1 + n)). Der häufigste Bereich
ab 5 Wiederholungen ist der angezeigte Schwerpunkt – keine Klasse, kein Verbot anderer Tätigkeiten.

**Nicht umgesetzt:** Transportaufgaben mit Lasttieren im Projekt (Lasttiere selbst gibt es seit 1.11); Projektgespräche über das
Sprachmodell.
