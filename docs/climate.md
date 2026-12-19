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

**Offen (Risiko, Plan E3):** Im Winter bekommen die Wesen 30 % der bisherigen Lichtenergie. Vor Alpha 1.6 gibt es keinen Nachwuchs. Ob die Bevölkerung einen Winter übersteht, misst der Jahreslauf-Beobachtungslauf (AP7, AP12); danach wird die Vorgabe der Achsneigung festgelegt.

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

## 6. Noch nicht gebaut
Temperatur, Wetter, Wasserkreislauf, Wirkung von Kälte und Hitze auf Wesen, Wahrnehmung von Himmel und Wetter, Gezeiten, Zeitraffer, sichtbarer Himmel (Mond, Sterne, Wolken, Regen). Reihenfolge: Plan Abschnitt 4 (AP4–AP12).
