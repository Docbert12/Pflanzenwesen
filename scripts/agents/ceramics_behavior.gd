class_name CeramicsBehavior
extends RefCounted
## Alpha 1.13 (Plan K13): Töpfern und Brennen im Entscheider der Wesen – Optionen, kein zweiter Entscheider, kein
## Freischalter. Jede Option gründet auf dem, was das Wesen sieht und hält:
##   wet_clay      – ein freies Tonstück liegt in der Nähe, ist zu trocken zum Formen, das Wesen hält ein Gefäß mit Wasser
##   form_clay     – ein freies formbares Tonstück liegt in der Nähe → ein Gefäß formen (Wulsttechnik; mit Töpferscheibe drehen)
##   fire_pottery  – ein getrocknetes rohes Tonstück liegt in der Nähe und ein Feuer brennt → hintragen und ans Feuer
##                   (bzw. in die Brennstelle) legen
## Begrenztes Budget je Spieltag (ceramics.json → decision.budget_per_day), damit Versorgung und Überleben weiterlaufen.

static func ccfg(ctx: LifeContext) -> Dictionary:
	return ClaySystem.ccfg(ctx)


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String) -> bool:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("ceramics_budget", {})
	if int(b.get("day", -1)) != day:
		return true
	return int(b.get(key, 0)) < int(ccfg(ctx).get("decision", {}).get("budget_per_day", 3))


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("ceramics_budget", {})
	if int(b.get("day", -1)) != day:
		b = {"day": day}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["ceramics_budget"] = b


## Nächstes freies Tonstück (Ladung oder Tonkörper, ungebrannt, nicht verbaut) im Umkreis.
static func _free_clay(cr: Creature, ctx: LifeContext, r: float, want: String) -> MaterialPiece:
	var best: MaterialPiece = null
	var bd := r
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.material_id != "clay" or mp.shape == "heap" or not mp.is_free() or mp.structure_id != 0 or mp.reserved_by != 0 or want == "raw" and WritingSystem.kept(ctx, cr, mp.id):
			continue
		var body := ClaySystem.is_body(mp)
		var w := float(mp.lithic.get("water", ccfg(ctx).get("clay", {}).get("start_water", 0.10))) if body else float(ccfg(ctx).get("clay", {}).get("start_water", 0.10))
		match want:
			"raw":   # unförmiger Ton
				if body and str(mp.lithic.get("product", "klumpen")) != "klumpen":
					continue
				if mp.mass_kg < 0.4:
					continue
			"dried":
				if not body or str(mp.lithic.get("product", "klumpen")) == "klumpen" or float(mp.lithic.get("fired", 0.0)) > 0.0 or bool(mp.lithic.get("cracked", false)):
					continue
				if w > float(ccfg(ctx).get("drying", {}).get("dry_w", 0.03)) + 0.01:
					continue
				if ctx.kilns != null and ctx.kilns.shield_last.has(mp.id):
					continue
		var d := ctx.distance_xz(cr.position, mp.position)
		if d < bd:
			bd = d
			best = mp
	return best


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	var out: Array = []
	if hungry or ctx.kilns == null:
		return out
	# nur wenn es überhaupt Ton gibt (Tonkörper vorhanden oder Gelände abgebaut) – sonst kein Suchlauf
	if not ctx.kilns.active() and (ctx.earthworks == null or float(ctx.earthworks.totals.get("kg_dug", 0.0)) <= 0.0):
		return out
	var dc: Dictionary = ccfg(ctx).get("decision", {})
	var r := float(dc.get("radius_m", 10.0))
	var raw := _free_clay(cr, ctx, r, "raw")
	if raw != null and _budget_ok(cr, ctx, "form"):
		var w := float(raw.lithic.get("water", ccfg(ctx).get("clay", {}).get("start_water", 0.10))) if ClaySystem.is_body(raw) else float(ccfg(ctx).get("clay", {}).get("start_water", 0.10))
		if ClaySystem.plasticity(ctx, w) > 0.0:
			var pf := {"töpfern": float(dc.get("form_weight", 0.3)) * free * (0.5 + cr.personality.v("neugier"))}
			out.append({"id": "form_clay", "goal": "work", "u": float(pf["töpfern"]), "parts": pf, "piece": raw.id})
		elif ctx.farm != null and float(ctx.farm.water_in.get(cr.held_object_id, 0.0)) >= 0.1:
			var pw := {"ton_anfeuchten": float(dc.get("wet_weight", 0.25)) * free}
			out.append({"id": "wet_clay", "goal": "work", "u": float(pw["ton_anfeuchten"]), "parts": pw, "piece": raw.id})
	if ctx.fire != null and ctx.fire.active() and cr.held_object_id == 0 and _budget_ok(cr, ctx, "fire"):
		var dried := _free_clay(cr, ctx, r * 1.5, "dried")
		if dried != null:
			var spot = _fire_spot(ctx, dried.position, 20.0)
			if spot != null:
				var pb := {"brennen": float(dc.get("fire_weight", 0.3)) * free}
				out.append({"id": "fire_pottery", "goal": "work", "u": float(pb["brennen"]), "parts": pb, "piece": dried.id})
	return out


## Brennstelle (Grube/Ofen mit Feuer) oder brennendes Feuer in der Nähe: Ablageort fürs Brenngut.
static func _fire_spot(ctx: LifeContext, near: Vector3, r: float):
	var kid: int = ctx.kilns.kiln_at(near, r)
	if kid != 0 and float(ctx.fire.power_near(ctx.kilns.center(kid), ctx.kilns.radius(kid))["power_w"]) > 300.0:
		return {"kiln": kid, "pos": ctx.kilns.center(kid)}
	var best = null
	var bd := r
	for fid in SaveManager.sorted_keys(ctx.fire.burning):
		var mp: MaterialPiece = ctx.material_pieces.get(int(fid), null)
		if mp == null or mp.carrier_id != 0 or mp.assembly_id != 0:
			continue
		var d := ctx.distance_xz(near, mp.position)
		if d < bd:
			bd = d
			best = {"kiln": 0, "pos": mp.position}
	return best


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(int(o.get("piece", 0)), null)
	if mp == null:
		return {"ok": false, "state": "", "reason": "Ton weg"}
	match str(o["id"]):
		"form_clay", "wet_clay":
			var d := ctx.distance_xz(cr.position, mp.position)
			if d > 1.0:
				var r0 := ctx.executor.request(cr.id, "move_to", 0, mp.position, {"arrive_radius_m": 0.7})
				return {"ok": (r0["result"] as ActionResult).ok, "state": "geht_zum_ton", "reason": "geht zum Ton (%.1f m)" % d}
			if o["id"] == "wet_clay":
				var r1 := ctx.executor.request(cr.id, "wet_clay", mp.id)
				return {"ok": (r1["result"] as ActionResult).ok, "state": "knetet", "reason": "knetet Wasser in den Ton"}
			var tech := "wulst"
			var wheel := 0
			for aid in SaveManager.sorted_keys(ctx.assemblies):
				if ClaySystem.is_wheel(ctx, int(aid)) and ctx.distance_xz((ctx.assemblies[aid] as Assembly).position, cr.position) <= 1.5:
					tech = "drehen"
					wheel = int(aid)
					break
			var r2 := ctx.executor.request(cr.id, "form_clay", mp.id, null, {"product": "gefaess", "technique": tech, "wheel": wheel})
			if (r2["result"] as ActionResult).ok:
				_spend(cr, ctx, "form")
			return {"ok": (r2["result"] as ActionResult).ok, "state": "töpfert", "reason": "formt ein Gefäß (%s)" % tech}
		"fire_pottery":
			var spot = _fire_spot(ctx, mp.position, 20.0)
			if spot == null:
				return {"ok": false, "state": "", "reason": "kein Feuer mehr"}
			var sp: Vector3 = spot["pos"]
			if cr.held_object_id != mp.id:
				if ctx.distance_xz(cr.position, mp.position) > 0.9:
					var r3 := ctx.executor.request(cr.id, "move_to", 0, mp.position, {"arrive_radius_m": 0.6})
					return {"ok": (r3["result"] as ActionResult).ok, "state": "geht_zum_ton", "reason": "holt das getrocknete Tonstück"}
				var r4 := ctx.executor.request(cr.id, "equip_tool", mp.id, null, {"carry": true})   # schwere Gefäße mit beiden Händen
				return {"ok": (r4["result"] as ActionResult).ok, "state": "nimmt", "reason": "nimmt das getrocknete Tonstück"}
			if ctx.distance_xz(cr.position, sp) > 0.95:
				var r5 := ctx.executor.request(cr.id, "move_to", 0, sp, {"arrive_radius_m": 0.75})
				return {"ok": (r5["result"] as ActionResult).ok, "state": "trägt_zum_feuer", "reason": "trägt das Tonstück zum Feuer"}
			var r6: Dictionary
			if int(spot["kiln"]) != 0:
				r6 = ctx.executor.request(cr.id, "load_kiln", 0, null, {"kiln": int(spot["kiln"])})
			else:
				r6 = ctx.executor.request(cr.id, "drop", 0, null, {"object": true})
			if (r6["result"] as ActionResult).ok:
				_spend(cr, ctx, "fire")
			return {"ok": (r6["result"] as ActionResult).ok, "state": "brennt_ton", "reason": "legt das Tonstück ans Feuer"}
	return {"ok": false, "state": "", "reason": "unbekannt"}
