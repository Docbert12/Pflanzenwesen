# Zeit, Himmel und Klima (Alpha 1.3)

Fachdokument zu `docs/plan_alpha_1_3.md`. Es beschreibt, was **tatsächlich gebaut** ist; der Stand je Arbeitspaket steht im Plan (Abschnitt 4). Was hier fehlt, gibt es noch nicht.

## 1. Klimaprofil je Welt
Jede Welt hat genau ein Klimaprofil. Definiert sind sie in `data/config/climate.json` (`profiles`):

| Profil | Bedeutung |
|---|---|
| `gleichmaessig` | Stand bis Alpha 1.2: jeder Tag gleich, 12 Stunden hell, Mittag = volles Licht, Anzeige „Tag N“. Kein Kalender, keine Jahreszeiten. |
| `jahreslauf` | Kalender mit Jahreszeiten; Tageslänge, Licht und Sonnenrichtung aus Breite und Datum. |

- Eine **Kartenvorlage** wählt das Profil mit `"climate": {"profile": "…"}` und darf Werte überschreiben (`climate.calendar`, `climate.sky`). Ohne Angabe gilt `default_profile` (`gleichmaessig`).
- „Lichtung (klein, wie v0.6)“ ist `gleichmaessig` und dient als Gleichheitsnachweis (Prüfsummen wie Alpha 1.2). „Lichtung im Jahreslauf“ hat dasselbe Gelände mit `jahreslauf`. Alle Landschaftskarten sind `jahreslauf`.
- Das Profil und seine Werte stehen im **Spielstand** (Abschnitt `time.sky`: `climate_profile`, `calendar`, `sky`). Eine Welt behält ihren Kalender und ihre Breite, auch wenn sich die Vorgaben später ändern.
- **Spielstände bis Alpha 1.2** haben den Abschnitt nicht und laufen `gleichmaessig` weiter (Hinweis im Ladeprotokoll). Eine alte Welt bekommt nie unbemerkt ein neues Klima.
- Ein unbekanntes Profil oder ungültige Werte in Vorlage oder Spielstand werden mit Meldung abgewiesen, nicht ersetzt.

Code: `scripts/world/day_night_system.gd` (`DayNightSystem`, einzige Stelle für Tageszeit, Datum und Licht – `ctx.day_night`), Modul `time.sky` (`scripts/modules/time_module.gd`).

## 2. Kalender
`scripts/world/game_calendar.gd` (`GameCalendar`): reine Funktion der Simulationszeit, ohne eigenen Zustand. Dieselbe Zeit ergibt nach dem Laden dasselbe Datum.

| Größe | Vorgabe | Wo |
|---|---|---|
| Spieltag | 600 s | `data/config/life.json` → `day_night.day_length_s` |
| Spielbeginn | 07:12 Uhr | `day_night.start_time_of_day` = 0,3 |
| Tage je Jahreszeit | 8 | `climate.json` → `calendar.days_per_season` |
| Jahreszeiten | Frühling, Sommer, Herbst, Winter | `calendar.seasons` |
| Jahr | 4 × 8 = 32 Spieltage = 19.200 s ≈ 5,3 Stunden Echtzeit bei 1× | – |
| Starttag im Jahr | 0 = erster Frühlingstag | `calendar.start_day_of_year` (eine Vorlage kann z. B. im Sommer beginnen) |

- Das Jahr beginnt mit dem **Frühlingsanfang** (Tagundnachtgleiche). Jahreszeit und Jahr wechseln um Mitternacht.
- Anzeige im Profil `jahreslauf`: „Jahr 1 · Frühling, Tag 3“ (Kopfzeile der Spielszene, Bevölkerungsübersicht).
- `year_fraction(t)`: Anteil des Jahres 0…1, stetig; 0 = Mitternacht zu Beginn des ersten Frühlingstags. Alle Himmelsrechnungen hängen daran.

## 3. Sonne
`scripts/world/sky_model.gd` (`SkyModel`), reine Funktionen:

```
Deklination     δ = Achsneigung · sin(2π · Jahresanteil)
Stundenwinkel   H = 2π · (Tageszeit − 0,5)                      (0 = Mittag)
Sonnenhöhe      sin h = sin φ · sin δ + cos φ · cos δ · cos H   (φ = Breite der Karte)
Tageslicht      Anteil des Tages = arccos(−tan φ · tan δ) / π   (0 = Polarnacht, 1 = Polartag)
Licht           = sin h / sin(Sättigungshöhe), begrenzt auf 0…1
```

| Wert | Vorgabe | Wo |
|---|---|---|
| Breite φ | 50° | Kartenvorlage `latitude_deg` |
| Achsneigung | 23,44° | `climate.json` → `sky.axial_tilt_deg` |
| Sättigungshöhe | 40° | `sky.full_light_elevation_deg` |

**Vereinfachungen:** Kreisbahn (keine Zeitgleichung), keine Lichtbrechung, keine Dämmerung, Sonne als Punkt.

**Warum Sättigung ab 40°:** Die Photosynthese rechnet mit 230 W/m² bei „vollem Licht“ und begrenzt Licht auf 1. Mit 40° ist die Tagundnachtgleiche auf 50° Breite **genau** der Tag bis Alpha 1.2 (12 h hell, Mittag 1,0, gleiche Kurve; geprüft auf 1e-12). Die vorhandene Balance bleibt damit die Jahresmitte.

**Zahlen für 50° Breite** (Prüfung `TestClimate._t06_sun`):

| Tag | Tageslicht | Mittagshöhe | Mittagslicht | Lichtsumme des Tages relativ zum bisherigen Tag |
|---|---|---|---|---|
| Frühlings- und Herbstanfang | 12,00 h | 40,0° | 1,00 | 100 % |
| Sommeranfang | 16,15 h | 63,4° | 1,00 (gesättigt) | 154 % |
| Winteranfang | 7,85 h | 16,6° | 0,44 | 30 % |

Gemessen im Spiel (50 Wesen, 180 s ab Spielbeginn 07:12): Winter 30 % der Lichtenergie des Sommers.

**Wirkung im Spiel:** Licht ist ein **Energieeintrag** über die vorhandene Photosynthese (`LifeModule` → `Photosynthesis.power_w` → Energiebilanz des Stoffwechsels). Es erzeugt keine Masse; die Energiebilanz jedes Wesens geht auf (Prüfung X1).

**Tagesabschnitte** (Anzeige Nacht / Morgen / Tag / Abend) richten sich im Jahreslauf nach Sonnenauf- und -untergang; zur Tagundnachtgleiche sind es die Grenzen bis Alpha 1.2.

**Himmelsrichtungen der Welt:** Süden = +Z, Norden = −Z, Osten = −X, Westen = +X. So ging die Sonne schon bis Alpha 1.2 auf (−X) und unter (+X). Die Sonnenrichtung der Darstellung folgt im Jahreslauf der echten Sonnenhöhe: flache Wintersonne mit langen Schatten, steile Sommersonne.

**Gemessen (Plan E9, Abschnitt 9):** Der Winter ist nicht das, woran die Bevölkerung stirbt – sie verhungert auch ohne Jahreszeiten nach vier Spieltagen, weil keine Nahrung nachwächst. Die Achsneigung bleibt bei 23,44°.

## 4. Mond
`SkyModel` (Mondfunktionen), erreichbar über `ctx.day_night` (`moon_phase`, `moon_phase_name`, `moon_illumination`, `moon_elevation_deg`, `moon_light`, `ambient_light`).

- **Umlauf:** 8 Spieltage von Neumond zu Neumond (`sky.moon_period_days`). Das sind genau vier Umläufe je Jahr: **jede Jahreszeit beginnt mit Neumond und hat in ihrer Mitte Vollmond.** Die Phase folgt aus der Simulationszeit (kein Zustand).
- **Phasen** (je ein Achtel des Umlaufs, bei 8 Tagen eine je Nacht): Neumond, zunehmende Sichel, zunehmender Halbmond, zunehmender Mond, Vollmond, abnehmender Mond, abnehmender Halbmond, abnehmende Sichel. Beleuchteter Anteil = ½ · (1 − cos(2π · Phase)).
- **Stellung:** Der Mond läuft der Sonne auf der Sonnenbahn um den Phasenwinkel voraus (Rektaszension 2π · (Jahresanteil + Phase), Deklination wie die Sonne an dieser Stelle). Neumond steht bei der Sonne, Vollmond ihr gegenüber: Er geht bei Sonnenuntergang auf, steht um Mitternacht am höchsten – im Winter hoch (63,4° auf 50° Breite), im Sommer tief (16,6°).
- **Mondlicht** = `sky.moon_light_max` (0,12) × beleuchteter Anteil × Sinus der Mondhöhe. Es ist für **Wahrnehmung und Darstellung** gedacht (`ambient_light` = Sonne, nachts Mond); die **Photosynthese nutzt nur das Sonnenlicht** (`light`). Die Wahrnehmung der Wesen wertet es noch nicht aus (AP8).
- Vereinfachungen: Mondbahn in der Ebene der Sonnenbahn (keine Finsternisse, keine Bahnneigung), gleichmäßiger Umlauf.

## 5. Sterne
`scripts/world/star_field.gd` (`StarField`), erreichbar als `ctx.day_night.stars`; Abfragen `star_visibility`, `visible_constellations`, `sky_text`.

- **Fester Sternenhimmel je Welt**, erzeugt aus dem Weltstartwert: gleiche Welt → gleiche Sterne, andere Welt → andere Sterne. Kein Speicherzustand.
- **13 Sternbilder** mit je 4–7 hellen Sternen und Verbindungslinien:
  - 12 entlang der Sonnenbahn, je 30° eines: Der Keimling, Das Blatt, Die Ranke, Die Knospe, Die Blüte, Die Frucht, Die Saat, Der Tropfen, Die Quelle, Der Pilz, Die Wurzel, Der Stein. Die Sonne wandert im Jahr durch alle.
  - „Der Wipfel“ am Himmelspol mit dem Polstern **„Wipfelstern“**: Er steht immer im Norden, seine Höhe ist die Breite der Karte.
  - dazu 320 Hintergrundsterne (`sky.star_background_count`).
- **Drehung:** Ein Gestirn mit Rektaszension ra hat den Stundenwinkel 2π · (Tageszeit − 0,5) + 2π · Jahresanteil − ra. Die Sterne ziehen über die Nacht von Osten nach Westen um den Pol.
- **Sichtbarkeit nach Jahreszeit:** Das Sternbild, in dem die Sonne steht, ist in dieser Zeit nicht zu sehen; ein halbes Jahr später steht es um Mitternacht am Himmel (geprüft für alle 12).
- **Nur bei Nacht:** Sterne erscheinen, wenn die Sonne mehr als 4° unter dem Horizont steht, und sind ab 12° voll sichtbar (`night_factor`).
- Die Namen sind **Spielerwissen**. Die Wesen kennen keine Namen und kein Kalenderwissen; was sie vom Himmel wahrnehmen, kommt mit AP8.
- Anzeige: Die Kopfzeile nennt im Jahreslauf die Mondphase und nachts das höchste Sternbild („Vollmond · am Himmel: Die Ranke“). Gezeichnet werden Mond und Sterne noch nicht (AP11).

## 6. Temperatur
`scripts/world/climate_model.gd` (`ClimateModel`, Formeln) und Modul **`world.climate`** (`scripts/modules/climate_module.gd`, `ClimateModule`), erreichbar als `ctx.climate`: `air_c(pos)`, `ground_c(pos)`, `water_c()`, `base_air_c()`, `water_near(pos)`. Das Modul läuft direkt nach `time.sky`, vor den Akteuren.

Die Temperatur ist eine **geschlossene Formel aus Zeit und Ort** – kein Zustand, kein Zufall. Dieselbe Zeit und derselbe Ort ergeben immer dieselbe Temperatur, auch nach dem Laden und fern der Kamera. Alle Zahlen stehen in `climate.json` → `temperature` (je Vorlage überschreibbar, im Spielstand im Abschnitt `world.climate`).

```
Jahresmittel     = 28 °C − 0,36 K · |Breite|                                   (50°: 10 °C)
Jahresgang       = Jahresamplitude · sin(2π · (Jahresanteil − 0,06))           (auf der Südhalbkugel umgekehrt)
Jahresamplitude  = 10 K · sin|Breite| / sin 50° · Achsneigung / 23,44°
Tagesgang        = 5 K · (0,4 + 0,6 · Mittagslicht) · (1 − 0,6 · Bewölkung) · cos(2π · (Tageszeit − 0,5 − 0,125))
Höhe             − 0,03 K je Meter über dem Wasserspiegel
Gewässernähe     zieht die Luft um 0,4 · Nähe (0…1) zur Wassertemperatur
Wasser           = Jahresmittel + ½ Jahresamplitude, 0,08 Jahr später, ohne Tagesgang
Boden            = Jahresmittel + 0,8 · Jahresgang (0,03 Jahr später) + 0,3 · Tagesgang (0,1 Tag später)
```

**Zahlen für 50° Breite** (Prüfung `TestClimate._t10_temperature`): Jahresmittel 10,0 °C; Tagesmittel 0,0 … 20,0 °C; wärmster Tag kurz nach dem Sommeranfang, kältester kurz nach dem Winteranfang; wärmste Stunde 15 Uhr, kälteste 3 Uhr; halbe Tagesschwankung 5,0 K im Sommer, 3,3 K im Winter; Frost in Winternächten (−3,5 °C), Sommernachmittag 25 °C; Wasser 5 … 15 °C.

**Spielwerte, kein Wettermodell:**
- Die Abkühlung mit der Höhe ist mit 0,03 K/m rund fünfmal stärker als in der Natur (0,0065 K/m), damit Hügel einer 48 m hohen Karte spürbar sind.
- **Gewässernähe** kommt aus der **Ausgangslage der Karte** beim Weltaufbau (Raster 4 m, Umkreis 8 m, linear abfallend), für neues Spiel und Laden gleich. Trocknet später ein Bach aus oder entsteht ein neuer See, ändert sich die Gewässernähe nicht (Grenze; bei Bedarf mit dem Wasserkreislauf oder dem Abbau in 1.4 nachziehen).
- Bewölkung dämpft den Tagesgang; gesetzt wird sie erst vom Wetter (AP5).

Im Profil `gleichmaessig` ist das Modul nicht aktiv und liefert überall 20 °C (die feste Umgebungstemperatur bis Alpha 1.2). Die Kopfzeile zeigt im Jahreslauf die Lufttemperatur. Wie die Temperatur auf die Wesen wirkt, steht in Abschnitt 9.

## 7. Wetter
`scripts/world/weather_system.gd` (`WeatherSystem`), geführt vom Modul `world.climate` (`ctx.climate.weather`, `weather_text()`). Ein Wetter je Karte (keine örtlichen Unterschiede).

- **Wetterlagen:** klar, heiter, bewölkt, Regen, Gewitter. Jede dauert 150–600 s Simulationszeit (¼ bis 1 Spieltag; Gewitter 40 % davon). Die nächste wird nach Gewichten je Jahreszeit gezogen (`weather.season_weights`): mehr Regen im Herbst, Gewitter vor allem im Sommer.
- **Werte:** Bewölkung 0…1, Regen in mm je Spielstunde (ein Spieltag = 24 Spielstunden), Wind in m/s und Windrichtung (woher er weht; Azimut wie die Sonne). Sie nähern sich den Werten der Wetterlage stetig an (Zeitkonstante 40 s) – kein Sprung beim Wechsel.
- **Gewitter** nur ab 12 °C. **Blitze** alle 8–30 s an einem zufälligen Ort der Karte. Ein Blitz ist ein **Ereignis mit Ort** im Ereignisprotokoll (`lightning`) und `ctx.climate.last_flash`; er zündet nichts (Feuer kommt mit Alpha 1.10) und wird von den Wesen noch nicht wahrgenommen (AP8).
- **Schnee:** Unter 0,5 °C fällt der Niederschlag als Schnee (Anzeige „Schnee“, eigene Summe). Die Schneedecke führt der Wasserkreislauf (Abschnitt 8).
- **Wirkung:** Wolken nehmen dem Sonnenlicht bis zur Hälfte (`cloud_light_loss` 0,5 → Photosynthese unter geschlossener Decke 50 %), dämpfen den Tagesgang der Temperatur und Regen kühlt die Luft um bis zu 1,5 K. Was der Regen mit Boden und Gewässern macht, steht in Abschnitt 8.
- **Zufall:** nur aus dem eigenen Strom `ctx.rng_streams.stream("world.climate")`, gezogen nur beim Wechsel der Wetterlage und je Blitz. Gleicher Startwert → gleiches Wetter; die Folge der Wetterlagen hängt nicht von der Schrittweite ab (geprüft mit 0,1 s und 1 s).
- **Spielstand:** Wetterlage, ihr Ende, Bewölkung, Regen, Wind, Summen und die Werte dieser Welt stehen im Abschnitt `world.climate` (`weather`); der Zufallsstrom im Abschnitt `core`. Nach dem Laden läuft das Wetter genau so weiter wie ohne Unterbrechung (geprüft über 40 s).
- **Messwerte** (Zufallsstrom 4711, 3 Jahre, 50° Breite): klar 24 %, heiter 33 %, bewölkt 24 %, Regen 17 %, Gewitter 3 % der Zeit; es regnet 24 % der Zeit; 804 mm Regen und 59 mm Schnee je Jahr; 85 Blitze.
- Im Profil `gleichmaessig` gibt es kein Wetter (kein Zufallsstrom, Licht ungedämpft).
- Anzeige: Kopfzeile „12 °C · Regen · Wind 6 m/s aus W · …“. Gezeichnet werden Wolken und Regen noch nicht (AP11).

## 8. Wasserkreislauf
`scripts/world/hydrology_system.gd` (`HydrologySystem`), geführt vom Modul `world.climate` (`ctx.climate.hydro`), gerechnet **einmal je Spielstunde** (alle 25 s Simulationszeit, aus der Simulationszeit abgeleitet) – vor dem Wassermodul desselben Takts.

| Vorgang | Regel | Buchung |
|---|---|---|
| Regen | fällt auf die ganze Karte: auf dem Land in die **Bodenfeuchte** (mm je Rasterzelle von 4 m, höchstens 60 mm; Überschuss fließt sofort ab), auf die Gewässer direkt | `precip_m3` (aus der Atmosphäre) |
| Schnee | unter 0,5 °C bleibt der Niederschlag auf dem Land als **Schneedecke** (mm Wasser, ein Wert je Karte) liegen; über 0 °C schmilzt sie mit 0,5 mm je Spielstunde und Grad in den Boden | `precip_m3` |
| Quellwasser | je Spielstunde fließt 1 % der Bodenfeuchte zum **nächsten Gewässer** (Bach oder See) – so werden die Bäche gespeist. Es hebt das ganze zusammenhängende Gewässer gleichmäßig (seit AP9), damit im See keine Spiegelunterschiede entstehen, die das Wassermodell ausgleichen müsste. Liegt das nächste Gewässer im Meer, verlässt das Wasser die Karte | intern (Boden → Gewässer); ins Meer: `ground_out_m3` |
| Dünne Filme | Wasser, das sich außerhalb der Gewässer als Film von weniger als 1 mm (`film_mm`; am Ufer auf Seehöhe ein Zehntel davon) über das Land verteilt hat, versickert je Spielstunde (nur mit Grundwasseraustausch). Seit Alpha 1.9 gilt das für jeden Film, auch wenn er schon ruht (`WaterSystem.outside`) | `ground_out_m3` |
| Verdunstung | offene Wasserflächen: 1,8 mm je Spielstunde bei 20 °C, proportional zur Temperatur über 0 °C, mehr bei Wind, halb so viel unter geschlossener Wolkendecke; aus dem Boden 60 % davon × Bodenfeuchte/Kapazität | `evap_m3`, `et_m3` (in die Atmosphäre) |
| Grundwasser | Seebecken (Boden unter dem Wasserspiegel der Kartenvorlage) gleichen ihren Spiegel je Spielstunde um 10 % dem Grundwasserspiegel an: zu hohe Seen versickern, zu niedrige werden gespeist | `ground_out_m3`, `ground_in_m3` |

- **Ruheschwelle (`rest_mm`, seit Alpha 1.9: 1 mm; vorher 0,01 mm):** In Welten mit Wasserkreislauf fließt zwischen zwei Nachbarspalten nichts, wenn ihr Spiegelunterschied kleiner ist – ein See kommt zur Ruhe. Größere Unterschiede (Bäche, Wasserfälle, eine Flutung) rechnet das Wassermodell wie bisher zehnmal je Sekunde. Die Schwelle gehört zur Rechnung, nicht zur Welt: Auch ältere Spielstände rechnen mit der jetzigen. Welten ohne Wasserkreislauf (Profil `gleichmaessig`, alte Spielstände) behalten die Schwelle bis Alpha 1.2 (1 nm) und rechnen bitgleich wie bisher.
- **Bilanz:** Niederschlag + Grundwasser hinein − Verdunstung − Grundwasser hinaus = Zuwachs von Bodenfeuchte + Schneedecke + Gewässern. Der Buchungsfehler (`balance_error_m3`) wird bei jeder Konsistenzprüfung geprüft (`ClimateModule.audit`); gemessen ≈ 1e-11 m³. **Atmosphäre und Grundwasser sind die einzigen äußeren Flüsse** (Prompt 8 §5); nichts entsteht oder verschwindet still (Weltarchitektur §11). Nachweis „Regenmenge = Wasserzuwachs“: 75 s Regen ohne Boden, Verdunstung und Grundwasser → Zuwachs der Gewässer = 12 mm × Kartenfläche (auf 1e-6 m³).
- **Zeitmaß:** Das Spieljahr hat 32 Tage, die Jahresmengen sind die eines Erdjahres (Regen ≈ 800 mm, Verdunstung offener Flächen ≈ 700 mm). Je Spielstunde fällt und verdunstet deshalb rund elfmal so viel wie in der Natur. Ohne Grundwasseraustausch würden die Seen einer geschlossenen Karte steigen, bis sie überlaufen – der Grundwasserspiegel hält sie nahe am Spiegel der Vorlage.
- **Gewässer = Ausgangslage:** Regen direkt, Verdunstung, Quellwasser und Grundwasser betreffen die Spalten, die beim Weltaufbau nass waren (Seen, Bäche), und seit Alpha 1.9 auch das **überspülte Ufer**: Spalten, deren Boden genau auf Seehöhe liegt und die über solche Spalten mit einem Gewässer zusammenhängen (`shore_of`), zählen als Wasser, solange welches auf ihnen steht. Regen fällt dann hinein statt in den Boden (nur einmal gezählt), sie verdunsten, bekommen ihren Teil des Quellwassers und folgen dem Grundwasser wie der See. Wasser, das sonst irgendwo steht, fließt über das Wassermodell weiter, verdunstet aber nicht (Grenze).
- **Leistung (Alpha 1.9):** Regen, Verdunstung, Quellwasser und Grundwasser ändern die Spalten eines Beckens gleichmäßig; zwischen zwei Nachbarn desselben Beckens entsteht dadurch kein neuer Unterschied. Geweckt werden deshalb nur Spalten am **Rand** (`edge`: Ufer, Bachbett, Nachbar mit anderer Buchung) und fast trockene. Bis 1.8 weckte jede Spielstunde das ganze Gewässer, und mit der feinen Ruheschwelle kam ein See mit Bachzulauf nie zur Ruhe. Messung „Seenland“ (Tag 3, 3 Wesen, 22 Tiere, rund 33.500 nasse Spalten; Rechner mit zwei Kernen): Wassermodell 18,2 → 0,14 ms je Takt, ganzer Takt 22,6 → 2,8 ms. Teuer bleibt der Schritt des Wasserkreislaufs selbst (alle 25 s rund 50 ms für rund 43.000 Spalten).
- **Navigation:** Hebt oder senkt dieser Schritt eine Spalte über eine Tiefengrenze (Waten, Schwimmen), meldet er sie der Wegsuche (`crossed`, seit Alpha 1.9; vorher erfuhr sie nur von Änderungen durch Fließen).
- **Spielstand:** Bodenfeuchte je Rasterzelle (Rohdaten, bitgleich), Schneedecke, vorgemerkter Niederschlag und Summen im Abschnitt `world.climate` (`hydro`).
- **Noch nicht:** Wirkung der Bodenfeuchte auf Pflanzen (1.5), Eis auf Gewässern (AP7), örtlicher Regen, Schnee als sichtbare Decke (AP11). Dass die Bäche über Wochen Wasser führen, ist noch **nicht in einem langen Lauf gemessen** (AP12).
- Im Profil `gleichmaessig` gibt es keinen Wasserkreislauf (Wassermenge der Lichtung unverändert).

## 9. Wirkung der Temperatur auf die Wesen
`ClimateModule` (`metabolic_factor_c`, `photosynthesis_factor_c`), angewendet in `LifeModule.actor_tick` – nur in Welten mit Jahreszeiten, mit der Lufttemperatur am Ort des Wesens. Werte in `climate.json` → `organisms`, im Spielstand im Abschnitt `world.climate`.

| Wirkung | Regel | Zahlen |
|---|---|---|
| **Kälte senkt den Stoffwechsel** | Grundumsatz, Blattunterhalt und Nährstoffverbrauch × 2^((T − 20 °C)/10), begrenzt auf 0,15 … 3 (Q10-Regel) | 20 °C: wie bis 1.2 · 10 °C: Hälfte · 0 °C: ein Viertel (Winterruhe) |
| **Hitze treibt den Verbrauch** | dieselbe Regel über 20 °C | 30 °C: das Doppelte |
| **Photosynthese** | × 0 bei Frost, steigend bis voll ab 12 °C; über 32 °C fallend bis 0 bei 45 °C | 6 °C: die Hälfte |

Die Energiebilanz jedes Wesens geht weiter auf (kein neuer Posten: die vorhandenen Posten werden skaliert). Gemessen (klarer Himmel, 150 s ab 07:12): Sommer 24 °C → Faktor 1,31; Winter 3 °C → Faktor 0,31; Lichtenergie im Winter 5 % des Sommers.

**Nicht umgesetzt, ausdrücklich offen:**
- **Wasserbedarf der Wesen.** Die Roadmap verlangt „Hitze erhöht den Wasserbedarf“. Der Stoffwechsel hat keinen Wasserhaushalt (kein Trinken, kein Wasservorrat). Hitze wirkt deshalb nur als höherer Energie- und Nährstoffverbrauch. Ein Wasserhaushalt braucht eine Trinkhandlung und einen Platz im Entscheider – offen, sinnvoll zusammen mit dem Bodenwasser der Pflanzen (1.5).
- **Eis auf Gewässern.** Das Wassermodell kennt je Spalte nur eine flüssige Schicht; die Wassertemperatur des Modells fällt auf 50° Breite nicht unter 5 °C. Eis ist nicht umgesetzt (Roadmap: „wenn das Phasenmodell es trägt, sonst als offen kennzeichnen“).
- **Wachstum.** Wesen wachsen noch nicht (Nachwuchs: 1.6); „Kälte senkt das Wachstum“ hat noch keinen Träger.

### Beobachtungsläufe: Überleben über mehrere Spieltage
`tools/observe_year.gd` (Berichte in `docs/test_reports/beobachtung_*.txt`), Karte Lichtung, Startwert 12345, 50 Wesen, lebende Wesen nach jedem Spieltag:

| Lauf | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| **„Lichtung“ ohne Jahreszeiten (Stand Alpha 1.2, unverändert)** | 50 | 50 | 23 | **0** | 0 | 0 | 0 | 0 |
| Winter, Achsneigung 23,44° (Vorgabe) | 50 | 50 | 50 | 50 | 41 | 16 | 4 | 1 |
| Winter, Achsneigung 12° | 50 | 50 | 50 | 49 | 21 | 2 | 0 | 0 |

Todesursache in allen Läufen: „Verhungert (Energie leer)“.

**Befund:** Die Bevölkerung verhungert **auch ohne Jahreszeiten** – auf der unveränderten Karte von Alpha 1.2 sind nach vier Spieltagen (40 Minuten Spielzeit) alle 50 Wesen tot. Die Nahrungsquellen sind dann leer, und es wächst nichts nach (Nachwachsen gibt es nur als Testoption). Bisher lief kein Test länger als 30 Minuten Spielzeit, deshalb fiel das nie auf. Der Winter ist nicht die Ursache: Mit Winterruhe leben die Wesen sogar länger als auf der alten Karte, und ein milderer Winter (12°) hilft nicht, weil der Stoffwechsel dann schneller läuft.

**Folge:** Die Achsneigung bleibt bei 23,44° (Plan E9). Ein Lauf über ein ganzes Spieljahr ist erst aussagekräftig, wenn Nahrung nachwächst – das bringt laut Roadmap Alpha 1.5 (Pflanzen und Pilze). Bis dahin ist ein Spiel nach etwa vier bis acht Spieltagen ausgestorben. Das ist eine Entscheidung für den Nutzer (Plan Abschnitt 6, offene Punkte).

## 10. Sichtbarer Himmel
`scripts/rendering/sky_view.gd` (`SkyView`), in der Spielszene (`LivingWorld._sky`), nur in Welten mit Jahreszeiten. Reine Darstellung: liest `ctx.day_night` und `ctx.climate`, ändert nichts an der Simulation.

- **Sterne und Sternbilder:** alle Sterne der Welt als kleine Lichtpunkte (Größe nach Helligkeit), Sternbilder mit ihren Linien. Die Himmelskugel folgt der Kamera (Radius 85 % der Sichtweite) und dreht sich mit **einer** Drehmatrix je Bild (`SkyView.dome_basis`), geprüft gegen `SkyModel.star_vector`. Sichtbar ab der Dämmerung; Wolken verdecken sie.
- **Mond:** Scheibe mit der richtigen Phase (kleiner Shader: beleuchtete Seite zeigt zur Sonne), an der Stelle des Modells.
- **Sonne:** helle Scheibe an der Stelle des Modells, rötlich am Horizont, blass hinter Wolken.
- **Wolken:** bis zu 48 weiche Flecken, Anzahl nach der Bewölkung, ziehen mit dem Wind, grauer bei Regen; der Himmel wird mit der Bewölkung grau.
- **Regen und Schnee:** Partikel um das Blickziel (Regen als fallende Striche, Schnee als langsame Flocken), mit dem Wind geneigt.
- **Blitz:** hellt die Szene 0,25 s lang auf.
- **Anzeige:** Datum, Uhrzeit und Tagesabschnitt in der Kopfzeile; Temperatur, Wetter, Wind, Mondphase und das höchste Sternbild in der Bevölkerungsübersicht.
- Bilder: `docs/bilder/alpha13_nachthimmel_vollmond.png`, `alpha13_regen.png`, `alpha13_lichtung_im_jahreslauf_fruehling.png` (Software-Rendering in der Arbeitsumgebung; Werkzeug `tools/capture_sky.gd`). Sternkarte und Jahreslauf-Diagramm: `alpha13_sternkarte.png`, `alpha13_jahreslauf_und_beobachtung.png` (`tools/export_sky_data.gd`, `tools/bilder_alpha13.py`).
- **Nicht verifiziert – Test beim Nutzer:** Aussehen und Bildrate auf einer Grafikkarte. In der Arbeitsumgebung sind bei bedecktem Himmel die einzelnen Wolkenflecken kaum vom grauen Himmel zu unterscheiden; eine sichtbare Schneedecke am Boden gibt es nicht.

## 11. Wesen nehmen Himmel und Wetter wahr
Modul **`mind.sky`** (`scripts/modules/sky_awareness_module.gd`, `SkyAwarenessModule`), nur in Welten mit Jahreszeiten, ohne Zufall. Einmal je Spielstunde (25 s) nimmt jedes lebende Wesen wahr, was es von seinem Ort aus sehen und spüren kann:

| Wahrnehmung | Regel |
|---|---|
| hell / dämmerig / dunkel | Helligkeit der Umgebung (`ambient_light`: Sonne, nachts Mond): ab 0,25 hell, unter 0,02 dunkel |
| Regen, Schnee | Niederschlag über 0,5 mm je Spielstunde |
| dunkle Wolken | Bewölkung ab 0,7 |
| starker Wind | ab 8 m/s |
| kalt | Luft am Ort des Wesens unter 5 °C |
| Blitz | ein Blitz in der letzten Spielstunde |
| Mond | nur wenn es nicht hell ist, der Mond mehr als 5° hoch steht und keine dichten Wolken ihn verdecken: seine Helligkeit (beleuchteter Anteil) |

Aus der **Folge** dieser Wahrnehmungen entstehen **Vermutungen** im vorhandenen Überzeugungsmodell (`BeliefStore`, Art `sky_pattern`, Beta-Schätzung mit Belegen und Gegenbelegen wie bei allen anderen Vermutungen):

| Vermutung | Beleg / Gegenbeleg |
|---|---|
| „Auf dunkle Wolken folgt bald Regen oder Schnee“ | nach dunklen Wolken ohne Niederschlag: fällt in der nächsten Spielstunde Niederschlag? |
| „Nach der Dunkelheit wird es wieder hell“ | ein Beleg je erlebtem Übergang von dunkel zu hell |
| „Auf einen kalten Tag folgt wieder ein kalter Tag“ | beim Tageswechsel: war der Tag nach einem kalten Tag wieder überwiegend kalt? |
| „Wird der Mond heller, ist er in der nächsten Nacht noch heller“ | nach zwei Nächten mit wachsendem Mond: ist er in der dritten noch heller? |

- **Kein vorgegebenes Kalenderwissen:** Die Wesen kennen kein Datum, keine Jahreszeit, keine Namen von Mondphasen oder Sternbildern. Sie haben nur ihre eigenen Belege; eine Vermutung nach einem einzigen Erlebnis hat höchstens die Konfidenz 0,2.
- Die Vermutungen erscheinen überall dort, wo Vermutungen eines Wesens angezeigt werden (`BeliefStore.statement`). `SkyAwarenessModule.sense_text(id)` gibt die aktuelle Wahrnehmung in Worten („dunkel, Regen, kalt, Mond halb“).
- Zustand je Wesen (letzte Wahrnehmung, Zähler) im optionalen Abschnitt `mind.sky`.
- **Grenzen:** Die Wahrnehmung ändert noch **keine Entscheidung** – kein Wesen sucht wegen Regen oder Kälte Schutz (Bedarfe kommen mit Kleidung 1.9, Feuer 1.10, Bauten 1.12). Sterne nehmen die Wesen nicht wahr. Wetter ist überall auf der Karte gleich, deshalb sehen alle dasselbe; nur die Kälte hängt vom Ort ab. Die Anzeige der Wahrnehmung im Wesen-Fenster fehlt.

## 12. Zeitraffer
Taste **T** oder Schaltfläche „Zeitraffer 1× (T)“ in der Kopfzeile schaltet 1× → 2× → 5× → 10× → 1×.

- **Wie:** Der Zeitraffer rechnet je Bild mehrere **unveränderte** Simulationsschritte (`LifeSimulation.step_many`, je 1/60 s) hintereinander. Der Zeitschritt wird nie größer. Deshalb ist der Ablauf mit Zeitraffer **genau derselbe** wie ohne – jede Bilanz (Energie, Stoffe, Wasser), jedes Modul, jede Zufallsfolge. Eine Freigabe einzelner Module ist nicht nötig, weil kein Modul anders rechnet als bei 1×.
- **Geprüft** (`TestClimate._t18_time_lapse`): 60 s Simulationszeit mit 10× und mit 5× ergeben denselben Zustand wie 3.600 einzelne Schritte (Wesen, Nahrung, Bilanzen, Wetter, Wasserkreislauf, Wassermenge, Wahrnehmung); danach meldet die Konsistenzprüfung **jedes Moduls** keinen Befund; gleiche Prüfung auf der „Lichtung“ (`gleichmaessig`).
- **Kommt der Rechner nicht mit**, rechnet das Spiel weniger Schritte je Bild (Rechenbudget 40 ms je Bild): es läuft langsamer als gewünscht, nie ungenauer.
- **Anzeige getrennt** (Prompt 13 §9): Kopfzeile zeigt die simulierte Zeit (Datum, Uhr) und „10× (erreicht 9,8×)“ – gewünschtes und gemessenes Tempo (simulierte Sekunden je echter Sekunde). Der Hinweis an der Schaltfläche nennt zusätzlich die reale Laufzeit der Sitzung (`LivingWorld.time_text`).
- **Kopfzeile zweizeilig:** Die Zeitangabe steht seit AP10 in einer eigenen Zeile unter den Schaltflächen; neben ihnen war sie bei 1600 px Breite abgeschnitten. Die Fenster darunter beginnen 22 px tiefer (`LivingWorld.PANEL_TOP`).
- **Grenzen:** Ein ganzes Jahr (32 Spieltage = 5 h 20 min bei 1×) dauert bei 10× immer noch 32 min. Höhere Stufen gibt es nicht. Die Darstellung (Wolken, Partikel) läuft in Echtzeit weiter.

## 13. Meer, Insel und Gezeiten
**Karte „Insel“** (`data/maps/insel.json`, Entscheidung D13 des Nutzers): 192 × 192 m, 48 m hoch, **Meer an allen vier Rändern**. Der Generator `landschaft_v1` lässt das Gelände zum Kartenrand hin unter den Wasserspiegel fallen (`coast_side: "rundum"`, `coast_width_m`, `coast_depth_m`; `coast_wobble_m` macht die Küstenlinie unregelmäßig). Jenseits des Kartenrands wird das Meer 800 m weit weitergezeichnet (mit Meeresgrund) – reine Darstellung, damit die Welt nicht abgeschnitten wirkt. Andere Vorlagen können eine einzelne Küste haben (`coast_side: "sued" | "nord" | "ost" | "west"`). Karten ohne diese Werte sind unverändert.

**Gezeiten gibt es nur mit Meer und Mond** (Vorlage `sea: true` und ein Klimaprofil mit Jahreszeiten). Klasse `TideSystem` (`scripts/world/tide_system.gd`), Werte in `climate.json` → `tides`, je Vorlage überschreibbar (`climate.tides`).

**Modell (vereinfacht):**

`Pegel über Mittelwasser = a_Mond · cos(2 · H_Mond) + a_Sonne · cos(2 · H_Sonne)`

- H ist der Stundenwinkel (0 = das Gestirn steht am höchsten). Jedes Gestirn hebt das Wasser auf der ihm zugewandten und auf der abgewandten Seite – deshalb der doppelte Winkel: **zwei Hochwasser und zwei Niedrigwasser je Mondtag** (8/7 Spieltag = 11 min 26 s bei 8 Tagen Mondumlauf; Abstand zweier Hochwasser 5 min 43 s).
- `a_Mond` 0,50 m, `a_Sonne` 0,23 m. Bei **Neumond und Vollmond** stehen Sonne und Mond in einer Linie: **Springtide**, Tidenhub 1,46 m. Bei **Halbmond** heben sie sich teilweise auf: **Nipptide**, Tidenhub 0,54 m.
- `lag_h` verschiebt das Hochwasser hinter den Höchststand des Mondes (Grundwert 0).
- Nicht im Modell: Wellen, Strömung, Verzögerung in Buchten, Einfluss der Küstenform, Sturmfluten.

**Umsetzung („Badewanne mit Schwellen“):**
- **Gezeitengebiet** = alle Spalten, die das Meer beim höchsten Hochwasser erreichen kann. Beim Weltaufbau bekommt jede ihre **Schwelle**: die höchste Bodenstelle auf dem günstigsten Weg vom Kartenrand (Fluten nach Höhenstufen). Liegt der Pegel über der Schwelle, steht das Wasser dort auf Pegelhöhe; sonst ist die Spalte trocken – oder, in einer Mulde hinter einer Schwelle, bis zur Schwelle gefüllt (**Gezeitentümpel**).
- **Tiefes Meer** (auch beim tiefsten Niedrigwasser tiefer als jede Wattiefe der Navigation) wird nie gerechnet: es behält seine Wassermenge aus der Kartenerzeugung und wird als **eine Meeresfläche** auf Pegelhöhe gezeichnet. Ein großes Meer kostet deshalb nichts.
- **Uferband** (alles, was trockenfallen oder seicht werden kann): wird **reihum** auf den Pegel gesetzt – in jedem Simulationsschritt ein Stück, ein Durchgang dauert `cycle_s` (1 s). Kein Ruck, weil nie alle Spalten auf einmal geschrieben werden.
- Das gewöhnliche Wassermodell rechnet im Gezeitengebiet nichts (`WaterSystem.frozen`: Paare aus zwei festgehaltenen Spalten entfallen). Bäche fließen bis zur Hochwasserlinie und verschwinden dort im Meer.
- **Buchung:** Was das Band aufnimmt oder abgibt, steht in `TideSystem.totals` (Austausch mit dem offenen Meer). Es gilt: Änderung der Wassermenge der Karte = Wasserkreislauf (`hydro.totals.water_net_m3`) + Meer (`tide.net_m3()`). Abfluss vom Land in Meereszellen verlässt die Karte und wird wie Versickern gebucht (`ground_out_m3`).
- **Navigation:** Kreuzt die Wassertiefe einer Spalte eine Wattiefe (0,1 / 0,25 / 0,5 m), wird sie der Navigation gemeldet – der Strand ist bei Ebbe begehbar, bei Flut nicht.
- **Spielstand:** Abschnitt `world.climate`, Schlüssel `tide` (Werte, Stelle im Durchgang, Buchung) – nur auf Karten mit Meer. Das Gezeitengebiet selbst entsteht beim Laden neu aus dem Gelände.
- **Anzeige:** Übersicht links: „Flut (steigt) · Pegel +0,4 m“ oder „Ebbe (fällt) · Pegel −0,2 m“. Werkzeug `tools/observe_tide.gd` (Tabelle je Spielstunde).

**Grenzen:** Der Strand folgt dem Pegel ohne Verzögerung. Tümpel sind von Anfang an gefüllt. Ändert sich das Gelände im Gezeitengebiet (Graben und Bauen ab Alpha 1.4), müssen die Schwellen neu bestimmt werden (`ClimateModule._build_tide`) – noch nicht angeschlossen. Die Wesen kennen das Meer nicht (kein Schwimmen, kein Salzwasser, keine Boote – 1.17); sie meiden tiefes Wasser wie jedes andere. Das Meer hat keine eigene Temperatur außer der Gewässertemperatur des Klimamodells.

## 14. Noch nicht gebaut
 Wasserhaushalt der Wesen, Eis auf Gewässern, Abnahme und Lieferung (AP12). Reihenfolge: Plan Abschnitt 4.
