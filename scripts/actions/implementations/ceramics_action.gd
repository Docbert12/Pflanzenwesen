class_name CeramicsAction
extends ActionImpl
## Alpha 1.13 (Roadmap: Ton, Keramik und eigener Ofen; Plan K1–K12): Handlungen für Ton, Brennstellen und Kalk. Typ = Vorgang:
##   wet_clay       – Wasser aus dem gehaltenen dichten Gefäß in den Ton (target) kneten (bis zur besten Formbarkeit)
##   form_clay      – Ton (target) formen: params.product (gefaess, tiegel, gussform, ziegel, wirtel, ofenwand, duese),
##                    params.technique (wulst, platte, drehen – mit Töpferscheibe params.wheel –, ziegel, kugel); ist das
##                    Tonstück größer als nötig, wird ein passendes Stück abgenommen (params.kg, sonst Vorgabe)
##   make_pit_kiln  – eine gegrabene Grube (target_pos) als Brenngrube anlegen
##   load_kiln      – den gehaltenen Gegenstand in die Brennstelle params.kiln legen (Brenngut oder Brennstoff)
##   blow_air       – mit Blasrohr oder Blasebalg (gehalten oder neben der Brennstelle) Luft hineinblasen (params.seconds)
##   insert_handle  – den gehaltenen Holzstiel in die Tülle eines gebrannten Tiegels (target) stecken
##   make_bellows   – aus Haut (params.hide), Tondüse (params.duese) und Schnur (params.cord) einen Blasebalg binden
##   slake_lime     – Branntkalk (target) mit Wasser aus dem gehaltenen Gefäß löschen
##   mix_mortar     – Löschkalk (target), Sand (params.sand) und Wasser aus dem gehaltenen Gefäß zu Kalkmörtel mischen

const DEFAULT_KG := {"gefaess": 1.5, "tiegel": 0.6, "gussform": 1.0, "ziegel": 2.5, "wirtel": 0.05, "ofenwand": 2.0, "duese": 0.15, "deckel": 0.2, "formhaelfte": 0.5}


func _k(ctx: LifeContext) -> KilnSystem:
	return ctx.kilns


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var cr := ctx.creature(a.actor_id)
	var f := Practice.factor(ctx, cr, Practice.kind_of(a.type))
	match a.type:
		"wet_clay":
			return 20.0
		"form_clay":
			var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			var kg := float(a.params.get("kg", DEFAULT_KG.get(str(a.params.get("product", "")), 1.0)))
			var dry := minf(kg, mp.mass_kg) if mp != null else kg
			return float(ClaySystem.ccfg(ctx).get("clay", {}).get("form_s_per_kg", {}).get(str(a.params.get("technique", "wulst")), 60.0)) * maxf(0.2, dry) * f
		"make_pit_kiln":
			return 10.0
		"load_kiln":
			return 3.0
		"blow_air":
			return float(a.params.get("seconds", ClaySystem.ccfg(ctx).get("kiln", {}).get("duration_s", 60.0)))
		"insert_handle":
			return 3.0
		"make_bellows":
			return 120.0 * f
		"slake_lime":
			return float(ClaySystem.ccfg(ctx).get("lime", {}).get("slake_s", 30.0))
		"mix_mortar":
			return float(ClaySystem.ccfg(ctx).get("lime", {}).get("mix_s", 60.0)) * f
	return 5.0


func _near(ctx: LifeContext, cr: Creature, id: int) -> ActionResult:
	return TechActionUtil.check_reach(ctx, cr, id)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if _k(ctx) == null:
		return ActionResult.fail("no_module", "Keramik ist auf dieser Karte nicht verfügbar.")
	var cr := ctx.creature(a.actor_id)
	match a.type:
		"wet_clay", "form_clay", "slake_lime", "mix_mortar", "insert_handle":
			var r := _near(ctx, cr, a.target_id)
			if not r.ok:
				return r
			if a.type in ["wet_clay", "slake_lime", "mix_mortar"] and (ctx.farm == null or float(ctx.farm.water_in.get(cr.held_object_id, 0.0)) <= 1e-6):
				return ActionResult.fail("no_water", "Kein Wasser im gehaltenen Gefäß.")
			if a.type == "form_clay":
				var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
				if mp == null or mp.material_id != "clay":
					return ActionResult.fail("no_clay", "Kein Ton.")
				if str(a.params.get("product", "")) == "" or str(a.params.get("technique", "")) == "":
					return ActionResult.fail("no_product", "Produkt und Technik fehlen.")
			if a.type == "mix_mortar":
				var r2 := _near(ctx, cr, int(a.params.get("sand", 0)))
				if not r2.ok:
					return r2
			if a.type == "insert_handle" and (cr.held_object_id == 0 or not ctx.material_pieces.has(cr.held_object_id)):
				return ActionResult.fail("no_rod", "Kein Holzstiel in der Hand.")
		"make_pit_kiln":
			var p: Vector3 = a.target_pos if a.target_pos != null else cr.position
			if ctx.distance_xz(cr.position, p) > 1.8:
				return ActionResult.fail("out_of_reach", "Stelle nicht in Reichweite.")
		"load_kiln", "blow_air":
			var kid := int(a.params.get("kiln", 0))
			if not _k(ctx).kilns.has(kid):
				return ActionResult.fail("no_kiln", "Keine Brennstelle #%d." % kid)
			if ctx.distance_xz(cr.position, _k(ctx).center(kid)) > 1.8:
				return ActionResult.fail("out_of_reach", "Brennstelle außer Reichweite.")
			if a.type == "load_kiln" and cr.held_object_id == 0:
				return ActionResult.fail("hands_empty", "Nichts in der Hand.")
			if a.type == "blow_air" and _tool(ctx, cr, kid) == "":
				return ActionResult.fail("no_tool", "Ohne Blasrohr oder Blasebalg keine Luftzufuhr.")
		"make_bellows":
			for k in ["hide", "duese", "cord"]:
				var r3 := _near(ctx, cr, int(a.params.get(k, 0)))
				if not r3.ok:
					return r3
	return ActionResult.success()


## Luftwerkzeug: gehalten, oder ein Blasebalg liegt höchstens 1,2 m neben der Brennstelle (Wesen in Reichweite).
func _tool(ctx: LifeContext, cr: Creature, kid: int) -> String:
	var k := _k(ctx)
	var t := k.air_tool(cr.held_object_id)
	if t != "":
		return t
	for aid in SaveManager.sorted_keys(ctx.assemblies):
		var asm: Assembly = ctx.assemblies[aid]
		if asm.carrier_id == 0 and k.air_tool(int(aid)) == "blasebalg" and ctx.distance_xz(asm.position, k.center(kid)) <= 1.2 + k.radius(kid) \
				and ctx.distance_xz(asm.position, cr.position) <= 1.5:
			return "blasebalg"
	return ""


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	var cr := ctx.creature(a.actor_id)
	if a.type == "blow_air":
		# Luft strömt während des Blasens (je Takt nachgeführt), Arbeit aus dem Stoffwechsel (power_w)
		var kid := int(a.params["kiln"])
		var tool := _tool(ctx, cr, kid)
		if tool == "":
			return ActionResult.fail("no_tool", "Das Luftwerkzeug ist weg.")
		var kd: Dictionary = _k(ctx).kilns[kid]
		kd["air"] = tool
		kd["air_by"] = cr.id
		kd["air_until"] = snappedf(maxf(float(kd["air_until"]), ctx.now() + 1.0), 0.01)
		WorkMotion.set_anim(a, "blow", "work", a.progress, _k(ctx).center(kid), {})
		if a.elapsed_s < d:
			return ActionResult.success()
		_k(ctx).book["air_s"] = float(_k(ctx).book["air_s"]) + d
		a.consumed = {"op": "blow_air", "kiln": kid, "tool": tool, "chamber_k": snappedf(_k(ctx).chamber_k(kid), 0.1)}
		ctx.publish({"type": "air_blown", "actor": cr.id, "target": 0, "position": _k(ctx).center(kid),
			"consequences": {"kiln": kid, "tool": tool, "chamber_k": snappedf(_k(ctx).chamber_k(kid), 0.1)}, "visibility_m": 8.0})
		return ActionResult.success("Luft geblasen (%s), Kammer %.0f °C" % [tool, _k(ctx).chamber_k(kid) - 273.15], {"done": true})
	if a.elapsed_s < d:
		return ActionResult.success()
	var r: Dictionary
	match a.type:
		"wet_clay":
			r = ClaySystem.wet(ctx, cr, a.target_id, cr.held_object_id)
		"form_clay":
			var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			var ens := ClaySystem.ensure_body(ctx, mp)
			if not ens.get("ok", false):
				return ActionResult.fail("no_clay", str(ens.get("message", "")))
			var prod := str(a.params["product"])
			var kg := float(a.params.get("kg", DEFAULT_KG.get(prod, 1.0)))
			var wet_kg := kg * (1.0 + float(mp.lithic.get("water", 0.0)))
			var piece := mp
			var pmin := float(ClaySystem.ccfg(ctx).get("products", {}).get(prod, {}).get("min_kg", 0.3))
			var pmax := float(ClaySystem.ccfg(ctx).get("products", {}).get(prod, {}).get("max_kg", 6.0))
			# ein zu kleiner Rest (unter dem kleinsten Gefäß) wird mit verarbeitet, solange das Produkt nicht zu groß wird
			if mp.mass_kg - wet_kg < pmin * (1.0 + float(mp.lithic.get("water", 0.0))) and float(mp.lithic.get("dry_kg", mp.mass_kg)) <= pmax:
				wet_kg = mp.mass_kg
			if mp.mass_kg > wet_kg * 1.05:
				var tl := ClaySystem.take_lump(ctx, mp, wet_kg)
				if not tl.get("ok", false):
					return ActionResult.fail("split_failed", str(tl.get("message", "")))
				piece = tl["piece"]
				piece.carrier_id = 0
				piece.position = Vector3(cr.position.x + 0.3, mp.position.y if mp.carrier_id == 0 else cr.position.y, cr.position.z)
			r = ClaySystem.form(ctx, cr, piece.id, prod, str(a.params["technique"]), int(a.params.get("wheel", 0)), str(a.params.get("cast", "")))
			if r.get("ok", false):
				r["piece"] = piece.id
				Practice.note(cr, "toepfern")
		"make_pit_kiln":
			r = _k(ctx).make_pit(cr, a.target_pos if a.target_pos != null else cr.position)
		"load_kiln":
			var kid2 := int(a.params["kiln"])
			var slot := ClaySystem.kiln_slot(ctx, kid2)
			var held := cr.held_object_id
			var pid := ToolUseSystem.release_at(ctx, cr, slot, "in Brennstelle #%d gelegt" % kid2)
			if pid == 0:
				return ActionResult.fail("hands_empty", "Nichts abgelegt.")
			ConstructionSystem.sync_positions(ctx)
			for part in ConstructionSystem.parts_of(ctx, held):
				_k(ctx).loaded_by[(part as MaterialPiece).id] = cr.id
				for cpart in ConstructionSystem.contents_of(ctx, (part as MaterialPiece).id):
					_k(ctx).loaded_by[(cpart as MaterialPiece).id] = cr.id
			r = {"ok": true, "object": held, "message": "#%d in %s gelegt" % [held, _k(ctx).describe(kid2)]}
			ctx.publish({"type": "kiln_loaded", "actor": cr.id, "target": held, "position": slot, "consequences": {"kiln": kid2}, "visibility_m": 6.0})
		"insert_handle":
			r = ClaySystem.socket_handle(ctx, cr, a.target_id, cr.held_object_id)
		"make_bellows":
			r = ClaySystem.make_bellows(ctx, cr, int(a.params["hide"]), int(a.params["duese"]), int(a.params["cord"]))
		"slake_lime":
			r = LimeSystem.slake(ctx, cr, a.target_id, cr.held_object_id)
		"mix_mortar":
			r = LimeSystem.mix_mortar(ctx, cr, a.target_id, int(a.params["sand"]), cr.held_object_id)
	if not r.get("ok", false):
		return ActionResult.fail(str(r.get("code", "failed")), str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	match a.type:
		"blow_air":
			return 15.0   # Blasen/Balg treten: Annahme (kleines Wesen, Energiespeicher 10–30 kJ)
		"form_clay", "mix_mortar":
			return 25.0
	return 10.0
