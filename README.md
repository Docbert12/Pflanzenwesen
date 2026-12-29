# Pflanzenwesen – 3D-Voxel-Zivilisationssimulation

**Stand: Alpha 1.10 – Feuer** (29.12.2026). Enthält alles aus Alpha 1.9 und älter; neu: Feuer brennt nach Brennstoff, Luft und Feuchte: Blitze lassen Holz schwelen, Wesen tragen Glut heim, wärmen sich und garen. In der Natur liegen Äste und Steine. Plan aller Versionen bis Alpha 1.33 (Steinzeit bis Zukunft): `docs/ROADMAP_ALPHA.md`, Bauvorlage für 1.24–1.33: `docs/planung_alpha_1_24_bis_1_33.md`. Gebaut im Chat (Entscheidung D11), ohne automatischen Dauerlauf.

**Neu in Alpha 1.10** (Modell und Grenzen: `docs/fire.md`; Nachweise: `docs/plan_alpha_1_10.md`; Bilder: `docs/bilder/alpha_1_10_feuer_nacht.png`, `docs/bilder/alpha_1_10_blitzfeuer.png`, `docs/bilder/alpha_1_10_winterfeuer.png`, `docs/bilder/alpha110_bevoelkerung.png`):
- **Feuer ist echt und zu sehen:** Stücke verbrennen nach Oberfläche, Luft und Brennwert, geben Wärme und Licht ab und hinterlassen Asche. Flammen, Rauch und Feuerschein kommen aus denselben Zahlen.
- **Feuer aus der Natur:** Ein Blitz lässt getroffenes Holz schwelen; ist es Stunden bis Tage später trocken, flammt es auf. Wie weit es sich ausbreitet, hängt von der Bodenfeuchte ab. Groß wird es nur in der Dürre.
- **Wesen und Feuer:** Sie laufen vor Flammen weg, Neugierige sehen aus sicherem Abstand zu, und eines trägt einen brennenden Ast zur Feuerstelle am Lebensbaum. Dort wärmen sie sich, garen Vorräte und legen Holz nach, vor allem im Winter.
- **Feuer machen:** Feuerbohrer mit Bogen, Feuerstein auf Pyrit. Mit bloßen Händen reicht die Kraft nicht für Glut. Holzkohle entsteht unter Erde.
- **Holz und Steine in der Natur:** Neue Spiele haben Lesesteine, einzelne Feuersteinknollen und tote Äste; Wesen brechen selbst Äste ab. Bis 1.9 lag davon nichts herum, Werkzeug konnte ohne deine Hilfe kaum entstehen.
- **Weniger Ruckler:** Lange Wege auf großen Karten hielten das Spiel bis zu 3,7 Sekunden an, jetzt höchstens 0,11 Sekunden (hier ohne Grafikkarte gemessen).
- **Gemessen:** „Lichtung im Jahreslauf“, Start 3 Wesen: 9 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten); mittlerer Hunger am Ende 0,54, Vorrat 1.797 kJ. Feuer aus der Natur: 24 Blitze, 4 Schwelbrände, 2 Feuer; verbrannt sind 1,3 kg Bewuchs (Trockenmasse) und 1,5 kg Holz. 15 von 16 Wesen haben ein Feuer gesehen. Es entstand eine Feuerstelle am Lebensbaum. (ein Lauf)
- **Bekannt und offen:** Rauch hat noch keine Wirkung, von einem Lagerfeuer springt nichts auf die Wiese über, Kochen mit heißen Steinen braucht ein dichtes Gefäß (1.13). Grafikkarte, Windows und Bedienung von Hand sind nicht verifiziert.

**Neu in Alpha 1.9** (Modelle und Grenzen: `docs/animals.md`, `docs/species_status.md`, `docs/reproduction_and_trees.md`; Nachweise: `docs/plan_alpha_1_9.md`; Bilder: `docs/bilder/alpha19_tierteile_und_kupfer.png`, `docs/bilder/alpha19_bevoelkerung.png`):
- **Tiere:** 25 spielbare Arten mit Körper, Stoffwechsel, Tragzeit und Vererbung; Weidetiere, Allesfresser, Jäger. Sie fressen nur wirkliche Mengen, ihr Dung und ihre Kadaver gehen in den Boden zurück. Taste L zeigt sie.
- **Jagen und zerlegen:** werfen, stechen, Bogen schießen; mit einer Schneide zerlegt ergibt ein Tier Fleisch, Fett, Haut, Knochen, Horn und Sehne – zusammen genau seine Masse.
- **Tierische Werkstoffe:** Haut schaben, Sehne zu Schnur drehen, Nadel aus Knochen, Körperhülle nähen (wärmt und ist am Körper zu sehen), Pfeil und Bogen.
- **Einbauen (dein D22):** Auch Knochen, Geweih und Haut lassen sich einbauen; Horn im Wurzelbeet lässt dem Nachwuchs Hörner wachsen.
- **Kupfer im Lebensbaum (dein D23):** Der Baum legt Kupfer, Stein oder Feuerstein zurück und baut Platten daraus in den Nachwuchs, solange der Vorrat reicht.
- **Raubtiere am Spielbeginn:** Ein Jäger merkt nach zwei Bissen, dass Pflanzenwesen kein Fleisch geben, und lässt sie acht Spieltage in Ruhe.
- **Ruhiger See:** Seen rechnen nur noch dort, wo etwas fließt – auf „Seenland“ 2,8 statt 22,6 ms je Takt (hier ohne Grafikkarte gemessen).
- **Winterfutter und Kartenrand:** Pflanzenfresser fressen im Winter dürres Gras und Laub; fehlen Tiere, wandern neue über den Kartenrand zu, hungernde ziehen fort. Inseln haben keinen solchen Rand.
- **Jetzt zu sehen:** aufgestellte Leitern, aufgerollte Schnur und Bewegungen beim Schlagen, Flechten, Malen, Zerlegen und Nähen. Die Fenster stehen im Menü „Fenster ▾“.
- **Gemessen:** „Seenland“ mit Raubtieren, Start 3 Wesen: 8 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten); mittlerer Hunger am Ende 0,47, Vorrat 1.204 kJ. Raubtiere (T21): In zwei Spieljahren gab es keinen Biss auf ein Wesen; näher als 30,9 m kam kein Jäger. Tiere: 25 am Anfang, 23 nach dem ersten Jahr, 7 nach dem zweiten (6 Grasfresser, 1 Waldläufer); 9 geboren, 27 gestorben (davon 2 gerissen, die übrigen verhungert), 10 zugezogen, 10 über den Kartenrand fortgezogen. (ein Lauf)
- **Bekannt und offen:** Im zweiten Jahr wachsen die Weidetiere über das Futter der kleinen Karte hinaus, ein Teil verhungert (kommt in 1.11 dran). Fünf Pilzwesen-Arten sind erst importiert, vier Arten nur darstellbar. Lose Häute und Matten stehen noch auf der Kante statt flach zu liegen (behoben in 1.10). Grafikkarte, Windows und Bedienung von Hand sind nicht verifiziert.

**Neu in Alpha 1.8** (Modelle und Grenzen: `docs/tools_and_construction.md`, `docs/experimentation.md`, `docs/inventions_catalog.md`; Nachweise: `docs/plan_alpha_1_8.md`; Bilder: `docs/bilder/alpha18_steinzeit.png`, `docs/bilder/alpha18_bevoelkerung.png`):
- **Steinwerkzeuge:** Aus einer Feuersteinknolle lösen sich Abschläge mit scharfen Kanten, wenn Winkel, Kraft und Schlagpunkt stimmen. Was ein Stück kann (schneiden, schaben, hacken, bohren), folgt aus seiner Form, nicht aus einem Namen.
- **Abtrag:** schneiden, schaben, bohren, schleifen – nur mit dem härteren Stoff, mit Wasser schneller; das Werkzeug wird stumpf.
- **Fasern:** Schnur mit Reißkraft, Korb, Matte, Netz. Ein Korb trägt Sand und Erde.
- **Werfen und Speer** mit Übung, **Farbe** auf Dingen und Körpern (zu sehen und auffällig), **Trommeln**, das man auch ohne Sicht hört.
- **Leiter (dein D16):** aus zwei Holmen, Sprossen und Schnur; damit kommen Wesen aus tiefen Gruben.
- **Problemlösen:** Aus einem Mangel („ich gehe zu oft zum Vorrat“) wird ein Bedarf, daraus ein Versuch.
- **Chronik der Erfindungen (Taste J):** wer, wann, selbst entdeckt oder gelernt. Eigene Erfindungen kannst du benennen.
- **Gemessen:** auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 18, keine Toten (ein Lauf). Eigene Entdeckungen in zwei Spieljahren: ein Eintrag in der Chronik (Tragekorb (Tag 14,8)). Diese Karte hat keine Gesteinsschichten und damit keinen Feuerstein; Steinwerkzeuge können dort nicht entstehen.
- **Bekannt und offen:** Aufgestellte Leitern sind noch nicht zu sehen, eine lose Schnur liegt als lange gerade Linie da, und beim Schlagen, Flechten oder Malen stehen die Wesen still – behoben in 1.9. Tunnel sind erst ab 1.15 begehbar. Grafikkarte, Windows und Bedienung von Hand sind nicht verifiziert.

**Neu in Alpha 1.7** (Modelle und Grenzen: `docs/inheritance_and_mutations.md`, `docs/appearance_and_regard.md`; Nachweise: `docs/plan_alpha_1_7.md`; Bilder: `docs/bilder/alpha17_merkmale.png`, `docs/bilder/alpha17_anderssein.png`):
- **Vererbung:** Jeder Nachkomme mischt den Grundbauplan des Lebensbaums mit eigener Streuung – zehn Merkmale, von Größe und Blattform bis zum Energiebedarf. Jeder Vorteil hat seinen Preis: große Blätter fangen mehr Licht, brauchen aber mehr Pflege.
- **Mutationen:** selten, in Grenzen, im Baumfenster (Taste B) nachvollziehbar.
- **Merkmale aufnehmen:** Der Körperteil eines toten Wesens im Wurzelbeet gibt dem Baum nur die Merkmale dieses Teils.
- **Anderssein fällt auf (dein D22):** Wesen bemerken ungewohntes Aussehen, auch ihr eigenes, und staunen, bewundern oder schaudern – je nach Charakter und Erfahrung. Nichts ist von Haus aus schön oder hässlich, und mit der Zeit gewöhnt man sich.
- **Stein, Kupfer oder Holz in Wesen einbauen** (Göttermenü G): schützt vor Stößen, macht aber schwer und langsam.
- **Gemessen:** auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 17, keine Toten (ein Lauf).
- **Bekannt und offen:** Tierteile kommen mit 1.9, ebenso Kupfer im Lebensbaum; „einer hat das Sagen“ und Opferungen mit 1.14 (dein D23). Grafikkarte, Windows und Bedienung von Hand sind nicht verifiziert.

**Neu in Alpha 1.6** (Modelle und Grenzen: `docs/reproduction_and_trees.md`, Nachweise: `docs/plan_alpha_1_6.md`, Bild: `docs/bilder/alpha16_bevoelkerung.png`):
- **Start mit 3 Wesen (dein D21):** Auf allen Karten mit Jahreslauf beginnt ein neues Spiel mit 3 Wesen (im Dialog 1 bis 50 wählbar). Mehr werden es nur durch Nachwuchs, höchstens 50. Die „Lichtung“ behält 50.
- **Der Lebensbaum lebt:** Er sammelt Biomasse aus Licht und Stickstoff aus dem Boden. Daraus wachsen Keimlinge sichtbar heran, bis ein Jungwesen entsteht – ohne geerbtes Wissen.
- **Wurzelbeet:** Satte Wesen bringen Nahrung zum Baum, wenn ein Keimling wartet.
- **Baumfenster (Taste B)** mit Vorrat, Keimlingen, Abstammung und dem Grund, wenn gerade kein Nachwuchs entsteht.
- **Gemessen:** auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 16, niemand stirbt (ein Lauf).
- **Stickstoffkreislauf:** Was gegessen wird oder verdirbt, düngt den Boden wieder.
- **Bekannt und offen:** Ein weiterer Lebensbaum braucht nach Prompt 7 genau 50 Opfer – bei höchstens 50 Wesen wäre das die ganze Bevölkerung (Frage an dich). Grafikkarte, Windows und Bedienung von Hand sind nicht verifiziert.

**Neu in Alpha 1.5.1** (Nachweise: `docs/plan_alpha_1_5_1.md`, Modelle: `docs/ecology.md` Abschnitte 4b und 12–14, Bilder: `docs/bilder/alpha151_*.png`):
- **Die Nahrung reicht:** Im Beobachtungslauf über ein ganzes Spieljahr leben von 50 Wesen am Ende 50 auf „Lichtung im Jahreslauf“ und 50 auf „Seenland“ (in Alpha 1.5 waren auf der Lichtung am Tag 6 alle verhungert).
- **Essbare Wildpflanzen:** Wildgetreide (Körner), Wildkohl (fast das ganze Jahr) und Frühkraut (junge Blätter im Frühling); dazu ein Wildbestand auf allen Karten mit Jahreslauf.
- **Fischen:** Wesen fangen Fische vom Ufer. Jeder Fisch stammt aus dem Bestand seines Gewässers; ein leergefischtes Gewässer bleibt leer.
- **Sammeln und Lagern:** Im Sommer und Herbst legen die Wesen am Lebensbaum einen Vorrat an, im Winter und Frühling essen sie daraus. Vorräte verderben mit der Zeit.
- **Kräfte sparen:** Hungrige Wesen wandern weniger umher.
- **Unverändert:** Die Karte „Lichtung“ (Prüfsummen gleich). Neue Spiele beginnen noch mit 50 Wesen; ab Alpha 1.6 sind es 3, die sich vermehren (D21).

**Neu in Alpha 1.5** (Modelle und Grenzen: `docs/ecology.md`, Nachweise: `docs/plan_alpha_1_5.md`, Bilder: `docs/bilder/alpha15_*.png`):
- **Pflanzen leben:** Auf allen Landschaftskarten, der „Insel“ und der „Lichtung im Jahreslauf“ wächst jede Pflanze aus dem, was sie wirklich bekommt – Licht über die Blätter, Wasser aus dem Boden, Wärme, Stickstoff aus dem Boden (Raster 2 × 2 m). Sträucher treiben im Frühling aus, tragen im Sommer, werfen im Herbst das Laub und ruhen im Winter. Alles ist gebucht: zwei Bilanzen (Trockenmasse und Stickstoff) gehen über ein ganzes Jahr auf.
- **Nahrung ist ein echter Pflanzenteil:** Die Beeren eines Strauchs, die Fruchtkörper eines Pilzes, junge Blätter und Knollen sind die Menge seiner Nahrungsquelle – was gegessen ist, ist weg, nichts entsteht doppelt.
- **10 Arten spielbar:** Beerenstrauch, Himbeerstrauch, Pilz rot, Pilz braun, Grasbüschel, Klee (bindet Stickstoff aus der Luft), Farn, Wurzelknolle, Heilkraut, Giftpflanze. Bäume, Moose und Wasserpflanzen sind importiert, aber noch nicht spielbar – jeweils mit Grund (`docs/ecology.md` Abschnitt 4a).
- **Pilze** leben von der Streu (tote Pflanzenteile), nicht vom Licht, und bilden Fruchtkörper vor allem im Spätsommer und Herbst.
- **Vermehrung:** Samen fallen unter den Strauch oder fliegen mit dem Wind, Sporen ebenso; sie keimen, wenn Jahreszeit, Wärme, Feuchte und Platz passen. Gräser und Himbeeren bilden Ausläufer.
- **Konkurrenz:** Höhere Pflanzen beschatten niedrigere, die Krone des Lebensbaums auch; größere Wurzeln holen sich den Stickstoff zuerst; jede Art braucht Platz. Wird ständig abgeerntet, verarmt eine Fläche – und bleibt leer, bis wieder Samen hineinwehen (**keine versteckte Wiederherstellung**).
- **Heilkraut und Giftpflanze:** Heilkraut heilt, die Giftpflanze schadet, etwa jeder dritte rote Pilz ist schwach giftig. Die Wesen lernen das selbst – aus eigener Erfahrung, durch Zusehen und im Gespräch – und meiden bzw. suchen die Pflanzen danach.
- **Fernsimulation:** Pflanzen ohne Wesen in der Nähe (40 m) rechnen seltener, in größeren Schritten, mit denselben Formeln. Auf der 512-m-Karte mit 4.674 Pflanzen kostet das Ökosystem im Mittel unter 0,1 ms je Takt.
- **Ökosystem-Übersicht (Taste P)** mit Beständen, Biomasse, Boden, Flüssen und Bilanz; **Pflanzeninspektor** per Klick auf eine Pflanze. Pflanzen zeigen ihre Stufe (Keimlinge sind klein) und ihre Phase (Herbstfarbe, Winterruhe).
- **Sandbox-Modus** (nur ausdrücklich, im Göttermenü): Samen ausbringen, Pflanze setzen, Bodenstickstoff oder Streu ergänzen – jede Ergänzung ist sichtbar, gebucht und protokolliert.
- **Unverändert:** Die Karte „Lichtung“ verhält sich genau wie in Alpha 1.4 (Prüfsummen gleich, Profil „statisch“). Alte Spielstände laden so, wie sie gespeichert wurden (ohne Ökosystem).
- **Stand Alpha 1.5 (mit 1.5.1 gelöst):** Auf der kleinen „Lichtung im Jahreslauf“ **reicht die Nahrung nicht für 50 Wesen**: die Startnahrung ist nach etwa 3 Spieltagen aufgegessen, im Frühling wächst noch keine Frucht nach, bis Tag 6 sind alle verhungert. Die Pflanzen bilden dort rund 35 kg Ernteteile im Jahr – genug für etwa 5–6 Wesen. Das wird als Nächstes gelöst – **Alpha 1.5.1 – Nahrung reicht** (Entscheidung D17): essbare Wildpflanzen fürs Frühjahr (Wildgetreide, Wildkohl, frühe Kräuter), Fischen, Nahrung sammeln und lagern. Neue Spiele beginnen dann mit **10 Wesen** statt 50 (D18). Auf einer Grafikkarte und unter Windows ist nichts davon ausprobiert – bitte testen.

**Neu in Alpha 1.4** (Modelle und Grenzen: `docs/terrain.md`, Nachweise: `docs/plan_alpha_1_4.md`, Bilder: `docs/bilder/alpha14_*.png`):
- **Gesteinsschichten:** Unter der Erde liegen jetzt echte Schichten – Boden, Lehm und Ton, Sand und Kies an Ufern und Stränden, Kalkstein, Stein mit Erzbändern, darunter **Schwarzstein**, **Tiefstein** und ganz unten das unzerstörbare **Grundgestein** (Wunsch D15; die Landschaftskarten sind dafür 16 m tiefer). Gleicher Startwert = gleiche Schichten.
- **Graben und Funde:** Wesen graben mit der Hand, einem Stab (Grabstock) oder einem Stein. Weicher Boden geht schnell, Fels braucht ein hartes Werkzeug. Was abgegraben wird, liegt als Haufen daneben – keine Menge entsteht doppelt oder verschwindet. Beim Graben kommen **Funde** zutage: Feuerstein, Fossilien, Malachit, gediegenes Kupfer, Ocker, Zinnerz, Goldkörner.
- **3 Blöcke tief (Wunsch D16):** Ein Wesen gräbt höchstens 3 Blöcke unter sich. Tiefer kommt es nur über **Treppen** (Leitern kommen mit Alpha 1.8, Fahrstühle mit 1.18).
- **Tragen und Bauen:** Schüttgut aus einem Haufen tragen (bis 3,5 kg mit beiden Händen), abladen und zu festen Blöcken **verdichten** – so entsteht eine Wand aus Erde.
- **Was hält und was fällt:** Sand und Kies rutschen, bis der Hang flach genug ist. Decken aus Erde tragen über einem Gang nur kurz (Erde 2 Blöcke breit, Ton 4), Sand gar nicht – ein **Holzstab als Stütze** hält sie. Wer unter einer einstürzenden Decke steht, wird verletzt.
- **Wasser folgt dem Gelände:** Gruben am See laufen voll, zugeschüttete Gewässer werden Land; auf der Insel wird ein Graben am Strand Teil des Meers, ein Wall Land. Grenze, gekennzeichnet: Gänge unter festem Boden bleiben trocken.
- **Wege:** Nach jedem Graben und Bauen planen die Wesen neu. Durch eine 0,5 m schmale Lücke passt ein Wesen, ein großer Körper nicht. Tunnel sind noch nicht begehbar (kommt mit der Leiter, Alpha 1.8). Auf großen Karten gibt es keine Einbahn-Fallen mehr.
- **Wesen graben von sich aus** (nur auf den Landschaftskarten): Wer eingeschlossen ist – etwa in einer Grube –, gräbt sich selbst eine Treppe hinaus, auch hungrig. Wer bauen möchte und keinen Stein kennt, gräbt Erde aus einer flachen Grube und stampft daraus eine Wand.
- **Göttermenü:** Blöcke im Spiel nur als göttlicher Eingriff („Block entfernen“, „Block setzen“); die Wesen sehen ihn. Die freie Bearbeitung der Weltvorschau heißt jetzt **Entwicklermodus**.
- **Was ist das für ein Block?** Zeigt man mit der Maus auf einen Block, steht da Material, Härte, Gewicht und wie weit er schon abgegraben ist; Balken über den Blöcken zeigen den Arbeitsfortschritt.
- **Unverändert:** Die Karte „Lichtung“ verhält sich genau wie in Alpha 1.3 (Prüfsummen gleich). Alte Spielstände laden so, wie sie gespeichert wurden – auch mit ihrem alten Gelände.
- **Bekannt und offen:** Die Wesen verhungern noch nach einigen Spieltagen (Nahrung wächst erst mit Alpha 1.5 nach). Tunnel begehbar und Leitern: Alpha 1.8. Auf einer Grafikkarte und unter Windows ist nichts davon ausprobiert – bitte testen.

**Neu in Alpha 1.3** (Modelle und Grenzen: `docs/climate.md`, Nachweise: `docs/plan_alpha_1_3.md`, Bilder: `docs/bilder/alpha13_*.png`):
- **Kalender und Jahreszeiten:** Das Jahr hat vier Jahreszeiten zu je 8 Spieltagen. Die Sonne steht je nach Jahreszeit höher oder tiefer, die Tage sind im Sommer lang und im Winter kurz – das ändert, wie viel Licht die Wesen bekommen.
- **Mond und Sterne:** Der Mond läuft in 8 Spieltagen um und zeigt seine Phasen; nachts gibt es einen Sternenhimmel mit 13 Sternbildern, der sich über die Nacht und das Jahr dreht. Jede Welt hat ihren eigenen Himmel.
- **Temperatur und Wetter:** Luft, Boden und Gewässer haben eine Temperatur (Jahreszeit, Tageszeit, Wolken, Höhe, Gewässernähe). Es gibt Wolken, Regen, Schnee, Gewitter mit Blitz und Wind. Kälte bremst den Stoffwechsel und die Photosynthese der Wesen.
- **Wasserkreislauf:** Regen füllt den Boden, Quellwasser speist Bäche und Seen, Wasser verdunstet, im Winter bleibt Schnee liegen. Jede Menge ist gebucht.
- **Wesen nehmen den Himmel wahr:** hell und dunkel, Regen, Kälte, Mond. Daraus bilden sie eigene Vermutungen („auf dunkle Wolken folgt Regen“) – ein Kalender ist ihnen nicht vorgegeben.
- **Zeitraffer:** Taste **T** schaltet 1× → 2× → 5× → 10×. Gerechnet werden dieselben Schritte, nur mehr je Bild – nichts wird ungenauer.
- **Karte „Insel“:** eine Insel mitten im Meer (192 × 192 m), damit die Welt nicht abgeschnitten wirkt. Das Meer hebt und senkt sich mit dem Mond: bei Ebbe fällt der Strand trocken, bei Flut laufen die Buchten voll.
- **Schneller trotz Klima:** Im 10-Minuten-Dauerlauf der Standardkarte braucht ein Rechentakt in den Lieferläufen Ø 7,5 ms (Ziel der Roadmap: 8 ms) – obwohl jetzt Wetter, Wasserkreislauf und Himmel mitrechnen. Der Arbeitsrechner schwankt stark: am Nachmittag desselben Tages waren es 11,6 ms, der Stand von Alpha 1.2 brauchte zu der Zeit 13,5 ms. Wasser wird wieder blau gezeichnet (war seit 1.2 grau).
- **Unverändert:** Die Karte „Lichtung“ läuft ohne Jahreszeiten genau wie in Alpha 1.2 (für Vergleiche; als „Lichtung im Jahreslauf“ gibt es sie auch mit). Alte Spielstände laden so, wie sie gespeichert wurden.
- **Bekannt und offen:** Die Wesen verhungern nach einigen Spieltagen, weil noch keine Nahrung nachwächst (kommt mit Alpha 1.5). Wesen haben keinen Wasserhaushalt, Gewässer frieren nicht zu, die Wesen kennen das Meer nicht (keine Boote). Auf einer Grafikkarte und unter Windows ist nichts davon ausprobiert – bitte testen.

**Neu in Alpha 1.2:**
- **Große Landschaften zur Wahl:** Im Neues-Spiel-Dialog stehen neben der „Lichtung“ (unverändert, 32 × 32 m) die Standardkarte **„Weite Landschaft“** (144 × 144 m, 48 m hoch = 20,25-fache Fläche), **„Waldtal“**, **„Seenland“** und **„Hügelland“** – mit Höhenzügen, Tälern, Seen, Bächen und den fünf Biomen der Datenbasis (Wald, Wiese, Berg, Seeufer, Pilzwald). Der Dialog zeigt Größe und eine farbige Vorschau für den eingegebenen Startwert. Dazu die Messvorlage „Tal 256 m“ (lange Ladezeit).
- **Chunk-Streaming:** Nur die Umgebung von Kamera und Wesen ist geladen; Erzeugung und Netze entstehen im Hintergrund. Ungeladene Gegenden sind nie Luft (Säulenprofil), Änderungen gehen beim Entladen nicht verloren, der Spielstand enthält nur geänderte Bereiche.
- **Fernsicht und Übersichtskarte:** Die Landschaft ist bis 192 m sichtbar (Höhenfeld ohne Kollision). **Taste M** öffnet die Übersichtskarte (Biomfarben, Wasser, Lebensbaum, Wesen; Klick setzt die Kamera). Die Leistungsanzeige zeigt geladene Chunks, Fernsicht und Simulationszonen.
- **Wesen in der großen Welt:** hierarchische Wegsuche über weite Strecken, Erkundungswissen (Wesen kennen nur, was sie gesehen oder gehört haben, und planen nur darüber), Simulationszonen A/B/C (fern der Kamera denkt ein Wesen seltener, Körper und Bilanz laufen überall weiter – nichts verschwindet). Wasser ist ein Modul im Simulationspfad.
- **Leistungsprobe (Startbildschirm):** Messszene mit fester Kamerafahrt; Bericht `benchmark_report.txt` mit Bildzeit, Grafikkarte und Simulation getrennt. Blockgröße 0,25 m ist gemessen und bleibt experimentell (nur in der Messszene), Standard bleibt 0,50 m.
- **Lichtung unverändert:** Die kleine Karte läuft bitgleich wie in Alpha 1.1 (Zustandsprüfsummen identisch). Spielstände aus Alpha 1.1 und älter laden weiter.
- **Windows-Build** (experimentell): `Pflanzenwesen_alpha-1.2_windows.zip` – unter Windows **nicht verifiziert**.

*Stand davor:* Alpha 1.1 – Fundament (28.11.2026).

**Aus Alpha 1.1:**
- **Neues Spiel mit Kartenwahl:** Der Startbildschirm fragt nach Karte und Startwert. Vorhanden ist „Lichtung (klein, wie v0.6)“ – die bisherige Welt. Größere Karten kommen mit Alpha 1.2; die Technik dafür (Kartenvorlagen in `data/maps/`, keine feste Kartengröße im Code) steht.
- **Module:** Jedes Teilsystem (Leben, Geist, Soziales, Technik, Arbeit, Göttermenü …) ist ein Modul mit eigener Zeitmessung und eigenem Speicherabschnitt. Neue Systeme (Klima, Ökologie, Feuer) werden künftig ergänzt, ohne bestehende umzubauen. Die Leistungsanzeige zeigt die Zeit je Modul.
- **Speicherformat 6:** Spielstände aus v0.6.1 und älter werden beim Laden umgestellt, das Original wird vorher gesichert. Ab jetzt bleiben Spielstände über Alpha-Versionen hinweg ladbar (jedes Modul hebt seinen Abschnitt selbst an).
- **Keine Verhaltensänderung:** Dieselbe Welt mit demselben Startwert läuft nach dem Umbau bitgleich wie in v0.6.1 (`docs/plan_alpha_1_1.md` Abschnitt 4).
- **Vermessung:** `docs/world_expansion.md` – was die heutige Welt kostet und was daraus für große Karten folgt.
- **Windows-Build** (experimentell): `Pflanzenwesen_alpha-1.1_windows.zip` – unter Windows noch **nicht verifiziert**.

*Stand vor Alpha 1.1:* 0.6.1-prototype – Prompts 1 bis 6B.

Spielbar ist eine **erste Lebenssimulation**: kleine Voxelwelt, Lebensbaum mit Wurzelbeet, genau 50 Pflanzenwesen, endliche Nahrung, Tag und Nacht. Die Wesen nehmen ihre Umgebung wahr, suchen Nahrung, gehen hin, greifen, essen, gewinnen Energie über ihre Blätter, verbrauchen Energie und Nährstoffe, reagieren auf Verletzungen und können sterben. Du kannst beobachten, einzelne Wesen untersuchen, pausieren, speichern und laden sowie im Entwicklermodus Körperveränderungen testen.

**Neu in 0.6.1 (Prompt 6B):**
- **Werkzeug- und Materialkette:** Ein Wesen bindet einen Hammer aus vorhandenem Holzstiel, Steinkopf und Fasern, nimmt **genau diesen Hammer** (eigene ID, keine Kopie) in die Hand, zerschlägt damit einen Stein (oder verformt Kupfer), sammelt die tatsächlich entstandenen Bruchstücke, trägt sie (schwere oder breite mit beiden Händen) und **lagert** sie in einem realen Lagerplatz ein, **verbaut** sie in einer Steinreihe (einfaches Einzelbauwerk) oder legt Kupfer in einen Tiegel, **schmilzt** es im Testofen und gießt es. Masse, Material und Wärme bleiben erhalten; Ungeeignetes (z. B. Holz zum Schmelzen) wird mit Grund abgewiesen. Gemeinsames Siedlungsbauen ist **nicht** umgesetzt (Prompt 9). `docs/work_chains.md`
- **Arbeitsanimationen aus der Handlung:** Anlauf, Greifen/Bücken, Tragen (eine/zwei Hände), Ablegen, Einsetzen, Hämmern (Ausholen → Kontakt → Rückkehr), Zusammenfügen (auch einarmig), Erhitzen bedienen, vorsichtiges Gießen. Gelenkwinkel aus Körperproportionen und Werkzeuglänge; der Hammerkopf trifft das Ziel sichtbar (≈ 2 cm), jeder Schlag zählt genau einmal; gehaltene Gegenstände sitzen am Griffpunkt der Hand. Graben/Verdichten sind vorbereitet, aber abgewiesen. `docs/animations.md`
- **Aus eigenem Bedarf:** Wesen beginnen Arbeitsketten aus eigenem Wissen (eigene Baustelle, lose eigene Stücke + Lager, bekanntes Gießen; wer schon selbst gebaut hat, beginnt eher eine neue Steinreihe). Hunger oder Gefahr pausieren die Kette. Nach einer gescheiterten Kette kann ein Modell (Ollama, Anfrageart `work`) einen Ablauf **vorschlagen** – nur als geprüfte Option, ausgeführt nur über Spielhandlungen.
- **Testszene Werkzeugkette (Testbereich):** ein Testwesen, Material, Lager, Baustelle, Testofen; drei Ketten und sieben Fehlerfälle (fehlendes Material, blockierter Weg, fehlender Arm, zu schwer, Unterbrechung, ungeeignetes Schmelzgut, fehlende Wärmequelle) per Knopf; Wesenfenster-Abschnitt **ARBEIT** (Ziel, Handlung, Werkzeug-ID, Zielobjekt, getragene Masse, Fortschritt, Abbruchgrund).
- **Excel-Abgleich:** dokumentierte Importkonfiguration `design/import_config/datenbasis_korrekturen.json` (Kupfer-/Wasser-Verweis, MAT_Erde/Gras/Holz, Voxelgröße, Fortpflanzung, Setzling-Ernährung); Erfindungskatalog aus `Erfindungen_Echt_nach_Kategorien.xlsx` (5.862 Zeilen → 2.785 Einträge, Stufe nur Metadatum, Effekte nie angewendet, kein Startwissen); strukturierte Definitionen der tatsächlich umgesetzten Verfahren in `data/config/inventions_activated.json`. Berichte: `reports/import_report.md`, `reports/inventions_real_import_report.md`.
- Speicherformat 5 (Lager, Bauwerke, Arbeitsketten, zweihändiges Halten) mit Migration aus v0.6.0 und älter.

**Plan: Alpha 1.1, 1.2, … – `docs/ROADMAP_ALPHA.md`** (Entscheidungen des Nutzers vom 25.11.2026, Reihenfolge Alpha 1.1–1.23, Zielarchitektur für große Welten und Weltkarten, lebendige Welt). Alpha 1.1 – Fundament ist geliefert (28.11.2026), **Alpha 1.2 – Große Welt I** (04.12.2026). Danach ist der Dauerlauf angehalten (D10); die nächste Version legt der Nutzer fest (laut Plan Alpha 1.3 – Zeit, Himmel und Klima).

**Leitlinie „Steinzeit → Zukunft“ (Designdokument, kein Spielinhalt, 25.11.2026):** `design/Leitlinie_Steinzeit_bis_Zukunft.xlsx` – 24 Zeitalter, 2.680 Erfindungen mit physikalischer Kette (Material → Verfahren → Energie/Temperatur → Funktion), Vorläufern und Spielstand (heute / ab welchem Prompt / Lücke); kein Technologiebaum, keine Boni. Erzeugt aus `design/leitlinie/*.txt` mit `python3 tools/build_leitlinie.py`. Details und offene Entscheidungen: `docs/leitlinie.md`.

**Aus 0.6.0 (Prompt 6):**
- **Gegenstände benutzen und Versuche:** Wesen untersuchen wahrgenommene Gegenstände, nehmen sie in die Hand, schlagen damit, verformen Kupfer und verbinden Holzstiel und Steinkopf mit Pflanzenfasern. Was dabei herauskommt, folgt nur aus Material, Geometrie, Energie und Körper; Namen haben keine Wirkung. Verbindungen können bei Überlast brechen, heiße Gegenstände verbrennen die Hand. Versuche sind begrenzt (Neugier, Hunger, Risiko, Zeitbudget). Es gibt **keinen Technologiebaum** und keine Garantie einer Entdeckung.
- **Praktisches Wissen:** jedes Wesen für sich, mit den Stufen *gehört < zugesehen < versucht < erfolgreich*, mit Herkunft, Sicherheit und Versionen. Wesen erklären Verfahren, führen sie vor, sehen zu und üben. Unterricht überträgt Information, keine Praxiserfahrung. Wissen geht beim Tod nicht auf andere über.
- **Testwerkstatt (Testbereich):** 2 Testwesen mit Testausrüstung (Steine, Stiele, Fasern, Kupferproben, Keramiktiegel, Form, extern versorgte Testheizung). 6 Versuche lassen sich gezielt auslösen, darunter Kupfer schmelzen und gießen. Ein Beobachtungslauf zeigt eigenständiges Verhalten. Im normalen Spiel gibt es keine Testausrüstung; Material (jetzt auch Fasern und Stäbe) kommt nur über das Göttermenü.
- **Ansichten:** Versuch/Gegenstand (**E**) und Wissen (**W**). Die Spielerdiagnose mit exakten Werten ist von der Wahrnehmung des Wesens getrennt. Modellvorschläge (Ollama) sind nur **ungeprüfte Hypothesen**; mit echtem Ollama ist auch das **nicht verifiziert**.
- Speicherformat 4 mit Migration aus v0.5.x (und weiter aus v0.4.0/v0.3.0).

**Aus 0.5.0 (Prompt 5):**
- **Ollama-Anbindung (optional, Vorgabe: aus):** Einzelne Wesen fragen bei ausgewählten Anlässen (wiederholtes Scheitern, auffälliges Ereignis, knappe Wahl, widersprüchliche Erfahrungen, Gesprächsgelegenheit) ein lokales Sprachmodell nach einem Vorschlag. Jede Antwort wird in 7 Stufen geprüft; ein Plan ist nur eine Option im einzigen Entscheider und jeder Schritt wird vor der Ausführung neu geprüft. Die Welt läuft vollständig ohne Ollama. **Mit einem echten Ollama-Modell ist das noch nicht verifiziert** (im Entwicklungsarbeitsbereich nicht erreichbar) – Einrichtung und Live-Test: `docs/ollama_setup.md`.
- **Gespräche:** Wesen weisen einander auf bekannte Nahrung hin, erzählen eigene Erlebnisse, äußern unsichere Vermutungen, bitten oder bieten an – auch ohne Ollama. Gehörtes bleibt **Hörensagen** mit Herkunft und Vertrauen, bis das Wesen es selbst prüft (bestätigt / veraltet / Fehler / widersprochen). Weitererzählen derselben Quelle zählt nicht als unabhängige Bestätigung. Strategische Täuschung ist nicht implementiert.
- **KI-Panel (Taste K)** und **Gesprächsansicht (Taste C)**; Wesenfenster mit Abschnitten MODELLVORSCHLAG und HÖRENSAGEN. Speicherformat 3 mit Migration aus v0.4.0 und v0.3.0.

**Aus 0.4.0:**
- **Individuen:** Jedes Wesen hat eine eigene Persönlichkeit (Neugier, Geselligkeit, Hilfsbereitschaft, Vorsicht, Beharrlichkeit), eigene Erinnerungen an selbst Beobachtetes, überprüfbare Vermutungen und gerichtete Beziehungen.
- **Soziales:** Wesen bitten um Nahrung, teilen oder lehnen ab.
- **Göttermenü:** Du kannst Nahrung schenken, Material platzieren und Verletzungen heilen, auch gezielt als Reaktion auf eine beobachtete Handlung. Jedes Wesen, das den Eingriff sieht, deutet ihn nach seinen eigenen Erfahrungen. Ein einzelnes Geschenk erzeugt keine Gewissheit, und ausbleibende Bestätigung schwächt Erwartungen wieder ab.

Noch **nicht** enthalten: freie Sprache (nur strukturierte Mitteilungen), strategische Täuschung, Technologiebaum, Feuer und selbst gebaute Öfen (nur Testofen), Erz und Legierungen, Graben/Abbau aus dem Gelände, weitere Werkzeugarten außer Schlagen, gemeinsames Bauen/Siedlungen, Schrift/Bücher, Religion, Fortpflanzung, Tiere, Landwirtschaft, Gesellschaft.

| Bereich (Startbildschirm) | Inhalt |
|---|---|
| **Neues Spiel** | Dialog: Karte (Lichtung, Weite Landschaft, Insel, Waldtal, Seenland, Hügelland, Lichtung im Jahreslauf, Tal 256 m) und Startwert wählen, mit Größe und Vorschau; dann Lebenssimulation mit 50 Wesen (siehe unten) |
| **Leistungsprobe (Messszene)** | Alpha 1.2: feste Kamerafahrt über große Karten, Bericht mit Bildzeit und Simulationszeit getrennt (`benchmark_report.txt`) |
| **Fortsetzen / Laden** | letzten Spielstand laden (`user://saves/spielstand.json`) |
| **Physiklabor** | Fall, Wärme, Schmelzen/Erstarren von Kupfer, Bruch, Teilen/Zusammenführen, Massen- und Energieerhaltung |
| **Weltvorschau** | Bearbeitbare Voxelwelt 64×32×64 Zellen, Wasser, abbrechende Teile, Lebensbaum mit Wurzeln und Wurzelbeet, Pflanzen, Pilze |
| **Kreaturenvorschau** | Pflanzenwesen erzeugen und variieren, Unterarm entfernen, Holz-/Kupferprothese, Blätter, Animationen, Speichern/Laden, 10 Varianten, 50-Figuren-Leistungstest |
| **Geistlabor (Testbereich)** | kontrollierte Versuche A–G (Erfahrung, Hilfe, verdecktes Ereignis, Belohnung, Widerspruch, Ähnlichkeit, Speichern) – Ereignisse werden dort gezielt ausgelöst |
| **Testwerkstatt (Testbereich)** | 2 Testwesen, Testausrüstung, 6 gezielt auslösbare Versuche (Stein als Werkzeug, Verbinden, Werkzeug testen, Kupfer verformen, Schmelzen und Gießen, Vorführen/Üben), Beobachtungslauf; eigener Spielstand (`docs/experimentation.md`) |
| **Testszene Werkzeugkette (Testbereich)** | 1 Testwesen, Material, Lager, Baustelle, Testofen; Ketten lagern / bauen / schmelzen und 7 Fehlerfälle per Knopf, Beobachtungslauf; eigener Spielstand (`docs/work_chains.md`) |

## Voraussetzungen
- **Godot 4** Standard (GDScript, nicht .NET). Geprüft mit **4.7.2** und **4.5**.
- Zum Spielen: nichts weiter. Python wird nur für den Excel-Import gebraucht (Entwicklungswerkzeug).

## Starten
1. ZIP entpacken, z. B. nach `C:\Pflanzenwesen\`.
2. Godot → **Importieren** → `project.godot` wählen → **Importieren und bearbeiten**.
3. **F5** startet den Startbildschirm. **Neues Spiel** startet die Lebenssimulation; die drei Vorschaubereiche sind weiter erreichbar. Jeder Bereich hat oben links einen Knopf zurück zum Startbildschirm.

## Bedienung

**Überall (Kamera):** rechte Maustaste ziehen = drehen · mittlere Maustaste oder Umschalt + rechts = verschieben · Mausrad = zoomen · W A S D / Q E = bewegen.

**Lebenssimulation (Neues Spiel / Fortsetzen)**
| Eingabe | Wirkung |
|---|---|
| Linksklick auf ein Wesen oder Eintrag in der Liste links | Wesen untersuchen (Fenster rechts, farbig getrennt: WELTFAKT – Körper, Energie, Gesundheit, Persönlichkeit; ENTSCHEIDUNG – Zustand, Bewertungsbeiträge, Ziel, Handlung; BEOBACHTUNG – sichtbare Wesen, Bitten; ERINNERUNG; VERMUTUNG – Überzeugungen mit Konfidenz und Belegen, Beziehungen, wahrgenommene Eingriffe) |
| **G** / „Göttermenü“ | Nahrung schenken, Material platzieren, Verletzung heilen; optional als Reaktion auf ein ausgewähltes Ereignis; Vorschau vor der Ausführung (`docs/god_interactions.md`) |
| **K** / „KI“ | KI-Panel: ein/aus, Adresse, installierte Modelle, Modellwahl, Verbindungstest, ECHT/SIMULIERT/AUS, Warteschlange, Antwortzeiten, Fehlerquote, Protokoll (`docs/ai_integration.md`) |
| **C** / „Gespräche“ | letzte Äußerungen mit Quelle, Sicherheit, Herkunft (lokal/Ollama/SIMULIERT) und Prüfstatus beim Zuhörer (`docs/communication.md`) |
| **V** / „Vergleich“ | zwei Wesen nebeneinander (A merken, B = ausgewählt), inkl. gerichteter Beziehung A→B und B→A |
| **E** / „Versuche“ | Versuchsansicht: Protokolle des ausgewählten Wesens (Frage, Erwartung, Schritte, Aufwand, Ergebnis), dazu der angeklickte Gegenstand mit Bauteilen, Verbindungen und funktionaler Bewertung (`docs/experimentation.md`, `docs/tools_and_construction.md`) |
| **W** / „Wissen“ | Wissensansicht: Verfahren mit Stufe, Herkunft, Sicherheit, Versionen; Hypothesen; bekannte Gegenstände (`docs/practical_knowledge.md`) |
| Linksklick auf einen Gegenstand | Gegenstand auswählen (Versuchsansicht) |
| **F** | Kamera zum ausgewählten Wesen |
| **Leertaste** | Pause / Weiter (Kamera und Oberfläche bleiben bedienbar) |
| **T** / „Zeitraffer“ | Zeitraffer 1× → 2× → 5× → 10× (gleiche Rechenschritte, nur mehr je Bild; `docs/climate.md` Abschnitt 12) |
| **F5** / „Speichern“ | Spielstand speichern (vorheriger bleibt als `.bak`) |
| **F9** / „Laden“ | gespeicherten Stand laden |
| „Entwicklermodus“ | rot markiertes Testfeld: Unterarm entfernen, Holz-/Kupferprothese, Bein verletzen, Blatt entfernen, Wesen töten, Verhalten anhalten, TESTOPTION Nahrung nachfüllen, **KI: Plan/Gespräch für das ausgewählte Wesen anfragen (Test)** |
| „◀ Menü“ | zurück zum Startbildschirm |

Unten: Ereignisse (Häkchen „nur ausgewähltes Wesen“), unten rechts: Leistung. Ausführlich: `docs/life_simulation.md`.

**Weltvorschau**
| Eingabe | Wirkung |
|---|---|
| **1** / Knopf „Entfernen“ | Linksklick entfernt die getroffene Zelle |
| **2** / „Hinzufügen“ | Linksklick setzt eine Zelle aus dem gewählten Material auf die getroffene Fläche |
| **3** / „Auswählen“ | Linksklick zeigt Typ, Material, Zellmasse, Bodenhöhe und Wassertiefe |
| Material-Auswahl | Erde, Gras, Stein, Holz, Pflanzenfaser, Kupfer, Wurzelbeet |
| **R** / „Zurücksetzen“ | Welt mit demselben Startwert neu erzeugen |
| Startwert + „Erzeugen“ | Welt mit anderem Startwert |
| Leertaste | Pause (Wasser, Bruchstücke) |

Gelbe Markierung = Zelle unter der Maus. Wird eine Stütze unter einem kleinen Überhang entfernt, fällt der nicht verankerte Teil als Bruchstück herunter.

**Kreaturenvorschau**
- Ansicht: **Einzeln**, **10 Varianten**, **50 Figuren (Test)**. Startwert eingeben + „Erzeugen“ oder „Zufall“.
- Regler: Größe, Rumpfproportion, Arm- und Beinlänge (beim Loslassen wird neu erzeugt); Körperfarbe (Excel F001/F002/F005); Blattform.
- Körperveränderungen: Seite wählen → „Unterarm entfernen“; Prothesenmaterial (Holz/Kupfer) → „Anbringen“; „Blatt +“/„Blatt −“; „Körper zurücksetzen“.
- Animation: Ruhe, Gehen, Greifen, Zum Mund; Arbeitsposen als Vorführung (Schlagen, Einsetzen, Ablegen 2H, Verbinden, Verbinden 1H, Gießen; Graben wird abgewiesen). Fehlt die Hand auf der gewählten Seite, nimmt das Wesen die andere Hand oder lehnt verständlich ab.
- „Speichern“/„Laden“: Körperkonfiguration im Benutzerdatenordner (`user://creature_configs/kreatur.json`).
- Rechts: alle Körperteile mit Masse, Modell- und Voxelvolumen, Material, Status; Gesamtmasse.

**Physiklabor:** siehe Hinweise im Labor (Tasten 0–4 Stationen, Leertaste Pause, R Zurücksetzen, F Falschfarbe).

## Excel-Import (Entwicklungswerkzeug)
```
python -m pip install -r tools/requirements.txt
python tools/import_definitions.py            # nur prüfen, Unterschiede melden
python tools/import_definitions.py --write    # prüfen und data/generated/excel/ schreiben (wendet design/import_config/datenbasis_korrekturen.json an)
python tools/import_inventions_real.py --write   # Erfindungskatalog (echte Namen) → data/generated/ideas/inventions_real_catalog.json
```
Berichte: `reports/import_report.md` (mit Abschnitt „Importkonfiguration“), `reports/inventions_real_import_report.md`. Zuordnung und Unklarheiten: `docs/excel_mapping.md`, `docs/inventions_catalog.md`.
Die Excel liegt unter `design/` und wird nie verändert.

## Tests
```
godot --headless --path . -s res://tests/run_tests.gd               # alle Godot-Prüfungen inkl. 10-Minuten-Dauerlauf (≈ 2 min)
godot --headless --path . -s res://tests/run_tests.gd -- --quick    # Dauerlauf nur 60 s
godot --headless --path . -s res://tools/run_life_tests.gd -- 0     # nur Lebenssimulation, ohne Dauerlauf
godot --headless --path . -s res://tools/run_mind_tests.gd          # nur Geist/Soziales/Göttermenü/Migration (Szenarien A–G über 3 Startwerte)
godot --headless --path . -s res://tools/run_ai_tests.gd            # nur KI/Gespräche/Hörensagen/Format 3 – SIMULIERTER Testdienst, kein Ollama
godot --headless --path . -s res://tools/run_tech_tests.gd -- [--quick] [--only=_t07]   # nur Technik-Abnahmetests (1)–(15) + Werkstattbeobachtung
godot --headless --path . -s res://tests/run_tests.gd -- --nur-werkstatt-szene   # nur Szenentest der Testwerkstatt
godot --headless --path . -s res://tools/run_work_tests.gd -- [--quick] [--only=_t03]   # nur Arbeitsketten/Arbeitsposen (Prompt 6B)
godot --headless --path . -s res://tests/run_tests.gd -- --nur-werkzeugkette-szene   # nur Szenentest der Testszene Werkzeugkette
godot --headless --path . -s res://tools/probe_work_chain.gd -- --goal=lagern|bauen|schmelzen [--case=weg] [--auto]   # Kette mit Verlauf protokollieren
godot --headless --path . -s res://tools/ollama_live_test.gd -- --model=NAME [--minutes=3] [--unterbrechung]   # ECHTER Ollama-Live-Test (eigener Rechner)
godot --headless --path . -s res://tools/run_module_tests.gd -- [--only=_t09]   # nur Alpha 1.1: Module, Kartenvorlagen, Speicherformat 6, Migration 5 → 6
godot --headless --path . -s res://tools/benchmark_world.gd -- [--map=lichtung] [--secs=120]   # Vermessung: Welt, Zeit je Modul, Speicher → user://benchmark_report.txt
godot --headless --path . -s res://tools/state_hash.gd -- 120 [spiel|werkstatt|kette]   # Zustandsprüfsummen für Vorher-/Nachher-Vergleiche
python -m unittest discover -s tools/tests -v                         # 39 Python-Prüfungen (Importer, Erfindungskataloge, Versionsvergleich, Leitlinie)
godot --headless --path . -s res://tools/scene_smoke.gd              # alle 6 Szenen + Testwerkstatt je 240 Bilder starten
godot --headless --path . -s res://tools/smoke_life.gd -- 120        # Lebenssimulation 120 s ohne Grafik, mit Zwischenständen
```
Ergebnisse und Messwerte: `docs/test_results.md`, Protokolle in `docs/test_reports/`.

## Dokumentation
- `docs/HANDOVER.md` – **zuerst lesen** bei Weiterentwicklung: Stand, feste Regeln, Ablauf je Prompt, Schutz vor Verlust (Git, `tools/compare_versions.py`)
- `docs/ROADMAP_ALPHA.md` – Plan Alpha 1.1 – 1.23, Entscheidungen, Zielarchitektur, Status je Version
- `docs/plan_alpha_1_1.md` – Alpha 1.1: Bestandsprüfung, Entscheidungen, Aufgabenliste mit Nachweis, offene Punkte
- `docs/world_expansion.md` – Vermessung der Welt, Engpässe, Folgerungen für große Karten
- `docs/progress_audit.md` – Bestandsprüfung vor Prompt 6 (Code und Tests, nicht Doku) und Stand danach
- `docs/work_chains.md` – Arbeitsketten (Prompt 6B): Hammer → Schlag → Bruchstücke → Lager/Baustelle/Testofen, Hände, Autonomie, Modellvorschläge, Testszene, Fehlerfälle
- `docs/animations.md` – vorhandene und fehlende Animationen, Arbeitsposen, Kontaktgeometrie
- `docs/experimentation.md` – Versuche: Protokoll, Vorgänge, Bearbeiten, Heizen und Gießen, Begrenzung, Modellvorschläge, Testwerkstatt
- `docs/tools_and_construction.md` – Greifen, Schlagmodell, Verbindungen, Bruch, funktionale Bewertung, Modelle
- `docs/practical_knowledge.md` – Verfahrenswissen, Stufen, Unterricht, Tod, Unterricht beobachten
- `docs/ollama_setup.md` – Ollama einrichten (GTX 1660 Ti / RTX 3080), Modellwahl, Verbindungstest, Live-Test, Meldungen
- `docs/ai_integration.md` – KI-Anbindung: Bausteine, Anlässe, Einstellungen, Kontext, 7 Prüfstufen, Ausfallverhalten, Diagnose
- `docs/communication.md` – Gespräche, Hörensagen, Prüfstatus, Vertrauen
- `docs/mind_and_learning.md` – Persönlichkeit, Beobachtung, Erinnerung, Lernmodell, Beziehungen, Entscheidungen, Grenzen kausalen Schließens
- `docs/god_interactions.md` – Göttermenü: Bedienung, Prüfungen, Bilanz, Deutung durch Wesen
- `docs/inventions_catalog.md` – Erfindungskataloge aus beiden Erfindungs-Excels (nichts aktiv) und aktivierte Definitionen
- `docs/life_simulation.md` – Lebenssimulation: Handlungen, Körper, Stoffwechsel, Licht, Wahrnehmung, Verhalten, Navigation, Bedienung
- `docs/save_format.md` – Spielstand: Inhalt, Schreiben/Laden, Ladeverhalten, Definitionsänderungen, Migrationen
- `docs/test_results.md` – tatsächlich ausgeführte Prüfungen, Dauerlauf, Leistungsmessung
- `docs/architecture.md` – Systeme, Datenfluss, Zuständigkeiten, Ordnerstruktur
- `docs/physics_model.md` – Gleichungen, Einheiten, Modellgrenzen, Quellen (Labor, Welt, Wasser, Abstützung, Körpermassen)
- `docs/implementation_status.md` – Funktionsstand, ausgeführte Prüfungen, offene Punkte, manuelle Prüfschritte
- `docs/excel_mapping.md` – Excel-Blätter, Zuordnung, Fehler, Annahmen
- `CHANGELOG.md`
