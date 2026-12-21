# Landwirtschaft und Haltbarmachen (Alpha 1.11)

Plan: `docs/plan_alpha_1_11.md`. Werte: `data/config/agriculture.json` (Spielwerte, `unverified`). Prüfungen:
`tests/test_husbandry.gd` Z7–Z12.

## Felder entstehen nur durch Handlungen
| Handlung | Wirkung | Bilanz |
|---|---|---|
| `collect_seed` | Samen einer Art aus der Samenbank der Bodenzelle (höchstens 50 g) → Saatgut-Stück | Ökosystem: Abfuhr (Trockenmasse, Stickstoff) |
| `prepare_soil` | Bodenzelle (2 × 2 m) lockern; Pflanzen anderer Arten (keine Bäume) → Streu; 16 Tage Keimfaktor 3 | Ökosystem: Pflanzen → Streu (geschlossen) |
| `sow_seed` | Saatgut oder Körner (F001 → Wildgetreide W001) in die Samenbank der Zelle | Nahrung: „gesät“; Ökosystem: Zufuhr |
| `water_plant` op fill/pour | Wasser aus einem Gewässer schöpfen / auf den Boden gießen (bis zur Speicherfähigkeit) | Wasserkreislauf: geschöpft/gegossen; Gefäße: geschöpft = gegossen + darin |
| `seal_container` | Korb mit Fett (≥ 50 g) oder Lehm (≥ 300 g) abdichten | Nahrung: „als Werkstoff verbraucht“ |
| `harvest_part`, `transport_harvest` | vorhandene Ernteteile ernten, in den Vorrat tragen (wie Aufnehmen/Einlagern) | wie bisher |
Arbeit beim Vorbereiten: 3.000 J/m² ÷ Werkzeugfaktor (Grabstock 1, Hände 0,4) bei höchstens 30 W.

## Wissen
Je Art und Wesen eine Stufe: **gesehen** → **essbar** (Nahrungsquelle der Art bekannt) → **Keimung beobachtet** (Keimling einer
essbaren Art in 6 m gesehen) → **gesät** (eigene Saat gekeimt) → **gepflegt** (eigenes Feld vorbereitet oder gegossen) →
**geerntet** (auf dem eigenen Feld). Die Option „säen“ gibt es nur ab „Keimung beobachtet“, mit Körnern in der Hand, in einer
Jahreszeit mit Keimung, nahe dem Lebensbaum, satt und im Tagesbudget (3). Ein Sprachmodell kann nichts davon erzeugen.

## Haltbarmachen
- **Trocknen:** nur ausgebreitete Portionen (`dry_food`; auf einer Matte × 1,5), bei Tag (Licht > 0,3) ohne Regen: +0,03 je
  Spielstunde; 60 % des Wassers der Nahrungsart verdampfen beim vollen Trocknen; Verderb × (1 − 0,8 × getrocknet).
- **Räuchern:** im Rauch eines Feuers (≥ 300 W in 1,2 m, `smoke_food`): +0,15 je Stunde, trocknet halb so stark; Verderb × (1 − 0,7 × geräuchert).
- **Fett auslassen:** Fett-Portion (F006) bis 0,7 m am Feuer (`render_fat`): +0,5 je Stunde; Verderb × (1 − 0,9 × ausgelassen).
- **Gerben:** saubere Haut mit Innereien (0,3 kg/m², 600 s/m², `tan_hide`) oder 6 Stunden im Rauch. Rohe Haut verrottet
  (Abnutzung 4 % je Tag), gegerbte nicht.
- Wasser verdampft (Nahrungsbilanz „getrocknet“), Energie und Nährstoffe der Portion bleiben (mehr je kg).
- **Öl pressen:** nicht umgesetzt – es gibt keine Ölpflanze.

## Szenario zum Nachspielen
`godot --headless --path . -s res://tools/run_husbandry_tests.gd -- --only=_t08` (Säen und Keimung), `--only=_t09` (Bewässern).
