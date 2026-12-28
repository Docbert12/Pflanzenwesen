class_name PaperSystem
extends RefCounted
## Alpha 1.16 (D19 „Papier“): Schreibblätter aus vorhandenen Stoffen. SPIELMODELL, Werte in writing.json → paper.
##   Papier    – Fasern (oder altes Tuch) in einem Gefäß mit Wasser einweichen (soak_h Spielstunden), mit Stein oder Holz
##               zerstampfen (Energie je kg), mit einem Netz oder einer Matte als Sieb schöpfen, unter Last pressen, trocknen.
##               Flächengewicht = Fasermasse ÷ Siebfläche; Festigkeit aus Mahlung, Pressung und Flächengewicht.
##   Papyrus   – frische Schilffasern in zwei Lagen kreuzweise legen und klopfen; der eigene Saft klebt sie.
##   Pergament – geschabte, UNGEGERBTE Haut im Rahmen gespannt trocknen.
## Feuchte steht am Stück: lithic.wet = kg Wasser je kg Trockenmasse; die Stückmasse enthält das Wasser. Nasse Blätter halten
## fast nichts; bleiben sie zu nass, zerfallen sie wieder zu Faserbrei. Wasser kommt aus Gefäßen oder Regen und verdunstet (gebucht).

var ctx: LifeContext
var wet_ids: Dictionary = {}         # Blätter, die noch trocknen oder nass wurden (abgeleitet: alle mit lithic.wet > dry_w)
var book := {"water_in_kg": 0.0, "water_out_kg": 0.0, "sheets": 0, "papyrus": 0, "parchment": 0, "fell_apart": 0}
var _acc: float = 0.0


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func pc() -> Dictionary:
	return ctx.writing.cfg.get("paper", {}) if ctx.writing != null else {}


func active() -> bool:
	return float(book["water_in_kg"]) > 0.0 or int(book["parchment"]) > 0 or not wet_ids.is_empty()


static func is_sheet(mp: MaterialPiece) -> bool:
	return mp != null and (mp.material_id == "paper" or str(mp.lithic.get("kind", "")) == "papyrus")


## Feuchte eines Blatts (kg Wasser je kg Trockenmasse).
static func wetness(_ctx: LifeContext, mp: MaterialPiece) -> float:
	return float(mp.lithic.get("wet", 0.0)) if mp != null else 0.0


static func dry_kg(mp: MaterialPiece) -> float:
	return mp.mass_kg / (1.0 + float(mp.lithic.get("wet", 0.0)))


## Reißkraft je Meter Breite [N/m]: trocken aus Güte und Flächengewicht, nass fast nichts.
func strength_n_m(mp: MaterialPiece) -> float:
	var c := pc()
	var q := float(mp.lithic.get("quality", 0.5))
	var g := float(mp.lithic.get("gsm", 100.0)) / 100.0
	var w := wetness(ctx, mp)
	var f := lerpf(1.0, float(c.get("wet_strength_frac", 0.05)), clampf(w / 0.6, 0.0, 1.0))
	return float(c.get("strength_n_m", 1500.0)) * q * g * f


## Gefäß mit mindestens l Litern Wasser in Reichweite (0 = keins).
func _vessel(cr: Creature, l: float) -> int:
	if ctx.farm == null:
		return 0
	for v in SaveManager.sorted_keys(ctx.farm.water_in):
		if float(ctx.farm.water_in[v]) >= l and ctx.writing.in_reach(cr, int(v), 1.3):
			return int(v)
	return 0


func _set_wet(mp: MaterialPiece, w: float) -> void:
	var dry := dry_kg(mp)
	var dm := dry * (1.0 + w) - mp.mass_kg
	var cp := 4186.0
	var t_k := mp.temperature_k()
	mp.mass_kg += dm
	mp.thermal_energy_j = maxf(0.0, mp.thermal_energy_j + dm * cp * t_k * 0.25)      # Wasser bringt Wärme mit bzw. nimmt sie mit (vereinfacht)
	mp.lithic["wet"] = snappedf(w, 1e-9)
	if dm > 0.0:
		book["water_in_kg"] = float(book["water_in_kg"]) + dm
	else:
		book["water_out_kg"] = float(book["water_out_kg"]) - dm
	if w > float(pc().get("dry_w", 0.08)):
		wet_ids[mp.id] = true
	else:
		wet_ids.erase(mp.id)


## 1. Einweichen: Faserbündel oder altes Textil ins Gefäß tauchen. Es nimmt das Doppelte seiner Masse an Wasser auf.
func soak(cr: Creature, piece_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or mp.assembly_id != 0 or not str(mp.lithic.get("kind", "")) in ["fiber", "yarn", "textile"] or mp.material_id != "plant_fiber":
		return {"ok": false, "message": "keine Pflanzenfasern oder altes Tuch"}
	if mp.lithic.has("soak_t"):
		return {"ok": false, "message": "weicht schon ein"}
	var need := mp.mass_kg * 2.0
	var v := _vessel(cr, need)
	if v == 0:
		return {"ok": false, "message": "kein Gefäß mit genug Wasser (%.2f l)" % need}
	ctx.farm.water_in[v] = float(ctx.farm.water_in[v]) - need
	_set_wet(mp, 2.0)
	mp.lithic["soak_t"] = ctx.now()
	mp.label = "eingeweichte Fasern"
	return {"ok": true, "message": "%.0f g Fasern eingeweicht" % (dry_kg(mp) * 1000.0)}


func soaked(mp: MaterialPiece) -> bool:
	if not mp.lithic.has("soak_t"):
		return false
	var hour_s := float(ctx.c("day_night").get("day_length_s", 600.0)) / 24.0
	return ctx.now() - float(mp.lithic["soak_t"]) >= float(pc().get("soak_h", 6.0)) * hour_s and wetness(ctx, mp) > 0.5


## 2. Zerstampfen: dt Sekunden mit dem gehaltenen Stein oder Holz. Mahlgrad pulp 0..1 aus der Energie je kg Fasern.
func beat(cr: Creature, piece_id: int, dt: float) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or not soaked(mp) and float(mp.lithic.get("pulp", 0.0)) <= 0.0:
		return {"ok": false, "message": "die Fasern sind nicht eingeweicht"}
	var held: MaterialPiece = ConstructionSystem.grip_piece(ctx, cr.held_object_id) if ctx.assemblies.has(cr.held_object_id) else ctx.material_pieces.get(cr.held_object_id, null)
	if held == null or held.mass_kg < 0.15 or AbrasionSystem.hardness(held) < 1.0:
		return {"ok": false, "message": "nichts Schweres zum Stampfen in der Hand (Stein, Holz)"}
	var e := float(pc().get("beat_w", 60.0)) * dt * clampf(held.mass_kg / 0.6, 0.4, 1.5)
	var p := float(mp.lithic.get("pulp", 0.0)) + e / maxf(1.0, dry_kg(mp) * float(pc().get("beat_j_per_kg", 40000.0)))
	mp.lithic["pulp"] = minf(1.0, p)
	mp.lithic["kind"] = "pulp"
	mp.label = "Faserbrei"
	return {"ok": true, "done": p >= 1.0, "pulp": minf(1.0, p), "message": "zerstampft %.0f %%" % (minf(1.0, p) * 100.0)}


## 3. Schöpfen: Faserbrei in einem Gefäß mit Wasser aufrühren und mit einem Sieb (Netz oder Matte) ein Blatt heben.
func form_sheet(cr: Creature, pulp_id: int, mould_id: int, gsm: float) -> Dictionary:
	var c := pc()
	var mp: MaterialPiece = ctx.material_pieces.get(pulp_id, null)
	if mp == null or str(mp.lithic.get("kind", "")) != "pulp" or float(mp.lithic.get("pulp", 0.0)) < 0.5:
		return {"ok": false, "message": "kein fein genug zerstampfter Faserbrei"}
	var sieve: MaterialPiece = ctx.material_pieces.get(mould_id, null)
	if sieve == null or not sieve.shape in ["net", "mat"] or not str(sieve.lithic.get("kind", "")) in ["net", "mat", "textile", "geflecht", "weave"] and sieve.shape != "net":
		return {"ok": false, "message": "kein Sieb (Netz oder Matte)"}
	gsm = clampf(gsm, float(c.get("gsm_min", 60.0)), float(c.get("gsm_max", 250.0)))
	var a := minf(0.30, sieve.dims_m.x)
	var b := minf(0.22, sieve.dims_m.y)
	var need := a * b * gsm / 1000.0
	var have := dry_kg(mp)
	if have < need * 0.6:
		return {"ok": false, "message": "zu wenig Faserbrei (%.1f von %.1f g)" % [have * 1000.0, need * 1000.0]}
	var kg := minf(need, have)
	var w1 := float(c.get("wet_after_mold", 4.0))
	var v := _vessel(cr, maxf(0.5, kg * w1))
	if v == 0:
		return {"ok": false, "message": "kein Gefäß mit Wasser in Reichweite"}
	var t_mm := gsm / 1000.0 / 600.0
	var r := ConstructionSystem.new_piece(ctx, "paper", "mat", Vector3(a, b, maxf(5e-5, t_mm)), mp.temperature_k(), cr.position, "geschöpft:#%d" % cr.id, "Papierblatt")
	if not r.get("ok", false):
		return r
	var sh: MaterialPiece = r["piece"]
	var wp := wetness(ctx, mp)
	sh.mass_kg = kg * (1.0 + wp)
	sh.thermal_energy_j = mp.thermal_energy_j * sh.mass_kg / mp.mass_kg
	mp.thermal_energy_j -= sh.thermal_energy_j
	mp.mass_kg -= sh.mass_kg
	sh.lithic = {"kind": "paper", "wet": wp, "gsm": snappedf(kg / (a * b) * 1000.0, 0.01), "quality": snappedf(0.35 + 0.45 * float(mp.lithic.get("pulp", 0.5)), 0.001), "press": 0.0}
	var before := sh.mass_kg
	_set_wet(sh, w1)
	ctx.farm.water_in[v] = float(ctx.farm.water_in[v]) - maxf(0.0, sh.mass_kg - before)
	if dry_kg(mp) < 0.0005:
		wet_ids.erase(mp.id)
		book["water_out_kg"] = float(book["water_out_kg"]) + mp.mass_kg - dry_kg(mp)
		ConstructionSystem.remove_piece(ctx, mp.id)
	else:
		mp.rescale_to_mass()
	book["sheets"] = int(book["sheets"]) + 1
	cr.tech["practice"] = HeavyWork._inc(cr.tech.get("practice", {}), "papier")
	ctx.publish({"type": "paper_made", "actor": cr.id, "target": sh.id, "position": sh.position, "consequences": {"gsm": sh.lithic["gsm"], "area_m2": snappedf(a * b, 0.0001)}, "visibility_m": 5.0})
	return {"ok": true, "id": sh.id, "message": "Blatt %.0f × %.0f cm, %.0f g/m², noch nass" % [a * 100.0, b * 100.0, float(sh.lithic["gsm"])]}


## 4. Pressen: ein schwerer Stein (gehalten oder in Reichweite) drückt Wasser heraus und macht das Blatt dichter.
func press(cr: Creature, sheet_id: int, stone_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(sheet_id, null)
	var st: MaterialPiece = ctx.material_pieces.get(stone_id, null)
	if not is_sheet(mp) or wetness(ctx, mp) <= float(pc().get("wet_after_press", 1.2)):
		return {"ok": false, "message": "kein nasses Blatt"}
	if st == null or st.mass_kg < float(pc().get("press_min_kg", 3.0)) or not ctx.writing.in_reach(cr, stone_id, 1.5):
		return {"ok": false, "message": "kein schwerer Stein in Reichweite (mindestens %.0f kg)" % float(pc().get("press_min_kg", 3.0))}
	_set_wet(mp, float(pc().get("wet_after_press", 1.2)))
	mp.lithic["press"] = 1.0
	mp.lithic["quality"] = snappedf(minf(1.0, float(mp.lithic.get("quality", 0.5)) + 0.2), 0.001)
	return {"ok": true, "message": "Blatt gepresst"}


## Papyrus: Schilffasern (from schilf) in zwei Lagen kreuzweise legen und klopfen.
func make_papyrus(cr: Creature, bundle_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(bundle_id, null)
	if mp == null or str(mp.lithic.get("kind", "")) != "fiber" or not str(mp.lithic.get("from", "")).contains("schilf"):
		return {"ok": false, "message": "kein Schilf"}
	var area := mp.mass_kg / float(pc().get("papyrus_kg_m2", 0.25))
	if area < 0.01:
		return {"ok": false, "message": "zu wenig Schilf für ein Blatt"}
	var a := sqrt(minf(area, 0.09) * 1.3)
	var b := minf(area, 0.09) / a
	var kg := a * b * float(pc().get("papyrus_kg_m2", 0.25))
	var r := ConstructionSystem.new_piece(ctx, "plant_fiber", "mat", Vector3(a, b, 0.0005), mp.temperature_k(), cr.position, "gelegt:#%d" % cr.id, "Papyrusblatt")
	if not r.get("ok", false):
		return r
	var sh: MaterialPiece = r["piece"]
	sh.mass_kg = minf(kg, mp.mass_kg)
	sh.thermal_energy_j = mp.thermal_energy_j * sh.mass_kg / mp.mass_kg
	mp.thermal_energy_j -= sh.thermal_energy_j
	mp.mass_kg -= sh.mass_kg
	sh.lithic = {"kind": "papyrus", "wet": 0.0, "gsm": float(pc().get("papyrus_kg_m2", 0.25)) * 1000.0, "quality": 0.5, "press": 0.0}
	if mp.mass_kg < 0.002:
		sh.mass_kg += mp.mass_kg
		sh.thermal_energy_j += mp.thermal_energy_j
		ConstructionSystem.remove_piece(ctx, mp.id)
	else:
		mp.rescale_to_mass()
	book["papyrus"] = int(book["papyrus"]) + 1
	ctx.publish({"type": "papyrus_made", "actor": cr.id, "target": sh.id, "position": sh.position, "consequences": {"area_m2": snappedf(a * b, 0.0001)}, "visibility_m": 5.0})
	return {"ok": true, "id": sh.id, "message": "Papyrusblatt %.0f × %.0f cm" % [a * 100.0, b * 100.0]}


## Pergament: geschabte, ungegerbte Haut an einem Rahmen (Webrahmen 1.12) spannen; sie trocknet parchment_dry_h Spielstunden.
func stretch_parchment(cr: Creature, hide_id: int, frame_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(hide_id, null)
	if mp == null or str(mp.lithic.get("part", "")) != "hide" or mp.assembly_id != 0:
		return {"ok": false, "message": "keine Haut"}
	if bool(mp.lithic.get("tanned", false)):
		return {"ok": false, "message": "gegerbtes Leder wird kein Pergament"}
	if not bool(mp.lithic.get("clean", false)):
		return {"ok": false, "message": "Haut ist roh – erst schaben"}
	if str(mp.lithic.get("prepared", "")) != "":
		return {"ok": false, "message": "die Haut ist schon gespannt"}
	if not TextileSystem.is_frame(ctx, frame_id) or not ctx.writing.in_reach(cr, frame_id, 1.5):
		return {"ok": false, "message": "kein Rahmen zum Spannen in Reichweite"}
	mp.lithic["prepared"] = "gespannt"
	mp.lithic["stretch_t"] = ctx.now()
	mp.lithic["stretch_by"] = cr.id
	mp.label = "gespannte Haut"
	wet_ids[mp.id] = true
	return {"ok": true, "message": "Haut gespannt"}


## Trocknen (alle 5 s): Verdunstung über beide Seiten, wärmer und windiger schneller, bei Regen im Freien werden Blätter wieder nass.
func tick(dt: float) -> void:
	_acc += dt
	if _acc < 5.0:
		return
	var step := _acc
	_acc = 0.0
	var c := pc()
	var hour_s := float(ctx.c("day_night").get("day_length_s", 600.0)) / 24.0
	var h := step / hour_s
	var rain := 0.0
	var air := 20.0
	var wind := 1.0
	if ctx.climate != null and ctx.climate.enabled:
		rain = float(ctx.climate.weather.rain_mm_h)
		air = float(ctx.climate.base_air_c())
		wind = float(ctx.climate.weather.wind_m_s)
	if rain > 0.1 and ctx.writing != null:
		for d in ctx.writing.docs.open_docs():        # trockene beschriebene Blätter im Freien
			for ca in d["carriers"]:
				if str(ca["method"]) == "tinte" and is_sheet(ctx.material_pieces.get(int(ca["piece"]), null)):
					wet_ids[int(ca["piece"])] = true
	for id in SaveManager.sorted_keys(wet_ids):
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null:
			wet_ids.erase(id)
			continue
		if str(mp.lithic.get("prepared", "")) == "gespannt":
			if rain <= 0.1 and ctx.now() - float(mp.lithic["stretch_t"]) >= float(c.get("parchment_dry_h", 10.0)) * hour_s:
				mp.lithic["prepared"] = "pergament"
				mp.label = "Pergament"
				book["parchment"] = int(book["parchment"]) + 1
				wet_ids.erase(id)
				ctx.publish({"type": "parchment_made", "actor": int(mp.lithic.get("stretch_by", 0)), "target": mp.id, "position": mp.position, "consequences": {}, "visibility_m": 4.0})
			continue
		if not mp.lithic.has("wet"):
			wet_ids.erase(id)
			continue
		var w := wetness(ctx, mp)
		var area := mp.dims_m.x * mp.dims_m.y * 2.0
		if rain > 0.1 and mp.carrier_id == 0 and mp.storage_id == 0 and mp.assembly_id == 0 and not _covered(mp):
			w = minf(4.0, w + rain * 0.001 * 1000.0 * area * 0.5 * h / maxf(1e-6, dry_kg(mp)))
		else:
			w = maxf(0.0, w - float(c.get("dry_kg_m2_h", 0.12)) * area * h * clampf(0.3 + air / 20.0, 0.1, 2.5) * (1.0 + 0.1 * wind) / maxf(1e-6, dry_kg(mp)))
		if is_sheet(mp) and w > float(c.get("fall_apart_w", 1.5)) and float(mp.lithic.get("press", 0.0)) > 0.0:
			mp.lithic["wet_h"] = float(mp.lithic.get("wet_h", 0.0)) + h
			if float(mp.lithic["wet_h"]) >= float(c.get("fall_apart_h", 4.0)):
				_fall_apart(mp, w)
				continue
		elif mp.lithic.has("wet_h") and w < 0.3:
			mp.lithic.erase("wet_h")
		_set_wet(mp, 0.0 if w < 0.02 else w)


func _covered(mp: MaterialPiece) -> bool:
	return not ctx.structures.is_empty() and BuildingSystem.covered(ctx, mp.position)


## Ein durchweichtes Blatt zerfällt zu Faserbrei: dieselbe Masse, keine Schrift mehr.
func _fall_apart(mp: MaterialPiece, w: float) -> void:
	_set_wet(mp, w)
	mp.lithic = {"kind": "pulp", "pulp": 0.8, "wet": float(mp.lithic["wet"]), "soak_t": ctx.now()}
	mp.shape = "lump"
	mp.label = "Faserbrei"
	mp.rescale_to_mass()
	mp.visual_version += 1
	book["fell_apart"] = int(book["fell_apart"]) + 1
	var d: Dictionary = ctx.writing.docs.doc_on(mp.id)
	if not d.is_empty():
		for k in (d["carriers"] as Array).size():
			if int(d["carriers"][k]["piece"]) == mp.id:
				ctx.writing.docs._carrier_gone(d, k, "Blatt #%d in der Nässe zerfallen" % mp.id)
	ctx.log_event("paper_fell_apart", [], {"piece": mp.id})


## Wasserbilanz: aufgenommen − verdunstet = jetzt in Blättern und Fasern.
func balance_error_kg() -> float:
	var now_kg := 0.0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.lithic.has("wet"):
			now_kg += mp.mass_kg - dry_kg(mp)
	return float(book["water_in_kg"]) - float(book["water_out_kg"]) - now_kg


func audit() -> Array:
	var e := balance_error_kg()
	return ["Papier: Wasserbilanz weicht um %.6f kg ab" % e] if absf(e) > 1e-6 else []


func to_dict() -> Dictionary:
	return {"book": book.duplicate(), "acc": _acc}


func from_dict(d: Dictionary) -> void:
	for k in d.get("book", {}):
		book[k] = int(d["book"][k]) if k in ["sheets", "papyrus", "parchment", "fell_apart"] else float(d["book"][k])
	_acc = float(d.get("acc", 0.0))
	wet_ids.clear()
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if float(mp.lithic.get("wet", 0.0)) > float(pc().get("dry_w", 0.08)) or str(mp.lithic.get("prepared", "")) == "gespannt":
			wet_ids[mp.id] = true
