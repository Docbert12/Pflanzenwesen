# Gemeinschaften und Regeln (Alpha 1.14)

Quelle der Wahrheit: `scripts/social/group_system.gd`, `group_membership.gd`, `norm_system.gd`, `reputation_system.gd`,
`leadership_system.gd`, `scripts/culture/cultural_transmission.gd`; Werte `data/config/society.json` (Spielwerte, Annahmen).

## Gemeinschaften
- Entstehen nur durch einen Vorgang: **gründen** (Interessen, Name, Ursprung), **einladen** (nur Mitglieder, in Hörweite),
  **antworten** (eigene Bewertung aus Vertrauen zum Einladenden, Bekanntschaft mit Mitgliedern, gemeinsamen Interessen,
  eigenen Bedürfnissen – oder ausdrücklich ja/nein), **verlassen**, **Ausschluss** nur über einen Streit mit Abstimmung.
- Mitgliedschaft hält Eintritt, Art (Gründung, Einladung, Abspaltung), Einladenden und Anerkennung fest.
- **Abspaltung:** neue Gemeinschaft mit Ursprung, Grund und Startort; erzeugt keine Nahrung, keine Stücke; ob sie fortzieht
  (≥ 6 m vom Start), prüft `split_check`.

## Regeln
- Typen: Nahrung mit Hungrigen teilen, Gemeinschaftsvorrat nur bei Hunger nutzen, Besitzansprüche achten, bei vereinbarten
  Projekten helfen, am besonderen Ort nichts wegnehmen.
- Bekannt wird eine Regel nur durch **Vorschlag** in Hör-/Sichtweite (Sicherheit 0,8), **Gespräch** (Kette der Erzähler,
  Sicherheit 0,6 × Vertrauen) oder Beobachtung. Mit 15 % (fest aus den IDs) wird sie **missverstanden** – wer sie missversteht,
  erkennt keinen Verstoß.
- **Verstoß** nur erkannt, wenn ein Wesen, das die Regel richtig kennt, die Handlung wahrnimmt (kein globaler Detektor):
  Bitte um Nahrung abgelehnt, aus dem Vorrat genommen ohne Hunger, beanspruchtes Stück genommen, Projektaufgabe abgebrochen,
  am besonderen Ort genommen. Folge: Vertrauen und Ruf beim Beobachter sinken, Ereignis `norm_violation_seen`.
- Haltung zur Regel (dafür/dagegen) nach Hilfsbereitschaft, Vertrauen zum Urheber, Geselligkeit; Hunger macht eine
  Vorratsregel weniger annehmbar.

## Ruf und Vorurteile
- Ruf aus Sicht eines Wesens nur aus eigenen Beobachtungen (Verstöße, Einhaltung).
- Haltung zu einer **sichtbaren Merkmalsgruppe** (Farbton-Stufe, Größenklasse, Blattform): schlechte Erfahrungen mit Einzelnen
  verallgemeinern (Faktor 0,25), gute persönliche Erfahrungen schwächen sie wieder ab; höchstens ±0,8.

## Führung
- Jedes Mitglied erkennt selbst eine Führung an (Vertrauen, Ruf, Erfahrung, Vitalität). Die Führung schlägt vor; jedes Mitglied
  antwortet mit eigenen Bedürfnissen (zustimmen, verhandeln, ausweichen, verweigern). Keine Befehlsgewalt, keine gesetzte
  Handlung.

## Oberfläche
Taste **U** (Gemeinschaftsfenster): Weltfakten, Überzeugungen und Gerüchte des ausgewählten Wesens, Spielerdiagnose getrennt.
