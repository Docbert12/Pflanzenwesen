# Roadmap Alpha 1.x – Pflanzenwesen

**Stand:** 29.12.2026 · Ausgangsversion **v0.6.1** (Prompt 6B) · geliefert **Alpha 1.1 – 1.10** · als Nächstes 1.11 … 1.20 (D20; 1.11–1.18 sind auf ihren Arbeitszweigen gebaut) · Plan bis **Alpha 1.33** (D19, Bauvorlage `docs/planung_alpha_1_24_bis_1_33.md`) · Dauerlauf bleibt angehalten (D10)
**Status:** verbindlicher Plan; Reihenfolge und Zuschnitt dürfen sich nur mit Begründung ändern (Änderungsprotokoll am Ende).

Dieses Dokument ist zusammen mit `docs/HANDOVER.md` das Gedächtnis des Projekts für alle weiteren Versionen. Wer an Pflanzenwesen weiterarbeitet, liest **zuerst HANDOVER, dann dieses Dokument**, dann den Abschnitt der anstehenden Version und die dort genannten Prompt-Texte. Kein Wissen darf nur im Chat stehen. Was hier fehlt, gilt als nicht beschlossen.

---

## Inhalt
0. [Kurzfassung](#0-kurzfassung)
1. [Entscheidungen des Nutzers vom 25.11.2026](#1-entscheidungen-des-nutzers-vom-25112026)
2. [Verbindliche Leitprinzipien](#2-verbindliche-leitprinzipien)
3. [Ausgangslage v0.6.1](#3-ausgangslage-v061)
4. [Versionsschema und Lieferablauf Alpha](#4-versionsschema-und-lieferablauf-alpha)
5. [Gesamtübersicht Alpha 1.1 – 1.33](#5-gesamtübersicht-alpha-11--133)
6. [Detailplan je Version (1.1 – 1.16)](#6-detailplan-je-version-11--116)
7. [Ausblick 1.17 – 1.33](#7-ausblick-117--133)
8. [Zielarchitektur: Modularisierung und große Welten](#8-zielarchitektur-modularisierung-und-große-welten)
9. [Lebendige Welt: wie sich die Wesen selbst entwickeln](#9-lebendige-welt-wie-sich-die-wesen-selbst-entwickeln)
10. [Leitlinie und Alpha-Plan](#10-leitlinie-und-alpha-plan)
11. [Querschnitt: Tests, Leistung, Spielstände, Ollama, Doku](#11-querschnitt-tests-leistung-spielstände-ollama-doku)
12. [Risiken und Gegenmaßnahmen](#12-risiken-und-gegenmaßnahmen)
13. [Annahmen, die der Nutzer jederzeit ändern kann](#13-annahmen-die-der-nutzer-jederzeit-ändern-kann)
14. [Pflege dieses Dokuments und Änderungsprotokoll](#14-pflege-dieses-dokuments-und-änderungsprotokoll)

---

## 0. Kurzfassung
- Ab jetzt heißen die Versionen **Alpha 1.1, 1.2, …**. Geplant sind 1.1–1.16 im Detail, 1.17–1.23 als Ausblick und **1.24–1.33 bis in die Zukunft** (D19; Bauvorlage mit allem, was gebraucht wird: `docs/planung_alpha_1_24_bis_1_33.md`).
- **Reihenfolge:**
  - Zuerst kommt das **Fundament**: modulare Architektur, große gestreamte Welt, Zeit/Himmel/Klima, veränderbares Gelände mit Geologie.
  - Dann folgt die **lebendige Welt**: Pflanzen, Fortpflanzung, Vererbung, Tiere.
  - Danach die **eigene Entwicklung der Wesen** in organischer Reihenfolge: Steinwerkzeuge und Fasern, Feuer, Landwirtschaft, Siedlungen, Keramik und eigener Ofen, Gemeinschaften, Erz und Bronze, Schrift.
- Die **Prompt-Texte 7–13** und der **Zusatz Weltarchitektur** bleiben verbindliche Auftragstexte für ihre Inhalte. Dieses Dokument legt nur Reihenfolge, Zuschnitt und die zusätzlichen Zwischenschritte fest.
- Die **Leitlinien-Excel** sortiert, was wann physikalisch möglich wird:
  - Blatt „Alpha-Plan“ und Spalte „geplant möglich ab“;
  - heute (nach Alpha 1.5) 139 der 2.680 Erfindungen, nach Alpha 1.16 1.288 (48,1 %), nach 1.21 1.597 (59,6 %), nach **1.32 2.661 (99,3 %)** – nur „Sprengen“ bleibt nie (Stand D19, 20.12.2026; Liste je Version: `docs/leitlinie_erfindungen_je_version.md`).
  - Das sind Möglichkeiten, keine Ziele: Was die Wesen tatsächlich entdecken, entscheidet die Simulation.

## 1. Entscheidungen des Nutzers vom 25.11.2026
Wortlaut (Chat, 25.11.2026, 13:57) und Auslegung:

| Nr | Wortlaut (gekürzt) | Auslegung für die Planung |
|---|---|---|
| D1 | „wir müssen das Ökosystem und die Entwicklung aus den Prompts umsetzen, die Idee ist eine lebendige Welt. ich lass dich entscheiden wie organisch es ist; die Excel dient als Leitsatz, um zu sortieren, wie die das entwickeln könnten. wenn sie zusätzliche Erfindungen machen gerne, sie sollen halt lernen und ihre Probleme so lösen.“ | Prompts 7–12 werden umgesetzt. Ökosystem und Entwicklung haben Vorrang. Claude legt die organische Reihenfolge fest (Abschnitt 5) und baut die Zwischenschritte der Leitlinie ein. Die Excel sortiert nur. Die Wesen lösen Probleme selbst (Abschnitt 9), und eigene, nicht gelistete Erfindungen sind ausdrücklich erwünscht. |
| D2 | Jahreszeiten, Mond und Sterne ins Weltmodell: „ja“ | eigene Version **Alpha 1.3** (Kalender, Jahreszeiten, Mond, Sterne, Gezeiten, Temperatur, Wetter) |
| D3 | „wir müssen das Spiel modularisieren, so dass das geht; ich will größere Karten, vielleicht Weltkarten, damit die verschiedene Maps haben. das muss richtig geplant sein.“ | **Alpha 1.1** bringt die modulare Architektur, **1.2** die große gestreamte Welt mit wählbaren Kartenvorlagen, **1.17** die Weltkarte mit mehreren Regionen. Die Architektur ist von Anfang an darauf ausgelegt (Abschnitt 8). |
| D4 | Leitlinie im Spiel als Ideenquelle: „was du sagst“ | ab **Alpha 1.8**: Erfindungs-Chronik und Ideenkatalog. Nur Information, keine Freischaltung (Abschnitt 9.4). |
| D5 | „wir gehen jetzt in Alpha 1.1 … 1.16 … und so weiter“ | neues Versionsschema (Abschnitt 4) |
| D6 | „hinterlege eine detaillierte ausführliche Datei auf GitHub, damit keine Infos verloren gehen“ | dieses Dokument; Verweise in `CLAUDE.md` und `docs/HANDOVER.md` |
| D7 | (28.11.2026) „ich will nicht nach jeder Version [einen neuen Chat] … wenn wir alle 3 Versionen einen neuen bauen“ | **neuer Chat etwa alle 3 Versionen** (Gruppen in Abschnitt 4); innerhalb eines Chats werden mehrere Versionen nacheinander geliefert. Damit trotz Kürzungen nichts verloren geht, führt jede Version eine **Aufgabenliste mit Nachweis** (Abschnitt 4). |
| D8 | (03.12.2026, Chat) Frage „Darf die Nacht eine fertige Version (alle Tests grün) selbst nach main übernehmen und den Versionszweig anlegen?“ – „Ja, automatisch“. Zur Startzeit: „dann wenn sie muss ich würde dich durchlaufen lassen“. Zum Einrichten: „Ja, alles jetzt“. | **Dauerlauf** nach `docs/AUTOLAUF.md`: Eine geplante Aufgabe startet stündlich einen Lauf; eine Sperre (`autolauf/sperre`) lässt immer nur einen Lauf arbeiten; ein Arbeitspaket je Lauf auf `wip/alpha-1.N`; eine fertige Version geht **automatisch** nach `main` und `version/alpha-1.N`, wenn die Lieferbedingungen (AUTOLAUF Abschnitt 5) erfüllt sind. D7 gilt weiter für Arbeit im Chat. Fragen, die nur der Nutzer entscheiden kann, sammelt `docs/autolauf_fragen.md`. |
| D9 | (03.12.2026, 20:49) „bereite alles vor erweitere die dateien mach das spiel noch cooler schreib alles auf git mach update 1.2 und sag mir danach bescheid“ | Alpha 1.2 beginnt sofort (im Chat, danach im Dauerlauf); Benachrichtigung des Nutzers über die geplante Aufgabe. **„Noch cooler“:** In jeder Version hat das sichtbare, spielbare Erlebnis innerhalb ihres Zuschnitts Vorrang (für 1.2: Plan E4 – sichtbar verschiedene Landschaften, Übersichtskarte, Vorschau im Neues-Spiel-Dialog). Inhalte späterer Versionen werden nicht ohne Rückfrage vorgezogen. |
| D10 | (03.12.2026, 21:01) „ich will dass du nach der 1.2 stoppst, danach müssen andere Dinge gemacht werden“ | **Zielversion des Dauerlaufs ist 1.2.** Nach ihrer Lieferung beginnt der Dauerlauf 1.3 nicht, legt den Stoppschalter `AUTOLAUF_STOPP` auf `main` an und pausiert die geplante Aufgabe (`docs/AUTOLAUF.md` Abschnitte 1 und 5). Was danach kommt, entscheidet der Nutzer. Reihenfolge und Zuschnitt der Versionen in diesem Dokument bleiben als Plan stehen. |
| D11 | (19.12.2026, 11:05) „bitte alle updtaes nahc einander mahcen“. Auf die Rückfrage, ob der Dauerlauf neu eingerichtet werden soll (11:16): „du arbeitest jetzt druch nichst einrichten wen 1.3 fertig ist dan 1.4 ... heute abend stoppe ich den lauf dan übergeeb ich in 2 neue chats prüf chat udn neuer beu chat“ | **Die Versionen werden wieder der Reihe nach gebaut, ab Alpha 1.3, im Chat** (ein durchgehender Lauf, Arbeitspakete wie im Dauerlauf, Arbeitszweig `wip/alpha-1.N`). **Es wird nichts Automatisches eingerichtet:** keine geplante Aufgabe, der Stoppschalter `AUTOLAUF_STOPP` bleibt liegen. Ist eine Version fertig (Lieferbedingungen `docs/AUTOLAUF.md` Abschnitt 5), wird sie nach `main` und `version/alpha-1.N` geliefert, dann beginnt die nächste. Der Nutzer stoppt den Lauf am Abend und übergibt an **zwei neue Chats: einen Prüf-Chat und einen neuen Bau-Chat**. Deshalb liegt nach jedem Arbeitspaket alles auf GitHub (Plan, Protokoll, HANDOVER), und HANDOVER nennt, wo der Bau-Chat weitermacht und was der Prüf-Chat prüfen soll. D10 („nach 1.2 stoppen“) ist damit für die Arbeit im Chat aufgehoben; für den Dauerlauf gilt D10 weiter. |
| D12 | (19.12.2026, 15:17) „die einzelen blöcke sidn zu gros die müssen wir 4 teilen ein mänlein soll 2 blöcke gros sein als müssen die blöcke kliener werdne“. Rückfrage mit Maßstabsbild `docs/bilder/blockgroesse_vergleich.png` (heute Block 0,5 m, Wesen 0,85 m = 1,7 Blöcke; 0,425 m = genau 2; 0,25 m = 3,4; 0,125 m = 6,8 Blöcke). Antwort des Nutzers auf der Auswahlkarte (15:34): „0,5 m lassen“. | **Die Blockgröße bleibt 0,5 m.** Ein Wesen ist damit rund 2 Blöcke hoch (1,7) – das war das Ziel des Nutzers; der Eindruck „Blöcke zu groß“ kam aus den Übersichtsbildern. Keine Änderung an Karten, Spielständen oder Prüfsummen. 0,25 m bleibt experimentell (Plan 1.2 E19). Kommt der Wunsch wieder, gilt das Maßstabsbild als Grundlage; kleinere Blöcke wären eine eigene Arbeit vor den Bau- und Grabesystemen. |
| D13 | (19.12.2026, 16:23) „ich hätte dei map gerne als insel mit meer ausenrum damit es nicht so asbgescnitten sit deswegen mann man sie ruig gröser machen später kann man zwichen spiel ständen wechelsn man hat dan prktich eien insel mit den kreaturne dun dan noch eien die man später angefangen hat udn merh die miteinander handeln können ode rkämpfen ist halt unfär wen eien im atomzeitalte rudn dei andern im tier zeitalter ist wiest du um merh befölkerung zu haben ohen zu viel rechenleistung zu zihen“ | **(a) Die Spielwelt ist eine Insel im Meer.** Umgesetzt in Alpha 1.3 (AP9): Karte **„Insel“** (192 × 192 m, Meer an allen Rändern, Gezeiten; jenseits des Kartenrands wird das Meer weitergezeichnet, damit nichts abgeschnitten wirkt). Die bisherigen Karten bleiben wählbar und unverändert; „Lichtung“ bleibt erste Auswahl im Dialog, bis der Nutzer es anders will. **(b) Inselwelt (Ziel für 1.17 „Große Welt II“):** mehrere Inseln nebeneinander – jede eine eigene Welt mit eigenem Spielstand, auch später begonnene; der Spieler wechselt zwischen ihnen; Inseln können miteinander **handeln oder kämpfen** (über das Meer, Boote ab 1.17). **Nur die gerade bespielte Insel wird genau gerechnet**, die anderen laufen vereinfacht mit (Fernsimulation) – so wächst die Bevölkerung der Welt, ohne dass die Rechenlast mitwächst. **Offene Frage des Nutzers (Fairness):** Inseln können sehr verschieden weit entwickelt sein („Atomzeitalter“ gegen „Tierzeitalter“); vor 1.17 zu klären (z. B. gleich schnelle Fernsimulation, Schutz junger Inseln, Begegnung erst ab ähnlichem Stand). |
| D14 | (19.12.2026, 21:53, mit Datei „Neues Nocterion-Programm – Master-Prompt“) „das wird update 1.22 danach kommt update 1.23 grafic udn animation . du mahcst jetzt alle updates bis 1.5 udn trägst die neuen ein“ | **(a) Alpha 1.22 = NSES 1.0 – Nocterion-Standards.** Der Master-Prompt liegt unverändert als Prompt 14 in `design/prompts/prompt_14_nses_nocterion_master.md` und ist für 1.22 verbindlich (Ablauf mit Auswahl durch den Nutzer, 01 und 02 Pflicht). **(b) Alpha 1.23 = Grafik und Animation** – Inhalt legt der Nutzer noch fest. Beide stehen in Abschnitt 5, 7 und 11. **(c) Jetzt werden Alpha 1.4 und Alpha 1.5 gebaut** (im Chat, wie D11: nichts Automatisches, am Ende jedes Abschnitts ein Bild, alles auf GitHub). **(d) Nach Alpha 1.5 bekommt der Nutzer eine Übergabedatei** (Nachricht von 21:55: „nach 1.5 gibst du eine übergabe datei“): der aktuelle Stand als Datei zum Weitergeben an den nächsten Chat; danach wartet der Chat auf die nächste Vorgabe. |
| D15 | (19.12.2026, 22:40) „unte gibt es schwarz tein dan teaf setein dun dan beadrock da sman snicht aufbrechen aknn das heits dei karten müssen tiver sien“ | **Tiefe Schichten.** Unter dem Gestein liegen von oben nach unten **Schwarzstein**, **Tiefstein** und ganz unten **Grundgestein** (nicht aufbrechbar). Dafür sind alle Landschaftskarten und die Insel **16 m tiefer** (8 m Schwarzstein, 8 m Tiefstein, Oberkanten schwanken bis 1,5 m); die Oberfläche bleibt dieselbe. Schwarzstein und Tiefstein sind härter als Stein (Bearbeitungshärte 7 und 8,5). Gebaut in Alpha 1.4 (AP2, Plan E11). Die Tiefe ist ein Wert des Geologieprofils (`deep.extra_depth_m`), je Karte überschreibbar. Die Karten der „Lichtung“ bleiben unverändert (Gleichheitsnachweis). |
| D16 | (20.12.2026, 10:18) „wichtig sie können 3 blöcke unter sihc greben da sheist si emüssen leintern du  trepen dun fahrstüle bauen um da hin zu kommenn“ | **Grabtiefe und Wege in die Tiefe.** Ein Wesen gräbt von seinem Standplatz aus höchstens **3 Blöcke tief**. Tiefer kommt es nur über **Treppen**, **Leitern** oder **Fahrstühle**, die es bauen muss. **Alpha 1.4:** die Grenze als Regel (`terrain.json` → `dig.reach_below_cells`, geprüft) und Treppen – Stufen von je einem Block, gegraben oder gebaut; Wesen, die von sich aus graben, legen Stufen an und graben sich nicht ein. **Alpha 1.8:** Leitern (Holme und Sprossen mit Faserbindung; senkrechte Wege in der Wegsuche). **Alpha 1.18:** Fahrstuhl (Korb am Seil mit Winde und Flaschenzug). |
| D17 | (20.12.2026, 18:23) „wir müssen dan mit dem verhungern lösen“ – „fishcen ? nahrung sammel wie gras kohl...“ | **Das Verhungern wird vor Alpha 1.6 gelöst**, als Nachbesserung **Alpha 1.5.1 – Nahrung reicht** (Abschnitt 4: „Alpha 1.N.1“). Bausteine in dieser Reihenfolge: (a) mehr essbare Wildpflanzen, besonders für das Frühjahr – Gras mit essbaren Samen (Wildgetreide), Wildkohl, frühe Kräuter; (b) **Fischen**: Fische als gebuchter Bestand je Gewässer, Fang durch die Wesen (vorgezogener kleiner Teil von 1.9); (c) **Nahrung sammeln und lagern** für Winter und Frühling in den vorhandenen Lagern (vorgezogener Teil von 1.11/1.12); (d) erst danach Spielwerte anpassen. Abnahme: 50 Wesen überleben ein Spieljahr auf „Lichtung im Jahreslauf“ und auf einer Landschaftskarte, Bilanzen geschlossen, keine Nahrung ohne Quelle. Auftrag im Übergabe-Prompt `docs/UEBERGABE_alpha_1_5.md`. |
| D18 | (20.12.2026, 18:44) „ergenze das man später mit 10 figuren startet“ | **Ein neues Spiel beginnt mit 10 Wesen statt 50.** Umsetzung mit **Alpha 1.5.1** zusammen mit der Nahrung (D17); die Bevölkerung wächst danach über den Nachwuchs (1.6), soweit die Nahrung reicht. Einzige Quelle der Startanzahl ist heute `data/settings/simulation.json` → `initial_population` (50). Die Karte „Lichtung“ bleibt der Gleichheitsnachweis: ihre Prüfsummen, die Prüflinge und alle Tests, die 50 Wesen erwarten, behalten 50 (z. B. Startanzahl je Kartenvorlage, „Lichtung“ und Prüfszenen ausdrücklich 50; im Neues-Spiel-Dialog wählbar, Vorgabe 10). |
| D19 | (20.12.2026, 19:24) „dann schreib diese Updates, schreib ganz genau, was wir brauchen, guck, was wir haben, welche Erfindungen … damit das gut funktioniert; steck alle Power in die Planung und Beschreibung, was wir brauchen – der Programmier-Chat macht den Rest“ (zum Vorschlag 1.24–1.32) | **Plan bis in die Zukunft:** neue Versionen **1.24 Optik, Druck, Uhren, Navigation · 1.25 Chemie und Baustoffe · 1.26 Wasser- und Windkraft, Hydraulik, Vakuum · 1.27 Wärmekraft · 1.28 Elektrotechnik II · 1.29 Krankheiten und Medizin · 1.30 Elektronik, Rechnen, Netze · 1.31 Biotechnik · 1.32 Hochtechnologie und Raumfahrt**, dazu **1.33 Schlussaudit** (1.21 wird Zwischenaudit). **Schnelle Gewinne und organisch vorgezogen:** Papier → 1.16, Glas und Auszüge → 1.13, Messing und Löten → 1.15, Gären, Mikroben, Salz, Wachs → 1.11, einfache Eingriffe → 1.14, Segeln → 1.17, Draht ziehen → 1.19. Bauvorlage je Version (Ziel, Grundlagen, Vorhandenes, Muss, Abnahme, Erfindungen, Risiken): `docs/planung_alpha_1_24_bis_1_33.md`; Alpha-Plan in `tools/leitlinie/vokabular.py` vollständig (`PLAN_ENDE = "1.33"`). |
| D20 | (20.12.2026, 18:40, direkt nach dem Übergabe-Prompt, im Bau-Chat; eingetragen am 21.12. als D20, weil D18 und D19 inzwischen im Planungs-Chat vergeben waren) „mahc jetzt alle updates bist 1.20“ | **Der Bau-Chat baut alle Versionen bis Alpha 1.20 der Reihe nach** – zuerst 1.5.1 (D17), dann 1.6, 1.7, … 1.20, jede nach dem Ablauf aus Abschnitt 4 (Plan mit Aufgabenliste, Arbeitszweig `wip/alpha-1.N`, Bild je Arbeitspaket, alles auf GitHub, Lieferung nach `main` und `version/alpha-1.N`, Übergabedatei nach jeder Version). Weiter im Chat wie D11: **nichts Automatisches** (keine geplante Aufgabe, `AUTOLAUF_STOPP` bleibt). Der Lauf endet mit 1.20 oder wenn der Nutzer „stop“ sagt. 1.21–1.23 bleiben geplant (1.22 mit Rückfrage nach Prompt 14). |
| D21 | (21.12.2026, 00:46) „wichtig für die nächsten updates wir starte mit 3 und diese vermehren sich dann bis zu 50 über zeit das dauert auch lange und ist abhängig von vielen faktoren das wird wichtig für vererbung etc.“ | **Startbevölkerung 3, Wachstum nur durch Nachwuchs bis höchstens 50** (ersetzt die Startzahl 10 aus D18). Ab **Alpha 1.6** (Lebensbaum und Nachwuchs) beginnt ein neues Spiel auf jeder Spielkarte mit **3 Wesen**; mehr werden es nur über Keime am Lebensbaum, also abhängig von Nahrung, Energie, Gesundheit und den Ressourcen des Baums. **Obergrenze 50** (technische Grenze: keine neuen Keime, sichtbar und protokolliert, nie Löschen). Grund des Nutzers: echte Generationen für die Vererbung (1.7). **Ausnahme (Vorschlag, bestätigt der Nutzer oder nicht):** die Prüfkarte „Lichtung“ behält 50 Wesen als Gleichheitsnachweis (Sollwerte Plan 1.3 Abschnitt 5). Alpha 1.5.1 bleibt beim Auftrag „50 Wesen überleben ein Jahr“ (noch kein Nachwuchs). Die Tragfähigkeitskopplung aus 1.5.1 (F9) wird ab 1.6 zur Obergrenze des Wachstums statt zur Startzahl. |
| D22 | (23.12.2026, 11:49, zum Bild der vererbbaren Merkmale aus 1.7) „acuh zb metalle rein bauen ode rtier teiel oder stein ... die sollen ab rmerken wenn sie anders sid uns abscheu oder beweunderung entwickeln“ | **Anderssein fällt auf und Fremdteile lassen sich einbauen.** (a) **Alpha 1.7:** Wesen bemerken ungewohntes Aussehen (vererbte Merkmale, Fremdteile), auch das eigene, und entwickeln Bewunderung, Abscheu oder Gewöhnung – aus Charakter und Erfahrung, **ohne eingebaute Bewertung** (Prompt 4 §4, 7 §11, 10 §2). (b) **Alpha 1.7:** Stein, Kupfer und Holz über das Göttermenü in den Körper einbauen, mit Nutzen (Schutz) und Kosten (Masse, Tempo). (c) **Alpha 1.9:** Tierteile (Knochen, Horn, Haut) als Einbau und als Merkmalsquelle über das Wurzelbeet. (d) **Alpha 1.14:** Wesen bauen selbst ein (einfache Eingriffe); Haltungen zu Einzelnen fließen in Vorurteile zu Gruppen. (e) Weitere Metalle mit 1.15 und 1.19. **Auslegung:** Stein und Metall werden **nicht vererbt** (Prompt 7 §3); dem Nutzer so mitgeteilt, er kann es ändern – **geändert durch D23 (a)**. Fachdokument `docs/appearance_and_regard.md`. |
| D23 | (23.12.2026, 13:09) „eine rhat imemr merh das sagen wenn er dann nur kupfer wesen will opfert er dei anderen dun gibt kupfer idn den baum um nur siene gelicehn zu produziren oder wenn ein normaler keien mutanten wiel kann er alle upfern sie kupfer oder tier haben dun die zurük zum ursprhcg führne“ | **Macht, eigene Linie und Rückkehr zum Ursprung.** (a) **Alpha 1.9 – Kupfer im Baum:** Metall und Stein im Wurzelbeet werden nicht zu Biomasse (Prompt 7 §6 gilt weiter), sondern als eigener Vorrat des Baums geführt und in den Nachwuchs eingebaut, solange der Vorrat reicht (Masse bleibt erhalten; nicht in den Genen, also nach dem Verbrauch wieder normale Wesen). Aufgenommene Tiermerkmale **verblassen**, wenn kein lebendes Wesen sie mehr trägt. (b) **Alpha 1.14 – Einfluss:** Wessen Vorschläge angenommen werden, dessen Wort zählt mehr; Einfluss schwindet auch wieder. (c) **Alpha 1.14 – eigene Linie:** Aus der eigenen Haltung (Bewunderung/Abscheu, D22) kann ein Ziel werden: „nur meinesgleichen“ (z. B. Kupferwesen, Kupfer zum Baum bringen) oder „zurück zum Ursprung“ (keine Fremdteile, keine Tiermerkmale, kein Kupfer an den Baum). (d) **Alpha 1.14 – Opferung:** Abgelehnte werden von Führung und Anhängern tatsächlich überwältigt und zum Wurzelbeet gebracht (Prompt 7 §7 „eigener, ausdrücklicher Vorgang“, Prompt 10 §12–13). **Mögliche, nie zwingende Entwicklung** (Prompt 10 §10): Anhänger entscheiden selbst, Freunde widersprechen, Betroffene fliehen, wehren sich, suchen Hilfe oder spalten sich ab. |
| D24 | (29.12.2026, 13:29) „ok dann mache alle updates bis 1.23 lauf einfach durch“; (13:55) „mahc nahc iesem update eine kurze pause ich schrieb dan wieter pushc alles was  bis dahin fertig ist auf main“ | **Der Bau-Chat liefert alle Versionen bis Alpha 1.23, ohne auf Antworten zu warten** (erweitert D20). Wo der Nutzer nichts gesagt hat, gilt die vorsichtige Wahl, jeweils benannt und jederzeit änderbar: ein weiterer Lebensbaum braucht weiter **50 Opfer** (Prompt 7); bei Überfällen zwischen Inseln (1.17) gilt der **Vorschlag zur Fairness** (junge Inseln – erstes Jahr oder unter 8 Wesen – werden nicht angegriffen, der Angreifer ist höchstens doppelt so weit entwickelt); in 1.22 werden die Pflichtstandards **01 und 02** eingebaut; für 1.23 (Grafik und Animation) macht der Bau-Chat einen eigenen Vorschlag, wenn der Nutzer nichts vorgibt. **Beobachtungsläufe gehen ab 1.11 über drei Spieljahre** (Anlass: Plan 1.11, T35). **Pause nach 1.11:** Der Bau-Chat hält nach der Lieferung von 1.11 an, bis der Nutzer wieder schreibt. |

## 2. Verbindliche Leitprinzipien
Diese Regeln gelten für jede Alpha-Version. Sie stammen aus den Prompts 1–13, dem HANDOVER und den Entscheidungen des Nutzers.

1. **Kein Technologiebaum.** Technik entsteht nur aus Material, Geometrie, Energie, Körper und ausgeführten Handlungen. Kein Name, kein Excel-Eintrag und kein Modellvorschlag schaltet etwas frei.
2. **Physik zuerst, Entdeckung durch die Wesen.** Eine Version stellt Physik und Handlungen bereit. Ob und wann ein Wesen etwas entdeckt, entscheidet die Simulation (Bedarf, Neugier, Beobachtung, Nachahmung, Unterricht, Versuch). **Gezielt ausgelöst ≠ entdeckt:** Testknöpfe beweisen nur die Regeln. Eigenständiges Verhalten wird gemessen und als Messwert berichtet.
3. **Bilanzen:** Masse, Energie, Wasser und Biomasse bleiben erhalten oder fließen nachweisbar ab. Es gibt keine versteckte Erzeugung, keine Doppelernte und keine Teleportation.
4. **Eine Quelle der Wahrheit.** Vorhandene Module werden erweitert, nicht dupliziert. Es gibt einen Entscheider je Akteur und eine Handlungsausführung.
5. **Nichts unbemerkt entfernen.** Tests werden nur ergänzt. Jede Entfernung oder Umbenennung wird begründet (CHANGELOG, Versionsvergleich).
6. **Tests auf Godot 4.7.2 und 4.5**, nacheinander (gemeinsamer `user://`-Ordner). Nie Code ändern, während ein Testlauf läuft.
7. **Spielstände:** Jede Formatänderung bekommt eine Migration. Sie wird mit einem **echten** Spielstand der Vorversion getestet, der vor jeder Codeänderung erzeugt wird. Das Original wird vor der Migration gesichert.
8. **Ehrlichkeit:** keine erfundenen Testergebnisse. Ungeprüftes wird als „nicht verifiziert“ gekennzeichnet, simulierte Dienste als SIMULIERT.
9. **Ollama nur als Vorschlag:** Die Antworten sind ungeprüfte Daten. Wirkung entsteht nur über Prüfung und vorhandene Handlungen. Ollama selbst wird nur abgefragt, nie verwaltet.
10. **Original-Excel-Dateien des Nutzers nie ändern.** Erzeugte Daten und handgeschriebene Daten bleiben getrennt.
11. **Projektregeln:**
    - keine realen Explosivstoff-Rezepte, nirgends;
    - keine Massenvernichtungswaffen;
    - Gefangenschaft und Zwang nur als fiktive Spielzustände nach Prompt 10 §13–14.
12. **Sprache:** Oberfläche, Doku und Antworten auf Deutsch.
13. **Leistung wird gemessen, nicht behauptet.** Zielhardware: GTX 1660 Ti, zweites Profil RTX 3080. Die Arbeitsumgebung der KI hat keine Grafikkarte; Messungen auf Grafikkarten macht der Nutzer.

## 3. Ausgangslage v0.6.1
**Spielbar:**
- Voxelwelt mit 64 × 32 × 64 Zellen à 0,5 m (32 × 16 × 32 m, 16 Chunks à 16 × 32 × 16), Lebensbaum, 50 Pflanzenwesen;
- Stoffwechsel, Photosynthese, Wahrnehmung, Gedächtnis, Persönlichkeit, Beziehungen, Gespräche, Hörensagen, Göttermenü, optional Ollama (mit echtem Ollama **nicht verifiziert**);
- Prompt 6: Experimente, Werkzeuge (Schlagen, Kupfer kalt verformen, Hammer binden), praktisches Wissen, Testwerkstatt;
- Prompt 6B: Arbeitsketten lagern, bauen (Steinreihe), schmelzen (nur Testofen), Arbeitsanimationen, Testszene Werkzeugkette.

**Technik:**
- Speicherformat 5 mit Migrationen 1→2→3→4→5;
- 491 Godot-Tests (4.7.2 und 4.5), 8 Szenenstarts, Python-Tests für Importer, Kataloge, Versionsvergleich und Leitlinie.

**Grenzen:**
- Gelände: kleine Karte, Graben und Verdichten nur vorbereitet;
- Biologie und Natur: kein Ökosystem mit Tieren, kein Nachwuchs;
- Zeit und Wetter: keine Jahreszeiten, kein Mond, kein Wetter;
- Technik: Feuer fehlt (laut Prompts erst in Prompt 12), es gibt keinen eigenen Ofen.

Leitlinie (`design/Leitlinie_Steinzeit_bis_Zukunft.xlsx`, `docs/leitlinie.md`): 2.680 Erfindungen, davon heute 95 physikalisch möglich.

## 4. Versionsschema und Lieferablauf Alpha
| Was | Regel |
|---|---|
| Name | **Alpha 1.N** (N = 1, 2, …); Nachbesserungen innerhalb einer Version: Alpha 1.N.1 |
| `project.godot` | `config/version="alpha-1.N"`; Startbildschirm zeigt „Alpha 1.N“; Spielstand-Feld `game_version` = derselbe Text |
| Git | Commit „Alpha 1.N – Titel“ auf `main`; Versionszweig **`version/alpha-1.N`** (wird danach nicht mehr verändert); lokal Tag `alpha-1.N` |
| ZIP für den Nutzer | `Pflanzenwesen_alpha-1.N.zip` (ohne `.git`, `.godot`, `__pycache__`); in frischem Ordner geprüft |
| Versionsvergleich | `python3 tools/compare_versions.py git:origin/version/<vorher> . --md reports/versionsvergleiche/versionsvergleich_<vorher>_zu_alpha-1.N.md`. Bei Alpha 1.1 ist `<vorher>` = `v0.6.1`. |
| CHANGELOG | Abschnitt `## Alpha 1.N – Titel` mit Neu / Geändert / Entfernt (begründet) |
| Detailplanung | zu Beginn jeder Version `docs/plan_alpha_1_N.md`: Bestandsprüfung aus Code und Tests, Zuschnitt, Entscheidungen, Fortschritt. Vorbild: `docs/plan_prompt_06b.md` |
| Arbeitszweig | bei mehrtägiger Arbeit `wip/alpha-1.N` mit Zwischenständen; abgeschlossen wird auf `main` |
| Dauerlauf | seit 03.12.2026 (D8): Läufe ohne Chat nach `docs/AUTOLAUF.md`, ein Arbeitspaket je Lauf, automatische Lieferung bei erfüllten Lieferbedingungen |
| Neuer Chat | **etwa alle 3 Versionen** (D7, Gruppen unten). Der Nutzer schreibt „Pflanzenwesen, Repository Docbert12/Pflanzenwesen, weiter mit Alpha 1.N“. Dann: Repository anbinden, klonen, HANDOVER und dieses Dokument lesen, die Prompt-Abschnitte der Version lesen, offene Punkte aus `docs/plan_alpha_1_<N-1>.md` übernehmen. |
| Windows-Build | ab Alpha 1.1 versucht (Exportprofil); falls Exportvorlagen in der Arbeitsumgebung nicht ladbar sind: Blocker dokumentieren, der Nutzer exportiert im Editor |

**Chats und Versionen (D7):** ein Chat für etwa drei Versionen. Vorschlag, anpassbar nach Größe der Versionen:

| Chat | Versionen | Thema |
|---|---|---|
| 1 | 1.1 – 1.3 | Fundament, große Welt, Zeit/Himmel/Klima |
| 2 | 1.4 – 1.6 | Gelände und Geologie, Pflanzen, Nachwuchs |
| 3 | 1.7 – 1.9 | Vererbung, Steinwerkzeuge, Tiere |
| 4 | 1.10 – 1.12 | Feuer, Landwirtschaft, Siedlungen |
| 5 | 1.13 – 1.15 | Keramik und Ofen, Gemeinschaften, Bronze |
| 6 | 1.16 – 1.18 | Schrift, Weltkarte, Mechanik |
| 7 | 1.19 – 1.21 | Eisen, Elektrik, Gesamtaudit I und Export |
| 8 | 1.22 – 1.24 | NSES-Standards, Grafik und Animation, Optik und Druck |
| 9 | 1.25 – 1.27 | Chemie, Wasser- und Windkraft, Wärmekraft |
| 10 | 1.28 – 1.30 | Elektrotechnik II, Medizin, Elektronik und Rechnen (1.30 allein kann einen Chat füllen) |
| 11 | 1.31 – 1.33 | Biotechnik, Hochtechnologie und Raumfahrt, Schlussaudit |

Wird ein Chat während der Arbeit automatisch gekürzt, liest Claude HANDOVER, dieses Dokument und die Aufgabenliste der laufenden Version neu, bevor es weiterarbeitet. Zwischenstände werden mindestens nach jedem abgeschlossenen Abschnitt auf GitHub gespeichert (bei mehrtägiger Arbeit im Zweig `wip/alpha-1.N`).

**Aufgabenliste mit Nachweis (Pflicht je Version):** `docs/plan_alpha_1_N.md` enthält eine Tabelle mit **jedem** Muss-Punkt dieser Version aus Abschnitt 6 und **jedem** genannten Prompt-Abschnitt. Spalten: Aufgabe | Status (erledigt / teilweise / offen) | Nachweis (Testname, Datei, Messwert) | Bemerkung. Am Ende der Version:
- Jeder Punkt hat einen Status. „Erledigt“ gilt nur mit Nachweis.
- Offene und teilweise erledigte Punkte stehen mit Grund in der Schlussnachricht und werden in die Aufgabenliste der nächsten Version übernommen. **Nichts fällt stillschweigend weg.**
- Was in der Arbeitsumgebung nicht prüfbar ist (Grafikleistung, echtes Ollama, Spielgefühl), steht als „nicht verifiziert – Test beim Nutzer“ in der Liste.

**Ablauf je Version (Checkliste):**
1. **Beginn**
   - HANDOVER, dieses Dokument und die Prompt-Abschnitte lesen.
   - `docs/plan_alpha_1_N.md` anlegen: Bestandsprüfung und **Aufgabenliste mit Nachweis**; offene Punkte der Vorversion übernehmen.
   - Prüfling der Vorversion erzeugen, falls sich das Speicherformat ändert.
   - Ausgangstests auf beiden Godot-Versionen laufen lassen.
2. **Umsetzen** in überprüfbaren Abschnitten. Jeder Abschnitt funktioniert und ist getestet, bevor der nächste beginnt.
3. **Ende**
   - Vollständige Tests auf 4.7.2 und 4.5, Szenenstarts, Python-Tests, Versionsvergleich, Leistungsmessung.
   - Doku: README, CHANGELOG, HANDOVER, dieses Dokument (Status), `docs/test_results.md`, Fachdoku.
   - **Leitlinie nachziehen** (HANDOVER Schritt 4a): tatsächlich spielbare Codes in `tools/leitlinie/vokabular.py` auf `A` setzen, `python3 tools/build_leitlinie.py`.
   - Version erhöhen, Commit, Versionszweig, ZIP, Schlussnachricht auf Deutsch.

## 5. Gesamtübersicht Alpha 1.1 – 1.33
„+Leitlinie“ zählt die Erfindungen, die nach dem Alpha-Plan ab dieser Version physikalisch möglich werden; „kumuliert“ gilt für das normale Spiel. **Zahlen ab 1.6 neu berechnet am 20.12.2026** (Stand nach Lieferung von 1.5 mit 139 möglichen Erfindungen und Entscheidung D19); die Zeilen 1.1–1.5 zeigen den ursprünglichen Plan, die tatsächlichen Werte stehen in der Statustabelle (Abschnitt 11).

| Version | Titel | Hauptquelle | Speicherformat | +Leitlinie | kumuliert |
|---|---|---|---|---|---|
| (heute) | v0.6.1 | Prompts 1–6B | 5 | 95 | 95 (3,5 %) |
| **1.1** | Fundament: modulare Architektur, Speicherformat 6, Kartenvorlagen | D3, Weltarchitektur §2/§5/§13/§15 (Vorbereitung) | **6** | 0 | 95 |
| **1.2** | Große Welt I: Chunk-Streaming, große Karte, Biome, Kartenvorlagen | Weltarchitektur §3–5, §12–13, §15–17 | 6 (Chunk-Deltas) | 0 | 95 |
| **1.3** | Zeit, Himmel und Klima | D2, Prompt 8 §5 | 6 (+ Kalender, Wetter) | 5 | 100 |
| **1.4** | Gelände und Geologie: Abbau, Bau, Einsturz, Schichten, Ton, Erz | Weltarchitektur §6–12, §14, Leitlinie | 6 | 42 | 142 |
| **1.5** | Ökosystem I: Pflanzen und Pilze | Prompt 8 §5–6, §15, §17 | 6 | 13 (geliefert: +6) | 155 (geliefert: 139) |
| **1.5.1** | Nahrung reicht (D17): essbare Wildpflanzen, Fischen, Sammeln und Lagern (Start mit 10 Wesen nach D18 ersetzt durch D21: Start mit 3 ab 1.6) | D17, D18, D21 | 6 | 0 | 139 |
| **1.6** | Lebensbaum und Nachwuchs | Prompt 7 §6–8, §12–17 | 6 | 0 | 139 |
| **1.7** | Vererbung und Mutationen | Prompt 7 §3, §5, §9–11, §13 | 6 | 0 | 139 |
| **1.8** | Steinwerkzeuge, Schneiden, Fasern, Werfen; Erfindungs-Chronik; Ideenkatalog | Leitlinie, Prompt 6, D1, D4 | 6 | 96 | 235 |
| **1.9** | Ökosystem II: Tiere, Jagd, tierische Werkstoffe | Prompt 8 §3, §7–10, §15–17 | 6 | 45 | 280 |
| **1.10** | Feuer: Verbrennung, Kochen, Licht, Wärme, Holzkohle | Prompt 12 §6–8 (vorgezogen), Leitlinie | 6 | 40 | 320 |
| **1.11** | Zähmung, Zucht, Landwirtschaft, Haltbarmachen | Prompt 8 §10–14, §16 | 6 | 138 | 458 |
| **1.12** | Siedlungen und gemeinsames Bauen; Hebel; Spinnen und Weben | Prompt 9, Prompt 12 §11 (Hebel) | 6 | 153 | 611 |
| **1.13** | Ton, Keramik, eigener Ofen: Kupfer selbst schmelzen | Leitlinie, Prompt 6/6B | 6 | 135 | 746 |
| **1.14** | Gemeinschaften, Regeln, Religion, Konflikte | Prompt 10 | 6 | 152 | 898 |
| **1.15** | Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau | Leitlinie, Prompt 12 §5–6 (vorgezogen) | 6 | 83 | 981 |
| **1.16** | Zeichen, Zählen, Maße, Schrift und Bücher | Prompt 11 | 6 | 307 | **1.288 (48,1 %)** |
| 1.17 | Große Welt II: Weltkarte, Regionen, Reisen, Wasserwege | D3, Weltarchitektur §13 | 6 (Regionen) | 27 | 1.315 |
| 1.18 | Mechanik II: Rad und Achse, Wagen, Winde, Getriebe | Prompt 12 §11 | 6 | 50 | 1.365 |
| 1.19 | Eisen und Stahl | Leitlinie | 6 | 199 | 1.564 |
| 1.20 | Strahlung und Elektrik | Prompt 12 §9–10, §12–14 | 6 | 33 | 1.597 |
| 1.21 | Gesamtaudit I (Zwischenaudit), Balance, Leistung, Windows-Export | Prompt 13 | 6 | 0 | **1.597 (59,6 %)** |
| 1.22 | NSES 1.0 – Nocterion-Standards (D14) | Prompt 14 (`design/prompts/prompt_14_nses_nocterion_master.md`) | 6 | 0 | 1.597 |
| 1.23 | Grafik und Animation (D14) | Vorgabe des Nutzers, Inhalt noch festzulegen | 6 | 0 | 1.597 |
| 1.24 | Optik, Druck, Uhren und Navigation | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 98 | 1.695 |
| 1.25 | Chemie und Baustoffe: Säuren und Laugen, Zement, Destillieren, Elektrolyse, Zink, Quecksilber | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 100 | 1.795 |
| 1.26 | Wasser- und Windkraft, Hydraulik, Vakuum, Walzen | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 77 | 1.872 |
| 1.27 | Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 110 | 1.982 |
| 1.28 | Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 95 | 2.077 |
| 1.29 | Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 17 | 2.094 |
| 1.30 | Elektronik, Rechnen und Netze | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 341 | 2.435 (90,9 %) |
| 1.31 | Biotechnik | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 97 | 2.532 |
| 1.32 | Hochtechnologie und Raumfahrt | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 129 | **2.661 (99,3 %)** |
| 1.33 | Schlussaudit, Balance, Leistung, Export | D19, Leitlinie, `docs/planung_alpha_1_24_bis_1_33.md` | 6 | 0 | 2.661 (99,3 %) |

„Speicherformat 6“ heißt: Die Formatversion bleibt 6, neue Inhalte bekommen eigene **Abschnittsversionen** je Modul (Abschnitt 8.8). Muss die Struktur des Kopfes sich ändern, steigt die Formatversion. Immer mit Migration.

**Warum diese Reihenfolge:**
- **1.1–1.4 schaffen die Bühne:** Module, Weltgröße, Jahreslauf, Gelände und Rohstoffe. Ohne sie haben Ökosystem und Siedlungen keinen Platz, keine Jahreszeiten und keinen Ton oder kein Erz.
- **1.5 Pflanzen vor dem Nachwuchs:** Das Bodenmodell aus 1.5 versorgt den Lebensbaum (Prompt 7 §6 verlangt einen „definierten Bestand“ im Boden).
- **1.6/1.7 Nachwuchs vor den Tieren:** Raubtiere ohne Fortpflanzung der Wesen würden die Bevölkerung nur verkleinern.
- **1.8 Steinwerkzeuge vor den Tieren:** Jagd, Zerlegen und Fellbearbeitung brauchen Schneiden und Werfen. Der Schritt ist in der Leitlinie auch der früheste große Engpass, ab der Frühen Steinzeit.
- **1.10 Feuer vorgezogen:** Prompt 12 bringt Verbrennung sehr spät. Organisch gehört Feuer in die Altsteinzeit. Ein natürlicher Anlass entsteht durch die Blitze aus 1.3.
- **1.11–1.14 Sesshaftigkeit:** Landwirtschaft → Siedlung → Keramik und Ofen → Gemeinschaften, wie in der Jungsteinzeit.
- **1.15/1.16 Metall und Schrift**, wie in der Bronzezeit.
- **1.17 Weltkarte** erst, wenn Bevölkerung, Siedlungen und Wasserwege sie brauchen. Die Architektur steht ab 1.1/1.2. Der Nutzer kann 1.17 jederzeit vorziehen, frühestens nach 1.9.

**Was je Zeitalter physikalisch möglich wird** (Anteil der Leitlinien-Erfindungen, kumuliert, Stand D19; vollständige Matrix im Excel-Blatt „Alpha-Zeitalter“ und in `docs/leitlinie_erfindungen_je_version.md`):

| Nr | Zeitalter | heute | 1.8 | 1.11 | 1.13 | 1.16 | 1.19 | 1.21 | 1.24 | 1.27 | 1.30 | 1.32 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Tierwelt | 78 % | 80 % | 83 % | 85 % | 98 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 2 | Frühe Steinzeit | 67 % | 85 % | 87 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 3 | Altsteinzeit | 13 % | 36 % | 79 % | 84 % | 98 % | 99 % | 99 % | 99 % | 100 % | 100 % | 100 % |
| 4 | Mittelsteinzeit | 7 % | 42 % | 72 % | 84 % | 97 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 5 | Jungsteinzeit / Steinzeit | 10 % | 24 % | 53 % | 90 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 6 | Kupferzeit | 13 % | 20 % | 44 % | 76 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 7 | Bronzezeit | 2 % | 8 % | 18 % | 44 % | 95 % | 98 % | 98 % | 98 % | 100 % | 100 % | 100 % |
| 8 | Eisenzeit | 3 % | 5 % | 15 % | 33 % | 66 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 9 | Klassische Antike | 1 % | 1 % | 7 % | 23 % | 61 % | 84 % | 84 % | 86 % | 99 % | 100 % | 100 % |
| 10 | Spätantike | 2 % | 3 % | 13 % | 35 % | 79 % | 90 % | 90 % | 92 % | 100 % | 100 % | 100 % |
| 11 | Frühmittelalter | 0 % | 1 % | 18 % | 32 % | 66 % | 79 % | 79 % | 84 % | 95 % | 97 % | 97 % |
| 12 | Hochmittelalter | 1 % | 2 % | 9 % | 31 % | 63 % | 83 % | 83 % | 87 % | 99 % | 100 % | 100 % |
| 13 | Spätmittelalter | 0 % | 1 % | 10 % | 26 % | 62 % | 76 % | 76 % | 87 % | 94 % | 96 % | 96 % |
| 14 | Renaissance | 1 % | 1 % | 2 % | 23 % | 50 % | 69 % | 69 % | 89 % | 97 % | 97 % | 97 % |
| 15 | Zeitalter der Entdeckungen | 2 % | 2 % | 9 % | 22 % | 58 % | 71 % | 71 % | 84 % | 92 % | 97 % | 97 % |
| 16 | Aufklärung | 2 % | 3 % | 7 % | 17 % | 46 % | 61 % | 62 % | 77 % | 95 % | 99 % | 99 % |
| 17 | Industrielle Revolution | 1 % | 2 % | 2 % | 6 % | 21 % | 46 % | 48 % | 52 % | 85 % | 97 % | 98 % |
| 18 | Viktorianisches Zeitalter | 1 % | 1 % | 4 % | 5 % | 19 % | 36 % | 41 % | 47 % | 77 % | 95 % | 98 % |
| 19 | Moderne / Erster Weltkrieg | 1 % | 1 % | 3 % | 5 % | 17 % | 24 % | 32 % | 34 % | 55 % | 94 % | 100 % |
| 20 | Atomzeitalter | 0 % | 0 % | 1 % | 2 % | 9 % | 14 % | 16 % | 17 % | 32 % | 77 % | 100 % |
| 21 | Informationszeitalter | 0 % | 0 % | 2 % | 4 % | 9 % | 9 % | 10 % | 11 % | 18 % | 81 % | 100 % |
| 22 | Digitalzeitalter | 0 % | 0 % | 2 % | 3 % | 7 % | 8 % | 8 % | 8 % | 12 % | 79 % | 100 % |
| 23 | Biotechnologie-Ära | 0 % | 0 % | 8 % | 9 % | 15 % | 15 % | 15 % | 15 % | 20 % | 56 % | 100 % |
| 24 | Zukunft / Singularität | 0 % | 0 % | 3 % | 5 % | 10 % | 11 % | 12 % | 12 % | 17 % | 44 % | 100 % |

---

## 6. Detailplan je Version (1.1 – 1.16)
Jede Version hat denselben Aufbau. **Muss** ist der Lieferumfang. **Nicht** grenzt ab. **Abnahme** sind die Pflichttests. Ist ein Prompt genannt, ist sein Text für diese Inhalte **verbindlich**: Das hier ist der Zuschnitt, nicht ein Ersatz.

### Alpha 1.1 – Fundament: modulare Architektur
**Ziel:** Das Projekt so umbauen, dass große und mehrere Karten, viele neue Simulationsmodule und ein modularer Spielstand möglich werden, **ohne Funktionsverlust** und ohne sichtbare Verhaltensänderung.
**Quellen:** D3, D5; Zusatz Weltarchitektur §2 (Welt zuerst vermessen), §5, §13, §15 (vorbereitend); Prompt 13 §4 (Fehlerprioritäten).

**Muss:**
1. **Vermessung des Ist-Zustands** (Weltarchitektur §2) in `docs/world_expansion.md`:
   - Karten- und Chunkgröße, Zellgröße;
   - Bild- und Simulationszeiten je System, Speicherbedarf;
   - Mesh- und Kollisionsdauer, Navigationskosten.
2. **Modulvertrag `SimModule` + `ModuleRegistry`** (Abschnitt 8.3):
   - Die vorhandenen Systeme werden als Module angemeldet: Leben, Geist, Soziales, Kommunikation/KI, Technik, Arbeit, Lager und Bauwerke, Wasser, Tag/Nacht, Nahrung, Göttermenü.
   - Ihre Reihenfolge ergibt sich aus Abhängigkeiten. Jedes Modul hat Takt, Messwerte und einen Speicherabschnitt.
   - Das Verhalten bleibt gleich. `DecisionSystem` bleibt einziger Entscheider, `ActionExecutor` einzige Ausführung.
3. **Weltzugriff nur über eine Schnittstelle** (`WorldAccess`/`TerrainQuery`, Abschnitt 8.4). Alle Stellen mit fester Kartengröße und alle direkten Zugriffe auf `VoxelData` von außerhalb der Welt-Schicht werden umgestellt. Testfall ist eine nicht-quadratische Karte (z. B. 48 × 32 × 80).
4. **Kartenvorlagen** `data/maps/*.json`:
   - Inhalt (Abschnitt 8.4): ID, Name, Größe, Zellgröße, Startwert, Generatorversion, Biome, Startgebiet, geografische Breite (für 1.3), Meer ja/nein.
   - Die heutige Welt wird die Vorlage „Lichtung (klein, wie v0.6)“.
   - Neues-Spiel-Dialog mit Kartenwahl und Startwert.
5. **Speicherformat 6:**
   - Kopf plus ein Abschnitt je Modul mit eigener Abschnittsversion;
   - Weltänderungen als Chunk-Deltas gegenüber dem Generator (Grundlage für 1.2);
   - Migration 5→6 mit einem **echten v0.6.1-Spielstand**: Prüfling vor jeder Codeänderung erzeugen, auch einen aus der Testszene Werkzeugkette mitten in einer Kette.
6. **Zufallsströme je Modul** (Weltstartwert + Modul-ID), damit neue Module bestehende Abläufe nicht verschieben.
7. **Leistungsmessung je Modul**:
   - `PerformanceMonitor` erweitert;
   - Werkzeug `tools/benchmark_world.gd` mit Bericht (Bildzeit, Simulationszeit je Modul, Speicher, Objektzahlen).
8. **Versionsumstellung** auf `alpha-1.1` (Abschnitt 4), Startbildschirm, Versionszweig.
9. **Windows-Exportprofil** (`export_presets.cfg`, experimentell). Ein Build, falls Exportvorlagen ladbar sind, sonst Blocker und Anleitung für den Nutzer.

**Nicht:** neue Spielinhalte, größere Karte (1.2), neue Physik.

**Abnahme:**
- alle bisherigen Tests auf 4.7.2 und 4.5 grün;
- neue Tests:
  - Modulreihenfolge und Abhängigkeitsfehler;
  - Speicherabschnitte im Rundlauf;
  - Migration 5→6 mit echtem Spielstand;
  - Kartenvorlage lädt, nicht-quadratische Karte;
  - Determinismus je Modul (gleicher Startwert → gleiche Messwerte);
- Beobachtungslauf vor und nach dem Umbau mit vergleichbaren Messwerten;
- `world_expansion.md` vorhanden.

**Leitlinie:** +0. **Risiko:** Umbau bricht Verhalten. **Gegenmaßnahme:** Module zuerst nur „einhüllen“, dann umziehen; Vergleichsläufe.

### Alpha 1.2 – Große Welt I: Chunk-Streaming, große Karte, Biome
**Ziel:** Eine deutlich größere, gestreamte Welt mit Biomen. 50 Wesen laufen darauf flüssig, und nichts verschwindet außerhalb der Kamera.
**Quellen:** Zusatz Weltarchitektur §3–5, §12 (Körpergröße vorbereitet), §13, §15–17; Excel-Biome (Wald, Wiese, Berg, Seeufer, Pilzwald); D3.

**Muss:**
1. **Chunk-Speicher** (Abschnitt 8.4):
   - Chunkgröße wird gemessen (Vorschlag 32 × 32 × 32 Zellen).
   - Kompakte Speicherung: homogen, Palette plus Bits oder RLE.
   - Laden und Entladen nach Interessenpunkten (Kamera, aktive Akteure).
   - Ungeladene Bereiche sind **keine Luft**: Ein Höhenfeld ersetzt sie.
2. **Generator-Pipeline je Chunk**, deterministisch aus Startwert und Generatorversion:
   - Höhe → Biome → Gewässer (Seen, Bäche) → Startvegetation (heutige Pflanzen) → Startgebiet.
   - Die Generatorversion wird gespeichert, alte Regionen werden nie unbemerkt neu gestaltet.
3. **Standardkarte** mit etwa 20-facher Fläche (Weltarchitektur §3):
   - Seiten × √20 (32 m → etwa 143 m, auf Chunkgrenzen gerundet).
   - Höhe so, dass Hügel, Gruben und begrenzter Untergrund möglich sind (Vorschlag 48 m).
   - Die Startpopulation bleibt 50.
4. **Größere Vorlagen zum Messen**, z. B. „Tal 256 m“ und „experimentell 512 m“. Ziel ist, die tragfähige Obergrenze für 1.17 zu finden.
5. **Blockgrößenvergleich 0,50 m und 0,25 m** bei gleicher physischer Kartengröße (Weltarchitektur §4):
   - gemessen werden Bildzeit, Simulationszeit, Speicher, Mesh- und Kollisionsdauer;
   - die Entscheidung wird dokumentiert;
   - ist das feinere Profil nicht tragfähig, bleibt es experimentell.
6. **Hintergrundarbeit:**
   - Generierung und Netze im `WorkerThreadPool`;
   - Übergabe an Szenenbaum und Physik nur im Hauptthread mit Budget je Bild;
   - Fern-Darstellung (vereinfachte Netze oder Höhenfeld) für die Sichtweite.
7. **Navigation hierarchisch** (Abschnitt 8.7): Chunk-Portale plus lokales A*. Neu berechnet werden nur betroffene Chunks. Körpergrößenklassen sind vorbereitet.
8. **Erkundungswissen:**
   - Wesen kennen nur gesehene oder mitgeteilte Orte und Gebiete; das Gedächtnis wird um Orte und Gebiete erweitert.
   - Die Startgruppe beginnt in einem geeigneten zusammenhängenden Gebiet (Weltarchitektur §13).
9. **Simulationszonen A/B/C** als Grundgerüst (Abschnitt 8.6). Wesen außerhalb der Kamera simulieren weiter, mit gleicher Bilanz.
10. **Kartenvorlagen zur Wahl** (z. B. Waldtal, Seenland, Hügelland), Übersichtskarte für den Spieler. Sie ist Spielerwissen und kein Wissen der Wesen.
11. **Spielstand:** nur geänderte Chunks. Alte Welten bleiben in ihrer Größe, eine Erweiterung gibt es nur ausdrücklich (Weltarchitektur §15).
12. **Leistungsprobe für den Nutzer:**
    - Messszene plus Bericht `user://benchmark_report.txt`;
    - der Nutzer misst auf GTX 1660 Ti und RTX 3080;
    - die Ergebnisse gehen in `docs/test_results.md` ein.

**Nicht:** Abbau und Bau (1.4), Jahreszeiten (1.3), neue Lebewesen.

**Abnahme:**
- Weltarchitektur §17 Punkte 1, 2, 13, 14, 15, 16, 17;
- unveränderte Chunks reproduzierbar, Änderungen an Chunkgrenzen bleiben erhalten;
- entfernte Regionen neu laden;
- 10-Minuten-Lauf mit 50 Wesen auf der großen Karte;
- nichts verschwindet außerhalb der Kamera;
- Grafik- und Simulationskosten getrennt gemessen.

**Leitlinie:** +0. **Risiko:** GDScript zu langsam für Voxelmengen. **Gegenmaßnahme:** Messen. Eine GDExtension (C++) für Chunkspeicher und Mesher kommt nur bei nachgewiesenem Engpass (Weltarchitektur §5).

### Alpha 1.3 – Zeit, Himmel und Klima
**Ziel:** Die Welt bekommt Jahreslauf, Mond, Sterne und Wetter. Pflanzen und Wesen spüren Licht, Wärme, Kälte und Regen.
**Quellen:** D2; Leitlinien-Lücke „Jahreszeiten, Himmel“; Prompt 8 §5 (Sonnenlicht als Energieeintrag); Weltarchitektur §11 (Wasser).

**Muss:**
1. **Kalender** aus der Simulationszeit, Werte konfigurierbar:
   - Spieltag (heute 600 s) → Jahreszeit → Jahr;
   - Vorschlag: 4 Jahreszeiten × 8 Spieltage = 32 Spieltage je Jahr ≈ 5,3 Stunden Echtzeit bei 1×;
   - Kalenderanzeige für den Spieler.
2. **Zeitraffer** (2×, 5×, 10×) nach Prompt 13 §9: nur für Module freigegeben, deren Bilanzen bei Beschleunigung geprüft sind; Prüftest je Modul.
3. **Sonnenstand** aus geografischer Breite (Kartenvorlage) und Datum:
   - Tageslänge und Lichtstärke (das vorhandene Photosynthesemodell nutzt sie), Schattenrichtung.
4. **Mond:**
   - Umlauf (Vorschlag 8 Spieltage), Phasen, Mondlicht in der Nacht (Wahrnehmung).
5. **Sterne:**
   - fester Sternenhimmel je Welt mit Sternbildern, Drehung in der Nacht, Sichtbarkeit nach Jahreszeit.
6. **Gezeiten** nur auf Karten mit Meer (Vorlage „Küste“): Der Meeresspiegel schwankt periodisch mit dem Mond (einfaches, dokumentiertes Modell).
7. **Temperatur:**
   - Tages- und Jahresgang, Höhe, Gewässer, Bodentemperatur;
   - Wirkung auf Wesen: Kälte senkt Stoffwechsel und Wachstum, Hitze erhöht den Wasserbedarf;
   - Eis auf Gewässern im Winter, wenn das Phasenmodell es trägt, sonst als offen kennzeichnen.
8. **Wetter:**
   - Wolken, Regen, Wind (Richtung, Stärke), Gewitter mit Blitz;
   - der Blitz zündet erst ab 1.10, bis dahin ist er Ereignis mit Licht und Schall;
   - Schnee optional.
9. **Wasserkreislauf** einfach: Regen → Bodenfeuchte und Gewässer, Verdunstung. Der Austausch mit der Atmosphäre ist als externer Fluss dokumentiert (Bilanz).
10. **Wahrnehmung und Gedächtnis:**
    - Wesen nehmen Tageszeit, Jahreszeitmerkmale, Mondphase und Wetter wahr;
    - Regelmäßigkeiten können als Vermutung entstehen (vorhandenes Überzeugungsmodell), z. B. „nach den kalten Tagen kommen Blätter“;
    - es gibt **kein** vorgegebenes Kalenderwissen.

**Nicht:** Pflanzenwachstum nach Jahreszeit (1.5), Kalender als Aufzeichnung der Wesen (1.16), Navigation nach Sternen (später).

**Abnahme:**
- Kalenderrechnung;
- Tageslänge im Winter kürzer als im Sommer (Breite 50°);
- Mondphasen periodisch;
- Gezeiten nur mit Meer;
- Temperaturkurve plausibel;
- Regenmenge = Wasserzuwachs (Bilanz);
- Datum und Wetter im Spielstand;
- Determinismus;
- Zeitraffer ändert keine Bilanz;
- Leistung.

**Leitlinie:** +5 (Jahreslauf), z. B. Sonnenlauf beobachten, Saatkalender (Rest kommt mit 1.16).

### Alpha 1.4 – Gelände und Geologie
**Ziel:** Wesen graben, tragen und bauen mit echten Erdmengen. Der Untergrund hat Schichten mit Ton, Sand, Feuerstein, Kalk, Ocker und Erz.
**Quellen:** Zusatz Weltarchitektur §6–12, §14, §16–17; Prompt 6B (Graben und Verdichten vorbereitet); Leitlinie: Erz im Gelände, Gesteinsschichten, Fossilien.

**Muss:**
1. **Blockmaterialien** in `data/materials/` mit Quellen oder Annahmen (Weltarchitektur §6):
   - Erde, Lehm/Ton, Sand, Kies, Kalkstein/Kreide, Fels, Erzgestein;
   - je Material: Dichte, Porosität, Festigkeit, Bindigkeit, Böschungswinkel;
   - 1 m³ Erde ≠ 1 m³ Stein.
2. **Geologie im Generator:**
   - Schichtenfolge nach Biom und Höhe;
   - Feuersteinknollen in Kreide, Tonlinsen an Seeufern, Sand an Ufern, Ocker;
   - Kupfererz (Malachit) und gediegenes Kupfer in Felsgebieten, Zinnerz selten (Flusssand), gediegenes Gold selten (Flusssand);
   - Fossilien in Kalk als Fundobjekte;
   - Erdbeben **nicht**.
3. **Handlungen:**
   - `dig` und `compact` aktivieren (aus 6B vorbereitet), Abschnitt §7;
   - neu: Schüttgut aufnehmen und tragen (Hände; Behälter ab 1.8), aufschütten, platzieren;
   - Arbeitsfortschritt je Block: zwei Wesen erzeugen nie doppelte Mengen;
   - Werkzeugeinfluss (Grabstock, Hammer, später Picke).
4. **Massenbilanz:**
   - Abbau → Schüttgut mit gleicher Masse;
   - Verdichten ändert das Volumen, nicht die Masse;
   - Platzieren verbraucht reale Mengen.
5. **Stabilität und Einsturz** (§10):
   - Böschungswinkel je Material, Überhänge;
   - Tunnel brauchen Abstützung (Holzstützen);
   - das Modell ist dokumentiert.
6. **Gruben, Tunnel und Wasser** (§11): Das vorhandene Spaltenmodell wird erweitert, Grundwasser optional.
7. **Navigation** aktualisiert betroffene Wege. Kleine Tunnel bleiben für große Körper unpassierbar (§12).
8. **Autonome Nutzung** (§14) aus eigenem Bedarf über `WorkSystem` und `DecisionSystem`: Weg freimachen, Graben, Wall, Grube, Baumaterial gewinnen. Ollama darf nur vorschlagen.
9. **Göttermenü:** Blockbearbeitung durch den Spieler ist als göttlicher Eingriff bzw. Entwicklermodus gekennzeichnet (§14).
10. **Oberfläche** (§16): Materialanzeige beim Zeigen auf Blöcke (Spielerwissen), Arbeitsfortschritt am Block.

**Nicht:** Ton formen oder brennen (1.13), Verhütten (1.15), Behälter aus Geflecht (1.8).

**Abnahme:**
- Weltarchitektur §17 Punkte 3–12;
- Geologie reproduzierbar;
- Erz, Ton, Sand und Feuerstein abbaubar und als Material vorhanden;
- Fossilien sind Fundobjekte;
- Abbau im Spielstand erhalten;
- 50 Wesen mit Grabtätigkeit ohne Leistungseinbruch.

**Leitlinie:** +42, z. B. Grabstock, Fallgrube, Feuersteinbergbau an der Oberfläche, Ockergewinnung, Malachit erkennen.

### Alpha 1.5 – Ökosystem I: Pflanzen und Pilze
**Ziel:** Pflanzen und Pilze wachsen, vermehren sich, konkurrieren und zersetzen sich im Jahreslauf. Die Nahrung der Wesen stammt aus diesem Kreislauf.
**Quellen:** Prompt 8 §1–6, §15, §17–20 (Schritte 1–2); Excel: 20 Pflanzenarten (Eiche, Kiefer, Birke, Weide, Ahorn, Apfelbaum, Beerenstrauch, Himbeerstrauch, Pilz Rot, Pilz Braun, Grasbüschel, Klee, Farn, Moos, Alge, Schilf, Wurzelknolle, Heilkraut, Giftpflanze, Leuchtmoos).

**Muss:**
1. **Ressourcenmodell** (Prompt 8 §5), dokumentiert:
   - Licht als Energie;
   - Wasser im Boden;
   - Bodennährstoffe je Bodenzelle (Gitter, Vorschlag 2 × 2 m);
   - Biomasse je Pflanze, tote Biomasse;
   - Austauschflüsse mit Atmosphäre und Grundwasser.
2. **Ablauf:** zuerst **eine Pflanze vollständig** (Beerenstrauch), dann ein Pilz mit Substratverbrauch, dann alle kompatiblen Excel-Arten (Prompt 8 §3, §20). Übersicht „importiert / darstellbar / spielbar“.
3. **Wachstum** nach Licht, Wasser, Temperatur und Jahreszeit (1.3): Austrieb, Blüte, Frucht, Laubfall, Winterruhe. Sichtbare Wachstumsstufen.
4. **Vermehrung:**
   - Samen als reale Objekte (Fallen, Wind; Tiere ab 1.9), Keimung nach Bedingungen;
   - Ausläufer und Sporen je Art.
5. **Zersetzung:** tote Biomasse → Bodennährstoffe (Zeitkonstanten je Material). Pilze wachsen auf Substrat und verbrauchen es.
6. **Konkurrenz und Dichte:** Licht- und Nährstoffkonkurrenz. **Verarmung ist möglich**, ohne versteckte Wiederherstellung (§17).
7. **Nahrung:**
   - `FoodSource` und `FoodItem` werden an echte Pflanzenteile gebunden (Früchte, Knollen, Blätter, Pilze);
   - Ernte entfernt reale Masse, keine Doppelernte;
   - Biomasse ist nie gleichzeitig Nahrung und Baumressource.
8. **Wirkstoffe:** Heilkraut heilt, Giftpflanze schadet, über das vorhandene Gesundheitsmodell. Die Wesen lernen das aus eigener Erfahrung und durch Weitergabe.
9. **Fernsimulation:** Pflanzen außerhalb der aktiven Zonen werden als Biomassefelder je Zelle simuliert (gleiche Bilanz). Einzelpflanzen entstehen erst bei Annäherung, deterministisch.
10. **Oberfläche:** Ökosystem-Übersicht für den Spieler (Bestände, Bodenzustand), Pflanzeninspektor.
11. **Sandbox-Modus** (§17) nur ausdrücklich: Er ergänzt Arten oder Ressourcen sichtbar und protokolliert das.

**Nicht:** Tiere (1.9), Landwirtschaft (1.11), Waldbrand (1.10).

**Abnahme:**
- Prompt 8 §21, Pflanzen- und Pilzteil;
- kein Wachstum ohne Ressourcen;
- Bilanz über ein Spieljahr;
- Jahreszeitenwirkung;
- Verarmung bei Übernutzung;
- keine Doppelernte;
- Speichern und Laden mitten im Wachstum;
- Leistung auf großer Karte.

**Leitlinie:** +13, z. B. Samen ausklopfen, Heilende Blätter verzehren, Schäftung mit Pech.

### Alpha 1.5.1 – Nahrung reicht (Nachbesserung, D17)
**Ziel:** Die 50 Wesen verhungern nicht mehr. Befund aus 1.5: Auf „Lichtung im Jahreslauf“ bilden die Pflanzen rund 35 kg Ernteteile im Jahr, 50 Wesen brauchen rund 300 kg; im Frühling wächst keine Frucht nach (Plan 1.5, O6).
**Bausteine (in dieser Reihenfolge, so viel wie nötig):**
1. Mehr essbare Wildpflanzen, besonders für das Frühjahr: Gras mit essbaren Samen (Wildgetreide), Wildkohl, frühe Kräuter – über „Ernteteil = Nahrungsquelle“, Werte ohne Quelle als Annahme.
2. **Fischen:** Fische als gebuchter Bestand je Gewässer (Biomasse, Vermehrung, keine heimliche Wiederherstellung), Fang durch die Wesen (vorgezogener kleiner Teil von 1.9).
3. **Nahrung sammeln und lagern** für Winter und Frühling in den vorhandenen Lagern, Verderb gebucht (vorgezogener Teil von 1.11/1.12).
4. Erst danach Spielwerte (Erträge, Energiebedarf) begründet anpassen; Startbevölkerung kleiner Karten an die Tragfähigkeit koppeln.

5. ~~**Start mit 10 Wesen (D18)**~~ – **ersetzt durch D21** (21.12.2026): neue Spiele beginnen ab **Alpha 1.6** mit **3 Wesen** und wachsen über den Nachwuchs bis höchstens 50 (Vorgabe im Neues-Spiel-Dialog wählbar, kommt mit 1.6); in 1.5.1 gibt es noch keinen Nachwuchs, deshalb bleibt die Startzahl hier 50. „Lichtung“, Prüflinge und Prüfszenen behalten 50.

**Abnahme (gebaut nach dem Übergabe-Prompt vor D18, strenger):** 50 Wesen überleben ein Spieljahr auf „Lichtung im Jahreslauf“ **und** auf „Seenland“. Die nach D18 angepasste Abnahme stand so: 10 Wesen (neuer Start, D18) überleben ein Spieljahr sicher auf „Lichtung im Jahreslauf“ und auf einer Landschaftskarte; zusätzlich übersteht eine Landschaftskarte ein Spieljahr mit 50 Wesen (Tragfähigkeit größerer Karten); Bilanzen geschlossen; keine Nahrung ohne Quelle; „Lichtung“ bitgleich; Tests auf 4.7.2 und 4.5.

### Alpha 1.6 – Lebensbaum und Nachwuchs (Prompt 7, Teil 1)
**Ziel:** Der Lebensbaum wird biologischer Ursprung. Er nimmt Ressourcen auf und bildet Keimlinge, die zu handlungsfähigen Wesen heranwachsen. Ein weiterer Baum kann gegründet werden.
**Quellen:** Prompt 7 §1–2, §4, §6–8, §12–17, §18 (Nachwuchsteil).

**Muss:**
- **Baumressourcen:** Licht plus Bodenstoffe aus dem 1.5-Modell plus kontrollierte Aufnahme über das Wurzelbeet (§6–7). Ressourcenaufnahme ist getrennt von Merkmalsaufnahme (Merkmale: 1.7). Kupfer, Stein und Prothesen werden nie zu Biomasse.
- **Nachwuchs-Ablauf** (§8): Voraussetzungen → Platz → Bauplan → Ressourcen je Phase → Keimling sichtbar → Wachstum → Freigabe. Bei Mangel pausiert die Entwicklung.
- **Jungwesen** erben **kein Wissen**. Sie lernen durch Beobachtung und Unterricht (vorhandene Systeme).
- **Bevölkerungsgrenze** (§15):
  - technisches Entwicklungslimit, konfigurierbar, konservativ (z. B. 80);
  - beim Limit pausieren neue Starts, es wird nichts gelöscht;
  - der Grund wird angezeigt.
- **Gründungsprojekt weiterer Lebensbaum** (§12):
  - genau 50 gültig registrierte Opfer, jedes Wesen zählt nur einmal und nur für ein Projekt;
  - Standort und Ressourcen werden getrennt geprüft, die Gründung ist atomar;
  - Testausführung klar gekennzeichnet; **keine** organisierte oder erzwungene Opferung als Gesellschaftssystem.
- **Abstammung** als Grundgerüst (§13), neue Handlungen (§14), Oberfläche mit Baumfenster (Ressourcen, Keimlinge, Projekte) (§16), Speichern (§17).

**Nicht:** Vererbung und Mutationen (1.7), Tiere als Merkmalsquelle (1.9).

**Abnahme:**
- Prompt 7 §18, Nachwuchsteil;
- Masse und Ressourcen passen zusammen, kein sofortiger Körper;
- Limit pausiert ohne Löschung;
- Opferzählung korrekt, Gründung atomar;
- Speichern mitten in einer Entwicklung;
- Beobachtungslauf über 2 Spieljahre mit Bevölkerungsverlauf als Messwert.

**Leitlinie:** +0 (Fortpflanzung erscheint in der Leitlinie nur zusammen mit späteren Grundlagen).

### Alpha 1.7 – Vererbung und Mutationen (Prompt 7, Teil 2)
**Ziel:** Nachkommen unterscheiden sich sichtbar und funktional. Mutationen haben Nutzen **und** Kosten.
**Quellen:** Prompt 7 §3, §5, §9–11, §13, §16–18; Excel `genetics` (6), `breeding` (2), `body_parts` (80), `components`.

**Muss:**
- **Merkmalsdefinitionen aus der Excel** (Importer erweitern, §5). Nicht unterstützte Merkmale bleiben aus. Aus der unklaren Angabe „20+ / 20−“ wird keine Regel erfunden, stattdessen gilt eine dokumentierte, konfigurierbare Standardverteilung.
- **Vererbung** (§9): Grundbauplan, aufgenommene Merkmale, Auswahlgewichte, Kompatibilität. Ungültige Baupläne werden vor der Geburt abgefangen. Keine unsichtbare Verbesserung.
- **Mutationen** (§10): Blattgröße, Proportionen, Pigment, Gewebe, Energiebedarf, Wachstum. Mit Kosten, mit Rate und mit Entwicklermodus-Auslösung (gekennzeichnet). **Keine** Strahlung als Ursache vor 1.20.
- **Sichtbare Unterschiede** (§11) über `CreatureView` und Animator. Nur Körperformen mit passenden Animationen.
- **Merkmalsaufnahme** über das Wurzelbeet (§7): kompatible biologische Teile; die Herkunftsstruktur für Tiere ist vorbereitet.
- **Abstammungsansicht:** Der Spieler sieht alles, die Wesen nur Wahrgenommenes oder Mitgeteiltes (§13).
- **Anderssein und Fremdteile (D22):** ungewohntes Aussehen bemerken, Bewunderung/Abscheu/Gewöhnung, Selbstbild; Stein, Kupfer, Holz einbauen.

**Abnahme:**
- Prompt 7 §18, Vererbungsteil;
- Mutation wirkt messbar in der Simulation (z. B. größere Blätter → mehr Licht, mehr Wasserbedarf);
- Animationen passen;
- Speichern.

**Leitlinie:** +0.

### Alpha 1.8 – Steinwerkzeuge, Schneiden, Fasern und Werfen; Erfindungs-Chronik
**Ziel:** Der nächste eigene Entwicklungsschritt der Wesen. Dazu gehören gezielt geschlagene Steinwerkzeuge, Schneiden, Schaben, Bohren, Schleifen, Schnüre und Geflechte, Werfen sowie Farbe und Klang. Dazu kommen die **Erfindungs-Chronik** und der **Ideenkatalog** (D4).
**Quellen:** Leitlinien-Zwischenschritte „Werkzeugformen und spanende Bearbeitung“ und „Fasern, Seil und Textil“ (Schnur, Flechten), „Werfen“, aus „Licht, Messen, Zeit, Zeichen“ Farbe und Klang; Prompt 6 (Versuche, Werkzeuge, Wissen), 6B (Arbeitsketten); D1, D4.

**Muss:**
1. **Gezieltes Abschlagen:**
   - Das Bruchmodell wird um Schlagpunkt, Schlagwinkel, Kraft und Gefüge erweitert (muscheliger Bruch bei Feuerstein und Obsidian).
   - Ergebnisse: Abschlag mit Masse, Kantenlänge und Schärfe, Kernstein. Retusche heißt kleine Abschläge an der Kante.
   - **Die Geometrie bestimmt die Funktion** (Schneide, Spitze, Faustkeil), nicht ein Name.
2. **Materialabtrag als Handlungen** mit Abtragsmodell (Härteverhältnis, Druck, Zeit):
   - Schneiden und Schaben (Holz, Rinde, Pflanzen; Fleisch und Haut ab 1.9);
   - Bohren (Drehbewegung);
   - Schleifen und Polieren (Sand, Sandstein, Wasser).
3. **Schnur drehen** aus Fasern, mit Zugfestigkeit. **Flechten:** Korb, Matte, Netz. Der Korb wird **Behälter für Schüttgut** (verbindet 1.4).
4. **Werfen** von Stein, Stock und Speer: Flugbahn und Wucht aus der vorhandenen Physik. Der Speer ist ein Stock mit geschäfteter Spitze.
5. **Farbe** (Ocker mahlen, auftragen) und **Klang** (Trommeln) als Ausdruck. Andere Wesen nehmen ihn wahr; keine Bedeutung vorgegeben.
6. **Problemlöse-Schleife** als eigenes Modul (Abschnitt 9.2):
   - Bedarf → Hindernis → Ideen aus eigenem Wissen, Beobachtung, Analogie oder Modellvorschlag → Versuch → Bewertung → Gedächtnis und Weitergabe;
   - erweitert die Versuche aus Prompt 6 und die Arbeitsketten aus 6B, ohne zweiten Entscheider.
7. **Erfindungs-Chronik** (D4):
   - Erkenner für Leitlinien-Erfindungen auf Basis **tatsächlicher Ergebnisse** (z. B. Faustkeil = beidseitig retuschierter Stein mit langer Schneide);
   - Eintrag mit Wesen, Zeitpunkt und Herkunft (selbst entdeckt / gelernt / Modellvorschlag);
   - **unbekannte neue Verfahren** werden als „eigene Erfindung“ mit Beschreibung des Ablaufs festgehalten; der Spieler darf sie benennen.
8. **Ideenkatalog** (D4):
   - `tools/build_leitlinie.py --json` erzeugt `data/generated/leitlinie/erfindungen.json` (Name, Funktion, Kette, Spielstand);
   - Nutzung 1: Hinweise für Ollama-Versuchs- und Arbeitsanfragen, nur Erfindungen, die im Spiel physikalisch möglich sind;
   - Nutzung 2: Nachschlagewerk für den Spieler;
   - **keine Freischaltung**, Ausführung nur über geprüfte Handlungen.
9. **Leiter (D16):** Holme und Sprossen aus Stäben mit Faserbindung als tragbarer Gegenstand. An eine Wand gestellt verbindet sie zwei Höhen – die Wegsuche bekommt dafür senkrechte Wege (hinauf und hinab, mit Zeit je Block). Damit erreichen Wesen Gruben und Schächte, die tiefer sind als 3 Blöcke (Grabtiefe aus Alpha 1.4), ohne Treppe. Mit den senkrechten Wegen wird die Wegsuche **mehrstöckig** (mehrere Standhöhen je Spalte): Tunnel werden begehbar, kleine Tunnel bleiben für große Körper unpassierbar (Plan 1.4, E13: bis dahin eine Oberfläche je Spalte, Tunnel für keinen Körper begehbar). Eine Strickleiter aus Schnur ist die leichte Variante.

**Abnahme:**
- Abschlag erhält Masse, Schärfe folgt aus der Geometrie, Retusche ändert die Kante;
- Schneiden braucht Härteunterschied;
- Schnur reißt bei Überlast, Korb trägt Schüttgut;
- Wurf trifft nach Physik;
- Chronik erkennt nur echte Ergebnisse;
- Ideenkatalog wirkt nur als Vorschlag (SIMULIERT getestet);
- Beobachtungslauf: eigenständige Entdeckungen als Messwert.

**Leitlinie:** +92, z. B. Kernstein, Faustkeil, Einfacher Schaber, Angespitzter Stock, Trommeln auf Holz.

### Alpha 1.9 – Ökosystem II: Tiere, Jagd, tierische Werkstoffe
**Ziel:** Wildtiere mit eigenem Körper und Verhalten bevölkern die Welt, und Nahrungsketten entstehen. Die Wesen können fliehen, sich verteidigen, jagen und tierische Werkstoffe nutzen.
**Quellen:** Prompt 8 §3–4, §7–10, §15–20 (Schritte 3–4, 9); Excel `species`: 91 Tiere (45 Pflanzen-, 30 Allesfresser, 16 Fleischfresser; Stufen L1–L12) und 15 Pilzwesen; Prompt 7 §7 (Merkmale von Tieren); Leitlinie: Tierische Werkstoffe, Nähen, Kleidung, Bogen.

**Muss:**
1. **Gemeinsame Akteursbasis** für Wesen und Tiere (Körper, Wahrnehmung, Bewegung, Handlungen, ein Entscheider je Akteur). Keine Parallelimplementierung.
2. **Ablauf** (Prompt 8 §20):
   - ein Pflanzenfresser vollständig (Nahrungssuche, Stoffwechsel, Flucht, Fortpflanzung, Tod);
   - dann Allesfresser, dann Fleischfresser;
   - dann alle kompatiblen Excel-Arten (Übersicht „importiert / darstellbar / spielbar“).
3. **Bis zu 10 Entwicklungsstufen** datengetrieben (§9). Fortschritt durch Fressen nur nach tatsächlich verzehrter Menge, Wachstum an Ressourcen gebunden.
4. **Nahrungsketten, Populationsdynamik, Dichte, Revier.** Technische Grenzen sind getrennt von ökologischen, und es gibt **keine heimliche Löschung** (§17).
5. **Fernsimulation:** Tiere außerhalb der aktiven Zonen als Herden oder Populationen mit Position und Bilanz.
6. **Tod und Kadaver** mit realen Teilen: Fleisch, Knochen, Geweih/Horn, Haut/Fell, Sehne, Fett. Zersetzung (1.5) und Aasfresser.
7. **Wesen und Tiere:**
   - Gefahr wahrnehmen, Flucht, Verteidigung;
   - Jagd mit vorhandenen Werkzeugen (Speer, Werfen aus 1.8);
   - Zerlegen durch Schneiden.
8. **Tierische Werkstoffe:**
   - Knochen und Geweih als Werkzeug (Ahle, Nadel, Picke);
   - Haut schaben, Sehne als Schnur;
   - **Nähen**;
   - einfache **Körperhülle** gegen Kälte (1.3).
9. **Bogen:** elastische Energie (Federmodell von Bogenstab und Sehne).
10. **Merkmalsaufnahme von Tieren** über das Wurzelbeet (Prompt 7 §7) mit Herkunft; **Tierteile als Einbau (D22):** Knochen, Horn, Haut über `creature_defaults.json → inlays`, Wesen reagieren darauf wie auf jedes ungewohnte Aussehen; Bisse sind mechanischer Schaden (`Health.damage_part(…, mechanical = true)`).
    **Kupfer und Stein im Baum (D23 a):** Fremdstoffvorrat des Lebensbaums, Einbau in den Nachwuchs aus diesem Vorrat; Verblassen aufgenommener Merkmale ohne lebende Träger.
11. **Pilzwesen** aus der Excel, soweit definiert. Offene Körperformen werden ausdrücklich gekennzeichnet (§3).

**Abnahme:**
- Prompt 8 §21, Tierteil;
- Masse und Energie der Tiere, kein Bissen doppelt;
- Stufen nicht ohne Ressourcen;
- Jagd nach Physik;
- Kadaverteile ergeben die Körpermasse;
- Speichern;
- Leistung mit Tieren und 50+ Wesen.

**Leitlinie:** +47, z. B. Ahle, Knochennadel mit Öhr, Harpune, Fellkleidung, Genähte Kleidung.

### Alpha 1.10 – Feuer
**Ziel:** Feuer wird physikalisch. Es entsteht durch Blitz oder Reibung, braucht Brennstoff und Luft, gibt Wärme und Licht ab, gart Nahrung und kann sich ausbreiten.
**Quellen:** Prompt 12 §3, §6–8, §17 (**vorgezogen**, nur Verbrennung und Oxidation); Leitlinien-Zwischenschritt „Feuer, Ton und eigener Ofen“ (Teil Feuer, Holzkohle); Blitz aus 1.3.

**Muss:**
1. **Verbrennung** als begrenzte Reaktion (Prompt 12 §6):
   - Brennstoff, Zündtemperatur, Abbrandrate, Wärmeleistung, Produkte (Asche, Rauch, Gase);
   - **Atmosphärenreservoir** dokumentiert (§7);
   - vorhandene Materialdaten (`combustion`) nutzen.
2. **Wärmeübertragung** an Nachbarobjekte, Boden und Wesen (Verbrennung, Wärme im Winter). Flamme und Rauch gibt es nur, solange der Prozess läuft (§7).
3. **Natürliches Feuer:**
   - Ein Blitz (1.3) zündet trockenes Material.
   - Ausbreitung nach Trockenheit und Wind mit Grenzen, Regen löscht.
   - **Wesen können Feuer zuerst in der Natur beobachten** (organischer Anlass).
4. **Feuer nutzen:** Glut tragen (Behälter), unterhalten (nachlegen), Feuerstelle.
5. **Feuer machen:**
   - Feuerbohrer: Reibungswärme an Holz, Arbeit nötig;
   - Schlagfeuer mit Feuerstein und Pyrit (Pyrit wird in der Geologie ergänzt).
6. **Garen und Rösten:**
   - Nahrung ändert Eigenschaften (Verdaulichkeit, Haltbarkeit);
   - Wasser erhitzen mit heißen Steinen.
7. **Licht** in der Nacht (Wahrnehmung), **Wärme** als Kälteschutz.
8. **Holzkohle:** Verkohlen unter Luftabschluss (abgedeckte Grube), Ausbeute und Brennwert dokumentiert.
9. **Gefahr:** Verbrennungen (vorhandenes Schadensmodell), Brand von Bauwerken und Pflanzen.

**Nicht:** Ofen mit Luftzufuhr (1.13), Metallverhüttung (1.15), allgemeines Reaktionssystem über Verbrennung und Oxidation hinaus.

**Abnahme:**
- Prompt 12 §21, Verbrennungsteil: Verbrauch, Ende ohne Voraussetzungen, Energie, Produkte;
- Blitz zündet nur trockenen Brennstoff;
- Ausbreitung begrenzt, Regen löscht;
- Reibungsfeuer braucht Arbeit;
- Garen ändert Nahrung;
- Holzkohle-Ausbeute;
- laufende Feuer im Spielstand.

**Leitlinie:** +34, z. B. Feuer nutzen, Glut tragen, Feuerstelle, Feuerbohren, Schlagfeuer, Fackel.

### Alpha 1.11 – Zähmung, Zucht, Landwirtschaft, Haltbarmachen (Prompt 8, Teil 3)
**Ziel:** Wesen gewöhnen Tiere an sich, züchten sie, nutzen Lasttiere, säen und ernten. Eine sesshafte Lebensweise wird möglich.
**Quellen:** Prompt 8 §10–14, §16, §20 (Schritte 5–8, 10); Leitlinie: Trocknen, Räuchern, Gerben, Öl und Fett.

**Muss:**
- **Gewöhnung und Zähmung** (§11): Vertrauen des Tiers, Futter, Annäherung, Rückschläge.
- **Zucht über Generationen** (§10): Merkmale der Arten aus 1.9, Auslese durch die Wesen.
- **Erste praktische Tiernutzung** (§12):
  - Lasttier mit Tragegeschirr;
  - Handlungen `attach_carrying_gear`, `load_animal`, `unload_animal`, `feed_animal`, `approach_animal`.
- **Landwirtschaft** (§13):
  - Handlungen `collect_seed`, `prepare_soil`, `sow_seed`, `water_plant`, `harvest_part`, `transport_harvest`;
  - Säen verbraucht echte Samen;
  - Bewässern braucht Wasser und ein Gefäß (Korb mit Abdichtung, Haut; Keramik ab 1.13);
  - Felder entstehen nur durch Handlungen.
- **Verbindung zum Lebensbaum** (§16).
- **Begrenzte Planung und Wissen** (§14): Erfolge lernen und unterrichten, Ollama nur über geprüfte Handlungen.
- **Haltbarmachen:**
  - Trocknen an Luft und Sonne, Räuchern am Feuer (1.10), Haltbarkeit messbar;
  - Gerben (Haut + Gerbstoff oder Rauch);
  - Fett auslassen, Öl pressen.
- **Gären und Mikroben (D19):** Hefen und Milchsäurebakterien als Population ohne Krankheit (Stufe B), wandeln Zucker
  in Alkohol, Säure und Gas – Sauerteig, Bier, Wein, Essig, Käse; Temperatur bestimmt die Geschwindigkeit; Verderb
  durch fremde Mikroben. Erreger mit Krankheit erst in 1.29.
- **Salz (D19):** Salzsieden aus Meer- oder Solewasser (Energie gebucht), Steinsalz (Generator-Version 3, siehe
  `docs/planung_alpha_1_24_bis_1_33.md` Anhang B); Einsalzen verlängert die Haltbarkeit.
- **Wachs (D19):** Wildbienen (Tiere aus 1.9) und Imkerei; Bienenwachs (Schmelzpunkt rund 62 °C) für Kerzen,
  Wachstafeln und den Guss in verlorener Form (1.15).

**Abnahme:**
- Prompt 8 §21: Zähmung, Lasttier, Landwirtschaft;
- kein globaler Freischalter;
- Zucht verändert die Population messbar;
- Vorräte verderben ohne Haltbarmachen schneller;
- Speichern.

**Leitlinie:** +138 (Stand D19), z. B. Ackerbau, Saatgut auswählen, Hund als Begleiter, Räuchern, Trockengestell, Samen ausklopfen, Sauerteigbrot, Bier, Käse, Salzsieden, Bienenhaltung.

### Alpha 1.12 – Siedlungen und gemeinsames Bauen (Prompt 9); Hebel; Spinnen und Weben
**Ziel:** Aus wiederholter Nutzung entstehen Orte, Lager und Bauten. Wesen planen gemeinsam, teilen Arbeit, beanspruchen Besitz und tauschen.
**Quellen:** Prompt 9 vollständig (§1–20); Prompt 12 §11 (**Hebel vorgezogen**); Leitlinie: Spinnen und Weben.

**Muss:**
- **Prompt 9 §2–19:**
  - Orte und Siedlungsbildung ohne allwissende Bewertung;
  - Vorratshaltung;
  - Bauen aus echten Materialien: Holz, Stein, Lehm und Erde (1.4), Fasern, Häute;
  - Gebäudenutzung: Schutz vor Regen und Kälte aus 1.3 messbar;
  - Bauplanung, gemeinsame Projekte, Aufgabenkoordination, Arbeitsteilung und Fähigkeiten;
  - Besitzansprüche, Tausch, Kommunikation mit Ollama, Lastentiere.
- Die vorhandenen Module aus 6B (Lager, Baustelle „Steinreihe“) werden **erweitert, nicht ersetzt**.
- **Hebel und Schlitten** für schwere Lasten: Kraftverstärkung über Hebelarm, Gleitreibung. Rollen und Rad kommen erst mit 1.18.
- **Spinnen** (Spindel) und **Weben** (einfacher Webrahmen) aus Fasern und Wolle. Textil mit Fläche, Masse und Festigkeit.

**Abnahme:**
- Prompt 9 §19;
- Hebelgesetz (Kraft × Arm);
- Schlitten senkt die nötige Kraft;
- Textil trägt Last bis zum Reißen;
- Siedlung entsteht nur aus tatsächlicher Nutzung (Beobachtungslauf).

**Leitlinie:** +151, z. B. Stock als Hebel, Stangenhütte, Grubenhütte, Speerschleuder.

### Alpha 1.13 – Ton, Keramik und eigener Ofen
**Ziel:** Wesen formen und brennen Ton, bauen Öfen mit Luftzufuhr und **schmelzen Kupfer selbst**. Der Testofen wird im normalen Spiel ersetzbar.
**Quellen:** Leitlinien-Zwischenschritt „Feuer, Ton und eigener Ofen“; Prompt 6/6B (Schmelzen, Gießen, Tiegel, Gussform); Prompt 12 §6 (Kalkbrennen als begrenzte Reaktion).

**Muss:**
- **Ton gewinnen** (1.4). **Plastisches Formmodell:** Wassergehalt, Formbarkeit, Wulst- und Plattentechnik.
- **Trocknen** mit Schwund und Rissgefahr.
- **Brennen:**
  - Temperatur und Zeit bestimmen die Keramik (Festigkeit, Porosität);
  - erst Grubenbrand, dann Töpferofen mit getrennter Brennkammer.
- **Töpferscheibe** (Drehen).
- **Keramikgefäße** zum Kochen, Lagern und für Wasser (sie dienen auch der Bewässerung aus 1.11).
- **Eigene Tiegel und Gussformen.**
- **Ofen mit Luftzufuhr:**
  - Blasrohr und Blasebalg (Leder aus 1.9) bringen über 1.100 °C;
  - damit **Kupfer schmelzen und gießen im normalen Spiel**.
- **Kalk brennen** → Kalkmörtel. **Lehmziegel und gebrannte Ziegel.**
- **Glas (D19):** Quarzsand (1.4) mit Flussmittel (Pottasche aus Asche) und Kalk im Ofen mit Luftzufuhr schmelzen;
  Glasperlen, Glasur auf Keramik, später Glasblasen; Glas als Material mit Quelle (Dichte, Schmelzbereich,
  Sprödigkeit, Durchsichtigkeit). Grundlage für Optik (1.24) und Glühlampen (1.28).
- **Auszüge (D19):** in Keramikgefäßen auskochen und einweichen – Farbstoffe aus Pflanzen (Ökosystem 1.5), Öl
  pressen, Gerbstoffe für 1.11, Gift als Wirkstoff (Wirkstoffe aus 1.5).
- Der Testofen bleibt nur im Testbereich, unverändert.

**Abnahme:**
- Brennergebnis hängt von Temperatur und Zeit ab;
- ungebrannte Gefäße weichen im Wasser auf, gebrannte halten;
- Ofentemperatur nur mit Luftzufuhr über dem Schmelzpunkt von Kupfer;
- Kupferguss im normalen Spiel: gezielter Test plus Beobachtungslauf als Messwert;
- Kalkbilanz.

**Leitlinie:** +135 (Stand D19), z. B. Tongefäß, Grubenbrand, Töpferofen, Kochgefäß über dem Feuer, Backofen aus Lehm, Glasperle, Glasur, Glasblasen, Färben mit Pflanzen, Öl pressen.

### Alpha 1.14 – Gemeinschaften, Regeln, Religion, Konflikte (Prompt 10)
**Ziel:** Gemeinschaften, Regeln, Führung, religiöse Deutung, Rituale, Konflikte und Abspaltungen entstehen aus Interaktionen. Es gibt keine vorgegebene Geschichte.
**Quellen:** Prompt 10 vollständig (§1–21); Leitlinie: Wunden versorgen, Hygiene.

**Muss:**
- **Prompt 10 §2–20:**
  - Gemeinschaften, Wissensverbreitung, gemeinsame Regeln, Führung und Macht;
  - Religion und Deutung göttlicher Eingriffe (verbindet das Göttermenü), Rituale und Opfergaben;
  - Unterschiede, Vorurteile, Solidarität – aufbauend auf der Haltung zu Einzelnen aus 1.7 (D22, `AppearanceSystem`): die Gruppeneinstellung geht in den ersten Eindruck ein, kein zweites System;
  - Ehrlichkeit, Irrtum, Täuschung (bisher bewusst nicht umgesetzt; jetzt nach §11);
  - Konflikte und Deeskalation;
  - **Einfluss, eigene Linie, Opferung und Rückkehr zum Ursprung (D23 b–d):** aus Anerkennung wächst Einfluss, aus der eigenen Haltung ein Ziel für die Nachkommen; Durchsetzung nur über wirklich ausgeführte Handlungen, mit Widerspruch, Flucht, Gegenwehr und Abspaltung;
  - Gefangenschaft und Zwangszustände nur nach §13–14;
  - Abspaltungen, Verbindung zur Baumgründung (§16, Prompt 7 §12).
- **Fürsorge:**
  - Wunden reinigen, abdecken und schonen; die Heilwirkung kommt aus dem Gesundheitsmodell;
  - einfache Hygiene (Abfall- und Wasserplätze getrennt);
  - **einfache Eingriffe (D19):** Splitter entfernen, Wunde nähen (Nähen aus 1.9), Zahnbohrung, Trepanation – mit
    Werkzeugen aus 1.8 am Körpermodell der Wesen, mit Risiko und ohne Wunderheilung;
  - **Fremdteile selbst einbauen (D22):** Einbau und Ausbau aus 1.7 als Eingriff der Wesen, mit Risiko;
  - Krankheiten gibt es bisher **nicht**, wird gekennzeichnet (Erreger, Diagnose und Impfen kommen mit 1.29).

**Abnahme:** Prompt 10 §20; Heilwirkung messbar und ohne Wunderheilung.

**Leitlinie:** +152 (Stand D19), z. B. Rangordnung, Gegenseitige Pflege, Gemeinsame Abwehr, Wunde mit Harz verschließen, Wunden auswaschen, Trepanation.

### Alpha 1.15 – Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau
**Ziel:** Vom Erz zum Metall und zur Legierung. Wesen erkennen Erz, bauen es ab, verhütten es mit Holzkohle, legieren Bronze und gießen Werkzeuge, auch **Abbauwerkzeuge**.
**Quellen:** Leitlinien-Zwischenschritt „Erz und Legierungen“; Prompt 12 §5–6 (Material- und Reaktionsdefinitionen, **vorgezogen für die Reduktion**); Weltarchitektur (Bergbau, Stollen); Wunsch des Nutzers „Steinhammer → Schmelzen → Legieren → Abbauwerkzeuge“.

**Muss:**
- **Erzarten** aus 1.4 nutzbar: Malachit, gediegenes Kupfer, Kassiterit (Zinnerz), Bleiglanz, gediegenes Gold und Silber.
- **Aufbereitung:** zerkleinern, waschen, rösten.
- **Verhüttung** als begrenzte Reaktion: Reduktion mit Holzkohle (1.10) bei Ofentemperatur (1.13), Schlacke. Stoff- und Energiebilanz.
- **Zinn gewinnen.** **Legieren:** Mischschmelze Kupfer + Zinn → Bronze. Die Eigenschaften folgen dem Anteil (Härte, Schmelzpunkt, Gießbarkeit).
- **Zweiteilige Gussformen**, Kaltverfestigen, Glühen.
- **Metallwerkzeuge:** Beil, Meißel, Messer, **Pickel**. Der Pickel baut hartes Gestein physikalisch schneller ab als Geweih (Härte, Schneide; 1.4).
- **Bergbau** mit Stollen und Abstützung (1.4), Feuersetzen (1.10).
- **Mehrstöckige Wegsuche** (aus 1.8 hierher verschoben, Plan 1.8 S13): mehrere Standhöhen je Spalte, Stollen und Tunnel begehbar, kleine Tunnel für große Körper unpassierbar; Leiterwege (1.8) und Treppen (1.4) bleiben Verbindungen zwischen Standhöhen.
- **Messing (D19):** Zementation – Kupfer mit Zinkerz (Galmei, neue Lagerstätte im Kalkstein) und Holzkohle im
  geschlossenen Tiegel; reines Zink erst mit der Destillation (1.25).
- **Löten (D19):** Weichlot aus Zinn und Blei (Schmelzbereich rund 180–250 °C), Hartlot; stoffschlüssige Verbindung
  als Verbundart im Konstruktionssystem.

**Abnahme:**
- Stoff- und Massenbilanz der Verhüttung;
- kein Metall ohne Erz, Holzkohle und Temperatur;
- Legierungsanteil bestimmt die Eigenschaften;
- Pickel schneller als Geweihpicke;
- Speichern;
- Entwicklungslinie Steinhammer → Bronzepickel im Beobachtungslauf als Messwert.

**Leitlinie:** +83 (Stand D19), z. B. Kupferverhüttung, Schlacke abtrennen, Arsenkupfer, Goldwaschen, **Bronzepickel**, Messingherstellung mit Galmei, Glasfenster in Bleiruten.

### Alpha 1.16 – Zeichen, Zählen, Maße, Schrift und Bücher (Prompt 11)
**Ziel:** Wesen halten Wissen außerhalb des Gedächtnisses fest. Zählen, Maße und Kalender werden möglich.
**Quellen:** Prompt 11 vollständig (§1–24); Leitlinie: Messen, Tinte; Himmelsmodell aus 1.3.

**Muss:**
- **Prompt 11 §2–23:**
  - Markierungen, Zeichensysteme, Lesen lernen;
  - Schreibträger: Holz, Stein, Ton (1.13), Rinde, Haut;
  - Dokumente, Bücher, Abschreiben mit Quellen, Unterricht;
  - Wissenssammlungen, Verlust und Wiederentdeckung, Weiterentwicklung von Verfahren, Beschädigung.
- **Zählen:** Kerbholz, Zahlzeichen.
- **Messen:** Längenmaß, Balkenwaage (Hebel aus 1.12), Gewichte.
- **Kalender** als Aufzeichnung beobachteter Himmelsregeln (1.3). Er ist nicht vorgegeben.
- **Papier (D19):** Pflanzenfasern (Prompt 6, Ökosystem 1.5) einweichen, zerstampfen, schöpfen, pressen, trocknen;
  Papyrus aus Schilf, Pergament aus Haut (1.9); Papier als Material mit Quelle (Flächengewicht, brennbar, zerfällt
  nass). Der billigere Schreibträger macht Bücher und Abschriften häufiger – **Wissen entsteht weiter nur durch Lesen**.

**Abnahme:**
- Prompt 11 §23;
- Waage vergleicht Massen korrekt;
- Kalenderaufzeichnung stimmt mit dem Himmelsmodell überein, wenn sie richtig beobachtet wurde, sonst bleibt sie falsch;
- kein Wissen durch Nähe zu einem Buch.

**Leitlinie:** +307 (Stand D19; allein Papier gibt 177 frei), z. B. Kerbholz, Mondphasen verfolgen, Felsgravur, Zählsteine, Stempelsiegel, Kodex, Papiermacherei, Wasserzeichen, Doppelte Buchführung, Ingenieurzeichnung.

---

## 7. Ausblick 1.17 – 1.33
Grob geplant (1.17–1.23); für 1.24–1.33 gibt es seit D19 eine ausführliche **Bauvorlage** `docs/planung_alpha_1_24_bis_1_33.md` (Ziel, Grundlagen, Vorhandenes, Muss, Abnahme, Erfindungen, Risiken, neue Materialien, Lagerstätten, Module, Abhängigkeiten). Detailplanung je Version wie immer in `docs/plan_alpha_1_N.md`. Die Reihenfolge darf sich nach den Erfahrungen bis dahin ändern.

| Version | Inhalt | Quelle | +Leitlinie |
|---|---|---|---|
| **1.17 Große Welt II** | **Weltkarte** (Makrokarte: Kontinente, Klimazonen, Biome, Meere; verschiedene Breiten → verschiedene Jahreszeiten), **mehrere Regionen/Karten** mit Übergängen, Reisen und Wanderung von Wesen und Tieren zwischen Regionen, Fernsimulation ganzer Regionen, Regionenwahl in der Oberfläche; **Wasserwege**: Auftrieb, Floß, Einbaum, Paddel; **Inselwelt (D13):** jede Region ist eine Insel im Meer (Karte „Insel“ seit 1.3), mehrere Inseln mit eigenem Spielstand – auch später begonnene –, Wechsel zwischen den Inseln, Handel und Kampf zwischen Inseln, nur die bespielte Insel wird genau gerechnet (mehr Bevölkerung ohne mehr Rechenlast); vorher klären: Fairness bei sehr verschiedenem Entwicklungsstand; **Segeln (D19):** Segel aus Stoff (1.12) nutzt den Wind des Wetters (1.3), Kraft gegen Rumpf und Kiel, Kurs gegen den Wind begrenzt | D3, Weltarchitektur §13, Abschnitt 8 | +27 |
| 1.18 Mechanik II | Rollen, Rad und Achse, Wagen, Winde und Flaschenzug, gekoppelte Drehsysteme; **Fahrstuhl (D16):** Korb oder Plattform am Seil mit Winde und Flaschenzug für Schächte – trägt Wesen und Lasten senkrecht | Prompt 12 §11 | +50 |
| 1.19 Eisen und Stahl | Eisenerz, Rennofen, Luppe, Warmschmieden, Aufkohlen, Härten; **Draht ziehen (D19)** durch einen Ziehstein aus gehärtetem Stahl (Kupfer- und Eisendraht, Kettenhemd; Leitungen für 1.28) | Leitlinie | +199 |
| 1.20 Strahlung und Elektrik | Strahlungsquelle, Abschirmung, biologische Folgen (dann auch Mutationen durch Strahlung), Gleichstromkreise, Bauteile, Gefahren | Prompt 12 §9–10, §12–14 | +33 |
| 1.21 Gesamtaudit I (Zwischenaudit) und Export | Seit D19 das **Zwischenaudit**; das Schlussaudit ist 1.33. Funktionsaudit, Hauptszene, Langzeitläufe (≥ 1 h mit 50 Wesen), Balance, Leistungsstufen 100/250/500/1.000 Wesen, Ollama-Abschlussprüfung, **Windows-Export**, ehrliche Versionsbezeichnung | Prompt 13 | 0 |
| 1.22 NSES 1.0 – Nocterion-Standards (D14) | Das Programm auf den Stand **NSES 1.0** von Nocterion Technology S.L. bringen. Standards 00–12: 00 Master Development Protocol, 01 Architektur (jede Nutzerfunktion, jeder Grunddienst und jede Engine in einer eigenen Einheit mit einem einzigen öffentlichen Einstieg, Modulregister, Architekturtest), 02 Handover (`docs/RULEBOOK.md`, `HANDOVER.md`, `HANDOVER-READER.md`, `FUTURE-PLANNER.md`, `config/roadmap.json`), 03 GitHub, 04 Qualität, 05 Daten, 06 Integration, 07 Performance, 08 UI/UX, 09 Lizenzierung (über Nocterion ID), 10 Updates, 11 Distribution, 12 Release. Zusätze: 13 Kern auf dem Server, 14 Webseite absichern, 15 Code vereinfachen, 16 Deslop, 17 Stille Fehler aufspüren, 18 Python sauber und modern, 19 Tests mit Aussage. **Ablauf wie im Prompt:** zuerst Ausgangsstand sichern und Basistests (00, Abschnitt 1), dann die Auswahltabelle 01–19 mit Empfehlung (jetzt, später, nicht anwendbar) und genau eine Frage an den Nutzer, welche Nummern umgesetzt werden; **01 und 02 sind Pflicht**; nicht gewählte Nummern werden nicht eingebaut. Anwendbarkeit auf ein Godot-Spiel (z. B. 18 nur für die Python-Werkzeuge, 13/14 nur bei Server- oder Web-Anteil) wird dort geprüft und begründet, nicht hier vorweggenommen | Prompt 14 | 0 |
| 1.23 Grafik und Animation (D14) | Titel vom Nutzer vorgegeben, **Inhalt legt der Nutzer noch fest.** Gesammelte Kandidaten aus offenen Punkten (Vorschläge, nicht bestätigt): Aussehen von Himmel, Wetter und Meer auf einer Grafikkarte; Fernsicht wirkt blass; Strand und Gesteine mit eigenem Aussehen; Bewegungen der Wesen als bewegte Bilder prüfen und verbessern (Graben, Tragen, Bauen); Blöcke besser erkennbar (D12: der Eindruck „Blöcke zu groß“ kam aus den Übersichtsbildern) | Nutzer (19.12.2026) | 0 |
| **1.24 Optik, Druck, Uhren und Navigation** (D19) | Linse, Spiegel, Brennglas, Lupe, Fernrohr, Mikroskop als Instrumente mit berechneten Kennwerten; Linsen schleifen; Pendel und Hemmung, Uhren mit Gangfehler; Holzschnitt, bewegliche Lettern, Druckerpresse; Navigation nach Sonne und Sternen, Breitenbestimmung, Seekarten | Bauvorlage Abschnitt 5 | +98 |
| **1.25 Chemie und Baustoffe** (D19) | Reaktionssystem mit Stoffmengen und Reaktionswärme (erweitert Verbrennung und Verhüttung), Stoffe in Gefäßen, Destillieren, Säuren und Laugen, Seife, Zement und Beton (Bodenart Beton), Zink und Quecksilber, Elektrolyse, Mineraldünger fürs Ökosystem; keine Sprengstoff- oder Giftrezepte | Bauvorlage Abschnitt 5 | +100 |
| **1.26 Wasser- und Windkraft, Hydraulik, Vakuum, Walzen** (D19) | Antriebsstrang (Welle, Riemen, Zahnrad), Wasserrad aus Durchfluss und Fallhöhe, Gezeitenmühle, Windmühle nach Windstärke, Pumpen, Schleusen, Wasserturm, Luftdruck als Weltgröße, Barometer, Vakuumpumpe, Walzwerk | Bauvorlage Abschnitt 5 | +77 |
| **1.27 Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas** (D19) | Lagerstätten (Generator Version 3), Kessel mit Dampfdruck nach Temperatur, Dampfmaschine mit Kondensator, Turbine, Koks, Erdöl-Destillation, Verbrennungsmotor, Fahrzeuge auf Wegen und Schienen, Brenngas, Kältemaschine, CO₂ gebucht | Bauvorlage Abschnitt 5 | +110 |
| **1.28 Elektrotechnik II** (D19) | Magnetit, Erdmagnetfeld und Kompass, Elektromagnet, Generator und Elektromotor, Stromnetz als Graph mit Verlusten, Transformator, Kautschuk und Gummi (neue Pflanze), Glühlampe, Akkus, Aluminium durch Elektrolyse, Funk zwischen Wesen | Bauvorlage Abschnitt 5 | +95 |
| **1.29 Krankheiten und Medizin** (D19) | Erreger als abstraktes Modell (erfundene Typen, keine realen Krankheiten), Ansteckung über Kontakte, Immunität, Impfen mit Risiko, Diagnose mit Messgeräten und Mikroskop, Quarantäne; Schalter je Karte | Bauvorlage Abschnitt 5 | +17 |
| **1.30 Elektronik, Rechnen und Netze** (D19) | Röhre, Diode, Transistor (Kennlinien), reines Silizium, Logikgatter, kleiner Rechner im Spiel mit festem Rechenbudget, Programme der Wesen in ihrer Zeichensprache, Datennetze, lernendes System im Spiel (kein echtes Sprachmodell), Roboter über die Handlungsausführung, Solarzelle, Kunststoff, Faserverbund; in Teilversionen bauen | Bauvorlage Abschnitt 5 | +341 |
| **1.31 Biotechnik** (D19) | Kulturen und Nährboden, Antibiotika aus Pilzen, Resistenz, Erbgut lesen und gezielt ändern (zuerst Pflanzen und Mikroben), Pflanzenzüchtung im Labor mit Ökosystem-Bilanz; keine Erreger verstärken | Bauvorlage Abschnitt 5 | +97 |
| **1.32 Hochtechnologie und Raumfahrt** (D19) | Fliegen (Auftrieb, Gleiter, Luftschiff, Flugzeug), Raketen nach der Raketengleichung (keine Treibstoffrezepte), abstrakte Bahnschicht mit Satelliten, Kernspaltung nur als Kraftwerk mit Regelung und Abschirmung, Fusion, Nano und Quanten als Kennwerte | Bauvorlage Abschnitt 5 | +129 |
| **1.33 Schlussaudit, Balance, Leistung, Export** (D19) | Funktionsaudit aller Module, Langzeitläufe über viele Spieljahre mit Nachwuchs, Balance je Zeitalter, Leistungsstufen bis 1.000 Wesen mit Maschinen und Geräten, alle Spielstände ab 1.1 laden, Chronik der selbst gemachten Erfindungen, Windows-Export | Prompt 13 (erneut), Bauvorlage | 0 |

Damit ist **jede Grundlage der Leitlinie eingeplant**: nach 1.32 wären 2.661 der 2.680 Erfindungen (99,3 %) physikalisch möglich; nur die 19 Einträge zum Sprengen bleiben nach der Projektregel „nie“. Möglichkeiten, keine Ziele – entdecken müssen die Wesen alles selbst. Je später das Zeitalter, desto mehr Bauteil- und Funktionsmodelle statt voller Physik (Bauvorlage, Regel 4.3).

## 8. Zielarchitektur: Modularisierung und große Welten
### 8.1 Ziele
1. Neue Systeme (Klima, Ökologie, Feuer, Siedlungen …) werden als **Module** ergänzt, ohne bestehende umzubauen.
2. Die Welt kann **beliebig groß** werden, bis zur Weltkarte mit mehreren Regionen. Voll aufgelöst ist nur, was gerade gebraucht wird.
3. Der Spielstand ist **je Modul versioniert**. Alte Stände bleiben ladbar.
4. Leistung ist **je Modul messbar**.

### 8.2 Schichten
| Schicht | Inhalt | Regel |
|---|---|---|
| Kern | Simulationsuhr, Kalender (1.3), IDs, Ereignisse, Modulregister, Zufallsströme, Einstellungen | kennt keine Spielinhalte |
| Welt | Weltkarte → Region → Chunk, Generator, `WorldAccess`, Wasser, Geologie, Navigation | **einziger** Zugriff auf Gelände |
| Simulation | Module: Klima, Ökologie (Pflanzen, Tiere), Leben, Geist, Soziales, Kommunikation/KI, Technik und Reaktionen, Arbeit, Siedlung, Gemeinschaft, Schrift, Göttermenü | Module reden über Ereignisse und Abfragen, nicht über fremde interne Felder |
| Akteure | gemeinsame Basis für Wesen und Tiere: Körper, Wahrnehmung, Bewegung, Handlungen | ein Entscheider je Akteur |
| Darstellung | Chunk-Netze, Fern-LOD, Akteur-Ansichten, Himmel, Wetter, Oberfläche | liest nur Zustand |
| Speichern | Kopf + Abschnitte je Modul + Chunk-Deltas je Region | Migration je Abschnitt |
| Daten | `data/materials`, `data/maps`, `data/config`, `data/generated/*` | Handgeschriebenes und Erzeugtes getrennt |

### 8.3 Modulvertrag (Entwurf, wird in 1.1 festgelegt)
```gdscript
class_name SimModule extends RefCounted
var id: String                      # eindeutig, z. B. "ecology.plants"
var depends_on: Array[String] = []  # Reihenfolge ergibt sich daraus
var tick_hz := {"A": 0.0, "B": 2.0, "C": 0.2}   # 0 = jedes Simulationsbild
func setup(ctx: LifeContext) -> void: pass
func tick(dt: float, zone: int) -> void: pass   # Zone A/B/C (8.6)
func save_section() -> Dictionary: return {"v": 1}
func load_section(d: Dictionary) -> void: pass   # inkl. Migration der Abschnittsversion
func metrics() -> Dictionary: return {}          # Zeit je Tick, Objektzahlen
```
Das Register prüft Abhängigkeiten (Zyklen = Fehler), ruft in fester Reihenfolge auf und misst die Zeit je Modul. Spielszene und Tests nutzen **denselben** Pfad wie heute `LifeSimulation`.

### 8.4 Welt: Weltkarte → Region → Chunk
- **Weltkarte** (ab 1.17): grobes Raster (Vorschlag 1 Feld = 256 m) mit Höhe, Klima, Biom und Meer. Sie definiert, wo Regionen liegen.
- **Region** = eine spielbare Karte:
  - aus einer Kartenvorlage oder als Ausschnitt der Weltkarte;
  - Zellgröße fest je Welt (0,5 m oder 0,25 m nach Messung in 1.2), eigener Ordner im Spielstand.
- **Chunk** = Würfel aus Zellen (Vorschlag 32³), kompakt gespeichert, nur bei Bedarf geladen.
- **Koordinaten:** `(Region-ID, Zelle als Vector3i)`. Weltmeter = Regionsursprung + Zelle × Zellgröße. Kein Teil des Spiels nimmt eine feste Kartengröße an.
- **`WorldAccess`** (Entwurf):
  - Abfragen: `is_loaded(cell)`, `material_at(cell)`, `is_solid(cell)`, `surface_height(x, z)` (auch ungeladen, aus dem Höhenfeld), `water_at(cell)`, `raycast(from, to)`;
  - Änderungen: `set_material(cell, mat, ursache)` als einziger Schreibweg, mit Ereignis, Mesh-Auftrag, Navigation, Abstützung, Wasser.
- **Kartenvorlage** `data/maps/<id>.json` (Entwurf):
```json
{
  "schema_version": 1, "id": "waldtal", "name": "Waldtal",
  "cell_size_m": 0.5, "size_m": [144, 48, 144], "seed": 12345, "generator_version": 1,
  "latitude_deg": 50, "sea": false,
  "biomes": {"Wald": 0.45, "Wiese": 0.25, "Seeufer": 0.15, "Berg": 0.1, "Pilzwald": 0.05},
  "start_area": {"biome": "Wiese", "near_water": true, "radius_m": 6},
  "geology_profile": "mitteleuropa_einfach"
}
```
- **Generator-Pipeline**, deterministisch aus `(Weltstartwert, Generatorversion, Region, Chunk)`: Höhe → Biome → Geologie (1.4) → Gewässer → Startvegetation → Startgebiet. Eine neue Generatorversion gilt nur für **neue** Welten oder neue, noch nie erzeugte Bereiche. Das wird dokumentiert.

### 8.5 Streaming und Darstellung
- **Ladezonen** um die Kamera und um aktive Akteure, mit Vorladen in Blickrichtung. Beim Entladen werden geänderte Chunks gespeichert.
- **Hintergrundaufträge** (`WorkerThreadPool`) für Generierung und Netze. Szenenbaum und Physik werden nur im Hauptthread mit Budget je Bild geändert. Aufträge sind priorisiert (sichtbar und nah zuerst).
- **Fern-LOD:** vergröberte Netze oder Höhenfeld-Netze bis zur Sichtweite. Kollision gibt es nur in geladenen Chunks.

### 8.6 Simulationszonen
| Zone | Wo | Was läuft | Takt |
|---|---|---|---|
| A aktiv | um die Kamera und um laufende kritische Vorgänge (Kampf, Feuer, Geburt, Bau) | alles in voller Auflösung | jedes Simulationsbild |
| B nah | geladene Chunks außerhalb von A | Akteure, Pflanzen, Wasser ohne Darstellung | 1–4 Hz |
| C fern | nicht geladene Bereiche und Regionen | Bestands- und Bilanzmodelle: Biomassefelder, Herden, Tagesabläufe der Wesen als Zeitblöcke | 0,1–1 Hz |

**Regeln:**
- gleiche Zeit-, Stoff- und Energiebilanz in allen Zonen;
- Übergänge C→B→A werden deterministisch rekonstruiert;
- kritische Vorgänge heben die Zone an;
- **nichts verschwindet außerhalb der Kamera** (Weltarchitektur §13, Prompt 13 §10).

### 8.7 Navigation
- Hierarchisch:
  - Chunk-Graph mit Portalen für lange Wege, lokales A* innerhalb der Chunks;
  - Körpergrößenklassen (klein, mittel, groß);
  - Wegkosten (Steigung, Wasser, bekannte Gefahr).
- Nach Terrainänderungen nur betroffene Chunks neu berechnen.
- **Wesen planen nur über bekanntes Gebiet** (Erkundungswissen, 1.2). Unbekanntes wird erkundet.

### 8.8 Spielstand (Format 6)
```
saves/<name>/meta.json             Kopf: format_version 6, game_version, Startwert, Generatorversionen, Definitions-Fingerabdruck
saves/<name>/modules.json          Abschnitte je Modul {"<modul-id>": {"v": n, ...}}
saves/<name>/regions/<id>/chunks/  nur geänderte Chunks (komprimiert)
saves/<name>/regions/<id>/far.json Zustand der Fernsimulation (Biomassefelder, Herden …)
```
Beim Laden wird jeder Abschnitt einzeln von seiner Version auf die aktuelle migriert. Vorher wird das Original gesichert. Für jede Version gibt es Prüflinge aus echten Spielständen (`tests/fixtures/`). Die Migration 5→6 überführt die heutige Einzeldatei.

### 8.9 Leistungsziele (Richtwerte, in jeder Version gemessen)
| Profil | Ziel |
|---|---|
| GTX 1660 Ti, 1080p, Standardkarte, 50 Wesen + Ökosystem | ≥ 30 Bilder/s; Simulation ≤ 8 ms je Bild bei 1×; Arbeitsspeicher ≤ 4 GB; Laden ≤ 30 s |
| RTX 3080 | größere Sichtweite, größere Karten (Messung) |
| Bevölkerung | 50 Standard; 100/250/500/1.000 nur als getestete Profile (Prompt 13 §10) |

Gemessen wird auf dem PC des Nutzers (Messszene ab 1.2). Die Arbeitsumgebung der KI misst nur Simulationszeiten ohne Grafikkarte.

### 8.10 Wohin die heutigen Teile wandern (1.1)
| Heute | Ziel |
|---|---|
| `scripts/world/voxel_data.gd`, `voxel_chunk.gd`, `world_generator.gd`, `voxel_world.gd`, `water_system.gd`, `support_system.gd`, `navigation_service.gd` | Welt-Schicht hinter `WorldAccess`; Generator als Pipeline |
| `scripts/world/life_simulation.gd`, `life_context.gd` | Kern-Simulationspfad mit `ModuleRegistry` |
| `scripts/world/day_night_system.gd` | Modul Zeit/Himmel (wird in 1.3 zum Kalender- und Himmelsmodul) |
| `scripts/ecology/*` | Modul Ökologie (wird in 1.5/1.9 ausgebaut) |
| `scripts/agents/*`, `scripts/biology/*` | Akteursbasis (in 1.9 gemeinsam für Tiere) |
| `scripts/mind/*`, `scripts/social/*`, `scripts/ai/*`, `scripts/technology/*`, `scripts/settlement/*`, `scripts/god/*` | je ein Modul oder eine Modulgruppe, Inhalt unverändert |
| `scripts/persistence/*` | Speicherformat 6 mit Abschnitten |
| `scripts/rendering/*`, `scripts/ui/*`, `scripts/animation/*` | Darstellung (liest nur) |

## 9. Lebendige Welt: wie sich die Wesen selbst entwickeln
### 9.1 Wie organisch? (Entscheidung nach D1)
- **Die Welt stellt Möglichkeiten bereit, nicht Ziele.** Jede Version bringt Physik, Stoffe und Handlungen. Welche Wesen was wann entdecken, entscheidet die Simulation. Es gibt keine Pflicht-Erfindungen und keine Vorgabe der Art „bis Version X müssen sie Y können“.
- **Anlässe kommen aus der Welt:**
  - Hunger, Kälte, Regen, Dunkelheit, Gefahr, harte Nahrung, weite Wege, Überfluss;
  - natürliche Vorbilder: Blitzfeuer, scharfe Bruchkanten, Tierbauten, Treibholz.
- **Wege zur Entdeckung:**
  - Neugier und Versuch (Prompt 6);
  - Zufall bei der Arbeit;
  - Beobachtung natürlicher Vorgänge und anderer Wesen, Nachahmung;
  - Unterricht;
  - Modellvorschläge (Ollama) als ungeprüfte Ideen.
- **Wissen ist individuell und kann verloren gehen:** Wer stirbt, nimmt nicht Weitergegebenes mit. Ab 1.16 gibt es Aufzeichnungen.
- **Rückschritte sind möglich:** Verarmung, Wissensverlust, Konflikte. Das System verhindert sie nicht heimlich.

### 9.2 Problemlöse-Schleife (ab 1.8, in jeder Version erweitert)
```
Bedarf (z. B. Kälte, harte Nuss, Wasser weit weg)
  → Hindernis erkennen (was fehlt: Wärme, Kraft, Gefäß, Weg)
  → Ideen sammeln: eigenes Wissen · Beobachtung · Analogie zu ähnlichem Problem · Hörensagen · Modellvorschlag (Ollama, geprüft)
  → Versuch planen (nur vorhandene Handlungen)  → ausführen  → Ergebnis messen (Physik)
  → bewerten (besser als vorher?)  → Gedächtnis (Verfahren mit Erfolgsrate)  → weitergeben / verbessern
```
Die Schleife ist eine **Option im einzigen Entscheider** (`DecisionSystem`), kein zweiter Entscheider. Jede neue Version meldet ihre neuen Möglichkeiten an, ohne die Schleife umzubauen: neue Bedarfe (z. B. Kälte ab 1.3), neue Handlungen, neue Bewertungsgrößen.

### 9.3 Eigene Erfindungen der Wesen (D1)
- Erfindungen, die **nicht** in der Leitlinie stehen, sind erwünscht. Erkannt werden sie als neues Verfahren mit messbarem Nutzen:
  - neue Kombination von Material, Werkzeug und Handlungsfolge;
  - neue Funktion.
- Die Chronik (1.8) beschreibt sie als Ablauf (Material → Schritte → Ergebnis). Der Spieler darf sie benennen. Sie gelten im Spiel genauso wie Leitlinien-Erfindungen.

### 9.4 Leitlinie im Spiel (D4)
| Nutzung | Ab | Regel |
|---|---|---|
| Erfindungs-Chronik (Spieleransicht) | 1.8 | Erkennen nur an tatsächlichen Ergebnissen, nie an Namen |
| Ideenkatalog für Ollama | 1.8 | Hinweise nur aus Erfindungen, die im Spiel physikalisch möglich sind; Ergebnis bleibt Hypothese, Ausführung nur über geprüfte Handlungen |
| Nachschlagewerk | 1.8 | Spielerwissen; Wesen sehen es nicht |
| Freischaltung | **nie** | Leitprinzip 1 |

## 10. Leitlinie und Alpha-Plan
- **Quelle der Zuordnung:** `tools/leitlinie/vokabular.py`:
  - `ALPHA_VERSIONEN`: Liste der Versionen;
  - `ALPHA_PLAN_VERFAHREN` und `ALPHA_PLAN_MATERIALIEN`: ab welcher Version ein Verfahren oder Material im normalen Spiel verfügbar sein soll.
- Eine Erfindung ist ab der **spätesten** Version ihrer Verfahren und Materialien eingeplant (Spalte „geplant möglich ab (Alpha-Plan)“, Blätter „Alpha-Plan“ und „Alpha-Zeitalter“ der Leitlinien-Excel).
- **Ein Test prüft:** Alles, was die vorliegenden Prompts bringen (WA, P7–P12), ist eingeplant, und nur Sprengen ist „nie“. Seit D19 prüft ein zweiter Test, dass **jede** Grundlage bis zum Planende (`PLAN_ENDE = "1.33"`) eingeplant ist.
- **Liste je Version:** `python3 tools/leitlinie_je_version.py` schreibt `docs/leitlinie_erfindungen_je_version.md` (Zählung, Matrix Zeitalter × Version, alle Erfindungen je Version mit Verfahren und Materialien). Nach jeder Änderung am Alpha-Plan neu erzeugen.
- **Nach jeder Version:**
  1. Tatsächlich spielbare Codes in `VERFAHREN`/`MATERIALIEN` auf `"A"` setzen. Den Text in `STATUS_BESCHREIBUNG["A"]` ergänzen (z. B. „in Alpha 1.4“).
  2. Abweichungen vom Plan hier im Änderungsprotokoll festhalten und `ALPHA_PLAN_*` anpassen.
  3. `python3 tools/build_leitlinie.py`, Python-Tests.
- **Zuordnung der Zwischenschritte zu Versionen** (Stand D19, 20.12.2026 – alle Lückengruppen eingeplant):

| Zwischenschritt der Leitlinie | Version |
|---|---|
| Jahreszeiten, Himmel und Erdgeschichte im Weltmodell | 1.3 (Jahreslauf), 1.4 (Gesteinsschichten, Fossilien; **keine** Erdbeben) |
| Werkzeugformen und spanende Bearbeitung | 1.8 (Abschlagen, Schneiden, Bohren, Schleifen), 1.13 (Drehen/Töpferscheibe) |
| Fasern, Seil und Textil | 1.8 (Schnur, Flechten), 1.9 (Nähen, Kleidung), 1.12 (Spinnen, Weben) |
| Werfen und elastische Energie | 1.8 (Werfen), 1.9 (Bogen) |
| Tierische Werkstoffe | 1.9 (Gerben 1.11) |
| Feuer, Ton und eigener Ofen | 1.10 (Feuer, Holzkohle), 1.13 (Ton, Keramik, Ofen, Luftzufuhr, Schmelzen/Gießen, Kalk, Ziegel) |
| Pflanzenstoffe, Haltbarmachen und Gärung | 1.10 (Harz/Pech), 1.11 (Trocknen, Öl, **Gären, Mikroben, Salz, Wachs**), 1.13 (**Auszüge**), 1.25 (Destillieren) |
| Erz und Legierungen | 1.4 (Erz im Gelände), 1.15 (Verhütten, Legieren, Zinn, Bronze, Gold, Silber, Blei, **Messing, Löten**), 1.19 (Eisen, Stahl, Schmieden, Härten, **Draht ziehen**), 1.25 (Zink, Quecksilber), 1.26 (Walzen), 1.28 (Aluminium, Nickel, Wolfram), 1.30 (Platin) |
| Heilen, Hygiene und Medizin | 1.5 (Wirkstoffe), 1.14 (Wunden, Hygiene, **einfache Eingriffe**), 1.29 (Diagnose, Impfen) |
| Licht, Messen, Zeit und Zeichen | 1.8 (Farbe, Klang), 1.16 (Messen, Tinte, **Papier**), 1.24 (Optik, Uhrwerk, Navigation, Druck) |
| Wasser- und Windkraft, Schwimmen | 1.17 (Auftrieb, **Segeln**), 1.26 (Wasserkraft, Windkraft, Hydraulik, Vakuum) |
| Chemie und Baustoffe | 1.13 (Mörtel, **Glas**), 1.25 (Chemie, Zement, Elektrolyse, Säuren, Grundchemikalien, Dünger), 1.30 (Kunststoff, Faserverbund) |
| Wärmekraft, Motoren und Brennstoffe | 1.27 (Dampf, Verbrennungsmotor, Turbine, Kältetechnik, Kohle, Erdöl, Gas, Wasserstoff, Helium) |
| Elektrotechnik über Prompt 12 hinaus | 1.28 (Generator, Magnetismus, Wechselstrom, Speicher, elektrisches Licht, Funk, Lithium, Seltene Erden) |
| Elektronik, Rechnen und Netze | 1.30 (Halbleiter, Digital, Software, Netz, KI, Robotik, Photovoltaik, Silizium, Elektronik) |
| Biotechnik | 1.31 (Gentechnik, Zellkultur, Zellen, Erbgut) |
| Hochtechnologie und Raumfahrt | 1.32 (Nano, Quanten, Kernspaltung, Kernfusion, Raumfahrt, Rakete, Aerodynamik, Uran, Supraleiter, Nanomaterial) |
| Sprengen | nie (Projektregel) |

## 11. Querschnitt: Tests, Leistung, Spielstände, Ollama, Doku
- **Tests:**
  - jede Version: alle alten Tests grün auf 4.7.2 und 4.5, neue Tests für jede neue Funktion;
  - Szenentests für neue Szenen, Beobachtungsläufe mit Messwerten;
  - Python-Tests für Werkzeuge.
- **Gezielt vs. eigenständig:** Testszenen mit Knöpfen beweisen Regeln. Beobachtungsläufe (feste Startwerte) messen eigenständiges Verhalten. Beides wird getrennt berichtet.
- **Leistung:** Messbericht in jeder Version (Simulation je Modul in der Arbeitsumgebung; Grafik beim Nutzer ab 1.2).
- **Spielstände:** Prüflinge je Version in `tests/fixtures/`. Migrationen werden nie ohne echten Spielstand der Vorversion getestet.
- **Ollama:**
  - Die Anfragearten wachsen mit den Versionen (Versuch, Arbeit, später Bau, Landwirtschaft, Gemeinschaft, Schrift);
  - jede Antwort ist geprüft und wirkt nur über Handlungen;
  - echte Tests beim Nutzer (`tools/ollama_live_test.gd`) bleiben offen, bis er sie macht.
- **Doku je Version:** README, CHANGELOG, HANDOVER, dieses Dokument (Status-Spalte unten), `docs/test_results.md`, `docs/plan_alpha_1_N.md`, Fachdoku (`docs/architecture.md` u. a.), Leitlinie.

**Status der Versionen** (nach jeder Lieferung aktualisieren):

| Version | Status | Datum | Commit | Bemerkung |
|---|---|---|---|---|
| 1.1 | **geliefert** | 28.11.2026 | 33c0765 | 564/564 Tests auf 4.7.2 und 4.5; Verhalten bitgleich zu v0.6.1; offen → 1.2: Bildzeiten auf Grafikkarte, Wasser als Modul, Spielstand als Ordner, Windows-Build unter Windows prüfen (`docs/plan_alpha_1_1.md` Abschnitt 5) |
| 1.2 | **geliefert** | 04.12.2026 | 582a47a | 792/792 Tests auf 4.7.2 und 4.5; Lichtung bitgleich zu 1.1; Standardkarte 144 m (20,25-fach) mit 4 Landschaften; im Dauerlauf (AP0–AP12b, Plan `docs/plan_alpha_1_2.md`); offen (Plan Abschnitt 6): Bildzeiten auf Grafikkarte, Windows-Build unter Windows, Bedienung von Hand, Wasserkosten großer Karten, Clusterbau-Spitzen. Danach Halt (D10) |
| 1.3 | **geliefert** | 19.12.2026 | 6f5ac4a | 934/934 (1.412,6 s) Tests auf 4.7.2, 934/934 (1.434,5 s) auf 4.5; Lichtung bitgleich zu 1.2 (Klimaprofil `gleichmaessig`); Jahreszeiten, Sonne, Mond, Sterne, Temperatur, Wetter, Wasserkreislauf, Wahrnehmung, Zeitraffer, Karte „Insel“ mit Gezeiten (D13); im Chat gebaut (D11, Plan `docs/plan_alpha_1_3.md`); offen (Plan Abschnitt 6): Bevölkerung verhungert ohne nachwachsende Nahrung (→ 1.5), Wasserhaushalt der Wesen, Eis, ganzes Spieljahr, Inselwelt (→ 1.17); nicht verifiziert: Grafikkarte, Windows, Bedienung von Hand |
| 1.4 | **geliefert** | 20.12.2026 | 1e9dd7e | 1.062/1.062 (1.729,3 s) Tests auf 4.7.2, 1.062/1.062 (1.750,2 s) auf 4.5; Lichtung bitgleich zu 1.3; Gesteinsschichten bis zum Grundgestein (D15), Abbau mit Funden, Grabtiefe 3 Blöcke (D16), Schüttgut tragen und verdichten, Rutschen und Einsturz mit Holzstützen, Gezeitengebiet und Gewässer folgen dem Gelände, Treppen und symmetrische Diagonalen, Freigraben und Erdwall aus eigenem Bedarf, Blockeingriffe im Göttermenü, Hinweis am Mauszeiger; Leitlinie +33 (Plan +42) |
| 1.5 | **geliefert** | 20.12.2026 | 651918f | 1.162/1.162 (1.848,0 s) Tests auf 4.7.2, 1.162/1.162 (1.862,4 s) auf 4.5; Lichtung bitgleich zu 1.4 (Profil `statisch`); Ressourcenmodell mit zwei geschlossenen Bilanzen, Pflanzen und Pilze im Jahreslauf, Vermehrung, Konkurrenz, Zersetzung, 10 spielbare Excel-Arten, Wirkstoffe mit Lernen, Fernsimulation (Einzelpflanzen in größeren Schritten statt Biomassefeldern, E10), Übersicht und Pflanzeninspektor, Sandbox; **offen: Tragfähigkeit – 50 Wesen verhungern auf „Lichtung im Jahreslauf“ (O6) → 1.5.1 (D17)**; Leitlinie +6 (Plan +13) |
| 1.5.1 | **geliefert** | 23.12.2026 | f52be95 | 1.205/1.205 (3.305,4 s) auf Godot 4.7.2, 1.205/1.205 (3.331,9 s) auf 4.5; Lichtung bitgleich zu 1.5; essbare Wildpflanzen, Fischen, Sammeln und Lagern; ein Spieljahr mit 50 Wesen: „Lichtung im Jahreslauf“ 50/50, „Seenland“ 50/50; Leitlinie +0 |
| 1.6 | **geliefert** | 23.12.2026 | b4ac3c8 | 1.246/1.246 (3.111,3 s) auf Godot 4.7.2, 1.246/1.246 (2.854,8 s) auf 4.5; Lichtung bitgleich; Start mit 3 Wesen (D21), Lebensbaum, Nachwuchs, Wurzelbeet, Abstammung, Gründungsprojekt; auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 16, niemand stirbt (ein Lauf); offen: Gründung bei Grenze 50 (Frage an den Nutzer) |
| 1.7 | **geliefert** | 23.12.2026 | 047ea24 | 1.331/1.331 (3.437,3 s) auf Godot 4.7.2, 1.331/1.331 (2.941,9 s) auf 4.5; Lichtung bitgleich; zehn Merkmale, Mutationen, Merkmalsaufnahme über das Wurzelbeet; Anderssein und Fremdteile (D22); auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 17, keine Toten (ein Lauf) |
| 1.8 | **geliefert** | 23.12.2026 | a741aa3 | 1.419/1.419 (3.179,9 s) auf Godot 4.7.2, 1.419/1.419 (3.230,5 s) auf 4.5; Lichtung bitgleich; Steinbearbeitung, Abtrag, Fasern, Werfen, Farbe, Klang, Problemlöse-Schleife, Chronik, Ideenkatalog, Leiter (D16); auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 18, keine Toten (ein Lauf), ein Eintrag in der Chronik |
| 1.9 | **geliefert** | 29.12.2026 | d583769 | 1.532/1.532 (2.781,3 s) auf Godot 4.7.2, 1.532/1.532 (3.134,9 s) auf 4.5; Lichtung bitgleich; Tiere mit Körper, Stoffwechsel, Jagd und Fortpflanzung, tierische Werkstoffe, Nähen, Bogen, Tierteile und Kupfer im Lebensbaum (D22, D23); „Seenland“: 3 → 16 Wesen in zwei Spieljahren, keine Toten, kein Biss auf ein Wesen (ein Lauf) |
| 1.10 | **geliefert** | 29.12.2026 | 60ebbdc | 1.604/1.604 (4.786,5 s) auf Godot 4.7.2, 1.604/1.604 (5.697,2 s) auf 4.5; Lichtung bitgleich; Feuer aus Blitz, Reibung und Funken, Ausbreitung nach Feuchte, Wärme, Licht, Garen, Holzkohle, Feuerstelle; Holz und Steine in der Natur; „Lichtung im Jahreslauf“: 3 → 16 Wesen in zwei Spieljahren, keine Toten, 24 Blitze, 2 Naturfeuer (ein Lauf) |
| 1.11 | geplant | – | – | – |
| 1.12 | geplant | – | – | – |
| 1.13 | geplant | – | – | – |
| 1.14 | geplant | – | – | – |
| 1.15 | geplant | – | – | – |
| 1.16 | geplant | – | – | – |
| 1.17–1.21 | Ausblick | – | – | – |
| 1.22 | geplant (D14, 19.12.2026) | – | – | NSES 1.0 – Nocterion-Standards, Prompt 14 |
| 1.23 | geplant (D14, 19.12.2026) | – | – | Grafik und Animation, Inhalt legt der Nutzer noch fest |
| 1.24 | geplant (D19, 20.12.2026) | – | – | Optik, Druck, Uhren und Navigation (Bauvorlage `docs/planung_alpha_1_24_bis_1_33.md`) |
| 1.25 | geplant (D19) | – | – | Chemie und Baustoffe |
| 1.26 | geplant (D19) | – | – | Wasser- und Windkraft, Hydraulik, Vakuum, Walzen |
| 1.27 | geplant (D19) | – | – | Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas |
| 1.28 | geplant (D19) | – | – | Elektrotechnik II |
| 1.29 | geplant (D19) | – | – | Krankheiten und Medizin |
| 1.30 | geplant (D19) | – | – | Elektronik, Rechnen und Netze (in Teilversionen) |
| 1.31 | geplant (D19) | – | – | Biotechnik |
| 1.32 | geplant (D19) | – | – | Hochtechnologie und Raumfahrt |
| 1.33 | geplant (D19) | – | – | Schlussaudit, Balance, Leistung, Export |

## 12. Risiken und Gegenmaßnahmen
| Risiko | Wirkung | Gegenmaßnahme |
|---|---|---|
| GDScript zu langsam für große Voxelwelten | 1.2 verfehlt Ziele | messen; gröberes Profil liefern; GDExtension nur bei nachgewiesenem Engpass |
| Umbau 1.1 bricht Verhalten | Funktionsverlust | Module erst einhüllen, dann umziehen; Vergleichsläufe; Versionsvergleich |
| Bevölkerungswachstum (1.6) + Tiere (1.9) überlasten | Ruckeln, Abstürze | technische Grenzen sichtbar; Zonenmodell; Profile 100/250/… erst nach Messung |
| Fernsimulation weicht von Nahsimulation ab | Bilanzfehler | gleiche Bilanzformeln; Tests Nah ↔ Fern ↔ Nah |
| Ökosystem kippt (Aussterben, Überwucherung) | unspielbar | Balance-Läufe mit festen Startwerten; Sandbox nur sichtbar; keine heimliche Hilfe |
| Wesen entdecken nichts eigenständig | „tote“ Entwicklung | Anlässe in der Welt (9.1), Problemlöse-Schleife, Beobachtung natürlicher Vorgänge; Messwerte statt Zwang |
| Spielstände groß | Ladezeit, Speicher | nur Chunk-Deltas, komprimiert, Fernzustand kompakt |
| Prompt-Text und Plan widersprechen sich | Unklarheit | Prompt-Text gilt für Inhalte; dieser Plan für Reihenfolge; Widerspruch im Änderungsprotokoll klären oder beim Nutzer nachfragen |
| Chat wird komprimiert oder neu begonnen | Wissensverlust | HANDOVER + dieses Dokument + `docs/plan_alpha_1_N.md` vor jeder Pause pushen |
| Späte Zeitalter (1.24–1.32) sind riesig (Elektronik, Software, Biotechnik, Raumfahrt) | Versionen werden zu groß, Spiel wird langsam oder unehrlich | Bauvorlage mit drei Modellstufen (Physik, Bauteil mit Kennwerten, Funktionsmodell), Stufe ehrlich anzeigen; 1.30 in Teilversionen; Rechenbudget für Programme hart begrenzt; fern seltener rechnen |
| Chemie, Erreger, Treibstoffe, Kernenergie | Missbrauch realer Anleitungen | Sicherheitsregel der Bauvorlage (Regel 4.5): nur Kennwert- und Wirkungstabellen, keine Rezepte, keine Waffen der Massenvernichtung, Sprengen nie |

## 13. Annahmen, die der Nutzer jederzeit ändern kann
Diese Punkte hat Claude nach D1 entschieden. Sie sind keine offenen Fragen; der Nutzer kann sie jederzeit ändern.

1. **„Verschiedene Maps“:**
   - ab 1.2 mehrere wählbare Kartenvorlagen;
   - ab 1.17 eine Weltkarte mit mehreren Regionen, zwischen denen Wesen und Tiere reisen;
   - 1.17 kann vorgezogen werden (frühestens nach 1.9).
2. **Jahreslänge** 32 Spieltage (4 × 8), Mondumlauf 8 Spieltage. Beides ist konfigurierbar.
3. **Feuer vor Prompt 12** (Alpha 1.10), weil es organisch in die Altsteinzeit gehört.
4. **Prompt 7 und Prompt 8 sind geteilt und verschränkt:** Pflanzen (1.5) → Nachwuchs (1.6) → Vererbung (1.7) → Tiere (1.9) → Zähmung und Landwirtschaft (1.11).
5. **Prompt 11 (Schrift)** nach Prompt 9 und 10, wie früher entschieden.
6. **Windows-Build** wird ab 1.1 versucht, zusätzlich zum Projekt-ZIP.
7. Die **Bevölkerungsgrenze** ist anfangs konservativ (z. B. 80) und steigt nur nach Messung.

## 14. Pflege dieses Dokuments und Änderungsprotokoll
- **Nach jeder Version:**
  - Statustabelle (Abschnitt 11) ausfüllen;
  - Abweichungen unten eintragen;
  - Alpha-Plan in der Leitlinie nachziehen (Abschnitt 10).
- **Ändert sich die Reihenfolge,** werden Abschnitt 5, der betroffene Abschnitt 6/7 und `ALPHA_PLAN_*` angepasst, und hier wird der Grund vermerkt.
- **Neue Wünsche des Nutzers** kommen sofort in Abschnitt 1 (mit Datum und Wortlaut) und in die betroffene Version.

| Datum | Änderung | Grund |
|---|---|---|
| 25.11.2026 | Erste Fassung: Alpha 1.1–1.16 im Detail, 1.17–1.21 Ausblick, Alpha-Plan in der Leitlinien-Excel | Entscheidungen D1–D6 des Nutzers |
| 28.11.2026 | Neuer Chat etwa alle 3 Versionen (Gruppen in Abschnitt 4); Pflicht-Aufgabenliste mit Nachweis je Version | Entscheidung D7 des Nutzers; Schutz gegen Verlust bei automatischer Kürzung |
| 28.11.2026 | **Alpha 1.1 geliefert.** Abweichungen vom Entwurf: (a) Modulvertrag um `actor_tick` und Akteur-Gruppen erweitert (8.3 nannte nur `tick`); (b) Spielstand Format 6 als **eine** Datei mit `meta`/`modules`/`regions` statt Ordner (8.8) – Ordner folgt mit gestreamten Chunks in 1.2; (c) Wasser bleibt in der Welt-Schicht, noch kein eigenes Modul – folgt in 1.2; (d) vorhandene Zufallsströme unverändert, Ströme je Modul gelten für neue Module; (e) Definitionsprüfung kennt ausgelieferte Vorversionen (`SaveSchema.SHIPPED_DEFINITIONS`); (f) Bildzeiten nicht gemessen (keine Grafikkarte). | (a) Reihenfolge je Wesen muss erhalten bleiben; (b), (c) lohnen erst mit Streaming und hätten das Verhalten der Tests verändert; (d) bitgleicher Vergleich mit v0.6.1; (e) sonst wäre jeder Spielstand nach jeder Alpha-Version unladbar. Begründung im Einzelnen: `docs/plan_alpha_1_1.md` Abschnitt 2. |
| 28.11.2026 | **Für Alpha 1.2 aus der Vermessung übernommen** (`docs/world_expansion.md` Abschnitt 4): Wasser nur über aktive Spalten rechnen (heute 2,5 ms je Schritt für 4.096 Spalten); Wegsuche hierarchisch, das feste Limit von 2.500 Knoten passt nur zur kleinen Karte (heute Ø 8,5 ms quer über die Karte); Netze und Kollision nach Bedarf und im Hintergrund (9,6 ms je Chunk). | Messwerte Alpha 1.1 |
| 03.12.2026 | **Dauerlauf eingeführt:** `docs/AUTOLAUF.md` (Ablauf, Sperre, Lieferbedingungen, Versionsnamen), `docs/plan_alpha_1_2.md` mit Arbeitspaketen AP0–AP12, Status 1.2 „in Arbeit“; der Dauerlauf endet nach der Lieferung von 1.2 (D10). Reihenfolge und Zuschnitt der Versionen unverändert. | Entscheidungen D8, D9 und D10 des Nutzers |
| 04.12.2026 | **Alpha 1.2, AP5 (Spielstand):** (a) Spielstand bleibt **eine Datei** (Format 6 unverändert); der Ordner je Region/Chunk aus 8.8 ist begründet zurückgestellt bis zu mehreren Regionen (1.17) – gestreamte Welten speichern ohnehin nur geänderte Chunks (Plan E12). (b) Muss 11 „Erweiterung nur ausdrücklich“: In 1.2 gibt es **keine** Erweiterung bestehender Welten, nur den Schutz (andere Größe → abgewiesen, nie skaliert); die ausdrückliche, geprüfte Erweiterung mit Sicherung wandert nach **1.17** (Plan E13). Reihenfolge und Zuschnitt der Versionen unverändert. | Messung und Begründung in `docs/plan_alpha_1_2.md` (E12, E13) |
| 04.12.2026 | **Alpha 1.2 geliefert** (AP0 im Chat, AP1–AP12b in 15 Läufen des Dauerlaufs). Abweichungen vom Entwurf, jeweils im Plan begründet: (a) Spielstand bleibt eine Datei (E12, s. o.); (b) keine ausdrückliche Erweiterung bestehender Welten (E13 → 1.17); (c) Blockgröße 0,25 m nur experimentell (E19, Weltarchitektur §4); (d) Zone C = außerhalb des Ladebereichs der Kamera, Spalten unter Wesen bleiben geladen; in B/C läuft nur der Geist seltener, Körper und Bilanz jedes Bild (E17); (e) Fernsicht als Höhenfeld statt vereinfachter Netze (E18); (f) Abstieg ≤ Aufstieg auf großen Karten und Bachböschungen gegen Einbahn-Fallen (E21, E22). Richtwert Takt ≤ 8 ms (8.9) in der Arbeitsumgebung knapp überschritten (Ø 8,6–9,5 ms, 2 Kerne) – Messung beim Nutzer. Leitlinie +0 wie geplant. Danach hält der Dauerlauf an (D10, Stoppschalter `AUTOLAUF_STOPP` auf `main`). | Lieferung nach `docs/AUTOLAUF.md` Abschnitt 5 |
| 19.12.2026 | **Alpha 1.3 begonnen (D11):** Arbeit im Chat statt im Dauerlauf, nichts Automatisches; Plan `docs/plan_alpha_1_3.md` mit Arbeitspaketen AP0–AP12. Zuschnitt nach Abschnitt 6 unverändert. Entscheidungen des Plans, die der Nutzer jederzeit ändern kann: (a) Klimaprofil je Welt – die „Lichtung (klein, wie v0.6)“ bleibt gleichmäßig wie bis 1.2 und ist der Gleichheitsnachweis, dazu die neue Vorlage „Lichtung im Jahreslauf“; alle Landschaftskarten bekommen den Jahreslauf; Spielstände aus 1.2 laufen gleichmäßig weiter (E1). (b) Das Jahr beginnt am Frühlingsanfang (E2). (c) Licht mit Sättigung ab 40° Sonnenhöhe – auf 50° Breite ist die Tagundnachtgleiche genau der bisherige Tag; die Vorgabe der Achsneigung wird nach dem Jahreslauf-Beobachtungslauf festgelegt (E3). | Entscheidung D11 des Nutzers; Begründungen in `docs/plan_alpha_1_3.md` Abschnitt 2 |
| 19.12.2026 | **D12 – Blockgröße bleibt 0,5 m** (Entscheidung des Nutzers nach Rückfrage mit Maßstabsbild). Keine Änderung am Plan. |
| 19.12.2026 | **D13 – Insel und Inselwelt** (Wunsch des Nutzers): Karte „Insel“ mit Meer ringsum in Alpha 1.3 (AP9, statt der im Entwurf genannten Vorlage „Küste“); Inselwelt mit mehreren Spielständen, Handel und Kampf als Ziel in 1.17 eingetragen (Abschnitt 7). |
| 19.12.2026 | **Alpha 1.3 geliefert** (AP0–AP12 im Chat, D11). Abweichungen vom Entwurf, jeweils im Plan begründet: (a) Klimaprofil je Welt – die „Lichtung“ bleibt ohne Jahreszeiten, dafür gibt es „Lichtung im Jahreslauf“ (E1); (b) Karte „Insel“ mit Meer ringsum statt Vorlage „Küste“ (D13); (c) **Muss 7 teilweise:** Kälte bremst Stoffwechsel und Photosynthese, aber „Hitze erhöht den Wasserbedarf“ fehlt, weil die Wesen keinen Wasserhaushalt haben (E10) – übernommen nach 1.5; Eis auf Gewässern offen, wie von Muss 7 erlaubt (E11); (d) der Beobachtungslauf über ein ganzes Jahr entfällt, weil die Bevölkerung vorher verhungert (keine nachwachsende Nahrung, schon in 1.2) – übernommen nach 1.5; (e) Zeitraffer ohne Freigabe je Modul, weil er nur mehr unveränderte Schritte je Bild rechnet; (f) über den Auftrag hinaus: Leistung des Wassers (Takt im Dauerlauf 18,1 → 11,6 ms), Fehler „Wasser grau“ behoben. Leitlinie: Jahreslauf im Weltmodell vorhanden, A 95 → 100 wie im Alpha-Plan. |
| 19.12.2026 | **D14 – Alpha 1.22 und 1.23 eingetragen** (NSES 1.0 – Nocterion-Standards nach Prompt 14; Grafik und Animation), Abschnitte 5, 7 und 11. Der Auftrag lautet jetzt: Alpha 1.4 und 1.5 bauen. **Alpha 1.4 begonnen:** `docs/plan_alpha_1_4.md`, Arbeitszweig `wip/alpha-1.4`. |
| 19.12.2026 | **D15 – Tiefe Schichten** (Wunsch des Nutzers): Schwarzstein, Tiefstein und Grundgestein unter dem Gestein, Landschaftskarten 16 m tiefer; in Alpha 1.4 (AP2) gebaut. |
| 20.12.2026 | **D16 – Grabtiefe 3 Blöcke; Treppen, Leitern, Fahrstühle** (Wunsch des Nutzers): Regel und Treppen in Alpha 1.4, Leitern in Alpha 1.8, Fahrstuhl in Alpha 1.18 eingetragen. |
| 20.12.2026 | **Alpha 1.4 geliefert** (AP0–AP12 im Chat, D11). Abweichungen vom Entwurf, jeweils im Plan begründet: (a) **Tunnel sind noch nicht begehbar** – die Wegsuche bleibt bei einer Oberfläche je Spalte (E13); mehrstöckige Wege kommen mit der Leiter in 1.8 (dort eingetragen); (b) die Leitlinien-Verfahren „Stollen“ und „Schüttgut im Behälter“ wandern nach **1.8** (Leiter, Körbe), deshalb Leitlinie **+33 statt +42**; (c) Grundwasser (optional) ist nicht gebaut – Gruben im trockenen Boden laufen nur durch Regen oder Nachbarwasser voll, Hohlräume unter Wasser bleiben trocken und sind gekennzeichnet; (d) „Weg freimachen“ heißt in 1.4: sich aus einer Falle befreien; Gräben, Dämme und Lehm für Töpfe folgen mit ihren Zwecken; (e) zusätzlich gebaut: Blockeingriffe im Göttermenü, Anzeige am Mauszeiger, symmetrische Diagonalregel auf großen Karten (O13 aus 1.2), Karten 16 m tiefer (D15). |
| 20.12.2026 | **Alpha 1.5 geliefert** (AP0–AP12 im Chat, D11). Abweichungen vom Entwurf, jeweils im Plan begründet: (a) **Fernsimulation ohne Biomassefelder** (Muss 9): dieselben Einzelpflanzen rechnen fern alle 6 Stunden in einem Schritt mit denselben Formeln (E10) – Felder hätten beim Annähern Pflanzen erfinden müssen; dazu verteilte Schritte (60 Abschnitte je Spielstunde); (b) **Profil je Karte**: die „Lichtung“ bleibt `statisch` (Gleichheitsnachweis), alle anderen Karten `kreislauf` (E1); (c) **Leitlinie +6 statt +13**: Samen sind Masse in der Samenbank, aber noch kein Gegenstand der Wesen → `samen` mit Sammeln und Säen nach 1.11; Harz und Pech fehlen (keine spielbaren Bäume, Birkenpech braucht Feuer) → `harz` nach 1.10 (`ALPHA_PLAN_MATERIALIEN`); (d) **Tragfähigkeit offen**: die Nahrung wächst nach, reicht aber auf „Lichtung im Jahreslauf“ nicht für 50 Wesen (Plan O6). |
| 20.12.2026 | **D17 – Das Verhungern wird gelöst** (Wunsch des Nutzers): **Alpha 1.5.1 – Nahrung reicht** vor Alpha 1.6 eingeschoben – essbare Wildpflanzen fürs Frühjahr (Wildgetreide, Wildkohl, frühe Kräuter), Fischen (kleiner Teil von 1.9 vorgezogen), Nahrung sammeln und lagern (Teil von 1.11/1.12 vorgezogen). Statuszeile 1.5.1 in Abschnitt 11. |
| 20.12.2026 | **D18 – Start mit 10 Wesen** (Wunsch des Nutzers): neue Spiele beginnen mit 10 statt 50 Wesen, umgesetzt mit Alpha 1.5.1; „Lichtung“, Prüflinge und Prüfszenen behalten 50 (Gleichheitsnachweis). Abnahme von 1.5.1 angepasst (10 Wesen ein Spieljahr, dazu 50 auf einer Landschaftskarte). |
| 20.12.2026 | **D19 – Plan bis in die Zukunft** (Wunsch des Nutzers): neue Versionen 1.24–1.32 (Optik/Druck/Uhren/Navigation, Chemie und Baustoffe, Wasser- und Windkraft, Wärmekraft, Elektrotechnik II, Krankheiten und Medizin, Elektronik/Rechnen/Netze, Biotechnik, Hochtechnologie und Raumfahrt) und 1.33 Schlussaudit; 1.21 wird Zwischenaudit. Schnelle Gewinne und organisch vorgezogen: Papier → 1.16, Glas und Auszüge → 1.13, Messing und Löten → 1.15, Gären, Mikroben, Salz, Wachs → 1.11, einfache Eingriffe → 1.14, Segeln → 1.17, Draht ziehen → 1.19 (Abschnitte 6 und 7 ergänzt). Alpha-Plan vollständig (`tools/leitlinie/vokabular.py`, `PLAN_ENDE = "1.33"`, neuer Test), Liste je Version (`tools/leitlinie_je_version.py` → `docs/leitlinie_erfindungen_je_version.md`), Bauvorlage `docs/planung_alpha_1_24_bis_1_33.md`, Excel bis 1.33. Ergebnis: nach 1.16 1.288 (48,1 %), nach 1.21 1.597 (59,6 %), nach 1.32 2.661 (99,3 %) Erfindungen physikalisch möglich; nur Sprengen bleibt nie. Gegenüber dem Vorschlag im Chat: Salz, Gären und Wachs nicht in 1.25/1.29, sondern 1.11 (Jungsteinzeit), Segeln 1.17, Zink 1.25 (reines Zink braucht Destillation); 1.29 heißt deshalb „Krankheiten und Medizin“. |
| 20.12.2026 | **D20 – alle Versionen bis Alpha 1.20 der Reihe nach im Chat** (im Bau-Chat; zuerst als D18 eingetragen, umbenannt, weil D18/D19 im Planungs-Chat vergeben waren) (Wunsch des Nutzers). **Alpha 1.5.1 begonnen:** `docs/plan_alpha_1_5_1.md`, Arbeitszweig `wip/alpha-1.5.1`. Reihenfolge und Zuschnitt der Versionen unverändert. |
| 21.12.2026 | **D21 – Startbevölkerung 3, Wachstum durch Nachwuchs bis höchstens 50** (ersetzt die Startzahl 10 aus D18) (Wunsch des Nutzers): gilt ab Alpha 1.6 für alle Spielkarten; Prüfkarte „Lichtung“ bleibt bei 50 (Gleichheitsnachweis, Vorschlag). In Plan 1.6 als Entscheidung übernommen. |
| 23.12.2026 | **Alpha 1.5.1 geliefert** (AP0–AP5 im Chat). Abnahme mit 50 Wesen über ein Spieljahr auf zwei Karten; Beobachtungsläufe können seitdem mit Zwischenstand fortgesetzt werden. Für 1.9 festgelegt: Raubtiere lernen, dass Wesen kein Fleisch geben, und haben ihr Revier beim Start mindestens 50 m vom Lebensbaum (Plan 1.9, T21). | D17, D20, D21 |
| 23.12.2026 | **Alpha 1.6 geliefert.** Abweichung vom Entwurf: Bevölkerungsgrenze 50 statt 80 (D21); zusätzlich Stickstoffkreislauf der Nahrung (L11), ohne den die Bevölkerung nicht wuchs. Offen: 50 Opfer für einen weiteren Baum bei höchstens 50 Wesen. | D20, D21 |
| 23.12.2026 | **Alpha 1.7 geliefert.** Während der Abnahme eingeschoben: Anderssein mit Bewunderung und Abscheu, Stein, Kupfer und Holz im Körper (D22). Neu entschieden und auf 1.9 und 1.14 verteilt: Kupfer im Lebensbaum, Einfluss, eigene Linie, Opferung, Rückkehr zum Ursprung (D23). | D20, D21, D22, D23 |
| 23.12.2026 | **Alpha 1.8 geliefert.** Mehrstöckige Wegsuche (Tunnel) nach 1.15 verschoben, keine Strickleiter. Feuerstein als Einbau und sichtbare Körperbemalung kamen aus D22 dazu. Der Testlauf ist jetzt in Abschnitte gegliedert und lässt sich nach einem Abbruch fortsetzen. | D16, D20, D22 |
| 29.12.2026 | **Alpha 1.9 geliefert.** Dazu kamen aus dem Beobachtungslauf: Raubtierlösung T21, volle Bissen im Vorrat (T27), ruhiger See (T29), Stellen ohne Weg (T30), Winterfutter und kleinerer Startbestand (T31), Zu- und Abwanderung am Kartenrand (T32), Flucht mit Ausweg (T33). | D20, D22 c, D23 a |
| 29.12.2026 | **Alpha 1.10 geliefert.** Dazu kamen aus den Beobachtungsläufen: Holz und Steine in der Natur (B15), sichtbares Feuer (B16), Schwelbrand nach Blitz (B18, vorher zündete im Spiel kein einziger), Ausbreitung nach Bodenfeuchte (B19, vorher brannte jedes Feuer die ganze Karte ab), Flucht (B20), Glut holen und Feuer erhalten (B21), Wegsuche ohne Ruckler (B23). | D20 |
| 29.12.2026 | **D24 – alle Versionen bis Alpha 1.23 ohne Zwischenfragen**, Beobachtungsläufe über drei Spieljahre, Pause nach 1.11 (Wünsche des Nutzers). | D24 |
