class_name NavDecks
extends RefCounted
## Alpha 1.15 (Plan V20; aus 1.8 S13): **Etagen der Wegsuche** – zusätzliche Standhöhen in Spalten, in denen unter einer Decke Luft ist
## (Stollen, Tunnel, Höhlen). Die Oberfläche (NavigationService.ground) bleibt der Normalfall; dieses Feld ist dünn besetzt und
## leer, solange niemand unter Tage gräbt – dann rechnet die Wegsuche genau wie bisher („Lichtung“ bitgleich).
##
## floors[Spaltenindex] = [g₁, r₁, g₂, r₂, …] in Zellen, von oben nach unten: g = Standhöhe (unterste Luftzelle), r = Decke
## (unterste feste Zelle darüber). Lichte Höhe = r − g.
## Schritt zwischen zwei Standplätzen: Höhenunterschied wie an der Oberfläche (max_up, max_drop) und Durchgang
## min(r_a, r_b) − max(g_a, g_b) ≥ Körperhöhe des Wesens in Zellen – ein großer Körper passt nicht durch einen kleinen Gang.
## Diagonalen unter Tage nur, wenn beide Ecken einen passenden Standplatz haben.
## Unter Tage gibt es kein Wasser (Grenze des Wassermodells, docs/terrain.md Abschnitt 6).

const OPEN := 1 << 20        # „Decke“ der Oberfläche
const SHIFT := 1024          # Knotenschlüssel: Spalte · SHIFT + Standhöhe

var nav: NavigationService
var floors: Dictionary = {}
var stats := {"scans": 0, "searches": 0, "expansions": 0}


func _init(p_nav: NavigationService) -> void:
	nav = p_nav


func is_empty() -> bool:
	return floors.is_empty()


# ── Bestand ──────────────────────────────────────

## Eine Spalte neu bestimmen (nach einer Geländeänderung). Rückgabe: hat sie Etagen?
func scan(x: int, z: int) -> bool:
	stats["scans"] = int(stats["scans"]) + 1
	var i := x + nav.w * z
	var data: VoxelData = nav.world.data
	var solid := nav.world.palette.solid
	var out := PackedInt32Array()
	var y := nav.ground[i] - 1          # oberste feste Zelle
	while y > 0:
		# durch das Feste nach unten bis zur ersten Luftzelle
		while y > 0 and solid[data.get_cell(x, y, z)] == 1:
			y -= 1
		if y <= 0:
			break
		var roof := y + 1
		while y > 0 and solid[data.get_cell(x, y, z)] == 0:
			y -= 1
		out.append(y + 1)               # Standhöhe: Luftzelle über dem Boden (y = 0: Grundgestein trägt immer)
		out.append(roof)
	if out.is_empty():
		floors.erase(i)
		return false
	floors[i] = out
	return true


## Geländeänderung an Zelle c. ground der Spalte ist schon neu.
func on_changed(c: Vector3i) -> void:
	var i := c.x + nav.w * c.z
	if c.y >= nav.ground[i] and not floors.has(i):
		return   # an der Oberfläche gegraben oder gebaut: kein Hohlraum möglich
	scan(c.x, c.z)


## Nach dem Laden: Hohlräume in den Spalten der geänderten Speicher-Chunks suchen (gewachsenes Gelände hat keine).
## keys: Chunk-Koordinaten (Vector3i), cd: Kantenlängen. Gestreamte Karten melden jede geänderte Zelle über on_changed.
func rebuild_chunks(keys: Array, cd: Vector3i) -> void:
	floors.clear()
	var seen := {}
	for k in keys:
		var cc: Vector3i = k
		if seen.has(Vector2i(cc.x, cc.z)):
			continue
		seen[Vector2i(cc.x, cc.z)] = true
		for lz in cd.z:
			for lx in cd.x:
				var x := cc.x * cd.x + lx
				var z := cc.z * cd.z + lz
				if x < nav.w and z < nav.d:
					scan(x, z)


# ── Abfragen ─────────────────────────────────────

## Liegt bei einer kurzen Strecke (local_search_cols) ein Gang in der Nähe der Verbindung? Dann sucht die gemeinsame Suche über
## Oberfläche und Etagen – sie findet auch die Abkürzung unter Tage.
func between(a: Vector2i, b: Vector2i, margin: int = 6) -> bool:
	if NavigationService.octile(a, b) > float(nav.local_search_cols):
		return false
	var x0 := mini(a.x, b.x) - margin
	var x1 := maxi(a.x, b.x) + margin
	var z0 := mini(a.y, b.y) - margin
	var z1 := maxi(a.y, b.y) + margin
	for i in floors:
		var x := int(i) % nav.w
		var z := int(i) / nav.w
		if x >= x0 and x <= x1 and z >= z0 and z <= z1:
			return true
	return false


## Standplätze einer Spalte: [[g, r], …], Oberfläche zuerst.
func stands(c: Vector2i) -> Array:
	var i := c.x + nav.w * c.y
	var out: Array = [[nav.ground[i], OPEN]]
	if floors.has(i):
		var f: PackedInt32Array = floors[i]
		for k in range(0, f.size(), 2):
			out.append([f[k], f[k + 1]])
	return out


## Standhöhe [Zellen], auf der ein Körper in Höhe y [m] in Spalte c steht: der nächstliegende Boden (Oberfläche bei Gleichstand).
func floor_at(c: Vector2i, y: float) -> int:
	var i := c.x + nav.w * c.y
	var g := nav.ground[i]
	if not floors.has(i):
		return g
	var best := g
	var bd := absf(float(g) * nav.cell - y)
	var f: PackedInt32Array = floors[i]
	for k in range(0, f.size(), 2):
		var dy := absf(float(f[k]) * nav.cell - y)
		if dy < bd - 1e-6:
			bd = dy
			best = f[k]
	return best


## Decke über dem Standplatz g in Spalte c (OPEN = freier Himmel, −1 = kein Standplatz).
func roof_of(c: Vector2i, g: int) -> int:
	var i := c.x + nav.w * c.y
	if g == nav.ground[i]:
		return OPEN
	if floors.has(i):
		var f: PackedInt32Array = floors[i]
		for k in range(0, f.size(), 2):
			if f[k] == g:
				return f[k + 1]
	return -1   # hier ist (inzwischen) kein Standplatz: verschüttet oder verbaut


## Ist g in Spalte c ein Standplatz für einen Körper von need Zellen Höhe?
func standable(c: Vector2i, g: int, need: int) -> bool:
	if not nav.in_bounds(c) or nav.blocked[c.x + nav.w * c.y] == 1:
		return false
	var r := roof_of(c, g)
	if r == OPEN:
		return nav.is_walkable(c)
	return r > 0 and r - g >= need


## Darf ein Körper von a (Standhöhe ga) nach b (gb) treten?
func can_pass(a: Vector2i, ga: int, b: Vector2i, gb: int, need: int) -> bool:
	if not standable(b, gb, need):
		return false
	var dh := gb - ga
	var ra := roof_of(a, ga)
	var rb := roof_of(b, gb)
	if ra == OPEN and rb == OPEN:
		return nav.can_step(a, b)
	if dh > nav.max_up or -dh > nav.max_drop:
		return false
	return mini(ra, rb) - maxi(ga, gb) >= need


## Standplatz in der Ecke, über den man von a nach b diagonal gehen darf.
func _corner(o: Vector2i, a: Vector2i, ga: int, b: Vector2i, gb: int, need: int) -> bool:
	if not nav.in_bounds(o):
		return false
	for s in stands(o):
		if can_pass(a, ga, o, int(s[0]), need) and can_pass(o, int(s[0]), b, gb, need):
			return true
	return false


## Gebiet, das ein Körper von need Zellen Höhe vom Standplatz (c, g) aus über Oberfläche und Etagen erreicht, höchstens limit Spalten.
## {"cols": {Vector2i: true} alle, "surface": {Vector2i: true} nur unter freiem Himmel, "closed": bool}
func region(c: Vector2i, g: int, need: int, limit: int) -> Dictionary:
	var cols := {c: true}
	var surface := {}
	if g == nav.ground[c.x + nav.w * c.y]:
		surface[c] = true
	var seen := {key(c, g): true}
	var q: Array = [[c, g]]
	var head := 0
	while head < q.size():
		var a: Vector2i = q[head][0]
		var ga := int(q[head][1])
		head += 1
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n := Vector2i(a.x + dx, a.y + dz)
				if not nav.in_bounds(n):
					continue
				for s in stands(n):
					var ng := int(s[0])
					var nk := key(n, ng)
					if seen.has(nk) or not can_pass(a, ga, n, ng, need):
						continue
					if dx != 0 and dz != 0 and (not _corner(Vector2i(n.x, a.y), a, ga, n, ng, need) or not _corner(Vector2i(a.x, n.y), a, ga, n, ng, need)):
						continue
					seen[nk] = true
					cols[n] = true
					if int(s[1]) == OPEN:
						surface[n] = true
					if cols.size() >= limit:
						return {"cols": cols, "surface": surface, "closed": false}
					q.append([n, ng])
	return {"cols": cols, "surface": surface, "closed": true}


# ── Suche ────────────────────────────────────────

func key(c: Vector2i, g: int) -> int:
	return (c.x + nav.w * c.y) * SHIFT + g


## A* über Oberfläche und Etagen. from/to: Spalte und Standhöhe; radius [m] in der Ebene; to_g < 0: jede Höhe zählt.
## stop_at_exit: auch der erste Standplatz unter freiem Himmel, der über eine Etage erreicht wird, gilt als Ziel (Ausgang).
## Rückgabe {"ok", "path": [Vector2i], "floors": PackedInt32Array, "code", "reason", "expansions", "exit": bool}
func search(from: Vector2i, from_g: int, to: Vector2i, to_g: int, radius: float, need: int, max_exp: int, stop_at_exit: bool = false, skip: Dictionary = {}) -> Dictionary:
	stats["searches"] = int(stats["searches"]) + 1
	var goal := Vector2((to.x + 0.5) * nav.cell, (to.y + 0.5) * nav.cell)
	var sk := key(from, from_g)
	var g_score := {sk: 0.0}
	var came := {}
	var hf: Array = [NavigationService.octile(from, to)]
	var hn: Array = [sk]
	var closed := {}
	var exp := 0
	while hn.size() > 0:
		var cur: int = NavigationService._pop(hf, hn)
		if closed.has(cur):
			continue
		closed[cur] = true
		exp += 1
		var ci := cur / SHIFT
		var cg := cur % SHIFT
		var cc := Vector2i(ci % nav.w, ci / nav.w)
		var at := cc == to
		if not at and radius > 0.0:
			at = Vector2((cc.x + 0.5) * nav.cell, (cc.y + 0.5) * nav.cell).distance_to(goal) <= radius
		if at and to_g >= 0 and absi(cg - to_g) > 1:
			at = false
		var out := false
		if not at and stop_at_exit and cur != sk and cg == nav.ground[ci] and not skip.has(ci):
			out = true
		if at or out:
			stats["expansions"] = int(stats["expansions"]) + exp
			var path: Array = []
			var fl := PackedInt32Array()
			var k := cur
			while k != sk:
				path.push_front(Vector2i((k / SHIFT) % nav.w, (k / SHIFT) / nav.w))
				fl.insert(0, k % SHIFT)
				k = came[k]
			return {"ok": true, "path": path, "floors": fl, "code": "ok", "reason": "", "expansions": exp, "exit": out, "end": cc}
		if exp >= max_exp:
			stats["expansions"] = int(stats["expansions"]) + exp
			return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": "search_limit", "reason": "Wegsuche unter Tage nach %d Knoten abgebrochen." % exp, "expansions": exp, "exit": false}
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var n := Vector2i(cc.x + dx, cc.y + dz)
				if not nav.in_bounds(n):
					continue
				var diag: bool = dx != 0 and dz != 0
				for s in stands(n):
					var ng := int(s[0])
					var nk := key(n, ng)
					if closed.has(nk) or not can_pass(cc, cg, n, ng, need):
						continue
					if diag and (not _corner(Vector2i(n.x, cc.y), cc, cg, n, ng, need) or not _corner(Vector2i(cc.x, n.y), cc, cg, n, ng, need)):
						continue
					var cost := (1.41421 if diag else 1.0) + nav.slope_cost * absi(ng - cg)
					if not nav.links.is_empty() and ng == nav.ground[n.x + nav.w * n.y]:
						cost += nav.link_cost(cc, n)
					if nav.water_cost > 0.0 and ng == nav.ground[n.x + nav.w * n.y]:
						cost += nav.water_cost * nav.world.water.depth_m(n.x + nav.w * n.y)
					var t: float = float(g_score[cur]) + cost
					if t < float(g_score.get(nk, INF)):
						g_score[nk] = t
						came[nk] = cur
						NavigationService._push(hf, hn, t + NavigationService.octile(n, to), nk)
	stats["expansions"] = int(stats["expansions"]) + exp
	return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": "unreachable", "reason": "Kein begehbarer Weg (Gang zu niedrig, Stufe zu hoch oder kein Durchgang).", "expansions": exp, "exit": false}


## Weg zwischen zwei Orten, von denen mindestens einer unter Tage liegt oder deren Oberflächenweg fehlt. Lange Strecken:
## erst durch den Gang ins Freie, dann die gewöhnliche Suche (Hierarchie) – und umgekehrt für ein Ziel unter Tage.
func find(from: Vector2i, from_g: int, to: Vector2i, to_g: int, radius: float, need: int) -> Dictionary:
	var from_top := from_g == nav.ground[from.x + nav.w * from.y]
	var to_top := to_g < 0 or to_g == nav.ground[to.x + nav.w * to.y]
	var near := NavigationService.octile(from, to) <= float(nav.local_search_cols)
	var r := {"ok": false, "path": [], "floors": PackedInt32Array(), "code": "unreachable", "reason": "Kein begehbarer Weg.", "expansions": 0}
	if near or (from_top and to_top):
		r = search(from, from_g, to, to_g if not to_top else -1 if radius > 0.0 else to_g, radius, need, nav.max_expansions)
		if r["ok"] or str(r["code"]) == "unreachable":
			return r
	var exp := int(r["expansions"])
	if not from_top:
		# hinaus: Ausgänge der Reihe nach versuchen
		var skip := {}
		for i in 3:
			var ex := search(from, from_g, to, -2, 0.0, need, nav.max_expansions, true, skip)
			exp += int(ex["expansions"])
			if not ex["ok"]:
				return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": str(ex["code"]), "reason": str(ex["reason"]), "expansions": exp}
			var end: Vector2i = ex["end"]
			var rest := nav.find_path(end, to, radius) if to_top else find(end, nav.ground[end.x + nav.w * end.y], to, to_g, radius, need)
			exp += int(rest["expansions"])
			if rest["ok"]:
				var fl: PackedInt32Array = ex["floors"]
				var f2: PackedInt32Array = rest.get("floors", PackedInt32Array())
				if f2.is_empty():
					f2 = surface_floors(rest["path"])
				fl.append_array(f2)
				return {"ok": true, "path": (ex["path"] as Array) + (rest["path"] as Array), "floors": fl, "code": "ok", "reason": "", "expansions": exp}
			skip[end.x + nav.w * end.y] = true
		return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": "unreachable", "reason": "Vom Ausgang des Gangs führt kein Weg weiter.", "expansions": exp}
	# hinein: vom Ziel rückwärts zu einem Eingang (Schrittregeln sind auf Karten mit Etagen umkehrbar), dann dorthin
	var skip2 := {}
	for j in 3:
		var back := search(to, to_g, from, -2, 0.0, need, nav.max_expansions, true, skip2)
		exp += int(back["expansions"])
		if not back["ok"]:
			return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": str(back["code"]), "reason": str(back["reason"]), "expansions": exp}
		var ent: Vector2i = back["end"]
		var a := nav.find_path(from, ent, 0.0)
		exp += int(a["expansions"])
		if a["ok"]:
			var path: Array = (a["path"] as Array).duplicate()
			var fl2 := surface_floors(path)
			var bp: Array = back["path"]
			var bf: PackedInt32Array = back["floors"]
			for q in range(bp.size() - 2, -1, -1):
				path.append(bp[q])
				fl2.append(bf[q])
			path.append(to)
			fl2.append(to_g)
			return {"ok": true, "path": path, "floors": fl2, "code": "ok", "reason": "", "expansions": exp}
		skip2[ent.x + nav.w * ent.y] = true
	return {"ok": false, "path": [], "floors": PackedInt32Array(), "code": "unreachable", "reason": "Zu den Eingängen des Gangs führt kein Weg.", "expansions": exp}


func surface_floors(path: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for p in path:
		out.append(nav.ground[(p as Vector2i).x + nav.w * (p as Vector2i).y])
	return out
