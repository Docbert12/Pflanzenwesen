class_name SeaBehavior
extends RefCounted
## Alpha 1.17 (Plan W5–W7): Reisen zu anderen Inseln im einen Entscheider der Wesen. Kein Freischalter: Wer ein Boot hat und eine Insel am
## Horizont gesehen hat, kann auf den Gedanken kommen. Zustand in cr.tech["sea"], nur solange etwas läuft:
##   stage "plan"  – Kapitän: Vorrat aufs Boot bringen, einsteigen, zum Kartenrand fahren (dort beginnt die Überfahrt, Archipelago.depart)
##   stage "crew"  – fährt mit: hilft beim Beladen, steigt ein, wenn der Kapitän an Bord ist
##   stage "gast"  – auf einer anderen Insel: normales Leben; tauschen oder rauben, wenn das der Grund war
##   stage "heim"  – wie "plan", Ziel ist die Heimatinsel
## Gründe (why): erkunden, tauschen, überfall, siedeln. Überfälle nur, wenn Archipelago.may_raid es zulässt (Vorschlag zur Fairness).

static func on(ctx: LifeContext) -> bool:
	return ctx.archipelago != null and ctx.archipelago.on() and ctx.boats != null


static func dc(ctx: LifeContext) -> Dictionary:
	return ctx.archipelago.cfg.get("decision", {})


static func _day_s(ctx: LifeContext) -> float:
	return ctx.day_night.day_length_s


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	if not on(ctx) or cr.tech.is_empty():
		return []
	var now := ctx.now()
	if now - float(cr.tech.get("sea_look_t", -1e9)) >= 20.0 and ctx.archipelago._near_sea(cr.position, float(ctx.archipelago._c("horizon").get("shore_m", 7.0))):
		cr.tech["sea_look_t"] = snappedf(now, 0.1)
		for n in ctx.archipelago.look_out(cr):
			ctx.log_event("island_seen", [cr.id], {"island": n, "name": ctx.archipelago.name_of(n)})
	var sea: Dictionary = cr.tech.get("sea", {})
	match str(sea.get("stage", "")):
		"":
			return _ideas(cr, ctx, free, hungry)
		"plan", "heim":
			return _prepare(cr, ctx, sea, free, hungry)
		"crew":
			return _crew(cr, ctx, sea, free, hungry)
		"gast":
			return _guest(cr, ctx, sea, free, hungry)
	return []


# ── Auf den Gedanken kommen ───────────────────────

## Boot in der Nähe, dem das Wesen traut: 0 = keines.
static func boat_near(cr: Creature, ctx: LifeContext, r: float) -> int:
	var bs: BoatSystem = ctx.boats
	for id in SaveManager.sorted_keys(bs.boats):
		var b: Dictionary = bs.boats[id]
		if not (b["crew"] as Array).is_empty() or ctx.distance_xz(cr.position, bs.pos3(b)) > r:
			continue
		if int(b["by"]) == cr.id or cr.tech["objects"].has(int(id)) or cr.relations.trust(int(b["by"])) >= 0.4:
			return int(id)
	return 0


static func _ideas(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	var out: Array = []
	if hungry or free <= 0.0:
		return out
	var ar: Archipelago = ctx.archipelago
	var c := dc(ctx)
	var now := ctx.now()
	var day := _day_s(ctx)
	# mitfahren: jemand in der Nähe bereitet eine Fahrt vor
	for v in cr.visible_creatures:
		if not v["alive"] or float(v["d"]) > 8.0:
			continue
		var cap: Creature = ctx.creatures.get(int(v["id"]), null)
		if cap == null or not str(cap.tech.get("sea", {}).get("stage", "")) in ["plan", "heim"] or cr.relations.trust(cap.id) < float(c.get("crew_trust", 0.55)):
			continue
		if str(cap.tech["sea"]["stage"]) == "heim" or crew_of(cap, ctx).size() + 1 >= ctx.boats.seats(int(cap.tech["sea"]["boat"])) or not _bears(cap, cr, ctx):
			continue
		var uj := float(c.get("weight", 0.2)) * free * 1.6 * cr.relations.trust(cap.id) * (0.3 + 0.7 * cr.personality.v("neugier"))
		out.append({"id": "sea_join", "goal": "social", "u": uj, "parts": {"mitfahren": uj}, "who": cap.id})
		break
	var kn := ar.known(cr)
	if kn.is_empty() or now - float(cr.tech.get("sea_last_t", -1e9)) < float(c.get("gap_days", 6.0)) * day:
		return out
	var boat := boat_near(cr, ctx, float(BoatBehavior.dcfg(ctx).get("radius_m", 9.0)))
	if boat == 0:
		return out
	var pers := cr.personality
	var best := {}
	for k in SaveManager.sorted_keys(kn):
		var to := int(k)
		var e: Dictionary = kn[k]
		if to == ar.nr or now - float(e.get("t0", e["t"])) < float(c.get("think_days", 0.5)) * day:
			continue
		var est := ar.estimate(boat, [cr], to)
		if not est["ok"] or float(est["t_s"]) > float(c.get("max_days", 9.0)) * day:
			continue
		var near := 1.0 - 0.6 * float(est["t_s"]) / (float(c.get("max_days", 9.0)) * day)
		for w in reasons(cr, ctx, to, bool(e.get("visited", false))):
			var s := float(w[1]) * near
			if best.is_empty() or s > float(best["s"]):
				best = {"to": to, "why": w[0], "s": s}
	if best.is_empty():
		return out
	var u := float(c.get("weight", 0.2)) * free * float(best["s"]) * (1.2 - 0.7 * pers.v("vorsicht"))
	out.append({"id": "sea_plan", "goal": "learn", "u": u, "parts": {"überfahrt_" + str(best["why"]): u}, "boat": boat, "to": best["to"], "why": best["why"]})
	return out


## Gründe mit Gewicht 0–1 für eine Fahrt zu einer Insel: aus Persönlichkeit, eigener Lage und dem, was das Wesen weiß.
static func reasons(cr: Creature, ctx: LifeContext, to: int, visited: bool) -> Array:
	var p := cr.personality
	var out: Array = []
	var ar: Archipelago = ctx.archipelago
	if not visited:
		out.append(["erkunden", 0.2 + 0.8 * p.v("neugier")])
	var met: bool = ar.contacts.has(to) or visited
	if met:
		out.append(["tauschen", 0.2 + 0.7 * p.v("geselligkeit")])
		if p.v("hilfsbereitschaft") < 0.35 and p.v("vorsicht") < 0.45 and cr.held_object_id != 0 and ar.may_raid(to)["ok"]:
			out.append(["überfall", 0.4 + 0.6 * (1.0 - p.v("hilfsbereitschaft"))])
	var alive := 0
	for cid in ctx.creatures:
		if (ctx.creatures[cid] as Creature).alive:
			alive += 1
	var crowd := float(alive) / maxf(1.0, float(ctx.life_trees._cfg.get("population_limit", 50)) if ctx.life_trees != null else 50.0)
	if crowd >= float(dc(ctx).get("crowd", 0.85)):
		out.append(["siedeln", 0.5 + 0.5 * p.v("neugier")])
	return out


## Trägt das Boot des Kapitäns noch ein Wesen mit?
static func _bears(cap: Creature, cr: Creature, ctx: LifeContext) -> bool:
	var id := int(cap.tech["sea"]["boat"])
	if not ctx.boats.boats.has(id):
		return false
	var kg := cr.mass_kg
	for m in [cap] + crew_of(cap, ctx):
		if int(m.tech.get("aboard", 0)) != id:
			kg += m.mass_kg
	return bool(ctx.boats.state_of(id, kg)["ok"])


## Lebende Mitfahrer eines Kapitäns (ohne ihn), nach Nummer.
static func crew_of(cap: Creature, ctx: LifeContext) -> Array:
	var out: Array = []
	for cid in SaveManager.sorted_keys(ctx.creatures):
		var m: Creature = ctx.creatures[cid]
		if m.alive and m.id != cap.id and str(m.tech.get("sea", {}).get("stage", "")) == "crew" and int(m.tech["sea"]["captain"]) == cap.id:
			out.append(m)
	return out


static func _stop(cr: Creature, ctx: LifeContext, why: String) -> void:
	var sea: Dictionary = cr.tech.get("sea", {})
	cr.tech["sea_last_t"] = snappedf(ctx.now(), 0.1)
	if str(sea.get("stage", "")) == "heim":          # kommt nicht mehr weg: die neue Insel ist jetzt sein Zuhause
		cr.tech["islands"]["home"] = ctx.archipelago.nr
		ctx.log_event("voyage_stranded", [cr.id], {"why": why})
	elif not sea.is_empty():
		ctx.log_event("voyage_given_up", [cr.id], {"to": sea.get("to", 0), "why": why})
	cr.tech.erase("sea")


## Nahrung für den Vorrat: am meisten Energie je Zeit für Weg und Aufnehmen – aus dem, was das Wesen kennt; Ladung in Booten zählt nicht.
static func best_food(cr: Creature, ctx: LifeContext) -> int:
	var best := 0
	var bs := 0.0
	var bite := float(ctx.c("food").get("bite_kg", 0.1))
	var maxd := float(dc(ctx).get("food_m", 60.0))
	for fid in cr.food_memory:
		if cr.unreachable.has(fid):
			continue
		var kg := float(cr.food_memory[fid]["available_kg"])
		var e := 0.0
		if ctx.foods.has(fid):
			var f: FoodSource = ctx.foods[fid]
			e = float(f.props()["energy_j_per_kg"]) * minf(kg, bite)
			if not cr.beliefs.items.is_empty() and PlantEffects.avoids(cr, ctx, f.kind):
				continue
		elif ctx.items.has(fid) and ctx.boats.load_of(int(fid)) == 0 and (ctx.items[fid] as FoodItem).carrier_id == 0:
			e = (ctx.items[fid] as FoodItem).energy_j_per_kg * kg
		if e < 800.0:
			continue
		var p: Array = cr.food_memory[fid]["pos"]
		var d := Vector2(cr.position.x - float(p[0]), cr.position.z - float(p[2])).length()
		if d <= maxd and e / (4.0 + 2.5 * d) > bs:
			bs = e / (4.0 + 2.5 * d)
			best = int(fid)
	return best


# ── Vorbereiten (Kapitän) ─────────────────────────

static func _prepare(cr: Creature, ctx: LifeContext, sea: Dictionary, free: float, hungry: bool) -> Array:
	var bs: BoatSystem = ctx.boats
	var ar: Archipelago = ctx.archipelago
	var c := dc(ctx)
	var id := int(sea["boat"])
	var home_going := str(sea["stage"]) == "heim"
	if not bs.boats.has(id):
		var other := boat_near(cr, ctx, 40.0)
		if other != 0:
			sea["boat"] = other
			id = other
		else:
			_stop(cr, ctx, "kein Boot mehr da")
			return []
	if ctx.now() - float(sea["t"]) > float(c.get("give_up_days", 3.0)) * (4.0 if home_going else 1.0) * _day_s(ctx):
		_stop(cr, ctx, "der Vorrat kam nicht zusammen")
		return []
	if hungry:
		return []
	var crew: Array = [cr] + crew_of(cr, ctx)
	var est := ar.estimate(id, crew, int(sea["to"]))
	var push := 1.5 if home_going else 1.0
	if not est["ok"]:
		return []          # kein Wind, kein Paddel: erst einmal weiterleben
	var need := float(est["need_j"]) * float(c.get("food_reserve", 1.2))
	var have := ar.food_j(id)
	sea["need_j"] = snappedf(need, 1.0)
	sea["have_j"] = snappedf(have, 1.0)
	if have < need:
		var up := float(c.get("prepare_u", 0.4)) * maxf(0.3, free) * push
		if cr.carried_item_id != 0 or best_food(cr, ctx) != 0:
			return [{"id": "sea_provision", "goal": "work", "u": up, "parts": {"vorrat": up}, "boat": id}]
		return []
	if bs.wind_m_s() > float(c.get("max_wind", 7.0)) or ctx.day_night.light(ctx.now()) < 0.5:
		return []
	var u := float(c.get("go_u", 0.55)) * push
	return [{"id": "sea_go", "goal": "travel", "u": u, "parts": {"aufbruch": u}, "boat": id}]


static func _crew(cr: Creature, ctx: LifeContext, sea: Dictionary, free: float, hungry: bool) -> Array:
	var cap: Creature = ctx.creatures.get(int(sea["captain"]), null)
	if cap == null or not cap.alive or not str(cap.tech.get("sea", {}).get("stage", "")) in ["plan", "heim"]:
		# der Kapitän fährt nicht (mehr): wer auf fremder Insel ist, plant selbst die Heimfahrt
		if int(cr.tech.get("islands", {}).get("home", ctx.archipelago.nr)) != ctx.archipelago.nr:
			cr.tech["sea"] = {"stage": "heim", "to": int(cr.tech["islands"]["home"]), "why": str(sea.get("why", "")), "boat": int(sea["boat"]), "t": snappedf(ctx.now(), 0.1), "home": int(cr.tech["islands"]["home"])}
		else:
			cr.tech.erase("sea")
		return []
	var id := int(cap.tech["sea"]["boat"])
	sea["boat"] = id
	if ctx.boats.boat_of(cap) == id and bool(cap.tech["sea"].get("go", false)):
		return [{"id": "sea_board", "goal": "travel", "u": 0.95, "parts": {"einsteigen": 0.95}, "boat": id}]
	if hungry or float(cap.tech["sea"].get("have_j", 0.0)) >= float(cap.tech["sea"].get("need_j", 0.0)):
		return []
	if cr.carried_item_id != 0 or best_food(cr, ctx) != 0:
		var u := float(dc(ctx).get("prepare_u", 0.4)) * 0.8 * maxf(0.3, free)
		return [{"id": "sea_provision", "goal": "work", "u": u, "parts": {"vorrat": u}, "boat": id}]
	return []


# ── Zu Gast ───────────────────────────────────────

static func _guest(cr: Creature, ctx: LifeContext, sea: Dictionary, free: float, hungry: bool) -> Array:
	var ar: Archipelago = ctx.archipelago
	var home := int(sea.get("home", cr.tech.get("islands", {}).get("home", 0)))
	if home == ar.nr:
		cr.tech.erase("sea")
		return []
	if str(sea["why"]) == "siedeln":
		cr.tech["islands"]["home"] = ar.nr
		cr.tech.erase("sea")
		ctx.log_event("voyage_settled", [cr.id], {"from": home, "name": ar.name_of(home)})
		return []
	var done: bool = bool(sea.get("done", false)) or ctx.now() >= float(sea["until"]) or cr.health.vitality() < 0.6
	if done:
		var cap := int(sea.get("captain", cr.id))
		var cc: Creature = ctx.creatures.get(cap, null)
		if cap == cr.id or cc == null or not cc.alive or not str(cc.tech.get("sea", {}).get("stage", "")) in ["gast", "heim"]:
			cr.tech["sea"] = {"stage": "heim", "to": home, "why": str(sea["why"]), "boat": int(sea["boat"]), "t": snappedf(ctx.now(), 0.1), "home": home}
			ctx.log_event("voyage_home", [cr.id], {"to": home, "name": ar.name_of(home)})
		elif str(cc.tech["sea"]["stage"]) == "heim":
			cr.tech["sea"] = {"stage": "crew", "captain": cap, "why": str(sea["why"]), "boat": int(cc.tech["sea"]["boat"]), "t": snappedf(ctx.now(), 0.1), "home": home}
		return []
	if hungry:
		return []
	match str(sea["why"]):
		"tauschen":
			if cr.held_object_id == 0 and not _goods(ctx, int(sea["boat"])).is_empty():
				var u := 0.35 * maxf(0.3, free)
				return [{"id": "sea_unload", "goal": "social", "u": u, "parts": {"tauschware": u}, "boat": int(sea["boat"]), "piece": _goods(ctx, int(sea["boat"]))[0]}]
		"überfall":
			return _raid(cr, ctx, sea, free)
	return []


## Ladung, die keine Nahrung ist (Tauschware, Beute).
static func _goods(ctx: LifeContext, boat: int) -> Array:
	var out: Array = []
	if ctx.boats.boats.has(boat):
		for oid in ctx.boats.boats[boat]["load"]:
			if ctx.material_pieces.has(int(oid)) or ctx.assemblies.has(int(oid)):
				out.append(int(oid))
	return out


## Überfall: nehmen, was herumliegt und einem Einheimischen gehört oder im Vorrat steckt, und aufs Boot bringen; wer sich in den Weg stellt, mit
## dem gibt es Streit (ConflictSystem – Schaden nur durch ausgeführte Angriffe). Nach max_loot Stücken oder einer Verletzung geht es heim.
static func _raid(cr: Creature, ctx: LifeContext, sea: Dictionary, free: float) -> Array:
	var c := dc(ctx)
	if int(sea.get("loot", 0)) >= int(c.get("max_loot", 4)):
		sea["done"] = true
		return []
	var u := float(c.get("raid_u", 0.5)) * maxf(0.4, free)
	if cr.carried_item_id != 0 or cr.held_object_id != 0 and bool(sea.get("holds_loot", false)):
		return [{"id": "sea_loot", "goal": "work", "u": u, "parts": {"beute": u}, "boat": int(sea["boat"]), "target": 0}]
	var best := 0
	var bd := 1e9
	for iid in SaveManager.sorted_keys(ctx.items):
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0 or it.reserved_by != 0 or it.mass_kg < 0.05 or cr.unreachable.has(int(iid)):
			continue
		if ctx.boats.boats.has(int(sea["boat"])) and int(iid) in ctx.boats.boats[int(sea["boat"])]["load"]:
			continue
		var d := ctx.distance_xz(cr.position, it.position)
		if d < bd and d <= float(c.get("raid_sight_m", 14.0)):
			bd = d
			best = int(iid)
	if best == 0:
		return []
	return [{"id": "sea_loot", "goal": "work", "u": u, "parts": {"beute": u}, "boat": int(sea["boat"]), "target": best}]


# ── An Bord ───────────────────────────────────────

## Ersetzt die Fahrt-Option, solange eine Überfahrt vorbereitet ist. {} = keine Überfahrt, normales Verhalten an Bord.
static func aboard(cr: Creature, ctx: LifeContext) -> Dictionary:
	if not on(ctx):
		return {}
	var sea: Dictionary = cr.tech.get("sea", {})
	var st := str(sea.get("stage", ""))
	var id: int = ctx.boats.boat_of(cr)
	if st == "crew":
		var cap: Creature = ctx.creatures.get(int(sea["captain"]), null)
		if cap != null and cap.alive and ctx.boats.boat_of(cap) == id and str(cap.tech.get("sea", {}).get("stage", "")) in ["plan", "heim"] and bool(cap.tech["sea"].get("go", false)):
			return {"id": "aboard", "goal": "travel", "u": 1.0, "parts": {"mitfahrt": 1.0}, "do": "wait", "boat": id}
		return {}
	if not st in ["plan", "heim"] or not bool(sea.get("go", false)):          # nur an Bord, um ein Stück zu fahren
		return {}
	if not sea.has("aboard_t"):
		sea["aboard_t"] = snappedf(ctx.now(), 0.1)
	for m in crew_of(cr, ctx):
		if ctx.boats.boat_of(m) != id and ctx.now() - float(sea["aboard_t"]) < float(dc(ctx).get("wait_crew_s", 60.0)):
			return {"id": "aboard", "goal": "travel", "u": 1.0, "parts": {"wartet_auf_mitfahrer": 1.0}, "do": "wait", "boat": id}
	return {"id": "aboard", "goal": "travel", "u": 1.0, "parts": {"überfahrt": 1.0}, "do": "sea", "boat": id}


# ── Ausführen ─────────────────────────────────────

static func _near_boat(cr: Creature, ctx: LifeContext, id: int, why: String) -> Dictionary:
	var bp: Vector3 = ctx.boats.pos3(ctx.boats.boats[id])
	if ctx.distance_xz(cr.position, bp) <= float(ctx.boats._c("crew").get("board_reach_m", 1.8)) - 0.1 or ctx.boats.can_board(cr, id)["ok"] and ctx.distance_xz(cr.position, bp) <= 1.75:
		return {}
	var c: Vector2i = ctx.boats._land_near(bp, 6.0)
	if c.x < 0 or ctx.distance_xz(cr.position, ctx.nav.col_center(c)) < 0.4:
		return {"ok": false, "state": "", "reason": "kommt nicht an das Boot"}
	return WritingBehavior._go(cr, ctx, ctx.nav.col_center(c), why)


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var ar: Archipelago = ctx.archipelago
	var bs: BoatSystem = ctx.boats
	var id := int(o.get("boat", 0))
	match str(o["id"]):
		"sea_plan":
			cr.tech["sea"] = {"stage": "plan", "to": int(o["to"]), "why": str(o["why"]), "boat": id, "t": snappedf(ctx.now(), 0.1), "home": ar.nr}
			ar._known_of(cr)
			ctx.log_event("voyage_planned", [cr.id], {"to": int(o["to"]), "name": ar.name_of(int(o["to"])), "why": str(o["why"])})
			return {"ok": true, "state": "plant", "reason": "will mit dem Boot nach „%s“ (%s)" % [ar.name_of(int(o["to"])), str(o["why"])]}
		"sea_join":
			var cap: Creature = ctx.creatures.get(int(o["who"]), null)
			if cap == null or not cap.tech.has("sea"):
				return {"ok": false, "state": "", "reason": "die Fahrt ist abgesagt"}
			cr.tech["sea"] = {"stage": "crew", "captain": cap.id, "why": str(cap.tech["sea"]["why"]), "boat": int(cap.tech["sea"]["boat"]), "t": snappedf(ctx.now(), 0.1), "home": ar.nr}
			ar._known_of(cr)
			ctx.log_event("voyage_joined", [cr.id, cap.id], {"to": cap.tech["sea"]["to"], "name": ar.name_of(int(cap.tech["sea"]["to"]))})
			return {"ok": true, "state": "plant", "reason": "will mit #%d nach „%s“ fahren" % [cap.id, ar.name_of(int(cap.tech["sea"]["to"]))]}
		"sea_provision":
			if not bs.boats.has(id):
				return {"ok": false, "state": "", "reason": "das Boot ist weg"}
			var sea: Dictionary = cr.tech["sea"]
			if str(sea.get("why", "")) == "tauschen" and str(sea["stage"]) == "plan" and _goods(ctx, id).is_empty() and cr.held_object_id != 0 and cr.carried_item_id == 0:
				var g := _near_boat(cr, ctx, id, "trägt Tauschware zum Boot")
				return g if not g.is_empty() else BoatBehavior._req(cr, ctx, "stow_cargo", id, {}, "verlädt", "verlädt Tauschware")
			if cr.carried_item_id != 0:
				var g2 := _near_boat(cr, ctx, id, "trägt Vorrat zum Boot")
				return g2 if not g2.is_empty() else _stow_food(cr, ctx, id)
			if cr.held_object_id != 0 and ToolUseSystem.free_hands(cr) <= 0:
				return BoatBehavior._req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ab, was es in der Hand hat")
			var fid := best_food(cr, ctx)
			if fid == 0:
				return {"ok": false, "state": "", "reason": "kennt keine Nahrung für den Vorrat"}
			var fp: Vector3 = ctx.position_of(fid)
			if ctx.distance_xz(cr.position, fp) > float(ctx.c("food").get("reach_m", 1.1)) - 0.05:
				if BasicBehavior.walk_in_vain(cr, ctx, fid, ctx.distance_xz(cr.position, fp)):
					return {"ok": false, "state": "ziel_verworfen", "reason": "Nahrung #%d: kein Weg" % fid}
				cr.goal = {"type": "food", "id": fid}
				var w := ctx.executor.request(cr.id, "move_to", 0, fp, {"arrive_radius_m": float(ctx.c("food").get("reach_m", 1.1)) * 0.8})
				return {"ok": (w["result"] as ActionResult).ok, "state": "geht", "reason": "holt Nahrung für die Überfahrt"}
			var pr := BoatBehavior._req(cr, ctx, "pick_up", fid, {}, "nimmt_auf", "nimmt Nahrung für die Überfahrt")
			if pr["ok"]:
				cr.social["holding_for_sharing"] = true          # nicht selbst aufessen
			else:
				cr.unreachable[fid] = ctx.now() + 60.0
			return pr
		"sea_go", "sea_board":
			if not bs.boats.has(id):
				return {"ok": false, "state": "", "reason": "das Boot ist weg"}
			var pad := BoatBehavior.paddle_near(cr, ctx, 6.0)
			if pad != 0 and cr.held_object_id != pad:
				var pp: Vector3 = ctx.position_of(pad)
				var ph := WritingBehavior._go(cr, ctx, pp, "holt etwas zum Paddeln") if ctx.distance_xz(cr.position, pp) > 0.9 else WritingBehavior._lift(cr, ctx, pad, "nimmt etwas zum Paddeln")
				if ph["ok"]:
					return ph
			if not bs.can_board(cr, id)["ok"]:
				var c := bs._land_near(bs.pos3(bs.boats[id]), 6.0)
				if c.x < 0 or ctx.distance_xz(cr.position, ctx.nav.col_center(c)) < 0.4:
					return {"ok": false, "state": "", "reason": "kommt nicht an das Boot"}
				return WritingBehavior._go(cr, ctx, ctx.nav.col_center(c), "geht zum Boot")
			if str(o["id"]) == "sea_go":
				cr.tech["sea"]["go"] = true
				cr.tech["sea"].erase("aboard_t")
			return BoatBehavior._req(cr, ctx, "board_boat", id, {}, "steigt_ein", "steigt ins Boot")
		"sea_unload":
			if not bs.boats.has(id):
				return {"ok": false, "state": "", "reason": "das Boot ist weg"}
			var g3 := _near_boat(cr, ctx, id, "holt seine Tauschware")
			if not g3.is_empty():
				return g3
			if int(o["piece"]) in bs.boats[id]["load"]:
				return BoatBehavior._req(cr, ctx, "unload_cargo", id, {"object": int(o["piece"])}, "lädt_aus", "nimmt seine Tauschware aus dem Boot")
			return WritingBehavior._lift(cr, ctx, int(o["piece"]), "nimmt seine Tauschware")
		"sea_loot":
			return _loot(cr, o, ctx)
		"aboard":
			return _set_out(cr, o, ctx) if str(o["do"]) == "sea" else BoatBehavior._req(cr, ctx, "wait", 0, {"duration_s": 3.0}, "wartet", "wartet an Bord")
	return {"ok": false, "state": "", "reason": "unbekannt"}


static func _stow_food(cr: Creature, ctx: LifeContext, id: int) -> Dictionary:
	cr.social["holding_for_sharing"] = false
	if cr.held_object_id != 0:          # stow nimmt zuerst, was in der Hand ist – das bleibt beim Wesen
		var keep := cr.held_object_id
		var mode := cr.hold_mode
		cr.held_object_id = 0
		var r: Dictionary = ctx.boats.stow(cr, id)
		cr.held_object_id = keep
		cr.hold_mode = mode
		return {"ok": r["ok"], "state": "verlädt", "reason": "verstaut Vorrat im Boot" if r["ok"] else str(r["message"])}
	return BoatBehavior._req(cr, ctx, "stow_cargo", id, {}, "verlädt", "verstaut Vorrat im Boot")


static func _loot(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var sea: Dictionary = cr.tech["sea"]
	var id := int(o["boat"])
	if cr.carried_item_id != 0:
		if not ctx.boats.boats.has(id):
			return {"ok": false, "state": "", "reason": "das Boot ist weg"}
		var g := _near_boat(cr, ctx, id, "trägt Beute zum Boot")
		if not g.is_empty():
			return g
		sea["loot"] = int(sea.get("loot", 0)) + 1
		return _stow_food(cr, ctx, id)
	var tid := int(o["target"])
	var p = ctx.position_of(tid)
	if p == null:
		return {"ok": false, "state": "", "reason": "die Beute ist weg"}
	if ctx.distance_xz(cr.position, p) > 1.0:
		return WritingBehavior._go(cr, ctx, p, "schleicht zu fremder Nahrung")
	var victim := 0
	for v in cr.visible_creatures:
		var w: Creature = ctx.creatures.get(int(v["id"]), null)
		if v["alive"] and w != null and int(w.tech.get("islands", {}).get("home", ctx.archipelago.nr)) == ctx.archipelago.nr and float(v["d"]) <= 6.0:
			victim = w.id
			break
	if victim != 0 and ctx.society != null:
		ctx.society.conflicts.open(cr, victim, "überfall", {"object": tid})
	ctx.publish({"type": "raid", "actor": cr.id, "target": victim, "position": cr.position, "consequences": {"item": tid, "from_island": int(sea.get("home", 0))}, "visibility_m": 12.0})
	return BoatBehavior._req(cr, ctx, "pick_up", tid, {}, "raubt", "nimmt fremde Nahrung")


## Zum Kartenrand fahren und dort die Überfahrt beginnen.
static func _set_out(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var ar: Archipelago = ctx.archipelago
	var bs: BoatSystem = ctx.boats
	var sea: Dictionary = cr.tech["sea"]
	var id := int(o["boat"])
	var to := int(sea["to"])
	if ar.at_edge(bs.pos3(bs.boats[id])):
		return BoatBehavior._req(cr, ctx, "set_out", id, {"to": to, "why": "heim" if str(sea["stage"]) == "heim" else str(sea["why"])}, "sticht_in_see", "fährt hinaus nach „%s“" % ar.name_of(to))
	var need := float(bs.state_of(id).get("draught_m", 0.2)) + 0.1
	var ep := ar.edge_point(ar.dir_to(to), need)
	sea["tries"] = int(sea.get("tries", 0)) + 1
	if ep == Vector3.INF or int(sea["tries"]) > 6:
		var home_going := str(sea["stage"]) == "heim"
		_stop(cr, ctx, "kommt mit dem Boot nicht aufs offene Meer")
		return {"ok": true, "state": "kehrt_um", "reason": "kommt nicht aufs offene Meer%s" % (" und bleibt hier" if home_going else "")}
	return BoatBehavior._req(cr, ctx, "sail_boat", id, {"pos": [ep.x, ep.z]}, "fährt", "fährt aufs Meer hinaus")
