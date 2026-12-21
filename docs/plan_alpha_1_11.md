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
| B1 | Beobachtungslauf mit festen Startwerten: Populationsverläufe, Ressourcen, eigenständige Zähmung/Aussaat als Messwert (§21) | offen | offen |

## 4. Abweichungen und offene Punkte
- Öl pressen (H11) offen. Gerberei mit Rinde (Leitlinie) nicht – es gibt keine Rinde als Stoff; Hirn- und Rauchgerbung sind da.
- Zucht als Option der Wesen: das Zusammenführen geht über „folgen“ (geführtes Tier, Paarung nach den Regeln der Tiere);
  eine eigene Auswahlregel im Entscheider (welches Tier führen) folgt mit dem Beobachtungslauf.
- Melken, Reiten, Pflügen: nicht (Prompt 8 §12: erst mit passenden Körper- und Handlungsregeln).
- Leitlinie +112 (geplant +108).
