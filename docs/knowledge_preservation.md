# Wissen bewahren, verlieren und wiederfinden (Alpha 1.16)

## 1. Wie Wissen verloren geht
- Ein Wesen stirbt und hat nichts weitergegeben.
- Der Träger bricht, verkohlt, wird nass, wird abgeschabt – oder von einem Wesen verwendet, das nicht weiß, dass etwas darauf steht. Wer eine
  Aufzeichnung kennt (geschrieben, gelesen oder beim Schreiben gesehen), nimmt sie nicht als Rohstoff.
- Niemand versteht die Schrift mehr. Das Fenster „Aufzeichnungen“ nennt solche Schriften unter „Verlorene Schriften“.

## 2. Wie es wiederkommt
| Weg | Bedingung |
|---|---|
| Lehrer | ein lebendes Wesen kennt die Zeichen |
| Entschlüsseln | ein einziges unbekanntes Zeichen in einem Verfahren, das der Leser selbst kennt |
| Vergleich | dieselbe Aussage in bekannter und fremder Schrift |
| erneutes Prüfen | der Leser führt das beschriebene Verfahren selbst aus; nur das Ergebnis zählt |

Nichts davon übernimmt das Sprachmodell. Es bekommt nur Aussagen, die das Wesen schon verstanden hat, als Daten mit Quelle und Sicherheit.

## 3. Verbessern
Kennt ein Wesen zwei Fassungen eines Verfahrens, die sich in einem Teil unterscheiden, und hat es jede mindestens dreimal versucht, vergleicht es den
Anteil geglückter Versuche (Unterschied ab 25 Prozentpunkten) und sonst die mittlere Dauer (Verhältnis höchstens 0,75). Das Urteil kann es
aufschreiben. Für den Leser ist es eine Behauptung, bis seine eigenen Ergebnisse sie bestätigen oder ihr widersprechen.

## 4. Zählen, Messen, Kalender
- **Kerbholz:** eine Kerbe je Tag oder gezähltem Stück.
- **Messstab:** gleich weite Kerben; die Einheit ist ein Viertel der Körperhöhe des Erbauers. Wer nach einem vorhandenen Stab kerbt, übernimmt dessen
  Einheit mit ± 0,5 % – so kann eine Gemeinschaft zu einem gemeinsamen Maß kommen. Zwei Stäbe verschiedener Erbauer passen nicht zusammen.
- **Balkenwaage:** Balken, Aufhängung, zwei Schalen. Drehmoment links gegen rechts, Reibung am Aufhänger, Arme aus der Fertigung ungleich lang
  (Streuung 1 %, kleiner mit gemessenem Balken). Beim Vertauschen der Seiten fällt eine falsche Waage auf. Gewichtssteine werden abgezählt.
- **Kalender:** Aus Tageskerben und selbst gesehenen Vollmonden (mindestens zwei Abstände) bildet das Wesen „voller Mond alle n Tage“. Wer jeden Tag
  kerbt und den Vollmond sieht, trifft das Himmelsmodell (`docs/climate.md`); wer Tage auslässt, hält etwas Falsches fest, und es bleibt falsch.

## 5. Wissensverlust selbst testen
1. „Schreibplatz hinstellen“, Zeitraffer, bis eine Aufzeichnung da ist (Taste I).
2. Den Autor auswählen und im Entwicklermodus sterben lassen (oder warten).
3. Ein anderes Wesen auswählen: Seine Sicht zeigt Fragezeichen, solange es die Zeichen nicht gelernt hat; „Verlorene Schriften“ nennt die Schrift, wenn
   niemand Lebendes mehr ein Zeichen versteht.
4. Die gestellte Prüfung dazu ist `tests/test_writing.gd` W4 und W13 (`godot --headless --path . -s res://tools/run_writing_tests.gd -- --only=_w13`).
