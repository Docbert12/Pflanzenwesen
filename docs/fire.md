# Feuer (Alpha 1.10)

Plan: `docs/plan_alpha_1_10.md`. Werte: `data/config/fire.json` (Spielwerte und Annahmen), Brennstoffdaten in den Materialdateien
(`combustion`). Prüfungen: `tests/test_fire.gd` (F1–F13, F16–F22).

## Verbrennung
Ein Stück aus brennbarem Stoff brennt ab seiner **Zündtemperatur**. Je Schritt verbrennt `dm = Abbrand × Oberfläche × Luft × dt`
(Luft = 1 offen, 0,08 unter einer Erdabdeckung). Freigesetzt: `E = dm × Brennwert` (Holz 18,6 MJ/kg, Pflanzenfaser 16 MJ/kg,
frisches Gewebe 1,6 MJ/kg nach Abzug der Verdampfungswärme, Fett 30 MJ/kg, Holzkohle 30 MJ/kg – Annahmen). Aufteilung: bis zu
30 % hält das Stück auf Flammentemperatur (1.000 K), 30 % strahlen auf Stücke im Umkreis von 1,5 m (Anteil Fläche ÷ 4πr²), der
Rest geht in die Umgebung. Die Energie steht als Quelle `fire_energy_j` in der Wärmebilanz; die Bilanz bleibt geschlossen.
**Produkte:** Asche (Aschegehalt) als Stück am Ort; Gase ins **Atmosphärenreservoir** (unbegrenzt, nur gezählt: verbrannt,
O₂ 1,4 kg, CO₂ 1,8 kg, H₂O 0,6 kg je kg Holz). **Ende:** kein Brennstoff, Regen über 1 mm/h (offenes Feuer), Rest unter 2 g.

## Natürliches Feuer
**Trockenheit** = Stunden seit dem letzten Regen ÷ 24 × Faktor der Jahreszeit (Frühling 0,5, Sommer 1, Herbst 0,9, Winter 0,2;
Schnee 0). Ein **Blitz** zündet nur bei Trockenheit ≥ 0,5: Stücke am Einschlag und die Rasterzelle des Ökosystems.
**Schwelbrand:** Bei Gewitter regnet es schon vor dem ersten Blitz. Deshalb trifft ein Blitz das nächste Holz im Umkreis von 6 m (Strauch
oder toter Ast), und mit 25 % glimmt es dort weiter. Man sieht nur Rauch. Sobald es nicht regnet und die Trockenheit reicht, flammt die
Zelle auf, und zwei brennende Äste fallen vom Strauch (Holz und Stickstoff abgebucht). Sonst verglimmt die Glut nach 12 bis 72 Stunden.
Blitzfeuer werden oft erst nach Stunden bis Tagen entdeckt (Moris u. a. 2023, Earth Syst. Sci. Data 15, 1151–1163); die Zahlen sind Spielwerte.
**Vegetationsfeuer:** Eine Zelle (4 m²) verbrennt Streu, Blätter und einen Teil des Holzes nebeneinander (0,02 kg/s × (0,5 + Trockenheit)).
Ausbreitung in Nachbarzellen mit 0,03/s × Trockenheit × Trockenheit des Bodens dort × (1 + 0,15 × Wind in Ausbreitungsrichtung). Auf
feuchtem Boden (ab 50 % des Speichers) springt nichts über, bis 10 % voll. Es verbrennen 30 bis 90 % des Brennbaren; Wurzeln und Reserven
bleiben, die meisten Pflanzen treiben wieder aus. Eine ausgebrannte Zelle brennt zehn Spieltage nicht noch einmal. Höchstens 60 Zellen
zugleich; Regen löscht alle. Gebucht als Abfuhr (`burned_dm`); die Hälfte des Stickstoffs entweicht, der Rest geht in den Boden.
Brennbare Stücke in der Zelle fangen nach ihrer Zündzeit Feuer (3-cm-Ast nach rund 10 s bei 30 kW/m²).
**Gemessen** („Lichtung im Jahreslauf“, Sommer, ein Tag ohne Regen, 4 bis 5 Feuer je Stufe): im Mittel (Median) 1 Zelle bei 40 % Bodenfeuchte,
10 Zellen bei 30 %, rund 230 von 256 bei 5 bis 20 %. Groß wird ein Feuer also nur in der Dürre.

## Feuer machen
- **Feuerbohrer** (`fire` op `drill`): Reibleistung `P = 0,4 × Andruck (3 N je kg Körper × Greifen) × Umfangsgeschwindigkeit`;
  die Hälfte erwärmt 0,5 g Bohrmehl (Verlust 0,02 W/K). Mit den Händen (0,4 m/s) bleibt ein 14,5-kg-Wesen bei rund 175 K über der
  Luft – keine Glut. Mit einem Bogen (1.9) als **Bogenbohrer** (1,5 m/s) entsteht nach rund 40 s Glut (400 °C), der Zunder brennt.
  Die Arbeit kommt aus dem Stoffwechsel (Leistung der Handlung).
- **Schlagfeuer** (`fire` op `strike`): Feuerstein in der Hand gegen Pyrit (Fund im Erzgestein); je Schlag entzündet ein Funke
  trockene Pflanzenfaser mit 12 %.

## Feuer nutzen
Fackel am Feuer entzünden (`light`), nachlegen (`feed`), Glut tragen (brennender Stab in der Hand) und an der Feuerstelle beim
Lebensbaum ablegen. **Wärme:** ΔT = 0,3 × P ÷ (4πr²) ÷ 10 W/(m²·K), höchstens 25 K – wirkt im Stoffwechsel und in der
Photosynthese wie wärmere Luft. **Licht:** auf Karten mit Jahreslauf sehen Wesen nachts 60 % so weit, im Feuerschein voll.
**Garen:** Portionen im Umkreis von 0,6 m eines Feuers ab 200 W werden gar; 20 % der Masse verdampfen (Nahrungsbilanz
„verdampft“), die Energie bleibt; gegart +10 % Verdauungsgrad, halber Verderb. **Holzkohle:** Holz unter zwei festen Zellen
verkohlt (25 % Ausbeute). **Verbrennungen:** wer in der Flamme steht (0,35 m, über 500 W), nimmt 0,05 Schaden je s am Rumpf, in einer brennenden Zelle 0,02;
die eigene Fackel verbrennt ihren Träger nicht.

## Entscheider der Wesen (`FireBehavior`)
Nur wenn ein Feuer brennt oder ein Wesen eine Fackel trägt: ans Feuer setzen (kalt), Portion zum Garen hinlegen, nachlegen,
Fackel entzünden und heimtragen (Feuerstelle). Wer ein Feuer sieht, merkt es sich (`tech.fire`).
**Flucht:** Kommt ein Vegetationsfeuer näher als 2,5 m, bricht ein Wesen ab, was es tut, und läuft an die sicherste erreichbare Stelle;
wer in der Flamme eines brennenden Stücks steht, tritt zurück. Tiere fliehen ab 6 m. Wege führen um Flammen herum, solange es einen Umweg gibt.
**Zusehen:** Neugierige Wesen sehen aus 5 m Abstand zu, zusammen höchstens 60 s in ihrem Leben. **Glut holen:** Brennt am Lebensbaum noch
nichts, hebt ein Wesen mit freien Händen einen brennenden Ast am kalten Ende auf und trägt ihn zur Feuerstelle. **Feuer erhalten:** Liegt dort
weniger als 1 kg Holz, holt jemand einen Ast, den er kennt, vor allem bei Kälte, und legt ihn nach. Werkzeug, Körbe und Speere kommen nicht ins Feuer.
**Verbrannte Teile:** Verbrennt der Stiel eines Werkzeugs, fällt es auseinander; Lager, Bauwerk, Behälter und Hand lassen das Stück los.

## Darstellung (`FireViews`)
Gezeichnet wird, was im `FireSystem` brennt: Stücke, die höchstens 0,5 m auseinanderliegen, sind ein Feuer, jede brennende Rasterzelle ist
eines. **Flammenhöhe** nach Heskestad (1984): L = 0,235 · Q^0,4 − 1,02 · D (Q in kW, D = Durchmesser der Brandfläche in m), begrenzt auf
0,08 bis 3 m. Sieben Äste (94 kW) brennen damit 0,94 m hoch. Der **Rauch** zieht mit dem Wind des Wetters, unter Erde gibt es nur Rauch.
Eine **Fackel** wird hochgehalten, ihre Flamme sitzt am freien Ende. Höchstens 48 Feuer und 5 Lichter im Umkreis von 80 m um den Blick.
Bilder: `tools/capture_fire.gd`. **Unter Wasser brennt nichts:** Stücke und Streu unter dem Wasserspiegel lassen sich nicht anzünden, ein
brennendes Stück, das hineinfällt, geht aus.

## Grenzen
Kein wasserdichtes Gefäß (Kochen mit heißen Steinen ab 1.13); keine Ofen-Luftzufuhr
(1.13); Rauch hat keine Wirkung; Früchte an brennenden Pflanzen verbrennen nicht mit; von einem Lagerfeuer springt nichts auf die Wiese über.
