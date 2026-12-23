# Plan Alpha 1.14 – Gemeinschaften, Regeln, Religion, Konflikte; Fürsorge und einfache Eingriffe

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt „Alpha 1.14“; Prompt 10 (`design/prompts/prompt_10_gemeinschaften_religion_konflikte.txt`,
verbindlich für die Inhalte), Fürsorge (Leitlinie „Heilen, Hygiene“), Entscheidung **D19** (einfache Eingriffe nach 1.14), D20
(alle Updates bis 1.20), D21 (Start mit 3 Wesen, Wachstum bis 50 – gilt für Beobachtungsläufe ab 1.6).
**Beginn:** 21.12.2026 im Chat auf `wip/alpha-1.13`. **Arbeitszweig:** `wip/alpha-1.14`. **Lieferung:** `main` und `version/alpha-1.14`
(erst nach der Lieferung von 1.5.1 … 1.13 in Reihenfolge).

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Beziehungen | `RelationshipStore` je Wesen (Vertrauen, Vertrautheit, sichtbare Merkmale) | Prompt 5 |
| Gespräche, Gerüchte | `CommunicationSystem`, `ClaimEvaluator` (Herkunft, Status ungeprüft/bestätigt/fehler/widersprochen/veraltet) | Prompt 5, 1.3 |
| Wahrnehmung | `Perception.broadcast` → `seen_by`; Gemeinschaftsmodul 1.12 bekommt wahrgenommene Ereignisse | 1.12 |
| Projekte | `ProjectSystem` (Vorschlag, Teilaufgaben, annehmen/ablehnen, Ablauf) | 1.12 |
| Ansprüche | `ClaimSystem` (Widerspruch = Ereignis `claim_disputed`) | 1.12 |
| Lager | Gemeinschaftsvorrat (1.5.1/1.12) | 1.5.1 |
| Zaun | `BuildingSystem` Zaun sperrt Spalten der Wegsuche (`nav.blocked`) | 1.12 |
| Schlag | `ToolUseSystem.swing` (Schwungenergie), Schaden × `damage_per_j` | 1.8, 1.9 |
| Gesundheit | `Health` je Teil, **keine Regeneration** bisher | Prompt 7 |
| Lebensbaum | Gründung mit 50 Opfern (`TreeFounding.register` nur über gültigen Vorgang) | 1.6 |
| Werkzeugfunktionen | `LithicForm`: schneiden, stechen, bohren, nähen (Nadel mit Öhr) | 1.8, 1.9 |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| S1 | Ein Modul **`society`** (optionaler Speicherabschnitt, `ctx.society`) mit getrennten Systemen je Zustand: Gemeinschaften, Regeln, Ruf, Führung, Religion, Rituale, Weitergabe, Ehrlichkeit, Konflikte, Gefangenschaft, Zwang, Fürsorge | eine Quelle der Wahrheit je Zustand |
| S2 | Läuft auf jeder Karte, tut aber nichts ohne Vorgang; einzig außergewöhnliche Ereignisse (Eingriffe, Blitzfeuer) werden immer gedeutet. Verhalten nur mit Ökokreislauf oder laufendem Vorgang (eine Deutung allein schaltet nichts ein) | Lichtung-Gleichheit |
| S3 | **Mitgliedschaft nur durch Vorgang** (gründen, einladen + eigene Bewertung, verlassen, Ausschluss nur über Streit/Abstimmung); kein Wesen gehört automatisch dazu | §4 |
| S4 | **Regeln** sind soziale Erwartungen: bekannt nur durch Vorschlag in Hörweite, Gespräch (Kette der Erzähler, Sicherheit × Vertrauen) oder Beobachtung; Missverstehen fest aus IDs (15 %); Verstoß nur erkannt, wenn ein Kundiger mit richtigem Verständnis die Handlung wahrnimmt; Regeltypen nahrung_teilen, vorrat_schonen, anspruch_achten, projekt_helfen, ort_achten | §6, Abnahme 2, 3 |
| S5 | **Ruf** nur aus eigenen Beobachtungen (Verstöße −0,4, Einhaltung +0,1 je Fall); **Vorurteil** = Haltung zu einer sichtbaren Merkmalsgruppe (Farbton, Größe, Blattform), wächst mit schlechten und schwindet mit guten persönlichen Erfahrungen | §10, Abnahme 8 |
| S6 | **Führung** = Anerkennung (jedes Mitglied wählt selbst), Vorschläge der Führung werden von jedem Mitglied mit eigenen Bedürfnissen beantwortet (zustimmen/verhandeln/ausweichen/verweigern); keine Befehlsgewalt | §7, Abnahme 4 |
| S7 | **Deutung** je Beobachter: eigene Handlung kurz vorher, Nähe zum Baum, Ort (neugierig) oder Zufall; Weitergabe übernimmt mit Sicherheit nach Vertrauen oder wird bezweifelt; Gehörtes ist keine neue Quelle | §8, Abnahme 5 |
| S8 | **Rituale** aus Schritten (versammeln, ablegen, Geste, Zeichen) mit realen Folgen; „ablegen“ gibt die getragene Portion tatsächlich ab (Opfergabe gemerkt); Opfergaben zählen nie als Gründungsopfer | §9, Abnahme 6, 7 |
| S9 | **Ehrlichkeit:** Täuschung nur, wer selbst eine Quelle kennt und hungrig ist und dem Zuhörer wenig traut; dieselbe Form wie eine ehrliche Aussage; Zuhörende erkennen keine Absicht (Irrtum = Täuschung = „fehler“), Täuschung nur als Weltfakt (Diagnose) | §11, Abnahme 9 |
| S10 | **Konflikt** in Schritten widersprechen, verhandeln, Abstand, Hilfe suchen, zurückfordern, vermitteln, drohen, angreifen, fliehen, aufgeben; jeder Schritt neu bewertet (Verletzung, Hunger, Kräfteverhältnis, Vertrauen, Persönlichkeit); höchstens 12 Schritte; zweimal verhandeln = vereinbart | §12, Abnahme 10 |
| S11 | **Angriff:** Ziel lebt, Reichweite 1,2 m, Greifhand; Energie aus dem Schlagmodell (Werkzeug) oder schwacher Handschlag (120 W × 2 s × 0,05); Schaden = Energie × 0,004 je J; Angreifer zahlt Arbeitsenergie; Wunde wird erfasst; Tod nur über `die()` | §12, Abnahme 11 |
| S12 | **Gefangenschaft** ohne Statusfeld: Hindernisse sind Gelände (Wand höher als ein Schritt) oder gebauter Zaun; **Tor** = reales Stück (≥ 0,5 kg) in der Öffnung, geschlossen sperrt es die Spalte (wie der Zaun), offen liegt es außen; **Riegel** = Schnur außen, von innen nicht lösbar, reißt bei Druck > Reißkraft × (1 − Abnutzung); Zustand aus der Welt: eingeschlossen (kein Weg) · bewacht · Weg offen · frei. **Fesseln nicht implementiert** | §13, Abnahme 12, 13 |
| S13 | **Zwang** nur auf Basis realer Projektaufgaben; Forderung → das Betroffene entscheidet bei jeder Bewertung selbst (befolgen, verweigern, fliehen, Hilfe suchen); Hunger ≥ 0,7 → eigenes Bedürfnis zuerst; Befolgen = `ProjectSystem.accept` (normaler Weg); behaupteter Besitz eines Wesens ist nur eine Behauptung | §14, Abnahme 14 |
| S14 | **Abspaltung** = neue Gemeinschaft mit Ursprung, Grund und Startort; erzeugt nichts; Wegzug wird geprüft (≥ 6 m) | §15, Abnahme 15 |
| S15 | **Baumgründung:** Vorschlag an die Gemeinschaft (Antworten zustimmen, verweigern, streiten, freiwillig teilnehmen); registriert niemanden – Opfer zählt allein das Lebensbaum-Modul | §16, Abnahme 16 |
| S16 | **Fürsorge:** natürliche Heilung in `Health.heal_part` nur für erfasste Wunden (Angriff, Biss, Eingriff; auf Ökokreislaufkarten stündliche Erfassung). Wartezeit 6 Spielstunden, 0,04 je Spieltag × Faktoren (gereinigt 1,5, abgedeckt 1,3, geschont 1,4, genäht 1,8, hungrig 0,3, Fremdkörper 0,1); über 0,85 Schaden keine Selbstheilung; verlorene Teile wachsen nicht nach (Annahmen, `unverified`) | Fürsorge |
| S17 | **Hygiene** wirkt real: Wasser in 8 m Nähe von Abfall (verdorbene Portionen, tierische Reste) reinigt nicht | Fürsorge |
| S18 | **Einfache Eingriffe (D19):** Splitter entfernen (schneiden, Risiko 0,08), Wunde nähen (nähen + Faden, 0,05), Zahnbohrung (bohren, 0,2), Trepanation (bohren, Kopf, Schaden ≥ 0,4, Risiko 0,45, Druckentlastung erlaubt Heilung über heal_max); Komplikation = Zusatzschaden; Erfahrung senkt das Risiko bis × 0,5; eigener Zufallsstrom `society.care` | D19 |
| S19 | Ollama: keine Anbindung in 1.14 – alle Entscheidungen lokal (die Welt läuft ohne Ollama weiter); Vorschläge für Regeln/Deutungen über Ollama **nicht implementiert** | §17 |
| S21 | **Einfluss (D23 b):** `LeadershipSystem.influence` je Gemeinschaft 0–1; angenommene Bitten und Vorhaben heben, Ablehnung und Zeit senken ihn; geht in Anerkennung und Antworten ein, entscheidet nichts. Mitglieder überdenken ihre Anerkennung alle 120 s (vorher nur im Test aufgerufen) | „eine rhat imemr merh das sagen“; §7 |
| S22 | **Eigene Linie (D23 c):** `IdealSystem` – „nur Wesen mit <Körpermal>“ oder „zurück zum Ursprung“; Wunsch nur aus eigener Ablehnung, Vorschlag nur durch anerkannte Führung ab Einfluss 0,3 und 5 Mitgliedern, eigene Stellungnahme jedes Mitglieds, gilt mit ≥ 3 Anhängern und Mehrheit | §7, §10; keine eingebaute Bewertung |
| S23 | **Opferung (D23 d):** `SacrificeSystem` – Forderung, eigene Entscheidung (mitmachen, beistehen, fernbleiben), Festhalten als Kräftevergleich (gleiche Formel wie `push_gate`), Führen mit Last, 20 s am Baum; Losreißen jederzeit möglich | §12, §13; Prompt 7 §7 „gesonderter, ausdrücklicher Vorgang“ |
| S24 | **Aufnahme eines ganzen Wesens** (`LifeTreeModule.take_body`): Biomasse gebucht, Fremdteile bleiben als Stücke, keine Merkmalsaufnahme, `death.im_baum` = kein Körper mehr in der Welt; zählt für ein offenes Gründungsprojekt einmal über `TreeFounding.register` | Prompt 7 §6–7, §12; §16 |
| S25 | **Merkmalsgruppen (D22 d):** Körpermale (Material, Hörner) sind eigene Gruppen der Einstellungen (`ReputationSystem.keys_of`); Haltungen zu Einzelnen färben mit halbem Gewicht ab; Gruppeneinstellung und Verbundenheit (geteiltes Mal × Selbstbild) gehen in den ersten Eindruck ein | §10, kein zweites System |
| S26 | **Selbst ein- und ausbauen (D22 d):** Eingriffe `einbau`, `ausbau` in `CareSystem` mit Werkzeug, Stück, Zustimmung, Wunde, Risiko; Verhalten „nachahmen“ (bewundert das Material an anderen) und „anpassen“ (will zur geltenden Linie gehören) | Roadmap 1.14 |
| S27 | Angriffe sind mechanischer Schaden: eingebaute Teile fangen ab und können zerbrechen | D22 |
| S20 | Format 6 bleibt; neuer optionaler Abschnitt `society` (Lichtung `{"society_on": false}`); Laden: Tore sperren ihre Spalte wieder, keine erneute Sanktion, keine Opferzählung, fehlende Referenzen werden gemeldet (Tor ohne Stück = offen) | §19, Spielstandformat |

## 3. Aufgabenliste
| Nr | Prüfung | Nachweis | Status |
|---|---|---|---|
| 1 | Gruppe ablehnen oder verlassen | `test_society` _t01 (1, 1b) | erledigt (PASS) |
| 2 | Regel Unbekannten nicht bekannt | _t02 (2, 2b) | erledigt |
| 3 | Unbeobachteter Verstoß nicht erkannt | _t03 | erledigt |
| 4 | Führung ohne Entscheidungsgewalt | _t04 | erledigt |
| 5 | Verschiedene Deutungen | _t05 (5, 5b) | erledigt |
| 6 | Rituale verbrauchen Ressourcen | _t06 | erledigt |
| 7 | Opfergaben ≠ Gründungsopfer | _t07 | erledigt |
| 8 | Gute Erfahrungen schwächen Vorurteile | _t08 | erledigt |
| 9 | Falsche Aussage ≠ erkannte Lüge | _t09 | erledigt |
| 10 | Konflikt ohne Gewalt; keine endlose Eskalation | _t10 (10, 10b) | erledigt |
| 11 | Angriff mit Reichweite und Schaden | _t11 (11, 11b) | erledigt |
| 12 | Gefangenschaft braucht reale Einschränkung | _t12 (12, 12b) | erledigt |
| 13 | Offener Fluchtweg; Riegel reißt/hält | _t13 (13, 13b) | erledigt |
| 14 | Zwang hebt Bedürfnisse nicht auf | _t14 (14, 14b) | erledigt |
| 15 | Abspaltung ohne kostenlose Ressourcen | _t15 | erledigt |
| 16 | Baumgründung behält Prüfungen | _t16 | erledigt |
| 17 | Speichern/Laden; ungültige Referenz | _t17 (17, 17b) | erledigt |
| 18 | Lichtung; bisherige Funktionen | _t18 (18, 18b) + Gesamtlauf | Modultest erledigt; Gesamtlauf bei Lieferung |
| F1 | Natürliche Heilung, Reinigen, Hygiene, schwere Schäden | _t19 (19, 19b, 19c) | erledigt |
| F2 | Eingriffe mit Werkzeug und Risiko | _t20 (20, 20b, 20c) | erledigt |
| U | Gemeinschaftsfenster (Taste U) getrennt | _t21 | erledigt |
| M1–M3 | Einfluss; Wunsch nur aus eigener Ablehnung; Vorschlag, Stellungnahme, Mehrheit, Freunde, Mindestgröße | `test_power` _m01–_m03 (11) | erledigt |
| M4 | Anhänger bringen Kupfer zum Baum, Nachwuchs trägt es | _m04 (2) | erledigt |
| M5 | Opferung vollständig ausgeführt, Bilanz, Zähler | _m05 (5) | erledigt |
| M6 | Beistand, Losreißen, Hunger, Zeugen | _m06 (4) | erledigt |
| M7 | Zurück zum Ursprung bis zum letzten Tiermerkmal | _m07 (2) | erledigt |
| M8, M9 | Abspaltung; Speichern mitten im Ablauf | _m08, _m09 | erledigt |
| M10 | „Lichtung“ unverändert; Gemeinschaft allein führt zu nichts | _m10 (2) | erledigt |
| M11, M12 | Einbau und Ausbau durch Wesen; anpassen, nachahmen | _m11 (3), _m12 (3) | erledigt |
| L | Lichtung-Prüfsummen | `tools/state_hash.gd` | gleich (siehe Abschnitt 5) |
| B | Beobachtungslauf Seenland (10 Wesen, 3 Tage) | `tools/gesellschaft_beobachtung.gd` | siehe Abschnitt 5 |

## 4. Abweichungen und offene Punkte
- **Fesseln** nicht implementiert (Prompt 10 §13 erlaubt die Kennzeichnung).
- **Ollama** für Regeln, Deutungen, Verhandlungen nicht angebunden (S19).
- Autonomes Verhalten: Einladung beantworten, Konfliktschritte, Flucht, gegen Tor drücken, Zwang entscheiden, Wunden auswaschen,
  Gemeinschaft gründen und einladen. **Nur kontrolliert getestet** (keine eigene Verhaltensoption): Regeln vorschlagen und
  erzählen, Rituale festlegen und ausführen, Deutungen erzählen, Tore bauen/verriegeln, Gefangennahme, Forderungen stellen,
  Abspaltung, Abdecken, Eingriffe, Täuschung. Handlungen dafür existieren (`SocietyAction`), Verhaltensoptionen kommen bei
  Bedarf später.
- Schienen (Knochenbruch) fehlt – kein Bruchmodell.
- Modul-Testliste (`tests/test_modules.gd`, SHIPPED_DEFINITIONS) wird bei der Lieferung um `society` ergänzt.

## 5. Nachweise
- `tests/test_society.gd`: **37 von 37** (Einzellauf, Godot 4.7.2, 22.12.2026).
- Lichtung-Prüfsummen nach dem Bau: spiel 8a47aa1594d43d4b77048e00, werkstatt dfcaaad48d16ffd95d1ff9b5, kette 590346b6a35bfeae34110cce – **gleich**.
- Beobachtungslauf: siehe CHANGELOG (Ausgabe `tools/gesellschaft_beobachtung.gd`).
- Gesamtlauf 4.7.2/4.5, Szenentest, Python-Tests, compare_versions: **bei der Lieferung** (nicht verifiziert).
