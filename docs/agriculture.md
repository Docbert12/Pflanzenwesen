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

## Gären und Mikroben (Nachtrag D21)
Ein **Gäransatz** liegt in einem dichten Gefäß (genähter Hautbeutel, abgedichteter Korb; Tongefäß ab 1.13): Nahrung + Wasser aus
dem Gefäß (+ Salz). Darin wachsen vier Populationen (Stufe B, ohne Krankheit): **Hefen** (Zucker → Ethanol + CO₂, 0,511/0,489),
**Milchsäurebakterien** (Zucker → Milchsäure), **Essigbakterien** (nur offen: Ethanol + 0,6946 O₂ → 1,3035 Essigsäure + 0,3911
Wasser), **fremde Mikroben** (Atmung = Verderb). Wachstum je Stunde: μ = μ_max · f(T) · S/(K+S) · Hemmung · (1 − X/X_max) mit
Kardinaltemperaturen f(T) (CTMI, Rosso 1993) und Hemmung durch Alkohol, Säure und Salz; Stärke (Korn, Knolle) wird erst durch die
Enzyme des Korns verzuckert. Produkte beim Entnehmen nach Anteilen: **Wein** (Frucht, ≥ 2 % Alkohol), **Bier** (Korn), **Essig**
(≥ 2 % Essigsäure), **Sauerkohl** (Blätter, Milchsäure), **Sauerteig** (Korn als Teig mit Milchsäure), sonst Gärgut oder verdorben.
Bilanzen: Nahrungsbilanz mit Gas ab, O₂ zu, Wasser zu, Salz zu und den Ansätzen im Bestand; Wärme der Umsetzung (reale
Reaktionsenthalpie) als Quelle `chem_energy_j` der Wärmebilanz. Alle Kinetik-Werte sind Annahmen (`agriculture.json → ferment`).
**Natürlicher Anlass:** liegende reife Beeren gären an der Schale bis 3 % Alkohol. Wer Gegorenes isst, kennt die Gärung
(`tech["ferment"]`) – nur dann setzt ein Wesen selbst einen Ansatz an.

## Salz (Nachtrag D21)
Meerwasser (Gezeitengebiet) bringt **35,9 g Salz je Liter** mit. In einem Gefäß am Boden verdunstet Salzwasser in der Sonne
(Licht × 600 W/m² × 0,7 ÷ 2,45 MJ/kg, dazu Grundverdunstung; Regen hält an); über der Löslichkeit (0,36 kg je kg Wasser)
kristallisiert Salz aus. Eine mit Lehm abgedichtete **Matte** ist eine flache Pfanne (1 cm Wasser über ihrer Fläche).
Salz abkratzen gibt ein Stück aus `salt`; **Einsalzen** macht das Salz zum Teil der Portion (Salzanteil hemmt den Verderb voll ab
10 %). Salzbilanz: aus dem Meer = gelöst + kristallin + abgekratzt + in den Boden + in Gäransätze. Offen: Steinsalz und
Solequellen (Generator-Version 3), Sieden im Tongefäß (1.13).

## Wildbienen, Honig, Wachs (Nachtrag D21)
Wilde **Bienenvölker** (Bienen, Honig, Waben) leben in Hohlräumen an Strauchstandorten des Waldes (beim neuen Spiel fest aus dem
Startwert). Je Bio-Tag: Nektar = 0,5 kg je kg Bienen × Tracht (Frühling 0,7, Sommer 1, Herbst 0,25, Winter 0) bei mindestens
12 °C – als Zufuhr gebucht; Honig reift (40 → 82 % Zucker, Wasser verdunstet); Unterhalt 0,03 kg Honig je kg Bienen; Brut bei Tracht
und Vorrat, Altern, Verhungern; Waben aus Honig (8 kg je kg Wachs). Im Frühling schwärmt ein starkes Volk in einen freien Hohlraum
– auch in einen **hingestellten Korb** (Imkerei). **Ernte** gibt Honig (Portion) und Waben (Stück `beeswax`); die Bienen stechen,
Rauch eines Feuers in 2,5 m beruhigt sie. **Kerze:** Wachs um eine Schnur geknetet, brennt mit der Rate des Dochts (≈ 7 g/h,
≈ 80 W, Licht). **Wachstafel:** warmes Wachs (≥ 45 °C) 2 mm auf flachem Holz. **Öl:** Wildkohlsamen pressen (40 % Öl; Ausbeute
mit Stein 30 %, mit den Händen 15 %), Rest Presskuchen.

## Szenario zum Nachspielen
`godot --headless --path . -s res://tools/run_husbandry_tests.gd -- --only=_t08` (Säen und Keimung), `--only=_t09` (Bewässern).
