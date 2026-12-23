# Anderssein: Bewunderung, Abscheu, Gewöhnung – und Fremdteile im Körper (Alpha 1.7)

Fachdokument zur Entscheidung **D22** des Nutzers (23.12.2026). Plan und Nachweise: `docs/plan_alpha_1_7.md` (G12–G18, V13–V20).
Alle Zahlen sind **Spielwerte ohne Quelle** (`unverified: true`) in `data/config/mind.json → appearance` und
`data/config/creature_defaults.json → inlays`.

## 1. Grundsätze
| Regel | Herkunft |
|---|---|
| **Keine eingebaute Bewertung.** Kein Material, keine Farbe und keine Form ist gut oder schlecht; die Konfiguration kennt kein Vorzeichen | Prompt 4 §4, Prompt 7 §11 |
| Eine Haltung entsteht aus **Wahrnehmung, Charakter und Erfahrung** des Betrachters | Prompt 7 §11, Prompt 10 §10 |
| **Keine Feindschaft** wegen Mutation oder Fremdteilen: es gibt nur zeigen, hingehen, Abstand halten, mehr oder weniger helfen | Prompt 10 §2 |
| Nur **Sichtbares** zählt, nie Gene. Fehlende Gliedmaßen gelten nicht als „Aussehen“ (Verletzungen haben eigene Ereignisse) | Prompt 4 §8 |
| Fremdteile gehören zum **aktuellen Körper**: nicht vererbt, nie Biomasse | Prompt 7 §3, §6 |

## 2. Wie ein Wesen Anderssein bemerkt (`AppearanceSystem`)
Jedes Wesen führt ein **Gewohnheitsbild** (`Creature.looks`): Mittelwert und Streuung von Größe, Beinlänge, Blattzahl, Blattgröße,
Haut- und Blattfarbe (OKLab), Anteile der Blattformen und Fremdmaterialien – gewichtet mit der Zeit, die es andere **gesehen** hat
(gleitend über 1.200 s Anblick). Alle 3 s vergleicht es jedes sichtbare Wesen damit:
- Zahlen und Farben: Abweichung ÷ Streuung; unter 1,5 fällt nichts auf, ab 4 voll.
- Formen und Materialien: je seltener gesehen, desto auffälliger; ab einem Anteil von 40 % ist es normal.
- Umgekehrt (seit 1.9): Trägt fast jedes gesehene Wesen dasselbe Fremdmaterial, fällt auf, wer es **nicht** trägt („ohne Kupfer“).
- Startwesen kennen ihresgleichen schon einen Spieltag lang (ohne Fremdteile), **Neugeborene kennen nichts** und finden nichts sonderbar.

## 3. Was daraus wird
Haltung = Neuheit + Einfluss anderer + Erfahrung, begrenzt auf −1 (Abscheu) … +1 (Bewunderung), ab ±0,25 benannt:

| Anteil | Formel | Bedeutung |
|---|---|---|
| Neigung (erster Eindruck, bleibt) | 1,2 × (Neugier − Vorsicht) + 0,4 × (0,5 − Hunger) | wer neugierig ist, ist angezogen; wer vorsichtig oder hungrig ist, abgestoßen |
| Neuheit | 2,0 × Neigung × Auffälligkeit × Gewöhnung (hinunter auf 20 %, Zeitkonstante 900 s Anblick) | man gewöhnt sich an jeden Einzelnen |
| Einfluss anderer | je gesehener Geste ±0,15 × Vertrauen zum Zeigenden, höchstens ±0,35 | nur wenn einem das Aussehen selbst schon auffiel |
| Erfahrung | 1,5 × (2 × Vertrauen − 1) × n ÷ (n + 2) | wiederholte Hilfe überwiegt am Ende |

**Verhalten** (Optionen des einen `DecisionSystem`, alle fallen mit dem Hunger und entfallen bei kritischem Hunger): einmal staunen,
wenn etwas neu auffällt; Bewunderung oder Abscheu zeigen (Handlung `show_regard`, 2,5 s, sichtbar bis 8 m); Bewunderte eher aufsuchen;
zu Gemiedenen nicht hingehen und Abstand halten (3,5 m); Bitten eher oder seltener erfüllen (±0,25).

**Selbstbild:** Ein Wesen vergleicht auch den eigenen Körper (ohne den Kopf, den es nicht sieht) mit dem Gewohnten und merkt „ich bin
anders“. Gezeigte Bewunderung und Abscheu verändern sein Selbstbild (−1 … +1, klingt über 3 Spieltage ab): Gemiedene ziehen sich
zurück, Bewunderte gehen eher auf andere zu.

## 4. Fremdteile einbauen (Göttermenü G)
„Teil in ein Wesen einbauen“: Stein, Kupfer oder Holz an Brust, Stirn, Oberarmen, Oberschenkeln; ein **fehlender** Unterarm bekommt
eine Prothese. „Eingebautes Teil ausbauen“ legt es als Stück mit derselben Masse neben das Wesen.

| | Stein | Kupfer | Holz |
|---|---|---|---|
| Härte (Materialdaten) → fängt Stöße ab | 6 → 60 % | 3 → 30 % | 2 → 20 % |
| Bruchverhalten → Abnutzung je abgefangenem Schaden | spröde → 1,0 | zäh → 0,1 | faserig → 0,5 |
| Platte an der Brust (Beispiel, Körper 11,7 kg) | 1,18 kg, Tempo × 0,91 | 3,9 kg, Tempo × 0,75 | 0,3 kg, Tempo × 0,97 |

- Schutz nur gegen mechanischen Schaden (Einsturz; Bisse und Schläge ab 1.9 und 1.14), nicht gegen Gift, Hitze, Hunger.
- Zerbricht ein Teil, liegt es als Stück am Boden. Höchstens 60 % der Körpermasse an Fremdteilen.
- **Fremdteile leben nicht:** kein Grundumsatz, kein Energie- oder Nährstoffspeicher, keine Kraft; sie kosten Bewegung und Tempo.
  Das gilt seit 1.7 auch für Prothesen (vorher vergrößerte Metall den Energiespeicher).
- Neue Materialien brauchen nur einen Eintrag in `inlays.materials` (Bronze 1.15, Eisen 1.19, tierische Teile 1.9).

**Seit Alpha 1.8 und 1.9 dazu:**

| Neu | Was man sieht | Wirkung |
|---|---|---|
| Feuerstein, Knochen, Geweih, Haut als Einbau; Stelle „Hörner“ | Platten, Ringe, zwei Hörner aus dem gewählten Material | Schutz und Verschleiß aus den Materialdaten, auch gegen Bisse |
| Körperbemalung (1.8) | gefärbter Körper | fällt auf, schützt nicht |
| Körperhülle aus Haut (1.9) | Rumpf, Oberarme und Oberschenkel in Hautfarbe | wärmt; fällt auf |
| gewachsene Hörner (1.9) | zwei Hörner am Kopf | vererbbar, nur aus Horn im Wurzelbeet; fangen 30 % der Stöße ab |
| Kupferwesen aus dem Lebensbaum (1.9, D23) | dünne Platten an Brust, Armen, Stirn | aus dem Vorrat des Baums (`docs/reproduction_and_trees.md`), nicht in den Genen |

## 5. Spielstand
Format 6 bleibt. Nur wenn belegt: `mind.looks` (Gewohnheitsbild, Selbstbild), `relations[id].regard` und `.shown_me`, Teile vom Typ
`inlay` im Körperplan. Spielstände bis 1.6 mit Prothesen: der Energiespeicher wird beim Laden auf das lebende Gewebe umgerechnet, der
Überschuss als Überlauf gebucht (geprüft am echten Prüfling `save_v6_alpha16_prothese.json`).

## 6. Grenzen
- Karten im Profil „statisch“ („Lichtung“): nur Fremdteile fallen auf, natürliche Unterschiede nicht (Gleichheitsnachweis).
- Haltungen gelten **einem** Wesen. Einstellungen zu Merkmalsgruppen und Vorurteile kommen mit 1.14 (`ReputationSystem.attitude`).
- Wesen bauen sich Teile noch nicht selbst ein (vorgesehen für 1.14 bei den einfachen Eingriffen).
- Gespräche über das Aussehen anderer gibt es noch nicht; Ollama bekommt Auffälligkeit und Haltung nur als Kontext.
- Kupfer leitet Wärme – eine Wirkung bei Kälte oder Hitze ist nicht modelliert.

## 7. Prüfen und beobachten
`godot --headless --path . -s res://tools/run_appearance_tests.gd` (38 Prüfungen) ·
`godot --headless --path . -s res://tools/beobachte_anderssein.gd -- <karte> <tage> <einbau_tag> <material> <wesen> <csv> <startwert>`
(Messwerte, keine Prüfung) · Bilder `docs/bilder/alpha17_anderssein.png` (gestellt), `docs/bilder/alpha17_goettermenue_einbau.png`.
