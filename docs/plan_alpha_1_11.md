# Plan Alpha 1.11 – Zähmung, Zucht, Landwirtschaft, Haltbarmachen (Prompt 8, Teil 3)

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.11“ (Muss, Abnahme), Prompt 8 §10–14, §16, §20 (Schritte 5–8, 10),
§21–22 (`design/prompts/prompt_08_oekosystem_tiere_landwirtschaft.txt`), Leitlinie (Trocknen, Räuchern, Gerben, Öl und Fett),
Entscheidung **D20**.
**Ziel:** Wesen gewöhnen Tiere an sich, züchten sie, nutzen Lasttiere, säen und ernten, machen Nahrung haltbar.
**Beginn:** 21.12.2026 im Chat, als Entwurf auf `wip/alpha-1.10`. **Arbeitszweig:** `wip/alpha-1.11`. **Lieferung:** `main` und
`version/alpha-1.11`.

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Tiere | Körper, Stoffwechsel, Entscheider, Wahrnehmung, Fortpflanzung mit Mutation (`AnimalGenetics`), Gedächtnis `known` nur für Gefahr | Alpha 1.9 |
| Wesen und Tiere | Flucht, Jagd, Zerlegen, Haut, Sehne, Nähen | Alpha 1.9 |
| Samenbank | Masse je Bodenzelle und Art, Keimung nach Jahreszeit, Wärme, Feuchte, Platz | Alpha 1.5 (`EcologySystem`) |
| Bodenfeuchte | Wasserkreislauf je Rasterzelle (`HydrologySystem.soil_mm`), Gewässer (`WaterSystem.amount`) mit Bilanz | Alpha 1.3 |
| Verderb | Vorrat verdirbt je Nahrungsart; gegart langsamer | Alpha 1.5.1, 1.10 |
| Feuer | Leistung am Ort (`FireSystem.power_near`), Garen | Alpha 1.10 |
| Excel | keine Zahmheit; `breeding` Z001–Z003 nur Designnotizen (P2/P4); keine Ölpflanze | `data/generated/excel/` |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| H1 | **Beziehung je Tier und Wesen** im Gedächtnis des Tieres (`Animal.known[id]`: threat, fam, trust, pos, neg, follow); `AnimalRelation` | Prompt 8 §11 „pro Tier und relevantem Wesen“ |
| H2 | **Gewöhnung ≠ Vertrauen:** friedliche Nähe erhöht nur die Vertrautheit; Vertrauen wächst mit guten Kontakten (Füttern, ruhige Annäherung), nur mit Vertrautheit, gedämpft durch Verletzung und Gefahr, nach Art (Ernährungsweise; Annahme) und Temperament (Mut, Gen „tameness“) | §11 Faktoren |
| H3 | **Zahm** = Vertrauen ≥ 0,6 und Vertrautheit ≥ 0,5 gegenüber genau diesem Wesen: Fluchtabstand × (1 − 0,9 × Vertrauen); bedrohliche Kontakte senken Vertrauen und Folgen stark | §11, §21.9–10 |
| H4 | **Folgen** als gelernte Antwort auf das Signal „folgen“: nur zahm; gelernt mit Belohnung (Füttern bis 30 s nach dem Signal) | §11 „gelernte Reaktionen auf Signale“ |
| H5 | **Zucht:** neues Gen „tameness“ (0,5 … 1,5) in `AnimalGenetics` (Mittel der Eltern + Mutation); Auslese = welche Tiere ein Wesen zusammenführt; keine Änderung der Eltern; Jungtiere ohne Beziehung | §10, §21.11 |
| H6 | **Lastentragen** (`PackAnimal`): Geschirr = Verbund aus Haut und Schnur (Methode „geschirr“), Testausrüstung gekennzeichnet; Tragfähigkeit = Excel-Stufe `carry_kg` × Größe, höchstens Gurt-Reißkraft ÷ g; Last mit `carrier_id` = Tier, verlangsamt, kostet Bewegungsenergie wie eigene Masse; Tod/Ablegen → Gegenstände bleiben | §12, §21.12 |
| H7 | **Landwirtschaft** (`FarmSystem`, Modul `ecology.farm`): Saat sammeln (Samenbank → Saatgut-Stück, Abfuhr) oder Körner als Saat (Nahrungsbilanz „gesät“), Boden vorbereiten (andere Pflanzen → Streu, Keimfaktor 3 für 16 Tage), säen (Zufuhr in die Samenbank), bewässern (Gewässer → Gefäß → Bodenfeuchte; Wasserkreislauf mit Posten geschöpft/gegossen), ernten/heimtragen über vorhandene Handlungen | §13, §21.13 |
| H8 | **Dichte Gefäße:** genähter Hautbeutel (Verbund mit Naht) oder Korb, abgedichtet mit Fett (≥ 50 g) oder Lehm (≥ 300 g) – Keramik erst 1.13 | Roadmap Muss |
| H9 | **Wissen über Anbau individuell** (`tech.agri`: gesehen → essbar → Keimung beobachtet → gesät → gepflegt → geerntet); gesät wird nur, was das Wesen selbst hat keimen sehen | §14, §21.14 |
| H10 | **Haltbarmachen** (`PreserveSystem`): Trocknen nur ausgebreiteter Portionen bei Tag ohne Regen, Räuchern im Rauch (≥ 300 W in 1,2 m), Fett auslassen am Feuer; Wasser verdampft (Nahrungsbilanz „getrocknet“), Energie bleibt; Verderb × (1 − Faktor × Zustand). Gerben: Hirngerbung mit Innereien oder Rauch; rohe Haut verrottet | Roadmap Muss |
| H11 | **Öl pressen nicht umgesetzt:** es gibt keine Ölpflanze (Excel, eigene Arten) – offen, bis eine kommt; Fett auslassen ist da | keine erfundene Art |
| H12 | **Optionen im Entscheider** (`HusbandryBehavior`): sich nähern, füttern, Tier führen, säen – nur satt, aus eigenem Wissen, mit Tagesbudget | §13 „kein globaler Freischalter“, §14 Budgets |
| H13 | **Format 6 bleibt:** neuer optionaler Abschnitt `ecology.farm`; neue Felder (Tier `carry`, Portion `dried/smoked/rendered`, Nahrungsbilanz `sown_kg/dried_loss_kg/used_kg`, Wasserkreislauf `taken_m3/poured_m3`) nur, wenn belegt | Gleichheitsnachweis |
| H22 | **Tiere im Gleichgewicht** (aus dem Beobachtungslauf der 1.9, dort T34 vorgemerkt): Dürres Gras und Laub zählt nicht mehr für den Stufenwechsel; ist ringsum alles abgefressen, zieht das Tier zur nächsten Stelle in Sichtweite, sein Revier wandert mit; mit leerem Speicher zieht es über den Kartenrand fort, bevor es stirbt; Zuzug der Pflanzen- und Allesfresser 0,04 statt 0,02/0,03 je fehlendem Tier und Tag | In 1.9 wuchsen Grasfresser mit Notnahrung in einem halben Jahr auf rund 100 kg, danach verhungerten 25 von 27; größer wird ein Tier jetzt nur noch mit gutem Futter, also auch durch Haltung |
| H23 | **Sträucher über viele Jahre** (T35): Trockenruhe, Erholung in der Ruhe, Umsatz nach Temperatur, Zuwachs dorthin, wo etwas fehlt, Reserve vor Beeren, Austrieb aus Holz und Wurzel – nur für die Form `strauch` | Im Beobachtungslauf über drei Jahre (Lauf t34a, „Seenland“) starben in der Dürre des dritten Frühlings alle Sträucher; die Nahrung fiel von 11.640 auf 15 kJ, die Wesen verhungerten |
| H24 | **Teile gehören ihrem Verbund** (T36): Flechten nimmt keine Fasern, die etwas zusammenhalten; verschwindet ein Teil doch, fällt der Verbund auseinander | Im selben Lauf fehlte einem Verbund am Ende die Bindung (Konsistenzprüfung); ein Wesen hatte sie in einen Korb geflochten |

## 3. Aufgabenliste mit Nachweis
| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| Z1 | Zähmung durch wiederholte Kontakte; Art wirkt; Füttern real; Gewöhnung ≠ Vertrauen (§21.8) | `test_husbandry` Z1 | Entwurf |
| Z2 | Zahm nur gegenüber einzelnen Wesen; kein Eigentum (§21.9) | Z2 | Entwurf |
| Z3 | Schlechte Behandlung senkt Vertrauen; Jungtiere ohne Beziehung (§21.10) | Z3 | Entwurf |
| Z4 | Folgen lernen und folgen | Z4 | Entwurf |
| Z5 | Zucht verändert Nachkommen, nicht die Eltern; Auslese über Generationen messbar; gezüchtete Zahmheit wirkt (§21.11) | Z5 | Entwurf |
| Z6 | Lastentragen: Geschirr, Voraussetzungen, Grenze, Tempo, Energie, Abladen, Tod (§21.12) | Z6 | Entwurf |
| Z7/Z8 | Saat sammeln, Boden vorbereiten, säen verbraucht echte Saat, bessere Keimung (§21.13) | Z7, Z8 | Entwurf |
| Z9 | Bewässern braucht Wasser und dichtes Gefäß; Wasserkreislauf geschlossen (§21.13) | Z9 | Entwurf |
| Z10 | Wissen individuell; Option säen nur mit eigenem Wissen (§21.14) | Z10 | Entwurf |
| Z11/Z12 | Trocknen, Räuchern, Fett auslassen, Gerben; Vorrat ohne Haltbarmachen verdirbt schneller | Z11, Z12 | Entwurf |
| Z13 | Speichern/Laden der Zwischenzustände (§21.16) | Z13 | Entwurf |
| Z14 | „Lichtung“ unverändert | Z14, Prüfsummen | Entwurf |
| Z15 | Optionen im Entscheider nur satt | Z15 | Entwurf |
| Z16 | Zahme Tiere ziehen nicht über den Kartenrand fort; Last bleibt liegen (T32 aus 1.9) | Z16 | erledigt |
| T35 | Sträucher überleben mehrere Jahre im gemessenen Klima samt Dürren; Gegenprobe mit den alten Regeln | `test_ecology` T35 (3 Prüfungen), Messlauf „Lichtung im Jahreslauf“ über fünf Jahre | Messlauf offen |
| T36 | Bindungen fertiger Werkzeuge werden nicht verflochten; verschwindet ein Teil, bleibt kein halber Verbund | `test_stone_tools` T36 (2 Prüfungen) | erledigt |
| B1 | Beobachtungslauf über **drei** Spieljahre mit festen Startwerten: Populationsverläufe, Ressourcen, eigenständige Zähmung und Aussaat als Messwert (§21); neue Spalten für Vertrautheit, Zahmheit, Füttern, Saat, Beete, Ernten und Haltbarmachen, dazu Zustand hungernder und gestorbener Wesen im Protokoll | „Seenland“, 3 Wesen, 96 Tage | läuft |

## 4. Abweichungen und offene Punkte
- ~~Öl pressen (H11) offen.~~ Mit dem Nachtrag D19 umgesetzt (Wildkohlsamen, Abschnitt 5). Gerberei mit Rinde (Leitlinie) nicht – es gibt keine Rinde als Stoff; Hirn- und Rauchgerbung sind da.
- Zucht als Option der Wesen: das Zusammenführen geht über „folgen“ (geführtes Tier, Paarung nach den Regeln der Tiere);
  eine eigene Auswahlregel im Entscheider (welches Tier führen) folgt mit dem Beobachtungslauf.
- Melken, Reiten, Pflügen: nicht (Prompt 8 §12: erst mit passenden Körper- und Handlungsregeln).
- Leitlinie +112 (geplant +108).

## 5. Nachtrag D19 (Planung bis 1.33): Gären und Mikroben, Salz, Wachs, Öl
Die Planung aus dem Planungs-Chat (Entscheidung D19, `docs/planung_alpha_1_24_bis_1_33.md`) hat nach dem Bau dieser Version
„Gären und Mikroben“, „Salz“ und „Wachs“ in 1.11 eingeordnet (Roadmap 1.11). Nachgeliefert am 21.12.2026 im Chat (D20).

| Nr | Entscheidung | Grund |
|---|---|---|
| H14 | **Gäransatz je dichtem Gefäß** (`FermentSystem`): Bestandteile Zucker, Stärke, übrige Trockenmasse, Wasser, Ethanol, Milch-, Essigsäure, Salz und vier Mikrobenpopulationen; Keime aus der Nahrung (Anteil ihrer Masse) | Stufe B „Population ohne Krankheit“ (D19), nichts aus dem Nichts |
| H15 | **Kinetik:** Kardinaltemperaturen (CTMI), Monod, Hemmung (Alkohol, Säure, Salz), Höchstbiomasse; Stöchiometrie mit Molmassen; Wärme der Umsetzung an die Umgebung (`chem_energy_j`) | Energie- und Massenbilanz |
| H16 | **Produkte nach Anteilen** beim Entnehmen (Bier, Wein, Essig, Sauerkohl, Sauerteig, verdorben); eine Portion trägt Alkohol-, Säure-, Salzanteil (hemmen den Verderb) | keine Rezepte, sondern Zustand |
| H17 | **Wissen:** Gärung kennt, wer Gegorenes gegessen hat; natürlicher Anlass = liegende reife Beeren gären an der Schale. Ansetzen nur mit Wissen | gezielt ausgelöst ist nicht entdeckt |
| H18 | **Salz aus Meerwasser** (Gezeitengebiet): gelöstes Salz in Gefäßen, Verdunstung in der Sonne, Kristalle über der Löslichkeit; Salzbilanz | Roadmap „Salzsieden … Einsalzen“ – Sieden folgt mit Tongefäßen (1.13) |
| H19 | **Bienenvölker** als Bestand (Bienen, Honig, Waben) mit Nektar als Zufuhr; Schwarm sucht freie Hohlräume, auch Körbe (Imkerei); Ernte mit Stichen, Rauch beruhigt | Roadmap „Wildbienen und Imkerei“; Zufuhr wie Fische (1.5.1 F4) |
| H20 | **Wachs:** Kerze brennt mit der Rate des Dochts; Wachstafel aus warmem Wachs auf flachem Holz | Roadmap „Kerzen, Wachstafeln“ |
| H21 | **Öl pressen** aus Wildkohlsamen (Kohlgewächs, 40 % Öl, Annahme) | H11 behoben |

| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| D1 | Hefen vergären Zucker (Stöchiometrie, Gas, Wärme, Energie); Produkt Wein; Wissen durch Essen | `test_provisions` G1, G2 | **erledigt** (34/34, 21.12.2026) |
| D2 | Korn: Verzuckerung, Bier; wenig Wasser → Sauerteig; Kohl mit Salz → Sauerkohl | G3 | **erledigt** |
| D3 | Essig nur offen (O₂ gebucht); fremde Mikroben = Verderb | G4 | **erledigt** |
| D4 | Natürlicher Anlass; kein Freischalter | G5, D19 Entscheider | **erledigt** |
| D5 | Meerwasser, Verdunstung, Salzkristalle, Abkratzen; Einsalzen hemmt Verderb | S1, S2 | **erledigt** |
| D6 | Bienenvölker beim neuen Spiel, Jahreslauf, Hunger; Ernte mit Stichen und Rauch; Schwarm in Korb | B1–B3 | **erledigt** |
| D7 | Öl pressen; Kerze; Wachstafel | O1, W1, W2 | **erledigt** |
| D8 | Speichern/Laden; „Lichtung“ unverändert | D19 Speichern/Laden, D19 „Lichtung“, Prüfsummen | **erledigt** (Prüfsummen siehe Lieferung) |

**Offen (mit Grund):** Steinsalz und Solequellen brauchen die Generator-Version 3 von `landschaft_v1` (Anhang B der Planung) –
gelöstes Salz im Wasser der Welt ist noch nicht modelliert; zusammen mit der Version 3 nachzuliefern (spätestens mit der
Lagerstätte Quarzsand in 1.13 bzw. Zinkerz in 1.15). Käse braucht Milch (Melken nicht umgesetzt). „Sauerteigbrot“ wird nur
erkannt, wenn das Backen einem Wesen zugeordnet ist (Garen am Feuer meldet kein Wesen). Eigenständiges Verhalten (Honig rauben,
Gären, Salz) misst der Beobachtungslauf B1.
