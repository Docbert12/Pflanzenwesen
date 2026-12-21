class_name FoodItem
extends RefCounted
## Eine entnommene Nahrungsportion (getragen oder am Boden liegend).

var id: int = 0
var food_id: String = ""
var kind: String = ""
var mass_kg: float = 0.0
var energy_j_per_kg: float = 0.0
var nutrients_g_per_kg: float = 0.0
var carrier_id: int = 0          # 0 = liegt am Boden
var position: Vector3
var source_id: int = 0
var reserved_by: int = 0         # Reservierungs-ID oder 0
var cooked: float = 0.0          # Alpha 1.10: gegart 0..1 (verdaulicher, hält länger; nur gespeichert, wenn > 0)
var dried: float = 0.0           # Alpha 1.11: getrocknet 0..1 (an Luft und Sonne; hält länger; nur gespeichert, wenn > 0)
var smoked: float = 0.0          # Alpha 1.11: geräuchert 0..1 (im Rauch eines Feuers)
var rendered: float = 0.0        # Alpha 1.11: ausgelassen 0..1 (Fett am Feuer → Talg)


func props() -> Dictionary:
	return {"food_id": food_id, "kind": kind, "energy_j_per_kg": energy_j_per_kg, "nutrients_g_per_kg": nutrients_g_per_kg}


func to_dict() -> Dictionary:
	return {"id": id, "food_id": food_id, "kind": kind, "mass_kg": mass_kg, "energy_j_per_kg": energy_j_per_kg,
		"nutrients_g_per_kg": nutrients_g_per_kg, "carrier_id": carrier_id, "position": [position.x, position.y, position.z], "source_id": source_id}.merged({"cooked": cooked} if cooked > 0.0 else {}).merged(
		{"dried": dried} if dried > 0.0 else {}).merged({"smoked": smoked} if smoked > 0.0 else {}).merged({"rendered": rendered} if rendered > 0.0 else {})


static func from_dict(d: Dictionary) -> FoodItem:
	var it := FoodItem.new()
	it.id = int(d["id"])
	it.food_id = str(d["food_id"])
	it.kind = str(d.get("kind", ""))
	it.mass_kg = float(d["mass_kg"])
	it.energy_j_per_kg = float(d["energy_j_per_kg"])
	it.nutrients_g_per_kg = float(d["nutrients_g_per_kg"])
	it.carrier_id = int(d.get("carrier_id", 0))
	it.position = Vector3(d["position"][0], d["position"][1], d["position"][2])
	it.source_id = int(d.get("source_id", 0))
	it.cooked = float(d.get("cooked", 0.0))
	it.dried = float(d.get("dried", 0.0))
	it.smoked = float(d.get("smoked", 0.0))
	it.rendered = float(d.get("rendered", 0.0))
	return it


## Alpha 1.11: Verderbfaktor aus dem Haltbarmachen (1 = wie frisch); Werte aus agriculture.json → preserve.
func preserve_factor(pc: Dictionary) -> float:
	var f := 1.0
	if dried > 0.0:
		f *= 1.0 - float(pc.get("dry_spoil_factor", 0.8)) * dried
	if smoked > 0.0:
		f *= 1.0 - float(pc.get("smoke_spoil_factor", 0.7)) * smoked
	if rendered > 0.0:
		f *= 1.0 - float(pc.get("render_spoil_factor", 0.9)) * rendered
	return f
