class_name SmeltWork
extends RefCounted
## Alpha 1.15 (Plan V26): Arbeitskette „verhuetten“ – vom Erz zum Guss, aus eigenem Bedarf. Planung und Schritte für WorkSystem; jeder Schritt ist eine
## gewöhnliche Handlung mit allen Prüfungen und wird aus dem Weltzustand geprüft (erledigt?), damit Unterbrechen, Speichern und Laden nichts
## verdoppelt. Anlass: Das Wesen kennt Erz, Holzkohle, einen leeren gebrannten Tiegel und eine Brennstelle mit Luftwerkzeug in der Nähe. Wer das
## Verhütten kennt (gehört, gesehen, getan), will es eher; sonst treibt die Neugier.
##
## Schritte: crush (Erz zerschlagen) → charge (Erz, Holzkohle, Zinnstein, Sand in den Tiegel) → load (Tiegel in die Brennstelle) → fuel (Holz) →
## light (Glut vom nächsten Feuer) → blow (Luft, bis das Metall flüssig ist) → skim (Schlacke abziehen) → handle (Stiel einstecken) →
## cast (in die zweiteilige Form gießen) → open (abkühlen lassen, Form öffnen). Ohne Form bleibt das Metall im Tiegel.

const OPS := ["crush", "charge", "load", "fuel", "light", "blow", "skim", "handle", "cast", "open"]
const LABELS := {"crush": "Erz zerschlagen", "charge": "Tiegel beschicken", "load": "Tiegel in den Ofen stellen", "fuel": "Holz nachlegen", "light": "Feuer im Ofen entzünden",
	"blow": "Luft in den Ofen blasen", "skim": "Schlacke abziehen", "handle": "Stiel in den Tiegel stecken", "cast": "Metall gießen", "open": "Form öffnen"}


static func c() -> Dictionary:
	return MetalBehavior.bcfg()


## Was liegt bereit? {} = es fehlt etwas Nötiges.
static func setup_of(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.metallurgy == null or ctx.kilns == null or not ctx.metallurgy.has_ore_or_metal() or ctx.kilns.kilns.is_empty():
		return {}
	var r := float(c().get("smelt_radius_m", 12.0))
	var near := MetalBehavior.near_pieces(cr, ctx, r)
	var ore: MaterialPiece = null
	var ore_v := 0.0
	var tin: MaterialPiece = null
	var coal: MaterialPiece = null
	var sand: MaterialPiece = null
	var cup: MaterialPiece = null
	var mold: MaterialPiece = null
	var rod: MaterialPiece = null
	for p in near:
		var mp := p as MaterialPiece
		if OreSystem.is_ore(mp) and not OreSystem.kind_of(mp) in ["calamine", "iron_ore"]:          # Eisenerz braucht den Rennofen (IronWork)
			var v := (1.0 - OreSystem.frac(mp, "gan")) * mp.mass_kg
			if OreSystem.kind_of(mp) == "tin_ore" and tin == null:
				tin = mp
			if v > ore_v and mp.mass_kg >= 0.05:
				ore_v = v
				ore = mp
		elif mp.material_id == "charcoal" and (coal == null or mp.mass_kg > coal.mass_kg):
			coal = mp
		elif mp.material_id == "sand" and sand == null and mp.shape != "heap":
			sand = mp
		elif cup == null and mp.shape == "cup" and str(mp.lithic.get("product", "")) == "tiegel" and float(mp.lithic.get("fired", 0.0)) >= 1.0 \
				and not bool(mp.lithic.get("cracked", false)) and ConstructionSystem.contents_of(ctx, mp.id).is_empty():
			cup = mp
		elif mold == null and MetalCraft.is_mold2(mp) and not bool(mp.lithic.get("cracked", false)) and ConstructionSystem.contents_of(ctx, mp.id).is_empty():
			mold = mp
		elif rod == null and mp.shape == "rod" and mp.material_id == "wood" and mp.dims_m.x >= 0.45 and mp.dims_m.y <= 0.04:
			rod = mp
	if ore == null or coal == null or cup == null or coal.mass_kg < 0.02:
		return {}
	var kid: int = ctx.kilns.kiln_at(cup.position, r)
	if kid == 0:
		return {}
	var cen: Vector3 = ctx.kilns.center(kid)
	var air := false
	for id in ctx.assemblies:
		if ctx.kilns.air_tool(int(id)) != "" and ctx.distance_xz((ctx.assemblies[id] as Assembly).position, cen) <= 1.2:
			air = true
	for p2 in near:
		if ctx.kilns.air_tool((p2 as MaterialPiece).id) != "":
			air = true
	if not air:
		return {}
	if tin == ore or OreSystem.kind_of(ore) != "malachite":
		tin = null
	return {"ore": ore.id, "tin": tin.id if tin != null else 0, "coal": coal.id, "sand": sand.id if sand != null else 0, "cup": cup.id, "kiln": kid,
		"mold": mold.id if mold != null else 0, "rod": rod.id if rod != null else 0, "hammer": MetalBehavior.hammer_id(cr, ctx, near)}


static func need(cr: Creature, ctx: LifeContext, ws: WorkSystem) -> Dictionary:
	if c().is_empty() or not bool(c().get("enabled", true)):
		return {}
	if ctx.now() - float(ws.last_smelt_t.get(cr.id, -1.0e9)) < float(c().get("smelt_cooldown_s", 900.0)):
		return {}
	var su := setup_of(cr, ctx)
	if su.is_empty():
		return {}
	var knows := MetalLore.knows_smelting(cr)
	return {"goal": "verhuetten", "need": float(c().get("smelt_need_known" if knows else "smelt_need", 0.5)) * (1.0 if knows else 0.4 + cr.personality.v("neugier")), "opts": {"smelt": su},
		"why": "Erz, Holzkohle, Tiegel und Ofen mit Blasebalg sind da%s" % ("; weiß, dass aus dem Erz Metall wird" if knows else " – will sehen, was aus dem Stein in der Glut wird")}


## Plan aus den bereitliegenden Dingen. {ok, steps, message, dest, target}
static func plan(ctx: LifeContext, su: Dictionary) -> Dictionary:
	var ore: MaterialPiece = ctx.material_pieces.get(int(su.get("ore", 0)), null)
	var cup: MaterialPiece = ctx.material_pieces.get(int(su.get("cup", 0)), null)
	var coal: MaterialPiece = ctx.material_pieces.get(int(su.get("coal", 0)), null)
	if ore == null or cup == null or coal == null:
		return {"ok": false, "message": "Erz, Holzkohle oder Tiegel fehlt"}
	var fine := float(c().get("crush_to_mm", 6.0))
	var steps: Array = []
	if float(ore.lithic.get("grain_mm", 50.0)) > fine and int(su.get("hammer", 0)) != 0:
		steps.append({"op": "crush", "target": ore.id, "tool": int(su["hammer"]), "to": fine})
	# Mengen: ein gemahlenes Erz lässt sich abteilen; Holzkohle nach dem Bedarf der Reduktion, reichlich
	var kg := minf(ore.mass_kg, float(c().get("ore_kg", 0.5)))
	steps.append({"op": "charge", "obj": ore.id, "cup": cup.id, "kg": snappedf(kg, 0.001), "mat": ore.material_id})
	if int(su.get("tin", 0)) != 0:
		steps.append({"op": "charge", "obj": int(su["tin"]), "cup": cup.id, "kg": snappedf(kg * float(c().get("tin_share", 0.07)), 0.001), "mat": "tin_ore"})
	steps.append({"op": "charge", "obj": coal.id, "cup": cup.id, "kg": snappedf(minf(coal.mass_kg, kg * float(c().get("coal_share", 0.2))), 0.001), "mat": "charcoal"})
	if int(su.get("sand", 0)) != 0:
		steps.append({"op": "charge", "obj": int(su["sand"]), "cup": cup.id, "kg": snappedf(kg * float(c().get("flux_share", 0.1)), 0.001), "mat": "sand"})
	var kid := int(su["kiln"])
	steps.append({"op": "load", "cup": cup.id, "kiln": kid})
	steps.append({"op": "fuel", "kiln": kid, "kg": float(c().get("fuel_kg", 1.5))})
	steps.append({"op": "light", "kiln": kid})
	steps.append({"op": "blow", "kiln": kid, "cup": cup.id})
	steps.append({"op": "skim", "cup": cup.id})
	var msg := "zerschlägt Erz, beschickt Tiegel #%d, bläst im Ofen #%d" % [cup.id, kid]
	if int(su.get("mold", 0)) != 0 and int(su.get("rod", 0)) != 0:
		steps.append({"op": "handle", "cup": cup.id, "rod": int(su["rod"])})
		steps.append({"op": "cast", "cup": cup.id, "mold": int(su["mold"])})
		steps.append({"op": "open", "mold": int(su["mold"])})
		msg += ", gießt in Form #%d" % int(su["mold"])
	steps.append({"op": "check"})
	return {"ok": true, "steps": steps, "dest": cup.id, "target": ore.id, "message": msg}


static func _has(ctx: LifeContext, cup_id: int, mat: String) -> bool:
	for q in ConstructionSystem.contents_of(ctx, cup_id):
		if (q as MaterialPiece).material_id == mat:
			return true
	return false


## Stand im Tiegel: {"metal": kg flüssig, "solid": kg fest, "ore": noch Erz drin}
static func melt_of(ctx: LifeContext, cup_id: int) -> Dictionary:
	var liq := 0.0
	var sol := 0.0
	var ore := false
	for q in ConstructionSystem.contents_of(ctx, cup_id):
		var mp := q as MaterialPiece
		if OreSystem.is_ore(mp):
			ore = true
		elif AlloySystem.is_metal(mp.material_id):
			if mp.liquid_fraction() >= 0.95:
				liq += mp.mass_kg
			else:
				sol += mp.mass_kg
	return {"metal": liq, "solid": sol, "ore": ore}


## Holz in der Brennstelle [kg].
static func fuel_kg(ctx: LifeContext, kid: int) -> float:
	var cen: Vector3 = ctx.kilns.center(kid)
	var r: float = ctx.kilns.radius(kid)
	var s := 0.0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.material_id in ["wood", "charcoal"] and mp.container_id == 0 and mp.carrier_id == 0 and mp.assembly_id == 0 and ctx.distance_xz(mp.position, cen) <= r:
			s += mp.mass_kg
	return s


## Nächstes bekanntes Stück Holz, das noch nicht in der Brennstelle liegt (für „fuel“ und „light“). reserve: nicht anrühren (Stiel).
static func _wood(cr: Creature, ctx: LifeContext, kid: int, reserve: int) -> int:
	var cen: Vector3 = ctx.kilns.center(kid)
	for p in MetalBehavior.near_pieces(cr, ctx, float(c().get("smelt_radius_m", 12.0)) + 4.0):
		var mp := p as MaterialPiece
		if mp.id != reserve and mp.material_id == "wood" and mp.shape == "rod" and mp.assembly_id == 0 and ctx.distance_xz(mp.position, cen) > ctx.kilns.radius(kid) and not ctx.fire.is_burning(mp.id):
			return mp.id
	return 0


static func _reserve(w: WorkChain) -> int:
	for s in w.steps:
		if str(s["op"]) == "handle":
			return int(s["rod"])
	return 0


## Holt Stück id in die Hand (Hand vorher frei machen). {} = ist in der Hand.
static func _take(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, id: int, ctx: LifeContext) -> Dictionary:
	if cr.held_object_id != 0 and cr.held_object_id == ConstructionSystem.top_id(ctx, id):
		return {}
	if cr.held_object_id != 0:
		return ws._req(cr, w, "drop", 0, null, {"object": true}, "legt #%d ab" % cr.held_object_id, ctx)
	return ws._request_with_prep(cr, w, s, "equip_tool", id, {"carry": true}, ctx)


## Zur Brennstelle treten. {} = steht nah genug.
static func _to_kiln(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, kid: int, dist: float, ctx: LifeContext) -> Dictionary:
	var cen: Vector3 = ctx.kilns.center(kid)
	var d := ctx.distance_xz(cr.position, cen)
	if d <= dist + 0.35 or d <= 1.75 and int(s.get("moves", 0)) >= 1:   # Ankunftsradius des Gehens: 0,3 m; wer schon gegangen ist und in Reichweite des Ofens (1,8 m) steht, geht nicht noch einmal
		return {}
	return ws._move_near(cr, w, s, cen, dist, ctx)


## Arbeitsplatz am heißen Ofen: 0,8 m von der Mitte, in Richtung toward – nah genug für die Reichweite, weit genug von der Glut. {} = steht dort.
static func _stand_at(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, kid: int, toward: Vector3, ctx: LifeContext) -> Dictionary:
	var cen: Vector3 = ctx.kilns.center(kid)
	var dir := Vector3(toward.x - cen.x, 0, toward.z - cen.z)
	if dir.length() < 0.05:
		dir = Vector3(1, 0, 0)
	var at := cen + dir.normalized() * 0.8
	if ctx.distance_xz(cr.position, at) <= 0.25:
		return {}
	s["moves"] = int(s.get("moves", 0)) + 1
	if int(s["moves"]) > 6:
		return ws._fail(cr, w, s, "Arbeitsplatz am Ofen nicht erreichbar", ctx)
	return ws._req(cr, w, "move_to", 0, at, {"arrive_radius_m": 0.12}, "tritt an den Ofen", ctx)


static func step(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, ctx: LifeContext) -> Dictionary:
	var op := str(s["op"])
	var kid := int(s.get("kiln", 0))
	if kid != 0 and not ctx.kilns.kilns.has(kid):
		return ws._fail(cr, w, s, "die Brennstelle ist weg", ctx)
	if s.has("cup") and not ctx.material_pieces.has(int(s["cup"])):
		return ws._fail(cr, w, s, "der Tiegel ist weg", ctx)
	match op:
		"crush":
			var ore: MaterialPiece = ctx.material_pieces.get(int(s["target"]), null)
			if ore == null:
				return ws._fail(cr, w, s, "das Erz ist weg", ctx)
			w.current_obj = ore.id
			if float(ore.lithic.get("grain_mm", 50.0)) <= float(s["to"]) or int(s.get("rounds", 0)) >= 16:
				ws._done(w, s, "Korn %.0f mm" % float(ore.lithic.get("grain_mm", 50.0)), ctx)
				return {"next": true}
			var t := _take(ws, cr, w, s, int(s["tool"]), ctx)
			if not t.is_empty():
				return t
			s["rounds"] = int(s.get("rounds", 0)) + 1
			return ws._request_with_prep(cr, w, s, "deform_material", ore.id, {"strikes": 30}, ctx)
		"charge":
			if _has(ctx, int(s["cup"]), str(s["mat"])):
				ws._done(w, s, "%s ist im Tiegel" % str(s["mat"]), ctx)
				return {"next": true}
			var q: MaterialPiece = ctx.material_pieces.get(int(s["obj"]), null)
			if q == null:
				if str(s["mat"]) in ["sand", "tin_ore"]:
					s["skipped"] = true
					ws._done(w, s, "%s ist nicht mehr da" % str(s["mat"]), ctx)
					return {"next": true}
				return ws._fail(cr, w, s, "%s ist nicht mehr da" % str(s["mat"]), ctx)
			w.current_obj = q.id
			var t2 := _take(ws, cr, w, s, q.id, ctx)
			if not t2.is_empty():
				return t2
			return ws._request_with_prep(cr, w, s, "put_into_container", int(s["cup"]), {"purpose": "beschicken", "kg": float(s["kg"])}, ctx)
		"load":
			var cup: MaterialPiece = ctx.material_pieces[int(s["cup"])]
			w.current_obj = cup.id
			if cup.carrier_id == 0 and ctx.distance_xz(cup.position, ctx.kilns.center(kid)) <= ctx.kilns.radius(kid):
				ws._done(w, s, "der Tiegel steht in der Brennstelle", ctx)
				return {"next": true}
			var t3 := _take(ws, cr, w, s, cup.id, ctx)
			if not t3.is_empty():
				return t3
			var g := _to_kiln(ws, cr, w, s, kid, 1.1, ctx)
			return g if not g.is_empty() else ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "stellt den Tiegel in den Ofen", ctx)
		"fuel":
			if fuel_kg(ctx, kid) >= float(s["kg"]) or int(s.get("n", 0)) >= 8:
				ws._done(w, s, "%.1f kg Brennstoff im Ofen" % fuel_kg(ctx, kid), ctx)
				return {"next": true}
			var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if held == null or held.material_id != "wood" or held.id == _reserve(w):
				var wid := _wood(cr, ctx, kid, _reserve(w))
				if wid == 0:
					if fuel_kg(ctx, kid) > 0.3:
						ws._done(w, s, "kein Holz mehr in der Nähe", ctx)
						return {"next": true}
					return ws._fail(cr, w, s, "kein Holz für den Ofen", ctx)
				return _take(ws, cr, w, s, wid, ctx)
			if not bool(s.get("carry", false)):
				s["carry"] = true        # Holz in der Hand: der Weg zum Ofen zählt neu
				s["moves"] = 0
			var g2 := _to_kiln(ws, cr, w, s, kid, 1.1, ctx)
			if not g2.is_empty():
				return g2
			s["n"] = int(s.get("n", 0)) + 1
			s["carry"] = false
			s["moves"] = 0
			return ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "legt Holz in den Ofen", ctx)
		"light":
			if float(ctx.fire.power_near(ctx.kilns.center(kid), ctx.kilns.radius(kid))["power_w"]) > 200.0:
				ws._done(w, s, "das Feuer im Ofen brennt", ctx)
				return {"next": true}
			var h: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if h != null and ctx.fire.is_burning(h.id):
				var g3 := _to_kiln(ws, cr, w, s, kid, 1.1, ctx)
				return g3 if not g3.is_empty() else ws._req(cr, w, "load_kiln", 0, null, {"kiln": kid}, "zündet den Ofen an", ctx)
			var f := FireBehavior._nearest_fire(cr, ctx, float(ctx.fire.cfg.get("fire_visibility_m", 25.0)))
			if f.is_empty():
				return ws._fail(cr, w, s, "kein Feuer in Sicht, um den Ofen anzuzünden", ctx)
			if h == null or h.material_id != "wood" or h.shape != "rod":
				var wid2 := _wood(cr, ctx, kid, _reserve(w))
				if wid2 == 0:
					return ws._fail(cr, w, s, "kein Holzstab als Fackel", ctx)
				return _take(ws, cr, w, s, wid2, ctx)
			if ctx.distance_xz(cr.position, f["pos"]) > 0.95:
				s["moves"] = int(s.get("moves", 0)) + 1
				if int(s["moves"]) > 6:
					return ws._fail(cr, w, s, "das Feuer ist nicht erreichbar", ctx)
				return ws._req(cr, w, "move_to", 0, f["pos"], {"arrive_radius_m": 0.7}, "geht zum Feuer", ctx)
			s["moves"] = 0
			return ws._req(cr, w, "fire", int(f["id"]), null, {"op": "light"}, "entzündet eine Fackel", ctx)
		"blow":
			var m := melt_of(ctx, int(s["cup"]))
			if float(m["metal"]) > 0.0 and not bool(m["ore"]):
				ws._done(w, s, "%.0f g Metall sind flüssig" % (float(m["metal"]) * 1000.0), ctx)
				return {"next": true}
			if float(s.get("blown_s", 0.0)) >= float(c().get("blow_max_s", 3600.0)):
				return ws._fail(cr, w, s, "es wird nicht heiß genug (%.0f °C nach %.0f s Luft)" % [ctx.kilns.chamber_k(kid) - 273.15, float(s["blown_s"])], ctx)
			return blow_once(ws, cr, w, s, kid, 60.0, ctx)
		"skim":
			if not _has(ctx, int(s["cup"]), "slag") or int(s.get("tries", 0)) >= 2:
				ws._done(w, s, "keine Schlacke mehr im Tiegel", ctx)
				return {"next": true}
			# Schlacke zieht man mit einem Stab ab
			var hr: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if hr == null or hr.shape != "rod":
				var rid := _reserve(w) if _reserve(w) != 0 and ctx.material_pieces.has(_reserve(w)) else _wood(cr, ctx, _kiln_of(w), 0)
				if rid == 0:
					s["skipped"] = true
					ws._done(w, s, "kein Stab zum Abziehen der Schlacke", ctx)
					return {"next": true}
				return _take(ws, cr, w, s, rid, ctx)
			var gs := _stand_at(ws, cr, w, s, _kiln_of(w), cr.position, ctx)
			if not gs.is_empty():
				return gs
			s["tries"] = int(s.get("tries", 0)) + 1
			return ws._req(cr, w, "skim_slag", int(s["cup"]), null, {}, "zieht die Schlacke ab", ctx)
		"handle":
			if ConstructionSystem.top_id(ctx, int(s["cup"])) != int(s["cup"]):
				ws._done(w, s, "der Stiel steckt im Tiegel", ctx)
				return {"next": true}
			var t4 := _take(ws, cr, w, s, int(s["rod"]), ctx)
			if not t4.is_empty():
				return t4
			var gh := _stand_at(ws, cr, w, s, _kiln_of(w), cr.position, ctx)
			return gh if not gh.is_empty() else ws._req(cr, w, "insert_handle", int(s["cup"]), null, {}, "steckt den Stiel in den Tiegel", ctx)
		"cast":
			if not ctx.material_pieces.has(int(s["mold"])):
				return ws._fail(cr, w, s, "die Form ist weg", ctx)
			if not ConstructionSystem.contents_of(ctx, int(s["mold"])).is_empty():
				ws._done(w, s, "in Form #%d gegossen" % int(s["mold"]), ctx)
				return {"next": true}
			var m2 := melt_of(ctx, int(s["cup"]))
			if float(m2["metal"]) <= 0.0:
				if float(m2["solid"]) > 0.0 and int(s.get("reheat", 0)) < 2:
					s["reheat"] = int(s.get("reheat", 0)) + 1
					w.steps.insert(w.step_i, {"op": "blow", "kiln": _kiln_of(w), "cup": int(s["cup"]), "status": "offen"})
					return {"next": true}
				return ws._fail(cr, w, s, "das Metall ist nicht flüssig", ctx)
			# zwischen Ofen und Form: beide in Reichweite (steht die Form weiter weg, trägt es den Tiegel hin)
			var mpos: Vector3 = ctx.position_of(int(s["mold"]))
			var top := ConstructionSystem.top_id(ctx, int(s["cup"]))
			if cr.held_object_id != top and ctx.distance_xz(mpos, ctx.kilns.center(_kiln_of(w))) <= 1.8:
				var gc := _stand_at(ws, cr, w, s, _kiln_of(w), mpos, ctx)
				if not gc.is_empty():
					return gc
				return ws._req(cr, w, "pour_into_mold", top, null, {"mold": int(s["mold"])}, "gießt das Metall in die Form", ctx)
			return ws._request_with_prep(cr, w, s, "pour_into_mold", top, {"mold": int(s["mold"])}, ctx, mpos)
		"open":
			var mo: MaterialPiece = ctx.material_pieces.get(int(s["mold"]), null)
			if mo == null:
				return ws._fail(cr, w, s, "die Form ist weg", ctx)
			var inside := ConstructionSystem.contents_of(ctx, mo.id)
			if inside.is_empty():
				ws._done(w, s, "die Form ist leer, der Guss liegt daneben", ctx)
				return {"next": true}
			w.current_obj = mo.id
			if (inside[0] as MaterialPiece).temperature_k() > ToolUseSystem.safe_k(ctx) and float(s.get("waited_s", 0.0)) < float(c().get("open_wait_max_s", 1800.0)):
				s["waited_s"] = float(s.get("waited_s", 0.0)) + 10.0
				return ws._req(cr, w, "wait", 0, null, {"duration_s": 10.0, "reason": "lässt den Guss abkühlen"}, "lässt den Guss abkühlen", ctx)
			if cr.held_object_id != 0:
				return ws._req(cr, w, "drop", 0, null, {"object": true}, "legt #%d ab" % cr.held_object_id, ctx)
			return ws._request_with_prep(cr, w, s, "open_mold", mo.id, {}, ctx)
	return ws._fail(cr, w, s, "unbekannter Schritt %s" % op, ctx)


## Einmal Luft geben (secs): vorher Holz nachlegen, wenn wenig da ist, die Hand frei machen und an den Blasebalg treten. Auch für IronWork (1.19).
static func blow_once(ws: WorkSystem, cr: Creature, w: WorkChain, s: Dictionary, kid: int, secs: float, ctx: LifeContext) -> Dictionary:
	if fuel_kg(ctx, kid) < float(c().get("fuel_low_kg", 0.7)) and _wood(cr, ctx, kid, _reserve(w)) != 0:
		w.steps.insert(w.step_i, {"op": "fuel", "kiln": kid, "kg": float(c().get("fuel_kg", 1.5)), "status": "offen"})
		return {"next": true}
	if cr.held_object_id != 0 and ctx.kilns.air_tool(cr.held_object_id) == "":
		return ws._req(cr, w, "drop", 0, null, {"object": true}, "legt #%d ab, um zu blasen" % cr.held_object_id, ctx)
	# an den Blasebalg treten (er liegt neben der Brennstelle)
	var bp = _bellows_pos(ctx, kid)
	if cr.held_object_id == 0 and bp != null and (ctx.distance_xz(cr.position, bp) > 0.75 or ctx.distance_xz(cr.position, ctx.kilns.center(kid)) > 1.75):
		var out: Vector3 = (bp as Vector3) - (ctx.kilns.center(kid) as Vector3)
		out.y = 0.0
		var at: Vector3 = (bp as Vector3) + out.normalized() * 0.4
		s["moves"] = int(s.get("moves", 0)) + 1
		if int(s["moves"]) > 6:
			return ws._fail(cr, w, s, "Platz am Blasebalg nicht erreichbar", ctx)
		return ws._req(cr, w, "move_to", 0, at, {"arrive_radius_m": 0.2}, "geht an den Blasebalg", ctx)
	s["blown_s"] = float(s.get("blown_s", 0.0)) + secs
	s["moves"] = 0
	return ws._req(cr, w, "blow_air", 0, null, {"kiln": kid, "seconds": secs}, "bläst Luft in den Ofen", ctx)


## Wartet die Kette nur noch darauf, dass der Guss in der Form abkühlt?
static func cooling(w: WorkChain, ctx: LifeContext) -> bool:
	var s := w.current_step()
	if str(s.get("op", "")) != "open":
		return false
	for q in ConstructionSystem.contents_of(ctx, int(s.get("mold", 0))):
		if (q as MaterialPiece).temperature_k() > ToolUseSystem.safe_k(ctx):
			return true
	return false


## Lage des Blasebalgs neben der Brennstelle oder null.
static func _bellows_pos(ctx: LifeContext, kid: int):
	var cen: Vector3 = ctx.kilns.center(kid)
	var best = null
	var bd := 1.2
	for id in ctx.assemblies:
		var a: Assembly = ctx.assemblies[id]
		if a.carrier_id == 0 and ctx.kilns.air_tool(int(id)) != "" and ctx.distance_xz(a.position, cen) <= bd:
			bd = ctx.distance_xz(a.position, cen)
			best = a.position
	return best


static func _kiln_of(w: WorkChain) -> int:
	for s in w.steps:
		if int(s.get("kiln", 0)) != 0:
			return int(s["kiln"])
	return 0


## Ergebnis: Metall gewonnen? {"ok", "kg", "material", "text"}
static func result(w: WorkChain, ctx: LifeContext) -> Dictionary:
	var kg := 0.0
	var mat := ""
	var tool := ""
	for q in ConstructionSystem.contents_of(ctx, w.dest_id):
		if AlloySystem.is_metal((q as MaterialPiece).material_id):
			kg += (q as MaterialPiece).mass_kg
			mat = (q as MaterialPiece).material_id
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if str(mp.lithic.get("kind", "")) == "metallkopf" and mp.created_t >= w.started_t and ctx.distance_xz(mp.position, ctx.position_of(w.dest_id)) < 4.0:
			kg += mp.mass_kg
			mat = mp.material_id
			tool = mp.label
	return {"ok": kg > 0.0, "kg": snappedf(kg, 0.0001), "material": mat, "text": "%.0f g %s%s" % [kg * 1000.0, MetalLore.name_of(mat), (", gegossen: %s" % tool) if tool != "" else ""]}
