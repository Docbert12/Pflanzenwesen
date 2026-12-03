# Protokoll Dauerlauf

Eine Zeile je arbeitendem Lauf (Regeln: `docs/AUTOLAUF.md` Abschnitt 7). Läufe, die wegen der Sperre oder des Stoppschalters sofort enden, schreiben nichts. Zeiten: Europe/Paris.

| Beginn | Lauf-ID | Version | AP | Ergebnis | Tests | Commit | Nächster Schritt |
|---|---|---|---|---|---|---|---|
| 03.12.2026 20:35 | Chat (Einrichtung) | 1.2 | Vorbereitung | erledigt: Dauerlauf eingerichtet, Sperre getestet, Plan 1.2 angelegt, Doku nachgezogen | Ausgangsbasis Alpha 1.1: 4.7.2 564/564 (459,5 s), 4.5 564/564 (454,0 s), Szenen 8/8, Python 39/39 | siehe Commit „Dauerlauf eingerichtet …“ | AP0 Ausgangsbasis |
| 03.12.2026 21:00 | lauf-20261203T1959Z-1469 (Chat) | 1.2 | AP0 | erledigt: Prüflinge Format 6 aus Alpha 1.1, Ladeprüfung `TestWorldLarge._t01` (14 Prüfungen), Prüfsummen „Lichtung“ identisch mit 1.1, Vermessung, Bestandsprüfung am Code; Beschriftung Werkstatt/Werkzeugkette in 1.1-Dokumenten berichtigt | 4.7.2: 578/578 (475,5 s) | siehe Commit „AP0 – Ergebnis“ | AP1 Chunk-Speicher |
| 03.12.2026 22:02 | lauf-20261203T2102Z-13059 | 1.2 | AP1 | erledigt: Speicher-Chunks 16³ in `VoxelData` (homogen/dicht, kompakte Form Lauflängen), Messung 8³/16³/32³ (`tools/measure_chunk_store.gd`, E5), 19 neue Prüfungen; Prüfsummen „Lichtung“ spiel/werkstatt/kette identisch mit AP0; Vermessung unverändert | 4.7.2: 597/597 (458,0 s) | siehe Commit „AP1 – Ergebnis“ | AP2 Generator `landschaft_v1` |
| 03.12.2026 23:05 | lauf-20261203T2205Z-13964 | 1.2 | AP2 | erledigt: Generator `landschaft_v1` (Höhenzüge, Täler, Seen, Bäche, fünf Excel-Biome, Startvegetation je Chunk, Startgebiet), reihenfolgeunabhängig (A8-Teil), Generatorversion im Spielstand und beim Laden geprüft; 23 neue Prüfungen; Prüfsummen „Lichtung“ identisch mit AP0 | 4.7.2: 620/620 (456,2 s) | siehe Commit „AP2 – Ergebnis“ | AP3 Streaming |
