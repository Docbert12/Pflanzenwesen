class_name IronWork
extends RefCounted
## Alpha 1.19 (Plan I19): Arbeitsketten „rennen“ (Eisenerz → Luppe im Rennofen) und „schmieden“ (Luppe oder Eisen → Werkzeug, mit Härten und Anlassen)
## aus eigenem Bedarf. Planung und Schritte für WorkSystem wie SmeltWork (1.15); jeder Schritt ist eine gewöhnliche Handlung mit allen Prüfungen und wird
## aus dem Weltzustand geprüft, damit Unterbrechen, Speichern und Laden nichts verdoppelt.
##   rennen:    crush → i_load (Erz in den Schacht) → i_coal (Holzkohle) → light → i_bloom (Luft, bis die Schlacke läuft und eine Luppe da ist)
##   schmieden: i_tongs (Zange nehmen oder binden) → i_heat (ins Feuer, Luft, bis es glüht) → i_anvil (mit der Zange auf den Amboss) → i_strike (hämmern;
##              kühlt es ab, geht es zurück ins Feuer) → i_quench (glühend ins Wasser) → i_temper (über der Glut anlassen)
## Das Wesen misst nichts: Ob das Eisen hart wird, sieht es erst nach dem Abschrecken. Werte: metallurgy.json → iron_work.

const GOALS := ["rennen", "schmieden"]
const OPS := ["i_load", "i_coal", "i_bloom", "i_tongs", "i_heat", "i_anvil", "i_strike", "i_quench", "i_temper"]
const LABELS := {"i_load": "Erz in den Rennofen legen", "i_coal": "Holzkohle nachlegen", "i_bloom": "Luft in den Rennofen blasen", "i_tongs": "eine Zange bereitlegen",
	"i_heat": "Eisen zum Glühen bringen", "i_anvil": "glühendes Eisen auf den Amboss legen", "i_strike": "schmieden", "i_quench": "glühenden Stahl abschrecken", "i_temper": "harten Stahl über der Glut anlassen"}


static func c() -> Dictionary:
	return AlloySystem.section("iron_work")


# ── Was liegt bereit? ────────────────────────────

## Sieht das Wesen diese Stelle gerade? Gleiche Regel wie ExperimentSystem.perceive_objects (Umkreis, freie Sicht).
static func sees(cr: Creature, ctx: LifeContext, pos: Vector3) -> bool:
	var d := ctx.distance_xz(cr.position, pos)
	var pc: Dictionary = ctx.c("perception")
	if d > minf(float(pc.get("radius_m", 10.0)) * float(cr.caps.get("perception", 1.0)), float(ctx.tc("experiments").get("candidate_radius_m", 8.0)) * 1.5):
		return false
	var eye := cr.position + Vector3(0, float(pc.get("eye_height_m", 0.75)), 0)
	return d <= 1.5 or Perception._line_of_sight(ctx, eye, pos + Vector3(0, 0.05, 0), eye.distance_to(pos))


## Freie Stücke im Umkreis, die das Wesen kennt oder gerade sieht, nach Entfernung (gehaltenes zuerst). Das Gedächtnis fasst nur 24 Gegenstände
## (known_objects_max) – zu wenig für eine Werkstatt mit Holz, Kohle und Erz; was vor ihm liegt, muss es sich nicht merken.
static func around(cr: Creature, ctx: LifeContext, r: float) -> Array:
	var list := MetalBehavior.near_pieces(cr, ctx, r)
	var have := {}
	for p in list:
		have[(p as MaterialPiece).id] = true
	var more: Array = []
	for p2 in list:
		var q := p2 as MaterialPiece
		more.append([-1.0 if q.id == cr.held_object_id else snappedf(ctx.distance_xz(cr.position, q.position), 0.001), q.id])
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if have.has(mp.id) or not mp.is_free() or mp.structure_id != 0 or mp.reserved_by != 0 or mp.shape == "heap" or ctx.distance_xz(cr.position, mp.position) > r or WritingSystem.kept(ctx, cr, mp.id) or not sees(cr, ctx, mp.position):
			continue
		more.append([snappedf(ctx.distance_xz(cr.position, mp.position), 0.001), mp.id])
	more.sort()
	return more.map(func(e): return ctx.material_pieces[int(e[1])])


## Nächste Brennstelle, die heiß genug wird, mit Luftwerkzeug daneben (oder in der Nähe des Wesens). kinds: erlaubte Arten.
static func _kiln(ctx: LifeContext, cr: Creature, near: Array, r: float, kinds: Array) -> int:
	var best := 0
	var bd := r
	for k in ctx.kilns.kilns:
		var kid := int(k)
		if not str(ctx.kilns.kilns[k]["kind"]) in kinds:
			continue
		var d := ctx.distance_xz(ctx.kilns.center(kid), cr.position)
		if d > bd:
			continue
		var air := false
		for id in ctx.assemblies:
			if ctx.kilns.air_tool(int(id)) != "" and ctx.distance_xz((ctx.assemblies[id] as Assembly).position, ctx.kilns.center(kid)) <= 1.3:
				air = true
		for p in near:
			if ctx.kilns.air_tool((p as MaterialPiece).id) != "":
				air = true
		if air:
			bd = d
			best = kid
	return best


## Bekannte Zange in der Nähe (Verbund-ID, gehaltene zuerst) oder 0.
static func tongs_near(cr: Creature, ctx: LifeContext, r: float) -> int:
	if IronCraft.is_tongs(ctx, cr.held_object_id):
		return cr.held_object_id
	var best := 0
	var bd := r
	for id in ctx.assemblies:
		var a: Assembly = ctx.assemblies[id]
		if a.carrier_id != 0 or not IronCraft.is_tongs(ctx, int(id)):
			continue
		var d := ctx.distance_xz(a.position, cr.position)
		if d < bd and _known(cr, ctx, a):
			bd = d
			best = int(id)
	return best


static func _known(cr: Creature, ctx: LifeContext, a: Assembly) -> bool:
	return (cr.tech.get("objects", {}) as Dictionary).has(a.id) or sees(cr, ctx, a.position)


## Zwei Stäbe und eine Schnur für eine Zange: {"a", "b", "cord"} oder {}.
static func tongs_parts(near: Array) -> Dictionary:
	var tc := IronCraft.tc()
	var rods: Array = []
	var cord := 0
	for p in near:
		var mp := p as MaterialPiece
		if mp.shape == "rod" and mp.dims_m.x >= float(tc.get("min_len_m", 0.28)) and mp.dims_m.x <= 0.9 and mp.dims_m.y <= float(tc.get("max_d_m", 0.03)) and (mp.material_id in ["wood", "bone", "antler"] or MetalCraft.is_metal(mp)) \
				and mp.temperature_k() < 320.0:
			rods.append(mp.id)
		elif cord == 0 and str(mp.lithic.get("kind", "")) == "cord" and mp.temperature_k() < 320.0:
			cord = mp.id
	return {"a": rods[0], "b": rods[1], "cord": cord} if rods.size() >= 2 and cord != 0 else {}


static func setup_bloom(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.metallurgy == null or ctx.kilns == null or not ctx.metallurgy.has_ore_or_metal() or not ctx.kilns.has_kind("rennofen"):
		return {}
	var r := float(c().get("radius_m", 12.0))
	var near := around(cr, ctx, r)
	var ores: Array = []
	var coal := 0.0
	for p in near:
		var mp := p as MaterialPiece
		if OreSystem.is_ore(mp) and OreSystem.kind_of(mp) == "iron_ore" and not IronSystem.is_bloom(mp) and mp.mass_kg >= 0.03:
			ores.append([snappedf(OreSystem.frac(mp, "gan"), 0.01), mp.id])
		elif mp.material_id == "charcoal":
			coal += mp.mass_kg
	if ores.is_empty() or coal < float(c().get("coal_min_kg", 0.8)):
		return {}
	var kid := _kiln(ctx, cr, near, r, ["rennofen"])
	if kid == 0:
		return {}
	ores.sort()          # reiches Erz zuerst
	var ids: Array = []
	var kg := 0.0
	for e in ores:
		var mp2: MaterialPiece = ctx.material_pieces[int(e[1])]
		if kg >= float(c().get("ore_kg", 1.2)):
			break
		ids.append(mp2.id)
		kg += mp2.mass_kg
	if kg < float(c().get("ore_min_kg", 0.3)):
		return {}
	return {"ores": ids, "kiln": kid, "hammer": MetalBehavior.hammer_id(cr, ctx, near)}


## Roheisen für die Schmiede: eine Luppe oder ein Stück Eisen oder Stahl ohne Werkzeuggestalt.
static func is_stock(mp: MaterialPiece) -> bool:
	if IronSystem.is_bloom(mp):
		return OreSystem.frac(mp, "met") * mp.mass_kg >= 0.05
	return mp.material_id in ["iron", "steel"] and mp.shape in ["ingot", "lump", "rod"] and str(mp.lithic.get("tool", "")) in ["", "barren", "stange"] and mp.mass_kg >= 0.05


## Welche Gestalt fehlt? Die erste aus der Liste, für die das Eisen reicht und die das Wesen hier noch nicht aus Eisen kennt.
static func wish(ctx: LifeContext, near: Array, stock: MaterialPiece) -> String:
	var kg := stock.mass_kg * (OreSystem.frac(stock, "met") if IronSystem.is_bloom(stock) else 1.0) * 0.85          # Zunder und Schlacke gehen ab
	var rho := ctx.sim.materials.get_material("iron").density
	var have := {}
	for p in near:
		var mp := p as MaterialPiece
		if IronSystem.is_iron(mp):
			have[str(mp.lithic.get("tool", ""))] = true
	for id in ctx.assemblies:          # geschäftete Köpfe
		for pid in (ctx.assemblies[id] as Assembly).part_ids:
			var q: MaterialPiece = ctx.material_pieces.get(int(pid), null)
			if q != null and IronSystem.is_iron(q):
				have[str(q.lithic.get("tool", ""))] = true
	var last := ""
	for k in c().get("wish", ["pickel", "beil", "messer"]):
		var kc := IronCraft.shape_cfg(str(k))
		if kc.is_empty() or kg < float(kc["min_m3"]) * rho:
			continue
		if not have.has(str(k)):
			return str(k)
		last = str(k) if last == "" else last
	return last


static func setup_forge(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.metallurgy == null or ctx.kilns == null or not ctx.metallurgy.has_ore_or_metal() or ctx.kilns.kilns.is_empty():
		return {}
	var r := float(c().get("radius_m", 12.0))
	var near := around(cr, ctx, r)
	var stock: MaterialPiece = null
	var anvil: MaterialPiece = null
	var fuel := 0.0
	for p in near:
		var mp := p as MaterialPiece
		if is_stock(mp):
			if stock == null or mp.mass_kg > stock.mass_kg:
				stock = mp
		elif mp.material_id in ["charcoal", "wood"]:
			fuel += mp.mass_kg
	if stock == null:
		return {}
	for p2 in near:
		var o := p2 as MaterialPiece
		if o != stock and IronSystem.is_anvil(o) and (anvil == null or o.mass_kg > anvil.mass_kg):
			anvil = o
	var ham := hammer_near(cr, ctx, near)
	var kid := _kiln(ctx, cr, near, r, c().get("forge_kilns", ["rennofen", "ofen"]))
	if anvil == null or ham == 0 or ham == anvil.id or kid == 0 or fuel < float(c().get("fuel_min_kg", 0.5)):
		return {}
	var tid := tongs_near(cr, ctx, r)
	var parts := {} if tid != 0 else tongs_parts(near)
	if tid == 0 and parts.is_empty():
		return {}
	var kind := wish(ctx, near, stock)
	if kind == "":
		return {}
	# Wasser zum Härten: Gefäß oder Ufer in der Nähe
	var water := {}
	if ctx.farm != null:
		for v in SaveManager.sorted_keys(ctx.farm.water_in):
			var vp = ctx.position_of(int(v))
			if float(ctx.farm.water_in[v]) >= 0.3 and vp != null and ctx.distance_xz(ctx.kilns.center(kid), vp) <= float(c().get("water_m", 6.0)):
				water = {"vessel": int(v)}
				break
	if water.is_empty():
		var wp = MetalBehavior.water_near(ctx, ctx.kilns.center(kid), float(c().get("water_m", 6.0)))
		if wp != null:
			water = {"at": [snappedf(wp.x, 0.001), snappedf(wp.y, 0.001), snappedf(wp.z, 0.001)]}
	return {"stock": stock.id, "anvil": anvil.id, "hammer": ham, "kiln": kid, "tongs": tid, "parts": parts, "kind": kind, "water": water}


# ── Anlass ───────────────────────────────────────

## Anlässe aus dem, was das Wesen kennt (0 bis 2).
static func needs(cr: Creature, ctx: LifeContext, ws: WorkSystem) -> Array:
	var out: Array = []
	if c().is_empty() or not bool(c().get("enabled", true)) or ctx.metallurgy == null or not ctx.metallurgy.has_ore_or_metal():
		return out
	var last: Dictionary = ws.last_iron_t.get(cr.id, {})
	var cool := float(c().get("cooldown_s", 600.0))
	var cur := cr.personality.v("neugier")
	if ctx.now() - float(last.get("rennen", -1.0e9)) >= cool:
		var su := setup_bloom(cr, ctx)
		if not su.is_empty():
			var kn := WorkSystem.knows_procedure(cr, "rennen:", "gehört")
			out.append({"goal": "rennen", "need": float(c().get("need_known" if kn else "need", 0.8)) * (1.0 if kn else 0.4 + cur), "opts": {"iron": su},
				"why": "Eisenerz, Holzkohle und ein Rennofen mit Blasebalg sind da%s" % ("; weiß, dass daraus eine Luppe wird" if kn else " – will sehen, was aus dem Stein in der Glut wird")})
	if ctx.now() - float(last.get("schmieden", -1.0e9)) >= cool * 0.25:
		var sf := setup_forge(cr, ctx)
		if not sf.is_empty():
			var kn2 := WorkSystem.knows_procedure(cr, "schmieden:", "gehört") or WorkSystem.knows_procedure(cr, "ausschmieden:", "gehört")
			var kc := IronCraft.shape_cfg(str(sf["kind"]))
			out.append({"goal": "schmieden", "need": float(c().get("need_known" if kn2 else "need", 0.8)) * (1.05 if kn2 else 0.45 + cur), "opts": {"iron": sf},
				"why": "Eisen, Amboss, Hammer, Zange und Feuer sind da; ihm fehlt: %s" % str(kc.get("name", sf["kind"]))})
	return out


static func note_start(ws: WorkSystem, cr: Creature, goal: String, t: float) -> void:
	var d: Dictionary = ws.last_iron_t.get(cr.id, {})
	d[goal] = t
	ws.last_iron_t[cr.id] = d


# ── Plan ─────────────────────────────────────────

static func plan(goal: String, cr: Creature, ctx: LifeContext, su: Dictionary) -> Dictionary:
	if su.is_empty():
		su = setup_bloom(cr, ctx) if goal == "rennen" else setup_forge(cr, ctx)
	if su.is_empty():
		return {"ok": false, "message": "Eisenerz, Holzkohle oder Rennofen mit Blasebalg nicht bekannt" if goal == "rennen" else "Eisen, Amboss, Hammer, Zange oder Feuer nicht bekannt"}
	var steps: Array = []
	var kid := int(su["kiln"])
	if goal == "rennen":
		var fine := float(c().get("crush_to_mm", 15.0))
		for id in su["ores"]:
			var ore: MaterialPiece = ctx.material_pieces.get(int(id), null)
			if ore != null and float(ore.lithic.get("grain_mm", 50.0)) > fine and int(su.get("hammer", 0)) != 0:
				steps.append({"op": "crush", "target": ore.id, "tool": int(su["hammer"]), "to": fine})
		for id2 in su["ores"]:
			steps.append({"op": "i_load", "obj": int(id2), "kiln": kid})
		steps.append({"op": "i_coal", "kiln": kid, "kg": float(c().get("coal_kg", 1.0))})
		steps.append({"op": "light", "kiln": kid})
		# wer das Härten kennt, bläst weiter: dann nimmt das Eisen Kohlenstoff auf
		var extra := float(c().get("steel_extra_s", 150.0)) if WorkSystem.knows_procedure(cr, "haerten:", "zugesehen") else 0.0
		steps.append({"op": "i_bloom", "kiln": kid, "ores": (su["ores"] as Array).duplicate(), "extra": extra})
		steps.append({"op": "check"})
		return {"ok": true, "steps": steps, "dest": 0, "target": int(su["ores"][0]), "message": "legt %d Stück Eisenerz und Holzkohle in den Rennofen #%d und bläst" % [(su["ores"] as Array).size(), kid]}
	var stock: MaterialPiece = ctx.material_pieces.get(int(su["stock"]), null)
	if stock == null:
		return {"ok": false, "message": "das Eisen ist weg"}
	var kind := str(su["kind"])
	var base := {"obj": stock.id, "kiln": kid, "on": int(su["anvil"]), "tool": int(su["hammer"])}
	var pt: Dictionary = su.get("parts", {})
	steps.append({"op": "i_tongs", "tongs": int(su.get("tongs", 0)), "parts": pt.duplicate()})
	if IronSystem.is_bloom(stock):
		steps.append(_s("i_strike", base, {"forge": ""}))
	steps.append(_s("i_strike", base, {"forge": kind}))
	var wt: Dictionary = su.get("water", {})
	if not wt.is_empty() and kind != "hammer" and (WorkSystem.knows_procedure(cr, "haerten:", "gehört") or cr.personality.v("neugier") > float(c().get("quench_curious", 0.45))):
		steps.append(_s("i_quench", base, {"vessel": int(wt.get("vessel", 0)), "at": wt.get("at", [])}))
		if WorkSystem.knows_procedure(cr, "anlassen:", "gehört") or cr.personality.v("neugier") > float(c().get("temper_curious", 0.5)):          # sonst bleibt der Stahl glashart und bricht aus
			steps.append(_s("i_temper", base, {}))
	steps.append({"op": "check"})
	return {"ok": true, "steps": steps, "dest": stock.id, "target": stock.id, "message": "schmiedet %s aus %s #%d auf dem Amboss #%d" % [str(IronCraft.shape_cfg(kind).get("name", kind)), stock.label, stock.id, int(su["anvil"])]}


static func _s(op: String, base: Dictionary, more: Dictionary) -> Dictionary:
	var d := base.duplicate()
	d["op"] = op
	d.merge(more, true)
	return d


# ── Schritte ─────────────────────────────────────

static func _in_kiln(ctx: LifeContext, mp: MaterialPiece, kid: int) -> bool:
	return mp.carrier_id == 0 and mp.assembly_id == 0 and ctx.distance_xz(mp.position, ctx.kilns.center(kid)) <= ctx.kilns.radius(kid)


## Holzkohle in der Brennstelle [kg].
static func coal_kg(ctx: LifeContext, kid: int) -> float:
	var s := 0.0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.material_id == "charcoal" and mp.container_id == 0 and _in_kiln(ctx, mp, kid):
			s += mp.mass_kg
	return s


static func _coal(cr: Creature, ctx: LifeContext, kid: int) -> int:
	for p in around(cr, ctx, float(c().get("radius_m", 12.0)) + 4.0):
		var mp := p as MaterialPiece
		if mp.material_id == "charcoal" and mp.mass_kg >= 0.02 and mp.assembly_id == 0 and mp.container_id == 0 and not _in_kiln(ctx, mp, kid) and not ctx.fire.is_burning(mp.id):
			return mp.id
	return 0


static func burning(ctx: LifeContext, kid: int) -> bool:
	return float(ctx.fire.power_near(ctx.kilns.center(kid), ctx.kilns.radius(kid))["power_w"]) > 200.0


static func _insert(w: WorkChain, list: Array) -> void:
	for i in range(list.size() - 1, -1, -1):
		var d: Dictionary = list[i]
		d["status"] = "offen"
		w.steps.insert(w.step_i, d)


## Zange in die Hand. {} = ist in der Hand.
static func _tongs(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, ctx: LifeContext) -> Dictionary:
	if IronCraft.is_tongs(ctx, cr.held_object_id):
		return {}
	var tid := tongs_near(cr, ctx, float(c().get("radius_m", 12.0)))
	if tid == 0:
		var parts := tongs_parts(around(cr, ctx, float(c().get("radius_m", 12.0))))
		if parts.is_empty() or int(s.get("tongs_made", 0)) >= 2:
			return ws._fail(cr, w, s, "keine Zange und nichts, um eine zu binden", ctx)
		s["tongs_made"] = int(s.get("tongs_made", 0)) + 1
		_insert(w, [{"op": "i_tongs", "tongs": 0, "parts": parts}])
		return {"next": true}
	return SmeltWork._take(ws, cr, w, s, tid, ctx)


## An den heißen Ofen treten, sodass der Arm hineinreicht, ohne in den Flammen zu stehen (an der Grube flame_radius_m um jedes brennende Stück; ein Ofen hat
## Wände). Ziel ist eine Spaltenmitte, denn innerhalb seiner Spalte (0,5 m) bewegt sich kein Wesen. {} = steht richtig.
static func _reach_kiln(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, kid: int, ctx: LifeContext) -> Dictionary:
	var cen: Vector3 = ctx.kilns.center(kid)
	var lo: float = ctx.kilns.radius(kid) + 0.1 if str(ctx.kilns.kilns[kid]["kind"]) != "grube" else 0.33 + float(ctx.fire.cfg.get("flame_radius_m", 0.35))
	var hi := TechActionUtil.reach_m(ctx) - 0.05
	var d := ctx.distance_xz(cr.position, cen)
	if d >= lo and d <= hi:
		return {}
	var nav := ctx.nav
	var own := nav.world_to_col(cr.position)
	var c0 := nav.world_to_col(cen)
	var best = null
	var bd := INF
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var c := c0 + Vector2i(dx, dz)
			if c == own or not nav.in_bounds(c) or not nav.is_walkable(c) or nav.water_depth(c) > 0.0:
				continue
			var p := nav.col_center(c)
			var dc := ctx.distance_xz(p, cen)
			var cost := ctx.distance_xz(p, cr.position) + 0.2 * float(int(s.get("at_%d_%d" % [c.x, c.y], 0)))
			if dc >= lo and dc <= hi and cost < bd:
				bd = cost
				best = c
	s["near"] = int(s.get("near", 0)) + 1
	if best == null or int(s["near"]) > 5:
		return {} if d <= hi and int(s["near"]) <= 8 else ws._fail(cr, w, s, "Arbeitsplatz am Ofen nicht erreichbar", ctx)
	var k := "at_%d_%d" % [(best as Vector2i).x, (best as Vector2i).y]
	s[k] = int(s.get(k, 0)) + 1
	return ws._req(cr, w, "move_to", 0, nav.col_center(best), {"arrive_radius_m": 0.15}, "tritt an den Ofen", ctx)


## Zange oder Hammer beim Amboss ablegen, bevor es an den Blasebalg geht (nicht neben der Glut). {} = Hand ist frei oder hält ein Luftwerkzeug.
static func _park(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, ctx: LifeContext) -> Dictionary:
	if cr.held_object_id == 0 or ctx.kilns.air_tool(cr.held_object_id) != "":
		return {}
	var an = ctx.position_of(int(s.get("on", 0))) if int(s.get("on", 0)) != 0 else null
	if an != null and ctx.distance_xz(cr.position, an) > TechActionUtil.reach_m(ctx) and int(s.get("park", 0)) < 3:
		s["park"] = int(s.get("park", 0)) + 1
		return ws._move_near(cr, w, s, an, 0.35, ctx)
	s["moves"] = 0
	return ws._req(cr, w, "drop", 0, null, {"object": true}, "legt #%d beim Amboss ab" % cr.held_object_id, ctx)


## Bringt das Stück obj glühend heiß in die Zange. {} = ist in der Zange.
static func _grip(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, mp: MaterialPiece, kid: int, ctx: LifeContext) -> Dictionary:
	if IronCraft.load_of(ctx, cr.held_object_id) == mp.id and mp.id != 0:
		return {}
	var t := _tongs(ws, cr, w, s, ctx)
	if not t.is_empty():
		return t
	if IronCraft.load_of(ctx, cr.held_object_id) != 0:
		return ws._req(cr, w, "release_tongs", 0, null, {}, "öffnet die Zange", ctx)
	if _in_kiln(ctx, mp, kid):
		var g := _reach_kiln(ws, cr, w, s, kid, ctx)
		if not g.is_empty():
			return g
	return ws._request_with_prep(cr, w, s, "grip_tongs", mp.id, {}, ctx)


static func step(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, ctx: LifeContext) -> Dictionary:
	var op := str(s["op"])
	var kid := int(s.get("kiln", 0))
	if kid != 0 and not ctx.kilns.kilns.has(kid):
		return ws._fail(cr, w, s, "die Brennstelle ist weg", ctx)
	var mp: MaterialPiece = ctx.material_pieces.get(int(s.get("obj", 0)), null)
	if s.has("obj") and mp == null:
		return ws._fail(cr, w, s, "das Stück ist weg", ctx)
	if mp != null:
		w.current_obj = mp.id
	match op:
		"i_load":
			if _in_kiln(ctx, mp, kid):
				ws._done(w, s, "%s liegt im Ofen" % mp.label, ctx)
				return {"next": true}
			var t := SmeltWork._take(ws, cr, w, s, mp.id, ctx)
			if not t.is_empty():
				return t
			if not bool(s.get("carry", false)):
				s["carry"] = true
				s["moves"] = 0
			var g := SmeltWork._to_kiln(ws, cr, w, s, kid, 1.1, ctx)
			return g if not g.is_empty() else ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "legt %s in den Ofen" % mp.label, ctx)
		"i_coal":
			if coal_kg(ctx, kid) >= float(s["kg"]) or int(s.get("n", 0)) >= 8:
				ws._done(w, s, "%.1f kg Holzkohle im Ofen" % coal_kg(ctx, kid), ctx)
				return {"next": true}
			var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if held == null or held.material_id != "charcoal":
				var cid := _coal(cr, ctx, kid)
				if cid == 0:
					if coal_kg(ctx, kid) > 0.1 or burning(ctx, kid):
						ws._done(w, s, "keine Holzkohle mehr in der Nähe", ctx)
						return {"next": true}
					return ws._fail(cr, w, s, "keine Holzkohle für den Ofen", ctx)
				return SmeltWork._take(ws, cr, w, s, cid, ctx)
			if not bool(s.get("carry", false)):
				s["carry"] = true
				s["moves"] = 0
			var g2 := SmeltWork._to_kiln(ws, cr, w, s, kid, 1.1, ctx)
			if not g2.is_empty():
				return g2
			s["n"] = int(s.get("n", 0)) + 1
			s["carry"] = false
			s["moves"] = 0
			return ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "legt Holzkohle in den Ofen", ctx)
		"i_bloom":
			var left := false
			for id in s["ores"]:
				var o: MaterialPiece = ctx.material_pieces.get(int(id), null)
				if o != null and OreSystem.is_ore(o) and not IronSystem.is_bloom(o) and _in_kiln(ctx, o, kid):
					left = true
			var b := bloom_in(ctx, kid)
			if not left:
				if b == null:
					return ws._fail(cr, w, s, "das Erz gab nur Schlacke", ctx)
				if float(s.get("extra", 0.0)) <= 0.0 or not IronSystem.is_bloom(b):
					ws._done(w, s, "im Ofen liegt %s, %.0f g" % [b.label, b.mass_kg * 1000.0], ctx)
					return {"next": true}
				s["extra"] = float(s["extra"]) - 60.0
			if float(s.get("blown_s", 0.0)) >= float(c().get("blow_max_s", 1800.0)):
				return ws._fail(cr, w, s, "es wird keine Luppe daraus (%.0f °C nach %.0f s Luft)" % [ctx.kilns.chamber_k(kid) - 273.15, float(s["blown_s"])], ctx)
			return _blow(ws, cr, w, s, kid, 60.0, ctx)
		"i_tongs":
			if IronCraft.is_tongs(ctx, cr.held_object_id) or tongs_near(cr, ctx, float(c().get("radius_m", 12.0))) != 0:
				ws._done(w, s, "eine Zange ist da", ctx)
				return {"next": true}
			var pt: Dictionary = s.get("parts", {})
			if pt.is_empty() or not ctx.material_pieces.has(int(pt["a"])) or not ctx.material_pieces.has(int(pt["b"])) or not ctx.material_pieces.has(int(pt["cord"])):
				return ws._fail(cr, w, s, "Stäbe oder Schnur für die Zange fehlen", ctx)
			# alles in Reichweite holen: zweiter Stab und Schnur zum ersten Stab
			var pa: Vector3 = ctx.position_of(int(pt["a"]))
			var rm := TechActionUtil.reach_m(ctx) - 0.05
			for k in ["b", "cord"]:
				var q := int(pt[k])
				if cr.held_object_id == q or ctx.distance_xz(ctx.position_of(q), pa) > rm - 0.35 and int(s.get("fetch_" + k, 0)) < 2:
					var t2 := SmeltWork._take(ws, cr, w, s, q, ctx)
					if not t2.is_empty():
						return t2
					if ctx.distance_xz(cr.position, pa) > 0.75:
						return ws._move_near(cr, w, s, pa, 0.2, ctx)
					s["fetch_" + k] = int(s.get("fetch_" + k, 0)) + 1
					s["moves"] = 0
					return ws._req(cr, w, "drop", 0, null, {"object": true}, "legt es zum ersten Stab", ctx)
			return ws._request_with_prep(cr, w, s, "make_tongs", int(pt["a"]), {"other": int(pt["b"]), "cord": int(pt["cord"])}, ctx)
		"i_heat":
			if _in_kiln(ctx, mp, kid) and mp.temperature_k() >= float(s["t"]):
				ws._done(w, s, "%s glüht (%.0f °C)" % [mp.label, mp.temperature_k() - 273.15], ctx)
				return {"next": true}
			if not _in_kiln(ctx, mp, kid):
				if IronCraft.load_of(ctx, cr.held_object_id) == mp.id:
					var gk := _reach_kiln(ws, cr, w, s, kid, ctx)
					return gk if not gk.is_empty() else ws._req(cr, w, "release_tongs", 0, null, {"kiln": kid}, "legt es mit der Zange ins Feuer", ctx)
				if mp.temperature_k() > ToolUseSystem.safe_k(ctx):
					return _grip(ws, cr, w, s, mp, kid, ctx)
				var t3 := SmeltWork._take(ws, cr, w, s, mp.id, ctx)
				if not t3.is_empty():
					return t3
				var g3 := SmeltWork._to_kiln(ws, cr, w, s, kid, 1.1, ctx)
				return g3 if not g3.is_empty() else ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "legt %s ins Feuer" % mp.label, ctx)
			if not burning(ctx, kid):
				if int(s.get("lit", 0)) >= 3:
					return ws._fail(cr, w, s, "das Schmiedefeuer geht immer wieder aus", ctx)
				s["lit"] = int(s.get("lit", 0)) + 1
				_insert(w, [_fuel(cr, ctx, kid), {"op": "light", "kiln": kid}])
				return {"next": true}
			if float(s.get("blown_s", 0.0)) >= float(c().get("heat_max_s", 600.0)):
				return ws._fail(cr, w, s, "es wird nicht heiß genug (%.0f °C nach %.0f s Luft)" % [mp.temperature_k() - 273.15, float(s["blown_s"])], ctx)
			return _blow(ws, cr, w, s, kid, clampf(mp.mass_kg * 120.0, 6.0, 20.0), ctx)          # kleine Stücke sind schnell heiß
		"i_anvil":
			var an: MaterialPiece = ctx.material_pieces.get(int(s["on"]), null)
			if an == null:
				return ws._fail(cr, w, s, "der Amboss ist weg", ctx)
			if mp.assembly_id == 0 and mp.carrier_id == 0 and ctx.distance_xz(mp.position, an.position) <= 0.2:
				ws._done(w, s, "%s liegt auf dem Amboss" % mp.label, ctx)
				return {"next": true}
			var gg := _grip(ws, cr, w, s, mp, kid, ctx)
			if not gg.is_empty():
				return gg
			if ctx.distance_xz(cr.position, an.position) > TechActionUtil.reach_m(ctx) - 0.05:          # innerhalb derselben Spalte (0,5 m) bewegt sich kein Wesen: Reichweite genügt
				if not bool(s.get("carry", false)):
					s["carry"] = true
					s["moves"] = 0
				return ws._move_near(cr, w, s, an.position, 0.35, ctx)
			return ws._req(cr, w, "release_tongs", 0, null, {"on": an.id}, "legt es auf den Amboss", ctx)
		"i_strike":
			return _strike(ws, cr, w, s, mp, kid, ctx)
		"i_quench":
			if mp.lithic.has("ht") or bool(s.get("dipped", false)):
				ws._done(w, s, "%s ist abgeschreckt%s" % [mp.label, " und hart" if IronSystem.brittle(mp) > 0.2 else ", aber nicht hart"], ctx)
				return {"next": true}
			var hot := mp.temperature_k() >= IronSystem.A1_K + 10.0
			if not hot:
				if int(s.get("heats", 0)) >= 4:
					ws._done(w, s, "wird auf dem Weg zum Wasser zu kalt", ctx)
					return {"next": true}
				s["heats"] = int(s.get("heats", 0)) + 1
				_insert(w, [{"op": "i_heat", "obj": mp.id, "kiln": kid, "on": int(s.get("on", 0)), "t": float(c().get("quench_k", 1150.0))}])
				return {"next": true}
			var g4 := _grip(ws, cr, w, s, mp, kid, ctx)
			if not g4.is_empty():
				return g4
			var vid := int(s.get("vessel", 0))
			var wp = ctx.position_of(vid) if vid != 0 else (Vector3(float(s["at"][0]), float(s["at"][1]), float(s["at"][2])) if (s.get("at", []) as Array).size() == 3 else null)
			if wp == null:
				ws._done(w, s, "kein Wasser mehr da", ctx)
				return {"next": true}
			if ctx.distance_xz(cr.position, wp) > (TechActionUtil.reach_m(ctx) - 0.05 if vid != 0 else 0.75):
				if not bool(s.get("carry", false)):
					s["carry"] = true
					s["moves"] = 0
				return ws._move_near(cr, w, s, wp, 0.35 if vid != 0 else 0.05, ctx)
			s["dipped"] = true
			return ws._req(cr, w, "quench", 0, null, {"vessel": vid}, "taucht es glühend ins Wasser", ctx)
		"i_temper":
			return _temper(ws, cr, w, s, mp, kid, ctx)
	return ws._fail(cr, w, s, "unbekannter Schritt %s" % op, ctx)


## Brennstoff nachlegen: Holzkohle, wenn das Wesen welche kennt, sonst Holz.
static func _fuel(cr: Creature, ctx: LifeContext, kid: int) -> Dictionary:
	if _coal(cr, ctx, kid) != 0:
		return {"op": "i_coal", "kiln": kid, "kg": float(c().get("coal_low_kg", 0.3)) + 0.4}
	return {"op": "fuel", "kiln": kid, "kg": float(MetalBehavior.bcfg().get("fuel_kg", 1.5))}


static func _blow(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, kid: int, secs: float, ctx: LifeContext) -> Dictionary:
	if str(s["op"]) == "i_bloom" and not burning(ctx, kid):
		if int(s.get("lit", 0)) >= 3:
			return ws._fail(cr, w, s, "das Feuer im Rennofen geht immer wieder aus", ctx)
		s["lit"] = int(s.get("lit", 0)) + 1
		_insert(w, [_fuel(cr, ctx, kid), {"op": "light", "kiln": kid}])
		return {"next": true}
	if coal_kg(ctx, kid) < float(c().get("coal_low_kg", 0.3)) and _coal(cr, ctx, kid) != 0:
		_insert(w, [{"op": "i_coal", "kiln": kid, "kg": float(c().get("coal_low_kg", 0.3)) + 0.4}])
		return {"next": true}
	var pk := _park(ws, cr, w, s, ctx)
	return pk if not pk.is_empty() else SmeltWork.blow_once(ws, cr, w, s, kid, secs, ctx)


## Hämmern, bis die Gestalt da ist (forge = "": nur die Schlacke austreiben). Zu kalt: zurück ins Feuer.
static func _strike(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, mp: MaterialPiece, kid: int, ctx: LifeContext) -> Dictionary:
	var kind := str(s["forge"])
	if mp.material_id == "cast_iron":
		return ws._fail(cr, w, s, "das ist Gusseisen – es zerspringt unter dem Hammer", ctx)
	if (kind == "" and not IronSystem.is_bloom(mp)) or (kind != "" and str(mp.lithic.get("tool", "")) == kind):
		ws._done(w, s, "%s, %.0f g" % [mp.label, mp.mass_kg * 1000.0], ctx)
		return {"next": true}
	var bloom := IronSystem.is_bloom(mp)
	var tmin := float(IronCraft.fc().get("bloom_min_k" if bloom else "forge_min_k", 1000.0))
	var an: MaterialPiece = ctx.material_pieces.get(int(s["on"]), null)
	if an == null:
		return ws._fail(cr, w, s, "der Amboss ist weg", ctx)
	var lies := mp.assembly_id == 0 and mp.carrier_id == 0 and ctx.distance_xz(mp.position, an.position) <= 0.25
	if mp.temperature_k() < tmin + 15.0 or not lies:
		if int(s.get("heats", 0)) >= int(c().get("heats_max", 30)):
			return ws._fail(cr, w, s, "nach %d Hitzen noch nicht fertig" % int(s["heats"]), ctx)
		s["heats"] = int(s.get("heats", 0)) + 1
		s["moves"] = 0
		_insert(w, [{"op": "i_heat", "obj": mp.id, "kiln": kid, "on": an.id, "t": float(c().get("bloom_k" if bloom else "forge_k", 1350.0))}, {"op": "i_anvil", "obj": mp.id, "kiln": kid, "on": an.id}])
		return {"next": true}
	if kind != "" and not mp.lithic.has("forge") and not bool(s.get("cut", false)):          # zu viel Eisen für dieses Werkzeug: erst abschroten, der Rest bleibt für das nächste
		var want := want_kg(ctx, kind)
		if mp.mass_kg > want * 1.6 and mp.mass_kg - want >= 0.06:
			var tc := SmeltWork._take(ws, cr, w, s, _hammer(ws, cr, s, ctx), ctx) if _hammer(ws, cr, s, ctx) != 0 else {}
			if not tc.is_empty():
				return tc
			s["cut"] = true
			return ws._request_with_prep(cr, w, s, "cut_iron", mp.id, {"kg": snappedf(mp.mass_kg - want, 0.001)}, ctx)
	if kind != "":
		var ck := IronCraft.check(mp, kind)
		if not ck["ok"] and str(ck["code"]) == "too_small":          # zu viel Zunder verloren: das nächstkleinere Werkzeug
			var alt := _smaller(mp)
			if alt == "":
				return ws._fail(cr, w, s, str(ck["message"]), ctx)
			s["forge"] = alt
			kind = alt
	var ham := _hammer(ws, cr, s, ctx)
	if ham == 0:
		return ws._fail(cr, w, s, "kein Hammer mehr da", ctx)
	var t := SmeltWork._take(ws, cr, w, s, ham, ctx)
	if not t.is_empty():
		return t
	var params := {"strikes": 30}
	if kind != "":
		params["forge"] = kind
	return ws._request_with_prep(cr, w, s, "deform_material", mp.id, params, ctx)


static func _hammer(_ws: WorkSystem, cr: Creature, s: Dictionary, ctx: LifeContext) -> int:
	var ham := int(s["tool"])
	if ctx.position_of(ham) == null:
		ham = hammer_near(cr, ctx, around(cr, ctx, float(c().get("radius_m", 12.0))))
		s["tool"] = ham
	return ham


## Bester Hammer, den es schwingen kann: ein geschäfteter Kopf ohne Schneide (langer Stiel, mehr Wucht), sonst ein Klopfstein.
static func hammer_near(cr: Creature, ctx: LifeContext, near: Array) -> int:
	var lim := ToolUseSystem.swing_limit_kg(cr, ctx) * 0.95
	var best := 0
	var bd := float(c().get("radius_m", 12.0))
	for id in ctx.assemblies:
		var a: Assembly = ctx.assemblies[id]
		if a.head_part_id == 0 or (a.carrier_id != 0 and a.carrier_id != cr.id) or IronCraft.is_tongs(ctx, int(id)) or ConstructionSystem.mass_of(ctx, int(id)) > lim:
			continue
		var h: MaterialPiece = ctx.material_pieces.get(a.head_part_id, null)
		if h == null or h.mass_kg < 0.2 or h.work_hardness() < 2.5 or not (h.lithic.get("edges", []) as Array).is_empty() or float(h.lithic.get("tip_deg", 0.0)) > 0.0:
			continue
		var d := ctx.distance_xz(ctx.position_of(int(id)), cr.position)
		if d < bd and (a.carrier_id == cr.id or _known(cr, ctx, a)):
			bd = d
			best = int(id)
	return best if best != 0 else MetalBehavior.hammer_id(cr, ctx, near)


## So viel Eisen gehört in dieses Werkzeug (mit etwas Zugabe für Zunder).
static func want_kg(ctx: LifeContext, kind: String) -> float:
	return float(IronCraft.shape_cfg(kind).get("min_m3", 1.0e-5)) * float(c().get("size_factor", 1.4)) * ctx.sim.materials.get_material("iron").density


static func _smaller(mp: MaterialPiece) -> String:
	for k in ["messer", "meissel", "nagel"]:
		var kc := IronCraft.shape_cfg(k)
		if not kc.is_empty() and mp.volume_m3() >= float(kc["min_m3"]):
			return k
	return ""


## Anlassen: das harte Stück mit der Zange über die Glut halten, bis es blau anläuft. Ist der Ofen schon aus, bleibt es spröde.
static func _temper(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, mp: MaterialPiece, kid: int, ctx: LifeContext) -> Dictionary:
	if IronSystem.brittle(mp) <= float(c().get("temper_done", 0.4)) or int(s.get("tries", 0)) >= 3:
		ws._done(w, s, "%s: %.0f HV, %s" % [mp.label, IronSystem.hv(mp), "zäh genug" if IronSystem.brittle(mp) <= float(c().get("temper_done", 0.4)) else "noch spröde"], ctx)
		return {"next": true}
	if MetalAction.heat_at(ctx, ctx.kilns.center(kid)) < float(c().get("temper_k", 580.0)) + 60.0:
		ws._done(w, s, "die Glut ist aus, %s bleibt spröde" % mp.label, ctx)
		return {"next": true}
	var g := _grip(ws, cr, w, s, mp, kid, ctx)
	if not g.is_empty():
		return g
	var gk := _reach_kiln(ws, cr, w, s, kid, ctx)
	if not gk.is_empty():
		return gk
	s["tries"] = int(s.get("tries", 0)) + 1
	return ws._req(cr, w, "temper_iron", 0, null, {"k": float(c().get("temper_k", 580.0))}, "hält es über die Glut, bis es blau anläuft", ctx)


static func bloom_in(ctx: LifeContext, kid: int) -> MaterialPiece:
	var best: MaterialPiece = null
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if (IronSystem.is_bloom(mp) or IronSystem.is_iron(mp)) and _in_kiln(ctx, mp, kid) and (best == null or mp.mass_kg > best.mass_kg):
			best = mp
	return best


## Ergebnis der Kette: {"ok", "kg", "material", "text"}
static func result(w: WorkChain, ctx: LifeContext) -> Dictionary:
	if w.goal == "rennen":
		var kid := 0
		for s in w.steps:
			kid = int(s.get("kiln", kid))
		var b := bloom_in(ctx, kid) if ctx.kilns.kilns.has(kid) else null
		return {"ok": b != null, "kg": snappedf(b.mass_kg, 0.0001) if b != null else 0.0, "material": b.material_id if b != null else "", "text": "%s, %.0f g" % [b.label, b.mass_kg * 1000.0] if b != null else "keine Luppe"}
	var mp: MaterialPiece = ctx.material_pieces.get(w.target_id, null)
	var tool := str(mp.lithic.get("tool", "")) if mp != null else ""
	return {"ok": mp != null and tool != "", "kg": snappedf(mp.mass_kg, 0.0001) if mp != null else 0.0, "material": mp.material_id if mp != null else "",
		"text": ("%s, %.0f g, %.0f HV" % [mp.label, mp.mass_kg * 1000.0, IronSystem.hv(mp)]) if mp != null else "das Stück ist weg"}
