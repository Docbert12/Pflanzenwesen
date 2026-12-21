# Besitz und Tausch (Alpha 1.12)

Werte: `data/config/settlement.json` → `claims`, `trade`. Prüfungen: `tests/test_settlement.gd` _t08, _t09.

## Besitzansprüche
Getrennt werden: **physischer Besitz** (wer etwas trägt), **Zugriff** auf einen Ort, **behaupteter Anspruch** und dessen
**Anerkennung**. `assert_claim` geht nur mit einem Grund aus dem Weltzustand: selbst hergestellt (Herkunft des Gegenstands),
selbst gesammelt (trägt ihn), durch Tausch erhalten, für ein Projekt bereitgestellt – konfigurierbare soziale Regeln. Die
Behauptung ist in 8 m hörbar; wer sie hört, kennt sie (`known_by`), mit Vertrauen ≥ 0 zum Beanspruchenden erkennt er sie an.
Ein Anspruch schützt nichts unsichtbar: wer einen **bekannten** fremden Anspruch übergeht und dabei vom Beanspruchenden gesehen
wird, hört einen Widerspruch („Das ist meins.“), das Vertrauen sinkt etwas. Kein Straf- oder Gewaltrecht. Projektaufgaben nehmen
keine Teile mit bekanntem fremdem Anspruch.

## Tausch
`propose_trade` (Gegenstand des Anbieters gegen einen Gegenstand des Empfängers, beide in der Hand) → `accept_trade` (der
Empfänger bewertet selbst: Nahrung nach Hunger × Energie, Werkzeug nach seiner Funktion und ob er schon eines hat; Vertrauen ≥ 0)
→ `exchange_items` (beide in 1,5 m, beide Gegenstände noch beim jeweiligen Träger, Angebot gültig 120 s): Träger und Ansprüche
werden in **einem** Schritt getauscht. Fehlt eine Voraussetzung, wird das Angebot abgebrochen und nichts bewegt – keine halben
Tausche, nichts doppelt. Kein Marktpreis, keine Schulden.
