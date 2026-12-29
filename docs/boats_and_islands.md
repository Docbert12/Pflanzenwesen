# Boote und Inselwelt (Alpha 1.17)

Plan und Entscheidungen: `docs/plan_alpha_1_17.md`. Alle Zahlen in `boats.json`, `world_map.json` und `voyages.json` sind Spielwerte oder Annahmen (`unverified`).

## 1. Boote
- Ein Boot ist kein eigener Gegenstand, sondern ein Verbund aus wirklichen Stücken. Mindestens drei gebundene Stämme sind ein **Floß**, ein ausgehöhlter Stamm ist ein **Einbaum**.
- **Schwimmen:** verdrängte Masse = Gesamtmasse. Daraus folgen Tiefgang, Freibord und Tragkraft. Überladen läuft das Boot voll; die Besatzung kommt ans nächste Ufer, die Ladung bleibt liegen.
- **Fahrt:** Leistung × Wirkungsgrad = Widerstand × Fahrt. Hände 0,1, flaches Holz 0,45, Stange im Flachen 0,55 (Annahmen). Segel aus Stange, Tuch und Schnur nach dem scheinbaren Wind; gegen den Wind nur mit Kielbrett und im Zickzack.
- **Bauen:** Floß aus Stämmen und Schnur am Ufer. Einbaum mit einer hackenden Schneide in Abschnitten; das Holz geht als Späne ab, die Schneide wird stumpf.
- **Wege:** nur über Wasser, das tiefer ist als der Tiefgang. Wer an Bord ist, kann nur fahren, warten oder aussteigen.

## 2. Weltkarte und Inseln
- `WorldMap` erzeugt aus einem Startwert 96 × 48 Felder zu 60 m: Höhe, Meer, fünf Klimazonen zwischen 65° Nord und 65° Süd und 14 Inseln (160 bis 224 m). Festland ist Kulisse.
- Jede Insel ist eine Kartenvorlage mit eigener Breite (`welt<Startwert>_<Nummer>`): Sonnenstand, Tageslänge, Wärme und Jahreszeiten folgen daraus. Südlich des Äquators ist Winter, wenn im Norden Sommer ist. Der Sternenhimmel ist überall derselbe.

## 3. Eine Welt, viele Spielstände
- Ordner `user://saves/welten/<name>/`: `welt.json` (Verzeichnis), `insel_NN.json` (Spielstand im bisherigen Format 6), `insel_NN.stand.json` (Kurzfassung für das Weltfenster), `post/reise_*.json` (Boote auf See), `fern/` (Auftrag und Stand des Fernrechners).
- **Weltzeit** ist die Zeit der bespielten Insel. Die anderen laufen ihr nach, nie voraus.
- **Fernrechner:** Das Spiel startet sich ein zweites Mal ohne Fenster (`--headless -- --fern=<welt>`). Dieser Prozess rechnet die übrigen Inseln mit demselben Modell in Schritten von 0,25 s, höchstens drei im Speicher, und endet, wenn das Spiel endet. Geht das nicht, rechnet das Spiel beim Wechsel selbst nach und zeigt an, wie viele Tage noch fehlen.
- **Wechsel** (Taste N → Insel anklicken → Knopf): die alte Insel wird gespeichert, die neue bis zur Weltzeit nachgerechnet, dann öffnet die Spielszene neu.

## 4. Reisen
1. **Sehen:** Eine Nachbarinsel sieht nur, wer bei Tag und passendem Wetter am Ufer der zugewandten Seite steht (klar bis 1,5 km). Das Wesen merkt sich Richtung und eine geschätzte Entfernung.
2. **Entschluss** (`SeaBehavior`): Gründe sind erkunden (Neugier), tauschen (Geselligkeit, wenn es die Insel kennt), siedeln (ab 85 % der Bevölkerungsgrenze) und überfallen (wenig Hilfsbereitschaft und Vorsicht, etwas in der Hand, und die Regel erlaubt es).
3. **Vorbereiten:** Der Kapitän schätzt Zeit und Bedarf und verlädt das Anderthalbfache an Nahrung. Wer ihm vertraut und in der Nähe ist, kann mitfahren und hilft beim Beladen.
4. **Hinaus:** bei Tag und höchstens 7 m/s Wind zum Kartenrand in Richtung der Insel. Dort verlassen Boot, Besatzung und Ladung die Karte.
5. **Überfahrt** (`SeaLeg`): in Schritten von 30 s mit dem Wetter der Klimazone. Gepaddelt wird bei Licht, das Segel zieht auch nachts. Gegessen wird aus der Ladung. Niemand wird gerettet, wenn sie nicht reicht.
6. **Ankunft:** am Kartenrand, dann ans Ufer. Neue Nummern auf der anderen Insel; wer heimkehrt, bekommt seine alte wieder. Können reist mit. Was ein Wesen über Orte, Dinge und Wesen der alten Insel weiß, ruht und gilt nach der Rückkehr.
7. **Unberührte Insel:** Sie beginnt mit der Ankunft, leer bis auf die Ankömmlinge.

Eine Abfahrt gibt es genau einmal: Sie steht erst im Spielstand der Insel, dann entsteht die Reisedatei; die Datei verschwindet erst, wenn die Ankunft gespeichert ist.

## 5. Tausch und Überfall
- **Tausch** (`TradeBehavior`, auf allen Karten mit Ökosystem): Ein Wesen bietet an, was es hält, wenn ihm das Gehaltene des anderen deutlich mehr nützt. Der andere nimmt an, wenn es auch ihm nützt. Preise gibt es nicht.
- **Überfall:** Räuber nehmen herumliegende Nahrung, bringen sie aufs Boot und fahren nach höchstens vier Stücken heim. Wer dabei steht, mit dem gibt es Streit; Schaden entsteht nur durch ausgeführte Angriffe.
- **Fairness (Vorschlag, der Nutzer entscheidet):** keine Überfälle auf Inseln im ersten Jahr, mit weniger als 8 Wesen oder mit weniger als halb so vielen Erfindungen.

## 6. Grenzen
Kein Kentern, keine Strömung, keine Tiere auf Booten, keine Tiere auf den Inseln der Welt. Nicht verifiziert: Grafikkarte, Windows (auch der zweite Prozess dort), Bedienung von Hand.
