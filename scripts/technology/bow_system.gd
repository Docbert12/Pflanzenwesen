class_name BowSystem
extends RefCounted
## Alpha 1.9 (Roadmap Muss 9, Plan T17): Bogen – elastische Energie aus einem Federmodell.
##   Bogen = Verbund aus einem Holzstab (Bogenstab, Länge L, Durchmesser d) und einer Schnur (Sehne oder Pflanzenschnur,
##   mindestens string_frac × L lang), Verbindungsmethode „bogensehne“ – erkannt an der Geometrie.
##   Federsteifigkeit wie ein mittig belasteter Biegebalken: k = 48 · E · I ÷ L³ mit I = π · d⁴ ÷ 64 (E des Holzes: bow.wood_e_pa).
##   Auszug x = min(draw_frac × L, Zugkraft des Wesens ÷ k); Energie E = ½ · k · x²; die Schnur muss k · x halten, sonst reißt sie.
##   Pfeil (Stab mit Spitze, „stechen“): v = √(2 · η · E ÷ (m_Pfeil + m_eff)), Flug über ThrowSystem.launch (Wurfparabel, Treffer,
##   Wucht, Schaden wie Speer). Werte: technology.json → bow (Spielwerte, E als Größenordnung von Holz, nicht nachgeprüft).

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("bow")


static func build(ctx: LifeContext, actor_id: int, stave_id: int, string_id: int) -> Dictionary:
	var c := cfg(ctx)
	var st: MaterialPiece = ctx.material_pieces.get(stave_id, null)
	var sg: MaterialPiece = ctx.material_pieces.get(string_id, null)
	if st == null or st.shape != "rod" or st.material_id != "wood" or st.assembly_id != 0:
		return {"ok": false, "message": "kein freier Holzstab"}
	if st.dims_m.x < float(c.get("min_len_m", 0.8)):
		return {"ok": false, "message": "Stab zu kurz für einen Bogen (%.2f m)" % st.dims_m.x}
	if sg == null or str(sg.lithic.get("kind", "")) != "cord" or sg.assembly_id != 0:
		return {"ok": false, "message": "keine freie Schnur"}
	if float(sg.lithic.get("length_m", 0.0)) < float(c.get("string_frac", 0.9)) * st.dims_m.x:
		return {"ok": false, "message": "Schnur zu kurz (%.2f m für einen %.2f-m-Stab)" % [float(sg.lithic.get("length_m", 0.0)), st.dims_m.x]}
	var a := Assembly.new()
	a.origin = "gebaut:#%d" % actor_id if actor_id != 0 else "test_equipment"
	a.created_by = actor_id
	a.created_t = ctx.now()
	a.position = st.position
	if ctx.sim.add_entity(a, "assembly") < 0:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	ctx.assemblies[a.id] = a
	ConstructionSystem._attach(ctx, a, st, "bogenstab", st.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, a, sg, "sehne", st.dims_m.x * 0.5)
	st.carrier_id = 0
	sg.carrier_id = 0
	a.grip_part_id = st.id
	a.connections.append({"id": 1, "a": st.id, "b": sg.id, "method": "bogensehne", "binding_id": sg.id, "hold_n": float(sg.lithic.get("break_n", 0.0)),
		"capacity_j": 0.0, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.label = "Bogen"
	a.add_history(ctx.now(), "Bogen bespannt: Stab %.2f m, Schnur hält %.0f N" % [st.dims_m.x, float(sg.lithic.get("break_n", 0.0))])
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "bow_built", "actor": actor_id, "target": a.id, "position": a.position, "consequences": {"assembly": a.id}, "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "message": "Bogen #%d" % a.id}


## Bogenwerte {stave, string, k, x, force_n, energy_j} oder {} (kein Bogen).
static func info(ctx: LifeContext, assembly_id: int, pull_n: float = INF) -> Dictionary:
	var a: Assembly = ctx.assemblies.get(assembly_id, null)
	if a == null:
		return {}
	var st: MaterialPiece = null
	var sg: MaterialPiece = null
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if p == null:
			continue
		if p.role == "bogenstab":
			st = p
		elif p.role == "sehne":
			sg = p
	if st == null or sg == null:
		return {}
	var c := cfg(ctx)
	var L := st.dims_m.x
	var d := minf(st.dims_m.y, st.dims_m.z)
	var I := PI * pow(d, 4.0) / 64.0
	var k := 48.0 * float(c.get("wood_e_pa", 1.0e10)) * I / pow(L, 3.0)
	var x := minf(float(c.get("draw_frac", 0.35)) * L, pull_n / maxf(1e-6, k))
	return {"stave": st.id, "string": sg.id, "k": k, "x": x, "force_n": k * x, "energy_j": 0.5 * k * x * x, "length_m": L, "diameter_m": d,
		"string_n": float(sg.lithic.get("break_n", 0.0)) * (1.0 - sg.wear)}


## Zugkraft eines Wesens [N] (Greifen × Körpermasse × bow.pull_n_per_kg).
static func pull_n(ctx: LifeContext, cr: Creature) -> float:
	return float(cfg(ctx).get("pull_n_per_kg", 6.0)) * cr.living_kg() * minf(1.0, float(cr.caps.get("grasp", 0.0)))


## Schießen: Bogen in der Hand, Pfeil (Stab mit Spitze) in Reichweite. Rückgabe wie ThrowSystem.launch + {v, draw}.
static func shoot(ctx: LifeContext, cr: Creature, arrow_id: int, target: Vector3, target_id: int = 0, rng: RandomNumberGenerator = null) -> Dictionary:
	var c := cfg(ctx)
	var bi := info(ctx, cr.held_object_id, pull_n(ctx, cr))
	if bi.is_empty():
		return {"ok": false, "message": "kein Bogen in der Hand"}
	var ar: MaterialPiece = ctx.material_pieces.get(arrow_id, null)
	if ar == null or ar.shape != "rod" or not LithicForm.can(ar, "stechen", ctx) or ar.assembly_id != 0:
		return {"ok": false, "message": "kein Pfeil (Stab mit Spitze)"}
	if ar.mass_kg > float(c.get("arrow_max_kg", 0.15)):
		return {"ok": false, "message": "Pfeil zu schwer (%.0f g)" % (ar.mass_kg * 1000.0)}
	if float(bi["force_n"]) > float(bi["string_n"]):
		var sg: MaterialPiece = ctx.material_pieces[int(bi["string"])]
		var br := FiberSystem.load_cord(ctx, sg, float(bi["force_n"]))
		return {"ok": false, "message": "Sehne reißt beim Spannen (%.0f N > %.0f N)" % [float(bi["force_n"]), float(bi["string_n"])], "broken": true}
	var m_eff := float(c.get("virtual_mass_frac", 0.1)) * ConstructionSystem.mass_of(ctx, cr.held_object_id)
	var v := sqrt(2.0 * float(c.get("efficiency", 0.7)) * float(bi["energy_j"]) / (ar.mass_kg + m_eff))
	v = minf(v, float(c.get("max_speed_m_s", 60.0)))
	ar.carrier_id = 0
	var r := ThrowSystem.launch(ctx, cr, ar.id, v, ar.mass_kg, target, target_id, rng, "bow_count", "Pfeil")
	r["v"] = v
	r["draw_m"] = float(bi["x"])
	r["energy_j"] = float(bi["energy_j"])
	return r
