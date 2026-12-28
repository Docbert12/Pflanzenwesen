class_name DigPlanner
extends RefCounted
## Planung autonomer Erdarbeiten (Alpha 1.4, AP8, Entscheidung E8): aus dem Gelände, das ein Wesen vor sich hat,
## die Zellen bestimmen, die es abgräbt oder verdichtet – und wo es dabei steht. Ausgeführt wird jeder Schritt als
## gewöhnliche Handlung (Graben, Verdichten, Gehen) über die Arbeitsketten (WorkSystem); hier wird nur geplant.
##
## Zwei Anlässe:
## - **Freigraben** (Weg freimachen): Das Wesen ist eingeschlossen – von seinem Standplatz aus erreicht die Wegsuche
##   nur ein kleines Gebiet (z. B. eine Grube, in die es gestürzt ist, oder ein Einbruch um es herum). Es gräbt in
##   eine Richtung eine Treppe aus dem Hang: jede Spalte eine Stufe von höchstens einem Block, in losem Material
##   (Sand, Kies) eine Stufe je zwei Spalten, weil steilere Stufen nachrutschen (docs/terrain.md 5.2).
## - **Erdwall** (Baumaterial gewinnen, Grube, Wall): Ein Wesen, das bauen möchte und keinen Stein kennt, legt vor
##   sich eine Reihe von drei Zellen Erde an. Das Material gräbt es eine Spalte weiter aus einer flachen Grube
##   (ein Block tief – aus der kommt jeder wieder heraus) und stampft es in die Wandzellen.
##
## Grenzen: Gräbt nur, was die Reichweite erlaubt (höchstens 3 Blöcke unter dem Standplatz, 1,25 m darüber);
## Felsen nur mit einem Werkzeug, das hart genug ist.
## - **Stollen** (Alpha 1.15, V20): ein Gang von einer Spalte Breite in den Hang, waagerecht oder als Treppe, so hoch wie das Wesen;
##   das Wesen geht im Gang mit. Decken aus Sand und Kies halten nicht (kein Stollen), Decken aus Erde und Ton dort, wo eine
##   Seitenwand fehlt, nur mit Holzstütze; Fels trägt.
## - **Erz** (Alpha 1.15, V20): sichtbare Erzblöcke im Aufschluss lösen und der Ader ein Stück in den Berg folgen. Geplant wird immer
##   nur der nächste Abschnitt aus dem, was offen zu sehen ist; was dahinter liegt, zeigt sich erst beim Graben.

const DIRS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]


## Gebiet, das die Wegsuche von einer Spalte aus erreicht (Regeln der Suche „mittel“), höchstens limit Spalten.
## {"cols": {Vector2i: true}, "closed": bool} – closed = das Gebiet ist kleiner als limit (eingeschlossen).
static func region(nav: NavigationService, start: Vector2i, limit: int) -> Dictionary:
	var seen := {start: true}
	var q: Array = [start]
	var head := 0
	if not nav.in_bounds(start) or not nav.is_walkable(start):
		return {"cols": seen, "closed": false}
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n := Vector2i(c.x + dx, c.y + dz)
				if seen.has(n) or not nav.is_walkable(n) or not nav.can_step(c, n):
					continue
				if dx != 0 and dz != 0 and not nav.diag_ok(c, n):
					continue
				seen[n] = true
				if seen.size() >= limit:
					return {"cols": seen, "closed": false}
				q.append(n)
	return {"cols": seen, "closed": true}


## Werkzeug zum Graben: das gehaltene, sonst ein bekannter freier Holzstab im erreichbaren Gebiet (0 = Hand).
static func dig_tool(ctx: LifeContext, cr: Creature, reach_cols: Dictionary) -> int:
	if cr.held_object_id != 0:
		return cr.held_object_id
	var known: Dictionary = cr.tech.get("objects", {}) if not cr.tech.is_empty() else {}
	var best := 0
	var best_d := INF
	for id in known:
		var p: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if p == null or not p.is_free() or p.shape != "rod" or p.material_id != "wood" or p.size_m < 0.25 or WritingSystem.kept(ctx, cr, p.id):
			continue
		if not reach_cols.is_empty() and not reach_cols.has(ctx.nav.world_to_col(p.position)):
			continue
		var d := ctx.distance_xz(cr.position, p.position)
		if d < best_d and d <= float(ctx.tc("work").get("candidate_radius_m", 14.0)):
			best = p.id
			best_d = d
	return best


## Kann das Wesen mit diesem Werkzeug (0 = Hand) diese Zelle abbauen? (Material, Verankerung, Wirkungsgrad)
static func diggable(ctx: LifeContext, cr: Creature, tool: int, cell: Vector3i) -> bool:
	var ew: EarthworksSystem = ctx.earthworks
	var t := ctx.terrain.type_at(cell)
	if t == 0 or not ctx.world.palette.is_editable(t) or not ew.mats.has(t):
		return false
	var sw := ToolUseSystem.swing(ctx, cr, tool)
	if not sw.get("ok", false):
		return false
	return float(ew.tool_efficiency(sw, t)["eff"]) > 0.0


## Reicht ein Wesen von Standhöhe stand_y (Zellen) und Spalte stand aus an die Zelle? (wie EarthworksSystem.check_reach)
static func reachable(ctx: LifeContext, stand: Vector2i, stand_y: int, cell: Vector3i) -> bool:
	var dc: Dictionary = ctx.earthworks.c("dig")
	var cs := ctx.terrain.cell_size()
	var d := Vector2(float(stand.x - cell.x), float(stand.y - cell.z)).length() * cs
	if d > float(dc.get("reach_m", 1.2)) + cs * 0.5:
		return false
	var feet := float(stand_y) * cs
	if float(cell.y + 1) * cs < feet - float(int(dc.get("reach_below_cells", 3)) - 1) * cs - 1e-6:
		return false
	return float(cell.y) * cs <= feet + float(dc.get("reach_above_m", 1.25)) + 1e-6


## Treppe aus dem eingeschlossenen Gebiet. Rückgabe {ok, steps, cells, dir, exit, message}.
## steps: [{"op": "dig", "cell": [x,y,z], "stand": [x,z]}, …, {"op": "goto", "col": [x,z]}]
static func escape_plan(ctx: LifeContext, cr: Creature, reach: Dictionary, tool: int, max_cells: int, open_cols: int) -> Dictionary:
	var nav := ctx.nav
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var start := nav.world_to_col(cr.position)
	var best := {}
	var why: Array = []
	# Ausgangsspalten: Spalten am Rand des Gebiets (bei kleinen Gebieten alle), je in vier Richtungen
	var keyed: Array = []
	for c in reach:
		keyed.append([(c.x - start.x) * (c.x - start.x) + (c.y - start.y) * (c.y - start.y), c.y, c.x])
	keyed.sort()                                   # nächste zuerst, dann fest nach z und x
	for e in keyed.slice(0, 24):
		var c0 := Vector2i(int(e[2]), int(e[1]))
		var from: Vector2i = c0
		var h0 := nav.ground[from.x + nav.w * from.y]
		for d in DIRS:
			var r := _ramp(ctx, cr, reach, tool, from, h0, d, max_cells, open_cols)
			if not r["ok"]:
				if why.size() < 3:
					why.append(str(r["message"]))
				continue
			var cost := (r["cells"] as Array).size() * 10 + Vector2(from - start).length()
			if best.is_empty() or cost < float(best["cost"]):
				best = r
				best["cost"] = cost
				best["from"] = from
	if best.is_empty():
		return {"ok": false, "steps": [], "cells": [], "message": "keine Treppe planbar (%s)" % ("; ".join(why) if not why.is_empty() else "kein Rand")}
	var steps: Array = []
	var from_c: Vector2i = best["from"]
	if from_c != start:
		steps.append({"op": "goto", "col": [from_c.x, from_c.y]})
	steps.append_array(best["steps"])
	best["steps"] = steps
	return best


## Eine Treppe von Spalte from (Standhöhe h0) in Richtung d. Jede Spalte bekommt eine Zielhöhe; was darüber liegt,
## wird abgegraben. Fertig, sobald eine Spalte ohne Graben anschließt und von dort ein offenes Gebiet erreichbar ist.
static func _ramp(ctx: LifeContext, cr: Creature, reach: Dictionary, tool: int, from: Vector2i, h0: int, d: Vector2i, max_cells: int, open_cols: int) -> Dictionary:
	var nav := ctx.nav
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var steps: Array = []
	var cells: Array = []
	var prev := from
	var prev_h := h0
	var plan_h := h0
	var run := 0
	for k in range(1, 14):
		var c: Vector2i = from + d * k
		if not nav.in_bounds(c) or nav.blocked[c.x + nav.w * c.y] == 1:
			return {"ok": false, "message": "Kartenrand oder Lebensbaum"}
		if reach.has(c) and k > 1:
			return {"ok": false, "message": "Richtung führt ins eigene Gebiet zurück"}
		var g := nav.ground[c.x + nav.w * c.y]
		# Steigung: eine Stufe je Spalte, in losem Material eine je zwei Spalten
		var top := ta.type_at(Vector3i(c.x, g - 1, c.y))
		var loose := ew.mats.is_loose(top)
		run += 1
		var rise := 1 if (not loose or run >= 2) else 0
		var want := plan_h + rise
		if g <= want:
			# schließt an: Stufe von der vorigen Spalte erlaubt?
			if g - prev_h > nav.max_up or prev_h - g > nav.max_drop:
				return {"ok": false, "message": "Absatz %d Blöcke hinter der Treppe" % (prev_h - g)}
			if nav.world.water.depth_m(c.x + nav.w * c.y) > nav.max_water:
				return {"ok": false, "message": "Wasser hinter der Treppe"}
			var out := region(nav, c, open_cols)
			if out["closed"]:
				return {"ok": false, "message": "führt in ein anderes eingeschlossenes Gebiet"}
			if cells.is_empty():
				return {"ok": false, "message": "nichts zu graben"}
			steps.append({"op": "goto", "col": [c.x, c.y]})
			return {"ok": true, "steps": steps, "cells": cells, "dir": [d.x, d.y], "exit": [c.x, c.y], "message": "Treppe aus %d Zellen in Richtung %s" % [cells.size(), str(d)]}
		if rise == 1:
			run = 0
		plan_h = want
		if nav.world.water.depth_m(c.x + nav.w * c.y) > 0.0:
			return {"ok": false, "message": "Wasser im Weg"}
		# Zellen der Spalte von oben nach unten bis zur Zielhöhe abgraben, vom vorigen Standplatz aus
		for y in range(g - 1, want - 1, -1):
			var cell := Vector3i(c.x, y, c.y)
			if not ta.is_solid(cell):
				continue
			if not diggable(ctx, cr, tool, cell):
				return {"ok": false, "message": "%s lässt sich so nicht abgraben" % ta.type_name(ta.type_at(cell))}
			if not reachable(ctx, prev, prev_h, cell):
				return {"ok": false, "message": "Zelle zu hoch über dem Standplatz (Wand höher als die Reichweite)"}
			cells.append([cell.x, cell.y, cell.z])
			steps.append({"op": "dig", "cell": [cell.x, cell.y, cell.z], "stand": [prev.x, prev.y]})
			if cells.size() > max_cells:
				return {"ok": false, "message": "mehr als %d Zellen" % max_cells}
		steps.append({"op": "goto", "col": [c.x, c.y]})
		prev = c
		prev_h = want
	return {"ok": false, "message": "kein Anschluss innerhalb von 13 Spalten"}


## Erdwall vor dem Wesen: drei Wandzellen W auf dem Boden, Material aus drei Grubenzellen B eine Spalte dahinter,
## das Wesen steht in der Reihe S davor. Rückgabe {ok, steps, wall, borrow, message}.
static func wall_plan(ctx: LifeContext, cr: Creature, tool: int, cells_n: int) -> Dictionary:
	var nav := ctx.nav
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var cc := nav.world_to_col(cr.position)
	var g := nav.ground[cc.x + nav.w * cc.y]
	# Richtungen: zuerst die, in die das Wesen schaut
	var fwd := Vector2(sin(cr.heading), cos(cr.heading))
	var order: Array = DIRS.duplicate()
	order.sort_custom(func(a, b): return Vector2(a).dot(fwd) > Vector2(b).dot(fwd) or (Vector2(a).dot(fwd) == Vector2(b).dot(fwd) and DIRS.find(a) < DIRS.find(b)))
	var why := ""
	var half := cells_n / 2
	for f in order:
		var r := Vector2i(-f.y, f.x)
		var ok := true
		var wall: Array = []
		var borrow: Array = []
		var stand: Array = []
		var mat := ""
		for i in range(-half, cells_n - half):
			var s: Vector2i = cc + r * i
			var wc: Vector2i = s + f
			var bc: Vector2i = s + f * 2
			var back: Vector2i = s - f
			for col in [s, wc, bc, back]:
				if not nav.in_bounds(col) or nav.blocked[col.x + nav.w * col.y] == 1 or nav.world.water.depth_m(col.x + nav.w * col.y) > 0.0:
					ok = false
			if not ok:
				why = "Rand, Wasser oder Lebensbaum"
				break
			if nav.ground[s.x + nav.w * s.y] != g or nav.ground[wc.x + nav.w * wc.y] != g or nav.ground[bc.x + nav.w * bc.y] != g or absi(nav.ground[back.x + nav.w * back.y] - g) > 1:
				ok = false
				why = "Boden nicht eben"
				break
			var bcell := Vector3i(bc.x, g - 1, bc.y)
			var bt := ta.type_at(bcell)
			if bt == 0 or not ew.mats.has(bt) or ew.mats.is_loose(bt) or is_nan(ew.mats.repose_deg(bt)):
				ok = false
				why = "kein bindiger Boden zum Ausgraben (%s)" % ta.type_name(bt)
				break
			var m := ew.mats.material_id(bt)
			if mat == "":
				mat = m
			elif m != mat:
				ok = false
				why = "verschiedene Böden"
				break
			if not diggable(ctx, cr, tool, bcell) or not ew.check_cell(bcell)["ok"]:
				ok = false
				why = "Grubenzelle nicht abbaubar"
				break
			var wcell := Vector3i(wc.x, g, wc.y)
			if not ew.check_build_cell(wcell)["ok"]:
				ok = false
				why = "Wandzelle belegt: %s" % str(ew.check_build_cell(wcell)["message"])
				break
			if not reachable(ctx, s, g, bcell) or not reachable(ctx, s, g, wcell):
				ok = false
				why = "außer Reichweite"
				break
			wall.append([wcell.x, wcell.y, wcell.z])
			borrow.append([bcell.x, bcell.y, bcell.z])
			stand.append([s.x, s.y])
		if not ok:
			continue
		var steps: Array = []
		for i in wall.size():
			steps.append({"op": "dig", "cell": borrow[i], "stand": stand[i]})
			steps.append({"op": "compact", "cell": wall[i], "stand": stand[i], "material": mat})
		return {"ok": true, "steps": steps, "wall": wall, "borrow": borrow, "material": mat, "dir": [f.x, f.y],
			"message": "Erdwall aus %d Zellen %s, Material aus einer Grube dahinter" % [wall.size(), ctx.sim.materials.get_material(mat).display_name if ctx.sim.materials.get_material(mat) != null else mat]}
	return {"ok": false, "steps": [], "message": "kein Platz für einen Erdwall (%s)" % why}


# ── Stollen (Alpha 1.15) ─────────────────────────

## Gang ab Spalte from (Standhöhe g) in Richtung dir über höchstens length Spalten; slope: Stufe je Spalte (−1, 0, +1);
## need: Körperhöhe in Zellen. until_open: endet, sobald der Gang ins Freie kommt (Ausbruch).
## Rückgabe {ok, steps, cells, end: {col, floor}, open, message}; steps: dig {cell, stand, floor}, prop {cell, stand, floor}, goto {col, floor}
static func tunnel_plan(ctx: LifeContext, cr: Creature, from: Vector2i, g: int, dir: Vector2i, length: int, slope: int, need: int, tool: int, until_open: bool = false) -> Dictionary:
	var nav := ctx.nav
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var side := Vector2i(-dir.y, dir.x)
	var steps: Array = []
	var cells: Array = []
	var prev := from
	var pg := g
	var open := false
	var no := func(m: String) -> Dictionary: return {"ok": false, "steps": [], "cells": [], "open": false, "message": m}
	for k in range(1, length + 1):
		var col: Vector2i = from + dir * k
		var f := g + slope * k
		if not nav.in_bounds(col) or nav.blocked[col.x + nav.w * col.y] == 1:
			return no.call("Rand der Karte oder Lebensbaum im Weg")
		var top := nav.ground[col.x + nav.w * col.y]
		if top <= f + 0 or (top - pg <= nav.max_up and top <= f + 1):
			open = true                       # der Gang trifft auf die Oberfläche
			steps.append({"op": "goto", "col": [col.x, col.y], "floor": top})
			prev = col
			pg = top
			break
		if nav.world.water.depth_m(col.x + nav.w * col.y) > 0.0 and top - (f + need) < 3:
			return no.call("unter dem Wasser zu wenig Gestein")
		if f < 2 or not ta.is_solid(Vector3i(col.x, f - 1, col.y)):
			return no.call("kein Boden unter dem Gang")
		var roof := Vector3i(col.x, f + need, col.y)
		var clear_top := f + need
		if slope > 0:
			clear_top = f + need              # beim Hinaufsteigen braucht der Schritt davor die Höhe schon (prev: pg + need + 1)
		for y in range(clear_top - 1, f - 1, -1):
			var cell := Vector3i(col.x, y, col.y)
			if not ta.is_solid(cell):
				continue
			if not diggable(ctx, cr, tool, cell):
				return no.call("%s lässt sich mit diesem Werkzeug nicht lösen" % ta.type_name(ta.type_at(cell)))
			if not reachable(ctx, prev, pg, cell):
				return no.call("außer Reichweite")
			steps.append({"op": "dig", "cell": [cell.x, cell.y, cell.z], "stand": [prev.x, prev.y], "floor": pg})
			cells.append([cell.x, cell.y, cell.z])
		if slope > 0:
			# über dem vorigen Standplatz einen Block höher räumen, damit der Körper die Stufe hinaufkommt
			var over := Vector3i(prev.x, pg + need, prev.y)
			if ta.is_solid(over) and not [over.x, over.y, over.z] in cells:
				if not diggable(ctx, cr, tool, over) or not reachable(ctx, prev, pg, over):
					return no.call("über der Stufe nicht zu lösen")
				steps.append({"op": "dig", "cell": [over.x, over.y, over.z], "stand": [prev.x, prev.y], "floor": pg})
				cells.append([over.x, over.y, over.z])
		if ta.is_solid(roof):
			var rt := ta.type_at(roof)
			if ew.stability.is_roofable(rt):
				if int(ew.stability._overhang[rt]) <= 0:
					return no.call("eine Decke aus %s hält nicht" % ta.type_name(rt))
				var held := false
				for sd in [side, -side]:
					var w := Vector3i(col.x + sd.x, roof.y, col.y + sd.y)
					if ta.is_solid(w) and (not ew.stability.is_roofable(ta.type_at(w)) or ta.is_solid(w + Vector3i(0, -1, 0))):
						held = true
				if not held:
					steps.append({"op": "prop", "cell": [col.x, f, col.y], "stand": [prev.x, prev.y], "floor": pg, "gap": need})
		steps.append({"op": "goto", "col": [col.x, col.y], "floor": f})
		prev = col
		pg = f
	if until_open and not open:
		return no.call("in %d Spalten kein Ausgang" % length)
	if cells.is_empty():
		return no.call("hier ist nichts zu graben")
	return {"ok": true, "steps": steps, "cells": cells, "open": open, "end": {"col": [prev.x, prev.y], "floor": pg}, "dir": [dir.x, dir.y],
		"message": "Stollen %s, %d Spalten, %d Blöcke%s" % ["waagerecht" if slope == 0 else ("aufwärts" if slope > 0 else "abwärts"), length, cells.size(), ", ins Freie" if open else ""]}


## Ausweg aus einem verschütteten Gang: der kürzeste Stollen ins Freie (vier Richtungen, waagerecht oder als Treppe aufwärts).
static func breakout_plan(ctx: LifeContext, cr: Creature, tool: int, max_cols: int = 14) -> Dictionary:
	var nav := ctx.nav
	var c := nav.world_to_col(cr.position)
	var g := nav.decks.floor_at(c, cr.position.y)
	var need := cr.body_cells(nav.cell)
	var best := {}
	var why := ""
	for d in DIRS:
		for sl in [0, 1]:
			var r := tunnel_plan(ctx, cr, c, g, d, max_cols, sl, need, tool, true)
			if not r["ok"]:
				why = str(r["message"])
				continue
			if best.is_empty() or (r["cells"] as Array).size() < (best["cells"] as Array).size():
				best = r
	if best.is_empty():
		return {"ok": false, "steps": [], "cells": [], "message": "kein Ausbruch planbar (%s)" % why}
	return best


# ── Erz (Alpha 1.15) ─────────────────────────────

static func mining_cfg() -> Dictionary:
	return AlloySystem.section("mining")


## Bestes bekanntes Werkzeug zum Lösen von Blocktyp t (gehalten oder frei in der Nähe) nach dem Wirkungsgrad. {"id", "eff"}
static func rock_tool(ctx: LifeContext, cr: Creature, t: int) -> Dictionary:
	var ew: EarthworksSystem = ctx.earthworks
	var ids: Array = []
	if cr.held_object_id != 0:
		ids.append(cr.held_object_id)
	var rad := float(ctx.tc("work").get("candidate_radius_m", 14.0))
	for id in (cr.tech.get("objects", {}) if not cr.tech.is_empty() else {}):
		var top := ConstructionSystem.top_id(ctx, int(id))
		if top == 0 or top in ids:
			continue
		if ctx.assemblies.has(top):
			var asm: Assembly = ctx.assemblies[top]
			if asm.head_part_id == 0 or asm.carrier_id != 0 or ctx.distance_xz(cr.position, asm.position) > rad:
				continue
		else:
			var p: MaterialPiece = ctx.material_pieces.get(top, null)
			if p == null or not p.is_free() or p.lithic.is_empty() or ctx.distance_xz(cr.position, p.position) > rad or not LithicForm.can(p, "picken", ctx):
				continue
		ids.append(top)
	var best := {"id": 0, "eff": 0.0}
	for id in ids.slice(0, 16):
		var sw := ToolUseSystem.swing(ctx, cr, int(id))
		if not sw.get("ok", false):
			continue
		var e := float(ew.tool_efficiency(sw, t)["eff"])
		if e > float(best["eff"]) + 1e-6:
			best = {"id": int(id), "eff": e}
	return best


## Erzblöcke im Aufschluss: von oben, von der Seite oder in einem Gang offen zu sehen. [{"cell": Vector3i, "d": Abstand}], nächste zuerst.
static func exposed_ore(ctx: LifeContext, pos: Vector3, radius_m: float, limit: int = 24) -> Array:
	var nav := ctx.nav
	var ta := ctx.terrain
	var ore: int = ctx.world.palette.id_of("ore_rock")
	var out: Array = []
	if ore < 0:
		return out
	var c0 := nav.world_to_col(pos)
	var r := int(ceil(radius_m / nav.cell))
	for z in range(maxi(0, c0.y - r), mini(nav.d - 1, c0.y + r) + 1):
		for x in range(maxi(0, c0.x - r), mini(nav.w - 1, c0.x + r) + 1):
			var i := x + nav.w * z
			if nav.world.water.depth_m(i) > 0.0:
				continue
			var ys := {}
			var g := nav.ground[i]
			ys[g - 1] = true
			if nav.decks.floors.has(i):
				var own: PackedInt32Array = nav.decks.floors[i]
				for k in range(0, own.size(), 2):
					ys[own[k] - 1] = true       # Boden des Gangs
					ys[own[k + 1]] = true       # Decke des Gangs
			for d in DIRS:
				var n := Vector2i(x + d.x, z + d.y)
				if not nav.in_bounds(n):
					continue
				var j := n.x + nav.w * n.y
				for y in range(nav.ground[j], g):
					ys[y] = true
				if nav.decks.floors.has(j):
					var fl: PackedInt32Array = nav.decks.floors[j]
					for k in range(0, fl.size(), 2):
						for y in range(fl[k], fl[k + 1]):
							ys[y] = true
			for y in ys:
				var cell := Vector3i(x, y, z)
				if y > 0 and ta.type_at(cell) == ore:
					var dist := pos.distance_to(ta.cell_center(cell))
					if dist <= radius_m:
						out.append([snappedf(dist, 0.001), y, z, x])
	out.sort()
	var res: Array = []
	for e in out.slice(0, limit):
		res.append({"cell": Vector3i(int(e[3]), int(e[1]), int(e[2])), "d": float(e[0])})
	return res


## Standplatz, von dem aus das Wesen die Zelle löst: eine Nachbarspalte in Reichweite, der nächste zum Wesen. [] = keiner.
static func _ore_stand(ctx: LifeContext, cr: Creature, cell: Vector3i, need: int) -> Array:
	var nav := ctx.nav
	var here := nav.world_to_col(cr.position)
	var list: Array = []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if dx == 0 and dz == 0:
				continue
			var c := Vector2i(cell.x + dx, cell.z + dz)
			if not nav.in_bounds(c):
				continue
			for s in nav.decks.stands(c):
				var g := int(s[0])
				if not nav.decks.standable(c, g, need) or not reachable(ctx, c, g, cell) or not _clear_line(ctx, c, g, cell):
					continue
				var hop := absf(float(g) * nav.cell - cr.position.y)
				list.append([snappedf(Vector2(c - here).length() * nav.cell + hop, 0.001), c.y, c.x, g])
	list.sort()
	for e in list.slice(0, 4):
		var c2 := Vector2i(int(e[2]), int(e[1]))
		var g2 := int(e[3])
		if c2 == here and nav.decks.floor_at(here, cr.position.y) == g2:
			return [c2, g2]
		var to := Vector3((c2.x + 0.5) * nav.cell, float(g2) * nav.cell, (c2.y + 0.5) * nav.cell)
		if nav.find_path_at(cr.position, to, 0.0, need)["ok"]:
			return [c2, g2]
	return []


## Liegt zwischen dem Standplatz und der Zelle freie Luft? Geprüft auf der Höhe der Zelle (über Fußhöhe) bis zur Nachbarspalte.
static func _clear_line(ctx: LifeContext, stand: Vector2i, g: int, cell: Vector3i) -> bool:
	var ta := ctx.terrain
	var dx := cell.x - stand.x
	var dz := cell.z - stand.y
	var n := maxi(absi(dx), absi(dz))
	var y := maxi(cell.y, g)
	for k in range(0, n):
		var f := float(k) / float(n)
		var c := Vector3i(stand.x + roundi(dx * f), y, stand.y + roundi(dz * f))
		if ta.is_solid(c):
			return false
	return true


## Nächster Abschnitt am Erz: alle sichtbaren Erzblöcke, die ein Standplatz erreicht; steht keiner offen genug, ein Schritt in den Berg
## (Stollen von einer Spalte, so hoch wie der Körper) auf das nächste sichtbare Erz zu.
## Rückgabe {ok, steps, cells, ore, message}
static func ore_plan(ctx: LifeContext, cr: Creature, tool: int, radius_m: float, max_cells: int, skip: Array = []) -> Dictionary:
	var nav := ctx.nav
	var ew: EarthworksSystem = ctx.earthworks
	var need := cr.body_cells(nav.cell)
	var seen := exposed_ore(ctx, cr.position, radius_m)
	var cand: Array = []
	for e in seen:
		var c: Vector3i = e["cell"]
		if [c.x, c.y, c.z] in skip or not ew.check_cell(c)["ok"] or not diggable(ctx, cr, tool, c):
			continue
		cand.append(c)
	if cand.is_empty():
		return {"ok": false, "steps": [], "cells": [], "ore": 0, "message": "kein lösbares Erz zu sehen"}
	for c in cand.slice(0, 8):
		var st := _ore_stand(ctx, cr, c, need)
		if st.is_empty():
			continue
		var sc: Vector2i = st[0]
		var g := int(st[1])
		var steps: Array = [{"op": "goto", "col": [sc.x, sc.y], "floor": g}]
		var cells: Array = []
		for c2 in cand:
			var c3: Vector3i = c2
			if cells.size() >= max_cells:
				break
			# nicht der Boden unter den Füßen, nicht die Decke über dem Kopf
			if (c3.x == sc.x and c3.z == sc.y) or not reachable(ctx, sc, g, c3) or not _clear_line(ctx, sc, g, c3):
				continue
			cells.append([c3.x, c3.y, c3.z])
			steps.append({"op": "dig", "cell": [c3.x, c3.y, c3.z], "stand": [sc.x, sc.y], "floor": g})
		if cells.is_empty():
			continue
		return {"ok": true, "steps": steps, "cells": cells, "ore": cells.size(), "message": "%d Blöcke Erzgestein vor sich" % cells.size()}
	# kein Standplatz nah genug: ein Stück Stollen auf das nächste sichtbare Erz zu
	for c in cand.slice(0, 6):
		var cc: Vector3i = c
		for d in DIRS:
			for k in [2, 3, 4]:
				var from := Vector2i(cc.x - d.x * k, cc.z - d.y * k)
				if not nav.in_bounds(from):
					continue
				for s in nav.decks.stands(from):
					var g2 := int(s[0])
					if not nav.decks.standable(from, g2, need) or absi(g2 - cc.y) > 2:
						continue
					var pl := tunnel_plan(ctx, cr, from, g2, d, maxi(1, k - 2), 0, need, tool)
					if not pl["ok"] or pl["open"] or (pl["cells"] as Array).size() > max_cells:
						continue
					var to := Vector3((from.x + 0.5) * nav.cell, float(g2) * nav.cell, (from.y + 0.5) * nav.cell)
					if nav.world_to_col(cr.position) != from and not nav.find_path_at(cr.position, to, 0.0, need)["ok"]:
						continue
					var st2: Array = [{"op": "goto", "col": [from.x, from.y], "floor": g2}]
					st2.append_array(pl["steps"])
					var n_ore := 0
					for q in pl["cells"]:
						if ctx.terrain.type_at(Vector3i(int(q[0]), int(q[1]), int(q[2]))) == ctx.world.palette.id_of("ore_rock"):
							n_ore += 1
					return {"ok": true, "steps": st2, "cells": pl["cells"], "ore": n_ore, "message": "ein Schritt in den Berg, dem Erz nach (%d Blöcke)" % (pl["cells"] as Array).size()}
	return {"ok": false, "steps": [], "cells": [], "ore": 0, "message": "Erz zu sehen, aber kein Standplatz in Reichweite"}


## Bekannter freier Holzstab, der als Stütze für diese Lücke taugt (gehaltenes Stück zuerst). 0 = keiner.
static func prop_rod(ctx: LifeContext, cr: Creature, gap: int) -> int:
	var st: StabilitySystem = ctx.earthworks.stability
	var h: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	if h != null and st.check_prop_piece(h, gap)["ok"]:
		return h.id
	var best := 0
	var bd := float(ctx.tc("work").get("candidate_radius_m", 14.0))
	for id in (cr.tech.get("objects", {}) if not cr.tech.is_empty() else {}):
		var p: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if p == null or not p.is_free() or p.structure_id != 0 or p.storage_id != 0 or not st.check_prop_piece(p, gap)["ok"] or st.is_prop(p.id) or WritingSystem.kept(ctx, cr, p.id):
			continue
		var d := ctx.distance_xz(cr.position, p.position)
		if d < bd:
			bd = d
			best = p.id
	return best
