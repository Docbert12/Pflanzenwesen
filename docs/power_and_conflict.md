# Macht und Konflikte (Alpha 1.14)

Quelle: `scripts/social/conflict_system.gd`, `leadership_system.gd`, `honesty_system.gd`; Fürsorge `scripts/biology/care_system.gd`.

## Konflikte
- Ein Konflikt hat zwei Seiten, eine Ursache (Anspruch, Vorrat, Opfer …) und einen Verlauf aus Schritten:
  **widersprechen, verhandeln, Abstand nehmen, Hilfe suchen, zurückfordern, vermitteln, drohen, angreifen, fliehen, aufgeben**.
- Jeder Schritt ist eine eigene Entscheidung des handelnden Wesens und wird jedes Mal neu bewertet: Verletzung (> 40 % →
  fliehen/aufgeben), Hunger (> 0,75 → Abstand), Kräfteverhältnis (Vitalität × Greifen × Werkzeug), Vertrauen, Persönlichkeit.
  Zweimal verhandeln (beide Seiten) = vereinbart. Höchstens 12 Schritte, dann Aufgabe (keine endlose Eskalation).
- Drohen ist ein hörbares Ereignis (8 m) und senkt das Vertrauen des Bedrohten.

## Angriff
- Braucht ein lebendes Ziel, Reichweite **1,2 m**, eine Greifhand, eine ausgeführte Handlung, Energie und Zeit.
- Energie: mit Werkzeug die Schwungenergie aus dem Schlagmodell (1.8), sonst schwacher Handschlag 120 W × 2 s × 0,05 = 12 J.
  **Schaden = Energie × 0,004 je J** am Rumpf (mechanisch: eingebaute Teile fangen einen Teil ab, D22). Der Angreifer zahlt 240 J Arbeitsenergie. Die Wunde wird erfasst (Fürsorge),
  das Vertrauen des Opfers bricht ein; Tod nur über den regulären Weg (`die`).
- Ein Text („Ich besiege alle“) ist kein Schritt und hat keine Wirkung.

## Ehrlichkeit, Irrtum, Täuschung
- Täuschen kann nur, wer selbst eine Nahrungsquelle kennt, hungrig ist (≥ 0,7) und dem Zuhörer wenig traut (≤ 0,35). Die
  Aussage hat dieselbe Form wie eine ehrliche; Zuhörende prüfen sie wie jede Aussage. Ergebnis „fehler“ – **eine Lüge wird nie
  automatisch als Lüge erkannt**; das Vertrauen sinkt wie bei einem Irrtum. Die Täuschung steht nur als Weltfakt in der
  Spielerdiagnose.

## Führung und Macht
- Führung ist Anerkennung, keine Befehlsgewalt (siehe `groups_and_norms.md`). Macht wirkt nur über reale Mittel: Kraft,
  Werkzeug, Hindernisse, Vorräte – und nur so weit, wie die Betroffenen selbst entscheiden (Zwang: `confinement_and_coercion.md`).
- **Einfluss, eigene Linie, Opferung, Rückkehr zum Ursprung** (Entscheidung D23): `docs/line_and_sacrifice.md`.

## Fürsorge und einfache Eingriffe
- **Wundheilung** im Gesundheitsmodell (`Health.heal_part`): nur erfasste Wunden; nach 6 Spielstunden 0,04 je Spieltag ×
  Faktoren (gereinigt 1,5 · abgedeckt 1,3 · geschont 1,4 · genäht 1,8 · hungrig 0,3 · Fremdkörper 0,1). Über 0,85 Schaden
  keine Selbstheilung; verlorene Teile wachsen nicht nach. Annahmen (`unverified`).
- **Reinigen** mit Wasser in 2 m; **Hygiene:** Abfall (verdorbene Portionen, tierische Reste) in 8 m macht das Wasser unbrauchbar.
  **Abdecken** mit Fell, Pflanzenfaser, Blattgewebe oder Wachs aus der Hand.
- **Eingriffe:** Splitter entfernen (Schneide), Wunde nähen (Nadel + Faden), Zahnbohrung und Trepanation (Bohrspitze, nur Kopf;
  Trepanation ab 0,4 Schaden, Druckentlastung erlaubt Heilung über der Grenze). Risiko je Eingriff (0,05–0,45) mit Zusatzschaden,
  Erfahrung senkt es bis auf die Hälfte. Keine Krankheiten, keine Diagnose (1.29).
- Verhalten: Wesen waschen eigene und Wunden sichtbarer Vertrauter aus, wenn Wasser nah ist (Budget je Tag).
