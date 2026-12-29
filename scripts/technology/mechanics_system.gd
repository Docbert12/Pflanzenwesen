class_name MechanicsSystem
extends RefCounted
## Alpha 1.18 (Plan M1–M10, docs/plan_alpha_1_18.md): Räder, Karren, Rampen, Hebewerke und Fahrstühle einer Welt (ctx.mechanics).
## Erkannt wird alles an den Teilen, nie an einem Namen: ein Rad ist eine flache runde Scheibe mit einem Loch in der Mitte, ein Karren ein
## Verbund aus Achse, Rädern, zwei Holmen und Schnur. Kräfte rechnet MechanicsPhysics; dieses System hält Lage, Ladung, Gespann und Verschleiß.
## Ein Karren folgt der Spur dessen, der ihn zieht. Er steigt keine Stufe: hinauf und hinunter geht es nur über eine Rampe (Wegklasse „wagen“).
## Wer zieht, zahlt die Arbeit (Kraft × Weg ÷ Wirkungsgrad der Muskeln); wer zu schwach ist, bleibt stehen.

var ctx: LifeContext
var cfg: Dictionary = {}
var carts: Dictionary = {}          # Verbund-ID → {"pos": [x, z], "y", "heading", "load": [IDs], "team": [IDs, vorn zuerst], "trail", "by", "grease_m", "m"}
var ramps: Dictionary = {}          # ID des ersten Stücks → {"pieces": [IDs], "low": [x, z], "high": [x, z], "len_m", "by"}
var lifts: Dictionary = {}          # Bauwerk-ID (aufzug, winde) → {"y": Höhe der Plattform, "load": [IDs], "rider": ID, "link": [Schacht x, z, Tiefe in Zellen]}
var stats := {"wheels": 0, "carts": 0, "ramps": 0, "cart_m": 0.0, "hauled_kg_m": 0.0, "broken": 0, "rolled_m": 0.0, "rides": 0, "lifted_kg_m": 0.0, "falls": 0}

const NO_WHEEL := ["plant_fiber", "plant_tissue", "soil", "sand", "gravel", "water", "hide", "sinew", "fat", "beeswax", "paper", "ink"]


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not carts.is_empty() or not ramps.is_empty() or not lifts.is_empty() or int(stats["wheels"]) > 0 or int(stats["carts"]) > 0


func _c(sec: String) -> Dictionary:
	return cfg.get(sec, {})


# ── Rad ───────────────────────────────────────────

## {"ok", "r", "bore", "w", "kg", "why"} – flache runde Scheibe (Dicke ≤ max_len_frac × Durchmesser) mit einem Loch in der Mitte.
func wheel_of(mp: MaterialPiece) -> Dictionary:
	var wc := _c("wheel")
	if not is_disc(mp):
		return {"ok": false, "why": "keine Scheibe"}
	var bore := float(mp.lithic.get("bore_m", 0.0))
	if bore < float(wc.get("bore_min_m", 0.02)):
		return {"ok": false, "why": "kein Loch für eine Achse"}
	return {"ok": true, "r": mp.dims_m.y * 0.5, "bore": bore, "w": mp.dims_m.x, "kg": mp.mass_kg, "why": "Rad"}


func is_disc(mp: MaterialPiece) -> bool:
	return _flat(mp) and mp.dims_m.y >= float(_c("wheel").get("min_d_m", 0.14))


## Flache runde Scheibe, auch kleiner als ein Rad (Rolle eines Flaschenzugs).
func _flat(mp: MaterialPiece) -> bool:
	return mp != null and mp.shape == "rod" and not mp.material_id in NO_WHEEL and mp.dims_m.y >= float(_c("tackle").get("sheave_min_d_m", 0.05)) \
		and mp.dims_m.x <= float(_c("wheel").get("max_len_frac", 0.4)) * mp.dims_m.y * (1.0 if mp.dims_m.y >= 0.1 else 1.6)


## Rolle für ein Seil: Scheibe mit einem Loch in der Mitte (dünner als ein Rad erlaubt).
func is_sheave(mp: MaterialPiece) -> bool:
	return _flat(mp) and float(mp.lithic.get("bore_m", 0.0)) >= float(_c("tackle").get("bore_min_m", 0.008))


## Standfläche eines Bretts, einer Matte oder eines Netzes: die beiden größten Maße.
static func deck_m2(mp: MaterialPiece) -> float:
	var d := [mp.dims_m.x, mp.dims_m.y, mp.dims_m.z]
	d.sort()
	return float(mp.lithic.get("area_m2", d[1] * d[2]))


## Eine Scheibe vom Ende eines Stamms hacken: ein Zeitschritt. Die Kerbe wächst wie beim Einbaum (Abtragsgesetz der 1.8, Hiebe statt Schaben);
## der Fortschritt bleibt im Stamm. Rückgabe {"ok", "done", "progress", "id" (Scheibe), "message"}.
func slice_step(cr: Creature, log_id: int, dt: float, thick_m: float = 0.0) -> Dictionary:
	var wc := _c("wheel")
	var mp: MaterialPiece = ctx.material_pieces.get(log_id, null)
	if mp == null or mp.shape != "rod" or mp.material_id != "wood" or mp.assembly_id != 0 or mp.carrier_id != 0 or bool(mp.lithic.get("canoe", false)):
		return {"ok": false, "message": "kein freier Stamm"}
	var d := mp.dims_m.y
	var t := clampf(thick_m if thick_m > 0.0 else float(wc.get("slice_frac", 0.3)) * d, float(wc.get("slice_min_len_m", 0.03)), float(wc.get("max_len_frac", 0.4)) * d * 0.98)
	if d < float(_c("tackle").get("sheave_min_d_m", 0.05)) or mp.dims_m.x < 2.0 * t + 0.02:
		return {"ok": false, "message": "der Stamm ist zu dünn oder zu kurz für eine Scheibe (%.2f m, %.0f cm)" % [mp.dims_m.x, d * 100.0]}
	var tl: Dictionary = ctx.boats.hollow_tool(cr) if ctx.boats != null else {}
	if tl.is_empty() or (tl["piece"] as MaterialPiece).id == log_id:
		return {"ok": false, "message": "keine Schneide in der Hand"}
	var goal := PI * 0.25 * d * d * float(wc.get("notch_frac", 0.12)) * d
	var r := AbrasionSystem.engrave(ctx, tl["piece"], mp, dt, float(wc.get("force_n", 60.0)), cr.id, float(tl["s"]), float(tl["factor"]))
	if not r["ok"]:
		return r
	var got := float(mp.lithic.get("slice_m3", 0.0)) + float(r["v_m3"])
	mp.lithic["slice_m3"] = got
	if got < goal:
		return {"ok": true, "done": false, "progress": got / goal, "message": "hackt eine Scheibe vom Stamm"}
	mp.lithic.erase("slice_m3")
	var area := PI * 0.25 * d * d * mp.material().density
	var lbl := mp.label
	var sp := AbrasionSystem.split_piece(ctx, mp, clampf(area * t / mp.mass_kg, 0.02, 0.6))
	if not sp["ok"]:
		return sp
	for i in 2:
		var p: MaterialPiece = ctx.material_pieces[int(sp["ids"][i])]
		p.dims_m = Vector3(p.mass_kg / area, d, mp.dims_m.z)
		p.size_m = maxf(p.dims_m.x, p.dims_m.y)
		p.label = "Holzscheibe" if i == 0 else lbl
	return {"ok": true, "done": true, "progress": 1.0, "id": int(sp["ids"][0]), "rest": int(sp["ids"][1]), "message": "Scheibe von %.0f cm Durchmesser und %.0f mm Dicke" % [d * 100.0, t * 1000.0]}


## Loch in die Mitte einer Scheibe arbeiten, bis eine Achse von d_m Durchmesser mit Spiel hineinpasst. Rückgabe wie slice_step.
func bore_step(cr: Creature, disc_id: int, d_m: float, dt: float) -> Dictionary:
	var wc := _c("wheel")
	var mp: MaterialPiece = ctx.material_pieces.get(disc_id, null)
	if not _flat(mp) or mp.assembly_id != 0:
		return {"ok": false, "message": "keine freie Scheibe"}
	var want := clampf(d_m, float(_c("tackle").get("bore_min_m", 0.008)), 0.5 * mp.dims_m.y)
	if float(mp.lithic.get("bore_m", 0.0)) >= want - 1e-6:
		return {"ok": false, "message": "das Loch ist schon weit genug"}
	var tl: Dictionary = ctx.boats.hollow_tool(cr) if ctx.boats != null else {}
	if tl.is_empty() or (tl["piece"] as MaterialPiece).id == disc_id:
		return {"ok": false, "message": "keine Schneide oder Spitze in der Hand"}
	var had := float(mp.lithic.get("bore_m", 0.0))
	var goal := PI * 0.25 * (want * want - had * had) * mp.dims_m.x
	var r := AbrasionSystem.engrave(ctx, tl["piece"], mp, dt, float(wc.get("force_n", 60.0)) * 0.5, cr.id, -1.0, float(wc.get("bore_factor", 40.0)))
	if not r["ok"]:
		return r
	var got := float(mp.lithic.get("bore_m3", 0.0)) + float(r["v_m3"])
	mp.lithic["bore_m3"] = got
	if got < goal:
		return {"ok": true, "done": false, "progress": got / maxf(1e-9, goal), "message": "arbeitet ein Loch in die Scheibe"}
	mp.lithic.erase("bore_m3")
	mp.lithic["bore_m"] = want
	mp.lithic["holes"] = maxi(1, int(mp.lithic.get("holes", 0)))
	mp.label = "Rad" if is_disc(mp) and want >= float(wc.get("bore_min_m", 0.02)) else "Rolle"
	mp.visual_version += 1
	if had <= 0.0:
		stats["wheels"] = int(stats["wheels"]) + 1
	ctx.publish({"type": "wheel_made", "actor": cr.id, "target": disc_id, "position": mp.position, "consequences": {"d_m": snappedf(mp.dims_m.y, 0.001), "bore_m": snappedf(want, 0.001)}, "visibility_m": 5.0})
	return {"ok": true, "done": true, "progress": 1.0, "id": disc_id, "message": "Rad von %.0f cm mit einem Loch von %.0f mm" % [mp.dims_m.y * 100.0, want * 1000.0]}


# ── Karren ────────────────────────────────────────

func _free(id: int) -> MaterialPiece:
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	return mp if mp != null and mp.assembly_id == 0 and mp.structure_id == 0 and mp.storage_id == 0 and mp.container_id == 0 else null


## Karren binden: je Achse zwei Räder, dazu zwei bis sechs Holme (Ladefläche und Deichsel) und Schnur; decks: Bretter oder Matten obendrauf (nach Wahl).
func build_cart(cr: Creature, wheel_ids: Array, axle_ids: Array, pole_ids: Array, cord_ids: Array, deck_ids: Array = []) -> Dictionary:
	var wc := _c("wheel")
	var cc := _c("cart")
	if axle_ids.size() < 1 or axle_ids.size() > 2 or wheel_ids.size() != axle_ids.size() * 2:
		return {"ok": false, "message": "je Achse braucht es zwei Räder"}
	var seen := {}
	for id in wheel_ids + axle_ids + pole_ids + cord_ids + deck_ids:
		if seen.has(int(id)) or _free(int(id)) == null:
			return {"ok": false, "message": "#%d ist nicht frei" % int(id)}
		seen[int(id)] = true
	var ws: Array = []
	var rmin := INF
	var rmax := 0.0
	for id in wheel_ids:
		var w := wheel_of(ctx.material_pieces[int(id)])
		if not w["ok"]:
			return {"ok": false, "message": "#%d ist kein Rad (%s)" % [int(id), str(w["why"])]}
		ws.append(w)
		rmin = minf(rmin, float(w["r"]))
		rmax = maxf(rmax, float(w["r"]))
	if rmax - rmin > rmax * float(wc.get("max_spread", 0.15)):
		return {"ok": false, "message": "die Räder sind verschieden groß (%.0f und %.0f cm)" % [rmin * 200.0, rmax * 200.0]}
	for i in axle_ids.size():
		var ax: MaterialPiece = ctx.material_pieces[int(axle_ids[i])]
		var wide := float(ws[2 * i]["w"]) + float(ws[2 * i + 1]["w"])
		if ax.shape != "rod" or ax.dims_m.x < float(cc.get("track_min_m", 0.3)) + wide:
			return {"ok": false, "message": "#%d ist als Achse zu kurz" % ax.id}
		for w in [ws[2 * i], ws[2 * i + 1]]:
			var gap := float(w["bore"]) - ax.dims_m.y
			if gap < 0.0:
				return {"ok": false, "message": "die Achse (%.0f mm) passt nicht durch das Loch (%.0f mm)" % [ax.dims_m.y * 1000.0, float(w["bore"]) * 1000.0]}
			if gap > float(wc.get("axle_clear_max_m", 0.012)):
				return {"ok": false, "message": "das Rad wackelt: Loch %.0f mm, Achse %.0f mm" % [float(w["bore"]) * 1000.0, ax.dims_m.y * 1000.0]}
	if pole_ids.size() < 2 or pole_ids.size() > 6:
		return {"ok": false, "message": "ein Karren braucht zwei bis sechs Holme"}
	for id in pole_ids:
		var pl: MaterialPiece = ctx.material_pieces[int(id)]
		if pl.shape != "rod" or pl.dims_m.x < float(cc.get("pole_min_len_m", 0.8)) or pl.dims_m.y < float(cc.get("pole_min_d_m", 0.018)):
			return {"ok": false, "message": "#%d ist als Holm zu kurz oder zu dünn" % int(id)}
	var ckg := 0.0
	for id in cord_ids:
		var cd: MaterialPiece = ctx.material_pieces[int(id)]
		if not cd.material_id in ["plant_fiber", "sinew"]:
			return {"ok": false, "message": "#%d ist keine Schnur" % int(id)}
		ckg += cd.mass_kg
	var need := float(cc.get("cord_kg_per_axle", 0.03)) * float(axle_ids.size())
	if ckg < need:
		return {"ok": false, "message": "zu wenig Schnur (%.0f g, nötig %.0f g)" % [ckg * 1000.0, need * 1000.0]}
	var a := Assembly.new()
	a.label = "Karren" if axle_ids.size() == 1 else "Wagen"
	a.origin = "gebaut:#%d" % cr.id if cr != null else "test_equipment"
	a.created_by = cr.id if cr != null else 0
	a.created_t = ctx.now()
	a.position = ctx.material_pieces[int(axle_ids[0])].position
	if ctx.sim.add_entity(a, "assembly") < 0:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	ctx.assemblies[a.id] = a
	var L := (ctx.material_pieces[int(pole_ids[0])] as MaterialPiece).dims_m.x
	for i in axle_ids.size():
		var off := 0.0 if axle_ids.size() == 1 else (float(i) - 0.5) * 0.5 * L
		_attach(a, int(axle_ids[i]), "achse", off)
		_attach(a, int(wheel_ids[2 * i]), "rad", off)
		_attach(a, int(wheel_ids[2 * i + 1]), "rad", off)
	for id in pole_ids:
		_attach(a, int(id), "holm", 0.0)
	for id in deck_ids:
		_attach(a, int(id), "boden", 0.0)
	for id in cord_ids:
		_attach(a, int(id), "binding", 0.0)
	a.grip_part_id = int(pole_ids[0])
	var n := 0
	for i in axle_ids.size():
		for id in [int(wheel_ids[2 * i]), int(wheel_ids[2 * i + 1]), int(pole_ids[0]), int(pole_ids[1])]:
			n += 1
			a.connections.append({"id": n, "a": int(axle_ids[i]), "b": id, "method": "wagen", "binding_id": int(cord_ids[0]), "capacity_j": 0.0, "quality": 1.0,
				"fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.add_history(ctx.now(), "%s aus %d Rädern gebunden" % [a.label, wheel_ids.size()])
	var p := a.position
	carts[a.id] = {"pos": [p.x, p.z], "y": ctx.nav.stand_y(ctx.nav.world_to_col(p), p.y), "heading": 0.0, "load": [], "team": [], "trail": [], "by": cr.id if cr != null else 0, "grease_m": 0.0, "m": 0.0, "pitch": 0.0}
	stats["carts"] = int(stats["carts"]) + 1
	_place(a.id)
	var sp := spec(a.id)
	ctx.publish({"type": "cart_built", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position,
		"consequences": {"assembly": a.id, "wheels": wheel_ids.size(), "d_m": snappedf(float(sp["r"]) * 2.0, 0.001), "cap_kg": snappedf(float(sp["cap_kg"]), 0.1)}, "visibility_m": 8.0})
	return {"ok": true, "id": a.id, "message": "%s mit %d Rädern, trägt %.0f kg" % [a.label, wheel_ids.size(), float(sp["cap_kg"])]}


func _attach(a: Assembly, id: int, role: String, off: float) -> void:
	var mp: MaterialPiece = ctx.material_pieces[id]
	if mp.carrier_id != 0:
		var h := ctx.creature(mp.carrier_id)
		if h != null and h.held_object_id == id:
			h.held_object_id = 0
			h.hold_mode = ""
			h.hold_side = ""
	mp.carrier_id = 0
	ConstructionSystem._attach(ctx, a, mp, role, off)


## Maße und Grenzen eines Karrens aus seinen Teilen: {} = kein Karren.
func spec(id: int) -> Dictionary:
	if not ctx.assemblies.has(id):
		return {}
	var wheels: Array = []
	var axles: Array = []
	var pole_l := INF
	var poles := 0
	var kg := 0.0
	var wkg := 0.0
	for p in ConstructionSystem.parts_of(ctx, id):
		var mp := p as MaterialPiece
		kg += mp.mass_kg
		match mp.role:
			"rad":
				var w := wheel_of(mp)
				if w["ok"]:
					w["id"] = mp.id
					wheels.append(w)
					wkg += mp.mass_kg
			"achse":
				axles.append(mp)
			"holm":
				poles += 1
				pole_l = minf(pole_l, mp.dims_m.x)
	if axles.is_empty() or wheels.size() != axles.size() * 2 or poles < 2:
		return {}
	var r := 0.0
	var wide := 0.0
	for w in wheels:
		r += float(w["r"]) / float(wheels.size())
		wide = maxf(wide, float(w["w"]))
	var ra := 0.0
	var cap := INF
	var track := INF
	var sigma := float(HeavyWork.lcfg(ctx, "lever").get("wood_bend_pa", 4.0e7)) / float(_c("strength").get("safety", 2.0))
	for ax in axles:
		var mp2 := ax as MaterialPiece
		ra = maxf(ra, mp2.dims_m.y * 0.5)
		track = minf(track, mp2.dims_m.x)
		# Achse: die Last liegt an zwei Bindungen neben den Rädern, der Hebelarm ist Radbreite + 3 cm
		cap = minf(cap, 2.0 * sigma * PI * pow(mp2.dims_m.y, 3.0) / 32.0 / (wide + 0.03) / MechanicsPhysics.G)
	cap = cap * float(axles.size()) - (kg - wkg)
	var deck := pole_l * float(_c("cart").get("deck_len_frac", 0.6)) * maxf(0.1, track - 2.0 * wide - 0.06)
	return {"r": r, "r_axle": ra, "axles": axles.size(), "wheels": wheels.size(), "kg": kg, "wheels_kg": wkg, "cap_kg": maxf(0.0, cap), "deck_m2": deck, "len": pole_l, "wheel_ids": wheels.map(func(w): return int(w["id"]))}


func pos3(c: Dictionary) -> Vector3:
	return Vector3(float(c["pos"][0]), float(c["y"]), float(c["pos"][1]))


func load_kg(c: Dictionary) -> float:
	var kg := 0.0
	for oid in c["load"]:
		kg += obj_kg(int(oid))
	return kg


func obj_kg(oid: int) -> float:
	return ConstructionSystem.mass_of(ctx, oid) if ConstructionSystem.is_object(ctx, oid) else (float((ctx.items[oid] as FoodItem).mass_kg) if ctx.items.has(oid) else 0.0)


func obj_volume(oid: int) -> float:
	var v := 0.0
	for p in ConstructionSystem.parts_of(ctx, oid):
		v += (p as MaterialPiece).shape_volume_m3()
	return v if v > 0.0 else (float((ctx.items[oid] as FoodItem).mass_kg) / 600.0 if ctx.items.has(oid) else 0.0)


## Hebelarm der Rollreibung am Boden unter einer Stelle [m].
func ground_delta(p: Vector3) -> float:
	var t: Dictionary = _c("rolling").get("delta_ground_m", {})
	var col := ctx.nav.world_to_col(p)
	if not ctx.nav.in_bounds(col):
		return float(t.get("default", 0.01))
	var y := ctx.nav.ground[col.x + ctx.nav.w * col.y] - 1
	var mat: String = ctx.world.palette.material_of(ctx.terrain.type_at(Vector3i(col.x, y, col.y))) if y >= 0 and ctx.terrain != null else ""
	return float(t.get(mat, t.get("default", 0.01)))


## Zugkraft [N], die der Karren samt Ladung an einer Stelle braucht (slope im Bogenmaß; plus_kg zusätzliche Ladung).
func force_n(id: int, slope: float = 0.0, plus_kg: float = 0.0) -> float:
	var s := spec(id)
	if s.is_empty():
		return INF
	var c: Dictionary = carts[id]
	var wc := _c("wheel")
	var mu := float(wc.get("mu_bearing_greased", 0.12)) if float(c["grease_m"]) > 0.0 else float(wc.get("mu_bearing_dry", 0.35))
	return MechanicsPhysics.wheel_force(load_kg(c) + plus_kg + float(s["kg"]) - float(s["wheels_kg"]), float(s["wheels_kg"]), float(s["r"]), float(s["r_axle"]), mu,
		float(_c("rolling").get("delta_ramp_m", 0.003)) if c.has("ramp") else ground_delta(pos3(c)), slope)          # auf der Rampe rollt das Rad auf Holz


func pull_of(actor_id: int) -> float:
	var cr := ctx.creature(actor_id)
	if cr != null:
		return HeavyWork.pull_n(ctx, cr)
	var an := ctx.animal(actor_id)
	return float(_c("cart").get("animal_pull_n_per_kg", 5.0)) * an.mass_kg if an != null else 0.0


func power_of(actor_id: int) -> float:
	var ac := ctx.actor(actor_id)
	return float(_c("cart").get("power_w_per_kg", 2.5)) * ac.mass_kg if ac != null else 0.0


func team_pull(c: Dictionary) -> float:
	var f := 0.0
	for aid in c["team"]:
		f += pull_of(int(aid))
	return f


## Karren, den dieses Wesen oder Tier gerade zieht (0 = keinen).
func cart_of(actor_id: int) -> int:
	for id in carts:
		if actor_id in (carts[id]["team"] as Array):
			return int(id)
	return 0


## Karren, auf dem ein Gegenstand liegt (0 = auf keinem).
func load_of(oid: int) -> int:
	for id in carts:
		if oid in (carts[id]["load"] as Array):
			return int(id)
	return 0


## Vor den Karren spannen: das Wesen selbst (animal_id = 0) oder ein Tier mit Geschirr, das ihm folgt.
func hitch(cr: Creature, id: int, animal_id: int = 0) -> Dictionary:
	if not carts.has(id) or spec(id).is_empty():
		return {"ok": false, "message": "kein Karren"}
	var c: Dictionary = carts[id]
	var reach := float(_c("cart").get("reach_m", 1.6))
	if ctx.distance_xz(cr.position, pos3(c)) > reach:
		return {"ok": false, "message": "der Karren steht zu weit weg"}
	var who: Actor = cr
	if animal_id != 0:
		var an := ctx.animal(animal_id)
		if an == null or int(an.carry.get("gear", 0)) == 0:
			return {"ok": false, "message": "das Tier trägt kein Geschirr"}
		if not AnimalRelation.follows(ctx, an, cr.id):
			return {"ok": false, "message": "das Tier folgt nicht"}
		if ctx.distance_xz(an.position, pos3(c)) > reach + 0.8:
			return {"ok": false, "message": "das Tier steht zu weit weg"}
		who = an
	if cart_of(who.id) != 0:
		return {"ok": false, "message": "zieht schon einen Karren"}
	if not (c["team"] as Array).is_empty():
		return {"ok": false, "message": "vor dem Karren steht schon jemand"}
	(c["team"] as Array).append(who.id)
	var f := force_n(id)
	if f > team_pull(c):
		var have := team_pull(c)
		(c["team"] as Array).clear()
		return {"ok": false, "code": "too_heavy", "message": "zu schwer: der Karren braucht %.0f N, die Zugkraft ist %.0f N" % [f, have], "F_N": f}
	Locomotion.stop(who)
	who.pull_id = id
	c["trail"] = [[float(c["pos"][0]), float(c["pos"][1]), float(c["y"])], [who.position.x, who.position.z, who.position.y]]
	_factor(id)
	ctx.publish({"type": "cart_hitched", "actor": cr.id, "target": id, "position": pos3(c), "consequences": {"by": who.id, "force_n": snappedf(f, 0.1)}, "visibility_m": 8.0})
	return {"ok": true, "message": "zieht den Karren (%.0f N)" % f, "F_N": f}


func unhitch(id: int, why: String = "") -> Dictionary:
	if not carts.has(id):
		return {"ok": false, "message": "kein Karren"}
	for aid in carts[id]["team"]:
		var ac := ctx.actor(int(aid))
		if ac != null:
			ac.pull_id = 0
			ac.pull_factor = 1.0
	carts[id]["team"] = []
	carts[id]["trail"] = []
	if carts[id].has("ramp"):          # auf der Schräge losgelassen: er rollt zurück an den Fuß
		_to_foot(id, int(carts[id]["ramp"]))
	return {"ok": true, "message": "spannt aus%s" % (" (%s)" % why if why != "" else "")}


func _to_foot(id: int, rid: int) -> void:
	var c: Dictionary = carts[id]
	c.erase("ramp")
	c["pitch"] = 0.0
	if ramps.has(rid):
		var g := ramp_geo(rid)
		var f: Vector2 = (g["foot"] as Vector2) + (g["dir"] as Vector2) * 0.05
		c["pos"] = [f.x, f.y]
	c["y"] = ctx.nav.ground_y(ctx.nav.world_to_col(Vector3(float(c["pos"][0]), 0, float(c["pos"][1]))))
	_place(id)


## Mit anpacken: ein zweites Wesen schiebt (es gehört zum Gespann, solange seine Handlung läuft).
func join_push(cr: Creature, id: int) -> Dictionary:
	if not carts.has(id) or (carts[id]["team"] as Array).is_empty():
		return {"ok": false, "message": "niemand zieht den Karren"}
	if cart_of(cr.id) != 0 or (carts[id]["team"] as Array).size() >= int(_c("cart").get("team_max", 4)):
		return {"ok": false, "message": "kein Platz am Karren"}
	(carts[id]["team"] as Array).append(cr.id)
	_factor(id)
	return {"ok": true, "message": "schiebt mit"}


func leave_push(cr_id: int, id: int) -> void:
	if carts.has(id) and (carts[id]["team"] as Array).find(cr_id) > 0:
		(carts[id]["team"] as Array).erase(cr_id)
		_factor(id)


## Aufladen: Gehaltenes, Getragenes oder ein freies Ding in Reichweite. Grenzen: Achse (Masse), Ladefläche (Raum).
func stow(cr: Creature, id: int, oid: int = 0) -> Dictionary:
	if not carts.has(id):
		return {"ok": false, "message": "kein Karren"}
	var c: Dictionary = carts[id]
	var reach := float(_c("cart").get("reach_m", 1.6))
	if ctx.distance_xz(cr.position, pos3(c)) > reach:
		return {"ok": false, "message": "der Karren steht zu weit weg"}
	var o := oid if oid != 0 else (cr.held_object_id if cr.held_object_id != 0 else cr.carried_item_id)
	var held := o != 0 and (o == cr.held_object_id or o == cr.carried_item_id)
	var p = ctx.position_of(o) if o != 0 else null
	if o == 0 or p == null or o == id or o in (c["load"] as Array):
		return {"ok": false, "message": "nichts zum Aufladen"}
	if not held:
		var there: bool = (ctx.items[o] as FoodItem).carrier_id == 0 if ctx.items.has(o) else ConstructionSystem.carrier_of(ctx, o) == 0
		if not there or load_of(o) != 0 or ctx.distance_xz(cr.position, p) > 1.6:
			return {"ok": false, "message": "#%d ist nicht in der Hand oder frei in Reichweite" % o}
	var s := spec(id)
	var kg := obj_kg(o)
	if load_kg(c) + kg > float(s["cap_kg"]):
		return {"ok": false, "code": "over_capacity", "message": "zu schwer für die Achse: %.0f + %.0f kg von %.0f kg" % [load_kg(c), kg, float(s["cap_kg"])]}
	var vol := 0.0
	for x in c["load"]:
		vol += obj_volume(int(x))
	var room := float(s["deck_m2"]) * float(_c("cart").get("pile_m", 0.45)) * 0.6
	if vol + obj_volume(o) > room and not (c["load"] as Array).is_empty():
		return {"ok": false, "code": "no_room", "message": "kein Platz mehr auf dem Karren"}
	if held and o == cr.held_object_id:
		ToolUseSystem.release_at(ctx, cr, pos3(c), "aufgeladen")
	elif held:
		(ctx.items[o] as FoodItem).carrier_id = 0
		cr.carried_item_id = 0
	(c["load"] as Array).append(o)
	_place(id)
	_factor(id)
	return {"ok": true, "message": "aufgeladen (%.1f kg, zusammen %.0f kg)" % [kg, load_kg(c)]}


## Abladen neben den Karren (oid = 0: alles).
func unload(id: int, oid: int = 0) -> Array:
	var out: Array = []
	if not carts.has(id):
		return out
	var c: Dictionary = carts[id]
	var k := 0
	for o in (c["load"] as Array).duplicate():
		if oid != 0 and int(o) != oid:
			continue
		(c["load"] as Array).erase(o)
		var a := float(c["heading"]) + PI * 0.5 + 0.35 * float(k)
		var q := pos3(c) + Vector3(sin(a), 0, cos(a)) * (0.55 + 0.08 * float(k))
		if not ctx.nav.is_walkable(ctx.nav.world_to_col(q)):
			q = pos3(c)
		q.y = ctx.nav.stand_y(ctx.nav.world_to_col(q), q.y)
		_move_obj(int(o), q)
		out.append(int(o))
		k += 1
	ConstructionSystem.sync_positions(ctx)
	_factor(id)
	return out


func _move_obj(oid: int, q: Vector3) -> void:
	if ctx.material_pieces.has(oid):
		(ctx.material_pieces[oid] as MaterialPiece).position = q
	elif ctx.assemblies.has(oid):
		(ctx.assemblies[oid] as Assembly).position = q
	elif ctx.items.has(oid):
		(ctx.items[oid] as FoodItem).position = q


## Achse schmieren: Fett oder Wachs aus der Hand (grease_kg). Es bleibt als Teil am Karren kleben; nach grease_m Metern ist es verbraucht
## (dann fällt der alte Rest beim nächsten Schmieren ab).
func grease(cr: Creature, id: int) -> Dictionary:
	var wc := _c("wheel")
	var mp: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	if not carts.has(id) or spec(id).is_empty():
		return {"ok": false, "message": "kein Karren"}
	if ctx.distance_xz(cr.position, pos3(carts[id])) > float(_c("cart").get("reach_m", 1.6)):
		return {"ok": false, "message": "der Karren steht zu weit weg"}
	if mp == null or not mp.material_id in ["fat", "beeswax"]:
		return {"ok": false, "message": "kein Fett oder Wachs in der Hand"}
	var need := float(wc.get("grease_kg", 0.02))
	if mp.mass_kg < need * 0.5:
		return {"ok": false, "message": "zu wenig Fett"}
	var dab := mp
	if mp.mass_kg - need > MaterialProcessSystem.MIN_PIECE_KG:
		var tp := MaterialProcessSystem.take_portion(ctx, mp, need, false)
		if not tp["ok"]:
			return {"ok": false, "message": str(tp["message"])}
		dab = tp["piece"]
	var a: Assembly = ctx.assemblies[id]
	for old in ConstructionSystem.parts_of(ctx, id):
		var om := old as MaterialPiece
		if om.role == "schmiere":
			a.part_ids.erase(om.id)
			a.offsets.erase(om.id)
			om.assembly_id = 0
			om.role = ""
			om.label = "altes Schmierfett"
			om.position = pos3(carts[id])
	_attach(a, dab.id, "schmiere", 0.0)
	carts[id]["grease_m"] = float(wc.get("grease_m", 1500.0)) * dab.mass_kg / need
	_place(id)
	_factor(id)
	return {"ok": true, "message": "schmiert die Achse (%.0f g)" % (dab.mass_kg * 1000.0)}


# ── Fahren ────────────────────────────────────────

## Wie schnell darf das Gespann gehen? Kraft × Geschwindigkeit höchstens gleich der Leistung; reicht die Zugkraft nicht, steht es.
func _factor(id: int, slope: float = 0.0, stretch: float = 1.0) -> void:
	var c: Dictionary = carts[id]
	var team: Array = c["team"]
	if team.is_empty():
		return
	var lead := ctx.actor(int(team[0]))
	if lead == null:
		return
	var f := force_n(id, slope)
	if f > team_pull(c):
		lead.pull_factor = 0.0
		return
	lead.pull_factor = 1.0
	var pw := 0.0
	for aid in team:
		pw += power_of(int(aid))
	var need := maxf(0.0, f) * lead.speed_m_s(ctx) * stretch
	if need > pw:
		lead.pull_factor = pw / need


## Geometrie einer Rampe: Fuß und Kopf (Kante der Stufe) in der Ebene, Lauf, Höhe.
func ramp_geo(rid: int) -> Dictionary:
	var r: Dictionary = ramps[rid]
	var lo := ctx.nav.col_center(Vector2i(int(r["low"][0]), int(r["low"][1])))
	var hi := ctx.nav.col_center(Vector2i(int(r["high"][0]), int(r["high"][1])))
	var u := Vector2(hi.x - lo.x, hi.z - lo.z).normalized()
	var dh := hi.y - lo.y
	var run := sqrt(maxf(0.01, float(r["len_m"]) * float(r["len_m"]) - dh * dh))
	var head := Vector2(lo.x + hi.x, lo.z + hi.z) * 0.5
	return {"dir": u, "head": head, "foot": head - u * run, "run": run, "dh": dh, "len": float(r["len_m"]), "y": lo.y}


## Wo auf einer Rampe liegt eine Stelle? t: 0 am Fuß … 1 an der Kante; außerhalb: −1.
func ramp_t(rid: int, p: Vector2) -> float:
	var g := ramp_geo(rid)
	var q: Vector2 = p - (g["foot"] as Vector2)
	var t := q.dot(g["dir"]) / float(g["run"])
	return t if t >= 0.0 and t <= 1.0 and absf(q.cross(g["dir"])) <= ctx.nav.cell * 0.5 else -1.0


## Der Karren fährt vom Fuß oder von der Kante her auf eine Rampe auf (quer dazu nicht) und bleibt auf ihr, bis er an einem Ende herunterrollt.
func _track_ramp(c: Dictionary, from: Vector2, to: Vector2) -> void:
	if c.has("ramp"):
		if not ramps.has(int(c["ramp"])) or ramp_t(int(c["ramp"]), to) < 0.0:
			c.erase("ramp")
		return
	if ramps.is_empty():
		return
	var d := (to - from).normalized()
	for rid in ramps:
		var t := ramp_t(int(rid), to)
		if t < 0.0:
			continue
		var along := d.dot(ramp_geo(int(rid))["dir"])
		if along > 0.7 and t < 0.35 or along < -0.7 and t > 0.65:
			c["ramp"] = int(rid)
			return


## Ein Zeitschritt: der Karren folgt der Spur dessen, der zieht, in hitch_m Abstand.
func _roll(id: int, s: Dictionary, dt: float) -> void:
	var c: Dictionary = carts[id]
	var team: Array = c["team"]
	var lead := ctx.actor(int(team[0]))
	if lead == null or not lead.alive or lead.pull_id != id:
		unhitch(id, "niemand zieht mehr")
		return
	for aid in team.duplicate():
		var ac := ctx.actor(int(aid))
		if ac == null or not ac.alive:
			team.erase(aid)
		else:
			ac.pull_w = 0.0
	var tr: Array = c["trail"]
	var last: Array = tr[tr.size() - 1]
	var gap := Vector2(lead.position.x - float(last[0]), lead.position.z - float(last[1])).length()
	if gap > 1.5:
		unhitch(id, "der Abstand ist zu groß")
		return
	if gap > 0.02:
		tr.append([lead.position.x, lead.position.z, lead.position.y])
	var total := 0.0
	for i in range(1, tr.size()):
		total += Vector2(float(tr[i][0]) - float(tr[i - 1][0]), float(tr[i][1]) - float(tr[i - 1][1])).length()
	var ds := total - float(_c("cart").get("hitch_m", 0.9))
	if ds <= 1.0e-4:
		return
	var from := Vector2(float(c["pos"][0]), float(c["pos"][1]))
	var moved := 0.0
	while ds > 1.0e-9 and tr.size() > 1:
		var a: Array = tr[0]
		var b: Array = tr[1]
		var l := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).length()
		if l <= ds:
			tr.pop_front()
			ds -= l
			moved += l
		else:
			var t := ds / l
			tr[0] = [lerpf(float(a[0]), float(b[0]), t), lerpf(float(a[1]), float(b[1]), t), lerpf(float(a[2]), float(b[2]), t)]
			moved += ds
			ds = 0.0
	var to := Vector2(float(tr[0][0]), float(tr[0][1]))
	# Stufe ohne Rampe: das Rad stößt an (M3) – der Karren bleibt vor ihr stehen
	var nav := ctx.nav
	var c0 := nav.world_to_col(Vector3(from.x, 0, from.y))
	var c1 := nav.world_to_col(Vector3(to.x, 0, to.y))
	if c0 != c1 and nav.ground[c0.x + nav.w * c0.y] != nav.ground[c1.x + nav.w * c1.y] and str(nav.link_of(c0, c1).get("kind", "")) != "rampe":
		unhitch(id, "eine Stufe versperrt den Weg")
		return
	c["pos"] = [to.x, to.y]
	if (to - from).length() > 1.0e-4:
		c["heading"] = lerp_angle(float(c["heading"]), atan2(to.x - from.x, to.y - from.y), clampf(moved * 4.0, 0.0, 1.0))
	_track_ramp(c, from, to)
	var slope := 0.0
	var stretch := 1.0
	c["pitch"] = 0.0
	if c.has("ramp"):
		var ra := ramp_geo(int(c["ramp"]))
		var t2 := ramp_t(int(c["ramp"]), to)
		c["y"] = float(ra["y"]) + float(ra["dh"]) * t2
		slope = asin(clampf(float(ra["dh"]) / float(ra["len"]), -1.0, 1.0)) * signf((ra["dir"] as Vector2).dot(to - from))
		c["pitch"] = slope
		stretch = float(ra["len"]) / float(ra["run"])          # schräger Weg
		if not _ramp_holds(int(c["ramp"]), id, t2):
			return
	else:
		c["y"] = nav.stand_y(c1, float(c["y"]))
	var f := maxf(0.0, force_n(id, slope))
	_factor(id, slope, stretch)
	var lkg := load_kg(c)
	var way := moved * stretch
	var pull := maxf(1.0e-6, team_pull(c))
	for aid in team:
		(ctx.actor(int(aid)) as Actor).pull_w = f * way * pull_of(int(aid)) / pull / maxf(1.0e-9, dt) / float(_c("cart").get("muscle_eff", 0.25))
	c["m"] = float(c["m"]) + way
	stats["cart_m"] = float(stats["cart_m"]) + way
	stats["hauled_kg_m"] = float(stats["hauled_kg_m"]) + lkg * way
	c["grease_m"] = maxf(0.0, float(c["grease_m"]) - way)
	_place(id)
	_wear(id, s, (lkg + float(s["kg"])) * MechanicsPhysics.G / float(s["wheels"]) * way * float(s["r_axle"]) / float(s["r"]))


## Das Loch im Rad reibt sich an der Achse aus: Weg der Achse im Lager × Last (Archard). Ausgeriebene Räder brechen.
func _wear(id: int, s: Dictionary, nm: float) -> void:
	var wc := _c("wheel")
	var k := float(wc.get("bearing_wear_per_nm", 6.7e-7)) * (float(wc.get("grease_wear", 0.25)) if float(carts[id]["grease_m"]) > 0.0 else 1.0)
	for wid in s["wheel_ids"]:
		var mp: MaterialPiece = ctx.material_pieces[int(wid)]
		mp.wear = minf(1.0, mp.wear + nm * k)
		if mp.wear >= 1.0:
			mp.damage = 1.0
			mp.lithic["bore_m"] = float(mp.lithic.get("bore_m", 0.0)) + 0.02
			mp.label = "ausgeriebenes Rad"
			stats["broken"] = int(stats["broken"]) + 1
			fall_apart(id, "ein Rad ist ausgerieben und gebrochen")
			return


## Der Karren geht auseinander: Teile und Ladung bleiben liegen.
func fall_apart(id: int, why: String) -> void:
	var c: Dictionary = carts.get(id, {})
	if c.is_empty():
		return
	unhitch(id)
	unload(id)
	carts.erase(id)
	var p := pos3(c)
	if ctx.assemblies.has(id):
		(ctx.assemblies[id] as Assembly).position = p
		ConstructionSystem.dissolve(ctx, id, why, false)
	ctx.publish({"type": "cart_broken", "actor": 0, "target": id, "position": p, "consequences": {"why": why}, "visibility_m": 12.0}, "warning")


## Teile und Ladung an die Lage des Karrens binden.
func _place(id: int) -> void:
	var c: Dictionary = carts[id]
	var s := spec(id)
	if s.is_empty():
		return
	var p := pos3(c) + Vector3(0, float(s["r"]), 0)
	var a: Assembly = ctx.assemblies[id]
	a.position = p
	for pid in a.part_ids:
		var mp: MaterialPiece = ctx.material_pieces.get(pid, null)
		if mp != null:
			mp.position = p + Vector3(float(a.offsets.get(pid, 0.0)), 0, 0)
	# Ladung: zwei nebeneinander, vier hintereinander, dann die nächste Lage obendrauf
	var f := Vector3(sin(float(c["heading"])), 0, cos(float(c["heading"])))
	var side := Vector3(f.z, 0, -f.x)
	var k := 0
	for oid in c["load"]:
		var col2 := float(k % 2) - 0.5
		var row := float((k / 2) % 4)
		if (c["load"] as Array).size() == 1:
			col2 = 0.0
			row = 1.0
		_move_obj(int(oid), p + side * col2 * 0.2 + f * (row * 0.18 - 0.24) + Vector3(0, float(s["r_axle"]) + 0.04 + 0.13 * float(k / 8), 0))
		k += 1


# ── Rampe ─────────────────────────────────────────

## Zwei Stäbe oder ein breites Brett an eine Stufe legen: Räder kommen hinauf. Steigung höchstens max_slope_deg, der Fuß braucht ebenen Boden.
func place_ramp(cr: Creature, piece_ids: Array, low: Vector2i, high: Vector2i) -> Dictionary:
	var rc := _c("ramp")
	var nav := ctx.nav
	if absi(low.x - high.x) + absi(low.y - high.y) != 1 or not nav.in_bounds(low) or not nav.in_bounds(high):
		return {"ok": false, "message": "eine Rampe verbindet zwei benachbarte Stellen"}
	var dh := nav.ground_y(high) - nav.ground_y(low)
	if dh <= 0.0 or not nav.is_walkable(low) or not nav.is_walkable(high):
		return {"ok": false, "message": "hier ist keine Stufe"}
	var ps: Array = []
	var L := INF
	for id in piece_ids:
		var mp := _free(int(id))
		if mp == null or not mp.material_id in ["wood", "bone", "stone"]:
			return {"ok": false, "message": "#%d taugt nicht als Rampe" % int(id)}
		ps.append(mp)
		L = minf(L, mp.dims_m.x)
	var plank: bool = ps.size() == 1 and (ps[0] as MaterialPiece).shape == "block" and (ps[0] as MaterialPiece).dims_m.z >= float(rc.get("plank_min_w_m", 0.25))
	if not plank and (ps.size() != 2 or (ps[0] as MaterialPiece).shape != "rod" or (ps[1] as MaterialPiece).shape != "rod"):
		return {"ok": false, "message": "eine Rampe braucht zwei Stäbe oder ein breites Brett"}
	if dh / maxf(0.01, L) > sin(deg_to_rad(float(rc.get("max_slope_deg", 30.0)))):
		return {"ok": false, "message": "zu kurz: %.2f m für %.2f m Höhe" % [L, dh]}
	var dir := low - high
	var n := int(ceilf(sqrt(maxf(0.0, L * L - dh * dh)) / nav.cell))
	for k in range(0, n):
		var q := low + dir * k
		if not nav.in_bounds(q) or not nav.is_walkable(q) or nav.ground[q.x + nav.w * q.y] != nav.ground[low.x + nav.w * low.y]:
			return {"ok": false, "message": "vor der Stufe ist kein ebener Platz für den Fuß der Rampe"}
	for id in ramps:
		if ramps[id]["low"] == [low.x, low.y] and ramps[id]["high"] == [high.x, high.y]:
			return {"ok": false, "message": "hier liegt schon eine Rampe"}
	var mid := (nav.col_center(low) + nav.col_center(high)) * 0.5 + Vector3(float(dir.x), 0, float(dir.y)) * sqrt(maxf(0.0, L * L - dh * dh)) * 0.5
	mid.y = (nav.ground_y(low) + nav.ground_y(high)) * 0.5
	for mp in ps:
		if cr != null and cr.held_object_id == (mp as MaterialPiece).id:
			ToolUseSystem.release_at(ctx, cr, mid, "Rampe gelegt")
		(mp as MaterialPiece).position = mid
	var rid: int = (ps[0] as MaterialPiece).id
	ramps[rid] = {"pieces": ps.map(func(m): return m.id), "low": [low.x, low.y], "high": [high.x, high.y], "len_m": L, "by": cr.id if cr != null else 0, "pos": [mid.x, mid.y, mid.z]}
	nav.add_link(low, high, rid, "rampe")
	stats["ramps"] = int(stats["ramps"]) + 1
	ctx.publish({"type": "ramp_placed", "actor": cr.id if cr != null else 0, "target": rid, "position": mid, "consequences": {"len_m": snappedf(L, 0.01), "height_m": dh}, "visibility_m": 8.0})
	return {"ok": true, "id": rid, "message": "Rampe %.2f m für %.2f m Höhe (%.0f°)" % [L, dh, rad_to_deg(asin(dh / L))]}


## Rampe, zu der ein Stück gehört (0 = zu keiner).
func ramp_of_piece(pid: int) -> int:
	for rid in ramps:
		if pid in (ramps[rid]["pieces"] as Array):
			return int(rid)
	return 0


## Lage eines Rampenstücks für die Darstellung: der Fuß auf dem Boden davor, der Kopf auf der Kante. Modell entlang +x, Ursprung Mitte unten.
func ramp_transform(pid: int) -> Transform3D:
	var r: Dictionary = ramps[ramp_of_piece(pid)]
	var g := ramp_geo(ramp_of_piece(pid))
	var d := Vector3((g["dir"] as Vector2).x, 0, (g["dir"] as Vector2).y)
	var L := float(g["len"])
	var dh := float(g["dh"])
	var run := float(g["run"])
	var head := Vector3((g["head"] as Vector2).x, float(g["y"]) + dh, (g["head"] as Vector2).y)
	var n := (r["pieces"] as Array).size()
	var side := Vector3(-d.z, 0, d.x) * (0.0 if n < 2 else (float((r["pieces"] as Array).find(pid)) - 0.5) * 0.36)
	var x := (d * run + Vector3(0, dh, 0)) / maxf(0.01, L)
	var z := Vector3(-d.z, 0, d.x)
	return Transform3D(Basis(x, z.cross(x), z), head + d * 0.06 + side - x * L * 0.5)


func remove_ramp(rid: int) -> void:
	if ramps.has(rid):
		ctx.nav.remove_links_of(rid)
		ramps.erase(rid)


## Trägt die Rampe den Karren? Jeder Stab trägt die halbe Last; am stärksten biegt er sich, wenn sie in der Mitte steht (Moment ~ 4·t·(1−t)).
## Bricht er, rollt der Karren zurück an den Fuß.
func _ramp_holds(rid: int, id: int, t: float) -> bool:
	var r: Dictionary = ramps[rid]
	var c: Dictionary = carts[id]
	var w := (load_kg(c) + float(spec(id)["kg"])) * MechanicsPhysics.G / float(maxi(1, (r["pieces"] as Array).size())) * 4.0 * t * (1.0 - t)
	var sigma := float(HeavyWork.lcfg(ctx, "lever").get("wood_bend_pa", 4.0e7))
	for pid in r["pieces"]:
		var mp: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if mp == null:
			continue
		var hold := MechanicsPhysics.beam_max_n(mp.dims_m.x, mp.dims_m.y, sigma) if mp.shape == "rod" else 2.0 / 3.0 * sigma * mp.dims_m.z * mp.dims_m.y * mp.dims_m.y / maxf(0.01, mp.dims_m.x)
		if w > hold * (1.0 - mp.damage):
			mp.damage = 1.0
			mp.label = "gebrochener Stab"
			mp.lithic["broken"] = true
			unhitch(id, "die Rampe ist gebrochen")
			var foot := pos3(c)
			remove_ramp(rid)
			stats["broken"] = int(stats["broken"]) + 1
			ctx.publish({"type": "ramp_broken", "actor": 0, "target": rid, "position": foot, "consequences": {"load_n": snappedf(w, 1.0), "hold_n": snappedf(hold, 1.0)}, "visibility_m": 12.0}, "warning")
			return false
	return true


# ── Heben: Seilaufzug und Winde ───────────────────

## Wie lang muss das Seil für diese Baustelle sein (Tiefe unter der Plattform)?
func rope_need_m(s: Structure) -> float:
	var c := _lift_cols(s)
	return _rope_for(str(BuildingSystem.bp(ctx, s.blueprint).get("lift", "")), maxf(0.0, s.position.y - ctx.nav.ground_y(c["shaft"]))) if not c.is_empty() else 0.0


## Seillänge für die Tiefe d. Aufzug: zwei tragende Stränge und der Strang, an dem der Fahrende zieht. Winde: ein Strang, über die Rolle zur Trommel.
func _rope_for(kind: String, d: float) -> float:
	return 3.0 * d + 2.1 if kind == "aufzug" else d + 3.2


## Schacht (unter der Plattform) und Rand (Spalte des vorderen Pfostens) eines Hebewerks.
func _lift_cols(s: Structure) -> Dictionary:
	if s == null or not BuildingSystem.bp(ctx, s.blueprint).has("lift"):
		return {}
	var shaft := ctx.nav.world_to_col(s.position)
	var rim := ctx.nav.world_to_col(StructureSystem.slot_world(s, 0))
	return {"shaft": shaft, "rim": rim} if ctx.nav.in_bounds(shaft) and ctx.nav.in_bounds(rim) else {}


## Was kann dieses Hebewerk? Alles aus den verbauten Teilen und der Tiefe. ok = benutzbar; why = Grund oder Beschreibung.
## max_n: größte Last am Haken (Ausleger auf Biegung, vorderer Pfosten auf Knicken, hintere Bindung auf Zug).
func lift_spec(sid: int) -> Dictionary:
	var s: Structure = ctx.structures.get(sid, null)
	var cols := _lift_cols(s)
	if cols.is_empty():
		return {}
	var kind := str(BuildingSystem.bp(ctx, s.blueprint)["lift"])
	var out := {"ok": false, "kind": kind, "why": "unfertig", "top": s.position.y, "low": ctx.nav.ground_y(cols["shaft"]), "shaft": cols["shaft"], "rim": cols["rim"]}
	if s.status != "fertig":
		return out
	var p := {}
	for i in s.slots.size():
		p[BuildingSystem.role_of(ctx, s, i) + str(i)] = ctx.material_pieces.get(int(s.slots[i]["part_id"]), null)
	var by := func(role: String) -> Array:
		var r: Array = []
		for i in s.slots.size():
			if BuildingSystem.role_of(ctx, s, i) == role and ctx.material_pieces.has(int(s.slots[i]["part_id"])):
				r.append(ctx.material_pieces[int(s.slots[i]["part_id"])])
		return r
	var beam: MaterialPiece = by.call("ausleger")[0]
	var posts: Array = by.call("pfosten_hoch")
	var rope: MaterialPiece = by.call("hubseil")[0]
	var deck: MaterialPiece = by.call("plattform")[0]
	var st := _c("strength")
	var sf := float(st.get("safety", 2.0))
	var sigma := float(HeavyWork.lcfg(ctx, "lever").get("wood_bend_pa", 4.0e7)) / sf
	var x0 := absf(float(s.slots[0]["local"][0]))
	var x1 := absf(float(s.slots[1]["local"][0])) - x0
	var bn := sigma * PI * pow(beam.dims_m.y, 3.0) / 32.0 / x0
	var pn := MechanicsPhysics.column_max_n(1.35, (posts[0] as MaterialPiece).dims_m.y, float(st.get("wood_e_pa", 9.0e9))) / sf * x1 / (x0 + x1)
	var tie := INF
	for j in s.joints:
		if int(j["joint"]) == 1:
			tie = float(j["hold_n"]) * float(_c("lift").get("tie_wraps", 4.0)) * x1 / x0          # Schnur mehrfach um Pfosten und Ausleger
	out["rope_m"] = FiberSystem.length_of(rope)
	out["rope_n"] = float(rope.lithic.get("break_n", 0.0)) * (1.0 - rope.wear)
	out["rope_id"] = rope.id
	out["deck_id"] = deck.id
	out["deck_kg"] = deck.mass_kg + rope.mass_kg * 0.5
	out["deck_h"] = minf(deck.dims_m.x, minf(deck.dims_m.y, deck.dims_m.z))
	out["max_n"] = minf(bn, minf(pn, tie))
	var d: float = float(out["top"]) - float(out["low"])
	out["depth"] = d
	out["reach"] = (float(out["rope_m"]) - 2.1) / 3.0 if kind == "aufzug" else float(out["rope_m"]) - 3.2
	if kind == "aufzug":
		out["strands"] = 2
		out["eta"] = float(_c("tackle").get("eta_sheave", 0.9))
	else:
		var drum: MaterialPiece = by.call("trommel")[0]
		var crank: MaterialPiece = by.call("kurbel")[0]
		out["r_drum"] = drum.dims_m.y * 0.5 + rope.dims_m.y * 0.5
		out["r_crank"] = crank.dims_m.x * 0.5
		out["eta"] = float(_c("winch").get("eta", 0.75)) * float(_c("tackle").get("eta_sheave", 0.9))
	if d < 0.4:
		out["why"] = "hier geht es nicht in die Tiefe"
	elif d > float(out["reach"]) + 0.01:
		out["why"] = "das Seil ist zu kurz (reicht %.1f von %.1f m)" % [out["reach"], d]
	elif d > float(_c("lift").get("max_depth_m", 30.0)):
		out["why"] = "zu tief"
	else:
		out["ok"] = true
		out["why"] = "%s %.1f m tief, trägt %.0f kg (Seil hält %.0f N)" % ["Seilaufzug" if kind == "aufzug" else "Winde", d, float(out["max_n"]) / MechanicsPhysics.G, float(out["rope_n"])]
	return out


## Ein Teil des Hebewerks wurde gesetzt, gebunden oder entfernt.
func on_lift_changed(s: Structure) -> void:
	if not lifts.has(s.id):
		lifts[s.id] = {"y": s.position.y, "load": [], "rider": 0, "link": []}
	_lift_link(s.id)


## Weg zwischen Rand und Grund in der Wegsuche: nur für einen benutzbaren Seilaufzug (an der Winde kommt niemand allein wieder hoch).
func _lift_link(sid: int) -> void:
	var l: Dictionary = lifts[sid]
	var sp := lift_spec(sid)
	var want: Array = []
	if not sp.is_empty() and sp["ok"] and str(sp["kind"]) == "aufzug" and ctx.nav.is_walkable(sp["shaft"]):
		want = [(sp["shaft"] as Vector2i).x, (sp["shaft"] as Vector2i).y, int(roundf(float(sp["depth"]) / ctx.nav.cell))]
	if want == l["link"]:
		return
	ctx.nav.remove_links_of(sid)
	l["link"] = want
	if want.is_empty():
		return
	var sh: Vector2i = sp["shaft"]
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = sh + o
		if ctx.nav.in_bounds(q) and ctx.nav.is_walkable(q) and absf(ctx.nav.ground_y(q) - float(sp["top"])) < 0.01:
			ctx.nav.add_link(sh, q, sid, "lift")


## Aufzug, der in dieser Spalte hängt (0 = keiner).
func lift_at(col: Vector2i) -> int:
	for sid in lifts:
		var k: Array = lifts[sid]["link"]
		if k.size() == 3 and int(k[0]) == col.x and int(k[1]) == col.y:
			return int(sid)
	return 0


## Kräfte beim Fahren: W Gewicht am Haken [N], hand: Zug an der Hand, v: Fahrt aufwärts [m/s].
func ride_forces(sp: Dictionary, cr: Creature, kg: float) -> Dictionary:
	var w := (float(sp["deck_kg"]) + kg) * MechanicsPhysics.G
	var p := float(_c("lift").get("power_w_per_kg", 1.8)) * cr.mass_kg * clampf(float(cr.caps.get("grasp", 1.0)), 0.0, 1.0)
	if str(sp["kind"]) == "aufzug":
		var n := int(sp["strands"])
		var t := MechanicsPhysics.tackle_hand_n(w, n, float(sp["eta"]), true)
		var ratio := MechanicsPhysics.tackle_ratio(n, true)
		return {"w": w, "hand": t, "rope": t, "v": MechanicsPhysics.lift_speed(w, p, w / (t * ratio), ratio, float(_c("lift").get("hand_m_s", 0.8))), "ratio": ratio}
	var h := MechanicsPhysics.winch_hand_n(w, float(sp["r_drum"]), float(sp["r_crank"]), float(sp["eta"]))
	var r2 := float(sp["r_crank"]) / float(sp["r_drum"])
	return {"w": w, "hand": h, "rope": w, "v": MechanicsPhysics.lift_speed(w, p, float(sp["eta"]), r2, float(_c("winch").get("hand_speed_m_s", 0.8))), "ratio": r2}


func rider_kg(cr: Creature) -> float:
	return cr.mass_kg + (ConstructionSystem.mass_of(ctx, cr.held_object_id) if cr.held_object_id != 0 else 0.0) + (float((ctx.items[cr.carried_item_id] as FoodItem).mass_kg) if ctx.items.has(cr.carried_item_id) else 0.0)


## Ein Takt am Seilaufzug: Plattform holen, aufsteigen, fahren. up: hinauf. Rückgabe {"ok", "done", "what"}; ok = false: geht nicht (Grund in what).
func ride(cr: Creature, sid: int, up: bool, dt: float) -> Dictionary:
	var sp := lift_spec(sid)
	if sp.is_empty() or not sp["ok"] or str(sp["kind"]) != "aufzug":
		return {"ok": false, "done": false, "what": "der Aufzug ist nicht benutzbar (%s)" % str(sp.get("why", "weg"))}
	var l: Dictionary = lifts[sid]
	var low := float(sp["low"])
	var top := float(sp["top"])
	if int(l["rider"]) != cr.id:
		var on := _step_on(cr, sid, sp, low if up else top, dt)
		if not on["done"]:
			return on
	var f := ride_forces(sp, cr, rider_kg(cr) + _lift_load_kg(l))
	if up and float(f["hand"]) > HeavyWork.push_n(ctx, cr):
		if float(l["y"]) <= low + 0.05:
			_step_off(cr, sid)
		return {"ok": false, "done": false, "what": "zu schwer: %.0f N am Seil, das Wesen zieht %.0f N" % [f["hand"], HeavyWork.push_n(ctx, cr)]}
	if _overload(sid, sp, f, cr):
		return {"ok": false, "done": false, "what": "das Hebewerk ist gebrochen"}
	var goal := top if up else low
	var v := float(f["v"]) if up else minf(float(_c("lift").get("down_m_s", 0.5)), float(_c("lift").get("hand_m_s", 0.8)) / float(f["ratio"]) * 2.0)
	var step := minf(absf(goal - float(l["y"])), v * dt)
	l["y"] = move_toward(float(l["y"]), goal, step)
	cr.position.y = float(l["y"]) + (float(sp["deck_h"]) if absf(float(l["y"]) - goal) > 0.001 else 0.0)
	cr.pull_w = float(f["hand"]) * step * float(f["ratio"]) / maxf(1.0e-9, dt) / float(_c("cart").get("muscle_eff", 0.25)) if up else 6.0
	if up:
		stats["lifted_kg_m"] = float(stats["lifted_kg_m"]) + (rider_kg(cr) + _lift_load_kg(l)) * step
	_place_lift(sid, sp)
	if absf(float(l["y"]) - goal) > 0.001:
		return {"ok": true, "done": false, "what": "fährt hinauf" if up else "fährt hinunter"}
	if not up:          # oben gehört die Plattform noch dem Wesen, bis es hinübergetreten ist (on_platform)
		_step_off(cr, sid)
		_trip(sid, sp, float(f["rope"]))
	return {"ok": true, "done": true, "what": "ist oben" if up else "ist unten"}


## Plattform zu der Höhe holen, auf der das Wesen steht, und aufsteigen. done = steht darauf.
func _step_on(cr: Creature, sid: int, sp: Dictionary, here: float, dt: float) -> Dictionary:
	var l: Dictionary = lifts[sid]
	if int(l["rider"]) != 0:
		return {"ok": true, "done": false, "what": "wartet auf den Aufzug"}
	if absf(float(l["y"]) - here) > 0.03:          # leere Plattform heranziehen oder ablassen
		var e := ride_forces(sp, cr, 0.0)
		var up: bool = here > float(l["y"])
		var dy := minf(absf(float(l["y"]) - here), (float(e["v"]) if up else float(_c("lift").get("down_m_s", 0.5))) * dt)
		l["y"] = move_toward(float(l["y"]), here, dy)
		cr.pull_w = float(e["hand"]) * dy * float(e["ratio"]) / maxf(1.0e-9, dt) / float(_c("cart").get("muscle_eff", 0.25)) if up else 4.0
		_place_lift(sid, sp)
		return {"ok": true, "done": false, "what": "holt die Plattform"}
	# Traut es dem Ding? Es schätzt, wie straff Seil und Ausleger würden – ungenau; Vorsichtige steigen früher nicht auf
	var g := ride_forces(sp, cr, rider_kg(cr) + _lift_load_kg(l))
	var risk := maxf(float(g["rope"]) / maxf(1.0, float(sp["rope_n"])), float(g["w"]) / maxf(1.0, float(sp["max_n"]) * float(_c("strength").get("safety", 2.0))))
	if risk * cr.rng.randf_range(0.75, 1.15) > 1.0 - 0.4 * cr.personality.v("vorsicht"):
		return {"ok": false, "done": false, "what": "traut dem Seil nicht (%.0f %% der Reißkraft)" % (risk * 100.0)}
	l["rider"] = cr.id
	cr.lift_id = sid
	return {"ok": true, "done": true, "what": "steht auf der Plattform"}


func _step_off(cr: Creature, sid: int) -> void:
	if lifts.has(sid) and int(lifts[sid]["rider"]) == cr.id:
		lifts[sid]["rider"] = 0
	cr.lift_id = 0


## Senkrechter Teil der Bewegung, solange das Wesen zur Plattform gehört. Rückgabe: was es gerade tut.
func on_platform(cr: Creature, here: Vector2i, dt: float) -> String:
	var sid := cr.lift_id
	var gy := ctx.nav.stand_y(here, cr.position.y)
	if not lifts.has(sid) or int(lifts[sid]["rider"]) != cr.id:
		cr.lift_id = 0
		return ""
	var k: Array = lifts[sid]["link"]
	var over: bool = k.size() == 3 and here == Vector2i(int(k[0]), int(k[1]))
	if not over:
		if cr.path_i < cr.path.size() and k.size() == 3 and cr.path[cr.path_i] == Vector2i(int(k[0]), int(k[1])):
			cr.position.y = move_toward(cr.position.y, gy, 2.5 * dt)
			return "steigt auf"          # noch am Rand, auf dem Weg zur Plattform
		var sp := lift_spec(sid)
		if not sp.is_empty() and sp["ok"]:
			_trip(sid, sp, float(ride_forces(sp, cr, rider_kg(cr))["rope"]))          # die Fahrt hinauf ist zu Ende, sobald es am Rand steht
		_step_off(cr, sid)
		cr.position.y = move_toward(cr.position.y, gy, 2.5 * dt)
		return "steigt ab"
	if cr.path_i < cr.path.size() and ctx.nav.ground_y(cr.path[cr.path_i]) > gy + 0.3 and cr.position.y > ctx.nav.ground_y(cr.path[cr.path_i]) - 0.03:
		cr.position.y = float(lifts[sid]["y"])
		return "ist oben"
	var r := ride(cr, sid, false, dt)
	return str(r["what"])


## Von oben: erst muss die Plattform am Rand stehen, dann tritt das Wesen hinüber (done) und fährt hinunter (ride).
func call_down(cr: Creature, sid: int, dt: float) -> Dictionary:
	var l: Dictionary = lifts.get(sid, {})
	var sp := lift_spec(sid)
	if l.is_empty() or sp.is_empty() or not sp["ok"]:
		return {"ok": false, "done": false, "what": "der Aufzug ist nicht benutzbar"}
	if int(l["rider"]) == cr.id:
		return {"ok": true, "done": true, "what": ""}
	return _step_on(cr, sid, sp, float(sp["top"]), dt)


## Nach jeder Fahrt ist das Seil etwas abgenutzt – umso mehr, je straffer es war.
func _trip(sid: int, sp: Dictionary, rope_n: float) -> void:
	var rope: MaterialPiece = ctx.material_pieces.get(int(sp["rope_id"]), null)
	stats["rides"] = int(stats["rides"]) + 1
	if rope != null:
		rope.wear = minf(1.0, rope.wear + float(_c("lift").get("rope_wear_per_trip", 0.002)) * (0.25 + rope_n / maxf(1.0, float(sp["rope_n"]))))
	if int(stats["rides"]) == 1:
		ctx.publish({"type": "lift_used", "actor": 0, "target": sid, "position": (ctx.structures[sid] as Structure).position, "consequences": {"depth_m": snappedf(float(sp["depth"]), 0.1)}, "visibility_m": 10.0})


func _lift_load_kg(l: Dictionary) -> float:
	var kg := 0.0
	for o in l["load"]:
		kg += obj_kg(int(o))
	return kg


## Hält alles? Reißt das Seil oder bricht der Ausleger, fällt die Plattform mit allem, was darauf ist (M8).
func _overload(sid: int, sp: Dictionary, f: Dictionary, cr: Creature) -> bool:
	var why := ""
	if float(f["rope"]) > float(sp["rope_n"]):
		why = "das Seil reißt (%.0f N, es hält %.0f N)" % [f["rope"], sp["rope_n"]]
	elif float(f["w"]) > float(sp["max_n"]) * float(_c("strength").get("safety", 2.0)):
		why = "der Ausleger bricht (%.0f N)" % float(f["w"])
	if why == "":
		return false
	break_lift(sid, sp, cr, why, float(f["rope"]) > float(sp["rope_n"]))
	return true


func break_lift(sid: int, sp: Dictionary, cr: Creature, why: String, rope_broke: bool) -> void:
	var l: Dictionary = lifts[sid]
	var s: Structure = ctx.structures[sid]
	var h := float(l["y"]) - float(sp["low"])
	if cr != null:
		_step_off(cr, sid)
	l["rider"] = 0
	l["y"] = float(sp["low"])
	stats["broken"] = int(stats["broken"]) + 1
	if rope_broke:
		var rope: MaterialPiece = ctx.material_pieces.get(int(sp["rope_id"]), null)
		if rope != null:
			var kept := rope.lithic.duplicate()
			var sr := AbrasionSystem.split_piece(ctx, rope, 0.5)
			for id in sr.get("ids", []):
				var p: MaterialPiece = ctx.material_pieces[int(id)]
				p.lithic = {"kind": "cord", "quality": kept.get("quality", 0.5), "twist": kept.get("twist", 0.6), "break_n": float(kept.get("break_n", 0.0)) * 0.8, "length_m": snappedf(p.dims_m.x, 0.0001), "diameter_m": kept.get("diameter_m", p.dims_m.y)}
				p.label = "gerissenes Seil"
				p.position = ctx.nav.col_center(sp["shaft"]) + Vector3(0.1, 0, 0.1)
	else:
		for i in s.slots.size():
			if BuildingSystem.role_of(ctx, s, i) == "ausleger":
				var beam: MaterialPiece = ctx.material_pieces.get(int(s.slots[i]["part_id"]), null)
				if beam != null:
					beam.damage = 1.0
					beam.label = "gebrochener Ausleger"
					s.slots[i]["part_id"] = 0
					beam.structure_id = 0
					beam.position = ctx.nav.col_center(sp["rim"])
	s.status = "beschädigt"
	s.add_history(ctx.now(), why)
	_place_lift(sid, sp)
	_lift_link(sid)
	if cr != null and h > 0.0:
		drop(cr, h, why)
	ctx.publish({"type": "lift_broken", "actor": cr.id if cr != null else 0, "target": sid, "position": s.position, "consequences": {"why": why, "height_m": snappedf(h, 0.1)}, "visibility_m": 15.0}, "warning")


## Sturz aus der Höhe h: Schaden aus der Aufprallenergie je Kilogramm über einer Höhe, die jeder Körper abfängt.
func drop(cr: Creature, h: float, why: String) -> float:
	var lc := _c("lift")
	var dmg := clampf((h - float(lc.get("fall_safe_m", 1.0))) * MechanicsPhysics.G * float(lc.get("fall_damage_per_j_kg", 0.004)), 0.0, 1.0)
	cr.position.y = ctx.nav.stand_y(ctx.nav.world_to_col(cr.position), cr.position.y - h)
	stats["falls"] = int(stats["falls"]) + 1
	if dmg > 0.0:
		cr.health.damage_part(cr.plan, cr.plan.root_id(), dmg, "Sturz aus %.1f m (%s)" % [h, why], ctx.now(), true)
	return dmg


## Plattform, Seil und Ladung an ihre Höhe setzen.
func _place_lift(sid: int, sp: Dictionary) -> void:
	var l: Dictionary = lifts[sid]
	var s: Structure = ctx.structures.get(sid, null)
	if s == null:
		return
	var deck: MaterialPiece = ctx.material_pieces.get(int(sp.get("deck_id", 0)), null)
	if deck != null:
		deck.position.y = float(l["y"]) + 0.01
	for i in s.slots.size():          # die untere Rolle hängt an der Plattform
		if BuildingSystem.role_of(ctx, s, i) == "rolle" and float((s.slots[i]["local"] as Array)[1]) < 1.0:
			var pul: MaterialPiece = ctx.material_pieces.get(int(s.slots[i]["part_id"]), null)
			if pul != null:
				pul.position.y = float(l["y"]) + float((s.slots[i]["local"] as Array)[1])
	var k := 0
	for o in l["load"]:
		_move_obj(int(o), Vector3(s.position.x + 0.1 * float(k % 3) - 0.1, float(l["y"]) + float(sp.get("deck_h", 0.02)) + 0.02, s.position.z + 0.12 * float((k / 3) % 3) - 0.1))
		k += 1


## Etwas auf die Plattform legen (sie muss auf der Höhe des Wesens stehen) bzw. herunternehmen.
func stow_lift(cr: Creature, sid: int, oid: int = 0) -> Dictionary:
	var sp := lift_spec(sid)
	if sp.is_empty() or not sp["ok"]:
		return {"ok": false, "message": "das Hebewerk ist nicht benutzbar"}
	var l: Dictionary = lifts[sid]
	var o := oid if oid != 0 else (cr.held_object_id if cr.held_object_id != 0 else cr.carried_item_id)
	var held := o != 0 and (o == cr.held_object_id or o == cr.carried_item_id)
	var p = ctx.position_of(o) if o != 0 else null
	if p == null or o in (l["load"] as Array):
		return {"ok": false, "message": "nichts zum Aufladen"}
	if ctx.distance_xz(cr.position, (ctx.structures[sid] as Structure).position) > 1.3 or absf(cr.position.y - float(l["y"])) > 0.6:
		return {"ok": false, "message": "die Plattform ist nicht hier"}
	if not held and (ConstructionSystem.carrier_of(ctx, o) != 0 or ctx.distance_xz(cr.position, p) > 1.6 or absf((p as Vector3).y - cr.position.y) > 0.8):
		return {"ok": false, "message": "#%d ist nicht in Reichweite" % o}
	if (float(sp["deck_kg"]) + _lift_load_kg(l) + obj_kg(o)) * MechanicsPhysics.G > float(sp["max_n"]):
		return {"ok": false, "code": "over_capacity", "message": "zu schwer für das Hebewerk"}
	if held and o == cr.held_object_id:
		ToolUseSystem.release_at(ctx, cr, (ctx.structures[sid] as Structure).position, "auf die Plattform gelegt")
	elif held:
		(ctx.items[o] as FoodItem).carrier_id = 0
		cr.carried_item_id = 0
	(l["load"] as Array).append(o)
	_place_lift(sid, sp)
	return {"ok": true, "message": "auf der Plattform (%.1f kg)" % _lift_load_kg(l)}


func unload_lift(cr: Creature, sid: int, oid: int = 0) -> Array:
	var out: Array = []
	var l: Dictionary = lifts.get(sid, {})
	if l.is_empty() or ctx.distance_xz(cr.position, (ctx.structures[sid] as Structure).position) > 1.3 or absf(cr.position.y - float(l["y"])) > 0.6:
		return out
	for o in (l["load"] as Array).duplicate():
		if oid != 0 and int(o) != oid:
			continue
		(l["load"] as Array).erase(o)
		_move_obj(int(o), cr.position + Vector3(0.15 * float(out.size() % 3), 0.02, 0.15 * float(out.size() / 3)))
		out.append(int(o))
	return out


## Ein Takt an der Kurbel der Winde. Rückgabe {"ok", "done", "message"}.
func crank(cr: Creature, sid: int, up: bool, dt: float) -> Dictionary:
	var sp := lift_spec(sid)
	if sp.is_empty() or not sp["ok"] or str(sp["kind"]) != "winde":
		return {"ok": false, "message": "keine benutzbare Winde (%s)" % str(sp.get("why", ""))}
	var l: Dictionary = lifts[sid]
	var f := ride_forces(sp, cr, _lift_load_kg(l))
	if up and float(f["hand"]) > HeavyWork.push_n(ctx, cr):
		return {"ok": false, "code": "too_heavy", "message": "zu schwer: %.0f N an der Kurbel, das Wesen drückt %.0f N" % [f["hand"], HeavyWork.push_n(ctx, cr)]}
	if _overload(sid, sp, f, null):
		return {"ok": false, "message": "das Hebewerk ist gebrochen"}
	var goal := float(sp["top"]) if up else float(sp["low"])
	var step := minf(absf(goal - float(l["y"])), (float(f["v"]) if up else float(_c("lift").get("down_m_s", 0.5))) * dt)
	l["y"] = move_toward(float(l["y"]), goal, step)
	cr.pull_w = float(f["w"]) * step / float(sp["eta"]) / maxf(1.0e-9, dt) / float(_c("cart").get("muscle_eff", 0.25)) if up else 6.0
	if up:
		stats["lifted_kg_m"] = float(stats["lifted_kg_m"]) + _lift_load_kg(l) * step
	_place_lift(sid, sp)
	if absf(float(l["y"]) - goal) > 0.001:
		return {"ok": true, "done": false, "message": "kurbelt"}
	_trip(sid, sp, float(f["rope"]))
	return {"ok": true, "done": true, "message": "die Plattform ist %s" % ("oben" if up else "unten")}


## Wo stellt man ein Hebewerk für diesen Schacht und diesen Rand auf? {"ok", "pos", "heading", "why"}: Rand und die Spalte dahinter müssen gleich
## hoch und frei sein, der Schacht wenigstens zwei Zellen tiefer.
func site_for(shaft: Vector2i, rim: Vector2i) -> Dictionary:
	var nav := ctx.nav
	var d := rim - shaft
	if absi(d.x) + absi(d.y) != 1 or not nav.in_bounds(shaft) or not nav.in_bounds(rim + d):
		return {"ok": false, "why": "Schacht und Rand müssen nebeneinander liegen"}
	var top := nav.ground_y(rim)
	if top - nav.ground_y(shaft) < 2.0 * nav.cell - 0.01:
		return {"ok": false, "why": "nicht tief genug"}
	if not nav.is_walkable(rim) or not nav.is_walkable(rim + d) or absf(nav.ground_y(rim + d) - top) > 0.01 or not nav.is_walkable(shaft):
		return {"ok": false, "why": "kein ebener Platz am Rand oder kein Stand unten"}
	for sid in lifts:
		if ctx.structures.has(sid) and ctx.distance_xz((ctx.structures[sid] as Structure).position, nav.col_center(shaft)) < 0.4:
			return {"ok": false, "why": "hier steht schon ein Hebewerk"}
	var p := nav.col_center(shaft)
	p.y = top
	return {"ok": true, "pos": p, "heading": atan2(-float(d.y), float(d.x)), "why": ""}


# ── Takt, Speichern, Prüfung ──────────────────────

var _sec: float = 0.0


func tick(dt: float) -> void:
	_sec += dt
	var slow := _sec >= 1.0
	if slow:
		_sec = 0.0
	for id in carts.keys():
		var c: Dictionary = carts[id]
		var s := spec(int(id))
		if s.is_empty():
			fall_apart(int(id), "ein Teil fehlt")
			continue
		if not (c["team"] as Array).is_empty():
			_roll(int(id), s, dt)
		if slow and carts.has(id):
			_slow(int(id))
	if slow:
		for rid in ramps.keys():
			var r: Dictionary = ramps[rid]
			var gone := false
			for pid in r["pieces"]:
				var mp := _free(int(pid))
				gone = gone or mp == null or mp.carrier_id != 0 or mp.damage >= 1.0 or mp.position.distance_to(Vector3(float(r["pos"][0]), float(r["pos"][1]), float(r["pos"][2]))) > 0.4
			var lo := Vector2i(int(r["low"][0]), int(r["low"][1]))
			var hi := Vector2i(int(r["high"][0]), int(r["high"][1]))
			if gone or absf(ctx.nav.ground_y(hi) - ctx.nav.ground_y(lo) - float(ctx.nav.link_of(lo, hi).get("dh_cells", -99)) * ctx.nav.cell) > 0.01:
				remove_ramp(int(rid))
		for sid in lifts.keys():
			_slow_lift(int(sid))


## Jede Sekunde: Weg neu, wenn der Schacht tiefer oder flacher geworden ist oder ein Teil fehlt; Ladung und Fahrende prüfen.
func _slow_lift(sid: int) -> void:
	if not ctx.structures.has(sid):
		ctx.nav.remove_links_of(sid)
		lifts.erase(sid)
		return
	var l: Dictionary = lifts[sid]
	var sp := lift_spec(sid)
	_lift_link(sid)
	for o in (l["load"] as Array).duplicate():
		var oid := int(o)
		var there: bool = ctx.items.has(oid) and (ctx.items[oid] as FoodItem).carrier_id == 0 or ConstructionSystem.is_object(ctx, oid) and ConstructionSystem.carrier_of(ctx, oid) == 0
		if not there:
			(l["load"] as Array).erase(o)
	if int(l["rider"]) != 0:
		var cr := ctx.creature(int(l["rider"]))
		if cr == null or not cr.alive or ctx.distance_xz(cr.position, (ctx.structures[sid] as Structure).position) > 0.9:
			l["rider"] = 0
			if cr != null:
				cr.lift_id = 0
	var y := clampf(float(l["y"]), minf(float(sp.get("low", l["y"])), float(sp.get("top", l["y"]))), float(sp.get("top", l["y"])))
	if absf(y - float(l["y"])) > 0.001:
		l["y"] = y
	_place_lift(sid, sp)


func _slow(id: int) -> void:
	var c: Dictionary = carts[id]
	for o in (c["load"] as Array).duplicate():
		var oid := int(o)
		var there: bool = ctx.items.has(oid) and (ctx.items[oid] as FoodItem).carrier_id == 0 or ConstructionSystem.is_object(ctx, oid) and ConstructionSystem.carrier_of(ctx, oid) == 0
		if not there:
			(c["load"] as Array).erase(o)
	var a: Assembly = ctx.assemblies[id]
	if a.carrier_id != 0:                      # jemand trägt den ganzen Karren: Ladung fällt, die Lage wandert mit
		unhitch(id)
		unload(id)
		c["pos"] = [a.position.x, a.position.z]
		return
	var p := pos3(c)
	if c.has("ramp") and not ramps.has(int(c["ramp"])):          # die Rampe ist unter ihm weg
		_to_foot(id, int(c["ramp"]))
	var y := ctx.nav.stand_y(ctx.nav.world_to_col(pos3(c)), float(c["y"]))
	if not c.has("ramp") and absf(y - float(c["y"])) > 0.01:
		c["y"] = y
	if a.position.distance_to(pos3(c) + Vector3(0, float(spec(id)["r"]), 0)) > 0.02:
		_place(id)


func audit() -> Array:
	var out: Array = []
	var seen := {}
	for id in carts:
		var c: Dictionary = carts[id]
		if spec(int(id)).is_empty():
			out.append("Karren #%d hat nicht alle Teile" % int(id))
		for aid in c["team"]:
			var ac := ctx.actor(int(aid))
			if ac == null or (int(aid) == int(c["team"][0]) and ac.pull_id != int(id)):
				out.append("Karren #%d: #%d zieht nicht" % [int(id), int(aid)])
		for oid in c["load"]:
			if seen.has(int(oid)):
				out.append("Ladung #%d liegt doppelt auf einem Karren" % int(oid))
			seen[int(oid)] = true
			if ctx.boats != null and ctx.boats.load_of(int(oid)) != 0:
				out.append("Ladung #%d liegt auf einem Karren und in einem Boot" % int(oid))
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if cr.pull_id != 0 and (not carts.has(cr.pull_id) or not cid in carts[cr.pull_id]["team"]):
			out.append("Wesen #%d meint, Karren #%d zu ziehen" % [cid, cr.pull_id])
	for rid in ramps:
		for pid in ramps[rid]["pieces"]:
			if not ctx.material_pieces.has(int(pid)):
				out.append("Rampe #%d: Teil #%d fehlt" % [int(rid), int(pid)])
	for sid in lifts:
		if not ctx.structures.has(int(sid)):
			out.append("Hebewerk #%d: das Bauwerk fehlt" % int(sid))
		for oid in lifts[sid]["load"]:
			if seen.has(int(oid)):
				out.append("Ladung #%d liegt doppelt" % int(oid))
			seen[int(oid)] = true
	return out


func to_dict() -> Dictionary:
	var cs := {}
	for id in SaveManager.sorted_keys(carts):
		cs[str(int(id))] = (carts[id] as Dictionary).duplicate(true)
	var rs := {}
	for id in SaveManager.sorted_keys(ramps):
		rs[str(int(id))] = (ramps[id] as Dictionary).duplicate(true)
	var ls := {}
	for id in SaveManager.sorted_keys(lifts):
		ls[str(int(id))] = (lifts[id] as Dictionary).duplicate(true)
	return {"carts": cs, "ramps": rs, "lifts": ls, "stats": stats.duplicate()}


func from_dict(d: Dictionary) -> void:
	carts.clear()
	ramps.clear()
	for k in d.get("carts", {}):
		var c: Dictionary = (d["carts"][k] as Dictionary).duplicate(true)
		if c.has("ramp"):
			c["ramp"] = int(c["ramp"])
		c["load"] = (c["load"] as Array).map(func(v): return int(v))
		c["team"] = (c["team"] as Array).map(func(v): return int(v))
		c["by"] = int(c["by"])
		carts[int(k)] = c
		for i in (c["team"] as Array).size():
			var ac := ctx.actor(int(c["team"][i]))
			if ac != null and i == 0:
				ac.pull_id = int(k)
	for k in d.get("ramps", {}):
		var r: Dictionary = (d["ramps"][k] as Dictionary).duplicate(true)
		r["pieces"] = (r["pieces"] as Array).map(func(v): return int(v))
		r["low"] = [int(r["low"][0]), int(r["low"][1])]
		r["high"] = [int(r["high"][0]), int(r["high"][1])]
		r["by"] = int(r["by"])
		ramps[int(k)] = r
		ctx.nav.add_link(Vector2i(r["low"][0], r["low"][1]), Vector2i(r["high"][0], r["high"][1]), int(k), "rampe")
	lifts.clear()
	for k in d.get("lifts", {}):
		var l: Dictionary = (d["lifts"][k] as Dictionary).duplicate(true)
		l["load"] = (l["load"] as Array).map(func(v): return int(v))
		l["rider"] = int(l["rider"])
		l["link"] = []
		lifts[int(k)] = l
		if int(l["rider"]) != 0 and ctx.creature(int(l["rider"])) != null:
			ctx.creature(int(l["rider"])).lift_id = int(k)
		if ctx.structures.has(int(k)):
			_lift_link(int(k))
	for k in d.get("stats", {}):
		stats[k] = float(d["stats"][k]) if str(k) in ["cart_m", "hauled_kg_m", "rolled_m", "lifted_kg_m"] else int(d["stats"][k])
	for id in carts:
		if not (carts[id]["team"] as Array).is_empty():
			_factor(int(id))
	for cid in ctx.creatures:          # laufende Fuhren: Nummern sind ganze Zahlen
		var h: Dictionary = (ctx.creatures[cid] as Creature).tech.get("haul", {}) if not (ctx.creatures[cid] as Creature).tech.is_empty() else {}
		for k in ["cart", "pick", "storage", "fails", "tries"]:
			if h.has(k):
				h[k] = int(h[k])
		if h.has("skip"):
			h["skip"] = (h["skip"] as Array).map(func(v): return int(v))
		if h.has("ramp"):
			h["ramp"]["rods"] = (h["ramp"]["rods"] as Array).map(func(v): return int(v))
		var mk: Dictionary = (ctx.creatures[cid] as Creature).tech.get("lift_make", {}) if not (ctx.creatures[cid] as Creature).tech.is_empty() else {}
		if not mk.is_empty():
			mk["site"] = int(mk["site"])
			mk["parts"] = (mk["parts"] as Array).map(func(v): return int(v))
