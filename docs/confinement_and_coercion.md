# Gefangenschaft und Zwang (Alpha 1.14)

Quelle: `scripts/social/confinement_system.gd`, `coercion_system.gd`. Grundsatz (Prompt 10 §13, §14): kein Statusfeld hält ein
Wesen fest, kein Wesen wird zur gehorsamen Einheit.

## Gefangenschaft
- **Hindernisse** sind echte Welt: Gelände (eine Wand höher als ein Schritt der Wegsuche) oder ein gebauter Zaun (1.12).
- **Tor:** ein reales Stück (Stange/Brett, mindestens 0,5 kg) in einer Öffnung. Geschlossen sperrt es genau diese Spalte der
  Wegsuche (wie der Zaun), geöffnet liegt es außen daneben. Öffnen und Schließen brauchen eine Greifhand am Tor (Reichweite
  1,6 m) und kosten Zeit und Arbeit; niemand darf in der Öffnung stehen; das Stück muss tragbar sein.
- **Riegel:** eine freie Schnur (1.8/1.9), außen gebunden. Von innen nicht zu lösen. **Versagensmodell:** Druck von innen
  = 0,5 × Gewicht × Vitalität × Greifen; übersteigt er die Reißkraft × (1 − Abnutzung), reißt die Schnur; sonst nutzt sie sich
  ab (+0,02 je Versuch).
- **Zustand aus der Welt** (`state`): *eingeschlossen* (die Wegsuche findet keinen Weg zum Außenpunkt) · *bewacht* (Weg offen,
  Wache wach in 3 m vom Tor) · *Weg offen* · *frei* (draußen). Der Fall hält nur Ursache (z. B. „Konflikt #3“), Wache und
  Verlauf fest.
- Gefangene behalten Stoffwechsel, Hunger und Verletzungen. **Fesseln sind nicht implementiert.**
- Verhalten: bei offenem Weg ohne Wache geht das Wesen hinaus (Flucht); bewacht nur, wenn es sich stärker fühlt oder wenig
  vorsichtig ist; eingeschlossen hinter einem Riegel drückt es gegen das Tor (Abstand 60 s).
- Laden: geschlossene Tore sperren ihre Spalte wieder (keine automatisch gelösten Hindernisse); fehlt das Torstück, wird es
  gemeldet und das Tor gilt als offen.

## Zwang
- Getrennt erfasst: freiwillige Mitarbeit (das Projekt), Abhängigkeit, wahrgenommene **Drohung**, Gefangenschaft,
  **erzwungene Arbeit** (dieser Datensatz) und **behaupteter Besitz** eines Wesens (nur eine Behauptung ohne Wirkung).
- Ablauf: Forderung nur mit einer realen Projektaufgabe (1.12) und in Hörweite → das Betroffene **entscheidet bei jeder
  Bewertung selbst**: Hunger ≥ 0,7 → eigenes Bedürfnis zuerst; hohes Vertrauen und Hilfsbereitschaft → befolgen (wäre
  freiwillig); wahrgenommene Drohung und Unterlegenheit (Kräfteverhältnis ≥ 1,2) ohne Ausweg → befolgen; mit offenem Weg →
  fliehen (wenig vorsichtig) oder Hilfe suchen; ohne Drohung meist verweigern.
- **Befolgen** heißt: die Aufgabe über den normalen Weg übernehmen (`ProjectSystem.accept`). Verweigern ist ein sichtbares
  Ereignis.
