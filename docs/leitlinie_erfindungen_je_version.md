# Leitlinie nach Alpha-Versionen – welche Erfindungen ab wann möglich werden

Erzeugt von `tools/leitlinie_je_version.py` aus `design/leitlinie/*.txt` und dem Alpha-Plan in `tools/leitlinie/vokabular.py` (Stand nach Alpha 1.5 und Entscheidung D19). **Nicht von Hand ändern** – Plan ändern und neu erzeugen.

**Planung, keine Freischaltung:** Ab der genannten Version bietet das normale Spiel Physik, Materialien und Handlungen. Entdecken müssen die Wesen jede Erfindung selbst; Namen und Excel schalten nichts frei (kein Technologiebaum). Eine Erfindung ist ab der **spätesten** Version ihrer Verfahren und Materialien eingeplant. Einzelheiten je Version: `docs/ROADMAP_ALPHA.md` und `docs/planung_alpha_1_24_bis_1_33.md`.

## 1. Zählung je Version

| Version | Inhalt | neu möglich | kumuliert | Anteil |
|---|---|---|---|---|
| heute im Spiel (bis Alpha 1.5) | heute im Spiel (v0.6.1 bis zur zuletzt gelieferten Alpha-Version) | 265 | 265 | 9,9 % |
| Alpha 1.1 | Fundament: modulare Architektur, Speicherformat 6, Kartenvorlagen | 0 | 265 | 9,9 % |
| Alpha 1.2 | Große Welt I: Chunk-Streaming, große Karte, Biome | 0 | 265 | 9,9 % |
| Alpha 1.3 | Zeit, Himmel und Klima: Kalender, Jahreszeiten, Mond, Sterne, Wetter | 0 | 265 | 9,9 % |
| Alpha 1.4 | Gelände und Geologie: Abbau, Bau, Einsturz, Gesteinsschichten, Ton, Erz | 0 | 265 | 9,9 % |
| Alpha 1.5 | Ökosystem I: Pflanzen und Pilze | 0 | 265 | 9,9 % |
| Alpha 1.6 | Lebensbaum und Nachwuchs (Prompt 7, Teil 1) | 0 | 265 | 9,9 % |
| Alpha 1.7 | Vererbung und Mutationen (Prompt 7, Teil 2) | 0 | 265 | 9,9 % |
| Alpha 1.8 | Steinwerkzeuge, Schneiden, Fasern, Werfen; Erfindungs-Chronik | 10 | 275 | 10,3 % |
| Alpha 1.9 | Ökosystem II: Tiere, Jagd, tierische Werkstoffe | 5 | 280 | 10,4 % |
| Alpha 1.10 | Feuer: Verbrennung, Kochen, Licht, Wärme, Holzkohle | 40 | 320 | 11,9 % |
| Alpha 1.11 | Zähmung, Zucht, Landwirtschaft, Haltbarmachen (Prompt 8, Teil 3) | 138 | 458 | 17,1 % |
| Alpha 1.12 | Siedlungen und gemeinsames Bauen (Prompt 9), Hebel, Spinnen und Weben | 153 | 611 | 22,8 % |
| Alpha 1.13 | Ton, Keramik, eigener Ofen: Kupfer selbst schmelzen | 135 | 746 | 27,8 % |
| Alpha 1.14 | Gemeinschaften, Regeln, Religion, Konflikte (Prompt 10) | 152 | 898 | 33,5 % |
| Alpha 1.15 | Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau | 83 | 981 | 36,6 % |
| Alpha 1.16 | Zeichen, Zählen, Maße, Schrift und Bücher (Prompt 11) | 307 | 1.288 | 48,1 % |
| Alpha 1.17 | Große Welt II: Weltkarte mit Regionen, Reisen, Wasserwege | 27 | 1.315 | 49,1 % |
| Alpha 1.18 | Mechanik II: Rad und Achse, Wagen, Winde, Getriebe (Prompt 12) | 50 | 1.365 | 50,9 % |
| Alpha 1.19 | Eisen und Stahl: Rennofen, Schmieden, Härten | 199 | 1.564 | 58,4 % |
| Alpha 1.20 | Strahlung und Elektrik (Prompt 12) | 33 | 1.597 | 59,6 % |
| Alpha 1.21 | Gesamtaudit I (Zwischenaudit), Balance, Leistung, Windows-Export (Prompt 13) | 0 | 1.597 | 59,6 % |
| Alpha 1.22 | NSES 1.0 – Nocterion-Standards (Prompt 14; keine neuen Spielinhalte) | 0 | 1.597 | 59,6 % |
| Alpha 1.23 | Grafik und Animation (Inhalt legt der Nutzer fest) | 0 | 1.597 | 59,6 % |
| Alpha 1.24 | Optik, Druck, Uhren und Navigation | 98 | 1.695 | 63,2 % |
| Alpha 1.25 | Chemie und Baustoffe: Säuren und Laugen, Zement, Destillieren, Elektrolyse, Zink, Quecksilber | 100 | 1.795 | 67,0 % |
| Alpha 1.26 | Wasser- und Windkraft, Hydraulik, Vakuum, Walzen | 77 | 1.872 | 69,9 % |
| Alpha 1.27 | Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas | 110 | 1.982 | 74,0 % |
| Alpha 1.28 | Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku | 95 | 2.077 | 77,5 % |
| Alpha 1.29 | Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen | 17 | 2.094 | 78,1 % |
| Alpha 1.30 | Elektronik, Rechnen und Netze | 341 | 2.435 | 90,9 % |
| Alpha 1.31 | Biotechnik | 97 | 2.532 | 94,5 % |
| Alpha 1.32 | Hochtechnologie und Raumfahrt | 129 | 2.661 | 99,3 % |
| Alpha 1.33 | Schlussaudit, Balance, Leistung, Export | 0 | 2.661 | 99,3 % |
| offen | noch nicht eingeplant | 0 | – | – |
| nie | nicht vorgesehen (Projektregel) | 19 | – | – |

Gesamt: 2.680 Erfindungen in 24 Zeitaltern.

## 2. Anteil je Zeitalter (kumuliert)

| Nr | Zeitalter | Erfindungen | heute | 1.8 | 1.11 | 1.13 | 1.16 | 1.21 | 1.24 | 1.25 | 1.26 | 1.27 | 1.28 | 1.29 | 1.30 | 1.31 | 1.32 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Tierwelt | 60 | 82 % | 82 % | 83 % | 85 % | 98 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 2 | Frühe Steinzeit | 54 | 85 % | 85 % | 87 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 3 | Altsteinzeit | 89 | 51 % | 51 % | 79 % | 84 % | 98 % | 99 % | 99 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 4 | Mittelsteinzeit | 69 | 52 % | 54 % | 72 % | 84 % | 97 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 5 | Jungsteinzeit / Steinzeit | 115 | 29 % | 30 % | 53 % | 90 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 6 | Kupferzeit | 79 | 22 % | 23 % | 44 % | 76 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 7 | Bronzezeit | 131 | 9 % | 10 % | 18 % | 44 % | 95 % | 98 % | 98 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 8 | Eisenzeit | 96 | 4 % | 6 % | 15 % | 33 % | 66 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 9 | Klassische Antike | 146 | 3 % | 3 % | 7 % | 23 % | 61 % | 84 % | 86 % | 88 % | 96 % | 99 % | 99 % | 100 % | 100 % | 100 % | 100 % |
| 10 | Spätantike | 63 | 3 % | 3 % | 13 % | 35 % | 79 % | 90 % | 92 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 11 | Frühmittelalter | 73 | 1 % | 3 % | 18 % | 32 % | 66 % | 79 % | 84 % | 89 % | 95 % | 95 % | 96 % | 97 % | 97 % | 97 % | 97 % |
| 12 | Hochmittelalter | 101 | 3 % | 3 % | 9 % | 31 % | 63 % | 83 % | 87 % | 89 % | 98 % | 99 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 13 | Spätmittelalter | 97 | 1 % | 2 % | 10 % | 26 % | 62 % | 76 % | 87 % | 89 % | 94 % | 94 % | 96 % | 96 % | 96 % | 96 % | 96 % |
| 14 | Renaissance | 101 | 1 % | 1 % | 2 % | 23 % | 50 % | 69 % | 89 % | 93 % | 97 % | 97 % | 97 % | 97 % | 97 % | 97 % | 97 % |
| 15 | Zeitalter der Entdeckungen | 107 | 2 % | 2 % | 9 % | 22 % | 58 % | 71 % | 84 % | 85 % | 91 % | 92 % | 95 % | 97 % | 97 % | 97 % | 97 % |
| 16 | Aufklärung | 132 | 2 % | 3 % | 7 % | 17 % | 46 % | 62 % | 77 % | 81 % | 91 % | 95 % | 98 % | 99 % | 99 % | 99 % | 99 % |
| 17 | Industrielle Revolution | 157 | 2 % | 2 % | 2 % | 6 % | 21 % | 48 % | 52 % | 63 % | 66 % | 85 % | 94 % | 96 % | 97 % | 97 % | 98 % |
| 18 | Viktorianisches Zeitalter | 192 | 1 % | 1 % | 4 % | 5 % | 19 % | 41 % | 47 % | 57 % | 62 % | 77 % | 91 % | 93 % | 95 % | 97 % | 98 % |
| 19 | Moderne / Erster Weltkrieg | 157 | 1 % | 1 % | 3 % | 5 % | 17 % | 32 % | 34 % | 40 % | 43 % | 55 % | 68 % | 69 % | 94 % | 95 % | 100 % |
| 20 | Atomzeitalter | 148 | 0 % | 0 % | 1 % | 2 % | 9 % | 16 % | 17 % | 24 % | 25 % | 32 % | 34 % | 36 % | 77 % | 82 % | 100 % |
| 21 | Informationszeitalter | 140 | 0 % | 0 % | 2 % | 4 % | 9 % | 10 % | 11 % | 16 % | 16 % | 18 % | 22 % | 23 % | 81 % | 89 % | 100 % |
| 22 | Digitalzeitalter | 132 | 0 % | 0 % | 2 % | 3 % | 7 % | 8 % | 8 % | 9 % | 10 % | 12 % | 16 % | 16 % | 79 % | 91 % | 100 % |
| 23 | Biotechnologie-Ära | 121 | 0 % | 0 % | 8 % | 9 % | 15 % | 15 % | 15 % | 17 % | 17 % | 20 % | 24 % | 24 % | 56 % | 83 % | 100 % |
| 24 | Zukunft / Singularität | 120 | 0 % | 0 % | 3 % | 5 % | 10 % | 12 % | 12 % | 15 % | 16 % | 17 % | 18 % | 18 % | 44 % | 65 % | 100 % |

## 3. Grundlagen und Erfindungen je Version

### heute im Spiel (bis Alpha 1.5) – heute im Spiel (v0.6.1 bis zur zuletzt gelieferten Alpha-Version) (265 neu)

**1 Tierwelt**

- Amboss-Stein – flacher Stein als feste Unterlage beim Aufschlagen · Verfahren: Fundstück unverändert nutzen, Schlagen · Materialien: Stein
- Ast als Greifverlängerung – mit langem Ast hoch hängende Früchte herabziehen · Verfahren: Fundstück unverändert nutzen · Materialien: Holz, Nahrung (Früchte, Pflanzenteile)
- Ast spannen und schnellen lassen – gebogener Ast schnellt zurück – erste Erfahrung elastischer Kraft · Verfahren: Elastische Energie speichern · Materialien: Holz
- Baumstamm als Brücke – umgestürzten Stamm zum Überqueren eines Bachs nutzen · Verfahren: Fundstück unverändert nutzen · Materialien: Holz
- Blatt als Schwamm – zerknüllte Blätter saugen Wasser aus Mulden auf · Verfahren: Fundstück unverändert nutzen · Materialien: Blätter/Pflanzengewebe, Wasser
- Blatt als Schöpfgefäß – gefaltetes Blatt hält eine kleine Wassermenge · Verfahren: Fundstück unverändert nutzen · Materialien: Blätter/Pflanzengewebe, Wasser
- Erde aufscharren – lockere Erde zur Seite scharren, um an Wurzeln zu gelangen · Verfahren: Graben/Abbauen im Gelände · Materialien: Erde/Boden
- Erdmulde als Liegeplatz – flache Mulde als geschützter Liegeplatz · Verfahren: Graben/Abbauen im Gelände · Materialien: Erde/Boden
- Ergiebige Sammelplätze merken – Orte mit viel Nahrung im Gedächtnis behalten · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile)
- Felsüberhang als Unterschlupf – natürlichen Überhang als Regenschutz nutzen · Verfahren: Fundstück unverändert nutzen · Materialien: Stein
- Früchte sammeln – reife Früchte finden, pflücken und tragen · Verfahren: Aufsammeln und Tragen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Gefahrenorte merken – gefährliche Orte und Erlebnisse erinnern und meiden · Verfahren: Beobachten und Ausprobieren · Materialien: —
- Gemeinsamer Ruheplatz – gemeinsames Ruhen an einem Ort schützt vor Angreifern · Verfahren: Einzelbau (Teile setzen) · Materialien: Blätter/Pflanzengewebe
- Grabstock – Wurzeln und Knollen mit einem kräftigen Ast freilegen · Verfahren: Fundstück unverändert nutzen, Graben/Abbauen im Gelände · Materialien: Holz, Erde/Boden
- Heilende Blätter verzehren – bestimmte Pflanzen bei Beschwerden verzehren (wie bei Tieren beobachtet) · Verfahren: Wirkstoffe nutzen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Härte vergleichen – Steine gegeneinander schlagen und den härteren erkennen · Verfahren: Beobachten und Ausprobieren, Schlagen · Materialien: Stein
- Höhle als Ruheplatz – Höhle bietet gleichmäßige Temperatur und Schutz · Verfahren: Fundstück unverändert nutzen · Materialien: Stein
- Laubpolster – weiche Unterlage aus Laub gegen kalten Boden · Verfahren: Aufsammeln und Tragen, Einzelbau (Teile setzen) · Materialien: Blätter/Pflanzengewebe
- Lockruf – Gruppenmitglieder zu einer Nahrungsquelle rufen · Verfahren: Mitteilung/Signal · Materialien: —
- Nachahmen – Handgriffe anderer beobachten und wiederholen · Verfahren: Vorführen, Zusehen, Üben · Materialien: —
- Nahrung abspülen – Erde von Wurzeln und Knollen im Wasser abspülen · Verfahren: Fundstück unverändert nutzen · Materialien: Nahrung (Früchte, Pflanzenteile), Wasser
- Nahrung teilen – Nahrung an Gruppenmitglieder abgeben · Verfahren: Übergeben/Teilen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Nahrung zerklopfen – harte Pflanzenteile mit einem Stein mürbe klopfen · Verfahren: Schlagen · Materialien: Nahrung (Früchte, Pflanzenteile), Stein
- Nahrung zum Ruheplatz tragen – Nahrung über Strecken zum sicheren Ruheplatz tragen · Verfahren: Aufsammeln und Tragen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Reife prüfen – Früchte nach Farbe und Festigkeit auswählen · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile)
- Rinde als Unterlage – Rindenstück als trockene Sitz- und Arbeitsunterlage · Verfahren: Fundstück unverändert nutzen · Materialien: Rinde/Bast
- Scharfkantiger Bruchstein – zufällig entstandene Kante zum Ritzen und Zerteilen nutzen · Verfahren: Fundstück unverändert nutzen, Zerschlagen/Bruch · Materialien: Stein
- Schatten aufsuchen – Überhitzung durch Schattenplätze vermeiden · Verfahren: Beobachten und Ausprobieren · Materialien: —
- Schlafnest aus Zweigen – Zweige und Blätter zu einer Liegemulde legen · Verfahren: Aufsammeln und Tragen, Einzelbau (Teile setzen) · Materialien: Holz, Blätter/Pflanzengewebe
- Sonnenplatz suchen – Blätter zur Sonne ausrichten, um Energie zu gewinnen · Verfahren: Beobachten und Ausprobieren · Materialien: Sonnenlicht
- Sonnenwarmer Stein – von der Sonne erwärmten Stein als Wärmequelle nutzen · Verfahren: Fundstück unverändert nutzen · Materialien: Stein, Sonnenlicht
- Spielerisches Erkunden – Gegenstände ohne Ziel ausprobieren und dabei Eigenschaften lernen · Verfahren: Beobachten und Ausprobieren · Materialien: —
- Stein als Beschwerer – Blätter oder Äste mit Steinen gegen Verrutschen sichern · Verfahren: Fundstück unverändert nutzen · Materialien: Stein, Blätter/Pflanzengewebe
- Stein als Hammer – harte Schalen mit einem Stein auf festem Grund aufschlagen · Verfahren: Fundstück unverändert nutzen, Schlagen · Materialien: Stein, Nahrung (Früchte, Pflanzenteile)
- Stein rollen – runde Steine rollend statt tragend bewegen · Verfahren: Fundstück unverändert nutzen · Materialien: Stein
- Steine aufsammeln – geeignete Steine finden und mitnehmen · Verfahren: Aufsammeln und Tragen · Materialien: Stein
- Steine im Bachbett auswählen – rund geschliffene harte Steine im Bachbett finden · Verfahren: Aufsammeln und Tragen, Beobachten und Ausprobieren · Materialien: Stein, Wasser
- Stock als Sonde – dünnen Zweig in Spalten und Löcher stecken, um Nahrung herauszuholen · Verfahren: Fundstück unverändert nutzen · Materialien: Holz
- Stock als Stütze – Ast als Stütze beim Gehen auf unebenem Boden · Verfahren: Fundstück unverändert nutzen · Materialien: Holz
- Trampelpfad – häufig begangene Wege werden fest und frei · Verfahren: Verdichten · Materialien: Erde/Boden
- Trommeln auf Holz – Schlagen auf hohles Holz als weithin hörbares Signal · Verfahren: Schlagen, Klang erzeugen · Materialien: Holz
- Um Nahrung bitten – durch Geste oder Mitteilung um Nahrung bitten · Verfahren: Übergeben/Teilen, Mitteilung/Signal · Materialien: Nahrung (Früchte, Pflanzenteile)
- Ursache und Wirkung erkennen – bemerken, dass ein Schlag eine Schale öffnet · Verfahren: Beobachten und Ausprobieren, Schlagen · Materialien: Stein
- Vorratsversteck – Nahrung an einem gemerkten Ort ablegen und später holen · Verfahren: Lagern · Materialien: Nahrung (Früchte, Pflanzenteile)
- Warnsignal – andere vor einer Gefahr warnen · Verfahren: Mitteilung/Signal · Materialien: —
- Wasserstellen merken – Wasserstellen im Gedächtnis behalten und wiederfinden · Verfahren: Beobachten und Ausprobieren · Materialien: Wasser
- Windschutz aus Ästen – gegeneinander gelehnte Äste brechen Wind und Regen · Verfahren: Aufsammeln und Tragen, Einzelbau (Teile setzen) · Materialien: Holz
- Zeigen – mit einer Gliedmaße auf einen Gegenstand oder Ort deuten · Verfahren: Mitteilung/Signal · Materialien: —
- Zweig zurechtbrechen – Seitenzweige abbrechen, damit der Stock in eine Öffnung passt · Verfahren: Fundstück unverändert nutzen, Zerschlagen/Bruch · Materialien: Holz

**2 Frühe Steinzeit**

- Abfall vom Rastplatz fernhalten – Reste abseits des Ruheplatzes ablegen · Verfahren: Lagern · Materialien: Nahrung (Früchte, Pflanzenteile)
- Abschlag als Messer – dünner, scharfer Abschlag zum Zerteilen von Pflanzenteilen · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex)
- Amboss-Schlagtechnik – großen Stein auf einen Amboss schlagen, um Stücke abzusprengen · Verfahren: Schlagen, Zerschlagen/Bruch · Materialien: Stein
- Angespitzter Stock – mit Steinkante angespitzter Stock zum Stochern und Graben · Verfahren: Schneiden/Schaben · Materialien: Holz, Feuerstein (Silex)
- Arbeitsplatz – wiederholt genutzter Platz mit Amboss, Rohsteinen und Abfall · Verfahren: Lagern · Materialien: Stein
- Bipolare Spaltung – Stein auf einen Amboss legen und von oben spalten · Verfahren: Schlagen, Zerschlagen/Bruch · Materialien: Stein
- Bruchkanten verstehen – lernen, wie Schlagwinkel und Kraft die Kante formen · Verfahren: Beobachten und Ausprobieren, Zerschlagen/Bruch · Materialien: Feuerstein (Silex)
- Dornenhecke um den Ruheplatz – dornige Zweige um den Ruheplatz legen · Verfahren: Aufsammeln und Tragen, Einzelbau (Teile setzen) · Materialien: Holz
- Einfacher Schaber – Kante zum Abschaben von Rinde und Fasern · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex)
- Erlebnis mitteilen – von einem Fund oder einer Gefahr berichten · Verfahren: Mitteilung/Signal · Materialien: —
- Feste Sammelrunde – wiederkehrender Weg zwischen Sammel-, Wasser- und Ruheplätzen · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile)
- Fürsorge für Verletzte – verletzten Gruppenmitgliedern Nahrung bringen · Verfahren: Übergeben/Teilen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Gemeinsames Sammeln – in der Gruppe sammeln und das Gefundene teilen · Verfahren: Aufsammeln und Tragen, Übergeben/Teilen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Geröllgerät – Geröll mit einseitig geschlagener Kante zum Hacken · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Stein
- Gesteinsauswahl nach Spaltbarkeit – feinkörnige, gut spaltbare Gesteine erkennen und bevorzugen · Verfahren: Beobachten und Ausprobieren · Materialien: Feuerstein (Silex)
- Gesten beim Vorführen – Handgriffe mit Gesten erklären · Verfahren: Mitteilung/Signal, Vorführen, Zusehen, Üben · Materialien: —
- Giftige Pflanzen meiden – bittere oder giftige Pflanzen erkennen und meiden · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile)
- Gruppenwissen – Verfahren bleiben erhalten, weil viele in der Gruppe sie können · Verfahren: Vorführen, Zusehen, Üben · Materialien: —
- Hammerstein – runder, harter Stein zum Abschlagen anderer Steine · Verfahren: Fundstück unverändert nutzen, Schlagen · Materialien: Stein
- Hinweis auf entfernten Fundort – auf einen nicht sichtbaren Fundort hinweisen · Verfahren: Mitteilung/Signal · Materialien: —
- Kernstein – Rohstück, von dem gezielt scharfe Stücke gelöst werden · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Knollen zerstampfen – stärkehaltige Knollen weich klopfen · Verfahren: Schlagen · Materialien: Nahrung (Früchte, Pflanzenteile), Stein
- Lange Äste schleifen – lange Äste über den Boden ziehen statt sie zu tragen · Verfahren: Aufsammeln und Tragen · Materialien: Holz
- Mark aus Stängeln holen – dicke Stängel aufbrechen, um an weiches Mark zu kommen · Verfahren: Zerschlagen/Bruch · Materialien: Nahrung (Früchte, Pflanzenteile), Stein
- Mengen unterscheiden – wenige und viele Früchte sicher unterscheiden · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile)
- Nüsse lagern – haltbare Nüsse und Samen für karge Zeiten zurücklegen · Verfahren: Lagern · Materialien: Nahrung (Früchte, Pflanzenteile)
- Pflanzen zerlegen – große Pflanzen mit scharfem Abschlag zerteilen · Verfahren: Schneiden/Schaben · Materialien: Nahrung (Früchte, Pflanzenteile), Feuerstein (Silex)
- Quarzit als Schlagstein – zähes, schwer spaltbares Gestein bewusst als Schlagstein wählen · Verfahren: Beobachten und Ausprobieren · Materialien: Stein
- Rastplatz am Wasser – geschützter Rastplatz in Reichweite einer Wasserstelle · Verfahren: Beobachten und Ausprobieren · Materialien: Wasser
- Rinde abschälen – Rinde und Bast mit einer Steinkante lösen · Verfahren: Schneiden/Schaben · Materialien: Rinde/Bast, Feuerstein (Silex)
- Rohstein über weite Strecken tragen – gute Steine über Kilometer zum Arbeitsplatz tragen · Verfahren: Aufsammeln und Tragen · Materialien: Stein
- Rohsteindepot – Rohsteine an häufig genutzten Arbeitsplätzen bereitlegen · Verfahren: Lagern · Materialien: Stein
- Steinfundstelle – bekannte Fundstelle guter Steine wiederholt aufsuchen · Verfahren: Aufsammeln und Tragen, Beobachten und Ausprobieren · Materialien: Stein
- Steinkeil zum Holzspalten – Steinkeil in einen Holzspalt treiben, bis das Holz reißt · Verfahren: Schlagen, Zerschlagen/Bruch · Materialien: Stein, Holz
- Steinkreis – Steine im Kreis legen, um einen Platz abzugrenzen · Verfahren: Einzelbau (Teile setzen) · Materialien: Stein
- Unterschiedliche Warnlaute – verschiedene Signale für verschiedene Gefahren · Verfahren: Mitteilung/Signal · Materialien: —
- Verletzte Teile schonen – verletzte Teile nicht belasten, bis sie verheilt sind · Verfahren: Beobachten und Ausprobieren · Materialien: —
- Vielflächiger Schlagstein – kantiger Schlagstein mit mehreren Arbeitsflächen · Verfahren: Gezielt abschlagen/retuschieren, Schlagen · Materialien: Stein
- Vorführen des Abschlagens – geschickte Gruppenmitglieder zeigen, wie man Steine schlägt · Verfahren: Vorführen, Zusehen, Üben · Materialien: Stein
- Werkzeug aufbewahren – gutes Werkzeug behalten statt jedes Mal neu zu suchen · Verfahren: Lagern · Materialien: Stein
- Werkzeug vorausschauend mitnehmen – Werkzeug mitnehmen, bevor es gebraucht wird · Verfahren: Beobachten und Ausprobieren · Materialien: Stein
- Werkzeuge vergleichen – zwei Werkzeuge an derselben Aufgabe vergleichen · Verfahren: Beobachten und Ausprobieren · Materialien: Stein
- Windgeschützte Sonnenmulde – Mulde mit Sonne und ohne Wind zum Aufwärmen nutzen · Verfahren: Beobachten und Ausprobieren · Materialien: Sonnenlicht, Erde/Boden
- Wurfsteinvorrat – Wurfsteine am Ruheplatz bereitlegen · Verfahren: Aufsammeln und Tragen, Werfen/Schießen · Materialien: Stein
- Zweihändiges Tragen – schwere oder breite Stücke mit beiden Händen tragen · Verfahren: Aufsammeln und Tragen · Materialien: Stein
- Zweiseitiges Geröllgerät – beidseitig geschlagene Kante, stabiler beim Hacken · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Stein

**3 Altsteinzeit**

- Ahle – spitzer Dorn zum Vorstechen von Löchern · Verfahren: Schleifen/Polieren · Materialien: Knochen
- Blattspitze – dünne, flächig retuschierte Spitze in Blattform · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Bogenbohrer – Sehne eines Bogens dreht den Bohrstab schnell · Verfahren: Bohren, Elastische Energie speichern · Materialien: Holz, Schnur/Seil
- Erzählen – Erlebnisse und Wissen als Geschichten weitergeben · Verfahren: Mitteilung/Signal · Materialien: —
- Fallgrube – getarnte Grube fängt Tiere · Verfahren: Graben/Abbauen im Gelände · Materialien: Erde/Boden, Holz
- Faustkeil – beidseitig flächig behauenes Allzweckgerät mit langer Schneide · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Feuersteinbergbau an der Oberfläche – Feuersteinknollen aus Kreide und Schotter graben · Verfahren: Graben/Abbauen im Gelände · Materialien: Feuerstein (Silex), Erde/Boden
- Figur aus Stein oder Elfenbein – kleine geschnitzte Figuren · Verfahren: Schneiden/Schaben, Schleifen/Polieren · Materialien: Geweih/Horn, Stein
- Fischfang mit der Hand – Fische in seichtem Wasser greifen · Verfahren: Fundstück unverändert nutzen · Materialien: Wasser, Tier (wild; Nutztier ab 1.11)
- Genähte Kleidung – passgenau genähte Teile wärmen besser · Verfahren: Nähen, Körperhülle/Schutz · Materialien: Haut/Leder, Sehne/Darm
- Gepflasterter Wohnplatz – flache Steine machen den Boden trocken · Verfahren: Einzelbau (Teile setzen), Verdichten · Materialien: Stein
- Geschäftete Steinspitze – Steinspitze am Schaft festgebunden · Verfahren: Binden mit Fasern, Gezielt abschlagen/retuschieren · Materialien: Holz, Feuerstein (Silex), Pflanzenfaser
- Handnegativ – Farbe um die aufgelegte Hand sprühen · Verfahren: Farbe und Pigment · Materialien: Ocker/Erdfarbe
- Harpune – Spitze mit Widerhaken für die Jagd am Wasser · Verfahren: Schneiden/Schaben, Binden mit Fasern · Materialien: Geweih/Horn, Holz
- Heilpflanzen – Rinden und Kräuter gegen Schmerzen und Entzündung · Verfahren: Wirkstoffe nutzen · Materialien: Blätter/Pflanzengewebe, Rinde/Bast
- Holzspeer – gerader, angespitzter Speer aus einem Stamm · Verfahren: Schneiden/Schaben · Materialien: Holz, Feuerstein (Silex)
- Jahreszeiten-Wanderung – Lager nach Jahreszeit an andere Orte verlegen · Verfahren: Beobachten und Ausprobieren · Materialien: Nahrung (Früchte, Pflanzenteile), Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Klinge – langer, schmaler Abschlag mit parallelen Kanten · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Klingenkern – Kern, von dem viele Klingen nacheinander gelöst werden · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Knochenflöte – Röhrenknochen mit Grifflöchern · Verfahren: Bohren, Klang erzeugen · Materialien: Knochen
- Knochennadel mit Öhr – feine Nadel mit Öhr zum Nähen · Verfahren: Schleifen/Polieren, Bohren · Materialien: Knochen
- Komplexe Lautsprache – viele Wörter für Dinge, Handlungen und Orte · Verfahren: Mitteilung/Signal · Materialien: —
- Kratzer – steile Arbeitskante zum Abschaben von Häuten und Holz · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex)
- Levallois-Technik – Kern so vorbereiten, dass ein Abschlag mit geplanter Form entsteht · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Netz – Knotennetz zum Fangen und Tragen · Verfahren: Flechten · Materialien: Schnur/Seil
- Ockerfarbe – Erdfarbe zerreiben und anrühren · Verfahren: Schlagen, Farbe und Pigment · Materialien: Ocker/Erdfarbe, Stein
- Ockergewinnung – Erdfarbe an Fundstellen abbauen · Verfahren: Graben/Abbauen im Gelände, Aufsammeln und Tragen · Materialien: Ocker/Erdfarbe
- Pflanzenkunde – essbare, giftige und heilende Pflanzen unterscheiden und weitergeben · Verfahren: Beobachten und Ausprobieren, Vorführen, Zusehen, Üben · Materialien: Blätter/Pflanzengewebe
- Retuscheur aus Geweih – weiches Schlaggerät zum feinen Nacharbeiten von Kanten · Verfahren: Schlagen, Gezielt abschlagen/retuschieren · Materialien: Geweih/Horn
- Rückenmesser – Klinge mit abgestumpftem Rücken, sicher zu greifen · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex)
- Schild aus Rinde – Rindenplatte fängt Stöße und Würfe ab · Verfahren: Binden mit Fasern · Materialien: Rinde/Bast, Holz
- Schlafmatte aus Gras – geflochtene Halme als trockene Unterlage · Verfahren: Flechten · Materialien: Blätter/Pflanzengewebe
- Schleppe – zwei Stangen mit Querholz schleifen Lasten über den Boden · Verfahren: Binden mit Fasern · Materialien: Holz, Schnur/Seil
- Schnur aus Pflanzenfasern – verdrillte Fasern halten Zugkräfte aus · Verfahren: Schnur/Seil drehen · Materialien: Pflanzenfaser
- Schuhwerk – Fußhülle gegen Kälte und Dornen · Verfahren: Nähen, Körperhülle/Schutz · Materialien: Haut/Leder, Sehne/Darm
- Sonnenlauf beobachten – Tageslänge und Sonnenstand über das Jahr verfolgen · Verfahren: Beobachten und Ausprobieren · Materialien: Sonnenlicht, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Spalter – Faustkeil-Form mit breiter, gerader Schneide zum Spalten · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Speerspitze aus Knochen – geschliffene Knochenspitze · Verfahren: Schleifen/Polieren · Materialien: Knochen
- Steinbohrer – spitzes Gerät zum Lochen und Bohren · Verfahren: Gezielt abschlagen/retuschieren, Bohren · Materialien: Feuerstein (Silex)
- Steinkeil – keilförmiges Stück überträgt Schlagkraft in einen Spalt · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Stein
- Stichel – meißelartige Spitze zum Einritzen von Holz, Knochen und Geweih · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex)
- Tierspuren lesen – Spuren und Fährten deuten · Verfahren: Beobachten und Ausprobieren · Materialien: Erde/Boden, Tier (wild; Nutztier ab 1.11)
- Tragebeutel – Beutel zum Tragen von Nahrung und Werkzeug · Verfahren: Nähen · Materialien: Haut/Leder, Schnur/Seil
- Tragekorb – geflochtener Behälter für Sammelgut · Verfahren: Flechten · Materialien: Rinde/Bast, Pflanzenfaser
- Tragestange – Last an einer Stange zu zweit tragen · Verfahren: Aufsammeln und Tragen · Materialien: Holz

**4 Mittelsteinzeit**

- Angelhaken – gebogener Haken an einer Schnur · Verfahren: Schleifen/Polieren, Bohren · Materialien: Knochen
- Bastseil – starkes Seil aus Lindenbast · Verfahren: Schnur/Seil drehen · Materialien: Rinde/Bast
- Bogensehne – zugfeste, gedrehte Sehne für den Bogen · Verfahren: Schnur/Seil drehen · Materialien: Sehne/Darm, Pflanzenfaser
- Dechsel – quer geschäftete Klinge zum Aushöhlen von Holz · Verfahren: Binden mit Fasern, Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex), Holz
- Felsbilder – Szenen mit Booten, Tieren, Menschen · Verfahren: Farbe und Pigment · Materialien: Ocker/Erdfarbe
- Fischreuse – Korbfalle, in die Fische hinein-, aber nicht hinausfinden · Verfahren: Flechten · Materialien: Holz, Pflanzenfaser
- Fischzaun – Zaun aus Pfählen leitet Fische in eine Falle · Verfahren: Einzelbau (Teile setzen), Flechten · Materialien: Holz
- Geometrischer Mikrolith – Dreiecke und Trapeze, die sich beliebig kombinieren lassen · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Geweihaxt – Axtkopf aus Geweih mit Stielloch · Verfahren: Bohren, Binden mit Fasern · Materialien: Geweih/Horn, Holz
- Holzarten unterscheiden – Holzarten nach Härte, Biegsamkeit und Brennwert wählen · Verfahren: Beobachten und Ausprobieren · Materialien: Holz
- Holzschale – ausgehöhltes Holz als Ess- und Vorratsgefäß · Verfahren: Schneiden/Schaben · Materialien: Holz
- Holzvorrat für den Winter – großer, trockener Holzstapel · Verfahren: Aufsammeln und Tragen, Lagern · Materialien: Holz, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Kerbtechnik – Klinge an einer Kerbe gezielt brechen, um genormte Stücke zu erhalten · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Kernbeil – grobes Beil zum Fällen und Bearbeiten von Holz · Verfahren: Gezielt abschlagen/retuschieren, Binden mit Fasern · Materialien: Feuerstein (Silex), Holz
- Korbflechterei – dichte Körbe für Vorräte · Verfahren: Flechten · Materialien: Pflanzenfaser, Holz
- Köcher – Behälter für Pfeile · Verfahren: Nähen · Materialien: Haut/Leder, Rinde/Bast
- Leister – Fischspeer mit mehreren Zinken · Verfahren: Binden mit Fasern · Materialien: Holz, Geweih/Horn
- Mikrolith – sehr kleine, genormte Steinstücke als Einsätze für Spitzen und Schneiden · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Mörser und Stößel – Körner in einer Steinmulde zerstoßen · Verfahren: Schlagen, Schleifen/Polieren · Materialien: Stein
- Netzsenker – gelochter Stein zieht das Netz nach unten · Verfahren: Bohren · Materialien: Stein
- Paddel – flaches Blatt am Stiel treibt das Boot an · Verfahren: Schneiden/Schaben · Materialien: Holz
- Pfeil und Bogen – gespannter Bogen speichert Energie und schießt Pfeile weit und genau · Verfahren: Elastische Energie speichern, Werfen/Schießen · Materialien: Holz, Schnur/Seil
- Pfeilschaftglätter – Stein mit Rille glättet und richtet Pfeilschäfte · Verfahren: Schleifen/Polieren · Materialien: Sandstein/Schleifstein
- Pfeilspitze – kleine, scharfe Spitze für Pfeile · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Querschneider – Pfeilspitze mit breiter Schneide statt Spitze · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Rindenbehälter – genähte Gefäße aus Birkenrinde · Verfahren: Nähen, Flechten · Materialien: Rinde/Bast, Schnur/Seil
- Scheibenbeil – Beil aus einem breiten Abschlag mit scharfer Querschneide · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Schlitten – Kufen tragen Lasten über Schnee und Gras · Verfahren: Binden mit Fasern · Materialien: Holz, Schnur/Seil
- Schneeschuh – breite Sohle verhindert Einsinken · Verfahren: Flechten · Materialien: Holz, Schnur/Seil
- Schwimmer aus Rinde – Rindenstück hält das Netz oben · Verfahren: Schneiden/Schaben · Materialien: Rinde/Bast
- Ski – lange Gleitbretter für Schnee · Verfahren: Schneiden/Schaben · Materialien: Holz
- Sonnenstand für Jahreszeiten – Aufgangspunkte der Sonne markieren Jahreszeiten · Verfahren: Beobachten und Ausprobieren · Materialien: Sonnenlicht, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Steinsortieren nach Farbe – Herkunft der Steine an Farbe und Struktur erkennen · Verfahren: Beobachten und Ausprobieren · Materialien: Feuerstein (Silex)
- Vorratsgrube – ausgekleidete Grube hält Vorräte kühl und trocken · Verfahren: Graben/Abbauen im Gelände, Lagern · Materialien: Nahrung (Früchte, Pflanzenteile), Erde/Boden
- Wissen über Wanderzeiten – Fisch- und Tierzüge werden vorhergesagt · Verfahren: Beobachten und Ausprobieren · Materialien: Tier (wild; Nutztier ab 1.11), Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Zeichen auf Kieseln – bemalte Kiesel mit wiederkehrenden Mustern · Verfahren: Farbe und Pigment · Materialien: Stein, Ocker/Erdfarbe

**5 Jungsteinzeit / Steinzeit**

- Abwasserrinne – steinerne Rinne führt Abwasser aus dem Dorf · Verfahren: Graben/Abbauen im Gelände, Einzelbau (Teile setzen) · Materialien: Stein
- Bohlenweg – Bohlen machen sumpfigen Boden begehbar · Verfahren: Einzelbau (Teile setzen), Verdichten · Materialien: Holz
- Brett und Bohle – gespaltene und geglättete Bretter · Verfahren: Schlagen, Schneiden/Schaben · Materialien: Holz
- Feuersteinsäge – gezähnte Klinge sägt Knochen und Holz · Verfahren: Gezielt abschlagen/retuschieren, Schneiden/Schaben · Materialien: Feuerstein (Silex), Holz
- Geflochtener Umhang – Umhang aus Gras und Bast gegen Regen · Verfahren: Flechten, Körperhülle/Schutz · Materialien: Pflanzenfaser
- Geflügelte Pfeilspitze – Widerhaken halten die Spitze im Ziel · Verfahren: Gezielt abschlagen/retuschieren · Materialien: Feuerstein (Silex)
- Geschliffenes Steinbeil – geschliffene Schneide bricht seltener und fällt Bäume schneller · Verfahren: Gezielt abschlagen/retuschieren, Schleifen/Polieren, Binden mit Fasern · Materialien: Stein, Holz
- Geweihpicke – Geweihhacke lockert Kreide im Bergwerk · Verfahren: Schlagen, Graben/Abbauen im Gelände · Materialien: Geweih/Horn
- Grabenwerk – Graben und Wall umschließen einen Platz · Verfahren: Graben/Abbauen im Gelände, Aufschütten/Wall bauen · Materialien: Erde/Boden
- Grünstein-Abbau – zähes Gestein für Beile wird gezielt abgebaut · Verfahren: Graben/Abbauen im Gelände, Schlagen · Materialien: Stein
- Hohlbohrung – Rohrbohrer mit Sand bohrt Löcher in Stein · Verfahren: Bohren · Materialien: Stein, Sand/Kies, Holz
- Holzspaten – flaches Blatt zum Umgraben · Verfahren: Schneiden/Schaben, Graben/Abbauen im Gelände · Materialien: Holz
- Kamm – Zinken entwirren Fasern und Haare · Verfahren: Schneiden/Schaben · Materialien: Knochen, Holz
- Löffel aus Holz – geschnitzter Löffel · Verfahren: Schneiden/Schaben · Materialien: Holz
- Mist als Dünger – Tiermist verbessert den Ackerboden · Verfahren: Kompostieren/Zersetzen · Materialien: Erde/Boden, Tier (wild; Nutztier ab 1.11)
- Perlen aus Stein – geschliffene und gebohrte Steinperlen · Verfahren: Bohren, Schleifen/Polieren · Materialien: Stein
- Reibmühle – Läuferstein auf flacher Unterlage mahlt Mehl · Verfahren: Schleifen/Polieren · Materialien: Stein
- Rohstoffkarten im Gedächtnis – Wissen über Ton-, Stein- und Salzstellen wird weitergegeben · Verfahren: Beobachten und Ausprobieren, Vorführen, Zusehen, Üben · Materialien: —
- Rückentragegestell – Gestell zum Tragen auf dem Rücken · Verfahren: Binden mit Fasern · Materialien: Holz, Haut/Leder
- Saatkalender – Saat- und Erntezeiten nach Himmel und Wetter · Verfahren: Beobachten und Ausprobieren · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Schattenstab – Schattenlänge eines Stabs zeigt Tageszeit · Verfahren: Beobachten und Ausprobieren · Materialien: Holz
- Schleifplatte – Sandstein und Wasser schleifen Klingen · Verfahren: Schleifen/Polieren · Materialien: Sandstein/Schleifstein, Wasser
- Schleuder – Schlaufe beschleunigt den Wurfstein · Verfahren: Werfen/Schießen · Materialien: Schnur/Seil, Stein
- Sonnenobservatorium – Kreisgraben mit Toren zeigt Sonnenwenden an · Verfahren: Graben/Abbauen im Gelände, Beobachten und Ausprobieren · Materialien: Holz, Erde/Boden, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Spaltkeil aus Holz – Holzkeile spalten Stämme in Bretter · Verfahren: Schlagen · Materialien: Holz
- Spielsteine – Spielsteine und Knöchelchen für Spiele · Verfahren: Beobachten und Ausprobieren · Materialien: Knochen, Stein
- Spindel mit Wirtel – Schwunggewicht hält die Spindel gleichmäßig in Drehung · Verfahren: Schnur/Seil drehen · Materialien: Holz, Ton/Lehm
- Steinaxt mit Schaftloch – gebohrtes Loch hält den Stiel sicher · Verfahren: Bohren, Schleifen/Polieren · Materialien: Stein, Holz
- Steinkeule – durchbohrter Steinkopf auf einem Stiel · Verfahren: Bohren, Binden mit Fasern · Materialien: Stein, Holz
- Sägen mit Sand – Holz- oder Steinstück mit Sand als Schleifmittel hin- und herziehen · Verfahren: Schleifen/Polieren · Materialien: Stein, Sand/Kies, Holz
- Terrassenfeld – Stützmauern halten ebene Felder am Hang · Verfahren: Aufschütten/Wall bauen, Einzelbau (Teile setzen) · Materialien: Stein, Erde/Boden
- Tongrube – gezielter Abbau von Töpferton · Verfahren: Graben/Abbauen im Gelände · Materialien: Ton/Lehm
- Zaun aus Flechtwerk – geflochtener Zaun schützt Gärten · Verfahren: Flechten, Graben/Abbauen im Gelände · Materialien: Holz

**6 Kupferzeit**

- Birkenporling als Heilmittel – Baumpilz gegen Darmparasiten mitgeführt · Verfahren: Wirkstoffe nutzen · Materialien: Blätter/Pflanzengewebe
- Butter – Rahm schlagen trennt Fett von Buttermilch · Verfahren: Kalt verformen (Hämmern) · Materialien: Tier (wild; Nutztier ab 1.11)
- Erz zerkleinern – Erz vor dem Schmelzen zerstoßen · Verfahren: Schlagen, Zerschlagen/Bruch · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Stein
- Erzwissen – Farbe, Gewicht und Fundort von Erzen werden weitergegeben · Verfahren: Beobachten und Ausprobieren, Vorführen, Zusehen, Üben · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Erzwäsche – leichtes Gestein im Wasser vom schweren Erz trennen · Verfahren: Aufsammeln und Tragen · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Wasser
- Gediegenes Kupfer hämmern – reines Kupfer aus der Natur mit Steinen in Form schlagen · Verfahren: Kalt verformen (Hämmern) · Materialien: Kupfer, Stein
- Holzschild – Schild aus Brettern mit Lederbespannung · Verfahren: Binden mit Fasern · Materialien: Holz, Haut/Leder
- Kupferahle – gehämmerte Kupferspitze zum Lochen · Verfahren: Kalt verformen (Hämmern), Schleifen/Polieren · Materialien: Kupfer
- Kupferblech treiben – Kupfer zu dünnem Blech schlagen · Verfahren: Kalt verformen (Hämmern) · Materialien: Kupfer
- Kupfernadel – feine Nadel aus gehämmertem Draht · Verfahren: Kalt verformen (Hämmern), Schleifen/Polieren · Materialien: Kupfer
- Kupferperle – Kupferblech zu einer Perle gerollt · Verfahren: Kalt verformen (Hämmern) · Materialien: Kupfer
- Kupfersäge – gehämmerte Blechsäge mit Sand für Stein · Verfahren: Kalt verformen (Hämmern), Schneiden/Schaben · Materialien: Kupfer
- Malachit erkennen – grünes Kupfererz an Farbe und Gewicht erkennen · Verfahren: Beobachten und Ausprobieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Offene Gussform – ausgeschliffene Vertiefung im Stein nimmt flüssiges Metall auf · Verfahren: Schleifen/Polieren, Bohren · Materialien: Stein
- Rillenschlägel – Schlagstein mit Rille für die Schäftung · Verfahren: Binden mit Fasern, Schlagen · Materialien: Stein, Holz
- Schärfen auf dem Schleifstein – Schneide nachschleifen · Verfahren: Schleifen/Polieren · Materialien: Kupfer, Sandstein/Schleifstein, Wasser
- Spiralschmuck – Armspiralen aus Kupferdraht · Verfahren: Kalt verformen (Hämmern) · Materialien: Kupfer

**7 Bronzezeit**

- Belagerungsleiter – Leiter zum Übersteigen von Mauern · Verfahren: Binden mit Fasern · Materialien: Holz, Schnur/Seil
- Brettspiel – Spielbrett mit Figuren und Regeln · Verfahren: Schneiden/Schaben · Materialien: Holz, Stein
- Gepflasterte Straße – Steinpflaster für Lastwagen · Verfahren: Verdichten, Einzelbau (Teile setzen) · Materialien: Stein
- Harfe – gespannte Saiten auf einem Rahmen · Verfahren: Klang erzeugen · Materialien: Holz, Sehne/Darm
- Keilspaltung – trockene Holzkeile quellen und sprengen den Stein · Verfahren: Schlagen · Materialien: Stein, Holz, Wasser
- Prothese aus Holz – Ersatz für einen fehlenden Zeh · Verfahren: Schneiden/Schaben, Binden mit Fasern · Materialien: Holz, Haut/Leder
- Schminkpalette – Steinpalette zum Anreiben von Farbe · Verfahren: Schleifen/Polieren · Materialien: Stein
- Schreibrohr – angeschnittenes Rohr als Feder · Verfahren: Schneiden/Schaben · Materialien: Blätter/Pflanzengewebe
- Trommel mit Fell – gespanntes Fell auf einem Holzkörper · Verfahren: Klang erzeugen · Materialien: Holz, Haut/Leder
- Wasserrinne aus Stein – Rinne führt Quellwasser in die Stadt · Verfahren: Schneiden/Schaben, Einzelbau (Teile setzen) · Materialien: Stein, Wasser
- Zinnerz erkennen – schweres, dunkles Zinnerz in Flusssand und Gestein finden · Verfahren: Beobachten und Ausprobieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Zweischalige Gussform – zwei Formhälften ergeben beidseitig geformte Güsse · Verfahren: Schleifen/Polieren · Materialien: Stein

**8 Eisenzeit**

- Magnetstein beobachten – Magneteisenstein zieht Eisen an · Verfahren: Beobachten und Ausprobieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Naturerklärung ohne Götter – Ursachen aus Beobachtung erklären · Verfahren: Beobachten und Ausprobieren, Vorführen, Zusehen, Üben · Materialien: —
- Raseneisenerz – eisenhaltige Knollen aus feuchten Böden · Verfahren: Graben/Abbauen im Gelände · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Erde/Boden
- Steinanker – schwerer gelochter Stein hält das Schiff · Verfahren: Bohren · Materialien: Stein, Schnur/Seil

**9 Klassische Antike**

- Bauchspanner-Bogen – Armbrust wird mit dem Körpergewicht gespannt · Verfahren: Elastische Energie speichern · Materialien: Holz, Geweih/Horn, Sehne/Darm
- Erzaufbereitung mit Wasser – Waschtische trennen Erz nach Dichte · Verfahren: Aufsammeln und Tragen · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Wasser
- Katapult – gespannte Bündel schleudern Steine · Verfahren: Elastische Energie speichern, Werfen/Schießen · Materialien: Holz, Sehne/Darm
- Leier – Saiteninstrument mit Klangkörper · Verfahren: Klang erzeugen · Materialien: Holz, Sehne/Darm

**10 Spätantike**

- Schachspiel – Brettspiel mit Figuren unterschiedlicher Zugarten · Verfahren: Schneiden/Schaben · Materialien: Holz
- Zeigerpflanzen für Erz – bestimmte Pflanzen wachsen auf erzhaltigem Boden · Verfahren: Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erz (Kupfer-, Zinn-, Eisenerz)

**11 Frühmittelalter**

- Dreschflegel – gelenkig verbundener Schlagstock drischt Getreide · Verfahren: Schlagen · Materialien: Holz, Haut/Leder

**12 Hochmittelalter**

- Holzschnitzaltar – geschnitzte Bilderwand · Verfahren: Schneiden/Schaben · Materialien: Holz
- Langbogen – sehr langer Bogen aus einem Stück mit großer Reichweite · Verfahren: Elastische Energie speichern · Materialien: Holz, Schnur/Seil
- Seedeich – Deiche schützen Land vor Sturmfluten · Verfahren: Aufschütten/Wall bauen, Verdichten · Materialien: Erde/Boden, Holz

**13 Spätmittelalter**

- Lederfeuereimer – genähte Eimer für die Löschkette · Verfahren: Nähen · Materialien: Haut/Leder, Wasser

**14 Renaissance**

- Laufgräben – Gräben nähern sich der Festung gedeckt · Verfahren: Graben/Abbauen im Gelände · Materialien: Erde/Boden

**15 Zeitalter der Entdeckungen**

- Chinarinde gegen Fieber – Rinde des Chinarindenbaums wirkt gegen Wechselfieber · Verfahren: Wirkstoffe nutzen · Materialien: Rinde/Bast
- Zitrusfrüchte gegen Skorbut – frische Zitrusfrüchte verhindern Skorbut auf langen Fahrten · Verfahren: Wirkstoffe nutzen · Materialien: Nahrung (Früchte, Pflanzenteile)

**16 Aufklärung**

- Bleistift – Graphitmine in Holz · Verfahren: Schneiden/Schaben · Materialien: Holz, Erz (Kupfer-, Zinn-, Eisenerz)
- Fossilien als Überreste deuten – versteinerte Reste früherer Lebewesen · Verfahren: Beobachten und Ausprobieren · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Schichtenfolge im Gestein – untere Schichten sind älter · Verfahren: Beobachten und Ausprobieren · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)

**17 Industrielle Revolution**

- Geologische Zeitskala – Gesteinsschichten werden nach Fossilien geordnet · Verfahren: Beobachten und Ausprobieren · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Schotterstraße mit Bindung – kleine, verdichtete Steine ergeben eine glatte Decke · Verfahren: Verdichten · Materialien: Stein, Sand/Kies
- Schreibtafel aus Schiefer – wiederbeschreibbare Tafel für Schulen · Verfahren: Schneiden/Schaben · Materialien: Stein, Holz

**18 Viktorianisches Zeitalter**

- Doppler-Effekt – Frequenz ändert sich mit der Bewegung der Quelle · Verfahren: Klang erzeugen, Beobachten und Ausprobieren · Materialien: —
- Eiszeittheorie – Gletscher bedeckten einst weite Gebiete · Verfahren: Beobachten und Ausprobieren · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)

**19 Moderne / Erster Weltkrieg**

- Kontinentalverschiebung – Kontinente bewegen sich langsam · Verfahren: Beobachten und Ausprobieren · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)

### Alpha 1.8 – Steinwerkzeuge, Schneiden, Fasern, Werfen; Erfindungs-Chronik (10 neu)
Neue Grundlagen – Verfahren: Grube/Tunnel mit Abstützung; Materialien: —.


**4 Mittelsteinzeit**

- Feuerstein-Abbau mit Gruben – flache Gruben folgen der Feuersteinschicht · Verfahren: Graben/Abbauen im Gelände, Grube/Tunnel mit Abstützung · Materialien: Feuerstein (Silex), Erde/Boden

**5 Jungsteinzeit / Steinzeit**

- Feuersteinbergwerk – Schächte und Stollen zur Feuersteinschicht · Verfahren: Grube/Tunnel mit Abstützung, Graben/Abbauen im Gelände · Materialien: Feuerstein (Silex), Erde/Boden

**6 Kupferzeit**

- Kupferbergbau – Gänge folgen der Erzader · Verfahren: Grube/Tunnel mit Abstützung, Graben/Abbauen im Gelände · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Stein

**7 Bronzezeit**

- Grabkammer mit Felsgängen – in den Fels gehauene Grabanlage · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Stein

**8 Eisenzeit**

- Grubenentwässerung – Wasser wird in Ledersäcken aus der Grube getragen · Verfahren: Aufsammeln und Tragen, Grube/Tunnel mit Abstützung · Materialien: Holz, Haut/Leder, Wasser
- Wassertunnel – in den Fels getriebener Tunnel führt Quellwasser · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Stein, Wasser

**9 Klassische Antike**

- Silberbergwerk mit Schächten – tiefe Schächte und Stollen zu silberhaltigem Bleierz · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holz

**11 Frühmittelalter**

- Erzgang verfolgen – Stollen folgen dem Erzgang in die Tiefe · Verfahren: Grube/Tunnel mit Abstützung, Beobachten und Ausprobieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)

**13 Spätmittelalter**

- Erbstollen – tiefer Stollen entwässert ein ganzes Grubenfeld · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Stein, Wasser

**16 Aufklärung**

- Kanaltunnel – Kanal unterquert einen Berg · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Stein, Wasser

### Alpha 1.9 – Ökosystem II: Tiere, Jagd, tierische Werkstoffe (5 neu)
Neue Grundlagen – Verfahren: —; Materialien: Wolle/Fell, Muschel/Schneckenhaus.


**3 Altsteinzeit**

- Fellkleidung – umgelegtes Fell schützt vor Kälte · Verfahren: Körperhülle/Schutz · Materialien: Wolle/Fell, Haut/Leder
- Perlenschmuck – gelochte Muscheln an einer Schnur · Verfahren: Bohren · Materialien: Muschel/Schneckenhaus, Schnur/Seil

**4 Mittelsteinzeit**

- Muschelhaufen – Abfall an fester Stelle wächst zu Hügeln · Verfahren: Lagern · Materialien: Muschel/Schneckenhaus
- Muschelsammeln – Muscheln an Küsten und Flüssen sammeln · Verfahren: Aufsammeln und Tragen · Materialien: Muschel/Schneckenhaus

**8 Eisenzeit**

- Satteldecke – Polster für das Reiten · Verfahren: Nähen · Materialien: Haut/Leder, Wolle/Fell

### Alpha 1.10 – Feuer: Verbrennung, Kochen, Licht, Wärme, Holzkohle (40 neu)
Neue Grundlagen – Verfahren: Feuer entzünden, Feuer unterhalten und nutzen, Oxidation, Holzkohle herstellen, Garen/Kochen, Licht durch Flamme; Materialien: Luft/Sauerstoff, Harz/Pech, Holzkohle.


**3 Altsteinzeit**

- Brennholzvorrat – trockenes Holz für die Nacht bereitlegen · Verfahren: Aufsammeln und Tragen, Lagern, Feuer unterhalten und nutzen · Materialien: Holz
- Fackel – Holzstab mit brennbarem Kopf als tragbares Licht · Verfahren: Licht durch Flamme · Materialien: Holz, Harz/Pech
- Feuer nutzen – natürliches Feuer erhalten und nähren · Verfahren: Feuer unterhalten und nutzen · Materialien: Holz
- Feuerbohren – Reibung eines drehenden Stabs erhitzt Holzmehl bis zur Glut · Verfahren: Feuer entzünden · Materialien: Holz
- Feuergehärtete Spitze – Holzspitze im Feuer trocknen und härten · Verfahren: Feuer unterhalten und nutzen · Materialien: Holz
- Feuerstein erhitzen – vorsichtiges Erhitzen verbessert die Spaltbarkeit · Verfahren: Feuer unterhalten und nutzen · Materialien: Feuerstein (Silex)
- Feuerstelle – Steinkranz hält das Feuer an einem festen Ort · Verfahren: Feuer unterhalten und nutzen, Einzelbau (Teile setzen) · Materialien: Holz, Stein
- Glut tragen – Glut in Rinde oder Pilz zum neuen Lagerplatz tragen · Verfahren: Feuer unterhalten und nutzen, Aufsammeln und Tragen · Materialien: Holz
- Höhlenmalerei – Bilder mit Erdfarben und Kohle an Felswänden · Verfahren: Farbe und Pigment · Materialien: Ocker/Erdfarbe, Holzkohle
- Kochen mit heißen Steinen – erhitzte Steine bringen Wasser in einem Hautbeutel zum Kochen · Verfahren: Garen/Kochen · Materialien: Stein, Wasser, Haut/Leder
- Messer mit Griff – Klinge mit Holzgriff für sicheren Kraftschluss · Verfahren: Binden mit Fasern · Materialien: Holz, Feuerstein (Silex), Harz/Pech
- Nahrung rösten – Wärme macht Knollen weich und bekömmlich · Verfahren: Feuer unterhalten und nutzen, Garen/Kochen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Rindengefäß – gefaltete und verklebte Rinde hält Wasser · Verfahren: Binden mit Fasern · Materialien: Rinde/Bast, Harz/Pech
- Schlagfeuer – Funken aus Feuerstein und Eisenkies entzünden Zunder · Verfahren: Feuer entzünden · Materialien: Feuerstein (Silex), Stein
- Schäftung mit Pech – Klinge mit Pech und Bindung fest in einen Griff setzen · Verfahren: Binden mit Fasern · Materialien: Holz, Feuerstein (Silex), Harz/Pech
- Windschirm am Feuer – Schirm lenkt Wärme zum Lagerplatz · Verfahren: Einzelbau (Teile setzen), Feuer unterhalten und nutzen · Materialien: Holz, Blätter/Pflanzengewebe
- Wohnplatz in der Höhle – Höhle mit Feuerstelle als Wohnplatz · Verfahren: Feuer unterhalten und nutzen · Materialien: Stein, Holz

**4 Mittelsteinzeit**

- Bernsteinschmuck – fossiles Harz wird gebohrt und poliert · Verfahren: Bohren, Schleifen/Polieren · Materialien: Harz/Pech
- Haselnuss-Röstgrube – große Mengen Nüsse in einer Grube rösten und haltbar machen · Verfahren: Graben/Abbauen im Gelände, Feuer unterhalten und nutzen · Materialien: Nahrung (Früchte, Pflanzenteile), Holz
- Landschaft durch Feuer pflegen – kontrolliertes Abbrennen fördert junge Pflanzen · Verfahren: Feuer unterhalten und nutzen · Materialien: Holz
- Sichel mit Feuersteinklingen – Klingen in einen Griff eingesetzt – erntet viele Halme auf einmal · Verfahren: Binden mit Fasern · Materialien: Feuerstein (Silex), Holz, Harz/Pech
- Wärmespeicher im Boden – heiße Steine in einer Grube geben lange Wärme ab · Verfahren: Graben/Abbauen im Gelände, Feuer unterhalten und nutzen · Materialien: Stein, Erde/Boden

**5 Jungsteinzeit / Steinzeit**

- Herd im Haus – feste Feuerstelle im Wohnraum · Verfahren: Feuer unterhalten und nutzen · Materialien: Stein, Ton/Lehm
- Holzkohlemeiler – abgedeckter Holzstapel verkohlt unter Luftmangel · Verfahren: Holzkohle herstellen · Materialien: Holz, Erde/Boden

**6 Kupferzeit**

- Erz rösten – Schwefel aus Erz durch Erhitzen an Luft austreiben · Verfahren: Feuer unterhalten und nutzen, Oxidation · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holz
- Feuersetzen – Feuer an der Wand lässt Gestein mürbe werden · Verfahren: Feuer unterhalten und nutzen, Zerschlagen/Bruch · Materialien: Stein, Holz
- Glühen von Kupfer – Erhitzen macht verhärtetes Kupfer wieder weich · Verfahren: Feuer unterhalten und nutzen · Materialien: Kupfer, Holz
- Glühfarben deuten – Farbe der Glut zeigt die Temperatur an · Verfahren: Beobachten und Ausprobieren, Feuer unterhalten und nutzen · Materialien: Kupfer
- Holzkohle für Metall – Holzkohle in Mengen für Öfen · Verfahren: Holzkohle herstellen · Materialien: Holzkohle
- Kupfergefäß – getriebenes Gefäß aus Kupferblech · Verfahren: Kalt verformen (Hämmern), Feuer unterhalten und nutzen · Materialien: Kupfer
- Pech zum Abdichten – Pech dichtet Boote und Gefäße · Verfahren: Feuer unterhalten und nutzen · Materialien: Harz/Pech
- Tätowierung – Kohlenstaub in Hautschnitte, vermutlich als Behandlung · Verfahren: Schneiden/Schaben, Farbe und Pigment · Materialien: Holzkohle

**7 Bronzezeit**

- Kompositbogen – Schichten aus Holz, Horn und Sehne speichern mehr Energie · Verfahren: Elastische Energie speichern, Binden mit Fasern · Materialien: Holz, Geweih/Horn, Sehne/Darm, Harz/Pech
- Kupferkessel – großer getriebener Kessel · Verfahren: Kalt verformen (Hämmern), Feuer unterhalten und nutzen · Materialien: Kupfer
- Leuchtfeuer – Feuer auf Anhöhen übermittelt Nachrichten · Verfahren: Feuer unterhalten und nutzen, Mitteilung/Signal · Materialien: Holz

**8 Eisenzeit**

- Holzkohle-Großmeiler – mehrere Meiler versorgen Rennöfen · Verfahren: Holzkohle herstellen · Materialien: Holz, Erde/Boden
- Reibungselektrizität beobachten – geriebener Bernstein zieht leichte Teile an · Verfahren: Beobachten und Ausprobieren · Materialien: Harz/Pech, Wolle/Fell

**10 Spätantike**

- Feuersignal-Kette – Feuerstellen auf Bergen melden Angriffe über Hunderte Kilometer · Verfahren: Licht durch Flamme, Mitteilung/Signal · Materialien: Holz

**13 Spätmittelalter**

- Leuchtfeuer an der Küste – Feuertürme an Hafeneinfahrten · Verfahren: Licht durch Flamme · Materialien: Stein, Holz

**16 Aufklärung**

- Pflanzen erneuern verbrauchte Luft – eine Pflanze macht Luft wieder atembar, in der eine Kerze erloschen war · Verfahren: Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Luft/Sauerstoff

### Alpha 1.11 – Zähmung, Zucht, Landwirtschaft, Haltbarmachen (Prompt 8, Teil 3) (138 neu)
Neue Grundlagen – Verfahren: Säen, Pflegen, Ernten, Bewässern, Tiere zähmen, füttern, Lasten tragen lassen, Zucht und Auslese, Gerben, Gären/Fermentieren, Trocknen/Konservieren; Materialien: Samen, Wachs, Pflanzenöl/Fett, Salz, Mikroorganismen (Hefe, Bakterien).


**1 Tierwelt**

- Samen verschleppen – beim Sammeln fallen Samen an neuen Orten zu Boden · Verfahren: Aufsammeln und Tragen · Materialien: Samen

**2 Frühe Steinzeit**

- Samen ausklopfen – reife Samenstände auf einem Stein ausklopfen · Verfahren: Schlagen · Materialien: Samen, Stein

**3 Altsteinzeit**

- Fettlampe – Fett in einer Steinmulde brennt mit Docht · Verfahren: Licht durch Flamme · Materialien: Stein, Pflanzenöl/Fett
- Mahlstein – Samen zwischen zwei Steinen zerreiben · Verfahren: Schlagen, Schleifen/Polieren · Materialien: Stein, Samen
- Räuchern – Rauch und Wärme machen Nahrung haltbar · Verfahren: Feuer unterhalten und nutzen, Trocknen/Konservieren · Materialien: Nahrung (Früchte, Pflanzenteile), Holz
- Trocknen von Nahrung – Wasserentzug macht Früchte haltbar · Verfahren: Trocknen/Konservieren · Materialien: Nahrung (Früchte, Pflanzenteile), Sonnenlicht
- Wildpflanzen ernten – Samenstände gezielt abschneiden · Verfahren: Schneiden/Schaben, Aufsammeln und Tragen · Materialien: Samen, Feuerstein (Silex)
- Zunder – trockene, faserige Stoffe fangen Funken · Verfahren: Trocknen/Konservieren, Aufsammeln und Tragen · Materialien: Rinde/Bast, Blätter/Pflanzengewebe

**4 Mittelsteinzeit**

- Fladenbrot – Mehlteig auf heißem Stein backen · Verfahren: Garen/Kochen · Materialien: Samen, Wasser
- Hund als Begleiter – gezähmter Hund hilft bei Jagd und Wache · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Rassel – Samen in einer Hülle als Rhythmusinstrument · Verfahren: Klang erzeugen · Materialien: Rinde/Bast, Samen
- Salzlecke nutzen – salzhaltige Stellen werden aufgesucht · Verfahren: Aufsammeln und Tragen · Materialien: Salz
- Trockengestell – Gestell zum Trocknen von Fisch und Fasern in Sonne und Wind · Verfahren: Binden mit Fasern, Trocknen/Konservieren · Materialien: Holz, Schnur/Seil
- Wildgetreide ernten – Ähren wilder Gräser mit Klingen schneiden · Verfahren: Schneiden/Schaben, Aufsammeln und Tragen · Materialien: Samen, Feuerstein (Silex)

**5 Jungsteinzeit / Steinzeit**

- Ackerbau – Samen gezielt säen und die Pflanzen bis zur Ernte pflegen · Verfahren: Säen, Pflegen, Ernten · Materialien: Samen, Erde/Boden, Pflanze (wild; Kulturpflanze ab 1.11)
- Bier – vergorenes Getreide als haltbares Getränk · Verfahren: Gären/Fermentieren · Materialien: Samen, Wasser, Mikroorganismen (Hefe, Bakterien)
- Brandrodung – Wald abbrennen, Asche düngt den Boden · Verfahren: Feuer unterhalten und nutzen, Säen, Pflegen, Ernten · Materialien: Holz
- Dreschschlitten – Brett mit Steinsplittern löst Körner aus den Ähren · Verfahren: Binden mit Fasern, Säen, Pflegen, Ernten · Materialien: Holz, Feuerstein (Silex)
- Einfache Bewässerung – Gräben leiten Wasser auf Felder · Verfahren: Graben/Abbauen im Gelände, Bewässern · Materialien: Wasser, Erde/Boden
- Feldhacke – Hacke lockert den Boden für die Aussaat · Verfahren: Binden mit Fasern, Säen, Pflegen, Ernten · Materialien: Holz, Geweih/Horn
- Flachsanbau – Faserpflanze für Schnüre und Stoffe · Verfahren: Säen, Pflegen, Ernten · Materialien: Samen, Pflanze (wild; Kulturpflanze ab 1.11)
- Gerberei mit Rinde – Rindengerbstoffe machen Häute haltbar · Verfahren: Gerben · Materialien: Haut/Leder, Rinde/Bast
- Heilkräutergarten – Heilpflanzen werden beim Haus angebaut · Verfahren: Säen, Pflegen, Ernten, Wirkstoffe nutzen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Hirtenwanderung – Herden werden zwischen Sommer- und Winterweiden geführt · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11), Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Hülsenfrüchte anbauen – Linsen und Erbsen ergänzen Getreide und verbessern den Boden · Verfahren: Säen, Pflegen, Ernten · Materialien: Samen, Pflanze (wild; Kulturpflanze ab 1.11)
- Käse – geronnene Milch wird haltbar gemacht · Verfahren: Gären/Fermentieren · Materialien: Tier (wild; Nutztier ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Milchnutzung – Tiere werden regelmäßig gemolken · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Obstbäume pflanzen – Feigen und andere Fruchtbäume gezielt vermehren · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Rinderhaltung – Rinder liefern Milch, Fleisch und Zugkraft · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Saatgut auswählen – die besten Samen für die nächste Aussaat zurücklegen · Verfahren: Zucht und Auslese, Lagern · Materialien: Samen
- Sauerteigbrot – Teig gärt und wird locker gebacken · Verfahren: Gären/Fermentieren, Garen/Kochen · Materialien: Samen, Wasser, Mikroorganismen (Hefe, Bakterien)
- Schafhaltung – Schafe liefern Milch, Fleisch und später Wolle · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Schweinehaltung – Schweine verwerten Reste rund um das Dorf · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Tierzucht durch Auslese – ruhige, ertragreiche Tiere werden zur Zucht ausgewählt · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11)
- Wein – vergorener Traubensaft · Verfahren: Gären/Fermentieren · Materialien: Nahrung (Früchte, Pflanzenteile), Mikroorganismen (Hefe, Bakterien)
- Weinrebe kultivieren – Reben werden gepflanzt und geerntet · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Worfeln – Spreu im Wind vom Korn trennen · Verfahren: Aufsammeln und Tragen · Materialien: Samen
- Ziegenhaltung – genügsame Ziegen nutzen karge Weiden · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Zugtier am Schlitten – Rinder ziehen Lasten · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11), Holz

**6 Kupferzeit**

- Bewässerungskanal – Kanäle verteilen Flusswasser auf weite Felder · Verfahren: Graben/Abbauen im Gelände, Bewässern · Materialien: Erde/Boden, Wasser
- Bienenwachs sammeln – Wachs aus Waben als Werkstoff · Verfahren: Aufsammeln und Tragen · Materialien: Wachs
- Dattelpalme kultivieren – Palmen werden bewässert und bestäubt · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Esel als Lasttier – Esel tragen Lasten über weite Strecken · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Hakenpflug – von Ochsen gezogener Haken reißt den Boden auf · Verfahren: Säen, Pflegen, Ernten, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)
- Joch – Holzbalken verbindet zwei Zugtiere · Verfahren: Binden mit Fasern, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Schnur/Seil
- Olivenanbau – Ölbäume werden angebaut · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Pferd zähmen – Pferde werden gehalten und genutzt · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Wollschaf – Schafe mit Wollvlies werden gezüchtet · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11), Wolle/Fell

**7 Bronzezeit**

- Augenschminke – Bleiglanz-Paste um die Augen · Verfahren: Farbe und Pigment · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Pflanzenöl/Fett
- Beckenbewässerung – Felder werden bei Hochwasser geflutet und gehalten · Verfahren: Graben/Abbauen im Gelände, Bewässern · Materialien: Erde/Boden, Wasser
- Bienenhaltung – Bienen in Tonröhren oder Körben · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11), Wachs
- Hühnerhaltung – Hühner liefern Eier und Fleisch · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Kerzen aus Talg – Docht in Fett gibt Licht · Verfahren: Licht durch Flamme · Materialien: Pflanzenöl/Fett, Pflanzenfaser
- Nassreisfeld – geflutete Felder für Reis · Verfahren: Säen, Pflegen, Ernten, Bewässern · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser, Erde/Boden
- Pfropfen – Edelreis wird auf eine Unterlage gesetzt · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Saatpflug – Pflug mit Trichter sät beim Pflügen · Verfahren: Säen, Pflegen, Ernten, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**8 Eisenzeit**

- Brieftaube – Tauben tragen Nachrichten nach Hause · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Mitteilung/Signal · Materialien: Tier (wild; Nutztier ab 1.11)
- Dromedar als Lasttier – Kamele tragen Lasten durch Wüsten · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Imkerei mit Körben – Bienenkorb aus Stroh · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Flechten · Materialien: Tier (wild; Nutztier ab 1.11), Pflanzenfaser
- Qanat – unterirdischer Stollen leitet Grundwasser zu Feldern · Verfahren: Grube/Tunnel mit Abstützung, Bewässern · Materialien: Erde/Boden, Wasser
- Salzbergwerk – Steinsalz wird untertage abgebaut · Verfahren: Grube/Tunnel mit Abstützung · Materialien: Salz

**9 Klassische Antike**

- Fischteich – angelegte Teiche zur Fischhaltung · Verfahren: Graben/Abbauen im Gelände, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11), Wasser
- Fruchtfolge mit Hülsenfrüchten – Wechsel mit Hülsenfrüchten erhält die Bodenfruchtbarkeit · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen
- Gründüngung – untergepflügte Pflanzen düngen den Boden · Verfahren: Säen, Pflegen, Ernten, Kompostieren/Zersetzen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Pergament – ungegerbte, gespannte und geschabte Tierhaut · Verfahren: Gerben, Schneiden/Schaben · Materialien: Haut/Leder
- Wachskerze – Kerze aus Bienenwachs brennt sauber · Verfahren: Licht durch Flamme · Materialien: Wachs, Pflanzenfaser

**10 Spätantike**

- Brustblattgeschirr – Gurt über der Brust behindert die Atmung des Zugtiers nicht · Verfahren: Nähen, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Haut/Leder
- Klostergarten – Kräuter-, Obst- und Gemüsegarten mit festem Plan · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Kristallzucker – Zuckerrohrsaft eindicken und auskristallisieren · Verfahren: Garen/Kochen, Trocknen/Konservieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Nahrung (Früchte, Pflanzenteile)
- Maulbeerplantage – Bäume als Futter für Seidenraupen · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Sattel mit festem Gerüst – Holzgerüst verteilt Last auf den Pferderücken · Verfahren: Nähen, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Haut/Leder

**11 Frühmittelalter**

- Baumwollanbau im Westen – Baumwolle wird in neuen Regionen angebaut · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Pflanzenfaser
- Dreifelderwirtschaft – Winterfrucht, Sommerfrucht und Brache wechseln jährlich · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erde/Boden, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Fischräuchern in Häusern – Räucherhäuser für große Fänge · Verfahren: Trocknen/Konservieren, Feuer unterhalten und nutzen · Materialien: Nahrung (Früchte, Pflanzenteile), Holz
- Klosterbrauerei – geregeltes Brauen in großen Mengen · Verfahren: Gären/Fermentieren · Materialien: Samen, Mikroorganismen (Hefe, Bakterien)
- Kristallisieren reinigen – gelöste Stoffe kristallisieren rein aus · Verfahren: Garen/Kochen, Trocknen/Konservieren · Materialien: Salz, Wasser
- Kummet – gepolsterter Kragen lässt Pferde mit voller Kraft ziehen · Verfahren: Nähen, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Haut/Leder
- Teeanbau – Teesträucher werden angebaut und die Blätter getrocknet · Verfahren: Säen, Pflegen, Ernten, Trocknen/Konservieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Torfstechen – getrockneter Torf als Brennstoff · Verfahren: Graben/Abbauen im Gelände, Trocknen/Konservieren · Materialien: Erde/Boden
- Weinbau an Hängen – Terrassen mit Rebstöcken · Verfahren: Säen, Pflegen, Ernten, Einzelbau (Teile setzen) · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Stein
- Zitrusgärten – bewässerte Gärten mit Zitrusbäumen · Verfahren: Säen, Pflegen, Ernten, Bewässern · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Zuckerrohrplantage – großflächiger Anbau für Zucker · Verfahren: Säen, Pflegen, Ernten, Bewässern · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**12 Hochmittelalter**

- Gerberzunft – Gerben im großen Maßstab · Verfahren: Gerben · Materialien: Haut/Leder
- Hopfen im Bier – Hopfen macht Bier haltbarer · Verfahren: Gären/Fermentieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Kaninchenhaltung – Kaninchen in Gehegen · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Mergeln – kalkhaltiger Mergel verbessert saure Böden · Verfahren: Säen, Pflegen, Ernten · Materialien: Kalk/Kalkstein, Erde/Boden
- Obstbaumschule – Jungbäume werden veredelt und verkauft · Verfahren: Zucht und Auslese, Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Schafzucht für Wolle – Rassen mit feiner Wolle für den Tuchhandel · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11), Wolle/Fell

**13 Spätmittelalter**

- Buchweizenanbau – genügsame Frucht für arme Böden · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Hecken und Knicks – lebende Zäune begrenzen Felder · Verfahren: Säen, Pflegen, Ernten, Flechten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Holz
- Rinderzucht für Zugkraft – kräftige Ochsenrassen · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11)
- Schäferei mit Wanderherden – große Schafherden ziehen saisonal · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11), Wolle/Fell
- Tafelmalerei mit Öl – Ölfarben auf Holztafeln · Verfahren: Farbe und Pigment · Materialien: Pflanzenöl/Fett, Holz
- Teichwirtschaft – Karpfen in abgestuften Teichen · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Graben/Abbauen im Gelände · Materialien: Tier (wild; Nutztier ab 1.11), Wasser
- Treidelpfad – Zugtiere ziehen Lastkähne am Ufer flussaufwärts · Verfahren: Verdichten, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Erde/Boden, Tier (wild; Nutztier ab 1.11)

**14 Renaissance**

- Wiesenbewässerung – Gräben überrieseln Wiesen für mehr Heu · Verfahren: Bewässern, Graben/Abbauen im Gelände · Materialien: Wasser, Erde/Boden

**15 Zeitalter der Entdeckungen**

- Botanischer Garten – Garten zur Lehre und Forschung über Pflanzen · Verfahren: Säen, Pflegen, Ernten, Vorführen, Zusehen, Üben · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Gradierwerk – Sole rieselt über Reisigwände, Wasser verdunstet · Verfahren: Trocknen/Konservieren · Materialien: Holz, Salz, Wasser
- Kakao und Schokolade – fermentierte Bohnen werden geröstet und gemahlen · Verfahren: Gären/Fermentieren, Garen/Kochen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Nahrung (Früchte, Pflanzenteile)
- Kartoffelanbau in Europa – ertragreiche Knolle für kühle Gebiete · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Kunstgärtnerei – Gärtner als eigenes Handwerk · Verfahren: Säen, Pflegen, Ernten, Vorführen, Zusehen, Üben · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Maisanbau in der Alten Welt – Mais als neue Hauptfrucht · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Polder – trockengelegtes Land hinter Deichen · Verfahren: Aufschütten/Wall bauen, Bewässern · Materialien: Erde/Boden, Wasser
- Tabakanbau – Tabakblätter werden angebaut und getrocknet · Verfahren: Säen, Pflegen, Ernten, Trocknen/Konservieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**16 Aufklärung**

- Futterrübe – Rüben ernähren das Vieh im Winter · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Geschlechtlichkeit der Pflanzen – Pollen befruchtet die Samenanlage · Verfahren: Beobachten und Ausprobieren, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Kreuzungsversuche mit Pflanzen – gezielte Bestäubung ergibt Mischlinge · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen
- Vierfelder-Fruchtwechsel – Getreide, Rüben, Gerste, Klee ohne Brache · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**18 Viktorianisches Zeitalter**

- Pflanzenvirus entdecken – Krankheitserreger, die durch Bakterienfilter gehen · Verfahren: Beobachten und Ausprobieren · Materialien: Blätter/Pflanzengewebe, Mikroorganismen (Hefe, Bakterien)
- Rieselfeld – Abwasser wird über Felder geleitet und gereinigt · Verfahren: Bewässern, Kompostieren/Zersetzen · Materialien: Erde/Boden, Wasser
- Saatgutzüchtung – Sorten werden nach Leistung ausgelesen · Verfahren: Zucht und Auslese · Materialien: Samen, Pflanze (wild; Kulturpflanze ab 1.11)
- Stickstoffbindung durch Knöllchenbakterien – Hülsenfrüchte gewinnen mit Bakterien Stickstoff aus der Luft · Verfahren: Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Veredelung auf widerstandsfähige Unterlage – Reben auf Unterlagen, die Schädlingen widerstehen · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**19 Moderne / Erster Weltkrieg**

- Erosionsschutz durch Pflanzen – Windschutzstreifen und Konturpflügen halten den Boden · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erde/Boden
- Genbank für Saatgut – Sammlung von Sorten aus aller Welt wird erhalten · Verfahren: Lagern, Zucht und Auslese · Materialien: Samen
- Hybridmais – Kreuzung reinerbiger Linien steigert den Ertrag · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen
- Künstliche Besamung in der Tierzucht – Zucht ohne Transport der Tiere · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11)

**20 Atomzeitalter**

- Biologische Schädlingsbekämpfung – natürliche Feinde werden gezielt eingesetzt · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Hochertragssorten – kurzstrohige Sorten tragen mit Dünger viel mehr · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen

**21 Informationszeitalter**

- Agroforstwirtschaft – Bäume und Feldfrüchte auf derselben Fläche · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Holz
- Biogasanlage – Bakterien bilden aus Biomasse brennbares Gas · Verfahren: Kompostieren/Zersetzen, Gären/Fermentieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Rekultivierung von Tagebauen – ausgekohlte Flächen werden wieder begrünt · Verfahren: Aufschütten/Wall bauen, Säen, Pflegen, Ernten · Materialien: Erde/Boden, Pflanze (wild; Kulturpflanze ab 1.11)

**22 Digitalzeitalter**

- Aquaponik – Fische düngen Pflanzen, Pflanzen reinigen das Wasser · Verfahren: Säen, Pflegen, Ernten, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Tier (wild; Nutztier ab 1.11), Wasser
- Fassadenbegrünung – Pflanzen an Hauswänden kühlen die Stadt · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**23 Biotechnologie-Ära**

- Biologische Stickstoffdünger-Herstellung – Bakterien liefern Stickstoff direkt an die Wurzeln · Verfahren: Gären/Fermentieren · Materialien: Mikroorganismen (Hefe, Bakterien)
- Bodenmikrobiom-Präparate – nützliche Bodenbakterien und Pilze werden ausgebracht · Verfahren: Kompostieren/Zersetzen, Säen, Pflegen, Ernten · Materialien: Mikroorganismen (Hefe, Bakterien), Erde/Boden
- Mehrjähriges Getreide – Getreide treibt jedes Jahr neu aus, tiefe Wurzeln schützen den Boden · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Pflanzenkohle für den Boden – verkohlte Biomasse speichert Kohlenstoff im Boden · Verfahren: Holzkohle herstellen, Säen, Pflegen, Ernten · Materialien: Holzkohle, Erde/Boden
- Pilznetz zwischen Bäumen – Wurzelpilze verbinden Bäume und tauschen Stoffe · Verfahren: Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Pilzresistente Rebsorten – weniger Spritzmittel im Weinbau · Verfahren: Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Schwammstadt – Böden und Grünflächen speichern Regen · Verfahren: Graben/Abbauen im Gelände, Säen, Pflegen, Ernten · Materialien: Erde/Boden, Pflanze (wild; Kulturpflanze ab 1.11), Wasser
- Waldumbau für das Klima – trockenresistente Mischwälder ersetzen Monokulturen · Verfahren: Säen, Pflegen, Ernten, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Wiedervernässung von Mooren – nasse Moore binden Kohlenstoff · Verfahren: Bewässern · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser
- Wärmespeicher aus Stein oder Salz – überschüssiger Strom wird als Hochtemperaturwärme gespeichert · Verfahren: Lagern, Feuer unterhalten und nutzen · Materialien: Stein, Salz

**24 Zukunft / Singularität**

- Brandsichere Landschaften durch Pflanzenwahl – schwer entflammbare Pflanzen als Schutzgürtel · Verfahren: Zucht und Auslese, Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Meeresalgen-Farm – große Algenkulturen für Nahrung und Rohstoffe · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser
- Seegraswiesen und Tangwälder wiederherstellen – Meerespflanzen binden Kohlenstoff und schützen Küsten · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser
- Wiederaufbau von Korallenriffen – widerstandsfähige Korallen werden gezüchtet und ausgesetzt · Verfahren: Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11), Wasser

### Alpha 1.12 – Siedlungen und gemeinsames Bauen (Prompt 9), Hebel, Spinnen und Weben (153 neu)
Neue Grundlagen – Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion, Siedlung, Vorräte, Arbeitsteilung, Tausch, Handel, Besitz, Hebel, Spinnen und Weben; Materialien: Textil/Stoff.


**1 Tierwelt**

- Stock als Hebel – mit einem Ast schwere Steine anheben oder umdrehen · Verfahren: Fundstück unverändert nutzen, Hebel · Materialien: Holz, Stein

**2 Frühe Steinzeit**

- Ast über Kante brechen – Ast über eine Steinkante hebeln, bis er bricht · Verfahren: Hebel, Zerschlagen/Bruch · Materialien: Holz, Stein
- Steine aus dem Hang hebeln – Steine mit einem Ast aus lockerem Boden lösen · Verfahren: Graben/Abbauen im Gelände, Hebel · Materialien: Stein, Erde/Boden
- Wache halten – einige Gruppenmitglieder beobachten die Umgebung · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Wachen und Sammeln aufteilen – einige sammeln, andere halten Wache · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Nahrung (Früchte, Pflanzenteile)

**3 Altsteinzeit**

- Grubenhütte – eingetiefter Boden mit Dach aus Stangen · Verfahren: Graben/Abbauen im Gelände, Tragende Konstruktion · Materialien: Holz, Erde/Boden
- Speerschleuder – Wurfholz verlängert den Arm, Speer fliegt weiter · Verfahren: Werfen/Schießen, Hebel · Materialien: Holz
- Stangenhütte – Stangen im Kreis, mit Häuten bedeckt · Verfahren: Tragende Konstruktion, Binden mit Fasern · Materialien: Holz, Haut/Leder
- Tauschnetz – gute Steine wandern über weite Strecken von Gruppe zu Gruppe · Verfahren: Tausch, Handel, Besitz · Materialien: Feuerstein (Silex)
- Wippe zum Heben – langer Stamm über Drehpunkt hebt schwere Lasten · Verfahren: Hebel · Materialien: Holz, Stein

**4 Mittelsteinzeit**

- Austausch über Wasserwege – Waren reisen per Boot zwischen Gruppen · Verfahren: Tausch, Handel, Besitz · Materialien: Feuerstein (Silex)
- Fischwehr bauen – Damm aus Steinen und Pfählen lenkt die Strömung · Verfahren: Einzelbau (Teile setzen), Tragende Konstruktion · Materialien: Holz, Stein
- Ganzjährige Siedlung – Wohnplatz wird das ganze Jahr genutzt · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz
- Hebel beim Baumfällen – Stamm mit Stangen in die gewünschte Richtung drücken · Verfahren: Hebel · Materialien: Holz
- Holzplattform am Ufer – Bohlen auf Pfählen bilden einen trockenen Arbeitsplatz · Verfahren: Tragende Konstruktion · Materialien: Holz
- Palisade – Pfahlreihe schützt eine Siedlung · Verfahren: Graben/Abbauen im Gelände, Tragende Konstruktion · Materialien: Holz
- Rundhütte mit Pfosten – eingegrabene Pfosten tragen ein Dach · Verfahren: Graben/Abbauen im Gelände, Tragende Konstruktion · Materialien: Holz, Rinde/Bast

**5 Jungsteinzeit / Steinzeit**

- Befestigtes Dorf – Graben, Wall und Palisade um das Dorf · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Holz, Erde/Boden
- Dolmen – Steinplatten auf Tragsteinen bilden eine Grabkammer · Verfahren: Gemeinsames Bauen mit Plan, Hebel · Materialien: Stein
- Dorf – mehrere Häuser mit gemeinsamen Flächen · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz, Ton/Lehm
- Fernhandel mit Obsidian – Obsidian reist Hunderte Kilometer · Verfahren: Tausch, Handel, Besitz · Materialien: Obsidian
- Filz – verfilzte Wolle ergibt dichten Stoff · Verfahren: Spinnen und Weben · Materialien: Wolle/Fell
- Getreidespeicher – erhöhter Speicher schützt Korn vor Nässe und Tieren · Verfahren: Tragende Konstruktion, Lagern · Materialien: Holz, Ton/Lehm
- Gewichtswebstuhl – Kettfäden hängen an Gewichten, der Schuss wird eingeflochten · Verfahren: Spinnen und Weben · Materialien: Holz, Ton/Lehm, Schnur/Seil
- Handwerker – einige Mitglieder spezialisieren sich auf ein Handwerk · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Holzkastenbrunnen – ausgekleideter Schacht reicht bis ins Grundwasser · Verfahren: Graben/Abbauen im Gelände, Tragende Konstruktion · Materialien: Holz, Wasser
- Langhaus – großes Pfostenhaus mit Flechtwerkwänden · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Holz, Ton/Lehm, Blätter/Pflanzengewebe
- Lehmhaus – Wände aus Lehmziegeln, Dach aus Holz · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Ton/Lehm, Holz
- Leinenstoff – gewebter Stoff aus Flachsfasern · Verfahren: Spinnen und Weben · Materialien: Pflanzenfaser
- Menhir – aufgerichteter Einzelstein als Markierung · Verfahren: Gemeinsames Bauen mit Plan, Hebel · Materialien: Stein
- Pfahlbau – Häuser auf Pfählen am Seeufer · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Holz
- Pfeilerheiligtum – große behauene Pfeiler im Kreis · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein
- Pferch – Zaun hält Tiere zusammen · Verfahren: Graben/Abbauen im Gelände, Tragende Konstruktion · Materialien: Holz
- Rechteckhaus – rechteckiger Grundriss lässt sich erweitern · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Holz, Ton/Lehm
- Stadtmauer – massive Mauer um eine Siedlung · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein
- Steinkreisanlage – große Steine im Kreis, nach Sonnenständen ausgerichtet · Verfahren: Gemeinsames Bauen mit Plan, Hebel · Materialien: Stein, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Steinturm – Rundturm mit Innentreppe · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein

**6 Kupferzeit**

- Bastionen – vorspringende Türme decken die Mauer · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein
- Fernhandel mit Kupfer – Barren und Werkzeuge reisen weit · Verfahren: Tausch, Handel, Besitz · Materialien: Kupfer
- Megalithtempel – Tempel aus großen Steinblöcken · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein
- Metallhandwerker – spezialisierte Schmelzer und Gießer · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Kupfer
- Schilfhaus – gebogene Schilfbündel bilden ein Gewölbe · Verfahren: Binden mit Fasern, Tragende Konstruktion · Materialien: Blätter/Pflanzengewebe, Schnur/Seil
- Schmelzplatz – fester Platz mit Ofen, Tiegeln und Formen · Verfahren: Lagern, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein, Holzkohle
- Stadt – Tausende leben dicht beieinander, mit Tempel und Werkstätten · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Gemeinsames Bauen mit Plan · Materialien: Ton/Lehm, Holz
- Tempelplattform – erhöhte Plattform aus Lehmziegeln trägt einen Tempel · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Ton/Lehm
- Windofen – Ofen nutzt Hangwind als Luftzufuhr · Verfahren: Tragende Konstruktion, Feuer unterhalten und nutzen · Materialien: Ton/Lehm, Stein, Holzkohle

**7 Bronzezeit**

- Hafenbecken – gemauertes Becken für Schiffe · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Ton/Lehm, Stein
- Holzkohle aus Meilern in Mengen – große Meiler versorgen Metallwerkstätten · Verfahren: Holzkohle herstellen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Holzkohle
- Holzriegelschloss – Stifte im Riegel werden mit einem Schlüssel gehoben · Verfahren: Hebel · Materialien: Holz
- Karawane – lange Reihe von Lasttieren · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Tausch, Handel, Besitz · Materialien: Tier (wild; Nutztier ab 1.11)
- Kragsteingewölbe – vorkragende Steinlagen schließen einen Raum · Verfahren: Tragende Konstruktion · Materialien: Stein
- Leinenmumienbinde – sehr feines Leinen in langen Bahnen · Verfahren: Spinnen und Weben · Materialien: Textil/Stoff
- Obelisk – einteiliger hoher Steinpfeiler · Verfahren: Schneiden/Schaben, Hebel · Materialien: Stein
- Palast – großer Bau mit Lagerräumen, Werkstätten und Hof · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Holz
- Pyramide – riesiger Bau aus Steinblöcken · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion, Hebel · Materialien: Stein
- Schaduf – Schwingbaum mit Gegengewicht hebt Wasser · Verfahren: Hebel, Bewässern · Materialien: Holz, Schnur/Seil, Stein
- Seidenraupenzucht – Seidenfaden aus Kokons · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Spinnen und Weben · Materialien: Tier (wild; Nutztier ab 1.11), Textil/Stoff
- Staatlicher Kornspeicher – große Speicher sichern die Versorgung · Verfahren: Lagern, Siedlung, Vorräte, Arbeitsteilung · Materialien: Ton/Lehm, Nahrung (Früchte, Pflanzenteile)
- Staudamm – Damm hält Wasser zurück · Verfahren: Aufschütten/Wall bauen, Gemeinsames Bauen mit Plan · Materialien: Stein, Erde/Boden
- Steinsäule – behauene Säule trägt Dachbalken · Verfahren: Schneiden/Schaben, Tragende Konstruktion · Materialien: Stein
- Steuerruder – breites Ruder am Heck lenkt das Schiff · Verfahren: Hebel · Materialien: Holz
- Stufentempel – gestufter Hochtempel aus Lehmziegeln · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Ton/Lehm
- Teppichknüpfen – Knoten auf Kettfäden ergeben dichten Flor · Verfahren: Spinnen und Weben · Materialien: Wolle/Fell
- Zyklopenmauer – Mauer aus riesigen, unbehauenen Blöcken · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion, Hebel · Materialien: Stein

**8 Eisenzeit**

- Aquädukt – Leitung mit Gefälle führt Wasser über weite Strecken · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Wasser
- Bergbau mit Holzausbau – Holzrahmen stützen Stollen · Verfahren: Grube/Tunnel mit Abstützung, Tragende Konstruktion · Materialien: Holz, Erz (Kupfer-, Zinn-, Eisenerz)
- Hafenmole – Damm schützt den Hafen vor Wellen · Verfahren: Einzelbau (Teile setzen), Gemeinsames Bauen mit Plan · Materialien: Stein
- Höhensiedlung mit Wall – befestigte Siedlung auf einem Berg · Verfahren: Aufschütten/Wall bauen, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Stein, Holz
- Kamelkarawane im Fernhandel – Karawanen verbinden ferne Märkte · Verfahren: Tausch, Handel, Besitz, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Tier (wild; Nutztier ab 1.11)
- Rundhaus – großes Rundhaus mit Flechtwänden und Strohdach · Verfahren: Tragende Konstruktion, Flechten · Materialien: Holz, Ton/Lehm, Blätter/Pflanzengewebe
- Schiffskanal – Kanal verbindet zwei Gewässer · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Wasser
- Säulentempel – Tempel mit Säulenumgang · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein
- Theater – halbrunde Ränge, gute Akustik · Verfahren: Gemeinsames Bauen mit Plan, Klang erzeugen · Materialien: Stein

**9 Klassische Antike**

- Basilika – große Halle für Markt und Gericht · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Holz
- Fangedamm – Spundwand hält Wasser fern, um Pfeiler im Fluss zu bauen · Verfahren: Aufschütten/Wall bauen, Tragende Konstruktion · Materialien: Holz, Erde/Boden, Wasser
- Grenzwall – befestigte Grenzlinie mit Türmen · Verfahren: Gemeinsames Bauen mit Plan, Aufschütten/Wall bauen · Materialien: Stein, Erde/Boden, Holz
- Großkanalisation – gewölbter Hauptkanal entwässert eine Großstadt · Verfahren: Grube/Tunnel mit Abstützung, Gemeinsames Bauen mit Plan · Materialien: Stein, Wasser
- Heckruder – Ruder in der Mittelachse am Heck · Verfahren: Hebel · Materialien: Holz
- Lange Mauer – gestampfte Erde und Stein über Hunderte Kilometer · Verfahren: Gemeinsames Bauen mit Plan, Verdichten · Materialien: Stein, Erde/Boden
- Leuchtturm – hoher Turm mit Feuer weist Schiffen den Weg · Verfahren: Gemeinsames Bauen mit Plan, Licht durch Flamme · Materialien: Stein, Holz
- Rundbogen – keilförmige Steine leiten Last seitlich ab · Verfahren: Tragende Konstruktion · Materialien: Stein
- Stadtplanung im Raster – Stadt mit Plätzen, Straßenraster und Vierteln geplant · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein

**10 Spätantike**

- Brücke mit Spitzpfeilern – spitze Pfeiler brechen Strömung und Eis · Verfahren: Tragende Konstruktion · Materialien: Stein
- Glockenturm – Turm trägt schwere Glocken · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Holz
- Hospiz an Gebirgspässen – Rasthaus sichert den Übergang · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Mauerturm mit Schießscharten – Öffnungen erlauben Schießen aus Deckung · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein
- Pilgerherberge – Unterkunft für Reisende an Wegen · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Seidenherstellung im Mittelmeerraum – Seidenraupen und Maulbeerbäume werden außerhalb Chinas gehalten · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Spinnen und Weben · Materialien: Tier (wild; Nutztier ab 1.11), Textil/Stoff
- Seidenstraße – Handelswege verbinden China mit dem Mittelmeer · Verfahren: Tausch, Handel, Besitz · Materialien: Tier (wild; Nutztier ab 1.11), Textil/Stoff
- Zugkraft-Blide – Mannschaft zieht an Seilen, langer Arm schleudert Steine · Verfahren: Hebel, Werfen/Schießen · Materialien: Holz, Schnur/Seil

**11 Frühmittelalter**

- Bergbausiedlung – Siedlung entsteht rund um ein Bergwerk · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Hufeisenbogen – Bogen, der weiter als ein Halbkreis geführt ist · Verfahren: Tragende Konstruktion · Materialien: Stein
- Hängebrücke aus Seilen – Seile überspannen Schluchten · Verfahren: Binden mit Fasern, Tragende Konstruktion · Materialien: Schnur/Seil, Holz
- Spitzbogen – spitzer Bogen leitet Lasten steiler ab · Verfahren: Tragende Konstruktion · Materialien: Stein
- Steinbrücke mit flachem Bogen – flacher Segmentbogen braucht weniger Pfeiler · Verfahren: Tragende Konstruktion · Materialien: Stein
- Turmhügelburg – Holzturm auf aufgeschüttetem Hügel mit Vorburg · Verfahren: Aufschütten/Wall bauen, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Holz
- Wollsegel – dicht gewebtes Segel · Verfahren: Spinnen und Weben · Materialien: Wolle/Fell, Textil/Stoff

**12 Hochmittelalter**

- Bauhütte – Werkstattgemeinschaft am Großbau mit eigenem Wissen · Verfahren: Gemeinsames Bauen mit Plan, Vorführen, Zusehen, Üben · Materialien: Stein
- Fachwerkhaus – Holzgerüst mit ausgefachten Wänden · Verfahren: Tragende Konstruktion, Flechten · Materialien: Holz, Ton/Lehm
- Gegengewichtsblide – schweres Gegengewicht schleudert große Steine weit · Verfahren: Hebel, Werfen/Schießen · Materialien: Holz, Stein, Schnur/Seil
- Getreidehandel über Wasser – Getreide reist auf Flüssen in Städte · Verfahren: Tausch, Handel, Besitz · Materialien: Nahrung (Früchte, Pflanzenteile)
- Herberge – Gasthäuser für Händler an Straßen · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz
- Heringsfang mit Salz – gesalzener Hering wird weit gehandelt · Verfahren: Trocknen/Konservieren, Tausch, Handel, Besitz · Materialien: Nahrung (Früchte, Pflanzenteile), Salz
- Maßwerk – steinerne Muster gliedern große Fenster · Verfahren: Schneiden/Schaben, Tragende Konstruktion · Materialien: Stein
- Messe – große Märkte zu festen Zeiten mit Fernhändlern · Verfahren: Tausch, Handel, Besitz · Materialien: —
- Mustergüter der Klöster – große Klosterhöfe erproben Anbau und Zucht · Verfahren: Säen, Pflegen, Ernten, Siedlung, Vorräte, Arbeitsteilung · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Tier (wild; Nutztier ab 1.11)
- Pechnase – vorkragende Öffnung über dem Tor · Verfahren: Tragende Konstruktion · Materialien: Stein
- Ringmauer mit Zwinger – zweiter Mauerring vor der Hauptmauer · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein
- Rippengewölbe – Rippen bündeln die Last, die Felder dazwischen werden leicht · Verfahren: Tragende Konstruktion · Materialien: Stein
- Strebewerk – Strebebögen leiten den Gewölbeschub nach außen · Verfahren: Tragende Konstruktion · Materialien: Stein
- Trittwebstuhl – Pedale heben die Kettfäden, beide Hände bleiben frei · Verfahren: Spinnen und Weben, Hebel · Materialien: Holz, Schnur/Seil
- Tuchmacherei – Wolltuch in städtischen Werkstätten · Verfahren: Spinnen und Weben, Siedlung, Vorräte, Arbeitsteilung · Materialien: Wolle/Fell, Textil/Stoff

**13 Spätmittelalter**

- Rathaus – Gebäude für Rat, Gericht und Markt · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein, Holz
- Stadtbefestigung mit Geschütztürmen – dicke, niedrige Türme für Geschütze · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein
- Tuchhandel – Tuch wird über ganz Europa gehandelt · Verfahren: Tausch, Handel, Besitz · Materialien: Textil/Stoff
- Weidewirtschaft für Fleisch – Rinder werden über weite Wege zu Märkten getrieben · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Tausch, Handel, Besitz · Materialien: Tier (wild; Nutztier ab 1.11)
- Zeughaus – städtisches Lager für Waffen · Verfahren: Lagern, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein

**14 Renaissance**

- Bastionärbefestigung – niedrige, eckige Bollwerke ohne toten Winkel · Verfahren: Aufschütten/Wall bauen, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Stein
- Bergbaurevier mit Silbergruben – Bergstädte mit Hunderten Gruben · Verfahren: Grube/Tunnel mit Abstützung, Siedlung, Vorräte, Arbeitsteilung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holz
- Handelsbörse – regelmäßiger Treffpunkt für Wechsel- und Warengeschäfte · Verfahren: Tausch, Handel, Besitz · Materialien: —
- Hobelbank – Arbeitstisch mit Zangen für Holzwerker · Verfahren: Tragende Konstruktion · Materialien: Holz
- Kanalnetz einer Lagunenstadt – Kanäle als Straßen · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Wasser, Stein
- Lehrgerüst aus Holz – Gerüst trägt Bögen bis zum Schlussstein · Verfahren: Tragende Konstruktion · Materialien: Holz
- Pfahlrost unter Gebäuden – Pfähle tragen Bauten auf weichem Grund · Verfahren: Tragende Konstruktion · Materialien: Holz, Stein
- Renaissancegarten – geometrisch angelegter Garten · Verfahren: Säen, Pflegen, Ernten, Gemeinsames Bauen mit Plan · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Stein
- Schiffbauwerft – Werft mit genormten Teilen und Arbeitsteilung · Verfahren: Gemeinsames Bauen mit Plan, Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz
- Seidenweberei mit Mustern – gemusterte Seidenstoffe · Verfahren: Spinnen und Weben · Materialien: Textil/Stoff
- Stadtpalast – Wohnpalast mit Innenhof und Fassade nach Regeln · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein
- Strickerei – Maschen aus einem Faden · Verfahren: Spinnen und Weben · Materialien: Wolle/Fell
- Stückpforten im Schiffsrumpf – verschließbare Öffnungen für Geschütze an der Bordwand · Verfahren: Tragende Konstruktion · Materialien: Holz

**15 Zeitalter der Entdeckungen**

- Austausch von Nutzpflanzen zwischen Kontinenten – Kartoffel, Mais, Tomate und andere wandern um die Welt · Verfahren: Säen, Pflegen, Ernten, Tausch, Handel, Besitz · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen
- Baumschule im großen Stil – Jungpflanzen für Gärten und Wälder · Verfahren: Zucht und Auslese, Tausch, Handel, Besitz · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Galeerenhafen – befestigter Hafen mit Arsenal · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein, Holz
- Indigo-Färberei – blauer Farbstoff aus fermentierten Blättern · Verfahren: Gären/Fermentieren, Farbe und Pigment · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Textil/Stoff
- Kaffeehaus – öffentlicher Ort für Kaffee, Nachrichten und Geschäfte · Verfahren: Tausch, Handel, Besitz, Siedlung, Vorräte, Arbeitsteilung · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Rialtobrücke mit einem Bogen – flacher Steinbogen überspannt einen Kanal · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein
- Scheitelkanal – Kanal über eine Wasserscheide mit Schleusentreppe · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Wasser, Stein
- Sternschanze – Erdwerk mit vielen Spitzen · Verfahren: Aufschütten/Wall bauen, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden
- Tulpenzucht – Zwiebelpflanzen in vielen Sorten · Verfahren: Zucht und Auslese, Tausch, Handel, Besitz · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**16 Aufklärung**

- Chausseebau – Straße aus verdichteten Schotterschichten · Verfahren: Verdichten, Gemeinsames Bauen mit Plan · Materialien: Stein, Sand/Kies
- Großkanal mit Speicherbecken – Stausee speist einen Kanal über die Wasserscheide · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Wasser
- Industriekanal – Kanal bringt Kohle günstig in die Stadt · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Erde/Boden, Wasser
- Kanalbrücke – Kanal wird über einen Fluss geführt · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Wasser
- Schnellschütze – Schützen fliegt durch einen Zug quer durch das Fach · Verfahren: Spinnen und Weben · Materialien: Holz

**17 Industrielle Revolution**

- Gewerbeausstellung – Leistungsschau neuer Produkte · Verfahren: Vorführen, Zusehen, Üben, Tausch, Handel, Besitz · Materialien: —
- Kanalnetz für Fracht – dichtes Netz von Kanälen für Kohle und Waren · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Wasser, Erde/Boden
- Lebensmittelversorgung für Heere – Konserven und Depots · Verfahren: Lagern, Tausch, Handel, Besitz, Trocknen/Konservieren · Materialien: Nahrung (Früchte, Pflanzenteile)

**18 Viktorianisches Zeitalter**

- Alpentunnel – Eisenbahntunnel von vielen Kilometern · Verfahren: Grube/Tunnel mit Abstützung, Gemeinsames Bauen mit Plan, Bohren · Materialien: Stein
- Seekanal ohne Schleusen – Kanal verbindet zwei Meere · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Wasser, Erde/Boden

**20 Atomzeitalter**

- Massentierhaltung – sehr viele Tiere auf engem Raum · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Tier (wild; Nutztier ab 1.11)

**22 Digitalzeitalter**

- Brettsperrholz – kreuzweise verleimte Holzlagen · Verfahren: Tragende Konstruktion · Materialien: Holz
- Gründach – bepflanztes Dach dämmt und hält Regen zurück · Verfahren: Säen, Pflegen, Ernten, Tragende Konstruktion · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erde/Boden

**24 Zukunft / Singularität**

- Lebende Gebäude aus Bäumen – wachsende Bäume werden zum tragenden Gerüst · Verfahren: Säen, Pflegen, Ernten, Tragende Konstruktion · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Holz

### Alpha 1.13 – Ton, Keramik, eigener Ofen: Kupfer selbst schmelzen (135 neu)
Neue Grundlagen – Verfahren: Schmelzen, Gießen in eine Form, Ton/Lehm formen, Ton brennen, Luftzufuhr (Blasrohr, Blasebalg), Drehen (Drehbank, Töpferscheibe), Glas schmelzen und formen, Kalk brennen/Mörtel, Ziegel formen und brennen, Lösen/Extrahieren; Materialien: Keramik (gebrannter Ton), Ziegel, Mörtel/Beton, Glas.


**4 Mittelsteinzeit**

- Pfeilgift – Pflanzensaft an der Pfeilspitze wirkt auf Beute · Verfahren: Lösen/Extrahieren · Materialien: Blätter/Pflanzengewebe

**5 Jungsteinzeit / Steinzeit**

- Backofen aus Lehm – Kuppel speichert Wärme zum Backen · Verfahren: Ton/Lehm formen, Feuer unterhalten und nutzen · Materialien: Ton/Lehm, Stein
- Flechtwerkwand mit Lehm – Rutengeflecht mit Lehmbewurf · Verfahren: Flechten, Ton/Lehm formen · Materialien: Holz, Ton/Lehm
- Färben mit Pflanzen – Pflanzenfarbstoffe färben Fasern · Verfahren: Lösen/Extrahieren, Farbe und Pigment · Materialien: Pflanzenfaser, Blätter/Pflanzengewebe
- Grubenbrand – Gefäße in einer Grube mit Holz brennen · Verfahren: Ton brennen, Graben/Abbauen im Gelände · Materialien: Ton/Lehm, Holz
- Kalkbrennofen – Ofen brennt Kalkstein zu Branntkalk · Verfahren: Kalk brennen/Mörtel, Tragende Konstruktion · Materialien: Kalk/Kalkstein, Holz, Stein
- Kalkputz – gebrannter Kalk ergibt harten, hellen Putz · Verfahren: Kalk brennen/Mörtel · Materialien: Kalk/Kalkstein, Wasser
- Kochgefäß über dem Feuer – Gefäß direkt ins Feuer stellen · Verfahren: Garen/Kochen · Materialien: Keramik (gebrannter Ton), Wasser
- Lehmverputzte Vorratsgrube – Lehmschicht schützt vor Feuchtigkeit · Verfahren: Graben/Abbauen im Gelände, Ton/Lehm formen · Materialien: Ton/Lehm, Erde/Boden
- Lehmziegel – luftgetrocknete Ziegel in Formen · Verfahren: Ton/Lehm formen, Trocknen/Konservieren · Materialien: Ton/Lehm, Blätter/Pflanzengewebe, Wasser
- Salzsieden – Salzwasser in Tongefäßen eindampfen · Verfahren: Feuer unterhalten und nutzen, Garen/Kochen · Materialien: Salz, Wasser, Keramik (gebrannter Ton)
- Schwungmasse an der Spindel – Schwungmasse speichert die Drehbewegung · Verfahren: Drehen (Drehbank, Töpferscheibe) · Materialien: Holz, Ton/Lehm
- Terrazzoboden – Kalk mit Steinchen ergibt einen festen Boden · Verfahren: Kalk brennen/Mörtel, Verdichten · Materialien: Kalk/Kalkstein, Stein
- Tonfigur – geformte und gebrannte Figur · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Ton/Lehm
- Tongefäß – gebranntes Gefäß für Wasser, Vorräte und Kochen · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Ton/Lehm, Wasser, Holz
- Tonlampe – Schale mit Öl und Docht · Verfahren: Licht durch Flamme · Materialien: Keramik (gebrannter Ton), Pflanzenöl/Fett
- Töpferofen – getrennte Feuer- und Brennkammer, gleichmäßigere Hitze · Verfahren: Ton brennen, Tragende Konstruktion · Materialien: Ton/Lehm, Holz, Stein
- Vorratskrug – großer Krug hält Vorräte trocken · Verfahren: Lagern · Materialien: Keramik (gebrannter Ton)
- Wassergefäß tragen – Wasser im Krug vom Brunnen holen · Verfahren: Aufsammeln und Tragen · Materialien: Keramik (gebrannter Ton), Wasser
- Webgewichte – Gewichte spannen die Kettfäden gleichmäßig · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Ton/Lehm
- Wulsttechnik – Gefäß aus aufeinandergelegten Tonwülsten · Verfahren: Ton/Lehm formen · Materialien: Ton/Lehm
- Zisterne – abgedichtete Grube speichert Regenwasser · Verfahren: Graben/Abbauen im Gelände, Ton/Lehm formen · Materialien: Stein, Ton/Lehm, Wasser
- Öl pressen – Öl aus Oliven oder Samen pressen · Verfahren: Schlagen, Lösen/Extrahieren · Materialien: Nahrung (Früchte, Pflanzenteile), Stein

**6 Kupferzeit**

- Blasrohr – durch ein Rohr geblasene Luft heizt die Glut auf · Verfahren: Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Holz
- Grubenofen – Grube mit Holzkohle erreicht Schmelztemperatur · Verfahren: Ton/Lehm formen, Feuer unterhalten und nutzen, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Ton/Lehm, Holzkohle
- Keulenkopf aus Kupfer – gegossener Schlagkopf · Verfahren: Gießen in eine Form, Binden mit Fasern · Materialien: Kupfer, Holz
- Kupfer schmelzen – Kupfer im Tiegel verflüssigen · Verfahren: Schmelzen, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Kupfer, Keramik (gebrannter Ton), Holzkohle
- Kupfer-Flachbeil – gegossenes und nachgehämmertes Beil · Verfahren: Gießen in eine Form, Kalt verformen (Hämmern), Binden mit Fasern · Materialien: Kupfer, Holz
- Kupferaxt mit Schaftloch – Axt mit eingegossenem Schaftloch · Verfahren: Gießen in eine Form · Materialien: Kupfer, Holz
- Kupferdolch – Klinge aus Kupfer, Schneide durch Hämmern gehärtet · Verfahren: Gießen in eine Form, Kalt verformen (Hämmern), Schleifen/Polieren · Materialien: Kupfer
- Kupferguss – flüssiges Kupfer in eine Form gießen · Verfahren: Gießen in eine Form · Materialien: Kupfer, Stein
- Kupferhammer – schwerer Hammerkopf aus Kupfer · Verfahren: Gießen in eine Form, Binden mit Fasern · Materialien: Kupfer, Holz
- Kupfermeißel – Meißel für Holz und weichen Stein · Verfahren: Gießen in eine Form, Kalt verformen (Hämmern) · Materialien: Kupfer
- Kupferspiegel – polierte Kupferscheibe spiegelt · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Kupfer
- Langsame Töpferscheibe – drehbare Scheibe erleichtert das Formen · Verfahren: Drehen (Drehbank, Töpferscheibe), Ton/Lehm formen · Materialien: Holz, Stein, Ton/Lehm
- Lehmmörtel – Lehm verbindet Ziegel zu einer Wand · Verfahren: Ton/Lehm formen · Materialien: Ton/Lehm, Wasser
- Massenware Schalen – genormte Schalen in großen Mengen · Verfahren: Ton/Lehm formen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Ton/Lehm
- Schmelztiegel – hitzefestes Gefäß für flüssiges Metall · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Ton/Lehm
- Verlorene Form – Wachsmodell im Ton ausschmelzen, Hohlraum mit Metall füllen · Verfahren: Gießen in eine Form, Ton/Lehm formen · Materialien: Kupfer, Wachs, Ton/Lehm

**7 Bronzezeit**

- Blasebalg – Balg aus Leder pumpt Luft gleichmäßig ins Feuer · Verfahren: Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Haut/Leder, Holz
- Bogendrehbank – Bogen dreht das Werkstück hin und her · Verfahren: Drehen (Drehbank, Töpferscheibe), Elastische Energie speichern · Materialien: Holz, Schnur/Seil
- Dauerhafte Ölversorgung – Öl wird in Krügen gelagert und gehandelt · Verfahren: Lagern, Tausch, Handel, Besitz · Materialien: Pflanzenöl/Fett, Keramik (gebrannter Ton)
- Duftöl – Pflanzenduft in Öl gelöst · Verfahren: Lösen/Extrahieren · Materialien: Pflanzenöl/Fett, Blätter/Pflanzengewebe
- Fayence – Quarzkörper mit glasiger Oberfläche · Verfahren: Glas schmelzen und formen, Ton brennen · Materialien: Sand/Kies, Keramik (gebrannter Ton)
- Gebrannter Ziegel – gebrannte Ziegel widerstehen Wasser · Verfahren: Ziegel formen und brennen · Materialien: Ton/Lehm, Holz
- Glasperle – kleine Perlen aus geschmolzenem Glas · Verfahren: Glas schmelzen und formen · Materialien: Glas, Sand/Kies
- Kanalisation – abgedeckte Kanäle führen Abwasser ab · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Wasser
- Kerngeformtes Glasgefäß – Glas um einen Kern aus Lehm gewickelt · Verfahren: Glas schmelzen und formen · Materialien: Glas
- Rampe zum Steintransport – schiefe Ebene erleichtert das Heben · Verfahren: Aufschütten/Wall bauen · Materialien: Erde/Boden, Ziegel
- Rasterstadt – Straßen im rechten Winkel · Verfahren: Gemeinsames Bauen mit Plan, Siedlung, Vorräte, Arbeitsteilung · Materialien: Ziegel
- Schnelle Töpferscheibe – schnell drehende Scheibe zieht Gefäße hoch · Verfahren: Drehen (Drehbank, Töpferscheibe), Ton/Lehm formen · Materialien: Holz, Stein, Ton/Lehm
- Stadtbrunnen – gemauerter Brunnen versorgt eine Stadt · Verfahren: Graben/Abbauen im Gelände, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Wasser
- Tondüse – hitzefestes Rohr führt die Luft vom Blasebalg in die Glut · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Keramik (gebrannter Ton)
- Tonrohrleitung – ineinandergesteckte Tonrohre führen Wasser · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Keramik (gebrannter Ton), Wasser

**8 Eisenzeit**

- Baumkelter – langer Hebelbalken presst Trauben und Oliven · Verfahren: Hebel, Lösen/Extrahieren · Materialien: Holz, Stein, Nahrung (Früchte, Pflanzenteile)
- Doppelblasebalg – zwei Bälge im Wechsel geben ununterbrochenen Luftstrom · Verfahren: Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Haut/Leder, Holz
- Esse – offene Schmiedefeuerstelle mit Blasebalg · Verfahren: Feuer unterhalten und nutzen, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Stein, Ton/Lehm, Holzkohle
- Glasgefäß aus der Form – Glas in Formen gegossen · Verfahren: Glas schmelzen und formen, Gießen in eine Form · Materialien: Glas
- Glasierte Ziegel – farbig glasierte Ziegel für Tore und Wände · Verfahren: Glas schmelzen und formen, Ziegel formen und brennen · Materialien: Ziegel, Glas
- Grubenlampe – Öllampe für die Arbeit unter Tage · Verfahren: Licht durch Flamme · Materialien: Keramik (gebrannter Ton), Pflanzenöl/Fett
- Purpurfärberei – Farbstoff aus Meeresschnecken · Verfahren: Lösen/Extrahieren, Farbe und Pigment · Materialien: Textil/Stoff, Muschel/Schneckenhaus
- Ziegelgewölbe – gemauertes Tonnengewölbe überspannt Räume · Verfahren: Tragende Konstruktion · Materialien: Ziegel
- Ölmühle mit Mahlstein – rollender Stein zerdrückt Oliven · Verfahren: Schleifen/Polieren, Lösen/Extrahieren · Materialien: Stein, Nahrung (Früchte, Pflanzenteile)

**9 Klassische Antike**

- Amphitheater – ovale Arena mit Rängen · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Mörtel/Beton
- Arkadenaquädukt – Bögen tragen die Leitung über Täler · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Mörtel/Beton, Wasser
- Bodenmosaik – Bilder aus Steinchen im Fußboden · Verfahren: Schneiden/Schaben, Farbe und Pigment · Materialien: Stein, Mörtel/Beton
- Bogenbrücke – Steinbögen überspannen Flüsse · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Mörtel/Beton
- Drehbank mit Fußantrieb – Seil und Federstange drehen das Werkstück · Verfahren: Drehen (Drehbank, Töpferscheibe), Elastische Energie speichern · Materialien: Holz, Schnur/Seil
- Firmenlampen aus der Form – Öllampen in großen Serien aus Gipsformen · Verfahren: Ton/Lehm formen, Ton brennen, Licht durch Flamme · Materialien: Keramik (gebrannter Ton), Pflanzenöl/Fett
- Fußbodenheizung – heiße Luft strömt unter dem Boden und in Wandröhren · Verfahren: Feuer unterhalten und nutzen, Tragende Konstruktion · Materialien: Ziegel, Holz
- Gewächshaus – Glasabdeckung hält Pflanzen warm · Verfahren: Säen, Pflegen, Ernten · Materialien: Glas, Pflanze (wild; Kulturpflanze ab 1.11)
- Glasblasen – Glasblase an der Pfeife frei oder in Formen aufgeblasen · Verfahren: Glas schmelzen und formen · Materialien: Glas
- Glasmosaik – Bilder aus farbigen Glasstückchen · Verfahren: Glas schmelzen und formen, Farbe und Pigment · Materialien: Glas, Mörtel/Beton
- Kuppel aus Beton – große, freitragende Kuppel · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Stein
- Mietshaus mit Stockwerken – mehrgeschossige Wohnblöcke · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Holz
- Römerstraße – Unterbau aus Schichten, gewölbte Oberfläche, Gräben · Verfahren: Verdichten, Gemeinsames Bauen mit Plan · Materialien: Stein, Sand/Kies, Mörtel/Beton
- Tonnengewölbe aus Stein – aneinandergereihte Bögen überdecken lange Räume · Verfahren: Tragende Konstruktion · Materialien: Stein, Mörtel/Beton

**10 Spätantike**

- Doppelte Landmauer – zwei Mauerringe mit Graben und Türmen · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Ziegel
- Gläserne Hängelampe – Öl schwimmt auf Wasser im Glas, Docht brennt ruhig · Verfahren: Glas schmelzen und formen, Licht durch Flamme · Materialien: Glas, Pflanzenöl/Fett
- Kuppel auf Hängezwickeln – runde Kuppel über quadratischem Grundriss · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Mörtel/Beton
- Wandmosaik in Kuppeln – goldene und farbige Glassteine an Gewölben · Verfahren: Farbe und Pigment, Gemeinsames Bauen mit Plan · Materialien: Glas, Mörtel/Beton
- Wasserbad – gleichmäßige, begrenzte Erwärmung im Wasserbad · Verfahren: Garen/Kochen · Materialien: Keramik (gebrannter Ton), Wasser
- Zisternenhalle – unterirdische Säulenhalle speichert Wasser für die Stadt · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Ziegel, Wasser

**11 Frühmittelalter**

- Apotheke – eigener Laden für Heilmittel · Verfahren: Wirkstoffe nutzen, Tausch, Handel, Besitz · Materialien: Blätter/Pflanzengewebe, Keramik (gebrannter Ton)
- Glasur – glasige Schicht macht Keramik dicht und glatt · Verfahren: Glas schmelzen und formen, Ton brennen · Materialien: Keramik (gebrannter Ton), Glas
- Porzellan – sehr hoch gebrannte, dichte weiße Keramik · Verfahren: Ton/Lehm formen, Ton brennen · Materialien: Ton/Lehm, Keramik (gebrannter Ton)

**12 Hochmittelalter**

- Färberzunft – Waid und Krapp färben Tuch blau und rot · Verfahren: Farbe und Pigment, Lösen/Extrahieren · Materialien: Textil/Stoff
- Glasperlen-Rosenkranz – gezählte Perlen für Gebete · Verfahren: Glas schmelzen und formen · Materialien: Glas, Schnur/Seil
- Gotische Kathedrale – hohe Halle mit großen Fenstern und schlanken Pfeilern · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Glas
- Kalkmörtel in Großbauten – Mörtel in großen Mengen für Kathedralen · Verfahren: Kalk brennen/Mörtel · Materialien: Kalk/Kalkstein, Sand/Kies, Wasser
- Kamin mit Rauchabzug – Rauch zieht durch einen Schornstein ab, Räume bleiben rauchfrei · Verfahren: Feuer unterhalten und nutzen, Tragende Konstruktion · Materialien: Stein, Ziegel
- Steinbrücke mit vielen Bögen – lange Brücke über breite Flüsse · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stein, Mörtel/Beton
- Steinerner Bergfried – hoher Hauptturm als letzte Zuflucht · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Mörtel/Beton

**13 Spätmittelalter**

- Alaunsieden – Beizmittel für Färber aus Alaunschiefer · Verfahren: Garen/Kochen, Lösen/Extrahieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Wasser
- Backsteingotik – gotische Großbauten aus gebranntem Ziegel · Verfahren: Ziegel formen und brennen, Gemeinsames Bauen mit Plan · Materialien: Ziegel
- Drehbank mit Wippe und Pedal – Fußpedal und federnde Stange treiben das Werkstück · Verfahren: Drehen (Drehbank, Töpferscheibe), Elastische Energie speichern · Materialien: Holz, Schnur/Seil
- Glasmacherhütte im Wald – Glashütte nahe am Holz und Quarzsand · Verfahren: Glas schmelzen und formen, Holzkohle herstellen · Materialien: Glas, Holz, Sand/Kies
- Hallenkirche – Schiffe gleich hoch unter einem Dach · Verfahren: Gemeinsames Bauen mit Plan, Tragende Konstruktion · Materialien: Stein, Ziegel
- Kachelofen – Keramikkacheln speichern Wärme lange · Verfahren: Ton brennen, Feuer unterhalten und nutzen · Materialien: Keramik (gebrannter Ton), Ziegel
- Rauchfang aus Ziegeln – gemauerter Schornstein über Dachhöhe · Verfahren: Ziegel formen und brennen, Tragende Konstruktion · Materialien: Ziegel
- Wollfärben mit Beize – Metallsalze machen Farben waschecht · Verfahren: Farbe und Pigment, Lösen/Extrahieren · Materialien: Wolle/Fell, Erz (Kupfer-, Zinn-, Eisenerz)
- Ziegeldach – Dachziegel statt Stroh gegen Brand · Verfahren: Ton brennen, Tragende Konstruktion · Materialien: Keramik (gebrannter Ton)
- Zuckerraffinade – Zucker in Kegelformen gereinigt · Verfahren: Garen/Kochen, Trocknen/Konservieren · Materialien: Nahrung (Früchte, Pflanzenteile), Keramik (gebrannter Ton)

**14 Renaissance**

- Bewetterung mit Blasebalg – Frischluft wird in die Grube geblasen · Verfahren: Luftzufuhr (Blasrohr, Blasebalg), Grube/Tunnel mit Abstützung · Materialien: Haut/Leder, Holz, Luft/Sauerstoff
- Hohlglas mit Kristallklarheit – besonders klares, farbloses Glas · Verfahren: Glas schmelzen und formen · Materialien: Glas
- Kerzengießerei – Kerzen in Formen gegossen · Verfahren: Gießen in eine Form, Licht durch Flamme · Materialien: Wachs, Pflanzenöl/Fett
- Kuppel ohne Lehrgerüst – doppelschalige Kuppel mit Fischgrätverband trägt sich im Bau selbst · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Mörtel/Beton
- Majolika – zinnglasierte, bemalte Keramik · Verfahren: Ton brennen, Farbe und Pigment · Materialien: Keramik (gebrannter Ton)
- Probierofen – kleiner Ofen für Erzproben · Verfahren: Schmelzen · Materialien: Ton/Lehm, Holzkohle
- Steinzeug – sehr hoch gebrannte, wasserdichte Keramik · Verfahren: Ton brennen · Materialien: Ton/Lehm
- Zitruskübel und Orangerie – Pflanzen überwintern in Glashäusern · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Glas, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)

**15 Zeitalter der Entdeckungen**

- Cochenille-Rot – roter Farbstoff aus Schildläusen · Verfahren: Lösen/Extrahieren, Farbe und Pigment · Materialien: Tier (wild; Nutztier ab 1.11), Textil/Stoff
- Gewächshaus mit Ofenheizung – beheiztes Glashaus für exotische Pflanzen · Verfahren: Feuer unterhalten und nutzen, Säen, Pflegen, Ernten · Materialien: Glas, Ziegel, Pflanze (wild; Kulturpflanze ab 1.11)
- Grachtenhaus – schmales, hohes Haus mit Lastenbalken · Verfahren: Tragende Konstruktion · Materialien: Ziegel, Holz
- Kuppel mit Rippen und Laterne – Riesige Doppelkuppel · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Ziegel, Stein
- Ziegelei in Serie – große Ziegeleien für Städte · Verfahren: Ziegel formen und brennen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Ton/Lehm, Holz

**16 Aufklärung**

- Frühbeetkasten – Glasdeckel und Mist wärmen Jungpflanzen · Verfahren: Säen, Pflegen, Ernten · Materialien: Glas, Holz, Pflanze (wild; Kulturpflanze ab 1.11)
- Kobaltblau – Kobalt färbt Glas und Glasur tiefblau · Verfahren: Glas schmelzen und formen, Farbe und Pigment · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Glas
- Leuchtturm auf offener Klippe – verzahnte Steine trotzen der Brandung · Verfahren: Gemeinsames Bauen mit Plan, Licht durch Flamme · Materialien: Stein, Mörtel/Beton
- Porzellan in Europa – erstes europäisches Hartporzellan · Verfahren: Ton brennen · Materialien: Ton/Lehm, Keramik (gebrannter Ton)
- Steingut – helles, dichtes Geschirr in Serie · Verfahren: Ton brennen · Materialien: Ton/Lehm, Keramik (gebrannter Ton)
- Wasserfester Kalkmörtel – Kalk mit Tonanteil härtet unter Wasser · Verfahren: Kalk brennen/Mörtel · Materialien: Kalk/Kalkstein, Ton/Lehm
- Zucker in Rüben entdecken – Rübenzucker ist derselbe Zucker wie Rohrzucker · Verfahren: Lösen/Extrahieren, Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Öllampe mit Glaszylinder – Zylinder lässt die Flamme ruhiger und heller brennen · Verfahren: Licht durch Flamme · Materialien: Glas, Pflanzenöl/Fett

**17 Industrielle Revolution**

- Bleistift aus Graphit und Ton – gebrannte Mischung macht Härtegrade möglich · Verfahren: Ton brennen · Materialien: Holz, Ton/Lehm, Erz (Kupfer-, Zinn-, Eisenerz)
- Drainage mit Tonrohren – Rohre im Boden entwässern nasse Felder · Verfahren: Graben/Abbauen im Gelände, Ton brennen · Materialien: Keramik (gebrannter Ton), Wasser
- Konservierung durch Erhitzen – luftdicht verschlossene, erhitzte Nahrung bleibt lange haltbar · Verfahren: Garen/Kochen · Materialien: Nahrung (Früchte, Pflanzenteile), Glas

**18 Viktorianisches Zeitalter**

- Forschungslabor in der Industrie – Firmen forschen planmäßig · Verfahren: Beobachten und Ausprobieren, Siedlung, Vorräte, Arbeitsteilung · Materialien: Glas

**19 Moderne / Erster Weltkrieg**

- Chromosomentheorie der Vererbung – Erbanlagen liegen auf den Chromosomen · Verfahren: Beobachten und Ausprobieren · Materialien: Glas
- Insulin als Arznei – Hormon gegen Zuckerkrankheit · Verfahren: Lösen/Extrahieren, Wirkstoffe nutzen · Materialien: Tier (wild; Nutztier ab 1.11)
- Wärmedämmung mit Mineralwolle – Fasern dämmen Wärme und Schall · Verfahren: Tragende Konstruktion · Materialien: Stein, Glas

**21 Informationszeitalter**

- Erzlaugung mit Bakterien – Bakterien lösen Metalle aus armen Erzen · Verfahren: Lösen/Extrahieren · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Mikroorganismen (Hefe, Bakterien)
- Passivhaus – sehr gute Dämmung und Lüftung mit Wärmerückgewinnung · Verfahren: Tragende Konstruktion · Materialien: Holz, Glas

**23 Biotechnologie-Ära**

- Fleischersatz aus Pflanzeneiweiß – Pflanzeneiweiß wird zu fleischähnlicher Nahrung · Verfahren: Lösen/Extrahieren, Garen/Kochen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**24 Zukunft / Singularität**

- Kuppelgärten auf dem Mars – Gewächshäuser unter Druckkuppeln · Verfahren: Säen, Pflegen, Ernten, Gemeinsames Bauen mit Plan · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Glas

### Alpha 1.14 – Gemeinschaften, Regeln, Religion, Konflikte (Prompt 10) (152 neu)
Neue Grundlagen – Verfahren: Regeln, Führung, Recht, Deutung, Ritual, Religion, Konflikt und Verteidigung, Wunden versorgen, Hygiene, Chirurgie; Materialien: —.


**1 Tierwelt**

- Drohgebärde – sich groß machen, um einen Angreifer abzuschrecken · Verfahren: Mitteilung/Signal, Konflikt und Verteidigung · Materialien: —
- Gegenseitige Pflege – Blätter und Rinde des anderen von Schmutz und Schädlingen befreien · Verfahren: Hygiene · Materialien: Blätter/Pflanzengewebe
- Gemeinsame Abwehr – die Gruppe stellt sich gemeinsam einem Angreifer · Verfahren: Konflikt und Verteidigung · Materialien: —
- Geschädigte Blätter abwerfen – beschädigte Teile abstoßen, damit sie nicht weiter schaden · Verfahren: Wunden versorgen · Materialien: Blätter/Pflanzengewebe
- Rangordnung – feste Reihenfolge beim Zugang zu Nahrung und Ruheplätzen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Steinwurf zur Abwehr – Steine nach Angreifern werfen · Verfahren: Werfen/Schießen, Konflikt und Verteidigung · Materialien: Stein
- Stock als Schlagwaffe – Ast zur Abwehr schwingen · Verfahren: Fundstück unverändert nutzen, Schlagen, Konflikt und Verteidigung · Materialien: Holz
- Wunde mit Harz verschließen – austretendes Harz verklebt eine Wunde und hält Schmutz fern · Verfahren: Wunden versorgen · Materialien: Harz/Pech

**2 Frühe Steinzeit**

- Fremde Gruppen meiden – fremde Gruppen beobachten und Abstand halten · Verfahren: Beobachten und Ausprobieren, Konflikt und Verteidigung · Materialien: —
- Spitzer Stock zur Abwehr – angespitzter Stock hält Angreifer auf Abstand · Verfahren: Fundstück unverändert nutzen, Konflikt und Verteidigung · Materialien: Holz
- Wunden auswaschen – Wunden mit Wasser von Schmutz befreien · Verfahren: Wunden versorgen · Materialien: Wasser

**3 Altsteinzeit**

- Bestattung – Verstorbene werden bestattet · Verfahren: Graben/Abbauen im Gelände, Deutung, Ritual, Religion · Materialien: Erde/Boden
- Fremde aufnehmen – neue Mitglieder werden in die Gruppe aufgenommen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Gruppengrenzen – Gebiete werden einer Gruppe zugeordnet · Verfahren: Regeln, Führung, Recht, Konflikt und Verteidigung · Materialien: —
- Lagerwechsel planen – Zeitpunkt und Ziel des Lagerwechsels gemeinsam festlegen · Verfahren: Beobachten und Ausprobieren, Regeln, Führung, Recht · Materialien: —
- Leitung durch Erfahrene – erfahrene Mitglieder entscheiden über Lagerwechsel · Verfahren: Regeln, Führung, Recht · Materialien: —
- Pflege von Kranken – Kranke über lange Zeit versorgen · Verfahren: Übergeben/Teilen, Wunden versorgen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Rituale am Feuer – gemeinsame Handlungen festigen die Gruppe · Verfahren: Deutung, Ritual, Religion · Materialien: Holz
- Treibjagd – Gruppe treibt Wild in eine Engstelle · Verfahren: Konflikt und Verteidigung, Mitteilung/Signal · Materialien: Holz
- Zahnstocher – dünnes Holz entfernt Reste zwischen Zähnen · Verfahren: Fundstück unverändert nutzen, Hygiene · Materialien: Holz

**4 Mittelsteinzeit**

- Grabbeigaben – Werkzeuge und Schmuck werden mitgegeben · Verfahren: Deutung, Ritual, Religion · Materialien: Stein, Muschel/Schneckenhaus
- Gräberfeld – Bestattungen an einem gemeinsamen Ort · Verfahren: Graben/Abbauen im Gelände, Deutung, Ritual, Religion · Materialien: Erde/Boden
- Hinterhalt – Gruppe lauert an Wechseln und Furten · Verfahren: Konflikt und Verteidigung · Materialien: —
- Kopfschmuck aus Geweih – getragener Geweihschmuck bei Ritualen · Verfahren: Schneiden/Schaben, Deutung, Ritual, Religion · Materialien: Geweih/Horn
- Regeln für Fischgründe – Gruppen teilen Fangplätze nach festen Regeln · Verfahren: Regeln, Führung, Recht · Materialien: —
- Schienen von Brüchen – Holzschienen halten gebrochene Glieder ruhig · Verfahren: Binden mit Fasern, Wunden versorgen · Materialien: Holz, Schnur/Seil
- Wundverband aus Moos – Moos saugt Blut auf und hält die Wunde sauber · Verfahren: Wunden versorgen · Materialien: Blätter/Pflanzengewebe
- Zahnpflege mit Zweigen – gekaute Zweige reinigen die Zähne · Verfahren: Hygiene · Materialien: Holz

**5 Jungsteinzeit / Steinzeit**

- Ahnenverehrung – Verstorbene werden als Ahnen geehrt · Verfahren: Deutung, Ritual, Religion · Materialien: —
- Dorfrat – Entscheidungen werden gemeinsam getroffen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Feldbesitz – Felder gehören Familien oder Gruppen · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Erde/Boden
- Grabhügel – aufgeschütteter Hügel über einem Grab · Verfahren: Aufschütten/Wall bauen, Deutung, Ritual, Religion · Materialien: Erde/Boden, Stein
- Jahresfest – gemeinsame Feste zu Saat und Ernte · Verfahren: Deutung, Ritual, Religion, Siedlung, Vorräte, Arbeitsteilung · Materialien: Nahrung (Früchte, Pflanzenteile)
- Streitschlichtung – feste Wege, Streit beizulegen · Verfahren: Regeln, Führung, Recht, Konflikt und Verteidigung · Materialien: —
- Trepanation – Öffnen des Schädels mit Steinklingen · Verfahren: Chirurgie · Materialien: Feuerstein (Silex)
- Zahnbohrung – Bogenbohrer entfernt kranke Zahnsubstanz · Verfahren: Bohren, Chirurgie · Materialien: Feuerstein (Silex)

**6 Kupferzeit**

- Häuptlingstum – eine Person führt mehrere Dörfer · Verfahren: Regeln, Führung, Recht · Materialien: —
- Tempelwirtschaft – Tempel sammeln und verteilen Vorräte · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Regeln, Führung, Recht · Materialien: Nahrung (Früchte, Pflanzenteile)

**7 Bronzezeit**

- Botenwesen – Läufer und Reiter tragen Nachrichten · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht · Materialien: —
- Gericht – Streitfälle werden nach Regeln entschieden · Verfahren: Regeln, Führung, Recht · Materialien: —
- Geschlossene Schlachtreihe – eng geordnete Reihe mit Schilden und Speeren · Verfahren: Konflikt und Verteidigung, Regeln, Führung, Recht · Materialien: —
- Honig als Wundmittel – Honig hält Wunden sauber · Verfahren: Wunden versorgen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Mumifizierung – Körper wird mit Salz getrocknet und eingewickelt · Verfahren: Trocknen/Konservieren, Deutung, Ritual, Religion · Materialien: Salz, Textil/Stoff
- Rammbock – schwerer Balken gegen Tore · Verfahren: Hebel, Konflikt und Verteidigung · Materialien: Holz
- Spültoilette – Wasser spült Abfälle in einen Kanal · Verfahren: Hygiene · Materialien: Keramik (gebrannter Ton), Wasser
- Staat – Herrschaft über viele Städte mit Verwaltung · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Steuer – Abgaben an den Staat · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: Nahrung (Früchte, Pflanzenteile)

**8 Eisenzeit**

- Bürgerstadt – Stadt mit Bürgerversammlung und Ämtern · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Heilschlaf im Heiligtum – Kranke ruhen im Heiligtum und werden betreut · Verfahren: Deutung, Ritual, Religion, Wunden versorgen · Materialien: —
- Königsstraße mit Stationen – lange Straße mit Rasthäusern und Pferdewechsel · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Regeln, Führung, Recht · Materialien: Stein, Tier (wild; Nutztier ab 1.11)
- Nasenplastik – Haut wird aus der Wange verschoben, um die Nase zu formen · Verfahren: Chirurgie · Materialien: Blätter/Pflanzengewebe
- Reichspost – Reiterstafetten bringen Nachrichten in wenigen Tagen ans Ziel · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht · Materialien: Tier (wild; Nutztier ab 1.11)
- Reiterei – Kämpfer zu Pferd · Verfahren: Tiere zähmen, füttern, Lasten tragen lassen, Konflikt und Verteidigung · Materialien: Tier (wild; Nutztier ab 1.11)
- Sportwettkampf – regelmäßige Wettkämpfe mit festen Regeln · Verfahren: Regeln, Führung, Recht · Materialien: —
- Volksversammlung – Bürger stimmen über Gesetze ab · Verfahren: Regeln, Führung, Recht · Materialien: —
- Weltreich mit Provinzen – Statthalter verwalten Provinzen · Verfahren: Regeln, Führung, Recht · Materialien: —

**9 Klassische Antike**

- Abbinden von Blutgefäßen – Gefäße werden abgebunden, um Blutungen zu stillen · Verfahren: Chirurgie · Materialien: Schnur/Seil
- Anatomie durch Sektion – innerer Aufbau des Körpers wird untersucht · Verfahren: Chirurgie, Beobachten und Ausprobieren · Materialien: —
- Bürgerrecht – Rechte und Pflichten der Bürger · Verfahren: Regeln, Führung, Recht · Materialien: —
- Feuerwehr – organisierte Brandwache in der Stadt · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: Wasser, Haut/Leder
- Getreideversorgung der Stadt – Staat kauft und verteilt Getreide · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Nahrung (Früchte, Pflanzenteile)
- Handwerkervereinigung – Handwerker gleicher Arbeit schließen sich zusammen · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Legionslager – genormtes befestigtes Lager in festem Raster · Verfahren: Aufschütten/Wall bauen, Regeln, Führung, Recht · Materialien: Holz, Erde/Boden
- Militärlazarett – festes Krankenhaus im Lager · Verfahren: Wunden versorgen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz
- Republik – gewählte Ämter auf Zeit mit Senat · Verfahren: Regeln, Führung, Recht · Materialien: —
- Schildkrötenformation – Schilde bilden ein geschlossenes Dach · Verfahren: Konflikt und Verteidigung, Regeln, Führung, Recht · Materialien: Holz, Haut/Leder
- Staatspost – Kuriere mit Pferdewechsel · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht · Materialien: Tier (wild; Nutztier ab 1.11)
- Thermenbad – öffentliches Bad mit kalten, warmen und heißen Räumen · Verfahren: Hygiene, Feuer unterhalten und nutzen · Materialien: Ziegel, Wasser, Holz
- Ärztlicher Eid – Verpflichtung der Ärzte zu Sorgfalt und Schweigen · Verfahren: Regeln, Führung, Recht · Materialien: —

**10 Spätantike**

- Höhlenkloster – in den Fels gehauene Klosteranlage · Verfahren: Grube/Tunnel mit Abstützung, Deutung, Ritual, Religion · Materialien: Stein
- Kloster – Gemeinschaft mit Regel, Werkstätten, Garten und Bibliothek · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Deutung, Ritual, Religion · Materialien: Stein, Holz
- Krankenhaus für alle – Haus zur Pflege Kranker und Armer · Verfahren: Wunden versorgen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Pestbekämpfung durch Absonderung – Kranke werden getrennt untergebracht · Verfahren: Hygiene, Regeln, Führung, Recht · Materialien: —

**11 Frühmittelalter**

- Badehaus mit Dampfraum – Dampfbad nach antiker Art · Verfahren: Hygiene, Feuer unterhalten und nutzen · Materialien: Stein, Wasser
- Gottesfrieden – Schutz von Wehrlosen und Kampfverbot an bestimmten Tagen · Verfahren: Regeln, Führung, Recht, Deutung, Ritual, Religion · Materialien: —
- Grundherrschaft – Bauern bewirtschaften Land eines Herrn gegen Abgaben · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: Erde/Boden, Nahrung (Früchte, Pflanzenteile)
- Lehenswesen – Land gegen Treue und Kriegsdienst · Verfahren: Regeln, Führung, Recht · Materialien: Erde/Boden
- Marktrecht – Recht, einen Markt abzuhalten, mit Marktfrieden · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: —
- Thing – Versammlung freier Männer spricht Recht · Verfahren: Regeln, Führung, Recht · Materialien: —

**12 Hochmittelalter**

- Badestube – öffentliche Bäder in Städten · Verfahren: Hygiene, Feuer unterhalten und nutzen · Materialien: Holz, Wasser
- Krankenpflegeorden – Gemeinschaften widmen sich der Pflege · Verfahren: Wunden versorgen, Regeln, Führung, Recht · Materialien: —
- Leprosorium – abgesondertes Haus für Aussätzige · Verfahren: Hygiene, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Mühlenrecht – Mühlen gehören dem Grundherrn, Bauern müssen dort mahlen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Ritterorden – Gemeinschaft mit eigenen Burgen und Regeln · Verfahren: Regeln, Führung, Recht, Konflikt und Verteidigung · Materialien: —
- Ständeversammlung – Vertreter verschiedener Stände beraten den Herrscher · Verfahren: Regeln, Führung, Recht · Materialien: —
- Zunft – Handwerker regeln Ausbildung, Preise und Qualität · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: —

**13 Spätmittelalter**

- Badeordnung – Regeln für öffentliche Badestuben · Verfahren: Hygiene, Regeln, Führung, Recht · Materialien: —
- Brandschutzordnung – Feuerleitern, Wasserfässer und Bauvorschriften · Verfahren: Regeln, Führung, Recht · Materialien: —
- Hebammenordnung – geregelte Ausbildung und Pflichten der Hebammen · Verfahren: Regeln, Führung, Recht, Wunden versorgen · Materialien: —
- Lehrlingswesen – Lehrling, Geselle, Meister mit Prüfung · Verfahren: Vorführen, Zusehen, Üben, Regeln, Führung, Recht · Materialien: —
- Meisterstück – Prüfungsarbeit zum Nachweis des Könnens · Verfahren: Vorführen, Zusehen, Üben, Regeln, Führung, Recht · Materialien: —
- Parlament mit zwei Kammern – getrennte Versammlungen für Adel und Städte · Verfahren: Regeln, Führung, Recht · Materialien: —
- Pesthaus – eigenes Haus für Seuchenkranke · Verfahren: Hygiene, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Quarantäne – Schiffe und Reisende werden 40 Tage abgesondert · Verfahren: Hygiene, Regeln, Führung, Recht · Materialien: —
- Spital in der Stadt – Bürgerspital für Kranke und Alte · Verfahren: Wunden versorgen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein
- Stadtarzt – von der Stadt bezahlter Arzt · Verfahren: Wunden versorgen, Regeln, Führung, Recht · Materialien: —
- Stadtrat – gewählter Rat regiert die Stadt · Verfahren: Regeln, Führung, Recht · Materialien: —
- Trennung von Arzt und Apotheker – Ärzte verschreiben, Apotheker stellen her · Verfahren: Regeln, Führung, Recht, Wirkstoffe nutzen · Materialien: —
- Viehtrieb mit Grenzstationen – Zölle und Rastplätze auf Viehwegen · Verfahren: Regeln, Führung, Recht, Tausch, Handel, Besitz · Materialien: Tier (wild; Nutztier ab 1.11)
- Zollstation – Abgabe an Brücken, Pässen und Flüssen · Verfahren: Regeln, Führung, Recht, Tausch, Handel, Besitz · Materialien: —

**14 Renaissance**

- Bauordnung mit Brandmauern – Brandmauern zwischen Häusern · Verfahren: Regeln, Führung, Recht, Gemeinsames Bauen mit Plan · Materialien: Ziegel
- Leihhaus – Kredite gegen Pfand zu geringem Zins · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: —
- Straßenbeleuchtung mit Laternen – Laternen an Häusern auf Anordnung · Verfahren: Licht durch Flamme, Regeln, Führung, Recht · Materialien: Glas, Pflanzenöl/Fett
- Ständige Gesandtschaft – dauerhafte Vertretungen bei fremden Herrschern · Verfahren: Regeln, Führung, Recht · Materialien: —

**15 Zeitalter der Entdeckungen**

- Allgemeine Schulpflicht – alle Kinder müssen eine Schule besuchen · Verfahren: Vorführen, Zusehen, Üben, Regeln, Führung, Recht · Materialien: —
- Anatomisches Theater – Rundbau für öffentliche Sektionen · Verfahren: Vorführen, Zusehen, Üben, Chirurgie · Materialien: Holz
- Armenordnung – geregelte Unterstützung Bedürftiger · Verfahren: Regeln, Führung, Recht · Materialien: —
- Forstordnung – Holzeinschlag wird begrenzt, Wald wird nachgepflanzt · Verfahren: Regeln, Führung, Recht · Materialien: Holz, Pflanze (wild; Kulturpflanze ab 1.11)
- Gefäßunterbindung statt Ausbrennen – Blutungen werden abgebunden statt mit Eisen verbrannt · Verfahren: Chirurgie · Materialien: Schnur/Seil
- Stehendes Heer – dauerhaft bezahlte Truppen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Uniform – einheitliche Kleidung erkennt Zugehörige · Verfahren: Nähen, Regeln, Führung, Recht · Materialien: Textil/Stoff
- Waisenhaus – Einrichtung für elternlose Kinder · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Regeln, Führung, Recht · Materialien: Stein

**16 Aufklärung**

- Gehörlosenschule – Unterricht mit Gebärden · Verfahren: Vorführen, Zusehen, Üben, Mitteilung/Signal, Regeln, Führung, Recht · Materialien: —
- Kartoffel als Volksnahrung – Kartoffelanbau wird staatlich gefördert · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Massivbaupflicht nach dem Stadtbrand – nach Großbränden nur noch Stein und Ziegel · Verfahren: Regeln, Führung, Recht · Materialien: Ziegel, Stein
- Nachhaltige Forstwirtschaft – nur so viel Holz schlagen wie nachwächst · Verfahren: Regeln, Führung, Recht, Säen, Pflegen, Ernten · Materialien: Holz, Pflanze (wild; Kulturpflanze ab 1.11)
- Öffentliches Museum – Sammlung für die Öffentlichkeit · Verfahren: Tragende Konstruktion, Lagern, Regeln, Führung, Recht, Vorführen, Zusehen, Üben · Materialien: Stein

**17 Industrielle Revolution**

- Arbeitsschutzgesetz für Kinder – Arbeitszeit von Kindern in Fabriken begrenzt · Verfahren: Regeln, Führung, Recht · Materialien: —
- Bluttransfusion – Blut eines Spenders wird übertragen · Verfahren: Chirurgie · Materialien: Glas
- Gewerkschaft – Arbeiter verhandeln gemeinsam · Verfahren: Regeln, Führung, Recht, Siedlung, Vorräte, Arbeitsteilung · Materialien: —
- Kanalisation mit Spülung – gemauerte Kanäle mit Wasserspülung · Verfahren: Gemeinsames Bauen mit Plan, Hygiene · Materialien: Ziegel, Wasser
- Kindergarten – Spiel und Lernen für kleine Kinder · Verfahren: Fortpflanzung/Nachwuchs, Vorführen, Zusehen, Üben, Regeln, Führung, Recht · Materialien: —
- Menschliche Behandlung psychisch Kranker – Ketten werden abgeschafft, Pflege statt Verwahrung · Verfahren: Wunden versorgen, Regeln, Führung, Recht · Materialien: —
- Moderne Polizei – uniformierte, bezahlte Polizei · Verfahren: Regeln, Führung, Recht · Materialien: —

**18 Viktorianisches Zeitalter**

- Abwassersystem mit Sammlern – große Sammelkanäle leiten Abwasser aus der Stadt · Verfahren: Gemeinsames Bauen mit Plan, Hygiene · Materialien: Ziegel, Wasser
- Allgemeine Wahl – alle Männer, später alle Bürger wählen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Genossenschaft – Mitglieder wirtschaften gemeinsam und teilen Gewinne · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: —
- Keimtheorie der Krankheiten – Mikroorganismen verursachen Krankheiten · Verfahren: Beobachten und Ausprobieren, Hygiene · Materialien: Mikroorganismen (Hefe, Bakterien)
- Krankenpflege als Beruf – ausgebildete Pflegekräfte mit Schule · Verfahren: Wunden versorgen, Vorführen, Zusehen, Üben · Materialien: —
- Langsamsandfilter – Trinkwasser sickert durch Sandschichten · Verfahren: Hygiene · Materialien: Sand/Kies, Wasser
- Olympische Spiele der Neuzeit – internationale Wettkämpfe · Verfahren: Regeln, Führung, Recht · Materialien: —
- Pasteurisieren – kurzes Erhitzen tötet Keime in Wein und Milch · Verfahren: Garen/Kochen, Hygiene · Materialien: Nahrung (Früchte, Pflanzenteile)
- Rotes Kreuz – neutrale Hilfe für Verwundete aller Seiten · Verfahren: Regeln, Führung, Recht, Wunden versorgen · Materialien: —
- Weltpostverein – einheitliche Regeln für die Post zwischen Staaten · Verfahren: Regeln, Führung, Recht · Materialien: —

**19 Moderne / Erster Weltkrieg**

- Achtstundentag – gesetzlich begrenzte Arbeitszeit · Verfahren: Regeln, Führung, Recht · Materialien: —
- Feuerschutzwand aus Beton – nicht brennbare Trennwände · Verfahren: Tragende Konstruktion, Regeln, Führung, Recht · Materialien: Mörtel/Beton
- Frauenwahlrecht – Frauen wählen und werden gewählt · Verfahren: Regeln, Führung, Recht · Materialien: —
- Kläranlage mit Belebtschlamm – Bakterien reinigen Abwasser mit Luft · Verfahren: Kompostieren/Zersetzen, Hygiene · Materialien: Wasser, Mikroorganismen (Hefe, Bakterien)

**20 Atomzeitalter**

- Weltgesundheitsorganisation – gemeinsame Gesundheitspolitik der Staaten · Verfahren: Regeln, Führung, Recht, Wunden versorgen · Materialien: —

**21 Informationszeitalter**

- Biodiversitätskonvention – Schutz der Artenvielfalt als Ziel der Staaten · Verfahren: Regeln, Führung, Recht · Materialien: —
- Wiederaufforstung im großen Stil – großflächige Pflanzung von Wäldern · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Ökologischer Landbau mit Richtlinien – Landbau ohne synthetische Dünger und Mittel nach festen Regeln · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erde/Boden

**22 Digitalzeitalter**

- Nachhaltigkeitszertifikat für Holz – Siegel für Holz aus nachhaltig bewirtschafteten Wäldern · Verfahren: Regeln, Führung, Recht · Materialien: Holz

**23 Biotechnologie-Ära**

- Brandschutz durch Landschaftsmosaik – Brandschneisen und gemischte Bestände bremsen Feuer · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Kreislaufwirtschaft – Produkte werden für Wiederverwendung entworfen · Verfahren: Regeln, Führung, Recht · Materialien: —
- Recht auf Reparatur – Hersteller müssen Ersatzteile und Anleitungen liefern · Verfahren: Regeln, Führung, Recht · Materialien: —
- Stadtbäume als Klimaanlage – Bäume kühlen Straßen durch Verdunstung · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**24 Zukunft / Singularität**

- Grundeinkommen – jeder erhält ein Einkommen ohne Bedingung · Verfahren: Regeln, Führung, Recht · Materialien: —
- Nährstoffkreislauf in Städten schließen – Abwasser und Abfall werden vollständig zu Dünger · Verfahren: Kompostieren/Zersetzen, Regeln, Führung, Recht · Materialien: Wasser, Mikroorganismen (Hefe, Bakterien)
- Rechte der Natur weltweit – Flüsse, Wälder und Arten haben eigene Rechte · Verfahren: Regeln, Führung, Recht · Materialien: —
- Weltweite Kreislaufwirtschaft – fast keine Rohstoffe gehen mehr verloren · Verfahren: Regeln, Führung, Recht, Tausch, Handel, Besitz · Materialien: —
- Wälder als gezielter Kohlenstoffspeicher – Wälder werden nach Kohlenstoffbindung geplant · Verfahren: Säen, Pflegen, Ernten, Regeln, Führung, Recht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

### Alpha 1.15 – Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau (83 neu)
Neue Grundlagen – Verfahren: Verhütten, Legieren, Löten/Schweißen; Materialien: Zinn, Bronze, Blei, Gold, Silber, Messing.


**6 Kupferzeit**

- Arsenkupfer – arsenhaltiges Kupfer ist härter als reines · Verfahren: Legieren · Materialien: Kupfer, Erz (Kupfer-, Zinn-, Eisenerz)
- Bleigewinnung – leicht schmelzbares Blei aus Bleiglanz · Verfahren: Verhütten · Materialien: Blei, Erz (Kupfer-, Zinn-, Eisenerz)
- Goldschmuck – Gold aus Flusssand gehämmert und verziert · Verfahren: Kalt verformen (Hämmern) · Materialien: Gold
- Goldwaschen – Goldflitter mit Wasser aus Sand trennen · Verfahren: Aufsammeln und Tragen · Materialien: Gold, Sand/Kies, Wasser
- Kupferverhüttung – Kupfer aus Erz in reduzierendem Feuer gewinnen · Verfahren: Verhütten, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle
- Prunkgrab – Gräber mit Gold und Kupfer zeigen Rang · Verfahren: Deutung, Ritual, Religion · Materialien: Gold, Kupfer
- Schlacke abtrennen – glasige Schlacke wird vom Metall getrennt · Verfahren: Verhütten, Zerschlagen/Bruch · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Silbergewinnung – Silber aus Blei durch Abtreiben trennen · Verfahren: Verhütten, Oxidation · Materialien: Silber, Blei

**7 Bronzezeit**

- Absatzbeil – Beil mit Absatz gegen das Spalten des Schafts · Verfahren: Gießen in eine Form, Binden mit Fasern · Materialien: Bronze, Holz
- Barren – genormte Metallbarren für Handel und Lager · Verfahren: Gießen in eine Form · Materialien: Kupfer, Bronze
- Berufsheer – dauerhaft unterhaltene Krieger · Verfahren: Regeln, Führung, Recht, Konflikt und Verteidigung · Materialien: Bronze
- Bronzeblech treiben – Bronze zu Gefäßen und Helmen treiben · Verfahren: Kalt verformen (Hämmern) · Materialien: Bronze
- Bronzeguss – flüssige Bronze in Formen gießen · Verfahren: Schmelzen, Gießen in eine Form · Materialien: Bronze, Keramik (gebrannter Ton)
- Bronzehelm – getriebener Kopfschutz · Verfahren: Kalt verformen (Hämmern) · Materialien: Bronze
- Bronzemeißel – harter Meißel für Holz und Stein · Verfahren: Gießen in eine Form, Kalt verformen (Hämmern) · Materialien: Bronze
- Bronzemesser – Messer mit Griffzunge · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Bronze
- Bronzepanzer – Körperschutz aus Bronzeplatten · Verfahren: Kalt verformen (Hämmern), Nähen · Materialien: Bronze, Haut/Leder
- Bronzepickel – gegossene Spitzhacke mit Lappen für die Schäftung löst Erz und Salz im Bergwerk · Verfahren: Gießen in eine Form, Binden mit Fasern, Graben/Abbauen im Gelände · Materialien: Bronze, Holz
- Bronzeschwert – lange Klinge für Hieb und Stich · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Bronze
- Bronzesichel – gegossene Sichel mit scharfer Schneide · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Bronze, Holz
- Bronzespiegel – polierte Bronzescheibe · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Bronze
- Bronzesäge – gezahnte Säge aus Bronze · Verfahren: Gießen in eine Form, Kalt verformen (Hämmern) · Materialien: Bronze
- Elektrum – natürliche Gold-Silber-Legierung · Verfahren: Legieren · Materialien: Gold, Silber
- Fibel – Sicherheitsnadel mit Federspirale · Verfahren: Kalt verformen (Hämmern), Elastische Energie speichern · Materialien: Bronze
- Gewandnadel – Nadel mit Kopf hält Kleidung zusammen · Verfahren: Gießen in eine Form · Materialien: Bronze
- Granulation – winzige Goldkügelchen auf Schmuck gelötet · Verfahren: Löten/Schweißen · Materialien: Gold
- Lanzenspitze mit Tülle – Spitze sitzt fest auf dem Schaft · Verfahren: Gießen in eine Form · Materialien: Bronze, Holz
- Löten von Gold – Lot mit niedrigerem Schmelzpunkt verbindet Teile · Verfahren: Löten/Schweißen · Materialien: Gold, Silber
- Pfeilspitze aus Bronze – gegossene Pfeilspitzen in Serie · Verfahren: Gießen in eine Form · Materialien: Bronze
- Pinzette – federnde Zange für feine Arbeit · Verfahren: Kalt verformen (Hämmern) · Materialien: Bronze
- Rasiermesser – dünne, sehr scharfe Klinge · Verfahren: Gießen in eine Form, Schleifen/Polieren · Materialien: Bronze
- Rundschild aus Bronze – getriebener Schild · Verfahren: Kalt verformen (Hämmern) · Materialien: Bronze
- Sichelschwert – gebogene Klinge für den Hieb · Verfahren: Gießen in eine Form · Materialien: Bronze
- Steinbruch – Steinblöcke werden mit Keilen und Meißeln gelöst · Verfahren: Schneiden/Schaben, Graben/Abbauen im Gelände · Materialien: Stein, Bronze
- Tüllenbeil – Beil mit hohler Tülle für den Schaft · Verfahren: Gießen in eine Form · Materialien: Bronze, Holz
- Zinnbronze – Kupfer mit etwa einem Zehntel Zinn wird härter und gießt besser · Verfahren: Legieren · Materialien: Kupfer, Zinn, Bronze
- Zinngewinnung – Zinn aus Zinnerz schmelzen · Verfahren: Verhütten · Materialien: Zinn, Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle

**8 Eisenzeit**

- Armbrust – gespannter Bogen auf einem Schaft, Abzug löst den Schuss · Verfahren: Elastische Energie speichern, Hebel · Materialien: Holz, Schnur/Seil, Bronze
- Griffel – spitzes Ende schreibt, flaches glättet · Verfahren: Kalt verformen (Hämmern) · Materialien: Bronze, Knochen
- Hoplitenschild – großer Rundschild mit Armschlaufe · Verfahren: Kalt verformen (Hämmern), Binden mit Fasern · Materialien: Holz, Bronze
- Münze – Metallstück mit amtlichem Stempel für Gewicht und Reinheit · Verfahren: Gießen in eine Form, Schlagen · Materialien: Gold, Silber
- Prägestempel – Stempel schlägt Bild und Zeichen in Münzen · Verfahren: Gießen in eine Form, Schneiden/Schaben · Materialien: Bronze
- Rennofen – Schachtofen reduziert Eisenerz zu einem schwammigen Eisenklumpen · Verfahren: Verhütten, Luftzufuhr (Blasrohr, Blasebalg), Tragende Konstruktion · Materialien: Ton/Lehm, Holzkohle, Erz (Kupfer-, Zinn-, Eisenerz)
- Schleuderblei – gegossene Bleigeschosse für die Schleuder · Verfahren: Gießen in eine Form, Werfen/Schießen · Materialien: Blei
- Schlüssel aus Bronze – Schlüssel hebt Zuhaltungen im Schloss · Verfahren: Gießen in eine Form · Materialien: Bronze
- Starstich – getrübte Linse wird aus der Sehachse geschoben · Verfahren: Chirurgie · Materialien: Bronze
- Trense – Gebiss im Maul lenkt das Pferd · Verfahren: Kalt verformen (Hämmern), Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Bronze, Haut/Leder
- Zahnersatz mit Goldband – Ersatzzähne mit Goldband an Nachbarzähnen · Verfahren: Kalt verformen (Hämmern), Chirurgie · Materialien: Gold

**9 Klassische Antike**

- Akupunktur – feine Nadeln an festgelegten Punkten · Verfahren: Chirurgie · Materialien: Bronze
- Erdbebenanzeiger – Kugel fällt aus der Richtung der Erschütterung · Verfahren: Beobachten und Ausprobieren · Materialien: Bronze, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Geldwechsler und Banken – Einlagen, Kredite und Geldwechsel · Verfahren: Tausch, Handel, Besitz · Materialien: Silber
- Großbronzeguss – Statuen in vielen Teilen gegossen und zusammengesetzt · Verfahren: Gießen in eine Form, Ton/Lehm formen · Materialien: Bronze, Ton/Lehm, Wachs
- Hochofen – hoher Schacht schmilzt Eisen flüssig · Verfahren: Verhütten, Luftzufuhr (Blasrohr, Blasebalg), Gießen in eine Form · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle, Ton/Lehm
- Seedarlehen – Kredit, der bei Schiffsverlust nicht zurückgezahlt wird · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Silber
- Verkaufsautomat für Weihwasser – Münze kippt einen Hebel und gibt Wasser frei · Verfahren: Hebel · Materialien: Bronze, Wasser
- Wasserverteiler – Becken verteilt Wasser auf Brunnen, Bäder und Häuser · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein, Blei, Wasser
- Wundnaht – Wunde wird mit Faden verschlossen · Verfahren: Nähen, Chirurgie · Materialien: Schnur/Seil, Bronze

**10 Spätantike**

- Byzantinische Goldmünze – Münze mit über Jahrhunderte gleichem Goldgehalt · Verfahren: Schlagen, Regeln, Führung, Recht · Materialien: Gold
- Glasfenster in Bleiruten – kleine Glasscheiben in Bleistreifen gefasst · Verfahren: Glas schmelzen und formen, Löten/Schweißen · Materialien: Glas, Blei
- Kerzenleuchter – Halter für viele Kerzen · Verfahren: Gießen in eine Form, Licht durch Flamme · Materialien: Bronze, Wachs
- Kirchenglocke – gegossene Glocke ruft weithin hörbar · Verfahren: Gießen in eine Form, Klang erzeugen · Materialien: Bronze, Keramik (gebrannter Ton)
- Messingherstellung mit Galmei – Kupfer nimmt im Tiegel Zink aus Galmei auf · Verfahren: Legieren, Schmelzen · Materialien: Kupfer, Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle

**11 Frühmittelalter**

- Glocke im Lehmguss – große Glocken in Lehmformen gegossen · Verfahren: Gießen in eine Form, Ton/Lehm formen · Materialien: Bronze, Ton/Lehm
- Silberpfennig-Währung – einheitliche Silbermünze für ein großes Reich · Verfahren: Schlagen, Regeln, Führung, Recht · Materialien: Silber

**12 Hochmittelalter**

- Bildfenster aus Buntglas – farbige Glasstücke ergeben Bilder · Verfahren: Glas schmelzen und formen, Löten/Schweißen · Materialien: Glas, Blei
- Bleiglanz zu Silber – Silber aus Bleierz durch Treibarbeit · Verfahren: Verhütten, Oxidation · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Silber, Blei
- Brunnenhaus mit Wasserleitung – Quellwasser über Leitungen in Klöster und Städte · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Stein, Blei, Wasser
- Glockengießerei – spezialisierte Gießer für große Glocken · Verfahren: Gießen in eine Form, Siedlung, Vorräte, Arbeitsteilung · Materialien: Bronze
- Knöpfe – Knopf und Knopfloch verschließen Kleidung · Verfahren: Schneiden/Schaben, Gießen in eine Form · Materialien: Knochen, Bronze
- Spiegel aus Glas mit Metall – Glas mit Metallrückseite spiegelt · Verfahren: Glas schmelzen und formen · Materialien: Glas, Blei
- Spinnwirtel aus Blei – schweres Schwunggewicht für feines Garn · Verfahren: Gießen in eine Form · Materialien: Blei

**13 Spätmittelalter**

- Butzenscheibe – runde, mundgeblasene Scheiben in Bleifassung · Verfahren: Glas schmelzen und formen · Materialien: Glas, Blei
- Geschützgießerei – Geschütze aus Bronze gegossen · Verfahren: Gießen in eine Form · Materialien: Bronze, Ton/Lehm
- Saigerverfahren – Silber wird mit Blei aus Kupfer ausgeschmolzen · Verfahren: Schmelzen, Legieren · Materialien: Kupfer, Blei, Silber

**14 Renaissance**

- Glockengießen mit Schablone – Schablone dreht die Glockenform genau · Verfahren: Gießen in eine Form · Materialien: Bronze, Ton/Lehm
- Handgießinstrument – verstellbare Form gießt Lettern gleicher Höhe in Serie · Verfahren: Gießen in eine Form · Materialien: Messing, Blei
- Pfannenhaus mit Bleipfannen – Siedehaus für Sole · Verfahren: Garen/Kochen · Materialien: Blei, Salz
- Sonnenuhr für die Tasche – Klappsonnenuhr mit Kompass · Verfahren: Beobachten und Ausprobieren · Materialien: Messing

**16 Aufklärung**

- Bleikristallglas – schweres, stark lichtbrechendes Glas · Verfahren: Glas schmelzen und formen · Materialien: Glas, Blei
- Rundbrenner – hohler Docht mit Luftzufuhr von innen · Verfahren: Licht durch Flamme, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Messing, Pflanzenöl/Fett

**17 Industrielle Revolution**

- Sicherheitslampe für Bergleute – Drahtgaze verhindert, dass die Flamme Grubengas entzündet · Verfahren: Licht durch Flamme · Materialien: Messing, Pflanzenöl/Fett

**19 Moderne / Erster Weltkrieg**

- Druckknopf – federnder Verschluss · Verfahren: Elastische Energie speichern · Materialien: Messing

**20 Atomzeitalter**

- Floatglas – Glas schwimmt auf flüssigem Zinn und wird plan · Verfahren: Glas schmelzen und formen · Materialien: Glas, Zinn

### Alpha 1.16 – Zeichen, Zählen, Maße, Schrift und Bücher (Prompt 11) (307 neu)
Neue Grundlagen – Verfahren: Zeichen setzen/Einritzen, Schreiben und Lesen, Bücher und Wissenssammlungen, Zählen und Rechnen, Papier herstellen, Messen; Materialien: Papier/Papyrus/Pergament, Tinte/Farbe.


**3 Altsteinzeit**

- Felsgravur – Linien und Figuren in Fels ritzen · Verfahren: Zeichen setzen/Einritzen · Materialien: Stein
- Kerbholz – Kerben zählen Dinge oder Tage · Verfahren: Zeichen setzen/Einritzen, Zählen und Rechnen · Materialien: Holz, Knochen
- Mondphasen verfolgen – wiederkehrende Mondphasen zählen · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)

**4 Mittelsteinzeit**

- Gravierte Geweihstücke – Muster und Zeichen in Geweih geritzt · Verfahren: Zeichen setzen/Einritzen · Materialien: Geweih/Horn

**5 Jungsteinzeit / Steinzeit**

- Frühe Zeichen – wiederkehrende Zeichen auf Gefäßen und Figuren · Verfahren: Zeichen setzen/Einritzen · Materialien: Ton/Lehm
- Stempelsiegel – eingedrücktes Zeichen kennzeichnet Besitz · Verfahren: Zeichen setzen/Einritzen · Materialien: Ton/Lehm, Stein
- Verzierte Keramik – Muster in den feuchten Ton gedrückt · Verfahren: Ton/Lehm formen, Zeichen setzen/Einritzen · Materialien: Ton/Lehm
- Zählsteine – geformte Tonmarken stehen für Waren · Verfahren: Ton/Lehm formen, Zählen und Rechnen · Materialien: Ton/Lehm

**6 Kupferzeit**

- Gewichtssteine – genormte Steine zum Wiegen von Metall · Verfahren: Schleifen/Polieren, Messen · Materialien: Stein
- Rollsiegel – Zylinder mit Bild wird über Ton gerollt · Verfahren: Schneiden/Schaben, Zeichen setzen/Einritzen · Materialien: Stein
- Tonhülle mit Zählmarken – versiegelte Hülle sichert Zählsteine · Verfahren: Ton/Lehm formen, Zählen und Rechnen · Materialien: Ton/Lehm
- Zahlzeichen – Zeichen für Mengen statt einzelner Marken · Verfahren: Zeichen setzen/Einritzen, Zählen und Rechnen · Materialien: Ton/Lehm

**7 Bronzezeit**

- Arzneibuch – Sammlung von Heilmitteln und Rezepten · Verfahren: Wirkstoffe nutzen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament, Blätter/Pflanzengewebe
- Balkenwaage – gleicharmiger Hebel vergleicht Massen · Verfahren: Hebel, Messen · Materialien: Holz, Bronze
- Chirurgische Lehrschrift – Behandlung von Wunden und Brüchen beschrieben · Verfahren: Chirurgie, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Flächenberechnung – Regeln für Rechtecke, Dreiecke, Kreise · Verfahren: Zählen und Rechnen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Gesetzessammlung – aufgeschriebene Gesetze mit Strafen · Verfahren: Regeln, Führung, Recht, Schreiben und Lesen · Materialien: Stein
- Handelsgewicht in Silber – Silber nach Gewicht als Zahlungsmittel · Verfahren: Tausch, Handel, Besitz, Messen · Materialien: Silber
- Handelsvertrag – schriftliche Vereinbarung über Lieferungen · Verfahren: Tausch, Handel, Besitz, Schreiben und Lesen · Materialien: Ton/Lehm
- Hieroglyphen – Bild- und Lautzeichen · Verfahren: Schreiben und Lesen · Materialien: Stein, Papier/Papyrus/Pergament
- Keilschrift – Zeichen mit einem Griffel in feuchten Ton drücken · Verfahren: Schreiben und Lesen · Materialien: Ton/Lehm
- Konsonantenschrift – wenige Zeichen für Laute statt Tausender Wortzeichen · Verfahren: Schreiben und Lesen · Materialien: Stein
- Landvermessung – Felder werden nach jeder Flut neu vermessen · Verfahren: Messen, Zählen und Rechnen · Materialien: Schnur/Seil, Holz
- Lot und Waage für den Bau – Senklot und Wasserwaage richten Mauern aus · Verfahren: Messen · Materialien: Stein, Schnur/Seil
- Längenmaß Elle – genormter Maßstab · Verfahren: Messen · Materialien: Holz
- Messschnur mit Knoten – Knotenabstände dienen als Maß und für rechte Winkel · Verfahren: Messen · Materialien: Schnur/Seil
- Normgewichte – einheitliche Gewichte im ganzen Land · Verfahren: Messen · Materialien: Stein, Bronze
- Papyrus – Schichten aus Papyrusmark werden zu Blättern gepresst · Verfahren: Papier herstellen · Materialien: Blätter/Pflanzengewebe, Papier/Papyrus/Pergament
- Rechenbuch – Aufgabensammlung mit Lösungen · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Schreiberschule – Kinder lernen Schreiben und Rechnen · Verfahren: Schreiben und Lesen, Vorführen, Zusehen, Üben · Materialien: Ton/Lehm
- Sexagesimalsystem – Zahlen zur Basis 60, Teilung von Stunden und Kreisen · Verfahren: Zählen und Rechnen · Materialien: Ton/Lehm
- Siegel als Unterschrift – Siegelabdruck bestätigt Verträge · Verfahren: Zeichen setzen/Einritzen, Regeln, Führung, Recht · Materialien: Stein, Ton/Lehm
- Sonnenkalender – Jahr mit 365 Tagen · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Sonnenuhr – Schatten auf Skala zeigt die Stunde · Verfahren: Beobachten und Ausprobieren, Zeichen setzen/Einritzen · Materialien: Stein
- Sternbeobachtung – Aufzeichnungen über Planeten und Sterne · Verfahren: Beobachten und Ausprobieren, Schreiben und Lesen · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Tempelbibliothek – Sammlung von Tafeln mit Wissen · Verfahren: Bücher und Wissenssammlungen · Materialien: Ton/Lehm
- Tinte aus Ruß – Ruß mit Bindemittel ergibt dauerhafte Tinte · Verfahren: Farbe und Pigment · Materialien: Tinte/Farbe, Holzkohle
- Tontafel – flache Tafel als Schreibträger · Verfahren: Ton/Lehm formen, Schreiben und Lesen · Materialien: Ton/Lehm
- Tontafelarchiv – Verwaltung bewahrt Tausende Tafeln geordnet auf · Verfahren: Bücher und Wissenssammlungen · Materialien: Ton/Lehm
- Verwaltung durch Schreiber – Schreiber führen Listen über Vorräte und Arbeit · Verfahren: Schreiben und Lesen, Regeln, Führung, Recht · Materialien: Ton/Lehm
- Wasseruhr – gleichmäßiges Ausfließen misst Zeit · Verfahren: Messen · Materialien: Keramik (gebrannter Ton), Wasser

**8 Eisenzeit**

- Alphabet mit Vokalen – Zeichen auch für Vokale · Verfahren: Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament, Stein
- Finsternisvorhersage – wiederkehrende Zyklen sagen Finsternisse voraus · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Ton/Lehm
- Gegenortvortrieb – Tunnel von beiden Seiten gleichzeitig vortreiben und treffen · Verfahren: Grube/Tunnel mit Abstützung, Messen · Materialien: Stein
- Lehrsatz über rechtwinklige Dreiecke – Beziehung der Seitenlängen im rechtwinkligen Dreieck · Verfahren: Zählen und Rechnen · Materialien: —
- Palastbibliothek – Tausende Tafeln zu Wissen, Recht und Erzählung · Verfahren: Bücher und Wissenssammlungen · Materialien: Ton/Lehm
- Pflanzenheilkunde-Schrift – Sammlung zu Heilpflanzen und ihrer Wirkung · Verfahren: Wirkstoffe nutzen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Blätter/Pflanzengewebe
- Phönizisches Alphabet – rund zwei Dutzend Zeichen für Konsonanten · Verfahren: Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament, Stein
- Schaltmonat – Mondkalender wird an das Sonnenjahr angeglichen · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Volkszählung – Zahl der Einwohner und Abgaben wird erfasst · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Wachstafel – Holztafel mit Wachsschicht, wiederbeschreibbar · Verfahren: Zeichen setzen/Einritzen · Materialien: Holz, Wachs
- Weltkarte auf Ton – Karte der bekannten Welt · Verfahren: Schreiben und Lesen, Zeichen setzen/Einritzen · Materialien: Ton/Lehm

**9 Klassische Antike**

- Amtliche Tagesnachrichten – öffentlich ausgehängte Mitteilungen · Verfahren: Schreiben und Lesen, Regeln, Führung, Recht · Materialien: Holz
- Arzneimittellehre – Hunderte Heilpflanzen mit Wirkung beschrieben · Verfahren: Wirkstoffe nutzen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Blätter/Pflanzengewebe
- Atomlehre – Stoffe bestehen aus unteilbaren Teilchen (Annahme) · Verfahren: Beobachten und Ausprobieren, Schreiben und Lesen · Materialien: —
- Beobachtende Medizin – Krankheitsverläufe werden beobachtet und aufgeschrieben · Verfahren: Beobachten und Ausprobieren, Wunden versorgen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Buchrolle – lange Rolle aus geklebten Blättern · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Erdumfang messen – Schattenwinkel an zwei Orten ergeben den Erdumfang · Verfahren: Messen, Zählen und Rechnen · Materialien: Stein, Sonnenlicht
- Fackeltelegraf – Buchstaben durch Fackelzahl übertragen · Verfahren: Licht durch Flamme, Mitteilung/Signal, Schreiben und Lesen · Materialien: Holz
- Geheimschrift – Buchstaben verschieben verbirgt den Text · Verfahren: Schreiben und Lesen · Materialien: —
- Geographie mit Koordinaten – Orte nach Länge und Breite verzeichnet · Verfahren: Messen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Geometrie mit Beweisen – Lehrsätze aus Grundannahmen streng bewiesen · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Geschriebenes Zivilrecht – Gesetze für alle sichtbar aufgestellt · Verfahren: Regeln, Führung, Recht, Schreiben und Lesen · Materialien: Stein
- Große Bibliothek – Hunderttausende Rollen gesammelt und abgeschrieben · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Hebelgesetz – Kraft mal Hebelarm ist auf beiden Seiten gleich · Verfahren: Hebel, Zählen und Rechnen · Materialien: Holz, Stein
- Kalender auf Stein – Steintafel mit Monaten und Festen · Verfahren: Zeichen setzen/Einritzen, Zählen und Rechnen · Materialien: Stein, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Kreiszahl annähern – Kreis zwischen Vielecken eingeschlossen · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Kreuzvisier für Straßen – Kreuz mit Loten steckt gerade Linien ab · Verfahren: Messen · Materialien: Holz, Blei
- Kurzschrift – Kürzel erlauben schnelles Mitschreiben · Verfahren: Schreiben und Lesen · Materialien: Wachs
- Lehrbuch der Landwirtschaft – Anleitung zu Böden, Saat, Tieren und Geräten · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Logik – Regeln für gültige Schlüsse · Verfahren: Schreiben und Lesen, Vorführen, Zusehen, Üben · Materialien: —
- Meilenstein – Steinsäule zeigt Entfernungen · Verfahren: Zeichen setzen/Einritzen, Messen · Materialien: Stein
- Nivellierbank – Wasserrinne prüft das Gefälle von Leitungen · Verfahren: Messen · Materialien: Holz, Wasser
- Papier – Pflanzenfasern geschöpft und getrocknet · Verfahren: Papier herstellen · Materialien: Pflanzenfaser, Wasser
- Pflanzenkunde als Wissenschaft – Pflanzen nach Bau, Wachstum und Nutzen geordnet · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Blätter/Pflanzengewebe, Papier/Papyrus/Pergament
- Philosophenschule – dauerhafte Schulen für Lehre und Forschung · Verfahren: Vorführen, Zusehen, Üben, Regeln, Führung, Recht, Bücher und Wissenssammlungen · Materialien: —
- Präzession entdecken – Himmelspol wandert langsam · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Rechenbrett – Steine in Spalten erleichtern Rechnen · Verfahren: Zählen und Rechnen · Materialien: Holz, Stein
- Reisekarte mit Stationen – Liste und Karte von Straßen und Rastorten · Verfahren: Schreiben und Lesen, Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Rhetorik – Lehre von der überzeugenden Rede · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht, Schreiben und Lesen · Materialien: —
- Sehnentafel – Tabellen für Winkel und Strecken (Vorläufer der Trigonometrie) · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Sonne im Mittelpunkt (Hypothese) – Erde kreist um die Sonne – damals kaum angenommen · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Sonnenkalender mit Schaltjahr – 365 Tage, alle vier Jahre ein Schalttag · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Sternkatalog – Positionen und Helligkeiten von über tausend Sternen · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Tierkunde – Tiere nach Merkmalen geordnet · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Weltbild mit Epizyklen – Rechenmodell sagt Planetenpositionen voraus · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament

**10 Spätantike**

- Buchdeckel aus Holz und Leder – feste Deckel schützen den Kodex · Verfahren: Nähen, Bücher und Wissenssammlungen · Materialien: Holz, Haut/Leder
- Dezimales Stellenwertsystem – zehn Ziffern schreiben jede Zahl · Verfahren: Zählen und Rechnen · Materialien: —
- Gleichungslehre – unbekannte Größen aus Gleichungen bestimmen · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Jahreszählung ab festem Jahr – Jahre werden fortlaufend ab einem Ereignis gezählt · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Klosterregel – geschriebene Tagesordnung für Arbeit, Gebet und Lernen · Verfahren: Regeln, Führung, Recht, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Klosterskriptorium – Schreibstube vervielfältigt Bücher durch Abschreiben · Verfahren: Bücher und Wissenssammlungen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Klosteruniversität – große Lehrstätte mit Bibliothek und Wohnheimen · Verfahren: Vorführen, Zusehen, Üben, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Kodex – gefaltete und gebundene Seiten statt einer Rolle · Verfahren: Bücher und Wissenssammlungen, Nähen · Materialien: Papier/Papyrus/Pergament, Haut/Leder
- Medizinische Sammelwerke – Zusammenfassungen des ärztlichen Wissens · Verfahren: Bücher und Wissenssammlungen, Wirkstoffe nutzen · Materialien: Papier/Papyrus/Pergament
- Mönchsmedizin – Klöster bewahren und lehren Heilkunde · Verfahren: Wirkstoffe nutzen, Vorführen, Zusehen, Üben · Materialien: Blätter/Pflanzengewebe, Papier/Papyrus/Pergament
- Notariat – amtlich beglaubigte Urkunden · Verfahren: Schreiben und Lesen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Osterrechnung – Tabellen berechnen bewegliche Feste · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Rechtssammlung des Reiches – ältere Gesetze und Urteile gesammelt und geordnet · Verfahren: Regeln, Führung, Recht, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Schule an Bischofssitzen – Unterricht in Lesen, Schreiben und Rechnen · Verfahren: Vorführen, Zusehen, Üben, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Sinustafel – Tabelle von Halbsehnen für die Sternkunde · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Steuerkataster – Land und Ertrag werden für die Steuer verzeichnet · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Tintenfass und Federkiel – Vogelfeder als biegsames Schreibgerät · Verfahren: Schneiden/Schaben · Materialien: Tinte/Farbe
- Unzialschrift – gut lesbare Buchschrift in großen Rundformen · Verfahren: Schreiben und Lesen · Materialien: Tinte/Farbe
- Ziffer Null mit Stellenwert – ein Zeichen für „nichts“ macht das Stellenwertsystem vollständig · Verfahren: Zählen und Rechnen · Materialien: —

**11 Frühmittelalter**

- Astrolabium – Scheibeninstrument misst Sternhöhen und Uhrzeit · Verfahren: Messen, Beobachten und Ausprobieren · Materialien: Bronze, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Augenheilkunde-Buch – Bau des Auges und seine Behandlung beschrieben · Verfahren: Bücher und Wissenssammlungen, Chirurgie · Materialien: Papier/Papyrus/Pergament
- Buchmalerei – Bilder und Zierbuchstaben in Handschriften · Verfahren: Farbe und Pigment, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Federkiel-Zeichnung – feine Linien für Zeichnungen und Pläne · Verfahren: Zeichen setzen/Einritzen · Materialien: Tinte/Farbe
- Fernhandelshaus – Kaufleute mit festen Niederlassungen in fernen Städten · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Haus der Weisheit – Übersetzerschule sammelt Wissen vieler Sprachen · Verfahren: Bücher und Wissenssammlungen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Indische Ziffern im Westen – Dezimalziffern verbreiten sich über die arabische Welt · Verfahren: Zählen und Rechnen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Karolingische Minuskel – klare Kleinbuchstaben mit Wortabständen · Verfahren: Schreiben und Lesen · Materialien: Tinte/Farbe, Papier/Papyrus/Pergament
- Kathedralschule – höhere Schulen an Bischofskirchen · Verfahren: Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Klosterplan – gezeichneter Plan einer ganzen Klosteranlage · Verfahren: Schreiben und Lesen, Gemeinsames Bauen mit Plan · Materialien: Papier/Papyrus/Pergament
- Lehrbuch der Algebra – systematisches Lösen von Gleichungen · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Lehrkrankenhaus – Krankenhaus mit Abteilungen und Ausbildung · Verfahren: Wunden versorgen, Vorführen, Zusehen, Üben · Materialien: Stein, Papier/Papyrus/Pergament
- Musiknotation – Zeichen über dem Text zeigen die Tonhöhe · Verfahren: Schreiben und Lesen, Klang erzeugen · Materialien: Tinte/Farbe, Papier/Papyrus/Pergament
- Papiermacherei in Bagdad – Papierherstellung in großen Werkstätten · Verfahren: Papier herstellen · Materialien: Pflanzenfaser, Wasser
- Rechenverfahren in Schritten – feste Schrittfolgen für Rechenaufgaben · Verfahren: Zählen und Rechnen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Sternwarte mit großen Instrumenten – große feste Instrumente verbessern Messungen · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Stein, Bronze
- Wechsel und Schuldschein – schriftliche Zahlungsversprechen ersetzen Münztransporte · Verfahren: Tausch, Handel, Besitz, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament

**12 Hochmittelalter**

- Bauriss – maßstäbliche Zeichnung von Grundriss und Aufriss · Verfahren: Zeichen setzen/Einritzen, Gemeinsames Bauen mit Plan · Materialien: Papier/Papyrus/Pergament
- Bergrecht – Rechte und Pflichten von Bergleuten und Grundherren · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Erdradius aus Berghöhe – Horizontsenkung vom Berg ergibt den Erdradius · Verfahren: Messen, Zählen und Rechnen · Materialien: —
- Experimentelle Methode – Behauptungen werden durch Versuche geprüft · Verfahren: Beobachten und Ausprobieren, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Gezeitenkalender – Tabellen der Hochwasserzeiten für Häfen · Verfahren: Beobachten und Ausprobieren, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Kanon der Medizin – umfassendes Lehrbuch der Medizin · Verfahren: Bücher und Wissenssammlungen, Wirkstoffe nutzen · Materialien: Papier/Papyrus/Pergament
- Landkarte mit Maßstab – Entfernungen auf der Karte entsprechen der Wirklichkeit · Verfahren: Zeichen setzen/Einritzen, Messen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Medizinschule – Ausbildung von Ärzten mit Prüfung · Verfahren: Vorführen, Zusehen, Üben, Wunden versorgen · Materialien: Papier/Papyrus/Pergament
- Notenlinien – Linien zeigen die Tonhöhe genau an · Verfahren: Schreiben und Lesen, Klang erzeugen · Materialien: Tinte/Farbe
- Pilgerkarte – Wegbeschreibung zu Pilgerzielen · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Rechnen mit indischen Ziffern in Europa – Lehrbuch verbreitet das Rechnen mit Ziffern im Handel · Verfahren: Zählen und Rechnen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Stadtrecht – Stadt erhält eigene Rechte und Selbstverwaltung · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Städtebund – Handelsstädte schließen sich zu Schutz und Handel zusammen · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Universität – Gemeinschaft von Lehrenden und Lernenden mit eigenen Rechten · Verfahren: Vorführen, Zusehen, Üben, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Verfassungsurkunde – Rechte gegenüber dem Herrscher werden schriftlich festgelegt · Verfahren: Regeln, Führung, Recht, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Waffenrock mit Wappen – Wappen kennzeichnen gepanzerte Kämpfer · Verfahren: Nähen, Zeichen setzen/Einritzen · Materialien: Textil/Stoff
- Wappenwesen – feste Zeichen für Familien und Orte · Verfahren: Zeichen setzen/Einritzen, Regeln, Führung, Recht · Materialien: Textil/Stoff, Tinte/Farbe
- Wechselbank – Bank für Geldwechsel, Einlagen und Kredit · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament, Gold
- Übersetzerschule – Werke aus dem Arabischen und Griechischen ins Lateinische · Verfahren: Bücher und Wissenssammlungen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament

**13 Spätmittelalter**

- Anatomie-Lehrbuch nach Sektion – Lehrbuch auf Grundlage eigener Sektionen · Verfahren: Bücher und Wissenssammlungen, Chirurgie · Materialien: Papier/Papyrus/Pergament
- Astronomische Tafeln – Tafeln für Planetenpositionen · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Bank mit Filialen – Bankhaus mit Niederlassungen in vielen Städten · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament, Gold
- Chirurgie-Handbuch – umfassendes Lehrbuch der Wundbehandlung · Verfahren: Chirurgie, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Doppelte Buchführung – jede Buchung erscheint als Soll und Haben · Verfahren: Zählen und Rechnen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Eichmaß – amtliche Vergleichsmaße für Länge und Volumen · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Bronze
- Grafische Darstellung von Größen – Größen als Strecken aufgetragen · Verfahren: Zeichen setzen/Einritzen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Impetuslehre – ein Wurf bleibt in Bewegung, weil ihm Schwung mitgegeben wurde · Verfahren: Beobachten und Ausprobieren, Werfen/Schießen, Schreiben und Lesen · Materialien: —
- Kaufmannspost – regelmäßige Botenkurse zwischen Handelsstädten · Verfahren: Mitteilung/Signal, Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament, Tier (wild; Nutztier ab 1.11)
- Kräuterbuch mit Bildern – Heilpflanzen mit Abbildungen zum Erkennen · Verfahren: Bücher und Wissenssammlungen, Farbe und Pigment · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Lesbare Seekarte für Küstenfahrt – Karte mit Tiefen und Gefahren · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Mittlere-Geschwindigkeit-Regel – gleichmäßig beschleunigte Bewegung entspricht der mittleren Geschwindigkeit · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Pflanzenbuch mit Beobachtungen – Pflanzen nach eigenen Beobachtungen beschrieben · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Blätter/Pflanzengewebe
- Seeversicherung – Versicherer tragen gegen Prämie das Risiko einer Fahrt · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Steinmetzzeichen – Zeichen der Steinmetze an Werksteinen · Verfahren: Zeichen setzen/Einritzen · Materialien: Stein
- Tuchschau – Zunft prüft Maße und Qualität mit Siegel · Verfahren: Regeln, Führung, Recht, Messen · Materialien: Textil/Stoff
- Wasserzeichen – Drahtmuster im Schöpfsieb hinterlässt ein Zeichen im Papier · Verfahren: Papier herstellen · Materialien: Papier/Papyrus/Pergament, Messing
- Weltatlas mit Kartenblättern – Atlas der bekannten Welt · Verfahren: Zeichen setzen/Einritzen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe

**14 Renaissance**

- Akademie der Gelehrten – freie Gemeinschaft für Studium und Gespräch · Verfahren: Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Anatomische Zeichnung – genaue Zeichnungen von Muskeln, Knochen und Organen · Verfahren: Zeichen setzen/Einritzen, Chirurgie · Materialien: Papier/Papyrus/Pergament
- Anatomisches Studium von Pflanzen – genaue Zeichnungen von Blättern, Blüten und Wurzeln · Verfahren: Beobachten und Ausprobieren, Zeichen setzen/Einritzen · Materialien: Blätter/Pflanzengewebe, Papier/Papyrus/Pergament
- Architekturtraktat – Lehrbuch der Baukunst · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Erdglobus – Karte der Erde auf einer Kugel · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament, Holz
- Erfindungsschutz – Erfinder erhält für Jahre ein Alleinrecht · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Erzprobe – kleine Probeschmelzen bestimmen den Metallgehalt · Verfahren: Schmelzen, Messen · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Keramik (gebrannter Ton)
- Fechtbuch – Kampftechniken mit Bildern · Verfahren: Bücher und Wissenssammlungen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Humanistenschule – Schulen mit antiken Sprachen und Wissenschaften · Verfahren: Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Ingenieurzeichnung – Maschinen in Ansichten und Schnitten gezeichnet · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Lehrbuch der Proportionen – Proportionen in Kunst und Mathematik · Verfahren: Bücher und Wissenssammlungen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Lehrbuch der Trigonometrie – Dreiecksrechnung als eigenes Fach · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Linearperspektive in der Kartografie – Gelände in Vogelschau · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Markscheidekunst – Grubenbaue werden über und unter Tage vermessen · Verfahren: Messen, Grube/Tunnel mit Abstützung · Materialien: Schnur/Seil, Messing
- Maschinenbuch – Sammlungen von Maschinen mit Zeichnungen · Verfahren: Zeichen setzen/Einritzen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Pflanzen sammeln und pressen – getrocknete Pflanzen im Herbarium · Verfahren: Trocknen/Konservieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Blätter/Pflanzengewebe
- Plus- und Minuszeichen – Zeichen für Addition und Subtraktion · Verfahren: Zählen und Rechnen, Schreiben und Lesen · Materialien: Papier/Papyrus/Pergament
- Postnetz mit Stafetten – feste Postlinien mit Pferdewechsel quer durch Europa · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht · Materialien: Tier (wild; Nutztier ab 1.11), Papier/Papyrus/Pergament
- Proportionalzirkel – Maßstab zum Übertragen in andere Größen · Verfahren: Messen · Materialien: Messing
- Säulenordnungen als Regelwerk – Proportionen für Säulen werden gelehrt · Verfahren: Bücher und Wissenssammlungen, Gemeinsames Bauen mit Plan · Materialien: Papier/Papyrus/Pergament

**15 Zeitalter der Entdeckungen**

- Aktienbörse – Anteile werden täglich gehandelt · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Aktiengesellschaft – Anteile verteilen Kapital und Risiko auf viele · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Amtliches Arzneibuch – verbindliche Liste von Arzneien und Zubereitungen · Verfahren: Wirkstoffe nutzen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Analytische Geometrie – Kurven werden durch Gleichungen beschrieben · Verfahren: Zählen und Rechnen, Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Bibliothekskatalog – gedrucktes Verzeichnis aller Bücher einer Sammlung · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Blutkreislauf – das Herz pumpt Blut im Kreislauf · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: —
- Briefregister der Post – Ein- und Ausgang von Briefen wird verzeichnet · Verfahren: Schreiben und Lesen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Buchstaben für Größen – Variable und Konstanten als Buchstaben · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Dezimalbrüche – Brüche als Dezimalzahlen geschrieben · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Exerzierreglement – einheitliche Bewegungen und Befehle · Verfahren: Regeln, Führung, Recht, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Fallgesetze – Wege wachsen mit dem Quadrat der Fallzeit · Verfahren: Messen, Zählen und Rechnen · Materialien: Holz, Wasser
- Girobank – Zahlungen durch Umbuchung zwischen Konten · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Gleichheitszeichen – zwei Striche stehen für „ist gleich“ · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Großsternwarte mit Mauerquadrant – sehr genaue Messungen ohne Fernrohr · Verfahren: Messen, Beobachten und Ausprobieren · Materialien: Messing, Stein
- Lehre von der Ansteckung – Krankheiten werden durch winzige Keime übertragen (Annahme) · Verfahren: Hygiene, Beobachten und Ausprobieren · Materialien: Papier/Papyrus/Pergament
- Logarithmen – Multiplizieren wird zu Addieren · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Mercator-Projektion – winkeltreue Karte: Kurslinien sind gerade · Verfahren: Zeichen setzen/Einritzen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Messtisch – Karte wird direkt im Gelände gezeichnet · Verfahren: Messen, Zeichen setzen/Einritzen · Materialien: Holz, Papier/Papyrus/Pergament
- Patentgesetz – allgemeines Gesetz für Erfindungsschutz · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Planetengesetze – Ellipsenbahnen und Flächensatz beschreiben Planetenbewegungen · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Rechenschieber – logarithmische Skalen gegeneinander verschieben · Verfahren: Zählen und Rechnen · Materialien: Holz
- Rechenstäbchen – beschriftete Stäbe erleichtern Multiplikation · Verfahren: Zählen und Rechnen · Materialien: Holz
- Sonnenzentriertes Weltbild – Erde und Planeten kreisen um die Sonne · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Standesamtliches Register – Geburten, Ehen und Todesfälle werden verzeichnet · Verfahren: Schreiben und Lesen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Stundenglas an Bord – Sanduhr misst Wachen und Fahrtzeiten · Verfahren: Glas schmelzen und formen, Messen · Materialien: Glas, Sand/Kies
- Thermoskop – Luft im Glaskolben zeigt Wärme und Kälte an · Verfahren: Messen · Materialien: Glas, Wasser, Luft/Sauerstoff
- Triangulation – Landesvermessung über ein Netz von Dreiecken · Verfahren: Messen, Zählen und Rechnen · Materialien: Messing, Papier/Papyrus/Pergament
- Völkerrecht – Regeln für das Verhältnis zwischen Staaten · Verfahren: Regeln, Führung, Recht, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Wasserwaage mit Luftblase – Luftblase zeigt die Waagerechte · Verfahren: Messen · Materialien: Glas, Wasser
- Wissenschaftliche Akademie – Gesellschaft zur Förderung der Naturforschung · Verfahren: Vorführen, Zusehen, Üben, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament

**16 Aufklärung**

- Bergakademie – Hochschule für Bergbau und Hüttenwesen · Verfahren: Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Bevölkerungsstatistik – Geburten und Todesfälle ausgewertet · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Bewegungsgesetze – Trägheit, Kraft und Gegenkraft · Verfahren: Zählen und Rechnen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Binäres Zahlensystem – alle Zahlen mit 0 und 1 · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Blindenschrift-Vorläufer – tastbare Zeichen für Blinde · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Festungsbau nach System – Festungen nach berechneten Regeln · Verfahren: Gemeinsames Bauen mit Plan, Zählen und Rechnen · Materialien: Erde/Boden, Stein
- Feuchtemesser – Haar oder Faser ändert mit der Feuchte die Länge · Verfahren: Messen · Materialien: Glas, Pflanzenfaser
- Feuerversicherung – Brandschäden werden aus gemeinsamen Beiträgen ersetzt · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Geologische Karte – Karte zeigt Gesteinsarten im Untergrund · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Gewaltenteilung – Gesetzgebung, Regierung und Gerichte getrennt · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Gradmessung der Erde – Messungen zeigen die Abplattung der Erde · Verfahren: Messen, Zählen und Rechnen · Materialien: Messing
- Gravitationsgesetz – dieselbe Kraft lässt Äpfel fallen und Planeten kreisen · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Hausnummerierung – Häuser erhalten Nummern · Verfahren: Regeln, Führung, Recht, Zeichen setzen/Einritzen · Materialien: —
- Höhenlinien – Linien gleicher Höhe zeigen das Gelände · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Infinitesimalrechnung – Änderungsraten und Flächen beliebiger Kurven berechnen · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Kontrollierter Vergleichsversuch – Gruppen mit verschiedener Behandlung werden verglichen · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Nahrung (Früchte, Pflanzenteile)
- Landesaufnahme – Landeskarte aus einem Dreiecksnetz · Verfahren: Messen, Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Latente Wärme – beim Schmelzen und Verdampfen wird Wärme ohne Temperaturanstieg aufgenommen · Verfahren: Messen · Materialien: Wasser, Glas
- Lebensversicherung – Beiträge nach Alter berechnet · Verfahren: Tausch, Handel, Besitz, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Lehrbuch der Geburtshilfe – Ausbildung von Hebammen und Ärzten · Verfahren: Bücher und Wissenssammlungen, Wunden versorgen · Materialien: Papier/Papyrus/Pergament
- Längenmaß aus der Natur – Maßeinheit aus Erd- oder Pendelmaß abgeleitet · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Messing
- Messung des Wasserhaushalts von Pflanzen – Pflanzen verdunsten über die Blätter gemessene Wassermengen · Verfahren: Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser
- Nonius – Hilfsskala liest Bruchteile eines Teilstrichs ab · Verfahren: Messen · Materialien: Messing
- Pflanzen geben im Licht Sauerstoff ab – nur grüne Teile im Licht erneuern die Luft · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Sonnenlicht, Wasser
- Planmäßige Tierzucht – Leistungen werden festgehalten, beste Tiere gepaart · Verfahren: Zucht und Auslese, Schreiben und Lesen · Materialien: Tier (wild; Nutztier ab 1.11)
- Stadtpost zum Einheitspreis – Briefe innerhalb der Stadt zu festem, niedrigem Preis · Verfahren: Mitteilung/Signal, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Sterbetafel – Sterbewahrscheinlichkeit nach Alter · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- System der Lebewesen – Doppelname aus Gattung und Art, feste Rangstufen · Verfahren: Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Wahrscheinlichkeitsrechnung – Chancen werden berechenbar · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Wetterstationen-Netz – gleiche Instrumente an vielen Orten, Werte werden verglichen · Verfahren: Messen, Mitteilung/Signal · Materialien: Glas, Papier/Papyrus/Pergament
- Windmesser – Plattenauslenkung zeigt Windstärke · Verfahren: Messen · Materialien: Holz, Messing
- Zentralbank – Bank des Staates gibt Noten aus und hält Reserven · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament, Gold

**17 Industrielle Revolution**

- Brailleschrift – sechs tastbare Punkte für jedes Zeichen · Verfahren: Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Erklärung der Menschenrechte – Grundrechte aller Menschen werden erklärt · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Geschriebene Verfassung – Staat beruht auf einer geschriebenen Grundordnung · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Klassifikation der Wolken – Wolkenformen erhalten Namen · Verfahren: Beobachten und Ausprobieren · Materialien: Papier/Papyrus/Pergament
- Lehrbuch der rationellen Landwirtschaft – Landwirtschaft auf Versuche und Zahlen gestützt · Verfahren: Säen, Pflegen, Ernten, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Leihbibliothek – Bücher gegen Gebühr ausleihen · Verfahren: Bücher und Wissenssammlungen, Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Militärische Kartografie – Generalstabskarten im einheitlichen Maßstab · Verfahren: Messen, Zeichen setzen/Einritzen · Materialien: Papier/Papyrus/Pergament
- Mineralstofftheorie der Pflanzenernährung – Pflanzen brauchen bestimmte Mineralstoffe; der knappste begrenzt das Wachstum · Verfahren: Säen, Pflegen, Ernten, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erde/Boden
- Morsecode – Buchstaben als kurze und lange Signale · Verfahren: Mitteilung/Signal, Zählen und Rechnen · Materialien: —
- Osmose – Wasser wandert durch Häute zur konzentrierteren Lösung · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Wasser, Blätter/Pflanzengewebe
- Patentamt – Behörde prüft und registriert Erfindungen · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Pflanzen bauen aus Kohlendioxid und Wasser Masse auf – gewogene Pflanzen nehmen Kohlenstoff aus der Luft auf · Verfahren: Messen, Beobachten und Ausprobieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser, Luft/Sauerstoff
- Pflanzengeografie – Verbreitung der Pflanzen hängt von Klima und Höhe ab · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Sparkasse – sichere Geldanlage für kleine Beträge · Verfahren: Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Wettervorhersage-Karte – Wetterkarte aus gleichzeitigen Messungen · Verfahren: Zeichen setzen/Einritzen, Messen · Materialien: Papier/Papyrus/Pergament
- Zelltheorie – alle Pflanzen und Tiere bestehen aus Zellen · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament

**18 Viktorianisches Zeitalter**

- Absolute Temperaturskala – Temperatur ab dem absoluten Nullpunkt · Verfahren: Messen · Materialien: Papier/Papyrus/Pergament
- Botanische Expedition – Pflanzen aus aller Welt werden gesammelt · Verfahren: Aufsammeln und Tragen, Bücher und Wissenssammlungen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Papier/Papyrus/Pergament
- Energieerhaltung – Wärme und Arbeit sind ineinander umwandelbar, Energie bleibt erhalten · Verfahren: Messen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Evolutionstheorie – Arten verändern sich durch natürliche Auslese · Verfahren: Beobachten und Ausprobieren, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Genfer Abkommen – Schutz von Verwundeten und Helfern im Krieg · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Kinetische Gastheorie – Druck und Temperatur aus der Bewegung der Teilchen · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Landwirtschaftliche Versuchsstation – Felddüngungsversuche über Jahrzehnte · Verfahren: Säen, Pflegen, Ernten, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Logik-Algebra – Logik mit 0 und 1 als Rechnung · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Mechanisches Wärmeäquivalent – Rührwerk-Versuch: bestimmte Arbeit erwärmt Wasser um bestimmten Betrag · Verfahren: Messen · Materialien: Wasser, Messing
- Meeresforschungsfahrt – Tiefen, Temperaturen und Leben der Ozeane vermessen · Verfahren: Messen, Beobachten und Ausprobieren · Materialien: Papier/Papyrus/Pergament
- Sozialversicherung – Kranken-, Unfall- und Rentenversicherung für Arbeiter · Verfahren: Regeln, Führung, Recht, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Technische Hochschule – Hochschule für Ingenieure · Verfahren: Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament
- Vererbungsregeln an Erbsen – Merkmale werden nach festen Zahlenverhältnissen vererbt · Verfahren: Zucht und Auslese, Zählen und Rechnen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Samen
- Wetterdienst mit Telegraf – Messwerte vieler Orte werden täglich gemeldet · Verfahren: Mitteilung/Signal, Messen · Materialien: Kupfer, Papier/Papyrus/Pergament
- Zeitzonen – einheitliche Zonenzeit für Bahn und Telegraf · Verfahren: Regeln, Führung, Recht, Zählen und Rechnen · Materialien: —
- Zweiter Hauptsatz der Wärmelehre – Wärme fließt von selbst nur vom Warmen zum Kalten · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Öffentliche Bibliothek – kostenlose Bibliothek für alle · Verfahren: Bücher und Wissenssammlungen, Vorführen, Zusehen, Üben · Materialien: Papier/Papyrus/Pergament

**19 Moderne / Erster Weltkrieg**

- Allgemeine Relativitätstheorie – Schwerkraft als Krümmung von Raum und Zeit · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Arbeitslosenversicherung – Unterstützung bei Arbeitslosigkeit · Verfahren: Regeln, Führung, Recht, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Arbeitsstudien – Arbeitsabläufe werden vermessen und verbessert · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Bodenkarte – Böden werden kartiert und eingeteilt · Verfahren: Zeichen setzen/Einritzen, Messen · Materialien: Erde/Boden, Papier/Papyrus/Pergament
- Genkarte – Lage von Genen aus Kopplung bestimmt · Verfahren: Zucht und Auslese, Zählen und Rechnen · Materialien: Tier (wild; Nutztier ab 1.11)
- Haftpflichtversicherung für Autos – Schäden an Dritten werden versichert · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Industrienorm – einheitliche Maße für Papier, Schrauben und Teile · Verfahren: Regeln, Führung, Recht, Messen · Materialien: Papier/Papyrus/Pergament
- Licht- und Dunkelreaktion der Photosynthese – Photosynthese hat einen lichtabhängigen und einen temperaturabhängigen Teil · Verfahren: Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Sonnenlicht
- Quantenhypothese – Energie wird in Paketen abgegeben · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Schalenmodell des Atoms – Elektronen auf festen Bahnen erklären Spektrallinien · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Spezielle Relativitätstheorie – Lichtgeschwindigkeit ist für alle gleich; Masse ist Energie · Verfahren: Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Völkerbund – Staaten sollen Konflikte gemeinsam lösen · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Wiederentdeckung der Vererbungsregeln – Kreuzungen bestätigen die Erbsenregeln · Verfahren: Zucht und Auslese, Bücher und Wissenssammlungen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)

**20 Atomzeitalter**

- Allgemeine Erklärung der Menschenrechte – Rechte aller Menschen weltweit · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Europäische Wirtschaftsgemeinschaft – gemeinsamer Markt mehrerer Staaten · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Feuerwiderstandsklassen – Bauteile werden auf Brandverhalten geprüft · Verfahren: Regeln, Führung, Recht, Messen · Materialien: Mörtel/Beton
- Plattentektonik – Erdplatten bewegen sich, Ozeanböden wachsen · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Stein, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Rote Liste gefährdeter Arten – Verzeichnis bedrohter Tiere und Pflanzen · Verfahren: Beobachten und Ausprobieren, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Vereinte Nationen – Weltorganisation für Frieden und Zusammenarbeit · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Welthandelsabkommen – Zölle werden gemeinsam gesenkt · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Zwei Lichtsysteme der Photosynthese – zwei hintereinander geschaltete Lichtreaktionen · Verfahren: Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Sonnenlicht

**21 Informationszeitalter**

- Altpapierrecycling – aus altem Papier wird neues · Verfahren: Papier herstellen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Klimarahmenkonvention – Staaten vereinbaren, Treibhausgase zu begrenzen · Verfahren: Regeln, Führung, Recht, Messen · Materialien: —
- Ozonschutz-Abkommen – Verbot ozonschädlicher Stoffe · Verfahren: Regeln, Führung, Recht, Messen · Materialien: —
- Umweltverträglichkeitsprüfung – Großprojekte werden auf Umweltfolgen geprüft · Verfahren: Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament

**22 Digitalzeitalter**

- Freie Inhaltslizenzen – Werke dürfen unter Bedingungen frei genutzt werden · Verfahren: Regeln, Führung, Recht, Schreiben und Lesen · Materialien: —
- Klimaschutzabkommen mit Zielen – verbindliche Ziele für Treibhausgase · Verfahren: Regeln, Führung, Recht, Messen · Materialien: —
- Weltklimaabkommen – fast alle Staaten verpflichten sich zu Klimazielen · Verfahren: Regeln, Führung, Recht, Messen · Materialien: —
- Weltraum-Gravitationswellenforschung – Messung winziger Raumzeit-Schwingungen · Verfahren: Messen · Materialien: —

**23 Biotechnologie-Ära**

- Duftsignale zwischen Pflanzen – angegriffene Pflanzen warnen Nachbarn über Duftstoffe · Verfahren: Beobachten und Ausprobieren, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Klimaneutralitätsziel – Staaten wollen bis Mitte des Jahrhunderts netto null Emissionen · Verfahren: Regeln, Führung, Recht, Messen · Materialien: —
- Ökosystemleistungen bewerten – Nutzen von Wäldern und Mooren wird berechnet · Verfahren: Zählen und Rechnen, Regeln, Führung, Recht · Materialien: —

**24 Zukunft / Singularität**

- Klimawiederherstellung – CO₂ in der Luft sinkt zurück auf vorindustrielle Werte · Verfahren: Regeln, Führung, Recht, Säen, Pflegen, Ernten, Messen · Materialien: —

### Alpha 1.17 – Große Welt II: Weltkarte mit Regionen, Reisen, Wasserwege (27 neu)
Neue Grundlagen – Verfahren: Schwimmen/Auftrieb, Segeln; Materialien: —.


**1 Tierwelt**

- Treibholz als Schwimmhilfe – sich an treibendem Holz über Wasser halten · Verfahren: Schwimmen/Auftrieb · Materialien: Holz, Wasser

**3 Altsteinzeit**

- Floß – zusammengebundene Stämme tragen über Wasser · Verfahren: Binden mit Fasern, Schwimmen/Auftrieb · Materialien: Holz, Pflanzenfaser

**4 Mittelsteinzeit**

- Einbaum – ausgehöhlter Stamm als Boot · Verfahren: Schneiden/Schaben, Schwimmen/Auftrieb · Materialien: Holz

**6 Kupferzeit**

- Schilfboot – Bündel aus Schilf tragen Boot und Last · Verfahren: Binden mit Fasern, Schwimmen/Auftrieb · Materialien: Blätter/Pflanzengewebe, Schnur/Seil
- Segelboot – Mast und Segel nutzen den Wind · Verfahren: Segeln, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff

**7 Bronzezeit**

- Plankenboot – Planken mit Seilen vernäht · Verfahren: Binden mit Fasern, Schwimmen/Auftrieb · Materialien: Holz, Schnur/Seil
- Rahsegelschiff – großes Schiff mit Rahsegel und Ruderern · Verfahren: Segeln, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff, Schnur/Seil

**8 Eisenzeit**

- Pontonbrücke – Brücke auf verankerten Booten · Verfahren: Binden mit Fasern, Schwimmen/Auftrieb · Materialien: Holz, Schnur/Seil
- Ruderkriegsschiff mit Rammsporn – schnelles Schiff mit drei Ruderreihen und Sporn · Verfahren: Schwimmen/Auftrieb, Gemeinsames Bauen mit Plan · Materialien: Holz, Bronze

**9 Klassische Antike**

- Auftriebsprinzip – ein Körper verliert so viel Gewicht, wie das verdrängte Wasser wiegt · Verfahren: Schwimmen/Auftrieb, Messen · Materialien: Wasser
- Getreidefrachter – großes Frachtschiff für Getreide · Verfahren: Segeln, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff

**10 Spätantike**

- Lateinersegel – dreieckiges Segel erlaubt Fahrt näher am Wind · Verfahren: Segeln · Materialien: Textil/Stoff, Holz
- Schwimmendes Getreidemagazin – Getreideschiffe als bewegliche Speicher · Verfahren: Schwimmen/Auftrieb, Lagern · Materialien: Holz, Nahrung (Früchte, Pflanzenteile)

**11 Frühmittelalter**

- Hochseeschiff mit Rahsegel – offenes Schiff fährt über den Ozean · Verfahren: Segeln, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff, Schnur/Seil

**12 Hochmittelalter**

- Fährseil – Seil über den Fluss führt die Fähre · Verfahren: Binden mit Fasern, Schwimmen/Auftrieb · Materialien: Schnur/Seil, Holz
- Kogge – bauchiges Frachtschiff mit Heckruder und Rahsegel · Verfahren: Tragende Konstruktion, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff

**13 Spätmittelalter**

- Holk – größeres Frachtschiff als die Kogge · Verfahren: Tragende Konstruktion, Schwimmen/Auftrieb · Materialien: Holz, Textil/Stoff

**14 Renaissance**

- Gondel – flaches Ruderboot für Kanäle · Verfahren: Schwimmen/Auftrieb · Materialien: Holz
- Karacke – großes Hochseeschiff mit mehreren Masten · Verfahren: Segeln, Tragende Konstruktion · Materialien: Holz, Textil/Stoff
- Karavelle – wendiges Schiff mit Lateinersegeln für Entdeckungsfahrten · Verfahren: Segeln, Tragende Konstruktion · Materialien: Holz, Textil/Stoff
- Rettungsboje aus Kork – schwimmender Ring rettet Ertrinkende · Verfahren: Schwimmen/Auftrieb · Materialien: Rinde/Bast

**15 Zeitalter der Entdeckungen**

- Fleute – billiges Frachtschiff mit kleiner Mannschaft · Verfahren: Segeln, Tragende Konstruktion · Materialien: Holz, Textil/Stoff
- Galeone – großes, bewaffnetes Hochseeschiff · Verfahren: Segeln, Tragende Konstruktion · Materialien: Holz, Textil/Stoff
- Treckschute – Linienboot nach Fahrplan, vom Pferd gezogen · Verfahren: Schwimmen/Auftrieb, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**17 Industrielle Revolution**

- Heißluftballon – erwärmte Luft hebt eine Hülle mit Korb · Verfahren: Feuer unterhalten und nutzen, Schwimmen/Auftrieb · Materialien: Textil/Stoff, Holz
- Rettungsboot – unsinkbares Boot mit Auftriebskörpern · Verfahren: Schwimmen/Auftrieb · Materialien: Holz, Rinde/Bast

**18 Viktorianisches Zeitalter**

- Rettungsweste aus Kork – Weste hält Menschen über Wasser · Verfahren: Schwimmen/Auftrieb, Nähen · Materialien: Rinde/Bast, Textil/Stoff

### Alpha 1.18 – Mechanik II: Rad und Achse, Wagen, Winde, Getriebe (Prompt 12) (50 neu)
Neue Grundlagen – Verfahren: Rad und Achse, Winde/Flaschenzug, Gekoppelte Drehsysteme, Wagen bauen und ziehen; Materialien: —.


**4 Mittelsteinzeit**

- Rollen unter Lasten – runde Hölzer unter schweren Lasten · Verfahren: Rad und Achse · Materialien: Holz

**6 Kupferzeit**

- Scheibenrad – massives Rad aus Bohlen · Verfahren: Rad und Achse, Schneiden/Schaben · Materialien: Holz
- Wagen mit Scheibenrädern – vierrädriger Wagen von Ochsen gezogen · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**7 Bronzezeit**

- Speichenrad – leichtes Rad mit Speichen und Felge · Verfahren: Rad und Achse, Schneiden/Schaben · Materialien: Holz, Bronze
- Steinschlitten – Schlitten mit nassem Sand gleitet leichter · Verfahren: Rad und Achse · Materialien: Holz, Wasser
- Streitwagen – leichter Wagen mit Speichenrädern von Pferden gezogen · Verfahren: Wagen bauen und ziehen, Rad und Achse, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11), Bronze

**8 Eisenzeit**

- Belagerungsturm – fahrbarer Turm überragt die Mauer · Verfahren: Tragende Konstruktion, Wagen bauen und ziehen · Materialien: Holz, Haut/Leder
- Seilrolle – Rolle lenkt die Zugrichtung des Seils um · Verfahren: Rad und Achse, Winde/Flaschenzug · Materialien: Holz, Schnur/Seil

**9 Klassische Antike**

- Archimedische Schraube – drehende Schraube in einem Rohr hebt Wasser · Verfahren: Rad und Achse, Bewässern · Materialien: Holz, Wasser
- Flaschenzug – mehrere Rollen teilen die Last auf viele Seilstränge · Verfahren: Winde/Flaschenzug · Materialien: Holz, Schnur/Seil
- Hafenkran – Tretradkran entlädt Schiffe · Verfahren: Winde/Flaschenzug · Materialien: Holz, Schnur/Seil
- Kettenpumpe – umlaufende Kette mit Brettern hebt Wasser · Verfahren: Gekoppelte Drehsysteme, Bewässern · Materialien: Holz, Wasser
- Reihensämaschine – Röhren legen Samen in gleichmäßigen Reihen · Verfahren: Säen, Pflegen, Ernten, Wagen bauen und ziehen · Materialien: Holz, Samen
- Schneckengetriebe – Schnecke treibt ein Zahnrad mit großer Untersetzung · Verfahren: Gekoppelte Drehsysteme · Materialien: Bronze
- Schraube und Mutter – Gewinde wandelt Drehung in Längsbewegung · Verfahren: Gekoppelte Drehsysteme · Materialien: Bronze, Holz
- Schraubenpresse – Gewindespindel presst Trauben und Oliven · Verfahren: Gekoppelte Drehsysteme, Lösen/Extrahieren · Materialien: Holz
- Schubkarre – ein Rad trägt die Last, man schiebt nur noch · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Holz
- Soletiefbohrung – Schlagbohrung mit Seil holt Salzwasser aus großer Tiefe · Verfahren: Bohren, Winde/Flaschenzug · Materialien: Salz, Wasser, Holz
- Tretradkran – Menschen im Laufrad heben schwere Steine · Verfahren: Winde/Flaschenzug, Rad und Achse · Materialien: Holz, Schnur/Seil
- Wasseruhr mit Schwimmer – Schwimmer treibt einen Zeiger · Verfahren: Messen, Gekoppelte Drehsysteme · Materialien: Bronze, Wasser
- Wegmesser mit Zahnrädern – Wagenrad zählt über Zahnräder die zurückgelegte Strecke · Verfahren: Gekoppelte Drehsysteme, Messen · Materialien: Holz, Bronze
- Worfelmaschine mit Kurbel – Kurbel dreht einen Ventilator, der Spreu ausbläst · Verfahren: Gekoppelte Drehsysteme · Materialien: Holz
- Zahnrad – Zähne übertragen Drehbewegung zwischen Achsen · Verfahren: Gekoppelte Drehsysteme · Materialien: Bronze, Holz
- Zahnradgetriebe für Himmelsbewegungen – Räderwerk zeigt Sonne, Mond und Finsternisse · Verfahren: Gekoppelte Drehsysteme, Beobachten und Ausprobieren · Materialien: Bronze

**11 Frühmittelalter**

- Nockenwelle – Nocken wandeln Drehung in Hub · Verfahren: Gekoppelte Drehsysteme, Hebel · Materialien: Holz

**12 Hochmittelalter**

- Haspel – Seilwinde über dem Schacht hebt Erz und Wasser · Verfahren: Winde/Flaschenzug · Materialien: Holz, Schnur/Seil
- Musikautomat mit Stiftwalze – austauschbare Stifte steuern die Abfolge der Töne · Verfahren: Gekoppelte Drehsysteme, Klang erzeugen · Materialien: Holz, Bronze
- Schubkarre in Europa – Rad vorne, Last in der Mitte · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Holz
- Spinnrad – Rad treibt die Spindel über einen Riemen · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz, Schnur/Seil
- Steinbruchkran – Kran hebt Blöcke aus dem Bruch · Verfahren: Winde/Flaschenzug · Materialien: Holz, Schnur/Seil
- Treibriemen – umlaufender Riemen überträgt Drehung zwischen Rädern · Verfahren: Gekoppelte Drehsysteme · Materialien: Haut/Leder, Schnur/Seil
- Treträder für Kräne – Kräne an Baustellen von Kathedralen · Verfahren: Winde/Flaschenzug, Rad und Achse · Materialien: Holz

**13 Spätmittelalter**

- Lastenkran am Hafen – großer Tretradkran an Kais · Verfahren: Winde/Flaschenzug · Materialien: Holz, Schnur/Seil
- Pferdegöpel – Pferde im Kreis treiben eine Seiltrommel · Verfahren: Winde/Flaschenzug, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11), Schnur/Seil
- Wagenburg – Ring aus verketteten Wagen als Festung · Verfahren: Wagen bauen und ziehen, Konflikt und Verteidigung · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**14 Renaissance**

- Auslegerkran – drehbarer Ausleger setzt Lasten genau ab · Verfahren: Winde/Flaschenzug, Hebel · Materialien: Holz, Schnur/Seil
- Flügelspinnrad – Spinnen und Aufwickeln gleichzeitig · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz
- Ochsenwinde mit Wendegetriebe – Hebewerk hebt und senkt ohne Umspannen der Tiere · Verfahren: Winde/Flaschenzug, Gekoppelte Drehsysteme · Materialien: Holz, Tier (wild; Nutztier ab 1.11), Schnur/Seil
- Zirkel mit Feststellschraube – Zirkel hält eingestellte Maße · Verfahren: Gekoppelte Drehsysteme · Materialien: Messing

**15 Zeitalter der Entdeckungen**

- Bandwebstuhl – mehrere Bänder gleichzeitig · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz
- Kardanische Aufhängung – zwei Drehringe halten Kompass und Lampe trotz Seegang waagerecht · Verfahren: Rad und Achse · Materialien: Messing
- Mechanische Rechenmaschine – Zahnräder addieren mit Zehnerübertrag · Verfahren: Gekoppelte Drehsysteme, Zählen und Rechnen · Materialien: Messing
- Postkutschenlinie – feste Kutschenlinien für Reisende · Verfahren: Wagen bauen und ziehen, Regeln, Führung, Recht · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**16 Aufklärung**

- Grubenpferde und Holzschienen – Pferde ziehen Kohlewagen auf Holzbahnen · Verfahren: Wagen bauen und ziehen, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)
- Staffelwalzen-Rechenmaschine – Maschine multipliziert und dividiert · Verfahren: Gekoppelte Drehsysteme, Zählen und Rechnen · Materialien: Messing
- Weberei-Zug mit Lochkarten – gelochte Karten steuern das Muster · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Papier/Papyrus/Pergament, Holz

**17 Industrielle Revolution**

- Fliegende Ambulanz – leichte Wagen holen Verwundete schnell vom Feld · Verfahren: Wagen bauen und ziehen, Wunden versorgen · Materialien: Holz, Tier (wild; Nutztier ab 1.11)
- Lochkarten-Webstuhl – Lochkarten steuern jedes Muster automatisch · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz, Papier/Papyrus/Pergament
- Omnibus – Pferdewagen für viele Fahrgäste nach Fahrplan · Verfahren: Wagen bauen und ziehen, Regeln, Führung, Recht · Materialien: Holz, Tier (wild; Nutztier ab 1.11)

**19 Moderne / Erster Weltkrieg**

- Reißverschluss – ineinandergreifende Zähne verschließen Kleidung · Verfahren: Gekoppelte Drehsysteme · Materialien: Messing, Textil/Stoff

### Alpha 1.19 – Eisen und Stahl: Rennofen, Schmieden, Härten (199 neu)
Neue Grundlagen – Verfahren: Warmschmieden, Härten und Anlassen, Draht ziehen; Materialien: Eisen, Stahl.


**6 Kupferzeit**

- Kupferdraht – dünner Draht aus gehämmertem Kupfer · Verfahren: Kalt verformen (Hämmern), Draht ziehen · Materialien: Kupfer

**8 Eisenzeit**

- Abschrecken – glühender Stahl im Wasser wird hart · Verfahren: Härten und Anlassen · Materialien: Stahl, Wasser
- Aufkohlen – Eisen in Holzkohle glühen, Kohlenstoff macht es zu Stahl · Verfahren: Härten und Anlassen · Materialien: Eisen, Holzkohle
- Bügelschere – federnder Bügel öffnet die Klingen · Verfahren: Warmschmieden, Elastische Energie speichern · Materialien: Stahl
- Drehscheibe für Metall – Bogendrehbank für Metallgefäße · Verfahren: Drehen (Drehbank, Töpferscheibe) · Materialien: Holz, Eisen
- Eisenanker – Anker mit Flunken greift im Grund · Verfahren: Warmschmieden · Materialien: Eisen, Schnur/Seil
- Eisenaxt – harte, nachschärfbare Axt · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Eisen, Holz
- Eisenbeschlag am Spaten – Eisenkante macht den Holzspaten haltbar · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Eisenmesser – Messer mit Stahlschneide · Verfahren: Warmschmieden, Schleifen/Polieren · Materialien: Eisen, Holz
- Eisennagel – geschmiedete Nägel verbinden Holz · Verfahren: Warmschmieden · Materialien: Eisen
- Eisenpflugschar – Eisenspitze am Pflug bricht schwere Böden · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Eisenschwert – Schwert mit harter Schneide und zähem Kern · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Stahl
- Eisensichel – Sichel aus Eisen · Verfahren: Warmschmieden, Schleifen/Polieren · Materialien: Eisen
- Eiserne Lanzenspitze – geschmiedete Spitze mit Tülle · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Eiserne Säge – gezahntes Sägeblatt aus Eisen · Verfahren: Warmschmieden, Schneiden/Schaben · Materialien: Eisen
- Eiserner Amboss – schwere Eisenunterlage für die Schmiede · Verfahren: Warmschmieden · Materialien: Eisen
- Eiserner Radreifen – heiß aufgezogener Reifen hält die Felge zusammen · Verfahren: Warmschmieden, Rad und Achse · Materialien: Eisen, Holz
- Fass aus Dauben – gebogene Dauben mit Reifen ergeben ein dichtes Fass · Verfahren: Schneiden/Schaben, Warmschmieden · Materialien: Holz, Eisen
- Feile – Stahl mit gehauenen Rillen trägt Metall ab · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Stahl
- Feuerschweißen – zwei glühende Eisenteile durch Hämmern verbinden · Verfahren: Warmschmieden, Löten/Schweißen · Materialien: Eisen
- Gusseisen – höhere Ofentemperatur schmilzt Eisen vollständig · Verfahren: Verhütten, Gießen in eine Form · Materialien: Eisen, Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle
- Kettenglieder – geschmiedete Kettenglieder für Lasten · Verfahren: Warmschmieden · Materialien: Eisen
- Luppe ausschmieden – glühenden Eisenklumpen verdichten und Schlacke herauspressen · Verfahren: Warmschmieden · Materialien: Eisen
- Löffelbohrer – Bohrer mit löffelförmiger Spitze für Holz · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Scharnier – drehbare Verbindung für Türen · Verfahren: Warmschmieden, Rad und Achse · Materialien: Bronze, Eisen
- Schmiede als Werkstatt – feste Schmiede im Dorf · Verfahren: Siedlung, Vorräte, Arbeitsteilung · Materialien: Eisen
- Schmiedeeisen – zähes, schmiedbares Eisen · Verfahren: Warmschmieden · Materialien: Eisen
- Schmiedehammer – Hammer mit Eisenkopf · Verfahren: Warmschmieden, Binden mit Fasern · Materialien: Eisen, Holz
- Schmiedezange – Zange hält glühende Werkstücke · Verfahren: Warmschmieden · Materialien: Eisen
- Spitzhacke aus Eisen – spitze Hacke für Erz und Gestein · Verfahren: Warmschmieden · Materialien: Eisen, Holz

**9 Klassische Antike**

- Chirurgisches Besteck – Skalpell, Zange, Haken und Spekulum · Verfahren: Warmschmieden, Chirurgie · Materialien: Bronze, Eisen
- Hobel – Klinge in einem Holzkörper glättet Bretter · Verfahren: Schneiden/Schaben · Materialien: Holz, Eisen
- Hufschuh – Eisenschuh schützt Hufe auf Pflaster · Verfahren: Warmschmieden, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Haut/Leder
- Kettenhemd – Panzer aus verflochtenen Eisenringen · Verfahren: Warmschmieden, Körperhülle/Schutz · Materialien: Eisen
- Kurzschwert – kurze Stichwaffe für enge Formation · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Stahl
- Mähwagen – Kasten mit Zinken streift Ähren ab · Verfahren: Säen, Pflegen, Ernten, Wagen bauen und ziehen · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Schere mit Drehgelenk – zwei Klingen an einem Gelenk · Verfahren: Warmschmieden · Materialien: Stahl
- Schnellwaage – Laufgewicht am ungleichen Hebel wiegt große Lasten · Verfahren: Hebel, Messen · Materialien: Eisen, Holz
- Streichbrettpflug – gebogenes Brett wendet die Scholle · Verfahren: Säen, Pflegen, Ernten, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)
- Tiegelstahl – Eisen im geschlossenen Tiegel mit Kohlenstoff zu Stahl schmelzen · Verfahren: Schmelzen, Härten und Anlassen · Materialien: Eisen, Holzkohle, Keramik (gebrannter Ton)
- Torsionsgeschütz – verdrillte Sehnenbündel speichern große Energie · Verfahren: Elastische Energie speichern, Werfen/Schießen · Materialien: Holz, Sehne/Darm, Eisen
- Vorhängeschloss – Federn im Schloss sperren den Bügel · Verfahren: Warmschmieden, Elastische Energie speichern · Materialien: Eisen, Bronze
- Wurfspeer mit Eisenschaft – weicher Hals biegt sich beim Aufprall · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Zange mit Scharnier – Zangenbacken an einem Bolzen · Verfahren: Warmschmieden · Materialien: Eisen
- Zirkel – Spitzzirkel überträgt Maße · Verfahren: Warmschmieden · Materialien: Bronze

**10 Spätantike**

- Bleibeschwerter Wurfpfeil – Bleigewicht gibt dem Pfeil Wucht · Verfahren: Gießen in eine Form, Werfen/Schießen · Materialien: Blei, Eisen, Holz
- Kataphrakt – Reiter und Pferd vollständig gepanzert · Verfahren: Körperhülle/Schutz, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Tier (wild; Nutztier ab 1.11)
- Langschwert für Reiter – lange Klinge für den Kampf zu Pferd · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Stahl
- Steigbügel – Fußstütze gibt dem Reiter festen Halt · Verfahren: Warmschmieden, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Haut/Leder
- Wurfaxt – kurze Axt zum Werfen · Verfahren: Warmschmieden · Materialien: Eisen, Holz

**11 Frühmittelalter**

- Damaszierte Klinge – Schichten aus hartem und weichem Eisen verschweißt · Verfahren: Warmschmieden, Löten/Schweißen · Materialien: Eisen, Stahl
- Drachenschild – langer Schild schützt Reiter und Bein · Verfahren: Binden mit Fasern · Materialien: Holz, Haut/Leder, Eisen
- Egge – Zinkenrahmen zerkleinert Schollen und deckt Saat ab · Verfahren: Säen, Pflegen, Ernten · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Gekrümmter Säbel – gebogene Klinge für den Hieb vom Pferd · Verfahren: Warmschmieden, Härten und Anlassen · Materialien: Stahl
- Genageltes Hufeisen – Eisen schützt Hufe auf hartem und nassem Boden · Verfahren: Warmschmieden, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen
- Klinkerbau mit Kiel – überlappende Planken auf einem Kiel – seetüchtig und leicht · Verfahren: Tragende Konstruktion, Schwimmen/Auftrieb · Materialien: Holz, Eisen
- Panzerreiter mit eingelegter Lanze – Steigbügel erlauben den Stoß mit Pferdeschwung · Verfahren: Konflikt und Verteidigung, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)
- Schwerer Räderpflug – Pflug mit Rädern, Sech und Streichbrett wendet schwere Böden · Verfahren: Säen, Pflegen, Ernten, Wagen bauen und ziehen · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)

**12 Hochmittelalter**

- Armbrust mit Spannbügel – Fußbügel und Spanngürtel erleichtern das Spannen · Verfahren: Elastische Energie speichern, Hebel · Materialien: Holz, Stahl, Schnur/Seil
- Chirurgie-Lehrbuch mit Instrumenten – Hunderte Instrumente beschrieben und gezeichnet · Verfahren: Bücher und Wissenssammlungen, Chirurgie · Materialien: Papier/Papyrus/Pergament, Stahl
- Fallgitter – schweres Gitter senkt sich vor das Tor · Verfahren: Winde/Flaschenzug · Materialien: Eisen, Holz
- Heckruder am Achtersteven – Ruder hängt in Angeln am Heck großer Schiffe · Verfahren: Hebel, Rad und Achse · Materialien: Holz, Eisen
- Kurbelwelle – Welle mit Kröpfungen wandelt Drehung in Hin- und Herbewegung · Verfahren: Gekoppelte Drehsysteme · Materialien: Bronze, Eisen
- Lastwagen mit Langbaum – vierrädriger Wagen für schwere Fracht · Verfahren: Wagen bauen und ziehen, Rad und Achse · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Salzpfanne aus Eisen – große Eisenpfannen dampfen Sole ein · Verfahren: Garen/Kochen, Warmschmieden · Materialien: Eisen, Salz, Wasser
- Sense mit langem Blatt – lange Klinge mäht große Flächen · Verfahren: Warmschmieden · Materialien: Stahl, Holz
- Topfhelm – geschlossener Helm schützt den ganzen Kopf · Verfahren: Warmschmieden · Materialien: Eisen
- Wollkämme – Kämme richten die Fasern vor dem Spinnen · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Wundarzt – Handwerkschirurgen behandeln Wunden und Brüche · Verfahren: Chirurgie, Regeln, Führung, Recht · Materialien: Stahl

**13 Spätmittelalter**

- Armbrust mit Kurbelwinde – Winde spannt einen Stahlbogen · Verfahren: Elastische Energie speichern, Winde/Flaschenzug · Materialien: Stahl, Holz, Schnur/Seil
- Bohrwinde mit Kurbel – Kurbel dreht den Bohrer gleichmäßig · Verfahren: Bohren, Gekoppelte Drehsysteme · Materialien: Eisen, Holz
- Eisenguss in Formen – Gusseisen für Töpfe, Platten und Kugeln · Verfahren: Gießen in eine Form · Materialien: Eisen, Sand/Kies
- Frischfeuer – Gusseisen wird durch Luft entkohlt und schmiedbar · Verfahren: Oxidation, Warmschmieden · Materialien: Eisen, Holzkohle
- Gestellsäge – dünnes Blatt in gespanntem Rahmen · Verfahren: Schneiden/Schaben · Materialien: Eisen, Holz, Schnur/Seil
- Hellebarde – Stangenwaffe mit Beil, Spitze und Haken · Verfahren: Warmschmieden · Materialien: Stahl, Holz
- Langspieß – sehr lange Stangenwaffe gegen Reiter · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Plattenpanzer – Rüstung aus geformten Stahlplatten · Verfahren: Warmschmieden, Körperhülle/Schutz · Materialien: Stahl
- Schraubstock – Spindel klemmt Werkstücke fest · Verfahren: Gekoppelte Drehsysteme, Warmschmieden · Materialien: Eisen
- Stadtwaage – amtliche Waage für Handelsgüter · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Eisen, Holz

**14 Renaissance**

- Fahrbare Geschützlafette – Geschütz auf Rädern, schnell in Stellung zu bringen · Verfahren: Wagen bauen und ziehen, Rad und Achse · Materialien: Holz, Eisen
- Gelenkkette – gleiche Glieder mit Bolzen · Verfahren: Warmschmieden, Gekoppelte Drehsysteme · Materialien: Eisen
- Grubenhunt auf Holzschienen – Förderwagen läuft auf Bohlen mit Spurnagel · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Holz, Eisen
- Harnisch mit beweglichen Gelenken – Platten mit Schiebenieten folgen der Bewegung · Verfahren: Warmschmieden, Körperhülle/Schutz · Materialien: Stahl
- Kettentrieb – Kette überträgt Kraft zwischen Zahnrädern · Verfahren: Gekoppelte Drehsysteme · Materialien: Eisen
- Kutsche – leichter Personenwagen · Verfahren: Wagen bauen und ziehen, Rad und Achse · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Nähnadel aus Stahl – feine Nadeln aus Stahldraht · Verfahren: Draht ziehen, Schleifen/Polieren · Materialien: Stahl
- Schere für Tuch – große Bügelschere für Tuchmacher · Verfahren: Warmschmieden · Materialien: Stahl
- Schwungrad – schwere Scheibe glättet ungleichmäßige Antriebe · Verfahren: Rad und Achse · Materialien: Eisen, Holz
- Stecknadel – Nadeln mit Kopf in großen Mengen · Verfahren: Draht ziehen · Materialien: Messing
- Zahnstangenwinde – Kurbel treibt eine Zahnstange und hebt Lasten · Verfahren: Gekoppelte Drehsysteme · Materialien: Eisen

**15 Zeitalter der Entdeckungen**

- Geburtszange – Zange hilft bei schweren Geburten · Verfahren: Warmschmieden, Chirurgie · Materialien: Stahl
- Gewindeschneid-Drehbank – Leitspindel führt den Stahl entlang des Werkstücks · Verfahren: Drehen (Drehbank, Töpferscheibe), Gekoppelte Drehsysteme · Materialien: Eisen, Holz
- Mechanische Prothese – Hand mit Federn und Gelenken · Verfahren: Gekoppelte Drehsysteme, Chirurgie · Materialien: Eisen, Haut/Leder
- Münzspindelpresse – Schraubenpresse prägt Münzen gleichmäßig · Verfahren: Gekoppelte Drehsysteme, Schlagen · Materialien: Eisen
- Schlittschuh mit Eisenkufe – schmale Kufe gleitet auf Eis · Verfahren: Warmschmieden · Materialien: Eisen, Holz
- Strumpfwirkstuhl – Maschine wirkt Maschenreihen · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Eisen, Holz
- Zuckermühle mit Walzen – drei Walzen pressen Zuckerrohr · Verfahren: Gekoppelte Drehsysteme, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)

**16 Aufklärung**

- Bajonett – Klinge auf der Mündung einer Feuerwaffe · Verfahren: Warmschmieden · Materialien: Stahl
- Briefkasten – Briefe werden in einen Kasten eingeworfen · Verfahren: Regeln, Führung, Recht · Materialien: Eisen
- Drehbank mit Support – Werkzeughalter wird mechanisch geführt · Verfahren: Drehen (Drehbank, Töpferscheibe), Gekoppelte Drehsysteme · Materialien: Eisen
- Glaspresse – Glas wird in Formen gepresst · Verfahren: Glas schmelzen und formen, Gießen in eine Form · Materialien: Glas, Eisen
- Gussstahl aus dem Tiegel – Stahl wird im Tiegel geschmolzen und gleichmäßig · Verfahren: Schmelzen, Härten und Anlassen · Materialien: Stahl, Keramik (gebrannter Ton)
- Herdplatte aus Gusseisen – geschlossener Herd spart Brennholz · Verfahren: Gießen in eine Form, Feuer unterhalten und nutzen · Materialien: Eisen
- Kettenflaschenzug – Kettenzug für sehr schwere Lasten · Verfahren: Winde/Flaschenzug · Materialien: Eisen
- Leichter Eisenpflug – Pflug mit gegossenen Teilen braucht weniger Zugkraft · Verfahren: Säen, Pflegen, Ernten, Gießen in eine Form · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)
- Mechanischer Webstuhl-Entwurf – Webstuhl mit Antrieb über Kurbel · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz, Eisen
- Pferdehacke – Hacken zwischen den Reihen mit Pferdezug · Verfahren: Säen, Pflegen, Ernten · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)
- Saatmaschine mit Säschar – Säen in Reihen mit gleichmäßiger Tiefe · Verfahren: Säen, Pflegen, Ernten, Wagen bauen und ziehen · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Sparofen – Ofen mit Rauchzügen nutzt Wärme besser · Verfahren: Feuer unterhalten und nutzen · Materialien: Eisen, Ziegel
- Spezifische Wärme – Stoffe brauchen unterschiedlich viel Wärme für dieselbe Erwärmung · Verfahren: Messen · Materialien: Wasser, Eisen
- Spinnmaschine mit Walzen – Walzen ziehen das Garn vor dem Drehen aus · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Holz, Eisen
- Straßenschilder – Namen an Straßenecken · Verfahren: Zeichen setzen/Einritzen · Materialien: Holz, Eisen
- Zahnheilkunde-Lehrbuch – Zahnbehandlung als eigenes Fach · Verfahren: Chirurgie, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Stahl

**17 Industrielle Revolution**

- Achslager mit Fett – geschmierte Lager senken Reibung · Verfahren: Rad und Achse · Materialien: Eisen, Pflanzenöl/Fett
- Austauschbare Teile – genormte Teile passen ohne Nacharbeit · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Eisen
- Baumwollentkörnungsmaschine – Walze mit Haken trennt Fasern von Samen · Verfahren: Gekoppelte Drehsysteme · Materialien: Holz, Eisen
- Blattfeder – Federpaket fängt Stöße ab · Verfahren: Elastische Energie speichern · Materialien: Stahl
- Drahtseil – verdrillte Eisendrähte statt Hanfseil · Verfahren: Draht ziehen, Schnur/Seil drehen · Materialien: Eisen
- Drehbank mit Leitspindel und Wechselrädern – genaue Gewinde beliebiger Steigung · Verfahren: Drehen (Drehbank, Töpferscheibe), Gekoppelte Drehsysteme · Materialien: Eisen
- Drehschemel-Lenkung – Vorderachse dreht sich um einen Zapfen · Verfahren: Rad und Achse · Materialien: Holz, Eisen
- Dreschmaschine – Trommel drischt das Getreide · Verfahren: Gekoppelte Drehsysteme, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Holz, Eisen, Tier (wild; Nutztier ab 1.11)
- Fabrik – viele Maschinen an einem Antrieb unter einem Dach · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Regeln, Führung, Recht · Materialien: Ziegel, Eisen
- Feuerfeste Fabrik – Eisenträger und Ziegelgewölbe statt Holz · Verfahren: Tragende Konstruktion · Materialien: Eisen, Ziegel
- Fliehkraftregler – rotierende Kugeln regeln die Dampfzufuhr selbsttätig · Verfahren: Gekoppelte Drehsysteme, Hebel · Materialien: Eisen
- Fließfertigung von Seilrollenblöcken – Maschinenreihe fertigt Blöcke in Serie · Verfahren: Gekoppelte Drehsysteme, Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz, Eisen
- Fräsmaschine – rotierender Fräser formt Werkstücke · Verfahren: Schneiden/Schaben, Gekoppelte Drehsysteme · Materialien: Eisen, Stahl
- Gezogener Lauf – Drallzüge machen Geschosse stabil · Verfahren: Schneiden/Schaben · Materialien: Stahl
- Glashaus mit Eisenrippen – große, lichte Gewächshäuser · Verfahren: Tragende Konstruktion, Säen, Pflegen, Ernten · Materialien: Eisen, Glas, Pflanze (wild; Kulturpflanze ab 1.11)
- Gusseiserne Brücke – Brücke aus gegossenen Eisenbögen · Verfahren: Gießen in eine Form, Tragende Konstruktion · Materialien: Eisen
- Gusseiserne Säulen im Bau – schlanke Eisenstützen tragen Fabrikdecken · Verfahren: Gießen in eine Form, Tragende Konstruktion · Materialien: Eisen
- Kardiermaschine – Walzen mit Drahthäkchen ordnen Fasern · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Eisen, Holz
- Kettenhängebrücke – Fahrbahn hängt an Ketten aus Eisenstäben · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Eisen, Stein
- Konservendose – verzinntes Blech als unzerbrechlicher Behälter · Verfahren: Garen/Kochen, Löten/Schweißen · Materialien: Eisen, Zinn, Nahrung (Früchte, Pflanzenteile)
- Laufmaschine – Zweirad, mit den Füßen angetrieben · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Holz, Eisen
- Messschraube – Feingewinde misst auf Bruchteile eines Millimeters · Verfahren: Messen, Gekoppelte Drehsysteme · Materialien: Stahl, Messing
- Mähmaschine – Schneidwerk mäht Getreide mit Pferdezug · Verfahren: Wagen bauen und ziehen, Gekoppelte Drehsysteme · Materialien: Eisen, Holz, Tier (wild; Nutztier ab 1.11)
- Nähmaschine – Kettenstich mit Nadel und Greifer · Verfahren: Nähen, Gekoppelte Drehsysteme · Materialien: Eisen, Stahl
- Papiermaschine – endlose Papierbahn auf einem Sieb · Verfahren: Papier herstellen, Gekoppelte Drehsysteme · Materialien: Pflanzenfaser, Wasser, Eisen
- Pferdebahn – Pferde ziehen Wagen auf Schienen · Verfahren: Wagen bauen und ziehen, Tiere zähmen, füttern, Lasten tragen lassen · Materialien: Eisen, Tier (wild; Nutztier ab 1.11)
- Planetengetriebe – Zahnräder wandeln die Kolbenbewegung in Drehung · Verfahren: Gekoppelte Drehsysteme · Materialien: Eisen
- Präzisionswaage – Waage für Milligramm · Verfahren: Hebel, Messen · Materialien: Messing, Stahl
- Schiffsschraube – Schraube unter Wasser statt Schaufelrad · Verfahren: Rad und Achse, Schwimmen/Auftrieb · Materialien: Eisen, Messing
- Selbstspinnerei-Maschine – verbindet Walzen und Wagen – feines, festes Garn · Verfahren: Spinnen und Weben, Gekoppelte Drehsysteme · Materialien: Eisen, Holz
- Spinnmaschine mit acht Spindeln – eine Person spinnt viele Fäden gleichzeitig · Verfahren: Spinnen und Weben · Materialien: Holz, Eisen
- Stahlpflug – polierte Stahlschar bleibt in klebrigem Boden sauber · Verfahren: Warmschmieden, Säen, Pflegen, Ernten · Materialien: Stahl, Holz, Tier (wild; Nutztier ab 1.11)
- Stahlschreibfeder – Feder aus Stahl in Massenfertigung · Verfahren: Warmschmieden · Materialien: Stahl
- Tübbingausbau – gusseiserne Ringe dichten Schächte gegen Wasser · Verfahren: Gießen in eine Form, Grube/Tunnel mit Abstützung · Materialien: Eisen
- Ziegelpresse – Maschine presst Ziegel in Serie · Verfahren: Ziegel formen und brennen, Gekoppelte Drehsysteme · Materialien: Ton/Lehm, Eisen

**18 Viktorianisches Zeitalter**

- Aufzug mit Fangvorrichtung – Sperrklinken halten die Kabine bei Seilriss · Verfahren: Winde/Flaschenzug, Elastische Energie speichern · Materialien: Stahl, Schnur/Seil
- Ausgleichsgetriebe – Räder einer Achse drehen in Kurven verschieden schnell · Verfahren: Gekoppelte Drehsysteme · Materialien: Stahl
- Auslegerbrücke aus Stahl – Kragarme überspannen weite Meeresarme · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stahl
- Bessemer-Verfahren – Luft durch flüssiges Roheisen blasen macht in Minuten Stahl · Verfahren: Oxidation, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Eisen, Luft/Sauerstoff
- Bindemäher – Maschine mäht und bindet Garben · Verfahren: Gekoppelte Drehsysteme, Säen, Pflegen, Ernten · Materialien: Stahl, Schnur/Seil
- Drahtseil-Hängebrücke – Brücke an Kabeln aus vielen Stahldrähten · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stahl, Stein
- Drehturm für Geschütze – drehbarer Panzerturm · Verfahren: Rad und Achse · Materialien: Stahl
- Fachwerkturm aus Schmiedeeisen – sehr hoher, leichter Gitterturm · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Eisen
- Glashaus für Tropenpflanzen – große beheizte Palmenhäuser · Verfahren: Tragende Konstruktion, Feuer unterhalten und nutzen · Materialien: Stahl, Glas, Pflanze (wild; Kulturpflanze ab 1.11)
- Großbäckerei mit Maschinen – Teigknetmaschinen und Öfen · Verfahren: Gekoppelte Drehsysteme, Garen/Kochen · Materialien: Stahl, Samen
- Hochhaus – viele Stockwerke dank Stahlskelett und Aufzug · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stahl, Glas
- Kaufhaus – großes Geschäft mit festen Preisen · Verfahren: Tausch, Handel, Besitz · Materialien: Glas, Stahl
- Kondensmilch – eingedickte Milch in Dosen · Verfahren: Garen/Kochen, Trocknen/Konservieren · Materialien: Tier (wild; Nutztier ab 1.11), Eisen
- Konservenfabrik – Konserven in großen Mengen · Verfahren: Garen/Kochen, Siedlung, Vorräte, Arbeitsteilung · Materialien: Eisen, Nahrung (Früchte, Pflanzenteile)
- Kugellager – gehärtete Kugeln ersetzen Gleitreibung · Verfahren: Rad und Achse, Schleifen/Polieren · Materialien: Stahl
- Milchzentrifuge – Fliehkraft trennt Rahm von Milch · Verfahren: Rad und Achse · Materialien: Stahl
- Mähdrescher – mähen und dreschen in einem Arbeitsgang · Verfahren: Gekoppelte Drehsysteme, Säen, Pflegen, Ernten · Materialien: Stahl, Tier (wild; Nutztier ab 1.11)
- Normgewinde – einheitliche Gewindemaße · Verfahren: Regeln, Führung, Recht, Messen · Materialien: Stahl
- Phonograph – Nadel ritzt Schallwellen in eine Walze und spielt sie ab · Verfahren: Klang erzeugen · Materialien: Zinn, Stahl
- Registrierkasse – Kasse zeigt und speichert Beträge · Verfahren: Gekoppelte Drehsysteme, Zählen und Rechnen · Materialien: Stahl
- Revolverdrehbank – drehbarer Werkzeugkopf für schnelle Serien · Verfahren: Drehen (Drehbank, Töpferscheibe) · Materialien: Stahl
- Rundschleifmaschine – Kugeln und Wellen werden genau geschliffen · Verfahren: Schleifen/Polieren, Gekoppelte Drehsysteme · Materialien: Stahl, Sandstein/Schleifstein
- Schlafwagen – Betten im fahrenden Zug · Verfahren: Wagen bauen und ziehen · Materialien: Holz, Stahl
- Seismograph – Pendel zeichnet Erdbebenwellen auf · Verfahren: Messen · Materialien: Stahl, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Sprossenrad-Rechenmaschine – handliche Maschine für alle vier Grundrechenarten · Verfahren: Gekoppelte Drehsysteme, Zählen und Rechnen · Materialien: Stahl
- Stacheldraht – Draht mit Stacheln hält Vieh · Verfahren: Draht ziehen · Materialien: Stahl
- Stahlskelettbau – Stahlgerüst trägt das Gebäude, Wände tragen nicht mehr · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stahl
- Untergrundbahn – Bahn in Tunneln unter der Stadt · Verfahren: Grube/Tunnel mit Abstützung, Wagen bauen und ziehen · Materialien: Stahl, Ziegel
- Vorgefertigter Glas-Eisen-Bau – Hallen aus genormten Fertigteilen · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Eisen, Glas
- Weltausstellung – Länder zeigen ihre Technik · Verfahren: Vorführen, Zusehen, Üben, Tausch, Handel, Besitz · Materialien: Glas, Stahl
- Zahnradbahn – Zahnrad greift in eine Zahnstange am steilen Berg · Verfahren: Gekoppelte Drehsysteme, Wagen bauen und ziehen · Materialien: Stahl

**19 Moderne / Erster Weltkrieg**

- Autobahn – kreuzungsfreie Straße nur für Kraftfahrzeuge · Verfahren: Verdichten, Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Stahl
- Fertighaus – Häuser aus vorgefertigten Teilen · Verfahren: Tragende Konstruktion, Siedlung, Vorräte, Arbeitsteilung · Materialien: Holz, Stahl
- Fließband – Werkstück wandert, jeder Arbeiter macht einen Handgriff · Verfahren: Siedlung, Vorräte, Arbeitsteilung, Gekoppelte Drehsysteme · Materialien: Stahl
- Flughafen – Start- und Landebahnen mit Abfertigung · Verfahren: Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Stahl
- Flugzeugträger – Schiff mit Flugdeck · Verfahren: Schwimmen/Auftrieb, Gemeinsames Bauen mit Plan · Materialien: Stahl
- Grubenwehr mit Atemschutzgerät – Rettungstrupps mit Sauerstoffgeräten · Verfahren: Hygiene, Regeln, Führung, Recht · Materialien: Stahl, Luft/Sauerstoff
- Hängebrücke mit sehr großer Spannweite – Spannweite über einen Kilometer · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Stahl
- Raupenfahrzeug – Gleisketten verteilen das Gewicht auf weichem Boden · Verfahren: Rad und Achse, Wagen bauen und ziehen · Materialien: Stahl
- Schalenbau aus Beton – dünne, gekrümmte Betonschalen überdecken große Hallen · Verfahren: Tragende Konstruktion · Materialien: Mörtel/Beton, Stahl
- Supermarkt – Selbstbedienung mit Einkaufswagen · Verfahren: Tausch, Handel, Besitz · Materialien: Stahl, Glas

**20 Atomzeitalter**

- Dreipunkt-Sicherheitsgurt – Gurt hält Brust und Becken · Verfahren: Nähen · Materialien: Textil/Stoff, Stahl
- Erdbebensicheres Bauen – Bauten weichen Schwingungen elastisch aus · Verfahren: Tragende Konstruktion, Regeln, Führung, Recht · Materialien: Stahl, Mörtel/Beton, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Normcontainer – genormte Stahlkisten für Schiff, Bahn und Lkw · Verfahren: Lagern, Tausch, Handel, Besitz · Materialien: Stahl
- Plattenbau – Häuser aus vorgefertigten Betonplatten · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Stahl
- Sauerstoffblasstahl – reiner Sauerstoff macht Stahl in Minuten · Verfahren: Oxidation, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Stahl, Luft/Sauerstoff
- Sozialer Wohnungsbau – günstige Wohnungen in großer Zahl · Verfahren: Gemeinsames Bauen mit Plan, Siedlung, Vorräte, Arbeitsteilung · Materialien: Mörtel/Beton, Stahl
- Stranggießen – Stahl wird ohne Unterbrechung zu Strängen gegossen · Verfahren: Gießen in eine Form · Materialien: Stahl

**21 Informationszeitalter**

- Unterseetunnel zwischen Ländern – Eisenbahntunnel unter dem Meer · Verfahren: Grube/Tunnel mit Abstützung, Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Stahl

**22 Digitalzeitalter**

- Holz-Hochhaus – Brettsperrholz trägt mehrgeschossige Bauten · Verfahren: Tragende Konstruktion, Gemeinsames Bauen mit Plan · Materialien: Holz, Stahl

**24 Zukunft / Singularität**

- Unterwassersiedlung – dauerhaft bewohnte Station auf dem Meeresgrund · Verfahren: Tragende Konstruktion, Schwimmen/Auftrieb · Materialien: Stahl, Glas

### Alpha 1.20 – Strahlung und Elektrik (Prompt 12) (33 neu)
Neue Grundlagen – Verfahren: Gleichstromkreis, Elektromotor, Strahlungsquelle und Abschirmung; Materialien: Titan, Schwefel, Elektrische Quelle (Vorrat).


**16 Aufklärung**

- Blitzableiter – Metallstange leitet den Blitz sicher in die Erde · Verfahren: Gleichstromkreis · Materialien: Eisen, Kupfer
- Leiter und Nichtleiter – manche Stoffe leiten Elektrizität, andere nicht · Verfahren: Gleichstromkreis, Beobachten und Ausprobieren · Materialien: Kupfer, Schnur/Seil

**17 Industrielle Revolution**

- Brandmelder-Telegraf – Feuermeldestellen melden über Draht · Verfahren: Gleichstromkreis, Mitteilung/Signal · Materialien: Kupfer
- Gesetz für Strom, Spannung und Widerstand – Strom ist Spannung geteilt durch Widerstand · Verfahren: Gleichstromkreis, Messen · Materialien: Kupfer
- Thermoelement – Temperaturunterschied erzeugt eine Spannung · Verfahren: Gleichstromkreis, Messen · Materialien: Kupfer, Eisen

**18 Viktorianisches Zeitalter**

- Elektrische Lokomotive – Lokomotive mit Elektromotor · Verfahren: Elektromotor, Wagen bauen und ziehen · Materialien: Stahl, Kupfer
- Elektrische Straßenbahn – Straßenbahn mit Strom aus Oberleitung · Verfahren: Elektromotor, Wagen bauen und ziehen · Materialien: Stahl, Kupfer
- Elektrischer Heizer – Widerstandsdraht erzeugt Wärme · Verfahren: Gleichstromkreis · Materialien: Kupfer, Elektrische Quelle (Vorrat)
- Elektrisches Bügeleisen – Heizdraht im Bügeleisen · Verfahren: Gleichstromkreis · Materialien: Eisen, Kupfer
- Lochkarten-Zählmaschine – elektrische Kontakte zählen gelochte Karten · Verfahren: Gleichstromkreis, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament, Kupfer
- Schmelzsicherung – dünner Draht schmilzt bei Überlast · Verfahren: Gleichstromkreis · Materialien: Blei, Kupfer
- Streckenblock-Signale – nur ein Zug in jedem Streckenabschnitt · Verfahren: Gleichstromkreis, Regeln, Führung, Recht · Materialien: Eisen, Kupfer
- Stromzähler – misst den Stromverbrauch eines Haushalts · Verfahren: Messen, Gleichstromkreis · Materialien: Kupfer, Messing
- Unterseeboot – Boot taucht durch Fluten von Tanks · Verfahren: Schwimmen/Auftrieb, Elektromotor · Materialien: Stahl

**19 Moderne / Erster Weltkrieg**

- Elektrische Schreibmaschine – Motor unterstützt den Tastenanschlag · Verfahren: Elektromotor · Materialien: Stahl, Kupfer
- Elektrische Waschmaschine – Trommel wird von einem Motor bewegt · Verfahren: Elektromotor · Materialien: Stahl, Kupfer
- Elektroherd – Kochplatten mit Heizdraht · Verfahren: Gleichstromkreis · Materialien: Stahl, Kupfer
- Elektrostahl – Lichtbogenofen erschmilzt reinen Stahl · Verfahren: Schmelzen, Gleichstromkreis · Materialien: Stahl, Elektrische Quelle (Vorrat)
- Kreuzungsfreie Stadtbahn – Bahn auf eigenem Viadukt oder im Tunnel · Verfahren: Tragende Konstruktion, Elektromotor · Materialien: Stahl, Mörtel/Beton
- Luftseilbahn – Kabinen hängen an Tragseilen über Täler · Verfahren: Winde/Flaschenzug, Elektromotor · Materialien: Stahl, Schnur/Seil
- Mutationen durch Röntgenstrahlen – Strahlung erhöht die Mutationsrate · Verfahren: Strahlungsquelle und Abschirmung, Zucht und Auslese · Materialien: Tier (wild; Nutztier ab 1.11), Elektrische Quelle (Vorrat)
- Nebelkammer – Teilchenspuren werden als Nebelstreifen sichtbar · Verfahren: Strahlungsquelle und Abschirmung · Materialien: Glas, Wasser
- Neutron entdecken – ungeladenes Kernteilchen · Verfahren: Strahlungsquelle und Abschirmung, Beobachten und Ausprobieren, Messen · Materialien: —
- Oberleitungsbus – Bus mit Strom aus zwei Fahrdrähten · Verfahren: Elektromotor, Wagen bauen und ziehen · Materialien: Stahl, Kupfer
- Röntgenbeugung an Kristallen – Beugungsmuster zeigen die Anordnung der Atome · Verfahren: Strahlungsquelle und Abschirmung, Beobachten und Ausprobieren, Messen · Materialien: Stein, Elektrische Quelle (Vorrat)
- Schaufelradbagger – riesiger Bagger für den Tagebau · Verfahren: Graben/Abbauen im Gelände, Elektromotor · Materialien: Stahl, Kupfer
- Strahlentherapie – Strahlung zerstört Tumorgewebe · Verfahren: Strahlungsquelle und Abschirmung, Wunden versorgen · Materialien: Elektrische Quelle (Vorrat)

**20 Atomzeitalter**

- Hochgeschwindigkeitszug – Elektrozug auf eigener Trasse mit über 200 km/h · Verfahren: Elektromotor, Wagen bauen und ziehen · Materialien: Stahl, Kupfer
- Konservierung durch Bestrahlung – Strahlung tötet Keime in Lebensmitteln · Verfahren: Strahlungsquelle und Abschirmung · Materialien: Nahrung (Früchte, Pflanzenteile)
- Kreisberegnung – fahrbare Leitung dreht sich um einen Brunnen · Verfahren: Bewässern, Elektromotor · Materialien: Stahl, Wasser
- Tunnelvortrieb mit Schildmaschine – rotierender Bohrkopf und Schild bauen den Tunnel · Verfahren: Grube/Tunnel mit Abstützung, Elektromotor · Materialien: Stahl

**21 Informationszeitalter**

- Hochgeschwindigkeitsnetz – Netz von Strecken für 300 km/h · Verfahren: Elektromotor, Gemeinsames Bauen mit Plan · Materialien: Stahl, Kupfer

**24 Zukunft / Singularität**

- Energie aus Wurzelbakterien – Bakterien an Pflanzenwurzeln liefern geringe Ströme · Verfahren: Kompostieren/Zersetzen, Gleichstromkreis · Materialien: Mikroorganismen (Hefe, Bakterien), Erde/Boden

### Alpha 1.24 – Optik, Druck, Uhren und Navigation (98 neu)
Neue Grundlagen – Verfahren: Schwingung und Zeitmessung, Navigation, Optik, Drucken/Vervielfältigen; Materialien: —.


**9 Klassische Antike**

- Brennglas – gewölbtes Glas bündelt Sonnenlicht und entzündet Zunder · Verfahren: Optik · Materialien: Glas, Sonnenlicht
- Brennspiegel – Hohlspiegel bündelt Sonnenlicht · Verfahren: Optik · Materialien: Bronze, Sonnenlicht
- Vermessungsinstrument Dioptra – Visiergerät für Winkel und Höhen · Verfahren: Optik, Messen · Materialien: Bronze

**10 Spätantike**

- Seefahrtshandbuch – Beschreibung von Häfen, Küsten und Entfernungen · Verfahren: Bücher und Wissenssammlungen, Navigation · Materialien: Papier/Papyrus/Pergament

**11 Frühmittelalter**

- Blockdruck – ganze Seite in eine Holzplatte geschnitten und abgedruckt · Verfahren: Schneiden/Schaben, Drucken/Vervielfältigen · Materialien: Holz, Papier/Papyrus/Pergament, Tinte/Farbe
- Gedrucktes Buch – vollständiges gedrucktes Buch · Verfahren: Drucken/Vervielfältigen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Seekarte mit Windrichtungen – Karte mit Kursen zwischen Häfen · Verfahren: Zeichen setzen/Einritzen, Navigation · Materialien: Papier/Papyrus/Pergament

**12 Hochmittelalter**

- Bewegliche Lettern aus Ton – einzelne Schriftzeichen aus gebranntem Ton werden gesetzt · Verfahren: Ton brennen, Drucken/Vervielfältigen · Materialien: Ton/Lehm, Tinte/Farbe
- Experimentelle Optik – Licht verläuft geradlinig, Sehen entsteht durch einfallendes Licht · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Glas
- Lesestein – geschliffene Glaskugel vergrößert Schrift · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas
- Lochkamera – kleines Loch bildet die Außenwelt auf der Wand ab · Verfahren: Optik · Materialien: Holz

**13 Spätmittelalter**

- Brille – geschliffene Linsen gleichen Weitsichtigkeit aus · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas, Holz
- Federantrieb für Uhren – gespannte Stahlfeder ersetzt das Gewicht · Verfahren: Elastische Energie speichern, Schwingung und Zeitmessung · Materialien: Stahl
- Gleichlange Stunden – Tag und Nacht werden in gleich lange Stunden geteilt · Verfahren: Schwingung und Zeitmessung, Regeln, Führung, Recht · Materialien: —
- Holzschnitt-Bilddruck – Bilder werden aus Holz geschnitten und gedruckt · Verfahren: Schneiden/Schaben, Drucken/Vervielfältigen · Materialien: Holz, Papier/Papyrus/Pergament, Tinte/Farbe
- Lotsenwesen – ortskundige Lotsen führen Schiffe in den Hafen · Verfahren: Navigation, Regeln, Führung, Recht · Materialien: —
- Portolankarte – genaue Küstenkarte mit Kurslinien · Verfahren: Zeichen setzen/Einritzen, Navigation · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Räderuhr mit Spindelhemmung – Gewicht treibt Räder, die Hemmung teilt die Zeit in gleiche Schläge · Verfahren: Schwingung und Zeitmessung, Gekoppelte Drehsysteme · Materialien: Eisen
- Schnecke mit Kette – kegelige Trommel gleicht die nachlassende Federkraft aus · Verfahren: Gekoppelte Drehsysteme, Schwingung und Zeitmessung · Materialien: Stahl, Messing
- Spielkarten – gedruckte Karten für Spiele · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Turmuhr mit Schlagwerk – öffentliche Uhr schlägt die Stunden · Verfahren: Schwingung und Zeitmessung, Klang erzeugen · Materialien: Eisen, Bronze

**14 Renaissance**

- Bergwerksrecht in Büchern – gedruckte Bergordnungen · Verfahren: Regeln, Führung, Recht, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Breitenbestimmung mit Sonnentafeln – Mittagshöhe der Sonne und Tafeln ergeben die Breite · Verfahren: Navigation, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Brillenmacher – Handwerk schleift Gläser für verschiedene Augen · Verfahren: Optik, Siedlung, Vorräte, Arbeitsteilung · Materialien: Glas
- Buchdruck mit beweglichen Metalllettern – einzeln gegossene Buchstaben werden gesetzt, gedruckt und wiederverwendet · Verfahren: Gießen in eine Form, Drucken/Vervielfältigen · Materialien: Blei, Zinn, Papier/Papyrus/Pergament, Tinte/Farbe
- Druckerpresse – Spindelpresse drückt Papier gleichmäßig auf die Form · Verfahren: Gekoppelte Drehsysteme, Drucken/Vervielfältigen · Materialien: Holz, Eisen
- Ephemeriden – gedruckte Tafeln der Gestirnspositionen für Jahre im Voraus · Verfahren: Zählen und Rechnen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Feldchirurgie-Buch – Behandlung von Schuss- und Hiebwunden · Verfahren: Chirurgie, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Flugblatt – einseitig bedrucktes Blatt verbreitet Nachrichten schnell · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe
- Hausuhr mit Gewicht – Uhr für Wohnräume · Verfahren: Schwingung und Zeitmessung · Materialien: Eisen
- Jakobsstab – verschiebbarer Querstab misst Sternhöhen · Verfahren: Messen, Navigation · Materialien: Holz
- Kupferstich – Linien in Kupferplatte gestochen und gedruckt · Verfahren: Schneiden/Schaben, Drucken/Vervielfältigen · Materialien: Kupfer, Stahl, Tinte/Farbe
- Notendruck mit beweglichen Typen – Musik in großer Auflage · Verfahren: Drucken/Vervielfältigen, Klang erzeugen · Materialien: Blei, Papier/Papyrus/Pergament
- Rechenbuch für Kaufleute – gedruckte Anleitung zu Zinsen, Dreisatz und Buchführung · Verfahren: Zählen und Rechnen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Seeastrolabium – schweres Ringinstrument misst auf See die Sonnenhöhe · Verfahren: Messen, Navigation · Materialien: Messing
- Seemannshandbuch – gedruckte Segelanweisungen · Verfahren: Navigation, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Seitenzählung und Titelblatt – Bücher erhalten Titelblatt, Seitenzahlen und Register · Verfahren: Drucken/Vervielfältigen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Taschenuhr – kleine federgetriebene Uhr zum Tragen · Verfahren: Schwingung und Zeitmessung, Elastische Energie speichern · Materialien: Messing, Stahl
- Uhrmacherzunft – spezialisiertes Handwerk für Uhren · Verfahren: Schwingung und Zeitmessung, Regeln, Führung, Recht · Materialien: Messing
- Weltkarte mit neuen Kontinenten – gedruckte Weltkarte mit neu entdeckten Ländern · Verfahren: Zeichen setzen/Einritzen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Zentralperspektive – Raum auf der Fläche mit Fluchtpunkt darstellen · Verfahren: Zeichen setzen/Einritzen, Optik · Materialien: Papier/Papyrus/Pergament

**15 Zeitalter der Entdeckungen**

- Anatomie des Menschen in Büchern – großes, genau bebildertes Lehrbuch nach eigenen Sektionen · Verfahren: Chirurgie, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Druck von Seekarten auf Kupfer – genaue Karten in Auflage · Verfahren: Drucken/Vervielfältigen · Materialien: Kupfer, Papier/Papyrus/Pergament
- Fernrohr – zwei Linsen vergrößern ferne Gegenstände · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas
- Flugschrift – kurze Streitschrift für viele Leser · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Gleichmäßige Pendelschwingung – Schwingungsdauer hängt von der Länge, nicht vom Ausschlag ab · Verfahren: Messen, Schwingung und Zeitmessung · Materialien: Blei, Schnur/Seil
- Jupitermonde und Sonnenflecken entdecken – Fernrohrbeobachtungen widerlegen alte Annahmen · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Glas
- Kartenatlas in Buchform – Sammlung einheitlicher Karten · Verfahren: Zeichen setzen/Einritzen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Kräuterbuch mit naturgetreuen Holzschnitten – genaue Abbildungen machen Pflanzen sicher bestimmbar · Verfahren: Drucken/Vervielfältigen, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Lehrbuch des Bergbaus – umfassendes, bebildertes Werk über Bergbau und Hüttenwesen · Verfahren: Bücher und Wissenssammlungen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Logscheit mit Knotenleine – Fahrt wird an abgelaufenen Knoten pro Zeit gemessen · Verfahren: Messen, Navigation · Materialien: Holz, Schnur/Seil
- Mikroskop – Linsensystem vergrößert winzige Dinge · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas, Messing
- Rückstab – Sonnenhöhe messen, ohne in die Sonne zu blicken · Verfahren: Messen, Navigation · Materialien: Holz
- Wöchentliche Zeitung – regelmäßig erscheinende gedruckte Nachrichten · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Wörterbuch – alphabetisches Verzeichnis von Wörtern und Bedeutungen · Verfahren: Bücher und Wissenssammlungen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament

**16 Aufklärung**

- Achromatisches Objektiv – zwei Glassorten heben Farbfehler auf · Verfahren: Optik, Glas schmelzen und formen · Materialien: Glas
- Ankerhemmung – ankerförmige Hemmung mit kleinem Pendelausschlag · Verfahren: Schwingung und Zeitmessung · Materialien: Stahl
- Einlinsenmikroskop – winzige Glaskugel vergrößert über 200-fach · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas, Messing
- Enzyklopädie – umfassendes Nachschlagewerk mit Tafeln zu Handwerk und Technik · Verfahren: Bücher und Wissenssammlungen, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Fadenkreuz im Fernrohr – Fadenkreuz macht Winkelmessungen genau · Verfahren: Optik, Messen · Materialien: Glas, Pflanzenfaser
- Lichtgeschwindigkeit bestimmen – Verspätungen der Jupitermonde ergeben eine endliche Lichtgeschwindigkeit · Verfahren: Beobachten und Ausprobieren, Optik, Zählen und Rechnen · Materialien: —
- Längengradbestimmung – Zeitunterschied zum Heimathafen ergibt die Länge · Verfahren: Navigation, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Mikroorganismen entdecken – winzige Lebewesen in Wasser und Speichel · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Wasser, Glas
- Papiergeld – gedruckte Scheine als Zahlungsmittel · Verfahren: Drucken/Vervielfältigen, Tausch, Handel, Besitz · Materialien: Papier/Papyrus/Pergament
- Pendeluhr – Pendel als Taktgeber macht Uhren auf Sekunden genau · Verfahren: Schwingung und Zeitmessung · Materialien: Messing, Blei, Stahl
- Schiffschronometer – seetaugliche Präzisionsuhr bestimmt die geografische Länge · Verfahren: Schwingung und Zeitmessung, Navigation · Materialien: Messing, Stahl
- Sextant – Spiegel bringen Gestirn und Horizont zusammen · Verfahren: Optik, Messen · Materialien: Messing, Glas
- Spektrum des Lichts – Prisma zerlegt weißes Licht in Farben · Verfahren: Optik · Materialien: Glas, Sonnenlicht
- Spiegelteleskop – Hohlspiegel statt Linse vermeidet Farbsäume · Verfahren: Optik · Materialien: Bronze, Glas
- Tageszeitung – täglich erscheinende Zeitung · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Theodolit – Fernrohr misst Horizontal- und Höhenwinkel · Verfahren: Optik, Messen · Materialien: Messing, Glas
- Unruh mit Spiralfeder – schwingendes Rad mit Feder macht Taschenuhren genau · Verfahren: Schwingung und Zeitmessung, Elastische Energie speichern · Materialien: Stahl, Messing
- Wissenschaftliche Zeitschrift – regelmäßige Berichte über Versuche und Entdeckungen · Verfahren: Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Zellen entdecken – Kork besteht aus kleinen Kammern · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Rinde/Bast, Glas

**17 Industrielle Revolution**

- Briefmarke – aufgeklebte Marke zeigt bezahltes Porto · Verfahren: Drucken/Vervielfältigen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Gestufte Leuchtturmlinse – Ringlinse aus Stufen bündelt Licht weit hinaus · Verfahren: Optik · Materialien: Glas
- Optischer Telegraf – Zeigerstellungen werden von Turm zu Turm mit Fernrohren gelesen · Verfahren: Mitteilung/Signal, Optik · Materialien: Holz, Glas
- Zellkern entdecken – jede Pflanzenzelle enthält einen Kern · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Blätter/Pflanzengewebe, Glas
- Zweistärkenbrille – Gläser mit Fern- und Nahteil · Verfahren: Optik, Schleifen/Polieren · Materialien: Glas

**18 Viktorianisches Zeitalter**

- Befruchtung als Kernverschmelzung – Ei- und Samenzellkern verschmelzen · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Glas
- Fernschreiber – Telegraf druckt Buchstaben · Verfahren: Gleichstromkreis, Drucken/Vervielfältigen · Materialien: Kupfer, Eisen
- Handkamera für alle – einfache Kamera, Entwicklung beim Händler · Verfahren: Optik · Materialien: Holz, Glas
- Lichtgeschwindigkeit im Labor – Zahnrad- und Drehspiegelversuch messen das Licht · Verfahren: Optik, Messen · Materialien: Glas, Messing
- Nullmeridian – gemeinsamer Bezugsmeridian für Karten und Zeit · Verfahren: Regeln, Führung, Recht, Navigation · Materialien: —
- Postkarte – offene Karte zum günstigen Porto · Verfahren: Drucken/Vervielfältigen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament
- Rotationsdruckmaschine – Druck von der Rolle in sehr hoher Auflage · Verfahren: Drucken/Vervielfältigen, Gekoppelte Drehsysteme · Materialien: Stahl, Papier/Papyrus/Pergament
- Schreibmaschine – Tasten schlagen Typen auf Papier · Verfahren: Gekoppelte Drehsysteme, Drucken/Vervielfältigen · Materialien: Stahl
- Versandhandel mit Katalog – Bestellung nach Katalog, Lieferung per Post · Verfahren: Tausch, Handel, Besitz, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Zeilensetzmaschine – Tastatur gießt ganze Zeilen · Verfahren: Gießen in eine Form, Drucken/Vervielfältigen · Materialien: Blei, Stahl
- Zellteilung beobachten – Chromosomen teilen sich bei der Zellteilung · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Glas, Blätter/Pflanzengewebe
- Ölimmersions-Mikroskop – Öl zwischen Linse und Präparat erhöht die Auflösung · Verfahren: Optik · Materialien: Glas, Pflanzenöl/Fett

**19 Moderne / Erster Weltkrieg**

- Ausdehnung des Weltalls – ferne Galaxien entfernen sich · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Glas
- Kleinbildkamera – handliche Kamera mit Kinofilm · Verfahren: Optik, Gekoppelte Drehsysteme · Materialien: Stahl, Glas
- Kreiselkompass – schnell drehender Kreisel zeigt geografisch Nord · Verfahren: Elektromotor, Navigation · Materialien: Stahl, Kupfer
- Zeitungsfotografie im Rasterdruck – Fotos in Zeitungen durch Rasterpunkte · Verfahren: Drucken/Vervielfältigen, Optik · Materialien: Papier/Papyrus/Pergament, Tinte/Farbe

**20 Atomzeitalter**

- Holografie – räumliches Bild durch Lichtinterferenz · Verfahren: Optik · Materialien: Glas, Silber

**21 Informationszeitalter**

- Schlüssellochchirurgie – Operation durch kleine Schnitte mit Kamera · Verfahren: Chirurgie, Optik · Materialien: Glas, Stahl
- Verlustarme Glasfaser – Licht läuft kilometerweit durch dünne Fasern · Verfahren: Optik, Glas schmelzen und formen · Materialien: Glas

### Alpha 1.25 – Chemie und Baustoffe: Säuren und Laugen, Zement, Destillieren, Elektrolyse, Zink, Quecksilber (100 neu)
Neue Grundlagen – Verfahren: Zement/Beton herstellen, Chemische Umwandlung, Destillieren, Elektrolyse; Materialien: Zink, Quecksilber, Säuren und Laugen, Mineraldünger, Grundchemikalien.


**3 Altsteinzeit**

- Birkenpech – Birkenrinde unter Luftabschluss erhitzen, es entsteht ein Klebstoff · Verfahren: Feuer unterhalten und nutzen, Chemische Umwandlung · Materialien: Rinde/Bast

**7 Bronzezeit**

- Seife – Fett und Asche ergeben eine waschaktive Masse · Verfahren: Chemische Umwandlung · Materialien: Pflanzenöl/Fett, Salz
- Ägyptisch Blau – synthetisches blaues Pigment · Verfahren: Chemische Umwandlung, Ton brennen · Materialien: Kupfer, Sand/Kies, Kalk/Kalkstein

**9 Klassische Antike**

- Beton – Kalk mit Vulkanasche härtet auch unter Wasser · Verfahren: Zement/Beton herstellen, Kalk brennen/Mörtel · Materialien: Mörtel/Beton, Stein, Kalk/Kalkstein
- Messing – Kupfer mit Zinkdampf zu goldgelbem Messing · Verfahren: Legieren · Materialien: Kupfer, Zink, Messing
- Quecksilbergewinnung – Zinnober wird erhitzt, Quecksilber kondensiert · Verfahren: Verhütten · Materialien: Quecksilber, Erz (Kupfer-, Zinn-, Eisenerz)
- Seife aus Asche und Fett – Lauge aus Asche verseift Fett · Verfahren: Chemische Umwandlung · Materialien: Pflanzenöl/Fett, Säuren und Laugen

**10 Spätantike**

- Destillierhelm – Dampf kondensiert im Helm und tropft ab · Verfahren: Destillieren · Materialien: Keramik (gebrannter Ton), Glas, Wasser

**11 Frühmittelalter**

- Brandwaffe zur See – Brandflüssigkeit gegen Schiffe · Verfahren: Chemische Umwandlung, Konflikt und Verteidigung · Materialien: —
- Rosenwasser destillieren – Duft der Blüten wird abdestilliert · Verfahren: Destillieren · Materialien: Blätter/Pflanzengewebe, Wasser, Keramik (gebrannter Ton)
- Seifensieden – gewerbliche Seifenherstellung · Verfahren: Chemische Umwandlung, Garen/Kochen · Materialien: Pflanzenöl/Fett, Säuren und Laugen
- Teergewinnung – Holz unter Luftmangel erhitzen gibt Teer zum Abdichten · Verfahren: Holzkohle herstellen, Destillieren · Materialien: Holz

**12 Hochmittelalter**

- Destillierte Arznei – Kräuterauszüge durch Destillation · Verfahren: Destillieren, Wirkstoffe nutzen · Materialien: Blätter/Pflanzengewebe, Keramik (gebrannter Ton)
- Weingeist destillieren – Alkohol aus Wein als Lösemittel und Arznei · Verfahren: Gären/Fermentieren, Destillieren · Materialien: Nahrung (Früchte, Pflanzenteile), Mikroorganismen (Hefe, Bakterien), Keramik (gebrannter Ton)

**13 Spätmittelalter**

- Branntwein – destillierter Wein als Genussmittel · Verfahren: Destillieren · Materialien: Nahrung (Früchte, Pflanzenteile), Mikroorganismen (Hefe, Bakterien)
- Pottasche sieden – Holzasche wird ausgelaugt und eingedampft · Verfahren: Garen/Kochen, Lösen/Extrahieren · Materialien: Holz, Säuren und Laugen

**14 Renaissance**

- Destillierbuch – gedruckte Anleitung zur Destillation von Arzneien · Verfahren: Destillieren, Drucken/Vervielfältigen · Materialien: Papier/Papyrus/Pergament
- Druckerschwärze auf Ölbasis – haftet auf Metalllettern und trocknet fest · Verfahren: Chemische Umwandlung, Farbe und Pigment · Materialien: Pflanzenöl/Fett, Holzkohle
- Radierung – Säure ätzt die freigelegten Linien in die Platte · Verfahren: Chemische Umwandlung, Drucken/Vervielfältigen · Materialien: Kupfer, Säuren und Laugen, Wachs
- Spiegelglas mit Zinnfolie – Zinnfolie mit Quecksilber auf Glas – sehr klare Spiegel · Verfahren: Glas schmelzen und formen, Chemische Umwandlung · Materialien: Glas, Zinn, Quecksilber

**15 Zeitalter der Entdeckungen**

- Silbergewinnung mit Quecksilber – Silber verbindet sich mit Quecksilber und wird abgedampft · Verfahren: Chemische Umwandlung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Quecksilber, Silber

**16 Aufklärung**

- Kohlendioxid entdecken – „fixe Luft“ entsteht beim Kalkbrennen und Atmen · Verfahren: Chemische Umwandlung, Beobachten und Ausprobieren · Materialien: Kalk/Kalkstein, Säuren und Laugen
- Sauerstoff entdecken – ein Gas unterhält Verbrennung und Atmung besser als Luft · Verfahren: Chemische Umwandlung, Oxidation · Materialien: Quecksilber, Luft/Sauerstoff
- Schwefelsäure im Bleikammerverfahren – Grundchemikalie in großen Mengen · Verfahren: Chemische Umwandlung · Materialien: Schwefel, Blei, Säuren und Laugen
- Thermometer mit Skala – Quecksilber in Glasröhre mit festen Punkten · Verfahren: Messen · Materialien: Glas, Quecksilber
- Wasserstoff entdecken – „brennbare Luft“ aus Metall und Säure · Verfahren: Chemische Umwandlung · Materialien: Eisen, Säuren und Laugen
- Zinkdestillation – Zink verdampft im Ofen und wird kondensiert · Verfahren: Verhütten, Destillieren · Materialien: Zink, Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle

**17 Industrielle Revolution**

- Atomtheorie mit Massenverhältnissen – Elemente verbinden sich in festen Verhältnissen · Verfahren: Chemische Umwandlung, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Blattgrün isolieren – grüner Farbstoff der Blätter wird abgetrennt und benannt · Verfahren: Lösen/Extrahieren · Materialien: Blätter/Pflanzengewebe, Grundchemikalien
- Chemische Fachsprache – Namen nach Zusammensetzung statt Herkunft · Verfahren: Chemische Umwandlung, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Chlorbleiche – Bleichen in Stunden statt Wochen · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien, Textil/Stoff
- Chlorkalk – haltbares Bleich- und Desinfektionsmittel · Verfahren: Chemische Umwandlung · Materialien: Kalk/Kalkstein, Grundchemikalien
- Elektrolyse von Wasser – Strom zerlegt Wasser in Wasserstoff und Sauerstoff · Verfahren: Elektrolyse · Materialien: Wasser, Elektrische Quelle (Vorrat)
- Fotografie – Licht verändert Silbersalze, das Bild wird festgehalten · Verfahren: Optik, Chemische Umwandlung · Materialien: Glas, Silber, Grundchemikalien
- Galvanisieren – Metallschicht wird elektrisch abgeschieden · Verfahren: Elektrolyse · Materialien: Kupfer, Elektrische Quelle (Vorrat), Säuren und Laugen
- Guano als Dünger – Vogelmist aus Übersee düngt Felder · Verfahren: Tausch, Handel, Besitz, Säen, Pflegen, Ernten · Materialien: Mineraldünger
- Harnstoffsynthese – organischer Stoff aus anorganischen Ausgangsstoffen · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien
- Lithografie – Druck vom flachen Stein durch Abstoßung von Fett und Wasser · Verfahren: Chemische Umwandlung, Drucken/Vervielfältigen · Materialien: Stein, Pflanzenöl/Fett, Tinte/Farbe
- Massenerhaltung bei Reaktionen – bei Reaktionen geht keine Masse verloren · Verfahren: Chemische Umwandlung, Messen · Materialien: Quecksilber, Glas
- Negativ-Positiv-Verfahren – beliebig viele Abzüge von einem Negativ · Verfahren: Optik, Chemische Umwandlung · Materialien: Papier/Papyrus/Pergament, Silber
- Neue Metalle durch Elektrolyse – Natrium, Kalium und andere werden erstmals dargestellt · Verfahren: Elektrolyse · Materialien: Elektrische Quelle (Vorrat), Grundchemikalien
- Portlandzement – sehr fester Zement nach genauer Mischung · Verfahren: Zement/Beton herstellen · Materialien: Kalk/Kalkstein, Ton/Lehm
- Reibzündholz – Zündkopf entflammt durch Reibung · Verfahren: Feuer entzünden, Chemische Umwandlung · Materialien: Holz, Schwefel
- Wirkstoff aus Pflanzen isolieren – reine Wirkstoffe aus Heilpflanzen · Verfahren: Lösen/Extrahieren, Wirkstoffe nutzen · Materialien: Blätter/Pflanzengewebe, Grundchemikalien
- Zahnfüllung – Löcher in Zähnen werden gefüllt · Verfahren: Chirurgie · Materialien: Silber, Quecksilber

**18 Viktorianisches Zeitalter**

- Acetylsalicylsäure – Schmerzmittel abgeleitet aus Weidenrinde · Verfahren: Chemische Umwandlung, Wirkstoffe nutzen · Materialien: Grundchemikalien
- Antiseptische Wundbehandlung – keimtötende Mittel bei Operationen · Verfahren: Hygiene, Chirurgie · Materialien: Grundchemikalien
- Farbfotografie – drei Farbauszüge ergeben ein Farbbild · Verfahren: Optik, Chemische Umwandlung · Materialien: Glas, Silber
- Händedesinfektion – Waschen mit Chlorkalk senkt das Kindbettfieber · Verfahren: Hygiene · Materialien: Grundchemikalien, Wasser
- Kalidünger – Kalisalze aus Lagerstätten · Verfahren: Graben/Abbauen im Gelände, Säen, Pflegen, Ernten · Materialien: Mineraldünger
- Kunstseide – Faser aus aufgelöster Zellulose · Verfahren: Chemische Umwandlung, Spinnen und Weben · Materialien: Pflanzenfaser, Grundchemikalien
- Künstliches Indigo – Indigo ohne Pflanzen · Verfahren: Chemische Umwandlung, Farbe und Pigment · Materialien: Grundchemikalien
- Linoleum – Bodenbelag aus Leinöl und Kork · Verfahren: Chemische Umwandlung · Materialien: Pflanzenöl/Fett, Textil/Stoff
- Margarine – Speisefett aus Pflanzen- und Tierfett · Verfahren: Chemische Umwandlung · Materialien: Pflanzenöl/Fett
- Narkose – schmerzfreie Operationen durch Betäubung · Verfahren: Chirurgie · Materialien: Grundchemikalien
- Papier aus Holz – Holzschliff und Zellstoff ersetzen Lumpen · Verfahren: Papier herstellen, Chemische Umwandlung · Materialien: Holz, Grundchemikalien
- Periodensystem – Elemente nach Masse und Eigenschaften geordnet, Lücken sagen neue vorher · Verfahren: Chemische Umwandlung, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament
- Pflanzenschutz gegen Pilze – kupferhaltige Spritzbrühe schützt Reben · Verfahren: Chemische Umwandlung · Materialien: Kupfer, Kalk/Kalkstein, Wasser
- Stahlbeton – Stahleinlagen nehmen Zug auf, Beton den Druck · Verfahren: Zement/Beton herstellen, Tragende Konstruktion · Materialien: Stahl, Mörtel/Beton
- Stärkebildung im Blattgrün – im Licht entsteht Stärke in den grünen Körnchen der Zellen · Verfahren: Beobachten und Ausprobieren, Chemische Umwandlung · Materialien: Blätter/Pflanzengewebe, Sonnenlicht
- Superphosphat-Dünger – aufgeschlossenes Phosphat wirkt schnell · Verfahren: Chemische Umwandlung, Säen, Pflegen, Ernten · Materialien: Mineraldünger, Säuren und Laugen
- Thomas-Verfahren – basisches Futter entfernt Phosphor aus dem Eisen · Verfahren: Oxidation, Chemische Umwandlung · Materialien: Eisen, Kalk/Kalkstein
- Thomasmehl als Dünger – phosphathaltige Schlacke düngt Felder · Verfahren: Chemische Umwandlung, Säen, Pflegen, Ernten · Materialien: Mineraldünger
- Trinkwasserchlorung – Chlor tötet Keime im Trinkwasser · Verfahren: Hygiene, Chemische Umwandlung · Materialien: Grundchemikalien, Wasser
- Zellfreie Gärung – Gärung gelingt mit Presssaft ohne lebende Zellen · Verfahren: Gären/Fermentieren, Chemische Umwandlung · Materialien: Mikroorganismen (Hefe, Bakterien), Grundchemikalien

**19 Moderne / Erster Weltkrieg**

- Aufbau des Blattgrüns aufklären – Struktur des Chlorophylls mit Magnesium im Zentrum · Verfahren: Chemische Umwandlung · Materialien: Blätter/Pflanzengewebe, Grundchemikalien
- Pflanzenhormon Auxin – Wuchsstoff lässt Pflanzen zum Licht wachsen · Verfahren: Beobachten und Ausprobieren, Chemische Umwandlung · Materialien: Pflanze (wild; Kulturpflanze ab 1.11)
- Salpetersäure aus Ammoniak für Dünger – Ammoniak wird katalytisch zu Salpetersäure · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien
- Schaumflotation – Erzteilchen haften an Luftblasen und werden abgeschöpft · Verfahren: Chemische Umwandlung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Wasser, Grundchemikalien
- Schädlingsbekämpfung mit Mitteln – Mittel gegen Insekten an Pflanzen · Verfahren: Chemische Umwandlung, Säen, Pflegen, Ernten · Materialien: Grundchemikalien
- Spannbeton – vorgespannter Stahl macht Beton tragfähiger · Verfahren: Zement/Beton herstellen, Tragende Konstruktion · Materialien: Stahl, Mörtel/Beton
- Stickstoffdünger in Masse – künstlicher Stickstoffdünger ernährt Milliarden · Verfahren: Chemische Umwandlung, Säen, Pflegen, Ernten · Materialien: Mineraldünger
- Sulfonamide – erste synthetische Mittel gegen Bakterien · Verfahren: Chemische Umwandlung, Wirkstoffe nutzen · Materialien: Grundchemikalien
- Vitamine – Spurenstoffe in der Nahrung verhindern Mangelkrankheiten · Verfahren: Beobachten und Ausprobieren, Chemische Umwandlung · Materialien: Nahrung (Früchte, Pflanzenteile)

**20 Atomzeitalter**

- Calvin-Zyklus – markierter Kohlenstoff zeigt den Weg des CO₂ in Zucker · Verfahren: Strahlungsquelle und Abschirmung, Chemische Umwandlung · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Grundchemikalien
- Empfängnisverhütung mit Hormonen – Hormonpräparat verhindert Schwangerschaft · Verfahren: Wirkstoffe nutzen · Materialien: Grundchemikalien
- Grüne Revolution – Hochertragssorten, Dünger und Bewässerung vervielfachen die Ernten · Verfahren: Säen, Pflegen, Ernten, Bewässern · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mineraldünger, Wasser
- Hydrokultur – Pflanzen wachsen ohne Erde in Nährlösung · Verfahren: Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser, Mineraldünger
- Insektenvernichtungsmittel mit Langzeitwirkung – Mittel wirkt lange, reichert sich aber in Nahrungsketten an · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien
- Leichtbeton – poriger Beton mit guter Dämmung · Verfahren: Zement/Beton herstellen · Materialien: Mörtel/Beton
- Löschschaum – Schaum erstickt Flüssigkeitsbrände · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien, Wasser
- Papierchromatografie – Stoffgemische trennen sich beim Wandern auf Papier · Verfahren: Lösen/Extrahieren · Materialien: Papier/Papyrus/Pergament, Grundchemikalien
- Titanmetallurgie – Titan wird in größeren Mengen gewonnen · Verfahren: Verhütten, Chemische Umwandlung · Materialien: Titan, Grundchemikalien
- Umweltbewegung – öffentlicher Einsatz gegen Gift in der Umwelt · Verfahren: Regeln, Führung, Recht, Chemische Umwandlung · Materialien: —
- Unkrautvernichtungsmittel – Wirkstoffe töten bestimmte Pflanzen · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien

**21 Informationszeitalter**

- Antivirale Medikamente – Wirkstoffe hemmen die Vermehrung von Viren · Verfahren: Wirkstoffe nutzen · Materialien: Grundchemikalien
- Biodiesel – Kraftstoff aus Pflanzenöl · Verfahren: Chemische Umwandlung · Materialien: Pflanzenöl/Fett, Grundchemikalien
- Bioethanol als Kraftstoff – Alkohol aus Zuckerrohr treibt Autos an · Verfahren: Gären/Fermentieren, Destillieren · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien)
- Integrierter Pflanzenschutz – Nützlinge, Fruchtfolge und wenig Mittel kombiniert · Verfahren: Zucht und Auslese, Beobachten und Ausprobieren · Materialien: Tier (wild; Nutztier ab 1.11), Grundchemikalien
- Saatgutbeschichtung – Samen mit Schutz- und Nährstoffhülle · Verfahren: Chemische Umwandlung · Materialien: Samen, Grundchemikalien
- Struktur des Photosynthese-Reaktionszentrums – atomgenaue Struktur des Lichtsammelkomplexes · Verfahren: Beobachten und Ausprobieren, Chemische Umwandlung · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien)

**22 Digitalzeitalter**

- Kombinationstherapie gegen Viren – mehrere Wirkstoffe verhindern Resistenzen · Verfahren: Wirkstoffe nutzen · Materialien: Grundchemikalien
- Zielgerichtete Krebsmedikamente – Wirkstoff hemmt ein Eiweiß nur in Krebszellen · Verfahren: Wirkstoffe nutzen · Materialien: Grundchemikalien

**23 Biotechnologie-Ära**

- Kohlendioxid direkt aus der Luft filtern – Anlage entzieht der Luft CO₂ · Verfahren: Chemische Umwandlung · Materialien: Grundchemikalien, Luft/Sauerstoff
- Selbstheilender Beton – Bakterien schließen Risse mit Kalk · Verfahren: Zement/Beton herstellen, Kompostieren/Zersetzen · Materialien: Mörtel/Beton, Mikroorganismen (Hefe, Bakterien)
- Urban Mining – Rohstoffe aus Elektroschrott · Verfahren: Aufsammeln und Tragen, Chemische Umwandlung · Materialien: Kupfer, Gold

**24 Zukunft / Singularität**

- Klimaneutraler Zement – Zement ohne CO₂-Ausstoß · Verfahren: Zement/Beton herstellen, Chemische Umwandlung · Materialien: Mörtel/Beton, Grundchemikalien
- Ozeankalkung gegen Versauerung – Kalk gleicht die Versauerung der Meere aus · Verfahren: Chemische Umwandlung · Materialien: Kalk/Kalkstein, Wasser
- Superfeste Holzwerkstoffe – verdichtetes Holz fester als Stahl · Verfahren: Chemische Umwandlung · Materialien: Holz, Grundchemikalien
- Wasser aus Mondeis – Eis an den Polen liefert Wasser, Sauerstoff und Treibstoff · Verfahren: Graben/Abbauen im Gelände, Elektrolyse · Materialien: Wasser

### Alpha 1.26 – Wasser- und Windkraft, Hydraulik, Vakuum, Walzen (77 neu)
Neue Grundlagen – Verfahren: Walzen/Pressen, Wasserkraft, Windkraft, Druck und Vakuum, Hydraulik/Pneumatik; Materialien: —.


**9 Klassische Antike**

- Bleirohr – gebogenes Bleiblech als Wasserleitung · Verfahren: Gießen in eine Form, Walzen/Pressen · Materialien: Blei, Wasser
- Druckpumpe – Kolben und Ventile drücken Wasser in eine Leitung · Verfahren: Druck und Vakuum, Hydraulik/Pneumatik · Materialien: Bronze, Wasser
- Fensterglas – flaches gegossenes Glas für Fenster · Verfahren: Glas schmelzen und formen, Walzen/Pressen · Materialien: Glas
- Grubenwasserrad – Kette von Wasserrädern hebt Wasser aus tiefen Gruben · Verfahren: Wasserkraft, Grube/Tunnel mit Abstützung · Materialien: Holz, Wasser
- Hydraulischer Bergbau – aufgestautes Wasser spült Berge aus · Verfahren: Graben/Abbauen im Gelände, Wasserkraft · Materialien: Wasser, Erde/Boden
- Mühlenkaskade – viele Mühlen hintereinander am Hang · Verfahren: Wasserkraft, Gemeinsames Bauen mit Plan · Materialien: Stein, Holz, Wasser
- Noria – Strömung dreht ein Rad mit Gefäßen, das Wasser hebt · Verfahren: Wasserkraft, Bewässern · Materialien: Holz, Wasser
- Schleuse im Kanal – Tore halten Wasserstände für Schiffe · Verfahren: Gemeinsames Bauen mit Plan, Hydraulik/Pneumatik · Materialien: Holz, Stein, Wasser
- Wassergetriebener Blasebalg – Wasserrad treibt den Blasebalg · Verfahren: Wasserkraft, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Holz, Haut/Leder, Wasser
- Wassermühle – Wasserrad treibt über Zahnräder einen Mahlstein · Verfahren: Wasserkraft, Gekoppelte Drehsysteme · Materialien: Holz, Stein, Wasser
- Wasserorgel – Wasserdruck hält den Luftdruck für Pfeifen gleichmäßig · Verfahren: Hydraulik/Pneumatik, Klang erzeugen · Materialien: Bronze, Wasser, Luft/Sauerstoff

**10 Spätantike**

- Horizontales Wasserrad – Rad dreht sich waagrecht, Mühlstein sitzt direkt auf der Welle · Verfahren: Wasserkraft · Materialien: Holz, Wasser
- Schiffsmühle – Mühlrad zwischen verankerten Booten im Fluss · Verfahren: Wasserkraft, Schwimmen/Auftrieb · Materialien: Holz, Wasser
- Steinsäge mit Kurbel und Pleuel – Wasserrad treibt über Kurbel und Pleuelstangen Sägen · Verfahren: Wasserkraft, Gekoppelte Drehsysteme · Materialien: Eisen, Holz, Wasser
- Wassergetriebene Orgel in Kirchen – Orgel mit Blasebalg für große Räume · Verfahren: Hydraulik/Pneumatik, Klang erzeugen · Materialien: Bronze, Holz, Luft/Sauerstoff

**11 Frühmittelalter**

- Gezeitenmühle – aufgestautes Flutwasser treibt bei Ebbe das Mühlrad · Verfahren: Wasserkraft · Materialien: Holz, Stein, Wasser, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Walkmühle – Hämmer verdichten Wollstoff · Verfahren: Wasserkraft, Schlagen · Materialien: Holz, Wasser, Wolle/Fell
- Wasserrad-Hammerwerk – Nockenwelle hebt schwere Hämmer · Verfahren: Wasserkraft, Schlagen · Materialien: Holz, Eisen, Wasser
- Windmühle mit senkrechter Achse – Wind treibt Flügel um eine senkrechte Welle · Verfahren: Windkraft, Gekoppelte Drehsysteme · Materialien: Holz, Textil/Stoff

**12 Hochmittelalter**

- Astronomischer Uhrturm mit Hemmung – Wasserrad mit Hemmung treibt Himmelsmodell im festen Takt · Verfahren: Schwingung und Zeitmessung, Wasserkraft · Materialien: Holz, Bronze, Wasser
- Bockwindmühle – ganzes Mühlenhaus dreht sich auf einem Bock in den Wind · Verfahren: Windkraft, Gekoppelte Drehsysteme · Materialien: Holz, Textil/Stoff
- Deichsiel – Klappe lässt Wasser hinaus, aber keine Flut hinein · Verfahren: Hydraulik/Pneumatik · Materialien: Holz, Wasser
- Kammerschleuse – zwei Tore bilden eine Kammer, Schiffe werden gehoben oder gesenkt · Verfahren: Hydraulik/Pneumatik, Gemeinsames Bauen mit Plan · Materialien: Holz, Stein, Wasser
- Papiermühle – Wasserrad treibt Stampfer, die Lumpen zu Brei schlagen · Verfahren: Papier herstellen, Wasserkraft · Materialien: Pflanzenfaser, Wasser, Holz
- Pochwerk – Wasserrad treibt Stampfer, die Erz zerkleinern · Verfahren: Wasserkraft, Schlagen · Materialien: Holz, Eisen, Erz (Kupfer-, Zinn-, Eisenerz)
- Stadtbach und Mühlgraben – künstlicher Bach versorgt Mühlen und Gewerbe · Verfahren: Graben/Abbauen im Gelände, Wasserkraft · Materialien: Erde/Boden, Wasser
- Wassergetriebene Säge – Sägegatter schneidet Stämme zu Brettern · Verfahren: Wasserkraft, Gekoppelte Drehsysteme · Materialien: Eisen, Holz, Wasser
- Wasserhebemaschine mit Kurbelwelle – Tier oder Wasser treibt Kolbenpumpen über eine Kurbelwelle · Verfahren: Wasserkraft, Gekoppelte Drehsysteme, Druck und Vakuum · Materialien: Holz, Bronze, Wasser

**13 Spätmittelalter**

- Hochofen in Europa – wassergetriebene Bälge schmelzen Eisen flüssig · Verfahren: Verhütten, Luftzufuhr (Blasrohr, Blasebalg), Wasserkraft · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holzkohle, Stein
- Schleifmühle – Wasserrad dreht große Schleifsteine · Verfahren: Wasserkraft, Schleifen/Polieren · Materialien: Sandstein/Schleifstein, Wasser
- Schmelzhütte mit Wasserrad – Hütte mit wassergetriebenen Bälgen und Pochwerk · Verfahren: Wasserkraft, Verhütten · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Holz, Wasser
- Turmwindmühle – fester Turm, nur die Kappe dreht sich in den Wind · Verfahren: Windkraft, Gekoppelte Drehsysteme · Materialien: Stein, Holz, Textil/Stoff
- Wassergetriebener Drahtzug – Wasserrad zieht Draht durch Zieheisen · Verfahren: Draht ziehen, Wasserkraft · Materialien: Eisen, Messing, Wasser

**14 Renaissance**

- Hammerschmiede für Sensen – Sensen in Serie · Verfahren: Wasserkraft, Warmschmieden · Materialien: Stahl, Wasser
- Kunstgezeug – Wasserrad treibt Pumpensätze in tiefen Schächten · Verfahren: Wasserkraft, Druck und Vakuum · Materialien: Holz, Wasser, Eisen
- Stemmtor – zwei Torflügel stemmen sich gegen den Wasserdruck · Verfahren: Hydraulik/Pneumatik, Tragende Konstruktion · Materialien: Holz, Eisen, Wasser
- Wasserturm mit Pumpwerk – Pumpen heben Flusswasser in Türme, die Häuser versorgen · Verfahren: Wasserkraft, Druck und Vakuum · Materialien: Stein, Holz, Wasser

**15 Zeitalter der Entdeckungen**

- Entwässerungsmühle für Polder – Windmühle hebt Wasser aus eingedeichtem Land · Verfahren: Windkraft, Bewässern · Materialien: Holz, Wasser
- Feldgestänge – lange Gestänge übertragen Wasserkraft zu entfernten Schächten · Verfahren: Hebel, Wasserkraft · Materialien: Holz, Eisen, Wasser
- Feuerspritze – Druckpumpe auf Wagen spritzt Löschwasser · Verfahren: Druck und Vakuum, Hydraulik/Pneumatik · Materialien: Holz, Haut/Leder, Wasser
- Segelwagen – Wagen fährt mit Segeln am Strand · Verfahren: Windkraft, Wagen bauen und ziehen · Materialien: Holz, Textil/Stoff
- Walzprägewerk – Walzen prägen Münzen aus Blechstreifen · Verfahren: Walzen/Pressen, Gekoppelte Drehsysteme · Materialien: Stahl
- Windsägemühle – Windkraft treibt über eine Kurbelwelle Sägegatter · Verfahren: Windkraft, Gekoppelte Drehsysteme · Materialien: Holz, Eisen, Textil/Stoff

**16 Aufklärung**

- Barometer – Quecksilbersäule zeigt den Luftdruck · Verfahren: Druck und Vakuum, Messen · Materialien: Glas, Quecksilber
- Feuerwehrschlauch – genähter Schlauch bringt Wasser direkt ans Feuer · Verfahren: Nähen, Hydraulik/Pneumatik · Materialien: Haut/Leder, Wasser
- Gasgesetz für Druck und Volumen – Druck mal Volumen bleibt bei gleicher Temperatur gleich · Verfahren: Druck und Vakuum, Messen · Materialien: Glas, Quecksilber
- Geruchsverschluss – Wasser im gebogenen Rohr hält Gestank zurück · Verfahren: Hydraulik/Pneumatik, Hygiene · Materialien: Wasser, Blei
- Geschützbohrmaschine – Rohre werden massiv gegossen und ausgebohrt · Verfahren: Bohren, Wasserkraft · Materialien: Stahl, Bronze
- Heizung mit Warmwasser – warmes Wasser zirkuliert durch Rohre · Verfahren: Feuer unterhalten und nutzen, Hydraulik/Pneumatik · Materialien: Kupfer, Wasser
- Luftdruck-Versuch mit Halbkugeln – Pferde reißen leergepumpte Halbkugeln nicht auseinander · Verfahren: Druck und Vakuum · Materialien: Messing
- Spiegelglas gegossen – große gegossene und geschliffene Glasplatten · Verfahren: Glas schmelzen und formen, Walzen/Pressen · Materialien: Glas
- Taucherglocke mit Luftnachschub – Glocke wird mit Fässern voll Luft versorgt · Verfahren: Schwimmen/Auftrieb, Druck und Vakuum · Materialien: Holz, Blei, Luft/Sauerstoff
- Vakuumpumpe – Kolben pumpt Luft aus einem Gefäß · Verfahren: Druck und Vakuum · Materialien: Messing, Haut/Leder
- Wasserrad-Versuche mit Modell – Wirkungsgrad wird am Modell gemessen · Verfahren: Wasserkraft, Messen · Materialien: Holz, Wasser
- Windkessel – Luftpolster macht den Wasserstrahl gleichmäßig · Verfahren: Hydraulik/Pneumatik · Materialien: Kupfer, Luft/Sauerstoff
- Windrose zur Selbstausrichtung – kleines Hilfsrad dreht die Mühle in den Wind · Verfahren: Windkraft, Gekoppelte Drehsysteme · Materialien: Holz

**17 Industrielle Revolution**

- Gewalzte Eisenbahnschiene – lange schmiedeeiserne Schienen · Verfahren: Walzen/Pressen · Materialien: Eisen
- Spülklosett mit Ventil – Ventil und Geruchsverschluss · Verfahren: Hydraulik/Pneumatik, Hygiene · Materialien: Keramik (gebrannter Ton), Wasser, Messing
- Wassergetriebene Spinnmaschine – Walzen und Spindeln, angetrieben vom Wasserrad · Verfahren: Spinnen und Weben, Wasserkraft · Materialien: Holz, Eisen, Wasser
- Wasserleitung unter Druck – gusseiserne Rohre bringen Wasser in Häuser · Verfahren: Hydraulik/Pneumatik, Gemeinsames Bauen mit Plan · Materialien: Eisen, Wasser
- Zinkblech – gewalztes Zink für Dächer und Rinnen · Verfahren: Walzen/Pressen · Materialien: Zink

**18 Viktorianisches Zeitalter**

- Druckluftbremse – Druckluft bremst alle Wagen eines Zuges zugleich · Verfahren: Hydraulik/Pneumatik · Materialien: Stahl, Luft/Sauerstoff
- Elektron entdecken – Kathodenstrahlen bestehen aus winzigen geladenen Teilchen · Verfahren: Druck und Vakuum, Gleichstromkreis · Materialien: Glas, Elektrische Quelle (Vorrat)
- Pressluftbohrer – Druckluft schlägt den Bohrer im Tunnel · Verfahren: Bohren, Hydraulik/Pneumatik · Materialien: Stahl, Luft/Sauerstoff
- Röntgenstrahlen – unsichtbare Strahlen durchdringen Körper und schwärzen Fotoplatten · Verfahren: Strahlungsquelle und Abschirmung, Druck und Vakuum · Materialien: Glas, Elektrische Quelle (Vorrat)
- Sprinkleranlage – Düsen öffnen bei Hitze selbsttätig und löschen · Verfahren: Hydraulik/Pneumatik · Materialien: Kupfer, Wasser
- Staubsauger mit Handpumpe – Unterdruck saugt Staub auf · Verfahren: Druck und Vakuum · Materialien: Holz, Haut/Leder
- Tragbarer Feuerlöscher – Behälter mit Druck löscht kleine Brände · Verfahren: Hydraulik/Pneumatik, Chemische Umwandlung · Materialien: Kupfer, Wasser, Grundchemikalien
- Wellpappe – gewellte Lage macht Pappe stabil · Verfahren: Papier herstellen, Walzen/Pressen · Materialien: Papier/Papyrus/Pergament
- Zentralheizung mit Heizkörpern – Kessel versorgt Heizkörper in allen Räumen · Verfahren: Feuer unterhalten und nutzen, Hydraulik/Pneumatik · Materialien: Eisen, Wasser

**19 Moderne / Erster Weltkrieg**

- Eiserne Lunge – Unterdruck hilft beim Atmen · Verfahren: Druck und Vakuum, Elektromotor · Materialien: Stahl
- Elektrischer Staubsauger – Gebläse saugt Staub ab · Verfahren: Elektromotor, Druck und Vakuum · Materialien: Stahl, Kupfer
- Kugelschreiber – Kugel verteilt zähe Paste · Verfahren: Hydraulik/Pneumatik · Materialien: Messing, Tinte/Farbe
- Stahlhelm – gepresster Helm gegen Splitter · Verfahren: Walzen/Pressen · Materialien: Stahl

**20 Atomzeitalter**

- Sonnenwärmekollektor – Sonne erwärmt Wasser in dunklen Rohren · Verfahren: Optik, Hydraulik/Pneumatik · Materialien: Kupfer, Glas, Sonnenlicht

**22 Digitalzeitalter**

- Wasserstrahlschneiden – Hochdruckwasser mit Sand schneidet fast alles · Verfahren: Hydraulik/Pneumatik, Schneiden/Schaben · Materialien: Wasser, Sand/Kies

**24 Zukunft / Singularität**

- Thermischer Speicher für ganze Städte – saisonale Wärmespeicher für Sommer- und Winterwärme · Verfahren: Lagern, Hydraulik/Pneumatik, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stein, Wasser

### Alpha 1.27 – Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas (110 neu)
Neue Grundlagen – Verfahren: Dampfkraft, Verbrennungsmotor, Turbine, Kältetechnik; Materialien: Steinkohle/Koks, Erdöl und Treibstoffe, Brenngas (Erdgas, Wasserstoff), Wasserstoff, Helium/Edelgase.


**9 Klassische Antike**

- Erdgas mit Bambusrohren – Erdgas aus Bohrlöchern wird in Rohren zum Salzsieden geleitet · Verfahren: Bohren, Feuer unterhalten und nutzen · Materialien: Brenngas (Erdgas, Wasserstoff), Holz
- Heronsball – Dampfstrahlen drehen eine Kugel – erste Dampfdrehung · Verfahren: Dampfkraft · Materialien: Bronze, Wasser
- Kohle als Brennstoff – Steinkohle wird gegraben und verbrannt · Verfahren: Graben/Abbauen im Gelände, Feuer unterhalten und nutzen · Materialien: Steinkohle/Koks
- Tempeltürautomat – Wärme bewegt Wasser und öffnet Türen · Verfahren: Dampfkraft, Winde/Flaschenzug · Materialien: Bronze, Wasser

**12 Hochmittelalter**

- Steinkohleabbau in Gruben – Kohle wird in Gruben gefördert · Verfahren: Grube/Tunnel mit Abstützung, Graben/Abbauen im Gelände · Materialien: Steinkohle/Koks

**15 Zeitalter der Entdeckungen**

- Kohleheizung in Städten – Steinkohle ersetzt knappes Holz · Verfahren: Feuer unterhalten und nutzen · Materialien: Steinkohle/Koks

**16 Aufklärung**

- Atmosphärische Dampfmaschine – Luftdruck drückt den Kolben nach unten, wenn Dampf im Zylinder kondensiert · Verfahren: Dampfkraft, Druck und Vakuum · Materialien: Eisen, Messing, Steinkohle/Koks
- Dampfkochtopf – Druck hebt den Siedepunkt, Knochen werden weich · Verfahren: Dampfkraft, Garen/Kochen · Materialien: Eisen, Wasser
- Dampfpumpe – kondensierender Dampf saugt Wasser aus Gruben · Verfahren: Dampfkraft, Druck und Vakuum · Materialien: Eisen, Wasser
- Kohleabbau mit Dampfpumpen – Dampfmaschinen halten tiefe Gruben trocken · Verfahren: Dampfkraft, Grube/Tunnel mit Abstützung · Materialien: Steinkohle/Koks, Wasser
- Kokshochofen – Koks statt Holzkohle befeuert den Hochofen · Verfahren: Verhütten, Holzkohle herstellen · Materialien: Steinkohle/Koks, Erz (Kupfer-, Zinn-, Eisenerz)
- Sicherheitsventil – Gewicht öffnet das Ventil, bevor der Kessel platzt · Verfahren: Hydraulik/Pneumatik, Dampfkraft · Materialien: Messing, Blei

**17 Industrielle Revolution**

- Bohrwerk für Zylinder – genau runde Zylinder für Dampfmaschinen · Verfahren: Bohren, Dampfkraft · Materialien: Eisen
- Dampfdruckdiagramm – Schreibstift zeichnet Druck über Kolbenweg · Verfahren: Messen, Dampfkraft · Materialien: Papier/Papyrus/Pergament, Messing
- Dampffördermaschine – Dampfmaschine zieht Förderkörbe aus dem Schacht · Verfahren: Dampfkraft, Winde/Flaschenzug · Materialien: Eisen, Steinkohle/Koks
- Dampfgetriebene Druckerei für Zeitungen – Zeitungen in großer Auflage · Verfahren: Drucken/Vervielfältigen, Dampfkraft · Materialien: Eisen, Papier/Papyrus/Pergament
- Dampfhammer – dampfgehobener Hammer für sehr große Schmiedestücke · Verfahren: Dampfkraft, Warmschmieden · Materialien: Eisen, Steinkohle/Koks
- Dampflokomotive – Dampfmaschine auf Rädern zieht Wagen auf Schienen · Verfahren: Dampfkraft, Wagen bauen und ziehen, Rad und Achse · Materialien: Eisen, Steinkohle/Koks, Wasser
- Dampfmaschine mit getrenntem Kondensator – Kondensation außerhalb des Zylinders spart den größten Teil des Brennstoffs · Verfahren: Dampfkraft, Druck und Vakuum · Materialien: Eisen, Messing, Steinkohle/Koks
- Dampfschiff – Schaufelräder treiben das Schiff · Verfahren: Dampfkraft, Schwimmen/Auftrieb · Materialien: Eisen, Holz, Steinkohle/Koks
- Dampfwagen – dampfgetriebenes Straßenfahrzeug · Verfahren: Dampfkraft, Wagen bauen und ziehen · Materialien: Eisen, Holz, Steinkohle/Koks
- Doppelt wirkende Dampfmaschine – Dampf drückt den Kolben in beide Richtungen · Verfahren: Dampfkraft, Gekoppelte Drehsysteme · Materialien: Eisen, Steinkohle/Koks
- Eisenbahn – öffentliche Strecke mit Lokomotiven nach Fahrplan · Verfahren: Dampfkraft, Wagen bauen und ziehen, Gemeinsames Bauen mit Plan · Materialien: Eisen, Holz, Steinkohle/Koks
- Feuerwehr mit Dampfspritze – Dampfmaschine treibt die Löschpumpe · Verfahren: Dampfkraft, Hydraulik/Pneumatik · Materialien: Eisen, Wasser, Steinkohle/Koks
- Gasballon – leichtes Gas trägt den Ballon · Verfahren: Schwimmen/Auftrieb · Materialien: Textil/Stoff, Wasserstoff
- Gasbeleuchtung – Gas aus Kohle wird in Leitungen verteilt und verbrannt · Verfahren: Chemische Umwandlung, Licht durch Flamme · Materialien: Steinkohle/Koks, Brenngas (Erdgas, Wasserstoff), Eisen
- Gaswerk – Kohle wird entgast, Gas im Behälter gespeichert · Verfahren: Holzkohle herstellen, Chemische Umwandlung · Materialien: Steinkohle/Koks, Eisen
- Gaszähler – misst den Gasverbrauch eines Haushalts · Verfahren: Messen · Materialien: Messing, Brenngas (Erdgas, Wasserstoff)
- Heißwind im Hochofen – vorgewärmte Luft spart Koks · Verfahren: Luftzufuhr (Blasrohr, Blasebalg), Feuer unterhalten und nutzen · Materialien: Eisen, Steinkohle/Koks, Luft/Sauerstoff
- Hobelmaschine – ebene Flächen werden maschinell gehobelt · Verfahren: Schneiden/Schaben, Dampfkraft · Materialien: Eisen
- Hochdruckdampfmaschine – hoher Dampfdruck ohne Kondensator, klein und leicht · Verfahren: Dampfkraft · Materialien: Eisen, Steinkohle/Koks
- Kompressions-Kältemaschine (Entwurf) – geschlossener Kreislauf mit Verdichter · Verfahren: Kältetechnik · Materialien: Eisen, Grundchemikalien
- Kreisprozess-Theorie – der Wirkungsgrad hängt vom Temperaturunterschied ab · Verfahren: Dampfkraft, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Mechanischer Webstuhl – Weben ohne Handarbeit · Verfahren: Spinnen und Weben, Dampfkraft · Materialien: Eisen, Holz
- Puddelverfahren – Roheisen wird im Flammofen umgerührt und entkohlt · Verfahren: Oxidation, Warmschmieden · Materialien: Eisen, Steinkohle/Koks
- Rübenzuckerfabrik – Zucker aus Rüben in industriellem Maßstab · Verfahren: Lösen/Extrahieren, Garen/Kochen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Steinkohle/Koks
- Schnellpresse – Zylinder statt Tiegel – viel schnellerer Druck · Verfahren: Drucken/Vervielfältigen, Dampfkraft · Materialien: Eisen, Papier/Papyrus/Pergament
- Sodaherstellung – Soda aus Kochsalz für Glas und Seife · Verfahren: Chemische Umwandlung · Materialien: Salz, Säuren und Laugen, Steinkohle/Koks
- Walzwerk mit Kaliberwalzen – profilierte Walzen formen Stäbe und Schienen · Verfahren: Walzen/Pressen, Dampfkraft · Materialien: Eisen, Steinkohle/Koks
- Wasserturbine – Strömung durch gekrümmte Schaufeln – viel besser als das Wasserrad · Verfahren: Wasserkraft, Turbine · Materialien: Eisen, Wasser
- Zementherstellung im Ofen – gebrannter und gemahlener Zement · Verfahren: Zement/Beton herstellen · Materialien: Kalk/Kalkstein, Ton/Lehm, Steinkohle/Koks

**18 Viktorianisches Zeitalter**

- Asphaltstraße – glatte, staubfreie Fahrbahn · Verfahren: Verdichten · Materialien: Erdöl und Treibstoffe, Sand/Kies
- Bunsenbrenner – Gas und Luft gemischt ergeben eine heiße, rußfreie Flamme · Verfahren: Feuer unterhalten und nutzen, Luftzufuhr (Blasrohr, Blasebalg) · Materialien: Messing, Brenngas (Erdgas, Wasserstoff)
- Dampfpflug – Dampfmaschinen ziehen Pflüge mit Seilen · Verfahren: Dampfkraft, Säen, Pflegen, Ernten · Materialien: Stahl, Steinkohle/Koks
- Dampfturbine – Dampf strömt durch Schaufelräder · Verfahren: Turbine, Dampfkraft · Materialien: Stahl, Steinkohle/Koks
- Dieselmotor – Selbstzündung durch hohe Verdichtung · Verfahren: Verbrennungsmotor · Materialien: Stahl, Erdöl und Treibstoffe
- Eisenrumpf-Dampfer – großer Dampfer mit Eisenrumpf · Verfahren: Dampfkraft, Schwimmen/Auftrieb · Materialien: Eisen, Steinkohle/Koks
- Erdölbohrung – Bohrung fördert Erdöl aus der Tiefe · Verfahren: Bohren, Winde/Flaschenzug · Materialien: Erdöl und Treibstoffe, Stahl
- Erdölraffinerie – Rohöl wird in Lampenöl und andere Teile getrennt · Verfahren: Destillieren · Materialien: Erdöl und Treibstoffe, Stahl
- Freistrahlturbine – Wasserstrahl trifft Becherschaufeln · Verfahren: Turbine · Materialien: Stahl, Wasser
- Gasherd – Kochen mit regelbarer Gasflamme · Verfahren: Feuer unterhalten und nutzen · Materialien: Eisen, Brenngas (Erdgas, Wasserstoff)
- Gasmotor – Gas verbrennt im Zylinder und treibt den Kolben · Verfahren: Verbrennungsmotor · Materialien: Eisen, Brenngas (Erdgas, Wasserstoff)
- Gaswarmwasserbereiter – warmes Wasser auf Abruf · Verfahren: Feuer unterhalten und nutzen · Materialien: Kupfer, Brenngas (Erdgas, Wasserstoff)
- Kohlemikrofon – Kohlekörner ändern bei Schall ihren Widerstand · Verfahren: Gleichstromkreis, Klang erzeugen · Materialien: Steinkohle/Koks, Kupfer
- Kältemaschine – Verdichter und Verdampfer erzeugen Kälte zuverlässig · Verfahren: Kältetechnik · Materialien: Stahl, Grundchemikalien
- Kühlhaus – gekühlte Lager für Lebensmittel · Verfahren: Kältetechnik · Materialien: Ziegel, Nahrung (Früchte, Pflanzenteile)
- Kühlschiff – gekühlte Laderäume transportieren Fleisch über Ozeane · Verfahren: Kältetechnik, Schwimmen/Auftrieb · Materialien: Stahl, Nahrung (Früchte, Pflanzenteile)
- Motorrad – Zweirad mit Motor · Verfahren: Verbrennungsmotor, Wagen bauen und ziehen · Materialien: Stahl, Erdöl und Treibstoffe
- Panzerschiff – Dampfschiff mit Eisenpanzer · Verfahren: Dampfkraft, Schwimmen/Auftrieb · Materialien: Stahl, Steinkohle/Koks
- Paraffinkerze – Kerze aus Erdölwachs · Verfahren: Gießen in eine Form, Licht durch Flamme · Materialien: Erdöl und Treibstoffe
- Petroleumlampe – helle, billige Lampe · Verfahren: Licht durch Flamme · Materialien: Glas, Erdöl und Treibstoffe
- Regenerativfeuerung – Abgaswärme heizt die Verbrennungsluft vor · Verfahren: Feuer unterhalten und nutzen · Materialien: Ziegel, Brenngas (Erdgas, Wasserstoff)
- Siemens-Martin-Ofen – Herdofen mit Regenerativfeuerung erschmilzt Stahl aus Schrott · Verfahren: Schmelzen, Feuer unterhalten und nutzen · Materialien: Stahl, Brenngas (Erdgas, Wasserstoff)
- Spektralanalyse – Spektrallinien verraten die Elemente – auch in Sternen · Verfahren: Optik, Chemische Umwandlung · Materialien: Glas, Brenngas (Erdgas, Wasserstoff)
- Teerfarbstoffe – künstliche Farbstoffe aus Steinkohlenteer · Verfahren: Chemische Umwandlung, Farbe und Pigment · Materialien: Steinkohle/Koks, Grundchemikalien
- Treibhauswirkung von Gasen – Wasserdampf und Kohlendioxid halten Wärmestrahlung zurück · Verfahren: Messen · Materialien: Brenngas (Erdgas, Wasserstoff), Glas
- Turbinenschiff – Dampfturbine macht Schiffe sehr schnell · Verfahren: Turbine, Schwimmen/Auftrieb · Materialien: Stahl, Steinkohle/Koks
- Vergaser – mischt flüssigen Kraftstoff mit Luft · Verfahren: Verbrennungsmotor · Materialien: Messing, Erdöl und Treibstoffe
- Verkehrsampel mit Gaslicht – Signale regeln den Verkehr an Kreuzungen · Verfahren: Licht durch Flamme, Regeln, Führung, Recht · Materialien: Brenngas (Erdgas, Wasserstoff), Glas
- Viertaktmotor – Ansaugen, Verdichten, Arbeiten, Ausstoßen · Verfahren: Verbrennungsmotor · Materialien: Eisen, Erdöl und Treibstoffe

**19 Moderne / Erster Weltkrieg**

- Ammoniaksynthese – Stickstoff aus der Luft wird unter Druck zu Ammoniak · Verfahren: Chemische Umwandlung, Hydraulik/Pneumatik · Materialien: Luft/Sauerstoff, Wasserstoff, Stahl
- Blutbank – gekühlt gelagertes Spenderblut · Verfahren: Kältetechnik, Lagern · Materialien: Glas
- Flüssiges Helium – Kühlung bis wenige Grad über dem Nullpunkt · Verfahren: Kältetechnik · Materialien: Helium/Edelgase
- Geothermiekraftwerk – heißer Dampf aus der Erde treibt Turbinen · Verfahren: Dampfkraft, Turbine · Materialien: Stahl, Wasser
- Großstaudamm – massiver Betondamm mit Kraftwerk · Verfahren: Gemeinsames Bauen mit Plan, Turbine · Materialien: Mörtel/Beton, Stahl, Wasser
- Haushaltskühlschrank – elektrisch gekühlter Schrank für Lebensmittel · Verfahren: Kältetechnik, Elektromotor · Materialien: Stahl, Grundchemikalien
- Klimaanlage – kühlt und entfeuchtet Raumluft · Verfahren: Kältetechnik · Materialien: Stahl, Grundchemikalien
- Kohleverflüssigung – Treibstoff aus Kohle unter Druck · Verfahren: Chemische Umwandlung, Hydraulik/Pneumatik · Materialien: Steinkohle/Koks, Wasserstoff
- Kosmische Strahlung entdecken – Ballonmessungen zeigen Strahlung aus dem All · Verfahren: Strahlungsquelle und Abschirmung, Messen · Materialien: Brenngas (Erdgas, Wasserstoff)
- Kühlkette für Lebensmittel – gekühlt von der Ernte bis zum Laden · Verfahren: Kältetechnik, Tausch, Handel, Besitz · Materialien: Stahl, Nahrung (Früchte, Pflanzenteile)
- Motorisierter Mähdrescher – selbstfahrende Erntemaschine · Verfahren: Verbrennungsmotor, Säen, Pflegen, Ernten · Materialien: Stahl, Erdöl und Treibstoffe
- Motorschiff – Schiff mit Dieselmotor · Verfahren: Verbrennungsmotor, Schwimmen/Auftrieb · Materialien: Stahl, Erdöl und Treibstoffe
- Panzerkampfwagen – gepanzertes Kettenfahrzeug · Verfahren: Verbrennungsmotor, Wagen bauen und ziehen · Materialien: Stahl, Erdöl und Treibstoffe
- Supraleitung entdecken – Widerstand verschwindet nahe dem absoluten Nullpunkt · Verfahren: Kältetechnik, Gleichstromkreis · Materialien: Quecksilber, Helium/Edelgase
- Tankstelle – Kraftstoff für Autos an festen Stationen · Verfahren: Lagern, Tausch, Handel, Besitz · Materialien: Stahl, Erdöl und Treibstoffe
- Thermisches Cracken – schwere Ölanteile werden zu Benzin gespalten · Verfahren: Destillieren, Chemische Umwandlung · Materialien: Erdöl und Treibstoffe
- Tiefkühlen – schnelles Einfrieren erhält Geschmack und Nährstoffe · Verfahren: Kältetechnik · Materialien: Nahrung (Früchte, Pflanzenteile)
- Traktor – Zugmaschine ersetzt Pferde auf dem Feld · Verfahren: Verbrennungsmotor, Säen, Pflegen, Ernten · Materialien: Stahl, Erdöl und Treibstoffe
- Zählrohr – jedes Strahlungsteilchen erzeugt einen Stromstoß · Verfahren: Strahlungsquelle und Abschirmung, Gleichstromkreis · Materialien: Glas, Brenngas (Erdgas, Wasserstoff)

**20 Atomzeitalter**

- Erdgas als Hauptbrennstoff – Erdgasnetze versorgen Städte · Verfahren: Feuer unterhalten und nutzen, Gemeinsames Bauen mit Plan · Materialien: Brenngas (Erdgas, Wasserstoff), Stahl
- Flüssigerdgas – tiefgekühltes Gas wird verschifft · Verfahren: Kältetechnik, Schwimmen/Auftrieb · Materialien: Brenngas (Erdgas, Wasserstoff)
- Gefriertrocknung – Wasser verdampft aus dem gefrorenen Zustand · Verfahren: Kältetechnik, Druck und Vakuum · Materialien: Nahrung (Früchte, Pflanzenteile)
- Gezeitenkraftwerk – Damm nutzt Ebbe und Flut · Verfahren: Turbine, Gemeinsames Bauen mit Plan · Materialien: Mörtel/Beton, Wasser, Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)
- Kreiskolbenmotor – Kolben dreht sich statt hin und her · Verfahren: Verbrennungsmotor · Materialien: Stahl, Erdöl und Treibstoffe
- Kühlturm – Verdunstung kühlt Kraftwerkswasser · Verfahren: Kältetechnik, Tragende Konstruktion · Materialien: Mörtel/Beton, Wasser
- Rohrfernleitung – Pipeline transportiert Öl und Gas über Tausende Kilometer · Verfahren: Hydraulik/Pneumatik, Gemeinsames Bauen mit Plan · Materialien: Stahl, Erdöl und Treibstoffe
- Supertanker – sehr großes Tankschiff · Verfahren: Schwimmen/Auftrieb, Gemeinsames Bauen mit Plan · Materialien: Stahl, Erdöl und Treibstoffe
- Tagebau mit Großgeräten – Großbagger fördern Kohle und Erz · Verfahren: Graben/Abbauen im Gelände, Elektromotor · Materialien: Stahl, Steinkohle/Koks
- Tiefbohrung auf See – Bohrinsel fördert Öl aus dem Meeresboden · Verfahren: Bohren, Schwimmen/Auftrieb · Materialien: Stahl, Erdöl und Treibstoffe
- Wärmepumpe – Kältekreis pumpt Umweltwärme ins Haus · Verfahren: Kältetechnik · Materialien: Stahl, Grundchemikalien

**21 Informationszeitalter**

- Dreischeiben-Isolierglas – Edelgas zwischen Scheiben dämmt · Verfahren: Glas schmelzen und formen · Materialien: Glas, Brenngas (Erdgas, Wasserstoff)
- Gas-und-Dampf-Kraftwerk – Abwärme der Gasturbine erzeugt zusätzlich Dampf · Verfahren: Turbine, Dampfkraft · Materialien: Stahl, Brenngas (Erdgas, Wasserstoff)
- Solarwärmekraftwerk – Spiegelrinnen erhitzen Öl, Dampf treibt Turbinen · Verfahren: Optik, Turbine · Materialien: Glas, Stahl, Sonnenlicht

**22 Digitalzeitalter**

- CO₂-Speicherung im Untergrund – Kohlendioxid wird in Gesteinsschichten gepresst · Verfahren: Grube/Tunnel mit Abstützung, Hydraulik/Pneumatik · Materialien: Brenngas (Erdgas, Wasserstoff), Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Horizontalbohrung mit Gesteinsaufbruch – Wasser unter Druck öffnet dichtes Gestein für Gas und Öl · Verfahren: Bohren, Hydraulik/Pneumatik · Materialien: Erdöl und Treibstoffe, Wasser, Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Saatguttresor im Permafrost – Sicherheitskopien des Saatguts der Welt · Verfahren: Lagern, Kältetechnik · Materialien: Samen

**23 Biotechnologie-Ära**

- Synthetischer Kraftstoff – Kraftstoff aus Wasserstoff und CO₂ · Verfahren: Chemische Umwandlung · Materialien: Wasserstoff, Brenngas (Erdgas, Wasserstoff)
- Tiefe Geothermie überall – sehr tiefe Bohrungen erschließen Erdwärme fast überall · Verfahren: Bohren, Turbine · Materialien: Stahl, Wasser
- Wärmepumpe im Massenmarkt – Wärmepumpen ersetzen Öl- und Gasheizungen · Verfahren: Kältetechnik · Materialien: Kupfer, Grundchemikalien

**24 Zukunft / Singularität**

- Atmosphärische Kohlenstoffbindung im Gestein – zermahlenes Gestein bindet CO₂ dauerhaft · Verfahren: Chemische Umwandlung, Graben/Abbauen im Gelände · Materialien: Stein, Brenngas (Erdgas, Wasserstoff)

### Alpha 1.28 – Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku (95 neu)
Neue Grundlagen – Verfahren: Generator, Magnetismus/Induktion, Wechselstrom und Transformator, Energiespeicher (Akku, Brennstoffzelle), Elektrisches Licht, Funk/elektromagnetische Wellen; Materialien: Kautschuk/Gummi, Aluminium, Nickel/Chrom (Legierungsmetalle), Wolfram, Seltene Erden/Spezialmetalle, Lithium.


**9 Klassische Antike**

- Löffelkompass – Magnetstein in Löffelform zeigt nach Süden · Verfahren: Magnetismus/Induktion · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Bronze

**11 Frühmittelalter**

- Kompass mit schwimmender Nadel – magnetisierte Nadel auf Wasser zeigt Norden · Verfahren: Magnetismus/Induktion · Materialien: Eisen, Wasser

**12 Hochmittelalter**

- Kompass in Europa – Magnetnadel für die Seefahrt · Verfahren: Magnetismus/Induktion · Materialien: Eisen

**13 Spätmittelalter**

- Abhandlung über den Magneten – Pole, Anziehung und Abstoßung beschrieben · Verfahren: Magnetismus/Induktion, Bücher und Wissenssammlungen · Materialien: Eisen, Erz (Kupfer-, Zinn-, Eisenerz)
- Trockenkompass mit Windrose – Nadel auf einer Achse über einer Windrose · Verfahren: Magnetismus/Induktion · Materialien: Eisen, Holz

**15 Zeitalter der Entdeckungen**

- Erde als Magnet – die Erde selbst ist ein großer Magnet · Verfahren: Magnetismus/Induktion, Bücher und Wissenssammlungen · Materialien: Eisen, Erz (Kupfer-, Zinn-, Eisenerz)
- Gummiball – elastischer Ball aus Baumsaft · Verfahren: Trocknen/Konservieren · Materialien: Kautschuk/Gummi
- Kautschuk beobachten – elastischer Baumsaft wird untersucht · Verfahren: Beobachten und Ausprobieren · Materialien: Kautschuk/Gummi
- Taschenkompass – kleiner Kompass für Landreisen · Verfahren: Magnetismus/Induktion · Materialien: Messing, Eisen

**16 Aufklärung**

- Elektrisiermaschine – geriebene Glaskugel erzeugt elektrische Ladung · Verfahren: Magnetismus/Induktion · Materialien: Glas, Haut/Leder
- Gummiradierer – Kautschuk entfernt Bleistiftstriche · Verfahren: Schneiden/Schaben · Materialien: Kautschuk/Gummi
- Leidener Flasche – Glasflasche mit Metallbelag speichert Ladung · Verfahren: Gleichstromkreis, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Glas, Zinn

**17 Industrielle Revolution**

- Aluminium darstellen – erstes Aluminium in kleinen Mengen · Verfahren: Chemische Umwandlung · Materialien: Aluminium, Grundchemikalien
- Bogenlampe – Lichtbogen zwischen Kohlestäben · Verfahren: Elektrisches Licht, Gleichstromkreis · Materialien: Holzkohle, Elektrische Quelle (Vorrat)
- Daniell-Element – gleichmäßige Spannung über lange Zeit · Verfahren: Gleichstromkreis, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Zink, Kupfer, Säuren und Laugen
- Dynamo – Kurbel dreht Magnete an Spulen vorbei · Verfahren: Generator, Magnetismus/Induktion · Materialien: Kupfer, Eisen
- Elektrischer Telegraf – Stromstöße über Draht bewegen Zeiger oder Anker in der Ferne · Verfahren: Gleichstromkreis, Magnetismus/Induktion, Mitteilung/Signal · Materialien: Kupfer, Elektrische Quelle (Vorrat)
- Elektromagnet – Spule um Eisenkern wird zum schaltbaren Magneten · Verfahren: Magnetismus/Induktion, Gleichstromkreis · Materialien: Eisen, Kupfer
- Elektromagnetische Induktion – bewegter Magnet erzeugt Strom in einer Spule · Verfahren: Magnetismus/Induktion, Generator · Materialien: Kupfer, Eisen
- Elektromagnetismus entdecken – Strom lenkt eine Kompassnadel ab · Verfahren: Magnetismus/Induktion, Gleichstromkreis · Materialien: Kupfer, Eisen
- Elektromotor – Strom dreht einen Anker · Verfahren: Elektromotor, Magnetismus/Induktion · Materialien: Kupfer, Eisen
- Galvanometer – Nadelausschlag misst Stromstärke · Verfahren: Magnetismus/Induktion, Messen · Materialien: Kupfer, Eisen
- Gasbatterie – Wasserstoff und Sauerstoff liefern direkt Strom · Verfahren: Energiespeicher (Akku, Brennstoffzelle), Elektrolyse · Materialien: Wasserstoff, Luft/Sauerstoff, Kupfer
- Kabelisolierung mit Guttapercha – Naturharz isoliert Drähte unter Wasser · Verfahren: Chemische Umwandlung · Materialien: Kautschuk/Gummi, Kupfer
- Relais – schwacher Strom schaltet einen starken · Verfahren: Magnetismus/Induktion, Gleichstromkreis · Materialien: Kupfer, Eisen
- Voltasche Säule – gestapelte Metallplatten mit Elektrolyt liefern Dauerstrom · Verfahren: Gleichstromkreis, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Zink, Kupfer, Säuren und Laugen
- Vulkanisierter Kautschuk – Kautschuk mit Schwefel erhitzt bleibt elastisch · Verfahren: Chemische Umwandlung, Feuer unterhalten und nutzen · Materialien: Kautschuk/Gummi, Schwefel

**18 Viktorianisches Zeitalter**

- Aluminium-Schmelzflusselektrolyse – Aluminium wird billig und in großen Mengen · Verfahren: Elektrolyse · Materialien: Aluminium, Elektrische Quelle (Vorrat)
- Automobil – Wagen mit eigenem Motor · Verfahren: Verbrennungsmotor, Wagen bauen und ziehen · Materialien: Stahl, Erdöl und Treibstoffe, Kautschuk/Gummi
- Bleiakkumulator – wiederaufladbare Batterie · Verfahren: Energiespeicher (Akku, Brennstoffzelle), Elektrolyse · Materialien: Blei, Säuren und Laugen
- Drehstrom – drei versetzte Wechselströme übertragen viel Leistung · Verfahren: Wechselstrom und Transformator · Materialien: Kupfer
- Drehstrommotor – robuster Motor ohne Bürsten · Verfahren: Wechselstrom und Transformator, Elektromotor · Materialien: Kupfer, Eisen
- Dynamo mit Selbsterregung – Maschine erzeugt ihr Magnetfeld selbst · Verfahren: Generator, Magnetismus/Induktion · Materialien: Kupfer, Eisen
- Elektrizitätswerk – zentrale Station versorgt ein Stadtviertel mit Strom · Verfahren: Generator, Dampfkraft, Siedlung, Vorräte, Arbeitsteilung · Materialien: Kupfer, Steinkohle/Koks
- Elektromagnetische Feldgleichungen – Licht ist eine elektromagnetische Welle · Verfahren: Zählen und Rechnen, Magnetismus/Induktion · Materialien: Papier/Papyrus/Pergament
- Elektromagnetische Wellen nachweisen – Funkenstrecke sendet, Ring empfängt Wellen · Verfahren: Funk/elektromagnetische Wellen · Materialien: Kupfer, Elektrische Quelle (Vorrat)
- Fernübertragung von Strom – Strom über Hunderte Kilometer Leitung · Verfahren: Wechselstrom und Transformator, Gemeinsames Bauen mit Plan · Materialien: Kupfer
- Funktelegrafie – Nachrichten ohne Draht über das Meer · Verfahren: Funk/elektromagnetische Wellen · Materialien: Kupfer, Elektrische Quelle (Vorrat)
- Füllfederhalter – Feder mit eingebautem Tintenvorrat · Verfahren: Hydraulik/Pneumatik · Materialien: Kautschuk/Gummi, Gold
- Glühlampe – Kohlefaden glüht im luftleeren Glaskolben · Verfahren: Elektrisches Licht, Druck und Vakuum · Materialien: Glas, Steinkohle/Koks, Elektrische Quelle (Vorrat)
- Luftreifen – Luftgefüllter Schlauch federt und rollt leicht · Verfahren: Druck und Vakuum · Materialien: Kautschuk/Gummi, Textil/Stoff
- Magnetzündung – Magnet erzeugt den Zündfunken · Verfahren: Magnetismus/Induktion, Verbrennungsmotor · Materialien: Kupfer, Eisen
- Ringanker-Generator – gleichmäßiger Gleichstrom für die Industrie · Verfahren: Generator · Materialien: Kupfer, Eisen
- Schallplatte und Grammofon – gepresste Scheiben vervielfältigen Musik · Verfahren: Klang erzeugen, Gießen in eine Form · Materialien: Kautschuk/Gummi, Stahl
- Seekabel über den Ozean – Telegrafenkabel verbindet Kontinente · Verfahren: Gleichstromkreis, Gemeinsames Bauen mit Plan · Materialien: Kupfer, Kautschuk/Gummi
- Selbstwählamt – Wähler verbinden ohne Vermittlungskraft · Verfahren: Magnetismus/Induktion, Gekoppelte Drehsysteme · Materialien: Kupfer, Eisen
- Sicherheitsfahrrad – gleich große Räder, Kettenantrieb hinten · Verfahren: Rad und Achse, Gekoppelte Drehsysteme · Materialien: Stahl, Kautschuk/Gummi
- Starrluftschiff – Gerüst aus Aluminium mit Gaszellen · Verfahren: Schwimmen/Auftrieb, Verbrennungsmotor · Materialien: Aluminium, Textil/Stoff, Wasserstoff
- Telefon – Sprache wird in Strom verwandelt und wieder hörbar · Verfahren: Gleichstromkreis, Klang erzeugen, Magnetismus/Induktion · Materialien: Kupfer, Eisen, Elektrische Quelle (Vorrat)
- Telefonvermittlung – Vermittlungsstelle verbindet Teilnehmer · Verfahren: Gleichstromkreis, Magnetismus/Induktion, Regeln, Führung, Recht · Materialien: Kupfer
- Transformator – zwei Spulen auf Eisenkern setzen Spannungen um · Verfahren: Wechselstrom und Transformator, Magnetismus/Induktion · Materialien: Kupfer, Eisen
- Trockenbatterie – auslaufsichere Batterie mit Paste · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Zink, Steinkohle/Koks
- Wasserkraftwerk – Turbinen treiben Generatoren · Verfahren: Turbine, Generator · Materialien: Stahl, Wasser
- Wechselstromnetz – Wechselstrom lässt sich umspannen und weit übertragen · Verfahren: Wechselstrom und Transformator · Materialien: Kupfer

**19 Moderne / Erster Weltkrieg**

- Atemschutzmaske – Filter halten Rauch und Schadstoffe zurück · Verfahren: Hygiene · Materialien: Kautschuk/Gummi, Holzkohle
- Dieselelektrische Lokomotive – Dieselmotor treibt Generator, Elektromotoren treiben Räder · Verfahren: Verbrennungsmotor, Generator · Materialien: Stahl, Erdöl und Treibstoffe, Kupfer
- Dynamischer Lautsprecher – Spule im Magnetfeld bewegt eine Membran · Verfahren: Magnetismus/Induktion, Klang erzeugen · Materialien: Kupfer, Eisen, Papier/Papyrus/Pergament
- Elektrische Grubenlampe – Akku-Lampe ohne offene Flamme · Verfahren: Elektrisches Licht, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Blei, Glas
- Elektrische Melkmaschine – Unterdruck melkt Kühe · Verfahren: Druck und Vakuum, Elektromotor · Materialien: Stahl, Kautschuk/Gummi
- Elektrische Verkehrsampel – rot, gelb, grün an Kreuzungen · Verfahren: Elektrisches Licht, Regeln, Führung, Recht · Materialien: Glas, Kupfer
- Elektrischer Anlasser – Elektromotor startet den Verbrennungsmotor · Verfahren: Elektromotor, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Kupfer, Blei
- Hartmetall – Werkzeuge aus Wolframkarbid schneiden Stahl · Verfahren: Chemische Umwandlung, Schleifen/Polieren · Materialien: Wolfram, Grundchemikalien
- Hochspannungsleitung – sehr hohe Spannung senkt die Übertragungsverluste · Verfahren: Wechselstrom und Transformator · Materialien: Aluminium, Stahl
- Leichtmetall-Legierung für Flugzeuge – aushärtbare Aluminiumlegierung, fest und leicht · Verfahren: Legieren, Härten und Anlassen · Materialien: Aluminium, Kupfer
- Leuchtstofflampe – Leuchtstoff wandelt UV-Licht in sichtbares Licht · Verfahren: Elektrisches Licht · Materialien: Glas, Quecksilber
- Neonröhre – Gasentladung in Edelgas leuchtet farbig · Verfahren: Elektrisches Licht · Materialien: Glas, Helium/Edelgase
- Rostfreier Stahl – Chrom und Nickel schützen vor Rost · Verfahren: Legieren · Materialien: Stahl, Nickel/Chrom (Legierungsmetalle)
- Scheibenwischer – Wischerblatt hält die Scheibe frei · Verfahren: Gekoppelte Drehsysteme · Materialien: Stahl, Kautschuk/Gummi
- Schnellarbeitsstahl – Werkzeugstahl bleibt bei Rotglut hart · Verfahren: Legieren, Härten und Anlassen · Materialien: Stahl, Wolfram
- Synthetischer Kautschuk – Kautschuk ohne Gummibäume · Verfahren: Chemische Umwandlung · Materialien: Kautschuk/Gummi, Grundchemikalien
- Teilchenbeschleuniger – Magnetfeld führt Teilchen auf Spiralbahnen zu hoher Energie · Verfahren: Magnetismus/Induktion, Strahlungsquelle und Abschirmung · Materialien: Kupfer, Eisen
- Verbundnetz – Kraftwerke vieler Regionen speisen ein gemeinsames Netz · Verfahren: Wechselstrom und Transformator, Gemeinsames Bauen mit Plan · Materialien: Kupfer, Stahl
- Windkraftanlage zur Stromerzeugung – Windrad treibt einen Generator · Verfahren: Windkraft, Generator · Materialien: Stahl, Kupfer
- Wolframglühfaden – Wolfram hält höhere Temperaturen aus – mehr Licht · Verfahren: Elektrisches Licht, Draht ziehen · Materialien: Wolfram, Glas

**20 Atomzeitalter**

- Solarkocher – Hohlspiegel bündelt Sonnenlicht zum Kochen · Verfahren: Optik · Materialien: Aluminium, Sonnenlicht
- Vorhangfassade aus Glas – nichttragende Glasfassade vor dem Skelett · Verfahren: Tragende Konstruktion · Materialien: Glas, Aluminium
- Xerografie – elektrostatisches Kopieren auf Normalpapier · Verfahren: Gleichstromkreis, Optik · Materialien: Seltene Erden/Spezialmetalle, Papier/Papyrus/Pergament

**21 Informationszeitalter**

- Blockheizkraftwerk – Motor erzeugt Strom und nutzt die Abwärme · Verfahren: Verbrennungsmotor, Generator · Materialien: Stahl, Brenngas (Erdgas, Wasserstoff)
- Energiesparlampe – kompakte Leuchtstofflampe · Verfahren: Elektrisches Licht · Materialien: Glas, Quecksilber
- Hochtemperatur-Supraleiter – Keramik leitet verlustfrei schon mit Stickstoffkühlung · Verfahren: Kältetechnik, Gleichstromkreis · Materialien: Keramik (gebrannter Ton), Seltene Erden/Spezialmetalle
- Lithium-Ionen-Akku – leichter, wiederaufladbarer Akku mit hoher Energiedichte · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Lithium, Grundchemikalien
- Magnetschwebebahn (Erprobung) – Zug schwebt berührungslos im Magnetfeld · Verfahren: Magnetismus/Induktion, Elektromotor · Materialien: Stahl, Kupfer
- Nickel-Metallhydrid-Akku – Akku ohne giftiges Cadmium · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Nickel/Chrom (Legierungsmetalle), Seltene Erden/Spezialmetalle

**22 Digitalzeitalter**

- Batteriespeicher für das Netz – große Akkus gleichen Schwankungen aus · Verfahren: Energiespeicher (Akku, Brennstoffzelle), Wechselstrom und Transformator · Materialien: Lithium
- Elektroauto mit Lithium-Akku – alltagstaugliches Elektroauto · Verfahren: Elektromotor, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Lithium, Kupfer
- Hybridauto – Verbrennungs- und Elektromotor arbeiten zusammen · Verfahren: Verbrennungsmotor, Elektromotor · Materialien: Stahl, Lithium
- Magnetschwebebahn im Linienbetrieb – kommerzielle Strecke mit über 400 km/h · Verfahren: Magnetismus/Induktion, Elektromotor · Materialien: Stahl, Kupfer
- Vertikale Landwirtschaft – Pflanzen wachsen in Etagen unter Kunstlicht · Verfahren: Säen, Pflegen, Ernten, Elektrisches Licht · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Stahl

**23 Biotechnologie-Ära**

- Batterierecycling – Metalle aus alten Akkus werden zurückgewonnen · Verfahren: Chemische Umwandlung · Materialien: Lithium, Nickel/Chrom (Legierungsmetalle)
- Elektrische Kleinfahrzeuge zum Teilen – Elektroroller und -räder per App · Verfahren: Elektromotor, Tausch, Handel, Besitz · Materialien: Lithium
- Elektrolyseur im Großmaßstab – Wasserstoff aus Ökostrom · Verfahren: Elektrolyse · Materialien: Nickel/Chrom (Legierungsmetalle), Elektrische Quelle (Vorrat)
- Feststoffakku – fester Elektrolyt statt Flüssigkeit · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Lithium, Keramik (gebrannter Ton)
- Natrium-Ionen-Akku – Akku ohne Lithium aus häufigen Stoffen · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Grundchemikalien

**24 Zukunft / Singularität**

- Batterien ohne knappe Rohstoffe – Speicher aus Natrium, Eisen und Schwefel in großen Mengen · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Grundchemikalien
- Vakuumröhrenbahn – Kapseln fahren in Unterdruckröhren sehr schnell · Verfahren: Druck und Vakuum, Magnetismus/Induktion · Materialien: Stahl, Kupfer

### Alpha 1.29 – Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen (17 neu)
Neue Grundlagen – Verfahren: Diagnose/Bildgebung, Impfen; Materialien: —.


**9 Klassische Antike**

- Pulsmessung – Pulsschlag gibt Auskunft über den Zustand · Verfahren: Messen, Diagnose/Bildgebung · Materialien: —

**11 Frühmittelalter**

- Krankheiten unterscheiden – ähnliche Krankheiten an Zeichen auseinanderhalten · Verfahren: Diagnose/Bildgebung, Bücher und Wissenssammlungen · Materialien: Papier/Papyrus/Pergament

**15 Zeitalter der Entdeckungen**

- Fieberthermometer – Körperwärme wird gemessen · Verfahren: Messen, Diagnose/Bildgebung · Materialien: Glas, Wasser
- Pulsmesser mit Pendel – Pendellänge wird dem Puls angepasst · Verfahren: Messen, Diagnose/Bildgebung · Materialien: Blei, Schnur/Seil

**16 Aufklärung**

- Blutdruckmessung im Versuch – Steighöhe in einer Röhre zeigt den Druck im Gefäß · Verfahren: Messen, Diagnose/Bildgebung · Materialien: Glas
- Pockenschutz durch Einimpfen – schwache Ansteckung schützt vor schwerer · Verfahren: Impfen · Materialien: —

**17 Industrielle Revolution**

- Schutzimpfung mit Kuhpocken – Impfung mit harmlosen Kuhpocken schützt vor Pocken · Verfahren: Impfen · Materialien: —
- Stethoskop – Röhre überträgt Herz- und Lungengeräusche · Verfahren: Klang erzeugen, Diagnose/Bildgebung · Materialien: Holz

**18 Viktorianisches Zeitalter**

- Bakterienfärbung – Farbstoffe machen Bakterien sichtbar und unterscheidbar · Verfahren: Farbe und Pigment, Diagnose/Bildgebung · Materialien: Grundchemikalien
- Blutdruckmessgerät mit Manschette – Manschette und Quecksilbersäule messen den Blutdruck · Verfahren: Messen, Diagnose/Bildgebung · Materialien: Kautschuk/Gummi, Quecksilber
- Klinisches Thermometer – kurzes Thermometer misst in Minuten · Verfahren: Messen, Diagnose/Bildgebung · Materialien: Glas, Quecksilber
- Tollwutimpfung – abgeschwächte Erreger schützen nach dem Biss · Verfahren: Impfen · Materialien: —

**19 Moderne / Erster Weltkrieg**

- Blutgruppen – Blut verschiedener Menschen verträgt sich nicht immer · Verfahren: Beobachten und Ausprobieren, Diagnose/Bildgebung · Materialien: —
- Tuberkulose-Impfung – abgeschwächter Erreger schützt · Verfahren: Impfen · Materialien: Mikroorganismen (Hefe, Bakterien)

**20 Atomzeitalter**

- Computertomografie (Theorie) – Schnittbilder aus vielen Röntgenprojektionen berechnen · Verfahren: Diagnose/Bildgebung, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Weltweite Pockenbekämpfung – Impfprogramm für alle Länder · Verfahren: Impfen, Regeln, Führung, Recht · Materialien: —

**21 Informationszeitalter**

- Ausrottung der Pocken – eine Krankheit ist weltweit verschwunden · Verfahren: Impfen, Regeln, Führung, Recht · Materialien: —

### Alpha 1.30 – Elektronik, Rechnen und Netze (341 neu)
Neue Grundlagen – Verfahren: Photovoltaik, Halbleiterelektronik, Digitales Rechnen, Programmieren/Software, Datennetz, Lernende Systeme/KI, Robotik/Automatisierung; Materialien: Platin, Kunststoff, Silizium (Halbleiter), Faserverbund (Glas-, Kohlefaser), Elektronische Bauteile.


**17 Industrielle Revolution**

- Lichtelektrischer Effekt an Elektroden – Licht verändert den Strom in einer Zelle · Verfahren: Photovoltaik, Beobachten und Ausprobieren · Materialien: Silber, Sonnenlicht
- Metrisches System – dezimale Einheiten für Länge, Masse und Volumen · Verfahren: Messen, Regeln, Führung, Recht · Materialien: Platin, Messing
- Platinstandard für Maße – Urmeter und Urkilogramm aus Platin · Verfahren: Messen · Materialien: Platin

**18 Viktorianisches Zeitalter**

- Kinematograph – Bildfolge wird projiziert und bewegt sich · Verfahren: Optik, Gekoppelte Drehsysteme · Materialien: Kunststoff, Glas
- Programmgesteuerte Rechenmaschine (Entwurf) – Entwurf einer frei programmierbaren mechanischen Rechenmaschine · Verfahren: Gekoppelte Drehsysteme, Digitales Rechnen · Materialien: Messing
- Rollfilm – biegsamer Film statt Glasplatten · Verfahren: Chemische Umwandlung, Optik · Materialien: Kunststoff, Silber
- Zelluloid – erster halbsynthetischer Kunststoff aus Pflanzenfasern · Verfahren: Chemische Umwandlung · Materialien: Kunststoff, Pflanzenfaser

**19 Moderne / Erster Weltkrieg**

- Bakelit – erster vollsynthetischer Kunststoff, hitzefest · Verfahren: Chemische Umwandlung · Materialien: Kunststoff, Grundchemikalien
- Berechenbarkeitsmodell – gedachte Maschine beschreibt, was berechenbar ist · Verfahren: Digitales Rechnen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Bildtelegrafie – Bilder werden zeilenweise über Leitungen übertragen · Verfahren: Gleichstromkreis, Optik · Materialien: Kupfer, Elektronische Bauteile
- Echolot – Schallimpulse messen die Wassertiefe · Verfahren: Klang erzeugen, Messen · Materialien: Stahl, Elektronische Bauteile
- Elektrokardiogramm – elektrische Herzströme werden aufgezeichnet · Verfahren: Gleichstromkreis, Diagnose/Bildgebung · Materialien: Kupfer, Elektronische Bauteile
- Elektronenmikroskop – Elektronenstrahl bildet viel feiner ab als Licht · Verfahren: Druck und Vakuum, Magnetismus/Induktion · Materialien: Eisen, Elektronische Bauteile
- Elektronenröhre-Diode – Strom fließt nur in eine Richtung · Verfahren: Druck und Vakuum, Halbleiterelektronik · Materialien: Glas, Wolfram
- Elektronenröhre-Verstärker – Gitter steuert großen Strom mit kleiner Spannung · Verfahren: Druck und Vakuum, Halbleiterelektronik · Materialien: Glas, Wolfram
- Elektronisches Fernsehen – Bildröhre und Bildaufnahmeröhre · Verfahren: Druck und Vakuum, Funk/elektromagnetische Wellen · Materialien: Glas, Elektronische Bauteile
- Farbfilm – mehrschichtiger Film zeichnet Farben auf · Verfahren: Chemische Umwandlung, Optik · Materialien: Kunststoff, Grundchemikalien
- Fluglinienwetterdienst – Wetterberatung für den Luftverkehr · Verfahren: Funk/elektromagnetische Wellen, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament, Elektronische Bauteile
- Funkpeilung – Richtung zu einem Sender ergibt den Standort · Verfahren: Funk/elektromagnetische Wellen, Navigation · Materialien: Kupfer, Elektronische Bauteile
- Hirnstrommessung – elektrische Hirnwellen werden aufgezeichnet · Verfahren: Gleichstromkreis, Diagnose/Bildgebung · Materialien: Kupfer, Elektronische Bauteile
- Hörgerät mit Verstärker – elektrischer Verstärker für Schwerhörige · Verfahren: Halbleiterelektronik, Klang erzeugen · Materialien: Elektronische Bauteile
- Katalysator in der Industrie – Stoff beschleunigt Reaktionen, ohne verbraucht zu werden · Verfahren: Chemische Umwandlung · Materialien: Platin, Grundchemikalien
- Kurzwellenfunk – Funkverbindungen um die Erde · Verfahren: Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile
- Lichtquanten erklären den Photoeffekt – Licht besteht aus Energiepaketen · Verfahren: Zählen und Rechnen, Photovoltaik · Materialien: Papier/Papyrus/Pergament
- Magnettonband – Magnetisierung speichert Ton auf Band · Verfahren: Magnetismus/Induktion, Klang erzeugen · Materialien: Kunststoff, Eisen
- Massenspektrometer – trennt Atome nach Masse · Verfahren: Magnetismus/Induktion, Messen · Materialien: Eisen, Elektronische Bauteile
- Mechanisches Fernsehen – rotierende Lochscheibe zerlegt Bilder in Zeilen · Verfahren: Optik, Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile
- Mikrofilm – stark verkleinerte Aufnahmen für Archive · Verfahren: Optik · Materialien: Kunststoff
- Nylon – erste vollsynthetische Faser · Verfahren: Chemische Umwandlung, Spinnen und Weben · Materialien: Kunststoff
- PVC – vielseitiger Kunststoff für Rohre und Folien · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Plexiglas – glasklarer, bruchsicherer Kunststoff · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Polyethylen – biegsamer Kunststoff für Folien und Isolierungen · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Polystyrol – leichter, formbarer Kunststoff · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Programmgesteuerter Binärrechner (mechanisch) – frei programmierbarer Rechner mit Binärzahlen · Verfahren: Digitales Rechnen, Gekoppelte Drehsysteme · Materialien: Stahl
- Quarzuhr – schwingender Quarz als sehr genauer Taktgeber · Verfahren: Schwingung und Zeitmessung, Halbleiterelektronik · Materialien: Elektronische Bauteile
- Radar – reflektierte Funkwellen orten Flugzeuge und Schiffe · Verfahren: Funk/elektromagnetische Wellen, Messen · Materialien: Kupfer, Elektronische Bauteile
- Rundfunk – Sprache und Musik für alle per Funk · Verfahren: Funk/elektromagnetische Wellen · Materialien: Kupfer, Elektronische Bauteile
- Rundfunkanstalt – Sender mit Programm für ein ganzes Land · Verfahren: Funk/elektromagnetische Wellen, Regeln, Führung, Recht · Materialien: Elektronische Bauteile
- Seenotruf per Funk – einheitliches Notsignal für Schiffe · Verfahren: Funk/elektromagnetische Wellen, Regeln, Führung, Recht · Materialien: Elektronische Bauteile
- Selbststeuerung mit Kreisel – Kreisel hält Flugzeug oder Schiff auf Kurs · Verfahren: Elektromotor, Robotik/Automatisierung · Materialien: Stahl, Kupfer
- Sicherheitsglas – Verbundglas splittert nicht · Verfahren: Glas schmelzen und formen · Materialien: Glas, Kunststoff
- Tonfilm – Ton als Lichtspur auf dem Film · Verfahren: Optik, Klang erzeugen · Materialien: Kunststoff, Elektronische Bauteile
- Unterwasser-Ortung mit Schall – Schallimpulse orten Unterseeboote · Verfahren: Klang erzeugen, Messen · Materialien: Elektronische Bauteile
- Wetterballon mit Funksender – Ballon sendet Messwerte aus großer Höhe · Verfahren: Funk/elektromagnetische Wellen, Messen · Materialien: Kautschuk/Gummi, Elektronische Bauteile
- Zellglas – durchsichtige Folie aus Zellulose · Verfahren: Chemische Umwandlung · Materialien: Kunststoff, Pflanzenfaser
- Überlagerungsempfänger – trennscharfer Empfang vieler Sender · Verfahren: Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile

**20 Atomzeitalter**

- Aramidfaser – Faser fünfmal fester als Stahl bei gleichem Gewicht · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Betriebssystem – verwaltet Speicher, Geräte und Programme · Verfahren: Programmieren/Software · Materialien: —
- Brennstoffzelle in der Raumfahrt – liefert Strom und Wasser aus Wasserstoff und Sauerstoff · Verfahren: Energiespeicher (Akku, Brennstoffzelle) · Materialien: Wasserstoff, Platin
- Computermaus – Zeigegerät bewegt einen Zeiger auf dem Bildschirm · Verfahren: Digitales Rechnen · Materialien: Kunststoff, Elektronische Bauteile
- Datenbank – geordnete Datensammlung mit Abfragen · Verfahren: Programmieren/Software, Digitales Rechnen · Materialien: —
- Dialyse – Maschine reinigt das Blut · Verfahren: Hygiene · Materialien: Kunststoff, Wasser
- Elektronenrechner mit Röhren – Tausende Röhren rechnen elektronisch · Verfahren: Digitales Rechnen · Materialien: Elektronische Bauteile
- Epoxidharz – sehr fester Klebstoff und Gießharz · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Erstes Rechnernetz – Großrechner an mehreren Orten werden verbunden · Verfahren: Datennetz · Materialien: Kupfer, Elektronische Bauteile
- Farbfernsehen – Bildröhre mit drei Farben · Verfahren: Funk/elektromagnetische Wellen, Optik · Materialien: Glas, Elektronische Bauteile
- Ferritkernspeicher – magnetische Ringe speichern Bits · Verfahren: Magnetismus/Induktion, Digitales Rechnen · Materialien: Eisen, Kupfer
- Festplattenspeicher – rotierende Magnetplatten speichern Daten · Verfahren: Magnetismus/Induktion, Digitales Rechnen · Materialien: Aluminium, Eisen
- Gewächshaus aus Kunststofffolie – billige Folientunnel · Verfahren: Säen, Pflegen, Ernten · Materialien: Kunststoff, Pflanze (wild; Kulturpflanze ab 1.11)
- Glasfaserverstärkter Kunststoff – Glasfasern in Harz für Boote und Rotoren · Verfahren: Chemische Umwandlung · Materialien: Faserverbund (Glas-, Kohlefaser), Glas
- Grafische Bildschirmarbeit – Fenster, Text und Grafik auf dem Bildschirm · Verfahren: Digitales Rechnen · Materialien: Glas, Elektronische Bauteile
- Herz-Lungen-Maschine – übernimmt Herz und Lunge während der Operation · Verfahren: Hydraulik/Pneumatik, Chirurgie · Materialien: Kunststoff, Elektronische Bauteile
- Herzschrittmacher – elektrische Impulse halten den Herzschlag · Verfahren: Halbleiterelektronik, Chirurgie · Materialien: Silizium (Halbleiter), Elektronische Bauteile
- Hochspannungs-Gleichstromübertragung – Gleichstrom über sehr weite Strecken · Verfahren: Gleichstromkreis, Halbleiterelektronik · Materialien: Kupfer, Elektronische Bauteile
- Industrieroboter – programmierbarer Arm schweißt und setzt Teile · Verfahren: Robotik/Automatisierung, Hydraulik/Pneumatik · Materialien: Stahl, Elektronische Bauteile
- Informationstheorie – Information wird in Bit gemessen · Verfahren: Digitales Rechnen, Zählen und Rechnen · Materialien: Papier/Papyrus/Pergament
- Klettverschluss – Häkchen und Schlaufen haften aneinander · Verfahren: Spinnen und Weben · Materialien: Kunststoff
- Klimaforschung mit Messreihen – Kohlendioxid in der Luft wird fortlaufend gemessen · Verfahren: Messen · Materialien: Glas, Elektronische Bauteile
- Kohlenstofffaser – sehr feste, leichte Faser für Verbundwerkstoffe · Verfahren: Chemische Umwandlung, Feuer unterhalten und nutzen · Materialien: Faserverbund (Glas-, Kohlefaser)
- Kreditkarte – Zahlen ohne Bargeld · Verfahren: Tausch, Handel, Besitz · Materialien: Kunststoff
- Langspielplatte – lange Spielzeit durch feine Rillen · Verfahren: Klang erzeugen · Materialien: Kunststoff
- Lernende Schaltung – künstliches Neuron lernt einfache Muster · Verfahren: Lernende Systeme/KI · Materialien: Elektronische Bauteile
- Leuchtdiode – Halbleiter leuchtet beim Stromfluss · Verfahren: Elektrisches Licht, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Elektronische Bauteile
- Mehrbenutzerbetrieb – viele Nutzer arbeiten gleichzeitig an einem Rechner · Verfahren: Programmieren/Software, Datennetz · Materialien: —
- Mikrowellenherd – Mikrowellen erwärmen Wasser in der Speise · Verfahren: Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile, Stahl
- Modem – Daten werden als Töne über Telefonleitungen gesendet · Verfahren: Datennetz, Klang erzeugen · Materialien: Elektronische Bauteile
- Nuklearmedizinische Bildgebung – Strahlung schwacher Marker zeigt Organfunktionen · Verfahren: Strahlungsquelle und Abschirmung, Diagnose/Bildgebung · Materialien: Grundchemikalien, Elektronische Bauteile
- Numerisch gesteuerte Werkzeugmaschine – Lochstreifen steuert die Fräsmaschine · Verfahren: Robotik/Automatisierung, Schneiden/Schaben · Materialien: Stahl, Elektronische Bauteile
- Ozonschicht erkennen – Ozon schirmt UV-Strahlung ab · Verfahren: Messen, Strahlungsquelle und Abschirmung · Materialien: Elektronische Bauteile
- Paketvermittlung – Daten werden in Paketen über wechselnde Wege geschickt · Verfahren: Datennetz · Materialien: Elektronische Bauteile
- Planartechnik – Fotolithografie und Oxidschichten fertigen Chips in Serie · Verfahren: Halbleiterelektronik, Chemische Umwandlung · Materialien: Silizium (Halbleiter), Grundchemikalien
- Polyesterfaser – strapazierfähige Kunstfaser · Verfahren: Chemische Umwandlung, Spinnen und Weben · Materialien: Kunststoff
- Programmiersprache – Programme in lesbarer Sprache statt Maschinencode · Verfahren: Programmieren/Software · Materialien: —
- Radioastronomie – Teleskope empfangen Radiowellen aus dem All · Verfahren: Funk/elektromagnetische Wellen, Beobachten und Ausprobieren · Materialien: Stahl, Elektronische Bauteile
- Radiokarbondatierung – Zerfall von Kohlenstoff-14 datiert organische Reste · Verfahren: Strahlungsquelle und Abschirmung, Messen · Materialien: Holz, Elektronische Bauteile
- Rasterelektronenmikroskop – Oberflächen werden räumlich abgebildet · Verfahren: Druck und Vakuum, Optik · Materialien: Elektronische Bauteile
- Rauchmelder – Sensor meldet Rauch · Verfahren: Strahlungsquelle und Abschirmung, Gleichstromkreis · Materialien: Elektronische Bauteile
- Regelungstechnik mit Rückkopplung – Messwert wird ständig mit dem Sollwert verglichen · Verfahren: Robotik/Automatisierung · Materialien: Elektronische Bauteile
- Schachprogramm – Rechner spielt Schach · Verfahren: Programmieren/Software, Lernende Systeme/KI · Materialien: —
- Seilnetzdach – leichtes Dach aus gespannten Seilnetzen · Verfahren: Tragende Konstruktion · Materialien: Stahl, Kunststoff
- Sekundenkleber – Kleber härtet in Sekunden aus · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Silikon – hitzefester, elastischer Kunststoff · Verfahren: Chemische Umwandlung · Materialien: Silizium (Halbleiter), Grundchemikalien
- Siliziumsolarzelle – Licht erzeugt in dotiertem Silizium Strom · Verfahren: Photovoltaik, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Sonnenlicht
- Siliziumtransistor – Transistor aus Silizium hält höhere Temperaturen aus · Verfahren: Halbleiterelektronik · Materialien: Silizium (Halbleiter)
- Speicherprogrammierter Rechner – Programm und Daten im selben Speicher · Verfahren: Digitales Rechnen, Programmieren/Software · Materialien: Elektronische Bauteile
- Strahlenschutz mit Dosimeter – Strahlenbelastung wird gemessen und begrenzt · Verfahren: Strahlungsquelle und Abschirmung, Messen · Materialien: Kunststoff, Elektronische Bauteile
- Strichcode – Striche kodieren Zahlen für Maschinen · Verfahren: Zeichen setzen/Einritzen, Digitales Rechnen · Materialien: Papier/Papyrus/Pergament
- Tabellenkalkulation (Großrechner) – Rechenblätter auf dem Rechner · Verfahren: Programmieren/Software · Materialien: —
- Teflon – Kunststoff, an dem fast nichts haftet · Verfahren: Chemische Umwandlung · Materialien: Kunststoff
- Transistor – Halbleiter verstärkt und schaltet ohne Glühkathode · Verfahren: Halbleiterelektronik · Materialien: Silizium (Halbleiter), Elektronische Bauteile
- Transistorradio – kleines Radio mit Batterie · Verfahren: Funk/elektromagnetische Wellen, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Kunststoff
- Transistorrechner – Rechner mit Transistoren statt Röhren · Verfahren: Digitales Rechnen, Halbleiterelektronik · Materialien: Silizium (Halbleiter)
- Tropfbewässerung – Wasser tropft direkt an die Wurzel · Verfahren: Bewässern · Materialien: Kunststoff, Wasser
- Ultraschalldiagnose – Schallechos bilden innere Organe ab · Verfahren: Klang erzeugen, Diagnose/Bildgebung · Materialien: Elektronische Bauteile
- Urknall-Hintergrundstrahlung – schwache Strahlung aus allen Richtungen · Verfahren: Funk/elektromagnetische Wellen, Beobachten und Ausprobieren · Materialien: Elektronische Bauteile
- Videoaufzeichnung – Bilder auf Magnetband · Verfahren: Magnetismus/Induktion · Materialien: Kunststoff, Eisen
- Übersetzerprogramm – wandelt Programmtext in Maschinenbefehle · Verfahren: Programmieren/Software · Materialien: —

**21 Informationszeitalter**

- Abgaskatalysator – wandelt Schadstoffe im Abgas um · Verfahren: Chemische Umwandlung · Materialien: Platin, Keramik (gebrannter Ton)
- Airbag – Luftsack bläst sich beim Aufprall auf · Verfahren: Robotik/Automatisierung · Materialien: Kunststoff, Elektronische Bauteile
- Antiblockiersystem – Bremse regelt, damit Räder nicht blockieren · Verfahren: Robotik/Automatisierung · Materialien: Elektronische Bauteile
- Augenlaserbehandlung – Laser formt die Hornhaut · Verfahren: Optik, Chirurgie · Materialien: Elektronische Bauteile
- Automatisiertes Containerterminal – Kräne und Fahrzeuge arbeiten ohne Fahrer · Verfahren: Robotik/Automatisierung, Lagern · Materialien: Stahl, Elektronische Bauteile
- Ballonkatheter – Ballon weitet verengte Gefäße · Verfahren: Chirurgie · Materialien: Kunststoff
- Bildkompression – Fotos werden stark verkleinert · Verfahren: Programmieren/Software · Materialien: —
- Bildsensor – Halbleiterchip wandelt Licht in Bildpunkte · Verfahren: Halbleiterelektronik, Optik · Materialien: Silizium (Halbleiter)
- Biologisch abbaubarer Kunststoff – Bakterien bilden Kunststoff, der wieder zerfällt · Verfahren: Gären/Fermentieren, Chemische Umwandlung · Materialien: Kunststoff, Mikroorganismen (Hefe, Bakterien)
- Blaue Leuchtdiode – ermöglicht weißes LED-Licht · Verfahren: Halbleiterelektronik, Elektrisches Licht · Materialien: Seltene Erden/Spezialmetalle, Elektronische Bauteile
- Bohrung mit Richtungssteuerung – Bohrung kann um Kurven gelenkt werden · Verfahren: Bohren, Robotik/Automatisierung · Materialien: Stahl, Elektronische Bauteile
- CD-ROM – Datenspeicher auf CD · Verfahren: Optik, Digitales Rechnen · Materialien: Kunststoff
- Compact Disc – Laser liest Daten aus winzigen Vertiefungen · Verfahren: Optik, Digitales Rechnen · Materialien: Kunststoff, Aluminium
- Computeranimation – ganze Filme aus dem Rechner · Verfahren: Programmieren/Software · Materialien: —
- Computergrafik in 3D – Räume werden am Rechner berechnet · Verfahren: Programmieren/Software, Optik · Materialien: —
- Computerspiel – Spiel auf dem Bildschirm · Verfahren: Programmieren/Software · Materialien: Silizium (Halbleiter)
- Computertomograf – Röntgenschnittbilder werden berechnet · Verfahren: Strahlungsquelle und Abschirmung, Diagnose/Bildgebung · Materialien: Elektronische Bauteile
- Datenkompression – Daten werden ohne oder mit geringem Verlust verkleinert · Verfahren: Programmieren/Software, Zählen und Rechnen · Materialien: —
- Digitale Signatur – prüft, ob eine Nachricht echt ist · Verfahren: Programmieren/Software · Materialien: —
- Digitaler Mobilfunk – Sprache digital, mit Kurznachrichten · Verfahren: Funk/elektromagnetische Wellen, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Digitalkamera – Bilder als Daten statt auf Film · Verfahren: Halbleiterelektronik, Optik · Materialien: Silizium (Halbleiter), Glas
- Digitaluhr – Quarz und Anzeige ohne bewegte Teile · Verfahren: Halbleiterelektronik, Schwingung und Zeitmessung · Materialien: Silizium (Halbleiter)
- Diskette – austauschbarer Magnetspeicher · Verfahren: Magnetismus/Induktion, Digitales Rechnen · Materialien: Kunststoff, Eisen
- Elektronische Motorsteuerung – Mikrochip regelt Einspritzung und Zündung · Verfahren: Robotik/Automatisierung, Verbrennungsmotor · Materialien: Silizium (Halbleiter)
- Elektronische Post – Nachrichten über das Rechnernetz · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Elektronischer Zahlungsverkehr – Überweisungen zwischen Banken über Netze · Verfahren: Datennetz, Tausch, Handel, Besitz · Materialien: —
- Expertensystem – Regeln von Fachleuten im Rechner · Verfahren: Lernende Systeme/KI, Programmieren/Software · Materialien: —
- Fax im Büro – Dokumente über die Telefonleitung · Verfahren: Optik, Datennetz · Materialien: Elektronische Bauteile
- Flüssigkristallanzeige – Kristalle drehen das Licht, Ziffern werden sichtbar · Verfahren: Optik, Halbleiterelektronik · Materialien: Glas, Grundchemikalien
- Freie Software – Quelltext darf jeder nutzen und ändern · Verfahren: Programmieren/Software, Regeln, Führung, Recht · Materialien: —
- Freies Betriebssystem – Betriebssystem als gemeinsame offene Arbeit · Verfahren: Programmieren/Software · Materialien: —
- Funkrufempfänger – kleines Gerät empfängt Rufsignale · Verfahren: Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile
- Geldautomat mit Geheimzahl – Bargeld rund um die Uhr · Verfahren: Digitales Rechnen, Tausch, Handel, Besitz · Materialien: Stahl, Elektronische Bauteile
- Glasfaser-Unterseekabel – Daten über Licht zwischen Kontinenten · Verfahren: Optik, Datennetz · Materialien: Glas, Stahl
- Glasfasernetz – Telefon und Daten über Licht · Verfahren: Datennetz, Optik · Materialien: Glas, Elektronische Bauteile
- Grafische Benutzeroberfläche – Fenster, Symbole und Maus für alle · Verfahren: Programmieren/Software · Materialien: Silizium (Halbleiter)
- Halbleiter-Arbeitsspeicher – Kondensatorzellen speichern Bits auf einem Chip · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Innenohrimplantat – elektrische Reize lassen Gehörlose hören · Verfahren: Halbleiterelektronik, Chirurgie · Materialien: Silizium (Halbleiter), Elektronische Bauteile
- Internetprotokoll – gemeinsame Regeln verbinden verschiedene Netze · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Klimamodell – Rechenmodell der Erde über Jahrzehnte · Verfahren: Programmieren/Software, Zählen und Rechnen · Materialien: —
- Kurznachricht – kurze Textnachrichten zwischen Mobiltelefonen · Verfahren: Funk/elektromagnetische Wellen, Programmieren/Software · Materialien: —
- Laserdrucker – Laser belichtet eine Trommel, Toner wird übertragen · Verfahren: Optik, Drucken/Vervielfältigen · Materialien: Seltene Erden/Spezialmetalle, Elektronische Bauteile
- Lasermessung von Entfernungen – Laufzeit von Licht misst Entfernungen · Verfahren: Optik, Messen · Materialien: Elektronische Bauteile
- Lernverfahren für mehrschichtige Netze – Fehler wird rückwärts verteilt, Netz lernt Muster · Verfahren: Lernende Systeme/KI · Materialien: —
- Lokales Rechnernetz – Rechner im Gebäude teilen Daten und Drucker · Verfahren: Datennetz · Materialien: Kupfer, Elektronische Bauteile
- Mikroprozessor – ganzer Rechenkern auf einem Chip · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Mobilfunknetz – Zellennetz für Telefone unterwegs · Verfahren: Funk/elektromagnetische Wellen, Datennetz · Materialien: Elektronische Bauteile
- Mobiltelefon – Telefon zum Tragen · Verfahren: Funk/elektromagnetische Wellen, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Lithium
- Moderne Windkraftanlage – dreiflügeliger Rotor mit Generator in der Gondel · Verfahren: Windkraft, Generator · Materialien: Faserverbund (Glas-, Kohlefaser), Kupfer
- Namensdienst für Rechner – Namen statt Zahlenadressen · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Notebook – tragbarer Rechner mit Akku · Verfahren: Digitales Rechnen, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Silizium (Halbleiter), Lithium
- Personal Computer – Rechner für einzelne Menschen · Verfahren: Digitales Rechnen, Programmieren/Software · Materialien: Silizium (Halbleiter), Kunststoff
- Photovoltaik auf Dächern – Solarmodule erzeugen Strom am Haus · Verfahren: Photovoltaik · Materialien: Silizium (Halbleiter), Aluminium
- Positronen-Emissions-Tomograf – zeigt Stoffwechsel im Körper · Verfahren: Strahlungsquelle und Abschirmung, Diagnose/Bildgebung · Materialien: Elektronische Bauteile
- Programmierbarer Festwertspeicher – löschbarer Speicher für Programme · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Präzisionslandwirtschaft (Anfänge) – Satellitennavigation steuert Dünger und Saat nach Teilflächen · Verfahren: Navigation, Säen, Pflegen, Ernten · Materialien: Elektronische Bauteile
- Rauchmelder für Haushalte – billiger Melder in jeder Wohnung · Verfahren: Strahlungsquelle und Abschirmung, Halbleiterelektronik · Materialien: Elektronische Bauteile
- Rechnergestütztes Konstruieren – Konstruktionszeichnungen am Rechner · Verfahren: Programmieren/Software, Zeichen setzen/Einritzen · Materialien: —
- Router – leitet Datenpakete zwischen Netzen · Verfahren: Datennetz, Halbleiterelektronik · Materialien: Silizium (Halbleiter)
- Spielkonsole – Spielgerät am Fernseher · Verfahren: Programmieren/Software · Materialien: Silizium (Halbleiter)
- Spracherkennung (begrenzt) – Rechner erkennt gesprochene Wörter · Verfahren: Lernende Systeme/KI, Klang erzeugen · Materialien: —
- Strichcode-Scanner an der Kasse – Laser liest Preise automatisch · Verfahren: Optik, Digitales Rechnen · Materialien: Elektronische Bauteile
- Suchmaschine – findet Seiten im Netz · Verfahren: Programmieren/Software, Datennetz · Materialien: —
- Tabellenkalkulation – Rechenblätter mit Formeln am PC · Verfahren: Programmieren/Software · Materialien: —
- Taschenrechner – Rechnen mit einem Gerät in der Hand · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter), Kunststoff
- Textverarbeitung – Texte schreiben, ändern und drucken am Bildschirm · Verfahren: Programmieren/Software · Materialien: —
- Tintenstrahldrucker – winzige Tröpfchen bilden Schrift und Bild · Verfahren: Drucken/Vervielfältigen, Digitales Rechnen · Materialien: Tinte/Farbe, Elektronische Bauteile
- Tonkompression – Musik wird auf ein Zehntel verkleinert · Verfahren: Programmieren/Software, Klang erzeugen · Materialien: —
- Touchscreen – berührungsempfindlicher Bildschirm · Verfahren: Halbleiterelektronik · Materialien: Glas, Elektronische Bauteile
- Tragbares Kassettenabspielgerät – Musik zum Mitnehmen · Verfahren: Klang erzeugen, Magnetismus/Induktion · Materialien: Kunststoff, Elektronische Bauteile
- Vegetationsindex aus Satellitenbildern – Pflanzen reflektieren Nahinfrarot – Wachstum wird kartiert · Verfahren: Optik, Zählen und Rechnen · Materialien: Elektronische Bauteile
- Verschlüsselung mit öffentlichem Schlüssel – Schlüssel zum Verschlüsseln darf jeder kennen · Verfahren: Programmieren/Software, Zählen und Rechnen · Materialien: —
- Videorekorder für zu Hause – Fernsehsendungen aufnehmen · Verfahren: Magnetismus/Induktion · Materialien: Kunststoff, Elektronische Bauteile
- Videotext – Textseiten im Fernsehsignal · Verfahren: Funk/elektromagnetische Wellen, Digitales Rechnen · Materialien: Elektronische Bauteile
- Webbrowser – Programm zeigt Webseiten mit Bildern · Verfahren: Programmieren/Software, Datennetz · Materialien: —
- Wechselrichter – wandelt Solar-Gleichstrom in Netzstrom · Verfahren: Halbleiterelektronik, Wechselstrom und Transformator · Materialien: Silizium (Halbleiter)
- Wertstoffsammlung – Verpackungen werden getrennt gesammelt und verwertet · Verfahren: Regeln, Führung, Recht, Aufsammeln und Tragen · Materialien: Kunststoff, Glas
- Wettermodell auf dem Großrechner – Gleichungen der Atmosphäre werden numerisch gelöst · Verfahren: Programmieren/Software, Zählen und Rechnen · Materialien: —
- Windpark – viele Anlagen speisen gemeinsam ins Netz · Verfahren: Windkraft, Gemeinsames Bauen mit Plan · Materialien: Faserverbund (Glas-, Kohlefaser), Stahl
- World Wide Web – verknüpfte Seiten mit Adressen · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Wärmebildkamera – macht Wärmestrahlung sichtbar · Verfahren: Optik, Halbleiterelektronik · Materialien: Elektronische Bauteile

**22 Digitalzeitalter**

- 3D-Drucker – Gegenstände werden Schicht für Schicht aufgebaut · Verfahren: Robotik/Automatisierung · Materialien: Kunststoff, Elektronische Bauteile
- App-Laden – Programme für Smartphones zentral beziehen · Verfahren: Programmieren/Software, Tausch, Handel, Besitz · Materialien: —
- Automatische Lenkung für Landmaschinen – Traktor fährt zentimetergenau Spur · Verfahren: Navigation, Robotik/Automatisierung · Materialien: Stahl, Elektronische Bauteile
- Bilderkennung mit tiefen Netzen – mehrschichtige Netze erkennen Gegenstände auf Fotos · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Biokunststoff aus Stärke – Kunststoff aus Maisstärke · Verfahren: Gären/Fermentieren, Chemische Umwandlung · Materialien: Kunststoff, Pflanze (wild; Kulturpflanze ab 1.11)
- Bodenfeuchtesensor im Feld – Funk meldet, wann bewässert werden muss · Verfahren: Messen, Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile
- Brand-Erkundungsdrohne – Drohne mit Wärmebildkamera erkundet Brände · Verfahren: Robotik/Automatisierung, Optik · Materialien: Lithium
- Bürgerwissenschaft – Freiwillige erfassen Pflanzen, Vögel und Wetter · Verfahren: Datennetz, Beobachten und Ausprobieren · Materialien: —
- Carsharing – Autos werden geteilt statt besessen · Verfahren: Tausch, Handel, Besitz, Programmieren/Software · Materialien: Stahl
- Cloud-Rechenzentrum – Rechenleistung und Speicher als Dienst · Verfahren: Datennetz, Programmieren/Software · Materialien: Silizium (Halbleiter), Kupfer
- DVD – Film in hoher Qualität auf einer Scheibe · Verfahren: Optik, Digitales Rechnen · Materialien: Kunststoff
- Digitale Patientenakte – Befunde werden elektronisch gespeichert · Verfahren: Programmieren/Software, Regeln, Führung, Recht · Materialien: —
- Digitale Straßenkarte im Netz – Karte mit Suche und Routen · Verfahren: Datennetz, Navigation · Materialien: —
- Digitales Fernsehen – Fernsehen als Datenstrom · Verfahren: Funk/elektromagnetische Wellen, Digitales Rechnen · Materialien: Elektronische Bauteile
- Dünnschicht-Solarzelle – hauchdünne Halbleiterschicht auf Glas · Verfahren: Photovoltaik · Materialien: Seltene Erden/Spezialmetalle, Glas
- E-Book-Lesegerät – Bücher als Dateien lesen · Verfahren: Digitales Rechnen · Materialien: Kunststoff, Lithium
- Elektronische Steuerung im Stromnetz – Netzbetrieb wird digital überwacht und gesteuert · Verfahren: Datennetz, Wechselstrom und Transformator · Materialien: Silizium (Halbleiter)
- Elektronischer Stromzähler – Zähler meldet den Verbrauch über das Netz · Verfahren: Messen, Datennetz · Materialien: Silizium (Halbleiter)
- Elektronisches Papier – Anzeige wie Papier, braucht nur beim Umblättern Strom · Verfahren: Halbleiterelektronik · Materialien: Kunststoff
- Erdwärmesonde – Wärmepumpe nutzt die Wärme aus 100 m Tiefe · Verfahren: Bohren, Kältetechnik · Materialien: Kunststoff, Wasser
- Fahrradverleihsystem – Räder an Stationen per Karte oder Telefon · Verfahren: Tausch, Handel, Besitz, Programmieren/Software · Materialien: Stahl
- Flachbildschirm – dünne Bildschirme statt Bildröhren · Verfahren: Halbleiterelektronik, Optik · Materialien: Glas, Silizium (Halbleiter)
- Flash-Speicher – Daten bleiben ohne Strom erhalten · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Funknetz im Haus – Geräte verbinden sich ohne Kabel · Verfahren: Funk/elektromagnetische Wellen, Datennetz · Materialien: Silizium (Halbleiter)
- Gemeinsame Währung mehrerer Staaten – eine Währung für viele Länder · Verfahren: Tausch, Handel, Besitz, Regeln, Führung, Recht · Materialien: Papier/Papyrus/Pergament, Kunststoff
- Gemeinschaftliche Online-Enzyklopädie – Freiwillige schreiben gemeinsam ein Nachschlagewerk · Verfahren: Datennetz, Bücher und Wissenssammlungen · Materialien: —
- Gesteuertes Laden von Elektroautos – Autos laden, wenn viel Strom im Netz ist · Verfahren: Datennetz, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Silizium (Halbleiter)
- Gesundheitssensor am Körper – Puls und Bewegung werden laufend gemessen · Verfahren: Messen, Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter)
- Grafikprozessor für Rechenaufgaben – Tausende einfache Rechenkerne arbeiten parallel · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Großrechenzentrum mit Freikühlung – Außenluft und Wasser kühlen Serverhallen · Verfahren: Kältetechnik · Materialien: Silizium (Halbleiter), Wasser
- Halbleiterfestplatte – schneller Speicher ohne bewegte Teile · Verfahren: Halbleiterelektronik, Digitales Rechnen · Materialien: Silizium (Halbleiter)
- Kapselendoskopie – schluckbare Kamera fotografiert den Darm · Verfahren: Optik, Diagnose/Bildgebung · Materialien: Silizium (Halbleiter)
- Kollaborierender Roboter – Roboter arbeitet sicher neben Menschen · Verfahren: Robotik/Automatisierung · Materialien: Stahl, Elektronische Bauteile
- Kryptowährung – digitales Geld ohne Zentralbank, gesichert durch Rechenaufwand · Verfahren: Programmieren/Software, Datennetz · Materialien: —
- Kurznachrichtendienst im Netz – Textnachrichten über Datenverbindung · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- LED-Lampe für Haushalte – sparsames, langlebiges Licht · Verfahren: Elektrisches Licht · Materialien: Silizium (Halbleiter)
- LED-Pflanzenlicht – Licht in genau den Farben, die Pflanzen nutzen · Verfahren: Elektrisches Licht, Säen, Pflegen, Ernten · Materialien: Silizium (Halbleiter), Pflanze (wild; Kulturpflanze ab 1.11)
- Laserschneiden – Laser schneidet Bleche genau · Verfahren: Optik, Schneiden/Schaben · Materialien: Stahl, Elektronische Bauteile
- Laufroboter – Roboter hält auf vier Beinen das Gleichgewicht · Verfahren: Robotik/Automatisierung · Materialien: Stahl, Elektronische Bauteile
- Maschinelle Übersetzung mit Statistik – Übersetzung aus großen Textsammlungen · Verfahren: Lernende Systeme/KI · Materialien: —
- Mehrfachverglaste Solarfassade – Fassade erzeugt Strom · Verfahren: Photovoltaik · Materialien: Glas, Silizium (Halbleiter)
- Messnetz für Kohlendioxid-Austausch – Türme messen, wie viel CO₂ Wälder aufnehmen · Verfahren: Messen · Materialien: Elektronische Bauteile
- Metall-3D-Druck – Laser schmilzt Metallpulver schichtweise · Verfahren: Robotik/Automatisierung, Schmelzen · Materialien: Stahl, Titan
- Mobiles Internet – schneller Datenfunk für unterwegs · Verfahren: Funk/elektromagnetische Wellen, Datennetz · Materialien: Silizium (Halbleiter)
- Musikdatei-Abspieler – Tausende Lieder in der Hosentasche · Verfahren: Digitales Rechnen, Klang erzeugen · Materialien: Silizium (Halbleiter), Lithium
- Nahfunk für Geräte – kurze Funkverbindung zu Kopfhörern und Zubehör · Verfahren: Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter)
- Navigationsgerät im Auto – Ansage der Route aus Satellitenposition und Karte · Verfahren: Navigation, Programmieren/Software · Materialien: Silizium (Halbleiter)
- Notbremsassistent – Auto bremst selbst vor Hindernissen · Verfahren: Robotik/Automatisierung · Materialien: Elektronische Bauteile
- Offene Onlinekurse – Hochschulkurse für alle im Netz · Verfahren: Datennetz, Vorführen, Zusehen, Üben · Materialien: —
- Offener Zugang zu Forschung – Fachartikel frei lesbar · Verfahren: Datennetz, Bücher und Wissenssammlungen · Materialien: —
- Offshore-Windpark – Windräder auf See mit stetigem Wind · Verfahren: Windkraft, Gemeinsames Bauen mit Plan · Materialien: Stahl, Faserverbund (Glas-, Kohlefaser)
- Online-Zahlungsdienst – Bezahlen im Netz ohne Kartennummer beim Händler · Verfahren: Datennetz, Tausch, Handel, Besitz · Materialien: —
- Onlinehandel – Waren werden im Netz bestellt und geliefert · Verfahren: Datennetz, Tausch, Handel, Besitz · Materialien: —
- Operationsroboter – Chirurg steuert feine Instrumente über Konsole · Verfahren: Robotik/Automatisierung, Chirurgie · Materialien: Stahl, Elektronische Bauteile
- Organische Leuchtdiode – selbstleuchtende, dünne Bildpunkte · Verfahren: Halbleiterelektronik, Elektrisches Licht · Materialien: Kunststoff, Glas
- Perowskit-Solarzelle – neuartiger Kristall, billig herzustellen · Verfahren: Photovoltaik · Materialien: Grundchemikalien, Glas
- Pflanzenvermessung mit Kameras – Wachstum vieler Pflanzen wird automatisch erfasst · Verfahren: Optik, Messen · Materialien: Silizium (Halbleiter), Pflanze (wild; Kulturpflanze ab 1.11)
- Photovoltaik in Massenfertigung – Solarmodule werden billig wie nie · Verfahren: Photovoltaik, Siedlung, Vorräte, Arbeitsteilung · Materialien: Silizium (Halbleiter), Aluminium
- Planeten anderer Sterne finden – Lichtschwankungen verraten ferne Planeten · Verfahren: Optik, Messen · Materialien: Glas, Silizium (Halbleiter)
- Podcast – Sendungen zum Abonnieren · Verfahren: Datennetz, Klang erzeugen · Materialien: —
- Rechner schlägt Schachweltmeister – Suchprogramm gewinnt gegen den besten Menschen · Verfahren: Lernende Systeme/KI, Programmieren/Software · Materialien: Silizium (Halbleiter)
- Rechnergestützte Medikamentenentwicklung – Wirkstoffe werden am Rechner vorausgewählt · Verfahren: Programmieren/Software, Chemische Umwandlung · Materialien: —
- Regenwassernutzung im Haus – Zisterne versorgt Toilette und Garten · Verfahren: Lagern, Hydraulik/Pneumatik · Materialien: Wasser, Kunststoff
- Roboterstaubsauger – fährt selbstständig durch die Wohnung · Verfahren: Robotik/Automatisierung · Materialien: Kunststoff, Lithium
- Schwarmfinanzierung – viele kleine Beträge finanzieren ein Vorhaben · Verfahren: Datennetz, Tausch, Handel, Besitz · Materialien: —
- Smart-Home-Steuerung – Heizung und Licht werden über das Netz geregelt · Verfahren: Datennetz, Robotik/Automatisierung · Materialien: Silizium (Halbleiter)
- Smartphone – Telefon, Rechner, Kamera und Navigation in einem Gerät · Verfahren: Halbleiterelektronik, Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter), Lithium, Glas
- Soziales Netzwerk – Menschen teilen Nachrichten, Bilder und Kontakte · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Speicherstick – Datenspeicher im Taschenformat · Verfahren: Halbleiterelektronik · Materialien: Silizium (Halbleiter), Kunststoff
- Sprachassistent – Gerät versteht gesprochene Fragen · Verfahren: Lernende Systeme/KI, Klang erzeugen · Materialien: Silizium (Halbleiter)
- Suchmaschine mit Verweisanalyse – Seiten werden nach Verweisen gewichtet · Verfahren: Programmieren/Software, Lernende Systeme/KI · Materialien: —
- Tablet-Rechner – flacher Rechner mit Touchscreen · Verfahren: Digitales Rechnen, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Glas, Lithium
- Telemedizin – Diagnose über Datenverbindung · Verfahren: Datennetz, Diagnose/Bildgebung · Materialien: —
- Tragbares Gerät am Handgelenk – Uhr mit Sensoren und Datenverbindung · Verfahren: Halbleiterelektronik, Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter), Lithium
- Tragbares Ultraschallgerät – Ultraschall im Taschenformat · Verfahren: Klang erzeugen, Diagnose/Bildgebung · Materialien: Silizium (Halbleiter)
- Universeller Geräteanschluss – eine Steckerart für viele Geräte, mit Stromversorgung · Verfahren: Gleichstromkreis, Datennetz · Materialien: Kupfer, Kunststoff
- Vernetzter Rauchmelder – Melder alarmieren sich gegenseitig · Verfahren: Funk/elektromagnetische Wellen, Halbleiterelektronik · Materialien: Silizium (Halbleiter)
- Videostreaming – Filme werden über das Netz abgespielt · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Videotelefonie im Netz – Gespräche mit Bild über das Internet · Verfahren: Datennetz, Programmieren/Software · Materialien: —
- Virtualisierung – ein Rechner verhält sich wie viele · Verfahren: Programmieren/Software · Materialien: —
- Waldbrand-Frühwarnung mit Wetterdaten – Brandgefahr wird täglich berechnet · Verfahren: Programmieren/Software, Messen · Materialien: —
- Weblog – jeder veröffentlicht Texte im Netz · Verfahren: Datennetz, Schreiben und Lesen · Materialien: —
- Wettbewerb selbstfahrender Autos – Fahrzeuge finden ohne Fahrer durch die Wüste · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Elektronische Bauteile

**23 Biotechnologie-Ära**

- Abbaubare Elektronik – Bauteile zersetzen sich nach Gebrauch · Verfahren: Halbleiterelektronik · Materialien: Kunststoff, Silizium (Halbleiter)
- Agri-Photovoltaik – Solarmodule über Feldern spenden Schatten und Strom · Verfahren: Photovoltaik, Säen, Pflegen, Ernten · Materialien: Silizium (Halbleiter), Pflanze (wild; Kulturpflanze ab 1.11)
- Aufmerksamkeitsbasierte Netzarchitektur – Netz gewichtet Beziehungen zwischen allen Teilen der Eingabe · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Barrierefreie Bedienung mit Sprache – Geräte werden ohne Bildschirm bedient · Verfahren: Lernende Systeme/KI, Klang erzeugen · Materialien: Silizium (Halbleiter)
- Beidseitige Solarmodule – nutzen auch reflektiertes Licht · Verfahren: Photovoltaik · Materialien: Silizium (Halbleiter), Glas
- Bilderzeugung aus Text – Bilder werden aus einer Beschreibung erzeugt · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Datenschutzrecht – Rechte an den eigenen Daten · Verfahren: Regeln, Führung, Recht, Datennetz · Materialien: —
- Digitale Zwillinge von Städten – Stadt als Rechenmodell für Planung · Verfahren: Programmieren/Software · Materialien: —
- Drohnen-Aufforstung – Drohnen säen Samenkugeln in unzugängliches Gelände · Verfahren: Robotik/Automatisierung, Säen, Pflegen, Ernten · Materialien: Samen, Lithium
- Elektrische Signale in Pflanzen messen – Pflanzen leiten Reize als elektrische Signale weiter · Verfahren: Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Elektronische Bauteile
- Elektroautos speisen zurück – Autobatterien stützen das Stromnetz · Verfahren: Energiespeicher (Akku, Brennstoffzelle), Datennetz · Materialien: Lithium
- Erdbeben-Frühwarnung per Telefon – Sekunden Vorwarnung über das Mobilnetz · Verfahren: Datennetz, Messen · Materialien: Silizium (Halbleiter), Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)
- Erweiterte Realität – Brille blendet Informationen ins Sichtfeld · Verfahren: Optik, Programmieren/Software · Materialien: Silizium (Halbleiter), Glas
- Fernlehre in Echtzeit – Unterricht über Videoverbindung für alle · Verfahren: Datennetz, Vorführen, Zusehen, Üben · Materialien: —
- Gehirn-Computer-Schnittstelle – Implantat übersetzt Hirnsignale in Befehle · Verfahren: Chirurgie, Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Geschlossene Insulinregelung – Sensor und Pumpe regeln den Blutzucker selbst · Verfahren: Robotik/Automatisierung, Messen · Materialien: Silizium (Halbleiter)
- Großes Sprachmodell – Modell erzeugt und versteht Sprache aus riesigen Textmengen · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Humanoider Roboter – menschenähnlicher Roboter für Lager und Haushalt · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Stahl, Lithium
- KI schlägt Go-Meister – lernendes System gewinnt das schwierigste Brettspiel · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- KI-Gesetz – Regeln für lernende Systeme nach Risiko · Verfahren: Regeln, Führung, Recht, Lernende Systeme/KI · Materialien: —
- KI-gestützte Wirkstoffsuche – lernende Systeme finden neue Antibiotika-Kandidaten · Verfahren: Lernende Systeme/KI, Wirkstoffe nutzen · Materialien: Silizium (Halbleiter)
- Künstliches Blatt – Lichtzelle spaltet Wasser direkt in Wasserstoff und Sauerstoff · Verfahren: Photovoltaik, Elektrolyse · Materialien: Silizium (Halbleiter), Wasser, Sonnenlicht
- Lagerroboter-Schwarm – Hunderte Roboter bewegen Regale · Verfahren: Robotik/Automatisierung · Materialien: Lithium
- Medizinisches Exoskelett – Gestell hilft Gelähmten beim Gehen · Verfahren: Robotik/Automatisierung · Materialien: Stahl, Lithium
- Mehrsprachige Echtzeit-Übersetzung – gesprochene Sprache wird sofort übersetzt · Verfahren: Lernende Systeme/KI, Klang erzeugen · Materialien: Silizium (Halbleiter)
- Mikro-LED-Bildschirm – winzige LEDs als Bildpunkte · Verfahren: Elektrisches Licht, Halbleiterelektronik · Materialien: Silizium (Halbleiter)
- Neuromorpher Chip – Chip arbeitet nach dem Vorbild von Nervenzellen · Verfahren: Halbleiterelektronik, Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Photonischer Chip – Licht statt Elektronen überträgt Daten im Chip · Verfahren: Optik, Halbleiterelektronik · Materialien: Silizium (Halbleiter), Glas
- Proteinstruktur-Vorhersage mit KI – Faltung von Eiweißen wird aus der Sequenz vorhergesagt · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Robotertaxi – Taxi ohne Fahrer in ausgewählten Städten · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Silizium (Halbleiter), Lithium
- Schwimmende Solaranlage – Solarmodule auf Seen · Verfahren: Photovoltaik, Schwimmen/Auftrieb · Materialien: Silizium (Halbleiter), Kunststoff
- Selbstlernendes Spielsystem – System lernt Spiele nur durch Spielen gegen sich selbst · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Tandem-Solarzelle – zwei Schichten nutzen mehr Farben des Lichts · Verfahren: Photovoltaik · Materialien: Silizium (Halbleiter), Grundchemikalien
- Tiefseebergbau (Erkundung) – Manganknollen am Meeresboden · Verfahren: Graben/Abbauen im Gelände, Robotik/Automatisierung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz)
- Transparentes Holz – Holz ohne Lignin, mit Harz getränkt, lässt Licht durch · Verfahren: Chemische Umwandlung · Materialien: Holz, Kunststoff
- Unkrautroboter – Kamera erkennt Unkraut, Laser oder Werkzeug entfernt es · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Lithium, Silizium (Halbleiter)
- Virtuelle Realität – Brille versetzt in eine berechnete Welt · Verfahren: Optik, Programmieren/Software · Materialien: Silizium (Halbleiter)
- Wasserstoff-Brennstoffzellenfahrzeug – Auto oder Zug fährt mit Wasserstoff · Verfahren: Energiespeicher (Akku, Brennstoffzelle), Elektromotor · Materialien: Wasserstoff, Platin
- Wettervorhersage mit KI – lernende Modelle sagen Wetter schneller voraus · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)

**24 Zukunft / Singularität**

- Allgemeine künstliche Intelligenz – System lernt jede geistige Aufgabe so gut wie ein Mensch · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Autonomes Forschungslabor – Roboter planen, führen aus und werten Versuche aus · Verfahren: Lernende Systeme/KI, Robotik/Automatisierung · Materialien: Silizium (Halbleiter), Stahl
- Autonomes Frachtschiff – Schiff fährt ohne Besatzung · Verfahren: Robotik/Automatisierung, Navigation · Materialien: Stahl, Silizium (Halbleiter)
- Bauen mit Mondgestein – Roboter drucken Wände aus geschmolzenem Regolith · Verfahren: Robotik/Automatisierung, Schmelzen · Materialien: Stein, Elektrische Quelle (Vorrat)
- Bildung durch persönliche KI-Lehrer – jeder Mensch hat einen geduldigen Lehrer · Verfahren: Lernende Systeme/KI, Vorführen, Zusehen, Üben · Materialien: Silizium (Halbleiter)
- Digitale Direktdemokratie – Bürger stimmen direkt über Netz ab · Verfahren: Datennetz, Regeln, Führung, Recht · Materialien: —
- Gebäude, die Licht in Nahrung wandeln – Fassaden mit Algen und Pflanzen erzeugen Biomasse · Verfahren: Säen, Pflegen, Ernten, Photovoltaik · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Glas
- Gedanken-Upload – Bewusstsein wird in einen Rechner übertragen · Verfahren: Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Gedrucktes Haus in einem Tag – Roboter drucken ganze Häuser · Verfahren: Robotik/Automatisierung, Zement/Beton herstellen · Materialien: Mörtel/Beton
- Gedächtnisunterstützung durch Implantat – Implantat stützt geschwächtes Gedächtnis · Verfahren: Lernende Systeme/KI, Chirurgie · Materialien: Silizium (Halbleiter)
- Gehirn-Computer-Schnittstelle für alle – Gedanken steuern Geräte ohne Operation · Verfahren: Lernende Systeme/KI, Chirurgie · Materialien: Silizium (Halbleiter)
- Haushaltsroboter für alle Arbeiten – Roboter kocht, putzt und pflegt · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Lithium, Silizium (Halbleiter)
- KI-gestützte Werkstoffentdeckung – neue Werkstoffe werden am Rechner gefunden und automatisch erprobt · Verfahren: Lernende Systeme/KI, Chemische Umwandlung · Materialien: Silizium (Halbleiter)
- Künstliche Photosynthese im Industriemaßstab – Anlagen machen aus Licht, Wasser und CO₂ Kraftstoffe · Verfahren: Photovoltaik, Chemische Umwandlung · Materialien: Silizium (Halbleiter), Wasser, Sonnenlicht
- Langzeitarchiv für Jahrtausende – Daten werden in Glas geschrieben und halten sehr lange · Verfahren: Optik, Digitales Rechnen · Materialien: Glas
- Lebensspuren auf anderen Planeten finden – Atemgase wie Sauerstoff in fremden Atmosphären · Verfahren: Optik, Beobachten und Ausprobieren · Materialien: Silizium (Halbleiter)
- Lernende Städte – Städte passen Verkehr, Energie und Grün selbst an · Verfahren: Lernende Systeme/KI, Regeln, Führung, Recht · Materialien: Silizium (Halbleiter)
- Löschroboter-Schwärme – Roboter bekämpfen Brände gemeinsam · Verfahren: Robotik/Automatisierung · Materialien: Lithium, Wasser
- Pflanzen-Netzwerk als Sensorfeld – ganze Wälder melden Trockenheit und Feuer · Verfahren: Messen, Datennetz · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Silizium (Halbleiter)
- Rechtsstatus für künstliche Intelligenz – Rechte und Pflichten fortgeschrittener KI-Systeme · Verfahren: Regeln, Führung, Recht, Lernende Systeme/KI · Materialien: —
- Solarkraftwerk im Weltraum – Satelliten sammeln Sonnenlicht und senden Energie per Mikrowelle · Verfahren: Photovoltaik, Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter), Aluminium
- Technologische Singularität – Technik verbessert sich schneller, als Menschen folgen können · Verfahren: Lernende Systeme/KI · Materialien: —
- Universalübersetzer – Verständigung in jeder Sprache ohne Verzögerung · Verfahren: Lernende Systeme/KI, Klang erzeugen · Materialien: Silizium (Halbleiter)
- Verständigung mit Tieren und Pflanzen erforschen – Muster in Lauten und Signalen von Tieren und Pflanzen werden gedeutet · Verfahren: Lernende Systeme/KI, Beobachten und Ausprobieren · Materialien: Silizium (Halbleiter)
- Vollautomatische Fabrik – Fertigung ohne menschliche Arbeit vor Ort · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Stahl, Silizium (Halbleiter)
- Vollautomatische Landwirtschaft – Roboter säen, pflegen und ernten jede Pflanze einzeln · Verfahren: Robotik/Automatisierung, Säen, Pflegen, Ernten · Materialien: Silizium (Halbleiter), Lithium
- Vollautonomer Verkehr – alle Fahrzeuge fahren ohne Fahrer und stimmen sich ab · Verfahren: Robotik/Automatisierung, Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Weltweite Wettersteuerung (lokal) – Niederschlag wird lokal gezielt beeinflusst · Verfahren: Lernende Systeme/KI, Messen · Materialien: Silizium (Halbleiter)
- Wissen aller Menschen frei zugänglich – gesamtes Wissen frei, übersetzt und geprüft · Verfahren: Datennetz, Bücher und Wissenssammlungen · Materialien: —
- Wüstenbegrünung mit entsalztem Meerwasser – Solarstrom entsalzt Wasser für Wüstenwälder · Verfahren: Bewässern, Photovoltaik · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser, Silizium (Halbleiter)
- Ökosystem-Simulation in Echtzeit – Rechenmodelle ganzer Ökosysteme helfen bei Entscheidungen · Verfahren: Programmieren/Software, Lernende Systeme/KI · Materialien: Silizium (Halbleiter)

### Alpha 1.31 – Biotechnik (97 neu)
Neue Grundlagen – Verfahren: Gentechnik im Labor, Zell- und Mikrobenkultur; Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA).


**18 Viktorianisches Zeitalter**

- Erreger in Reinkultur – einzelne Bakterienarten werden getrennt gezüchtet · Verfahren: Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien), Glas
- Nährboden mit Agar – festes Gel aus Algen als Nährboden · Verfahren: Zell- und Mikrobenkultur · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Glas
- Petrischale – flache Glasschale mit Deckel für Kulturen · Verfahren: Glas schmelzen und formen, Zell- und Mikrobenkultur · Materialien: Glas

**19 Moderne / Erster Weltkrieg**

- Gelbfieber-Impfung – Impfstoff aus gezüchtetem Virus · Verfahren: Impfen, Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien)
- Penicillin entdecken – Schimmelpilz hemmt Bakterien · Verfahren: Beobachten und Ausprobieren, Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien)

**20 Atomzeitalter**

- Antibiotikum gegen Tuberkulose – Wirkstoff aus Bodenbakterien · Verfahren: Zell- und Mikrobenkultur, Wirkstoffe nutzen · Materialien: Mikroorganismen (Hefe, Bakterien)
- Doppelhelix der Erbsubstanz – Erbsubstanz als Doppelstrang mit Basenpaaren · Verfahren: Beobachten und Ausprobieren, Chemische Umwandlung · Materialien: Erbgut (DNA/RNA)
- Genetischer Code – je drei Basen stehen für einen Baustein der Eiweiße · Verfahren: Chemische Umwandlung, Zählen und Rechnen · Materialien: Erbgut (DNA/RNA)
- Kinderlähmungs-Impfung – Impfstoff aus Zellkulturen · Verfahren: Impfen, Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe
- Organverpflanzung – Niere oder Herz wird übertragen · Verfahren: Chirurgie · Materialien: Lebende Zellen/Gewebe
- Penicillin in Massenproduktion – Antibiotikum aus großen Gärtanks · Verfahren: Zell- und Mikrobenkultur, Gären/Fermentieren · Materialien: Mikroorganismen (Hefe, Bakterien)
- Pflanzen aus Einzelzellen – aus einer Zelle wächst eine ganze Pflanze · Verfahren: Zell- und Mikrobenkultur · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Lebende Zellen/Gewebe
- Pflanzengewebekultur – Pflanzen werden steril im Glas vermehrt · Verfahren: Zell- und Mikrobenkultur · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Lebende Zellen/Gewebe

**21 Informationszeitalter**

- DNA-Sequenzierung – Reihenfolge der Basen wird gelesen · Verfahren: Gentechnik im Labor, Chemische Umwandlung · Materialien: Erbgut (DNA/RNA), Grundchemikalien
- Genetischer Fingerabdruck – DNA-Muster unterscheidet Menschen · Verfahren: Gentechnik im Labor, Diagnose/Bildgebung · Materialien: Erbgut (DNA/RNA)
- Gentechnisch hergestelltes Insulin – Bakterien produzieren menschliches Insulin · Verfahren: Gentechnik im Labor, Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Gentechnisch veränderte Pflanze – Bodenbakterium überträgt ein Gen in eine Pflanze · Verfahren: Gentechnik im Labor, Zell- und Mikrobenkultur · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Gentechnisch veränderte Tomate im Handel – erste zugelassene gentechnisch veränderte Frucht · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Gentechnischer Impfstoff – Impfstoff aus gentechnisch gebildetem Eiweiß · Verfahren: Gentechnik im Labor, Impfen · Materialien: Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Künstliche Befruchtung im Glas – Befruchtung außerhalb des Körpers · Verfahren: Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe, Glas
- Monoklonale Antikörper – identische Antikörper aus einer Zelllinie · Verfahren: Zell- und Mikrobenkultur, Impfen · Materialien: Lebende Zellen/Gewebe
- Polymerase-Kettenreaktion – DNA wird in Temperaturzyklen milliardenfach vervielfältigt · Verfahren: Gentechnik im Labor, Garen/Kochen · Materialien: Erbgut (DNA/RNA), Grundchemikalien
- Rekombinante DNA – Gene werden zwischen Lebewesen übertragen · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Mikroorganismen (Hefe, Bakterien)
- Restriktionsenzyme – Enzyme schneiden DNA an bestimmten Stellen · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Mikroorganismen (Hefe, Bakterien)

**22 Digitalzeitalter**

- Antikörpertherapie – Antikörper als Medikament · Verfahren: Zell- und Mikrobenkultur, Wirkstoffe nutzen · Materialien: Lebende Zellen/Gewebe
- Embryonale Stammzellen – Zellen, aus denen alle Gewebe werden können · Verfahren: Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe
- Erstes Pflanzengenom – Erbgut einer Modellpflanze vollständig gelesen · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Genomweite Krankheitsstudien – Erbgut vieler Menschen wird mit Krankheiten verglichen · Verfahren: Gentechnik im Labor, Zählen und Rechnen · Materialien: Erbgut (DNA/RNA)
- Gentherapie – gesundes Gen wird in Zellen eingebracht · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Lebende Zellen/Gewebe
- Herbizidtolerante Kulturpflanzen – Pflanze übersteht ein bestimmtes Unkrautmittel · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Hochdurchsatz-Sequenzierung – Millionen DNA-Stücke werden parallel gelesen · Verfahren: Gentechnik im Labor, Digitales Rechnen · Materialien: Erbgut (DNA/RNA), Silizium (Halbleiter)
- Humangenomprojekt – Erbgut des Menschen vollständig gelesen · Verfahren: Gentechnik im Labor, Programmieren/Software · Materialien: Erbgut (DNA/RNA)
- Impfstoff gegen krebsauslösende Viren – schützt vor Viren, die Krebs verursachen · Verfahren: Impfen, Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)
- Induzierte Stammzellen – Körperzellen werden in Stammzellen zurückverwandelt · Verfahren: Zell- und Mikrobenkultur, Gentechnik im Labor · Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA)
- Insektenresistente Kulturpflanzen – Pflanze bildet ein Bakterieneiweiß gegen Fraßinsekten · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Klonen eines Säugetiers – Tier aus dem Zellkern einer Körperzelle · Verfahren: Zell- und Mikrobenkultur · Materialien: Tier (wild; Nutztier ab 1.11), Lebende Zellen/Gewebe
- Markergestützte Züchtung – Erbmerkmale werden im Labor erkannt, bevor die Pflanze wächst · Verfahren: Gentechnik im Labor, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- RNA-Interferenz – kurze RNA schaltet Gene gezielt ab · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)
- Reisgenom – Erbgut einer Hauptkulturpflanze · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Vitaminangereicherter Reis – Reis bildet eine Vitamin-Vorstufe · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)

**23 Biotechnologie-Ära**

- Basen-Editierung – einzelne DNA-Buchstaben werden ohne Doppelstrangbruch getauscht · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)
- Baustoff aus Pilzgeflecht – Pilzmyzel wächst zu leichten Dämmplatten · Verfahren: Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien), Pflanze (wild; Kulturpflanze ab 1.11)
- Biologisches Rechnen mit DNA – Daten werden in DNA gespeichert · Verfahren: Gentechnik im Labor, Digitales Rechnen · Materialien: Erbgut (DNA/RNA)
- Dürretolerante Sorten – Pflanzen kommen mit weniger Wasser aus · Verfahren: Gentechnik im Labor, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Einzelzell-Sequenzierung – Genaktivität jeder einzelnen Zelle · Verfahren: Gentechnik im Labor · Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA)
- Eiweiß-Entwurf am Rechner – neue Eiweiße mit gewünschter Funktion werden entworfen · Verfahren: Lernende Systeme/KI, Gentechnik im Labor · Materialien: Silizium (Halbleiter)
- Fleisch aus Zellkultur – Fleisch wächst ohne Tier im Bioreaktor · Verfahren: Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe
- Flüssigbiopsie – Krebsspuren im Blut statt Gewebeprobe · Verfahren: Diagnose/Bildgebung, Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)
- Genetische Vielfalt sichern – Erbgut bedrohter Pflanzen wird gelesen und gespeichert · Verfahren: Lagern, Gentechnik im Labor · Materialien: Samen, Erbgut (DNA/RNA)
- Genomeditierte Kulturpflanze – z. B. pilzresistenter Weizen durch gezielte Änderung eigener Gene · Verfahren: Gentechnik im Labor, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Genschere – programmierbares Enzym schneidet DNA an gewählter Stelle · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Mikroorganismen (Hefe, Bakterien)
- Gentests für Pflanzenkrankheiten im Feld – Schnelltest erkennt Erreger an der Pflanze · Verfahren: Gentechnik im Labor, Diagnose/Bildgebung · Materialien: Erbgut (DNA/RNA), Silizium (Halbleiter)
- Getreide mit effizienterer Kohlenstoffbindung – Reis soll einen effizienteren Photosyntheseweg erhalten · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Getreide, das Stickstoff selbst bindet – Getreide arbeitet mit stickstoffbindenden Bakterien zusammen · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Gewebedruck – Zellen werden schichtweise zu Gewebe gedruckt · Verfahren: Zell- und Mikrobenkultur, Robotik/Automatisierung · Materialien: Lebende Zellen/Gewebe, Kunststoff
- Hefe mit künstlichen Chromosomen – ganze Chromosomen werden neu geschrieben · Verfahren: Gentechnik im Labor · Materialien: Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Künstliche Spinnenseide – Bakterien bilden Seideneiweiß · Verfahren: Gären/Fermentieren, Gentechnik im Labor · Materialien: Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Leuchtende Zierpflanze – Gene aus einem Leuchtpilz lassen die Pflanze schwach leuchten · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Malaria-Impfstoff – erster wirksamer Impfstoff gegen einen Parasiten · Verfahren: Impfen · Materialien: Erbgut (DNA/RNA)
- Organoide – Mini-Organe aus Stammzellen für Forschung · Verfahren: Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe
- Phagentherapie – Viren gegen resistente Bakterien · Verfahren: Zell- und Mikrobenkultur, Wirkstoffe nutzen · Materialien: Mikroorganismen (Hefe, Bakterien)
- Prime-Editierung – gezieltes Umschreiben kurzer DNA-Abschnitte · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)
- Präzisionsfermentation – Mikroben bilden Milcheiweiß und andere Zutaten · Verfahren: Gären/Fermentieren, Gentechnik im Labor · Materialien: Mikroorganismen (Hefe, Bakterien), Erbgut (DNA/RNA)
- Salztolerante Pflanzen – Anbau auf versalzten Böden · Verfahren: Zucht und Auslese, Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Schweineorgan für Menschen – gentechnisch angepasstes Tierorgan wird übertragen · Verfahren: Gentechnik im Labor, Chirurgie · Materialien: Tier (wild; Nutztier ab 1.11), Erbgut (DNA/RNA)
- Stärke aus Kohlendioxid ohne Pflanze – Enzymkette baut im Labor Stärke aus CO₂ · Verfahren: Chemische Umwandlung, Gentechnik im Labor · Materialien: Brenngas (Erdgas, Wasserstoff), Grundchemikalien
- Synthetische Minimalzelle – Bakterium mit vollständig künstlich hergestelltem Erbgut · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Lebende Zellen/Gewebe
- Umwelt-DNA aus Wasserproben – Arten werden an DNA-Spuren im Wasser erkannt · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Wasser
- Verbesserte Photosynthese im Feld – schnellere Anpassung an Lichtwechsel steigert den Ertrag · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Zelltherapie gegen Blutkrebs – eigene Immunzellen werden umprogrammiert · Verfahren: Gentechnik im Labor, Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA)
- Zugelassene Genschere-Therapie – erbliche Blutkrankheit wird mit Genschere behandelt · Verfahren: Gentechnik im Labor · Materialien: Lebende Zellen/Gewebe
- mRNA-Impfstoff – Bauanleitung in Fettbläschen lässt Körperzellen ein Erregereiweiß bilden · Verfahren: Impfen, Gentechnik im Labor · Materialien: Erbgut (DNA/RNA)

**24 Zukunft / Singularität**

- Altern deutlich verlangsamen – Ursachen des Alterns werden behandelt · Verfahren: Gentechnik im Labor, Wirkstoffe nutzen · Materialien: Erbgut (DNA/RNA)
- Biologisch angetriebene Maschinen – Muskel- oder Pflanzenzellen bewegen kleine Maschinen · Verfahren: Zell- und Mikrobenkultur, Robotik/Automatisierung · Materialien: Lebende Zellen/Gewebe, Kunststoff
- Biologisch gewachsene Baustoffe – Ziegel und Platten wachsen aus Pilzen und Bakterien · Verfahren: Zell- und Mikrobenkultur · Materialien: Mikroorganismen (Hefe, Bakterien), Pflanze (wild; Kulturpflanze ab 1.11)
- Feuerfeste Pflanzengewebe – Pflanzen mit hitzebeständiger Rinde · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Gesteuerte Evolution von Nutzpflanzen – KI schlägt Erbänderungen vor, Feldtests entscheiden · Verfahren: Gentechnik im Labor, Lernende Systeme/KI · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Gewebe-Regeneration nach Pflanzenvorbild – verlorene Gliedmaßen wachsen nach, wie Pflanzen Triebe ersetzen · Verfahren: Gentechnik im Labor, Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA)
- Gezüchtete Ersatzorgane – Organe aus eigenen Zellen werden gedruckt und herangezogen · Verfahren: Zell- und Mikrobenkultur, Robotik/Automatisierung · Materialien: Lebende Zellen/Gewebe
- Globale Frühwarnung für Pflanzenseuchen – Sensoren und Satelliten melden Krankheitsausbrüche sofort · Verfahren: Gentechnik im Labor, Datennetz · Materialien: Silizium (Halbleiter), Erbgut (DNA/RNA)
- Holz aus dem Bioreaktor – Holzgewebe wächst ohne Baum · Verfahren: Zell- und Mikrobenkultur · Materialien: Lebende Zellen/Gewebe, Pflanze (wild; Kulturpflanze ab 1.11)
- Kohlenstoff-Supersammler-Pflanzen – Pflanzen speichern mehr Kohlenstoff dauerhaft in tiefen Wurzeln · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Krankheitsüberträger gezielt verdrängen – Erbgutänderungen verbreiten sich in Mückenbeständen · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Tier (wild; Nutztier ab 1.11)
- Kryoschlaf für Raumreisen – Stoffwechsel wird für lange Reisen gesenkt · Verfahren: Kältetechnik · Materialien: Lebende Zellen/Gewebe
- Personalisierte Medizin für alle – Behandlung nach dem eigenen Erbgut und Zustand · Verfahren: Gentechnik im Labor, Lernende Systeme/KI · Materialien: Erbgut (DNA/RNA), Silizium (Halbleiter)
- Pflanzen für Marsböden – Pflanzen vertragen salzige, giftige Marsböden · Verfahren: Gentechnik im Labor, Säen, Pflegen, Ernten · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Pflanzen mit eigener Stickstoffversorgung überall – alle Hauptkulturen brauchen keinen Stickstoffdünger mehr · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Pflanzen, die Schadstoffe abbauen – Pflanzen reinigen Böden von Metallen und Giften · Verfahren: Gentechnik im Labor, Kompostieren/Zersetzen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Pflanzenwesen-artige Organismen (Gedankenspiel) – bewegliche Lebewesen, die Energie aus Licht gewinnen · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Pflanzliche Solarzellen – Strom direkt aus lebenden Pflanzen · Verfahren: Photovoltaik, Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Silizium (Halbleiter)
- Pflanzliches Rechnen – lebende Zellen verarbeiten Signale wie Schaltkreise · Verfahren: Gentechnik im Labor, Digitales Rechnen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Photosynthese mit erweitertem Lichtspektrum – Pflanzen nutzen auch Infrarotlicht · Verfahren: Gentechnik im Labor · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Protozelle aus dem Baukasten – Leben wird aus unbelebten Bausteinen aufgebaut · Verfahren: Gentechnik im Labor · Materialien: Grundchemikalien, Erbgut (DNA/RNA)
- Unbegrenzte Lebensdauer von Zellen – Zellalterung wird umkehrbar · Verfahren: Gentechnik im Labor · Materialien: Lebende Zellen/Gewebe, Erbgut (DNA/RNA)
- Universeller Grippeimpfstoff – ein Impfstoff schützt vor allen Grippeviren · Verfahren: Impfen · Materialien: Erbgut (DNA/RNA)
- Wetterfeste Kulturpflanzen für jede Klimazone – Sorten für Hitze, Kälte, Salz und Dürre zugleich · Verfahren: Gentechnik im Labor, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Erbgut (DNA/RNA)
- Wiederherstellung ausgestorbener Arten – Merkmale ausgestorbener Arten werden in Verwandte zurückgebracht · Verfahren: Gentechnik im Labor · Materialien: Erbgut (DNA/RNA), Tier (wild; Nutztier ab 1.11)

### Alpha 1.32 – Hochtechnologie und Raumfahrt (129 neu)
Neue Grundlagen – Verfahren: Kernspaltung, Kernfusion, Fliegen/Aerodynamik, Rückstoßantrieb, Raumfahrt, Nanotechnik, Quantentechnik; Materialien: Uran (Kernbrennstoff), Nanomaterial (Graphen, Nanoröhren), Supraleiter.


**17 Industrielle Revolution**

- Fallschirm – großer Schirm bremst den Fall · Verfahren: Fliegen/Aerodynamik · Materialien: Textil/Stoff, Schnur/Seil

**18 Viktorianisches Zeitalter**

- Gleitflug – Gleiter mit gewölbten Flügeln trägt einen Menschen · Verfahren: Fliegen/Aerodynamik · Materialien: Holz, Textil/Stoff
- Lenkbares Luftschiff – Ballon mit Motor und Ruder · Verfahren: Schwimmen/Auftrieb, Fliegen/Aerodynamik · Materialien: Textil/Stoff, Brenngas (Erdgas, Wasserstoff)
- Radioaktivität entdecken – Uransalze senden ohne Energiezufuhr Strahlen aus · Verfahren: Strahlungsquelle und Abschirmung · Materialien: Uran (Kernbrennstoff)

**19 Moderne / Erster Weltkrieg**

- Atomkern entdecken – fast die ganze Masse sitzt im winzigen Kern · Verfahren: Strahlungsquelle und Abschirmung, Beobachten und Ausprobieren · Materialien: Gold, Uran (Kernbrennstoff)
- Flüssigkeitsrakete – Rakete mit flüssigem Treibstoff · Verfahren: Rückstoßantrieb · Materialien: Stahl, Erdöl und Treibstoffe
- Ganzmetallflugzeug – tragende Metallhaut statt Holz und Stoff · Verfahren: Fliegen/Aerodynamik, Verbrennungsmotor · Materialien: Aluminium, Stahl
- Hubschrauber – drehende Flügel tragen und steuern das Fluggerät · Verfahren: Fliegen/Aerodynamik, Gekoppelte Drehsysteme · Materialien: Stahl, Aluminium
- Linienflugverkehr – regelmäßige Flüge nach Plan · Verfahren: Fliegen/Aerodynamik, Regeln, Führung, Recht · Materialien: Aluminium, Erdöl und Treibstoffe
- Motorflugzeug – gesteuerter Motorflug mit Verwindung der Tragflächen · Verfahren: Fliegen/Aerodynamik, Verbrennungsmotor · Materialien: Holz, Textil/Stoff, Erdöl und Treibstoffe
- Quantenmechanik – Wellengleichung beschreibt Atome · Verfahren: Zählen und Rechnen, Quantentechnik · Materialien: Papier/Papyrus/Pergament
- Sanitätsflugzeug – Flugzeug bringt Kranke ins Krankenhaus · Verfahren: Fliegen/Aerodynamik, Wunden versorgen · Materialien: Aluminium

**20 Atomzeitalter**

- Bemannte Raumfahrt – Mensch umkreist die Erde und kehrt zurück · Verfahren: Raumfahrt · Materialien: Aluminium, Stahl
- Druckwasserreaktor – Wasser unter hohem Druck kühlt und bremst Neutronen · Verfahren: Kernspaltung, Hydraulik/Pneumatik · Materialien: Uran (Kernbrennstoff), Stahl, Wasser
- Düsenverkehrsflugzeug – Verkehrsflugzeug mit Strahltriebwerken · Verfahren: Fliegen/Aerodynamik, Turbine · Materialien: Aluminium, Erdöl und Treibstoffe
- Fusionsforschung mit Magnetfeld – Plasma wird in einem ringförmigen Magnetfeld eingeschlossen · Verfahren: Kernfusion, Magnetismus/Induktion · Materialien: Kupfer, Wasserstoff
- Hubschrauber in Serie – Hubschrauber mit Heckrotor für Rettung und Transport · Verfahren: Fliegen/Aerodynamik, Verbrennungsmotor · Materialien: Aluminium
- Integrierter Schaltkreis – viele Bauelemente auf einem Chip · Verfahren: Halbleiterelektronik, Nanotechnik · Materialien: Silizium (Halbleiter)
- Kernkraftwerk – Spaltungswärme erzeugt Dampf für Turbinen · Verfahren: Kernspaltung, Dampfkraft, Turbine · Materialien: Uran (Kernbrennstoff), Stahl, Wasser
- Kernspaltung entdecken – schwere Kerne zerfallen nach Neutronenbeschuss in zwei Teile · Verfahren: Kernspaltung, Beobachten und Ausprobieren · Materialien: Uran (Kernbrennstoff)
- Kernspinresonanz – Atomkerne im Magnetfeld verraten chemische Strukturen · Verfahren: Magnetismus/Induktion, Quantentechnik · Materialien: Elektronische Bauteile
- Kettenreaktion im Versuchsreaktor – gesteuerte Kettenreaktion mit Moderator und Steuerstäben · Verfahren: Kernspaltung, Strahlungsquelle und Abschirmung · Materialien: Uran (Kernbrennstoff), Holzkohle
- Künstlicher Erdsatellit – Satellit umkreist die Erde · Verfahren: Raumfahrt, Rückstoßantrieb · Materialien: Aluminium, Elektronische Bauteile
- Laser – gebündeltes, einfarbiges Licht · Verfahren: Optik, Quantentechnik · Materialien: Glas, Elektronische Bauteile
- Luftkissenfahrzeug – Fahrzeug schwebt auf einem Luftpolster · Verfahren: Fliegen/Aerodynamik, Schwimmen/Auftrieb · Materialien: Aluminium, Kautschuk/Gummi
- Maser – gebündelte Mikrowellen durch angeregte Moleküle · Verfahren: Funk/elektromagnetische Wellen, Quantentechnik · Materialien: Elektronische Bauteile
- Mehrstufenrakete – abgeworfene Stufen erreichen die Umlaufbahn · Verfahren: Rückstoßantrieb · Materialien: Stahl, Aluminium
- Mondlandung – Menschen landen auf dem Mond und kehren zurück · Verfahren: Raumfahrt · Materialien: Aluminium, Titan
- Mutationszüchtung – Bestrahlung erzeugt neue Sorten · Verfahren: Strahlungsquelle und Abschirmung, Zucht und Auslese · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Uran (Kernbrennstoff)
- Nachrichtensatellit – Satellit überträgt Fernsehen und Telefon über Ozeane · Verfahren: Funk/elektromagnetische Wellen, Raumfahrt · Materialien: Elektronische Bauteile, Silizium (Halbleiter)
- Radioaktive Markierung – Stoffwege werden mit strahlenden Isotopen verfolgt · Verfahren: Strahlungsquelle und Abschirmung, Messen · Materialien: Uran (Kernbrennstoff), Grundchemikalien
- Raumanzug – Druckanzug für den Außeneinsatz · Verfahren: Raumfahrt, Körperhülle/Schutz · Materialien: Kunststoff, Textil/Stoff
- Raumsonde – unbemannte Sonde erkundet andere Planeten · Verfahren: Raumfahrt, Funk/elektromagnetische Wellen · Materialien: Aluminium, Elektronische Bauteile
- Satellitennavigation (erste Form) – Standort aus Funksignalen von Satelliten · Verfahren: Raumfahrt, Navigation · Materialien: Elektronische Bauteile
- Strahltriebwerk – Gasturbine stößt heißes Gas aus · Verfahren: Turbine, Rückstoßantrieb · Materialien: Stahl, Titan, Erdöl und Treibstoffe
- Uranbergbau – Abbau von Uranerz mit Strahlenschutz · Verfahren: Graben/Abbauen im Gelände, Strahlungsquelle und Abschirmung · Materialien: Uran (Kernbrennstoff), Erz (Kupfer-, Zinn-, Eisenerz)
- Wettersatellit – Wolkenbilder aus der Umlaufbahn · Verfahren: Raumfahrt, Messen · Materialien: Elektronische Bauteile
- Überschallflug – Flug schneller als der Schall · Verfahren: Fliegen/Aerodynamik, Rückstoßantrieb · Materialien: Aluminium, Titan

**21 Informationszeitalter**

- Erdbeobachtungssatellit – Bilder der Erdoberfläche für Karten, Wald und Ernte · Verfahren: Raumfahrt, Optik · Materialien: Elektronische Bauteile, Silizium (Halbleiter)
- Fullerene – Kohlenstoffmoleküle in Fußballform · Verfahren: Chemische Umwandlung, Nanotechnik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Geostationärer Satellitenrundfunk – Fernsehen direkt vom Satelliten · Verfahren: Raumfahrt, Funk/elektromagnetische Wellen · Materialien: Elektronische Bauteile
- Großraumflugzeug – Flugzeug für Hunderte Fahrgäste · Verfahren: Fliegen/Aerodynamik, Turbine · Materialien: Aluminium, Erdöl und Treibstoffe
- Kohlenstoff-Nanoröhren – Röhren aus Kohlenstoffatomen, extrem fest · Verfahren: Nanotechnik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Magnetresonanztomograf – Bilder ohne Röntgenstrahlen · Verfahren: Magnetismus/Induktion, Diagnose/Bildgebung · Materialien: Supraleiter, Elektronische Bauteile
- Marslander – Sonde landet und misst auf dem Mars · Verfahren: Raumfahrt · Materialien: Aluminium, Elektronische Bauteile
- Ozonloch messen – Satellit und Bodenstationen messen Ozon · Verfahren: Messen, Raumfahrt · Materialien: Elektronische Bauteile
- Rasterkraftmikroskop – Federbalken tastet Oberflächen atomgenau ab · Verfahren: Nanotechnik, Messen · Materialien: Silizium (Halbleiter), Elektronische Bauteile
- Rastertunnelmikroskop – Abtastspitze bildet einzelne Atome ab · Verfahren: Quantentechnik, Nanotechnik · Materialien: Elektronische Bauteile
- Raumstation – dauerhaft bewohntes Labor im Orbit · Verfahren: Raumfahrt · Materialien: Aluminium, Silizium (Halbleiter)
- Satellitennavigationssystem – Laufzeiten von Satellitensignalen bestimmen den Ort auf Meter · Verfahren: Raumfahrt, Navigation · Materialien: Elektronische Bauteile
- Sonde zu den äußeren Planeten – Radionuklidbatterie liefert Strom fern der Sonne · Verfahren: Raumfahrt, Strahlungsquelle und Abschirmung · Materialien: Aluminium, Uran (Kernbrennstoff)
- Weltraumteleskop – Teleskop oberhalb der Atmosphäre · Verfahren: Optik, Raumfahrt · Materialien: Glas, Aluminium
- Wiederverwendbare Raumfähre – gleitet nach dem Flug zur Landebahn zurück · Verfahren: Raumfahrt, Fliegen/Aerodynamik · Materialien: Aluminium, Keramik (gebrannter Ton)
- Überschall-Verkehrsflugzeug – Linienflug mit doppelter Schallgeschwindigkeit · Verfahren: Fliegen/Aerodynamik, Turbine · Materialien: Aluminium, Titan

**22 Digitalzeitalter**

- Doppelstock-Großraumflugzeug – größtes Passagierflugzeug · Verfahren: Fliegen/Aerodynamik · Materialien: Aluminium, Faserverbund (Glas-, Kohlefaser)
- Flugzeug aus Kohlefaser – Rumpf und Flügel überwiegend aus Verbundwerkstoff · Verfahren: Fliegen/Aerodynamik, Turbine · Materialien: Faserverbund (Glas-, Kohlefaser), Titan
- Graphen – einlagiges Kohlenstoffgitter, sehr fest und leitfähig · Verfahren: Nanotechnik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Internationale Raumstation – dauerhaft bewohnte Station vieler Länder · Verfahren: Raumfahrt, Gemeinsames Bauen mit Plan · Materialien: Aluminium, Silizium (Halbleiter)
- Landung einer Raketenstufe – Raketenstufe landet senkrecht und wird wiederverwendet · Verfahren: Rückstoßantrieb, Robotik/Automatisierung · Materialien: Aluminium, Erdöl und Treibstoffe
- Marsrover – fahrbares Labor auf dem Mars · Verfahren: Raumfahrt, Robotik/Automatisierung · Materialien: Aluminium, Silizium (Halbleiter)
- Metamaterial – künstliche Strukturen lenken Licht ungewöhnlich · Verfahren: Nanotechnik, Optik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Multikopter-Drohne – vier oder mehr Rotoren, elektronisch stabilisiert · Verfahren: Fliegen/Aerodynamik, Robotik/Automatisierung · Materialien: Kunststoff, Lithium
- Photosynthese-Leuchten aus dem All messen – schwaches Fluoreszenzlicht der Pflanzen zeigt ihre Photosyntheseleistung · Verfahren: Raumfahrt, Optik · Materialien: Silizium (Halbleiter)
- Satellitenbilder für alle – Luft- und Satellitenbilder im Browser · Verfahren: Raumfahrt, Datennetz · Materialien: —
- Satellitentelefon-Konstellation – Dutzende Satelliten decken die ganze Erde ab · Verfahren: Raumfahrt, Funk/elektromagnetische Wellen · Materialien: Silizium (Halbleiter), Aluminium
- Waldbrandüberwachung per Satellit – Wärmesensoren melden Brände weltweit · Verfahren: Raumfahrt, Messen · Materialien: Silizium (Halbleiter)

**23 Biotechnologie-Ära**

- Asteroidenablenkung – Aufprall einer Sonde verändert die Bahn eines Asteroiden · Verfahren: Raumfahrt · Materialien: Aluminium
- Drohnen für Pflanzenschutz – Drohne behandelt nur befallene Stellen · Verfahren: Robotik/Automatisierung, Fliegen/Aerodynamik · Materialien: Lithium
- Elektroflugzeug für kurze Strecken – kleines Flugzeug mit Batterie · Verfahren: Fliegen/Aerodynamik, Elektromotor · Materialien: Lithium, Faserverbund (Glas-, Kohlefaser)
- Ernteprognose aus dem All – Satellitendaten sagen Erträge voraus · Verfahren: Raumfahrt, Lernende Systeme/KI · Materialien: Silizium (Halbleiter)
- Hubschrauber auf dem Mars – erster gesteuerter Flug auf einem anderen Planeten · Verfahren: Fliegen/Aerodynamik, Robotik/Automatisierung · Materialien: Faserverbund (Glas-, Kohlefaser), Lithium
- Infrarot-Weltraumteleskop – Teleskop sieht die ersten Galaxien · Verfahren: Optik, Raumfahrt · Materialien: Gold, Aluminium
- Kleiner modularer Reaktor – Reaktor in Serie aus der Fabrik · Verfahren: Kernspaltung · Materialien: Uran (Kernbrennstoff), Stahl
- Lieferdrohne – Pakete kommen per Drohne · Verfahren: Robotik/Automatisierung, Fliegen/Aerodynamik · Materialien: Lithium
- Mondbasis-Vorbereitung – Landefähren und Habitate für dauerhafte Mondaufenthalte · Verfahren: Raumfahrt, Gemeinsames Bauen mit Plan · Materialien: Aluminium
- Nanoporen-Sequenzierung – DNA wird beim Durchtritt durch eine Pore gelesen · Verfahren: Gentechnik im Labor, Nanotechnik · Materialien: Erbgut (DNA/RNA), Silizium (Halbleiter)
- Pflanzen als Sensoren – Nanopartikel in Blättern melden Stoffe in der Umgebung · Verfahren: Nanotechnik, Messen · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Nanomaterial (Graphen, Nanoröhren)
- Pflanzenanbau im All – Salat wächst auf der Raumstation unter LED-Licht · Verfahren: Säen, Pflegen, Ernten, Raumfahrt · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Silizium (Halbleiter)
- Quantenkommunikation per Satellit – abhörsichere Schlüssel über verschränkte Photonen · Verfahren: Quantentechnik, Raumfahrt · Materialien: Silizium (Halbleiter)
- Quantenrechner mit Dutzenden Qubits – Rechenaufgabe jenseits klassischer Rechner (Laborbeispiel) · Verfahren: Quantentechnik, Kältetechnik · Materialien: Supraleiter, Helium/Edelgase
- Quantensensor – sehr genaue Messung von Magnetfeldern und Zeit · Verfahren: Quantentechnik, Messen · Materialien: Elektronische Bauteile
- Satellitengestützte Waldinventur – Biomasse ganzer Wälder wird aus dem All vermessen · Verfahren: Raumfahrt, Messen · Materialien: Silizium (Halbleiter)
- Satelliteninternet-Konstellation – Tausende Satelliten in niedriger Bahn liefern Internet · Verfahren: Raumfahrt, Datennetz · Materialien: Silizium (Halbleiter), Aluminium
- Waldbrandbekämpfung mit Löschflugzeugen und Drohnen – Luftfahrzeuge und Drohnen bekämpfen Brände gemeinsam · Verfahren: Robotik/Automatisierung, Fliegen/Aerodynamik · Materialien: Wasser, Lithium
- Wiederverwendbare Rakete im Regelbetrieb – erste Stufen fliegen Dutzende Male · Verfahren: Rückstoßantrieb, Robotik/Automatisierung · Materialien: Stahl, Erdöl und Treibstoffe
- Zellulose-Nanofasern – sehr feste Fasern aus Holz · Verfahren: Nanotechnik, Papier herstellen · Materialien: Pflanzenfaser, Nanomaterial (Graphen, Nanoröhren)
- Zündung in der Laserfusion – Fusion gibt erstmals mehr Energie ab, als das Brennstoffkügelchen erhielt · Verfahren: Kernfusion, Optik · Materialien: Wasserstoff, Elektronische Bauteile

**24 Zukunft / Singularität**

- Antimaterie als Energiespeicher – höchste Energiedichte überhaupt · Verfahren: Kernfusion · Materialien: —
- Asteroidenbergbau – Metalle und Wasser aus Asteroiden · Verfahren: Raumfahrt, Robotik/Automatisierung · Materialien: Erz (Kupfer-, Zinn-, Eisenerz), Nickel/Chrom (Legierungsmetalle)
- Bemannte Marsmission – Menschen landen auf dem Mars und kehren zurück · Verfahren: Raumfahrt, Rückstoßantrieb · Materialien: Stahl, Aluminium
- Betavoltaik-Batterie – winzige Strahlungsquelle liefert jahrzehntelang Strom · Verfahren: Strahlungsquelle und Abschirmung, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Uran (Kernbrennstoff)
- Dauerhafte Mondbasis – ständig bewohnte Station am Mondpol · Verfahren: Raumfahrt, Gemeinsames Bauen mit Plan · Materialien: Aluminium, Stein
- Elektrisches Lufttaxi – senkrecht startende Elektrofluggeräte in Städten · Verfahren: Fliegen/Aerodynamik, Elektromotor · Materialien: Lithium, Faserverbund (Glas-, Kohlefaser)
- Fehlertoleranter Quantencomputer – viele verbundene Qubits rechnen ohne störende Fehler · Verfahren: Quantentechnik, Kältetechnik · Materialien: Supraleiter
- Fusion für Wasserstoff – Fusionsstrom erzeugt Wasserstoff in Mengen · Verfahren: Kernfusion, Elektrolyse · Materialien: Wasserstoff
- Fusionskraftwerk – Fusionsplasma liefert dauerhaft Strom ins Netz · Verfahren: Kernfusion, Generator · Materialien: Wasserstoff, Supraleiter
- Gemeinsames Menschheitsarchiv im All – Wissen wird an mehreren Orten im Sonnensystem gesichert · Verfahren: Raumfahrt, Bücher und Wissenssammlungen · Materialien: Glas
- Generationenschiff – Raumschiff, in dem viele Generationen leben · Verfahren: Raumfahrt, Siedlung, Vorräte, Arbeitsteilung · Materialien: Stahl, Pflanze (wild; Kulturpflanze ab 1.11)
- Geschlossene Lebenserhaltung mit Pflanzen – Pflanzen liefern Sauerstoff, Nahrung und reinigen Wasser in der Station · Verfahren: Säen, Pflegen, Ernten, Kompostieren/Zersetzen, Raumfahrt · Materialien: Pflanze (wild; Kulturpflanze ab 1.11), Wasser, Luft/Sauerstoff
- Interplanetares Internet – Datenverbindung zwischen Erde, Mond und Mars · Verfahren: Datennetz, Raumfahrt · Materialien: Silizium (Halbleiter)
- Kernfusionsantrieb – Fusionsplasma treibt Raumschiffe zwischen Planeten · Verfahren: Kernfusion, Rückstoßantrieb · Materialien: Wasserstoff
- Kompakter Fusionsreaktor – Hochtemperatur-Supraleiter machen Fusionsanlagen klein · Verfahren: Kernfusion · Materialien: Supraleiter, Wasserstoff
- Lichtsegel-Sonde zu anderen Sternen – winzige Sonden werden von Lasern beschleunigt · Verfahren: Raumfahrt, Optik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Marsstation – dauerhaft bewohntes Habitat auf dem Mars · Verfahren: Raumfahrt, Gemeinsames Bauen mit Plan · Materialien: Aluminium, Kunststoff
- Meerwasserentsalzung mit Membranen der Natur – Membranen nach biologischem Vorbild · Verfahren: Nanotechnik · Materialien: Wasser, Nanomaterial (Graphen, Nanoröhren)
- Molekulare Fertigung – Maschinen setzen Stoffe Atom für Atom zusammen · Verfahren: Nanotechnik, Robotik/Automatisierung · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Nanoroboter in der Medizin – winzige Maschinen reparieren Gewebe von innen · Verfahren: Nanotechnik, Robotik/Automatisierung · Materialien: Nanomaterial (Graphen, Nanoröhren), Elektronische Bauteile
- Planetare Abwehr von Asteroiden – gemeinsame Überwachung und Ablenkung gefährlicher Asteroiden · Verfahren: Raumfahrt, Regeln, Führung, Recht · Materialien: —
- Programmierbare Materie – Stoff ändert Form und Eigenschaften auf Befehl · Verfahren: Nanotechnik, Robotik/Automatisierung · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Quanteninternet – verschränkte Verbindungen zwischen Quantenrechnern · Verfahren: Quantentechnik, Datennetz · Materialien: Glas, Silizium (Halbleiter)
- Raumhafen am Äquator – regelmäßige Starts für Passagiere und Fracht · Verfahren: Gemeinsames Bauen mit Plan, Rückstoßantrieb · Materialien: Stahl
- Raumtemperatur-Supraleiter – verlustfreie Leitung ohne Kühlung · Verfahren: Gleichstromkreis · Materialien: Supraleiter
- Raumwerft im Orbit – große Raumschiffe werden im All gebaut · Verfahren: Raumfahrt, Robotik/Automatisierung · Materialien: Aluminium, Stahl
- Robotererkundung eisiger Monde – Tauchroboter unter Eispanzern · Verfahren: Raumfahrt, Robotik/Automatisierung · Materialien: Uran (Kernbrennstoff), Lithium
- Rotierendes Raumhabitat – Drehung ersetzt die Schwerkraft · Verfahren: Raumfahrt, Rad und Achse · Materialien: Aluminium, Stahl
- Saatgut-Archiv auf dem Mond – Sicherheitskopie des Lebens fern der Erde · Verfahren: Lagern, Raumfahrt · Materialien: Samen
- Selbstreinigende Fassade – Oberfläche hält Schmutz fern · Verfahren: Nanotechnik · Materialien: Nanomaterial (Graphen, Nanoröhren), Glas
- Selbstreparierende Werkstoffe – Risse schließen sich selbst · Verfahren: Nanotechnik, Chemische Umwandlung · Materialien: Kunststoff, Nanomaterial (Graphen, Nanoröhren)
- Sonnenkollektor-Schwarm um die Sonne – unzählige Kollektoren fangen einen Teil der Sonnenleistung · Verfahren: Photovoltaik, Raumfahrt · Materialien: Silizium (Halbleiter)
- Sternwarte im Lagrange-Punkt – riesige Spiegel suchen Leben auf fremden Planeten · Verfahren: Optik, Raumfahrt · Materialien: Aluminium, Gold
- Teleskop auf der Mondrückseite – Radioteleskop ohne Störungen der Erde · Verfahren: Optik, Raumfahrt · Materialien: Aluminium
- Terraforming des Mars – Atmosphäre und Klima eines Planeten werden über Jahrhunderte verändert · Verfahren: Raumfahrt · Materialien: Brenngas (Erdgas, Wasserstoff)
- Verlustfreies Weltstromnetz – Sonnenstrom wird rund um die Erde verteilt · Verfahren: Gleichstromkreis, Gemeinsames Bauen mit Plan · Materialien: Supraleiter
- Wasser aus Luft gewinnen – Material sammelt Wasser auch aus trockener Luft · Verfahren: Kältetechnik, Nanotechnik · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Wasserstoff-Verkehrsflugzeug – Langstrecke ohne fossilen Treibstoff · Verfahren: Fliegen/Aerodynamik, Energiespeicher (Akku, Brennstoffzelle) · Materialien: Wasserstoff, Faserverbund (Glas-, Kohlefaser)
- Weltraumabfall räumen – Satelliten fangen alten Schrott ein · Verfahren: Robotik/Automatisierung, Raumfahrt · Materialien: Lithium
- Weltraumlift – Kabel vom Äquator in die Umlaufbahn trägt Kabinen · Verfahren: Raumfahrt, Winde/Flaschenzug · Materialien: Nanomaterial (Graphen, Nanoröhren)
- Weltraumrecht für Siedlungen – Regeln für Besitz und Zusammenleben im All · Verfahren: Regeln, Führung, Recht, Raumfahrt · Materialien: —
- Weltweites Feuerwarnnetz – Brände werden in Minuten erkannt und gemeldet · Verfahren: Datennetz, Raumfahrt · Materialien: Silizium (Halbleiter)

### nie – nicht vorgesehen (Projektregel) (19 neu)
Neue Grundlagen – Verfahren: Sprengen; Materialien: —.


**11 Frühmittelalter**

- Feuerlanze – Rohr mit brennender Füllung als Nahkampfwaffe · Verfahren: Sprengen, Konflikt und Verteidigung · Materialien: —
- Schwarzpulver – schnell abbrennende Mischung, zuerst für Feuerwerk und Brandwaffen · Verfahren: Sprengen · Materialien: —

**13 Spätmittelalter**

- Bombarde – großes Geschütz aus geschmiedeten Stäben mit Reifen · Verfahren: Sprengen, Warmschmieden · Materialien: —
- Handbüchse – kleine Pulverwaffe für eine Person · Verfahren: Sprengen · Materialien: —
- Pulvermühle – wassergetriebene Herstellung von Pulver · Verfahren: Sprengen, Wasserkraft · Materialien: —
- Steinbüchse – Rohr verschießt Steinkugeln · Verfahren: Sprengen, Gießen in eine Form · Materialien: —

**14 Renaissance**

- Arkebuse – tragbare Pulverwaffe mit Schaft · Verfahren: Sprengen · Materialien: —
- Luntenschloss – Hebel senkt glimmende Lunte auf die Zündpfanne · Verfahren: Sprengen, Hebel · Materialien: —
- Radschloss – Federgetriebenes Rad schlägt Funken · Verfahren: Sprengen, Elastische Energie speichern · Materialien: —

**15 Zeitalter der Entdeckungen**

- Muskete – schwere Pulverwaffe mit Gabelstütze · Verfahren: Sprengen · Materialien: —
- Sprengarbeit im Bergbau – Bohrlöcher werden geladen und gesprengt · Verfahren: Sprengen, Bohren · Materialien: —
- Steinschloss – Feuerstein schlägt Funken in die Zündpfanne · Verfahren: Sprengen, Elastische Energie speichern · Materialien: —

**16 Aufklärung**

- Sprengtechnik mit Bohrhammer – Bohrlöcher von Hand geschlagen · Verfahren: Sprengen, Schlagen · Materialien: —

**17 Industrielle Revolution**

- Hinterlader – Waffe wird von hinten geladen · Verfahren: Sprengen · Materialien: —
- Kriegsrakete – Rakete mit Brandsatz als Waffe · Verfahren: Sprengen, Rückstoßantrieb · Materialien: —
- Zündhütchen – kleine Zündkapsel für Feuerwaffen · Verfahren: Sprengen · Materialien: —

**18 Viktorianisches Zeitalter**

- Dynamit – handhabbarer Sprengstoff für Bergbau und Tunnel · Verfahren: Sprengen · Materialien: —
- Maschinengewehr – Waffe lädt sich durch den Rückstoß selbst · Verfahren: Sprengen, Gekoppelte Drehsysteme · Materialien: —
- Torpedo – selbstfahrender Unterwasserkörper · Verfahren: Sprengen, Schwimmen/Auftrieb · Materialien: —
