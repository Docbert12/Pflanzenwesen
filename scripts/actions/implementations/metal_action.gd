class_name MetalAction
extends ActionImpl
## Alpha 1.15 (Plan V5–V19): Erz und Metall. Typ = Vorgang:
##   wash_ore         – Erz (target, gehalten oder am Boden) am Wasser waschen; params.passes
##   pick_prills      – Metallkörner aus zerkleinerter Schlacke (target) lesen
##   cover_crucible   – Deckel (params.lid) auf den Tiegel (target); uncover_crucible nimmt ihn ab
##   skim_slag        – Schlacke mit einem gehaltenen Stab aus dem Tiegel (target) ziehen
##   join_mold        – zwei gebrannte Formhälften (target, params.other) zusammensetzen
##   open_mold        – zweiteilige Form (target) öffnen, Gussstück heraus
##   haft_tool        – Stiel (params.rod) im Schaftloch des Metallkopfs (target) verkeilen
##   solder_parts     – Metallteile (target, params.other) mit Lot (params.lot) an Feuer oder Brennstelle verbinden
##   roll_pipe        – Blech (target) um einen Stab (params.rod) zum Rohr biegen
## Alpha 1.19 (Plan I7, I10):
##   make_tongs       – zwei Stäbe (target, params.other) mit Schnur (params.cord) zur Zange binden
##   grip_tongs       – mit der gehaltenen Zange ein Stück (target) fassen
##   release_tongs    – das gefasste Stück an target_pos, auf params.on (Amboss) oder in die Brennstelle params.kiln legen
##   cut_iron         – glühendes Eisen (target) abschroten: params.kg
##   draw_wire        – Metallstab oder Draht (target) durch das nächste Loch des Zieheisens (params.plate) ziehen
##   strand_wire      – Drähte (target und params.others) zum Drahtseil drehen
##   make_mail        – Drähte (target und params.others) zu Ringen biegen und zum Kettenhemd verflechten
##   quench           – gefasstes oder nahes Stück (target, 0 = in der Zange) ins Wasser tauchen (Gewässer oder Gefäß params.vessel)
##   temper_iron      – hartes Stück (target, 0 = in der Zange) über Glut oder Feuer anlassen, bis die Anlassfarbe kommt (params.k), und kurz so halten
## Zerkleinern und Dengeln sind Schläge (strike_target, deform_material) und brauchen keine eigene Handlung.

const PARTNER := {"cover_crucible": "lid", "join_mold": "other", "haft_tool": "rod", "roll_pipe": "rod", "make_tongs": "other"}


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var f := Practice.factor(ctx, ctx.creature(a.actor_id), Practice.kind_of(a.type))
	match a.type:
		"wash_ore":
			return float(OreSystem.dcfg().get("wash_s", 30.0)) * clampi(int(a.params.get("passes", 1)), 1, 5) * f
		"pick_prills":
			return 20.0 * f
		"cover_crucible", "uncover_crucible":
			return 6.0
		"skim_slag":
			return 5.0
		"join_mold":
			return float(MetalCraft.c("casting").get("join_s", 20.0)) * f
		"open_mold":
			return float(MetalCraft.c("casting").get("open_s", 4.0))
		"haft_tool":
			return float(MetalCraft.c("hafting").get("haft_s", 8.0)) * f
		"solder_parts":
			return float(MetalCraft.c("joining").get("solder_s", 20.0)) * f
		"roll_pipe":
			return float(MetalCraft.c("pipe").get("roll_s", 40.0)) * f
		"make_tongs":
			return float(IronCraft.tc().get("make_s", 30.0)) * f
		"grip_tongs", "release_tongs":
			return float(IronCraft.tc().get("grip_s", 2.0))
		"cut_iron":
			return float(IronCraft.tc().get("cut_s", 12.0)) * f
		"quench":
			return float(IronCraft.tc().get("quench_s", 4.0))
		"temper_iron":
			return float(IronCraft.tc().get("temper_max_s", 60.0))
		"draw_wire":
			var wp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			return (float(WireCraft.wc().get("thread_s", 4.0)) + (wp.dims_m.x if wp != null else 0.3) * 1.1 / float(WireCraft.wc().get("speed_m_s", 0.3))) * f
		"strand_wire":
			var sp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			return (5.0 + (sp.dims_m.x if sp != null else 1.0) * float(WireCraft.wc().get("strand_s_per_m", 20.0))) * f
		"make_mail":
			var kg := 0.0
			for id in [a.target_id] + (a.params.get("others", []) as Array):
				var q: MaterialPiece = ctx.material_pieces.get(int(id), null)
				kg += q.mass_kg if q != null else 0.0
			return maxf(20.0, kg * float(WireCraft.mc().get("s_per_kg", 240.0))) * f
	return 5.0


static func cup_of(ctx: LifeContext, id: int) -> MaterialPiece:
	return PutIntoContainerAction.cup_of(ctx, id)


## Erreichbare Temperatur am Arbeitsplatz: heiße Brennstelle in Reichweite, sonst Flamme eines Feuers.
static func heat_at(ctx: LifeContext, pos: Vector3) -> float:
	var t := 0.0
	if ctx.kilns != null:
		var kid: int = ctx.kilns.kiln_at(pos, 1.6)
		if kid != 0:
			t = ctx.kilns.chamber_k(kid)
	var jc := MetalCraft.c("joining")
	if ctx.fire != null and ctx.fire.active():
		var pn: Dictionary = ctx.fire.power_near(pos, float(jc.get("fire_m", 0.9)))
		if float(pn["power_w"]) >= float(jc.get("fire_w", 300.0)):
			t = maxf(t, float(ctx.fire.cfg.get("flame_k", 1000.0)))
	return t


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.metallurgy == null:
		return ActionResult.fail("no_module", "Metallverarbeitung ist hier nicht verfügbar.")
	var cr := ctx.creature(a.actor_id)
	if a.type in ["release_tongs", "quench", "temper_iron"] and a.target_id == 0:
		a.target_id = IronCraft.load_of(ctx, cr.held_object_id)
		if a.target_id == 0:
			return ActionResult.fail("empty", "Die Zange ist leer.")
	var r := TechActionUtil.check_reach(ctx, cr, a.target_id)
	if not r.ok:
		return r
	if PARTNER.has(a.type):
		var pid := int(a.params.get(str(PARTNER[a.type]), 0))
		if not ctx.material_pieces.has(pid):
			return ActionResult.fail("no_partner", "Das zweite Stück fehlt.")
		r = TechActionUtil.check_reach(ctx, cr, pid)
		if not r.ok:
			return r
	match a.type:
		"draw_wire":
			r = TechActionUtil.check_reach(ctx, cr, int(a.params.get("plate", 0)))
			if not r.ok:
				return r
			var ck := WireCraft.check(ctx, cr, a.target_id, int(a.params["plate"]))
			if not ck["ok"]:
				return ActionResult.fail(str(ck["code"]), str(ck["message"]))
		"strand_wire", "make_mail":
			for oid in a.params.get("others", []):
				r = TechActionUtil.check_reach(ctx, cr, int(oid))
				if not r.ok:
					return r
		"release_tongs":
			if IronCraft.load_of(ctx, cr.held_object_id) == 0:
				return ActionResult.fail("empty", "Die Zange ist leer.")
			if a.target_pos != null and ctx.distance_xz(cr.position, a.target_pos) > TechActionUtil.reach_m(ctx):
				return ActionResult.fail("out_of_reach", "Der Ablageplatz ist zu weit weg.")
			var onp = ctx.position_of(int(a.params["on"])) if int(a.params.get("on", 0)) != 0 else null
			if onp != null and ctx.distance_xz(cr.position, onp) > TechActionUtil.reach_m(ctx):
				return ActionResult.fail("out_of_reach", "Der Amboss ist zu weit weg.")
			var rk := int(a.params.get("kiln", 0))
			if rk != 0 and (ctx.kilns == null or not ctx.kilns.kilns.has(rk) or ctx.distance_xz(cr.position, ctx.kilns.center(rk)) > 1.8):
				return ActionResult.fail("out_of_reach", "Die Brennstelle ist außer Reichweite.")
		"quench":
			if IronCraft.water_at(ctx, cr, int(a.params.get("vessel", 0))) == 0:
				return ActionResult.fail("no_water", "Kein Wasser in Reichweite.")
			var qp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if qp == null or qp.assembly_id != 0 and qp.assembly_id != cr.held_object_id:
				return ActionResult.fail("bound", "Das Stück ist verbaut.")
		"temper_iron":
			if IronCraft.load_of(ctx, cr.held_object_id) != a.target_id:
				return ActionResult.fail("no_tongs", "Das Stück steckt nicht in der Zange.")
			if heat_at(ctx, cr.position) < float(a.params.get("k", 570.0)) + 60.0:
				return ActionResult.fail("no_heat", "Hier ist es nicht heiß genug zum Anlassen.")
		"cut_iron":
			if cr.held_object_id == 0 or IronCraft.is_tongs(ctx, cr.held_object_id):
				return ActionResult.fail("no_hammer", "Zum Abschroten braucht es einen Hammer in der Hand.")
		"wash_ore":
			var ore: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if not OreSystem.is_ore(ore):
				return ActionResult.fail("no_ore", "Kein Erz.")
			if ore.temperature_k() > ToolUseSystem.safe_k(ctx):
				return ActionResult.fail("too_hot", "Das Erz ist noch heiß.")
			if not AbrasionSystem.water_near(ctx, cr.position, 2.0) and (ctx.farm == null or float(ctx.farm.water_in.get(cr.held_object_id, 0.0)) < 0.3):
				return ActionResult.fail("no_water", "Kein Wasser in der Nähe.")
		"skim_slag":
			var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if held == null or held.shape != "rod" or held.dims_m.x < 0.25:
				return ActionResult.fail("no_rod", "Kein Stab in der Hand.")
			if cup_of(ctx, a.target_id) == null:
				return ActionResult.fail("no_crucible", "Kein Tiegel.")
		"cover_crucible", "uncover_crucible":
			if cup_of(ctx, a.target_id) == null:
				return ActionResult.fail("no_crucible", "Kein Tiegel.")
			if cup_of(ctx, a.target_id).temperature_k() > 600.0 and a.type == "uncover_crucible" and cr.held_object_id == 0:
				return ActionResult.fail("too_hot", "Der Tiegel glüht – ohne Stab in der Hand nicht zu öffnen.")
		"solder_parts":
			for k in ["other", "lot"]:
				var id2 := int(a.params.get(k, 0))
				if not ctx.material_pieces.has(id2):
					return ActionResult.fail("no_partner", "Zweites Teil oder Lot fehlt.")
				r = TechActionUtil.check_reach(ctx, cr, id2)
				if not r.ok:
					return r
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	var cr := ctx.creature(a.actor_id)
	var tp = ctx.position_of(ConstructionSystem.top_id(ctx, a.target_id))
	if tp != null:
		WorkMotion.set_anim(a, "place", "work", a.progress, tp, {})
	if a.type == "temper_iron":
		return _temper_step(a, ctx, cr, _dt)
	if a.elapsed_s < d:
		return ActionResult.success()
	var r: Dictionary = {}
	match a.type:
		"wash_ore":
			var ore: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			var lost := 0.0
			for i in clampi(int(a.params.get("passes", 1)), 1, 5):
				r = OreSystem.wash(ctx, ore)
				if not r.get("ok", false):
					break
				lost += float(r["lost_kg"])
			if r.get("ok", false):
				ctx.publish({"type": "ore_washed", "actor": cr.id, "target": ore.id, "position": ore.position,
					"consequences": {"ore": OreSystem.kind_of(ore), "lost_kg": snappedf(lost, 0.0001), "grade": snappedf(float(r["grade"]), 0.001)}, "visibility_m": 6.0})
		"pick_prills":
			r = OreSystem.pick_prills(ctx, cr, ctx.material_pieces.get(a.target_id, null))
			if r.get("ok", false):
				ctx.publish({"type": "prills_picked", "actor": cr.id, "target": int(r["id"]), "position": cr.position, "consequences": {"kg": snappedf(float(r["kg"]), 0.00001)}, "visibility_m": 4.0})
		"cover_crucible":
			r = SmeltSystem.cover(ctx, cr, cup_of(ctx, a.target_id), ctx.material_pieces.get(int(a.params["lid"]), null))
		"uncover_crucible":
			r = SmeltSystem.uncover(ctx, cr, cup_of(ctx, a.target_id))
		"skim_slag":
			r = _skim(ctx, cr, cup_of(ctx, a.target_id))
		"join_mold":
			r = MetalCraft.join_mold(ctx, cr, a.target_id, int(a.params["other"]))
		"open_mold":
			r = MetalCraft.open_mold(ctx, cr, a.target_id)
		"haft_tool":
			r = MetalCraft.haft(ctx, cr, a.target_id, int(a.params["rod"]))
		"solder_parts":
			r = MetalCraft.solder(ctx, cr, a.target_id, int(a.params["other"]), int(a.params["lot"]), heat_at(ctx, cr.position))
		"roll_pipe":
			r = MetalCraft.roll_pipe(ctx, cr, a.target_id, int(a.params["rod"]))
		"make_tongs":
			r = IronCraft.make_tongs(ctx, cr, a.target_id, int(a.params["other"]), int(a.params.get("cord", 0)))
		"grip_tongs":
			r = IronCraft.grip(ctx, cr, a.target_id)
		"release_tongs":
			var at: Vector3 = a.target_pos if a.target_pos != null else cr.position + Vector3(sin(cr.heading), 0.0, cos(cr.heading)) * 0.35
			var kid := int(a.params.get("kiln", 0))
			var on: MaterialPiece = ctx.material_pieces.get(int(a.params.get("on", 0)), null)
			if kid != 0 and ctx.kilns != null and ctx.kilns.kilns.has(kid):
				at = ClaySystem.kiln_slot(ctx, kid)
			elif on != null:
				at = on.position + Vector3(0.0, on.dims_m.y, 0.0)
			r = IronCraft.let_go(ctx, cr.held_object_id, at)
			if r.get("ok", false) and kid != 0 and ctx.kilns != null:
				ctx.kilns.loaded_by[int(r["id"])] = cr.id
		"draw_wire":
			r = WireCraft.draw(ctx, cr, a.target_id, int(a.params["plate"]))
		"strand_wire":
			r = WireCraft.strand(ctx, cr, [a.target_id] + (a.params.get("others", []) as Array))
		"make_mail":
			r = WireCraft.make_mail(ctx, cr, [a.target_id] + (a.params.get("others", []) as Array))
		"cut_iron":
			r = IronCraft.cut(ctx, ctx.material_pieces.get(a.target_id, null), float(a.params.get("kg", 0.0)))
		"quench":
			r = IronCraft.quench(ctx, cr, a.target_id, int(a.params.get("vessel", 0)))
	if not r.get("ok", false):
		return ActionResult.fail(str(r.get("code", "failed")), str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	Practice.note(cr, Practice.kind_of(a.type))
	return ActionResult.success(str(r.get("message", "")), {"done": true})


## Anlassen: Wärme aus Ofenkammer oder Flamme, bis die Anlassfarbe da ist, dann über der Glut gehalten. Das Gefüge folgt aus Temperatur und Zeit
## (IronSystem.hot_step); die Handlung führt nur die Wärme zu.
static func _temper_step(a: GameAction, ctx: LifeContext, cr: Creature, dt: float) -> ActionResult:
	var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if mp == null or IronCraft.load_of(ctx, cr.held_object_id) != mp.id:
		return ActionResult.fail("lost", "Das Stück ist aus der Zange gefallen.")
	var goal := float(a.params.get("k", 570.0))
	var t := mp.temperature_k()
	IronCraft.warm_step(ctx, cr.position, mp, goal, dt)
	if t >= goal - 8.0:
		a.state["held_s"] = float(a.state.get("held_s", 0.0)) + dt
	a.progress = clampf(float(a.state.get("held_s", 0.0)) / float(IronCraft.tc().get("temper_hold_s", 15.0)), 0.0, 1.0)
	if a.progress >= 1.0:
		Practice.note(cr, Practice.kind_of(a.type))
		return ActionResult.success("angelassen bei %.0f °C (%.0f HV)" % [mp.temperature_k() - 273.15, IronSystem.hv(mp)], {"done": true})
	if a.elapsed_s >= float(IronCraft.tc().get("temper_max_s", 60.0)):
		return ActionResult.fail("too_cold", "Es wird hier nicht warm genug (%.0f °C)." % (mp.temperature_k() - 273.15))
	return ActionResult.success()


## Schlacke abziehen: alle Schlackenstücke aus dem Tiegel neben ihn legen.
static func _skim(ctx: LifeContext, cr: Creature, cup: MaterialPiece) -> Dictionary:
	if cup.lithic.has("lid"):
		return {"ok": false, "message": "der Tiegel ist verschlossen"}
	var n := 0
	var kg := 0.0
	var last := 0
	for p in ConstructionSystem.contents_of(ctx, cup.id):
		var mp := p as MaterialPiece
		if mp.material_id != "slag":
			continue
		mp.container_id = 0
		mp.position = cr.position + Vector3(0.25, 0.0, 0.25 + 0.1 * n)
		if ctx.terrain != null:
			mp.position.y = cr.position.y
		for k in ctx.sim.thermal.contacts.keys():
			var c2: Dictionary = ctx.sim.thermal.contacts[k]
			if int(c2["a"]) == mp.id or int(c2["b"]) == mp.id:
				ctx.sim.thermal.remove_contact(k)
		n += 1
		kg += mp.mass_kg
		last = mp.id
	if n == 0:
		return {"ok": false, "message": "keine Schlacke im Tiegel"}
	ctx.publish({"type": "slag_skimmed", "actor": cr.id, "target": last, "position": cr.position, "consequences": {"kg": snappedf(kg, 0.0001)}, "visibility_m": 6.0})
	return {"ok": true, "id": last, "kg": kg, "message": "%.3f kg Schlacke abgezogen" % kg}


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return {"wash_ore": 15.0, "roll_pipe": 20.0, "haft_tool": 12.0, "join_mold": 8.0, "cut_iron": 25.0, "make_tongs": 8.0, "draw_wire": 40.0, "strand_wire": 12.0, "make_mail": 8.0}.get(a.type, 5.0)
