# Zähmung und Zucht (Alpha 1.11)

Plan: `docs/plan_alpha_1_11.md`. Werte: `data/config/husbandry.json` (Spielwerte, `unverified`). Prüfungen:
`tests/test_husbandry.gd` Z1–Z6.

## Beziehung
Jedes Tier merkt sich einzelne Pflanzenwesen (`Animal.known[id]`): **Gefahr** (seit 1.9, Halbwertszeit), **Vertrautheit**,
**Vertrauen**, Zähler guter und bedrohlicher Kontakte, gelernte Antwort auf das Signal **„folgen“**. Die Werte vergehen langsam
(Vertrautheit 2 %, Vertrauen 1 %, Folgen 3 % je Spieltag als Halbwertsrate). Jungtiere beginnen leer.

- **Gewöhnung:** ein Wesen in höchstens 6 m, das nicht angreift, erhöht die Vertrautheit je Sekunde um 0,0008 × (1 − Vertrautheit).
- **Gute Kontakte:** ruhige Annäherung (`approach_animal`, alle 3 s in 1,4 m), Füttern aus der Hand (`feed_animal`, stärker bei Hunger).
  Vertrauen wächst nur mit Vertrautheit (voll ab 0,25), × Grundzahmheit der Art (Pflanzenfresser 1, Allesfresser 0,6,
  Fleischfresser 0,25, Schattenwolf 0,15) × Gen „tameness“ × Temperament (0,6 + 0,8 × Mut) × (1 − 0,7 × Verletzung) × (1 − Gefahr).
- **Bedrohliche Kontakte:** Schlag/Stoß (−0,6), Wurf/Pfeil (−0,4), Flucht ausgelöst (−0,03) – Vertrauen und Folgen sinken, Gefahr steigt.
- **Zahm** gegenüber einem Wesen: Vertrauen ≥ 0,6 und Vertrautheit ≥ 0,5. Der Fluchtabstand vor diesem Wesen schrumpft auf
  (1 − 0,9 × Vertrauen); vor anderen Wesen flieht das Tier wie bisher. Kein Eigentum: nirgends steht ein Besitzer.
- **Folgen:** Signal (`signal_follow`) an ein zahmes Tier; mit Futter bis 30 s danach lernt es (+0,08 × (1 − Folgen)), ohne nur wenig.
  Ab 0,5 folgt es dem Wesen 30 s lang in 2 m Abstand (bis 25 m; Hunger geht vor).

## Zucht
Gen **„tameness“** (0,5 … 1,5): Jungtier = Mittel der Eltern, mit 30 % eine Normalabweichung (σ = 0,05 × Bereich, wie 1.9).
Tiere ohne das Gen (Startbestand) gelten als 1. Auslese entsteht, wenn Wesen nur bestimmte Tiere zusammenführen (geführte, zahme
Tiere); gepaart wird nur nach den Regeln der Tiere. Prüfung Z5: Auslese der beiden zahmsten über 6 Generationen hebt das Mittel,
zufällige Paare nicht; gezüchtete Zahmheit lässt schneller Vertrauen fassen. Domestikation (Gen) und Zähmung (Beziehung) bleiben getrennt.

## Lastentragen
Geschirr: Hautstücke (zusammen ≥ 0,25 m²) und eine Schnur (≥ 150 N), Verbund mit Methode „geschirr“ (`PackAnimal.build_gear`).
Anlegen (`attach_carrying_gear`) nur an einem zahmen, folgenden Vierbeiner mit Tragfähigkeit. Tragfähigkeit = `carry_kg` der
Excel-Stufe × Größe, höchstens Reißkraft des Gurts ÷ 9,81. Laden (`load_animal`): gehaltene, getragene oder freie Gegenstände in
Reichweite; zu schwer → abgewiesen. Last folgt dem Rücken, verlangsamt (bis −50 % bei voller Last) und kostet Bewegungsenergie wie
eigene Masse. Abladen (`unload_animal`) und Tod lassen alles als Gegenstände liegen.

## Szenario zum Nachspielen
`godot --headless --path . -s res://tools/run_husbandry_tests.gd -- --only=_t04` (Folgen lernen), `--only=_t06` (Lastentragen).
