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


## Alpha 1.9: dieselbe Nahrung im selben Zustand? Verglichen werden alle gespeicherten Angaben außer Kennung, Menge und Ort – was spätere
## Versionen ergänzen (gegart, getrocknet …), zählt damit von selbst mit. Zahlen dürfen um 5 % abweichen, sie werden beim Zusammenlegen gemittelt.
const OWN_FIELDS := ["id", "food_id", "kind", "mass_kg", "carrier_id", "position", "source_id"]


func can_join(o: FoodItem) -> bool:
	if o == null or o == self or food_id != o.food_id or kind != o.kind:
		return false
	var a := to_dict()
	var b := o.to_dict()
	for k in a.merged(b):
		if k in OWN_FIELDS:
			continue
		var x = a.get(k, 0.0)
		var y = b.get(k, 0.0)
		if (typeof(x) == TYPE_FLOAT or typeof(x) == TYPE_INT) and (typeof(y) == TYPE_FLOAT or typeof(y) == TYPE_INT):
			if absf(float(x) - float(y)) > 0.05 * maxf(1.0, maxf(absf(float(x)), absf(float(y)))):
				return false
		elif x != y:
			return false
	return true


## Nimmt die ganze Menge von o auf; Energie, Nährstoffe und jeder Anteil bleiben als Summe erhalten (Mittel nach Masse).
func join(o: FoodItem) -> void:
	var t := mass_kg + o.mass_kg
	if t > 0.0:
		var a := to_dict()
		var b := o.to_dict()
		for k in a.merged(b):
			if not k in OWN_FIELDS and typeof(get(k)) == TYPE_FLOAT:
				var x := float(a.get(k, 0.0))
				var y := float(b.get(k, 0.0))
				if x != y:
					set(k, (x * mass_kg + y * o.mass_kg) / t)
	mass_kg = t
	o.mass_kg = 0.0


func props() -> Dictionary:
	return {"food_id": food_id, "kind": kind, "energy_j_per_kg": energy_j_per_kg, "nutrients_g_per_kg": nutrients_g_per_kg}


func to_dict() -> Dictionary:
	return {"id": id, "food_id": food_id, "kind": kind, "mass_kg": mass_kg, "energy_j_per_kg": energy_j_per_kg,
		"nutrients_g_per_kg": nutrients_g_per_kg, "carrier_id": carrier_id, "position": [position.x, position.y, position.z], "source_id": source_id}.merged({"cooked": cooked} if cooked > 0.0 else {})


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
	return it
