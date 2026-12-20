class_name Plant
extends RefCounted
## Eine Pflanze als Datensatz (Alpha 1.5, docs/ecology.md): Biomasse in Teilen (kg Trockenmasse), Zustand, Alter.
## Die Pflanze ist die einzige Quelle der Wahrheit; ihr Weltobjekt zeigt nur an. Die Frucht liegt NICHT hier, sondern
## ist die Menge der gebundenen Nahrungsquelle (FoodSource, Frischmasse) – eine Zahl, keine Kopie (Plan E4).

const STAGES := ["samen", "keimling", "jung", "reif", "tot"]
const STAGE_LABEL := {"samen": "Samen", "keimling": "Keimling", "jung": "jung", "reif": "reif", "tot": "tot"}

var id: int = 0
var species: String = ""          # Excel-Pflanze, z. B. P007
var position := Vector3.ZERO
var cell: int = -1                # Index der Rasterzelle des Ökosystems (2 × 2 m)
var col := Vector2i(-1, -1)       # Geländespalte, in der die Pflanze wurzelt
var stage: String = "reif"
var age_d: float = 0.0            # Alter in Biotagen
var leaf: float = 0.0
var wood: float = 0.0
var root: float = 0.0
var reserve: float = 0.0
var n: float = 0.0                # Stickstoff in der lebenden Pflanze [kg] (ohne Frucht – deren N hängt fest an der Fruchtmasse)
var damage: float = 0.0           # 0…1
var dormant: bool = false         # Winterruhe (Anzeige als Zustand „Winterruhe“)
var food_id: int = 0              # gebundene Nahrungsquelle (0 = keine)
var fruit_seen_kg: float = 0.0    # Fruchtmenge (frisch) nach dem letzten eigenen Schritt – Abnahme dazwischen = Ernte
var cause: String = ""            # Todesursache
var phase: String = ""            # Austrieb, Blüte, Frucht, Laubfall, Winterruhe (Anzeige)
var pend_h: int = 0               # Alpha 1.5 (AP9): fern gesparte Spielstunden bis zum nächsten (größeren) Schritt


func living_dm() -> float:
	return leaf + wood + root + reserve


func alive() -> bool:
	return stage != "tot"


## Zustand für die Anzeige: Lebensstufe, im Winter „Winterruhe“.
func state_label() -> String:
	if dormant and stage != "tot":
		return "Winterruhe"
	return str(STAGE_LABEL.get(stage, stage))


func to_dict() -> Dictionary:
	return {"id": id, "species": species, "pos": [position.x, position.y, position.z], "cell": cell, "col": [col.x, col.y], "stage": stage,
		"age_d": age_d, "leaf": leaf, "wood": wood, "root": root, "reserve": reserve, "n": n, "damage": damage, "dormant": dormant, "food_id": food_id,
		"fruit_seen_kg": fruit_seen_kg, "cause": cause, "phase": phase, "pend_h": pend_h}


static func from_dict(d: Dictionary) -> Plant:
	var p := Plant.new()
	p.id = int(d["id"])
	p.species = str(d["species"])
	var ps: Array = d.get("pos", [0, 0, 0])
	p.position = Vector3(float(ps[0]), float(ps[1]), float(ps[2]))
	p.cell = int(d.get("cell", -1))
	var c: Array = d.get("col", [-1, -1])
	p.col = Vector2i(int(c[0]), int(c[1]))
	p.stage = str(d.get("stage", "reif"))
	p.age_d = float(d.get("age_d", 0.0))
	for k in ["leaf", "wood", "root", "reserve", "n", "damage", "fruit_seen_kg"]:
		p.set(k, float(d.get(k, 0.0)))
	p.dormant = bool(d.get("dormant", false))
	p.food_id = int(d.get("food_id", 0))
	p.cause = str(d.get("cause", ""))
	p.phase = str(d.get("phase", ""))
	p.pend_h = int(d.get("pend_h", 0))
	return p
