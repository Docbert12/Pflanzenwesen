# Plan Alpha 1.13 – Ton, Keramik und eigener Ofen

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt „Alpha 1.13“; Prompt 6/6B (Schmelzen, Gießen, Tiegel, Gussform), Prompt 12 §6
(Kalkbrennen als begrenzte Reaktion), Leitlinien-Zwischenschritt „Feuer, Ton und eigener Ofen“, Entscheidung **D20**.
**Ziel:** Wesen formen und brennen Ton, bauen Öfen mit Luftzufuhr und **schmelzen Kupfer selbst**. Der Testofen bleibt nur im
Testbereich (unverändert).
**Beginn:** 21.12.2026 im Chat, als Entwurf auf `wip/alpha-1.12`. **Arbeitszweig:** `wip/alpha-1.13`. **Lieferung:** `main` und
`version/alpha-1.13`.

## 1. Bestandsprüfung
| Punkt | Befund | Quelle |
|---|---|---|
| Ton im Gelände | Lehm/Ton als Bodenschicht und Linsen, abbaubar (Schüttgut-Ladungen), Material `clay` gültig bis 1.000 K | 1.4 |
| Kalkstein | Gesteinsschicht `limestone`, abbaubar | 1.4 |
| Feuer | `FireSystem`: Brennstoff aus den Stoffdaten, Leistung je Stück, Wärmebilanz-Quelle `fire_energy_j`, Holzkohle | 1.10 |
| Schmelzen/Gießen | `MaterialProcessSystem` (Schmelzunterstützung, Gießen, Teilmengen), `PourIntoMoldAction` – heute nur mit Testheizung | Prompt 6/6B |
| Gefäße für Wasser | `FarmSystem.capacity_l` (genähter Beutel, abgedichteter Korb), Gefäßwasser gebucht | 1.11 |
| Bauwerke | `BuildingSystem` mit Bauplänen, Rollen, Verbindungen | 1.12 |
| Gediegenes Kupfer | Fund im Erzgestein (`native_copper`, Material `copper`) | 1.4 |

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| K1 | **Tonkörper** = Materialstück aus `clay` mit `lithic {kind: clay_body, dry_kg, water, product, technique, wall_m, shrink, cracked, fired, sinter}`; Masse = trockener Ton × (1 + Wassergehalt). Eine Ladung aus dem Gelände wird beim ersten Bearbeiten zum Tonkörper (Grubenfeuchte 10 %, **keine** neue Masse) und verlässt die Erdbilanz als „verarbeitet“ | eine Quelle der Wahrheit, Massenerhalt |
| K2 | **Formbarkeit** aus dem Wassergehalt (16–30 %, am besten 22 %): zu trocken bröckelt, zu nass sackt; Wasser nur aus einem gehaltenen dichten Gefäß (Gefäßwasser-Buch) | Roadmap Muss 1 |
| K3 | **Techniken:** Wulst (Wand 9 mm), Platte (8 mm), Töpferscheibe (5 mm, gleichmäßiger; Scheibe = flaches Stein-/Holzstück ≥ 25 cm, ≤ 8 cm dick, ≥ 1 kg auf einer Holzachse, verbunden), Ziegel, Kugel. Produkte: Gefäß, Tiegel, Gussform, Ziegel, Wirtel, Ofenwand, Düse | Muss 1, 4, 6 |
| K4 | **Trocknen** (je Minute): Rate nach Sonne/Schatten/Regen und Feuernähe, linearer Schwund bis 7 %; Riss, wenn die Rate über `crack_rate ÷ Wand[cm]` liegt (dicke Wände und Trocknen am Feuer) | Muss 2 |
| K5 | **Brennen nach der eigenen Temperatur des Stücks:** ab 823 K unumkehrbar zu Irdenware (`earthenware`, Fortschritt ∝ ΔT·t), ab 1.023 K Sintern ∝ ΔT²·t → Festigkeit ↑, Porosität ↓; feucht über 450 K platzt; über 1.470 K bläht (zeitabhängig). Gilt in jeder Brennstelle und im offenen Feuer | Muss 3, Abnahme 1 |
| K6 | **Brennstellen** (`KilnSystem`): Grube (gegrabene Vertiefung ≥ 0,2 m) und Töpferofen (Bauplan `toepferofen`: 6 getrocknete Lehmwände, 2 Rostziegel = getrennte Brennkammer). Kammer-Leistungsbilanz E += η·P_feuer, Verlust U·A·ΔT, C = τ·U·A; **Höchsttemperatur** Grube 1.100 K, Ofen 1.250 K, Blasrohr +150 K, Blasebalg +200 K (Annahmen, Größenordnung der Praxis) – **nur ein Ofen mit Luftzufuhr kommt über 1.357,77 K** | Muss 3, 7; Abnahme 3 |
| K7 | Stücke in der Kammer tauschen Wärme mit der Kammer (25 W/m²K) statt mit der Luft; Kammerenergie und gespeicherte Reaktionswärme stehen in der Wärmebilanz (`ThermalSystem.stored_energy_j`) | Bilanzen geschlossen |
| K8 | **Luftzufuhr:** Blasrohr = gebrannte Tondüse in der Hand; Blasebalg = Verbund aus Haut (≥ 0,25 m², 1.9), Tondüse, Schnur (Verbindung `blasebalg`); Brennrate × 1,6 bzw. × 2,6 in der Kammer; Arbeit aus dem Stoffwechsel (60 W) | Muss 7 |
| K9 | **Kupfer im normalen Spiel:** gebrannter Tiegel (Tülle) im Ofen, Holzstiel erst zum Heben einstecken (Verbindung `tuelle`), Guss in die eigene gebrannte Form mit den vorhandenen Handlungen (`pour_into_mold`); Testheizung unverändert und nur im Testbereich | Muss 6, 7; Abnahme 4 |
| K10 | **Gefäße:** gebranntes, ungerissenes Tongefäß hält Wasser (`FarmSystem.capacity_l` → Bewässerung 1.11); ungebranntes weicht beim Eintauchen auf (Form verloren); **Kochgefäß**: Portionen neben einem Wassergefäß am Feuer garen 1,5× schneller ohne Röstverlust, Wasser verdampft (gebucht) | Muss 5, Abnahme 2 |
| K11 | **Kalk** (`LimeSystem`): CaCO₃ → CaO + CO₂ ab 1.173 K als begrenzte Reaktion (Reaktionswärme 1,78 MJ/kg aus dem Stück, gespeichert); Löschen (+32,13 % Wasser, Wärme an die Umgebung); Mörtel = Löschkalk + Sand 1 : 3 + Wasser; Erhärten mit CO₂ aus der Luft. **Calcium-Bilanz** je Stück (`ca_mol`) | Muss 8, Abnahme 5 |
| K12 | **Ziegel:** Lehmziegel (geformt, getrocknet) und gebrannte Ziegel; Bauplan `mauer` (6 Steine im Verband, Fugen mit Kalkmörtel statt Schnur, Haltekraft wächst mit dem Erhärten) | Muss 8 |
| K13 | **Verhalten** (`CeramicsBehavior`): töpfern, wenn formbarer Ton in der Nähe liegt; anfeuchten mit Wasser aus dem eigenen Gefäß; Getrocknetes ans Feuer bzw. in die Brennstelle tragen – Budget je Spieltag, nur wenn es Ton gibt | kein Freischalter |
| K14 | Format 6 bleibt; neuer optionaler Abschnitt `technology.ceramics` (Lichtung: `{"ceramics_on": false}`); neue Materialien `earthenware`, `quicklime`, `slaked_lime`, `lime_mortar`; Definitionsdatei `ceramics.json` | Spielstandformat |

## 3. Aufgabenliste
| Nr | Prüfung | Nachweis | Status |
|---|---|---|---|
| K1 | Formbarkeit nach Wassergehalt; Wasser gebucht | `test_ceramics` _t01 | Entwurf |
| K2 | Trocknen mit Schwund, Riss am Feuer | _t02 | Entwurf |
| K3 | Brennergebnis nach Temperatur und Zeit; Platzen; Blähen | _t03 | Entwurf |
| K4 | ungebrannt weicht auf, gebrannt hält | _t04 | Entwurf |
| K5 | Brenngrube nur in einer Grube, unter Kupfer | _t05 | Entwurf |
| K6 | Töpferofen: nur mit Luftzufuhr über Kupfer | _t06 | Entwurf |
| K7 | Kupferguss im normalen Spiel | _t07 | Entwurf |
| K8 | Kalkbilanz | _t08 | Entwurf |
| K9 | Mauer mit Kalkmörtel | _t09 | Entwurf |
| K10 | Töpferscheibe | _t10 | Entwurf |
| K11 | Kochgefäß | _t11 | Entwurf |
| K12 | Speichern/Laden während des Brandes | _t12 | Entwurf |
| K13 | Verhalten töpfern/brennen | _t13 | Entwurf |
| K14 | Lichtung | _t14 | Entwurf |
| B | Beobachtungslauf: Kupferguss im normalen Spiel als Messwert | offen | offen |

## 4. Abweichungen und offene Punkte
- Leitlinie +90 (geplant +91).
- Autonomes Verhalten deckt Töpfern und Brennen am Feuer ab; Ofenbau, Blasebalg und Kupferguss führen Wesen nur über gezielte
  Handlungen bzw. Projekte aus – im Beobachtungslauf als Messwert erfasst (ehrlich: vermutlich 0).
- Blähen (über 1.470 K) ist mit den Brennstellen dieser Version nicht erreichbar; die Regel ist direkt geprüft.

## 5. Nachtrag D19 (Planung bis 1.33): Glas und Auszüge, Salzsieden
Die Planung aus dem Planungs-Chat (D19) hat „Glas“ und „Auszüge“ in 1.13 eingeordnet (Roadmap 1.13). Nachgeliefert am 21.12.2026.

| Nr | Entscheidung | Grund |
|---|---|---|
| K15 | **Glasgemenge als Stück mit Zusammensetzung** (SiO₂, K₂CO₃/K₂O, CaCO₃/CaO/Ca(OH)₂, Rest); Werkstoffe `glass_batch`, `glass`, `potash` mit Annahmen (Planung Anhang A) | Massen- und Energiebilanz wie Kalk |
| K16 | **Liquidus** = 1.710 °C − 3.600 K × Flussmittelanteil + 400 K × Kalkanteil (Annahme, Größenordnung Kalk-Alkali-Glas) | Ofen mit Luftzufuhr nötig (Roadmap) |
| K17 | **Formen über der Arbeitstemperatur** (Perle, Kerngefäß; Formguss über der Gießtemperatur); Glasblasen offen (Metallrohr 1.15) | Roadmap „später Glasblasen“ |
| K18 | **Glasur** = Gemenge auf Keramik, verschmilzt über ihrer Liquidustemperatur, Porosität 0 | Roadmap „Glasur auf Keramik“ |
| K19 | **Auszug je Tongefäß**: Stoffe nach Quelle (Art der Portion oder Material), Übergang 1 − e^(−k·t), kochen schneller; trocken = Rückstand | Roadmap „auskochen und einweichen“ |
| K20 | **Verwendungen:** Pottasche (Glas), Färben, Lohgerben, Heilauszug (Blattäquivalent), Pfeilgift (einmal je Bestreichen) | Roadmap „Farbstoffe, Gerbstoffe, Gift als Wirkstoff“; Öl pressen schon in 1.11 |
| K21 | **Salzsieden**: Salzwasser im Tongefäß am Feuer bis zur Trockne | Nachtrag zu 1.11 (Salz), braucht Tongefäße |

| Nr | Aufgabe | Nachweis | Status |
|---|---|---|---|
| G1 | Gemenge, Zerfall der Carbonate (Stöchiometrie, Reaktionswärme gespeichert) | `test_glass` GL1, GL2 | **erledigt** (16/16, 21.12.2026) |
| G2 | Schmelzen über der Liquidustemperatur; ohne Kalk nicht beständig; reiner Sand schmilzt nicht | GL3 | **erledigt** |
| G3 | Perle, Kerngefäß, Formguss nur heiß genug; Chronik | GL4 | **erledigt** |
| G4 | Glasur verschmilzt, Porosität 0, Tonbilanz geschlossen | GL5 | **erledigt** |
| G5 | Pottasche aus Asche (einweichen, einkochen, abkratzen) | EX1 | **erledigt** |
| G6 | Färben, Lohgerben | EX2 | **erledigt** |
| G7 | Heilauszug, Pfeilgift | EX3 | **erledigt** |
| G8 | Salzsieden | SS1 | **erledigt** |
| G9 | Speichern/Laden; „Lichtung“ unverändert | D19 Speichern/Laden, D19 „Lichtung“, Prüfsummen | **erledigt** (Prüfsummen siehe Lieferung) |

**Offen (mit Grund):** Glasblasen (Metallrohr ab 1.15); Quarzsand mit eigener Reinheit als Lagerstätte (Generator-Version 3,
mit Steinsalz aus 1.11 zusammen); eigenständiges Verhalten für Glas und Auszüge (Wesen tun es nur über Handlungen bzw. Ollama-
Vorschläge; Beobachtungslauf misst nur Töpfern und Brennen).
