# Religion und Rituale (Alpha 1.14)

Quelle: `scripts/culture/religion_system.gd`, `ritual_system.gd`, `cultural_transmission.gd`.

## Deutungen
- Außergewöhnlich sind göttliche Eingriffe (Nahrung, Material, Boden, Heilung, Pflanzen erscheinen) und Feuer durch Blitz.
- **Jedes wahrnehmende Wesen deutet selbst:** kam nach der eigenen Handlung kurz vorher · kam vom Lebensbaum (in seiner Nähe) ·
  gehört zu diesem Ort (neugierige Wesen) · Zufall. So kommen Beobachter zu verschiedenen Deutungen.
- Eine Deutung hat Quellen (eigene Beobachtungen), Vertreter, Zweifler und daraus entstandene Bräuche.
- **Weitergabe:** übernommen mit Sicherheit nach Vertrauen (× 0,6) – oder bezweifelt, wenn die eigene Deutung sicherer ist.
  Gehörtes ist keine neue eigene Quelle. „Geteilt“ ab zwei Vertretern.
- Die Deutung ändert nichts an der Welt (keine Wirkung von Gebeten).

## Rituale
- Ein Ritual besteht aus 1–5 Schritten: versammeln (Mindestzahl am Ort), **ablegen** (die getragene Portion wird am Ort
  abgelegt und als Opfergabe gemerkt – sie ist für den Träger weg), Geste, Zeichen (sichtbare Ereignisse).
- Ausführungen werden gezählt (versucht, wiederholt, gescheitert mit Grund); Beobachtungen danach werden notiert, ohne Urteil
  über Ursachen. Aufgeben ist möglich.
- **Opfergaben sind keine Gründungsopfer:** die Baumgründung zählt nur Wesen über ihren eigenen gültigen Vorgang (1.6);
  Opfergaben, Biomasse im Wurzelbeet und Gründungsopfer bleiben drei getrennte Dinge.

## Grenzen
- Rituale und Deutungen entstehen im Verhalten noch nicht von selbst (Handlungen vorhanden, Verhaltensoption offen); geprüft in
  `tests/test_society.gd` _t05–_t07.
- Ollama-Vorschläge für Deutungen: nicht angebunden.
