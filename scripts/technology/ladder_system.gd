class_name LadderSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 9, D16): Leiter aus Holmen und Sprossen mit Faserbindung – ein tragbarer Verbund.
## Erkannt wird sie an der Geometrie (zwei lange, gleich lange Stäbe als Holme, mindestens drei kurze Stäbe als Sprossen
## mit höchstens rung_spacing_max_m Abstand, jede Sprosse gebunden), nie an einem Namen.
## An eine Wand gestellt verbindet sie zwei benachbarte Spalten mit großem Höhenunterschied (Grube, Schacht, Stufe
## höher als die Gehgrenze): die Wegsuche bekommt einen senkrechten Weg (NavigationService.add_link), Klettern kostet
## Zeit je Block. Die Bindungen tragen das Wesen nur bis zu ihrer Reißkraft (Schnur reißt bei Überlast).
## Mehrere Standhöhen je Spalte (begehbare Tunnel) sind NICHT Teil dieses Schritts – siehe Plan 1.8, offene Punkte.
## Werte: data/config/technology.json → ladder.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("ladder")


## Geometrie prüfen: {"ok", "length_m", "rungs", "hold_n", "why"}.
static func check(ctx: LifeContext, assembly_id: int) -> Dictionary:
	var a: Assembly = ctx.assemblies.get(assembly_id, null)
	if a == null:
		return {"ok": false, "why": "kein Verbund"}
	var c := cfg(ctx)
	var rails: Array = []
	var rungs: Array = []
	for p in ConstructionSystem.parts_of(ctx, assembly_id):
		var mp: MaterialPiece = p
		if mp.role == "holm" and mp.shape == "rod":
			rails.append(mp)
		elif mp.role == "sprosse" and mp.shape == "rod":
			rungs.append(mp)
	if rails.size() != 2:
		return {"ok": false, "why": "braucht genau zwei Holme"}
	var L := minf(rails[0].dims_m.x, rails[1].dims_m.x)
	if L < float(c.get("min_length_m", 1.0)) or absf(rails[0].dims_m.x - rails[1].dims_m.x) > float(c.get("rail_tolerance_m", 0.15)):
		return {"ok": false, "why": "Holme zu kurz oder ungleich lang"}
	if rungs.size() < int(c.get("min_rungs", 3)):
		return {"ok": false, "why": "zu wenige Sprossen"}
	if L / float(rungs.size() + 1) > float(c.get("rung_spacing_max_m", 0.4)):
		return {"ok": false, "why": "Sprossen zu weit auseinander (%.2f m)" % (L / float(rungs.size() + 1))}
	var hold := INF
	for cn in a.connections:
		if str(cn.get("method", "")) == "ladder_binding":
			hold = minf(hold, float(cn.get("hold_n", 0.0)) * (1.0 - float(cn.get("wear", 0.0))))
	if hold == INF:
		return {"ok": false, "why": "Sprossen nicht gebunden"}
	return {"ok": true, "length_m": L, "rungs": rungs.size(), "hold_n": hold, "why": "Leiter %.2f m, %d Sprossen, Bindung hält %.0f N" % [L, rungs.size(), hold]}


## Leiter bauen: zwei Holme, Sprossen, Bindungen (Schnüre oder Faserbündel; je Sprosse binding_kg_per_rung).
## Alle Teile bleiben Stücke mit eigener Masse (Verbund). Rückgabe {"ok", "id", "message"}.
static func build(ctx: LifeContext, actor_id: int, rail_ids: Array, rung_ids: Array, binding_ids: Array) -> Dictionary:
	var c := cfg(ctx)
	var parts: Array = []
	for id in rail_ids + rung_ids + binding_ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null or mp.assembly_id != 0:
			return {"ok": false, "message": "Teil #%d fehlt oder ist schon verbaut" % int(id)}
		parts.append(mp)
	var bkg := 0.0
	var hold := INF
	for id in binding_ids:
		var b: MaterialPiece = ctx.material_pieces[int(id)]
		if b.material_id != "plant_fiber":
			return {"ok": false, "message": "Bindung #%d ist keine Faser oder Schnur" % b.id}
		bkg += b.mass_kg
		var bn := float(b.lithic.get("break_n", 0.0)) if str(b.lithic.get("kind", "")) == "cord" else FiberSystem.break_force_n(ctx, b.mass_kg, maxf(0.1, b.dims_m.x), float(b.lithic.get("quality", 0.5)), float(ctx.tc("fiber").get("twist_eff", [0.4, 0.8])[0]))
		hold = minf(hold, bn * float(c.get("wraps_factor", 2.0)))
	var need := float(c.get("binding_kg_per_rung", 0.01)) * float(rung_ids.size())
	if bkg < need:
		return {"ok": false, "message": "zu wenig Bindung (%.0f g, nötig %.0f g)" % [bkg * 1000.0, need * 1000.0]}
	var a := Assembly.new()
	a.origin = "gebaut:#%d" % actor_id if actor_id != 0 else "test_equipment"
	a.created_by = actor_id
	a.created_t = ctx.now()
	var p0: MaterialPiece = parts[0]
	a.position = p0.position
	if ctx.sim.add_entity(a, "assembly") < 0:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	ctx.assemblies[a.id] = a
	var L := (parts[0] as MaterialPiece).dims_m.x
	for id in rail_ids:
		ConstructionSystem._attach(ctx, a, ctx.material_pieces[int(id)], "holm", L * 0.5)
	var k := 0
	for id in rung_ids:
		k += 1
		ConstructionSystem._attach(ctx, a, ctx.material_pieces[int(id)], "sprosse", L * float(k) / float(rung_ids.size() + 1))
	for id in binding_ids:
		ConstructionSystem._attach(ctx, a, ctx.material_pieces[int(id)], "binding", L * 0.5)
	a.grip_part_id = int(rail_ids[0])
	for p in parts:
		(p as MaterialPiece).carrier_id = 0
	var n := 0
	for id in rung_ids:
		n += 1
		a.connections.append({"id": n, "a": int(rail_ids[0]), "b": int(id), "method": "ladder_binding", "binding_id": int(binding_ids[0]),
			"hold_n": hold, "capacity_j": 0.0, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.add_history(ctx.now(), "Leiter gebunden: %d Sprossen, %.0f g Bindung" % [rung_ids.size(), bkg * 1000.0])
	ConstructionSystem.sync_positions(ctx)
	var chk := check(ctx, a.id)
	ctx.publish({"type": "ladder_built", "actor": actor_id, "target": a.id, "position": a.position, "consequences": {"assembly": a.id, "ok": chk["ok"], "length_m": chk.get("length_m", 0.0)}, "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "check": chk, "message": "Verbund #%d: %s" % [a.id, str(chk["why"])]}


## Leiter an der Kante zwischen Spalte low (unten) und high (oben, Nachbar) aufstellen. Rückgabe {"ok", "message"}.
static func place(ctx: LifeContext, cr: Creature, assembly_id: int, low: Vector2i, high: Vector2i) -> Dictionary:
	var chk := check(ctx, assembly_id)
	if not chk["ok"]:
		return {"ok": false, "message": "keine Leiter: " + str(chk["why"])}
	var nav := ctx.nav
	if absi(low.x - high.x) + absi(low.y - high.y) != 1:
		return {"ok": false, "message": "Leiter verbindet nur benachbarte Spalten"}
	var dh := nav.ground_y(high) - nav.ground_y(low)
	if dh <= 0.0:
		return {"ok": false, "message": "die obere Spalte liegt nicht höher"}
	if dh > float(chk["length_m"]) * float(cfg(ctx).get("reach_frac", 0.9)):
		return {"ok": false, "message": "Leiter zu kurz (%.2f m für %.2f m Höhe)" % [float(chk["length_m"]), dh]}
	if not nav.is_walkable(low) or not nav.is_walkable(high):
		return {"ok": false, "message": "kein Stand oben oder unten"}
	var a: Assembly = ctx.assemblies[assembly_id]
	if cr != null and cr.held_object_id == assembly_id:
		ToolUseSystem.release_at(ctx, cr, nav.col_center(low), "Leiter aufgestellt")
	a.position = nav.col_center(low)
	a.carrier_id = 0
	ConstructionSystem.sync_positions(ctx)
	nav.add_link(low, high, assembly_id)
	a.add_history(ctx.now(), "aufgestellt an %s → %s (%.2f m)" % [str(low), str(high), dh])
	ctx.ladders[assembly_id] = {"low": [low.x, low.y], "high": [high.x, high.y], "pos": [a.position.x, a.position.y, a.position.z]}
	ctx.publish({"type": "ladder_placed", "actor": cr.id if cr != null else 0, "target": assembly_id, "position": a.position, "consequences": {"assembly": assembly_id, "height_m": dh}, "visibility_m": 6.0})
	return {"ok": true, "message": "Leiter steht: %.2f m hinauf" % dh}


## Alpha 1.9: Lage einer aufgestellten Leiter für die Darstellung – unten in der tiefen Spalte, oben an die Wand zur hohen Spalte gelehnt (10°).
## Das Modell liegt entlang +x (0 = unteres Ende).
static func placed_transform(ctx: LifeContext, assembly_id: int) -> Transform3D:
	var l: Dictionary = ctx.ladders.get(assembly_id, {})
	if l.is_empty():
		return Transform3D.IDENTITY
	var low := Vector2i(int(l["low"][0]), int(l["low"][1]))
	var high := Vector2i(int(l["high"][0]), int(l["high"][1]))
	var dir := Vector3(high.x - low.x, 0, high.y - low.y).normalized()
	var dh := ctx.nav.ground_y(high) - ctx.nav.ground_y(low)
	var t := deg_to_rad(10.0)
	var foot := ctx.nav.col_center(low) + dir * (ctx.nav.cell * 0.5 - minf(ctx.nav.cell * 0.6, tan(t) * maxf(0.0, dh)) - 0.03)
	var x := Vector3.UP * cos(t) + dir * sin(t)
	var y := Vector3.UP * sin(t) - dir * cos(t)
	return Transform3D(Basis(x, y, x.cross(y)), foot)


## Leitern, die bewegt, getragen oder aufgelöst wurden, verlieren ihren Weg (jede Sekunde geprüft).
static func audit(ctx: LifeContext) -> void:
	for id in ctx.ladders.keys():
		var a: Assembly = ctx.assemblies.get(int(id), null)
		var rec: Dictionary = ctx.ladders[id]
		var pp: Array = rec["pos"]
		if a == null or a.carrier_id != 0 or a.position.distance_to(Vector3(float(pp[0]), float(pp[1]), float(pp[2]))) > 0.3 or not check(ctx, int(id))["ok"]:
			ctx.nav.remove_links_of(int(id))
			ctx.ladders.erase(id)


## Last beim Klettern: über der Haltekraft reißt eine Bindung (Verbindung wird verschlissen, Leiter steht nicht mehr).
static func load_test(ctx: LifeContext, assembly_id: int, weight_n: float) -> Dictionary:
	var chk := check(ctx, assembly_id)
	if not chk["ok"]:
		return {"ok": false, "broken": false, "message": str(chk["why"])}
	if weight_n <= float(chk["hold_n"]):
		return {"ok": true, "broken": false, "message": "hält (%.0f von %.0f N)" % [weight_n, float(chk["hold_n"])]}
	var a: Assembly = ctx.assemblies[assembly_id]
	for cn in a.connections:
		if str(cn.get("method", "")) == "ladder_binding":
			cn["wear"] = 1.0
			break
	ctx.nav.remove_links_of(assembly_id)
	ctx.ladders.erase(assembly_id)
	ctx.publish({"type": "ladder_failed", "actor": 0, "target": assembly_id, "position": a.position, "consequences": {"weight_n": weight_n, "hold_n": chk["hold_n"]}, "visibility_m": 6.0}, "warning")
	return {"ok": true, "broken": true, "message": "Bindung gerissen bei %.0f N (hielt %.0f N)" % [weight_n, float(chk["hold_n"])]}


## Wiederherstellen nach dem Laden (Abschnitt technology → ladders).
static func restore(ctx: LifeContext) -> void:
	for id in ctx.ladders:
		var rec: Dictionary = ctx.ladders[id]
		ctx.nav.add_link(Vector2i(int(rec["low"][0]), int(rec["low"][1])), Vector2i(int(rec["high"][0]), int(rec["high"][1])), int(id))
