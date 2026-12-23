class_name StabilitySystem
extends RefCounted
## Stabilität des Geländes (Alpha 1.4, AP5; docs/terrain.md Abschnitt 5). Zwei Regeln, keine Bodenmechanik:
##
## (a) RUTSCHEN – loses Material (Sand, Kies) hält nur flache Böschungen. Ist die oberste Zelle einer Spalte lose
##     und liegt die Nachbarspalte um mehr als `allow1` Zellen tiefer (oder die übernächste in derselben Richtung
##     um mehr als `allow2`), rutscht die Zelle auf die Nachbarspalte. allow1 = max(1, ⌊tan φ⌋),
##     allow2 = max(1, ⌊2·tan φ⌋) mit dem Böschungswinkel φ des Materials – in ganzen Zellen.
## (b) DECKEN – eine Zelle aus Boden (Erde, Ton, Sand, Kies) mit Luft darunter hält nur, wenn in ihrer Schicht
##     höchstens `roof_overhang_cells[Material]` Zellen entfernt eine Zelle steht, die von unten gestützt ist
##     (fester Boden oder eine Holzstütze) oder die Fels ist. Sonst fällt sie senkrecht bis auf den Boden.
##     Fels trägt Überhänge wie bisher (SupportSystem).
##
## Geprüft wird nur, wo sich das Gelände geändert hat (Umkreis der geänderten Zelle) – gewachsenes, unberührtes
## Gelände steht. Je Takt bewegt sich eine begrenzte Zahl von Zellen. Die Zelle selbst wandert: ihre Masse bleibt.

var ctx: LifeContext
var ew                                   # EarthworksSystem
var dirty: Dictionary = {}               # Vector2i(x, z) → unterste zu prüfende Höhe
var props: Dictionary = {}               # Vector3i(Bodenzelle) → {"piece": Stück, "top": oberste Zelle der Stütze}
var totals := {"slumped": 0, "collapsed": 0, "hit": 0}
var _overhang: Dictionary = {}           # Blocktyp → erlaubter Überstand in Zellen (nur Boden)
var _prop_acc: float = 0.0
var enabled: bool = true                 # Schalter aus `terrain.json` → stability.enabled; Versuche können ihn umlegen


func setup(p_ew, p_ctx: LifeContext) -> void:
	ew = p_ew
	ctx = p_ctx


func c() -> Dictionary:
	return ew.c("stability")


func on_world_built() -> void:
	dirty.clear()
	props.clear()
	totals = {"slumped": 0, "collapsed": 0, "hit": 0}
	_overhang.clear()
	enabled = bool(c().get("enabled", true))
	var by_mat: Dictionary = c().get("roof_overhang_cells", {})
	for t in ew.mats.types():
		var mid: String = ew.mats.material_id(t)
		if by_mat.has(mid) and typeof(by_mat[mid]) in [TYPE_INT, TYPE_FLOAT]:
			_overhang[t] = int(by_mat[mid])
	if not ctx.world.terrain_changed.is_connected(on_terrain_changed):
		ctx.world.terrain_changed.connect(on_terrain_changed)


## Merkt die Spalten um eine geänderte Zelle zur Prüfung vor.
func on_terrain_changed(cell: Vector3i) -> void:
	if ew == null or not enabled:
		return
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var k := Vector2i(cell.x + dx, cell.z + dz)
			if not ctx.terrain.column_in_bounds(k.x, k.y):
				continue
			var y0 := maxi(1, cell.y - 1)
			dirty[k] = mini(int(dirty[k]), y0) if dirty.has(k) else y0


func is_roofable(t: int) -> bool:
	return _overhang.has(t)


func tick(dt: float) -> void:
	if not props.is_empty():
		_prop_acc += dt
		if _prop_acc >= 1.0:
			_prop_acc = 0.0
			_validate_props()
	if dirty.is_empty():
		return
	var cols: Array = dirty.keys()
	cols.sort()
	var max_cols := int(c().get("max_columns_per_tick", 16))
	var max_moves := int(c().get("max_moves_per_tick", 4))
	var moves := 0
	var done := 0
	for k in cols:
		if done >= max_cols or moves >= max_moves:
			break
		done += 1
		var y0: int = dirty[k]
		dirty.erase(k)
		if not ctx.terrain.is_loaded(Vector3i(k.x, 1, k.y)):
			continue
		moves += _check_column(k.x, k.y, y0)


## Prüft eine Spalte ab Höhe y0. Bewegt höchstens eine Zelle (die Änderung merkt die Spalte erneut vor).
func _check_column(x: int, z: int, y0: int) -> int:
	var ta := ctx.terrain
	var h := ta.surface_height(x, z)
	for y in range(maxi(1, y0), h):
		var t := ta.type_at(Vector3i(x, y, z))
		if t == 0 or not _overhang.has(t):
			continue
		if ta.is_solid(Vector3i(x, y - 1, z)) or _prop_supports(x, y, z):
			continue
		if _roof_held(x, y, z, int(_overhang[t])):
			continue
		_drop_cell(x, y, z, t)
		return 1
	if h >= 2:
		var top := ta.type_at(Vector3i(x, h - 1, z))
		if ew.mats.is_loose(top):
			var target := _slump_target(x, z, h, top)
			if target.x >= 0:
				_move_top(x, z, h, top, target)
				return 1
	return 0


## Hält eine Deckenzelle? Suche in ihrer Schicht über feste Nachbarn, höchstens `reach` Zellen weit, nach einer
## Zelle mit festem Boden oder einer Stütze darunter; Fels in der Schicht trägt ohne weitere Prüfung.
func _roof_held(x: int, y: int, z: int, reach: int) -> bool:
	if reach <= 0:
		return false
	var ta := ctx.terrain
	var seen := {Vector2i(x, z): true}
	var frontier: Array = [Vector2i(x, z)]
	for depth in reach:
		var next: Array = []
		for f in frontier:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = f + d
				if seen.has(n) or not ta.column_in_bounds(n.x, n.y):
					continue
				seen[n] = true
				var nc := Vector3i(n.x, y, n.y)
				if not ta.is_solid(nc):
					continue
				if not _overhang.has(ta.type_at(nc)):
					return true    # Fels (oder Holz, Kupfer): trägt
				if ta.is_solid(Vector3i(n.x, y - 1, n.y)) or _prop_supports(n.x, y, n.y):
					return true
				next.append(n)
		frontier = next
	return false


## Eine Deckenzelle fällt senkrecht bis auf den Boden. Aus Gras wird dabei Erde (Blocktyp des Materials).
func _drop_cell(x: int, y: int, z: int, t: int) -> void:
	var ta := ctx.terrain
	var yl := y - 1
	while yl - 1 >= 1 and not ta.is_solid(Vector3i(x, yl - 1, z)):
		yl -= 1
	var t2: int = ew.mats.type_of_material(ew.mats.material_id(t))
	if t2 == 0:
		t2 = t
	ta.set_material(Vector3i(x, y, z), 0, "collapse")
	ta.set_material(Vector3i(x, yl, z), t2, "collapse")
	totals["collapsed"] += 1
	var cs: float = ew.cell_m()
	var hit: Array = []
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		var cc := ta.world_to_cell(cr.position)
		if cc.x == x and cc.z == z and cr.position.y >= float(yl) * cs - 0.1 and cr.position.y < float(y) * cs:
			hit.append(cr.id)
			cr.position.y = float(yl + 1) * cs
			var dmg := float(c().get("collapse_damage", 0.15))
			if dmg > 0.0:
				var r: Dictionary = cr.health.damage_part(cr.plan, cr.plan.root_id(), dmg, "Einsturz: Decke aus %s" % ta.type_name(t), ctx.now(), true)
				if not r.get("removed", []).is_empty() or not r.get("broken", []).is_empty():
					BodyInlay.drop_broken(ctx, cr, r.get("broken", []))
					cr.refresh_body(ctx)
			totals["hit"] += 1
	ew._lift_objects(Vector3i(x, yl, z))
	ctx.log_event("terrain_collapsed", hit, {"from": [x, y, z], "to": [x, yl, z], "material": ew.mats.material_id(t), "hit": hit.size()}, "warning" if not hit.is_empty() else "info")


## Wohin rutscht die oberste lose Zelle? Vector2i(-1, -1) = sie liegt stabil.
func _slump_target(x: int, z: int, h: int, top: int) -> Vector2i:
	var ta := ctx.terrain
	var tanphi := tan(deg_to_rad(ew.mats.repose_deg(top)))
	var allow1 := maxi(1, int(floor(tanphi)))
	var allow2 := maxi(1, int(floor(2.0 * tanphi)))
	var best := Vector2i(-1, -1)
	var best_h := h
	# Gewachsene Hänge stehen: eine Stufe zählt nur, wenn sie GEMACHT ist – die eigene Spalte ist höher als gewachsen
	# (aufgeschüttet, angerutscht) oder die Spalte, auf die es hinabgeht, ist tiefer als gewachsen (abgegraben,
	# abgerutscht). Sonst geriete jeder steile Sandhang des Generators ins Rutschen, sobald daneben gegraben wird.
	var raised := h > ta.generated_height(x, z)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n := Vector2i(x + d.x, z + d.y)
		if not ta.column_in_bounds(n.x, n.y) or not ta.is_loaded(Vector3i(n.x, 1, n.y)):
			continue
		var hn := ta.surface_height(n.x, n.y)
		var made := raised or hn < ta.generated_height(n.x, n.y)
		var unstable := made and h - hn > allow1
		if not unstable and hn < h:
			var n2 := Vector2i(x + 2 * d.x, z + 2 * d.y)
			if ta.column_in_bounds(n2.x, n2.y) and ta.is_loaded(Vector3i(n2.x, 1, n2.y)):
				var h2 := ta.surface_height(n2.x, n2.y)
				unstable = (made or h2 < ta.generated_height(n2.x, n2.y)) and h2 <= hn and h - h2 > allow2
		if unstable and hn < best_h:
			best = n
			best_h = hn
	return best


func _move_top(x: int, z: int, h: int, top: int, target: Vector2i) -> void:
	var ta := ctx.terrain
	var hn := ta.surface_height(target.x, target.y)
	ta.set_material(Vector3i(x, h - 1, z), 0, "slump")
	ta.set_material(Vector3i(target.x, hn, target.y), top, "slump")
	totals["slumped"] += 1
	var cs: float = ew.cell_m()
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		var cc := ta.world_to_cell(cr.position)
		if cc.x == x and cc.z == z and absf(cr.position.y - float(h) * cs) < cs * 0.6:
			cr.position.y = float(h - 1) * cs          # steht auf der Spalte, die nachgibt
		elif cc.x == target.x and cc.z == target.y and absf(cr.position.y - float(hn) * cs) < cs * 0.6:
			cr.position.y = float(hn + 1) * cs         # steht dort, wo die Zelle ankommt
	ew.settle_objects(x, z)
	ew._lift_objects(Vector3i(target.x, hn, target.y))
	ctx.log_event("terrain_slumped", [], {"from": [x, h - 1, z], "to": [target.x, hn, target.y], "material": ew.mats.material_id(top)})


# ── Holzstützen ──────────────────────────────────

## Lücke über einer Bodenzelle: {"ok", "code", "message", "gap" (Zellen bis zur Decke), "roof" (Höhe der Deckenzelle)}
func check_prop_cell(cell: Vector3i) -> Dictionary:
	var ta := ctx.terrain
	if not ta.in_bounds(cell) or not ta.is_loaded(cell):
		return {"ok": false, "code": "out_of_world", "message": "Außerhalb der geladenen Welt."}
	if ta.is_solid(cell):
		return {"ok": false, "code": "occupied", "message": "Hier ist kein freier Raum für eine Stütze."}
	if not ta.is_solid(cell + Vector3i(0, -1, 0)):
		return {"ok": false, "code": "no_support", "message": "Die Stütze braucht festen Boden."}
	if props.has(cell):
		return {"ok": false, "code": "occupied", "message": "Hier steht schon eine Stütze."}
	var max_gap := int(c().get("prop_max_gap_cells", 4))
	for g in range(1, max_gap + 1):
		if ta.is_solid(cell + Vector3i(0, g, 0)):
			return {"ok": true, "code": "ok", "message": "", "gap": g, "roof": cell.y + g}
	return {"ok": false, "code": "no_roof", "message": "Über der Stelle ist keine Decke (höchstens %d Blöcke)." % max_gap}


## Taugt das Stück als Stütze für diese Lücke? Holzstab, lang genug.
func check_prop_piece(p: MaterialPiece, gap_cells: int) -> Dictionary:
	if p == null or p.shape != "rod" or p.material_id != str(c().get("prop_material", "wood")):
		return {"ok": false, "code": "not_a_prop", "message": "Als Stütze taugt nur ein Holzstab."}
	var need: float = float(gap_cells) * ew.cell_m() - float(c().get("prop_tolerance_m", 0.05))
	if p.dims_m.x < need:
		return {"ok": false, "code": "too_short", "message": "Der Stab ist zu kurz (%.2f m, nötig %.2f m)." % [p.dims_m.x, need]}
	return {"ok": true, "code": "ok", "message": ""}


## Stellt ein Stück als Stütze auf die Bodenzelle. Das Stück bleibt ein Stück – wird es weggenommen, trägt es nicht mehr.
func add_prop(p: MaterialPiece, cell: Vector3i) -> Dictionary:
	var chk := check_prop_cell(cell)
	if not chk["ok"]:
		return chk
	var pc := check_prop_piece(p, int(chk["gap"]))
	if not pc["ok"]:
		return pc
	var cs: float = ew.cell_m()
	p.position = Vector3((cell.x + 0.5) * cs, float(cell.y) * cs, (cell.z + 0.5) * cs)
	p.label = "Stütze"
	p.visual_version += 1
	props[cell] = {"piece": p.id, "top": int(chk["roof"]) - 1}
	ctx.log_event("prop_placed", [], {"cell": [cell.x, cell.y, cell.z], "piece": p.id, "gap": int(chk["gap"])})
	return {"ok": true, "code": "ok", "message": "", "gap": int(chk["gap"]), "roof": int(chk["roof"])}


## Steht dieses Stück als Stütze?
func is_prop(piece_id: int) -> bool:
	for cell in props:
		if int(props[cell]["piece"]) == piece_id:
			return true
	return false


func _prop_supports(x: int, y: int, z: int) -> bool:
	for cell in props:
		if cell.x == x and cell.z == z and int(props[cell]["top"]) == y - 1:
			return true
	return false


## Stützen, deren Stück fehlt, bewegt wurde oder deren Lücke sich geändert hat, tragen nicht mehr.
func _validate_props() -> void:
	var cs: float = ew.cell_m()
	for cell in props.keys():
		var e: Dictionary = props[cell]
		var p: MaterialPiece = ctx.material_pieces.get(int(e["piece"]), null)
		var ok: bool = p != null and p.is_free() and ctx.terrain.world_to_cell(p.position + Vector3(0, 0.01, 0)) == cell and absf(p.position.y - float(cell.y) * cs) < 0.05
		ok = ok and ctx.terrain.is_solid(cell + Vector3i(0, -1, 0)) and not ctx.terrain.is_solid(cell)
		if not ok:
			props.erase(cell)
			on_terrain_changed(Vector3i(cell.x, int(e["top"]) + 1, cell.z))
			ctx.log_event("prop_removed", [], {"cell": [cell.x, cell.y, cell.z]})


# ── Spielstand ───────────────────────────────────

func to_section() -> Dictionary:
	var d: Array = []
	var cols: Array = dirty.keys()
	cols.sort()
	for k in cols:
		d.append([k.x, k.y, int(dirty[k])])
	var pr: Array = []
	var cells: Array = props.keys()
	cells.sort()
	for cell in cells:
		pr.append([cell.x, cell.y, cell.z, int(props[cell]["piece"]), int(props[cell]["top"])])
	return {"dig_unstable": d, "dig_props": pr, "dig_stability_totals": totals.duplicate(true)}


func from_section(s: Dictionary) -> void:
	dirty.clear()
	props.clear()
	for e in s.get("dig_unstable", []):
		dirty[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
	for e in s.get("dig_props", []):
		props[Vector3i(int(e[0]), int(e[1]), int(e[2]))] = {"piece": int(e[3]), "top": int(e[4])}
	var tt: Dictionary = s.get("dig_stability_totals", {})
	for k in totals:
		if tt.has(k):
			totals[k] = int(tt[k])


func audit() -> Array:
	var out: Array = []
	for cell in props:
		if not ctx.terrain.in_bounds(cell):
			out.append("Stabilität: Stütze außerhalb der Welt (%s)." % str(cell))
	return out
