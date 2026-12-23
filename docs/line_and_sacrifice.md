# Einfluss, eigene Linie, Opferung – und der Weg zurück (Alpha 1.14, Entscheidung D23)

Fachdokument zur Entscheidung **D23** des Nutzers (23.12.2026): Einer hat immer mehr das Sagen; will er nur Kupferwesen, opfert er die
anderen und gibt Kupfer in den Baum; will ein Normaler keine Veränderten, opfert er sie und führt zurück zum Ursprung.
Betrifft ausschließlich die fiktiven Pflanzenwesen des Spiels. Plan und Nachweise: `docs/plan_alpha_1_14.md` (S21–S27, M1–M12).
Alle Zahlen sind **Spielwerte ohne Quelle** (`unverified: true`) in `data/config/society.json` (`leadership`, `ideal`, `sacrifice`).

## 1. Grundsätze
| Regel | Herkunft |
|---|---|
| **Möglich, nie zwingend.** Verfolgung kann entstehen, muss aber nicht | Prompt 10 §10 |
| **Kein Merkmal ist besser.** Die Konfiguration nennt kein Material und kein Merkmal; die Richtung kommt aus eigenen Haltungen (D22) und Erfahrungen | Prompt 4 §4, 7 §11 |
| **Führung befiehlt nicht.** Einfluss gewichtet Antworten, jedes Mitglied entscheidet selbst | Prompt 10 §7 |
| **Nur ausgeführte Handlungen wirken.** Festhalten ist eine Kräftefrage, kein Statusfeld | Prompt 10 §12, §13 |
| **Lebend in den Baum nur über diesen einen Vorgang.** Reine Ressourcenaufnahme, keine Merkmalsaufnahme | Prompt 7 §7 |
| **Ein Zähler.** Für ein offenes Gründungsprojekt zählt ein geopfertes Wesen genau einmal | Prompt 7 §12, 10 §16 |

## 2. Einfluss: „einer hat immer mehr das Sagen“ (`LeadershipSystem.influence`)
Je Gemeinschaft 0 … 1. Jede angenommene Bitte und jedes angenommene Vorhaben hebt ihn um 0,08 × (1 − Einfluss), jede Ablehnung senkt ihn
um 0,12 × Einfluss; ohne neue Vorschläge schwindet er (Zeitkonstante 16 Spieltage). Er macht Zustimmung wahrscheinlicher und hilft, als
Führung anerkannt zu werden. Gemessen (M1): fünf angenommene Vorschläge an sieben Mitglieder: 0 → 0,92.

## 3. Eigene Linie (`IdealSystem`)
**Wunsch.** Ein Wesen will eine Linie nur, wenn es die anderen im Mittel ablehnt (unter −0,2) und seinesgleichen näher steht:
- mit eigenem Körpermal (Kupfer, Stein, Hörner …): **„nur Wesen mit …“**. Wer für sein Mal bewundert oder gemieden wurde, hängt mehr daran;
- unverändert: **„zurück zum Ursprung“** (keine Fremdteile, keine Hörner).

**Vorschlag.** Nur die anerkannte Führung mit Einfluss ab 0,3 bringt eine Linie ein, in einer Gemeinschaft ab fünf Mitgliedern, höchstens
einmal je Spieltag. Jedes Mitglied, das sie hört, nimmt selbst Stellung (zustimmen, widersprechen, abwarten): Vertrauen und Einfluss des
Vorschlagenden, eigene Haltung zu den Betroffenen, Freunde unter ihnen, Mitgefühl – und ob es selbst betroffen wäre. Die Linie **gilt**
nur mit mindestens drei Anhängern und mehr Zustimmung als Widerspruch; sie scheitert, wird aufgegeben oder endet mit dem Tod der Führung.

**Folgen einer geltenden Linie:**
| Wer | Was |
|---|---|
| Anhänger von „nur Wesen mit Kupfer“ | tragen liegendes Kupfer zum Lebensbaum; er baut es in den Nachwuchs ein (`docs/reproduction_and_trees.md` 3a) |
| Anhänger von „zurück zum Ursprung“ | geben kein Kupfer an den Baum; Tiermerkmale verblassen, wenn sie niemand mehr trägt |
| Führung | fordert die Opferung eines Wesens in Sicht, das nicht dazugehört und das sie ablehnt – nur wenn Anhänger nah genug stehen |
| Betroffene | **passen sich an** (bauen sich Kupfer ein oder nehmen es heraus), fliehen, wehren sich oder **spalten sich ab** und ziehen weg |

## 4. Opferung (`SacrificeSystem`)
1. **Forderung**, hörbar bis 10 m. Jeder Zuhörer entscheidet: mitmachen, dem Ziel beistehen (Vertrauen, Mitgefühl, Mut, Solidarität
   anderer Betroffener) oder fernbleiben. Hungrige und Verletzte machen nicht mit. Ist die Kraft der Willigen kleiner als das 1,2-Fache
   der Kraft des Ziels und seiner Helfer, scheitert die Forderung und kostet Einfluss.
2. **Ergreifen**: mit Greifhand in 1,2 m. Kraft = 0,5 × Gewicht × Vitalität × Greifen (wie beim Drücken gegen ein Tor). Das Ziel hat eine
   Schrecksekunde (Vorsichtige sind schneller) und flieht dann; nach 60 s ohne Erfolg ist es entkommen.
3. **Führen**: Der Stärkste zieht das Ziel hinter sich her, die Last bremst ihn; alle zahlen Arbeit. Lässt jemand los (Hunger, Verletzung,
   Sinneswandel) oder kommen Helfer, reicht die Kraft nicht mehr und das Ziel **reißt sich los**.
4. **Baum**: 20 s festhalten, dann nimmt der Baum es auf (`LifeTreeModule.take_body`): Biomasse und Stickstoff ins Beet gebucht, Metall und
   Stein bleiben als Stücke liegen, kein Körper mehr in der Welt, Datensatz und Abstammung bleiben.
5. **Zeugen**, die die Linie nicht tragen, verlieren Vertrauen zur Führung und zu den Beteiligten und überdenken ihre Haltung.

## 5. Fremdteile durch die Wesen selbst (Entscheidung D22 d, `CareSystem.build_in`, `take_out`)
Einbau und Ausbau sind Eingriffe wie Nähen oder Trepanation: Werkzeug mit Funktion „schneiden“ in der Hand oder in Reichweite, ein Stück mit
genug Masse (der Rest bleibt liegen), Zustimmung (Vertrauen ab 0,6; am eigenen Körper immer), 90 bzw. 60 s, eine Wunde und ein Risiko, das
mit Erfahrung sinkt. Ohne Linie ahmt nach, wer das Material an einem anderen **bewundert**.

## 6. Spielstand
Format 6 bleibt. Im Abschnitt `society` nur, wenn belegt: `leadership.influence`, `ideals` (Linien mit Stellungnahmen und Verlauf),
`sacrifices` (Fälle mit Beteiligten, Phase, Verlauf). Beim Wesen: `death.im_baum`. Laden mitten in einer Opferung setzt den Ablauf fort (M9).

## 7. Grenzen
- Gesten und Rufe der Beteiligten haben keine eigene Animation (Gehen, Stehen, Arme heben); keine Darstellung von Gewalt am Baum.
- Haltende bilden keinen Körperkontakt ab: „festhalten“ ist Nähe plus Kraft.
- Es gibt keine Verhandlung über eine Linie (nur annehmen, ablehnen, aufgeben) und keine Linie zwischen Gemeinschaften.
- Ollama bekommt Linien und Opferungen nicht als Auftrag; alle Entscheidungen fallen lokal.
- Spontanes Vorkommen ist ein **Messwert** des Beobachtungslaufs, kein garantiertes Ergebnis (`docs/test_results.md`).

## 8. Prüfen und beobachten
`godot --headless --path . -s res://tools/run_power_tests.gd` (M1–M12) · Gemeinschaftsfenster (Taste U): Einfluss, Linie, Opferungen ·
Göttermenü „Metall oder Stein in den Lebensbaum geben“, „Teil in ein Wesen einbauen“.
