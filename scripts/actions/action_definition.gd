class_name ActionDefinition
extends RefCounted
## Handlungstypen und ihre Eigenschaften. Dieselbe Tabelle wird später für
## Ollama-Vorschläge verwendet: nur hier definierte Typen sind ausführbar.

const STATUS_PLANNED := "planned"
const STATUS_RUNNING := "running"
const STATUS_SUCCEEDED := "succeeded"
const STATUS_FAILED := "failed"
const STATUS_CANCELLED := "cancelled"
const FINAL := [STATUS_SUCCEEDED, STATUS_FAILED, STATUS_CANCELLED]

## capabilities: benötigte Körperfähigkeiten (BodyCapabilities), Wert > 0 nötig
## target: "position" | "entity" | "entity_or_carried" | "none"
## on_load: Verhalten beim Laden eines Spielstands (siehe docs/save_format.md)
const TYPES := {
	"move_to": {"capabilities": ["locomotion"], "target": "position", "interruptible": true, "reserves": false, "on_load": "replan", "actors": ["creature", "animal"],
		"description": "Zu einer Position gehen (Wegsuche über NavigationService)."},
	"pick_up": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Eine Portion Nahrung von einer Quelle oder einen Gegenstand vom Boden aufnehmen."},
	"eat": {"capabilities": ["mouth"], "target": "entity_or_carried", "interruptible": true, "reserves": true, "on_load": "continue",
		"description": "Getragene Nahrung essen; ohne Greiffähigkeit direkt an der Quelle (langsamer)."},
	"drop": {"capabilities": [], "target": "none", "interruptible": false, "reserves": false, "on_load": "cancel",
		"description": "Getragenen Gegenstand am eigenen Standort ablegen."},
	"wait": {"capabilities": [], "target": "none", "interruptible": true, "reserves": false, "on_load": "continue", "actors": ["creature", "animal"],
		"description": "Eine bestimmte Zeit warten."},
	"request_food": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein anderes Wesen in Reichweite (3 m) mit einer sichtbaren Geste um Nahrung bitten."},
	"offer_food": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Getragene Portion einem anderen Wesen anbieten (reserviert, bis angenommen oder Zeitlimit)."},
	"give_food": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Getragene Portion auf eine Bitte hin übergeben (Reichweite 1,4 m)."},
	"decline_request": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine Bitte sichtbar ablehnen."},
	"raise_arms": {"capabilities": ["gesture"], "target": "none", "interruptible": true, "reserves": false, "on_load": "continue",
		"description": "Anhalten und die Arme heben (neutrale Ausdruckshandlung, kein festgelegter Zweck)."},
	"talk": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einem nahen Wesen (≤ 4 m) eine geprüfte, strukturierte Mitteilung machen (Prompt 5)."},
	# ── Prompt 6: Experimente, Werkzeuge, Gießen, Unterricht ──
	"inspect_object": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Gegenstand untersuchen (ansehen, beklopfen, anheben, Wärme prüfen) – nur wahrnehmbare Kategorien."},
	"equip_tool": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Gegenstand in die Greifhand nehmen (Reichweite, Masse, Griff, Temperatur geprüft)."},
	"strike_target": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Mit dem gehaltenen Gegenstand (oder der Hand) einmal auf ein Materialstück schlagen."},
	"deform_material": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Ein Materialstück durch mehrere Schläge verformen (jeder Schlag wirkt sofort, Abbruch behält den Zwischenstand)."},
	"connect_parts": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Stiel (Ziel) und Kopf mit Pflanzenfasern umwickeln (unterstützte Verbindungsmethode lashing)."},
	"disconnect_parts": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen zusammengesetzten Gegenstand lösen; alle Teile bleiben erhalten."},
	"place_in_heater": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Tiegel in die extern versorgte Testheizung setzen."},
	"pour_into_mold": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Geschmolzenen Tiegelinhalt am Griff in eine Gussform gießen (Temperatur, Flüssiganteil, Kapazität geprüft)."},
	"demonstrate_procedure": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein selbst erfolgreich ausgeführtes Verfahren sichtbar vorführen (echter Vorgang mit echten Gegenständen)."},
	"practice_procedure": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein gehörtes oder gesehenes Verfahren selbst üben (eigener Versuch)."},
	# ── Prompt 6B: Werkzeug- und Materialkette (Lagern, Verbauen, in den Tiegel legen) ──
	"deposit_in_storage": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Gehaltenes Stück an einem freien Platz eines realen Lagers ablegen (Kapazität, Temperatur geprüft)."},
	"place_building_part": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Gehaltenes Stück an einer Baustelle auf einen freien Platz setzen (Bauplan, Untergrund geprüft)."},
	"put_into_container": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Gehaltenes Stück in einen Tiegel legen (nur unterstützte Schmelzgüter, freies Volumen geprüft)."},
	# ── Alpha 1.4: Erdarbeiten ──
	"dig": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine Geländezelle mit der Hand oder dem gehaltenen Werkzeug abbauen (Arbeit je Zelle nach Härte; das Material liegt danach als Haufen am Boden)."},
	"take_bulk": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine Ladung Schüttgut von einem Haufen aufnehmen (höchstens die Tragegrenze; beide freien Hände tragen mehr)."},
	"dump_bulk": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Ladung Schüttgut abladen: sie geht in einem Haufen desselben Materials auf oder bildet einen neuen."},
	"compact": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Aus dem Schüttgut eines Haufens eine feste Geländezelle stampfen (verbraucht die Masse einer Zelle; das lose Volumen schrumpft auf das Zellvolumen)."},
	"place_prop": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Den gehaltenen Holzstab als Stütze unter eine Decke stellen (trägt die Zelle über sich wie fester Boden)."},
	# ── Alpha 1.5.1: Nahrung reicht ──
	"fish": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Am Ufer mit der Hand fischen (Ziel: Wasserspalte eines Gewässers in Reichweite); ein Fang nimmt reale Masse aus dem Fischbestand und wird eine getragene Portion."},
	"deposit_food": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Getragene Portion in einen Vorratsplatz legen (Kapazität geprüft); sie bleibt dort am Boden liegen, bis jemand sie aufnimmt."},
	# ── Alpha 1.6: Lebensbaum und Nachwuchs ──
	"bring_biomass_to_bed": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Getragene Portion ins Wurzelbeet eines nahen Lebensbaums legen (nur biologische Nahrung; sie wird dort verarbeitet und nährt den Nachwuchs)."},
	"contribute_to_founding": {"capabilities": [], "target": "none", "interruptible": false, "reserves": false, "on_load": "cancel",
		"description": "Sich ausdrücklich einem Gründungsprojekt für einen weiteren Lebensbaum geben (zählt einmal und nur für dieses Projekt; das Wesen stirbt). Nie aus eigenem Verhalten."},
	"inspect_tree": {"capabilities": [], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen nahen Lebensbaum ansehen (sichtbare Keimlinge, arbeitendes Beet)."},
	# ── Alpha 1.8: Steinwerkzeuge und Materialabtrag ──
	"knap": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Mit einem Schlagstein auf ein Steinstück schlagen: Abschlag vom Kern oder Retusche einer Kante (jeder Schlag wirkt sofort)."},
	"abrade": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Material abtragen: schneiden, schaben, bohren (Werkzeug in der Hand) oder schleifen (Werkstück in der Hand auf Sand oder Stein)."},
	"throw": {"capabilities": ["grasp"], "target": "entity_or_position", "interruptible": false, "reserves": false, "on_load": "cancel",
		"description": "Den gehaltenen Gegenstand auf ein Ziel werfen (Wurfparabel, Wucht aus dem Schwung)."},
	"paint": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Farbpulver (Ocker) auf einen Gegenstand oder einen Körper auftragen – Ausdruck ohne vorgegebene Bedeutung."},
	"drum": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Mit dem gehaltenen Gegenstand auf Holz schlagen (Klang, hörbar ohne Sichtlinie) – ohne vorgegebene Bedeutung."},
	"graze": {"capabilities": ["bite"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel", "actors": ["animal"],
		"description": "Tier: Blätter einer Pflanze abweiden (Abfuhr aus dem Ökosystem, gebucht)."},
	"feed": {"capabilities": ["bite"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel", "actors": ["animal"],
		"description": "Tier: an einer Nahrungsquelle, einer Portion oder einem Kadaver fressen (Reservierung, kein Bissen doppelt)."},
	"bite": {"capabilities": ["bite"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel", "actors": ["animal"],
		"description": "Tier: ein Lebewesen in Reichweite beißen (vorhandenes Schadensmodell)."},
	"attack_animal": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Mit dem gehaltenen Gegenstand nach einem Tier in Reichweite stoßen oder schlagen (Verteidigung, Jagd)."},
	"butcher": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Kadaver mit einer Schneide zerlegen: Fleisch, Fett, Innereien als Portionen, Knochen, Haut, Sehne, Horn als Werkstoff."},
	"hide_work": {"capabilities": ["grasp"], "target": "entity_or_position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Tierische Werkstoffe: Knochen spalten, Haut schaben, nähen (Nadel, Schnur, Häute), Körperhülle anziehen."},
	"bow": {"capabilities": ["grasp"], "target": "entity_or_position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Bogen: Holzstab und Schnur bespannen (op build) oder mit dem Bogen einen Pfeil schießen (op shoot)."},
	"fire": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Feuer: Feuerbohrer (drill), Schlagfeuer mit Feuerstein und Pyrit (strike), Fackel am Feuer entzünden (light), Brennstoff nachlegen (feed)."},
	"build_ladder": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Aus zwei Holmen, Sprossen und Bindungen eine Leiter binden (Verbund)."},
	"place_ladder": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die gehaltene Leiter an eine Wand stellen: verbindet zwei benachbarte Spalten senkrecht (Wegsuche)."},
	"fiber_work": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Faserarbeit: Fasern von einer Pflanze nehmen, ein Faserbündel zur Schnur drehen oder Fasern zu Korb, Matte oder Netz flechten."},
	# ── Alpha 1.11: Zähmung, Lastentragen, Landwirtschaft, Haltbarmachen (Prompt 8 §11–13) ──
	"approach_animal": {"capabilities": ["locomotion"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Sich einem Tier langsam nähern und ruhig bei ihm bleiben (gute Kontakte, solange es nicht flieht)."},
	"feed_animal": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einem Tier die getragene Portion geben (es frisst sie wirklich; Vertrauen wächst, garantiert aber nichts)."},
	"signal_follow": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Signal „folgen“: ein zahmes Tier, das es gelernt hat, folgt; sonst übt es die Antwort (gelernt wird mit Belohnung)."},
	"attach_carrying_gear": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einem zahmen, folgenden Tier das gehaltene Tragegeschirr anlegen."},
	"load_animal": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Gegenstand auf das Geschirr eines Tieres laden (Grenze: Tragfähigkeit)."},
	"unload_animal": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Last eines Tieres neben ihm abladen."},
	"collect_seed": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Samen einer Art aus dem Boden unter sich sammeln (Saatgut)."},
	"prepare_soil": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Boden vorbereiten: lockern und von anderen Pflanzen befreien (mit Grabstock schneller)."},
	"sow_seed": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Saatgut oder Körner säen (verbraucht die Saat)."},
	"water_plant": {"capabilities": ["grasp"], "target": "entity_or_position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Mit einem dichten Gefäß Wasser schöpfen (op fill) oder auf den Boden gießen (op pour)."},
	"seal_container": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Korb mit Fett oder Lehm abdichten (wird ein Wassergefäß)."},
	"harvest_part": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": true, "on_load": "cancel",
		"description": "Einen vorhandenen Ernteteil einer Pflanze ernten (wie Aufnehmen; zählt für das Wissen über Anbau)."},
	"transport_harvest": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Ernte in einen Vorrat legen."},
	"dry_food": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Portion zum Trocknen dünn ausbreiten (Luft und Sonne)."},
	"smoke_food": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Portion in den Rauch eines Feuers legen (Räuchern)."},
	"render_fat": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Fett nahe ans Feuer legen (auslassen, hält lange)."},
	"tan_hide": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine saubere Haut mit Innereien gerben (gegerbte Haut verrottet nicht)."},
	# ── Alpha 1.12: Siedlungen, gemeinsames Bauen, Besitz, Tausch (Prompt 9 §16), Hebel, Schlitten, Spinnen, Weben ──
	"propose_project": {"capabilities": [], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein Bauprojekt vorschlagen (Baustelle nach Bauplan; andere erfahren es nur durch Wahrnehmung)."},
	"accept_project_task": {"capabilities": [], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Freiwillig eine offene Aufgabe eines bekannten Projekts übernehmen."},
	"collect_for_project": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein Bauteil für eine Projektaufgabe aufnehmen (wie In-die-Hand-Nehmen; das Teil ist für die Aufgabe reserviert)."},
	"withdraw_from_storage": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein Stück aus einem Lager nehmen (wie In-die-Hand-Nehmen)."},
	"connect_building_parts": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Zwei verbaute Teile mit der gehaltenen Schnur verbinden (hält bis zur Reißkraft)."},
	"inspect_structure": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Bauzustand prüfen: fehlende Teile, offene und gerissene Verbindungen, Funktion."},
	"repair_connection": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine gerissene Verbindung mit neuer Schnur ersetzen."},
	"put_on_shelf": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Etwas auf ein fertiges Lagergestell legen (über der Tragkraft reißt eine Verbindung)."},
	"assert_claim": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Besitzanspruch äußern (nur Hörende kennen ihn; kein unsichtbarer Schutz)."},
	"propose_trade": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen Tausch anbieten: eigener Gegenstand gegen einen Gegenstand des anderen."},
	"accept_trade": {"capabilities": [], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Auf ein Tauschangebot antworten (eigene Bewertung: annehmen oder ablehnen)."},
	"exchange_items": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Angenommenen Tausch übergeben (beide in Reichweite; in einem Schritt oder gar nicht)."},
	"lever_lift": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine schwere Last mit einem Holzstab über einen Stein als Drehpunkt bewegen (Hebelgesetz)."},
	"drag": {"capabilities": ["locomotion"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine Last über den Boden oder auf einem Schlitten ziehen (Gleitreibung)."},
	"spin": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Mit der Spindel aus Fasern Garn spinnen."},
	"weave": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Am Webrahmen aus Garn ein Textil weben."},
	# ── Alpha 1.11 (D19): Gären, Salz, Bienen, Öl, Wachs ──
	"ferment_food": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Portion (Frucht, Korn, Blätter, Knolle) in ein dichtes Gefäß geben – sie gärt mit dem Wasser darin."},
	"take_ferment": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Eine Portion aus dem Gäransatz eines Gefäßes nehmen (Bier, Wein, Essig, Sauerkohl, Sauerteig – oder Verdorbenes)."},
	"salt_food": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Die getragene Portion mit Salz einsalzen (hält länger)."},
	"scrape_salt": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Auskristallisiertes Salz aus einem Gefäß kratzen (nach dem Verdunsten von Meerwasser)."},
	"harvest_hive": {"capabilities": ["grasp"], "target": "none", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Honig und Waben aus einem Bienenvolk nehmen (die Bienen stechen; Rauch beruhigt sie)."},
	"place_hive": {"capabilities": ["grasp"], "target": "position", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen offenen Korb hinstellen – ein freier Hohlraum für einen Bienenschwarm."},
	"press_oil": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ölhaltige Samen zerdrücken und pressen (mit einem Stein in der Hand mehr Öl)."},
	"make_candle": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Ein Wachsstück um eine Schnur kneten – eine Kerze."},
	"coat_tablet": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Warmes Wachs dünn auf ein flaches Holzstück streichen – eine Wachstafel."},
	# ── Alpha 1.7: Vererbung ──
	"deposit_biological_part": {"capabilities": ["grasp"], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einen biologischen Körperteil eines toten Wesens ins Wurzelbeet eines nahen Lebensbaums geben (überträgt nur die Merkmale dieses Teils; Prothesen nie)."},
	"show_regard": {"capabilities": [], "target": "entity", "interruptible": true, "reserves": false, "on_load": "cancel",
		"description": "Einem nahen Wesen sichtbar Bewunderung oder Abscheu über sein ungewohntes Aussehen zeigen (Ausdruck, keine Wirkung auf den anderen)."},
}


const LABELS := {"move_to": "Gehen", "pick_up": "Aufnehmen", "eat": "Essen", "drop": "Ablegen", "wait": "Warten",
	"request_food": "Um Nahrung bitten", "offer_food": "Nahrung anbieten", "give_food": "Nahrung geben",
	"decline_request": "Bitte ablehnen", "raise_arms": "Arme heben", "talk": "Sprechen", "show_regard": "Bewunderung oder Abscheu zeigen",
	"inspect_object": "Untersuchen", "equip_tool": "In die Hand nehmen", "strike_target": "Schlagen", "deform_material": "Verformen",
	"connect_parts": "Verbinden", "disconnect_parts": "Lösen", "place_in_heater": "In die Heizung setzen", "pour_into_mold": "Gießen",
	"demonstrate_procedure": "Vorführen", "practice_procedure": "Üben",
	"deposit_in_storage": "Einlagern", "place_building_part": "Verbauen", "put_into_container": "In den Tiegel legen", "dig": "Graben", "take_bulk": "Schüttgut aufnehmen", "dump_bulk": "Schüttgut abladen", "compact": "Verbauen und Verdichten", "place_prop": "Stütze setzen"}

const TECH_TYPES := ["inspect_object", "equip_tool", "strike_target", "deform_material", "connect_parts", "disconnect_parts",
	"place_in_heater", "pour_into_mold", "demonstrate_procedure", "practice_procedure",
	"deposit_in_storage", "place_building_part", "put_into_container"]


static func label(t: String) -> String:
	return LABELS.get(t, t)


static func has_type(t: String) -> bool:
	return TYPES.has(t)


static func info(t: String) -> Dictionary:
	return TYPES.get(t, {})


## Alpha 1.9: welche Akteure eine Handlung ausführen dürfen ("actors" in TYPES; ohne Angabe nur Pflanzenwesen).
static func allows(t: String, kind: String) -> bool:
	return kind in TYPES.get(t, {}).get("actors", ["creature"])
