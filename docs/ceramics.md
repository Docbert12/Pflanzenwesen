# Ton, Keramik, Brennstellen und Kalk (Alpha 1.13)

Fachdokument zu `ClaySystem`, `KilnSystem`, `LimeSystem` (Modul `technology.ceramics`) und zum Verhalten `CeramicsBehavior`.
Plan und Nachweise: `docs/plan_alpha_1_13.md`. Spielwerte: `data/config/ceramics.json` (alle Werte ohne Quelle als Annahme,
`unverified: true`).

## 1. Ton und Formen
- Ton kommt aus dem Gelände (1.4): eine Schüttgut-Ladung aus Lehm/Ton. Beim ersten Bearbeiten wird sie ein **Tonkörper**:
  Masse bleibt, Grubenfeuchte 10 % (Wasser je kg trockenem Ton), sie verlässt die Erdbilanz als „verarbeitet“
  (`EarthworksSystem.ledger()["worked_kg"]`).
- **Formbarkeit** 0..1 aus dem Wassergehalt: unter 16 % bröckelt der Ton, über 30 % sackt er; am besten bei 22 %.
- **Anfeuchten** (`wet_clay`): Wasser aus einem gehaltenen dichten Gefäß (genähter Beutel, abgedichteter Korb, gebranntes
  Tongefäß); gebucht im Gefäßwasser-Buch der Landwirtschaft (`water_used_l`) und im Tonbuch (`water_added_l`).
- **Formen** (`form_clay`): Produkt (Gefäß, Tiegel, Gussform, Ziegel, Wirtel, Ofenwand, Düse) in einer Technik (Wulst 9 mm,
  Platte 8 mm, Töpferscheibe 5 mm, Ziegel, Kugel). Ein zu großes Tonstück wird geteilt (Wasser und Wärme anteilig).
  **Töpferscheibe:** ein Verbund aus einem flachen Stein- oder Holzstück (≥ 25 cm breit, ≤ 8 cm dick, ≥ 1 kg) und einer
  Holzachse; Wand dünner und gleichmäßiger.

## 2. Trocknen
Je Spielminute verdunstet Wasser mit `rate_per_h` × (Sonne 1, Schatten 0,4, Regen 0, am Feuer 6) × (1 cm ÷ Wand, begrenzt).
Der Schwund wächst linear bis 7 %. **Riss:** liegt die Trocknungsrate über `crack_rate ÷ Wand[cm]` (mit Gleichmäßigkeit), reißt
das Stück, sobald es unter die Formbarkeitsgrenze trocknet – dicke Wände und Trocknen am Feuer reißen. Verdunstetes Wasser ist
gebucht; die mitgeführte Wärme geht über die Umgebung (Wärmebilanz geschlossen).

## 3. Brennen
Nach der **eigenen Temperatur** des Stücks (in einer Brennstelle, im offenen Feuer, überall):
- über 450 K mit mehr als 5 % Feuchte: **platzt**;
- ab 823 K Entwässerung, unumkehrbar zu **Irdenware** (`earthenware`), Fortschritt je Spielstunde 0,15 × (T − 823)/100;
- ab 1.023 K **Sintern** s, je Spielstunde 0,05 × ((T − 1.023)/100)²: Festigkeit 30 MPa × (0,3 + 0,7 s), Porosität 35 % × (1 − 0,7 s);
- ab 1.470 K **Blähen** (zeitabhängig) – unbrauchbar. Mit den Brennstellen dieser Version nicht erreichbar.
Gebranntes, ungerissenes Gefäß **hält Wasser**; ungebrannter Ton weicht im Wasser auf und verliert die Form.

## 4. Brennstellen
| | Grube | Töpferofen |
|---|---|---|
| Entstehung | gegrabene Vertiefung ≥ 0,2 m, `make_pit_kiln` | fertiges Bauwerk `toepferofen` (6 getrocknete Lehmwände, 2 Rostziegel) |
| Radius | 0,6 m | 0,45 m |
| Wirkungsgrad η | 0,6 | 0,8 |
| Verlust U·A | 6 × 1,6 W/K | 4 × 2,0 W/K |
| Höchsttemperatur | 1.100 K | 1.250 K |
| mit Blasrohr / Blasebalg | +150 K / +200 K | +150 K / +200 K |

Leistungsbilanz der Kammer (Energie E über der Umgebung, C = τ·U·A): E += η·P·dt (P = Leistung der brennenden Stücke in der
Kammer, aus der Umgebungsbuchung des Feuers), E −= U·A·(T − T_luft)·dt, T = T_luft + E/C, höchstens T_max. Stücke in der Kammer
tauschen Wärme mit ihr durch Konvektion (10 W/m²K) und Strahlung (ε 0,8): q = (h·ΔT + ε·σ·(T⁴ − T_o⁴))·A, begrenzt auf die
Kammertemperatur und die Gültigkeitsgrenze des Stoffs. Kammerenergie und gespeicherte Reaktionswärme stehen in der Wärmebilanz
(`ThermalSystem.stored_energy_j`).

**Luftzufuhr** (`blow_air`): Blasrohr = gebrannte Tondüse in der Hand; Blasebalg = Haut + Tondüse + Schnur (`make_bellows`),
gehalten oder neben der Brennstelle. Brennrate × 1,6 bzw. × 2,6, Höchsttemperatur wie oben. Nur ein **Ofen mit Luftzufuhr**
kommt über den Schmelzpunkt von Kupfer (1.357,77 K).

## 5. Kupfer im normalen Spiel
Gebrannter Tiegel in den Ofen (`load_kiln`), gediegenes Kupfer hinein (`put_into_container`), Feuer und Blasebalg. Zum Heben einen
Holzstiel in die Tülle stecken (`insert_handle`, Verbindung `tuelle`) und in eine eigene gebrannte Gussform gießen
(`pour_into_mold`). Die Testheizung bleibt Testausrüstung und unverändert.

## 6. Kalk
`LimeSystem`: Kalkstein über 1.173 K → Branntkalk (CaCO₃ → CaO + CO₂; 56,03 % der Masse bleibt; Reaktionswärme 1,78 MJ/kg aus dem
Stück, gespeichert). Löschen mit Wasser (+32,13 %, Wärme mit dem Dampf an die Umgebung), Kalkmörtel aus Löschkalk + Sand (1 : 3)
+ Wasser, Erhärten mit CO₂ aus der Luft (Masse + CO₂ − Wasser). Jedes Stück trägt seine Stoffmenge Calcium; **Calcium-Bilanz**
in der Konsistenzprüfung. Mörtel bindet die Fugen des Bauplans `mauer` (statt Schnur, Haltekraft wächst mit dem Erhärten).

## 7. Kochgefäß
Ein gebranntes Tongefäß mit Wasser im Garbereich eines Feuers: Portionen daneben (≤ 0,3 m) garen 1,5-mal schneller und ohne
Röstverlust; das Wasser verdampft (gebucht).

## 8. Verhalten
`CeramicsBehavior` (nur wenn es Ton gibt): töpfern (formbarer Ton in der Nähe), anfeuchten (eigenes Wassergefäß), Getrocknetes ans
Feuer oder in die Brennstelle tragen; Budget je Spieltag. Ofenbau, Blasebalg und Guss geschehen über gezielte Handlungen
(Projekte, Modell-Vorschläge) – im Beobachtungslauf als Messwert.

## 8a. Glas (Nachtrag D19)
Ein **Glasgemenge** (Sand 92 % SiO₂, Pottasche K₂CO₃, Kalk als Kalkstein, Branntkalk oder Löschkalk; mindestens 50 % Sand) ist
ein Stück mit seiner Zusammensetzung. Beim Erhitzen zerfallen Ca(OH)₂ (ab 580 °C), CaCO₃ (ab 800 °C) und K₂CO₃ (ab 891 °C): Gas
entweicht, die Reaktionswärme wird dem Stück entzogen und gespeichert. Über der **Liquidustemperatur**
T = 1.710 °C − 3.600 K·x(K₂O) + 400 K·x(CaO) (Annahme) wird es **Glas** (2,5 g/cm³, spröde; ohne Kalk nicht wasserbeständig).
Ein Gemenge mit 18 % Kali schmilzt ab rund 1.100 °C – nur im Töpferofen mit Blasebalg (höchstens rund 1.177 °C).
Formen über 1.000 °C: Glasperle um einen Stab, Gefäß über einem Tonkern; in eine gebrannte Gussform erst über 1.100 °C.
**Glasur:** Gemenge dünn (0,5 mm) auf Keramik; beim nächsten Brennen über ihrer Liquidustemperatur verschmolzen, Porosität 0.

## 8b. Auszüge und Salzsieden (Nachtrag D19)
Pflanzenteile (nach Art) oder Asche in einem gebrannten Tongefäß mit Wasser: gelöst nach 1 − e^(−k·t) (einweichen 0,03/h,
kochen am Feuer 0,4/h). **Pottasche** (10 % der Holzasche) → eingekocht → Stück für das Glas; **Farbstoff** (Beeren der Sträucher)
→ Faser, Schnur, Haut färben; **Gerbstoff** (Blätter des Waldstrauchs) → Haut lohgerben; **Wirkstoff** (Heilkraut, Giftpflanze) →
trinken (wirkt wie die enthaltene Menge Blätter) oder als **Pfeilgift** auf eine Spitze (ein Treffer). **Salzsieden:** Salzwasser
im Tongefäß am Feuer kocht bis zur Trockne, Salz kristallisiert über der Löslichkeit (0,36 kg je kg Wasser).

## 9. Grenzen (ehrlich)
- Blähen ist nicht erreichbar; Glasur, Schamotte aus eigener Herstellung und Öfen mit Zug (Kamin) fehlen.
- Brennen im offenen Feuer erreicht höchstens die Flammentemperatur der Stücke (1.000 K, Strahlungsanteil); ohne Brennstelle kein
  Sintern über 1.000 K.
- Kalkstein wird als reines CaCO₃ angenommen.
