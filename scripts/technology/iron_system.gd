class_name IronSystem
extends RefCounted
## Alpha 1.19 (Plan docs/plan_alpha_1_19.md I1–I17): Eisen und Stahl. Kein eigenes System neben der Metallkunde: Der Zustand steht im Stück,
## die laufenden Vorgänge ruft SmeltSystem.tick auf, Schläge kommen über MaterialProcessSystem.work_piece.
##   Eisenerz, Luppe          lithic["ore"] (Anteile wie bei jedem Erz), lithic["c"] = Kohlenstoffanteil im Metall (steckt in „met“)
##   Eisen, Stahl, Gusseisen  lithic["alloy"] {fe, c} (AlloySystem), lithic["ht"] = {"m": gehärteter Anteil, "p": Anlassparameter}
## Werte: data/config/metallurgy.json → bloomery, carbon, forging, hardening.

const FAMILY := ["iron", "steel", "cast_iron"]
const A1_K := 1000.0              # 727 °C: darüber wird Stahl zu Austenit, eine Härtung ist weg
const GAS_R := 8.314


static func c(k: String) -> Dictionary:
	return AlloySystem.section(k)


static func is_iron(mp: PhysicalObject) -> bool:
	return mp != null and mp.material_id in FAMILY


static func is_bloom(mp: PhysicalObject) -> bool:
	return mp != null and mp.material_id == "bloom"


## Kohlenstoff [kg je kg Metall].
static func carbon(mp: MaterialPiece) -> float:
	if is_iron(mp):
		return float(AlloySystem.comp_of(mp).get("c", 0.0))
	return float(mp.lithic.get("c", 0.0))


## Kleinste Abmessung [m].
static func thickness(mp: MaterialPiece) -> float:
	return minf(mp.dims_m.x, minf(mp.dims_m.y, mp.dims_m.z))


## Neuer Kohlenstoffgehalt bei gleicher Eisenmasse und gleicher Temperatur; Stoff und Eigenschaften folgen (Eisen, Stahl, Gusseisen).
static func set_carbon(ctx: LifeContext, mp: MaterialPiece, x: float) -> void:
	x = clampf(x, 0.0, 0.0499)
	if not is_iron(mp):          # Luppe: Eisenmasse bleibt, der Kohlenstoff kommt zum Metall dazu
		var met := OreSystem.frac(mp, "met") * mp.mass_kg
		var nmet := met * (1.0 - carbon(mp)) / (1.0 - x)
		var m0 := mp.mass_kg
		var e := mp.thermal_energy_j
		var o: Dictionary = mp.lithic["ore"]
		mp.mass_kg = m0 + nmet - met
		for k in OreSystem.KEYS:
			o[k] = (float(o[k]) * m0 if k != "met" else nmet) / mp.mass_kg
		mp.thermal_energy_j = e * mp.mass_kg / m0
		ctx.sim.thermal.environment_energy_j += e - mp.thermal_energy_j
		mp.lithic["c"] = x
		return
	var was := mp.material_id
	var fe := mp.mass_kg * (1.0 - carbon(mp))
	var t := mp.temperature_k()
	var e0 := mp.thermal_energy_j
	mp.mass_kg = fe / (1.0 - x)
	AlloySystem.rebind(ctx, mp, {"fe": 1.0 - x, "c": x})
	mp.thermal_energy_j = mp.mass_kg * mp.material().enthalpy_from_temperature(t, 0.0)
	ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
	if was != mp.material_id:
		mp.add_history(ctx.now(), "%s wird %s (%.2f %% Kohlenstoff)" % [name_of(was), name_of(mp.material_id), x * 100.0])
		if mp.label.begins_with(name_of(was)):
			mp.label = name_of(mp.material_id) + mp.label.substr(name_of(was).length())
		elif mp.label.contains(" aus " + name_of(was)):
			mp.label = mp.label.replace(" aus " + name_of(was), " aus " + name_of(mp.material_id))


static func name_of(id: String) -> String:
	return str({"iron": "Eisen", "steel": "Stahl", "cast_iron": "Gusseisen", "bloom": "Luppe"}.get(id, id))


# ── Kohlenstoff ──────────────────────────────────

## Diffusionskoeffizient von Kohlenstoff in Austenit [m²/s].
static func diffusion(t: float) -> float:
	var cc := c("carbon")
	return float(cc.get("d_ref_m2_s", 1.5e-11)) * exp(-float(cc.get("q_j_mol", 148000.0)) / GAS_R * (1.0 / maxf(1.0, t) - 1.0 / float(cc.get("t_ref_k", 1200.0))))


## Annäherung an den Endwert in dt (Anteil 0..1) für ein Stück mit halber Dicke a.
static func diffused(t: float, a: float, hours: float, k: float = 1.0) -> float:
	return 1.0 - exp(-k * PI * PI * diffusion(t) * 3600.0 * hours / (4.0 * a * a))


## Sättigung unter Holzkohle; porös: im Schacht nimmt ein Eisenschwamm über 1.147 °C so viel auf, dass er schmilzt.
static func saturation(t: float, porous: bool) -> float:
	var cc := c("carbon")
	if porous and t >= float(cc.get("melt_k", 1420.0)):
		return float(cc.get("sat_melt", 0.045))
	return AlloySystem.curve(cc.get("sat", []), t)


## Holzkohle, in der das Stück liegt (im Tiegel oder in der Glut einer Brennstelle), sonst null.
static func bed(sys: SmeltSystem, mp: MaterialPiece) -> MaterialPiece:
	var cup := SmeltSystem.crucible_of(sys.ctx, mp)
	if cup != null:
		return SmeltSystem.charcoal_of(sys.ctx, cup.id)
	return sys._glow_near(mp)


static func kiln_of(ctx: LifeContext, mp: MaterialPiece) -> int:
	return int(ctx.kilns.shield_last.get(mp.id, 0)) if ctx.kilns != null else 0


static func air_on(ctx: LifeContext, kid: int) -> bool:
	return kid != 0 and ctx.kilns.kilns.has(kid) and str(ctx.kilns.kilns[kid]["air"]) != "" and ctx.now() < float(ctx.kilns.kilns[kid]["air_until"])


static func in_shaft(ctx: LifeContext, mp: MaterialPiece) -> bool:
	var kid := kiln_of(ctx, mp)
	return kid != 0 and ctx.kilns.kilns.has(kid) and str(ctx.kilns.kilns[kid]["kind"]) == "rennofen"


## Heiße Stücke der Eisenfamilie und Luppen: Härtung verschwindet, Anlassen, Kohlenstoff rein oder raus, Zunder, Aufschmelzen.
static func hot_step(sys: SmeltSystem, mp: MaterialPiece, dt: float) -> void:
	var ctx := sys.ctx
	var t := mp.temperature_k()
	if mp.role == "load":
		IronCraft.char_tongs(ctx, mp, dt)
	if mp.lithic.has("ht"):
		if t >= A1_K:
			mp.lithic.erase("ht")
			mp.add_history(ctx.now(), "durchgeglüht, Härtung ist weg")
			mp.visual_version += 1
		elif t >= float(c("hardening").get("temper_from_k", 400.0)):
			_temper(ctx, mp, t, OreSystem.hours(ctx, dt))
	var cc := c("carbon")
	if t < float(cc.get("from_k", 1000.0)):
		return
	var h := OreSystem.hours(ctx, dt)
	var cup := SmeltSystem.crucible_of(ctx, mp)
	var coal := bed(sys, mp)
	var kid := kiln_of(ctx, mp)
	var x := carbon(mp)
	if is_bloom(mp) and carbon(mp) >= 0.0214 and t >= _liquidus(ctx, carbon(mp)) + 5.0:
		_bloom_melts(sys, mp, cup)
		return
	if is_bloom(mp) and not bool(mp.lithic.get("worked", false)):          # frische Luppe: ein Schwamm, den das Ofengas durchdringt
		if coal != null:
			_carburize(sys, mp, coal, x, saturation(t, true), diffused(t, float(c("bloomery").get("half_m", 0.004)), h))
			if carbon(mp) >= 0.0214 and t >= _liquidus(ctx, carbon(mp)) + 5.0:
				_bloom_melts(sys, mp, cup)
		else:
			_scale(sys, mp, t, h)
		return
	# fertiges Eisen und gehämmerte, also dichte Luppen: nur in ruhiger Glut (ohne Gebläse) oder unter Holzkohle im Tiegel nimmt es Kohlenstoff auf; im Luftstrom verliert es ihn
	var liquid := mp.liquid_fraction() > 0.05
	if coal != null and (cup != null or not air_on(ctx, kid)):
		var was := x
		_carburize(sys, mp, coal, x, saturation(t, liquid), diffused(t, float(c("bloomery").get("half_m", 0.004)) if liquid else thickness(mp) * 0.5, h))
		if was < 0.002 and carbon(mp) >= 0.002:
			sys.book["steeled"] = int(sys.book.get("steeled", 0)) + 1
			sys._tell(mp, "iron_carburized", {"material": mp.material_id, "c": snappedf(carbon(mp), 0.0001)}, mp)
	else:
		_scale(sys, mp, t, h)
		if x > 0.0 and carbon(mp) > 0.0:
			var fining := liquid and air_on(ctx, kid)          # Frischen: Luft über der Schmelze, der Kohlenstoff muss nicht erst durch festes Eisen wandern
			var m1 := mp.mass_kg
			set_carbon(ctx, mp, carbon(mp) * (1.0 - diffused(t, float(c("bloomery").get("half_m", 0.004)) if fining else maxf(0.002, thickness(mp) * 0.5), h, float(cc.get("decarb", 0.3)) * (4.0 if fining else 1.0))))
			OreSystem.bk(ctx, "c_burned_kg", m1 - mp.mass_kg)


static func _carburize(sys: SmeltSystem, mp: MaterialPiece, coal: MaterialPiece, x: float, sat: float, share: float) -> void:
	if sat <= x or share <= 0.0:
		return
	var fe := mp.mass_kg * (1.0 if is_iron(mp) else OreSystem.frac(mp, "met")) * (1.0 - x)
	var nx := x + (sat - x) * share
	var dm := fe * (nx / (1.0 - nx) - x / (1.0 - x))
	if dm > coal.mass_kg * 0.9:
		dm = coal.mass_kg * 0.9
		var cs := fe * x / (1.0 - x) + dm
		nx = cs / (fe + cs)
	if dm <= 1e-12:
		return
	set_carbon(sys.ctx, mp, nx)
	sys._take_coal(coal, dm)
	OreSystem.bk(sys.ctx, "c_taken_kg", dm)


## Liquidus für einen Kohlenstoffgehalt [K].
static func _liquidus(_ctx: LifeContext, x: float) -> float:
	return AlloySystem.curve(AlloySystem.alloy_cfg("cast_iron" if x >= 0.0214 else "steel").get("liquidus", [[0.0, 1811.0]]), x)


## Zunder: glühendes Eisen an der Luft verliert Masse über seine Oberfläche (gebucht).
static func _scale(sys: SmeltSystem, mp: MaterialPiece, t: float, hours: float) -> void:
	var cc := c("carbon")
	var t0 := float(cc.get("scale_from_k", 1000.0))
	if t <= t0 or mp.container_id != 0:
		return
	var rate := float(cc.get("scale_kg_m2_h", 0.12)) * minf(3.0, (t - t0) / maxf(1.0, float(cc.get("scale_ref_k", 1300.0)) - t0))
	var dm := minf(mp.mass_kg * 0.2, rate * mp.surface_area_m2() * hours)
	if dm <= 1e-10:
		return
	var e0 := mp.thermal_energy_j
	mp.thermal_energy_j *= 1.0 - dm / mp.mass_kg
	mp.mass_kg -= dm
	sys.ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
	_shrink(mp)
	OreSystem.bk(sys.ctx, "scale_kg", dm)


## Maße der neuen Masse anpassen, ohne die Gestalt zu ändern (Darstellung nur bei merklicher Änderung neu).
static func _shrink(mp: MaterialPiece) -> void:
	var target := mp.mass_kg / mp.material().density
	var cur := mp.shape_volume_m3()
	if cur > 0.0 and target > 0.0 and not mp.shape in ["cup", "mold", "basket"]:
		mp.dims_m *= pow(target / cur, 1.0 / 3.0)
		mp.size_m = maxf(mp.dims_m.x, maxf(mp.dims_m.y, mp.dims_m.z))


# ── Luppe ────────────────────────────────────────

## Gibt das Erz kein Eisen mehr her? Das taube Gestein behält so viel Eisenoxid, wie die Schlacke bindet.
static func ore_done(mp: MaterialPiece, done_frac: float) -> bool:
	return OreSystem.frac(mp, "min") <= done_frac and OreSystem.frac(mp, "ox") <= maxf(done_frac, float(c("bloomery").get("slag_ox", 1.667)) * OreSystem.frac(mp, "gan"))


## Nach der Reduktion: Kohlenstoff in die Eisenkörner; sobald die Schlacke fließt, bleibt eine Luppe zurück.
static func after_reduction(sys: SmeltSystem, mp: MaterialPiece, cup: MaterialPiece, dt: float) -> void:
	var ctx := sys.ctx
	var bc := c("bloomery")
	var t := mp.temperature_k()
	if t < float(bc.get("slag_fluid_k", 1473.0)):
		return          # Eisenkörner im festen Gestein
	var kg := {}
	for k in OreSystem.KEYS:
		kg[k] = OreSystem.frac(mp, k) * mp.mass_kg
	var met := float(kg["met"])
	var slag := float(kg["gan"]) + float(kg["ox"]) + float(kg["min"])
	var by := int(ctx.kilns.loaded_by.get(mp.id, ctx.kilns.loaded_by.get(cup.id if cup != null else 0, 0))) if ctx.kilns != null else 0
	if met < float(bc.get("bloom_min_kg", 0.015)):
		_all_slag(sys, mp, cup, kg)
		return
	var sin := float(bc.get("slag_in", 0.25))
	var keep := minf(slag, met * sin / (1.0 - sin))
	var rest := slag - keep
	var e0 := mp.thermal_energy_j
	var m0 := mp.mass_kg
	if rest > 1e-4:
		var s := _new_slag(ctx, rest, t, mp.position + Vector3(0.12, 0.0, 0.1), mp.id, cup)
		sys.book["slag_kg"] = float(sys.book["slag_kg"]) + rest
		ctx.sim.thermal.environment_energy_j += e0 * rest / m0 - s.thermal_energy_j
		mp.thermal_energy_j = e0 * (1.0 - rest / m0)
	mp.mass_kg = met + keep
	LimeSystem._convert(ctx, mp, "bloom", "Luppe", t)
	mp.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": 0.0, "met": met / mp.mass_kg, "gan": 1.0 - met / mp.mass_kg}
	mp.lithic["c"] = snappedf(float(mp.lithic.get("c", 0.0)), 1e-9)
	mp.lithic.erase("grain_mm")
	mp.shape = "lump"
	mp.dims_m = Vector3(0.04, 0.04, 0.04)
	mp.rescale_to_mass()
	mp.origin = "luppe:#%d" % mp.id
	mp.damage = 0.0
	mp.visual_version += 1
	sys.book["blooms"] = int(sys.book.get("blooms", 0)) + 1
	sys.book["metal_kg"] = float(sys.book["metal_kg"]) + met
	sys.book["smelts"] = int(sys.book["smelts"]) + 1
	mp.add_history(ctx.now(), "Luppe aus dem Rennofen: %.0f g Eisen, %.0f g Schlacke darin" % [met * 1000.0, keep * 1000.0])
	_grow_together(sys, mp)
	sys._tell(mp, "bloom_made", {"kg": snappedf(mp.mass_kg, 0.0001), "iron_kg": snappedf(OreSystem.frac(mp, "met") * mp.mass_kg, 0.0001), "slag_kg": snappedf(rest, 0.0001)}, mp, by)


static func _new_slag(ctx: LifeContext, kg: float, t: float, pos: Vector3, from_id: int, cup: MaterialPiece) -> MaterialPiece:
	var s := OreSystem.new_metal(ctx, "slag", kg, t, pos if cup == null else cup.position, "Eisenschlacke", "schlacke:iron_ore")
	s.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": 0.0, "met": 0.0, "gan": 1.0}
	s.lithic["grain_mm"] = 40.0
	s.parent_ids = [from_id]
	if cup != null:
		s.container_id = cup.id
	return s


## Zu armes Erz: alles wird Schlacke.
static func _all_slag(sys: SmeltSystem, mp: MaterialPiece, cup: MaterialPiece, kg: Dictionary) -> void:
	var met := float(kg["met"])
	var tot := mp.mass_kg
	LimeSystem._convert(sys.ctx, mp, "slag", "Eisenschlacke")
	mp.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": 0.0, "met": met / tot, "gan": 1.0 - met / tot}
	mp.lithic["grain_mm"] = 40.0
	mp.lithic.erase("c")
	mp.origin = "schlacke:iron_ore"
	mp.add_history(sys.ctx.now(), "zu wenig Eisen für eine Luppe (%.0f g)" % (met * 1000.0))
	mp.visual_version += 1
	sys.book["slag_kg"] = float(sys.book["slag_kg"]) + tot
	sys.book["smelts"] = int(sys.book["smelts"]) + 1
	if cup == null:
		sys._tell(mp, "bloom_failed", {"kg": snappedf(met, 0.0001)}, mp)


## Luppen in derselben Glut wachsen zusammen, solange die Schlacke fließt.
static func _grow_together(sys: SmeltSystem, mp: MaterialPiece) -> void:
	var ctx := sys.ctx
	var kid := kiln_of(ctx, mp)
	if kid == 0:
		return
	for id in SaveManager.sorted_keys(ctx.material_pieces):
		var o: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if o == null or o == mp or not is_bloom(o) or o.container_id != mp.container_id or kiln_of(ctx, o) != kid or o.temperature_k() < float(c("bloomery").get("slag_fluid_k", 1473.0)) \
				or ctx.distance_xz(o.position, mp.position) > float(c("bloomery").get("grow_r_m", 0.6)):
			continue
		absorb(ctx, mp, o)


## b geht in a auf (gleiche Art: zwei Luppen oder zwei Eisenstücke). Massen, Wärme und Kohlenstoff addieren sich.
static func absorb(ctx: LifeContext, a: MaterialPiece, b: MaterialPiece) -> void:
	if is_bloom(a):
		var ma := OreSystem.frac(a, "met") * a.mass_kg
		var mb := OreSystem.frac(b, "met") * b.mass_kg
		var x := (carbon(a) * ma + carbon(b) * mb) / maxf(1e-9, ma + mb)
		var m := a.mass_kg + b.mass_kg
		a.lithic["ore"]["met"] = (ma + mb) / m
		a.lithic["ore"]["gan"] = 1.0 - (ma + mb) / m
		a.lithic["c"] = snappedf(x, 1e-9)
		a.mass_kg = m
		a.thermal_energy_j += b.thermal_energy_j
	else:
		var fa := a.mass_kg * (1.0 - carbon(a))
		var fb := b.mass_kg * (1.0 - carbon(b))
		var cs := a.mass_kg * carbon(a) + b.mass_kg * carbon(b)
		var e := a.thermal_energy_j + b.thermal_energy_j
		a.mass_kg += b.mass_kg
		AlloySystem.rebind(ctx, a, {"fe": (fa + fb) / (fa + fb + cs), "c": cs / (fa + fb + cs)})
		a.thermal_energy_j = e
		a.lithic["layers"] = int(a.lithic.get("layers", 1)) + int(b.lithic.get("layers", 1))
	a.damage = clampf((a.damage + b.damage) * 0.5, 0.0, 0.95)
	a.parent_ids.append(b.id)
	StorageSystem.forget_piece(ctx, b.id)
	StructureSystem.forget_piece(ctx, b.id)
	ConstructionSystem.remove_piece(ctx, b.id)
	a.rescale_to_mass()
	a.visual_version += 1


## Zu lange geblasen: Die Luppe hat so viel Kohlenstoff, dass sie schmilzt – Gusseisen; die Schlacke schwimmt ab.
static func _bloom_melts(sys: SmeltSystem, mp: MaterialPiece, cup: MaterialPiece) -> void:
	var ctx := sys.ctx
	var x := carbon(mp)
	var t := mp.temperature_k()
	var met := OreSystem.frac(mp, "met") * mp.mass_kg
	var slag := mp.mass_kg - met
	var e0 := mp.thermal_energy_j
	if slag > 1e-4:
		var s := _new_slag(ctx, slag, t, mp.position + Vector3(0.1, 0.0, -0.1), mp.id, cup)
		sys.book["slag_kg"] = float(sys.book["slag_kg"]) + slag
		e0 -= s.thermal_energy_j
	mp.mass_kg = met
	mp.lithic.erase("ore")
	mp.lithic.erase("c")
	mp.lithic.erase("worked")
	AlloySystem.rebind(ctx, mp, {"fe": 1.0 - x, "c": x})
	mp.thermal_energy_j = mp.mass_kg * mp.material().enthalpy_from_temperature(t, 1.0)
	ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
	mp.label = name_of(mp.material_id)
	mp.shape = "lump"
	mp.dims_m = Vector3(0.03, 0.03, 0.03)
	mp.rescale_to_mass()
	if cup != null:
		ctx.sim.thermal.add_contact_g(mp, cup, float(ctx.tc("heater").get("container_sample_conductance_w_k", 3.0)), "Tiegel↔Gusseisen", true)
	mp.add_history(ctx.now(), "geschmolzen: %.1f %% Kohlenstoff" % (x * 100.0))
	mp.visual_version += 1
	sys._tell(mp, "metal_smelted", {"metal": mp.material_id, "ore": "iron_ore", "kg": snappedf(mp.mass_kg, 0.0001)}, mp)


# ── Schmieden ────────────────────────────────────

## Wirkung des Untergrunds 0..1: Fels, schwerer Stein oder Eisenblock unter dem Stück = ganz, sonst soft_ground.
static func anvil_factor(ctx: LifeContext, mp: MaterialPiece) -> float:
	return 1.0 if anvil_of(ctx, mp) != 0 else float(c("forging").get("soft_ground", 0.5))


## Amboss unter dem Stück: Stück-ID, −1 = gewachsener Fels, 0 = keiner.
static func anvil_of(ctx: LifeContext, mp: MaterialPiece) -> int:
	var fc := c("forging")
	var r := float(fc.get("anvil_r_m", 0.3))
	for id in ctx.material_pieces:
		var o: MaterialPiece = ctx.material_pieces[id]
		if o != mp and is_anvil(o) and o.carrier_id == 0 and absf(o.position.x - mp.position.x) <= r and absf(o.position.z - mp.position.z) <= r and absf(o.position.y - mp.position.y) < 0.6:
			return o.id
	if ctx.terrain != null:
		var cell: Vector3i = ctx.terrain.world_to_cell(mp.position)
		var m := ctx.sim.materials.get_material(ctx.terrain.material_at(Vector3i(cell.x, ctx.terrain.surface_height(cell.x, cell.z) - 1, cell.z)))
		if m != null and m.w("hardness", 0.0) >= 5.0:
			return -1
	return 0


static func is_anvil(o: MaterialPiece) -> bool:
	return o.mass_kg >= float(c("forging").get("anvil_kg", 1.5)) and o.assembly_id == 0 and o.container_id == 0 and o.shape in ["lump", "block", "ingot"] and o.material_id in ["stone", "limestone", "deepstone", "blackstone", "flint", "iron", "steel", "cast_iron", "bronze", "ore_rock"]


static func bloom_min_k() -> float:
	return float(c("forging").get("bloom_min_k", 1100.0))


## Ein Schlag auf eine Luppe. Glühend: Schlacke quillt heraus und das Eisen wird dicht; zu kalt: sie zerbröselt.
static func strike_bloom(ctx: LifeContext, mp: MaterialPiece, work_j: float) -> Dictionary:
	var fc := c("forging")
	var t := mp.temperature_k()
	var w := work_j * anvil_factor(ctx, mp)
	var t0 := float(fc.get("bloom_min_k", 1100.0))
	if t < t0:
		mp.damage = minf(1.0, mp.damage + w / (mp.mass_kg * mp.material().toughness_j_kg))
		mp.visual_version += 1
		if mp.damage >= 1.0:
			return MaterialProcessSystem.fracture_piece(ctx, mp)
		return {"ok": true, "kind": "damaged", "d_strain": 0.0, "damage": mp.damage, "message": "die Luppe ist zu kalt und bröckelt (%.0f °C)" % (t - 273.15)}
	var de := minf(MaterialProcessSystem.MAX_STRAIN_PER_STRIKE, w / (hot_stress_pa(ctx, t) * float(fc.get("porous", 0.6)) * mp.volume_m3()))
	var sq: Array = fc.get("squeeze", [2.0, 4.0])
	var k := lerpf(float(sq[0]), float(sq[1]), clampf((t - t0) / maxf(1.0, float(c("bloomery").get("slag_fluid_k", 1473.0)) - t0), 0.0, 1.0))
	var gan := OreSystem.frac(mp, "gan")
	var met := OreSystem.frac(mp, "met") * mp.mass_kg
	var slag := gan * mp.mass_kg
	var out := slag * (1.0 - exp(-k * de))
	var e0 := mp.thermal_energy_j
	mp.thermal_energy_j *= 1.0 - out / mp.mass_kg
	ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
	mp.mass_kg -= out
	OreSystem.bk(ctx, "forge_slag_kg", out)
	mp.lithic["ore"]["met"] = met / mp.mass_kg
	mp.lithic["ore"]["gan"] = 1.0 - met / mp.mass_kg
	mp.lithic["worked"] = true          # die Poren sind zu: im Schmiedefeuer nimmt sie keinen Kohlenstoff mehr auf wie ein Schwamm
	mp.rescale_to_mass()
	mp.damage = maxf(0.0, mp.damage - de * 0.5)
	mp.visual_version += 1
	if OreSystem.frac(mp, "gan") <= float(fc.get("done_slag", 0.03)):
		_to_iron(ctx, mp)
		return {"ok": true, "kind": "deformed", "d_strain": de, "damage": mp.damage, "message": "ausgeschmiedet: %s, %.0f g" % [mp.material().display_name, mp.mass_kg * 1000.0]}
	return {"ok": true, "kind": "deformed", "d_strain": de, "damage": mp.damage, "message": "Schlacke spritzt heraus (noch %.0f %%)" % (OreSystem.frac(mp, "gan") * 100.0)}


## Fließspannung von heißem Eisen [Pa] (für Luppen; fertige Stücke rechnen mit ihrem eigenen Stoff).
static func hot_stress_pa(ctx: LifeContext, t: float) -> float:
	var m := ctx.sim.materials.get_material("iron")
	return m.w("flow_stress_mpa", 160.0) * 1.0e6 * clampf(1.0 - (t - 293.15) / (m.melting_point - 293.15), m.w("hot_softening_min", 0.08), 1.0)


static func _to_iron(ctx: LifeContext, mp: MaterialPiece) -> void:
	var x := carbon(mp)
	var t := mp.temperature_k()
	var met := OreSystem.frac(mp, "met") * mp.mass_kg
	OreSystem.bk(ctx, "forge_slag_kg", mp.mass_kg - met)
	var e0 := mp.thermal_energy_j
	mp.mass_kg = met
	mp.lithic.erase("ore")
	mp.lithic.erase("c")
	mp.lithic.erase("worked")
	AlloySystem.rebind(ctx, mp, {"fe": 1.0 - x, "c": x})
	mp.thermal_energy_j = mp.mass_kg * mp.material().enthalpy_from_temperature(t, 0.0)
	ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
	mp.label = name_of(mp.material_id)
	mp.origin = "ausgeschmiedet:#%d" % mp.id
	mp.strain = 0.0
	mp.shape = "ingot"
	mp.dims_m = Vector3(0.08, 0.02, 0.03)
	mp.rescale_to_mass()
	mp.add_history(ctx.now(), "Luppe ausgeschmiedet: %.0f g, %.2f %% Kohlenstoff" % [mp.mass_kg * 1000.0, x * 100.0])
	ctx.publish({"type": "bloom_forged", "actor": mp.reserved_by, "target": mp.id, "position": mp.position,
		"consequences": {"material": mp.material_id, "kg": snappedf(mp.mass_kg, 0.0001), "c": snappedf(x, 0.0001)}, "visibility_m": 8.0})


# ── Härten und Anlassen ──────────────────────────

## Vickershärte nach Kohlenstoffgehalt, Härtung und Anlassen.
static func hv(mp: MaterialPiece) -> float:
	var x := carbon(mp)
	var ac := AlloySystem.alloy_cfg("cast_iron" if mp.material_id == "cast_iron" else "steel")
	var soft := AlloySystem.curve(ac.get("hv", [[0.0, 61.0]]), x)
	var ht: Dictionary = mp.lithic.get("ht", {})
	if ht.is_empty():
		return soft
	var hard := AlloySystem.curve(AlloySystem.alloy_cfg("steel").get("hv_mart", [[0.0, 61.0]]), x)
	return soft + maxf(0.0, hard - soft) * float(ht["m"]) * AlloySystem.curve(c("hardening").get("keep", [[0.0, 1.0]]), float(ht["p"]))


## Sprödigkeit 0..1: gehärtet und nicht angelassen; steigt mit dem Kohlenstoff.
static func brittle(mp: MaterialPiece) -> float:
	if mp == null or not mp.lithic.has("ht"):
		return 1.0 if mp != null and mp.material_id == "cast_iron" else 0.0
	var ht: Dictionary = mp.lithic["ht"]
	return float(ht["m"]) * (1.0 - AlloySystem.curve(c("hardening").get("tough", [[0.0, 0.0]]), float(ht["p"]))) * clampf((carbon(mp) - 0.002) / 0.004, 0.0, 1.0)


## Glühendes Stück ins Wasser: Wärme ans Wasser, Stahl wird hart. Rückgabe {"ok", "hard" 0..1, "hv", "message"}.
static func quench(ctx: LifeContext, mp: MaterialPiece) -> Dictionary:
	var hc := c("hardening")
	var t := mp.temperature_k()
	var tw := ctx.sim.thermal.ambient_temperature_k
	if t < tw + 20.0:
		return {"ok": false, "message": "das Stück ist schon kalt"}
	var x := carbon(mp) if is_iron(mp) else 0.0
	var was_solid := mp.liquid_fraction() <= 0.0
	if not was_solid:
		return {"ok": false, "code": "liquid", "message": "flüssiges Metall gehört nicht ins Wasser"}
	var e1 := mp.mass_kg * mp.material().enthalpy_from_temperature(tw, 0.0)
	var q := mp.thermal_energy_j - e1
	mp.thermal_energy_j = e1
	ctx.sim.thermal.environment_energy_j += q
	OreSystem.bk(ctx, "quench_j", q)
	var m := 0.0
	if mp.material_id == "steel" and x >= float(hc.get("min_c", 0.002)) and t >= AlloySystem.curve(hc.get("from", [[0.0, 1185.0]]), x):
		var d := thickness(mp) * 1000.0
		var full := float(hc.get("full_mm", 8.0))
		m = clampf(1.0 - (d - full) / maxf(1.0, float(hc.get("none_mm", 25.0)) - full), 0.0, 1.0)
	mp.lithic.erase("ht")
	mp.strain = 0.0 if t >= A1_K else mp.strain
	if m > 0.02:
		mp.lithic["ht"] = {"m": snappedf(m, 1e-4), "p": 0.0}
		var over := maxf(0.0, x - float(hc.get("crack_c", 0.007))) / 0.007 + maxf(0.0, t - float(hc.get("hot_k", 1200.0))) / 400.0
		mp.damage = clampf(mp.damage + float(hc.get("crack_k", 0.35)) * over * m, 0.0, 1.0)
	elif mp.material_id == "cast_iron":
		mp.damage = clampf(mp.damage + 0.5, 0.0, 1.0)
	mp.visual_version += 1
	var res := {"ok": true, "hard": m, "hv": hv(mp) if is_iron(mp) else 0.0, "steam_kg": q / float(hc.get("steam_j_kg", 2.6e6)), "damage": mp.damage}
	if mp.damage >= 1.0:
		var fr := MaterialProcessSystem.fracture_piece(ctx, mp)
		res["cracked"] = fr.get("fragment_ids", [])
		res["message"] = "beim Abschrecken zersprungen"
		return res
	mp.add_history(ctx.now(), "abgeschreckt aus %.0f °C: %s" % [t - 273.15, "gehärtet auf %.0f HV" % hv(mp) if m > 0.02 else "bleibt weich"])
	res["message"] = "abgeschreckt: %s%s" % ["hart (%.0f HV)" % hv(mp) if m > 0.02 else "bleibt weich", ", Härterisse" if mp.damage > 0.3 else ""]
	return res


## Anlassen: P = T · (20 + log10 t); wechselnde Temperaturen zählen mit der gleichwertigen Zeit weiter.
static func _temper(ctx: LifeContext, mp: MaterialPiece, t: float, hours: float) -> void:
	var ht: Dictionary = mp.lithic["ht"]
	var p := float(ht["p"])
	var t0 := pow(10.0, p / t - 20.0) if p > 0.0 else 0.0
	var np := t * (20.0 + log(maxf(1e-9, t0 + hours)) / log(10.0))
	if np <= p:
		return
	var hc := c("hardening")
	var k0 := AlloySystem.curve(hc.get("tough", [[0.0, 0.0]]), p)
	ht["p"] = snappedf(np, 0.001)
	if k0 < 0.6 and AlloySystem.curve(hc.get("tough", [[0.0, 0.0]]), np) >= 0.6:
		mp.add_history(ctx.now(), "angelassen: %.0f HV, zäh" % hv(mp))
		var asm: Assembly = ctx.assemblies.get(mp.assembly_id, null)          # wer es in der Zange über die Glut hält, sonst wer es ins Feuer gelegt hat
		ctx.publish({"type": "steel_tempered", "actor": asm.carrier_id if asm != null and asm.carrier_id != 0 else (int(ctx.kilns.loaded_by.get(mp.id, 0)) if ctx.kilns != null else 0), "target": mp.id, "position": mp.position,
			"consequences": {"material": "steel", "hv": snappedf(hv(mp), 1.0)}, "visibility_m": 5.0})


# ── Rost ─────────────────────────────────────────

## Eisen und Stahl im Nassen verlieren langsam Masse (gebucht), Schneiden werden stumpf.
static func rust_step(sys: SmeltSystem, dt: float) -> void:
	var ctx := sys.ctx
	var rc := c("rust")
	if rc.is_empty():
		return
	var years := OreSystem.hours(ctx, dt) / 24.0 / float(maxi(1, ctx.day_night.calendar.days_per_year()) if ctx.day_night != null and ctx.day_night.calendar != null else 32)
	for id in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[id]
		if not mp.material_id in FAMILY or mp.temperature_k() > 373.0:
			continue
		var mm := float(rc.get("mm_per_year", 0.15)) * wetness(ctx, mp) * years * (0.5 if mp.material_id == "cast_iron" else 1.0)
		var dm := minf(mp.mass_kg * 0.05, mm * 0.001 * mp.surface_area_m2() * mp.material().density)
		if dm <= 1e-12:
			continue
		var e0 := mp.thermal_energy_j
		mp.thermal_energy_j *= 1.0 - dm / mp.mass_kg
		mp.mass_kg -= dm
		ctx.sim.thermal.environment_energy_j += e0 - mp.thermal_energy_j
		_shrink(mp)
		OreSystem.bk(ctx, "rust_kg", dm)
		mp.lithic["rust_mm"] = float(mp.lithic.get("rust_mm", 0.0)) + mm
		if not (mp.lithic.get("edges", []) as Array).is_empty() or float(mp.lithic.get("tip_deg", 0.0)) > 0.0:
			mp.wear = minf(0.95, mp.wear + mm * float(rc.get("edge", 3.0)))


## Wie nass liegt das Stück? 0..1 nach rust.wet.
static func wetness(ctx: LifeContext, mp: MaterialPiece) -> float:
	var w: Dictionary = c("rust").get("wet", {})
	if ctx.fire != null and mp.carrier_id == 0 and mp.assembly_id == 0 and ctx.fire.under_water(mp.position):
		return float(w.get("water", 1.0))
	if ctx.climate != null and ctx.climate.enabled and float(ctx.climate.weather.rain_mm_h) > 0.1 and mp.container_id == 0 and not BuildingSystem.covered(ctx, mp.position):
		return float(w.get("rain", 1.0))
	if mp.is_free() and mp.storage_id == 0 and ctx.climate != null and ctx.climate.enabled and ctx.nav != null:
		var col := ctx.nav.world_to_col(mp.position)
		if float(ctx.climate.hydro.soil_fraction_at(col.x, col.y)) >= float(c("rust").get("moist_from", 0.6)):
			return float(w.get("ground", 0.15))
	return float(w.get("dry", 0.01))


static func text(mp: MaterialPiece) -> String:
	if is_bloom(mp):
		return "Luppe: Eisen %.0f %%, Schlacke %.0f %%, Kohlenstoff %.2f %%" % [OreSystem.frac(mp, "met") * 100.0, OreSystem.frac(mp, "gan") * 100.0, carbon(mp) * 100.0]
	if not is_iron(mp):
		return ""
	var ht: Dictionary = mp.lithic.get("ht", {})
	return "%s, %.2f %% Kohlenstoff, %.0f HV%s" % [name_of(mp.material_id), carbon(mp) * 100.0, hv(mp), "" if ht.is_empty() else (", gehärtet und angelassen" if AlloySystem.curve(c("hardening").get("tough", [[0.0, 0.0]]), float(ht["p"])) >= 0.6 else ", gehärtet, spröde")]
