class_name Structure
extends RefCounted
## Einfaches Einzelbauwerk an einer Baustelle (Prompt 6B; gemeinsames Bauen folgt in Prompt 9).
## Ein Bauwerk besteht aus Plätzen (slots) nach einem im Code unterstützten, parametrisierten
## Bauplan. Ein verbautes Teil bleibt dasselbe Weltobjekt mit Masse, Material und Temperatur;
## das Bauwerk führt nur Verweise. Ein Name allein verleiht keine Funktion (StructureSystem.evaluate).

var id: int = 0
var blueprint: String = "steinreihe"
var label: String = ""
var position := Vector3.ZERO      # Ursprung am Boden (erster Platz)
var heading: float = 0.0          # Richtung der Reihe (Drehung um y)
var slots: Array = []             # [{"local": [x, y, z], "part_id": int}]
var initiator: int = 0            # Wesen, das die Baustelle angelegt hat (0 = Testaufbau)
var origin: String = "test_equipment"
var status: String = "geplant"    # geplant | im Bau | fertig
var created_t: float = 0.0
var history: Array = []
# Alpha 1.12 (Prompt 9): nur bei Bauplänen aus settlement.json belegt, nur dann gespeichert
var joints: Array = []            # [{joint, cord, hold_n, by, t, broken?}] Verbindungen mit Schnur
var storage_id: int = 0           # Lagerplatz, der aus dem Bauwerk entstand (markierter Lagerplatz)
var fence_cols: Array = []        # vom Zaun gesperrte Spalten (nicht gespeichert; nach dem Laden neu bestimmt)
var shelf_items: Array = []       # Gegenstände auf einem Lagergestell
var project_id: int = 0           # gemeinsames Projekt, zu dem das Bauwerk gehört


func add_history(t: float, what: String) -> void:
	history.append({"t": snappedf(t, 0.01), "what": what})
	while history.size() > 30:
		history.pop_front()


func filled() -> int:
	var n := 0
	for s in slots:
		if int(s.get("part_id", 0)) != 0:
			n += 1
	return n


func to_dict() -> Dictionary:
	return {"id": id, "blueprint": blueprint, "label": label, "position": [position.x, position.y, position.z], "heading": heading,
		"slots": slots.duplicate(true), "initiator": initiator, "origin": origin, "status": status, "created_t": created_t,
		"history": history.duplicate(true)}.merged({"joints": joints.duplicate(true)} if not joints.is_empty() else {}).merged(
		{"storage_id": storage_id} if storage_id != 0 else {}).merged({"shelf_items": shelf_items.duplicate()} if not shelf_items.is_empty() else {}).merged(
		{"project_id": project_id} if project_id != 0 else {})


static func from_dict(d: Dictionary) -> Structure:
	var s := Structure.new()
	s.id = int(d["id"])
	s.blueprint = str(d.get("blueprint", "steinreihe"))
	s.label = str(d.get("label", ""))
	var p: Array = d.get("position", [0, 0, 0])
	s.position = Vector3(p[0], p[1], p[2])
	s.heading = float(d.get("heading", 0.0))
	for sl in d.get("slots", []):
		var e: Dictionary = sl.duplicate(true)
		e["part_id"] = int(e.get("part_id", 0))
		s.slots.append(e)
	s.initiator = int(d.get("initiator", 0))
	s.origin = str(d.get("origin", "test_equipment"))
	s.status = str(d.get("status", "geplant"))
	s.created_t = float(d.get("created_t", 0.0))
	s.history = d.get("history", []).duplicate(true)
	for j in d.get("joints", []):
		var e: Dictionary = (j as Dictionary).duplicate(true)
		e["joint"] = int(e.get("joint", 0))
		e["cord"] = int(e.get("cord", 0))
		e["by"] = int(e.get("by", 0))
		s.joints.append(e)
	s.storage_id = int(d.get("storage_id", 0))
	for v in d.get("shelf_items", []):
		s.shelf_items.append(int(v))
	s.project_id = int(d.get("project_id", 0))
	return s
