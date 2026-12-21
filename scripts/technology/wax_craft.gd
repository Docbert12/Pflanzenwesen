class_name WaxCraft
extends RefCounted
## Alpha 1.11 (D19 „Wachs“): Kerze und Wachstafel aus Bienenwachs.
##   Kerze: Wachsstück um eine Schnur kneten (Verbund „docht“). Angezündet brennt nur der Docht: das Wachs schmilzt und
##     verbrennt mit der Rate des Dochts (fire.json → candle_kg_s; FireSystem), Licht und Wärme wie ein kleines Feuer.
##   Wachstafel: warmes (weiches) Wachs dünn auf ein flaches Holzstück streichen (Verbund „wachsschicht“); Fläche zum
##     Ritzen von Zeichen (Schrift ab 1.16). Die Wachsmasse muss die Fläche in layer_m Dicke decken.

static func wcfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("agriculture").get("wax", {}) if ctx.db != null else {}


static func _assembly(ctx: LifeContext, a_label: String, pos: Vector3) -> Assembly:
	var a := Assembly.new()
	a.label = a_label
	a.origin = "gefertigt"
	a.created_t = ctx.now()
	a.position = pos
	ctx.sim.add_entity(a, "assembly")
	ctx.assemblies[a.id] = a
	return a


static func make_candle(ctx: LifeContext, cr: Creature, wax_id: int, cord_id: int) -> Dictionary:
	var wx: MaterialPiece = ctx.material_pieces.get(wax_id, null)
	var cd: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if wx == null or cd == null or wx.assembly_id != 0 or cd.assembly_id != 0:
		return {"ok": false, "message": "Wachs oder Schnur fehlt"}
	if cr.held_object_id == wax_id or cr.held_object_id == cord_id:
		cr.held_object_id = 0
	ConstructionSystem.set_carrier(ctx, wax_id, 0)
	ConstructionSystem.set_carrier(ctx, cord_id, 0)
	var a := _assembly(ctx, "Kerze", wx.position)
	wx.position = cr.position
	ConstructionSystem._attach(ctx, a, wx, "body", 0.0)
	ConstructionSystem._attach(ctx, a, cd, "docht", 0.0)
	a.grip_part_id = wx.id
	a.connections.append({"id": 1, "a": wx.id, "b": cd.id, "method": "docht", "binding_id": 0, "capacity_j": 0.0, "quality": 1.0,
		"fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.position = cr.position
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "candle_made", "actor": cr.id, "target": a.id, "position": cr.position, "consequences": {"wax_kg": snappedf(wx.mass_kg, 0.0001)}, "visibility_m": 3.0})
	return {"ok": true, "id": a.id, "message": "Kerze #%d aus %.0f g Wachs" % [a.id, wx.mass_kg * 1000.0]}


## Kerze (Verbund mit Docht)? Rückgabe: Wachsstück oder null.
static func candle_wax(ctx: LifeContext, id: int) -> MaterialPiece:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or mp.assembly_id == 0:
			return null
		a = ctx.assemblies.get(mp.assembly_id, null)
		if a == null:
			return null
	for cn in a.connections:
		if str(cn.get("method", "")) == "docht":
			var w: MaterialPiece = ctx.material_pieces.get(int(cn["a"]), null)
			var c: MaterialPiece = ctx.material_pieces.get(int(cn["b"]), null)
			if w != null and c != null:
				return w
	return null


static func coat_tablet(ctx: LifeContext, cr: Creature, board_id: int, wax_id: int) -> Dictionary:
	var wc := wcfg(ctx)
	var bd: MaterialPiece = ctx.material_pieces.get(board_id, null)
	var wx: MaterialPiece = ctx.material_pieces.get(wax_id, null)
	if bd == null or wx == null:
		return {"ok": false, "message": "Holz oder Wachs fehlt"}
	var dims := [bd.dims_m.x, bd.dims_m.y, bd.dims_m.z]
	dims.sort()
	if float(dims[0]) > float(wc.get("board_max_thick_m", 0.04)):
		return {"ok": false, "message": "das Holz ist nicht flach genug"}
	var area := float(dims[1]) * float(dims[2])
	if area < float(wc.get("board_min_area_m2", 0.01)):
		return {"ok": false, "message": "die Fläche ist zu klein"}
	if wx.temperature_k() < float(wc.get("soft_k", 318.0)):
		return {"ok": false, "message": "das Wachs ist zu hart – erst am Feuer wärmen (%.0f °C)" % (wx.temperature_k() - 273.15)}
	var need := area * float(wc.get("layer_m", 0.002)) * wx.material().density
	if wx.mass_kg < need:
		return {"ok": false, "message": "zu wenig Wachs für die Fläche (%.0f von %.0f g)" % [wx.mass_kg * 1000.0, need * 1000.0]}
	if cr.held_object_id == wax_id or cr.held_object_id == board_id:
		cr.held_object_id = 0
	ConstructionSystem.set_carrier(ctx, wax_id, 0)
	ConstructionSystem.set_carrier(ctx, board_id, 0)
	var a := _assembly(ctx, "Wachstafel", bd.position)
	ConstructionSystem._attach(ctx, a, bd, "body", 0.0)
	ConstructionSystem._attach(ctx, a, wx, "wachsschicht", 0.0)
	a.grip_part_id = bd.id
	a.connections.append({"id": 1, "a": bd.id, "b": wx.id, "method": "wachsschicht", "binding_id": 0, "capacity_j": 0.0, "quality": 1.0,
		"fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now(), "area_m2": area})
	ctx.sim.thermal.add_contact_g(bd, wx, float(wc.get("contact_w_k", 0.5)), "Holz↔Wachs #%d" % a.id, true)
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "wax_tablet_made", "actor": cr.id, "target": a.id, "position": bd.position, "consequences": {"area_m2": snappedf(area, 0.0001)}, "visibility_m": 3.0})
	return {"ok": true, "id": a.id, "message": "Wachstafel #%d (%.0f cm²)" % [a.id, area * 10000.0]}


static func is_tablet(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	for cn in a.connections:
		if str(cn.get("method", "")) == "wachsschicht":
			return true
	return false
