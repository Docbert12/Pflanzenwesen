class_name IronCraft
extends RefCounted
## Alpha 1.19 (Plan I5–I9, I13): Schmieden – in Form treiben, Feuerschweißen, Abschroten, Zange. Die Schläge selbst sind dieselben wie überall
## (Handlung deform_material mit params.forge oder params.weld, ToolUseSystem.strike → MaterialProcessSystem.work_piece → strike()).
## Gestalten und Werte: data/config/metallurgy.json → forging, tongs.


static func fc() -> Dictionary:
	return AlloySystem.section("forging")


## Gestalt: eigene Angaben oder (like) Maße, Schneiden und Schaftloch der Gussformen aus casting.kinds. {} = unbekannt.
static func shape_cfg(kind: String) -> Dictionary:
	var k = (fc().get("kinds", {}) as Dictionary).get(kind, {})
	if typeof(k) != TYPE_DICTIONARY or (k as Dictionary).is_empty():
		return {}
	var out: Dictionary = (k as Dictionary).duplicate(true)
	if out.has("like"):
		var b := MetalCraft.kind_cfg(str(out["like"]))
		for f in ["name", "dims", "edges", "tip_deg", "socket"]:
			out[f] = b.get(f)
		out["min_m3"] = float(b.get("cavity_m3", 0.0)) * 0.5
		out["shape"] = "ingot"
	return out


static func nominal_m3(kc: Dictionary) -> float:
	var d: Array = kc["dims"]
	return float(d[0]) * float(d[1]) * float(d[2]) * (PI * 0.25 if str(kc.get("shape", "ingot")) == "rod" else 1.0)


## Kann mp jetzt in die Gestalt kind geschmiedet werden? {"ok", "code", "message"}
static func check(mp: MaterialPiece, kind: String) -> Dictionary:
	var kc := shape_cfg(kind)
	if kc.is_empty():
		return {"ok": false, "code": "unknown", "message": "unbekannte Gestalt „%s“" % kind}
	if mp == null or not forgeable(mp):
		return {"ok": false, "code": "no_iron", "message": "Gusseisen lässt sich nicht schmieden" if mp != null and mp.material_id == "cast_iron" else "kein schmiedbares Metall"}
	if mp.assembly_id != 0 or mp.container_id != 0:
		return {"ok": false, "code": "bound", "message": "das Stück ist verbaut oder steckt in einem Behälter"}
	if mp.volume_m3() < float(kc["min_m3"]):
		return {"ok": false, "code": "too_small", "message": "zu wenig Eisen für %s (%.0f g, nötig %.0f g)" % [str(kc["name"]), mp.mass_kg * 1000.0, float(kc["min_m3"]) * mp.material().density * 1000.0]}
	if mp.temperature_k() < min_k(mp):
		return {"ok": false, "code": "too_cold", "message": "das Eisen glüht nicht mehr (%.0f °C)" % (mp.temperature_k() - 273.15) if IronSystem.is_iron(mp) else "zu kalt zum Schmieden (%.0f °C)" % (mp.temperature_k() - 273.15)}
	return {"ok": true, "message": ""}


## Lässt sich das Metall warm in eine neue Gestalt treiben? Eisen, Stahl und jedes andere formbare Metall (Kupfer, Bronze, Messing, Gold …).
static func forgeable(mp: MaterialPiece) -> bool:
	return MetalCraft.is_metal(mp) and mp.material().is_plastic() and mp.liquid_fraction() <= 0.0


## Mindesttemperatur zum Schmieden in Form [K].
static func min_k(mp: MaterialPiece) -> float:
	return float(fc().get("forge_min_k", 1000.0)) if IronSystem.is_iron(mp) else float(fc().get("other_min_frac", 0.6)) * mp.material().melting_point


static func start(mp: MaterialPiece, kind: String) -> Dictionary:
	var ck := check(mp, kind)
	if not ck["ok"]:
		return ck
	var f: Dictionary = mp.lithic.get("forge", {})
	if str(f.get("kind", "")) != kind:
		mp.lithic["forge"] = {"kind": kind, "p": 0.0}
	mp.lithic.erase("weld")
	return {"ok": true, "message": ""}


## Noch nötige Arbeit [J] bei der jetzigen Temperatur.
static func need_j(mp: MaterialPiece, kind: String) -> float:
	var kc := shape_cfg(kind)
	var f: Dictionary = mp.lithic.get("forge", {})
	var p := float(f.get("p", 0.0)) if str(f.get("kind", "")) == kind else 0.0
	return (1.0 - p) * _stress(mp) * mp.volume_m3() * float(kc.get("strain", 1.0)) * float(fc().get("work_factor", 0.6))


static func _stress(mp: MaterialPiece) -> float:
	var s := mp.strain
	mp.strain = 0.0          # glühend verfestigt sich nichts
	var out := MaterialProcessSystem.flow_stress_pa(mp)
	mp.strain = s
	return out


## Ein Schlag auf Eisen oder Stahl mit einem Ziel (Gestalt oder Schweißung) oder auf spröden Stahl. {} = gewöhnliches Verformen.
static func strike(ctx: LifeContext, mp: MaterialPiece, work_j: float) -> Dictionary:
	var t := mp.temperature_k()
	if IronSystem.brittle(mp) > 0.5 and t < IronSystem.A1_K and mp.material_id == "steel":
		mp.damage = minf(1.0, mp.damage + work_j * IronSystem.brittle(mp) / (mp.mass_kg * float(AlloySystem.section("hardening").get("brittle_j_kg", 300.0))))
		mp.visual_version += 1
		if mp.damage >= 1.0:
			return MaterialProcessSystem.fracture_piece(ctx, mp)
		return {"ok": true, "kind": "damaged", "d_strain": 0.0, "damage": mp.damage, "message": "gehärteter Stahl ist spröde (Schaden %.0f %%)" % (mp.damage * 100.0)}
	var w := work_j * IronSystem.anvil_factor(ctx, mp)
	if mp.lithic.has("weld"):
		return _weld(ctx, mp, w)
	if not mp.lithic.has("forge"):
		return {}
	var f: Dictionary = mp.lithic["forge"]
	var kind := str(f["kind"])
	var kc := shape_cfg(kind)
	if kc.is_empty():
		mp.lithic.erase("forge")
		return {}
	if t < min_k(mp):
		return {"ok": true, "kind": "cold", "d_strain": 0.0, "damage": mp.damage, "message": "zu kalt zum Schmieden (%.0f °C) – neu erhitzen" % (t - 273.15)}
	var strain := float(kc.get("strain", 1.0))
	var dp := minf(MaterialProcessSystem.MAX_STRAIN_PER_STRIKE / strain, w / (_stress(mp) * mp.volume_m3() * strain * float(fc().get("work_factor", 0.6))))
	f["p"] = snappedf(minf(1.0, float(f["p"]) + dp), 1e-6)
	mp.visual_version += 1
	if float(f["p"]) < 1.0:
		return {"ok": true, "kind": "forging", "d_strain": 0.0, "damage": mp.damage, "progress": float(f["p"]), "message": "%s: %.0f %%" % [str(kc["name"]), float(f["p"]) * 100.0]}
	finish(ctx, mp, kind)
	return {"ok": true, "kind": "shaped", "d_strain": 0.0, "damage": mp.damage, "progress": 1.0, "message": "%s geschmiedet (%.0f g)" % [mp.label, mp.mass_kg * 1000.0]}


## Das Stück bekommt die Gestalt; Schneide, Spitze und Schaftloch wie beim Guss, die Größe folgt aus dem Volumen.
static func finish(ctx: LifeContext, mp: MaterialPiece, kind: String) -> void:
	var kc := shape_cfg(kind)
	var d: Array = kc["dims"]
	var k := pow(mp.volume_m3() / nominal_m3(kc), 1.0 / 3.0)
	mp.shape = str(kc.get("shape", "ingot"))
	mp.dims_m = Vector3(float(d[0]) * k, float(d[1]) * k, float(d[2]) * k)
	mp.size_m = maxf(mp.dims_m.x, maxf(mp.dims_m.y, mp.dims_m.z))
	mp.strain = 0.0
	mp.wear = 0.0
	mp.damage = maxf(0.0, mp.damage * 0.3)
	for e in ["forge", "ht", "edges", "tip_deg", "socket", "kind", "holes_mm"]:
		mp.lithic.erase(e)
	mp.lithic["tool"] = kind
	var edges: Array = []
	for e2 in kc.get("edges", []):
		edges.append({"angle_deg": float(e2["angle_deg"]), "len_m": snappedf(float(e2["len_m"]) * k, 1e-6), "flakes": 0, "name": "Schneide"})
	if not edges.is_empty() or float(kc.get("tip_deg", 0.0)) > 0.0 or bool(kc.get("socket", false)):
		mp.lithic["kind"] = "metallkopf"
		mp.lithic["edges"] = edges
		mp.lithic["tip_deg"] = float(kc.get("tip_deg", 0.0))
		mp.lithic["socket"] = bool(kc.get("socket", false))
	if bool(kc.get("holes", false)):
		mp.lithic["holes_mm"] = (AlloySystem.section("wire").get("holes_mm", [4.0, 3.0, 2.0, 1.5, 1.0]) as Array).duplicate()
	mp.label = "%s aus %s" % [str(kc["name"]), IronSystem.name_of(mp.material_id) if IronSystem.is_iron(mp) else str(mp.material().display_name).split(" (")[0]]
	mp.visual_version += 1
	mp.add_history(ctx.now(), "%s geschmiedet" % str(kc["name"]))
	ctx.publish({"type": "iron_forged", "actor": mp.reserved_by, "target": mp.id, "position": mp.position,
		"consequences": {"tool": kind, "material": mp.material_id, "kg": snappedf(mp.mass_kg, 0.0001), "c": snappedf(IronSystem.carbon(mp), 0.0001)}, "visibility_m": 7.0})


# ── Feuerschweißen und Abschroten ────────────────

static func start_weld(ctx: LifeContext, a: MaterialPiece, other_id: int) -> Dictionary:
	var b: MaterialPiece = ctx.material_pieces.get(other_id, null)
	for p in [a, b]:
		if p == null or not (p as MaterialPiece).material_id in ["iron", "steel"] or (p as MaterialPiece).assembly_id != 0 or (p as MaterialPiece).container_id != 0:
			return {"ok": false, "code": "no_iron", "message": "es braucht zwei freie Stücke aus Eisen oder Stahl"}
		if (p as MaterialPiece).temperature_k() < float(fc().get("weld_k", 1500.0)):
			return {"ok": false, "code": "too_cold", "message": "keine Schweißhitze (%.0f °C, nötig %.0f °C)" % [(p as MaterialPiece).temperature_k() - 273.15, float(fc().get("weld_k", 1500.0)) - 273.15]}
	if a == b or ctx.distance_xz(a.position, b.position) > 0.35:
		return {"ok": false, "code": "apart", "message": "die Stücke liegen nicht aufeinander"}
	a.lithic["weld"] = {"with": other_id, "p": float((a.lithic.get("weld", {}) as Dictionary).get("p", 0.0)) if int((a.lithic.get("weld", {}) as Dictionary).get("with", 0)) == other_id else 0.0}
	a.lithic.erase("forge")
	return {"ok": true, "message": ""}


static func _weld(ctx: LifeContext, a: MaterialPiece, w: float) -> Dictionary:
	var wd: Dictionary = a.lithic["weld"]
	var b: MaterialPiece = ctx.material_pieces.get(int(wd["with"]), null)
	if b == null or ctx.distance_xz(a.position, b.position) > 0.35:
		a.lithic.erase("weld")
		return {"ok": true, "kind": "cold", "d_strain": 0.0, "damage": a.damage, "message": "das zweite Stück ist weg"}
	var tk := float(fc().get("weld_k", 1500.0)) - 150.0          # beim Hämmern darf es etwas abkühlen
	if a.temperature_k() < tk or b.temperature_k() < tk:
		return {"ok": true, "kind": "cold", "d_strain": 0.0, "damage": a.damage, "message": "zu kalt zum Schweißen – neu erhitzen"}
	var area := minf(MetalCraft._face(a) * maxf(1.0, a.dims_m.x / maxf(0.001, IronSystem.thickness(a))), MetalCraft._face(b) * maxf(1.0, b.dims_m.x / maxf(0.001, IronSystem.thickness(b))))
	wd["p"] = snappedf(float(wd["p"]) + w / (float(fc().get("weld_j_m2", 60000.0)) * area), 1e-6)
	if float(wd["p"]) < 1.0:
		return {"ok": true, "kind": "forging", "d_strain": 0.0, "damage": a.damage, "progress": float(wd["p"]), "message": "Schweißnaht %.0f %%" % (float(wd["p"]) * 100.0)}
	var ca := IronSystem.carbon(a)
	var cb := IronSystem.carbon(b)
	a.lithic.erase("weld")
	IronSystem.absorb(ctx, a, b)
	for e in ["edges", "tip_deg", "socket", "kind", "tool", "holes_mm"]:
		a.lithic.erase(e)
	if absf(ca - cb) >= 0.002:
		a.lithic["damast"] = true          # harte und weiche Lagen
	a.shape = "ingot"
	a.dims_m = Vector3(0.12, 0.016, 0.02)
	a.rescale_to_mass()
	a.label = "%s, %d Lagen" % [IronSystem.name_of(a.material_id), int(a.lithic.get("layers", 2))]
	a.add_history(ctx.now(), "feuerverschweißt: %d Lagen, %.2f %% Kohlenstoff" % [int(a.lithic.get("layers", 2)), IronSystem.carbon(a) * 100.0])
	ctx.publish({"type": "iron_welded", "actor": a.reserved_by, "target": a.id, "position": a.position,
		"consequences": {"material": a.material_id, "layers": int(a.lithic.get("layers", 2)), "damast": bool(a.lithic.get("damast", false))}, "visibility_m": 7.0})
	return {"ok": true, "kind": "shaped", "d_strain": 0.0, "damage": a.damage, "progress": 1.0, "message": "verschweißt: %s" % a.label}


## Glühendes Eisen abschroten: ein Stück mit kg Masse abtrennen. {"ok", "id", "message"}
static func cut(ctx: LifeContext, mp: MaterialPiece, kg: float) -> Dictionary:
	if mp == null or not mp.material_id in ["iron", "steel"]:
		return {"ok": false, "message": "kein schmiedbares Eisen"}
	if mp.temperature_k() < float(fc().get("forge_min_k", 1000.0)):
		return {"ok": false, "code": "too_cold", "message": "das Eisen glüht nicht mehr"}
	if kg <= 0.002 or kg >= mp.mass_kg - 0.002:
		return {"ok": false, "message": "so viel lässt sich nicht abtrennen"}
	for e in ["forge", "weld", "edges", "tip_deg", "socket", "kind", "tool", "holes_mm"]:
		mp.lithic.erase(e)
	var r := MaterialProcessSystem.take_portion(ctx, mp, kg, false)
	if not r.get("ok", false):
		return {"ok": false, "message": str(r.get("message", ""))}
	var p: MaterialPiece = r["piece"]
	p.position = mp.position + Vector3(0.12, 0.0, 0.0)
	p.label = IronSystem.name_of(p.material_id)
	mp.label = IronSystem.name_of(mp.material_id)
	return {"ok": true, "id": p.id, "message": "%.0f g abgeschrotet, %.0f g bleiben" % [p.mass_kg * 1000.0, mp.mass_kg * 1000.0]}


# ── Zange ────────────────────────────────────────

static func tc() -> Dictionary:
	return AlloySystem.section("tongs")


## Zwei Stäbe (Holz, Knochen oder Metall) mit einer Schnur zur Zange binden.
static func make_tongs(ctx: LifeContext, cr: Creature, a_id: int, b_id: int, cord_id: int) -> Dictionary:
	var a: MaterialPiece = ctx.material_pieces.get(a_id, null)
	var b: MaterialPiece = ctx.material_pieces.get(b_id, null)
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	for p in [a, b]:
		var mp := p as MaterialPiece
		if mp == null or a == b or mp.shape != "rod" or mp.dims_m.x < float(tc().get("min_len_m", 0.28)) or mp.dims_m.y > float(tc().get("max_d_m", 0.03)) or not (mp.material_id in ["wood", "bone", "antler"] or MetalCraft.is_metal(mp)):
			return {"ok": false, "message": "zwei Stäbe nötig (mindestens %.0f cm lang, höchstens %.0f mm dick)" % [float(tc().get("min_len_m", 0.28)) * 100.0, float(tc().get("max_d_m", 0.03)) * 1000.0]}
		if mp.assembly_id != 0 or mp.structure_id != 0 or mp.temperature_k() > ToolUseSystem.safe_k(ctx):
			return {"ok": false, "message": "ein Stab ist verbaut oder heiß"}
	if cord == null or not str(cord.lithic.get("kind", "")) in ["cord", "yarn"] or cord.assembly_id != 0:
		return {"ok": false, "message": "keine Schnur für das Gelenk"}
	if cr != null and cr.held_object_id in [a_id, b_id, cord_id]:
		ConstructionSystem.set_carrier(ctx, cr.held_object_id, 0)
		cr.held_object_id = 0
	elif cr != null and cr.held_object_id != 0:
		ToolUseSystem.release(ctx, cr, "bindet eine Zange")
	var asm := Assembly.new()
	asm.label = "Zange aus %s" % str(a.material().display_name).split(" (")[0]
	asm.origin = "gebaut:#%d" % (cr.id if cr != null else 0)
	asm.created_by = cr.id if cr != null else 0
	asm.created_t = ctx.now()
	asm.position = a.position
	ctx.sim.add_entity(asm, "assembly")
	ctx.assemblies[asm.id] = asm
	ConstructionSystem._attach(ctx, asm, a, "handle", a.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, asm, b, "part", b.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, asm, cord, "binding", a.dims_m.x * 0.7)
	asm.grip_part_id = a.id
	asm.connections.append({"id": 1, "a": a.id, "b": b.id, "method": "zange", "binding_id": cord.id, "capacity_j": 80.0, "quality": 1.0, "fit": 1.0,
		"skill": 1.0, "fatigue": 0.0005, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	if cr != null:
		cr.held_object_id = asm.id
		ConstructionSystem.set_carrier(ctx, asm.id, cr.id)
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "tongs_made", "actor": cr.id if cr != null else 0, "target": asm.id, "position": asm.position, "consequences": {"material": a.material_id}, "visibility_m": 6.0})
	return {"ok": true, "id": asm.id, "message": "%s (Verbund #%d)" % [asm.label, asm.id]}


static func is_tongs(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a != null:
		for cn in a.connections:
			if str(cn["method"]) == "zange":
				return true
	return false


## Stück in der Zange (0 = leer).
static func load_of(ctx: LifeContext, tongs_id: int) -> int:
	var a: Assembly = ctx.assemblies.get(tongs_id, null)
	if a != null:
		for cn in a.connections:
			if str(cn["method"]) == "griff":
				return int(cn["b"])
	return 0


## Das Wesen fasst mit der gehaltenen Zange ein (heißes) Stück.
static func grip(ctx: LifeContext, cr: Creature, piece_id: int) -> Dictionary:
	var top := cr.held_object_id
	if not is_tongs(ctx, top):
		return {"ok": false, "code": "no_tongs", "message": "keine Zange in der Hand"}
	if load_of(ctx, top) != 0:
		return {"ok": false, "code": "full", "message": "die Zange hält schon etwas"}
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or mp.assembly_id != 0 or mp.structure_id != 0 or mp.carrier_id != 0 or mp.liquid_fraction() > 0.0 or mp.shape in ["heap", "cup", "mold"]:
		return {"ok": false, "message": "das lässt sich mit der Zange nicht fassen"}
	if IronSystem.thickness(mp) > float(tc().get("jaw_m", 0.07)):
		return {"ok": false, "message": "zu dick für die Zange (%.0f mm)" % (IronSystem.thickness(mp) * 1000.0)}
	var lim := ToolUseSystem.carry_limit_kg(cr, ctx)
	if ConstructionSystem.mass_of(ctx, top) + mp.mass_kg > lim:
		return {"ok": false, "code": "too_heavy", "message": "zu schwer für die Zange (%.2f kg > %.2f kg)" % [ConstructionSystem.mass_of(ctx, top) + mp.mass_kg, lim]}
	var a: Assembly = ctx.assemblies[top]
	var rod: MaterialPiece = ctx.material_pieces[a.grip_part_id]
	StorageSystem.forget_piece(ctx, mp.id)
	mp.container_id = 0
	ConstructionSystem._attach(ctx, a, mp, "load", rod.dims_m.x + minf(0.05, mp.dims_m.x * 0.5))
	a.connections.append({"id": a.connections.size() + 1, "a": rod.id, "b": mp.id, "method": "griff", "binding_id": 0, "capacity_j": 1.0e6, "quality": 1.0, "fit": 1.0, "skill": 1.0,
		"fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "id": mp.id, "message": "fasst %s mit der Zange" % mp.label}


## Zange öffnen: Das Stück liegt danach an pos.
static func let_go(ctx: LifeContext, tongs_id: int, pos: Vector3) -> Dictionary:
	var a: Assembly = ctx.assemblies.get(tongs_id, null)
	var pid := load_of(ctx, tongs_id)
	if a == null or pid == 0:
		return {"ok": false, "message": "die Zange ist leer"}
	a.connections = a.connections.filter(func(cn): return str(cn["method"]) != "griff")
	a.part_ids.erase(pid)
	a.offsets.erase(pid)
	var mp: MaterialPiece = ctx.material_pieces.get(pid, null)
	if mp == null:
		return {"ok": false, "message": "das Stück ist weg"}
	mp.assembly_id = 0
	mp.role = ""
	mp.position = pos
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "id": pid, "message": "legt %s ab" % mp.label}


## Holz und Knochen verkohlen an einem glühenden Stück; nach einiger Zeit bricht die Zange. Aus IronSystem.hot_step, dt in Sekunden.
static func char_tongs(ctx: LifeContext, mp: MaterialPiece, dt: float) -> void:
	var a: Assembly = ctx.assemblies.get(mp.assembly_id, null)
	if a == null or mp.role != "load":
		return
	var rod: MaterialPiece = ctx.material_pieces.get(a.grip_part_id, null)
	if rod == null or MetalCraft.is_metal(rod) or mp.temperature_k() < float(tc().get("char_k", 573.0)):
		return
	for cn in a.connections:
		if str(cn["method"]) == "zange":
			cn["wear"] = float(cn["wear"]) + dt * float(tc().get("char_per_s", 0.004)) * (mp.temperature_k() - 573.0) / 700.0
			if float(cn["wear"]) >= 1.0:
				var who := a.carrier_id
				ConstructionSystem.dissolve(ctx, a.id, "Zange verkohlt", true)
				ctx.publish({"type": "tongs_burned", "actor": who, "target": mp.id, "position": mp.position, "consequences": {}, "visibility_m": 5.0})
				return


## Wärme für ein Stück über der Glut: aus dem Speicher der Ofenkammer in Reichweite, sonst aus einer Flamme (deren Wärme schon in der Umgebung gebucht ist).
## Nicht über goal hinaus – das Wesen zieht es zurück, wenn die Farbe stimmt.
static func warm_step(ctx: LifeContext, pos: Vector3, mp: MaterialPiece, goal: float, dt: float) -> float:
	var t := mp.temperature_k()
	if t >= goal:
		return 0.0
	var kid: int = ctx.kilns.kiln_at(pos, 1.6) if ctx.kilns != null else 0
	var src: float = ctx.kilns.chamber_k(kid) if kid != 0 else 0.0
	if src < goal + 60.0:
		kid = 0
		src = MetalAction.heat_at(ctx, pos)
	if src <= t + 5.0:
		return 0.0
	var q := float(tc().get("temper_w_m2k", 100.0)) * mp.surface_area_m2() * (src - t) * dt
	q = minf(q, mp.mass_kg * (mp.material().enthalpy_from_temperature(goal, 0.0) - mp.material().enthalpy_from_temperature(t, 0.0)))
	if kid != 0:
		q = minf(q, float(ctx.kilns.kilns[kid]["energy_j"]) * 0.5)
		ctx.kilns.kilns[kid]["energy_j"] = float(ctx.kilns.kilns[kid]["energy_j"]) - q
		ctx.kilns._sync_store()
	else:
		ctx.sim.thermal.environment_energy_j -= q
	mp.thermal_energy_j += q
	return q


# ── Abschrecken ──────────────────────────────────

## Wasser am Arbeitsplatz: Gefäß-ID mit genug Wasser, −1 = Gewässer, 0 = keins.
static func water_at(ctx: LifeContext, cr: Creature, vessel_id: int = 0) -> int:
	if ctx.farm != null:
		if vessel_id != 0 and float(ctx.farm.water_in.get(vessel_id, 0.0)) >= 0.3:
			return vessel_id
		for id in SaveManager.sorted_keys(ctx.farm.water_in):
			var p = ctx.position_of(int(id))
			if float(ctx.farm.water_in[id]) >= 0.3 and p != null and ctx.distance_xz(cr.position, p) <= TechActionUtil.reach_m(ctx):
				return int(id)
	return -1 if AbrasionSystem.water_near(ctx, cr.position, 2.0) else 0


## Stück ins Wasser tauchen (in der Zange oder in Reichweite); aus einem Gefäß verdampft etwas Wasser.
static func quench(ctx: LifeContext, cr: Creature, piece_id: int, vessel_id: int = 0) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null:
		return {"ok": false, "message": "kein Stück zum Abschrecken"}
	var w := water_at(ctx, cr, vessel_id)
	if w == 0:
		return {"ok": false, "code": "no_water", "message": "kein Wasser in Reichweite"}
	var c0 := IronSystem.carbon(mp) if IronSystem.is_iron(mp) else 0.0
	var mat := mp.material_id
	var pos := mp.position
	var r := IronSystem.quench(ctx, mp)
	if not r["ok"]:
		return r
	if w > 0:
		var steam := minf(float(ctx.farm.water_in[w]), float(r["steam_kg"]))
		ctx.farm.water_in[w] = float(ctx.farm.water_in[w]) - steam
		if float(ctx.farm.water_in[w]) <= 1e-9:
			ctx.farm.water_in.erase(w)
		ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + steam
	ctx.publish({"type": "iron_quenched" if mat in IronSystem.FAMILY else "metal_quenched", "actor": cr.id, "target": piece_id if ctx.material_pieces.has(piece_id) else 0, "position": pos,
		"consequences": {"material": mat, "c": snappedf(c0, 0.0001), "hard": snappedf(float(r["hard"]), 0.001), "hv": snappedf(float(r["hv"]), 1.0), "cracked": r.has("cracked")}, "visibility_m": 8.0})
	return r
