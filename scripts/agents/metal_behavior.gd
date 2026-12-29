class_name MetalBehavior
extends RefCounted
## Alpha 1.15 (Plan V26): Erz und Metall im Entscheider der Wesen – Optionen, kein zweiter Entscheider, kein Freischalter. Jede Option gründet auf
## dem, was das Wesen kennt (gesehene Gegenstände) und hält:
##   crush_ore    – Erzbrocken und ein Klopfstein in der Nähe → zerschlagen (dieselbe Handlung wie jede Bearbeitung)
##   ore_in_fire  – Neugier: ein bunter, schwerer Stein kommt in die heiße Brennstelle oder ans Feuer (rösten; mit Holzkohle in der Glut entsteht
##                  schon bei wenig Hitze Blei oder Zinn – so kann das Verhütten zufällig entdeckt werden)
##   wash_ore     – zerkleinertes, unreines Erz am Wasser auswaschen
##   pick_prills  – Metallkörner aus zerschlagener Schlacke lesen
##   haft_head    – einen gegossenen Kopf mit Schaftloch auf einen Stab setzen
## Der lange Weg (Tiegel beschicken, Ofen, Luft, gießen) ist eine Arbeitskette: WorkSystem „verhuetten“.
## Begrenztes Budget je Spieltag (metallurgy.json → behavior.budget_per_day), damit Versorgung und Überleben weiterlaufen.

const IDS := ["crush_ore", "ore_in_fire", "wash_ore", "pick_prills", "haft_head"]


static func bcfg() -> Dictionary:
	return AlloySystem.section("behavior")


static func _day(ctx: LifeContext) -> int:
	return ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String) -> bool:
	var b: Dictionary = cr.tech.get("metal_budget", {})
	return int(b.get("day", -1)) != _day(ctx) or int(b.get(key, 0)) < int(bcfg().get("budget_per_day", 2))


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var b: Dictionary = cr.tech.get("metal_budget", {})
	if int(b.get("day", -1)) != _day(ctx):
		b = {"day": _day(ctx)}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["metal_budget"] = b


## Bekannte freie Stücke in der Nähe (gehaltenes zuerst), nach Entfernung.
static func near_pieces(cr: Creature, ctx: LifeContext, r: float, with_records: bool = false) -> Array:
	var list: Array = []
	if ctx.material_pieces.has(cr.held_object_id):
		list.append([-1.0, cr.held_object_id])
	for id in (cr.tech.get("objects", {}) if not cr.tech.is_empty() else {}):
		var p: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if p == null or not p.is_free() or p.structure_id != 0 or p.reserved_by != 0 or p.shape == "heap" or p.id == cr.held_object_id or not with_records and WritingSystem.kept(ctx, cr, p.id):
			continue
		var d := ctx.distance_xz(cr.position, p.position)
		if d <= r:
			list.append([snappedf(d, 0.001), p.id])
	list.sort()
	return list.map(func(e): return ctx.material_pieces[int(e[1])])


## Klopfstein: handliches Steinstück, das es schwingen kann (oder ein gehaltener Hammer).
static func hammer_id(cr: Creature, ctx: LifeContext, near: Array) -> int:
	if cr.held_object_id != 0 and ctx.assemblies.has(cr.held_object_id) and (ctx.assemblies[cr.held_object_id] as Assembly).head_part_id != 0:
		return cr.held_object_id
	var lim := minf(1.3, ToolUseSystem.swing_limit_kg(cr, ctx) * 0.95)          # Alpha 1.19: nicht einer, der ihm beim Schlagen zu schwer wird
	for p in near:
		var mp := p as MaterialPiece
		if mp.material_id in ["stone", "flint", "limestone"] and mp.shape in ["lump", "block"] and mp.mass_kg >= 0.25 and mp.mass_kg <= lim:
			return mp.id
	return 0


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	var out: Array = []
	var bc := bcfg()
	if hungry or cr.tech.is_empty() or ctx.metallurgy == null or bc.is_empty() or not bool(bc.get("enabled", true)) or not ctx.metallurgy.has_ore_or_metal():
		return out
	var r := float(bc.get("radius_m", 10.0))
	var near := near_pieces(cr, ctx, r)
	if near.is_empty():
		return out
	var cur := cr.personality.v("neugier")
	var knows := MetalLore.knows_smelting(cr)
	var base := float(bc.get("weight_known", 0.45) if knows else bc.get("weight", 0.28)) * free * ((0.7 + 0.3 * cur) if knows else (0.4 + cur))
	var fine := float(bc.get("crush_to_mm", 6.0))
	var ore: MaterialPiece = null
	var coarse: MaterialPiece = null
	var slag: MaterialPiece = null
	var head: MaterialPiece = null
	var rod: MaterialPiece = null
	for p in near:
		var mp := p as MaterialPiece
		if OreSystem.is_ore(mp) and mp.mass_kg >= 0.03:
			if float(mp.lithic.get("grain_mm", 50.0)) > fine:
				coarse = mp if coarse == null else coarse
			elif ore == null:
				ore = mp
		elif OreSystem.is_slag(mp) and OreSystem.frac(mp, "met") * mp.mass_kg > 0.001:
			slag = mp if slag == null else slag
		elif head == null and bool(mp.lithic.get("socket", false)) and MetalCraft.is_metal(mp):
			head = mp
		elif rod == null and mp.shape == "rod" and mp.material_id == "wood" and mp.dims_m.x >= 0.3 and mp.dims_m.x <= 0.9 and mp.dims_m.y <= 0.035:
			rod = mp
	var ham := hammer_id(cr, ctx, near)
	if coarse != null and ham != 0 and ham != coarse.id and _budget_ok(cr, ctx, "crush"):
		out.append({"id": "crush_ore", "goal": "work", "u": base, "parts": {"erz_zerschlagen": base}, "piece": coarse.id, "tool": ham})
	elif slag != null and ham != 0 and float(slag.lithic.get("grain_mm", 50.0)) > 4.0 and knows and _budget_ok(cr, ctx, "crush"):
		out.append({"id": "crush_ore", "goal": "work", "u": base * 0.8, "parts": {"schlacke_zerschlagen": base * 0.8}, "piece": slag.id, "tool": ham})
	if slag != null and float(slag.lithic.get("grain_mm", 50.0)) <= 8.0 and _budget_ok(cr, ctx, "prills"):
		out.append({"id": "pick_prills", "goal": "work", "u": base, "parts": {"metall_lesen": base}, "piece": slag.id})
	if head != null and rod != null and _budget_ok(cr, ctx, "haft"):
		var uh := float(bc.get("weight_known", 0.45)) * free
		out.append({"id": "haft_head", "goal": "work", "u": uh, "parts": {"kopf_schaeften": uh}, "piece": head.id, "rod": rod.id})
	if ore != null and not knows and _budget_ok(cr, ctx, "fire"):
		var spot = CeramicsBehavior._fire_spot(ctx, ore.position, 15.0) if ctx.fire != null and ctx.fire.active() and ctx.kilns != null else null
		if spot != null and not _near_glow(ore, spot):
			var uf := base * float(bc.get("fire_factor", 0.9))
			out.append({"id": "ore_in_fire", "goal": "work", "u": uf, "parts": {"neugier_feuer": uf}, "piece": ore.id})
	if ore != null and OreSystem.frac(ore, "gan") > 0.25 and (knows or cur > 0.6) and _budget_ok(cr, ctx, "wash"):
		var wc = water_near(ctx, ore.position, r)
		if wc != null:
			var uw := base * float(bc.get("wash_factor", 0.7))
			out.append({"id": "wash_ore", "goal": "work", "u": uw, "parts": {"erz_waschen": uw}, "piece": ore.id, "at": [wc.x, wc.y, wc.z]})
	return out


## Liegt das Erz schon am Feuer (dann nicht noch einmal hinlegen)?
static func _near_glow(ore: MaterialPiece, spot: Dictionary) -> bool:
	return ore.carrier_id == 0 and Vector2(ore.position.x - (spot["pos"] as Vector3).x, ore.position.z - (spot["pos"] as Vector3).z).length() < 0.8


## Nächster begehbarer Platz am Wasser (flaches Wasser in Reichweite der Hand) oder null.
static func water_near(ctx: LifeContext, pos: Vector3, r: float):
	var nav := ctx.nav
	var c0 := nav.world_to_col(pos)
	var n := int(ceil(r / nav.cell))
	var best = null
	var bd := r + 1.0
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := c0 + Vector2i(dx, dz)
			if not nav.in_bounds(c) or nav.water_depth(c) < 0.05:
				continue
			for d in DigPlanner.DIRS:
				var s: Vector2i = c + d
				if not nav.in_bounds(s) or not nav.is_walkable(s) or nav.water_depth(s) > 0.0:
					continue
				var p := nav.col_center(s)
				var dist := ctx.distance_xz(pos, p)
				if dist < bd:
					bd = dist
					best = p
	return best


# ── Ausführen ────────────────────────────────────

static func _go(cr: Creature, ctx: LifeContext, pos: Vector3, arrive: float, state: String, why: String) -> Dictionary:
	var r := ctx.executor.request(cr.id, "move_to", 0, pos, {"arrive_radius_m": arrive})
	return {"ok": (r["result"] as ActionResult).ok, "state": state, "reason": why}


## Sorgt dafür, dass Stück id in der Hand ist. {} = ist schon so; sonst die angeforderte Teilhandlung.
static func _take(cr: Creature, ctx: LifeContext, id: int, state: String, why: String) -> Dictionary:
	if cr.held_object_id == ConstructionSystem.top_id(ctx, id):
		return {}
	if cr.held_object_id != 0:
		var rd := ctx.executor.request(cr.id, "drop", 0, null, {"object": true})
		return {"ok": (rd["result"] as ActionResult).ok, "state": state, "reason": "legt #%d ab" % cr.held_object_id}
	var p: Vector3 = ctx.position_of(id)
	if ctx.distance_xz(cr.position, p) > 0.9:
		return _go(cr, ctx, p, 0.6, state, why)
	var r := ctx.executor.request(cr.id, "equip_tool", id, null, {"carry": true})
	return {"ok": (r["result"] as ActionResult).ok, "state": state, "reason": why}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(int(o.get("piece", 0)), null)
	if mp == null:
		return {"ok": false, "state": "", "reason": "das Stück ist weg"}
	match str(o["id"]):
		"crush_ore":
			var t := _take(cr, ctx, int(o["tool"]), "holt_klopfstein", "holt einen Klopfstein")
			if not t.is_empty():
				return t
			if ctx.distance_xz(cr.position, mp.position) > 0.8:
				return _go(cr, ctx, mp.position, 0.5, "geht_zum_erz", "geht zum Erz")
			var r := ctx.executor.request(cr.id, "deform_material", mp.id, null, {"strikes": 30})
			if (r["result"] as ActionResult).ok:
				_spend(cr, ctx, "crush")
			return {"ok": (r["result"] as ActionResult).ok, "state": "zerschlägt", "reason": "zerschlägt %s" % mp.label}
		"pick_prills":
			if ctx.distance_xz(cr.position, mp.position) > 0.8:
				return _go(cr, ctx, mp.position, 0.5, "geht_zur_schlacke", "geht zur Schlacke")
			var r2 := ctx.executor.request(cr.id, "pick_prills", mp.id)
			if (r2["result"] as ActionResult).ok:
				_spend(cr, ctx, "prills")
			return {"ok": (r2["result"] as ActionResult).ok, "state": "liest_metall", "reason": "liest Metallkörner aus der Schlacke"}
		"haft_head":
			if ctx.distance_xz(cr.position, mp.position) > 0.8:
				return _go(cr, ctx, mp.position, 0.5, "geht_zum_kopf", "geht zum gegossenen Kopf")
			var rod: MaterialPiece = ctx.material_pieces.get(int(o["rod"]), null)
			if rod == null:
				return {"ok": false, "state": "", "reason": "der Stab ist weg"}
			if ctx.distance_xz(cr.position, rod.position) > 0.9:
				var t3 := _take(cr, ctx, rod.id, "holt_stab", "holt einen Stab für den Stiel")
				if not t3.is_empty():
					return t3
			var r3 := ctx.executor.request(cr.id, "haft_tool", mp.id, null, {"rod": rod.id})
			if (r3["result"] as ActionResult).ok:
				_spend(cr, ctx, "haft")
			return {"ok": (r3["result"] as ActionResult).ok, "state": "schäftet", "reason": "setzt %s auf einen Stiel" % mp.label}
		"wash_ore":
			var t4 := _take(cr, ctx, mp.id, "nimmt_erz", "nimmt das Erz")
			if not t4.is_empty():
				return t4
			var w := Vector3(float(o["at"][0]), float(o["at"][1]), float(o["at"][2]))
			if ctx.distance_xz(cr.position, w) > 0.5:
				return _go(cr, ctx, w, 0.25, "trägt_zum_wasser", "trägt das Erz ans Wasser")
			var r4 := ctx.executor.request(cr.id, "wash_ore", mp.id, null, {"passes": 3})
			if (r4["result"] as ActionResult).ok:
				_spend(cr, ctx, "wash")
			return {"ok": (r4["result"] as ActionResult).ok, "state": "wäscht_erz", "reason": "wäscht das Erz aus"}
		"ore_in_fire":
			var t5 := _take(cr, ctx, mp.id, "nimmt_erz", "nimmt den bunten Stein")
			if not t5.is_empty():
				return t5
			var spot = CeramicsBehavior._fire_spot(ctx, cr.position, 18.0)
			if spot == null:
				return {"ok": false, "state": "", "reason": "kein Feuer mehr"}
			if ctx.distance_xz(cr.position, spot["pos"]) > 0.95:
				return _go(cr, ctx, spot["pos"], 0.75, "trägt_zum_feuer", "trägt den Stein zum Feuer")
			var r5: Dictionary
			if int(spot["kiln"]) != 0:
				r5 = ctx.executor.request(cr.id, "load_kiln", 0, null, {"kiln": int(spot["kiln"])})
			else:
				r5 = ctx.executor.request(cr.id, "drop", 0, null, {"object": true})
			if (r5["result"] as ActionResult).ok:
				_spend(cr, ctx, "fire")
			return {"ok": (r5["result"] as ActionResult).ok, "state": "legt_erz_ins_feuer", "reason": "legt den bunten Stein ins Feuer, um zu sehen, was geschieht"}
	return {"ok": false, "state": "", "reason": "unbekannt"}
