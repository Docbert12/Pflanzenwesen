# Aufzeichnungen, Bücher, Papier und Sammlungen (Alpha 1.16)

Quellen im Code: `scripts/culture/document_system.gd`, `copying_system.gd`, `knowledge_collection.gd`, `scripts/technology/paper_system.gd`,
`scripts/ui/document_viewer.gd`, `knowledge_collection_viewer.gd`, `learning_inspector.gd`, `scripts/generation/sign_texture.gd`.

## 1. Aufbau einer Aufzeichnung
Nummer, Zeichensystem, Autor, Zeit, Art (Tafel, Blatt, Kerbholz, Siegelabdruck, Tafelbuch, Kodex), Träger mit Platzzahl und Abschnitte. Ein Abschnitt
hat Art, Satzbau (`fmt`), Zeichenfolge, Lesbarkeit je Zeichen, Platz auf dem Träger, Quelle (`src`), Bezugsnummern und bei Abschriften die Fehlerliste.
Der Inhalt darf falsch sein; nichts daraus wirkt auf die Welt.

## 2. Beschädigung
| Ursache | Wirkung |
|---|---|
| Schaben, Schleifen, Abtrag | Lesbarkeit sinkt um Abtragstiefe ÷ Rillentiefe |
| Bruch, Zerteilen (1.8) | jedes Zeichen liegt danach auf genau einem Teilstück; zerschnittene Abschnitte sind als „gebrochen“ gekennzeichnet |
| Hitze | organische Träger verkohlen ab 480 K, Wachs verläuft ab 318 K |
| Nässe | Tinte ohne Bindemittel verblasst schneller; ungebrannter Ton wird weich; Papier zerfällt |
| Glätten von Wachs und weichem Ton | löscht mit Absicht |

Ein Zeichen unter 0,4 ist nicht mehr zu erkennen. Verschwindet ein Träger, ist sein Teil der Aufzeichnung verloren; ein Buch behält die übrigen Seiten.

## 3. Abschreiben
Vorlage und eigener Träger müssen in Reichweite liegen. Je Zeichen 0,4 % Fehler bei bekannten und 3 % bei nur nachgemalten Zeichen: ausgelassen, mit
einem ähnlichen Zeichen verwechselt oder eine Menge um einen Strich falsch. Unleserliches bleibt eine Lücke. Jede Abschrift trägt Ursprung und Kette;
für die Sicherheit zählt nur der Ursprung.

## 4. Bücher
Mindestens zwei Seiten und eine Schnur (6 cm je Seite). Tafeln brauchen ein Loch, Blätter werden durchstochen. Das Buch ist ein Verbund mit der Masse
seiner Teile; aus Papier, Papyrus oder Pergament heißt es Kodex, sonst Tafelbuch. Löst sich die Schnur, sind die Seiten wieder einzeln.

## 5. Papier, Papyrus, Pergament, Tinte
| Schritt | Modell |
|---|---|
| einweichen | Fasern nehmen das Doppelte ihrer Masse an Wasser aus einem Gefäß auf, 6 Spielstunden |
| zerstampfen | 40 kJ je kg trockener Faser |
| schöpfen | Netz oder Matte als Sieb, bis 30 × 22 cm, 60–250 g/m² |
| pressen | Stein ab 3 kg, Wasser von 400 % auf 120 % |
| trocknen | nach Luftfeuchte und Wärme; unter 8 % trocken |
| nass | 5 % der Festigkeit, nach vier Stunden im Nassen Faserbrei |

Papyrus: Streifen kreuzweise gelegt und geklopft. Pergament: geschabte, ungegerbte Haut, gespannt getrocknet. Tinte: Farbpulver, Wasser und – wenn da –
Honig, Beeren oder Fett als Bindemittel. Die Wasserbilanz aller Fasern und Blätter wird geprüft. Alle Zahlen sind Spielwerte.

## 6. Sammlungen
Eine Sammlung ist ein Lagerplatz mit mindestens zwei Aufzeichnungen, den ein Wesen geordnet hat. Wer dort war, kennt Ort und Bestand von diesem Tag.
Zugangsregeln (frei, Gruppe, nur Beteiligte) sind anerkannte Regeln – sie hindern niemanden körperlich. Ein Verzeichnis ist eine Aufzeichnung wie jede
andere und veraltet.

## 7. Speichern
Abschnitt `culture.writing` (nur wenn benutzt): `symbols`, `documents`, `collections`, `measures`, `paper`. Laufende Schreib- und Abschreibvorgänge stehen in der
Handlung und werden fortgesetzt. Einzelheiten: `docs/save_format.md`.
