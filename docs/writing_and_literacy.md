# Zeichen, Schreiben und Lesen (Alpha 1.16)

Quellen im Code: `scripts/culture/symbol_system.gd`, `literacy_system.gd`, `document_content.gd`, `writing_system.gd`, `procedure_review.gd`,
`scripts/agents/writing_behavior.gd`, `scripts/actions/implementations/writing_action.gd`; Werte: `data/config/writing.json` (Spielwerte, `unverified`).

## 1. Sechs Dinge, die getrennt bleiben
| | Wo es steht |
|---|---|
| 1. Weltzustand | in der Welt – Schrift ändert ihn nie |
| 2. Aussage des Autors | `section.statement` (nur Spielerdiagnose und Prüfung) |
| 3. Aufzeichnung | Zeichen (`tokens`) mit Lesbarkeit je Zeichen auf einem Stück |
| 4. Verständnis des Lesers | `WritingSystem.understand` – nur gekannte und lesbare Zeichen |
| 5. Überzeugung | `cr.tech.records` mit Sicherheit und Prüfstand; Mitteilung, Regel oder Deutung in den vorhandenen Systemen |
| 6. Können | Verfahrenswissen: Lesen bringt höchstens „davon gehört“ |

## 2. Zeichen
- Ein **Zeichensystem** entsteht, wenn ein Wesen zum ersten Mal schreibt und keine Schrift kennt. Es prägt für jede Bedeutung, die es braucht, ein
  Zeichen (3–5 von 12 möglichen Strichen). Eine Bedeutung gilt nur in diesem System.
- **Zahlen:** ein Strich je Einheit; ab sieben Strichen prägt der Schreiber Bündelzeichen (5, 10, 50, 100).
- **Zeichenkenntnis** 0…1 je Wesen, System und Zeichen, mit Herkunft (geprägt, Lehrer, gemeinsam gelesen, erschlossen, verglichen). Ab 0,5 ist ein
  Zeichen verstanden; Gebrauch festigt, ohne Gebrauch halbiert sich die Kenntnis in 90 Spieltagen.
- Zugehörigkeit zu einer Gruppe gibt keine Lesefähigkeit. Mehrere Schriften können nebeneinander gelernt werden.

## 3. Schreiben
| Träger | Verfahren | Werkzeug |
|---|---|---|
| Holz, Knochen, Geweih, Irdenware, Kupfer, Blei | ritzen | härteres, spitzes oder scharfes Stück (1.8) |
| Stein, Kalkstein, Schwarzstein | gravieren | härterer Stichel (Feuerstein, Stahl) |
| weicher Ton (Wasser um 22 %) | eindrücken | dünner Stab oder Finger |
| Wachstafel (1.11) | in Wachs ritzen | dünner Stab |
| Papier, Papyrus, Pergament | Tinte | Schreibrohr oder Faserpinsel, Tinte in Reichweite |

Die Zahl der Plätze folgt aus Fläche und Zeichengröße. Ritzen und Gravieren gehen über das Abtragsgesetz: Kraft, Weg und Härteverhältnis bestimmen die
Dauer; das Volumen der Rillen fehlt dem Träger, die Kante wird stumpf. Jedes fertige Zeichen steht sofort da – bricht die Handlung ab, bleibt ein
unfertiger Abschnitt. Schreiben braucht Licht (≥ 12 %).

## 4. Lesen
Reichweite 1,3 m, Licht, lesbare Zeichen. Zeit je Zeichen: 0,6 s bekannt, 1,4 s unbekannt. Verstanden wird eine Aussage nur, wenn **alle** nötigen
Zeichen bekannt und lesbar sind. Danach steht sie mit Aufzeichnung, Autor (nur wenn das Wesen ihn beim Schreiben gesehen hat), Zeit und Sicherheit im
Gedächtnis; der Prüfstand („ungeprüft“, „bestätigt“, „widersprochen“) folgt aus den eigenen Versuchen seither.

| Art | Wirkung beim Leser |
|---|---|
| Anleitung | Verfahren „davon gelesen“ – ausprobieren muss er es selbst |
| Vergleich zweier Fassungen | die bessere Fassung „davon gelesen“ |
| Ortshinweis | Mitteilung über einen Nahrungsort (wie gehört, wird vor Ort geprüft) |
| Warnung | meidet beim Erkunden den Umkreis von 12 m für 10 Spieltage |
| Regel, Deutung | in `NormSystem` bzw. `ReligionSystem` gelernt, nicht geglaubt |
| Kalender | Himmelsregel mit Herkunft „gelesen“ |
| Zählung, Maß, Notiz, Verzeichnis | gemerkt |

## 5. Lernen
- **Zeichen lehren:** 5 Zeichen je Einheit, 6 s je Zeichen; der Lehrer fragt ab und weiß nur daraus, was der andere kann.
- **Gemeinsam lesen und vorführen** (`demonstrate_from_record`): vorlesen, Zeichen zeigen, bei eigenem Können Vorführung anbieten.
- **Entschlüsseln:** Steht in einer Anleitung genau ein unbekanntes Zeichen und kennt das Wesen selbst genau ein passendes Verfahren, erschließt es die
  Bedeutung schrittweise (0,35, dann je +0,25). Ein falscher Schluss bleibt eine Vermutung.
- **Vergleichen:** zwei gleich lange Aufzeichnungen derselben Art in bekannter und fremder Schrift geben je Zeichenpaar einen Anhalt (+0,3).

## 6. Was Wesen von sich aus tun
Lesen, schreiben, Zeichen lehren, Tageskerbe, ordnen, abschreiben, aufbewahren, Messstab kerben, messen, Papier und Tinte herstellen – als Optionen im
einen Entscheider, mit kleinen Gewichten und höchstens zwei Vorgängen je Art und Spieltag. Schreiben beginnt frühestens nach drei eigenen Erfolgen (oder
wenn das Wesen schon eine Schrift kennt). Abgeschrieben wird, was sich bewährt hat oder verblasst.

## 7. Selbst ausprobieren
1. Göttermenü (G) → „Schreibplatz hinstellen“ auf eine ebene, freie Fläche nahe bei Wesen.
2. Zeitraffer. Hat ein Wesen schon etwas Eigenes geschafft, schreibt es dort nach einiger Zeit; das Ereignis `record_written` erscheint in der Liste.
3. Taste **I**: oben die Fläche mit den Zeichen (rot = vom ausgewählten Wesen nicht verstanden), darunter Spielerdiagnose und Sicht des Wesens.
4. Zwei Wesen vergleichen: erst das eine, dann das andere auswählen – das Fenster stellt beide gegenüber.
