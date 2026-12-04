# Dauerlauf – automatische Weiterentwicklung von Pflanzenwesen

**Gilt seit 03.12.2026 (Entscheidung D8 des Nutzers, Wortlaut in `docs/ROADMAP_ALPHA.md` Abschnitt 1).**
Dieses Dokument regelt, **wie** Pflanzenwesen ohne Chat weiterentwickelt wird. **Was** gebaut wird und die festen Regeln stehen weiter in `docs/HANDOVER.md`, `docs/ROADMAP_ALPHA.md` und den Prompt-Texten in `design/prompts/`. Bei einem Widerspruch gelten diese; der Ablauf hier passt sich an.

## 1. Prinzip
- Eine **geplante Aufgabe** („Pflanzenwesen Dauerlauf“) startet **stündlich** eine frische Sitzung, einen **Lauf**. Kein Lauf kennt den Chat. Das Gedächtnis sind HANDOVER, Roadmap, der Plan der laufenden Version (`docs/plan_alpha_1_N.md`), dieses Dokument, das Protokoll (`docs/autolauf_protokoll.md`) und die Fragen (`docs/autolauf_fragen.md`).
- **Es arbeitet immer nur ein Lauf** (Sperre, Abschnitt 3). Findet ein Lauf die Sperre belegt, endet er sofort ohne Änderung. So entsteht ein Dauerlauf ohne Überschneidungen: Ist ein Lauf fertig, beginnt spätestens eine Stunde später der nächste.
- Ein Lauf erledigt **ein Arbeitspaket (AP)** aus Abschnitt 4 des Plans der laufenden Version: umgesetzt, getestet, auf `wip/alpha-1.N` gepusht, im Plan und im Protokoll vermerkt. Ist ein AP zu groß für einen Lauf, teilt der Lauf es im Plan (AP3 → AP3a, AP3b …) und schließt mindestens einen Teil sauber ab.
- Sind alle APs erledigt und die **Lieferbedingungen** (Abschnitt 5) erfüllt, liefert der Lauf die Version **selbst** aus: `main` und Versionszweig `version/alpha-1.N` (D8). Danach beginnt die nächste Version mit ihrem Plan.
- **Zielversion (D10, 03.12.2026): Der Dauerlauf baut nur Alpha 1.2.** Nach ihrer Lieferung beginnt kein Lauf eine neue Version. Der Lieferlauf legt den Stoppschalter `AUTOLAUF_STOPP` auf `main` an, pausiert die geplante Aufgabe „Pflanzenwesen Dauerlauf“ und berichtet (Abschnitt 5). Steht 1.2 in der Statustabelle der Roadmap auf „geliefert“, gibt jeder Lauf die Sperre sofort wieder frei und endet mit einem Satz. Eine neue Zielversion setzt nur der Nutzer.
- Entscheidungen, die nicht in Roadmap oder Prompt-Text stehen und nicht klein und umkehrbar sind, trifft der Nutzer. Ein Lauf stellt dann eine Frage (Abschnitt 6) und arbeitet an etwas anderem weiter.

## 2. Versionsnamen (verbindlich)
Die Titel sind die der Gesamtübersicht in `docs/ROADMAP_ALPHA.md` Abschnitt 5. Jeder Lauf benutzt genau diese Namen.

| Version | Titel | Arbeitszweig | Versionszweig |
|---|---|---|---|
| 1.1 | Fundament: modulare Architektur, Speicherformat 6, Kartenvorlagen – **geliefert 28.11.2026** | `wip/alpha-1.1` | `version/alpha-1.1` |
| 1.2 | Große Welt I: Chunk-Streaming, große Karte, Biome – **geliefert 04.12.2026, Zielversion (D10), Dauerlauf danach angehalten** | `wip/alpha-1.2` | `version/alpha-1.2` |
| 1.3 | Zeit, Himmel und Klima | `wip/alpha-1.3` | `version/alpha-1.3` |
| 1.4 | Gelände und Geologie: Abbau, Bau, Einsturz, Schichten, Ton, Erz | `wip/alpha-1.4` | `version/alpha-1.4` |
| 1.5 | Ökosystem I: Pflanzen und Pilze | `wip/alpha-1.5` | `version/alpha-1.5` |
| 1.6 | Lebensbaum und Nachwuchs | `wip/alpha-1.6` | `version/alpha-1.6` |
| 1.7 | Vererbung und Mutationen | `wip/alpha-1.7` | `version/alpha-1.7` |
| 1.8 | Steinwerkzeuge, Schneiden, Fasern, Werfen; Erfindungs-Chronik; Ideenkatalog | `wip/alpha-1.8` | `version/alpha-1.8` |
| 1.9 | Ökosystem II: Tiere, Jagd, tierische Werkstoffe | `wip/alpha-1.9` | `version/alpha-1.9` |
| 1.10 | Feuer: Verbrennung, Kochen, Licht, Wärme, Holzkohle | `wip/alpha-1.10` | `version/alpha-1.10` |
| 1.11 | Zähmung, Zucht, Landwirtschaft, Haltbarmachen | `wip/alpha-1.11` | `version/alpha-1.11` |
| 1.12 | Siedlungen und gemeinsames Bauen; Hebel; Spinnen und Weben | `wip/alpha-1.12` | `version/alpha-1.12` |
| 1.13 | Ton, Keramik, eigener Ofen: Kupfer selbst schmelzen | `wip/alpha-1.13` | `version/alpha-1.13` |
| 1.14 | Gemeinschaften, Regeln, Religion, Konflikte | `wip/alpha-1.14` | `version/alpha-1.14` |
| 1.15 | Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau | `wip/alpha-1.15` | `version/alpha-1.15` |
| 1.16 | Zeichen, Zählen, Maße, Schrift und Bücher | `wip/alpha-1.16` | `version/alpha-1.16` |
| 1.17 | Große Welt II: Weltkarte, Regionen, Reisen, Wasserwege *(nur Ausblick, Detailplan fehlt)* | `wip/alpha-1.17` | `version/alpha-1.17` |
| 1.18 | Mechanik II: Rad und Achse, Wagen, Winde, Getriebe *(Ausblick)* | `wip/alpha-1.18` | `version/alpha-1.18` |
| 1.19 | Eisen und Stahl *(Ausblick)* | `wip/alpha-1.19` | `version/alpha-1.19` |
| 1.20 | Strahlung und Elektrik *(Ausblick)* | `wip/alpha-1.20` | `version/alpha-1.20` |
| 1.21 | Gesamtaudit, Balance, Leistung, Windows-Export *(Ausblick)* | `wip/alpha-1.21` | `version/alpha-1.21` |

Daraus abgeleitet (Roadmap Abschnitt 4):
- `project.godot`: `config/version="alpha-1.N"`; Startbildschirm „Alpha 1.N“; Spielstand-Feld `game_version` derselbe Text.
- Lieferungs-Commit: **„Alpha 1.N – Titel“**; CHANGELOG-Abschnitt `## Alpha 1.N – Titel`.
- Plan: `docs/plan_alpha_1_N.md`; Versionsvergleich: `reports/versionsvergleiche/versionsvergleich_alpha-1.(N-1)_zu_alpha-1.N.md`; ZIP: `Pflanzenwesen_alpha-1.N.zip`.
- Nachbesserung einer gelieferten Version: Alpha 1.N.1 (Zweig `version/alpha-1.N.1`), nie den alten Versionszweig ändern.

## 3. Sperre
- Zustand: Betreff der Spitze des Zweigs **`autolauf/sperre`** – „FREI …“ oder „BELEGT <UTC-Zeit> <Lauf-ID>“. Der Zweig bleibt dauerhaft bestehen (Löschen ist in der Arbeitsumgebung gesperrt). Jede Änderung ist ein leerer Commit als Fast-Forward; wollen zwei Läufe gleichzeitig erwerben, gewinnt der erste Push, der zweite wird abgewiesen (getestet am 03.12.2026).
- Werkzeug **`tools/autolauf_sperre.sh`** (im Repository ausführen):

| Aufruf | Wirkung | Rückgabe |
|---|---|---|
| `bash tools/autolauf_sperre.sh erwerben` | Sperre für diesen Lauf; Lauf-ID wird in `~/.autolauf_id` gemerkt | 0 erworben · 2 anderer Lauf aktiv · 3 Stoppschalter · 1 Fehler |
| `bash tools/autolauf_sperre.sh erneuern` | Zeitstempel erneuern (nach **jedem** Push, spätestens stündlich) | 0 · 1 |
| `bash tools/autolauf_sperre.sh freigeben` | am Ende **jedes** Laufs, auch nach Fehlern | 0 · 1 |
| `bash tools/autolauf_sperre.sh pruefen` | nur anzeigen | 0 frei · 2 belegt · 3 Stopp |

- Eine Sperre, die **4 Stunden** nicht erneuert wurde, gilt als abgelaufen (abgebrochener Lauf) und wird vom nächsten Lauf übernommen. Er arbeitet dann vom letzten Push aus weiter.
- **Stoppschalter:** Liegt auf `main` eine Datei `AUTOLAUF_STOPP` (Inhalt egal), erwirbt kein Lauf die Sperre. Löschen der Datei setzt den Dauerlauf fort.
- **Sitzungen im Chat** (der Nutzer arbeitet von Hand mit Claude): vor dem ersten Push `pruefen`. Ist ein Lauf aktiv, nicht auf `wip/alpha-1.N` oder `main` pushen, sondern warten oder den Nutzer fragen. Wer selbst länger arbeitet, erwirbt die Sperre und gibt sie am Ende frei.

## 4. Ablauf eines Laufs
1. **Einrichten**
   - Repository `Docbert12/Pflanzenwesen` mit Schreibzugriff anbinden und flach klonen nach `/home/claude/pflanzenwesen`; `git config user.name "Claude"`, `git config user.email "noreply@anthropic.com"`.
   - `bash tools/autolauf_sperre.sh erwerben` – bei Rückgabe 2 oder 3 **sofort enden** (keine Commits, ein Satz Bericht); bei 1 Fehler melden und enden.
2. **Lesen** (in dieser Reihenfolge): `CLAUDE.md`, `docs/HANDOVER.md`, `docs/ROADMAP_ALPHA.md` (Abschnitte 1, 2, 4 und der Abschnitt der laufenden Version), dieses Dokument, `docs/plan_alpha_1_N.md`, die letzten Einträge von `docs/autolauf_protokoll.md`, `docs/autolauf_fragen.md`.
   - **Laufende Version N** = die niedrigste Version, die in der Statustabelle der Roadmap (Abschnitt 11) nicht „geliefert“ ist. **Liegt N über der Zielversion (Abschnitt 1, D10: 1.2), endet der Lauf sofort** (Sperre freigeben, ein Satz Bericht).
   - Fehlt `docs/plan_alpha_1_N.md`, ist das erste AP der Version der **Beginn**: Plan anlegen wie in Roadmap Abschnitt 4 („Aufgabenliste mit Nachweis“, offene Punkte der Vorversion übernehmen, Arbeitspakete mit Voraussetzungen), Vorbild `docs/plan_alpha_1_2.md`.
   - Beantwortete Fragen übernehmen: als Entscheidung in die Roadmap (Abschnitt 1, mit Datum und Wortlaut) oder in den Plan (Abschnitt 2), Blockade im Plan aufheben, Frage als erledigt markieren.
3. **Arbeitszweig**
   - Vorhanden: `git fetch --depth=50 origin wip/alpha-1.N` und `git checkout -B wip/alpha-1.N FETCH_HEAD`.
   - Nicht vorhanden: `git checkout -B wip/alpha-1.N` auf dem aktuellen `main` und `git push -u origin wip/alpha-1.N`.
   - Hat `main` Commits, die der Arbeitszweig nicht hat (z. B. Doku aus einem Chat): `git fetch --depth=50 origin +refs/heads/main:refs/remotes/origin/main` und `git merge --no-edit origin/main`.
4. **Umgebung:** `bash tools/autolauf_einrichten.sh` (Godot 4.7.2 als `godot`, 4.5 als `godot45`), dann `godot --headless --path . --import` und `godot --headless --path . -s res://tools/check_scripts.gd`.
5. **Arbeitspaket wählen:** das erste AP in Abschnitt 4 des Plans mit Status „offen“ oder „teilweise“, dessen Voraussetzungen erledigt sind und das nicht „blockiert“ ist.
6. **Umsetzen** nach HANDOVER Abschnitt 3 (feste Regeln) und 9 (Stolperfallen), in kleinen überprüfbaren Schritten. Nach jedem funktionierenden Schritt: Commit, `git -c push.negotiate=true push origin HEAD:wip/alpha-1.N`, `bash tools/autolauf_sperre.sh erneuern`. Eine Warnung „push negotiation failed“ bedeutet nicht, dass der Push fehlgeschlagen ist.
7. **Prüfen** am Ende des AP:
   - vollständiger Testlauf auf 4.7.2: `godot --headless --path . -s res://tests/run_tests.gd` (etwa 10 min) **im Hintergrund** starten, Ausgabe in eine Datei, und das Ende abwarten. Ergebnis aus der Ausgabe bzw. `~/.local/share/godot/app_userdata/Pflanzenwesen/test_report.txt`;
   - dazu die Prüfungen, die das AP selbst verlangt (neue Tests, Zustandsprüfsummen mit `tools/state_hash.gd`, Migration mit echten Prüflingen, Messungen);
   - rote Tests beheben. Gelingt das im Lauf nicht: AP „teilweise“, Ursache in Plan und Protokoll, Arbeitsstand trotzdem pushen (er liegt nur auf `wip/alpha-1.N`).
8. **Festhalten:** Status und Nachweis im Plan (Abschnitt 3 und 4), eine Zeile im Protokoll; neue Stolperfallen sofort in HANDOVER Abschnitt 9. Commit „Alpha 1.N (Arbeit): APx – kurz“, Push, Sperre erneuern.
9. **Liefern**, wenn alle APs erledigt sind und Abschnitt 5 erfüllt ist. Sonst endet der Lauf hier.
10. **Freigeben und berichten:** `bash tools/autolauf_sperre.sh freigeben`, dann Schlussbericht (Abschnitt 7).

**Technik, die jeder Lauf beachten muss:**
- Ein Befehl im Vordergrund darf höchstens 10 Minuten dauern. Testläufe und Messungen deshalb im Hintergrund starten und regelmäßig nachsehen. **Die Sitzung nie beenden, solange ein Testlauf läuft oder Arbeit nicht gepusht ist** – nach dem Ende der Sitzung werden Hintergrundprozesse gestoppt.
- Testläufe auf 4.7.2 und 4.5 **nacheinander**, nie parallel (gemeinsamer `user://`-Ordner). Während eines Testlaufs keine Skripte ändern.
- Flacher Klon: Für den Versionsvergleich die Vorversion holen: `git fetch --depth=1 origin version/alpha-1.(N-1)` und `python3 tools/compare_versions.py git:FETCH_HEAD .`.
- Wird der Kontext der Sitzung lang, den laufenden Schritt sauber abschließen, pushen, Plan und Protokoll aktualisieren, freigeben und enden. Der nächste Lauf setzt fort.

## 5. Lieferbedingungen (automatische Übernahme nach `main`, D8)
Ein Lauf liefert eine Version nur aus, wenn **alle** Bedingungen erfüllt sind:
1. Jedes AP des Plans ist erledigt. Jeder Punkt der Aufgabenliste hat einen Status; „erledigt“ nur mit Nachweis.
2. Alle **Abnahme**-Punkte der Version aus Roadmap Abschnitt 6 sind erfüllt und durch Tests oder Messungen belegt. Ausgenommen ist nur, was in der Arbeitsumgebung nicht prüfbar ist (Grafikkarte, Windows, echtes Ollama, Bedienung von Hand): „nicht verifiziert – Test beim Nutzer“, übernommen in die nächste Version.
3. „Teilweise“ ist nur für Muss-Punkte erlaubt, die kein Abnahme-Punkt sind, mit Begründung im Änderungsprotokoll der Roadmap und Übernahme in die nächste Version.
4. Vollständige Tests auf **4.7.2 und 4.5** ohne Fehler, Szenenstart (`tools/scene_smoke.gd`), Python-Tests (`python3 -m unittest discover -s tools/tests`) – nacheinander, mit echten Zahlen in `docs/test_results.md`.
5. Versionsvergleich gegen `version/alpha-1.(N-1)`: jede Entfernung begründet (CHANGELOG, `reports/versionsvergleiche/README.md`) oder rückgängig gemacht.
6. Definitionsfingerabdruck in `SaveSchema.SHIPPED_DEFINITIONS` eingetragen, falls Definitionen geändert (HANDOVER 5 „Ende“ 3).
7. Bei geänderten Spielstand-Abschnitten: Migration mit **echten** Prüflingen der Vorversion getestet.
8. Kein Test gelöscht oder abgeschwächt. Geänderte Prüfungen stehen mit Grund im CHANGELOG („Aussage und Strenge unverändert“).
9. Doku nachgezogen (HANDOVER 5 „Ende“ 4) und Leitlinie (4a).

**Lieferschritte:** HANDOVER Abschnitt 5 „Ende“ 1–7 mit diesen Ergänzungen:
- Version in `project.godot` auf `alpha-1.N`, Commit „Alpha 1.N – Titel“ auf dem Arbeitszweig.
- `git fetch --depth=50 origin +refs/heads/main:refs/remotes/origin/main`; `main` muss Vorfahre des Arbeitsstands sein (`git merge-base --is-ancestor origin/main HEAD`). Wenn nicht: `main` einführen, erneut testen.
- Gibt es `version/alpha-1.N` schon, **nicht** liefern, sondern fragen (Abschnitt 6).
- `git push origin HEAD:main` und `git push origin HEAD:refs/heads/version/alpha-1.N` (beides ohne Force).
- Danach auf `main` und `wip/alpha-1.N` nachtragen: Commit-Nummer in HANDOVER 1a und in der Statustabelle der Roadmap (Commit „Alpha 1.N: Commit-Nummer nachgetragen“). Der Versionszweig bleibt unverändert.
- ZIP `Pflanzenwesen_alpha-1.N.zip` bauen und in frischem Ordner prüfen (HANDOVER 5 „Ende“ 6). Windows-Build versuchen (HANDOVER 9). Beides im Schlussbericht als Datei mitschicken, falls die Sitzung Dateien senden kann; sonst vermerken. Der Quellstand liegt immer auf GitHub (Zweig `version/alpha-1.N` → „Code“ → „Download ZIP“).
- **Zielversion erreicht (D10: Alpha 1.2):** Es wird nichts Neues begonnen. Der Lauf legt auf `main` die Datei `AUTOLAUF_STOPP` an (Inhalt: Datum und „Dauerlauf beendet nach Alpha 1.N (D10)“; Commit gleichen Namens). Er pausiert die geplante Aufgabe „Pflanzenwesen Dauerlauf“ (`update_trigger` mit `enabled=false`, Kennung über `list_triggers`). Fehlt ihm das Werkzeug, vermerkt er es im Bericht; der Stoppschalter hält die Läufe trotzdem an. Dann gibt er die Sperre frei. Die offenen Punkte bleiben in Abschnitt 6 des Plans für später.
- Nur wenn die Zielversion noch nicht erreicht ist: Die nächste Version beginnt mit ihrem Plan (Schritt 2), im selben Lauf, wenn der Kontext reicht, sonst im nächsten.

## 6. Wann ein Lauf anhält und fragt
Fragen stehen nummeriert in **`docs/autolauf_fragen.md`** (F1, F2, …) mit Zusammenhang, Möglichkeiten und einer Empfehlung. Das betroffene AP bekommt den Status „blockiert (Fn)“. Die Läufe arbeiten an anderen, nicht blockierten APs weiter. Gibt es keines mehr, endet jeder Lauf sofort nach dem Einlesen. Er schreibt dann nur eine Protokollzeile, wenn sich seit der letzten etwas geändert hat.

Ein Lauf fragt, statt zu entscheiden, bei:
- Widerspruch zwischen Prompt-Text und Roadmap, den das Änderungsprotokoll nicht klärt;
- einem Muss- oder Abnahme-Punkt, der undurchführbar erscheint und für den die Roadmap keinen Ausweg nennt (der Ausweg „gröberes Profil liefern, feineres als experimentell kennzeichnen“ steht z. B. schon in Alpha 1.2 Muss 5);
- Entfernen von Funktionen, Änderung der Versionsreihenfolge, neuer Bibliothek oder GDExtension, jeder Änderung an Original-Excel-Dateien;
- einer Version ohne Detailplan in Roadmap Abschnitt 6 (1.17–1.21): Detailplan als Vorschlag in den Plan schreiben und Freigabe erfragen;
- demselben roten Test in drei Läufen nacheinander;
- einem schon vorhandenen Versionszweig.

Der Nutzer antwortet direkt in der Datei auf GitHub („Antwort: …“) oder in einem Chat mit Claude. Der nächste Lauf übernimmt die Antwort (Schritt 2).

## 7. Protokoll und Schlussbericht
- **`docs/autolauf_protokoll.md`:** eine Tabellenzeile je arbeitendem Lauf: Beginn (Europe/Paris) | Lauf-ID | Version | AP | Ergebnis (erledigt / teilweise / rot / blockiert / geliefert) | Tests | Commit | nächster Schritt. Läufe, die wegen Sperre oder Stoppschalter sofort enden, schreiben nichts.
- **Schlussbericht** jeder arbeitenden Sitzung, kurz und auf Deutsch: Version und AP, Ergebnis, Testzahlen, Commit, neue Fragen an den Nutzer, nächstes AP. Ein Lieferlauf berichtet zusätzlich wie HANDOVER 5 „Ende“ 7: was spielbar ist, wie man es prüft, welche Tests bestanden haben, was nicht verifiziert ist.

## 8. Was ein Lauf nie tut
- `main` ändern, außer bei einer Lieferung, beim Nachtrag der Commit-Nummer und beim Übernehmen von `main` in den Arbeitszweig;
- Force-Push, Verlauf umschreiben, Zweige oder Tags löschen, einen Versionszweig verändern;
- Tests löschen oder abschwächen, Testergebnisse erfinden, Ungeprüftes als geprüft ausgeben, SIMULIERT als echt ausgeben;
- Original-Excel-Dateien ändern, Ollama verwalten, Zugangsschlüssel speichern;
- andere Repositorys anfassen;
- geplante Aufgaben anlegen, ändern oder löschen. Einzige Ausnahme: das Pausieren von „Pflanzenwesen Dauerlauf“ nach Erreichen der Zielversion (D10).

## 9. Anhalten, Fortsetzen, Grenzen
- **Anhalten:** auf GitHub im Zweig `main` eine Datei `AUTOLAUF_STOPP` anlegen („Add file“ → „Create new file“ → Name `AUTOLAUF_STOPP` → „Commit changes“). Oder im Chat „Dauerlauf anhalten“ schreiben: Claude pausiert dann die geplante Aufgabe. **Fortsetzen:** Datei löschen bzw. „Dauerlauf fortsetzen“.
- **Nur beim Nutzer prüfbar:** Bildzeiten auf GTX 1660 Ti und RTX 3080, Windows-Start, echtes Ollama, Bedienung von Hand. Diese Punkte bleiben in den Plänen als „nicht verifiziert – Test beim Nutzer“ stehen, bis der Nutzer Ergebnisse meldet.
- **Kontingent:** Jeder Lauf verbraucht Nutzungskontingent. Bricht ein Lauf ab (Limit, Fehler), läuft seine Sperre nach 4 Stunden ab. Der nächste Lauf setzt beim letzten Push fort. Nicht gepushte Arbeit geht verloren, darum nach jedem funktionierenden Schritt pushen.
