class_name ClaySystem
extends RefCounted
## Alpha 1.13 (Roadmap Muss 1–4, 6–7, 9; Plan K1–K8): Ton gewinnen, formen, trocknen, brennen.
## Ein Tonkörper ist ein Materialstück aus „clay“ mit lithic {kind: "clay_body", dry_kg, water (kg Wasser je kg Ton), product,
## technique, wall_m, shrink, cracked, fired (0..1), sinter (0..1), bloated, burst}. Die Stückmasse = dry_kg × (1 + water).
## Formbar nur im plastischen Bereich (zu trocken bröckelt, zu nass sackt zusammen). Trocknen: Wasser verdunstet (gebucht),
## linearer Schwund, Riss bei zu schnellem Trocknen dicker Wände. Brennen (KilnSystem): ab ~550 °C unumkehrbar zu Irdenware,
## Sintergrad nach Temperatur und Zeit (Festigkeit ↑, Porosität ↓); feucht ins Feuer → platzt; zu heiß → bläht.
## Ungebrannt im Wasser weicht der Ton auf, gebrannt hält er.

static func ccfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("ceramics") if ctx.db != null else {}


static func is_body(mp: MaterialPiece) -> bool:
	return mp != null and str(mp.lithic.get("kind", "")) == "clay_body"


## Ton (Ladung aus dem Gelände oder Stück aus Ton) zum Tonkörper machen. Die Masse bleibt: das Stück ist feuchter Ton mit
## Grubenfeuchte start_water (Wasser je kg trockenem Ton) – es entsteht keine Masse. Stammt das Stück aus der Erdbilanz
## (Schüttgut-Ladung oder Fund), verlässt es sie als verarbeiteter Werkstoff (EarthworksSystem.totals["kg_worked"]).
static func ensure_body(ctx: LifeContext, mp: MaterialPiece) -> Dictionary:
	if mp == null or mp.material_id != "clay":
		return {"ok": false, "message": "kein Ton"}
	if is_body(mp):
		return {"ok": true}
	if mp.assembly_id != 0 or mp.structure_id != 0 or mp.shape == "heap":
		return {"ok": false, "message": "erst eine Ladung Ton vom Haufen nehmen"}
	var c: Dictionary = ccfg(ctx).get("clay", {})
	var w := float(c.get("start_water", 0.10))
	if (mp.origin == "schuettgut" or mp.origin.begins_with("find:")) and ctx.earthworks != null:
		ctx.earthworks.totals["kg_worked"] = float(ctx.earthworks.totals.get("kg_worked", 0.0)) + mp.mass_kg
	mp.origin = "ton:%s" % mp.origin
	mp.lithic = {"kind": "clay_body", "dry_kg": snappedf(mp.mass_kg / (1.0 + w), 1e-9), "water": w, "product": "klumpen", "technique": "",
		"wall_m": 0.0, "shrink": 0.0, "cracked": false, "fired": 0.0, "sinter": 0.0}
	mp.lithic["dry_kg"] = mp.mass_kg / (1.0 + w)
	if ctx.kilns != null:
		ctx.kilns.book["clay_in_kg"] = float(ctx.kilns.book.get("clay_in_kg", 0.0)) + mp.mass_kg
	return {"ok": true}


## Teil eines Tonkörpers abnehmen (kg feuchte Masse) – neues Tonstück gleicher Feuchte und Temperatur.
static func take_lump(ctx: LifeContext, src: MaterialPiece, kg: float) -> Dictionary:
	var r := ensure_body(ctx, src)
	if not r.get("ok", false):
		return r
	if float(src.lithic.get("fired", 0.0)) > 0.0:
		return {"ok": false, "message": "gebrannter Ton lässt sich nicht teilen"}
	if kg >= src.mass_kg - 0.005:
		return {"ok": true, "piece": src}
	var tp := MaterialProcessSystem.take_portion(ctx, src, kg, false)
	if not tp.get("ok", false):
		return tp
	var p: MaterialPiece = tp["piece"]
	var w := float(src.lithic["water"])
	p.lithic = src.lithic.duplicate(true)
	p.lithic["dry_kg"] = p.mass_kg / (1.0 + w)
	p.lithic["product"] = "klumpen"
	p.shape = "lump"
	p.origin = src.origin
	p.rescale_to_mass()
	src.lithic["dry_kg"] = src.mass_kg / (1.0 + w)
	src.rescale_to_mass()
	return {"ok": true, "piece": p}


## Wasser aus dem gehaltenen dichten Gefäß in den Ton (bis plastic_opt); Wasserbuchung über FarmSystem.water_in.
static func wet(ctx: LifeContext, cr: Creature, clay_id: int, container_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(clay_id, null)
	var r := ensure_body(ctx, mp)
	if not r.get("ok", false):
		return r
	if float(mp.lithic.get("fired", 0.0)) > 0.0:
		return {"ok": false, "message": "gebrannter Ton nimmt kein Wasser mehr auf"}
	if ctx.farm == null:
		return {"ok": false, "message": "kein Wasser"}
	var have := float(ctx.farm.water_in.get(container_id, 0.0))
	if have <= 1e-6:
		return {"ok": false, "message": "kein Wasser im Gefäß"}
	var c: Dictionary = ccfg(ctx).get("clay", {})
	var dry := float(mp.lithic["dry_kg"])
	var need_l := maxf(0.0, (float(c.get("plastic_opt", 0.22)) - float(mp.lithic["water"])) * dry)
	var l := minf(have, need_l)
	if l <= 1e-6:
		return {"ok": false, "message": "der Ton ist schon feucht genug (%.0f %%)" % (float(mp.lithic["water"]) * 100.0)}
	ctx.farm.water_in[container_id] = have - l
	if float(ctx.farm.water_in[container_id]) <= 1e-9:
		ctx.farm.water_in.erase(container_id)
	ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + l
	if ctx.kilns != null:
		ctx.kilns.book["water_added_l"] = float(ctx.kilns.book.get("water_added_l", 0.0)) + l
	mp.lithic["water"] = float(mp.lithic["water"]) + l / dry
	set_mass(ctx, mp, dry * (1.0 + float(mp.lithic["water"])))
	return {"ok": true, "message": "%.2f l Wasser in den Ton geknetet (Feuchte %.0f %%)" % [l, float(mp.lithic["water"]) * 100.0]}


## Formbarkeit 0..1 aus dem Wassergehalt (Dreieck um plastic_opt).
static func plasticity(ctx: LifeContext, w: float) -> float:
	var c: Dictionary = ccfg(ctx).get("clay", {})
	var lo := float(c.get("plastic_min", 0.16))
	var op := float(c.get("plastic_opt", 0.22))
	var hi := float(c.get("plastic_max", 0.30))
	if w <= lo or w >= hi:
		return 0.0
	return (w - lo) / (op - lo) if w <= op else (hi - w) / (hi - op)


## Ist das gehaltene Objekt eine Töpferscheibe (Verbund aus flachem Stein-/Holzstück und Achse)?
static func is_wheel(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	var disc := false
	var axle := false
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p == null:
			continue
		if p.shape == "block" and p.material_id in ["stone", "wood", "earthenware"] and p.dims_m.y <= 0.08 and p.dims_m.x >= 0.25 and p.mass_kg >= float(ccfg(ctx).get("clay", {}).get("wheel_min_kg", 1.0)):
			disc = true
		elif p.shape == "rod" and p.material_id == "wood":
			axle = true
	return disc and axle and not a.connections.is_empty()


## Formen: Technik wulst | platte | drehen (Töpferscheibe in Reichweite) | ziegel | kugel; Produkt aus ceramics.json → products.
static func form(ctx: LifeContext, cr: Creature, clay_id: int, product: String, technique: String, wheel_id: int = 0, cast: String = "") -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(clay_id, null)
	var r := ensure_body(ctx, mp)
	if not r.get("ok", false):
		return r
	if float(mp.lithic.get("fired", 0.0)) > 0.0:
		return {"ok": false, "message": "gebrannter Ton lässt sich nicht mehr formen"}
	var cc := ccfg(ctx)
	var pd: Dictionary = cc.get("products", {}).get(product, {})
	if pd.is_empty():
		return {"ok": false, "message": "unbekanntes Produkt %s" % product}
	var dry := float(mp.lithic["dry_kg"])
	if dry < float(pd.get("min_kg", 0.0)) or dry > float(pd.get("max_kg", 99.0)):
		return {"ok": false, "message": "%.2f kg Ton passen nicht für %s (%.2f–%.2f kg)" % [dry, product, float(pd.get("min_kg", 0.0)), float(pd.get("max_kg", 99.0))]}
	if product == "formhaelfte" and MetalCraft.kind_cfg(cast).is_empty():
		return {"ok": false, "message": "für die Formhälfte fehlt die Hohlform (Beil, Meißel, Messer, Pickel, Rohling)"}
	var w := float(mp.lithic["water"])
	var pl := plasticity(ctx, w)
	if pl <= 0.0:
		return {"ok": false, "code": "not_plastic", "message": "der Ton ist zu %s zum Formen (Feuchte %.0f %%)" % ["trocken – er bröckelt" if w < float(cc["clay"].get("plastic_opt", 0.22)) else "nass – er sackt zusammen", w * 100.0]}
	if technique == "drehen" and not is_wheel(ctx, wheel_id):
		return {"ok": false, "message": "zum Drehen fehlt eine Töpferscheibe"}
	var wall := float(cc["clay"].get("wall_m", {}).get(technique, 0.010))
	if technique == "drehen":
		wall *= 1.0      # gleichmäßig dünn
	mp.lithic["product"] = product
	mp.lithic["technique"] = technique
	mp.lithic["by"] = cr.id if cr != null else 0
	mp.lithic["wall_m"] = wall
	mp.lithic["evenness"] = snappedf(pl * (1.0 if technique == "drehen" else 0.7), 0.001)
	mp.shape = str(pd.get("shape", "lump"))
	var vol := dry / 1600.0
	match product:
		"gefaess", "tiegel", "gussform":
			mp.cavity_m3 = dry * float(pd.get("cavity_per_kg", 0.001))
			var side := pow(vol + mp.cavity_m3, 1.0 / 3.0) * 1.2
			mp.dims_m = Vector3(side, side, side)
		"ziegel":
			var s := pow(vol / 0.5, 1.0 / 3.0)
			mp.dims_m = Vector3(s * 1.6, s * 0.5, s * 0.8)
		"wirtel":
			mp.dims_m = Vector3(0.05, 0.015, 0.05)
			mp.lithic["holes"] = 1
		"duese":
			var dd := 0.03
			mp.dims_m = Vector3(clampf(vol / (PI * 0.25 * dd * dd), 0.05, 0.6), dd, dd)
			mp.lithic["holes"] = 1
		"deckel":   # Alpha 1.15: flacher Deckel für einen Tiegel
			var ds := pow(vol / 0.2, 1.0 / 3.0)
			mp.dims_m = Vector3(ds, ds * 0.2, ds)
		"formhaelfte":   # Alpha 1.15: Hälfte einer zweiteiligen Gussform mit eingedrückter Hohlform
			mp.lithic["cast"] = cast
			var kd: Array = MetalCraft.kind_cfg(cast)["dims"]
			var fx := maxf(float(kd[0]) * 1.35, 0.06)
			var fz := maxf(float(kd[2]) * 1.8, 0.04)
			mp.dims_m = Vector3(fx, vol / (fx * fz), fz)
		_:
			var k := pow(vol, 1.0 / 3.0)
			mp.dims_m = Vector3(k, k, k)
	mp.size_m = maxf(mp.dims_m.x, maxf(mp.dims_m.y, mp.dims_m.z))
	mp.label = {"gefaess": "Tongefäß (roh)", "tiegel": "Tiegel (roh)", "gussform": "Gussform (roh)", "ziegel": "Lehmziegel (roh)", "wirtel": "Wirtel (roh)", "ofenwand": "Ofenwand (roh)", "duese": "Blasdüse (roh)", "deckel": "Tiegeldeckel (roh)", "formhaelfte": "Formhälfte (roh)"}.get(product, "Tonkörper")
	mp.visual_version += 1
	ctx.publish({"type": "clay_formed", "actor": cr.id if cr != null else 0, "target": mp.id, "position": mp.position,
		"consequences": {"product": product, "technique": technique, "dry_kg": snappedf(dry, 0.001), "wall_mm": snappedf(wall * 1000.0, 0.1)}, "visibility_m": 6.0})
	return {"ok": true, "message": "%s geformt (%s, %.2f kg, Wand %.0f mm)" % [mp.label, technique, dry, wall * 1000.0]}


## Formzeit [s] für eine Technik.
static func form_s(ctx: LifeContext, mp: MaterialPiece, technique: String) -> float:
	var dry := float(mp.lithic.get("dry_kg", mp.mass_kg)) if mp != null else 1.0
	return float(ccfg(ctx).get("clay", {}).get("form_s_per_kg", {}).get(technique, 60.0)) * maxf(0.2, dry)


## Trocknen (je Minute vom Modul): Wasser verdunstet nach Sonne/Schatten/Regen und Feuernähe, Schwund, Riss bei zu schneller
## Trocknung dicker Wände. Rückgabe: Anzahl gerissener Stücke in diesem Schritt.
static func dry_step(ctx: LifeContext, dt: float) -> int:
	var dc: Dictionary = ccfg(ctx).get("drying", {})
	var hours := dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	var raining: bool = ctx.climate != null and ctx.climate.enabled and float(ctx.climate.weather.rain_mm_h) > 0.2
	var sunny: bool = ctx.day_night != null and ctx.day_night.light(ctx.now()) > 0.3
	var cracked := 0
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if not is_body(mp) or float(mp.lithic.get("fired", 0.0)) > 0.0:
			continue
		var w := float(mp.lithic["water"])
		if w <= float(dc.get("dry_w", 0.03)):
			continue
		var covered := not ctx.structures.is_empty() and BuildingSystem.covered(ctx, mp.position)
		var f := 0.0 if (raining and not covered) else (1.0 if sunny and not covered else float(dc.get("shade_factor", 0.4)))
		if ctx.fire != null and ctx.fire.active() and float(ctx.fire.power_near(mp.position, float(dc.get("fire_dry_radius_m", 1.0)))["power_w"]) > 200.0:
			f = float(dc.get("fire_factor", 6.0))
		if f <= 0.0:
			continue
		var wall := maxf(0.003, float(mp.lithic.get("wall_m", 0.0)) if float(mp.lithic.get("wall_m", 0.0)) > 0.0 else mp.size_m * 0.5)
		var rate := float(dc.get("rate_per_h", 0.012)) * f * clampf(0.01 / wall, 0.2, 3.0)
		var dw := minf(w - float(dc.get("dry_w", 0.03)), rate * hours)
		var dry := float(mp.lithic["dry_kg"])
		mp.lithic["water"] = w - dw
		set_mass(ctx, mp, dry * (1.0 + float(mp.lithic["water"])))
		_book(ctx, "evaporated_l", dw * dry)
		if float(mp.lithic["water"]) <= float(dc.get("dry_w", 0.03)) + 1e-9 and int(mp.lithic.get("by", 0)) != 0:
			ctx.publish({"type": "clay_dried", "actor": int(mp.lithic["by"]), "target": mp.id, "position": mp.position,
				"consequences": {"product": str(mp.lithic.get("product", "")), "cracked": bool(mp.lithic.get("cracked", false))}, "visibility_m": 4.0})
		var sh := float(dc.get("shrink_at_dry", 0.07)) * clampf(1.0 - float(mp.lithic["water"]) / maxf(0.01, float(ccfg(ctx).get("clay", {}).get("plastic_opt", 0.22))), 0.0, 1.0)
		mp.lithic["shrink"] = snappedf(sh, 1e-6)
		# Riss: Trocknungsrate je Stunde über crack_rate ÷ (Wand in cm), Unebenheit verschärft
		var limit := float(dc.get("crack_rate", 0.02)) / maxf(0.3, wall * 100.0) * (0.6 + 0.8 * float(mp.lithic.get("evenness", 0.7)))
		if rate > limit and not bool(mp.lithic.get("cracked", false)) and float(mp.lithic["water"]) < float(ccfg(ctx).get("clay", {}).get("plastic_min", 0.16)):
			mp.lithic["cracked"] = true
			mp.label = mp.label.replace("(roh)", "(gerissen)")
			cracked += 1
			ctx.publish({"type": "clay_cracked", "actor": 0, "target": mp.id, "position": mp.position,
				"consequences": {"rate_per_h": snappedf(rate, 0.0001), "limit": snappedf(limit, 0.0001), "wall_mm": snappedf(wall * 1000.0, 0.1)}, "visibility_m": 4.0})
	return cracked


## Brennen bei der Ofentemperatur t_k über dt Sekunden (vom KilnSystem): Entwässerung → Irdenware, Sintern, Blähen, Platzen.
static func fire_step(ctx: LifeContext, mp: MaterialPiece, t_k: float, dt: float) -> void:
	var fc: Dictionary = ccfg(ctx).get("firing", {})
	var hours := dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	if not is_body(mp):
		return
	var w := float(mp.lithic.get("water", 0.0))
	if t_k > float(fc.get("burst_k", 450.0)) and w > float(ccfg(ctx).get("drying", {}).get("dry_w", 0.03)) + 0.02 and not bool(mp.lithic.get("burst", false)):
		mp.lithic["burst"] = true
		mp.lithic["cracked"] = true
		mp.label = "geplatzter Ton"
		ctx.publish({"type": "clay_burst", "actor": 0, "target": mp.id, "position": mp.position, "consequences": {"water": snappedf(w, 0.001)}, "visibility_m": 6.0}, "warning")
	if t_k >= float(fc.get("dehyd_k", 823.0)) and float(mp.lithic.get("fired", 0.0)) < 1.0:
		var f0 := float(mp.lithic.get("fired", 0.0))
		var f1 := minf(1.0, f0 + float(fc.get("dehyd_per_h", 1.5)) * hours * (t_k - float(fc.get("dehyd_k", 823.0))) / 100.0)
		mp.lithic["fired"] = snappedf(f1, 1e-6)
		# Restwasser (Poren- und Kristallwasser) geht mit
		if w > 0.0:
			var dw := w * (f1 - f0) / maxf(1e-6, 1.0 - f0)
			var dry := float(mp.lithic["dry_kg"])
			mp.lithic["water"] = maxf(0.0, w - dw)
			set_mass(ctx, mp, dry * (1.0 + float(mp.lithic["water"])))
			_book(ctx, "evaporated_l", dw * dry)
		if f0 < 1.0 and f1 >= 1.0:
			_to_earthenware(ctx, mp)
	if float(mp.lithic.get("fired", 0.0)) >= 1.0 and t_k >= float(fc.get("sinter_k", 1023.0)):
		var s := float(mp.lithic.get("sinter", 0.0))
		var x := (t_k - float(fc.get("sinter_k", 1023.0))) / 100.0
		mp.lithic["sinter"] = snappedf(minf(1.0, s + float(fc.get("sinter_per_h", 0.6)) * hours * x * x), 1e-6)
	if t_k >= float(fc.get("bloat_k", 1470.0)) and not bool(mp.lithic.get("bloated", false)):
		var bl := float(mp.lithic.get("bloat", 0.0)) + float(fc.get("bloat_per_h", 0.2)) * hours * (t_k - float(fc.get("bloat_k", 1470.0))) / 10.0
		mp.lithic["bloat"] = snappedf(minf(1.0, bl), 1e-6)
		if bl >= 1.0:
			mp.lithic["bloated"] = true
			mp.label = "aufgeblähte Keramik"
	_props(ctx, mp)


static func _to_earthenware(ctx: LifeContext, mp: MaterialPiece) -> void:
	var m := ctx.sim.materials.get_material("earthenware")
	if m == null:
		return
	var w := float(mp.lithic.get("water", 0.0))
	if w > 0.0:
		_book(ctx, "evaporated_l", w * float(mp.lithic["dry_kg"]))
		mp.lithic["water"] = 0.0
		set_mass(ctx, mp, float(mp.lithic["dry_kg"]))
	var t := mp.temperature_k()
	var e_old := mp.thermal_energy_j
	mp.bind_material(m)
	mp.material_id = "earthenware"
	mp.thermal_energy_j = mp.mass_kg * m.enthalpy_from_temperature(minf(t, m.valid_max_k), 0.0)
	ctx.sim.thermal.environment_energy_j += e_old - mp.thermal_energy_j   # Umwandlungswärme (Näherung) mit der Umgebung verrechnet
	mp.label = mp.label.replace("(roh)", "(gebrannt)").replace("Lehmziegel", "Ziegel")
	var kind := ""
	if ctx.kilns != null and ctx.kilns.shield_last.has(mp.id):
		kind = str((ctx.kilns.kilns.get(int(ctx.kilns.shield_last[mp.id]), {}) as Dictionary).get("kind", ""))
	mp.lithic["fired_in"] = kind if kind != "" else "feuer"
	ctx.publish({"type": "clay_fired", "actor": int(mp.lithic.get("by", 0)), "target": mp.id, "position": mp.position,
		"consequences": {"product": str(mp.lithic.get("product", "")), "kiln": kind, "cracked": bool(mp.lithic.get("cracked", false))}, "visibility_m": 6.0})


## Festigkeit und Porosität aus dem Sintergrad.
static func _props(ctx: LifeContext, mp: MaterialPiece) -> void:
	var fc: Dictionary = ccfg(ctx).get("firing", {})
	var s := float(mp.lithic.get("sinter", 0.0))
	if float(mp.lithic.get("fired", 0.0)) >= 1.0:
		mp.lithic["strength_mpa"] = snappedf(float(fc.get("strength_base_mpa", 30.0)) * (0.3 + 0.7 * s) * (0.3 if bool(mp.lithic.get("cracked", false)) else 1.0) * (0.2 if bool(mp.lithic.get("bloated", false)) else 1.0), 0.01)
		mp.lithic["porosity"] = snappedf(float(fc.get("porosity_raw", 0.35)) * (1.0 - 0.7 * s), 0.0001)
		if float(mp.lithic.get("glazed", 0.0)) >= 1.0:
			mp.lithic["porosity"] = 0.0          # Alpha 1.13 (D19): glasiert – die Oberfläche ist dicht


## Hält das Gefäß Wasser? Gebrannt, nicht gerissen, nicht geplatzt; ungebrannter Ton weicht auf.
static func holds_water(mp: MaterialPiece) -> bool:
	return is_body(mp) and float(mp.lithic.get("fired", 0.0)) >= 1.0 and not bool(mp.lithic.get("cracked", false)) and not bool(mp.lithic.get("bloated", false)) and mp.cavity_m3 > 0.0


## Wasser hineingießen bzw. ins Wasser stellen: ungebrannt weicht der Körper auf (wird wieder Ton, Form verloren).
static func soak(ctx: LifeContext, mp: MaterialPiece) -> Dictionary:
	if not is_body(mp):
		return {"ok": false, "message": "kein Tonkörper"}
	if float(mp.lithic.get("fired", 0.0)) >= 1.0:
		return {"ok": true, "softened": false, "message": "gebrannt – hält im Wasser"}
	var c: Dictionary = ccfg(ctx).get("clay", {})
	var dry := float(mp.lithic["dry_kg"])
	var add := maxf(0.0, float(c.get("plastic_max", 0.30)) + 0.05 - float(mp.lithic["water"]))
	mp.lithic["water"] = float(mp.lithic["water"]) + add
	_book(ctx, "soak_l", add * dry)
	set_mass(ctx, mp, dry * (1.0 + float(mp.lithic["water"])))
	mp.lithic["product"] = "klumpen"
	mp.cavity_m3 = 0.0
	mp.shape = "lump"
	mp.label = "aufgeweichter Ton"
	return {"ok": true, "softened": true, "message": "ungebrannt – der Ton weicht auf und verliert die Form"}


static func _book(ctx: LifeContext, k: String, v: float) -> void:
	if ctx.kilns != null:
		ctx.kilns.book[k] = float(ctx.kilns.book.get(k, 0.0)) + v


## Wasserbilanz des Tons [kg]: Masse aller Tonkörper + verdunstet = eingebracht + zugegeben + aufgeweicht (Toleranz 1 g).
static func water_balance(ctx: LifeContext) -> Dictionary:
	var bodies := 0.0
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if is_body(mp):
			bodies += mp.mass_kg
	var b: Dictionary = ctx.kilns.book if ctx.kilns != null else {}
	var src := float(b.get("clay_in_kg", 0.0)) + float(b.get("water_added_l", 0.0)) + float(b.get("soak_l", 0.0)) + float(b.get("glaze_in_kg", 0.0))
	var out := bodies + float(b.get("evaporated_l", 0.0)) + float(b.get("removed_kg", 0.0)) + float(b.get("glaze_gas_kg", 0.0))   # 1.13 D19: Glasur
	return {"bodies_kg": bodies, "in_kg": src, "out_kg": out, "error_kg": out - src}


## Masse eines Tonkörpers ändern (Wasser kommt hinzu oder verdunstet) bei gleicher Temperatur: die mitgeführte Wärme wird mit
## der Umgebung verrechnet (ThermalSystem.environment_energy_j), damit die Wärmebilanz geschlossen bleibt.
static func set_mass(ctx: LifeContext, mp: MaterialPiece, new_mass: float) -> void:
	if mp.mass_kg <= 0.0 or new_mass <= 0.0:
		mp.mass_kg = new_mass
		return
	var e_new := mp.thermal_energy_j * new_mass / mp.mass_kg
	ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - e_new
	mp.thermal_energy_j = e_new
	mp.mass_kg = new_mass


# ── Tüllentiegel und Blasebalg ───────────────────

## Holzstiel in die Tülle eines gebrannten Tiegels stecken → Verbund „Tiegel mit Stiel“ (Verbindung „tuelle“). Der Stiel wird
## erst zum Heben eingesteckt (er stünde sonst im Ofen in Flammen); Wärmeleitung Tiegel↔Stiel wie bei der Testhalterung.
static func socket_handle(ctx: LifeContext, cr: Creature, crucible_id: int, rod_id: int) -> Dictionary:
	var cup: MaterialPiece = ctx.material_pieces.get(crucible_id, null)
	var rod: MaterialPiece = ctx.material_pieces.get(rod_id, null)
	if cup == null or not is_body(cup) or str(cup.lithic.get("product", "")) != "tiegel" or float(cup.lithic.get("fired", 0.0)) < 1.0:
		return {"ok": false, "code": "no_crucible", "message": "kein gebrannter Tiegel"}
	if bool(cup.lithic.get("cracked", false)) or bool(cup.lithic.get("bloated", false)):
		return {"ok": false, "code": "broken", "message": "der Tiegel ist gerissen"}
	if rod == null or rod.material_id != "wood" or rod.shape != "rod" or rod.dims_m.x < 0.4 or rod.dims_m.y > 0.04:
		return {"ok": false, "code": "no_rod", "message": "kein passender Holzstiel (mindestens 0,4 m lang, höchstens 4 cm dick)"}
	if cup.assembly_id != 0 or rod.assembly_id != 0:
		return {"ok": false, "message": "schon verbunden"}
	if ctx.fire != null and ctx.fire.is_burning(rod.id):
		return {"ok": false, "message": "der Stiel brennt"}
	var holder := cr.id if cr != null and cr.held_object_id == rod.id else 0
	if holder != 0:
		cr.held_object_id = 0
		rod.carrier_id = 0
	var a := Assembly.new()
	a.label = "Tiegel mit Stiel"
	a.origin = "gebaut:#%d" % (cr.id if cr != null else 0)
	a.created_by = cr.id if cr != null else 0
	a.created_t = ctx.now()
	a.position = cup.position   # Griffpunkt; die Teile liegen entlang +x (ConstructionSystem.sync_positions)
	a.position.x -= rod.dims_m.x + cup.dims_m.x * 0.5
	ctx.sim.add_entity(a, "assembly")
	ctx.assemblies[a.id] = a
	ConstructionSystem._attach(ctx, a, rod, "grip", rod.dims_m.x * 0.5)
	ConstructionSystem._attach(ctx, a, cup, "cup", rod.dims_m.x + cup.dims_m.x * 0.5)
	a.grip_part_id = rod.id
	var fc: Dictionary = ctx.tc("connection").get("test_fixture", {})
	a.connections.append({"id": 1, "a": rod.id, "b": cup.id, "method": "tuelle", "binding_id": 0, "capacity_j": 150.0, "quality": 1.0, "fit": 1.0,
		"skill": 1.0, "fatigue": 0.0005, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	ctx.sim.thermal.add_contact_g(rod, cup, float(fc.get("thermal_conductance_w_k", 0.002)), "Stiel↔Tiegel #%d" % a.id, true)
	if holder != 0:
		cr.held_object_id = a.id
		ConstructionSystem.set_carrier(ctx, a.id, holder)
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "id": a.id, "message": "Stiel in den Tiegel gesteckt (Verbund #%d)" % a.id}


## Blasebalg: Hautstück (≥ bellows_min_hide_m2) um eine gebrannte Tondüse gebunden (Schnur) → Verbund „blasebalg“.
static func make_bellows(ctx: LifeContext, cr: Creature, hide_id: int, duese_id: int, cord_id: int) -> Dictionary:
	var hide: MaterialPiece = ctx.material_pieces.get(hide_id, null)
	var du: MaterialPiece = ctx.material_pieces.get(duese_id, null)
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if hide == null or str(hide.lithic.get("part", "")) != "hide":
		return {"ok": false, "code": "no_hide", "message": "kein Hautstück"}
	var need := float(ccfg(ctx).get("kiln", {}).get("bellows_min_hide_m2", 0.25))
	if hide.dims_m.x * hide.dims_m.y < need:
		return {"ok": false, "code": "too_small", "message": "die Haut ist zu klein (%.2f m² < %.2f m²)" % [hide.dims_m.x * hide.dims_m.y, need]}
	if du == null or not is_body(du) or str(du.lithic.get("product", "")) != "duese" or float(du.lithic.get("fired", 0.0)) < 1.0:
		return {"ok": false, "code": "no_nozzle", "message": "keine gebrannte Tondüse"}
	if cord == null or not str(cord.lithic.get("kind", "")) in ["cord", "yarn"]:
		return {"ok": false, "code": "no_cord", "message": "keine Schnur"}
	for q in [hide, du, cord]:
		if (q as MaterialPiece).assembly_id != 0 or (q as MaterialPiece).structure_id != 0:
			return {"ok": false, "message": "ein Teil ist schon verbaut"}
	if cr != null and cr.held_object_id in [hide_id, duese_id, cord_id]:
		ConstructionSystem.set_carrier(ctx, cr.held_object_id, 0)
		cr.held_object_id = 0
	var a := Assembly.new()
	a.label = "Blasebalg"
	a.origin = "gebaut:#%d" % (cr.id if cr != null else 0)
	a.created_by = cr.id if cr != null else 0
	a.created_t = ctx.now()
	a.position = hide.position
	ctx.sim.add_entity(a, "assembly")
	ctx.assemblies[a.id] = a
	ConstructionSystem._attach(ctx, a, hide, "grip", 0.1)
	ConstructionSystem._attach(ctx, a, du, "head", 0.3)
	ConstructionSystem._attach(ctx, a, cord, "binding", 0.25)
	a.grip_part_id = hide.id
	a.connections.append({"id": 1, "a": hide.id, "b": du.id, "method": "blasebalg", "binding_id": cord.id, "capacity_j": 100.0, "quality": 1.0, "fit": 1.0,
		"skill": 1.0, "fatigue": 0.0005, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	if cr != null:
		cr.held_object_id = a.id
		ConstructionSystem.set_carrier(ctx, a.id, cr.id)
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "bellows_made", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position, "consequences": {"hide_m2": snappedf(hide.dims_m.x * hide.dims_m.y, 0.01)}, "visibility_m": 6.0})
	return {"ok": true, "id": a.id, "message": "Blasebalg gebaut (Verbund #%d)" % a.id}


## Platz in einer Brennstelle für das nächste Stück (Spirale um die Mitte, über dem Boden bzw. Rost).
static func kiln_slot(ctx: LifeContext, kid: int) -> Vector3:
	var c0: Vector3 = ctx.kilns.center(kid)
	var r: float = ctx.kilns.radius(kid)
	var n := 0
	for mid in ctx.kilns.shield_last:
		if int(ctx.kilns.shield_last[mid]) == kid:
			n += 1
	var a := float(n) * 2.4
	var rr := minf(r * 0.7, 0.08 + 0.05 * sqrt(float(n)))
	var y := c0.y + (0.15 if str(ctx.kilns.kilns[kid]["kind"]) == "ofen" else 0.02)
	return Vector3(c0.x + cos(a) * rr, y, c0.z + sin(a) * rr)
