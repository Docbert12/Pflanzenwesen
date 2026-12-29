class_name MechanicsBehavior
extends RefCounted
## Alpha 1.18 (Plan M10): Räder, Karren, Rampen und Aufzüge im einen Entscheider der Wesen – Optionen aus Bedarf, kein Freischalter.
##   make_cart    – Achse, Holme und Schnur sind da, ein dicker Stamm und eine Schneide auch: Scheibe abhacken, Loch arbeiten, Karren binden
##                  (ein Schritt je Entscheidung; was fertig ist, bleibt liegen und wird später weiterverwendet)
##   haul_cart    – ein Karren steht da, anderswo liegen schwere Dinge, die ins Lager oder an eine Baustelle gehören: hinfahren, laden, zurück
##   propose_lift – ein Ziel liegt mehr als einen Meter höher oder tiefer, und kein Weg führt hin: einen Seilaufzug an der Kante vorschlagen
##   lift_part    – dem Aufzug fehlt eine Rolle, das Seil oder die Plattform, und keines liegt bereit: das Teil machen (wer schon eine
##                  Aufgabe am Bau hat, macht das Teil als Teil dieser Aufgabe: ProjectBehavior ruft make_step/make_part)
##   crank_winch  – oben an einer Winde: die Plattform hochkurbeln, wenn unten etwas darauf liegt
## Eine Stufe ohne Rampe hält den Karren auf; hat das Wesen zwei passende Stäbe, legt es eine.

static func dcfg(ctx: LifeContext) -> Dictionary:
	return ctx.mechanics.cfg.get("decision", {}) if ctx.mechanics != null else {}


static func _day(ctx: LifeContext) -> int:
	return ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	var ms: MechanicsSystem = ctx.mechanics
	if ms == null or ms.cfg.is_empty() or cr.tech.is_empty():
		return []
	var dc := dcfg(ctx)
	var out: Array = []
	if cr.tech.has("haul"):
		var u0 := float(dc.get("haul_weight", 0.24)) * 1.5 * maxf(0.2, free)
		out.append({"id": "haul_cart", "goal": "work", "u": u0, "parts": {"karren_unterwegs": u0}})
		return out
	if hungry or free <= 0.0:
		return out
	var pers := cr.personality
	var near := MetalBehavior.near_pieces(cr, ctx, float(dc.get("radius_m", 9.0)))
	var h := haul_plan(cr, ctx)
	if not h.is_empty():
		var u1 := float(dc.get("haul_weight", 0.24)) * free * (0.3 + 0.5 * pers.v("beharrlichkeit") + 0.3 * pers.v("hilfsbereitschaft"))
		out.append({"id": "haul_cart", "goal": "work", "u": u1, "parts": {"karren": u1}, "plan": h})
	if int(cr.tech.get("cart_day", -9)) < _day(ctx):
		var c := cart_step(cr, ctx, near)
		if not c.is_empty():
			var u2 := float(dc.get("build_weight", 0.18)) * free * (0.2 + 0.4 * pers.v("neugier") + 0.4 * pers.v("beharrlichkeit")) * (1.35 if bool(c.get("begun", false)) else 1.0)
			out.append({"id": "make_cart", "goal": "work", "u": u2, "parts": {"karren_bauen": u2}, "step": c})
	var lp := lift_part(cr, ctx, near) if ctx.projects == null or ctx.projects.task_of(cr).is_empty() else {}
	if not lp.is_empty():
		var u3 := float(dc.get("part_weight", 0.3)) * free * (0.5 + 0.5 * pers.v("beharrlichkeit"))
		out.append({"id": "lift_part", "goal": "work", "u": u3, "parts": {"aufzug_teil": u3}, "step": lp})
	elif ctx.projects != null and cr.tech.has("beyond") and int(cr.tech.get("lift_day", -9)) < _day(ctx):
		var s := lift_site(cr, ctx)
		if not s.is_empty():
			var u4 := float(dc.get("lift_weight", 0.26)) * free * (0.3 + 0.5 * pers.v("neugier") + 0.2 * pers.v("beharrlichkeit"))
			out.append({"id": "propose_lift", "goal": "work", "u": u4, "parts": {"aufzug_vorschlagen": u4}, "pos": s["pos"], "heading": s["heading"]})
	var w := winch_step(cr, ctx)
	if not w.is_empty():
		var u5 := float(dc.get("part_weight", 0.3)) * free * (0.4 + 0.6 * pers.v("hilfsbereitschaft"))
		out.append({"id": "crank_winch", "goal": "work", "u": u5, "parts": {"winde": u5}, "winch": w["id"], "up": w["up"], "unload": w["unload"]})
	return out


static func _tool(cr: Creature, ctx: LifeContext, near: Array, chop: bool) -> int:
	var hd: Dictionary = ctx.boats.hollow_tool(cr) if ctx.boats != null else {}
	if not hd.is_empty() and (not chop or bool(hd["chop"])):
		return cr.held_object_id
	for p in near:
		var mp := p as MaterialPiece
		if mp.id != cr.held_object_id and mp.mass_kg <= ToolUseSystem.carry_limit_two_kg(cr, ctx) and (LithicForm.can(mp, "hacken", ctx) if chop else (LithicForm.can(mp, "bohren", ctx) or LithicForm.can(mp, "schneiden", ctx))):
			return mp.id
	return 0


## Nächster Schritt zu einem Karren aus dem, was das Wesen in der Nähe kennt. {} = es fehlt etwas Unersetzliches oder die Erfahrung.
static func cart_step(cr: Creature, ctx: LifeContext, near: Array) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var wc: Dictionary = ms.cfg.get("wheel", {})
	var cc: Dictionary = ms.cfg.get("cart", {})
	var pr: Dictionary = cr.tech.get("practice", {})
	var heavy := int(pr.get("ziehen", 0)) + int(pr.get("rollen", 0)) * 2 + int(pr.get("tragen", 0))
	if heavy < int(dcfg(ctx).get("min_hauls", 6)) and cr.personality.v("neugier") < 0.75:
		return {}
	for id in ms.carts:          # es gibt schon einen
		if ctx.distance_xz(cr.position, ms.pos3(ms.carts[id])) < 20.0:
			return {}
	var wheels: Array = []
	var discs: Array = []
	var trunks: Array = []
	var rods: Array = []
	var cords: Array = []
	var ckg := 0.0
	for p in near:
		var mp := p as MaterialPiece
		if mp.storage_id != 0 or mp.damage >= 1.0:
			continue
		if ms.is_disc(mp):
			if ms.wheel_of(mp)["ok"]:
				wheels.append(mp)
			else:
				discs.append(mp)
		elif mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.y >= float(wc.get("min_d_m", 0.14)) and not bool(mp.lithic.get("canoe", false)) and float(mp.lithic.get("hollow_m3", 0.0)) <= 0.0:
			trunks.append(mp)
		elif mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.y >= float(cc.get("pole_min_d_m", 0.018)) and mp.dims_m.y <= 0.07:
			rods.append(mp)
		elif mp.material_id in ["plant_fiber", "sinew"] and mp.shape in ["cord", "bundle"] and ckg < float(cc.get("cord_kg_per_axle", 0.03)):
			cords.append(mp.id)
			ckg += mp.mass_kg
	if ckg < float(cc.get("cord_kg_per_axle", 0.03)) or rods.size() < 3:
		return {}
	var poles: Array = rods.filter(func(q): return q.dims_m.x >= float(cc.get("pole_min_len_m", 0.8)))
	poles.sort_custom(func(a, b): return a.dims_m.x > b.dims_m.x or a.dims_m.x == b.dims_m.x and a.id < b.id)
	if poles.size() < 2:
		return {}
	poles = poles.slice(0, 2)
	var pids: Array = poles.map(func(q): return q.id)
	# Achse: der dickste übrige Stab, lang genug für zwei Räder
	var axle: MaterialPiece = null
	for q in rods:
		if not q.id in pids and q.dims_m.x >= float(cc.get("track_min_m", 0.3)) + 0.14 and q.dims_m.y >= 0.02 and (axle == null or q.dims_m.y > axle.dims_m.y):
			axle = q
	if axle == null:
		return {}
	# zwei Räder, die zusammen und zu dieser Achse passen
	var fit: Array = wheels.filter(func(q): return float(q.lithic["bore_m"]) >= axle.dims_m.y and float(q.lithic["bore_m"]) - axle.dims_m.y <= float(wc.get("axle_clear_max_m", 0.012)))
	var pair := _pair(fit, float(wc.get("max_spread", 0.15)))
	if not pair.is_empty():
		return {"do": "build", "begun": true, "wheels": pair, "axle": axle.id, "poles": pids, "cords": cords, "at": (ctx.material_pieces[pair[0]] as MaterialPiece).position}
	# eine Scheibe ohne (oder mit zu engem) Loch
	for q in discs + wheels.filter(func(v): return float(v.lithic["bore_m"]) < axle.dims_m.y):
		var t := _tool(cr, ctx, near, false)
		if t != 0 and t != q.id and axle.dims_m.y + 0.004 <= 0.5 * q.dims_m.y:
			return {"do": "bore", "begun": true, "disc": q.id, "tool": t, "d_m": axle.dims_m.y + 0.004}
		return {}
	if trunks.is_empty():
		return {}
	var chop := _tool(cr, ctx, near, true)
	if chop == 0:
		return {}
	trunks.sort_custom(func(a, b): return float(a.lithic.get("slice_m3", 0.0)) > float(b.lithic.get("slice_m3", 0.0)) or float(a.lithic.get("slice_m3", 0.0)) == float(b.lithic.get("slice_m3", 0.0)) and a.id < b.id)
	return {"do": "slice", "begun": float(trunks[0].lithic.get("slice_m3", 0.0)) > 0.0 or not fit.is_empty(), "log": trunks[0].id, "tool": chop}


static func _pair(list: Array, spread: float) -> Array:
	var l := list.duplicate()
	l.sort_custom(func(a, b): return a.dims_m.y > b.dims_m.y or a.dims_m.y == b.dims_m.y and a.id < b.id)
	for i in range(1, l.size()):
		if l[i - 1].dims_m.y - l[i].dims_m.y <= l[i - 1].dims_m.y * spread:
			return [l[i - 1].id, l[i].id]
	return []


## Wohin gehören schwere Dinge? Das nächste Lager oder eine bekannte Baustelle, der noch etwas fehlt. {} = nirgends hin.
static func _home(cr: Creature, ctx: LifeContext) -> Dictionary:
	var best := {}
	var bd := 60.0
	for sid in ctx.storages:
		if (ctx.storages[sid] as StoragePlace).kind == FoodStoreSystem.KIND:
			continue
		var p: Vector3 = (ctx.storages[sid] as StoragePlace).position
		var d := ctx.distance_xz(cr.position, p)
		if d < bd:
			bd = d
			best = {"pos": p, "why": "ins Lager", "storage": int(sid)}
	if ctx.projects != null:
		for pid in ctx.projects.projects:
			var pj: Dictionary = ctx.projects.projects[pid]
			if str(pj["status"]) == "aktiv" and ctx.projects.knows(cr, pj):
				var q: Vector3 = ctx.projects._ppos(pj)
				if ctx.distance_xz(cr.position, q) < bd:
					bd = ctx.distance_xz(cr.position, q)
					best = {"pos": q, "why": "zur Baustelle"}
	return best


## Lohnt sich eine Fuhre? Ein freier Karren in der Nähe und anderswo genug schwere Stücke, die das Wesen kennt. {} = nein.
static func haul_plan(cr: Creature, ctx: LifeContext) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var dc := dcfg(ctx)
	if ms.carts.is_empty() or int(cr.tech.get("haul_day", -9)) >= _day(ctx):
		return {}
	var cart := 0
	for id in ms.carts:
		var c: Dictionary = ms.carts[id]
		if (c["team"] as Array).is_empty() and (c["load"] as Array).is_empty() and ctx.distance_xz(cr.position, ms.pos3(c)) <= float(dc.get("cart_radius_m", 14.0)) \
				and (int(c["by"]) in [0, cr.id] or cr.relations.trust(int(c["by"])) >= 0.3):
			cart = int(id)
			break
	if cart == 0:
		return {}
	var home := _home(cr, ctx)
	if home.is_empty():
		return {}
	var hp: Vector3 = home["pos"]
	var goods: Array = []
	for oid in cr.tech["objects"]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(oid), null)
		if mp == null or not wanted(ctx, cr, mp) or ctx.distance_xz(mp.position, hp) < float(dc.get("min_way_m", 8.0)) or ctx.distance_xz(mp.position, cr.position) > float(dc.get("goods_radius_m", 40.0)):
			continue
		goods.append(mp)
	var best := {}
	var bk := float(dc.get("min_load_kg", 9.0))
	for g in goods:
		var kg := 0.0
		for q in goods:
			if ctx.distance_xz(g.position, q.position) <= 4.0:
				kg += q.mass_kg
		if kg > bk:
			bk = kg
			best = {"cart": cart, "from": [g.position.x, g.position.z], "to": [hp.x, hp.z], "why": home["why"], "kg": kg, "storage": int(home.get("storage", 0))}
	return best


## Rohstoffe, die sich zu fahren lohnt: frei, nicht im Lager, nicht verbaut, schwer genug für die Mühe, aber noch zu heben.
static func wanted(ctx: LifeContext, cr: Creature, mp: MaterialPiece) -> bool:
	return mp.is_free() and mp.structure_id == 0 and mp.storage_id == 0 and mp.reserved_by == 0 and mp.shape != "heap" and mp.mass_kg >= float(dcfg(ctx).get("piece_min_kg", 0.8)) \
		and mp.mass_kg <= ToolUseSystem.carry_limit_two_kg(cr, ctx) and not mp.material_id in ["plant_tissue", "animal_tissue", "plant_fiber", "paper"] and mp.lithic.get("bore_m", 0.0) == 0.0 \
		and ctx.mechanics.load_of(mp.id) == 0 and ctx.mechanics.ramp_of_piece(mp.id) == 0 and (ctx.boats == null or ctx.boats.load_of(mp.id) == 0) and not WritingSystem.kept(ctx, cr, mp.id)


# ── Aufzug ────────────────────────────────────────

## Kante, an der ein Aufzug den Weg zu dem Ort öffnen würde, an den das Wesen vergeblich wollte.
static func lift_site(cr: Creature, ctx: LifeContext) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var b: Dictionary = cr.tech["beyond"]
	if int(b.get("n", 0)) < int(dcfg(ctx).get("min_beyond", 2)):
		return {}
	for pid in ctx.projects.projects:          # es wird schon einer gebaut
		var pj: Dictionary = ctx.projects.projects[pid]
		if str(pj["goal"]) in ["aufzug", "winde"] and str(pj["status"]) in ["aktiv", "pausiert"] and ctx.distance_xz(ctx.projects._ppos(pj), cr.position) < 60.0:
			return {}
	var nav := ctx.nav
	var goal := Vector3(float(b["pos"][0]), float(b["pos"][1]), float(b["pos"][2]))
	var gc := nav.world_to_col(goal)
	if not nav.in_bounds(gc) or not nav.is_walkable(gc):
		return {}
	var there: Dictionary = DigPlanner.region(nav, gc, 700)["cols"]
	var hc := nav.world_to_col(cr.position)
	if there.has(hc):
		cr.tech.erase("beyond")          # inzwischen führt ein Weg hin
		return {}
	var best := {}
	var bd := INF
	var tries := 0
	for c in there:
		for o in DigPlanner.DIRS:
			var q: Vector2i = c + o
			if there.has(q) or not nav.in_bounds(q) or not nav.is_walkable(q):
				continue
			var dh := nav.ground_y(q) - nav.ground_y(c)
			if absf(dh) < 2.0 * nav.cell - 0.01:
				continue
			var d := Vector2(q - hc).length() + Vector2(c - gc).length()
			if d >= bd or d * nav.cell > float(dcfg(ctx).get("lift_radius_m", 40.0)) * 2.0:
				continue
			var st := ms.site_for(c, q) if dh > 0.0 else ms.site_for(q, c)
			if not st["ok"] or tries > 24:
				continue
			tries += 1
			if not nav.find_path(hc, q, 0.0)["ok"]:
				continue
			bd = d
			best = {"pos": st["pos"], "heading": st["heading"]}
	return best


## Fehlt einem Aufzug (oder einer Winde), den das Wesen kennt, ein Teil, das nirgends bereitliegt? {"do", …} = der nächste Schritt dazu.
static func lift_part(cr: Creature, ctx: LifeContext, near: Array) -> Dictionary:
	if ctx.projects == null:
		return {}
	var ms: MechanicsSystem = ctx.mechanics
	for pid in SaveManager.sorted_keys(ctx.projects.projects):
		var pj: Dictionary = ctx.projects.projects[pid]
		if not str(pj["goal"]) in ["aufzug", "winde"] or not str(pj["status"]) in ["aktiv", "pausiert"] or not ctx.projects.knows(cr, pj) or cr.id in pj["declined"]:
			continue
		var s: Structure = ctx.projects.structure_of(pj)
		if s == null or ctx.distance_xz(cr.position, s.position) > 30.0:
			continue
		for i in s.slots.size():
			if int(s.slots[i].get("part_id", 0)) != 0:
				continue
			var role := BuildingSystem.role_of(ctx, s, i)
			if not role in MADE_ROLES or _ready(cr, ctx, s, i, role):
				continue
			var st := make_step(cr, ctx, s, role, near)
			if not st.is_empty():
				return st
	return {}


const MADE_ROLES := ["rolle", "hubseil", "plattform"]
const MAKER_S := 90.0          # so lange gilt „macht gerade jemand“ nach dem letzten Schritt


## Nächster Schritt zu einem fehlenden Teil dieses Hebewerks. {} = geht gerade nicht.
static func make_step(cr: Creature, ctx: LifeContext, s: Structure, role: String, near: Array) -> Dictionary:
	if ctx.mechanics == null or not role in MADE_ROLES:
		return {}
	var gone := {}          # was andere gerade verarbeiten, bleibt liegen
	for m in _makers(ctx, cr):
		for pid in m.get("parts", []):
			gone[int(pid)] = true
	# ein fertiges Teil liegt weit weg (Fasern wachsen, wo sie wachsen): hinbringen statt ein zweites zu machen
	for oid in (cr.tech["objects"] as Dictionary).keys() + [cr.held_object_id]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(oid), null)
		if mp == null or gone.has(mp.id) or not (mp.is_free() or mp.id == cr.held_object_id) or mp.structure_id != 0 or not _suits(ctx, mp, role) or role == "hubseil" and FiberSystem.length_of(mp) < ctx.mechanics.rope_need_m(s):
			continue
		if ctx.distance_xz(cr.position, mp.position) <= 30.0 and ctx.distance_xz(mp.position, s.position) > (3.0 if mp.id == cr.held_object_id else 15.0):
			return {"do": "bring", "piece": mp.id, "parts": [mp.id], "role": role, "site": s.id}
	var st := _make(cr, ctx, near.filter(func(q): return not gone.has(q.id)) if not gone.is_empty() else near, role, ctx.mechanics.rope_need_m(s))
	if not st.is_empty():
		st["role"] = role
		st["site"] = s.id
	return st


## Wer macht gerade ein Teil? (Einträge der anderen Wesen, frisch)
static func _makers(ctx: LifeContext, cr: Creature) -> Array:
	var out: Array = []
	for cid in ctx.creatures:
		var o: Creature = ctx.creatures[cid]
		if o.id == cr.id or not o.alive or not o.tech.has("lift_make"):
			continue
		var t := float(o.tech["lift_make"]["t"])
		var ga: GameAction = ctx.executor.running.get(o.id, null)          # Flechten dauert zehn Minuten: solange die Arbeit läuft, gilt der Eintrag
		if ctx.now() - t < MAKER_S or ga != null and ga.type in ["fiber_work", "slice_log", "bore_wheel"] and absf(ga.started_t - t) < 2.0:
			out.append(o.tech["lift_make"])
	return out


## Einen Schritt ausführen und merken, woran das Wesen arbeitet.
static func make_part(cr: Creature, st: Dictionary, ctx: LifeContext) -> Dictionary:
	var r := _part(cr, st, ctx)
	if r["ok"]:
		cr.tech["lift_make"] = {"site": int(st.get("site", 0)), "role": str(st.get("role", "")), "t": snappedf(ctx.now(), 0.1), "parts": (st.get("parts", []) as Array).duplicate()}
	return r


## Liegt ein passendes Teil schon in Reichweite eines Bauenden, oder macht es gerade ein anderer?
static func _ready(cr: Creature, ctx: LifeContext, s: Structure, i: int, role: String) -> bool:
	var need := 0
	for k in s.slots.size():
		if BuildingSystem.role_of(ctx, s, k) == role and int(s.slots[k].get("part_id", 0)) == 0:
			need += 1
	var have := 0
	for m in _makers(ctx, cr):
		if int(m["site"]) == s.id and str(m["role"]) == role:
			have += 1
	for oid in cr.tech["objects"]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(oid), null)
		if mp == null or mp.structure_id != 0 or mp.assembly_id != 0 or ctx.distance_xz(mp.position, s.position) > 20.0:
			continue
		var rs := BuildingSystem.check_part(ctx, s, i, mp.id)
		if rs.ok or rs.code == "no_support" and _suits(ctx, mp, role):
			have += 1
	return have >= need


static func _suits(ctx: LifeContext, mp: MaterialPiece, role: String) -> bool:
	match role:
		"rolle":
			return ctx.mechanics.is_sheave(mp)
		"hubseil":
			return str(mp.lithic.get("kind", "")) == "cord" and FiberSystem.length_of(mp) >= 3.0 and float(mp.lithic.get("break_n", 0.0)) >= 150.0
		"plattform":
			return mp.material_id in ["wood", "plant_fiber", "hide"] and mp.shape in ["block", "mat", "net"] and MechanicsSystem.deck_m2(mp) >= 0.12
	return false


static func _make(cr: Creature, ctx: LifeContext, near: Array, role: String, rope_m: float) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	match role:
		"rolle":
			var log: MaterialPiece = null
			for p in near:
				var mp := p as MaterialPiece
				if ms._flat(mp) and not ms.is_sheave(mp):
					var t := _tool(cr, ctx, near, false)
					return {"do": "bore", "disc": mp.id, "tool": t, "d_m": 0.02} if t != 0 else {}
				if mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.y >= 0.06 and mp.dims_m.y <= 0.2 and mp.dims_m.x >= 0.25 and not bool(mp.lithic.get("canoe", false)) and (log == null or mp.dims_m.y < log.dims_m.y):
					log = mp
			var ax := _tool(cr, ctx, near, true)
			return {"do": "slice", "log": log.id, "tool": ax} if log != null and ax != 0 else {}
		"hubseil":
			var d := float(dcfg(ctx).get("rope_d_m", 0.006))
			var need := PI * 0.25 * d * d * float(ctx.tc("fiber").get("packing", 0.5)) * ctx.sim.materials.get_material("plant_fiber").density * rope_m * 1.08
			return _bundles(cr, ctx, near, need, {"do": "twist", "d_m": d})
		"plattform":
			var wk: Dictionary = ctx.tc("fiber").get("weave", {}).get("mat", {})
			return _bundles(cr, ctx, near, maxf(float(wk.get("min_kg", 0.05)), 0.14 * float(wk.get("kg_per_m2", 0.8))), {"do": "mat"})
	return {}


## Genug Faserbündel beisammen? Dann weiter mit `then`; sonst eines heranholen oder von einer Pflanze nehmen.
static func _bundles(cr: Creature, ctx: LifeContext, near: Array, need_kg: float, then: Dictionary) -> Dictionary:
	var bs: Array = near.filter(func(q): return q.material_id == "plant_fiber" and q.shape == "bundle" and q.storage_id == 0 and not q.lithic.has("soak_t") and str(q.lithic.get("kind", "fiber")) == "fiber")
	var kg := 0.0
	var use: Array = []
	for b in bs:
		if kg < need_kg:
			kg += b.mass_kg
			use.append(b.id)
	if kg >= need_kg:
		var out := then.duplicate()
		out["parts"] = use
		return out
	if ctx.ecology == null:
		return {}
	var pl := FiberSystem.nearest_plant(ctx, cr.position, 12.0, float(ctx.tc("fiber").get("min_kg", 0.005)), cr.unreachable)
	if pl == null:
		return {}
	bs.sort_custom(func(a, b): return a.mass_kg > b.mass_kg or a.mass_kg == b.mass_kg and a.id < b.id)
	return {"do": "gather", "plant": pl.id, "kg": clampf(need_kg - kg, 0.01, 0.08), "into": (bs[0] as MaterialPiece).id if not bs.is_empty() else 0}


# ── Winde ─────────────────────────────────────────

static func winch_step(cr: Creature, ctx: LifeContext) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	for sid in ms.lifts:
		var s: Structure = ctx.structures.get(sid, null)
		if s == null or ctx.distance_xz(cr.position, s.position) > 12.0 or str(BuildingSystem.bp(ctx, s.blueprint).get("lift", "")) != "winde":
			continue
		var sp := ms.lift_spec(int(sid))
		if not sp.get("ok", false) or absf(cr.position.y - float(sp["top"])) > 1.0:
			continue
		var l: Dictionary = ms.lifts[sid]
		var loaded := not (l["load"] as Array).is_empty()
		var up := float(l["y"]) > float(sp["top"]) - 0.05
		if loaded and float(ms.ride_forces(sp, cr, ms._lift_load_kg(l))["hand"]) <= HeavyWork.push_n(ctx, cr):
			return {"id": int(sid), "up": true, "unload": up}
		if not loaded and up:
			for cid in ctx.nearby_creatures(s.position, 1.5):          # unten wartet jemand mit etwas in der Hand
				var o: Creature = ctx.creatures[cid]
				if o.alive and o.id != cr.id and o.position.y < float(sp["top"]) - 1.0 and o.held_object_id != 0:
					return {"id": int(sid), "up": false, "unload": false}
	return {}


# ── Ausführen ─────────────────────────────────────

static func _req(cr: Creature, ctx: LifeContext, type: String, target: int, params: Dictionary, state: String, why: String) -> Dictionary:
	return BoatBehavior._req(cr, ctx, type, target, params, state, why)


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	match str(o["id"]):
		"make_cart":
			return _cart(cr, o["step"], ctx)
		"haul_cart":
			if o.has("plan"):
				var p: Dictionary = o["plan"]
				cr.tech["haul"] = {"cart": p["cart"], "from": p["from"], "to": p["to"], "why": p["why"], "storage": p["storage"], "stage": "hin", "t": snappedf(ctx.now(), 0.1), "fails": 0}
			return haul(cr, ctx)
		"propose_lift":
			var pos: Vector3 = o["pos"]
			if ctx.distance_xz(cr.position, pos) > 4.0:
				return WritingBehavior._go(cr, ctx, _beside(cr, ctx, pos, float(o["heading"])), "geht zu der Kante, an der es nicht weiterkam")
			var r := _pr(cr, ctx, pos, float(o["heading"]))
			cr.tech["lift_day"] = _day(ctx)
			return r
		"lift_part":
			return make_part(cr, o["step"], ctx)
		"crank_winch":
			var s: Structure = ctx.structures[int(o["winch"])]
			var at := StructureSystem.slot_world(s, 1)
			if ctx.distance_xz(cr.position, s.position) > 1.7:
				return WritingBehavior._go(cr, ctx, ctx.nav.col_center(ctx.nav.world_to_col(StructureSystem.slot_world(s, 0))), "geht zur Winde")
			if bool(o["unload"]):
				return _req(cr, ctx, "unload_lift", s.id, {}, "lädt_ab", "nimmt die Last von der Plattform")
			return _req(cr, ctx, "crank_lift", s.id, {"up": bool(o["up"])}, "kurbelt", "dreht die Kurbel (%.1f m)" % ctx.distance_xz(cr.position, at))
	return {"ok": false, "state": "", "reason": "unbekannt"}


static func _pr(cr: Creature, ctx: LifeContext, pos: Vector3, heading: float) -> Dictionary:
	var r := ctx.executor.request(cr.id, "propose_project", 0, pos, {"blueprint": "aufzug", "heading": heading})
	var ok: bool = (r["result"] as ActionResult).ok
	return {"ok": ok, "state": "schlägt_vor", "reason": "schlägt einen Seilaufzug vor: anders kommt es hier nicht hinauf oder hinunter" if ok else (r["result"] as ActionResult).message}


## Begehbare Stelle neben der Kante auf der Seite des Wesens.
static func _beside(cr: Creature, ctx: LifeContext, pos: Vector3, heading: float) -> Vector3:
	var rim := ctx.nav.col_center(ctx.nav.world_to_col(pos + Vector3(cos(heading), 0, -sin(heading)) * ctx.nav.cell))
	return rim if absf(rim.y - cr.position.y) <= absf(ctx.nav.ground_y(ctx.nav.world_to_col(pos)) - cr.position.y) else ctx.nav.col_center(ctx.nav.world_to_col(pos))


## Ein Schritt am Karren: Scheibe, Loch oder Zusammenbinden.
static func _cart(cr: Creature, st: Dictionary, ctx: LifeContext) -> Dictionary:
	match str(st["do"]):
		"slice", "bore":
			return _wheelwork(cr, st, ctx, "für ein Rad")
		"build":
			var hub: Vector3 = st["at"]
			var c := ctx.nav.world_to_col(hub)
			hub = ctx.nav.col_center(c) if ctx.nav.is_walkable(c) else hub
			var ids: Array = (st["wheels"] as Array) + [st["axle"]] + (st["poles"] as Array) + (st["cords"] as Array)
			var g := _gather_at(cr, ctx, ids, hub, "für einen Karren")
			if not g.is_empty():
				return g
			cr.tech["cart_day"] = _day(ctx)
			return _req(cr, ctx, "build_cart", int(st["wheels"][0]), {"wheels": st["wheels"], "axles": [st["axle"]], "poles": st["poles"], "cords": st["cords"]}, "bindet", "bindet Räder, Achse und Holme zu einem Karren")
	return {"ok": false, "state": "", "reason": "unbekannt"}


static func _wheelwork(cr: Creature, st: Dictionary, ctx: LifeContext, what: String) -> Dictionary:
	var h := WritingBehavior._hold(cr, ctx, int(st["tool"]), "holt eine Schneide")
	if not h.is_empty():
		return h
	var id := int(st["log"]) if str(st["do"]) == "slice" else int(st["disc"])
	var p = ctx.position_of(id)
	if p == null:
		return {"ok": false, "state": "", "reason": "das Holz ist weg"}
	if ctx.distance_xz(cr.position, p) > 1.2:
		return WritingBehavior._go(cr, ctx, p, "geht zu dem Holz")
	if str(st["do"]) == "slice":
		return _req(cr, ctx, "slice_log", id, {}, "hackt", "hackt eine Scheibe vom Stamm (%s)" % what)
	return _req(cr, ctx, "bore_wheel", id, {"d_m": float(st["d_m"])}, "bohrt", "arbeitet ein Loch in die Scheibe (%s)" % what)


## Teile zu einer Stelle tragen; {} = alle liegen dort (und die Hände sind frei).
static func _gather_at(cr: Creature, ctx: LifeContext, ids: Array, hub: Vector3, what: String, near_m: float = 1.5) -> Dictionary:
	for i in ids:
		var id := int(i)
		var p = ctx.position_of(id)
		if p == null:
			return {"ok": false, "state": "", "reason": "ein Teil ist weg"}
		if cr.held_object_id == id:
			if ctx.distance_xz(cr.position, hub) > 0.9:
				return WritingBehavior._go(cr, ctx, hub, "trägt ein Teil %s zusammen" % what)
			return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ein Teil %s hin" % what)
		if ctx.distance_xz(p, hub) <= near_m:
			continue
		if ctx.distance_xz(cr.position, p) > 0.9:
			return WritingBehavior._go(cr, ctx, p, "holt ein Teil %s" % what)
		return WritingBehavior._lift(cr, ctx, id, "nimmt ein Teil %s" % what)
	if ctx.distance_xz(cr.position, hub) > 1.0:
		return WritingBehavior._go(cr, ctx, hub, "geht zu den Teilen")
	return {}


## Ein fehlendes Teil des Aufzugs machen.
static func _part(cr: Creature, st: Dictionary, ctx: LifeContext) -> Dictionary:
	match str(st["do"]):
		"slice", "bore":
			return _wheelwork(cr, st, ctx, "für eine Seilrolle")
		"bring":
			var bs: Structure = ctx.structures.get(int(st["site"]), null)
			var bp = ctx.position_of(int(st["piece"]))
			if bs == null or bp == null:
				return {"ok": false, "state": "", "reason": "das Teil oder die Baustelle ist weg"}
			if cr.held_object_id != int(st["piece"]):
				return WritingBehavior._go(cr, ctx, bp, "holt ein fertiges Teil für den Aufzug") if ctx.distance_xz(cr.position, bp) > 0.9 else WritingBehavior._lift(cr, ctx, int(st["piece"]), "nimmt ein fertiges Teil für den Aufzug")
			var br := ctx.executor.request(cr.id, "move_to", 0, StructureSystem.slot_world(bs, 1), {"arrive_radius_m": 2.0, "timeout_s": 300.0})
			var bok: bool = (br["result"] as ActionResult).ok
			return {"ok": bok, "state": "trägt", "reason": "trägt ein fertiges Teil zum Aufzug" if bok else (br["result"] as ActionResult).message}
		"gather":
			var pl: Plant = ctx.ecology.plants.get(int(st["plant"]), null)
			if pl == null:
				return {"ok": false, "state": "", "reason": "die Pflanze ist weg"}
			var into := int(st.get("into", 0))          # ein Halm gibt wenig: von Pflanze zu Pflanze mit dem Bündel in der Hand
			if into != 0 and cr.held_object_id != into:
				var ip = ctx.position_of(into)
				if ip != null:
					return WritingBehavior._go(cr, ctx, ip, "geht zu seinen Fasern") if ctx.distance_xz(cr.position, ip) > 0.9 else WritingBehavior._lift(cr, ctx, into, "nimmt das Faserbündel in die Hand")
			if ctx.distance_xz(cr.position, pl.position) > 1.0:
				return WritingBehavior._go(cr, ctx, pl.position, "geht Fasern holen")
			return _req(cr, ctx, "fiber_work", 0, {"op": "gather", "plant": pl.id, "kg": float(st["kg"]), "add": into != 0}, "sammelt_fasern", "sammelt Fasern für den Aufzug")
		"twist", "mat":
			var ids: Array = st["parts"]
			var first := int(ids[0])
			var p = ctx.position_of(first)
			if p == null:
				return {"ok": false, "state": "", "reason": "die Fasern sind weg"}
			# alle Bündel höchstens 0,7 m um die Mitte, das Wesen höchstens 0,45 m daneben: dann liegt jedes in Reichweite (1,2 m)
			var hub: Vector3 = ctx.nav.col_center(ctx.nav.world_to_col(p)) if ctx.nav.is_walkable(ctx.nav.world_to_col(p)) else p
			var far := cr.held_object_id != 0 and cr.held_object_id != first and cr.held_object_id in ids
			for i in range(1, ids.size()):
				var q = ctx.position_of(int(ids[i]))
				far = far or q != null and ctx.distance_xz(q, hub) > 0.7
			if far:
				var g := _gather_at(cr, ctx, ids.slice(1), hub, "für das Seil" if str(st["do"]) == "twist" else "für die Plattform", 0.7)
				if not g.is_empty():
					return g
			if ctx.distance_xz(cr.position, hub) > 0.45:
				var gr := ctx.executor.request(cr.id, "move_to", 0, hub, {"arrive_radius_m": 0.35})
				return {"ok": (gr["result"] as ActionResult).ok, "state": "geht", "reason": "geht zu den Fasern"}
			if str(st["do"]) == "mat":
				return _req(cr, ctx, "fiber_work", 0, {"op": "weave", "kind": "mat", "parts": ids}, "flicht", "flicht eine Matte, auf der man stehen kann")
			if cr.held_object_id != first:
				return WritingBehavior._lift(cr, ctx, first, "nimmt die Fasern in die Hand")
			return _req(cr, ctx, "fiber_work", 0, {"op": "twist", "diameter_m": float(st["d_m"]), "parts": ids.slice(1)}, "dreht", "dreht ein Seil für den Aufzug")
	return {"ok": false, "state": "", "reason": "unbekannt"}


# ── Eine Fuhre ────────────────────────────────────

static func _stop(cr: Creature, ctx: LifeContext, why: String, ok: bool = false) -> Dictionary:
	var h: Dictionary = cr.tech.get("haul", {})
	if ctx.mechanics.carts.has(int(h.get("cart", 0))) and cr.pull_id == int(h["cart"]):
		ctx.mechanics.unhitch(cr.pull_id, why)
	cr.tech.erase("haul")
	cr.tech["haul_day"] = _day(ctx)
	return {"ok": ok, "state": "fertig" if ok else "", "reason": why}


## Eine Fuhre einen Schritt weiter: hin – laden – zurück – abladen.
static func haul(cr: Creature, ctx: LifeContext) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var h: Dictionary = cr.tech["haul"]
	var id := int(h["cart"])
	if not ms.carts.has(id):
		return _stop(cr, ctx, "der Karren ist weg")
	if ctx.now() - float(h["t"]) > float(dcfg(ctx).get("haul_max_s", 1500.0)) or int(h["fails"]) > 6:
		return _stop(cr, ctx, "gibt die Fuhre auf")
	var c: Dictionary = ms.carts[id]
	var cp := ms.pos3(c)
	var from := Vector3(float(h["from"][0]), 0, float(h["from"][1]))
	var to := Vector3(float(h["to"][0]), 0, float(h["to"][1]))
	if (c["team"] as Array).size() > 0 and cr.pull_id != id and int(c["team"][0]) != cr.id:
		return _stop(cr, ctx, "ein anderer zieht den Karren")
	var lr: Dictionary = cr.last_result
	if str(lr.get("code", "")) == "no_cart_way" and float(lr.get("t", -1.0)) > float(h.get("seen_t", -1.0)):
		h["seen_t"] = float(lr["t"])
		h["fails"] = int(h["fails"]) + 1
		var rp := ramp_plan(cr, ctx, cp, from if str(h["stage"]) == "hin" else to)
		if rp.is_empty():
			if str(h["stage"]) == "zurück":
				ms.unload(id)
			return _stop(cr, ctx, "eine Stufe versperrt dem Karren den Weg")
		h["ramp"] = rp
	if h.has("ramp"):
		var rs := _ramp(cr, ctx, h, id)
		if not rs.is_empty():
			return rs
	match str(h["stage"]):
		"hin":
			if ctx.distance_xz(cp, from) <= 3.2:
				if cr.pull_id == id:
					return _req(cr, ctx, "unhitch_cart", id, {}, "spannt_aus", "stellt den Karren bei den schweren Dingen ab")
				h["stage"] = "laden"
				return haul(cr, ctx)
			return _drive(cr, ctx, id, cp, from, "zieht den leeren Karren zu den schweren Dingen")
		"laden":
			return _load(cr, ctx, h, id, cp)
		"zurück":
			if ctx.distance_xz(cp, to) <= 3.0:
				if cr.pull_id == id:
					return _req(cr, ctx, "unhitch_cart", id, {}, "spannt_aus", "stellt den Karren ab")
				h["stage"] = "abladen"
				return haul(cr, ctx)
			return _drive(cr, ctx, id, cp, to, "zieht %.0f kg mit dem Karren %s" % [ms.load_kg(c), str(h["why"])])
		"abladen":
			if (c["load"] as Array).is_empty():
				Practice.note(cr, "ziehen")
				return _stop(cr, ctx, "die Fuhre ist abgeladen", true)
			if ctx.distance_xz(cr.position, cp) > 1.4:
				return WritingBehavior._go(cr, ctx, cp, "geht zum Karren")
			return _req(cr, ctx, "unload_cart", id, {"storage": int(h.get("storage", 0))}, "lädt_ab", "lädt den Karren ab")
	return _stop(cr, ctx, "unbekannter Stand")


static func _drive(cr: Creature, ctx: LifeContext, id: int, cp: Vector3, goal: Vector3, why: String) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	if cr.pull_id != id:
		if ctx.distance_xz(cr.position, cp) > 1.3:
			return WritingBehavior._go(cr, ctx, cp, "geht zum Karren")
		if cr.held_object_id != 0:
			return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ab, was es in der Hand hat")
		var hr := _req(cr, ctx, "hitch_cart", id, {}, "spannt_an", "nimmt die Deichsel")
		if not hr["ok"] or ms.force_n(id) > HeavyWork.pull_n(ctx, cr):
			var c: Dictionary = ms.carts[id]
			if not (c["load"] as Array).is_empty():          # zu schwer: das letzte Ding wieder herunter
				ctx.executor.cancel(cr.id, "haul", "zu schwer")
				return _req(cr, ctx, "unload_cart", id, {"object": int((c["load"] as Array)[-1])}, "lädt_ab", "der Karren ist zu schwer, ein Stück bleibt liegen")
		return hr
	var r := ctx.executor.request(cr.id, "move_to", 0, goal, {"arrive_radius_m": 1.8, "timeout_s": 600.0})
	var ok: bool = (r["result"] as ActionResult).ok
	if not ok:
		var h: Dictionary = cr.tech["haul"]
		h["fails"] = int(h["fails"]) + 1
	return {"ok": ok, "state": "zieht", "reason": why if ok else (r["result"] as ActionResult).message}


static func _load(cr: Creature, ctx: LifeContext, h: Dictionary, id: int, cp: Vector3) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var c: Dictionary = ms.carts[id]
	var hold := cr.held_object_id
	if hold != 0 and ctx.material_pieces.has(hold) and int(h.get("pick", 0)) == hold:
		if ctx.distance_xz(cr.position, cp) > 1.3:
			return WritingBehavior._go(cr, ctx, cp, "trägt ein Stück zum Karren")
		h["pick"] = 0
		var lr := _req(cr, ctx, "load_cart", id, {}, "lädt_auf", "legt es auf den Karren")
		if not lr["ok"]:
			h["stage"] = "zurück"
		return lr
	# so viel, wie es ziehen kann (mit etwas Luft), und so viel, wie die Achse trägt
	var best: MaterialPiece = null
	var bd := 7.0
	var fails: Array = h.get("skip", [])
	for oid in cr.tech["objects"]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(oid), null)
		if mp == null or mp.id in fails or not wanted(ctx, cr, mp):
			continue
		var d := ctx.distance_xz(mp.position, cp)
		if d < bd and ms.force_n(id, 0.0, mp.mass_kg) <= HeavyWork.pull_n(ctx, cr) * 0.92 and ms.load_kg(c) + mp.mass_kg <= float(ms.spec(id)["cap_kg"]):
			bd = d
			best = mp
	if best == null:
		if (c["load"] as Array).is_empty():
			return _stop(cr, ctx, "hier liegt nichts Lohnendes mehr")
		h["stage"] = "zurück"
		return haul(cr, ctx)
	fails.append(best.id)
	h["skip"] = fails          # jedes Stück nur einmal versuchen
	if ctx.distance_xz(cr.position, best.position) <= 1.4 and ctx.distance_xz(cr.position, cp) <= 1.4:
		return _req(cr, ctx, "load_cart", id, {"object": best.id}, "lädt_auf", "lädt ein Stück auf den Karren")
	if ctx.distance_xz(cr.position, best.position) > 0.9:
		fails.erase(best.id)          # erst hingehen; gezählt wird der Griff
		h["tries"] = int(h.get("tries", 0)) + 1
		if int(h["tries"]) > 40:
			h["stage"] = "zurück"
		return WritingBehavior._go(cr, ctx, best.position, "geht zu einem schweren Stück")
	h["pick"] = best.id
	if hold != 0:
		fails.erase(best.id)
		h["pick"] = 0
		return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ab, was es in der Hand hat")
	return _req(cr, ctx, "equip_tool", best.id, {"carry": true}, "nimmt", "nimmt ein schweres Stück für den Karren")


# ── Rampe ─────────────────────────────────────────

## Erste Stufe auf dem Fußweg des Karrens, über die zwei bekannte Stäbe als Rampe reichen. {} = es geht nicht.
static func ramp_plan(cr: Creature, ctx: LifeContext, cart_pos: Vector3, goal: Vector3) -> Dictionary:
	var ms: MechanicsSystem = ctx.mechanics
	var nav := ctx.nav
	var from := nav.world_to_col(cart_pos)
	var way := nav.find_path(from, nav.world_to_col(goal), 1.8)
	if not way["ok"]:
		return {}
	var prev := from
	for col in way["path"]:
		var c: Vector2i = col
		var dh := nav.ground[c.x + nav.w * c.y] - nav.ground[prev.x + nav.w * prev.y]
		if dh != 0 and str(nav.link_of(prev, c).get("kind", "")) != "rampe":
			if absi(dh) != 1 or absi(c.x - prev.x) + absi(c.y - prev.y) != 1:
				return {}
			var low := prev if dh > 0 else c
			var high := c if dh > 0 else prev
			var min_l := nav.cell / sin(deg_to_rad(float(ms.cfg.get("ramp", {}).get("max_slope_deg", 30.0))))
			var rods: Array = []
			for oid in cr.tech["objects"]:
				var mp: MaterialPiece = ctx.material_pieces.get(int(oid), null)
				if mp != null and mp.is_free() and mp.structure_id == 0 and mp.storage_id == 0 and mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.x >= min_l and mp.dims_m.y >= 0.03 and mp.dims_m.y <= 0.1 \
						and ms.ramp_of_piece(mp.id) == 0 and mp.mass_kg <= ToolUseSystem.carry_limit_two_kg(cr, ctx) and ctx.distance_xz(mp.position, nav.col_center(low)) <= 12.0:
					rods.append(mp)
			rods.sort_custom(func(a, b): return a.dims_m.x > b.dims_m.x or a.dims_m.x == b.dims_m.x and a.id < b.id)
			return {"rods": [rods[0].id, rods[1].id], "low": [low.x, low.y], "high": [high.x, high.y]} if rods.size() >= 2 else {}
		prev = c
	return {}


static func _ramp(cr: Creature, ctx: LifeContext, h: Dictionary, id: int) -> Dictionary:
	var rp: Dictionary = h["ramp"]
	if cr.pull_id == id:
		return _req(cr, ctx, "unhitch_cart", id, {}, "spannt_aus", "stellt den Karren vor der Stufe ab")
	var low := Vector2i(int(rp["low"][0]), int(rp["low"][1]))
	var hub := ctx.nav.col_center(low)
	var g := _gather_at(cr, ctx, rp["rods"], hub, "für eine Rampe")
	if not g.is_empty():
		if not g["ok"]:
			h.erase("ramp")
			h["fails"] = int(h["fails"]) + 3
		return g
	h.erase("ramp")
	return _req(cr, ctx, "place_ramp", int(rp["rods"][0]), {"pieces": rp["rods"], "low": rp["low"], "high": rp["high"]}, "legt_rampe", "legt zwei Stäbe als Rampe an die Stufe")
