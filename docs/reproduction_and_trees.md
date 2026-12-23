# Lebensbaum, Nachwuchs und Gründung weiterer Bäume (Alpha 1.6)

Fachdokument zu `scripts/biology/life_tree.gd` (Baum-Datensatz), `root_bed.gd` (Wurzelbeet), `development_system.gd`
(Entwicklung der Keimlinge), `reproduction_system.gd` (Start und Freigabe), `tree_founding.gd` (Gründungsprojekte),
`lineage_registry.gd` (Abstammung, `docs/lineage.md`), `tree_feeding.gd` (Versorgungstendenz), Modul
`scripts/modules/life_tree_module.gd` (`bio.tree`), Anzeige `scripts/world/tree_views.gd`, Baumfenster
`scripts/ui/tree_inspector.gd` (Taste B). Werte: `data/config/life_tree.json` (Spielwerte, Annahmen – `unverified`).
Plan: `docs/plan_alpha_1_6.md`. Tests: `tests/test_life_tree.gd` (`tools/run_tree_tests.gd`).

**Ein dokumentiertes Spielmodell, keine reale Genetik oder Baumphysiologie** (Prompt 7 §3).

## 1. Wo es wirkt (Plan L1)

Nur im Ökosystem-Profil „kreislauf“ („Lichtung im Jahreslauf“, Landschaftskarten, Insel). Auf der „Lichtung“ (Profil
„statisch“) bleibt der Lebensbaum ein Weltobjekt wie bis Alpha 1.5.1 – kein Wurzelbeet, kein Nachwuchs; das Modul
schreibt nur `{"tree_on": false}` (Gleichheitsnachweis über die Prüfsummen).

## 2. Ressourcen des Baums (Plan L2, Prompt 7 §6)

Der Baum hat einen **Vorrat** für den Nachwuchs: Biomasse [kg Trockenmasse] und Stickstoff [kg]. Je Spielstunde:

| Fluss | Regel | Buchung |
|---|---|---|
| Licht | die Krone (Fläche = Spalten im Kronenschatten) bindet wie eine Pflanze: Lichtnutzung 0,0025 kg/MJ × Strahlung (aus dem Ökosystem) × Kronenfläche × Temperatur- und Wasserfaktor; nur 25 % davon gehen in den Vorrat, der Rest erhält den Baum | „gebunden“ |
| Erhaltung | 0,2 % des Vorrats je Biotag | „veratmet“ |
| Bodenstickstoff | aus den Rasterzellen im Wurzelraum (bis zum 2-fachen Kronenradius, Plan L11, Annahme) höchstens 1 % des Bodenvorrats je Biotag | Abfuhr `n_to_tree` in der Stickstoffbilanz des Ökosystems |
| Wurzelbeet | eingebrachte Biomasse (Abschnitt 3) | „eingebracht“, „Verlust“ |
| Nachwuchs | Gewebe der Keimlinge, Startenergie der Jungwesen | „freigegeben“ |

Obergrenzen des Vorrats: 40 kg Trockenmasse, 1,2 kg Stickstoff. Start: 2 kg und 0,06 kg (Anfangsbestand).

**Bilanz** (Konsistenzprüfung des Moduls): Vorrat + Gewebe in den Plätzen + Beet = Anfang + gebunden − veratmet +
eingebracht − Verlust − freigegeben (Trockenmasse; Stickstoff entsprechend mit „aus dem Boden“).

**Stickstoffkreislauf der Nahrung** (Plan L11, `NutrientReturn`): Was die Wesen essen, scheiden sie als Stickstoff am Ort
wieder aus, Verdorbenes zerfällt am Lagerort. Buchung: Vorrat „Stickstoff in geernteter Nahrung“ = geerntet − ins Beet
gegeben − zurückgegeben; je Spielstunde kehrt der gegessene bzw. verdorbene Anteil in den Boden zurück (`n_returned` in der
Stickstoffbilanz des Ökosystems), nie mehr als geerntet. Vereinfachungen: gleicher Gehalt je kg Nahrung, gleich verteilt
auf die Orte der lebenden Wesen, Fischstickstoff nicht gerechnet. Ohne diesen Rückweg blieb die Bevölkerung im ersten
Beobachtungslauf bei 6 Wesen stehen.

## 3. Wurzelbeet (Plan L3, Prompt 7 §7)

Handlung **`bring_biomass_to_bed`**: eine getragene Portion ins Beet eines nahen Baums (2,5 m vom Stamm) legen. Nur
biologische Nahrung (Excel-Nahrung N…, eigene Nahrung F…, nicht Wasser); Stein, Kupfer, Werkstücke und Prothesen werden
nie zu Biomasse. Die Portion verlässt die Nahrungsbilanz (Posten **„ins Beet“**, `ResourceLedger.to_tree_kg`) und existiert
nicht mehr – nichts wird verdoppelt. Verarbeitung: 60 s je kg Frischmasse; danach 80 % der Trockenmasse in den Vorrat,
20 % Verlust (veratmet; der Stickstoff des Verlusts geht in den Boden unter der Krone). Höchstens 8 Vorgänge zugleich.
**Ressourcenaufnahme ≠ Merkmalsaufnahme:** Merkmale aus eingebrachten Körperteilen kommen mit Alpha 1.7.

**Versorgungstendenz** (Prompt 7 §14, `TreeFeeding`): ein sattes Wesen (Hunger unter 0,3) mit Greifhand, das am Baum in
Sichtweite einen **wartenden Keimling** sieht (Entwicklung pausiert) oder einen Keimling bei knappem Vorrat, bietet die
Option `feed_tree` an: Nutzwert 0,35 × Spielraum × Hilfsbereitschaft. Ablauf: bekannte Nahrung aufnehmen (mit Absicht
„Baum“), zum Baum tragen, ins Beet legen. Kein Wissen über Fortpflanzung – nur das Sichtbare.

## 3a. Metall und Stein im Baum (Alpha 1.9, Entscheidung D23 a, `TreeMinerals`)

Kupfer, Stein und Feuerstein nimmt das Wurzelbeet an (Handlung `deposit_biological_part` mit einem Materialstück oder Göttermenü
„Metall oder Stein in den Lebensbaum geben“). Sie werden **nie Biomasse** und **nie ein Merkmal in den Genen**, sondern ein eigener
Vorrat des Baums (`life_tree.json → minerals`, höchstens 60 kg).

1. Beim Start eines Keims legt der Baum aus dem Vorrat Platten zurück: Brust, beide Arme, Stirn, beide Beine – ein Paar ganz oder
   gar nicht, höchstens 45 % der lebenden Masse des Wesens (Kupfer meist rund 4 kg).
2. Bei der Freigabe sitzen sie im Körper: dieselben Fremdteile wie beim Einbau in ein lebendes Wesen, aber dünner (12 statt 30 mm) und
   mit weniger Schutz (Faktor 0,7). Sie wiegen, bremsen, schützen und fallen anderen auf.
3. Ist der Vorrat leer, kommen wieder Wesen ohne Metall zur Welt. Mehrere Materialien: der Keim bekommt eines, nach dem Anteil am Vorrat.

Bilanz je Material: Vorrat + zurückgelegt = aufgenommen − eingebaut (geprüft beim Laden und im Audit). Alle Werte sind Annahmen.

**Zurück zum Ursprung:** Tiermerkmale verblassen ohne lebende Träger (`docs/inheritance_and_mutations.md`, Abschnitt 5). Wer von sich aus
Kupfer bringt oder Veränderte opfert, kommt mit Alpha 1.14 (D23 b–d); bis dahin macht das nur der Spieler.

## 4. Nachwuchs (Plan L4–L6, Prompt 7 §8)

1. **Voraussetzungen** (`ReproductionSystem.start_blocker`, Grund steht im Baumfenster): Bevölkerungsgrenze (lebende Wesen
   + Keimlinge < 50), Jahreszeit (Frühling bis Herbst), freier Entwicklungsplatz (3 je Baum), Vorrat (mindestens 1 kg TM,
   0,03 kg N), **Nahrung reicht** (Nahrung der Karte – Quellen, Vorräte, Fische – mindestens 120 kJ je lebendem Wesen).
2. **Platz reservieren**, **Bauplan festlegen**: Grundbauplan des Baums = Erzeugung der Startwesen mit eigenem Startwert
   (Vererbung und Mutation erst in 1.7). Zielmasse = Körpermasse des Bauplans × 0,25 (Trockenanteil), Stickstoff 3 % davon.
3. **Entwicklung** (`DevelopmentSystem`): je Spielstunde bis 0,12 kg TM je Biotag aus dem Vorrat in den Keimling; Phasen
   Keim (bis 15 %), Spross (bis 50 %), Jungwesen (bis 100 %). Fehlt Vorrat, wächst er weniger bzw. **pausiert** (Pausenstunden,
   Grund „Biomasse fehlt“ / „Stickstoff fehlt“); aufgebautes Gewebe bleibt, nichts wird negativ.
4. **Sichtbar:** der Keimling steht am späteren Freigabeort als kleines Modell seines Bauplans und wächst mit (`TreeViews`).
5. **Freigabe:** ein handlungsfähiges Jungwesen mit neuer ID, Geburtszeit, Ursprungsbaum und Generation (Abstammung),
   eigenem Bauplan, eigener Persönlichkeit (vorhandene Regeln), **leerem Erfahrungsspeicher** (keine Erinnerungen, kein
   Verfahrenswissen, keine Nahrungsorte) und der Hälfte des Energiespeichers – auch diese Energie stammt aus dem Vorrat
   (70 kJ je kg TM). Gewebe und Startenergie verlassen die Bilanz des Baums als „freigegeben“.
6. **Jugendzeit:** 4 Spieltage lang wachsen Fortbewegung und Greifen von 60 % auf 100 % (`Creature.growth`, im Spielstand nur,
   wenn unter 1). Jungwesen lernen wie alle durch eigene Erfahrung, Beobachtung und Unterricht.

Neues Spiel (D21): 3 Wesen (Startbevölkerung, Generation 0; im Dialog 1 … 50 wählbar); mehr werden es nur durch Nachwuchs.
**Gemessen** (`docs/test_results.md`): auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 16, niemand stirbt (ein Lauf).

## 5. Bevölkerungsgrenze (Plan L6, Prompt 7 §15)

Technisches Entwicklungslimit 50 (D21) (`population_limit`): beim Limit starten keine neuen Keime, laufende Entwicklungen und
alle Wesen bleiben, es werden keine Ressourcen für nicht begonnene Keime verbraucht; der Grund steht im Baumfenster.

## 6. Gründungsprojekt (Plan L7, Prompt 7 §12)

Datensatz je Projekt: ID, Standort, Ursprungsbaum, Liste der gezählten Opfer, Ressourcen (Biomasse, Stickstoff), Status,
fehlende Voraussetzungen, Ergebnisbaum, Testkennzeichen.

- **Genau 50 gültig registrierte Opfer.** Jedes Wesen zählt nur einmal und nur für ein Projekt. Normale Tode zählen nicht,
  die Aufnahme einer Leiche zählt nicht. Registriert wird nur über die **ausdrückliche Handlung `contribute_to_founding`**
  (am Standort; das Wesen stirbt mit der Ursache „Opfer (Gründungsprojekt #n)“, die Leiche bleibt) oder die **klar
  gekennzeichnete Testausführung** `LifeTreeModule.test_register` (Ereignis als Warnung, Ursache „…, Test“).
  **Kein Verhalten wählt das von sich aus** – es gibt keine Option im `DecisionSystem` und keine organisierte Opferung.
- **Standort** getrennt geprüft: auf der Karte, trocken, begehbar, mindestens 12 m zu jedem Baum.
- **Ressourcen** getrennt: mindestens 20 kg TM und 0,5 kg N, aus dem Vorrat eines Baums übertragen (`TreeFounding.transfer`,
  beim Ursprungsbaum gebucht). Die Opferzahl ersetzt nicht die materielle Bilanz.
- **50 Opfer, aber Standort oder Ressourcen fehlen:** kein Baum; das Projekt nennt, was fehlt, und verlangt keine Opfer mehr.
- **Gründung atomar** (`try_found`): einmal Ressourcen verbrauchen, genau ein neuer Baum (eigene Krone, Entwicklungsplätze,
  Modell in der Welt, Stamm als Hindernis der Wegsuche); eine zweite Ausführung erzeugt keinen weiteren.

## 7. Speichern (Plan L9, Prompt 7 §17)

Format 6 bleibt; optionaler Abschnitt `bio.tree` (Version 1): Bäume (Vorrat, Krone, Plätze mit Keimlingen und Bauplan,
Beet, Buchungen), Abstammung, Gründungsprojekte mit gezählten Opfern, letzte Stunde, Zähler. Laden erzeugt keine Wesen,
zählt keine Opfer doppelt, bucht nichts erneut und würfelt nichts neu (der Bauplan eines Keimlings steht im Spielstand).
Beim Laden wird die Bilanz jedes Baums geprüft.

## 8. Grenzen (Stand Alpha 1.6)

- Keine Vererbung und Mutation (1.7): alle Jungwesen folgen dem Grundbauplan mit eigenem Startwert.
- Merkmalsaufnahme über das Beet (`deposit_biological_part`) und die Pflege eines Keimlings (`tend_seedling`) kommen mit 1.7.
- Größenwachstum vereinfacht: das Jungwesen hat bei der Freigabe die volle Körpermasse; Reifung über die Jugendzeit.
- Leichen zerfallen noch nicht (kein Rückweg ihrer Masse in den Boden).
- Die Baumstruktur selbst ist nicht biologisch modelliert (nur der Vorrat für den Nachwuchs).
