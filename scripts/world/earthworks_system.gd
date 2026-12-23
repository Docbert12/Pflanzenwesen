class_name EarthworksSystem
extends RefCounted
## Erdarbeiten (Alpha 1.4, docs/terrain.md Abschnitt 3): Abbau von Boden und Gestein mit echter Mengenbilanz.
##
## REGELN
##   - Arbeit je Zelle: required_j(Blocktyp) = Spielwert × Bearbeitungshärte. Der Fortschritt steht je Zelle in
##     einer dünn besetzten Liste (`work`). Mehrere Wesen arbeiten am selben Eintrag; ist die Arbeit voll, wird
##     die Zelle EINMAL entfernt und ihr Material EINMAL als Schüttgut erzeugt (apply_work → excavate, ein Aufruf,
##     ein Thread). Wer danach noch zuschlägt, findet die Zelle nicht mehr vor.
##   - Masse: die Zelle wiegt Zellvolumen × Dichte ihres Materials (TerrainMaterials). Genau diese Masse liegt
##     danach als Haufen (MaterialPiece, Form „heap“) am Boden – abzüglich eines Fundes, der als eigenes Stück
##     daneben liegt. Der Haufen hat das größere Schüttvolumen (Auflockerung).
##   - Funde: nur gewachsenes Material (Zelle wie erzeugt) trägt Funde, jede Zelle höchstens einmal
##     (`finds_taken`). Welche Zelle was trägt, bestimmt GeologyModel.find_at.
##   - Abgebrochene Arbeit bleibt eine Weile erhalten und verfällt dann langsam (tick).
## Dieses System ändert das Gelände nur über WorldAccess.set_material.

const TICK_S := 5.0

var ctx: LifeContext
var life                                  # LifeSimulation (untypisiert: keine zyklische Typabhängigkeit)
var cfg: Dictionary = {}
var mats := TerrainMaterials.new()
var work: Dictionary = {}                 # Vector3i → {"j": Arbeit, "t": letzte Arbeit, "type": Blocktyp, "by": {Wesen: Arbeit}}
var finds_taken: Dictionary = {}          # Vector3i → true
var build: Dictionary = {}                # Vector3i → {"j", "t", "type", "by"}: Arbeitsfortschritt beim Verbauen (AP4)
var totals := {"cells_dug": 0, "kg_dug": 0.0, "work_j": 0.0, "finds": 0, "kg_finds": 0.0, "work_lost_j": 0.0, "cells_placed": 0, "kg_placed": 0.0, "build_j": 0.0}
var stability := StabilitySystem.new()   # AP5: Rutschen, Decken, Holzstützen
var dry_voids_noted: int = 0             # AP6: Hinweise „Hohlraum unter Wasser bleibt trocken“ (nicht im Spielstand)
var errors: Array = []
var _protected: Dictionary = {}
var _acc: float = 0.0


func setup(p_life, p_ctx: LifeContext) -> void:
	life = p_life
	ctx = p_ctx
	cfg = ctx.db.config("terrain")
	stability.setup(self, p_ctx)


## Nach dem Bau einer Welt: Kennwerte der Blocktypen lesen, Zustand leeren.
func on_world_built() -> bool:
	work.clear()
	finds_taken.clear()
	build.clear()
	totals = {"cells_dug": 0, "kg_dug": 0.0, "work_j": 0.0, "finds": 0, "kg_finds": 0.0, "work_lost_j": 0.0, "cells_placed": 0, "kg_placed": 0.0, "build_j": 0.0}
	errors.clear()
	_acc = 0.0
	_protected.clear()
	if not mats.setup(ctx.world.palette, ctx.sim.materials):
		errors.append_array(mats.errors)
	for k in c("dig").get("protected_types", []):
		var t := ctx.world.palette.id_of(str(k))
		if t > 0:
			_protected[t] = true
	stability.on_world_built()
	return errors.is_empty()


func c(section: String) -> Dictionary:
	var d = cfg.get(section, {})
	return d if typeof(d) == TYPE_DICTIONARY else {}


func cell_m() -> float:
	return ctx.terrain.cell_size()


# ── Abbau ────────────────────────────────────────

## Arbeit [J], um eine Zelle dieses Blocktyps zu lösen.
func required_j(t: int) -> float:
	if not mats.has(t):
		return 0.0
	var mat := ctx.sim.materials.get_material(mats.material_id(t))
	var cm := cell_m()
	return float(c("dig").get("work_j_per_hardness", 600.0)) * mat.w("hardness", 1.0) * (cm * cm * cm / 0.125)


## Anteil der schon geleisteten Arbeit an einer Zelle (0 … 1).
func progress(cell: Vector3i) -> float:
	if not work.has(cell):
		return 0.0
	var need := required_j(int(work[cell]["type"]))
	return clampf(float(work[cell]["j"]) / need, 0.0, 1.0) if need > 0.0 else 0.0


## Darf diese Zelle abgebaut werden? {"ok", "code", "message", "type"}
func check_cell(cell: Vector3i) -> Dictionary:
	var ta := ctx.terrain
	if not ta.in_bounds(cell):
		return {"ok": false, "code": "out_of_world", "message": "Außerhalb der Welt.", "type": 0}
	if not ta.is_loaded(cell):
		return {"ok": false, "code": "not_loaded", "message": "Dieser Teil der Welt ist gerade nicht geladen.", "type": 0}
	var t := ta.type_at(cell)
	if t == 0:
		return {"ok": false, "code": "empty", "message": "Hier ist nichts abzubauen.", "type": 0}
	var name := ta.type_name(t)
	if not ctx.world.palette.is_editable(t):
		return {"ok": false, "code": "anchored", "message": "%s lässt sich nicht aufbrechen." % name, "type": t}
	if not mats.has(t):
		return {"ok": false, "code": "not_ground", "message": "%s ist weder Boden noch Gestein." % name, "type": t}
	if _protected.has(t):
		return {"ok": false, "code": "protected", "message": "%s ist geschützt." % name, "type": t}
	var open := false
	for d in [Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, -1, 0)]:
		var n: Vector3i = cell + d
		if ta.in_bounds(n) and not ta.is_solid(n):
			open = true
			break
	if not open:
		return {"ok": false, "code": "not_exposed", "message": "Die Zelle liegt nicht frei.", "type": t}
	var on_top := _thing_on_top(cell)
	if on_top != "":
		return {"ok": false, "code": "occupied", "message": on_top, "type": t}
	return {"ok": true, "code": "ok", "message": "", "type": t}


## Steht etwas auf der Zelle, das beim Abbau den Halt verlöre? "" = nein.
func _thing_on_top(cell: Vector3i) -> String:
	var ta := ctx.terrain
	var cs := cell_m()
	var top_y := float(cell.y + 1) * cs
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		var cc := ta.world_to_cell(cr.position)
		if cc.x == cell.x and cc.z == cell.z and absf(cr.position.y - top_y) < cs * 0.6:
			return "%s steht darauf." % cr.display_name
	for id in ctx.foods:
		var f: FoodSource = ctx.foods[id]
		var fc := ta.world_to_cell(f.position)
		if fc.x == cell.x and fc.z == cell.z and absf(f.position.y - top_y) < cs * 0.6:
			return "Eine Pflanze steht darauf."
	for coll in [ctx.storages, ctx.structures, ctx.heaters]:
		for id in coll:
			var p: Vector3 = coll[id].position
			var pc := ta.world_to_cell(p)
			if pc.x == cell.x and pc.z == cell.z and absf(p.y - top_y) < cs * 0.6:
				return "Ein Lager, Bauwerk oder Ofen steht darauf."
	return ""


## Erreicht das Wesen die Zelle von seinem Standort? {"ok", "code", "message"}
func check_reach(cr: Creature, cell: Vector3i) -> Dictionary:
	var dc: Dictionary = c("dig")
	var cs := cell_m()
	var center := ctx.terrain.cell_center(cell)
	var d := ctx.distance_xz(cr.position, center)
	if d > float(dc.get("reach_m", 1.2)) + cs * 0.5:
		return {"ok": false, "code": "out_of_reach", "message": "Zu weit weg (%.1f m)." % d}
	var feet := cr.position.y
	# D16: höchstens reach_below_cells Blöcke unter dem Standplatz. Der erste Block ist der, dessen Oberkante auf
	# Standhöhe liegt; der n-te hat seine Oberkante (n − 1) Zellen tiefer.
	var below := int(dc.get("reach_below_cells", 3))
	if float(cell.y + 1) * cs < feet - float(below - 1) * cs - 1e-6:
		return {"ok": false, "code": "out_of_reach", "message": "Zu tief unter dem Standort (mehr als %d Blöcke) – dafür braucht es Stufen oder eine Leiter." % below}
	if float(cell.y) * cs > feet + float(dc.get("reach_above_m", 1.25)) + 1e-6:
		return {"ok": false, "code": "out_of_reach", "message": "Zu hoch über dem Standort."}
	return {"ok": true, "code": "ok", "message": ""}


## Wirkungsgrad eines Schlags beim Abbau. sw: Rückgabe von ToolUseSystem.swing. {"eff", "code", "message"}
func tool_efficiency(sw: Dictionary, t: int) -> Dictionary:
	var dc: Dictionary = c("dig")
	var mat := ctx.sim.materials.get_material(mats.material_id(t))
	if mat == null:
		return {"eff": 0.0, "code": "not_ground", "message": "Kein Boden oder Gestein."}
	var mat_h := maxf(mat.w("hardness", 1.0), 1e-6)
	var ratio := float(sw.get("contact_hardness", 0.0)) / mat_h
	var rock := is_nan(mats.repose_deg(t))   # festes Gestein hat keinen Böschungswinkel; Boden (auch bindiger) schon
	var eff := minf(1.0, ratio * ratio if rock else ratio)
	if not rock and str(sw.get("contact_shape", "")) == "schmales Stabende":
		eff *= float(dc.get("stick_bonus", 1.5))
	# abgenutzter Arbeitskopf: derselbe Verlust wie beim Schlagen (technology.json → strike.wear_efficiency_loss)
	var hid := int(sw.get("head_piece", 0))
	if hid != 0 and ctx.material_pieces.has(hid):
		eff *= 1.0 - clampf((ctx.material_pieces[hid] as MaterialPiece).wear, 0.0, 1.0) * float(ctx.tc("strike").get("wear_efficiency_loss", 0.5))
		# Alpha 1.15 (Plan V17): eine Spitze (Funktion picken: Geweih, Knochen, Metall) bündelt den Schlag im Gestein
		if rock and LithicForm.can(ctx.material_pieces[hid], "picken", ctx):
			eff = minf(1.0, eff * float(AlloySystem.section("pick").get("rock_bonus", 1.4)))
	if eff < float(dc.get("min_efficiency", 0.2)):
		return {"eff": 0.0, "code": "too_hard", "message": "%s ist dafür zu hart (%s, Härte %.1f gegen %.1f)." % [mat.display_name, str(sw.get("contact_material", "Hand")), float(sw.get("contact_hardness", 0.0)), mat_h]}
	return {"eff": eff, "code": "ok", "message": ""}


## Bucht Arbeit auf eine Zelle. Ist die Arbeit voll, wird die Zelle abgebaut (einmal).
## Rückgabe: {"ok", "code", "message", "done", "gone", "progress", …Ergebnis von excavate}
func apply_work(cell: Vector3i, joule: float, actor_id: int, drop_pos: Vector3) -> Dictionary:
	var chk := check_cell(cell)
	if not chk["ok"]:
		work.erase(cell)
		if chk["code"] == "empty":
			return {"ok": true, "code": "gone", "message": "Die Zelle ist schon abgebaut.", "done": false, "gone": true, "progress": 0.0}
		return {"ok": false, "code": chk["code"], "message": chk["message"], "done": false, "gone": false, "progress": 0.0}
	var t: int = chk["type"]
	var e: Dictionary = work.get(cell, {})
	if e.is_empty() or int(e["type"]) != t:
		e = {"j": 0.0, "t": ctx.now(), "type": t, "by": {}}
	e["j"] = float(e["j"]) + maxf(joule, 0.0)
	e["t"] = ctx.now()
	e["by"][actor_id] = float(e["by"].get(actor_id, 0.0)) + maxf(joule, 0.0)
	totals["work_j"] += maxf(joule, 0.0)
	var need := required_j(t)
	if float(e["j"]) + 1e-9 < need:
		work[cell] = e
		return {"ok": true, "code": "ok", "message": "", "done": false, "gone": false, "progress": float(e["j"]) / need}
	work.erase(cell)
	var ex := excavate(cell, drop_pos, actor_id, "dig")
	ex["done"] = bool(ex["ok"])
	ex["gone"] = false
	ex["progress"] = 1.0
	ex["workers"] = (e["by"] as Dictionary).keys()
	return ex


## Baut eine Zelle ab: Gelände ändern, Masse als Schüttgut ablegen, Fund erzeugen. Keine Arbeitsprüfung –
## apply_work ruft dies, wenn die Arbeit geleistet ist. {"ok", "code", "message", "type", "material_id", "kg",
## "heap_id", "heap_kg", "find", "find_id", "find_kg", "detached"}
func excavate(cell: Vector3i, drop_pos: Vector3, actor_id: int, cause: String) -> Dictionary:
	var chk := check_cell(cell)
	if not chk["ok"]:
		return {"ok": false, "code": chk["code"], "message": chk["message"]}
	var t: int = chk["type"]
	var mid := mats.material_id(t)
	var kg := mats.cell_mass_kg(t, cell_m())
	var find := find_for(cell, t)
	var r := ctx.terrain.set_material(cell, 0, cause)
	if not r.get("ok", false):
		return {"ok": false, "code": "world", "message": str(r.get("message", "Gelände ließ sich nicht ändern."))}
	work.erase(cell)
	var temp_k := ctx.sim.thermal.ambient_temperature_k
	var find_id := 0
	var find_kg := 0.0
	if find != "":
		var fp := _make_find(find, cell, drop_pos, kg, temp_k)
		if fp != null:
			find_id = fp.id
			find_kg = fp.mass_kg
			finds_taken[cell] = true
			totals["finds"] += 1
			totals["kg_finds"] += find_kg
	# Abraum einer Grabstelle sammelt sich je Material auf einem Haufen (weiterer Umkreis als beim Abladen)
	var heap := add_bulk(drop_pos, mid, kg - find_kg, temp_k, float(c("heap").get("site_radius_m", 3.0)))
	settle_objects(cell.x, cell.z)
	totals["cells_dug"] += 1
	totals["kg_dug"] += kg
	if dry_void_below_water(cell):
		# Grenze des Wassermodells (E7): nicht vortäuschen, sondern sagen
		dry_voids_noted += 1
		ctx.log_event("water_model_limit", [actor_id] if actor_id != 0 else [], {"cell": [cell.x, cell.y, cell.z],
			"note": "Hohlraum unter festem Boden und unter dem Wasserspiegel: bleibt im Wassermodell trocken (eine Wasserschicht je Spalte)."})
	ctx.log_event("terrain_dug", [actor_id] if actor_id != 0 else [], {"cell": [cell.x, cell.y, cell.z], "material": mid, "kg": kg, "heap": heap.id if heap != null else 0,
		"find": find, "find_id": find_id, "cause": cause})
	return {"ok": true, "code": "ok", "message": "", "type": t, "material_id": mid, "kg": kg, "heap_id": heap.id if heap != null else 0,
		"heap_kg": kg - find_kg, "find": find, "find_id": find_id, "find_kg": find_kg, "detached": int(r.get("detached", 0))}


## Grenze des Wassermodells (E7, docs/terrain.md Abschnitt 6): das Wasser ist EINE Schicht je Spalte und liegt auf
## der höchsten festen Zelle. Eine leere Zelle mit festem Boden darüber führt deshalb kein Wasser – auch wenn sie unter
## dem Wasserspiegel der eigenen oder einer benachbarten Spalte liegt und in der Natur volllaufen würde.
## true = die Zelle ist so ein trockener Hohlraum unter Wasser (für Hinweise in Ereignissen und Anzeigen).
func dry_void_below_water(cell: Vector3i) -> bool:
	var wa: WaterSystem = ctx.world.water if ctx.world != null else null
	if wa == null or wa.amount.is_empty() or cell.x < 0 or cell.z < 0 or cell.x >= wa.w or cell.z >= wa.d:
		return false
	if ctx.terrain.is_solid(cell):
		return false
	var i := cell.x + wa.w * cell.z
	if cell.y >= wa.ground[i]:
		return false                       # offene Grube: hier steht das Wasser der Spalte
	var top_m := float(cell.y + 1) * wa.cell
	for nb in [i, i - 1 if cell.x > 0 else -1, i + 1 if cell.x + 1 < wa.w else -1, i - wa.w, i + wa.w]:
		var j: int = nb
		if j >= 0 and j < wa.amount.size() and wa.amount[j] / wa.area > 0.01 and wa.level_m(j) > top_m - wa.cell * 0.5:
			return true
	return false


## Fund in einer Zelle ("" = keiner): nur gewachsenes Material, jede Zelle höchstens einmal.
func find_for(cell: Vector3i, t: int) -> String:
	if finds_taken.has(cell):
		return ""
	var plan: Dictionary = ctx.world.generated.get("plan", {})
	var geo: Dictionary = plan.get("geo", {})
	if geo.is_empty() or (geo.get("finds", {}) as Dictionary).is_empty():
		return ""
	if life == null or life.base_type_at(cell) != t:
		return ""
	var key := str(ctx.world.palette.types[t].get("key", ""))
	return GeologyModel.find_at(geo["finds"], ctx.world.world_seed, cell.x, cell.y, cell.z, key, GeologyModel.is_placer(ctx.world.data.geo_word(cell.x, cell.z)))


func _make_find(kind: String, cell: Vector3i, pos: Vector3, cell_kg: float, temp_k: float) -> MaterialPiece:
	var info: Dictionary = GeologyModel.find_kinds().get(kind, {})
	var mat := ctx.sim.materials.get_material(str(info.get("model_material", "")))
	if mat == null:
		return null
	var kg := minf(GeologyModel.find_mass_kg(kind, ctx.world.world_seed, cell.x, cell.y, cell.z), cell_kg * 0.5)
	var p := MaterialPiece.new()
	p.bind_material(mat)
	p.material_id = mat.id
	p.mass_kg = kg
	p.thermal_energy_j = kg * mat.enthalpy_from_temperature(temp_k, 0.0)
	p.shape = "lump"
	p.dims_m = Vector3(0.1, 0.1, 0.1)
	p.rescale_to_mass()
	# neben den Haufen legen (fester Versatz aus der Zelle, kein Zufall)
	var a := float(GeologyModel.mix(ctx.world.world_seed, cell.x, cell.y, cell.z, 419) % 360) * PI / 180.0
	p.position = pos + Vector3(cos(a), 0.0, sin(a)) * 0.35
	p.position.y = _ground_y(p.position, pos.y)
	p.label = str(info.get("name", kind))
	p.origin = "find:%s" % kind
	if info.has("ore"):   # Alpha 1.15: Erz mit Mineralanteil (reine Funktion der Zelle)
		OreSystem.set_ore(p, str(info["ore"]), OreSystem.grade_at(str(info["ore"]), ctx.world.world_seed, cell))
	if ConstructionSystem.add_piece(ctx, p) <= 0:
		return null
	p.add_history(ctx.now(), "gefunden in Zelle %d, %d, %d" % [cell.x, cell.y, cell.z])
	return p


func _ground_y(p: Vector3, fallback: float) -> float:
	var cc := ctx.terrain.world_to_cell(p)
	if not ctx.terrain.column_in_bounds(cc.x, cc.z):
		return fallback
	var y := ctx.nav.stand_y(Vector2i(cc.x, cc.z), fallback) if ctx.nav != null else ctx.terrain.surface_y_m(cc.x, cc.z)
	return y if absf(y - fallback) <= 1.0 else fallback


## Art eines Fundstücks ("" = kein Fund).
static func find_kind_of(p: MaterialPiece) -> String:
	return p.origin.substr(5) if p != null and p.origin.begins_with("find:") else ""


# ── Schüttgut ────────────────────────────────────

func is_heap(p: MaterialPiece) -> bool:
	return p != null and p.shape == "heap"


## Freier Haufen desselben Materials in der Nähe (null = keiner): höchstens merge_radius_m vom Rand des Haufens.
func heap_near(pos: Vector3, material_id: String, radius_m: float = -1.0) -> MaterialPiece:
	var r := radius_m if radius_m >= 0.0 else float(c("heap").get("merge_radius_m", 1.0))
	var best: MaterialPiece = null
	var best_d := INF
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape != "heap" or p.material_id != material_id or not p.is_free():
			continue
		var d := ctx.distance_xz(p.position, pos)
		# Reichweite ab dem Rand des Haufens: ein großer Haufen wird auch von weiter weg noch getroffen
		if d <= r + p.dims_m.x * 0.5 and absf(p.position.y - pos.y) <= 1.0 and (d < best_d or (d == best_d and p.id < best.id)):
			best = p
			best_d = d
	return best


## Legt Schüttgut ab: auf einen nahen Haufen desselben Materials, sonst als neuen Haufen. Masse und
## Wärmeenergie werden addiert; das Volumen folgt der Masse (Schüttdichte).
func add_bulk(pos: Vector3, material_id: String, kg: float, temp_k: float, radius_m: float = -1.0) -> MaterialPiece:
	if kg < float(c("heap").get("min_kg", 0.001)):
		return heap_near(pos, material_id, radius_m)
	var mat := ctx.sim.materials.get_material(material_id)
	if mat == null:
		return null
	var e := kg * mat.enthalpy_from_temperature(temp_k, 0.0)
	var rub := float(c("heap").get("rubble_repose_deg", 37.0))
	var h := heap_near(pos, material_id, radius_m)
	if h != null:
		h.mass_kg += kg
		h.thermal_energy_j += e
		h.resize_heap(rub)
		return h
	h = MaterialPiece.new()
	h.bind_material(mat)
	h.material_id = material_id
	h.mass_kg = kg
	h.thermal_energy_j = e
	h.shape = "heap"
	h.origin = "schuettgut"
	h.resize_heap(rub)
	var spot := _free_heap_spot(pos, h.dims_m.x * 0.5)
	h.position = Vector3(spot.x, _ground_y(spot, pos.y), spot.z)
	if ConstructionSystem.add_piece(ctx, h) <= 0:
		return null
	return h


## Platz für einen neuen Haufen: die Stelle selbst, sonst die nächste freie Stelle daneben (feste Reihenfolge der
## Richtungen, kein Zufall) – Haufen verschiedener Materialien liegen nebeneinander, nicht ineinander.
func _free_heap_spot(pos: Vector3, radius: float) -> Vector3:
	var others: Array = []
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape == "heap" and p.is_free() and ctx.distance_xz(p.position, pos) < 6.0:
			others.append(p)
	if others.is_empty():
		return pos
	for ring in range(0, 5):
		for k in (1 if ring == 0 else 8):
			var a := float(k) * PI / 4.0
			var cand := pos + Vector3(cos(a), 0.0, sin(a)) * float(ring) * 0.75
			var cc := ctx.terrain.world_to_cell(cand)
			if not ctx.terrain.column_in_bounds(cc.x, cc.z) or ctx.terrain.water_depth_m(cc.x, cc.z) > 0.0 or absf((ctx.nav.stand_y(Vector2i(cc.x, cc.z), pos.y) if ctx.nav != null else ctx.terrain.surface_y_m(cc.x, cc.z)) - pos.y) > 1.0:
				continue
			var free := true
			for o in others:
				if ctx.distance_xz((o as MaterialPiece).position, cand) < 0.8 * (radius + (o as MaterialPiece).dims_m.x * 0.5):
					free = false
					break
			if free:
				return cand
	return pos


# ── Tragen (AP4) ─────────────────────────────────

## Größte Ladung, die das Wesen jetzt tragen kann [kg], und wie: {"kg", "mode" ("one"|"two"|"")}.
## Beide Hände frei → beide Hände; eine frei → eine Hand; hält es schon etwas in der Hand → nichts.
func load_limit(cr: Creature) -> Dictionary:
	if cr.held_object_id != 0:
		return {"kg": 0.0, "mode": ""}
	var free := ToolUseSystem.free_hands(cr)
	if free >= 2:
		return {"kg": ToolUseSystem.carry_limit_two_kg(cr, ctx), "mode": "two"}
	if free == 1:
		return {"kg": ToolUseSystem.carry_limit_kg(cr, ctx), "mode": "one"}
	return {"kg": 0.0, "mode": ""}


## Abstand vom Wesen zum Rand eines Haufens [m] (0 = steht daran oder darin).
func heap_distance(cr: Creature, heap: MaterialPiece) -> float:
	return maxf(0.0, ctx.distance_xz(cr.position, heap.position) - heap.dims_m.x * 0.5)


## Nimmt kg vom Haufen als eigenes Stück (Klumpen, liegt am Haufen). Masse und Wärmeenergie gehen anteilig
## über; ein Haufen, der dabei leer wird, verschwindet. null = nichts genommen.
func take_load(heap: MaterialPiece, kg: float) -> MaterialPiece:
	if heap == null or heap.shape != "heap" or kg <= 0.0:
		return null
	var min_kg := float(c("heap").get("min_kg", 0.001))
	kg = minf(kg, heap.mass_kg)
	if heap.mass_kg - kg < min_kg:
		kg = heap.mass_kg
	var mat := heap.material()
	var share := kg / heap.mass_kg
	var p := MaterialPiece.new()
	p.bind_material(mat)
	p.material_id = heap.material_id
	p.mass_kg = kg
	p.thermal_energy_j = heap.thermal_energy_j * share
	p.shape = "lump"
	p.dims_m = Vector3(0.1, 0.1, 0.1)
	p.rescale_to_mass()
	p.position = heap.position
	p.origin = "schuettgut"
	if ConstructionSystem.add_piece(ctx, p) <= 0:
		return null
	heap.thermal_energy_j -= p.thermal_energy_j
	heap.mass_kg -= kg
	if heap.mass_kg < min_kg:
		ConstructionSystem.remove_piece(ctx, heap.id)
	else:
		heap.resize_heap(float(c("heap").get("rubble_repose_deg", 37.0)))
	return p


## Ist das Stück eine Ladung Schüttgut (loser Klumpen aus Boden oder Gestein)?
func is_bulk_piece(p: MaterialPiece) -> bool:
	return p != null and p.shape == "lump" and p.assembly_id == 0 and mats.type_of_material(p.material_id) != 0 and not str(p.lithic.get("kind", "")) in ["clay_body", "lime"]


## Schüttet ein Stück an der Stelle ab: es geht mit Masse und Wärmeenergie in einem Haufen auf.
## Rückgabe: der Haufen (null = kein Schüttgut).
func dump_piece(p: MaterialPiece, pos: Vector3) -> MaterialPiece:
	if not is_bulk_piece(p):
		return null
	var kg := p.mass_kg
	var e := p.thermal_energy_j
	var mid := p.material_id
	ConstructionSystem.remove_piece(ctx, p.id)
	var h := add_bulk(pos, mid, kg, ctx.sim.thermal.ambient_temperature_k)
	if h != null:
		# add_bulk hat mit Umgebungstemperatur gerechnet – die Energie des Stücks zählt genau
		h.thermal_energy_j += e - kg * h.material().enthalpy_from_temperature(ctx.sim.thermal.ambient_temperature_k, 0.0)
	return h


# ── Verbauen (AP4) ───────────────────────────────

## Arbeit [J], um eine Zelle dieses Blocktyps aus Schüttgut festzustampfen.
## Alpha 1.4 (AP10, M10): Angaben zu einem Block für die Anzeige beim Zeigen (Spielerwissen – die Wesen kennen
## davon nur, was sie selbst erfahren). Funde in der Zelle werden nicht verraten.
## {"ok", "cell", "type", "name", "material", "material_name", "hardness", "kg", "loose", "anchored", "dig", "build", "by"}
func block_info(cell: Vector3i) -> Dictionary:
	var ta := ctx.terrain
	if not ta.in_bounds(cell) or not ta.is_loaded(cell):
		return {"ok": false}
	var t := ta.type_at(cell)
	var info := {"ok": true, "cell": cell, "type": t, "name": ta.type_name(t) if t != 0 else "Luft", "dig": progress(cell) if t != 0 else 0.0,
		"build": build_progress(cell) if t == 0 else 0.0, "anchored": ctx.world.palette.is_anchored(t), "by": []}
	var w: Dictionary = work.get(cell, build.get(cell, {}))
	for id in w.get("by", {}):
		(info["by"] as Array).append(int(id))
	(info["by"] as Array).sort()
	if t != 0 and mats.has(t):
		var mid := mats.material_id(t)
		var m := ctx.sim.materials.get_material(mid)
		info["material"] = mid
		info["material_name"] = m.display_name if m != null else mid
		info["hardness"] = m.w("hardness", 0.0) if m != null else 0.0
		info["kg"] = mats.cell_mass_kg(t, cell_m())
		info["loose"] = mats.is_loose(t)
	return info


## Text zu block_info für den Hinweis am Mauszeiger (zwei Zeilen: was es ist; Werte und laufende Arbeit).
static func block_text(info: Dictionary) -> String:
	if not info.get("ok", false):
		return ""
	var c: Vector3i = info["cell"]
	var s := "Block: %s" % str(info["name"])
	if info.has("material_name") and str(info["material_name"]) != str(info["name"]):
		s += " · Material: %s" % str(info["material_name"])
	s += "\n"
	if info.has("hardness"):
		s += "Härte %.1f · %.0f kg je Block" % [float(info["hardness"]), float(info["kg"])]
	if info.get("loose", false):
		s += " · lose (rutscht)"
	if info.get("anchored", false):
		s += " · unzerstörbar"
	if float(info.get("dig", 0.0)) > 0.0:
		s += " · abgegraben zu %.0f %%" % (float(info["dig"]) * 100.0)
	if float(info.get("build", 0.0)) > 0.0:
		s += " · verdichtet zu %.0f %%" % (float(info["build"]) * 100.0)
	if not (info.get("by", []) as Array).is_empty():
		s += " · Arbeit von " + ", ".join((info["by"] as Array).map(func(i): return "#%d" % i))
	return s + " · Zelle %d/%d/%d" % [c.x, c.y, c.z]


## Zellen mit laufender Arbeit (Graben oder Verdichten) für die Darstellung: [{cell, dig, build}], höchstens n.
func work_markers(n: int = 48) -> Array:
	var out: Array = []
	var keys: Array = work.keys()
	keys.sort()
	for k in keys:
		if out.size() >= n:
			break
		out.append({"cell": k, "dig": progress(k), "build": 0.0})
	var bk: Array = build.keys()
	bk.sort()
	for k in bk:
		if out.size() >= n:
			break
		out.append({"cell": k, "dig": 0.0, "build": build_progress(k)})
	return out


func required_build_j(t: int) -> float:
	return required_j(t) * float(c("build").get("work_factor", 0.5))


func build_progress(cell: Vector3i) -> float:
	if not build.has(cell):
		return 0.0
	var need := required_build_j(int(build[cell]["type"]))
	return clampf(float(build[cell]["j"]) / need, 0.0, 1.0) if need > 0.0 else 0.0


## Darf an dieser Stelle eine Zelle entstehen? {"ok", "code", "message"}
func check_build_cell(cell: Vector3i) -> Dictionary:
	var ta := ctx.terrain
	if not ta.in_bounds(cell) or cell.y >= ta.size_cells().y - 1:
		return {"ok": false, "code": "out_of_world", "message": "Außerhalb der Welt."}
	if not ta.is_loaded(cell):
		return {"ok": false, "code": "not_loaded", "message": "Dieser Teil der Welt ist gerade nicht geladen."}
	if ta.type_at(cell) != 0:
		return {"ok": false, "code": "occupied", "message": "Hier ist schon %s." % ta.type_name(ta.type_at(cell))}
	var held := ta.is_solid(cell + Vector3i(0, -1, 0))
	if not held:
		for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if ta.in_bounds(cell + d) and ta.is_solid(cell + d):
				held = true
				break
	if not held:
		return {"ok": false, "code": "no_support", "message": "Die Zelle hätte keinen Halt (weder Boden darunter noch eine Wand daneben)."}
	var cs := cell_m()
	var y0 := float(cell.y) * cs
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		var cc := ta.world_to_cell(cr.position)
		if cc.x == cell.x and cc.z == cell.z and cr.position.y > y0 - cs * 0.6 and cr.position.y < y0 + cs * 0.6:
			return {"ok": false, "code": "occupied", "message": "%s steht dort." % cr.display_name}
	for id in ctx.foods:
		var f: FoodSource = ctx.foods[id]
		var fc := ta.world_to_cell(f.position)
		if fc.x == cell.x and fc.z == cell.z and absf(f.position.y - y0) < cs * 0.6:
			return {"ok": false, "code": "occupied", "message": "Dort steht eine Pflanze."}
	return {"ok": true, "code": "ok", "message": ""}


## Bucht Stampfarbeit auf eine Zelle. Ist die Arbeit voll, entsteht die Zelle aus dem Haufen (einmal).
## Rückgabe: {"ok", "code", "message", "done", "progress", …Ergebnis von place}
func apply_build(cell: Vector3i, heap_id: int, joule: float, actor_id: int) -> Dictionary:
	var chk := check_build_cell(cell)
	if not chk["ok"]:
		build.erase(cell)
		return {"ok": false, "code": chk["code"], "message": chk["message"], "done": false, "progress": 0.0}
	var heap: MaterialPiece = ctx.material_pieces.get(heap_id, null)
	if heap == null or heap.shape != "heap":
		return {"ok": false, "code": "target_lost", "message": "Der Haufen ist nicht mehr da.", "done": false, "progress": build_progress(cell)}
	var t := mats.type_of_material(heap.material_id)
	if t == 0:
		return {"ok": false, "code": "not_ground", "message": "Aus diesem Material entsteht kein Gelände.", "done": false, "progress": 0.0}
	var e: Dictionary = build.get(cell, {})
	if e.is_empty() or int(e["type"]) != t:
		e = {"j": 0.0, "t": ctx.now(), "type": t, "by": {}}
	e["j"] = float(e["j"]) + maxf(joule, 0.0)
	e["t"] = ctx.now()
	e["by"][actor_id] = float(e["by"].get(actor_id, 0.0)) + maxf(joule, 0.0)
	totals["build_j"] += maxf(joule, 0.0)
	var need := required_build_j(t)
	if float(e["j"]) + 1e-9 < need:
		build[cell] = e
		return {"ok": true, "code": "ok", "message": "", "done": false, "progress": float(e["j"]) / need}
	var pr := place(cell, heap, actor_id, "compact")
	if not pr["ok"]:
		e["j"] = need * 0.999   # die Arbeit ist getan – es fehlt nur Material
		build[cell] = e
		pr["done"] = false
		pr["progress"] = 0.999
		return pr
	build.erase(cell)
	pr["done"] = true
	pr["progress"] = 1.0
	return pr


## Setzt eine Zelle aus dem Schüttgut eines Haufens: verbraucht die Masse einer Zelle. Keine Arbeitsprüfung.
## {"ok", "code", "message", "type", "material_id", "kg", "heap_left_kg", "loose_m3", "cell_m3"}
func place(cell: Vector3i, heap: MaterialPiece, actor_id: int, cause: String) -> Dictionary:
	var chk := check_build_cell(cell)
	if not chk["ok"]:
		return {"ok": false, "code": chk["code"], "message": chk["message"]}
	if heap == null or heap.shape != "heap":
		return {"ok": false, "code": "target_lost", "message": "Der Haufen ist nicht mehr da."}
	var t := mats.type_of_material(heap.material_id)
	if t == 0:
		return {"ok": false, "code": "not_ground", "message": "Aus diesem Material entsteht kein Gelände."}
	var cs := cell_m()
	var kg := mats.cell_mass_kg(t, cs)
	if heap.mass_kg + 1e-9 < kg:
		return {"ok": false, "code": "not_enough", "message": "Das Material reicht nicht: der Haufen hat %.1f kg, eine Zelle %s braucht %.1f kg." % [heap.mass_kg, ctx.terrain.type_name(t), kg]}
	var r := ctx.terrain.set_material(cell, t, cause)
	if not r.get("ok", false):
		return {"ok": false, "code": "world", "message": str(r.get("message", "Gelände ließ sich nicht ändern."))}
	var mid := heap.material_id
	var share := minf(1.0, kg / heap.mass_kg)
	heap.thermal_energy_j -= heap.thermal_energy_j * share
	heap.mass_kg -= kg
	var left := heap.mass_kg
	if left < float(c("heap").get("min_kg", 0.001)):
		left = 0.0
		ConstructionSystem.remove_piece(ctx, heap.id)
	else:
		heap.resize_heap(float(c("heap").get("rubble_repose_deg", 37.0)))
	_lift_objects(cell)
	totals["cells_placed"] += 1
	totals["kg_placed"] += kg
	ctx.log_event("terrain_placed", [actor_id] if actor_id != 0 else [], {"cell": [cell.x, cell.y, cell.z], "material": mid, "kg": kg, "cause": cause})
	return {"ok": true, "code": "ok", "message": "", "type": t, "material_id": mid, "kg": kg, "heap_left_kg": left,
		"loose_m3": mats.loose_volume_m3(t, cs), "cell_m3": cs * cs * cs}


## Lose Dinge, die in der neuen Zelle lägen, liegen danach auf ihr.
func _lift_objects(cell: Vector3i) -> void:
	var ta := ctx.terrain
	var top := float(cell.y + 1) * cell_m()
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if not p.is_free():
			continue
		var pc := ta.world_to_cell(p.position)
		if pc.x == cell.x and pc.z == cell.z and p.position.y < top - 1e-4 and p.position.y > top - cell_m() - 1e-4:
			p.position.y = top
			p.visual_version += 1
	for id in ctx.items:
		var it: FoodItem = ctx.items[id]
		if it.carrier_id != 0:
			continue
		var ic := ta.world_to_cell(it.position)
		if ic.x == cell.x and ic.z == cell.z and it.position.y < top - 1e-4 and it.position.y > top - cell_m() - 1e-4:
			it.position.y = top


## Mengenbilanz der Erdarbeiten [kg]: was dem Gelände entnommen und wieder verbaut wurde und wo der Rest liegt.
## Ohne fremde Eingriffe gilt: abgebaut − verbaut = Haufen + Ladungen + Funde + verarbeitet (Alpha 1.13).
func ledger() -> Dictionary:
	var heaps := 0.0
	var loads := 0.0
	var finds := 0.0
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape == "heap":
			heaps += p.mass_kg
		elif p.origin == "schuettgut":
			loads += p.mass_kg
		elif p.origin.begins_with("find:"):
			finds += p.mass_kg
	# Alpha 1.13: zu Werkstoff verarbeitete Ladungen (Ton geformt, Kalk gebrannt, Sand im Mörtel) verlassen die Erdbilanz
	return {"dug_kg": float(totals["kg_dug"]), "placed_kg": float(totals["kg_placed"]), "heaps_kg": heaps, "loads_kg": loads, "finds_kg": finds,
		"worked_kg": float(totals.get("kg_worked", 0.0))}


## Masse allen Schüttguts je Material [kg].
func bulk_mass() -> Dictionary:
	var out := {}
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape == "heap":
			out[p.material_id] = float(out.get(p.material_id, 0.0)) + p.mass_kg
	return out


## Lose Dinge, die über der neuen Oberfläche einer Spalte lägen, sinken auf sie.
func settle_objects(x: int, z: int) -> void:
	var ta := ctx.terrain
	var y := ta.surface_y_m(x, z)
	var hollow: bool = ctx.nav != null and ctx.nav.decks.floors.has(x + ctx.nav.w * z)
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if not p.is_free():
			continue
		var pc := ta.world_to_cell(p.position)
		if pc.x == x and pc.z == z and p.position.y > y + 1e-4:
			p.position.y = y
			p.visual_version += 1
		elif hollow and pc.x == x and pc.z == z:
			# Alpha 1.15: unter Tage sinkt es bis auf den nächsten festen Boden
			var fy := _floor_below(x, z, p.position.y)
			if fy < p.position.y - 0.02:
				p.position.y = fy
				p.visual_version += 1
	for id in ctx.items:
		var it: FoodItem = ctx.items[id]
		if it.carrier_id != 0:
			continue
		var ic := ta.world_to_cell(it.position)
		if ic.x == x and ic.z == z and it.position.y > y + 1e-4:
			it.position.y = y
		elif hollow and ic.x == x and ic.z == z:
			it.position.y = minf(it.position.y, maxf(_floor_below(x, z, it.position.y), 0.0) + 0.02)


## Höhe [m] des nächsten festen Bodens unter y in Spalte (x, z).
func _floor_below(x: int, z: int, y: float) -> float:
	var cs := cell_m()
	var k := int(floor(y / cs + 1e-4))
	while k > 0 and not ctx.terrain.is_solid(Vector3i(x, k - 1, z)):
		k -= 1
	return minf(y, float(k) * cs)


# ── Pflege ───────────────────────────────────────

## Abgebrochene Arbeit verfällt: nach progress_keep_s ohne Arbeit sinkt der Fortschritt je Sekunde um
## progress_decay_per_s der vollen Arbeit. Einträge, deren Zelle sich geändert hat, entfallen.
func tick(dt: float) -> void:
	stability.tick(dt)
	_acc += dt
	if _acc < TICK_S:
		return
	var span := _acc
	_acc = 0.0
	if work.is_empty() and build.is_empty():
		return
	var dc: Dictionary = c("dig")
	var keep := float(dc.get("progress_keep_s", 120.0))
	var rate := float(dc.get("progress_decay_per_s", 0.002))
	var now := ctx.now()
	for cell in build.keys():
		var be: Dictionary = build[cell]
		if ctx.terrain.type_at(cell) != 0:
			build.erase(cell)
			continue
		if now - float(be["t"]) <= keep:
			continue
		be["j"] = float(be["j"]) - minf(float(be["j"]), rate * required_build_j(int(be["type"])) * span)
		if float(be["j"]) <= 1e-9:
			build.erase(cell)
	for cell in work.keys():
		var e: Dictionary = work[cell]
		if ctx.terrain.type_at(cell) != int(e["type"]):
			totals["work_lost_j"] += float(e["j"])
			work.erase(cell)
			continue
		if now - float(e["t"]) <= keep:
			continue
		var lost := minf(float(e["j"]), rate * required_j(int(e["type"])) * span)
		e["j"] = float(e["j"]) - lost
		totals["work_lost_j"] += lost
		if float(e["j"]) <= 1e-9:
			work.erase(cell)


# ── Spielstand ───────────────────────────────────

func _entries(src: Dictionary) -> Array:
	var w: Array = []
	var cells: Array = src.keys()
	cells.sort()
	for cell in cells:
		var e: Dictionary = src[cell]
		var by: Array = []
		var ids: Array = (e["by"] as Dictionary).keys()
		ids.sort()
		for id in ids:
			by.append([int(id), float(e["by"][id])])
		w.append({"cell": [cell.x, cell.y, cell.z], "j": float(e["j"]), "t": float(e["t"]), "type": int(e["type"]), "by": by})
	return w


func _read_entries(list, dst: Dictionary) -> void:
	dst.clear()
	if typeof(list) != TYPE_ARRAY:
		return
	for e in list:
		var cl: Array = e["cell"]
		var by := {}
		for b in e.get("by", []):
			by[int(b[0])] = float(b[1])
		dst[Vector3i(int(cl[0]), int(cl[1]), int(cl[2]))] = {"j": float(e["j"]), "t": float(e["t"]), "type": int(e["type"]), "by": by}


func to_section() -> Dictionary:
	var w := _entries(work)
	var ft: Array = []
	var fc: Array = finds_taken.keys()
	fc.sort()
	for cell in fc:
		ft.append([cell.x, cell.y, cell.z])
	# Schlüssel mit eigenem Namen: SaveManager.flat legt alle Abschnitte in EINE Ebene (das Modul „work“ hat schon „work“)
	var out := {"dig_work": w, "dig_finds_taken": ft, "dig_totals": totals.duplicate(true), "dig_build": _entries(build)}
	out.merge(stability.to_section())
	return out


func from_section(d: Dictionary) -> void:
	finds_taken.clear()
	_read_entries(d.get("dig_work", []), work)
	_read_entries(d.get("dig_build", []), build)
	for cl in d.get("dig_finds_taken", []):
		finds_taken[Vector3i(int(cl[0]), int(cl[1]), int(cl[2]))] = true
	stability.from_section(d)
	var tt: Dictionary = d.get("dig_totals", {})
	for k in totals:
		if tt.has(k):
			totals[k] = int(tt[k]) if typeof(totals[k]) == TYPE_INT else float(tt[k])


## Unstimmigkeiten (leere Liste = in Ordnung).
func audit() -> Array:
	var out: Array = []
	for cell in work:
		var e: Dictionary = work[cell]
		if not ctx.terrain.in_bounds(cell):
			out.append("Erdarbeiten: Arbeitsfortschritt außerhalb der Welt (%s)." % str(cell))
			continue
		if float(e["j"]) < 0.0 or float(e["j"]) >= required_j(int(e["type"])) + 1e-6:
			out.append("Erdarbeiten: Arbeitsfortschritt an %s außerhalb 0 … voll." % str(cell))
	out.append_array(stability.audit())
	for cell in build:
		var be: Dictionary = build[cell]
		if not ctx.terrain.in_bounds(cell) or float(be["j"]) < 0.0 or float(be["j"]) >= required_build_j(int(be["type"])) + 1e-6:
			out.append("Erdarbeiten: Baufortschritt an %s außerhalb der Welt oder außerhalb 0 … voll." % str(cell))
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape != "heap":
			continue
		if not (p.mass_kg > 0.0):
			out.append("Erdarbeiten: Haufen #%d ohne Masse." % id)
		elif absf(p.shape_volume_m3() - p.heap_volume_m3()) > 1e-6 * maxf(1.0, p.heap_volume_m3()):
			out.append("Erdarbeiten: Haufen #%d – Form passt nicht zum Schüttvolumen." % id)
	return out
