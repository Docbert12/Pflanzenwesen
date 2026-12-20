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
var totals := {"cells_dug": 0, "kg_dug": 0.0, "work_j": 0.0, "finds": 0, "kg_finds": 0.0, "work_lost_j": 0.0}
var errors: Array = []
var _protected: Dictionary = {}
var _acc: float = 0.0


func setup(p_life, p_ctx: LifeContext) -> void:
	life = p_life
	ctx = p_ctx
	cfg = ctx.db.config("terrain")


## Nach dem Bau einer Welt: Kennwerte der Blocktypen lesen, Zustand leeren.
func on_world_built() -> bool:
	work.clear()
	finds_taken.clear()
	totals = {"cells_dug": 0, "kg_dug": 0.0, "work_j": 0.0, "finds": 0, "kg_finds": 0.0, "work_lost_j": 0.0}
	errors.clear()
	_acc = 0.0
	_protected.clear()
	if not mats.setup(ctx.world.palette, ctx.sim.materials):
		errors.append_array(mats.errors)
	for k in c("dig").get("protected_types", []):
		var t := ctx.world.palette.id_of(str(k))
		if t > 0:
			_protected[t] = true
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
	if float(cell.y + 1) * cs < feet - float(dc.get("reach_below_m", 1.0)) - 1e-6:
		return {"ok": false, "code": "out_of_reach", "message": "Zu tief unter dem Standort."}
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
	ctx.log_event("terrain_dug", [actor_id] if actor_id != 0 else [], {"cell": [cell.x, cell.y, cell.z], "material": mid, "kg": kg, "heap": heap.id if heap != null else 0,
		"find": find, "find_id": find_id, "cause": cause})
	return {"ok": true, "code": "ok", "message": "", "type": t, "material_id": mid, "kg": kg, "heap_id": heap.id if heap != null else 0,
		"heap_kg": kg - find_kg, "find": find, "find_id": find_id, "find_kg": find_kg, "detached": int(r.get("detached", 0))}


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
	if ConstructionSystem.add_piece(ctx, p) <= 0:
		return null
	p.add_history(ctx.now(), "gefunden in Zelle %d, %d, %d" % [cell.x, cell.y, cell.z])
	return p


func _ground_y(p: Vector3, fallback: float) -> float:
	var cc := ctx.terrain.world_to_cell(p)
	if not ctx.terrain.column_in_bounds(cc.x, cc.z):
		return fallback
	var y := ctx.terrain.surface_y_m(cc.x, cc.z)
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
			if not ctx.terrain.column_in_bounds(cc.x, cc.z) or ctx.terrain.water_depth_m(cc.x, cc.z) > 0.0 or absf(ctx.terrain.surface_y_m(cc.x, cc.z) - pos.y) > 1.0:
				continue
			var free := true
			for o in others:
				if ctx.distance_xz((o as MaterialPiece).position, cand) < 0.8 * (radius + (o as MaterialPiece).dims_m.x * 0.5):
					free = false
					break
			if free:
				return cand
	return pos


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
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if not p.is_free():
			continue
		var pc := ta.world_to_cell(p.position)
		if pc.x == x and pc.z == z and p.position.y > y + 1e-4:
			p.position.y = y
			p.visual_version += 1
	for id in ctx.items:
		var it: FoodItem = ctx.items[id]
		if it.carrier_id != 0:
			continue
		var ic := ta.world_to_cell(it.position)
		if ic.x == x and ic.z == z and it.position.y > y + 1e-4:
			it.position.y = y


# ── Pflege ───────────────────────────────────────

## Abgebrochene Arbeit verfällt: nach progress_keep_s ohne Arbeit sinkt der Fortschritt je Sekunde um
## progress_decay_per_s der vollen Arbeit. Einträge, deren Zelle sich geändert hat, entfallen.
func tick(dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	var span := _acc
	_acc = 0.0
	if work.is_empty():
		return
	var dc: Dictionary = c("dig")
	var keep := float(dc.get("progress_keep_s", 120.0))
	var rate := float(dc.get("progress_decay_per_s", 0.002))
	var now := ctx.now()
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

func to_section() -> Dictionary:
	var w: Array = []
	var cells: Array = work.keys()
	cells.sort()
	for cell in cells:
		var e: Dictionary = work[cell]
		var by: Array = []
		var ids: Array = (e["by"] as Dictionary).keys()
		ids.sort()
		for id in ids:
			by.append([int(id), float(e["by"][id])])
		w.append({"cell": [cell.x, cell.y, cell.z], "j": float(e["j"]), "t": float(e["t"]), "type": int(e["type"]), "by": by})
	var ft: Array = []
	var fc: Array = finds_taken.keys()
	fc.sort()
	for cell in fc:
		ft.append([cell.x, cell.y, cell.z])
	# Schlüssel mit eigenem Namen: SaveManager.flat legt alle Abschnitte in EINE Ebene (das Modul „work“ hat schon „work“)
	return {"dig_work": w, "dig_finds_taken": ft, "dig_totals": totals.duplicate(true)}


func from_section(d: Dictionary) -> void:
	work.clear()
	finds_taken.clear()
	for e in d.get("dig_work", []):
		var cl: Array = e["cell"]
		var by := {}
		for b in e.get("by", []):
			by[int(b[0])] = float(b[1])
		work[Vector3i(int(cl[0]), int(cl[1]), int(cl[2]))] = {"j": float(e["j"]), "t": float(e["t"]), "type": int(e["type"]), "by": by}
	for cl in d.get("dig_finds_taken", []):
		finds_taken[Vector3i(int(cl[0]), int(cl[1]), int(cl[2]))] = true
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
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape != "heap":
			continue
		if not (p.mass_kg > 0.0):
			out.append("Erdarbeiten: Haufen #%d ohne Masse." % id)
		elif absf(p.shape_volume_m3() - p.heap_volume_m3()) > 1e-6 * maxf(1.0, p.heap_volume_m3()):
			out.append("Erdarbeiten: Haufen #%d – Form passt nicht zum Schüttvolumen." % id)
	return out
