class_name FarmAction
extends ActionImpl
## Alpha 1.11 (Prompt 8 §13, Plan L1–L6): Landwirtschaft über FarmSystem. Typ = Vorgang:
##   collect_seed   – Samen der Art params.species aus der Samenbank der Zelle unter dem Wesen sammeln (Saatgut-Stück)
##   prepare_soil   – Boden der Zelle an target_pos vorbereiten (Konkurrenz → Streu, gelockert); mit Grabstock schneller
##   sow_seed       – Saatgut-Stück oder Körner-Portion (params.object; sonst Getragenes) an target_pos säen
##   water_plant    – params.op "fill": gehaltenes dichtes Gefäß am Gewässer füllen; "pour": an target_pos gießen
##   seal_container – gehaltenen Korb mit params.sealant (Fett-Portion oder Lehmstück) abdichten
## Ernten (harvest_part) und Heimtragen (transport_harvest) nutzen die vorhandenen Handlungen pick_up und deposit_food.

func _farm(ctx: LifeContext) -> FarmSystem:
	return ctx.farm


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var f := _farm(ctx)
	match a.type:
		"collect_seed":
			return float(f.c("seed").get("collect_s", 20.0)) if f != null else 20.0
		"prepare_soil":
			var cr := ctx.creature(a.actor_id)
			var wj := f.work_j(a.target_pos if a.target_pos != null else cr.position, _tool(ctx, cr)) if f != null else 3000.0
			return wj / maxf(1.0, float(f.c("soil").get("max_power_w", 30.0)) if f != null else 30.0)
		"sow_seed":
			return 6.0
		"water_plant":
			return float(f.c("water").get("fill_s" if str(a.params.get("op", "")) == "fill" else "pour_s", 5.0)) if f != null else 5.0
		"seal_container":
			return 30.0
	return 5.0


## Werkzeugfaktor: Grabstock (Funktion „stechen“/„graben“ in der Hand) 1, Hände hand_factor.
func _tool(ctx: LifeContext, cr: Creature) -> float:
	var f := _farm(ctx)
	if cr.held_object_id != 0 and ctx.material_pieces.has(ConstructionSystem.top_id(ctx, cr.held_object_id)):
		var top := ConstructionSystem.top_id(ctx, cr.held_object_id)
		var mp: MaterialPiece = ctx.material_pieces.get(top, null)
		if mp != null and (LithicForm.can(mp, "stechen", ctx) or LithicForm.can(mp, "picken", ctx)):
			return float(f.c("soil").get("tool_factor", 1.0)) if f != null else 1.0
	return float(f.c("soil").get("hand_factor", 0.4)) if f != null else 0.4


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var f := _farm(ctx)
	if f == null or f.eco() == null:
		return ActionResult.fail("no_ecology", "Hier gibt es keinen lebendigen Boden (Ökosystem-Profil).")
	var cr := ctx.creature(a.actor_id)
	match a.type:
		"collect_seed":
			if str(a.params.get("species", "")) == "":
				return ActionResult.fail("no_species", "Keine Art angegeben.")
		"prepare_soil", "sow_seed":
			var p: Vector3 = a.target_pos if a.target_pos != null else cr.position
			if ctx.distance_xz(cr.position, p) > 1.5:
				return ActionResult.fail("out_of_reach", "Stelle nicht in Reichweite.")
			if a.type == "sow_seed":
				var obj := int(a.params.get("object", 0))
				if obj == 0:
					obj = cr.carried_item_id if cr.carried_item_id != 0 else cr.held_object_id
				if obj == 0 or not (FarmSystem.is_seed(ctx, obj) or (ctx.items.has(obj) and f.seed_species_of_food((ctx.items[obj] as FoodItem).food_id) != "")):
					return ActionResult.fail("no_seed", "Keine Saat in der Hand.")
				a.params["object"] = obj
		"water_plant":
			var raw_clay: bool = str(a.params.get("op", "")) == "fill" and ClaySystem.is_body(ctx.material_pieces.get(cr.held_object_id, null)) and (ctx.material_pieces[cr.held_object_id] as MaterialPiece).cavity_m3 > 0.0
			if f.capacity_l(cr.held_object_id) <= 0.0 and not raw_clay:   # Alpha 1.13: ein ungebranntes Tongefäß darf man eintauchen (es weicht auf)
				return ActionResult.fail("no_container", "Kein dichtes Gefäß in der Hand (genähter Hautbeutel, abgedichteter Korb oder gebranntes Tongefäß).")
			if str(a.params.get("op", "")) == "fill" and f.water_col_near(cr.position) < 0:
				return ActionResult.fail("no_water", "Kein Wasser in Reichweite.")
		"seal_container":
			if cr.held_object_id == 0:
				return ActionResult.fail("no_basket", "Kein Korb in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var f := _farm(ctx)
	var cr := ctx.creature(a.actor_id)
	var p: Vector3 = a.target_pos if a.target_pos != null else cr.position
	var r: Dictionary
	match a.type:
		"collect_seed":
			r = f.collect_seed(cr, str(a.params["species"]))
			if r.get("ok", false) and cr.held_object_id == 0:
				ConstructionSystem.set_carrier(ctx, int(r["id"]), cr.id)
				cr.held_object_id = int(r["id"])
				cr.hold_mode = "one"
		"prepare_soil":
			r = f.prepare(cr, p, str(a.params.get("keep", "")), _tool(ctx, cr))
		"sow_seed":
			r = f.sow(cr, int(a.params["object"]), p)
		"water_plant":
			r = f.fill(cr, cr.held_object_id) if str(a.params.get("op", "")) == "fill" else f.pour(cr, cr.held_object_id, p)
		"seal_container":
			r = f.seal_basket(cr, cr.held_object_id, int(a.params.get("sealant", cr.carried_item_id)))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, ctx: LifeContext) -> float:
	if a.type == "prepare_soil":
		var f := _farm(ctx)
		return float(f.c("soil").get("max_power_w", 30.0)) if f != null else 30.0
	return 5.0
