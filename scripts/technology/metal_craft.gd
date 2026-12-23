class_name MetalCraft
extends RefCounted
## Alpha 1.15 (Plan V13–V19): Gießen in zweiteiligen Formen, Metallköpfe mit Schneide oder Spitze, Schäften, Dengeln, Löten, Rohr.
## Ein gegossener Werkzeugkopf trägt lithic {kind: "metallkopf", tool, edges, tip_deg, socket}; seine Funktion (schneiden, hacken,
## stechen, picken) folgt wie bei Stein aus der Geometrie (LithicForm), seine Härte aus Zusammensetzung und Kaltverformung
## (MaterialPiece.work_hardness). Werte: data/config/metallurgy.json.


static func c(k: String) -> Dictionary:
	return AlloySystem.section(k)


static func kind_cfg(cast: String) -> Dictionary:
	var k = (c("casting").get("kinds", {}) as Dictionary).get(cast, {})
	return k if typeof(k) == TYPE_DICTIONARY else {}


static func is_metal(mp: MaterialPiece) -> bool:
	return mp != null and AlloySystem.is_metal(mp.material_id)


# ── Zweiteilige Form ─────────────────────────────

## Zwei gebrannte Hälften mit derselben Hohlform zu einer Form verschnüren. Die Schnur bleibt daran (Masse gebucht).
static func join_mold(ctx: LifeContext, cr: Creature, a_id: int, b_id: int) -> Dictionary:
	var a: MaterialPiece = ctx.material_pieces.get(a_id, null)
	var b: MaterialPiece = ctx.material_pieces.get(b_id, null)
	for p in [a, b]:
		if p == null or str(p.lithic.get("product", "")) != "formhaelfte" or float(p.lithic.get("fired", 0.0)) < 1.0:
			return {"ok": false, "message": "es braucht zwei gebrannte Formhälften"}
		if bool(p.lithic.get("cracked", false)) or p.assembly_id != 0:
			return {"ok": false, "message": "Formhälfte #%d ist gerissen oder verbaut" % p.id}
	if a == b or str(a.lithic.get("cast", "")) != str(b.lithic.get("cast", "")):
		return {"ok": false, "message": "die Hälften passen nicht zusammen"}
	var kc := kind_cfg(str(a.lithic["cast"]))
	if kc.is_empty():
		return {"ok": false, "message": "unbekannte Hohlform"}
	for p2 in [a, b]:
		if cr != null and cr.held_object_id == p2.id:
			cr.held_object_id = 0
			cr.hold_mode = ""
			cr.hold_side = ""
			p2.carrier_id = 0
	a.thermal_energy_j += b.thermal_energy_j
	a.mass_kg += b.mass_kg
	a.lithic["dry_kg"] = float(a.lithic.get("dry_kg", 0.0)) + float(b.lithic.get("dry_kg", 0.0))
	a.lithic["product"] = "gussform2"
	a.lithic["casts"] = 0
	a.shape = "mold"
	a.cavity_m3 = float(kc["cavity_m3"])
	var dm: Array = kc["dims"]
	var v := a.mass_kg / a.material().density + a.cavity_m3
	var x := maxf(float(dm[0]) * 1.35, 0.06)
	var z := maxf(float(dm[2]) * 1.8, 0.04)
	a.dims_m = Vector3(x, v / (x * z), z)
	a.size_m = maxf(x, maxf(a.dims_m.y, z))
	a.label = "Zweiteilige Gussform (%s)" % str(kc["name"])
	a.parent_ids.append(b.id)
	a.visual_version += 1
	StorageSystem.forget_piece(ctx, b.id)
	StructureSystem.forget_piece(ctx, b.id)
	ConstructionSystem.remove_piece(ctx, b.id)
	ctx.publish({"type": "mold_joined", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position,
		"consequences": {"mold": a.id, "cast": str(a.lithic["cast"])}, "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "message": "%s aus zwei Hälften" % a.label}


static func is_mold2(mp: MaterialPiece) -> bool:
	return mp != null and mp.shape == "mold" and str(mp.lithic.get("product", "")) == "gussform2"


## Nach dem Eingießen in eine zweiteilige Form: das Gussstück bekommt die Gestalt des Hohlraums (Kanten, Spitze, Schaftloch),
## Gussfehler aus Zusammensetzung und Füllgrad.
static func on_cast(ctx: LifeContext, cast: MaterialPiece, mold: MaterialPiece, actor: int) -> Dictionary:
	var kind := str(mold.lithic.get("cast", ""))
	var kc := kind_cfg(kind)
	if kc.is_empty():
		return {"ok": false}
	var fill := clampf(cast.volume_m3() / maxf(1e-12, mold.cavity_m3), 0.0, 1.0)
	var dm: Array = kc["dims"]
	var L := float(dm[0]) * (fill if fill < 1.0 else 1.0)
	var W := float(dm[2])
	cast.shape = "ingot"
	cast.dims_m = Vector3(L, cast.volume_m3() / maxf(1e-9, L * W), W)
	cast.size_m = maxf(L, W)
	var full := fill >= float(c("casting").get("min_fill", 0.9))
	var edges: Array = []
	if full:
		for e in kc.get("edges", []):
			edges.append({"angle_deg": float(e["angle_deg"]), "len_m": float(e["len_m"]), "flakes": 0, "name": "Schneide"})
	cast.lithic["kind"] = "metallkopf"
	cast.lithic["tool"] = kind
	cast.lithic["edges"] = edges
	cast.lithic["tip_deg"] = float(kc.get("tip_deg", 0.0)) if full else 0.0
	cast.lithic["socket"] = bool(kc.get("socket", false)) and full
	cast.damage = clampf(maxf(cast.damage, AlloySystem.cast_defect(cast) + (0.0 if full else 0.3)), 0.0, 0.95)
	cast.strain = 0.0
	cast.label = "%s aus %s%s" % [str(kc["name"]), str((AlloySystem.alloy_cfg(cast.material_id)).get("name", cast.material().display_name)), "" if full else " (unvollständiger Guss)"]
	mold.lithic["casts"] = int(mold.lithic.get("casts", 0)) + 1
	OreSystem.bk(ctx, "casts", 1.0)
	cast.visual_version += 1
	cast.add_history(ctx.now(), "%s gegossen (Füllung %.0f %%, Gussfehler %.0f %%)" % [str(kc["name"]), fill * 100.0, cast.damage * 100.0])
	return {"ok": true, "tool": kind, "fill": fill, "full": full}


## Form öffnen: Gussstück heraus (abgekühlt), die Form schließt wieder; nach mold_life Güssen reißt sie.
static func open_mold(ctx: LifeContext, cr: Creature, mold_id: int) -> Dictionary:
	var m: MaterialPiece = ctx.material_pieces.get(mold_id, null)
	if not is_mold2(m):
		return {"ok": false, "message": "keine zweiteilige Gussform"}
	var cast: MaterialPiece = null
	for p in ConstructionSystem.contents_of(ctx, m.id):
		cast = p
	if cast == null:
		return {"ok": false, "message": "die Form ist leer"}
	if cast.liquid_fraction() > 0.0:
		return {"ok": false, "code": "liquid", "message": "das Metall ist noch flüssig"}
	if cast.temperature_k() > ToolUseSystem.safe_k(ctx):
		return {"ok": false, "code": "too_hot", "message": "der Guss ist noch zu heiß (%.0f °C)" % (cast.temperature_k() - 273.15)}
	cast.container_id = 0
	cast.position = m.position + Vector3(0.15, 0.0, 0.1)
	cast.position.y = m.position.y
	for k in ctx.sim.thermal.contacts.keys():
		var c2: Dictionary = ctx.sim.thermal.contacts[k]
		if int(c2["a"]) == cast.id or int(c2["b"]) == cast.id:
			ctx.sim.thermal.remove_contact(k)
	if int(m.lithic.get("casts", 0)) >= int(c("casting").get("mold_life", 6)):
		m.lithic["cracked"] = true
		m.label = "Gussform (gerissen)"
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "metal_cast", "actor": cr.id if cr != null else 0, "target": cast.id, "position": cast.position,
		"consequences": {"cast": cast.id, "mold": m.id, "material": cast.material_id, "tool": str(cast.lithic.get("tool", "")), "full": not (cast.lithic.get("edges", []) as Array).is_empty() or float(cast.lithic.get("tip_deg", 0.0)) > 0.0}, "visibility_m": 6.0})
	return {"ok": true, "id": cast.id, "message": "%s aus der Form genommen (%.3f kg)" % [cast.label, cast.mass_kg]}


# ── Schäften ─────────────────────────────────────

## Holzstiel im Schaftloch eines gegossenen Kopfes verkeilen → Verbund mit Kopf (Verbindung „schaftloch“).
static func haft(ctx: LifeContext, cr: Creature, head_id: int, rod_id: int) -> Dictionary:
	var head: MaterialPiece = ctx.material_pieces.get(head_id, null)
	var rod: MaterialPiece = ctx.material_pieces.get(rod_id, null)
	var hc := c("hafting")
	if head == null or not is_metal(head) or not bool(head.lithic.get("socket", false)):
		return {"ok": false, "message": "kein Metallkopf mit Schaftloch"}
	if rod == null or rod.shape != "rod" or not rod.material_id in ["wood", "bone", "antler"] or rod.dims_m.x < float(hc.get("min_rod_m", 0.25)) or rod.dims_m.y > float(hc.get("max_rod_d_m", 0.04)):
		return {"ok": false, "message": "kein passender Stiel (mindestens %.2f m, höchstens %.0f mm dick)" % [float(hc.get("min_rod_m", 0.25)), float(hc.get("max_rod_d_m", 0.04)) * 1000.0]}
	if head.assembly_id != 0 or rod.assembly_id != 0:
		return {"ok": false, "message": "schon verbunden"}
	if head.temperature_k() > ToolUseSystem.safe_k(ctx):
		return {"ok": false, "message": "der Kopf ist zu heiß"}
	var carrier := maxi(rod.carrier_id, head.carrier_id)
	for p in [head, rod]:
		if p.carrier_id != 0:
			var h := ctx.creature(p.carrier_id)
			if h != null and h.held_object_id == p.id:
				h.held_object_id = 0
			p.carrier_id = 0
	var a := Assembly.new()
	a.label = "%s mit Stiel" % head.label
	a.origin = "gebaut:#%d" % (cr.id if cr != null else 0)
	a.created_by = cr.id if cr != null else 0
	a.created_t = ctx.now()
	a.position = rod.position
	ctx.sim.add_entity(a, "assembly")
	ctx.assemblies[a.id] = a
	var L := rod.dims_m.x
	ConstructionSystem._attach(ctx, a, rod, "handle", L * 0.5)
	ConstructionSystem._attach(ctx, a, head, "head", L - minf(head.dims_m.z, L * 0.25) * 0.5)
	a.grip_part_id = rod.id
	a.head_part_id = head.id
	a.connections.append({"id": 1, "a": rod.id, "b": head.id, "method": "schaftloch", "binding_id": 0, "capacity_j": float(hc.get("capacity_j", 120.0)),
		"quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": float(hc.get("fatigue", 0.0003)), "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	if carrier != 0:
		var who := ctx.creature(carrier)
		if who != null:
			who.held_object_id = a.id
			ConstructionSystem.set_carrier(ctx, a.id, carrier)
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "tool_hafted", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position,
		"consequences": {"assembly": a.id, "head": head.id, "tool": str(head.lithic.get("tool", "")), "material": head.material_id}, "visibility_m": 6.0})
	return {"ok": true, "id": a.id, "message": "%s (Verbund #%d)" % [a.label, a.id]}


# ── Dengeln ──────────────────────────────────────

## Schlag auf die Schneide bzw. Spitze: Stauchung nur in der Schneidenzone. Rückgabe {"ok", "strain", "damage", "angle_deg"}.
static func hammer_edge(mp: MaterialPiece, work_j: float) -> Dictionary:
	if not is_metal(mp) or not mp.material().is_plastic():
		return {"ok": false, "message": "%s lässt sich kalt nicht treiben" % (mp.material().display_name if mp != null else "das")}
	var edges: Array = mp.lithic.get("edges", [])
	if edges.is_empty() and float(mp.lithic.get("tip_deg", 0.0)) <= 0.0:
		return {"ok": false, "message": "keine Schneide und keine Spitze"}
	var ec := c("edge")
	var v := mp.volume_m3() * float(ec.get("zone_frac", 0.2))
	var de := minf(float(ec.get("max_strain_per_strike", 0.05)), maxf(0.0, work_j) / (MaterialProcessSystem.flow_stress_pa(mp) * v))
	mp.strain += de
	var mn := float(ec.get("min_deg", 20.0))
	for e in edges:
		e["angle_deg"] = snappedf(maxf(minf(mn, float(e["angle_deg"])), float(e["angle_deg"]) - float(ec.get("deg_per_strain", 12.0)) * de), 0.001)
	if float(mp.lithic.get("tip_deg", 0.0)) > 0.0:
		mp.lithic["tip_deg"] = snappedf(maxf(minf(mn, float(mp.lithic["tip_deg"])), float(mp.lithic["tip_deg"]) - float(ec.get("deg_per_strain", 12.0)) * de), 0.001)
	mp.wear = maxf(0.0, mp.wear - de * 2.0)   # eine gedengelte Schneide ist wieder scharf
	var mx := mp.material().w("max_cold_strain", 1.0)
	if mp.strain > mx and mp.temperature_k() < 0.45 * mp.material().melting_point:
		mp.damage = minf(1.0, mp.damage + de / maxf(0.05, mx) * 0.5)
	mp.visual_version += 1
	var a := float((edges[0] as Dictionary)["angle_deg"]) if not edges.is_empty() else float(mp.lithic.get("tip_deg", 0.0))
	return {"ok": true, "strain": mp.strain, "damage": mp.damage, "angle_deg": a, "hardness": mp.work_hardness(),
		"message": "gedengelt: %.0f°, Härte %.2f%s" % [a, mp.work_hardness(), ", Risse %.0f %%" % (mp.damage * 100.0) if mp.damage > 0.3 else ""]}


# ── Löten ────────────────────────────────────────

## Zwei Metallteile mit Lot verbinden. hot_k: erreichbare Temperatur am Arbeitsplatz (Feuer bzw. Brennstelle).
static func solder(ctx: LifeContext, cr: Creature, a_id: int, b_id: int, lot_id: int, hot_k: float) -> Dictionary:
	var jc := c("joining")
	var a: MaterialPiece = ctx.material_pieces.get(a_id, null)
	var b: MaterialPiece = ctx.material_pieces.get(b_id, null)
	var lot: MaterialPiece = ctx.material_pieces.get(lot_id, null)
	if a == null or b == null or a == b or not is_metal(a) or not is_metal(b):
		return {"ok": false, "message": "zwei Metallteile nötig"}
	if lot == null or lot == a or lot == b or not is_metal(lot) or lot.mass_kg < float(jc.get("solder_min_kg", 0.004)):
		return {"ok": false, "message": "kein Lot"}
	if a.assembly_id != 0 or b.assembly_id != 0:
		return {"ok": false, "message": "ein Teil ist schon verbunden"}
	var need := lot.material().liquidus_k() + 20.0
	for p in [a, b]:
		if p.material().melting_point <= need:
			return {"ok": false, "message": "%s schmilzt vor dem Lot" % p.material().display_name}
	if hot_k < need:
		return {"ok": false, "code": "too_cold", "message": "hier wird es nicht heiß genug für %s (%.0f °C nötig)" % [lot.material().display_name, need - 273.15]}
	var use := minf(lot.mass_kg, float(jc.get("solder_use_kg", 0.01)))
	# Wärme für Lot und Fugenzone kommt aus der Umgebungswärme des Feuers und bleibt danach dort (die Fuge kühlt wieder ab)
	var piece := lot
	if lot.mass_kg - use > 1e-4:
		var tp := MaterialProcessSystem.take_portion(ctx, lot, use, false)
		if not tp.get("ok", false):
			return {"ok": false, "message": str(tp.get("message", ""))}
		piece = tp["piece"]
	for p2 in [a, b, piece]:
		if p2.carrier_id != 0:
			var h := ctx.creature(p2.carrier_id)
			if h != null and h.held_object_id == p2.id:
				h.held_object_id = 0
			p2.carrier_id = 0
	var area := minf(float(jc.get("area_max_m2", 0.0004)), minf(_face(a), _face(b)))
	var hard := piece.material_id != "solder" and piece.material_id != "tin" and piece.material_id != "lead"
	var tau := float(jc.get("shear_hard_pa" if hard else "shear_soft_pa", 3.0e7))
	var asm := Assembly.new()
	asm.label = "Gelötetes Stück"
	asm.origin = "gebaut:#%d" % (cr.id if cr != null else 0)
	asm.created_by = cr.id if cr != null else 0
	asm.created_t = ctx.now()
	asm.position = a.position
	ctx.sim.add_entity(asm, "assembly")
	ctx.assemblies[asm.id] = asm
	ConstructionSystem._attach(ctx, asm, a, "body", a.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, asm, b, "part", a.dims_m.x + b.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, asm, piece, "binding", a.dims_m.x)
	asm.grip_part_id = a.id
	asm.connections.append({"id": 1, "a": a.id, "b": b.id, "method": "loetung", "binding_id": piece.id, "capacity_j": snappedf(tau * area * float(jc.get("yield_m", 0.002)), 0.001),
		"quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0002, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "parts_soldered", "actor": cr.id if cr != null else 0, "target": asm.id, "position": asm.position,
		"consequences": {"assembly": asm.id, "lot": piece.material_id, "hard": hard, "a": a.material_id, "b": b.material_id}, "visibility_m": 6.0})
	return {"ok": true, "id": asm.id, "hard": hard, "message": "%s mit %s gelötet (hält %.0f J je Schlag)" % [a.material().display_name, piece.material().display_name, float(asm.connections[0]["capacity_j"])]}


static func _face(p: MaterialPiece) -> float:
	var d := [p.dims_m.x, p.dims_m.y, p.dims_m.z]
	d.sort()
	return maxf(1e-6, float(d[0]) * float(d[1]))


## Lötungen, deren Teile über den Schmelzbeginn des Lots heiß werden, lösen sich (aus SmeltSystem.tick).
static func check_solder(ctx: LifeContext) -> void:
	for aid in SaveManager.sorted_keys(ctx.assemblies):
		var asm: Assembly = ctx.assemblies.get(aid, null)
		if asm == null:
			continue
		for cn in asm.connections:
			if str(cn["method"]) != "loetung":
				continue
			var lot: MaterialPiece = ctx.material_pieces.get(int(cn["binding_id"]), null)
			var a: MaterialPiece = ctx.material_pieces.get(int(cn["a"]), null)
			var b: MaterialPiece = ctx.material_pieces.get(int(cn["b"]), null)
			if lot == null or a == null or b == null:
				continue
			var ts := lot.material().melting_point
			if a.temperature_k() > ts and b.temperature_k() > ts or lot.liquid_fraction() > 0.5:
				ConstructionSystem.dissolve(ctx, int(aid), "Lot geschmolzen", false)
				break


# ── Rohr ─────────────────────────────────────────

## Blech um einen Stab zum Rohr biegen (Blasrohr für Glas, Leitung). Rückgabe {"ok", "message"}.
static func roll_pipe(ctx: LifeContext, cr: Creature, sheet_id: int, rod_id: int) -> Dictionary:
	var pc := c("pipe")
	var s: MaterialPiece = ctx.material_pieces.get(sheet_id, null)
	var rod: MaterialPiece = ctx.material_pieces.get(rod_id, null)
	if not is_metal(s) or not s.material().is_plastic() or s.assembly_id != 0:
		return {"ok": false, "message": "kein formbares Metallblech"}
	if s.dims_m.y > float(pc.get("sheet_max_m", 0.0025)):
		return {"ok": false, "message": "zu dick (%.1f mm, höchstens %.1f mm) – erst dünner treiben" % [s.dims_m.y * 1000.0, float(pc.get("sheet_max_m", 0.0025)) * 1000.0]}
	if s.mass_kg < float(pc.get("min_kg", 0.08)):
		return {"ok": false, "message": "zu wenig Metall"}
	if rod == null or rod.shape != "rod" or rod.dims_m.y > 0.03:
		return {"ok": false, "message": "kein Stab zum Biegen"}
	if s.damage > 0.6:
		return {"ok": false, "message": "das Blech ist rissig"}
	var t := s.dims_m.y
	var bore := float(pc.get("bore_m", 0.012))
	var d := bore + 2.0 * t
	var L := s.volume_m3() / (PI * (bore + t) * t)
	if L < float(pc.get("min_len_m", 0.25)):
		return {"ok": false, "message": "das Rohr würde nur %.0f cm lang" % (L * 100.0)}
	s.shape = "rod"
	s.dims_m = Vector3(L, d, d)
	s.size_m = L
	s.lithic["pipe"] = true
	s.lithic["bore_m"] = bore
	s.lithic["wall_m"] = snappedf(t, 1e-6)
	s.strain += 0.1
	s.label = "%srohr" % s.material().display_name.split(" (")[0]
	s.visual_version += 1
	ctx.publish({"type": "pipe_rolled", "actor": cr.id if cr != null else 0, "target": s.id, "position": s.position,
		"consequences": {"piece": s.id, "len_m": snappedf(L, 0.001), "material": s.material_id}, "visibility_m": 5.0})
	return {"ok": true, "id": s.id, "message": "%s, %.0f cm lang" % [s.label, L * 100.0]}


static func is_pipe(mp: MaterialPiece) -> bool:
	return mp != null and bool(mp.lithic.get("pipe", false)) and mp.shape == "rod"
