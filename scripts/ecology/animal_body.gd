class_name AnimalBody
extends RefCounted
## Alpha 1.9 (Plan T4): Körperbauplan eines Tieres aus dem gemeinsamen `BodyPlan`.
## Vierbeiner: Rumpf (Wurzel), Hals, Kopf, vier Beine aus Ober- und Unterabschnitt, Schwanz. Maße relativ zur
## Körperlänge L (Excel „Größe“ der Stufe × Größe des Individuums × Gen size_factor). Masse = Modellvolumen × Dichte
## von Tiergewebe (`animal_tissue`), wie bei den Wesen aus dem Bauplan.

const LEGS := ["fl", "fr", "hl", "hr"]      # vorn links/rechts, hinten links/rechts


## Körperlänge [m] eines Tieres.
static func length_m(sd: Dictionary, size: float, genes: Dictionary) -> float:
	return float(sd.get("size_cm", 100.0)) / 100.0 * size * float(genes.get("size_factor", 1.0))


## pr = Proportionen der Art (AnimalSystem.proportions: Körperbau aus animals.json, von der Art überschrieben).
static func build(species_key: String, pr: Dictionary, sd: Dictionary, size: float, genes: Dictionary, seed: int) -> BodyPlan:
	var bp := BodyPlan.new()
	bp.species_id = str(sd.get("excel", species_key))
	bp.plan_seed = seed
	bp.genes = genes.duplicate(true)
	var L := length_m(sd, size, genes)
	var tl := L * float(pr.get("torso_len", 0.5))
	var tw := L * float(pr.get("torso_w", 0.22))
	var th := L * float(pr.get("torso_h", 0.24))
	var leg := L * float(pr.get("leg_len", 0.4))
	var lw := L * float(pr.get("leg_w", 0.06))
	var mat := "animal_tissue"
	bp.add_part({"id": "torso", "type": "torso", "function": "rumpf", "material_id": mat, "shape": "ellipsoid",
		"size": [tw, th, tl], "parent": "", "attach": [0.0, leg, 0.0], "joint": "root", "extent": "center", "side": "", "excel_ref": "KT001"})
	bp.add_part({"id": "neck", "type": "neck", "function": "hals", "material_id": mat, "shape": "cylinder",
		"size": [tw * 0.36, th * 0.75, tw * 0.36], "parent": "torso", "attach": [0.0, th * 0.25, tl * 0.42], "rot": [-0.7, 0.0, 0.0],
		"joint": "neck", "extent": "up", "side": ""})
	var hl := L * float(pr.get("head_len", 0.2))
	bp.add_part({"id": "head", "type": "head", "function": "kopf", "material_id": mat, "shape": "ellipsoid",
		"size": [tw * 0.55, th * 0.5, hl], "parent": "neck", "attach": [0.0, th * 0.7, hl * 0.25], "joint": "head", "extent": "center", "side": "",
		"excel_ref": "KT004"})
	for s: String in LEGS:
		var front: bool = s.begins_with("f")
		var x: float = tw * 0.32 * (-1.0 if s.ends_with("l") else 1.0)
		var z := tl * (0.32 if front else -0.32)
		bp.add_part({"id": "leg_%s_upper" % s, "type": "leg_upper", "function": "bein", "material_id": mat, "shape": "cylinder",
			"size": [lw, leg * 0.5, lw], "parent": "torso", "attach": [x, -th * 0.2, z], "joint": "hip_%s" % s, "extent": "down",
			"side": "l" if s.ends_with("l") else "r", "excel_ref": "KT010" if front else "KT008"})
		bp.add_part({"id": "leg_%s_lower" % s, "type": "leg_lower", "function": "bein", "material_id": mat, "shape": "cylinder",
			"size": [lw * 0.75, leg * 0.5, lw * 0.75], "parent": "leg_%s_upper" % s, "attach": [0.0, -leg * 0.5, 0.0], "joint": "knee_%s" % s,
			"extent": "down", "side": "l" if s.ends_with("l") else "r"})
	if float(pr.get("tail_len", 0.22)) > 0.0:
		bp.add_part({"id": "tail", "type": "tail", "function": "schwanz", "material_id": mat, "shape": "cylinder",
			"size": [tw * 0.14, tw * 0.14, L * float(pr.get("tail_len", 0.22))], "parent": "torso", "attach": [0.0, th * 0.2, -tl * 0.5],
			"rot": [0.4, 0.0, 0.0], "joint": "tail", "extent": "back", "side": "", "excel_ref": "KT016"})
	if float(pr.get("horn_len", 0.0)) > 0.0:
		for side in ["l", "r"]:
			bp.add_part({"id": "horn_%s" % side, "type": "horn", "function": "horn", "material_id": "antler", "shape": "cylinder",
				"size": [tw * 0.06, L * float(pr["horn_len"]), tw * 0.06], "parent": "head",
				"attach": [tw * 0.15 * (-1.0 if side == "l" else 1.0), th * 0.2, 0.0], "rot": [-0.4, 0.0, 0.3 * (-1.0 if side == "l" else 1.0)],
				"joint": "horn_%s" % side, "extent": "up", "side": side})
	return bp


## Höhe des Rumpfrückens über dem Boden [m] (Treffer, Sicht).
static func height_m(plan: BodyPlan) -> float:
	if not plan.parts.has("torso"):
		return 0.5
	var t: Dictionary = plan.parts["torso"]
	return float((t["attach"] as Array)[1]) + float((t["size"] as Array)[1]) * 0.5


## Neue Maße bei Wachstum: Teile behalten ihre IDs und ihren Zustand, nur Größen und Anschlüsse werden skaliert.
static func rescale(plan: BodyPlan, factor: float) -> void:
	for pid in plan.parts:
		var p: Dictionary = plan.parts[pid]
		var sz: Array = p["size"]
		p["size"] = [float(sz[0]) * factor, float(sz[1]) * factor, float(sz[2]) * factor]
		var at: Array = p["attach"]
		p["attach"] = [float(at[0]) * factor, float(at[1]) * factor, float(at[2]) * factor]


## Fähigkeiten: Gehen mit mindestens drei Beinen (Ober- und Unterabschnitt vorhanden); Tempo ∝ Beine und Schaden.
static func capabilities(plan: BodyPlan, health: Health) -> Dictionary:
	var legs := 0
	var dmg := 0.0
	for s in LEGS:
		if plan.is_present("leg_%s_upper" % s) and plan.is_present("leg_%s_lower" % s):
			legs += 1
			dmg += maxf(health.damage_of("leg_%s_upper" % s), health.damage_of("leg_%s_lower" % s))
	var walk := legs >= 3
	var loco := 0.0
	if walk:
		loco = (float(legs) / 4.0) * clampf(1.0 - dmg / float(legs), 0.1, 1.0) * clampf(1.0 - health.damage_of("torso"), 0.2, 1.0)
	return {"can_walk": walk, "walk_reason": "" if walk else "nur %d Beine" % legs, "locomotion": loco, "legs": legs,
		"bite": 1.0 if plan.is_present("head") else 0.0, "grasp": 0.0}


## Teilmasse je Kadaver-Anteil: Summe = Körpermasse (Plan T13). fractions aus der Art (Annahmen).
static func carcass_split(mass_kg: float, fractions: Dictionary) -> Dictionary:
	var keys := fractions.keys()
	keys.sort()
	var out := {}
	var s := 0.0
	for k in keys:
		if k == "rest":
			continue
		var m := mass_kg * float(fractions[k])
		out[k] = m
		s += m
	out["rest"] = maxf(0.0, mass_kg - s)
	return out
