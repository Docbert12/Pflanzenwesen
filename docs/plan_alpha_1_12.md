# Plan Alpha 1.12 – Siedlungen und gemeinsames Bauen (Prompt 9); Hebel; Spinnen und Weben

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.12“, Prompt 9 vollständig (`design/prompts/prompt_09_siedlungen_bauen_handel.txt`),
Prompt 12 §11 (Hebel vorgezogen), Leitlinie (Spinnen und Weben), Entscheidung **D18**.
**Ziel:** Aus wiederholter Nutzung entstehen Orte, Lager und Bauten; Wesen planen gemeinsam, teilen Arbeit, beanspruchen Besitz
und tauschen. Hebel und Schlitten für schwere Lasten, Spinnen und Weben.
**Beginn:** 21.12.2026 im Chat, als Entwurf auf `wip/alpha-1.11`. **Arbeitszweig:** `wip/alpha-1.12`. **Lieferung:** `main` und
`version/alpha-1.12`.

## 1. Bestandsprüfung (Prompt 9 §1)
| Punkt | Befund | Quelle |
|---|---|---|
| Lager | `StoragePlace` mit Fläche, Kapazität (Volumen/Masse), Inhalt, Wahrnehmung; Einlagern durch Tragen | Prompt 6B (`storage_system.gd`) |
| Bauwerke | `Structure` + `StructureSystem` mit einem Bauplan „steinreihe“ (Plätze, Funktion aus Teilen) | Prompt 6B |
| Arbeitsketten | `WorkSystem`: eigene Ketten über Optionen des Entscheiders, keine Projekte, keine Aufgabenteilung | Prompt 6B, 1.4 |
| Verbindungen | `ConstructionSystem` (lashing), `ConnectionDefinition` | Prompt 6 |
| Vorrat für Nahrung | `FoodStoreSystem` (Vorratsplatz, Verderb) | 1.5.1 |
| Lasttiere | `PackAnimal` (Geschirr, Laden, Abladen) | 1.11 |
| Soziales | Beziehungen mit Vertrauen (`RelationshipStore`), Hörensagen | Prompt 4–5 |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| S1 | **Baupläne mit Rollen und Verbindungen** (`data/config/settlement.json`): Lagerplatz (4 Marker), Lagergestell (2 Pfosten, 2 Riegel, Ablage, 4 Verbindungen), Unterstand (4 hohe Pfosten, 2 Balken, 2 Dachmatten, 4 Verbindungen), Zaun (6 Pfosten, 4 Riegel, 8 Verbindungen, eine Öffnung) – im Code unterstützte Konstruktionsmöglichkeiten | Prompt 9 §6, §8 |
| S2 | `StructureSystem` bleibt die einzige Stelle, die Teile verbaut; für die neuen Baupläne delegiert es an `BuildingSystem` (Abstützung, Höhe, Status, Funktion) | eine Quelle der Wahrheit |
| S3 | **Abstützung:** Riegel/Balken nur auf gesetzten Pfosten; Ablage/Dach nur auf gebundenen Riegeln/Balken | §6 „tragfähige Platzierung“ |
| S4 | **Verbindung** = Schnur mit Reißkraft ≥ 80 N (wird Teil des Bauwerks); Überlast auf dem Gestell reißt die schwächste – Last fällt, Status „beschädigt“, Reparatur mit neuer Schnur | §10, §19.7 |
| S5 | **Funktionen nur aus dem Gebauten:** Lagerplatz → Lager; Gestell → Ablagefläche, Höhe, Tragkraft; Unterstand → überdachte Fläche, Schatten, **Regen löscht kein Feuer darunter** (Regen und Löschen sind simuliert); Zaun → gesperrte Spalten zwischen gebundenen Pfosten (Wegsuche, Wesen und Tiere), Öffnung frei | §7 |
| S6 | **Projekte** (`ProjectSystem`, Modul `settlement.community`): Vorschlag legt Baustelle an; Wissen nur durch Wahrnehmung (`known_by`); Aufgaben aus dem Bauzustand (setzen/binden/reparieren), freiwillig angenommen, mit Teil-Reservierung und Ablaufzeit (240 s ohne Fortschritt); Pause nach 600 s ohne Fortschritt mit Grund und gemeldetem Bedarf; Tod/Aufgabe gibt frei, Fortschritt bleibt | §9–10 |
| S7 | **Optionen im Entscheider** (`ProjectBehavior`): Lagerplatz vorschlagen (eigener Anlass), mithelfen (Bedarf, Vertrauen zum Initiator, Entfernung, Hilfsbereitschaft), eigene Aufgabe fortsetzen; kritischer Hunger geht vor | §9 „kein globaler Verteiler“, §19.14 |
| S8 | **Übung** (`Practice`): Zeitfaktor max(0,65; 1 − 0,06 × log₂(1 + n)); Tätigkeitsschwerpunkt nur Anzeige | §11 |
| S9 | **Besitzansprüche** (`OwnershipClaims`): Grund aus dem Weltzustand (hergestellt, gesammelt, getauscht, Projekt), hörbar in 8 m, Anerkennung bei Vertrauen ≥ 0; kein Schutz – wer einen bekannten Anspruch übergeht, löst einen hörbaren Widerspruch aus (Vertrauen sinkt etwas) | §12 |
| S10 | **Tausch** (`TradeSystem`): Gegenstand gegen Gegenstand, subjektive Bewertung (Hunger × Energie, Werkzeugfunktion), Übergabe in 1,5 m in einem Schritt (Träger + Ansprüche), sonst abgebrochen ohne Änderung | §13 |
| S11 | **Hebel** (`HeavyWork.lever_lift`): F = m g a/b; Schub 6 N/kg Körper (Annahme); Biegemoment ≤ σ π d³/32 (σ 40 MPa, Annahme); 0,2 m je Hub | Roadmap, Prompt 12 §11 |
| S12 | **Schlitten** (`HeavyWork.drag`): Verbund aus ≥ 2 Kufen; μ Boden 0,6, Kufe 0,35, Schnee 0,06 (Annahmen); Zug 6 N/kg | Roadmap |
| S13 | **Spinnen/Weben** (`TextileSystem`): Spindel = Stab ≤ 0,45 m + Wirtel 10–150 g mit Loch; Garn = Schnur mit Güte × 1,3; Webrahmen = 4 gebundene Stäbe; Textil: Fläche = Garnlänge ÷ (2 × 400/m), Reißkraft je Meter = 400 × Garn | Roadmap |
| S14 | **Lasttiere in Projekten:** Laden, Folgen und Abladen gibt es (1.11); eine eigene Transportaufgabe mit Tier im Projekt ist **noch nicht** verdrahtet – Transport im Projekt durch Wesen | §15 (ehrlich gekennzeichnet) |
| S15 | Format 6 bleibt; neuer optionaler Abschnitt `settlement.community`; neue Felder der Bauwerke nur, wenn belegt; Zaun-Spalten werden nach dem Laden neu gesetzt | §18 |

## 3. Aufgabenliste (Prompt 9 §19)
| Nr | Prüfung | Nachweis | Status |
|---|---|---|---|
| 1 | Lagerkapazität und reale Transporte | `test_settlement` _t01 | Entwurf |
| 2 | Zwei Wesen, derselbe Bestand | _t02 | Entwurf |
| 3 | Projekt mit mehreren Freiwilligen | _t03 | Entwurf |
| 4/5 | Abbruch einer Transportaufgabe, Tod eines Beteiligten | _t04 | Entwurf |
| 6 | Fehlendes Material pausiert | _t05 | Entwurf |
| 7 | Unzureichende Verbindung, Überlast, Reparatur | _t06 | Entwurf |
| 8 | Nur implementierte Funktionen (Dach, Regen, Zaun) | _t07 | Entwurf |
| 9 | Anspruch unbekannt ohne Wahrnehmung; Widerspruch | _t08 | Entwurf |
| 10–12 | Tausch abgelehnt / erfolgreich / Abbruch der Übergabe | _t09 | Entwurf |
| 13 | Speichern/Laden während Bau und Handel | _t10 | Entwurf |
| 14 | Nahrungssuche neben Projekten | _t11 | Entwurf |
| – | Hebelgesetz, Schlitten, Spinnen, Weben, Textil, Übung, „Lichtung“ | _t12–_t15 | Entwurf |
| B | Beobachtungslauf: freiwillige Kooperation, Aufgabe bei Mangel, hängende Aufgaben, Grundbedürfnisse | offen | offen |

## 4. Abweichungen und offene Punkte
- S14 (Tiertransport im Projekt) offen; Ollama-Gesprächsinhalte (§14) noch nicht um Projekt/Tausch erweitert – die Vorgänge laufen
  über geprüfte Handlungen, das Modell darf noch nichts davon vorschlagen.
- Leitlinie +142 (geplant +151).
- Projektansicht und Tauschansicht sind in einem Fenster (Siedlung, Taste O) zusammengefasst.
