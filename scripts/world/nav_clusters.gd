class_name NavClusters
extends RefCounted
## Alpha 1.2 (AP6): hierarchische Wegsuche (HPA*) über dem Spaltenraster des NavigationService.
## Die Karte ist in Cluster zu cluster_cols × cluster_cols Spalten geteilt (Standard 16 = eine Spalte
## von Speicher-Chunks). An jeder Clustergrenze werden zusammenhängende Abschnitte, über die ein
## Schritt möglich ist, zu Portalen (Knotenpaar beidseits der Grenze, gerichtete Kanten je nach Stufe).
## Innerhalb eines Clusters verbinden lokale Dijkstra-Suchen die Portale (Kosten wie die feine Suche).
## Alles wird **bei Bedarf** gebaut und je Cluster zwischengespeichert; eine Geländeänderung verwirft
## nur die vier Grenzen des betroffenen Clusters und die Innenkanten der Nachbarn (keine weltweite
## Neuberechnung, Weltarchitektur §12). Ein Objekt je Körpergrößenklasse (NavigationService.size_class).
## Die Verfeinerung zum Spaltenweg geschieht mit lokaler A*-Suche je Abschnitt (NavigationService._astar).

const NO_NODE := -1
const N_START := -2
const N_GOAL := -3

var nav: NavigationService
var k: Dictionary           # Körpergrößenklasse (width_cols, clearance_cells, max_step_up_cells, …)
var C: int = 16
var cw: int = 0
var cd: int = 0

# Knoten (Portalseiten): Spalte, Cluster, lebendig, Grenze, Kanten über die Grenze [[Knoten, Kosten], …]
var n_col := PackedInt32Array()
var n_cluster := PackedInt32Array()
var n_alive := PackedByteArray()
var n_inter: Array = []
var free_ids: Array = []

var border_nodes := {}      # Grenzschlüssel -> Array[int] (nur gebaute Grenzen)
var cluster_nodes := {}     # Cluster -> Array[int] (Zwischenspeicher)
var intra := {}             # Cluster -> Dictionary Knoten -> Array [[Knoten, Kosten], …]
var fields := {}            # Cluster -> Felder für lokale Suchen samt Bitmuster der Schritte (Alpha 1.10, Plan B23)
var may_defer := false      # laufende Anfrage darf auf den nächsten Takt warten
var builds_left := 1 << 30  # neue Cluster, die in diesem Takt noch gebaut werden dürfen (nur mit may_defer)
var _fill := -1             # zuletzt für den Vorrat angesehener Cluster
var _dirty := {}            # Cluster -> Takt, in dem er zuletzt verworfen wurde
var _now := 0
var stats := {"border_builds": 0, "intra_builds": 0, "invalidations": 0, "nodes": 0}


func _init(p_nav: NavigationService, p_class: Dictionary, cluster_cols: int) -> void:
	nav = p_nav
	k = p_class
	C = maxi(4, cluster_cols)
	cw = ceili(float(nav.w) / C)
	cd = ceili(float(nav.d) / C)


func cluster_of(i: int) -> int:
	return (i % nav.w) / C + cw * ((i / nav.w) / C)


func cluster_rect(c: int) -> Rect2i:
	var cx := c % cw
	var cz := c / cw
	var x0 := cx * C
	var z0 := cz * C
	return Rect2i(x0, z0, mini(C, nav.w - x0), mini(C, nav.d - z0))


## Grenzschlüssel: senkrechte Grenze links von Cluster (cx, cz) = 2·c, waagrechte oberhalb = 2·c + 1.
func _borders_of(c: int) -> Array:
	var cx := c % cw
	var cz := c / cw
	var out: Array = []
	if cx > 0:
		out.append(2 * c)
	if cx + 1 < cw:
		out.append(2 * (c + 1))
	if cz > 0:
		out.append(2 * c + 1)
	if cz + 1 < cd:
		out.append(2 * (c + cw) + 1)
	return out


func _new_node(col: int) -> int:
	var id: int
	if free_ids.is_empty():
		id = n_col.size()
		n_col.append(col)
		n_cluster.append(cluster_of(col))
		n_alive.append(1)
		n_inter.append([])
	else:
		id = int(free_ids.pop_back())
		n_col[id] = col
		n_cluster[id] = cluster_of(col)
		n_alive[id] = 1
		n_inter[id] = []
	stats["nodes"] += 1
	return id


func _build_border(key: int) -> void:
	var c := key / 2
	var vertical := key % 2 == 0
	var r := cluster_rect(c)
	var ids: Array = []
	var n := r.size.y if vertical else r.size.x
	var run_s := 0
	var run_start := 0
	for t in n + 1:
		var s := 0
		var a := Vector2i.ZERO
		var b := Vector2i.ZERO
		if t < n:
			if vertical:
				a = Vector2i(r.position.x - 1, r.position.y + t)
				b = Vector2i(r.position.x, r.position.y + t)
			else:
				a = Vector2i(r.position.x + t, r.position.y - 1)
				b = Vector2i(r.position.x + t, r.position.y)
			if nav.walkable_k(a, k) and nav.walkable_k(b, k):
				if nav.step_ok_k(a, b, k):
					s |= 1
				if nav.step_ok_k(b, a, k):
					s |= 2
		# Alpha 1.18: Ein Abschnitt gehört nur zusammen, solange man auch längs der Grenze gehen kann. Liegt mitten darin eine zu hohe Stufe
		# (Rand einer Grube, Damm; für Räder jede Stufe), sind es zwei Durchgänge – sonst fehlte der eine und der Weg galt als versperrt.
		var cut := false
		if t < n and s != 0 and s == run_s:
			var o := Vector2i(0, -1) if vertical else Vector2i(-1, 0)
			cut = not (nav.step_ok_k(a + o, a, k) and nav.step_ok_k(a, a + o, k) and nav.step_ok_k(b + o, b, k) and nav.step_ok_k(b, b + o, k))
		if s != run_s or cut:
			if run_s != 0:
				var length := t - run_start
				var picks: Array = [run_start + length / 2] if length <= 6 else [run_start, t - 1]
				for p in picks:
					var pa := Vector2i(r.position.x - 1, r.position.y + int(p)) if vertical else Vector2i(r.position.x + int(p), r.position.y - 1)
					var pb := Vector2i(r.position.x, r.position.y + int(p)) if vertical else Vector2i(r.position.x + int(p), r.position.y)
					var ia := _new_node(pa.x + nav.w * pa.y)
					var ib := _new_node(pb.x + nav.w * pb.y)
					if run_s & 1:
						(n_inter[ia] as Array).append([ib, nav.step_cost_k(pa, pb, false, k)])
					if run_s & 2:
						(n_inter[ib] as Array).append([ia, nav.step_cost_k(pb, pa, false, k)])
					ids.append(ia)
					ids.append(ib)
			run_s = s
			run_start = t
	border_nodes[key] = ids
	stats["border_builds"] += 1


func _ensure_cluster(c: int) -> Array:
	if cluster_nodes.has(c):
		return cluster_nodes[c]
	var out: Array = []
	for key in _borders_of(c):
		if not border_nodes.has(key):
			_build_border(key)
		for id in border_nodes[key]:
			if n_cluster[int(id)] == c:
				out.append(int(id))
	cluster_nodes[c] = out
	return out


## Felder eines Clusters (Begehbarkeit, Standhöhe, Wasser, erlaubte Schritte), bis zur nächsten Änderung gemerkt.
func fields_of(c: int) -> Dictionary:
	if not fields.has(c):
		var r := cluster_rect(c)
		var f := nav.local_fields(r, k)
		f["mask"] = nav.step_mask(r, f, false, k)
		fields[c] = f
	return fields[c]


## Innenkanten eines Clusters: je Portal eine lokale Dijkstra-Suche im Cluster.
func _ensure_intra(c: int) -> Dictionary:
	if intra.has(c):
		return intra[c]
	builds_left -= 1
	var nodes := _ensure_cluster(c)
	var r := cluster_rect(c)
	var f := fields_of(c)
	var out := {}
	for id in nodes:
		var src := {local_of(r, n_col[id]): 0.0}
		var dist := nav.dijkstra_local(r, f, src, false, k, f["mask"])
		var edges: Array = []
		for m in nodes:
			if m == id:
				continue
			var dm := dist[local_of(r, n_col[m])]
			if dm < INF:
				edges.append([m, dm])
		out[id] = edges
	intra[c] = out
	stats["intra_builds"] += 1
	return out


## Einen fehlenden Cluster auf Vorrat bauen (alle fill_every Takte einer), damit lange Anfragen nicht alles auf einmal bauen müssen. Was sich in den
## letzten FILL_WAIT Takten geändert hat (Ufer bei steigendem Wasser), wartet; now = Takt.
const FILL_WAIT := 600

func fill_one(now: int) -> void:
	_now = now
	for i in mini(24, cw * cd):
		_fill = (_fill + 1) % (cw * cd)
		if not intra.has(_fill) and now - int(_dirty.get(_fill, -FILL_WAIT - 1)) > FILL_WAIT:
			_dirty.erase(_fill)
			_ensure_intra(_fill)
			return


## Geländeänderung in Spalte col_i: nur die Grenzen dieses Clusters neu, Innenkanten des Clusters und
## seiner Nachbarn verwerfen. Liegt die Spalte am Rand, ist auch der Nachbar über die Grenze betroffen –
## das deckt das Verwerfen der gemeinsamen Grenze ab. Breite Klassen (Fußabdruck) wirken eine Spalte
## nach links/oben zurück; deshalb werden auch die Cluster der Spalten (x−1, z), (x, z−1) erfasst.
func invalidate_col(col_i: int) -> void:
	var x := col_i % nav.w
	var z := col_i / nav.w
	var cs := {}
	for dz in [-1, 0]:
		for dx in [-1, 0]:
			var xx: int = x + dx
			var zz: int = z + dz
			if xx >= 0 and zz >= 0:
				cs[cluster_of(xx + nav.w * zz)] = true
	for c in cs:
		invalidate_cluster(int(c))


func invalidate_cluster(c: int) -> void:
	stats["invalidations"] += 1
	var touched := {c: true}
	for key in _borders_of(c):
		if border_nodes.has(key):
			for id in border_nodes[key]:
				var i := int(id)
				touched[n_cluster[i]] = true
				n_alive[i] = 0
				n_inter[i] = []
				free_ids.append(i)
				stats["nodes"] -= 1
			border_nodes.erase(key)
	var cx := c % cw
	var cz := c / cw
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if absi(dx) + absi(dz) <= 1 and cx + dx >= 0 and cz + dz >= 0 and cx + dx < cw and cz + dz < cd:
				touched[c + dx + cw * dz] = true
	for t in touched:
		cluster_nodes.erase(t)
		intra.erase(t)
		fields.erase(t)
		_dirty[t] = _now


## Abstrakte Suche. Liefert {"ok", "chain": [Knoten…], "expansions", "code"}.
## start_dist: Kosten vom Start zu jeder Spalte des Startclusters (lokal), goal_dist: Kosten jeder Spalte
## des Zielclusters zum Ziel (lokal, rückwärts).
func search(from_i: int, to: Vector2i, radius_cols: float, start_dist: PackedFloat64Array, goal_dist: PackedFloat64Array, max_exp: int) -> Dictionary:
	var sc := cluster_of(from_i)
	var gc := cluster_of(to.x + nav.w * to.y)
	var rs := cluster_rect(sc)
	var rg := cluster_rect(gc)
	var g := {N_START: 0.0}
	var came := {}
	var hf: Array = [0.0]
	var hn: Array = [N_START]
	var closed := {}
	var exp := 0
	while hn.size() > 0:
		var cur: int = NavigationService._pop(hf, hn)
		if closed.has(cur):
			continue
		closed[cur] = true
		if cur == N_GOAL:
			var chain: Array = []
			var p: int = came[N_GOAL]
			while p != N_START:
				chain.push_front(p)
				p = came[p]
			return {"ok": true, "chain": chain, "expansions": exp, "code": "ok"}
		exp += 1
		if exp > max_exp:
			return {"ok": false, "chain": [], "expansions": exp, "code": "search_limit"}
		var gcur: float = g[cur]
		var cand: Array = []
		if cur == N_START:
			for m in _ensure_cluster(sc):
				var dm := start_dist[local_of(rs, n_col[m])]
				if dm < INF:
					cand.append([m, dm])
			if sc == gc:
				var dd := goal_dist[local_of(rg, from_i)]
				if dd < INF:
					cand.append([N_GOAL, dd])
		else:
			var c := n_cluster[cur]
			if may_defer and builds_left <= 0 and not intra.has(c):
				return {"ok": false, "chain": [], "expansions": exp, "code": "busy"}
			var ie: Dictionary = _ensure_intra(c)
			cand.append_array(ie.get(cur, []))
			cand.append_array(n_inter[cur])
			if c == gc:
				var dg := goal_dist[local_of(rg, n_col[cur])]
				if dg < INF:
					cand.append([N_GOAL, dg])
		for e in cand:
			var m: int = int(e[0])
			if closed.has(m):
				continue
			var t: float = gcur + float(e[1])
			if t < float(g.get(m, INF)):
				g[m] = t
				came[m] = cur
				var hh := 0.0
				if m != N_GOAL:
					var mc := n_col[m]
					hh = maxf(0.0, NavigationService.octile(Vector2i(mc % nav.w, mc / nav.w), to) - radius_cols)
				NavigationService._push(hf, hn, t + hh, m)
	return {"ok": false, "chain": [], "expansions": exp, "code": "unreachable"}


func local_of(r: Rect2i, col_i: int) -> int:
	return (col_i % nav.w - r.position.x) + r.size.x * (col_i / nav.w - r.position.y)
