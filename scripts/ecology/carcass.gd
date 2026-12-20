class_name Carcass
extends RefCounted
## Alpha 1.9 (Plan T13): Kadaver eines toten Tieres. Teile (kg) aus der Körpermasse: Fleisch, Fett, Innereien (essbar),
## Knochen, Haut, Sehne, Horn (Werkstoffe), Rest. Summe beim Tod = Körpermasse. Teile verlassen den Kadaver nur durch
## Fressen, Zerlegen oder Zerfall (AnimalSystem bucht jeden Abgang).

var id: int = 0
var species: String = ""
var from_animal: int = 0
var position := Vector3.ZERO
var died_t: float = 0.0
var mass_kg: float = 0.0
var parts: Dictionary = {}
var start_parts: Dictionary = {}
var butchered: bool = false
var stage: int = 0


func remaining_kg() -> float:
	var s := 0.0
	for k in parts:
		s += float(parts[k])
	return s


func to_dict() -> Dictionary:
	return {"id": id, "species": species, "from": from_animal, "position": [position.x, position.y, position.z], "died_t": died_t,
		"mass_kg": mass_kg, "parts": parts.duplicate(), "start_parts": start_parts.duplicate(), "butchered": butchered, "stage": stage}


static func from_dict(d: Dictionary) -> Carcass:
	var c := Carcass.new()
	c.id = int(d.get("id", 0))
	c.species = str(d.get("species", ""))
	c.from_animal = int(d.get("from", 0))
	var p: Array = d.get("position", [0, 0, 0])
	c.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	c.died_t = float(d.get("died_t", 0.0))
	c.mass_kg = float(d.get("mass_kg", 0.0))
	for k in d.get("parts", {}):
		c.parts[k] = float(d["parts"][k])
	for k in d.get("start_parts", {}):
		c.start_parts[k] = float(d["start_parts"][k])
	c.butchered = bool(d.get("butchered", false))
	c.stage = int(d.get("stage", 0))
	return c
