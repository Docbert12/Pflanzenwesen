"""Kontrolliertes Vokabular der Leitlinien-Excel „Steinzeit → Zukunft“.

Jede Erfindung in design/leitlinie/zeitalter_XX.txt nennt Materialien und Verfahren nur über die Codes
dieser Datei. Daraus leitet tools/build_leitlinie.py ab, welche Physik und Handlung nötig ist und ab
welchem Prompt eine Erfindung im normalen Spiel überhaupt möglich wäre.

Spielstand-Codes (Reihenfolge = frühester Zeitpunkt):
  A    im Spiel (v0.6.1)
  WA   Zusatz Weltarchitektur (Abbau, Graben, Verdichten, Bauen im Gelände) – Einordnung entscheidet der Nutzer
  P7 … P12  geplanter Prompt (Texte in design/prompts/)
  L    Lücke – in keinem vorliegenden Prompt vorgesehen

Grundlage der Zuordnung: Prompt-Texte in design/prompts/ (Stand 2026-11-25) und der Code von v0.6.1.
Temperaturen sind gerundete reale Richtwerte (Lehrbuchwerte), keine Spielparameter.
"""

STATUS_ORDER = ["A", "WA", "P7", "P8", "P9", "P10", "P11", "P12", "L"]

STATUS_TEXT = {
    "A": "im Spiel",
    "WA": "Zusatz Weltarchitektur",
    "P7": "Prompt 7",
    "P8": "Prompt 8",
    "P9": "Prompt 9",
    "P10": "Prompt 10",
    "P11": "Prompt 11",
    "P12": "Prompt 12",
    "L": "Lücke (in keinem Prompt)",
}

STATUS_BESCHREIBUNG = {
    "A": "Physik und Handlung sind in v0.6.1 vorhanden (Schlagen, Brechen, Binden mit Fasern, Kupfer kalt verformen, "
         "Tragen, Lagern, Einzelbau, Wissen weitergeben, strukturierte Mitteilungen); seit Alpha 1.3 Jahreslauf, "
         "seit Alpha 1.4 Graben, Verdichten, Aufschütten, Sand, Kies, Ton, Kalkstein, Erzgestein und Gesteinsschichten; "
         "seit Alpha 1.5 wilde Pflanzen und Pilze im Kreislauf (Wachstum, Vermehrung, Konkurrenz), Zersetzung der Streu "
         "und Wirkstoffe (Heilkraut heilt, Giftpflanze schadet, die Wesen lernen es).",
    "WA": "Abbau und Graben im Gelände, Verdichten, Bauen mit Erde/Sand/Stein, Gruben, "
          "Tunnel, Einsturz, Materialhaufen und Behälterinhalt.",
    "P7": "Lebensbaum, Fortpflanzung, Vererbung, Mutationen, Gründung weiterer Bäume.",
    "P8": "Ökosystem, Wildtiere, Zähmung, Zucht, Lastentiere, Landwirtschaft (Samen, Boden vorbereiten, "
          "säen, bewässern, ernten, füttern).",
    "P9": "Siedlungen, gemeinsames Bauen mit Abstützung, Vorratshaltung, Arbeitsteilung, Besitz, Handel.",
    "P10": "Gemeinschaften, Regeln, Führung, Religion und Rituale, Konflikte, Gefangenschaft, Abspaltungen.",
    "P11": "Zeichen, Schrift auf Holz/Stein/Ton, Bücher, Unterricht aus Aufzeichnungen, Wissenssammlungen.",
    "P12": "einfache Verbrennung und Oxidation, eine Strahlungsart mit Abschirmung, Hebel, Rad und Achse, "
           "gekoppelte Drehsysteme, Winde, Gleichstromkreise (optional Motor); Titan und Schwefel als Material.",
    "L": "Weder vorhanden noch in einem vorliegenden Prompt vorgesehen – braucht einen eigenen Zwischenschritt.",
}

# Kategorien wie in der Erfindungs-Excel des Nutzers (Erfindungen_Echt_nach_Kategorien.xlsx)
KATEGORIEN = {
    "W": "Wissenschaft", "B": "Bergbau", "L": "Agra", "A": "Architektur", "T": "Werkzeug", "M": "Mechanik",
    "K": "Militär", "V": "Transport", "G": "Gesellschaft", "D": "Medizin", "E": "Energie", "C": "Kommunikation",
}

# Zeitalter wie in der Erfindungs-Excel des Nutzers (24 Stufen); Zeitraum, Kennzeichen, Energie, Temperatur neu.
ZEITALTER = [
    # (Nr, Name, realer Zeitraum ca., Kennzeichen, Energiequellen, höchste nutzbare Temperatur)
    (1, "Tierwelt", "vor der Werkzeugkultur (vor ca. 3,3 Mio. Jahren)",
     "Fundstücke werden unverändert benutzt; Lernen durch Zusehen; Signale", "Muskelkraft, Sonnenlicht", "Umgebung"),
    (2, "Frühe Steinzeit", "ca. 3,3–1,7 Mio. Jahre (Lomekwi, Oldowan)",
     "erste geschlagene Steinwerkzeuge, Zerlegen, Tragen über Strecken", "Muskelkraft", "Umgebung"),
    (3, "Altsteinzeit", "ca. 1,7 Mio.–12.000 v. Chr. (Acheuléen bis Jungpaläolithikum)",
     "Faustkeil, Feuer, geschäftete Werkzeuge, Kleidung, Kunst", "Muskelkraft, Feuer", "Lagerfeuer ca. 600–800 °C"),
    (4, "Mittelsteinzeit", "ca. 12.000–5500 v. Chr. (Mesolithikum)",
     "Mikrolithen, Pfeil und Bogen, Einbaum, Fischfang, Vorräte", "Muskelkraft, Feuer", "Lagerfeuer"),
    (5, "Jungsteinzeit / Steinzeit", "ca. 10.000–3000 v. Chr. (Neolithikum)",
     "Ackerbau, Viehhaltung, Keramik, geschliffene Steinbeile, Weben, feste Häuser", "Muskelkraft, Tiere, Feuer",
     "Töpferofen ca. 800–1.000 °C"),
    (6, "Kupferzeit", "ca. 5000–3300 v. Chr. (Chalkolithikum)",
     "gediegenes Kupfer hämmern, Kupfer schmelzen und gießen, erste Verhüttung", "Holzkohle, Blasrohr",
     "ca. 1.100–1.200 °C"),
    (7, "Bronzezeit", "ca. 3300–1200 v. Chr.",
     "Legieren (Kupfer + Zinn), Rad, Schrift, Städte, Segel", "Holzkohle, Blasebalg, Tiere, Wind (Segel)",
     "ca. 1.200 °C"),
    (8, "Eisenzeit", "ca. 1200–500 v. Chr.",
     "Rennofen, Schmiedeeisen, Stahl durch Aufkohlen, Alphabetschrift", "Holzkohle, Blasebalg, Tiere",
     "ca. 1.200–1.300 °C"),
    (9, "Klassische Antike", "ca. 800 v. Chr.–300 n. Chr.",
     "Ingenieurbau, Wasserräder, Zahnräder, Beton, Glasblasen, Geometrie", "Muskel, Tiere, Wasser, Wind",
     "ca. 1.300 °C"),
    (10, "Spätantike", "ca. 300–600 n. Chr.",
     "Wassermühlen in Serie, Kodex, Schiffsmühlen, Steigbügel", "Muskel, Tiere, Wasser", "ca. 1.300 °C"),
    (11, "Frühmittelalter", "ca. 600–1000 n. Chr.",
     "schwerer Pflug, Kummet, Dreifelderwirtschaft, Papier aus China", "Tiere, Wasser", "ca. 1.300 °C"),
    (12, "Hochmittelalter", "ca. 1000–1250",
     "Windmühle, Kompass, Brille, Gotik, Spinnrad", "Wasser, Wind, Tiere", "ca. 1.400 °C"),
    (13, "Spätmittelalter", "ca. 1250–1450",
     "Hochofen (Gusseisen), mechanische Uhr, Schießpulverwaffen", "Wasser, Wind, Holzkohle", "ca. 1.500 °C"),
    (14, "Renaissance", "ca. 1400–1520",
     "Buchdruck, Perspektive, Ingenieurzeichnungen, Taschenuhr", "Wasser, Wind, Holzkohle", "ca. 1.500 °C"),
    (15, "Zeitalter der Entdeckungen", "ca. 1490–1650",
     "Hochseeschiffe, Navigation, Fernrohr, Mikroskop", "Wind, Wasser, Holzkohle", "ca. 1.500 °C"),
    (16, "Aufklärung", "ca. 1650–1780",
     "Pendeluhr, Barometer, Vakuumpumpe, Dampfpumpe, Koksverhüttung", "Wasser, Wind, Kohle, erste Dampfkraft",
     "ca. 1.500 °C"),
    (17, "Industrielle Revolution", "ca. 1760–1840",
     "Dampfmaschine, Textilmaschinen, Eisenbahn, Batterie, Puddeln", "Kohle, Dampf, Wasser", "ca. 1.550 °C"),
    (18, "Viktorianisches Zeitalter", "ca. 1837–1901",
     "Stahl in Masse, Telegraf, Telefon, Elektrizität, Verbrennungsmotor", "Kohle, Dampf, Elektrizität, Öl",
     "ca. 1.650 °C"),
    (19, "Moderne / Erster Weltkrieg", "ca. 1900–1938",
     "Flugzeug, Rundfunk, Fließband, Kunststoffe, Haber-Bosch", "Öl, Elektrizität, Kohle", "ca. 1.800 °C"),
    (20, "Atomzeitalter", "ca. 1938–1970",
     "Kernenergie, Transistor, Computer, Raumfahrt, Antibiotika", "Öl, Elektrizität, Kernspaltung",
     "über 3.000 °C (Lichtbogen)"),
    (21, "Informationszeitalter", "ca. 1970–1995",
     "Mikroprozessor, PC, Internet, Glasfaser, Mobilfunk", "Elektrizität (Kohle, Öl, Gas, Kern)",
     "wie zuvor (Lichtbogen, Plasmabrenner)"),
    (22, "Digitalzeitalter", "ca. 1995–2015",
     "Smartphone, Web, Cloud, Solar und Wind in Masse, Genomsequenzierung", "Elektrizität, erneuerbare Energie",
     "wie zuvor"),
    (23, "Biotechnologie-Ära", "ca. 2010–2040 (Gegenwart und nahe Zukunft)",
     "Genschere, mRNA, synthetische Biologie, lernende Systeme, Batteriespeicher", "erneuerbare Energie, Speicher",
     "wie zuvor"),
    (24, "Zukunft / Singularität", "nach ca. 2040 (spekulativ)",
     "Fusion, Raumindustrie, Nanofertigung, allgemeine KI – Annahmen, keine Tatsachen", "Fusion, Sonne im All",
     "Fusionsplasma, über 100 Mio. °C (spekulativ)"),
]

# Verfahren: Code -> (Name, Physik/Ablauf, Energie/Temperatur, Status, Lücke bzw. Hinweis, im Testbereich heute)
VERFAHREN = {
    # --- vorhanden (v0.6.1) ---
    "fund": ("Fundstück unverändert nutzen", "Greifen, Halten, Einsetzen eines vorhandenen Gegenstands",
             "Muskelkraft", "A", "", False),
    "sammeln": ("Aufsammeln und Tragen", "Aufnehmen, Tragen mit einer oder zwei Händen, Ablegen",
                "Muskelkraft", "A", "", False),
    "lagern": ("Lagern", "Ablegen an einem realen Lagerplatz (Kapazität, Platzraster)", "Muskelkraft", "A", "", False),
    "teilen": ("Übergeben/Teilen", "Nahrung an andere geben, bitten, ablehnen", "Muskelkraft", "A", "", False),
    "beobachten": ("Beobachten und Ausprobieren", "Wahrnehmen, Vermuten, Versuch, Ergebnis vergleichen",
                   "—", "A", "", False),
    "lehren": ("Vorführen, Zusehen, Üben", "Verfahrenswissen mit Stufen gehört < zugesehen < versucht < erfolgreich",
               "—", "A", "", False),
    "signal": ("Mitteilung/Signal", "strukturierte Mitteilungen (Hinweis, Bitte, Angebot, Erlebnis)", "—", "A", "", False),
    "schlagen": ("Schlagen", "Kontakt mit Impuls, Schaden am Ziel, genau ein Treffer je Schlag",
                 "Muskelkraft", "A", "", False),
    "zerbrechen": ("Zerschlagen/Bruch", "Bruchmodell: Teilstücke mit erhaltener Masse und Wärme", "Muskelkraft",
                   "A", "", False),
    "binden": ("Binden mit Fasern", "Verbindung durch Umwickeln, Belastungsgrenze, Bruch bei Überlast",
               "Muskelkraft", "A", "", False),
    "kalt_verformen": ("Kalt verformen (Hämmern)", "plastische Verformung von Kupfer, Dehnung bis zum Bruch",
                       "Muskelkraft, Raumtemperatur", "A", "", False),
    "stapeln": ("Einzelbau (Teile setzen)", "Teile auf Bauplätze setzen, Funktion aus Geometrie gemessen",
                "Muskelkraft", "A", "", False),
    "schmelzen": ("Schmelzen", "Wärmezufuhr bis über den Schmelzpunkt, Phasenwechsel mit Energiebilanz",
                  "Schmelzpunkt des Materials", "A",
                  "seit Alpha 1.13: Kupfer im eigenen Tontiegel im Töpferofen mit Luftzufuhr (Leistungsbilanz der Kammer); Testofen bleibt nur im Testbereich",
                  True),
    "giessen": ("Gießen in eine Form", "flüssiges Material in Hohlform, Erstarren, Abkühlen",
                "über dem Schmelzpunkt", "A", "seit Alpha 1.13: Tüllentiegel mit Holzstiel, eigene gebrannte Gussform; Guss im normalen Spiel",
                True),
    # --- Zusatz Weltarchitektur ---
    "graben": ("Graben/Abbauen im Gelände", "Material aus dem Terrain lösen, Menge entsteht genau einmal",
               "Muskelkraft", "A", "", False),
    "verdichten": ("Verdichten", "loses Material zu fester Struktur verdichten", "Muskelkraft", "A", "", False),
    "aufschuetten": ("Aufschütten/Wall bauen", "Rasterzellen mit Erde/Sand/Stein füllen, Stabilität prüfen",
                     "Muskelkraft", "A", "", False),
    "stollen": ("Grube/Tunnel mit Abstützung", "Hohlraum im Terrain, Einsturz und Wasserfolgen",
                "Muskelkraft", "WA", "", False),
    "behaelter": ("Schüttgut im Behälter tragen", "Haufen und Behälterinhalt mit realer Masse und Volumen",
                  "Muskelkraft", "A", "", False),   # seit Alpha 1.8: Korb (FiberSystem) als Schüttgutbehälter
    # --- Prompt 7 ---
    "fortpflanzung": ("Fortpflanzung/Nachwuchs", "Lebensbaum, Wurzelbeet, Vererbung, Mutation", "Ressourcen des Baums",
                      "P7", "", False),
    # --- Prompt 8 ---
    "landbau": ("Säen, Pflegen, Ernten", "reale Samen säen, Wachstum, Ernte vorhandener Pflanzenteile",
                "Muskelkraft, Sonnenlicht", "A", "seit Alpha 1.11: Saat sammeln (Samenbank, Körner), Boden vorbereiten, säen, ernten – Wissen individuell (gesehen → Keimung → gesät → geerntet)", False),
    "bewaessern": ("Bewässern", "Wasser mit unterstütztem Transportmittel zu Pflanzen bringen", "Muskelkraft",
                   "A", "seit Alpha 1.11: Wasser im genähten Hautbeutel oder abgedichteten Korb schöpfen und gießen (Wasserkreislauf gebucht)", False),
    "tierhaltung": ("Tiere zähmen, füttern, Lasten tragen lassen", "Gewöhnung, Folgen, Tragegeschirr, Zusatzlast",
                    "Muskelkraft der Tiere", "A", "seit Alpha 1.11: Gewöhnung, Vertrauen je Tier und Wesen, Folgen auf Signal, Tragegeschirr, Last mit Masse und Energie", False),
    "zucht": ("Zucht und Auslese", "Fortpflanzung von Pflanzen/Tieren mit Vererbung über Generationen", "—",
              "A", "seit Alpha 1.11: Zucht über Generationen (Gen Zahmheit, Auslese durch Zusammenführen); Pflanzen: Saat der eigenen Ernte", False),
    "zersetzen": ("Kompostieren/Zersetzen", "tote Biomasse wird zersetzt, Nährstoffe kehren zurück",
                  "Mikroorganismen (vereinfacht)", "A",
                  "seit Alpha 1.5: Streu zerfällt nach Temperatur und Feuchte, Stickstoff kehrt in den Boden zurück, "
                  "Pilze leben von Streu; gezieltes Kompostieren durch Wesen erst mit der Landwirtschaft (1.11)", False),
    # --- Prompt 9 ---
    "bauen_gemeinsam": ("Gemeinsames Bauen mit Plan", "Bauplanung, Aufgaben, Abstützung, sichtbare Bauteile",
                        "Muskelkraft", "A", "seit Alpha 1.12: gemeinsame Projekte (Vorschlag, freiwillige Aufgaben mit Reservierung und Ablauf), Baupläne mit Rollen und Verbindungen", False),
    "tragwerk": ("Tragende Konstruktion", "Lasten über Bauteile und Verbindungen ableiten, Abstützungsmodell",
                 "Muskelkraft", "A", "seit Alpha 1.12: Pfosten, Riegel, Balken mit Schnurverbindungen; Abstützung geprüft; Überlast reißt die schwächste Verbindung", False),
    "siedlung": ("Siedlung, Vorräte, Arbeitsteilung", "Orte, Vorratshaltung, Aufgabenkoordination", "—", "A", "seit Alpha 1.12: Lagerplätze, Gestelle, Unterstände, Zäune aus echten Teilen; Bereiche nur als Spielerüberblick; Übung als Schwerpunkt",
                 False),
    "handel": ("Tausch, Handel, Besitz", "Besitzansprüche, Tauschgeschäfte, Lastentiere im Handel", "—", "A", "seit Alpha 1.12: Tausch Gegenstand gegen Gegenstand mit subjektiver Bewertung und sicherer Übergabe; Besitzansprüche nur bekannt, wenn gehört",
               False),
    # --- Prompt 10 ---
    "regeln": ("Regeln, Führung, Recht", "gemeinsame Regeln, Führung und Macht, Sanktionen", "—", "A",
               "seit Alpha 1.14: Gemeinschaften mit Mitgliedschaft aus eigener Entscheidung, Regeln als soziale Erwartung (nur bekannt durch Vorschlag, Gespräch, Beobachtung; missverstehbar), Verstoß nur vor Kundigen erkannt, Ruf aus eigener Beobachtung, Führung als Anerkennung ohne Befehlsgewalt", False),
    "religion": ("Deutung, Ritual, Religion", "Deutung göttlicher Eingriffe, Rituale, Opfergaben", "—", "A",
                 "seit Alpha 1.14: jedes Wesen deutet außergewöhnliche Ereignisse selbst (eigene Handlung vorher, Baum, Ort, Zufall); Deutungen werden weitererzählt oder bezweifelt; Rituale aus Schritten mit realen Folgen, Opfergaben werden tatsächlich abgegeben und zählen nie als Gründungsopfer", False),
    "konflikt": ("Konflikt und Verteidigung", "Konflikte, Deeskalation, Gefangenschaft", "Muskelkraft", "A",
                 "seit Alpha 1.14: abgestufte Konfliktschritte (widersprechen … angreifen … aufgeben), jedes Mal neu bewertet, höchstens 12; Angriff mit Reichweite, Schlagenergie und Schaden; Gefangenschaft nur hinter realen Hindernissen (Gelände, Tor aus einem Stück, Riegel aus Schnur, der reißen kann); Zwang auf Basis realer Projektaufgaben, eigene Bedürfnisse gehen vor", False),
    # --- Prompt 11 ---
    "zeichen": ("Zeichen setzen/Einritzen", "Zeichen auf Holz, Stein oder Ton mit Werkzeug", "Muskelkraft", "P11", "",
                False),
    "schrift": ("Schreiben und Lesen", "gemeinsame Zeichensysteme, Dokumente, Lernen aus Aufzeichnungen", "—",
                "P11", "", False),
    "buch": ("Bücher und Wissenssammlungen", "mehrseitige Dokumente, Abschreiben, Sammlungen, Wissensverlust", "—",
             "P11", "", False),
    "zaehlen": ("Zählen und Rechnen", "Zahlzeichen und Rechenregeln als Zeichensystem", "—", "P11", "", False),
    # --- Prompt 12 ---
    "feuer_machen": ("Feuer entzünden", "Reibungs- oder Funkenwärme bis zur Zündtemperatur von Zunder",
                     "ca. 250–400 °C Zündtemperatur", "A", "seit Alpha 1.10: Feuerbohrer (Bogenbohrer: Reibleistung erwärmt Bohrmehl bis zur Glut) und Schlagfeuer (Feuerstein auf Pyrit)", False),
    "feuer_nutzen": ("Feuer unterhalten und nutzen", "Verbrennung verbraucht Brennstoff und Sauerstoff, gibt Wärme ab",
                     "Holzfeuer ca. 600–900 °C", "A", "seit Alpha 1.10: Verbrennung mit Brennwert, Abbrand, Asche und Gasen; Glut tragen (Fackel), nachlegen, Feuerstelle; Blitz zündet trockene Vegetation", False),
    "oxidieren": ("Oxidation", "Metall oder Stoff reagiert mit Sauerstoff (vereinfachtes Modell)", "je nach Stoff",
                  "P12", "", False),
    "hebel": ("Hebel", "Drehpunkt, Kraftübersetzung ohne Energiegewinn", "Muskelkraft", "A", "seit Alpha 1.12: Hebelgesetz mit Holzstab und Stein als Drehpunkt, Biegefestigkeit des Stabs; Schlitten mit Gleitreibung", False),
    "rad_achse": ("Rad und Achse", "drehende Lagerung, Rollreibung statt Gleitreibung", "Muskelkraft", "P12", "",
                  False),
    "winde": ("Winde/Flaschenzug", "Hebevorrichtung mit Seil und Trommel, Kraftübersetzung", "Muskelkraft", "P12",
              "Seil fehlt noch (Lücke Schnur)", False),
    "getriebe": ("Gekoppelte Drehsysteme", "Zahnräder, Riemen, Übersetzung von Drehzahl und Drehmoment",
                 "Muskel-, Tier- oder Wasserkraft", "P12", "", False),
    "fahrzeug": ("Wagen bauen und ziehen", "Räder mit Lagerung und Rahmen, gezogen oder geschoben",
                 "Muskel- oder Tierkraft", "P12", "nur einfache Wagen; Fahrzeugsimulation nicht vorgesehen", False),
    "gleichstrom": ("Gleichstromkreis", "Leiter, Schalter, Widerstand, Quelle mit Vorrat, Heizer, Strom und Spannung",
                    "elektrische Energie", "P12", "", False),
    "elektromotor": ("Elektromotor", "elektrische in mechanische Energie (begrenzt)", "elektrische Energie", "P12",
                     "in Prompt 12 nur optional", False),
    "strahlung": ("Strahlungsquelle und Abschirmung", "eine Strahlungsart, Abstand, Abschirmdicke, Dosis im Spielmodell",
                  "—", "P12", "", False),
    # --- Lücken: Werkstoffbearbeitung ---
    "abschlagen": ("Gezielt abschlagen/retuschieren", "Formgebung durch gesteuerten Bruch (Klinge, Spitze, Kante)",
                   "Muskelkraft", "A", "gesteuerter Bruch und Kopfformen fehlen (Bruch ist heute zufällig)", False),
    "schneiden": ("Schneiden/Schaben", "Werkstoff an einer Kante trennen oder abtragen", "Muskelkraft", "A",
                  "Schneiden als Materialtrennung fehlt (nur Bruch und Verformung)", False),
    "bohren": ("Bohren", "drehende Abtragung mit Bohrer und Schleifmittel", "Muskelkraft", "A", "Abtragen fehlt", False),
    "schleifen": ("Schleifen/Polieren", "Abrieb an hartem Stein mit Wasser und Sand", "Muskelkraft", "A",
                  "Abrieb/Verschleiß fehlt", False),
    "schnur": ("Schnur/Seil drehen", "Fasern verdrillen, Zugfestigkeit steigt", "Muskelkraft", "A",
               "Seil/Schnur fehlt", False),
    "flechten": ("Flechten", "biegsame Stränge verkreuzen (Korb, Matte, Zaun)", "Muskelkraft", "A",
                 "Flechtwerk fehlt", False),
    "weben": ("Spinnen und Weben", "Faden spinnen und auf dem Webstuhl kreuzen", "Muskelkraft", "A",
              "seit Alpha 1.12: Spindel (Stab + Wirtel) macht gleichmäßiges Garn, Webrahmen aus vier Stäben, Textil mit Fläche, Masse, Festigkeit", False),
    "naehen": ("Nähen", "Teile mit Faden durch Löcher verbinden", "Muskelkraft", "A",
               "seit Alpha 1.9: Nadel (Knochensplitter mit Spitze und gebohrtem Öhr), Schnur, geschabte Häute → Körperhülle", False),
    "werfen": ("Werfen/Schießen", "Wurfbahn, Abwurfgeschwindigkeit, Treffer", "Muskelkraft", "A",
               "Werfen als Handlung fehlt", False),
    "federn": ("Elastische Energie speichern", "Biegung/Spannung speichert Energie (Bogen, Feder)", "Muskelkraft",
               "A", "seit Alpha 1.9: Bogen als Biegebalken (k = 48·E·I/L³), Energie ½·k·x², Pfeil über die Wurfbahn", False),
    "ton_formen": ("Ton/Lehm formen", "plastisches Formen von feuchtem Ton", "Muskelkraft", "A",
                   "seit Alpha 1.13: Wassergehalt bestimmt die Formbarkeit; Wulst-, Plattentechnik, Töpferscheibe; Trocknen mit Schwund und Rissgefahr", False),
    "ton_brennen": ("Ton brennen", "Brennen wandelt Ton dauerhaft in Keramik", "ca. 600–1.100 °C", "A",
                    "seit Alpha 1.13: Brenngrube und Töpferofen; Temperatur und Zeit bestimmen Festigkeit und Porosität; feucht platzt, zu heiß bläht", False),
    "holzkohle": ("Holzkohle herstellen", "Verkohlen von Holz unter Luftmangel", "ca. 400–700 °C unter Luftmangel",
                  "A", "seit Alpha 1.10: Holz unter Erdabdeckung verkohlt (Ausbeute 25 %), Holzkohle als Brennstoff", False),
    "luftzufuhr": ("Luftzufuhr (Blasrohr, Blasebalg)", "mehr Sauerstoff hebt die Feuertemperatur",
                   "Holzkohlefeuer über 1.100 °C", "A", "seit Alpha 1.13: Blasrohr (Tondüse) und Blasebalg (Haut, Düse, Schnur) heben Brennrate und Höchsttemperatur der Brennstelle", False),
    "verhuetten": ("Verhütten", "Erz mit Holzkohle reduzieren, Metall von Schlacke trennen",
                   "ca. 1.100–1.300 °C, reduzierend", "A",
                   "seit Alpha 1.15: Erz mit Mineralanteil zerkleinern, waschen, rösten; Reduktion mit Holzkohle im Tiegel oder offen in der Glut (Kupfer, Zinn, Blei), Schlacke mit Metallkörnern, Zuschlag; Eisen erst mit Alpha 1.19", False),
    "legieren": ("Legieren", "zwei Metallschmelzen mischen; neue Eigenschaften", "über dem höheren Schmelzpunkt",
                 "A", "seit Alpha 1.15: flüssige Metalle mischen sich im Tiegel, Eigenschaften aus den Anteilen berechnet (Bronze, Messing durch Zementation mit Galmei, Weichlot); Kupfer mit Gold oder Silber nicht modelliert", False),
    "schmieden": ("Warmschmieden", "glühendes Metall formen, Fehler ausschmieden", "Eisen ca. 900–1.200 °C", "L",
                  "warmes Umformen und Eisen fehlen", False),
    "haerten": ("Härten und Anlassen", "Abschrecken und Anlassen verändern das Gefüge",
                "Stahl ca. 800–900 °C, Anlassen 150–650 °C", "L", "Gefügeänderung fehlt", False),
    "loeten": ("Löten/Schweißen", "stoffschlüssig verbinden mit Lot oder Aufschmelzen",
               "Weichlot ca. 180–250 °C, Hartlot über 450 °C", "A",
               "seit Alpha 1.15 (D19): Weichlot (Zinn/Blei) am Feuer, Messing als Hartlot in heißer Brennstelle; die Verbindung löst sich über dem Schmelzbeginn des Lots; Schweißen fehlt", False),
    "drahtziehen": ("Draht ziehen", "Metall durch Ziehstein verjüngen", "Muskel- bis Maschinenkraft", "L",
                    "fehlt", False),
    "walzen": ("Walzen/Pressen", "Blech und Profile durch Walzen formen", "Maschinenkraft", "L", "fehlt", False),
    "drehen": ("Drehen (Drehbank, Töpferscheibe)", "Werkstück rotiert, Werkzeug trägt ab oder formt",
               "Muskel- bis Maschinenkraft", "A", "seit Alpha 1.13: Töpferscheibe (Scheibe auf Holzachse) – gleichmäßig dünne Gefäßwände; Drehbank fehlt", False),
    "glas": ("Glas schmelzen und formen", "Quarzsand mit Flussmittel schmelzen, blasen, ziehen",
             "ca. 1.000–1.500 °C", "A", "seit Alpha 1.13 (D19): Gemenge aus Sand, Pottasche, Kalk schmilzt im Ofen mit Luftzufuhr über der Liquidustemperatur; Perle, Kerngefäß, Formguss, Glasur; seit Alpha 1.15 Glasblasen mit dem Metallrohr", False),
    "kalk_brennen": ("Kalk brennen/Mörtel", "Kalkstein brennen, löschen, Mörtel bindet mit CO₂ ab", "ca. 900 °C", "A",
                     "seit Alpha 1.13: CaCO₃ → CaO + CO₂ als begrenzte Reaktion mit Reaktionswärme, Löschen, Kalkmörtel erhärtet; Calcium-Bilanz", False),
    "zement": ("Zement/Beton herstellen", "Klinker brennen, mahlen, mit Wasser und Zuschlag abbinden",
               "ca. 1.450 °C (Klinker)", "L", "fehlt", False),
    "ziegel": ("Ziegel formen und brennen", "Lehm in Formen, trocknen, brennen", "ca. 900–1.100 °C", "A",
               "seit Alpha 1.13: Lehmziegel geformt, getrocknet, gebrannt; Mauerstück mit Kalkmörtel, Ofenrost", False),
    # --- Lücken: Chemie, Nahrung, Haltbarkeit ---
    "chemie": ("Chemische Umwandlung", "Stoffe reagieren zu neuen Stoffen (außer einfacher Verbrennung/Oxidation)",
               "je nach Reaktion", "L", "Prompt 12 kennt nur wenige begrenzte Reaktionen", False),
    "gerben": ("Gerben", "Haut durch Gerbstoffe haltbar machen", "Umgebung", "A", "seit Alpha 1.11: Hirngerbung mit Innereien, Rauchgerbung; gegerbte Haut verrottet nicht",
               False),
    "gaeren": ("Gären/Fermentieren", "Hefen oder Bakterien wandeln Zucker um", "ca. 15–30 °C", "A",
               "seit Alpha 1.11 (D19): Gäransatz im dichten Gefäß – Hefen, Milchsäure- und Essigbakterien als Population (Temperatur, Hemmung, Stöchiometrie); Bier, Wein, Essig, Sauerkohl, Sauerteig", False),
    "trocknen": ("Trocknen/Konservieren", "Wasserentzug durch Sonne, Wind, Salz oder Rauch", "Sonne, Wind", "A",
                 "seit Alpha 1.11: Trocknen an Luft und Sonne, Räuchern im Rauch eines Feuers (Wasserverlust gebucht, Verderb sinkt)", False),
    "kochen": ("Garen/Kochen", "Wärme in Wasser oder Nahrung übertragen", "100 °C (Wasser, 1 bar)", "A",
               "seit Alpha 1.10: Garen und Rösten am Feuer (verdaulicher, hält länger, Wasser verdampft); Kochen mit heißen Steinen braucht ein wasserdichtes Gefäß (1.13)", False),
    "destillieren": ("Destillieren", "Verdampfen und Kondensieren trennt Stoffe nach Siedepunkt",
                     "z. B. Ethanol 78 °C", "L", "fehlt", False),
    "extrahieren": ("Lösen/Extrahieren", "Wirk-, Farb- oder Gerbstoffe mit Wasser oder Öl herauslösen",
                    "Umgebung bis 100 °C", "A", "seit Alpha 1.13 (D19): Einweichen und Auskochen im Tongefäß – Farbstoff, Gerbstoff, Wirkstoff, Pottasche", False),
    "elektrolyse": ("Elektrolyse", "Gleichstrom zersetzt Stoffe, scheidet Metall ab", "elektrische Energie", "L",
                    "fehlt (Prompt 12: nur Gleichstromkreis)", False),
    # --- Lücken: Energie und Maschinen ---
    "wasserkraft": ("Wasserkraft", "Strömung treibt ein Rad", "Lageenergie des Wassers", "L",
                    "Strömungskraft auf Bauteile fehlt", False),
    "windkraft": ("Windkraft", "Wind treibt Segel oder Flügel", "Wind", "L", "Wind ist nicht simuliert", False),
    "dampf": ("Dampfkraft", "Wasser verdampfen, Dampfdruck leistet Arbeit", "100 °C bei 1 bar, Überdruck mehr", "L",
              "Wärmekraftmaschinen fehlen", False),
    "verbrennungsmotor": ("Verbrennungsmotor", "Brennstoff verbrennt im Zylinder, Kolben leistet Arbeit",
                          "Verbrennung im Zylinder", "L", "fehlt", False),
    "turbine": ("Turbine", "Strömung (Dampf, Gas, Wasser) treibt Schaufelrad", "Strömungsenergie", "L", "fehlt",
                False),
    "generator": ("Generator", "Bewegung im Magnetfeld erzeugt Strom", "mechanische Energie", "L",
                  "fehlt (Prompt 12: nur Motor optional)", False),
    "magnetismus": ("Magnetismus/Induktion", "Magnetfeld, Induktion, Wechselwirkung mit Strom", "—", "L", "fehlt",
                    False),
    "wechselstrom": ("Wechselstrom und Transformator", "Spannung umsetzen, Energie über weite Strecken", "—", "L",
                     "fehlt (Prompt 12: keine Wechselstromsimulation)", False),
    "kaelte": ("Kältetechnik", "Verdampfen und Verdichten eines Kältemittels", "elektrische Energie", "L", "fehlt",
               False),
    "vakuum": ("Druck und Vakuum", "Pumpen, Luftdruck, Unterdruck", "Muskel- bis Maschinenkraft", "L", "fehlt", False),
    "hydraulik": ("Hydraulik/Pneumatik", "Druck in Flüssigkeit oder Gas überträgt Kraft", "—", "L", "fehlt", False),
    "uhrwerk": ("Schwingung und Zeitmessung", "Pendel, Unruh, Hemmung, gleichmäßiger Takt", "Gewicht oder Feder",
                "L", "fehlt", False),
    "speicher": ("Energiespeicher (Akku, Brennstoffzelle)", "chemische oder elektrische Energie speichern",
                 "elektrische Energie", "L", "fehlt (Prompt 12: Quelle mit festem Vorrat)", False),
    "photovoltaik": ("Photovoltaik", "Licht erzeugt in Halbleitern Strom", "Sonnenlicht", "L", "fehlt", False),
    "kernspaltung": ("Kernspaltung", "Kettenreaktion in Brennstoff, Wärme, Abschirmung", "Kernenergie", "L",
                     "fehlt (Prompt 12: nur eine Strahlungsquelle)", False),
    "kernfusion": ("Kernfusion", "leichte Kerne verschmelzen unter extremer Temperatur", "über 100 Mio. °C (Plasma)",
                   "L", "fehlt", False),
    # --- Lücken: Fortbewegung ---
    "auftrieb": ("Schwimmen/Auftrieb", "verdrängtes Wasser trägt das Gefährt", "—", "L",
                 "Auftrieb von Gegenständen fehlt", False),
    "segeln": ("Segeln", "Wind auf Segel, Kraft gegen Rumpf und Kiel", "Wind", "L", "Wind fehlt", False),
    "aerodynamik": ("Fliegen/Aerodynamik", "Auftrieb durch Umströmung, Widerstand, Steuerung", "Motor oder Wind", "L",
                    "fehlt", False),
    "rakete": ("Rückstoßantrieb", "ausgestoßene Masse erzeugt Schub (Impulserhaltung)", "chemische Energie", "L",
               "fehlt", False),
    "raumfahrt": ("Raumfahrt", "Umlaufbahn, Lebenserhaltung, Wiedereintritt", "Orbit ca. 7,8 km/s (niedrig)", "L",
                  "fehlt", False),
    "navigation": ("Navigation", "Orientierung an Sonne, Sternen, Magnetfeld, Signalen", "—", "L", "fehlt", False),
    # --- Lücken: Licht, Signale, Rechnen ---
    "optik": ("Optik", "Licht brechen und spiegeln (Linse, Spiegel, Prisma)", "—", "L", "Lichtoptik fehlt", False),
    "licht_feuer": ("Licht durch Flamme", "Brennende Fackel, Öl- oder Wachslampe", "Verbrennung", "A",
                    "seit Alpha 1.10: Feuerschein lässt Wesen nachts weiter sehen; Fackel als tragbares Feuer", False),
    "licht_elektrisch": ("Elektrisches Licht", "Glühfaden, Gasentladung oder Leuchtdiode", "elektrische Energie", "L",
                         "fehlt (Prompt 12: nur Heizer)", False),
    "klang": ("Klang erzeugen", "Schwingung von Saite, Fell oder Luftsäule", "Muskelkraft", "A",
              "Schall ist nicht simuliert", False),
    "farbe": ("Farbe und Pigment", "Pigmente mahlen, binden und auftragen", "Muskelkraft", "A",
              "Farbstoffe fehlen", False),
    "druck": ("Drucken/Vervielfältigen", "Zeichen mit Form und Farbe übertragen", "Muskel- bis Maschinenkraft", "L",
              "fehlt (Prompt 11: nur Abschreiben)", False),
    "papier": ("Papier herstellen", "Fasern aufschwemmen, schöpfen, pressen, trocknen", "Muskelkraft", "L",
               "Prompt 11: Papier nur, wenn der Herstellungsprozess umgesetzt wird", False),
    "messen": ("Messen", "Länge, Masse, Zeit, Temperatur mit Messgerät und Einheit", "—", "L",
               "Messen als Handlung fehlt", False),
    "funk": ("Funk/elektromagnetische Wellen", "Sender, Empfänger, Antenne", "elektrische Energie", "L", "fehlt",
             False),
    "halbleiter": ("Halbleiterelektronik", "dotiertes Silizium, Diode, Transistor, Chip", "elektrische Energie", "L",
                   "fehlt (Prompt 12: keine Halbleiter)", False),
    "digital": ("Digitales Rechnen", "Logikschaltungen, Speicher, Programme", "elektrische Energie", "L", "fehlt",
                False),
    "software": ("Programmieren/Software", "Programme schreiben, übersetzen und ausführen", "elektrische Energie", "L",
                 "fehlt", False),
    "netz": ("Datennetz", "Daten über Leitungen, Licht oder Funk übertragen", "elektrische Energie", "L", "fehlt",
             False),
    "ki": ("Lernende Systeme/KI", "Modelle lernen aus Daten", "elektrische Energie", "L", "fehlt", False),
    "robotik": ("Robotik/Automatisierung", "Sensoren, Steuerung, Aktoren", "elektrische Energie", "L", "fehlt", False),
    "nano": ("Nanotechnik", "Strukturen im Nanometerbereich herstellen", "—", "L", "fehlt", False),
    "quanten": ("Quantentechnik", "Überlagerung und Verschränkung nutzen", "Kühlung nahe 0 K", "L", "fehlt", False),
    # --- Lücken: Medizin und Biologie ---
    "heilen": ("Wunden versorgen", "Wunde reinigen, abdecken, schienen", "—", "A",
               "seit Alpha 1.14: natürliche Wundheilung im Gesundheitsmodell (nach Wartezeit, Faktoren gereinigt, abgedeckt, geschont, genäht; Hunger bremst, Fremdkörper blockiert; schwere Schäden heilen nicht von selbst, verlorene Teile wachsen nicht nach); Wesen waschen eigene und fremde Wunden aus; Schienen fehlt", False),
    "arznei": ("Wirkstoffe nutzen", "Pflanzen- oder Stoffwirkung auf den Körper", "—", "A",
               "seit Alpha 1.5: Heilkraut heilt, Giftpflanze und ein Teil der roten Pilze schaden; die Wesen lernen es "
               "aus eigener Erfahrung, durch Zusehen und im Gespräch; Zubereitungen (Aufguss, Salbe) fehlen", False),
    "hygiene": ("Hygiene", "Krankheitserreger vermeiden, reinigen", "—", "A",
                "seit Alpha 1.14: Wasser in der Nähe von Abfall (verdorbene Portionen, tierische Reste) reinigt Wunden nicht – Abfall- und Wasserplätze getrennt halten wirkt; Krankheitserreger erst mit 1.29", False),
    "chirurgie": ("Chirurgie", "Eingriff in den Körper mit Instrumenten", "—", "A",
                  "seit Alpha 1.14 (D19, einfache Eingriffe): Splitter entfernen (Schneide), Wunde nähen (Nadel und Faden), Zahnbohrung und Trepanation (Bohrspitze) mit Risiko und Zusatzschaden; Erfahrung senkt das Risiko", False),
    "diagnose": ("Diagnose/Bildgebung", "Körperzustand messen oder abbilden", "—", "L", "fehlt", False),
    "impfen": ("Impfen", "Immunsystem auf Erreger vorbereiten", "—", "L", "Immunsystem nicht simuliert", False),
    "gentechnik": ("Gentechnik im Labor", "Erbgut gezielt lesen und verändern", "—", "L",
                   "fehlt (Prompt 7: nur natürliche Vererbung)", False),
    "zellkultur": ("Zell- und Mikrobenkultur", "Zellen oder Mikroben gezielt vermehren", "ca. 37 °C (menschliche Zellen)",
                   "L", "fehlt", False),
    # --- Lücken: Gesellschaft und Kampf ---
    "kleidung": ("Körperhülle/Schutz", "Hülle schützt vor Kälte, Nässe, Verletzung", "—", "A",
                 "seit Alpha 1.9: genähte Körperhülle aus Häuten hebt die wirksame Körpertemperatur (gegen Kälte); "
                 "Nässe und Verletzungsschutz noch nicht", False),
    "sprengen": ("Sprengen", "schnelle Energiefreisetzung (nur als Name; keine Rezepte, Projektregel)", "—", "L",
                 "nicht vorgesehen; Projektregel: keine realen Explosivstoff-Rezepte", False),
}

# Materialien: Code -> (Name, Art, Spielmaterial in v0.6.1 oder "", Status, Gewinnung/Hinweis, Schmelzpunkt °C oder None)
MATERIALIEN = {
    "stein": ("Stein", "Naturstoff", "stone", "A", "lose Steine; Abbau im Gelände: Weltarchitektur", None),
    "feuerstein": ("Feuerstein (Silex)", "Naturstoff", "stone", "A",
                   "im Spiel nur als allgemeiner Stein (muscheliger Bruch nicht abgebildet)", None),
    "obsidian": ("Obsidian", "Naturstoff", "stone", "A", "im Spiel nur als allgemeiner Stein", None),
    "sandstein": ("Sandstein/Schleifstein", "Naturstoff", "stone", "A", "im Spiel nur als allgemeiner Stein", None),
    "holz": ("Holz", "Naturstoff", "wood", "A", "Äste, Stiele, Stämme", None),
    "rinde": ("Rinde/Bast", "Naturstoff", "plant_tissue", "A", "Näherung: Pflanzengewebe", None),
    "blatt": ("Blätter/Pflanzengewebe", "Naturstoff", "plant_tissue", "A", "", None),
    "faser": ("Pflanzenfaser", "Naturstoff", "plant_fiber", "A", "", None),
    "nahrung": ("Nahrung (Früchte, Pflanzenteile)", "Naturstoff", "plant_tissue", "A", "", None),
    "wasser": ("Wasser", "Naturstoff", "water", "A", "", 0.0),
    "erde": ("Erde/Boden", "Naturstoff", "soil", "A", "Abbau im Gelände: Weltarchitektur", None),
    "sonne": ("Sonnenlicht", "Energie", "", "A", "Pflanzenwesen gewinnen Energie über ihre Blätter", None),
    "kupfer": ("Kupfer", "Metall", "copper", "A",
               "nur vorhandene Stücke (Göttermenü/Testausrüstung); kein Vorkommen im Gelände", 1085.0),
    "sand": ("Sand/Kies", "Naturstoff", "sand", "A", "seit Alpha 1.4: Sand und Kies im Gelände (Ufer, Strand, Bänke), "
             "abbaubar, als Schüttgut tragbar, rutscht nach seinem Böschungswinkel", None),
    "samen": ("Samen", "Naturstoff", "plant_tissue", "A", "seit Alpha 1.11: Saatgut als Gegenstand (aus der Samenbank gesammelt oder Körner als "
              "Saat), gesät in die Samenbank einer Bodenzelle", None),
    "tier": ("Tier (wild und gezähmt)", "Lebewesen", "", "A", "seit Alpha 1.9: Wildtiere mit Körper, Stoffwechsel, "
             "Verhalten, Fortpflanzung, Jagd und Kadaver; seit Alpha 1.11 Zähmung, Zucht und Lasttiere", None),
    "pflanze": ("Pflanze (wild; Kulturpflanze ab 1.11)", "Lebewesen", "", "A",
                "seit Alpha 1.5: 10 Pflanzen- und Pilzarten wachsen nach Licht, Wasser, Wärme und Bodenstickstoff, "
                "vermehren sich und sterben; Anbau erst mit der Landwirtschaft (Alpha 1.11)", None),
    "luft": ("Luft/Sauerstoff", "Gas", "", "P12", "Prompt 12: Atmosphärenreservoir", None),
    "titan": ("Titan", "Metall", "", "P12", "Prompt 12: als Material; Verarbeitung weiter offen", 1668.0),
    "schwefel": ("Schwefel", "Mineral", "", "P12", "Prompt 12: als Material", 115.0),
    "stromquelle": ("Elektrische Quelle (Vorrat)", "Bauteil", "", "P12", "Prompt 12: Quelle mit endlichem Vorrat",
                    None),
    "keramik": ("Keramik (gebrannter Ton)", "Werkstoff", "earthenware", "A",
                "seit Alpha 1.13: Irdenware aus eigenem Brand (Gefäße für Wasser und Kochen, Tiegel, Gussformen, Ziegel); Schamotte bleibt Testausrüstung", None),
    "ton": ("Ton/Lehm", "Naturstoff", "clay", "A", "seit Alpha 1.4: Lehm und Ton als Bodenschicht und Linsen, abbaubar, "
            "verdichtbar, trägt kurze Decken; seit Alpha 1.13 formen, trocknen und brennen", None),
    "harz": ("Harz/Pech", "Naturstoff", "", "L", "fehlt als Material (Bäume nicht spielbar, Birkenpech braucht Feuer)",
             None),
    "wachs": ("Wachs", "Naturstoff", "beeswax", "A", "seit Alpha 1.11 (D19): Bienenwachs aus den Waben wilder Völker (Ernte), Kerze, Wachstafel", 62.0),
    "oel": ("Pflanzenöl/Fett", "Naturstoff", "fat", "A", "seit Alpha 1.11: Fett ausgelassen (Talg); Pflanzenöl aus Wildkohlsamen gepresst (D19)", None),
    "knochen": ("Knochen", "tierisch", "bone", "A", "seit Alpha 1.9: aus dem Zerlegen; spalten, schaben, bohren (Ahle, Nadel, Picke)", None),
    "geweih": ("Geweih/Horn", "tierisch", "antler", "A", "seit Alpha 1.9: als Werkstoff (Picke); Tiere mit Hörnern über die Art", None),
    "leder": ("Haut/Leder", "tierisch", "hide", "A", "seit Alpha 1.9: rohe und geschabte Haut (Nähen); Gerben erst Alpha 1.11", None),
    "wolle": ("Wolle/Fell", "tierisch", "", "L", "Tiere erst Prompt 8; Material fehlt", None),
    "sehne": ("Sehne/Darm", "tierisch", "sinew", "A", "seit Alpha 1.9: Sehnenschnur (fester als Pflanzenschnur), Bogensehne, Nähfaden", None),
    "muschel": ("Muschel/Schneckenhaus", "tierisch", "", "L", "fehlt", None),
    "salz": ("Salz", "Mineral", "salt", "A", "seit Alpha 1.11 (D19): aus verdunstetem Meerwasser (Pfanne, Gefäß), Einsalzen; Steinsalz/Sole erst mit Generator-Version 3", 801.0),
    "kalk": ("Kalk/Kalkstein", "Mineral", "limestone", "A", "seit Alpha 1.4: Kalkstein als Gesteinsschicht, mit "
             "hartem Werkzeug abbaubar; seit Alpha 1.13 Kalkbrennen zu Branntkalk, Löschkalk, Mörtel", None),
    "ocker": ("Ocker/Erdfarbe", "Mineral", "", "A", "seit Alpha 1.4: Fund beim Graben (Fundobjekt); Farbe herstellen "
              "erst Alpha 1.8", None),
    "holzkohle": ("Holzkohle", "Werkstoff", "charcoal", "A", "seit Alpha 1.10: aus verkohltem Holz (abgedeckte Grube)", None),
    "erz": ("Erz (Kupfer-, Zinn-, Eisenerz)", "Mineral", "ore_rock", "A", "seit Alpha 1.4: Erzgestein in Bändern, "
            "Funde Malachit, gediegenes Kupfer, Zinnerz; seit Alpha 1.15 eigene Stoffe (Malachit, Zinnstein, Bleiglanz, Galmei) mit Mineralanteil, Verhütten", None),
    "zinn": ("Zinn", "Metall", "tin", "A", "seit Alpha 1.15: aus Zinnstein verhüttet", 232.0),
    "bronze": ("Bronze", "Legierung", "bronze", "A", "seit Alpha 1.15: Kupfer + Zinn, Härte und Schmelzbereich nach Anteil", 950.0),
    "blei": ("Blei", "Metall", "lead", "A", "seit Alpha 1.15: aus geröstetem Bleiglanz", 327.0),
    "gold": ("Gold", "Metall", "gold", "A", "seit Alpha 1.15: gediegen als Fund im Bachbett", 1064.0),
    "silber": ("Silber", "Metall", "silver", "A", "seit Alpha 1.15: gediegen als Fund im Erzgestein", 962.0),
    "zink": ("Zink", "Metall", "", "L", "fehlt", 420.0),
    "messing": ("Messing", "Legierung", "brass", "A", "seit Alpha 1.15 (D19): Zementation von Kupfer mit Galmei", 930.0),
    "eisen": ("Eisen", "Metall", "", "L", "fehlt", 1538.0),
    "stahl": ("Stahl", "Legierung", "", "L", "fehlt", 1450.0),
    "quecksilber": ("Quecksilber", "Metall", "", "L", "fehlt", -39.0),
    "platin": ("Platin", "Metall", "", "L", "fehlt", 1768.0),
    "ziegel": ("Ziegel", "Werkstoff", "earthenware", "A", "seit Alpha 1.13: Lehmziegel und gebrannte Ziegel", None),
    "moertel": ("Mörtel/Beton", "Werkstoff", "lime_mortar", "A", "seit Alpha 1.13: Kalkmörtel (Löschkalk, Sand, Wasser), erhärtet mit CO₂ aus der Luft; Beton fehlt", None),
    "glas": ("Glas", "Werkstoff", "glass", "A", "seit Alpha 1.13 (D19): Kalk-Kali-Glas (Dichte 2,5 g/cm³, spröde, durchscheinend; Annahme)", None),
    "papier": ("Papier/Papyrus/Pergament", "Werkstoff", "", "L", "fehlt", None),
    "tinte": ("Tinte/Farbe", "Werkstoff", "", "L", "fehlt", None),
    "textil": ("Textil/Stoff", "Werkstoff", "plant_fiber", "A", "seit Alpha 1.12: gewebtes Textil aus Garn (Fläche, Masse, Reißkraft je Meter)", None),
    "seil": ("Schnur/Seil", "Werkstoff", "plant_fiber", "A", "seit Alpha 1.8: Schnur (FiberSystem) mit Reißkraft", None),
    "kohle": ("Steinkohle/Koks", "Brennstoff", "", "L", "fehlt", None),
    "erdoel": ("Erdöl und Treibstoffe", "Brennstoff", "", "L", "fehlt", None),
    "gas": ("Brenngas (Erdgas, Wasserstoff)", "Brennstoff", "", "L", "fehlt", None),
    "kautschuk": ("Kautschuk/Gummi", "Werkstoff", "", "L", "fehlt", None),
    "kunststoff": ("Kunststoff", "Werkstoff", "", "L", "fehlt", None),
    "aluminium": ("Aluminium", "Metall", "", "L", "fehlt", 660.0),
    "nickel": ("Nickel/Chrom (Legierungsmetalle)", "Metall", "", "L", "fehlt", 1455.0),
    "wolfram": ("Wolfram", "Metall", "", "L", "fehlt", 3422.0),
    "silizium": ("Silizium (Halbleiter)", "Werkstoff", "", "L", "fehlt", 1414.0),
    "selten": ("Seltene Erden/Spezialmetalle", "Metall", "", "L", "fehlt", None),
    "lithium": ("Lithium", "Metall", "", "L", "fehlt", 181.0),
    "uran": ("Uran (Kernbrennstoff)", "Metall", "", "L", "fehlt; Prompt 12 kennt nur eine definierte Strahlungsquelle",
             None),
    "saeure": ("Säuren und Laugen", "Chemikalie", "", "L", "fehlt", None),
    "duenger": ("Mineraldünger", "Chemikalie", "", "L", "fehlt", None),
    "chemikalie": ("Grundchemikalien", "Chemikalie", "", "L", "fehlt", None),
    "faserverbund": ("Faserverbund (Glas-, Kohlefaser)", "Werkstoff", "", "L", "fehlt", None),
    "nanomaterial": ("Nanomaterial (Graphen, Nanoröhren)", "Werkstoff", "", "L", "fehlt", None),
    "supraleiter": ("Supraleiter", "Werkstoff", "", "L", "fehlt", None),
    "elektronik": ("Elektronische Bauteile", "Bauteil", "", "L", "fehlt (Halbleiter)", None),
    "zellen": ("Lebende Zellen/Gewebe", "Biologie", "", "L", "fehlt", None),
    "mikroben": ("Mikroorganismen (Hefe, Bakterien)", "Biologie", "", "A", "seit Alpha 1.11 (D19): Hefen, Milchsäure-, Essigbakterien und fremde Mikroben als Population ohne Krankheit (Stufe B)", None),
    "erbgut": ("Erbgut (DNA/RNA)", "Biologie", "", "L", "fehlt (Prompt 7: Vererbung nur im Spielmodell)", None),
    "wasserstoff": ("Wasserstoff", "Gas", "", "L", "fehlt", -259.0),
    "helium": ("Helium/Edelgase", "Gas", "", "L", "fehlt", None),
    "jahreslauf": ("Jahreszeiten, Mond, Sterne und Gezeiten (Weltmodell)", "Weltmodell", "", "A",
                   "vorhanden seit Alpha 1.3: Kalender mit vier Jahreszeiten, Sonnenlauf mit Tageslänge, Mond mit "
                   "Phasen, Sternenhimmel mit Sternbildern, Gezeiten auf Karten mit Meer (Klimaprofil „jahreslauf“; "
                   "die Karte „Lichtung“ bleibt ohne Jahreszeiten)", None),
    "geologie": ("Gesteinsschichten, Fossilien, Erdbeben (Weltmodell)", "Weltmodell", "", "A",
                 "seit Alpha 1.4: Schichtfolge je Spalte (Boden, Ton, Kalkstein, Stein, Erzbänder, Schwarzstein, "
                 "Tiefstein, Grundgestein), reproduzierbar aus dem Startwert, Fossilien als Fundobjekte; Eiszeitspuren "
                 "und Erdbeben fehlen weiter", None),
}

# Lücken nach möglichem Zwischenschritt gruppiert (jeder Code mit Status "L" gehört genau einer Gruppe an).
# Die ersten beiden Gruppen sind die Vorschläge aus docs/plan_prompt_06b.md Abschnitt 8.
LUECKEN_GRUPPEN = [
    ("Feuer, Ton und eigener Ofen",
     ["ton_formen", "ton_brennen", "holzkohle", "luftzufuhr", "ziegel", "kalk_brennen", "schmelzen", "giessen"],
     ["keramik", "holzkohle", "ziegel"],
     "Vorgeschlagener Zwischenschritt: Zündung aus Prompt 12 vorziehen, Holzkohle, Luftzufuhr, Ton formen und "
     "brennen, eigener Schmelzofen – ersetzt den Testofen."),
    ("Erz und Legierungen",
     ["verhuetten", "legieren", "schmieden", "haerten", "loeten", "drahtziehen", "walzen"],
     ["zinn", "bronze", "blei", "gold", "silber", "zink", "messing", "eisen", "stahl", "quecksilber", "platin"],
     "Vorgeschlagener Zwischenschritt: Verhütten, Zinn und Bronze, später Eisen (Erz im Gelände gibt es seit Alpha 1.4)."),
    ("Werkzeugformen und spanende Bearbeitung", ["abschlagen", "schneiden", "bohren", "schleifen", "drehen"], [],
     "Gesteuerter Bruch, Schneiden, Bohren, Schleifen – nötig für Klingen, Hacken, Pickel und genaue Teile."),
    ("Fasern, Seil und Textil", ["schnur", "flechten", "weben", "naehen", "kleidung"], ["seil", "textil"],
     "Schnur drehen, flechten, weben, nähen – Seil fehlt auch für Winde und Flaschenzug (Prompt 12)."),
    ("Werfen und elastische Energie", ["werfen", "federn"], [],
     "Werfen als Handlung und elastische Energiespeicher (Bogen, Feder)."),
    ("Tierische Werkstoffe (nach Prompt 8)", ["gerben"], ["knochen", "geweih", "leder", "wolle", "sehne", "muschel"],
     "Prompt 8 bringt Tiere, aber keine Werkstoffe aus ihnen."),
    ("Pflanzenstoffe, Haltbarmachen und Gärung", ["trocknen", "gaeren", "extrahieren", "destillieren"],
     ["harz", "wachs", "oel", "salz", "mikroben"],
     "Harz, Öl, Wachs, Trocknen, Gären – für Pflanzenwesen naheliegend, weil viele Stoffe aus Pflanzen stammen."),
    ("Wasser- und Windkraft, Schwimmen", ["wasserkraft", "windkraft", "auftrieb", "segeln", "hydraulik", "vakuum"], [],
     "Strömungskräfte auf Bauteile, Wind, Auftrieb von Gegenständen, Druck."),
    ("Heilen, Hygiene und Medizin", ["heilen", "hygiene", "chirurgie", "diagnose", "impfen"], [],
     "Heilen durch Wesen selbst; Krankheitserreger sind nicht simuliert (Wirkstoffe von Pflanzen seit Alpha 1.5)."),
    ("Chemie und Baustoffe", ["chemie", "glas", "zement", "elektrolyse"],
     ["glas", "moertel", "saeure", "chemikalie", "duenger", "kautschuk", "kunststoff", "faserverbund"],
     "Reaktionen über die einfache Verbrennung/Oxidation aus Prompt 12 hinaus, Glas, Mörtel, Kunststoffe."),
    ("Wärmekraft, Motoren und Brennstoffe", ["dampf", "verbrennungsmotor", "turbine", "kaelte"],
     ["kohle", "erdoel", "gas", "wasserstoff", "helium"],
     "Wärme in Arbeit wandeln: Dampf, Motoren, Turbinen, Kältemaschinen."),
    ("Elektrotechnik über Prompt 12 hinaus",
     ["generator", "magnetismus", "wechselstrom", "speicher", "licht_elektrisch", "funk"],
     ["aluminium", "nickel", "wolfram", "lithium", "selten"],
     "Generator, Magnetismus, Wechselstrom, Akkus, elektrisches Licht, Funk."),
    ("Licht, Messen, Zeit und Zeichen",
     ["optik", "messen", "uhrwerk", "navigation", "klang", "farbe", "druck", "papier"], ["papier", "tinte"],
     "Optik, Messgeräte, Uhren, Navigation, Schall, Farben, Papier und Druck (Prompt 11 kennt nur Einritzen)."),
    ("Elektronik, Rechnen und Netze",
     ["halbleiter", "digital", "software", "netz", "ki", "robotik", "photovoltaik"], ["silizium", "elektronik"],
     "Halbleiter, Rechner, Programme, Netze, Robotik, Solarzellen."),
    ("Biotechnik", ["gentechnik", "zellkultur"], ["zellen", "erbgut"],
     "Gentechnik und Zellkultur – Prompt 7 kennt nur natürliche Vererbung."),
    ("Hochtechnologie und Raumfahrt",
     ["nano", "quanten", "kernspaltung", "kernfusion", "raumfahrt", "rakete", "aerodynamik"],
     ["uran", "supraleiter", "nanomaterial"],
     "Nano- und Quantentechnik, Kernenergie, Fliegen und Raumfahrt."),
    ("Sprengen (nicht vorgesehen)", ["sprengen"], [],
     "Projektregel: keine realen Explosivstoff-Rezepte; nur Name und Funktion."),
]


def gruppe_von(art: str, code: str) -> str:
    """Name der Lücken-Gruppe für einen Verfahrens- (art='v') oder Material-Code (art='m')."""
    for name, verf, mats, _hinweis in LUECKEN_GRUPPEN:
        if (art == "v" and code in verf) or (art == "m" and code in mats):
            return name
    return ""



# ---------------------------------------------------------------------------------------------------------------------
# Alpha-Plan (Stand 25.11.2026, Einzelheiten: docs/ROADMAP_ALPHA.md)
# Ab welcher Alpha-Version ein Verfahren oder Material im NORMALEN Spiel physikalisch verfügbar sein soll.
# Das ist eine Planung, keine Freischaltung: Auch danach müssen die Wesen eine Erfindung selbst entdecken.
# „offen“ = noch nicht eingeplant, „nie“ = nicht vorgesehen (Projektregel).
# Nach jeder gelieferten Version: Spielstand der tatsächlich spielbaren Codes in VERFAHREN/MATERIALIEN auf "A" setzen
# und diesen Plan prüfen (HANDOVER Schritt 4a).
# ---------------------------------------------------------------------------------------------------------------------
ALPHA_VERSIONEN = [
    # (ID, Kurztitel)
    ("0.6.1", "heute im Spiel (v0.6.1 bis zur zuletzt gelieferten Alpha-Version)"),
    ("1.1", "Fundament: modulare Architektur, Speicherformat 6, Kartenvorlagen"),
    ("1.2", "Große Welt I: Chunk-Streaming, große Karte, Biome"),
    ("1.3", "Zeit, Himmel und Klima: Kalender, Jahreszeiten, Mond, Sterne, Wetter"),
    ("1.4", "Gelände und Geologie: Abbau, Bau, Einsturz, Gesteinsschichten, Ton, Erz"),
    ("1.5", "Ökosystem I: Pflanzen und Pilze"),
    ("1.6", "Lebensbaum und Nachwuchs (Prompt 7, Teil 1)"),
    ("1.7", "Vererbung und Mutationen (Prompt 7, Teil 2)"),
    ("1.8", "Steinwerkzeuge, Schneiden, Fasern, Werfen; Erfindungs-Chronik"),
    ("1.9", "Ökosystem II: Tiere, Jagd, tierische Werkstoffe"),
    ("1.10", "Feuer: Verbrennung, Kochen, Licht, Wärme, Holzkohle"),
    ("1.11", "Zähmung, Zucht, Landwirtschaft, Haltbarmachen (Prompt 8, Teil 3)"),
    ("1.12", "Siedlungen und gemeinsames Bauen (Prompt 9), Hebel, Spinnen und Weben"),
    ("1.13", "Ton, Keramik, eigener Ofen: Kupfer selbst schmelzen"),
    ("1.14", "Gemeinschaften, Regeln, Religion, Konflikte (Prompt 10)"),
    ("1.15", "Erz, Verhüttung, Bronze, Metallwerkzeuge, Bergbau"),
    ("1.16", "Zeichen, Zählen, Maße, Schrift und Bücher (Prompt 11)"),
    ("1.17", "Große Welt II: Weltkarte mit Regionen, Reisen, Wasserwege"),
    ("1.18", "Mechanik II: Rad und Achse, Wagen, Winde, Getriebe (Prompt 12)"),
    ("1.19", "Eisen und Stahl: Rennofen, Schmieden, Härten"),
    ("1.20", "Strahlung und Elektrik (Prompt 12)"),
    ("1.21", "Gesamtaudit I (Zwischenaudit), Balance, Leistung, Windows-Export (Prompt 13)"),
    # D14 (19.12.2026): ohne neue Spielinhalte
    ("1.22", "NSES 1.0 – Nocterion-Standards (Prompt 14; keine neuen Spielinhalte)"),
    ("1.23", "Grafik und Animation (Inhalt legt der Nutzer fest)"),
    # D19 (20.12.2026): Zwischenschritte bis in die Zukunft, Einzelheiten in docs/planung_alpha_1_24_bis_1_33.md
    ("1.24", "Optik, Druck, Uhren und Navigation"),
    ("1.25", "Chemie und Baustoffe: Säuren und Laugen, Zement, Destillieren, Elektrolyse, Zink, Quecksilber"),
    ("1.26", "Wasser- und Windkraft, Hydraulik, Vakuum, Walzen"),
    ("1.27", "Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas"),
    ("1.28", "Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku"),
    ("1.29", "Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen"),
    ("1.30", "Elektronik, Rechnen und Netze"),
    ("1.31", "Biotechnik"),
    ("1.32", "Hochtechnologie und Raumfahrt"),
    ("1.33", "Schlussaudit, Balance, Leistung, Export"),
    ("offen", "noch nicht eingeplant"),
    ("nie", "nicht vorgesehen (Projektregel)"),
]
ALPHA_RANG = {vid: i for i, (vid, _t) in enumerate(ALPHA_VERSIONEN)}
# Letzte eingeplante Version (Excel: Spalten „kumuliert“ und Blatt „Alpha-Zeitalter“ bis hierhin)
PLAN_ENDE = "1.33"

ALPHA_PLAN_VERFAHREN = {
    # Zusatz Weltarchitektur
    # graben, verdichten, aufschuetten: seit Alpha 1.4 im Spiel (Spielstand A). Stollen (begehbare Tunnel) brauchen die
    # mehrstöckige Wegsuche der Leiter (Plan 1.4, E13); Schüttgut im Behälter: seit Alpha 1.8 mit Körben (Spielstand A).
    "stollen": "1.8", "behaelter": "1.8",
    # Prompt 7 / 8
    "fortpflanzung": "1.6",
    "landbau": "1.11", "bewaessern": "1.11", "tierhaltung": "1.11", "zucht": "1.11",
    # Prompt 9 / 10 / 11
    "bauen_gemeinsam": "1.12", "tragwerk": "1.12", "siedlung": "1.12", "handel": "1.12",
    "regeln": "1.14", "religion": "1.14", "konflikt": "1.14",
    "zeichen": "1.16", "schrift": "1.16", "buch": "1.16", "zaehlen": "1.16",
    # Prompt 12, teils vorgezogen
    "feuer_machen": "1.10", "feuer_nutzen": "1.10", "kochen": "1.10", "licht_feuer": "1.10", "oxidieren": "1.10",
    "hebel": "1.12",
    "rad_achse": "1.18", "winde": "1.18", "getriebe": "1.18", "fahrzeug": "1.18",
    "gleichstrom": "1.20", "elektromotor": "1.20", "strahlung": "1.20",
    # Zwischenschritte aus der Leitlinie
    "abschlagen": "1.8", "schneiden": "1.8", "bohren": "1.8", "schleifen": "1.8", "schnur": "1.8", "flechten": "1.8",
    "werfen": "1.8", "farbe": "1.8", "klang": "1.8",
    "federn": "1.9", "naehen": "1.9", "kleidung": "1.9",
    "holzkohle": "1.10",
    "trocknen": "1.11", "gerben": "1.11",
    "weben": "1.12",
    "ton_formen": "1.13", "ton_brennen": "1.13", "luftzufuhr": "1.13", "ziegel": "1.13", "kalk_brennen": "1.13",
    "schmelzen": "1.13", "giessen": "1.13", "drehen": "1.13",
    "heilen": "1.14", "hygiene": "1.14",
    "loeten": "1.15",
    "verhuetten": "1.15", "legieren": "1.15",
    "messen": "1.16",
    "auftrieb": "1.17",
    "schmieden": "1.19", "haerten": "1.19", "drahtziehen": "1.19",
    # D19 (20.12.2026): schnelle Gewinne in bestehenden Versionen und organisch vorgezogen (Steinzeit/Antike nicht
    # erst nach 1.24): Gären (Brot, Bier, Käse) zum Haltbarmachen 1.11, Auszüge (Färben, Öl, Gift) mit Kochgefäßen 1.13,
    # einfache Eingriffe (Splitter, Zahnbohrung) zur Fürsorge 1.14, Segel zu den Wasserwegen 1.17
    "glas": "1.13", "papier": "1.16", "gaeren": "1.11", "extrahieren": "1.13", "chirurgie": "1.14", "segeln": "1.17",
    # D19: neue Versionen 1.24–1.32 (docs/planung_alpha_1_24_bis_1_33.md)
    "optik": "1.24", "druck": "1.24", "uhrwerk": "1.24", "navigation": "1.24",
    "chemie": "1.25", "zement": "1.25", "destillieren": "1.25", "elektrolyse": "1.25",
    "wasserkraft": "1.26", "windkraft": "1.26", "hydraulik": "1.26", "vakuum": "1.26", "walzen": "1.26",
    "dampf": "1.27", "verbrennungsmotor": "1.27", "turbine": "1.27", "kaelte": "1.27",
    "magnetismus": "1.28", "generator": "1.28", "wechselstrom": "1.28", "speicher": "1.28", "licht_elektrisch": "1.28",
    "funk": "1.28",
    "diagnose": "1.29", "impfen": "1.29",
    "halbleiter": "1.30", "digital": "1.30", "software": "1.30", "netz": "1.30", "ki": "1.30", "robotik": "1.30",
    "photovoltaik": "1.30",
    "gentechnik": "1.31", "zellkultur": "1.31",
    "nano": "1.32", "quanten": "1.32", "kernspaltung": "1.32", "kernfusion": "1.32", "raumfahrt": "1.32",
    "rakete": "1.32", "aerodynamik": "1.32",
    "sprengen": "nie",
}
ALPHA_PLAN_MATERIALIEN = {
    # sand, erz, ton, kalk, ocker, geologie: seit Alpha 1.4 im Spiel (Spielstand A)
    # Alpha 1.5 (Änderungsprotokoll der Roadmap, 20.12.2026): Samen sind Masse in der Samenbank, aber noch kein
    # Gegenstand der Wesen → mit Sammeln und Säen (1.11). Harz: keine spielbaren Bäume, Birkenpech braucht Feuer → 1.10.
    "samen": "1.11", "harz": "1.10",
    "seil": "1.8",
    "tier": "1.9", "knochen": "1.9", "geweih": "1.9", "leder": "1.9", "sehne": "1.9", "wolle": "1.9",
    "muschel": "1.9",
    "holzkohle": "1.10", "luft": "1.10",
    "oel": "1.11",
    "textil": "1.12",
    "keramik": "1.13", "ziegel": "1.13", "moertel": "1.13",
    "zinn": "1.15", "bronze": "1.15", "gold": "1.15", "silber": "1.15", "blei": "1.15",
    "tinte": "1.16",
    "eisen": "1.19", "stahl": "1.19",
    "schwefel": "1.20", "titan": "1.20", "stromquelle": "1.20",
    # D19 (20.12.2026): schnelle Gewinne in bestehenden Versionen
    "glas": "1.13", "messing": "1.15", "papier": "1.16",
    "salz": "1.11", "wachs": "1.11", "mikroben": "1.11",
    # D19: neue Versionen 1.24–1.32 (docs/planung_alpha_1_24_bis_1_33.md)
    "saeure": "1.25", "chemikalie": "1.25", "duenger": "1.25", "quecksilber": "1.25", "zink": "1.25",
    "kohle": "1.27", "erdoel": "1.27", "gas": "1.27", "wasserstoff": "1.27", "helium": "1.27",
    "aluminium": "1.28", "nickel": "1.28", "wolfram": "1.28", "lithium": "1.28", "selten": "1.28", "kautschuk": "1.28",
    "silizium": "1.30", "elektronik": "1.30", "kunststoff": "1.30", "faserverbund": "1.30", "platin": "1.30",
    "zellen": "1.31", "erbgut": "1.31",
    "uran": "1.32", "supraleiter": "1.32", "nanomaterial": "1.32",
}


def alpha_von(art: str, code: str) -> str:
    """Geplante Alpha-Version, ab der ein Verfahrens- (art='v') oder Material-Code (art='m') verfügbar sein soll."""
    eintrag = (VERFAHREN if art == "v" else MATERIALIEN)[code]
    if eintrag[3] == "A":
        return "0.6.1"
    plan = ALPHA_PLAN_VERFAHREN if art == "v" else ALPHA_PLAN_MATERIALIEN
    return plan.get(code, "offen")


def alpha_text(vid: str) -> str:
    """Anzeigetext einer Alpha-Version für die Excel."""
    if vid == "0.6.1":
        return "heute (v0.6.1)"
    if vid in ("offen", "nie"):
        return dict(ALPHA_VERSIONEN)[vid]
    return "Alpha " + vid
