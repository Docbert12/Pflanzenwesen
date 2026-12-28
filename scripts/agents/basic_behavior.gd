class_name BasicBehavior
extends RefCounted
## Ausführungshilfen für Grundtätigkeiten (Prompt 3), seit Prompt 4 OHNE eigene Entscheidung.
## Einziger Entscheider ist DecisionSystem.decide; diese Funktionen setzen nur eine bereits
## gewählte Option in Handlungsanfragen um (Nahrung aufsuchen/aufnehmen/essen, erkunden, warten).
## Rückgabe jeweils {"ok": bool, "state": String, "reason": String}.


## Nahrung aufsuchen. purpose "eat" (selbst essen) oder "share" (aufnehmen und tragen, nicht essen).
static func pursue_food(cr: Creature, ctx: LifeContext, purpose: String = "eat", max_dist: float = INF) -> Dictionary:
	var reach := float(ctx.c("food").get("reach_m", 1.1))
	var target := choose_food(cr, ctx, max_dist, purpose == "share")
	if target == 0:
		return {"ok": false, "state": "", "reason": "keine bekannte erreichbare Nahrung"}
	var pos = ctx.position_of(target)
	var dist := ctx.distance_xz(cr.position, pos)
	var mem: Dictionary = cr.food_memory.get(target, {})
	cr.goal = {"type": "food", "id": target}
	var use_hand: bool = float(cr.caps.get("grasp", 0.0)) > 0.0 and float(cr.caps.get("feeding", 0.0)) > 0.0
	if purpose == "share" and float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {"ok": false, "state": "", "reason": "kann nichts tragen"}
	if dist <= reach:
		var t := "pick_up" if (use_hand or purpose == "share") else "eat"
		var r2 := ctx.executor.request(cr.id, t, target)
		if r2["result"].ok:
			if purpose == "share":
				cr.social["holding_for_sharing"] = true
			return {"ok": true, "state": "nimmt_auf" if t == "pick_up" else "isst",
				"reason": "Nahrung #%d in Reichweite (%.2f m); %s." % [target, dist, ("nimmt eine Portion zum Tragen/Teilen" if purpose == "share" else ("nimmt einen Bissen auf" if use_hand else "isst direkt mit dem Mund (keine nutzbare Hand)"))]}
		mark_unusable(cr, ctx, target, r2["result"])
		return {"ok": false, "state": "ziel_verworfen", "reason": r2["result"].message}
	if walk_in_vain(cr, ctx, target, dist):
		return {"ok": false, "state": "ziel_verworfen", "reason": "Nahrung #%d: von hier nicht erreichbar (%.2f m, Reichweite %.2f m)" % [target, dist, reach]}
	var r3 := ctx.executor.request(cr.id, "move_to", 0, Vector3(pos.x, pos.y, pos.z), {"arrive_radius_m": reach * 0.8})
	if r3["result"].ok:
		return {"ok": true, "state": "geht_zu_nahrung", "reason": "Nahrung #%d, %.1f m entfernt, gesehen vor %.0f s%s." % [target, dist, ctx.now() - float(mem.get("seen_t", ctx.now())), " (zum Teilen)" if purpose == "share" else ""]}
	mark_unusable(cr, ctx, target, r3["result"])
	return {"ok": false, "state": "ziel_verworfen", "reason": r3["result"].message}


## Alpha 1.6: Der letzte Gang zu dieser Nahrung „gelang“, aber das Wesen steht noch an derselben Stelle und außer Reichweite
## (Wegende vor einer nicht betretbaren Spalte). Dann verwirft es das Ziel für eine Weile, statt endlos neu zu beginnen.
static func walk_in_vain(cr: Creature, ctx: LifeContext, target: int, dist: float) -> bool:
	var w := cr.food_walk
	var again: bool = int(w.get("id", 0)) == target and (w["pos"] as Vector3).distance_to(cr.position) < 0.02 and ctx.now() - float(w["t"]) < 10.0 \
		and str(cr.last_result.get("type", "")) == "move_to" and str(cr.last_result.get("code", "")) == "ok" and float(cr.last_result.get("t", -1.0)) >= float(w["t"])
	if again:
		cr.food_walk = {}
		mark_unusable(cr, ctx, target, ActionResult.fail("out_of_reach", "Weg endet %.2f m vor der Nahrung." % dist))
		return true
	cr.food_walk = {"id": target, "pos": cr.position, "t": ctx.now()}
	return false


## not_cargo (Alpha 1.17): was schon als Ladung in einem Boot liegt, zählt nicht – wer Vorrat zusammenträgt, nähme es sonst wieder heraus.
static func choose_food(cr: Creature, ctx: LifeContext, max_dist: float = INF, not_cargo: bool = false) -> int:
	var best := 0
	var best_score := INF
	for fid in cr.food_memory:
		if cr.unreachable.has(fid):
			continue
		var m: Dictionary = cr.food_memory[fid]
		if float(m["available_kg"]) <= 1e-6:
			continue
		# Alpha 1.5.1: gemerkte Nahrung, die es nicht mehr gibt (verdorben, gegessen, Pflanze abgestorben), wird übersprungen –
		# dieselbe Regel, nach der die Wahrnehmung solche Erinnerungen beim nächsten Blick löscht (Perception.scan).
		# Vorher lieferte ctx.position_of hier null und die Entscheidung brach mit einem Laufzeitfehler ab.
		if not ctx.foods.has(fid) and not ctx.items.has(fid):
			continue
		if not_cargo and ctx.boats != null and ctx.boats.active() and ctx.items.has(fid) and ctx.boats.load_of(int(fid)) != 0:
			continue
		var p := Vector3(m["pos"][0], m["pos"][1], m["pos"][2])
		var score := ctx.distance_xz(cr.position, p)
		# Alpha 1.5 (AP8): gelernte Wirkstoffe – gemiedene Arten auslassen, Heilpflanzen bei Verletzung bevorzugen
		# (Überzeugungen gibt es nur im Profil „kreislauf“; die Art erkennt das Wesen am Aussehen der Pflanze)
		if not cr.beliefs.items.is_empty() and ctx.foods.has(fid):
			var kind := (ctx.foods[fid] as FoodSource).kind
			if PlantEffects.avoids(cr, ctx, kind):
				continue
			if PlantEffects.seeks(cr, ctx, kind):
				score *= 0.4
		if score < best_score and score <= max_dist:
			best_score = score
			best = fid
	return best


static func nearest_known_food_dist(cr: Creature, ctx: LifeContext) -> float:
	var f := choose_food(cr, ctx)
	if f == 0:
		return INF
	var m: Dictionary = cr.food_memory[f]
	return ctx.distance_xz(cr.position, Vector3(m["pos"][0], m["pos"][1], m["pos"][2]))


static func mark_unusable(cr: Creature, ctx: LifeContext, target: int, r: ActionResult) -> void:
	var until := ctx.now() + float(ctx.c("perception").get("unreachable_blacklist_s", 60.0))
	cr.unreachable[target] = until
	cr.behavior_reason = "Nahrung #%d verworfen bis t=%.0f s: %s" % [target, until, r.message]


## purpose "food": Nahrungssuche. Alpha 1.2 (AP8): Auf großen Karten (Planung nur über Bekanntes) geht
## die Nahrungssuche zuerst zu einem erinnerten Nahrungsort, sonst – wie freies Erkunden mit einer
## Wahrscheinlichkeit nach Neugier – an den Rand des bekannten Gebiets. Karte „Lichtung“: unverändert.
static func explore(cr: Creature, ctx: LifeContext, radius: float, purpose: String = "") -> Dictionary:
	if ctx.exploration != null and ctx.exploration.restricting():
		if purpose == "food" or cr.rng.randf() < float(ctx.exploration.frontier_chance(cr)):
			var t: Dictionary = ctx.exploration.explore_target(cr, purpose)
			if not t.is_empty():
				var tp: Vector3 = t["pos"]
				var r0 := ctx.executor.request(cr.id, "move_to", 0, tp)
				if r0["result"].ok:
					cr.goal = {"type": "explore"}
					var food_place: bool = t["kind"] == "nahrungsort"
					ctx.exploration.stats["food_place_walks" if food_place else "frontier_walks"] += 1
					var a: Vector2i = t["area"]
					return {"ok": true, "state": "erkundet", "reason": "geht %s (%.1f m, Gebiet %d, %d)" % ["zu einem erinnerten Nahrungsort" if food_place else "an den Rand des bekannten Gebiets", ctx.distance_xz(cr.position, tp), a.x, a.y]}
	var p = random_walkable(cr, ctx, radius)
	if p == null:
		return {"ok": false, "state": "", "reason": "kein begehbarer Punkt gefunden"}
	var r := ctx.executor.request(cr.id, "move_to", 0, p)
	if r["result"].ok:
		cr.goal = {"type": "explore"}
		return {"ok": true, "state": "erkundet", "reason": "geht zu einem zufälligen begehbaren Punkt (%.1f m)" % ctx.distance_xz(cr.position, p)}
	return {"ok": false, "state": "", "reason": r["result"].message}


static func wait(cr: Creature, ctx: LifeContext, dur: float, state: String, reason: String) -> Dictionary:
	var r := ctx.executor.request(cr.id, "wait", 0, null, {"duration_s": dur})
	return {"ok": r["result"].ok, "state": state, "reason": reason}


static func random_walkable(cr: Creature, ctx: LifeContext, radius: float):
	for i in 8:
		var a := cr.rng.randf() * TAU
		var r := cr.rng.randf_range(radius * 0.4, radius)
		var p := cr.position + Vector3(cos(a) * r, 0, sin(a) * r)
		var col := ctx.nav.world_to_col(p)
		if ctx.nav.is_walkable(col):
			return Vector3(p.x, ctx.nav.ground_y(col), p.z)
	return null
