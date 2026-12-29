# Plan Alpha 1.8 – Steinwerkzeuge, Schneiden, Fasern und Werfen; Erfindungs-Chronik

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.8“ (Muss 1–9, Abnahme), Abschnitt 9.2 (Problemlöse-Schleife),
9.4 (Chronik, Ideenkatalog), Prompt 6 (Versuche, Werkzeuge, Wissen) und 6B (Arbeitsketten), Entscheidungen **D1, D4, D16, D20**.
**Ziel:** Der nächste eigene Entwicklungsschritt der Wesen – gezielt geschlagene Steinwerkzeuge, Materialabtrag, Schnur und
Geflechte, Werfen, Farbe und Klang, dazu die Problemlöse-Schleife, die Erfindungs-Chronik, der Ideenkatalog und die Leiter.
**Beginn:** 20.12.2026 im Chat (D11, D20), als Entwurf auf `wip/alpha-1.7` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.8`.
**Lieferung:** `main` und `version/alpha-1.8`.

**Nicht in 1.8** (Roadmap): Fleisch und Haut schneiden (1.9), Nähen und Kleidung (1.9), Bogen (1.9), Spinnen und Weben (1.12),
Töpferscheibe (1.13), Fahrstuhl (1.18), Bedeutung von Zeichen (keine vorgegeben).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.7** (Vererbung, Mutationen) auf 1.6 und 1.5.1.

| Punkt | Befund | Quelle |
|---|---|---|
| Bruch | `FractureSystem` zerlegt Stücke bei Überlast in Bruchstücke; kein Schlagpunkt, kein Schlagwinkel, kein Gefüge | `scripts/technology/fracture_system.gd` |
| Werkstoffe | Stein (Granit), Holz, Ton, Sand, Kupfer; Feuerstein nur als Fundname der Geologie (Modellmaterial Stein) | `data/materials/`, `geology.json` |
| Werkzeuge | Verbund Stiel + Kopf mit Faserbindung (Prompt 6B), Schlagmodell mit Schwungenergie | `construction_system.gd`, `tool_use_system.gd` |
| Versuche | `ExperimentSystem` plant Schritte aus vorhandenen Handlungen; Wissen gehört < zugesehen < versucht < erfolgreich | `experiment_system.gd`, `procedural_knowledge.gd` |
| Schüttgut | Hände tragen Schüttgut (1.4); Behälter aus Geflecht für 1.8 vorgesehen | `take_bulk_action.gd` |
| Wegsuche | eine Oberfläche je Spalte, Stufen ≤ 1 Block; Grabtiefe 3 Blöcke (D16, 1.4) | `navigation_service.gd` |
| Leitlinie | Erfindungen mit Status; A = im Spiel ohne Vorbehalt möglich | `tools/build_leitlinie.py`, `tools/leitlinie/vokabular.py` |

## 2. Entscheidungen (mit Grund)

| Nr | Entscheidung | Grund |
|---|---|---|
| S1 | **Feuerstein als eigenes Material** (`data/materials/flint.json`, `fracture_mode: conchoidal`); Dichte, Wärmewerte und Zähigkeit als Annahmen (`unverified: true`). Die Geologie-Funde „Feuerstein“ nutzen es | Muss 1 „muscheliger Bruch“; keine erfundenen Quellen |
| S2 | **Abschlag-Modell** (`KnappingSystem`): Kanten des Kerns mit Winkel; ≥ 90° löst sich nichts, < 45° zerbröselt die Kante, zu wenig Energie nichts, zu viel zerspringt der Kern; Masse aus Energie × Wirkungsgrad(Winkel) × Tiefe; Maße und Kantenwinkel aus der Masse | Muss 1; Spielmodell, Werte in `technology.json → knapping` |
| S3 | **Funktion nur aus Geometrie** (`LithicForm`): schneiden (lange dünne Kante), schaben (retuschierte steile Kante), hacken (lange kräftige Kante, Masse), stechen/bohren (Spitze ≤ 60°); Schnur binden, Korb Behälter, Matte abdecken, Netz fangen. Ein Name erzeugt nichts | Muss 1, Abnahme „Chronik erkennt nur echte Ergebnisse“ |
| S4 | **Materialabtrag nach Archard** (`AbrasionSystem`): V = c·F·s·Schärfe·f(Härteverhältnis) ÷ Härte; f = 0 unter r0 → Schneiden braucht Härteunterschied; Wasser beschleunigt das Schleifen; das Werkzeug wird stumpfer | Muss 2, Abnahme |
| S5 | **Fasern aus Pflanzen mit „fiber“** (ecology.json, P011, W001) – im Ökosystem als Abfuhr gebucht (`fiber_dm`, Bilanzen bleiben geschlossen); **Schnur:** Reißkraft aus Querschnitt × Festigkeit × Packung × Drall; **Geflechte:** Korb (Hohlraum je kg), Matte, Netz | Muss 3; keine Nahrung oder Masse ohne Quelle |
| S6 | **Korb = Schüttgutbehälter:** mit gehaltenem Korb landet aufgenommenes Schüttgut im Korb (`container_id`), Ausschütten leert ihn; der Korb folgt beim Loslassen | Muss 3 „verbindet 1.4“ |
| S7 | **Werfen** aus dem Schwung des Schlagmodells (Anteil 0,8), Wurfparabel ohne Luftwiderstand, Treffertest, Wucht; Zielfehler sinkt mit der Übung; Speer = Teil mit Spitze (auch geschäftet im Verbund) → Schaden × Speerfaktor | Muss 4 |
| S8 | **Farbe und Klang** (`ExpressionSystem`): Ocker schleifen → Farbpulver, auftragen auf Gegenstand oder Körper; Trommeln mit Hörweite aus Schlagenergie und Resonanz; Klang wird **ohne Sichtlinie** wahrgenommen; keine Bedeutung vorgegeben | Muss 5 |
| S9 | **Problemlöse-Schleife** (`ProblemSolver`) als Planquelle des `ExperimentSystem`: Bedarfe mit Halbwertszeit aus echten Anlässen (Fischen gelingt selten → Spitze; viele Gänge zum Vorrat → Behälter; zerbrochenen Feuerstein gesehen → Schneide); Ideen aus eigenem Wissen, Beobachtung, Hörensagen, Analogie, Modellvorschlag, Neugier; Nutzen = Gewicht · Bedarf · (0,4 + 0,6 · Sicherheit) – **kein zweiter Entscheider** | Muss 6, Abschnitt 9.2 |
| S10 | **Erfindungs-Chronik** (`InventionChronicle`, Taste J): Erkenner prüfen **Ergebnisse** (Funktionen, Retusche, Form); Eintrag mit Wesen, Zeit und Herkunft (selbst entdeckt / gelernt / Modellvorschlag); Unbekanntes als „eigene Erfindung“ mit Ablauf, vom Spieler benennbar; im Spielstand (`technology` → `chronicle`) | Muss 7, D4 |
| S11 | **Ideenkatalog:** `tools/build_leitlinie.py --json` → `data/generated/leitlinie/erfindungen.json` (2.680 Erfindungen, davon im Spiel möglich gekennzeichnet); `IdeaCatalog` gibt dem Modell nur mögliche Erfindungen zum offenen Bedarf als **Hinweis**; Ausführung nur über geprüfte Handlungen | Muss 8, D4 |
| S12 | **Leiter** (`LadderSystem`): zwei Holme + ≥ 3 Sprossen + Bindung als Verbund (Methode `ladder_binding`); aufgestellt verbindet sie zwei benachbarte Spalten (`NavigationService.links`) mit Kletterkosten je Block; Wesen klettern langsam (`ladder_climb_m_s`); schwache Bindung reißt unter dem Gewicht; im Spielstand (`technology` → `ladders`), nach dem Laden wiederhergestellt | Muss 9, D16 |
| S13 | **Mehrstöckige Wegsuche (Tunnel begehbar) zurückgestellt nach Alpha 1.15 (Bergbau, Stollen)** – siehe Abschnitt 5 | Umfang: 31 Dateien hängen an „eine Oberfläche je Spalte“; Gleichheitsnachweis „Lichtung“ |
| S14 | **Keine Spielstand-Formatänderung:** neue Daten sind optionale Felder (`lithic` an Stücken nur wenn belegt, `chronicle`/`ladders` im Abschnitt `technology` nur wenn nicht leer, Bedarfe/Übung in `tech` der Wesen) | Format 6 bleibt; Prüflinge der Vorversion laden ohne Migration |
| S15 | **„Lichtung“ bitgleich:** neue Systeme greifen nur, wenn ihre Gegenstände oder Anlässe vorkommen | Gleichheitsnachweis |

## 3. Aufgabenliste mit Nachweis

| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| K1 | Feuerstein als Material, Funde aus dem Kalkstein | `test_stone_tools` K1 | **erledigt** |
| K2 | Schlagwinkel, Kraft, Schlagpunkt, Gefüge wirken | K2 (4 Prüfungen) | **erledigt** |
| K3 | Abschlag mit Masse, Maßen, Kanten; Kernstein mit Narben; Abbau eines Kerns endet | K3 (4) | **erledigt** |
| K4 | Retusche ändert die Kante, Absplisse gesammelt | K4 (4) | **erledigt** |
| K5 | Funktion aus Geometrie, Name zählt nicht | K5 (5) | **erledigt** |
| K6 | Speichern/Laden der Steinbearbeitung und des Wissens | K6 (2) | **erledigt** |
| K7 | Handlung `knap` über den ActionExecutor | K7 (2) | **erledigt** |
| A1–A4 | Schneiden, Schaben, Bohren, Schleifen; Härteunterschied; Wasser; Werkzeug stumpft | A1–A4 | **erledigt** |
| F1–F4 | Fasern gebucht; Schnur mit Reißkraft (hält 90 %, reißt bei 110 %); Korb trägt Schüttgut; Matte, Netz | F1–F4 | **erledigt** |
| W1–W5 | Abwurf aus dem Schwung; Treffer nach Physik; Reichweite; Übung; Speer (angespitzt und geschäftet) | W1–W5 | **erledigt** |
| E1–E3 | Ocker → Farbpulver; Farbe auftragen; Trommeln hörbar ohne Sichtlinie | E1–E3 | **erledigt** |
| P1–P6 | Bedarf, Hindernis, Versuch, Nutzen, Weitergabe, eine Option im DecisionSystem | P1–P6 | **erledigt** |
| C1–C7 | Chronik an Ergebnissen, Name allein nichts, Faustkeil, Herkunft, eigene Erfindung, Speichern, Ideenkatalog (SIMULIERT mit Mock-Modell) | C1–C7 | **erledigt** |
| L1–L4 | Leiter binden (Geometrie), senkrechter Weg, Klettern, Abbau, Bindung reißt, Speichern/Laden | L1–L4 | **erledigt** |
| D22 | Zusatz aus D22 (1.7): Feuerstein als Einbaumaterial; Körperbemalung sichtbar, gespeichert, fällt anderen auf; Wurftreffer sind mechanischer Schaden (Einlage fängt ab) | `test_stone_tools` E2 „Bemalung“ | erledigt |
| B1 | Beobachtungslauf: eigenständige Entdeckungen als Messwert | `tools/oekologie_jahr.gd`, Spalten `erfindungen`, `eigene_erfindungen`, `verfahren`; `docs/test_reports/alpha18_zwei_jahre.csv`; Ergebnis in `docs/test_results.md` | **erledigt** (23.12.2026) |
| Q1 | Prüflinge 1.7 laden ohne Migration | `tests/test_save_fixtures.gd` (vier Prüflinge aus 1.7) | **erledigt** |

## 4. Arbeitspakete

| AP | Inhalt | Status |
|---|---|---|
| AP1 | Feuerstein, Abschlagen, Retusche, Funktion aus Geometrie | **erledigt** |
| AP2 | Materialabtrag, Handlungen `knap` und `abrade` | **erledigt** |
| AP3 | Fasern, Schnur, Korb/Matte/Netz, Korb als Behälter, Handlung `fiber_work` | **erledigt** |
| AP4 | Werfen, Handlung `throw` | **erledigt** |
| AP5 | Farbe und Klang, Handlungen `paint` und `drum` | **erledigt** |
| AP6 | Problemlöse-Schleife | **erledigt** |
| AP7 | Erfindungs-Chronik, Ideenkatalog, Leitlinie | **erledigt** |
| AP8 | Leiter, senkrechte Wege, Handlungen `build_ladder` und `place_ladder` | **erledigt** |
| AP9 | Beobachtungslauf, Lieferung (Tests 4.7.2 und 4.5, Doku, ZIP, Windows) | **erledigt** (23.12.2026) |

## 5. Abweichungen vom Roadmap-Text (mit Grund)

1. **Tunnel noch nicht begehbar (Muss 9, zweiter Teil).** Die Leiter bekommt senkrechte Wege als **Verbindungen zwischen zwei
   Spalten** (hinauf und hinab, Kosten je Block). Eine Wegsuche mit mehreren Standhöhen je Spalte ist ein Umbau des Kerns:
   Wegpunkte werden dreidimensional, die Cluster-Hierarchie, die Fortbewegung, das Ankommen, die Wahrnehmung und 31 weitere
   Dateien nutzen „Bodenhöhe der Spalte“. Er wird mit dem **Bergbau in Alpha 1.15** gebaut, wo Stollen der Zweck sind
   (in der Roadmap dort eingetragen). Bis dahin gilt E13 aus Plan 1.4 weiter: Tunnel sind für keinen Körper begehbar;
   Schächte und Gruben erreichen Wesen über Treppen (1.4) und Leitern (1.8).
2. **Strickleiter** (in der Roadmap „leichte Variante“) nicht gebaut – die Leiter aus Holmen und Sprossen erfüllt D16;
   eine Strickleiter braucht Hängen an einer Kante (Befestigungspunkt), das es noch nicht gibt.
3. **Leitlinie +87 statt +92:** die Statusänderungen in `tools/leitlinie/vokabular.py` (abschlagen, schneiden, bohren,
   schleifen, schnur, flechten, werfen, klang, farbe → A; Seil-Material A; Behälter A) machen 87 Erfindungen möglich.
   Die übrigen fünf hängen an Leder, Sehnen und Knochen (1.9).
4. **Gefundener Fehler:** Einträge im Wissen der Wesen außerhalb der Grundfelder (Bedarfe, Wurfübung, Vorratsgänge, aber auch
   die älteren `model_asked_*`) wurden gespeichert, beim Laden aber verworfen. Behoben in `ProceduralKnowledge.from_save`
   (Prüfung K6).

## 6. Offene Punkte
- O1: Mehrstöckige Wegsuche → 1.15.
- O2: Wurf ohne Luftwiderstand – für Speere und Steine auf kurze Entfernung ausreichend; mit Bogen (1.9) prüfen.
- O3: Werte der Steinbearbeitung sind Spielwerte (Annahmen), nicht gemessen; Feuerstein-Werkstoffwerte ohne Quelle (`unverified`).
- O4: Beobachtungslauf erledigt; winzige Portionen im Vorrat → Alpha 1.9 (Plan T27).
- O5: Aufgestellte Leitern, Schnur und die Bewegungen beim Schlagen, Flechten und Malen sind noch nicht richtig zu sehen → Alpha 1.9.
