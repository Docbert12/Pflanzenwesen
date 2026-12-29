# Ökosystem I – Pflanzen und Pilze (Alpha 1.5), Nahrung reicht (Alpha 1.5.1)

Fachdokument zu `scripts/ecology/ecology_system.gd` (Modell), `scripts/ecology/plant.gd` (Pflanzendatensatz),
`scripts/modules/plants_module.gd` (Modul `ecology.plants`) und `data/config/ecology.json` (Arten und Spielwerte).
Plan und Aufgabenliste: `docs/plan_alpha_1_5.md`. Tests: `tests/test_ecology.gd` (`tools/run_ecology_tests.gd`).
**Alpha 1.5.1 – Nahrung reicht** (Abschnitte 4b, 12–14): essbare Wildpflanzen und Wildbestand, Fische je Gewässer
(`scripts/ecology/fish_system.gd`, Modul `ecology.fish`), Vorrat und Verderb (`scripts/settlement/food_store_system.gd`),
Kräfte sparen. Plan `docs/plan_alpha_1_5_1.md`, Tests `tests/test_food_supply.gd` (`tools/run_food_tests.gd`).

**Alle Zahlen in `ecology.json` sind Spielwerte** – Annahmen, an Größenordnungen aus Lehrbüchern angelehnt, aber aus
keiner bestimmten Quelle übernommen. Die Datei trägt deshalb `"unverified": true`. Wo ein Wert aus den Excel-Daten der
Pflanze abgeleitet ist, steht es dabei.

## 1. Profil je Karte (Plan E1)

| Profil | Karten | Verhalten |
|---|---|---|
| `statisch` | „Lichtung“, Prüfkarte; jeder Spielstand ohne Abschnitt `ecology.plants` | wie bis Alpha 1.4: endliche Nahrung, nichts wächst. Das Modul tut nichts; sein Abschnitt enthält nur `{"eco_profile": "statisch"}` |
| `kreislauf` | „Lichtung im Jahreslauf“, alle Landschaftskarten, „Insel“ | Pflanzen wachsen aus gebuchten Ressourcen, Frucht wächst nach, tote Biomasse zerfällt |

Das Profil steht in der Kartenvorlage (`"ecology_profile"`, Vorgabe `statisch`). Die „Lichtung“ bleibt so der
Gleichheitsnachweis: ihre drei Prüfsummen (`tools/state_hash.gd`) sind nach jedem Arbeitspaket unverändert.
Ein Spielstand aus Alpha 1.4 einer Kreislauf-Karte (z. B. Insel) hat keinen Abschnitt und lädt im Profil `statisch` –
er läuft so weiter, wie er gespeichert wurde.

## 2. Ressourcenmodell (Plan E2, Muss 1)

| Ressource | Herkunft | Buchung |
|---|---|---|
| **Licht** | `DayNightSystem.light` (Sonnenstand, Jahreszeit, Wolken) × nutzbare Strahlung `par_max_w_m2` (450 W/m² bei voller Sonne) | Energieeintrag; nur der von den Blättern aufgenommene Teil wirkt (Beer-Lambert: 1 − e^(−k·Blattfläche)) |
| **Kohlenstoff** | Luft | „gebunden“ (Luft → Pflanze), „veratmet“ (Pflanze → Luft), „zersetzt“ (Streu → Luft) – in kg Trockenmasse |
| **Wasser** | Bodenfeuchte des Wasserkreislaufs (`HydrologySystem`, Raster 4 m) | begrenzt das Wachstum (Welkepunkt … volle Versorgung). Die Verdunstung über bewachsenem Land ist im Wasserkreislauf schon gebucht und gilt als Transpiration – keine zweite Wasserbuchung |
| **Bodennährstoff „N“** | Raster 2 × 2 m, kg pflanzenverfügbarer Stickstoff (Stellvertreter aller Nährstoffe) | Aufnahme Boden → Pflanze, Mineralisierung Streu → Boden; Austausch mit der Umgebung: Eintrag aus der Luft, Auswaschung |
| **Tote Biomasse (Streu)** | Raster 2 × 2 m, kg Trockenmasse mit ihrem Stickstoff | Laubfall, Umsatz von Holz und Wurzel, abgefallene Frucht, tote Pflanzen |

**Bilanzen** (Konsistenzprüfung des Moduls, Toleranz 10⁻⁹ relativ):

- Trockenmasse: lebende Pflanzen + Früchte + Streu = Anfang + gebunden − veratmet − zersetzt − geerntet + von außen
- Stickstoff: Boden + Pflanzen + Früchte + Streu = Anfang + Eintrag − Auswaschung − geerntet + von außen

„Von außen“ ist eine Zunahme der Fruchtmenge, die nicht aus dem Wachstum stammt (Testoption „Nachfüllen“).
Startwerte des Bodens je Biom: `soil.n_start_by_biome`, `soil.litter_start_by_biome` (Randzellen anteilig ihrer Fläche).

## 3. Zeitmaß, verteilte Schritte, Fernsimulation (Muss 9, AP9)

Schritte im festen Raster der Simulationszeit: ein Pflanzenschritt je Spielstunde (`step_h`), ein Bodenschritt je
sechs Spielstunden (`decomp_step_h`). Der Schritt hängt nur an der Simulationszeit – nicht an der Bildrate, nicht am
Zeitraffer – und läuft nach Speichern und Laden so weiter.

**Verteilt:** jede Spielstunde ist in `slots_per_hour` (60) Abschnitte geteilt. Im Abschnitt k rechnen die Pflanzen mit
ID mod 60 = k ihren Stundenschritt (jede genau einmal je Stunde, um k/60 Stunde versetzt), und ein Streifen der
Bodenzeilen (Zeile mod 60) seinen Bodenschritt samt Samenbank. So gibt es keinen großen Rechenschritt zur vollen Stunde:
3.000 Pflanzen brauchen auf einmal rund 55 ms je Stunde in einem Bild, verteilt höchstens 7,5 ms in einem Abschnitt
(Messung `tools/oekologie_last.gd`).

**Fernsimulation (Plan E10):** Pflanzen, in deren Umkreis (`near_radius_m` = 40 m, Blöcke `near_block_m` = 8 m) kein
lebendes Wesen ist, sammeln Stunden und rechnen alle `far_step_h` (6) Stunden einen Schritt über die ganze Zeit – mit
denselben Formeln, Licht als Mittel der Stundenmitten, Temperatur und Feuchte zum Zeitpunkt des Schritts. Die Bilanzen
bleiben geschlossen; ein Strauch weicht nach sechs Sommertagen um 0,4 % von stündlicher Rechnung ab. Der Nahbereich wird
zu Beginn jeder Stunde aus den Orten der Wesen bestimmt und steht im Spielstand. Abweichung von der Roadmap: Fern
werden keine Biomassefelder je Zelle gebildet, sondern die Einzelpflanzen in größeren Schritten gerechnet (die
Einzelpflanzen gibt es ohnehin nur als Datensätze; dargestellt werden sie nur in Sichtweite, AP10). Raten gelten je **Biotag**: ein Spieltag entspricht
365 / (Tage je Spieljahr) Biotagen (bei 32 Tagen 11,4), damit ein Spieljahr ein ganzes Wachstumsjahr ist – wie die
Jahresmengen von Regen und Verdunstung im Wasserkreislauf.

## 4. Pflanze (Plan E3, Muss 2–3)

Datensatz `Plant`: Art, Ort, Rasterzelle, Lebensstufe (Samen, Keimling, jung, reif, tot), Winterruhe, Alter, Biomasse in
Teilen (Blätter, Holz, Wurzel, Reserve; kg Trockenmasse), Stickstoff der lebenden Pflanze, Schaden 0…1, Phase für die
Anzeige (Austrieb, Blüte, Frucht, Laubfall, Winterruhe) und – bei Fruchtträgern – die gebundene Nahrungsquelle.
Die Pflanze ist die einzige Quelle der Wahrheit; ihr Weltobjekt zeigt nur an.

**Arten:** Form (z. B. `strauch`) + aus Excel abgeleitete Werte + eigene Überschreibungen:
Lichtnutzung × `growth_rate`; Welkepunkt = 0,1 + 0,2 × `water_need`, volle Wasserversorgung 0,3 darüber.

**Ein Schritt** (je Spielstunde, `bio` = Biotage des Schritts):

1. Faktoren: Temperatur (0 bei `t_min_c`, 1 bei `t_opt_c`, 0 bei `t_max_c`), Wasser (Bodenfeuchte zwischen Welkepunkt
   und voller Versorgung), aufgenommenes Licht (Blattfläche = Blattmasse × spezifische Blattfläche / Kronenfläche).
2. Bruttoassimilation = Lichtnutzung × Strahlung × aufgenommener Anteil × Kronenfläche × Temperatur- × Wasserfaktor.
3. Erhaltungsatmung je Teil × Q10^((T − 20)/10); in der Winterruhe gedämpft.
4. Austrieb: im Frühling, solange die Blätter unter dem Ziel liegen und es warm genug ist, wandert Reserve in Blätter
   (mit Wachstumsatmung) – so treibt ein Strauch nach dem Winter aus, bevor er Licht nutzen kann.
5. Zuwachs = (Brutto − Erhaltung) × (1 − Wachstumsatmung), verteilt nach der Jahreszeit (`alloc`). Ein ausgewachsener
   Teil gibt an die Reserve ab; ist auch die voll, wird weniger gebunden (Senkengrenze). Stickstoff: der Zuwachs braucht
   N nach dem Gehalt jedes Teils; die Pflanze nimmt aus ihrer Rasterzelle höchstens `uptake_per_bioday` des Vorrats je
   Biotag (anteilig ihrer Wurzel). Fehlt N, wächst sie entsprechend weniger.
6. Reicht die Assimilation nicht für die Erhaltung, zehrt die Pflanze von Reserve, Blättern, Wurzel, Holz.
7. Laubfall (Herbst, Winter; die Hälfte des Blattstickstoffs wird vorher zurückgeholt), Umsatz von Holz und Wurzel,
   Fruchtfall → Streu. Reservierte Frucht fällt nicht ab.
8. Schaden: Dürre (Boden unter dem Welkepunkt), Frost unter `frost_c` außerhalb der Winterruhe; Erholung bei guter
   Versorgung. Tod bei Schaden 1 oder wenn die lebende Masse unter `min_living_kg` fällt: alles wird Streu.

**Sträucher über viele Jahre (Alpha 1.11, Plan T35).** Bis Alpha 1.10 wurden die Wurzeln der Sträucher jedes Jahr kleiner, weil
ihr Umsatz auch im Winter gleich blieb und der Zuwachs fest verteilt war. Außerdem heilte Dürreschaden in der Winterruhe nicht: Kam
nach einem trockenen Herbst ein trockener Frühling, starben alle Sträucher einer Karte auf einmal. Seit 1.11 gilt für die Form
`strauch` (Werte in `data/config/ecology.json`, alle als Spielwerte gekennzeichnet):

| Regel | Wert | Wirkung |
|---|---|---|
| `drought_leaf_fall_per_bioday`, `drought_rest_factor` | 0,02; 0,35 | In der Dürre fällt das Laub nach und nach ab. Kahl ruht der Strauch (Phase „Trockenruhe“) und nimmt nur noch ein Drittel des Dürreschadens |
| `drought_rm_factor` | 0,5 | Ganz ohne Wasser atmet er nur halb so viel |
| Erholung in der Ruhe | halbe Rate | Schaden heilt auch ohne Laub, sobald der Boden wieder feucht ist |
| `turnover_q10` | an | Holz und Wurzel erneuern sich bei Kälte kaum |
| `root_feedback`, `leaf_feedback` | 0,5; 0,8 | Fehlt Wurzel oder (Frühling, Sommer) Laub, geht mehr Zuwachs dorthin |
| `reserve_before_fruit` | 0,8 | Bei leerer Reserve gibt es weniger Beeren, erst füllt sich die Reserve |
| `wood_sprout_per_bioday` | 0,002 | Ist die Reserve ganz leer, treibt er aus Holz und Wurzel aus; Hunger geht dann auf Kosten von Holz und Wurzel zugleich |

Geprüft wird das am gemessenen Klima eines Beobachtungslaufs („Seenland“, drei Jahre mit Dürren,
`tests/fixtures/klima_seenland_3_jahre.json`): neun Jahre überlebt der Strauch, mit den alten Regeln stirbt er im dritten. In einem
Dürrejahr trägt er fast keine Beeren.

## 4a. Arten und Formen (Muss 2, AP7)

| Form | Arten | Teile | Besonderheiten |
|---|---|---|---|
| `strauch` | Beerenstrauch P007, Himbeerstrauch P008 | Blätter, Holz, Wurzel, Reserve; Ernteteil Beeren | laubwerfend; Himbeerstrauch mit Ausläufern |
| `kraut` | Klee P012, Farn P013, Wurzelknolle P017, Heilkraut P018, Giftpflanze P019 | Blätter, Wurzel, Reserve (kein Holz); Ernteteil junge Blätter (N004) oder Knolle (N005) | zieht im Herbst ein, treibt aus der Reserve aus; Samen direkt aus dem Zuwachs. Klee bindet 70 % seines Stickstoffbedarfs aus der Luft (Bilanzposten „Bindung“); Farn ohne Ernteteil, Sporen mit dem Wind, verträgt Schatten; Knolle fault langsam (Nahrung im Winter) |
| `gras` | Grasbüschel P011 | wie Kraut, ohne Ernteteil | Samen mit dem Wind, Ausläufer (Bestockung) |
| `pilz` | Pilz rot P009, Pilz braun P010 | Myzel; Ernteteil Fruchtkörper | Abschnitt 6 |

Der **Ernteteil** (im Datensatz die Nahrungsquelle, wie die Frucht) ist ein eigener Teil der Pflanze: Beeren,
Fruchtkörper, junge Blätter oder Knolle. Er assimiliert nicht; Wachstum, Abfallen, Ernte und Samen laufen für alle
gleich (Abschnitt 5). Kräuter und Gräser richten ihre Blattmasse nach der Wurzel (`herb`), Holzpflanzen nach dem Holz.
Lebensstufen nach der Größe gegenüber ausgewachsen (Blätter + Holz + Wurzel): Keimling → jung ab 10 %, reif ab 50 %.

**Standorte beim neuen Spiel** (`spot_species`): jeder Standort des Kartengenerators wird ein Datensatz seiner Art –
Strauch → Beerenstrauch (im Biom Wald Himbeerstrauch), Gras → Grasbüschel (auf der Wiese zu 15 % Klee, 8 % Heilkraut,
8 % Wurzelknolle), Farn → Farn (im Wald zu 20 % Giftpflanze), Pilze wie gehabt. Die Wahl ist fest aus dem Startwert des
Standorts. Kräuter mit Ernteteil bekommen ihre Nahrungsquelle beim Spielstart (halber höchster Ernteteil, im Winter keiner).

**Übersicht „importiert / darstellbar / spielbar“** (`EcologySystem.overview`; Spielstatus in
`data/config/implementation_status.json`, von dort in die Definitionen übernommen):

| Excel | Name | Typ | importiert | darstellbar | spielbar (Form) | Bemerkung |
|---|---|---|---|---|---|---|
| P001 | Eiche | Baum | ja | – | nein | Baum: kein Weltmodell außer dem Lebensbaum; Biomasse ist nie zugleich Nahrung und Baumressource – Bäume als Ressource mit Holzwirtschaft |
| P002 | Kiefer | Baum | ja | – | nein | Baum (Nadelwald): wie Eiche; das Biom Nadelwald gibt es auf keiner Karte |
| P003 | Birke | Baum | ja | – | nein | Baum: wie Eiche |
| P004 | Weide | Baum | ja | – | nein | Baum (Seeufer): wie Eiche |
| P005 | Ahorn | Baum | ja | – | nein | Baum: wie Eiche |
| P006 | Apfelbaum | Baum | ja | – | nein | Baum mit Früchten (Äpfel): wie Eiche; Äpfel gibt es in den Excel-Nahrungen nicht |
| P007 | Beerenstrauch | Strauch | ja | eigenes Modell „bush“ | ja (strauch) | Beerenstrauch (Excel): growth_rate 1,2 → Lichtnutzung × 1,2; water_need 0,5 → Welkepunkt 0,2, volle Versorgung ab 0,5 |
| P008 | Himbeerstrauch | Strauch | ja | Modell „bush“ (ersatzweise) | ja (strauch) | Himbeerstrauch (Excel, Biom Wald): wie der Beerenstrauch, dazu Ausläufer (Wurzelschösslinge). Auf den Landschaftskarten sind die Sträucher im Biom Wald Himbeersträucher |
| P009 | Pilz_Rot | Pilz | ja | eigenes Modell „mushroom_red“ | ja (pilz) | Pilz rot (Excel): water_need 0,8; growth_rate 1,5 → Aufnahme × 1,5; trägt erst ab Sommer. Giftigkeit folgt mit AP8 |
| P010 | Pilz_Braun | Pilz | ja | eigenes Modell „mushroom_brown“ | ja (pilz) | Pilz braun (Excel): water_need 0,75 → Welkepunkt 0,25; growth_rate 1,4 → Aufnahme × 1,4 |
| P011 | Grasbüschel | Gras | ja | eigenes Modell „grass“ | ja (gras) | Grasbüschel (Excel): Modell „grass“; growth_rate 2,0 → Lichtnutzung × 2 |
| P012 | Klee | Kraut | ja | Modell „grass“ (ersatzweise) | ja (kraut) | Klee (Excel, „Stickstoff +“): bindet 70 % seines Stickstoffbedarfs aus der Luft; Ausläufer; junge Blätter als Nahrung (Excel N004 Blätter) |
| P013 | Farn | Kraut | ja | eigenes Modell „fern“ | ja (kraut) | Farn (Excel, „Schattenresistenz“): Modell „fern“; geringere Erhaltungsatmung (verträgt Schatten), Sporen mit dem Wind, kein Ernteteil |
| P014 | Moos | Moos | ja | – | nein | Moos: kein Weltmodell, keine Nahrung; kleiner als eine Rasterzelle des Bodens auflöst |
| P015 | Alge | Wasserpflanze | ja | – | nein | Alge: Wasserpflanze – Pflanzen im Wasser gibt es noch nicht (Gewässer haben kein Pflanzenmodell) |
| P016 | Schilf | Wasserpflanze | ja | – | nein | Schilf: Wasserpflanze am Ufer – wie Alge |
| P017 | Wurzelknolle | Wurzel | ja | Modell „grass“ (ersatzweise) | ja (kraut) | Wurzelknolle (Excel, Nahrung N005 Wurzel): Knolle als Ernteteil, wächst im Sommer und Herbst, fault langsam; Tochterknollen als Ausläufer |
| P018 | Heilkraut | Kraut | ja | Modell „grass“ (ersatzweise) | ja (kraut) | Heilkraut (Excel): junge Blätter als Ernteteil (N004 Blätter); Heilwirkung mit AP8 |
| P019 | Giftpflanze | Kraut | ja | Modell „fern“ (ersatzweise) | ja (kraut) | Giftpflanze (Excel, Biom Wald): Blätter als Ernteteil (N004 Blätter); Giftwirkung mit AP8 |
| P020 | Leuchtmoos | Moos | ja | – | nein | Leuchtmoos (Biom Höhle): Höhlen gibt es noch nicht (Stollen ab 1.8) |

## 4b. Essbare Wildpflanzen und Wildbestand (Alpha 1.5.1, Plan F2/F3)

**Eigene Arten** ohne Excel-Eintrag (`"own": true`, Name und `_note` in `ecology.json`; die Original-Excel bleibt
unverändert; Übersicht `EcologySystem.own_overview`). Alle Werte sind Annahmen:

| Nr | Art | Form | Ernteteil (Nahrung) | Besonderheit |
|---|---|---|---|---|
| W001 | Wildgetreide | `gras` | Körner (F001) | mehrjährig; Körner reifen im Sommer, fallen im Herbst aus, ein Viertel davon bleibt als Samen keimfähig; Modell „grass“ |
| W002 | Wildkohl | `kraut` | Blätter (F002) | winterhart: behält die Blattrosette im Winter (nicht laubwerfend, Frost bis −15 °C), wächst ab 1 °C; Blätter fast das ganze Jahr; Modell „fern“ ersatzweise |
| W003 | Frühkraut | `kraut` | Blätter (F003) | Geophyt wie Bärlauch: bildet im Frühling junge Blätter **aus der Reserve** (`harvest_from_reserve`, gebucht: Reserve → Ernteteil mit Wachstumsatmung), zieht im Sommer ein; Modell „grass“ |

**Eigene Nahrung** (`ecology.json` → `foods`, Energie = Nährwert × 3000 J je kg Frischmasse wie bei der Excel-Nahrung):
Körner F001 (Wasser 14 %, 78 kJ/kg frisch), Kohlblätter F002 und Frühkraut F003 (Wasser 85 %, 9 kJ/kg frisch,
60 kJ/kg Trockenmasse), Fisch F004 (Wasser 78 %, 72 kJ/kg frisch). Bezug: je kg Trockenmasse im Bereich der
Excel-Nahrung; Blattgemüse etwa zwei Drittel von Getreide.

**Wildbestand beim neuen Spiel** (`wild_stand`, nur Profil „kreislauf“): zusätzlich zu den Standorten des Generators
(die „Lichtung“ hat keine Gras-Standorte) je Biom eine Dichte in Pflanzen je m² Land (Wiese: Wildgetreide 0,3,
Wildkohl 0,25, Frühkraut 0,2, Knolle 0,25, Klee 0,05; Wald vor allem Frühkraut). Rasterzellen nach Entfernung vom
Lebensbaum, höchstens `max_plants` (1.200), Lage fest aus dem Startwert der Welt, nur auf trockenen, begehbaren
Spalten und nur, wo die ausgewachsene Pflanze Platz hat. Gebucht im Anfangsbestand wie die Standort-Pflanzen; Kräuter
mit Ernteteil bekommen ihre Nahrungsquelle wie beim Spielstart (Anteil `harvest_start_frac` am höchsten Ernteteil,
Vorgabe 0,5; die Wurzelknolle P017 0,9, weil ihre Knollen im Vorjahr gebildet wurden; im Winter keiner). Auf den
Landschaftskarten werden außerdem Anteile der Gras-Standorte über `spot_species` zu den neuen Arten.

**Messung** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 32 0 1.0 "" "" 1`: ohne Wesen, alle 30 s Spielzeit alles
abgeerntet): nachwachsende Nahrung im Jahr 3.411 kJ in Alpha 1.5 → 13.812 kJ nach AP1 (dazu Startbestand
1.851 → 3.843 kJ). Im Frühling 160–550 kJ je Spieltag, im Sommer bis 1.700 kJ, im Winter fast nichts – der Überschuss
des Sommers muss in den Vorrat (Abschnitt 13). Bild `docs/bilder/alpha151_nahrungsangebot.png`.

**Spielwerte nach den Abnahmeläufen (AP4, D17 d):** Der erste Jahreslauf mit 50 Wesen zeigte die Lücke im späten
Frühling (Spieltage 7–10): Wildgetreide und Wildkohl welkten bei Trockenheit wie die Vorgabe der Kräuter, und viele
Ernteteile fielen ungegessen ab. Geändert (alle Annahmen, `ecology.json`): Trockenheit wie Wiesengräser (`water_wilt`
0,1, `water_crit` 0,35), Wildgetreide gibt im Frühling ein Viertel des Zuwachses in die Körner, langsamerer Abfall der
Ernteteile (Wildkohl, Frühkraut, Wurzelknolle), Knollen beim Spielstart fast voll und im Wildbestand häufiger.
Messung danach: 16.806 kJ im Jahr, Startbestand 4.388 kJ.

**Nach dem dritten und vierten Jahreslauf** (der Vorrat blieb leer, im Winter fehlte Nahrung): eingelagert wird bis
Hunger 0,6 mit Gewicht 0,8, aus dem Vorrat gegessen im Winter und Frühling (`stores.eat_seasons`); Wildgetreide W001
kräftiger (Lichtnutzung 0,005 statt 0,003 kg je MJ, ausgewachsene Blätter 0,04 kg Trockenmasse, höchster Ernteteil 0,15
statt 0,04 kg, Abfall 1,2 % je Biotag), Wurzelknolle P017 höchster Ernteteil 0,2 kg, Wildbestand dichter (Wildgetreide
0,4, Knolle 0,3, Wildkohl 0,25 je m² Wiese). Messung danach: **20.680 kJ** im Jahr. Alle Werte sind Annahmen
(`unverified`), Begründung im Plan 1.5.1 (F7).

## 5. Frucht = Nahrungsquelle (Plan E4, Muss 7)

Die Fruchtmasse ist die Menge der gebundenen `FoodSource` (Frischmasse; Trockenmasse über den Wassergehalt der
Excel-Nahrung). Es gibt keine zweite Zahl: Wachstum erhöht die Menge, Fruchtfall senkt sie, die Wesen nehmen wie bisher
über Reservierungen. Der nächste Pflanzenschritt bucht die Abnahme seit dem eigenen letzten Schritt als Ernte.
Die Nahrungsbilanz (`ResourceLedger`) lautet jetzt
Anfang + Nachfüllen + Gaben + **gewachsen** = Quellen + Portionen + gegessen + **zu Streu**;
die beiden neuen Posten werden nur gespeichert, wenn sie nicht 0 sind (Profil `statisch` schreibt die Bilanz wie bis 1.4).

## 6. Pilze (Plan E6, Muss 5, Abnahme A2)

Ein Pilz ist ein Datensatz wie eine Pflanze; sein Myzel steht im Teil „Wurzel“, Blätter, Holz und Reserve hat er nicht.
Er bindet keinen Kohlenstoff aus der Luft, sondern lebt von der Streu: das Myzel durchzieht seine Rasterzelle und die
Nachbarn (`forage_cells` = 1 → 3 × 3 Zellen = 36 m²). Je Spielstunde:

1. Aufnahme = Myzel × `vmax_per_bioday` (× Excel-`growth_rate`) × Temperatur- × Feuchtefaktor × Streu / (Streu + k · Fläche),
   höchstens die Hälfte der Streu; aus jeder Zelle anteilig ihrer Streu, mit ihrem Stickstoff.
2. Der Anteil `cue` (0,45) der aufgenommenen Streu wird Pilzmasse, der Rest veratmet („Pilzatmung“); dazu Erhaltungsatmung.
3. Fruchtkörper ab `fruit_threshold_kg` Myzel, wenn der Boden mindestens `fruit_min_moist` feucht ist; Stärke je Jahreszeit
   (`fruit_seasons`, Pilz rot P009 trägt erst ab Sommer). Fruchtkörper sind die Menge der gebundenen Nahrungsquelle
   (Excel-Nahrung N002, Wassergehalt 0,6) und zerfallen in wenigen Tagen zu Streu.
4. Stickstoff: was über dem Bedarf des Myzels liegt, wird mineralisiert (Boden); fehlt welcher, nimmt das Myzel ihn aus dem
   Boden (Immobilisierung) oder wächst weniger.
5. Ohne Streu schrumpft das Myzel (es zehrt zuletzt von eigenem abgestorbenem Myzel); unter `min_living_kg` stirbt es
   („Myzel verhungert“). Bei Frost ruht der Pilz, bei Trockenheit unter dem Welkepunkt nimmt er Schaden.

Die Trockenmassenbilanz hat dafür den Posten „Pilzatmung“ (`respired_fungi`). Neue Pilze entstehen aus Sporen (Abschnitt 7).

## 6a. Wirkstoffe und Lernen (Muss 8, AP8)

`scripts/ecology/plant_effects.gd`, Werte in `ecology.json` → `effects` und `learning`. **Nur im Profil „kreislauf“** –
auf der „Lichtung“ wirkt nichts (Gleichheitsnachweis).

| Art | Wirkung je kg gegessener Frischmasse | über das Gesundheitsmodell |
|---|---|---|
| Heilkraut P018 | heilt 3,0 Schaden | auf die verletzten Körperteile verteilt, größter Schaden zuerst – wie die Heilung durch einen Eingriff |
| Giftpflanze P019 | schadet dem Rumpf um 2,5 | `Health.damage_part`, Ursache „Vergiftung (Giftpflanze)“; zu viel Gift tötet |
| Pilz rot P009 | schadet dem Rumpf um 0,8 – nur bei etwa jedem dritten Pilz (fest je Pilz) | Excel „Giftigkeit variabel“, Nahrung „Energie + / Risiko“ |

Eine Portion (0,1 kg) Giftpflanze schadet also um 0,25, eine Portion Heilkraut heilt 0,3. Die Wirkung tritt beim Essen
ein (je Bissen), aufsummiert über die Mahlzeit.

**Lernen** (Überzeugungen `food_harm:<Art>` und `food_heal:<Art>` im vorhandenen Überzeugungsmodell):

1. **Eigene Erfahrung** nach jeder Mahlzeit: „hat geschadet“ ja/nein (Gewicht 1); „hat geheilt“ nur, wenn das Wesen vorher
   verletzt war.
2. **Zusehen:** schadet oder heilt eine Mahlzeit, sehen Wesen in der Nähe das Ereignis `plant_effect` (das Wesen krümmt
   sich bzw. wird sichtbar gesund) – Gewicht `seen_weight` (0,5) × Sichtgüte.
3. **Weitergabe:** ein Wesen erzählt eine eigene oder gesehene Vermutung („Giftpflanze macht krank – glaube ich.“); der
   Zuhörer übernimmt sie als „gehört“ mit Gewicht `heard_weight` (0,35) × Vertrauen × Häufigkeit des Sprechers.
   Gehörtes wird nicht weitererzählt.

**Wirkung aufs Verhalten:** eine Art mit Häufigkeit „schadet“ ab 0,6 und Belegen ab 0,9 wird bei der Nahrungswahl
übergangen – nach einer eigenen schlechten Erfahrung sofort, nach Zusehen oder Hörensagen erst mit mehr Belegen. Ein
verletztes Wesen bevorzugt Arten, von denen es glaubt, dass sie heilen (Entfernung zählt dann nur 40 %).

## 7. Vermehrung (Plan E7, Muss 4)

**Samen und Sporen sind reale Masse** in einer Samenbank je Rasterzelle (Art → kg Trockenmasse; Stickstoff mit dem
Gehalt der Frucht). Sie stammen aus abfallender Frucht reifer Pflanzen: der Anteil `seed.frac_of_fruit` (Strauch 6 %,
Pilz 5 %) wird Samen bzw. Sporen, der Rest Streu. Geerntete Frucht nimmt ihre Samen mit (Wesen verbreiten Samen erst
mit Tieren und Landwirtschaft, 1.9/1.11).

| Weg | Regel |
|---|---|
| Fallen (Strauch) | Anteil `stay` (60 %) in die eigene Zelle, der Rest gleichmäßig in die 8 Nachbarzellen – ohne Zufall |
| Wind (Pilzsporen) | auf `targets` (4) Zellen; Entfernung exponentiell mit Mittel `mean_m` (20 m) in Windrichtung ± `spread_deg` (60°); außerhalb der Karte = **Ausfuhr** (gebucht) |
| Verlust | Keimfähigkeit geht mit `loss_per_y` verloren (Strauch 0,3 je Jahr, Sporen 2 je Jahr) → Streu |
| Keimung (Strauch) | je Samen und Biotag `germ_per_bioday` × Stärke der Jahreszeit (Frühling 1, Sommer 0,3); nur ab `germ_t_min_c` (8 °C) und Bodenfeuchte `germ_moist` (0,4), auf Land, nur wo in der Rasterzelle Platz für eine ausgewachsene Pflanze ist (`space_m2`, Abschnitt 8). Ein Keimling bekommt die Masse eines Samens (2 g: 40 % Blätter, 40 % Wurzel, 20 % Holz) |
| Neues Myzel (Pilz) | aus `establish_kg` (20 g) Sporenmasse, wo mindestens `litter_min_kg_m2` Streu liegt, der Boden feucht ist und im Umkreis einer Zelle kein Pilz wächst |
| Ausläufer | Art mit `runner`: eine reife Pflanze setzt je Biotag mit Wahrscheinlichkeit `per_bioday` × Jahreszeit aus ihrer Reserve (`kg`, mit anteiligem Stickstoff) eine junge Pflanze in eine freie Nachbarzelle. Der Beerenstrauch hat keine |

Zufall (Wind, Keimung, Ausläufer) kommt aus einem eigenen Zufallsstrom, der im Spielstand steht. Keimlinge und junge
Pflanzen sterben an Kohlenstoffmangel erst unter einem Fünftel der Samenmasse (reife Pflanzen unter `min_living_kg`).
Eine neue Pflanze bekommt ihre **Nahrungsquelle erst, wenn sie zum ersten Mal Frucht bildet** (Menge 0, wächst aus der
Pflanze) – so entstehen keine tausend leeren Nahrungsquellen für Keimlinge. Tote Pflanzen ohne Frucht verlassen die Liste;
ihre Nahrungsquelle bleibt mit Menge 0 bestehen, damit Verweise der Wesen gültig bleiben.

Landanteil je Rasterzelle: Anteil der Spalten ohne Wasser in der Ausgangslage (Meer, Seen, Bäche); Boden und Streu
starten anteilig, gekeimt wird nur auf Zellen mit mindestens halber Landfläche.

## 8. Konkurrenz und Dichte (Muss 6, Abnahme A6)

| Ressource | Regel |
|---|---|
| **Licht** | In jeder Rasterzelle beschatten höhere Pflanzen niedrigere: Lichtanteil = e^(−k · Blattflächenindex aller höheren Pflanzen der Zelle). Höhe = `height_m` × ((Holz + Blätter) / ausgewachsen)^(1/3). Unter der Krone des Lebensbaums zusätzlich der Schattenfaktor der Photosynthese (`shade_factor_under_crown`, 0,35) |
| **Bodenstickstoff** | Pflanzen einer Rasterzelle rechnen nach Wurzelmasse (größte zuerst): die größere Wurzel erschließt den Vorrat zuerst; über die Zeit zehrt sie ihn auf |
| **Platz** | Je Pflanze ein ausgewachsener Platzbedarf `space_m2` (Strauch 1,5 m²). Gekeimt (und per Ausläufer gesetzt) wird nur, wo in der Rasterzelle Platz für eine ausgewachsene Pflanze bleibt (Landfläche − Platzbedarf der vorhandenen); eine leere Zelle von 4 m² fasst zwei Sträucher |
| **Streu (Pilze)** | Im Umkreis einer Zelle wächst nur ein Pilz; Pilze teilen sich die Streu mit der Zersetzung |

**Verarmung:** Wird jede Frucht geerntet, fallen keine Samen; ohne Samen keimt nichts nach. Stirbt eine Art auf einer
Fläche aus und liegen dort keine Samen, bleibt sie leer (keine versteckte Wiederherstellung, Plan E8) – bis Samen
hineinfallen oder Sporen hineinwehen.

## 9. Zersetzung (Muss 5)

Je Bodenschritt und Rasterzelle: Anteil 1 − e^(−k · f_T · f_M · t) der Streu wird abgebaut (k = 0,8 je Jahr bei 15 °C;
f_T = Q10^((T − 15)/10) mit Q10 = 2, unter −2 °C keine Zersetzung; f_M = Bodenfeuchte, mindestens 0,15). Die abgebaute
Trockenmasse geht als CO2 in die Luft, ihr Stickstoff in den Boden. Dazu Eintrag aus der Luft (0,5 g N je m² und Jahr)
und Auswaschung (3 % des Vorrats je Jahr). Temperatur: Bodentemperatur des Klimas auf Höhe des Wasserspiegels.

## 10. Spielstand (Plan E9)

Format 6 bleibt; neuer optionaler Abschnitt `ecology.plants` (Version 1). Schlüssel mit Vorsilbe `eco_` (SaveManager.flat
legt alle Abschnitte zusammen): Profil, Raster (Breite, Tiefe, Zellgröße), Bodenstickstoff, Streu und Streustickstoff
(Base64, Float64), Pflanzen, nächste ID, letzte gerechnete Stunde und letzter Bodenschritt, Buchungen, Anfangsbestand,
Samenbank (`[Zelle, Art, kg]`), Zufallsstrom, Todesursachen, letzter gerechneter Abschnitt, Nahbereich, je Pflanze die
fern gesammelten Stunden.
Beim Laden wird geprüft: Profil bekannt, Raster passt zur Karte, keine negative Masse, jede gebundene Nahrungsquelle
vorhanden. `ecology.json` gehört seit 1.5 zu den Definitionen des Fingerabdrucks.

Zahlen im Spielstand laufen über JSON; Godot liest 17-stellige Zahlen nicht immer bitgenau zurück (letzte Stelle). Ein
geladener Spielstand rechnet deshalb gleich bis auf Rundung weiter (geprüft mit relativ 10⁻¹²), wie Wasserkreislauf und
Gelände. Die Raster stehen bitgenau im Spielstand (Base64).

## 10a. Oberfläche (Muss 10, Muss 3 sichtbare Stufen, AP10)

**Ökosystem-Übersicht** (Knopf „Pflanzen (P)“, Taste P; `scripts/ui/ecology_panel.gd`): Profil der Karte und Datum;
Bestände je Art und Lebensstufe; Biomasse (Pflanzen und Pilze, Ernteteile, Streu, Samen und Sporen); Boden (Stickstoff
und Streu je m² Land, mittlere Bodenfeuchte, Raster); Flüsse seit Spielbeginn (gebunden, veratmet, zersetzt, Pilzatmung,
geerntet, Stickstoffbindung); Vermehrung (gekeimt, Ausläufer, gestorben mit Ursache) und die Bilanz – dieselbe Abweichung,
die die Konsistenzprüfung meldet. Auf einer Karte mit Profil „statisch“ sagt die Übersicht nur das.

**Pflanzeninspektor**: Pflanze in der Welt anklicken (vor Gegenständen und Wesen am Klickstrahl). Zeigt Art, Nummer,
Lebensstufe, Phase, Alter, die Teile in Trockenmasse (beim Pilz das Myzel), Stickstoff, Höhe, Größe gegenüber
ausgewachsen, Licht im Bestand, das Ernteteil mit seiner Nahrungsquelle, Schaden, Wirkstoff, den Boden der Rasterzelle
und ob die Pflanze nah (stündlich) oder fern gerechnet wird. Eine zerfallene Pflanze meldet sich als nicht mehr vorhanden.

**Sichtbare Stufen und Phasen** (`scripts/world/plant_views.gd`): die Standort-Modelle des Kartengenerators werden ihren
Datensätzen zugeordnet; neue Pflanzen (gekeimt, Ausläufer, Myzel aus Sporen) bekommen im Umkreis von 45 m um den
Kamerapunkt ein eigenes Modell (höchstens 700; Netze je Modellart und Variante geteilt). Größe nach Biomasse gegenüber
ausgewachsen (Keimling etwa ein Viertel, Kubikwurzel), Färbung im Laubfall herbstlich, in Winterruhe bräunlich und etwas
kleiner, abgestorben grau; ein Pilz ohne Fruchtkörper ist klein. Zerfallene Pflanzen verschwinden. Aktualisierung alle
0,5 s. Auf einer Karte mit Profil „statisch“ bleibt die Darstellung wie in Alpha 1.4.

Bildschirmfoto: `tools/capture_ecology_ui.gd` (Lichtung im Jahreslauf im Herbst) → `docs/bilder/alpha15_oberflaeche.png`.

## 10b. Sandbox-Modus (Muss 11, E8, AP11)

Ohne Sandbox gibt es **keine versteckte Wiederherstellung**: stirbt eine Art in einem Gebiet aus, bleibt sie weg, bis
Samen hineinwehen. Der Sandbox-Modus ist von sich aus **aus** und wird nur ausdrücklich eingeschaltet – im Göttermenü
(Schalter „Sandbox-Modus (Ökosystem)“, nur auf Karten mit Profil „Kreislauf“). Dann gibt es vier Eingriffe:

| Eingriff | Wirkung | Grenze je Eingriff |
|---|---|---|
| Sandbox: Samen ausbringen | Samen bzw. Sporen einer spielbaren Art in die Samenbank der Rasterzelle (keimen nach den normalen Regeln) | 0,5–50 g |
| Sandbox: Pflanze setzen | ein Keimling der Art (Masse wie ein gekeimter Samen), nur wo ausgewachsen Platz ist | ein Keimling |
| Sandbox: Bodenstickstoff ergänzen | Stickstoff in den Boden der Rasterzelle | 0,5–10 g |
| Sandbox: Streu ergänzen | Streu mit dem Stickstoffgehalt der Streu | 0,1–2 kg |

Jede Ergänzung ist **sichtbar** (Ereignis „Pflanzen/Boden ergänzt“, Wesen in Sichtweite nehmen es wahr wie andere
Eingriffe; Leuchtmarke; Statuszeile „SANDBOX (Ökosystem)“; eigene Zeile in der Ökosystem-Übersicht), **gebucht** (als
Zufuhr `added_dm` / `n_added` – beide Bilanzen bleiben geschlossen) und **protokolliert** (Liste der Eingriffe, Protokoll
des Ökosystems mit Zeit, Art, Menge, Rasterzelle; das Ein- und Ausschalten steht als Warnung im Ereignisprotokoll). Nach
dem Ausschalten bleiben die bisherigen Ergänzungen im Protokoll und in der Übersicht. Im Spielstand stehen Schalter und
Protokoll (`eco_sandbox`, `eco_sandbox_log`) und die Summen der Eingriffe (`interventions.sandbox`) nur, wenn die Sandbox
je eingeschaltet war. Grenzen und Vorgaben: `data/config/ecology.json` → `sandbox`.

Bildschirmfoto: `tools/capture_sandbox_ui.gd` → `docs/bilder/alpha15_sandbox.png`.

## 12. Fische (Alpha 1.5.1, Plan F4/F5)

`FishSystem` (`scripts/ecology/fish_system.gd`), Modul `ecology.fish` (nach `ecology.plants`, optionaler Abschnitt;
im Profil „statisch“ nur `{"fish_on": false}`), Werte `ecology.json` → `fish` (Annahmen).

- **Gewässer** = zusammenhängende Wasserspalten der Ausgangslage ab 0,25 m Tiefe (4 Nachbarn), mindestens 4 m²;
  Art „meer“ (berührt auf einer Karte mit Meer den Rand), „see“ (ab 30 m²) oder „tümpel“. Ufer = begehbare
  Landspalten neben dem Gewässer. „Lichtung im Jahreslauf“: ein See mit 69 m².
- **Bestand** je Gewässer in kg Frischmasse, Tragfähigkeit K = Dichte × Fläche (See 0,12, Tümpel 0,06, Meer
  0,05 kg/m², höchstens 400 kg); Start 80 % von K. Je Spielstunde Zuwachs (r·B·(1 − B/K) + m·B)·bio aus der
  Produktion des Gewässers (Zufuhr, gebucht), natürlicher Tod m·B·bio (gebucht), Fang (gebucht); unter 50 g bricht
  ein Bestand zusammen. **Bilanz:** Bestand = Anfang + Zuwachs − Tod − Fang − Zusammenbruch (Konsistenzprüfung).
  Keine heimliche Wiederherstellung: ein leergefischtes Gewässer bleibt leer.
- **Fang:** Handlung `fish` (`FishAction`): das Wesen steht am Ufer, das Ziel ist eine Wasserspalte in 1,3 m, eine
  Hand frei. Nach 8 s (/ Greiffähigkeit) gelingt ein Fang mit Wahrscheinlichkeit 1 − e^(−0,05 · Dichte/K-Dichte · Dauer)
  (Zufall aus dem Strom „ecology.fish“); ein Fang nimmt 0,15–0,35 kg aus dem Bestand und wird eine getragene Portion
  (Nahrung F004). Nahrungsbilanz: Posten **„gefangen“**.
- **Entscheidung:** Option `fish` im `DecisionSystem` (hungrig, Hände frei, Greifhand, Ufer im Umkreis von 30 m oder
  ein erinnerter Wasserort): Nutzwert nach Bedarf × 0,85 × (0,4 + eigene Erfolgsrate) − Weg. Die Erfolgsrate ist
  **eigene Erfahrung** je Wesen (Laplace aus Versuchen und Fängen, im Spielstand), kein Wissen über den Bestand.

## 13. Sammeln und Lagern (Alpha 1.5.1, Plan F6)

`FoodStoreSystem` (`scripts/settlement/food_store_system.gd`), Werte `ecology.json` → `stores` (Annahmen); nur Profil
„kreislauf“.

- **Vorratsplatz** = Lager aus Prompt 6B (`StoragePlace`) mit `kind = "nahrung"` (2 × 2 m, 120 kg), von einem Wesen
  3–6 m vom Lebensbaum angelegt, wenn es etwas einlagern will und kein Vorrat Platz hat (höchstens 4). Inhalt sind
  Portionen (`FoodItem`), die am Boden im Bereich liegen; Materialstücke nimmt ein Vorrat nicht an, und für die Ketten
  aus 6B ist er kein Lager. Wesen kennen Vorräte, die sie gesehen haben (`cr.tech["objects"]`, `vorrat: true`).
- **Vorrat anlegen** (Option `store_food`): im Sommer und Herbst, Hunger unter 0,4, Vorrat unter 2.000 kJ je
  lebendem Wesen, eine bekannte **haltbare** Nahrung (Verderb ≤ 0,01 je Biotag: Körner, Knollen). Ablauf mit den
  vorhandenen Handlungen: hingehen, `pick_up` mit Vorratsabsicht, zum Vorrat tragen (`move_to`), **`deposit_food`**.
  Vorsichtige Wesen sammeln eher.
- **Aus dem Vorrat essen** (Option `fetch_store`): hungrig, keine Nahrung bekannt, ein bekannter Vorrat mit Inhalt –
  hingehen, die nächste Portion aufnehmen und essen.
- **Verderb:** jede Portion am Boden (im Vorrat oder nicht) verliert je Spielstunde den Anteil 1 − e^(−k·bio); k je
  Nahrung und Biotag: Beeren und Blätter 0,03, Pilze 0,05, Fisch 0,08, Kohl 0,025, Knolle 0,003, Körner 0,0005.
  Nahrungsbilanz: Posten **„verdorben“**. Getragene Portionen verderben nicht (sie werden bald gegessen).

## 14. Kräfte sparen (Alpha 1.5.1, Plan F7, D17 d)

Messung `tools/energie_haushalt.gd` (Lichtung im Jahreslauf, 120 s, 50 Wesen): je Wesen und Spieltag Grundumsatz
3.957 J, Bewegung **7.577 J**, Blätter 133 J, Handlungen 28 J; Licht 1.120 J. Die Bewegung war also rund zwei
Drittel des Bedarfs. Im Profil „kreislauf“ dämpft der `DecisionSystem` deshalb bei Hunger (ab 0,25, voll bei 0,7)
Erkunden (bis −90 %) und Annäherung (bis −85 %) und gibt der Ruhe einen Anteil „kräfte_sparen“ (bis +0,35; Werte in
`ecology.json → behavior`). Mit der ersten Fassung (ab 0,3; −80 %, −70 %, +0,25): Bewegung 2.543 J je Wesen und
Spieltag, Bedarf an Nahrung rund 345 kJ je Spieltag für 50 Wesen statt 660 kJ; die stärkeren Werte folgen aus dem
zweiten Jahreslauf (AP4).
Auf der „Lichtung“ (Profil „statisch“) bleibt die Entscheidung unverändert (Gleichheitsnachweis).

## 15. Fundstücke in der Natur (Alpha 1.10, Plan B15)
`NatureFinds` (`scripts/ecology/nature_finds.gd`), Werte `ecology.json → finds` (Annahmen). Nur Profil „kreislauf“.
- **Zu Beginn eines neuen Spiels:** 0,5 Lesesteine je 100 m² (mindestens 14, höchstens 60), davon einzelne Feuersteinknollen, häufiger auf Kies, Fels und
  Sand; dazu tote Äste unter Sträuchern mit mindestens 0,3 kg Holz. Plätze und Größen folgen aus dem Startwert der Welt.
- **Ast brechen** (Handlung `fiber_work`, Vorgang `branch`): höchstens ein Fünftel des Holzes; so dick, wie die Kraft des Wesens reicht (Biegebruch eines
  Rundstabs, F·L = σ·π·d³/32, rund 2 cm). Holz und Stickstoff gehen aus der Pflanze ab (`wood_dm`), wie bei Fasern.
- **Antrieb:** ein fehlender Stab beim Problemlösen (Bedarf `stab`) oder einmal am Tag Neugier (`GatherBehavior`).
- **Treibholz** auf Karten mit Meer: je Spieltag mit 60 % ein Stamm (0,9–1,9 m, 7–14 cm) am Strand, höchstens acht liegen zugleich; gezählt als
  äußerer Zufluss (`driftwood_kg`).

## 11. Grenzen (Stand Lieferung Alpha 1.5.1)

- Ein Nährstoff „N“ steht für alle; kein Phosphor, kein Kalium, keine Bodenart.
- Beschattung nur innerhalb einer Rasterzelle (2 × 2 m), nicht über Nachbarzellen hinweg; Bäume kommen mit AP7.
- Pilze sind ortsfest; neue Pilze entstehen aus Sporen.
- Samen werden nicht von Tieren oder Wesen verbreitet (Tiere 1.9, Landwirtschaft 1.11).
- Kräuter mit Ernteteil werden ersatzweise mit den Modellen „grass“ und „fern“ dargestellt.
- Bäume, Moose und Wasserpflanzen sind importiert, aber nicht spielbar (Übersicht in Abschnitt 4a).
- Wirkstoffe nur Heilen und Schaden am Rumpf; keine Dosis-Wirkungs-Kurve, keine Gewöhnung, kein Gegengift.
- Darstellung: Kräuter mit den Modellen anderer Formen, Färbung als Tönung des ganzen Modells (eigene Modelle je Phase
  mit Alpha 1.23 „Grafik und Animation“); Pflanzen außerhalb von 45 m um den Kamerapunkt zeigen nur ihre Standorte.
- Die Frucht eines Strauchs ist eine Nahrungsquelle; einzelne Beeren gibt es nicht.
- **Tragfähigkeit:** In Alpha 1.5 verhungerten 50 Wesen auf „Lichtung im Jahreslauf“ bis Tag 6 (Plan 1.5, O6). Seit Alpha 1.5.1
  (Abschnitte 4b, 12–14) leben dort nach einem Spieljahr 50 von 50, auf „Seenland“ 50 von 50 (`docs/test_results.md`).
- Bis Alpha 1.10 liefen Beobachtungen höchstens zwei Spieljahre; der Einbruch im dritten Jahr blieb deshalb unbemerkt (behoben in 1.11,
  Abschnitt 4). Seitdem gehen sie über drei Spieljahre.
