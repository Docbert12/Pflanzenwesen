class_name PackAnimal
extends RefCounted
## Alpha 1.11 (Prompt 8 §12, Plan Z6): Lastentragen – die erste praktische Tiernutzung.
## Voraussetzungen: Vierbeiner mit Tragfähigkeit (Excel-Stufe carry_kg > 0), zahm und folgend gegenüber dem Wesen,
## ein tatsächlich vorhandenes Tragegeschirr (Verbund aus Haut und Schnur, Methode „geschirr“; Testausrüstung gekennzeichnet).
## Last: echte Gegenstände (Stücke, Verbünde, Portionen) mit carrier_id = Tier; sie folgen dem Rücken des Tieres, erhöhen
## die bewegte Masse (Bewegungsenergie) und verlangsamen. Beim Ablegen oder Tod bleibt alles als Gegenstand liegen –
## keine Teleportation zwischen Tier und Wesen (Übergabe nur in Reichweite).

static func cfg(ctx: LifeContext) -> Dictionary:
	return AnimalRelation.cfg(ctx).get("carrying", {})


## Tragegeschirr bauen: Hautstücke (Fläche ≥ min_hide_m2 zusammen) und eine Schnur (Reißkraft ≥ min_cord_n).
static func build_gear(ctx: LifeContext, actor_id: int, hide_ids: Array, cord_id: int, test_equipment: bool = false) -> Dictionary:
	var c := cfg(ctx)
	var area := 0.0
	var hides: Array = []
	for hid in hide_ids:
		var h: MaterialPiece = ctx.material_pieces.get(int(hid), null)
		if h == null or str(h.lithic.get("part", "")) != "hide" or h.assembly_id != 0:
			return {"ok": false, "message": "#%d ist keine freie Haut" % int(hid)}
		area += h.dims_m.x * h.dims_m.y
		hides.append(h)
	if area < float(c.get("min_hide_m2", 0.25)):
		return {"ok": false, "message": "zu wenig Haut für ein Geschirr (%.2f m² von %.2f m²)" % [area, float(c.get("min_hide_m2", 0.25))]}
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if cord == null or str(cord.lithic.get("kind", "")) != "cord" or cord.assembly_id != 0:
		return {"ok": false, "message": "keine freie Schnur"}
	var brk := float(cord.lithic.get("break_n", 0.0)) * (1.0 - cord.wear)
	if brk < float(c.get("min_cord_n", 150.0)):
		return {"ok": false, "message": "Schnur zu schwach für ein Geschirr (%.0f N von %.0f N)" % [brk, float(c.get("min_cord_n", 150.0))]}
	var a := Assembly.new()
	a.origin = "test_equipment" if test_equipment else ("gebaut:#%d" % actor_id if actor_id != 0 else "")
	a.created_by = actor_id
	a.created_t = ctx.now()
	a.position = (hides[0] as MaterialPiece).position
	a.label = "Tragegeschirr" + (" (Testausrüstung)" if test_equipment else "")
	if ctx.sim.add_entity(a, "assembly") < 0:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	ctx.assemblies[a.id] = a
	for h in hides:
		ConstructionSystem._attach(ctx, a, h, "geschirr", 0.0)
		(h as MaterialPiece).carrier_id = 0
	ConstructionSystem._attach(ctx, a, cord, "gurt", 0.0)
	cord.carrier_id = 0
	a.grip_part_id = (hides[0] as MaterialPiece).id
	a.connections.append({"id": 1, "a": (hides[0] as MaterialPiece).id, "b": cord.id, "method": "geschirr", "binding_id": cord.id, "hold_n": brk,
		"capacity_j": 0.0, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	ctx.publish({"type": "gear_built", "actor": actor_id, "target": a.id, "position": a.position,
		"consequences": {"assembly": a.id, "hide_m2": snappedf(area, 0.001), "cord_n": snappedf(brk, 0.1), "test_equipment": test_equipment}, "visibility_m": 8.0})
	return {"ok": true, "id": a.id, "message": "Tragegeschirr #%d (Haut %.2f m², Gurt hält %.0f N)" % [a.id, area, brk]}


static func is_gear(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	for cn in a.connections:
		if str(cn.get("method", "")) == "geschirr":
			return true
	return false


## Trägt dieses Tier (falls es eines ist) den Gegenstand – als Geschirr oder als Last?
static func holds(ctx: LifeContext, animal_id: int, obj_id: int) -> bool:
	var an: Animal = ctx.animals.get(animal_id, null)
	return an != null and (int(an.carry.get("gear", 0)) == obj_id or obj_id in an.carry.get("load", []))


## Tragfähigkeit des Tieres [kg]: Excel-Stufe carry_kg × Größe × capacity_frac; höchstens, was der Gurt hält (F/g).
static func capacity_kg(ctx: LifeContext, an: Animal) -> float:
	var c := cfg(ctx)
	var base := float(an.stage_def(ctx).get("carry_kg", 0.0)) * an.size * float(an.genes.get("size_factor", 1.0)) * float(c.get("capacity_frac", 1.0))
	var g: Assembly = ctx.assemblies.get(int(an.carry.get("gear", 0)), null)
	if g != null:
		for cn in g.connections:
			if str(cn.get("method", "")) == "geschirr":
				base = minf(base, float(cn.get("hold_n", 0.0)) / 9.81)
	return base


static func load_kg(ctx: LifeContext, an: Animal) -> float:
	var s := 0.0
	for id in an.carry.get("load", []):
		s += _mass(ctx, int(id))
	return s


## Bewegte Masse auf dem Rücken: Last + Geschirr.
static func carried_kg(ctx: LifeContext, an: Animal) -> float:
	return load_kg(ctx, an) + ConstructionSystem.mass_of(ctx, int(an.carry.get("gear", 0)))


static func _mass(ctx: LifeContext, id: int) -> float:
	if ctx.items.has(id):
		return (ctx.items[id] as FoodItem).mass_kg
	return ConstructionSystem.mass_of(ctx, id)


static func speed_factor(ctx: LifeContext, an: Animal) -> float:
	var cap := maxf(0.1, capacity_kg(ctx, an))
	return clampf(1.0 - float(cfg(ctx).get("slow_at_full", 0.5)) * load_kg(ctx, an) / cap, 0.2, 1.0)


## Zusätzliche Leistung für die getragene Masse (wie die eigene Masse: move_cost × Masse × Weg ÷ dt).
static func carry_power(ctx: LifeContext, an: Animal, dt: float) -> float:
	if dt <= 0.0 or an.tick_moved_m <= 0.0:
		return 0.0
	return float(an.mcfg.get("move_cost_j_per_kg_m", 2.0)) * carried_kg(ctx, an) * an.tick_moved_m / dt


## Last und Geschirr folgen dem Rücken des Tieres.
static func sync(ctx: LifeContext, an: Animal) -> void:
	var back := an.position + Vector3(0, AnimalBody.height_m(an.plan) * 0.9, 0)
	var gid := int(an.carry.get("gear", 0))
	if ctx.assemblies.has(gid):
		var g: Assembly = ctx.assemblies[gid]
		g.position = back
		for pid in g.part_ids:
			var p: MaterialPiece = ctx.material_pieces.get(pid, null)
			if p != null:
				p.position = back
	for id in an.carry.get("load", []):
		_set_pos(ctx, int(id), back + Vector3(0, 0.05, 0))


static func _set_pos(ctx: LifeContext, id: int, p: Vector3) -> void:
	if ctx.items.has(id):
		(ctx.items[id] as FoodItem).position = p
	elif ctx.assemblies.has(id):
		var a: Assembly = ctx.assemblies[id]
		a.position = p
		for pid in a.part_ids:
			var mp: MaterialPiece = ctx.material_pieces.get(pid, null)
			if mp != null:
				mp.position = p
	elif ctx.material_pieces.has(id):
		(ctx.material_pieces[id] as MaterialPiece).position = p


static func _ground(ctx: LifeContext, p: Vector3) -> Vector3:
	var col := ctx.nav.world_to_col(p)
	return Vector3(p.x, ctx.nav.stand_y(col, p.y) if ctx.nav.in_bounds(col) else p.y, p.z)


## Geschirr anlegen: Wesen hält das Geschirr, das Tier ist in Reichweite, zahm und folgt diesem Wesen, Körper trägt.
static func attach(ctx: LifeContext, cr: Creature, an: Animal) -> Dictionary:
	var gid := cr.held_object_id
	if not is_gear(ctx, gid):
		return {"ok": false, "message": "kein Tragegeschirr in der Hand"}
	if not an.alive or str(an.species_def(ctx).get("body", "")) != "vierbeiner" or float(an.stage_def(ctx).get("carry_kg", 0.0)) <= 0.0:
		return {"ok": false, "message": "%s kann nichts tragen (Körperbau)" % str(an.species_def(ctx).get("name", an.species_id))}
	if not AnimalRelation.follows(ctx, an, cr.id):
		return {"ok": false, "message": "das Tier lässt sich das Geschirr nicht anlegen (%s)" % AnimalRelation.describe(ctx, an, cr.id)}
	if int(an.carry.get("gear", 0)) != 0:
		return {"ok": false, "message": "trägt schon ein Geschirr"}
	if ctx.distance_xz(cr.position, an.position) > float(cfg(ctx).get("reach_m", 1.3)):
		return {"ok": false, "message": "Tier nicht in Reichweite"}
	cr.held_object_id = 0
	cr.hold_mode = ""
	ConstructionSystem.set_carrier(ctx, gid, an.id)
	an.carry = {"gear": gid, "load": []}
	sync(ctx, an)
	ctx.publish({"type": "gear_attached", "actor": cr.id, "target": an.id, "position": an.position,
		"consequences": {"gear": gid, "capacity_kg": snappedf(capacity_kg(ctx, an), 0.01)}, "visibility_m": 8.0})
	return {"ok": true, "message": "Geschirr #%d angelegt; trägt bis %.1f kg" % [gid, capacity_kg(ctx, an)]}


## Aufladen: das gehaltene oder getragene Objekt (Stück, Verbund, Portion) auf den Rücken; Grenze = Tragfähigkeit.
static func load_obj(ctx: LifeContext, cr: Creature, an: Animal, obj_id: int) -> Dictionary:
	if int(an.carry.get("gear", 0)) == 0:
		return {"ok": false, "message": "kein Geschirr am Tier"}
	if ctx.distance_xz(cr.position, an.position) > float(cfg(ctx).get("reach_m", 1.3)):
		return {"ok": false, "message": "Tier nicht in Reichweite"}
	var held := obj_id == cr.held_object_id or obj_id == cr.carried_item_id
	var near := false
	var p = ctx.position_of(obj_id)
	if not held and p != null:
		near = ctx.distance_xz(cr.position, p) <= 1.3 and _free(ctx, obj_id)
	if not held and not near:
		return {"ok": false, "message": "#%d ist nicht in der Hand oder frei in Reichweite" % obj_id}
	var m := _mass(ctx, obj_id)
	var cap := capacity_kg(ctx, an)
	if load_kg(ctx, an) + m > cap + 1e-9:
		return {"ok": false, "message": "zu schwer: %.1f kg + %.1f kg > Tragfähigkeit %.1f kg" % [load_kg(ctx, an), m, cap], "code": "over_capacity"}
	if obj_id == cr.held_object_id:
		cr.held_object_id = 0
		cr.hold_mode = ""
	if obj_id == cr.carried_item_id:
		cr.carried_item_id = 0
	if ctx.items.has(obj_id):
		(ctx.items[obj_id] as FoodItem).carrier_id = an.id
	else:
		ConstructionSystem.set_carrier(ctx, obj_id, an.id)
	(an.carry["load"] as Array).append(obj_id)
	sync(ctx, an)
	ctx.publish({"type": "animal_loaded", "actor": cr.id, "target": an.id, "position": an.position,
		"consequences": {"object": obj_id, "mass_kg": snappedf(m, 0.001), "load_kg": snappedf(load_kg(ctx, an), 0.001)}, "visibility_m": 8.0})
	return {"ok": true, "message": "%.2f kg aufgeladen (Last %.1f von %.1f kg)" % [m, load_kg(ctx, an), cap]}


static func _free(ctx: LifeContext, id: int) -> bool:
	if ctx.items.has(id):
		var it: FoodItem = ctx.items[id]
		return it.carrier_id == 0 and it.reserved_by == 0
	return ConstructionSystem.carrier_of(ctx, id) == 0


## Abladen: ein Objekt (oder alles, obj_id = 0) neben dem Tier auf den Boden.
static func unload(ctx: LifeContext, cr: Creature, an: Animal, obj_id: int = 0) -> Dictionary:
	if ctx.distance_xz(cr.position, an.position) > float(cfg(ctx).get("reach_m", 1.3)):
		return {"ok": false, "message": "Tier nicht in Reichweite"}
	var ids: Array = (an.carry.get("load", []) as Array).duplicate() if obj_id == 0 else [obj_id]
	var done: Array = []
	for id in ids:
		if not int(id) in an.carry.get("load", []):
			continue
		_put_down(ctx, an, int(id), done.size())
		(an.carry["load"] as Array).erase(int(id))
		done.append(int(id))
	if done.is_empty():
		return {"ok": false, "message": "nichts abzuladen"}
	ctx.publish({"type": "animal_unloaded", "actor": cr.id, "target": an.id, "position": an.position,
		"consequences": {"objects": done}, "visibility_m": 8.0})
	return {"ok": true, "message": "%d Gegenstände abgeladen" % done.size(), "objects": done}


static func _put_down(ctx: LifeContext, an: Animal, id: int, k: int) -> void:
	var p := _ground(ctx, an.position + Vector3(0.4 + 0.15 * k, 0, 0.3))
	if ctx.items.has(id):
		(ctx.items[id] as FoodItem).carrier_id = 0
	else:
		ConstructionSystem.set_carrier(ctx, id, 0)
	_set_pos(ctx, id, p)


## Tod oder Notfall: Last und Geschirr bleiben als Gegenstände an der Stelle.
static func drop_all(ctx: LifeContext, an: Animal, reason: String) -> void:
	var k := 0
	for id in an.carry.get("load", []):
		_put_down(ctx, an, int(id), k)
		k += 1
	var gid := int(an.carry.get("gear", 0))
	if gid != 0:
		_put_down(ctx, an, gid, k)
	ctx.log_event("animal_load_dropped", [an.id], {"objects": an.carry.get("load", []).duplicate(), "gear": gid, "reason": reason})
	an.carry = {}


## Prüfung: jedes geladene Objekt existiert, trägt das Tier als Träger und liegt nur bei einem Tier.
static func audit(ctx: LifeContext) -> Array:
	var p: Array = []
	var seen := {}
	for aid in ctx.animals:
		var an: Animal = ctx.animals[aid]
		if an.carry.is_empty():
			continue
		for id in an.carry.get("load", []) + [an.carry.get("gear", 0)]:
			if int(id) == 0:
				continue
			if seen.has(int(id)):
				p.append("Objekt #%d auf zwei Tieren" % int(id))
			seen[int(id)] = aid
			var car: int = (ctx.items[int(id)] as FoodItem).carrier_id if ctx.items.has(int(id)) else ConstructionSystem.carrier_of(ctx, int(id))
			if car != aid:
				p.append("Objekt #%d auf Tier #%d hat Träger #%d" % [int(id), aid, car])
	return p
