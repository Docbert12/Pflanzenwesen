class_name TextileSystem
extends RefCounted
## Alpha 1.12 (Roadmap: Spinnen und Weben; Plan S18–S19).
## Spinnen: eine Spindel (Verbund aus einem kurzen Holzstab ≤ spindle_max_len_m und einem Wirtel – kleines Stück Stein oder
##   Ton 10–150 g mit Loch) macht aus einem Faserbündel gleichmäßiges Garn: Durchmesser yarn_d_m, Länge aus Masse, Dichte
##   und Packung, Reißkraft wie eine Schnur (FiberSystem) mit Güte × spin_quality (gleichmäßiger Drall).
## Weben: ein Webrahmen (Verbund aus vier gebundenen Holzstäben ≥ frame_min_len_m) und Garn (Kette und Schuss) ergeben ein
##   Textil (Form „mat“, kind „textile“): Fläche = Garnlänge ÷ (2 × Fäden je m), Masse = Garnmasse, Festigkeit je Meter
##   Breite = Fäden je m × Reißkraft des Garns. Ein Textil trägt eine Last bis zur Reißkraft seiner Breite.

static func tcfg(ctx: LifeContext) -> Dictionary:
	return BuildingSystem.scfg(ctx).get("textile", {})


static func is_spindle(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	var c := tcfg(ctx)
	var stick := false
	var whorl := false
	var wk: Array = c.get("whorl_kg", [0.01, 0.15])
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p == null:
			continue
		if p.shape == "rod" and p.material_id == "wood" and p.dims_m.x <= float(c.get("spindle_max_len_m", 0.45)):
			stick = true
		elif p.material_id in ["stone", "clay", "bone"] and int(p.lithic.get("holes", 0)) >= 1 and p.mass_kg >= float(wk[0]) and p.mass_kg <= float(wk[1]):
			whorl = true
	return stick and whorl


static func is_frame(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	var n := 0
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p != null and p.shape == "rod" and p.material_id == "wood" and p.dims_m.x >= float(tcfg(ctx).get("frame_min_len_m", 0.4)):
			n += 1
	return n >= 4 and a.connections.size() >= 3


## Spinnen: Faserbündel (kind fiber) → Garn. Spindel in der Hand.
static func spin(ctx: LifeContext, cr: Creature, fiber_id: int) -> Dictionary:
	if not is_spindle(ctx, cr.held_object_id):
		return {"ok": false, "message": "keine Spindel in der Hand (Stab + Wirtel mit Loch)"}
	var f: MaterialPiece = ctx.material_pieces.get(fiber_id, null)
	if f == null or str(f.lithic.get("kind", "")) != "fiber" or f.assembly_id != 0:
		return {"ok": false, "message": "kein freies Faserbündel"}
	var c := tcfg(ctx)
	var r := FiberSystem.twist_cord(ctx, f, float(c.get("yarn_d_m", 0.002)), 0.9, cr.id)
	if not r.get("ok", false):
		return r
	f.lithic["kind"] = "yarn"
	f.lithic["break_n"] = snappedf(float(f.lithic.get("break_n", 0.0)) * float(c.get("spin_quality", 1.3)), 0.01)
	f.lithic["spun"] = true
	f.label = "Garn"
	cr.tech["practice"] = HeavyWork._inc(cr.tech.get("practice", {}), "spinnen")
	ctx.publish({"type": "yarn_spun", "actor": cr.id, "target": f.id, "position": f.position,
		"consequences": {"length_m": f.lithic.get("length_m", 0.0), "break_n": f.lithic["break_n"]}, "visibility_m": 6.0})
	return {"ok": true, "id": f.id, "length_m": float(f.lithic.get("length_m", 0.0)), "break_n": float(f.lithic["break_n"]),
		"message": "Garn %.1f m, hält %.0f N" % [float(f.lithic.get("length_m", 0.0)), float(f.lithic["break_n"])]}


## Weben: Webrahmen in Reichweite (oder in der Hand), Garnstücke (mindestens zwei: Kette und Schuss) → Textil.
static func weave(ctx: LifeContext, cr: Creature, frame_id: int, yarn_ids: Array) -> Dictionary:
	if not is_frame(ctx, frame_id):
		return {"ok": false, "message": "kein Webrahmen (vier gebundene Stäbe)"}
	var fp = ctx.position_of(frame_id)
	if fp == null or (ConstructionSystem.carrier_of(ctx, frame_id) != cr.id and ctx.distance_xz(cr.position, fp) > 1.3):
		return {"ok": false, "message": "Webrahmen nicht in Reichweite"}
	if yarn_ids.size() < 2:
		return {"ok": false, "message": "zu wenig Garn (Kette und Schuss)"}
	var c := tcfg(ctx)
	var length := 0.0
	var mass := 0.0
	var brk := INF
	var pieces: Array = []
	for yid in yarn_ids:
		var y: MaterialPiece = ctx.material_pieces.get(int(yid), null)
		if y == null or str(y.lithic.get("kind", "")) != "yarn" or y.assembly_id != 0:
			return {"ok": false, "message": "#%d ist kein freies Garn" % int(yid)}
		length += float(y.lithic.get("length_m", 0.0))
		mass += y.mass_kg
		brk = minf(brk, float(y.lithic.get("break_n", 0.0)) * (1.0 - y.wear))
		pieces.append(y)
	var tpm := float(c.get("threads_per_m", 400.0))
	var area := length / (2.0 * tpm)
	var side := sqrt(area)
	var r := ConstructionSystem.new_piece(ctx, "plant_fiber", "mat", Vector3(side, side, maxf(0.0005, float(c.get("yarn_d_m", 0.0015)) * 1.6)), 293.15, cr.position,
		"gewebt:#%d" % cr.id, "Textil", false, 0.0, mass / 600.0)
	if not r.get("ok", false):
		return r
	var t: MaterialPiece = r["piece"]
	t.mass_kg = mass
	t.lithic = {"kind": "textile", "area_m2": snappedf(area, 1e-6), "threads_per_m": tpm, "break_n_per_m": snappedf(tpm * brk, 0.01), "yarn_break_n": snappedf(brk, 0.01)}
	for y in pieces:
		ConstructionSystem.remove_piece(ctx, (y as MaterialPiece).id)
	cr.tech["practice"] = HeavyWork._inc(cr.tech.get("practice", {}), "weben")
	ctx.publish({"type": "textile_woven", "actor": cr.id, "target": t.id, "position": t.position,
		"consequences": {"area_m2": snappedf(area, 0.0001), "mass_kg": snappedf(mass, 0.0001), "break_n_per_m": t.lithic["break_n_per_m"]}, "visibility_m": 6.0})
	return {"ok": true, "id": t.id, "area_m2": area, "mass_kg": mass, "message": "Textil %.3f m², %.0f g, hält %.0f N je Meter Breite" % [area, mass * 1000.0, tpm * brk]}


## Belastung eines Textils über die Breite width_m mit der Kraft F: hält oder reißt.
static func load_textile(ctx: LifeContext, textile_id: int, force_n: float, width_m: float) -> Dictionary:
	var t: MaterialPiece = ctx.material_pieces.get(textile_id, null)
	if t == null or str(t.lithic.get("kind", "")) != "textile":
		return {"ok": false, "message": "kein Textil"}
	var w := minf(width_m, t.dims_m.x)
	var cap := float(t.lithic.get("break_n_per_m", 0.0)) * w * (1.0 - t.wear)
	if force_n > cap:
		t.wear = 1.0
		t.label = "zerrissenes Textil"
		return {"ok": true, "torn": true, "capacity_n": cap, "message": "Textil reißt: %.0f N > %.0f N" % [force_n, cap]}
	return {"ok": true, "torn": false, "capacity_n": cap, "message": "Textil hält %.0f N (bis %.0f N)" % [force_n, cap]}
