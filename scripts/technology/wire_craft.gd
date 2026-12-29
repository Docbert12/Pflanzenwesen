class_name WireCraft
extends RefCounted
## Alpha 1.19 (Plan I15, I16; D19): Draht ziehen, Drahtseil und Kettenhemd.
## Ein Zieheisen (Gestalt „ziehstein“ aus gehärtetem Stahl, lithic.holes_mm) hat eine Reihe immer engerer Löcher. Ein Zug vom Durchmesser d₀ auf d₁:
##   ε = ln(A₀/A₁), Ziehspannung σ_z = σ_m · ε · (1 + Reibung) (Work Formula Method, DoITPoMS); reißt, wenn σ_z an die Fließspannung des
##   verfestigten Drahts herankommt; Kraft F = σ_z · A₁ muss das Wesen (Körpergewicht im Schwung) oder eine Winde aufbringen.
## Der Draht verfestigt sich (strain) und muss zwischendurch weichgeglüht werden (SmeltSystem.anneal_step). Fertiger Draht ist eine Schnur aus Metall
## (lithic.kind = "cord", wire = true): Er bindet, lässt sich verseilen und zu Ringen biegen. Werte: metallurgy.json → wire, mail.


static func wc() -> Dictionary:
	return AlloySystem.section("wire")


static func is_plate(mp: MaterialPiece) -> bool:
	return mp != null and not (mp.lithic.get("holes_mm", []) as Array).is_empty()


static func is_wire(mp: MaterialPiece) -> bool:
	return mp != null and bool(mp.lithic.get("wire", false))


## Nächstes Loch [mm], das enger ist als der Draht (0 = keins).
static func next_hole(mp: MaterialPiece, plate: MaterialPiece) -> float:
	var d := mp.dims_m.y * 1000.0
	var best := 0.0
	for h in plate.lithic.get("holes_mm", []):
		if float(h) < d * 0.995 and float(h) > best:
			best = float(h)
	return best


## Rechnung für einen Zug auf d1_mm (ohne Seiteneffekte).
static func pass_of(mp: MaterialPiece, d1_mm: float) -> Dictionary:
	var d0 := mp.dims_m.y
	var d1 := d1_mm * 0.001
	var a1 := PI * 0.25 * d1 * d1
	var eps := 2.0 * log(d0 / d1)
	var s := mp.strain
	mp.strain = s + eps * 0.5
	var mean := MaterialProcessSystem.flow_stress_pa(mp)
	mp.strain = s + eps
	var after := MaterialProcessSystem.flow_stress_pa(mp)
	mp.strain = s
	var pull := mean * eps * (1.0 + float(wc().get("friction", 0.5)))
	var v := mp.volume_m3()
	return {"eps": eps, "stress_pa": pull, "limit_pa": after * float(wc().get("safe", 0.9)), "force_n": pull * a1, "len_m": v / a1, "work_j": pull * a1 * v / a1}


## Ziehkraft des Wesens [N]: Es hängt sich mit Schwung in die Zange. Eine fertige Winde in der Nähe (Alpha 1.18) vervielfacht sie:
## Kurbel gegen Trommel mal Wirkungsgrad, höchstens was ihr Seil hält.
static func pull_n(ctx: LifeContext, cr: Creature) -> float:
	var f := float(wc().get("body_factor", 1.6)) * cr.living_kg() * 9.81 * clampf(float(cr.caps.get("grasp", 1.0)), 0.0, 1.0)
	var best := f
	if ctx.mechanics != null:
		for sid in ctx.structures:
			var s: Structure = ctx.structures[sid]
			if s.blueprint != "winde" or s.status != "fertig" or ctx.distance_xz(s.position, cr.position) > float(wc().get("winch_m", 3.0)):
				continue
			var sp: Dictionary = ctx.mechanics.lift_spec(int(sid))
			if sp.has("r_crank"):
				best = maxf(best, minf(f * float(sp["r_crank"]) / float(sp["r_drum"]) * float(sp["eta"]), float(sp["rope_n"])))
	return best


static func check(ctx: LifeContext, cr: Creature, rod_id: int, plate_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(rod_id, null)
	var plate: MaterialPiece = ctx.material_pieces.get(plate_id, null)
	if not is_plate(plate):
		return {"ok": false, "code": "no_plate", "message": "kein Zieheisen"}
	if mp == null or not MetalCraft.is_metal(mp) or not mp.material().is_plastic() or not mp.shape in ["rod", "cord"] or mp.assembly_id != 0 or mp.container_id != 0:
		return {"ok": false, "code": "no_rod", "message": "kein ziehbarer Metallstab"}
	if mp.temperature_k() > ToolUseSystem.safe_k(ctx):
		return {"ok": false, "code": "too_hot", "message": "der Draht ist zu heiß zum Ziehen"}
	if mp.dims_m.y * 1000.0 > float(wc().get("max_in_mm", 5.5)):
		return {"ok": false, "code": "too_thick", "message": "zu dick für das Zieheisen (%.1f mm)" % (mp.dims_m.y * 1000.0)}
	if IronSystem.brittle(mp) > 0.2:
		return {"ok": false, "code": "brittle", "message": "gehärteter Stahl lässt sich nicht ziehen – erst glühen"}
	var hp := IronSystem.hv(plate) if IronSystem.is_iron(plate) else 50.0 * pow(plate.work_hardness() / 3.0, 3.0)
	var hw := 50.0 * pow(mp.work_hardness() / 3.0, 3.0)
	if hp < hw * float(wc().get("plate_ratio", 2.0)):
		return {"ok": false, "code": "soft_plate", "message": "das Zieheisen ist zu weich (%.0f HV gegen %.0f HV) – es braucht gehärteten Stahl" % [hp, hw]}
	var h := next_hole(mp, plate)
	if h <= 0.0:
		return {"ok": false, "code": "thinnest", "message": "kein engeres Loch"}
	var ps := pass_of(mp, h)
	var f := pull_n(ctx, cr) if cr != null else INF
	if float(ps["force_n"]) > f:
		return {"ok": false, "code": "too_strong", "message": "zu viel Kraft nötig (%.0f N, möglich %.0f N) – dünner schmieden, glühen oder eine Winde nehmen" % [float(ps["force_n"]), f], "pass": ps}
	return {"ok": true, "hole_mm": h, "pass": ps, "message": ""}


## Ein Zug durch das nächste Loch. {"ok", "torn", "d_mm", "len_m", "force_n", "message"}
static func draw(ctx: LifeContext, cr: Creature, rod_id: int, plate_id: int) -> Dictionary:
	var ck := check(ctx, cr, rod_id, plate_id)
	if not ck["ok"]:
		return ck
	var mp: MaterialPiece = ctx.material_pieces[rod_id]
	var plate: MaterialPiece = ctx.material_pieces[plate_id]
	var h := float(ck["hole_mm"])
	var ps: Dictionary = ck["pass"]
	var mx := mp.material().w("max_cold_strain", 1.0)
	mp.strain += float(ps["eps"])
	if mp.strain > mx:
		mp.damage = minf(1.0, mp.damage + (mp.strain - mx) / maxf(0.05, mx) * float(wc().get("overstrain", 1.5)))
	var torn: bool = float(ps["stress_pa"]) > float(ps["limit_pa"]) or mp.damage >= 0.8
	_as_wire(mp, h * 0.001)
	plate.wear = minf(1.0, plate.wear + float(ps["work_j"]) * float(wc().get("plate_wear_per_j", 2.0e-6)))
	mp.lithic["drawn"] = int(mp.lithic.get("drawn", 0)) + 1
	OreSystem.bk(ctx, "wire_j", float(ps["work_j"]))
	if torn:
		mp.damage = 0.0
		var r := MaterialProcessSystem.take_portion(ctx, mp, mp.mass_kg * 0.4, false)
		_as_wire(mp, h * 0.001)
		if r.get("ok", false):
			var p: MaterialPiece = r["piece"]
			p.lithic = mp.lithic.duplicate(true)
			p.shape = mp.shape
			_as_wire(p, h * 0.001)
			p.label = mp.label
		return {"ok": true, "torn": true, "d_mm": h, "len_m": mp.dims_m.x, "force_n": ps["force_n"], "message": "der Draht ist gerissen (Stauchung %.2f, erträglich %.2f) – weichglühen" % [mp.strain, mx]}
	if int(mp.lithic["drawn"]) == 1 or h <= float(wc().get("thin_mm", 2.0)) and not bool(mp.lithic.get("told", false)):
		if h <= float(wc().get("thin_mm", 2.0)):
			mp.lithic["told"] = true
		ctx.publish({"type": "wire_drawn", "actor": cr.id if cr != null else 0, "target": mp.id, "position": mp.position,
			"consequences": {"material": mp.material_id, "d_mm": h, "len_m": snappedf(mp.dims_m.x, 0.001), "force_n": snappedf(float(ps["force_n"]), 0.1)}, "visibility_m": 6.0})
	return {"ok": true, "torn": false, "d_mm": h, "len_m": mp.dims_m.x, "force_n": ps["force_n"], "message": "%s, %.1f mm, %.2f m (%.0f N)" % [mp.label, h, mp.dims_m.x, float(ps["force_n"])]}


## Maße aus Durchmesser und Volumen; ab max_mm ist es Draht (Schnur aus Metall).
static func _as_wire(mp: MaterialPiece, d: float) -> void:
	var a := PI * 0.25 * d * d
	var l := mp.volume_m3() / a
	mp.dims_m = Vector3(l, d, d)
	mp.size_m = l
	if d * 1000.0 <= float(wc().get("max_mm", 3.0)):
		mp.shape = "cord"
		mp.lithic["kind"] = "cord"
		mp.lithic["wire"] = true
		mp.lithic["quality"] = 1.0
		mp.lithic["length_m"] = snappedf(l, 1e-4)
		mp.lithic["diameter_m"] = snappedf(d, 1e-6)
		for e in ["edges", "tip_deg", "socket", "tool"]:
			mp.lithic.erase(e)
		mp.label = "%sdraht" % str(mp.material().display_name).split(" (")[0]
		update(mp)
	else:
		mp.shape = "rod"
	mp.visual_version += 1


## Reißkraft nach dem jetzigen Zustand (Verfestigung, Glühen).
static func update(mp: MaterialPiece) -> void:
	if is_wire(mp):
		var d := mp.dims_m.y
		mp.lithic["break_n"] = snappedf(MaterialProcessSystem.flow_stress_pa(mp) * PI * 0.25 * d * d * float(mp.lithic.get("strands_eff", 1.0)) * 0.9, 0.01)


## Mehrere gleiche Drähte zu einem Drahtseil verseilen.
static func strand(ctx: LifeContext, cr: Creature, ids: Array) -> Dictionary:
	var list: Array = []
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if not is_wire(mp) or mp.assembly_id != 0 or bool(mp.lithic.get("rope", false)):
			return {"ok": false, "message": "nur freie Drähte lassen sich verseilen"}
		if not list.is_empty() and mp.material_id != (list[0] as MaterialPiece).material_id:
			return {"ok": false, "message": "die Drähte sind aus verschiedenen Metallen"}
		list.append(mp)
	if list.size() < 3:
		return {"ok": false, "message": "ein Drahtseil braucht mindestens drei Drähte"}
	var a: MaterialPiece = list[0]
	var len_m := INF
	var n_f := 0.0
	for p in list:
		len_m = minf(len_m, (p as MaterialPiece).dims_m.x)
		n_f += float((p as MaterialPiece).lithic.get("break_n", 0.0))
	var comp := AlloySystem.masses(a)
	var e := a.thermal_energy_j
	var kg := a.mass_kg
	for i in range(1, list.size()):
		var b: MaterialPiece = list[i]
		var mb := AlloySystem.masses(b)
		for k in mb:
			comp[k] = float(comp.get(k, 0.0)) + float(mb[k])
		kg += b.mass_kg
		e += b.thermal_energy_j
		a.parent_ids.append(b.id)
		StorageSystem.forget_piece(ctx, b.id)
		StructureSystem.forget_piece(ctx, b.id)
		if cr != null and cr.held_object_id == b.id:
			cr.held_object_id = 0
		ConstructionSystem.remove_piece(ctx, b.id)
	a.mass_kg = kg
	AlloySystem.rebind(ctx, a, comp)
	a.thermal_energy_j = e
	var eff := float(wc().get("rope_eff", 0.85))
	var l := len_m * 0.95
	var d := sqrt(a.volume_m3() / l / (PI * 0.25))
	a.dims_m = Vector3(l, d, d)
	a.size_m = l
	a.shape = "cord"
	a.lithic["rope"] = true
	a.lithic["strands"] = list.size()
	a.lithic["strands_eff"] = eff
	a.lithic["length_m"] = snappedf(l, 1e-4)
	a.lithic["diameter_m"] = snappedf(d, 1e-6)
	a.lithic["break_n"] = snappedf(n_f * eff, 0.01)
	a.label = "Drahtseil aus %s" % str(a.material().display_name).split(" (")[0]
	a.visual_version += 1
	ctx.publish({"type": "wire_rope_made", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position,
		"consequences": {"material": a.material_id, "strands": list.size(), "break_n": float(a.lithic["break_n"])}, "visibility_m": 6.0})
	return {"ok": true, "id": a.id, "message": "%s: %d Drähte, %.2f m, hält %.0f N" % [a.label, list.size(), l, float(a.lithic["break_n"])]}


# ── Kettenhemd ───────────────────────────────────

static func mc() -> Dictionary:
	return AlloySystem.section("mail")


## Flächengewicht eines Geflechts aus Draht der Dicke d [m]: Ringe mit Innendurchmesser ratio · d, jeder durch vier andere.
static func mail_kg_m2(d: float, density: float) -> float:
	var di := float(mc().get("ring_ratio", 5.0)) * d
	return density * PI * 0.25 * d * d * PI * (di + d) / (float(mc().get("ring_area", 0.55)) * di * di)


## Ringe biegen und verflechten: aus Drähten wird ein Kettenhemd (Verbund mit einem Teil „geflecht“).
static func make_mail(ctx: LifeContext, cr: Creature, ids: Array) -> Dictionary:
	var list: Array = []
	var kg := 0.0
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if not is_wire(mp) or bool(mp.lithic.get("rope", false)) or mp.assembly_id != 0:
			return {"ok": false, "message": "es braucht freien Draht"}
		if mp.dims_m.y * 1000.0 < float(mc().get("d_min_mm", 0.7)) or mp.dims_m.y * 1000.0 > float(mc().get("d_max_mm", 2.0)):
			return {"ok": false, "message": "für Ringe taugt Draht von %.1f bis %.1f mm (hier %.1f mm)" % [float(mc().get("d_min_mm", 0.7)), float(mc().get("d_max_mm", 2.0)), mp.dims_m.y * 1000.0]}
		if not list.is_empty() and mp.material_id != (list[0] as MaterialPiece).material_id:
			return {"ok": false, "message": "die Drähte sind aus verschiedenen Metallen"}
		list.append(mp)
		kg += mp.mass_kg
	if list.is_empty():
		return {"ok": false, "message": "kein Draht"}
	var a: MaterialPiece = list[0]
	var d := a.dims_m.y
	var area := kg / mail_kg_m2(d, a.material().density)
	var body := AnimalCraft.body_area_m2(cr)
	if area < body * float(mc().get("min_cover", 0.15)):
		return {"ok": false, "code": "too_little", "message": "zu wenig Draht: %.0f g reichen für %.0f %% des Körpers" % [kg * 1000.0, area / body * 100.0]}
	var comp := AlloySystem.masses(a)
	var e := a.thermal_energy_j
	for i in range(1, list.size()):
		var b: MaterialPiece = list[i]
		var mb := AlloySystem.masses(b)
		for k in mb:
			comp[k] = float(comp.get(k, 0.0)) + float(mb[k])
		e += b.thermal_energy_j
		a.parent_ids.append(b.id)
		StorageSystem.forget_piece(ctx, b.id)
		if cr.held_object_id == b.id:
			cr.held_object_id = 0
		ConstructionSystem.remove_piece(ctx, b.id)
	if cr.held_object_id == a.id:
		cr.held_object_id = 0
		ConstructionSystem.set_carrier(ctx, a.id, 0)
	a.mass_kg = kg
	AlloySystem.rebind(ctx, a, comp)
	a.thermal_energy_j = e
	for k2 in ["kind", "wire", "quality", "length_m", "diameter_m", "break_n", "drawn", "told", "strands_eff"]:
		a.lithic.erase(k2)
	a.lithic["kind"] = "mail"
	a.lithic["wire_m"] = snappedf(d, 1e-6)
	a.lithic["area_m2"] = snappedf(area, 1e-5)
	a.shape = "mat"
	var side := sqrt(area)
	a.dims_m = Vector3(side, a.volume_m3() / area, side)
	a.size_m = side
	a.wear = 0.0
	a.label = "Ringgeflecht aus %s" % str(a.material().display_name).split(" (")[0]
	a.visual_version += 1
	var asm := Assembly.new()
	asm.origin = "geflochten:#%d" % cr.id
	asm.created_by = cr.id
	asm.created_t = ctx.now()
	asm.position = a.position
	asm.label = "Kettenhemd"
	ctx.sim.add_entity(asm, "assembly")
	ctx.assemblies[asm.id] = asm
	ConstructionSystem._attach(ctx, asm, a, "geflecht", 0.0)
	asm.grip_part_id = a.id
	asm.connections.append({"id": 1, "a": a.id, "b": a.id, "method": "ringe", "binding_id": 0, "capacity_j": 1.0e6, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0,
		"wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	ConstructionSystem.sync_positions(ctx)
	var g := AnimalCraft.garment_info(ctx, asm.id, cr)
	ctx.publish({"type": "mail_made", "actor": cr.id, "target": asm.id, "position": asm.position, "consequences": {"material": a.material_id, "kg": snappedf(kg, 0.001), "coverage": float(g.get("coverage", 0.0))}, "visibility_m": 6.0})
	return {"ok": true, "id": asm.id, "message": "Kettenhemd #%d: %.2f kg, deckt %.0f %%, hält %.0f %% eines Hiebs ab" % [asm.id, kg, float(g.get("coverage", 0.0)) * 100.0, float(g.get("shield", 0.0)) * 100.0]}


## Schutz eines Geflechts 0..1 aus Härte und Abnutzung.
static func shield_of(mail: MaterialPiece) -> float:
	var c := mc()
	return clampf(float(c.get("shield_base", 0.35)) + float(c.get("shield_per_h", 0.1)) * (mail.work_hardness() - 2.0), 0.2, float(c.get("shield_max", 0.75))) * (1.0 - 0.5 * mail.wear)


## Getragenes (aus LifeModule): Gewicht für Tempo und Bewegungsarbeit; ein Geflecht setzt den Schutzanteil für Health, die abgefangenen Hiebe
## nutzen es ab.
static func worn_tick(ctx: LifeContext, cr: Creature) -> void:
	var a: Assembly = ctx.assemblies.get(int(cr.tech.get("worn", 0)), null)
	var mail: MaterialPiece = null
	cr.worn_kg = 0.0
	if a != null and a.carrier_id == cr.id:
		for pid in a.part_ids:
			var p: MaterialPiece = ctx.material_pieces.get(int(pid), null)
			if p == null:
				continue
			cr.worn_kg += p.mass_kg
			if str(p.lithic.get("kind", "")) == "mail":
				mail = p
	if mail == null:
		cr.health.armor = 0.0
		cr.health.armor_taken = 0.0
		return
	if cr.health.armor_taken > 0.0:
		mail.wear = minf(1.0, mail.wear + cr.health.armor_taken * float(mc().get("wear_per_hit", 0.15)))
		cr.health.armor_taken = 0.0
		if mail.wear >= 1.0:
			cr.tech.erase("worn")
			cr.health.armor = 0.0
			cr.worn_kg = 0.0
			ConstructionSystem.dissolve(ctx, a.id, "Ringe gerissen", true, cr.id)
			mail.lithic["kind"] = "ringe"
			mail.label = "zerrissenes Geflecht"
			cr.refresh_body(ctx)
			return
	var g := AnimalCraft.garment_info(ctx, a.id, cr)
	cr.health.armor = float(g.get("shield", 0.0)) * minf(1.0, float(g.get("coverage", 0.0)) / float(mc().get("full_cover", 0.5)))
