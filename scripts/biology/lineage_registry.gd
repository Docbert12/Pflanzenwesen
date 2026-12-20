class_name LineageRegistry
extends RefCounted
## Alpha 1.6 (Plan L8, docs/lineage.md): Abstammung als Grundgerüst. Je Wesen ein Eintrag: Ursprungsbaum, Generation,
## Geburtszeit, Herkunft des Bauplans, biologische Quellen (ab 1.7 Merkmale), spätere eigene Körperänderungen.
## Einträge bleiben auch nach dem Tod (historische Referenz). Der Spieler sieht alles; Wesen kennen davon nur, was sie
## wahrgenommen haben (keine Abfrage aus dem Verhalten).

var records: Dictionary = {}     # Wesen-ID → {tree, generation, born_t, plan, sources, changes, name}


func ensure_founders(creatures: Dictionary, tree_id: int) -> void:
	for cid in SaveManager.sorted_keys(creatures):
		if not records.has(cid):
			var cr: Creature = creatures[cid]
			records[cid] = {"tree": tree_id, "generation": 0, "born_t": 0.0, "plan": "Startbevölkerung (Startwert %d)" % cr.plan_seed,
				"sources": [], "changes": [], "name": cr.display_name}


## Neues Wesen eines Baums. Generation = Generation des Baums (Baum der Karte 1, ein gegründeter Baum eins mehr als sein
## Ursprungsbaum) – vereinfachtes Grundgerüst ohne Eltern-Wesen; Eltern und Merkmale kommen mit der Vererbung (1.7).
func add_child(cid: int, name: String, tree_id: int, generation: int, born_t: float, plan_note: String, sources: Array) -> void:
	records[cid] = {"tree": tree_id, "generation": generation, "born_t": born_t, "plan": plan_note,
		"sources": sources.duplicate(true), "changes": [], "name": name}


func note_change(cid: int, t: float, what: String) -> void:
	if records.has(cid):
		var ch: Array = records[cid]["changes"]
		ch.append({"t": snappedf(t, 0.1), "was": what})
		while ch.size() > 20:
			ch.pop_front()


func to_dict() -> Array:
	var out: Array = []
	for cid in SaveManager.sorted_keys(records):
		out.append([int(cid), records[cid].duplicate(true)])
	return out


func from_list(l: Array) -> void:
	records.clear()
	for e in l:
		records[int(e[0])] = (e[1] as Dictionary).duplicate(true)
