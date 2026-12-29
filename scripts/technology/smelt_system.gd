class_name SmeltSystem
extends RefCounted
## Alpha 1.15 (Plan V8–V12): Verhütten, Zementation, Mischen und Weichglühen – das laufende System des Moduls
## „technology.metallurgy“ (ctx.metallurgy). Je Schritt (smelting.step_s):
##   Rösten/Glühen (OreSystem.calcine_step) → Reduktion mit Holzkohle (im Tiegel oder offen in der Glut) → Trennen von Metall und
##   Schlacke → Mischen flüssiger Metalle im selben Behälter (AlloySystem.mix) → Weichglühen kalt verformter Metalle.
## Alles rechnet mit der eigenen Temperatur der Stücke; Wärme kommt nur aus Brennstelle, Feuer oder Reaktion. Stoffbilanz:
## Oxid + Kohlenstoff = Metall + CO₂ (Massenverhältnisse aus den Molmassen); Reaktionswärme steht in der Wärmebilanz
## (KilnSystem._sync_store addiert book["reaction_j"]).

const ZN_COND_J_KG := 1.9945e6    # Kondensationswärme des Zinkdampfs beim Aufnehmen: 130,4 kJ/mol ÷ 0,06538 kg/mol

var ctx: LifeContext
var book := {"crush_j": 0.0, "tailings_kg": 0.0, "prills_kg": 0.0, "co2_kg": 0.0, "h2o_kg": 0.0, "so2_kg": 0.0, "o2_kg": 0.0, "carbon_kg": 0.0,
	"reaction_j": 0.0, "metal_kg": 0.0, "slag_kg": 0.0, "flux_kg": 0.0, "zn_lost_kg": 0.0, "smelts": 0, "alloys": 0, "casts": 0, "anneals": 0}
var _acc: float = 0.0
var _rust_acc: float = 0.0         # Alpha 1.19
var _rel: Dictionary = {}          # Material-IDs, die hier zählen
var _present: bool = false         # gibt es Erz, Schlacke oder gegossene Köpfe? (für das Verhalten; je Schritt neu)


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx
	_rel.clear()
	for k in OreSystem.ores():
		if typeof(OreSystem.ores()[k]) == TYPE_DICTIONARY:
			_rel[str(OreSystem.ores()[k]["material"])] = "erz"
			_rel[str(OreSystem.ores()[k]["oxide_material"])] = "erz"
	for e in AlloySystem.ELEMENTS:
		var m := str((AlloySystem.section("elements").get(e, {}) as Dictionary).get("material", ""))
		if m != "":
			_rel[m] = "metall"
	for a in AlloySystem.ALLOYS:
		_rel[a] = "metall"
	_rel["charcoal"] = "kohle"
	_rel["bloom"] = "luppe"          # Alpha 1.19


func active() -> bool:
	for k in book:
		if float(book[k]) != 0.0:
			return true
	return false


## Gibt es Erz, Schlacke oder einen gegossenen Kopf in der Welt? Sonst fragt das Verhalten nichts ab (Lichtung: nie).
func has_ore_or_metal() -> bool:
	return _present


static func c(k: String) -> Dictionary:
	return AlloySystem.section(k)


# ── Behälter ─────────────────────────────────────

## Behälter (Tiegel) eines Stücks oder null.
static func crucible_of(ctx: LifeContext, mp: MaterialPiece) -> MaterialPiece:
	if mp == null or mp.container_id == 0:
		return null
	var cup: MaterialPiece = ctx.material_pieces.get(mp.container_id, null)
	return cup if cup != null and cup.shape == "cup" else null


static func in_crucible(ctx: LifeContext, mp: MaterialPiece) -> bool:
	return crucible_of(ctx, mp) != null


static func charcoal_of(ctx: LifeContext, container_id: int) -> MaterialPiece:
	var best: MaterialPiece = null
	for p in ConstructionSystem.contents_of(ctx, container_id):
		var mp := p as MaterialPiece
		if mp.material_id == "charcoal" and mp.mass_kg > 1e-5 and (best == null or mp.id < best.id):
			best = mp
	return best


## Tiegel mit einem Deckel verschließen (Fuge mit Lehm verstrichen): der Deckel wird Teil des Tiegels, bis er abgenommen wird.
static func cover(ctx: LifeContext, cr: Creature, cup: MaterialPiece, lid: MaterialPiece) -> Dictionary:
	if cup == null or cup.shape != "cup" or not ClaySystem.is_body(cup) or float(cup.lithic.get("fired", 0.0)) < 1.0:
		return {"ok": false, "message": "kein gebrannter Tiegel"}
	if cup.lithic.has("lid"):
		return {"ok": false, "message": "der Tiegel ist schon verschlossen"}
	if lid == null or str(lid.lithic.get("product", "")) != "deckel" or float(lid.lithic.get("fired", 0.0)) < 1.0:
		return {"ok": false, "message": "kein gebrannter Deckel"}
	var rec := {"mass_kg": lid.mass_kg, "lithic": lid.lithic.duplicate(true), "dims": [lid.dims_m.x, lid.dims_m.y, lid.dims_m.z], "label": lid.label}
	cup.lithic["lid"] = rec
	cup.mass_kg += lid.mass_kg
	cup.thermal_energy_j += lid.thermal_energy_j
	cup.lithic["dry_kg"] = float(cup.lithic.get("dry_kg", 0.0)) + float(lid.lithic.get("dry_kg", lid.mass_kg))
	if cr.held_object_id == lid.id:
		cr.held_object_id = 0
		cr.hold_mode = ""
		cr.hold_side = ""
	StorageSystem.forget_piece(ctx, lid.id)
	ConstructionSystem.remove_piece(ctx, lid.id)
	cup.add_history(ctx.now(), "mit Deckel verschlossen, Fuge mit Lehm verstrichen")
	cup.visual_version += 1
	return {"ok": true, "message": "Tiegel #%d verschlossen" % cup.id}


static func uncover(ctx: LifeContext, cr: Creature, cup: MaterialPiece) -> Dictionary:
	if cup == null or not cup.lithic.has("lid"):
		return {"ok": false, "message": "kein Deckel darauf"}
	var rec: Dictionary = cup.lithic["lid"]
	var kg := float(rec["mass_kg"])
	var share := kg / cup.mass_kg
	var p := MaterialPiece.new()
	p.bind_material(cup.material())
	p.material_id = cup.material_id
	p.mass_kg = kg
	p.thermal_energy_j = cup.thermal_energy_j * share
	p.shape = "block"
	p.dims_m = Vector3(float(rec["dims"][0]), float(rec["dims"][1]), float(rec["dims"][2]))
	p.size_m = maxf(p.dims_m.x, p.dims_m.z)
	p.lithic = (rec["lithic"] as Dictionary).duplicate(true)
	p.label = str(rec["label"])
	p.origin = "deckel:#%d" % cup.id
	p.position = (cr.position if cr != null else cup.position) + Vector3(0.2, 0.0, 0.0)
	cup.thermal_energy_j -= p.thermal_energy_j
	cup.mass_kg -= kg
	cup.lithic["dry_kg"] = float(cup.lithic.get("dry_kg", 0.0)) - float(p.lithic.get("dry_kg", kg))
	cup.lithic.erase("lid")
	ConstructionSystem.add_piece(ctx, p)
	cup.visual_version += 1
	return {"ok": true, "id": p.id, "message": "Deckel abgenommen"}


# ── Takt ─────────────────────────────────────────

func tick(dt: float) -> void:
	_acc += dt
	if _acc < float(c("smelting").get("step_s", 1.0)):
		return
	var d := _acc
	_acc = 0.0
	var ores: Array = []
	var metals := {}          # Behälter -> [Metallstücke]
	var work_hot: Array = []
	var iron_hot: Array = []          # Alpha 1.19: heiße Luppen und Eisenstücke
	_present = false
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		var r := str(_rel.get(mp.material_id, ""))
		if not _present and (r in ["erz", "luppe"] or mp.material_id == "slag" or (r == "metall" and (mp.lithic.has("socket") or mp.material_id in IronSystem.FAMILY))):
			_present = true
		if r == "" or r == "kohle":
			continue
		if r == "luppe" or mp.material_id in IronSystem.FAMILY and mp.temperature_k() > 390.0:
			iron_hot.append(int(mid))
		if r == "luppe":
			continue
		if r == "erz":
			if mp.lithic.has("ore") and mp.temperature_k() > 550.0:
				ores.append(int(mid))
		else:
			if mp.container_id != 0:
				if not metals.has(mp.container_id):
					metals[mp.container_id] = []
				(metals[mp.container_id] as Array).append(int(mid))
			if mp.strain > 0.0 and mp.temperature_k() > 400.0:
				work_hot.append(int(mid))
	ores.sort()
	for oid in ores:
		var ore: MaterialPiece = ctx.material_pieces.get(oid, null)
		if ore != null:
			OreSystem.calcine_step(ctx, ore, d)
			_reduce_step(ore, d)
	var cids: Array = metals.keys()
	cids.sort()
	for cid in cids:
		_mix_step(int(cid))
	iron_hot.sort()
	for iid in iron_hot:
		var im: MaterialPiece = ctx.material_pieces.get(iid, null)
		if im != null:
			IronSystem.hot_step(self, im, d)
	work_hot.sort()
	for wid in work_hot:
		anneal_step(ctx.material_pieces.get(wid, null), d)
	if active():
		MetalCraft.check_solder(ctx)
	_rust_acc += d
	if _rust_acc >= float(c("rust").get("step_s", 60.0)):
		IronSystem.rust_step(self, _rust_acc)
		_rust_acc = 0.0
	if (not ores.is_empty() or not iron_hot.is_empty()) and ctx.kilns != null:
		ctx.kilns._sync_store()   # Reaktionswärme dieses Schritts in die Wärmebilanz


# ── Reduktion ────────────────────────────────────

func _reduce_step(mp: MaterialPiece, dt: float) -> void:
	if not OreSystem.is_ore(mp):
		return
	var sc := c("smelting")
	var oc := OreSystem.ocfg(OreSystem.kind_of(mp))
	var rc: Dictionary = oc.get("red", {})
	if rc.is_empty():
		return
	var t := mp.temperature_k()
	var ox := OreSystem.frac(mp, "ox")
	var cup := crucible_of(ctx, mp)
	var iron := bool(oc.get("bloom", false))          # Alpha 1.19: Eisen bleibt fest; das taube Gestein behält einen Teil des Oxids
	var done := float(sc.get("done_frac", 0.02))
	if ox > 1e-6 and t >= float(rc["t_k"]) and not (iron and IronSystem.ore_done(mp, done)):
		var coal: MaterialPiece = null
		var open := cup == null
		if not open:
			coal = charcoal_of(ctx, cup.id)
		else:
			coal = _glow_near(mp)
		if coal != null:
			OreSystem.leave_earth(ctx, mp)
			var rate := minf(float(sc.get("rate_cap", 1.5)), float(rc["per_h"]) * (t - float(rc["t_k"])) / 100.0)
			rate *= 1.0 / (1.0 + float(mp.lithic.get("grain_mm", 10.0)) / float(sc.get("grain_mm", 10.0)))
			var shaft := open and IronSystem.in_shaft(ctx, mp)
			if open:
				rate *= float(sc.get("open_rate", 0.5)) if not shaft else float(c("bloomery").get("shaft_rate", 1.0))
			var m := mp.mass_kg
			var dox := minf(ox * m, maxf(ox * m * rate * OreSystem.hours(ctx, dt), 1e-7))
			dox = minf(dox, coal.mass_kg / float(rc["c"]))
			var dh := float(rc["dh"])
			if dh > 0.0:
				dox = minf(dox, maxf(0.0, mp.thermal_energy_j - m * mp.material().enthalpy_from_temperature(float(rc["t_k"]), 0.0)) / dh)
			if dox > 1e-10:
				var kg := {}
				for k in OreSystem.KEYS:
					kg[k] = OreSystem.frac(mp, k) * m
				var back := dox * (float(sc.get("open_loss", 0.25)) if not shaft else float(c("bloomery").get("shaft_loss", 0.05))) if open else 0.0
				var met_kg := dox * float(rc["met"])
				kg["ox"] = float(kg["ox"]) - dox + back
				if str(oc["metal"]) == "zn":
					_zinc(mp, cup, met_kg)
				else:
					kg["met"] = float(kg["met"]) + met_kg - back * float(rc["met"])
				_take_coal(coal, dox * float(rc["c"]))
				OreSystem.bk(ctx, "co2_kg", dox * float(rc["co2"]))
				OreSystem.bk(ctx, "carbon_kg", dox * float(rc["c"]))
				if back > 0.0:
					OreSystem.bk(ctx, "o2_kg", back * (1.0 - float(rc["met"])))
				OreSystem._react(ctx, mp, kg, (dox - back) * dh)
	if iron:
		if IronSystem.ore_done(mp, done):
			IronSystem.after_reduction(self, mp, cup, dt)
	elif OreSystem.frac(mp, "ox") + OreSystem.frac(mp, "min") <= done:
		_separate(mp, cup, oc)


## Glühende Holzkohle um ein offen liegendes Erz in einer Brennstelle (Rennfeuer).
func _glow_near(mp: MaterialPiece) -> MaterialPiece:
	if ctx.fire == null or ctx.kilns == null or not ctx.kilns.shield_last.has(mp.id):
		return null
	var sc := c("smelting")
	var r := float(sc.get("open_radius_m", 0.6))
	var kg := 0.0
	var best: MaterialPiece = null
	var ids: Array = ctx.fire.burning.keys()
	ids.sort()
	for id in ids:
		var p: MaterialPiece = ctx.material_pieces.get(id, null)
		if p != null and p.material_id == "charcoal" and p.position.distance_to(mp.position) <= r:
			kg += p.mass_kg
			if best == null or p.mass_kg > best.mass_kg:
				best = p
	return best if kg >= float(sc.get("open_charcoal_kg", 0.15)) else null


## Kohlenstoff verbrauchen (Holzkohle als reiner Kohlenstoff gerechnet, Näherung).
func _take_coal(coal: MaterialPiece, kg: float) -> void:
	if coal.mass_kg - kg > 1e-5:
		ClaySystem.set_mass(ctx, coal, coal.mass_kg - kg)
		coal.rescale_to_mass()
		return
	ctx.sim.thermal.environment_energy_j += coal.thermal_energy_j
	StorageSystem.forget_piece(ctx, coal.id)
	if ctx.fire != null:
		ctx.fire.burning.erase(coal.id)
	ConstructionSystem.remove_piece(ctx, coal.id)


## Zinkdampf: Kupfer (oder Messing) im selben Tiegel nimmt einen Teil auf, der Rest entweicht.
func _zinc(ore: MaterialPiece, cup: MaterialPiece, zn_kg: float) -> void:
	var cc := c("cementation")
	var target: MaterialPiece = null
	if cup != null:
		for p in ConstructionSystem.contents_of(ctx, cup.id):
			var mp := p as MaterialPiece
			var co := AlloySystem.comp_of(mp)
			if float(co.get("cu", 0.0)) >= 0.6 and (target == null or mp.mass_kg > target.mass_kg):
				target = mp
	var take := 0.0
	if target != null:
		var closed := cup.lithic.has("lid")
		var w := float(AlloySystem.comp_of(target).get("zn", 0.0))
		var cap := float(cc.get("max_closed" if closed else "max_open", 0.3))
		take = zn_kg * float(cc.get("take_closed" if closed else "take_open", 0.35)) * clampf(1.0 - w / cap, 0.0, 1.0)
	if take > 0.0:
		var masses := AlloySystem.masses(target)
		masses["zn"] = float(masses.get("zn", 0.0)) + take
		var was := target.material_id
		var tk := target.temperature_k()
		var lf := target.liquid_fraction()
		var e_old := target.thermal_energy_j
		target.mass_kg += take
		if AlloySystem.rebind(ctx, target, masses) == "":
			target.mass_kg -= take
			take = 0.0
		else:
			# gleiche Temperatur; die Kondensationswärme des Dampfs kommt aus der gespeicherten Reaktionswärme zurück
			target.thermal_energy_j = target.mass_kg * target.material().enthalpy_from_temperature(tk, lf)
			ctx.sim.thermal.environment_energy_j += e_old - target.thermal_energy_j
			var q := take * ZN_COND_J_KG
			target.thermal_energy_j += q
			OreSystem.bk(ctx, "reaction_j", -q)
			target.label = target.material().display_name
			target.rescale_to_mass()
			if was != "brass" and target.material_id == "brass":
				book["alloys"] = int(book["alloys"]) + 1
				_tell(target, "alloy_made", {"alloy": "brass", "way": "zementation", "zn": snappedf(float(AlloySystem.comp_of(target).get("zn", 0.0)), 0.001)}, ore)
	OreSystem.bk(ctx, "zn_lost_kg", zn_kg - take)


# ── Trennen von Metall und Schlacke ──────────────

func _separate(mp: MaterialPiece, cup: MaterialPiece, oc: Dictionary) -> void:
	var sc := c("smelting")
	var el := str(oc["metal"])
	var met := OreSystem.frac(mp, "met") * mp.mass_kg
	var mat_id := str((AlloySystem.section("elements").get(el, {}) as Dictionary).get("material", ""))
	var mat := ctx.sim.materials.get_material(mat_id) if mat_id != "" else null
	var t := mp.temperature_k()
	if mat != null and met > 1e-6:
		if t < mat.liquidus_k() + 5.0:
			return   # das Metall sitzt noch als feste Körnchen im Gestein
	var kg := {}
	for k in OreSystem.KEYS:
		kg[k] = OreSystem.frac(mp, k) * mp.mass_kg
	var out_kg := 0.0
	if mat != null and met > 1e-6 and cup != null:
		# Zuschlag (Sand oder Kalkstein im Tiegel) macht die Schlacke dünnflüssig und geht in ihr auf
		var flux := 0.0
		for p in ConstructionSystem.contents_of(ctx, cup.id):
			var f := p as MaterialPiece
			if f.material_id == "sand" or (f.material_id == "limestone" and str(f.lithic.get("kind", "")) != "lime"):
				flux += _flux_in(mp, f, kg)
		var y := float(sc.get("sep_base", 0.6)) + float(sc.get("sep_per_100k", 0.1)) * (t - mat.liquidus_k()) / 100.0
		if flux >= float(sc.get("flux_min", 0.2)) * float(kg["gan"]) * 0.8:
			y += float(sc.get("sep_flux", 0.2))
		out_kg = met * clampf(y, 0.0, float(sc.get("sep_max", 0.95)))
	var by := int(ctx.kilns.loaded_by.get(mp.id, ctx.kilns.loaded_by.get(cup.id if cup != null else 0, 0))) if ctx.kilns != null else 0
	var ore_kind := OreSystem.kind_of(mp)
	if out_kg > 1e-5:
		var e_old := mp.thermal_energy_j
		var metal := OreSystem.new_metal(ctx, mat_id, out_kg, t, cup.position, mat.display_name, "verhuettet:#%d" % mp.id, 1.0)
		metal.container_id = cup.id
		ctx.sim.thermal.add_contact_g(metal, cup, float(ctx.tc("heater").get("container_sample_conductance_w_k", 3.0)), "Tiegel↔%s" % mat.display_name, true)
		kg["met"] = float(kg["met"]) - out_kg
		ctx.sim.thermal.environment_energy_j += e_old * out_kg / maxf(1e-9, mp.mass_kg) - metal.thermal_energy_j
		mp.thermal_energy_j = e_old * (1.0 - out_kg / maxf(1e-9, mp.mass_kg))
		mp.mass_kg -= out_kg
		book["metal_kg"] = float(book["metal_kg"]) + out_kg
		_tell(metal, "metal_smelted", {"metal": mat_id, "ore": ore_kind, "kg": snappedf(out_kg, 0.0001), "slag_kg": snappedf(mp.mass_kg, 0.0001)}, mp, by)
		metal.add_history(ctx.now(), "aus %s verhüttet" % str(oc["name"]))
	elif cup == null and met > 1e-6:
		_tell(mp, "metal_smelted", {"metal": mat_id, "ore": ore_kind, "kg": snappedf(met, 0.0001), "open": true}, mp, by)
	book["smelts"] = int(book["smelts"]) + 1
	# Rest: Schlacke
	var tot := 0.0
	for k2 in OreSystem.KEYS:
		tot += maxf(0.0, float(kg[k2]))
	if tot < 1e-5:
		StorageSystem.forget_piece(ctx, mp.id)
		ConstructionSystem.remove_piece(ctx, mp.id)
		return
	var o: Dictionary = mp.lithic["ore"]
	kg["gan"] = float(kg["gan"]) + float(kg["min"]) + float(kg["ox"])
	kg["min"] = 0.0
	kg["ox"] = 0.0
	for k3 in OreSystem.KEYS:
		o[k3] = maxf(0.0, float(kg[k3])) / tot
	LimeSystem._convert(ctx, mp, "slag", "Schlacke" if cup != null else "Schlackenkuchen")
	mp.lithic["grain_mm"] = 40.0
	mp.origin = "schlacke:%s" % ore_kind
	book["slag_kg"] = float(book["slag_kg"]) + mp.mass_kg
	mp.visual_version += 1


## Zuschlag in die Schlacke aufnehmen; Kalkstein gibt dabei sein CO₂ ab. Rückgabe: Masse des Zuschlags [kg].
func _flux_in(ore: MaterialPiece, f: MaterialPiece, kg: Dictionary) -> float:
	var m := f.mass_kg
	OreSystem.leave_earth(ctx, f)
	var keep := m
	if f.material_id == "limestone":
		keep = m * float(ctx.db.config("ceramics").get("lime", {}).get("cao_frac", 0.5603))
		OreSystem.bk(ctx, "co2_kg", m - keep)
	ore.thermal_energy_j += f.thermal_energy_j * keep / m
	ctx.sim.thermal.environment_energy_j += f.thermal_energy_j * (1.0 - keep / m)
	ore.mass_kg += keep
	kg["gan"] = float(kg["gan"]) + keep
	OreSystem.bk(ctx, "flux_kg", m)
	StorageSystem.forget_piece(ctx, f.id)
	ConstructionSystem.remove_piece(ctx, f.id)
	return m


func _tell(mp: MaterialPiece, type: String, cons: Dictionary, src: MaterialPiece = null, by: int = -1) -> void:
	var who := by
	if who < 0 and ctx.kilns != null:
		who = int(ctx.kilns.loaded_by.get(src.id if src != null else mp.id, ctx.kilns.loaded_by.get(mp.container_id, 0)))
	ctx.publish({"type": type, "actor": maxi(0, who), "target": mp.id, "position": mp.position, "consequences": cons, "visibility_m": 8.0})


# ── Mischen ──────────────────────────────────────

func _mix_step(cid: int) -> void:
	var cup: MaterialPiece = ctx.material_pieces.get(cid, null)
	if cup == null or cup.shape != "cup":
		return
	var liq: Array = []
	for p in ConstructionSystem.contents_of(ctx, cid):
		var mp := p as MaterialPiece
		if AlloySystem.is_metal(mp.material_id) and mp.liquid_fraction() >= 1.0 - 1e-9:
			liq.append(mp)
	if liq.size() < 2:
		return
	liq.sort_custom(func(x, y): return x.mass_kg > y.mass_kg or (x.mass_kg == y.mass_kg and x.id < y.id))
	var a: MaterialPiece = liq[0]
	for i in range(1, liq.size()):
		var b: MaterialPiece = liq[i]
		if b.material_id == a.material_id and not b.lithic.has("alloy") and not a.lithic.has("alloy"):
			continue   # gleiche Reinmetalle vereinigt wie bisher das Gießen (merge_melts)
		var was := a.material_id
		var r := AlloySystem.mix(ctx, a, b)
		if r["ok"] and str(r["id"]) != was:
			book["alloys"] = int(book["alloys"]) + 1
			_tell(a, "alloy_made", {"alloy": str(r["id"]), "way": "schmelze", "text": AlloySystem.comp_text(AlloySystem.comp_of(a))}, null)


# ── Weichglühen ──────────────────────────────────

func anneal_step(mp: MaterialPiece, dt: float) -> void:
	if mp == null or mp.strain <= 0.0 or not mp.material().has_melting():
		return
	var ac := c("annealing")
	var t0 := float(ac.get("start_frac", 0.45)) * mp.material().melting_point
	var t := mp.temperature_k()
	if t <= t0:
		return
	var s0 := mp.strain
	mp.strain = maxf(0.0, s0 * exp(-float(ac.get("per_h", 3.0)) * (t - t0) / 100.0 * OreSystem.hours(ctx, dt)))
	if WireCraft.is_wire(mp):
		WireCraft.update(mp)          # Alpha 1.19: weichgeglühter Draht hält weniger
	if mp.strain < 0.02:
		mp.strain = 0.0
		if s0 >= 0.02:
			book["anneals"] = int(book["anneals"]) + 1
			mp.add_history(ctx.now(), "weichgeglüht")
			_tell(mp, "metal_annealed", {"material": mp.material_id, "t_c": snappedf(t - 273.15, 1.0)}, mp)


# ── Prüfungen und Spielstand ─────────────────────

func audit() -> Array:
	var p: Array = []
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.lithic.has("ore"):
			var s := 0.0
			for k in OreSystem.KEYS:
				var f := OreSystem.frac(mp, k)
				s += f
				if f < -1e-6:
					p.append("Erz #%d: negativer Anteil %s (%.6f)" % [int(mid), k, f])
			if absf(s - 1.0) > 1e-4:
				p.append("Erz #%d: Anteile ergeben %.6f statt 1" % [int(mid), s])
		if mp.lithic.has("alloy"):
			var s2 := 0.0
			for e in mp.lithic["alloy"]:
				s2 += float(mp.lithic["alloy"][e])
			if absf(s2 - 1.0) > 1e-4:
				p.append("Legierung #%d: Anteile ergeben %.6f statt 1" % [int(mid), s2])
	return p


func to_dict() -> Dictionary:
	var out := {"book": book.duplicate(true), "acc": snappedf(_acc, 1e-6)}
	if _rust_acc > 0.0:
		out["rust_acc"] = snappedf(_rust_acc, 1e-6)
	return out


func from_dict(d: Dictionary) -> void:
	for k in d.get("book", {}):
		book[k] = d["book"][k]
	for ik in ["smelts", "alloys", "casts", "anneals", "blooms", "steeled"]:
		if book.has(ik):
			book[ik] = int(book[ik])
	_acc = float(d.get("acc", 0.0))
	_rust_acc = float(d.get("rust_acc", 0.0))
