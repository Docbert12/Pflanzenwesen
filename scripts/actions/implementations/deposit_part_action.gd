class_name DepositPartAction
extends ActionImpl
## Alpha 1.7 (Prompt 7 §7, §14 „deposit_biological_part“): einen biologischen Körperteil eines toten Wesens (Ziel: Leiche
## in corpse_reach_m) ins Wurzelbeet eines nahen Lebensbaums geben. params.part = Teil-ID. Der Teil (mit allem, was daran
## hängt) wird vom toten Körper entfernt – er existiert danach nur noch als Biomasse im Beet (nicht verdoppelt).
## Merkmalsaufnahme ≠ Ressourcenaufnahme: übertragen werden nur die Merkmale, die zum Teiltyp gehören (ein Arm überträgt
## nicht alle Merkmale des Wesens). Prothesen und nicht-biologische Teile werden abgewiesen. Lebende Wesen: nie.
## Alpha 1.9: Ziel kann auch ein Werkstoff-Stück sein – Tierteil (Merkmal, Biomasse) oder Kupfer/Stein (D23 a: Vorrat des Baums).

func estimate_s(_a: GameAction, _ctx: LifeContext) -> float:
	return 4.0


static func is_biological(plan: BodyPlan, pid: String) -> bool:
	if not plan.parts.has(pid):
		return false
	var p: Dictionary = plan.parts[pid]
	if str(p.get("type", "")) in BodyPlan.FOREIGN_TYPES:      # Prothesen und Einlagen (D22), aus welchem Material auch immer
		return false
	var m := str(p.get("material_id", ""))
	for bad in ["copper", "kupfer", "stone", "stein", "iron", "eisen", "bronze"]:
		if m.contains(bad):
			return false
	return true


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return ActionResult.fail("no_tree", "Kein Lebensbaum mit Wurzelbeet (Profil „statisch“).")
	var cr := ctx.creature(a.actor_id)
	# Alpha 1.9: ein Teil eines Tieres (Werkstoff-Stück aus dem Zerlegen)
	var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if mp != null:
		var mineral := TreeMinerals.accepts(mp.material_id, ctx.db.config("life_tree"))      # D23 a: Kupfer und Stein
		if str(mp.lithic.get("kind", "")) != "tierisch" and not mineral:
			return ActionResult.fail("not_biological", "#%d ist kein Teil eines Tieres und kein Metall oder Stein, das der Baum annimmt." % mp.id)
		if mp.assembly_id != 0:
			return ActionResult.fail("in_assembly", "#%d ist verbaut." % mp.id)
		if ConstructionSystem.carrier_of(ctx, mp.id) != cr.id and ctx.distance_xz(cr.position, mp.position) > 1.5:
			return ActionResult.fail("out_of_reach", "#%d ist zu weit weg." % mp.id)
		if ctx.life_trees.tree_near(cr.position, float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + 2.0) == null:
			return ActionResult.fail("out_of_reach", "Kein Wurzelbeet in Reichweite.")
		if mineral and TreeMinerals.room_kg(ctx.life_trees.tree_near(cr.position, float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + 2.0), ctx.db.config("life_tree")) < mp.mass_kg:
			return ActionResult.fail("bed_full", "Der Baum hat schon genug Metall und Stein.")
		return ActionResult.success()
	var corpse := ctx.creature(a.target_id)
	if corpse == null:
		return ActionResult.fail("target_lost", "Kein Wesen #%d." % a.target_id)
	if corpse.alive:
		return ActionResult.fail("alive", "Lebende Wesen werden nie aufgenommen.")
	var gc: Dictionary = ctx.db.config("genetics").get("uptake", {})
	if ctx.distance_xz(cr.position, corpse.position) > float(gc.get("corpse_reach_m", 2.0)):
		return ActionResult.fail("out_of_reach", "Der tote Körper ist zu weit entfernt.")
	var reach := float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + 2.0
	var t: LifeTree = ctx.life_trees.tree_near(cr.position, reach)
	if t == null:
		return ActionResult.fail("out_of_reach", "Kein Wurzelbeet in Reichweite.")
	var pid := str(a.params.get("part", ""))
	if not corpse.plan.parts.has(pid) or not corpse.plan.is_present(pid):
		return ActionResult.fail("no_part", "Teil „%s“ ist nicht (mehr) vorhanden." % pid)
	if not is_biological(corpse.plan, pid):
		return ActionResult.fail("not_biological", "„%s“ ist kein biologischer Teil (Prothese oder Werkstoff) – wird nicht aufgenommen." % pid)
	if pid == "torso":
		return ActionResult.fail("not_detachable", "Der Rumpf ist kein abtrennbarer Teil.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	a.progress = clampf(a.elapsed_s / 3.0, 0.0, 1.0)
	if a.elapsed_s < 3.0:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var corpse := ctx.creature(a.target_id)
	var reach := float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + 2.0
	var t: LifeTree = ctx.life_trees.tree_near(cr.position, reach)
	var mp2: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if mp2 != null and t != null:
		if ConstructionSystem.carrier_of(ctx, mp2.id) == cr.id:
			ToolUseSystem.release(ctx, cr, "ins Wurzelbeet")
		var r2: Dictionary = ctx.life_trees.take_animal_piece(t, mp2) if str(mp2.lithic.get("kind", "")) == "tierisch" else ctx.life_trees.take_mineral_piece(t, mp2)
		return ActionResult.success(str(r2["message"]), {"done": true, "traits": r2["traits"]})
	var pid := str(a.params.get("part", ""))
	if t == null or corpse == null or corpse.alive or not corpse.plan.is_present(pid):
		return ActionResult.fail("target_lost", "Teil oder Baum nicht mehr erreichbar.")
	var r: Dictionary = ctx.life_trees.take_part(t, corpse, pid)
	return ActionResult.success(str(r["message"]), {"done": true, "traits": r["traits"]})
