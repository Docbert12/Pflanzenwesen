class_name TreeFeeding
extends RefCounted
## Alpha 1.6 (Prompt 7 §14, „begrenzte Versorgungstendenz“): satte, hilfsbereite Wesen bringen Nahrung ins Wurzelbeet,
## wenn sie am Baum einen wartenden Keimling sehen (Entwicklung pausiert) oder der Baum kahl wirkt (Vorrat knapp, sichtbar
## als fehlender Keimling). Kein Wissen über Fortpflanzung oder Genetik: nur das Sichtbare am Baum in Sichtweite.
## Ablauf mit vorhandenen Handlungen: Nahrung aufnehmen (pick_up mit Absicht „Baum“), zum Baum gehen, bring_biomass_to_bed.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("life_tree").get("feeding", {})


## Baum in Sichtweite, der sichtbar Versorgung braucht (pausierter Keimling oder knapper Vorrat). null = keiner.
static func needy_tree(cr: Creature, ctx: LifeContext) -> LifeTree:
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return null
	var radius := float(ctx.c("perception").get("radius_m", 10.0)) * float(cr.caps.get("perception", 1.0))
	var low := float(cfg(ctx).get("pool_low_kg", 1.5))
	for t in ctx.life_trees.trees:
		var tr: LifeTree = t
		if ctx.distance_xz(cr.position, tr.position) > radius:
			continue
		var waiting := false
		for sl in tr.slots:
			if str((sl as Dictionary).get("status", "")).begins_with("pausiert"):
				waiting = true
		if waiting or (tr.bio_dm < low and tr.busy_slots() > 0):
			return tr
	return null


static func option(cr: Creature, ctx: LifeContext, hunger: float, free: float) -> Dictionary:
	var c := cfg(ctx)
	var carrying: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	if carrying != null:
		if int(cr.social.get("tree_item", 0)) != carrying.id:
			return {}
		return {"id": "feed_tree", "goal": "feed_tree", "u": 0.6, "parts": {"versorgung": 0.6}}
	if hunger >= float(c.get("max_hunger", 0.3)) or float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {}
	var t := needy_tree(cr, ctx)
	if t == null:
		return {}
	var src := BasicBehavior.choose_food(cr, ctx, 12.0)
	if src == 0 or not ctx.foods.has(src):
		return {}
	var w := float(c.get("weight", 0.35)) * free * cr.personality.v("hilfsbereitschaft")
	return {"id": "feed_tree", "goal": "feed_tree", "u": w, "parts": {"versorgung": w}, "source": src, "tree": t.id}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var carrying: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	cr.goal = {"type": "feed_tree"}
	var reach := float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5))
	if carrying != null:
		var t: LifeTree = ctx.life_trees.tree_near(cr.position, 60.0)
		if t == null:
			cr.social.erase("tree_item")
			return {"ok": false, "state": "", "reason": "kein Lebensbaum erreichbar"}
		if ctx.distance_xz(cr.position, t.position) <= reach + 1.5:
			var r := ctx.executor.request(cr.id, "bring_biomass_to_bed", 0, null, {"tree": t.id})
			if r["result"].ok:
				return {"ok": true, "state": "versorgt_baum", "reason": "legt Nahrung ins Wurzelbeet von %s" % t.label}
			cr.social.erase("tree_item")
			return {"ok": false, "state": "", "reason": r["result"].message}
		var dir := (cr.position - t.position)
		dir.y = 0
		var goal_p := t.position + (dir.normalized() if dir.length() > 0.01 else Vector3(1, 0, 0)) * reach
		var r2 := ctx.executor.request(cr.id, "move_to", 0, goal_p, {"arrive_radius_m": 0.8})
		if r2["result"].ok:
			return {"ok": true, "state": "traegt_zum_baum", "reason": "trägt Nahrung zum Wurzelbeet (%.1f m)" % ctx.distance_xz(cr.position, t.position)}
		return {"ok": false, "state": "", "reason": r2["result"].message}
	var src := int(o.get("source", 0))
	if src == 0 or not ctx.foods.has(src):
		return {"ok": false, "state": "", "reason": "keine Nahrung bekannt"}
	var f: FoodSource = ctx.foods[src]
	var freach := float(ctx.c("food").get("reach_m", 1.1))
	if ctx.distance_xz(cr.position, f.position) <= freach:
		var r3 := ctx.executor.request(cr.id, "pick_up", src)
		if r3["result"].ok:
			cr.social["tree_intent"] = true
			return {"ok": true, "state": "sammelt_fuer_baum", "reason": "nimmt %s für das Wurzelbeet auf" % f.display_name}
		BasicBehavior.mark_unusable(cr, ctx, src, r3["result"])
		return {"ok": false, "state": "", "reason": r3["result"].message}
	var r4 := ctx.executor.request(cr.id, "move_to", 0, f.position, {"arrive_radius_m": freach * 0.8})
	if r4["result"].ok:
		return {"ok": true, "state": "geht_sammeln", "reason": "geht zu %s, um den Baum zu versorgen" % f.display_name}
	return {"ok": false, "state": "", "reason": r4["result"].message}
