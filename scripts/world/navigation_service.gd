class_name NavigationService
extends RefCounted
## Navigation auf dem Voxelgelände: Raster-A* über Terrainspalten (64 × 64).
## Entscheidung (docs/life_simulation.md): Godots NavigationMesh müsste nach jeder Terrainänderung
## neu gebacken werden und kennt die Voxeldaten nicht. Ein Spaltenraster passt 1:1 zur Welt
## (eine Oberfläche je Spalte), lässt sich spaltenweise aktualisieren und ist deterministisch.
## Begehbar: im Feld, nicht vom Baum belegt, Kopffreiheit, Wassertiefe ≤ Grenzwert.
## Schritt zwischen Spalten: höchstens max_step_up_cells hinauf, max_drop_cells hinab.
## 8er-Nachbarschaft; Diagonalen nur, wenn beide Orthogonalen passierbar (keine Eckenabkürzung).
## Begrenzung: höchstens max_expansions Knoten je Suche, höchstens max_path_requests_per_tick Suchen je Takt.
##
## Alpha 1.2 (AP6): **hierarchische Wegsuche** für große bzw. gestreamte Karten (NavClusters, HPA*):
## Cluster aus Spalten (Standard 16 × 16 = eine Spalte von Speicher-Chunks), Portale an den
## Clustergrenzen, lokale Suchen im Cluster, Verfeinerung zum Spaltenweg. Kurze Wege (≤ local_search_cols)
## sucht weiter die feine Suche; reicht ihr Knotenlimit nicht, übernimmt die hierarchische Suche.
## Wegkosten: Grundschritt (1 bzw. √2) + slope_cost × Stufenhöhe + water_cost_per_m × Wassertiefe des Ziels.
## Körpergrößenklassen (klein, mittel, groß; Breite, Kopffreiheit, Stufen, Wassertiefe) sind vorbereitet;
## die Wesen benutzen „mittel“ = Werte aus `locomotion` (unverändert). Geländeänderungen verwerfen nur
## den betroffenen Cluster und die Innenkanten der Nachbarn (Weltarchitektur §12).
## Karten unterhalb `hierarchical.min_columns` ohne Streaming (Karte „Lichtung“) benutzen unverändert die
## alte feine Suche ohne Wasserkosten (bitgleich zu Alpha 1.1, Plan E3).
##
## Alpha 1.4 (AP7): **symmetrische Diagonalregel** auf großen Karten (`hierarchical.symmetric_diag`, Übernahme O13
## aus Alpha 1.2): ein diagonaler Schritt a → b braucht begehbare Ecken, die von a aus UND zu b hin begehbar sind.
## Vorher prüfte die Regel die Ecken nur vom Ausgangspunkt aus; an Hangecken entstanden so Einbahn-Diagonalen
## (hin ja, zurück nein). Lichtung: unverändert. Geländeänderungen (Graben, Bauen, Rutschen, Einsturz) ändern die
## Standhöhe der Spalte sofort; ein Wesen, dessen nächster Schritt dadurch unmöglich wird, plant neu (MoveToAction).
## **Eine Oberfläche je Spalte (Plan 1.4, E13):** Gänge unter einer Decke (Tunnel) sind für keinen Körper begehbar;
## Treppen sind Folgen von Stufen mit höchstens max_step_up Blöcken. Mehrstöckige Wege kommen mit der Leiter (1.8).
## **Seit Alpha 1.15 (Plan V20): Etagen** – Spalten mit Luft unter einer Decke haben zusätzliche Standhöhen (NavDecks). Gesucht wird
## darüber nur, wenn Start oder Ziel unter Tage liegen oder die Oberfläche keinen Weg hat (find_path_at); ohne Gänge unverändert.

var world: VoxelWorld
var w: int
var d: int
var cell: float
var ground := PackedInt32Array()
var blocked := PackedByteArray()
var max_up: int = 1
var max_drop: int = 2
var max_drop_base: int = 2   # AP12 (E22): Wert aus `locomotion`; hierarchisch ggf. auf max_up begrenzt
var max_water: float = 0.25
var max_expansions: int = 2500
var budget_max: int = 4
var budget: int = 4
var version: int = 0
var stats := {"requests": 0, "found": 0, "failed": 0, "expansions": 0, "column_updates": 0,
	"hier_requests": 0, "hier_found": 0, "abstract_expansions": 0}

const HIER_DEFAULTS := {"mode": "auto", "min_columns": 16384, "cluster_cols": 16, "local_search_cols": 24,
	"max_abstract_expansions": 6000, "slope_cost": 0.5, "water_cost_per_m": 4.0, "symmetric_drop": true, "symmetric_diag": true,
	"local_max_expansions": 900, "cluster_builds_per_tick": 8, "fill_every_ticks": 4}
## Körpergrößenklassen (vorbereitet, Weltarchitektur §12). „mittel“ übernimmt die Werte aus `locomotion`.
const SIZE_CLASS_DEFAULTS := {
	"klein": {"width_cols": 1, "clearance_cells": 1, "max_step_up_cells": 1, "max_drop_cells": 2, "max_water_depth_m": 0.1},
	"mittel": {"width_cols": 1, "clearance_cells": 2},
	"groß": {"width_cols": 2, "clearance_cells": 4, "max_step_up_cells": 1, "max_drop_cells": 2, "max_water_depth_m": 0.5},
	# Alpha 1.18 (M3): was auf Rädern rollt, steigt keine Stufe; hinauf kommt es nur über eine Rampe (Verbindung der Art „rampe“)
	"wagen": {"width_cols": 1, "clearance_cells": 2, "max_step_up_cells": 0, "max_drop_cells": 0, "max_water_depth_m": 0.1, "wheels": true}}

var hierarchical: bool = false
var hcfg: Dictionary = {}
var slope_cost: float = 0.5
var water_cost: float = 0.0
var local_search_cols: int = 24
var local_max: int = 900          # Alpha 1.10 (Plan B23): Knotenlimit der feinen Suche auf großen Karten; reicht es nicht, übernimmt die hierarchische
var builds_per_tick: int = 8          # höchstens so viele neue Cluster je Takt für laufende Anfragen, der Rest folgt im nächsten Takt („busy“)
var fill_every: int = 4          # alle so viele Takte wird ein fehlender Cluster auf Vorrat gebaut (0 = nie)
var _fill_t: int = 0
var max_abstract: int = 6000
var cluster_cols: int = 16
var size_classes: Dictionary = {}
var symmetric_diag: bool = false   # AP7: Ecken einer Diagonale auch zum Ziel hin prüfen (nur hierarchisch)
var hier: Dictionary = {}   # Klasse -> NavClusters (bei Bedarf)
var decks: NavDecks = null   # Alpha 1.15: Etagen (Stollen, Tunnel); leer, solange niemand unter Tage gräbt


func setup(p_world: VoxelWorld, life_cfg: Dictionary, blocked_cols: Dictionary) -> void:
	world = p_world
	w = world.data.size.x
	d = world.data.size.z
	cell = world.data.cell_size
	var lc: Dictionary = life_cfg.get("locomotion", {})
	var nc: Dictionary = life_cfg.get("navigation", {})
	max_up = int(lc.get("max_step_up_cells", 1))
	max_drop = int(lc.get("max_drop_cells", 2))
	max_drop_base = max_drop
	max_water = float(lc.get("max_water_depth_m", 0.25))
	max_expansions = int(nc.get("max_expansions", 2500))
	budget_max = int(nc.get("max_path_requests_per_tick", 4))
	ground.resize(w * d)
	blocked.resize(w * d)
	blocked.fill(0)
	for c in blocked_cols:
		if in_bounds(c):
			blocked[c.x + w * c.y] = 1
	for z in d:
		for x in w:
			ground[x + w * z] = world.data.column_top(x, z, world.palette.solid)
	decks = NavDecks.new(self)
	# Alpha 1.2 (AP6): hierarchische Suche und Körpergrößenklassen
	hcfg = HIER_DEFAULTS.duplicate()
	var hc: Dictionary = nc.get("hierarchical", {})
	for key in hc:
		hcfg[key] = hc[key]
	size_classes.clear()
	var scc: Dictionary = nc.get("size_classes", {})
	for cname in SIZE_CLASS_DEFAULTS:
		var kd: Dictionary = (SIZE_CLASS_DEFAULTS[cname] as Dictionary).duplicate()
		if cname == "mittel":
			kd["max_step_up_cells"] = max_up
			kd["max_drop_cells"] = max_drop
			kd["max_water_depth_m"] = max_water
		var over: Dictionary = scc.get(cname, {})
		for key in over:
			kd[key] = over[key]
		kd["name"] = cname
		size_classes[cname] = kd
	var mode := str(hcfg["mode"])
	var on := (world.streamer != null or w * d >= int(hcfg["min_columns"])) if mode == "auto" else mode == "an"
	set_hierarchical(on)


## Schaltet die hierarchische Suche (und mit ihr die Wasserkosten) ein oder aus; verwirft alle Cluster.
## cluster_cols < 0: Wert aus der Konfiguration. Für Tests auch auf kleinen Karten nutzbar.
func set_hierarchical(on: bool, p_cluster_cols: int = -1) -> void:
	hierarchical = on
	cluster_cols = int(hcfg.get("cluster_cols", 16)) if p_cluster_cols < 0 else p_cluster_cols
	local_search_cols = int(hcfg.get("local_search_cols", 24))
	local_max = int(hcfg.get("local_max_expansions", 900))
	builds_per_tick = int(hcfg.get("cluster_builds_per_tick", 8))
	fill_every = int(hcfg.get("fill_every_ticks", 4))
	max_abstract = int(hcfg.get("max_abstract_expansions", 6000))
	slope_cost = float(hcfg.get("slope_cost", 0.5))
	water_cost = float(hcfg.get("water_cost_per_m", 4.0)) if on else 0.0
	# AP12 (E22): Auf großen Karten planen Wesen keinen Abstieg, den sie nicht wieder hinaufkommen
	# (sonst Einbahn-Fallen in Bachbetten und an steilen Hängen). Lichtung: unverändert (E3).
	max_drop = mini(max_drop_base, max_up) if on and bool(hcfg.get("symmetric_drop", true)) else max_drop_base
	symmetric_diag = on and bool(hcfg.get("symmetric_diag", true))
	if size_classes.has("mittel"):
		(size_classes["mittel"] as Dictionary)["max_drop_cells"] = max_drop
	for cname in size_classes:
		var kd: Dictionary = size_classes[cname]
		if not kd.has("drop_base"):
			kd["drop_base"] = int(kd["max_drop_cells"])
		if cname != "mittel":
			kd["max_drop_cells"] = mini(int(kd["drop_base"]), int(kd["max_step_up_cells"])) if on and bool(hcfg.get("symmetric_drop", true)) else int(kd["drop_base"])
	hier.clear()


## Alle Cluster verwerfen (z. B. nachdem Tests `ground` oder Wasser direkt gesetzt haben).
func invalidate_all() -> void:
	hier.clear()


func _hier(cname: String) -> NavClusters:
	if not hier.has(cname):
		hier[cname] = NavClusters.new(self, size_classes[cname], cluster_cols)
	return hier[cname]


## Wasser hat sich in diesen Spalten (Index x + w·z) geändert: betroffene Cluster verwerfen (für AP7).
func on_water_changed(cols: Array) -> void:
	invalidate_cols(cols)


## Zwischenspeicher der Cluster dieser Spalten (Index x + w·z) verwerfen, sonst nichts.
func invalidate_cols(cols: Array) -> void:
	for cname in hier:
		var hc: NavClusters = hier[cname]
		for i in cols:
			hc.invalidate_col(int(i))


## Nur die geänderte Spalte neu berechnen (keine Neuberechnung der ganzen Welt).
func on_terrain_changed(c: Vector3i) -> void:
	if c.x < 0 or c.z < 0 or c.x >= w or c.z >= d:
		return
	ground[c.x + w * c.z] = world.data.column_top(c.x, c.z, world.palette.solid)
	if decks != null:
		decks.on_changed(c)   # Alpha 1.15
	version += 1
	stats["column_updates"] += 1
	for cname in hier:
		(hier[cname] as NavClusters).invalidate_col(c.x + w * c.z)


func begin_tick() -> void:
	budget = budget_max
	if not hierarchical:
		return
	var hc := _hier("mittel")
	hc.builds_left = builds_per_tick
	_fill_t += 1
	if fill_every > 0 and _fill_t % fill_every == 0:
		hc.fill_one(_fill_t)


func take_request_budget() -> bool:
	if budget <= 0:
		return false
	budget -= 1
	return true


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < d


func world_to_col(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / cell), floori(p.z / cell))


func ground_y(c: Vector2i) -> float:
	return ground[c.x + w * c.y] * cell


## Alpha 1.15: Standhöhe [m] eines Körpers in Höhe y in Spalte c – unter Tage der Boden des Gangs, sonst die Oberfläche.
func stand_y(c: Vector2i, y: float) -> float:
	if decks == null or decks.floors.is_empty():
		return ground_y(c)
	return float(decks.floor_at(c, y)) * cell


## Alpha 1.15: Ablage- oder Standpunkt w neben einem Körper bei from: auf dessen Boden (im Gang: auf dem Boden des Gangs). Liegt an der
## Stelle eine Wand, zählt der eigene Platz. Ohne Gänge gilt wie bisher die Oberfläche der Spalte.
func near_ground(w_pos: Vector3, from: Vector3) -> Vector3:
	var c := world_to_col(w_pos)
	if not in_bounds(c):
		return Vector3(w_pos.x, from.y, w_pos.z)
	if decks == null or decks.floors.is_empty():
		return Vector3(w_pos.x, ground_y(c), w_pos.z)
	var y := float(decks.floor_at(c, from.y)) * cell
	if absf(y - from.y) > (float(max_up) + 0.05) * cell:
		return from
	return Vector3(w_pos.x, y, w_pos.z)


## Alpha 1.15: Bodenhöhe nach einem kleinen Schritt von c0 (Höhe y0) in die Nachbarspalte c1; NAN = kein Durchgang. need: Körperhöhe in
## Zellen. Ohne Gänge die Regel der Oberfläche (begehbar und Stufe erlaubt).
func step_y(c0: Vector2i, y0: float, c1: Vector2i, need: int) -> float:
	if not in_bounds(c1):
		return NAN
	if decks == null or decks.floors.is_empty():
		return ground_y(c1) if is_walkable(c1) and can_step(c0, c1) else NAN
	var g0 := decks.floor_at(c0, y0)
	var best := NAN
	for s in decks.stands(c1):
		if decks.can_pass(c0, g0, c1, int(s[0]), need):
			var y := float(int(s[0])) * cell
			if is_nan(best) or absf(y - y0) < absf(best - y0):
				best = y
	return best


## Alpha 1.15: Steht ein Körper in Höhe y in Spalte c unter einer Decke?
func under_roof(c: Vector2i, y: float) -> bool:
	return decks != null and not decks.floors.is_empty() and decks.floor_at(c, y) != ground[c.x + w * c.y]


func col_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * cell, ground_y(c), (c.y + 0.5) * cell)


func water_depth(c: Vector2i) -> float:
	return world.water.depth_m(c.x + w * c.y)


func is_walkable(c: Vector2i) -> bool:
	if not in_bounds(c):
		return false
	var i := c.x + w * c.y
	if blocked[i] == 1:
		return false
	var g := ground[i]
	if g <= 0 or g >= world.data.size.y - 2:
		return false
	return world.water.depth_m(i) <= max_water


func why_not_walkable(c: Vector2i) -> String:
	if not in_bounds(c):
		return "außerhalb der Welt"
	var i := c.x + w * c.y
	if blocked[i] == 1:
		return "vom Lebensbaum belegt"
	if world.water.depth_m(i) > max_water:
		return "Wasser %.2f m tief" % world.water.depth_m(i)
	return "keine Standfläche/Kopffreiheit"


func can_step(a: Vector2i, b: Vector2i) -> bool:
	var dh := ground[b.x + w * b.y] - ground[a.x + w * a.y]
	if dh <= max_up and -dh <= max_drop:
		return true
	return not links.is_empty() and has_link(a, b)


# ── Alpha 1.8 (D16): Leitern als senkrechte Wege zwischen benachbarten Spalten ──
## links[i_von][i_nach] = {"ladder": Verbund-ID, "dh_cells": Höhenunterschied}. Ohne Leitern leer – dann ist die
## Wegsuche genau wie bisher (Gleichheitsnachweis „Lichtung“).
var links: Dictionary = {}
## Alpha 1.10 (Plan B20): Spalten in Flammen → Zusatzkosten je Schritt; Wege führen darum herum, solange es einen Umweg gibt. Vom FireSystem gesetzt,
## leer ohne Feuer. Nur in der feinen Suche (die gemerkten Wegkosten großer Karten bleiben, wie sie sind).
var hot: Dictionary = {}


func has_link(a: Vector2i, b: Vector2i) -> bool:
	var la: Dictionary = links.get(a.x + w * a.y, {})
	return la.has(b.x + w * b.y)


## Alpha 1.18: Eintrag der Verbindung a → b ({} = keine). kind: "leiter" (klettern), "rampe" (gehen und rollen), "lift" (fahren).
func link_of(a: Vector2i, b: Vector2i) -> Dictionary:
	return (links.get(a.x + w * a.y, {}) as Dictionary).get(b.x + w * b.y, {})


## Darf die Klasse diese Verbindung benutzen? Räder nur Rampen; breite Körper keine.
func link_ok_k(a: Vector2i, b: Vector2i, k: Dictionary) -> bool:
	if int(k["width_cols"]) > 1:
		return false
	var e := link_of(a, b)
	return not e.is_empty() and (not bool(k.get("wheels", false)) or str(e.get("kind", "leiter")) == "rampe")


func add_link(a: Vector2i, b: Vector2i, ladder_id: int, kind: String = "leiter") -> void:
	var ia := a.x + w * a.y
	var ib := b.x + w * b.y
	var dh := absi(ground[ib] - ground[ia])
	for pair in [[ia, ib], [ib, ia]]:
		var m: Dictionary = links.get(pair[0], {})
		m[pair[1]] = {"ladder": ladder_id, "dh_cells": dh}
		if kind != "leiter":
			m[pair[1]]["kind"] = kind
		links[pair[0]] = m
	version += 1
	invalidate_cols([ia, ib])


func remove_links_of(ladder_id: int) -> Array:
	var cols: Array = []
	for ia in links.keys():
		var m: Dictionary = links[ia]
		for ib in m.keys():
			if int(m[ib]["ladder"]) == ladder_id:
				m.erase(ib)
				cols.append(int(ia))
		if m.is_empty():
			links.erase(ia)
	if not cols.is_empty():
		version += 1
		invalidate_cols(cols)
	return cols


## Zusatzkosten eines Leiterschritts (Klettern ist langsamer als Gehen): Höhe × ladder_cost_per_cell.
func link_cost(a: Vector2i, b: Vector2i) -> float:
	var la: Dictionary = links.get(a.x + w * a.y, {})
	var e: Dictionary = la.get(b.x + w * b.y, {})
	return float(e.get("dh_cells", 0)) * (ladder_cost_per_cell if str(e.get("kind", "leiter")) != "rampe" else 0.0) if not e.is_empty() else 0.0


var ladder_cost_per_cell: float = 1.5


## Diagonaler Schritt a → b („mittel“): beide Ecken begehbar und von a aus erreichbar; mit symmetric_diag
## zusätzlich von beiden Ecken aus b erreichbar (dann ist die Diagonale genau dann erlaubt, wenn b → a es ist).
func diag_ok(a: Vector2i, b: Vector2i) -> bool:
	var o1 := Vector2i(b.x, a.y)
	var o2 := Vector2i(a.x, b.y)
	if not is_walkable(o1) or not is_walkable(o2) or not can_step(a, o1) or not can_step(a, o2):
		return false
	return not symmetric_diag or (can_step(o1, b) and can_step(o2, b))


## Wegsuche. Ziel erreicht, wenn Spalte == to oder (radius > 0) Abstand der Spaltenmitten ≤ radius.
## Ist das Ziel selbst nicht begehbar, reicht eine angrenzende Spalte. size_class: Körpergrößenklasse.
## Ergebnis {"ok", "path": [Vector2i…] ohne Startspalte, "code", "reason", "expansions"}.
## may_defer (Alpha 1.10, Plan B23): Fehlen auf einer großen Karte noch viele Cluster, bricht die Suche mit code „busy“ ab und baut im nächsten Takt weiter,
## statt das Spiel für eine Sekunde anzuhalten.
func find_path(from: Vector2i, to: Vector2i, arrive_radius_m: float = 0.0, size_class: String = "mittel", may_defer: bool = false) -> Dictionary:
	if not hierarchical and size_class == "mittel":
		return _find_path_flat(from, to, arrive_radius_m)
	return _find_path_h(from, to, arrive_radius_m, size_class, may_defer)


## Alpha 1.15: Wegsuche zwischen zwei Orten mit Höhe. Ohne Gänge genau find_path. Mit Gängen: liegt Start oder Ziel unter
## Tage oder hat die Oberfläche keinen Weg, wird über die Etagen gesucht (NavDecks). need: Körperhöhe in Zellen.
## Ergebnis wie find_path, dazu "floors": Standhöhe [Zellen] je Wegpunkt (leer = alles Oberfläche).
func find_path_at(from: Vector3, to: Vector3, arrive_radius_m: float, need: int, may_defer: bool = false) -> Dictionary:
	var fc := world_to_col(from)
	var tc := world_to_col(to)
	if decks == null or decks.floors.is_empty() or not in_bounds(fc) or not in_bounds(tc):
		return find_path(fc, tc, arrive_radius_m, "mittel", may_defer)
	var fg := decks.floor_at(fc, from.y)
	var tg := decks.floor_at(tc, to.y)
	var t_top := ground[tc.x + w * tc.y]
	if tg != t_top and absf(float(tg) * cell - to.y) > 0.6:
		tg = t_top   # Zielhöhe passt zu keinem Gang: gemeint ist die Oberfläche
	if fg == ground[fc.x + w * fc.y] and tg == t_top and not decks.between(fc, tc):
		var r := find_path(fc, tc, arrive_radius_m, "mittel", may_defer)
		if r["ok"] or str(r["code"]) == "busy":
			return r
		var q0 := decks.find(fc, fg, tc, tg, maxf(arrive_radius_m, cell * 1.5) if not is_walkable(tc) else arrive_radius_m, need)
		return q0 if q0["ok"] else r   # auch unter Tage kein Weg: der Grund der Oberflächensuche
	var rd := arrive_radius_m
	if tg == t_top and not is_walkable(tc):
		rd = maxf(rd, cell * 1.5)
	stats["requests"] += 1
	var q := decks.find(fc, fg, tc, tg, rd, need)
	stats["expansions"] += int(q["expansions"])
	stats["found" if q["ok"] else "failed"] += 1
	return q


## Feine A*-Suche über alle Spalten wie bis Alpha 1.1 (Karte „Lichtung“, gleiche Wege). Alpha 1.10 (Plan B23): Begehbarkeit wird je Spalte
## nur einmal geprüft, sonst gleiche Regeln in gleicher Reihenfolge.
func _find_path_flat(from: Vector2i, to: Vector2i, arrive_radius_m: float = 0.0) -> Dictionary:
	stats["requests"] += 1
	if not in_bounds(from) or not in_bounds(to):
		return _fail("out_of_world", "Start oder Ziel außerhalb der Welt.", 0)
	var radius := arrive_radius_m
	if not is_walkable(to):
		radius = maxf(radius, cell * 1.5)
	var goal_center := Vector2((to.x + 0.5) * cell, (to.y + 0.5) * cell)
	var start_i := from.x + w * from.y
	var to_i := to.x + w * to.y
	var g_score := {start_i: 0.0}
	var came := {}
	var heap_f: Array = [_h(from, to)]
	var heap_n: Array = [start_i]
	var closed := {}
	var walk := {}          # Spalte -> begehbar (0/1), nur für diese Suche
	var expansions := 0
	var gr := ground
	var ww := w
	var dd := d
	var up := max_up
	var drop := max_drop
	var linked := not links.is_empty()
	var fire := not hot.is_empty()
	var tx := to.x
	var tz := to.y
	while heap_n.size() > 0:
		var cur: int = _pop(heap_f, heap_n)
		if closed.has(cur):
			continue
		closed[cur] = true
		expansions += 1
		var cx := cur % ww
		var cz := cur / ww
		var reached := cur == to_i
		if not reached and radius > 0.0:
			reached = Vector2((cx + 0.5) * cell, (cz + 0.5) * cell).distance_to(goal_center) <= radius
		if reached:
			stats["found"] += 1
			stats["expansions"] += expansions
			return {"ok": true, "path": _rebuild(came, cur, start_i), "code": "ok", "reason": "", "expansions": expansions}
		if expansions >= max_expansions:
			return _fail("search_limit", "Wegsuche nach %d Knoten abgebrochen (Ziel zu weit oder unerreichbar)." % expansions, expansions)
		var hcur := gr[cur]
		var gcur: float = g_score[cur]
		for q in 8:
			var nx: int = cx + _DX[q]
			var nz: int = cz + _DZ[q]
			if nx < 0 or nz < 0 or nx >= ww or nz >= dd:
				continue
			var ni := nx + ww * nz
			if closed.has(ni):
				continue
			var ok: int = walk.get(ni, -1)
			if ok < 0:
				ok = int(is_walkable(Vector2i(nx, nz)))
				walk[ni] = ok
			if ok == 0:
				continue
			var dh := gr[ni] - hcur
			if (dh > up or -dh > drop) and not (linked and _link_i(cur, ni)):
				continue
			var step_cost := 1.0
			if nx != cx and nz != cz:
				var o1 := nx + ww * cz
				var o2 := cx + ww * nz
				var k1: int = walk.get(o1, -1)
				if k1 < 0:
					k1 = int(is_walkable(Vector2i(nx, cz)))
					walk[o1] = k1
				if k1 == 0:
					continue
				var k2: int = walk.get(o2, -1)
				if k2 < 0:
					k2 = int(is_walkable(Vector2i(cx, nz)))
					walk[o2] = k2
				if k2 == 0:
					continue
				var d1 := gr[o1] - hcur
				var d2 := gr[o2] - hcur
				if ((d1 > up or -d1 > drop) and not (linked and _link_i(cur, o1))) or ((d2 > up or -d2 > drop) and not (linked and _link_i(cur, o2))):
					continue
				if symmetric_diag:
					var e1 := gr[ni] - gr[o1]
					var e2 := gr[ni] - gr[o2]
					if ((e1 > up or -e1 > drop) and not (linked and _link_i(o1, ni))) or ((e2 > up or -e2 > drop) and not (linked and _link_i(o2, ni))):
						continue
				step_cost = 1.41421
			step_cost += 0.5 * absi(dh)
			if linked:
				step_cost += link_cost(Vector2i(cx, cz), Vector2i(nx, nz))
			if fire:
				step_cost += float(hot.get(ni, 0.0))
			var tentative: float = gcur + step_cost
			if tentative < float(g_score.get(ni, INF)):
				g_score[ni] = tentative
				came[ni] = cur
				var hx := absi(nx - tx)
				var hz := absi(nz - tz)
				_push(heap_f, heap_n, tentative + (float(maxi(hx, hz)) + 0.41421 * float(mini(hx, hz))), ni)
	return _fail("unreachable", "Kein begehbarer Weg zum Ziel (Hindernisse, Wasser, Stufen > %d Zelle)." % max_up, expansions)


## Leiter, Rampe oder Fahrstuhl von Spalte a nach b (Index)? Räder nur Rampen (wie link_ok_k).
func _link_i(a: int, b: int, wheels: bool = false) -> bool:
	var la: Dictionary = links.get(a, {})
	return la.has(b) and (not wheels or str((la[b] as Dictionary).get("kind", "leiter")) == "rampe")


# ── Alpha 1.2 (AP6): Klassen, Wegkosten, lokale und hierarchische Suche ───────────

static func octile(a: Vector2i, b: Vector2i) -> float:
	var dx := absi(a.x - b.x)
	var dz := absi(a.y - b.y)
	return float(maxi(dx, dz)) + 0.41421 * float(mini(dx, dz))


## Standhöhe einer Klasse in Spalte c (Fußabdruck width × width ab c): höchster Boden darunter.
func foot_ground(c: Vector2i, k: Dictionary) -> int:
	var wc := int(k["width_cols"])
	if wc <= 1:
		return ground[c.x + w * c.y]
	var top := -1
	for dz in wc:
		for dx in wc:
			top = maxi(top, ground[(c.x + dx) + w * (c.y + dz)])
	return top


## Begehbar für eine Klasse: ganzer Fußabdruck in der Welt, nicht belegt, Kopffreiheit, Wasser nicht zu
## tief, Boden im Fußabdruck höchstens eine Stufe uneben. „mittel“ = is_walkable.
func walkable_k(c: Vector2i, k: Dictionary) -> bool:
	var wc := int(k["width_cols"])
	if c.x < 0 or c.y < 0 or c.x + wc > w or c.y + wc > d:
		return false
	var top_lim := world.data.size.y - int(k["clearance_cells"])
	var maxw := float(k["max_water_depth_m"])
	var lo := 1 << 30
	var hi := -1
	for dz in wc:
		for dx in wc:
			var i := (c.x + dx) + w * (c.y + dz)
			if blocked[i] == 1:
				return false
			var g := ground[i]
			if g <= 0 or g >= top_lim:
				return false
			if world.water.depth_m(i) > maxw:
				return false
			lo = mini(lo, g)
			hi = maxi(hi, g)
	return hi - lo <= int(k["max_step_up_cells"])


func step_ok_k(a: Vector2i, b: Vector2i, k: Dictionary) -> bool:
	var dh := foot_ground(b, k) - foot_ground(a, k)
	if dh <= int(k["max_step_up_cells"]) and -dh <= int(k["max_drop_cells"]):
		return true
	return not links.is_empty() and link_ok_k(a, b, k)


## Kosten eines Schritts a → b: Grundschritt + Steigung + Wasser (nur bei hierarchischer Suche).
func step_cost_k(a: Vector2i, b: Vector2i, diag: bool, k: Dictionary) -> float:
	var c := 1.41421 if diag else 1.0
	c += slope_cost * absi(foot_ground(b, k) - foot_ground(a, k))
	if not links.is_empty():
		c += link_cost(a, b)
	if water_cost > 0.0:
		c += water_cost * world.water.depth_m(b.x + w * b.y)
	return c


## Kosten eines fertigen Wegs (Tests, Messung).
func path_cost(from: Vector2i, path: Array, size_class: String = "mittel") -> float:
	var k: Dictionary = size_classes[size_class]
	var prev := from
	var s := 0.0
	for p in path:
		var c: Vector2i = p
		s += step_cost_k(prev, c, prev.x != c.x and prev.y != c.y, k)
		prev = c
	return s


## Prüft einen Weg Schritt für Schritt (begehbar, Stufen, keine Eckenabkürzung). "" = gültig.
func check_path(from: Vector2i, path: Array, size_class: String = "mittel") -> String:
	var k: Dictionary = size_classes[size_class]
	var prev := from
	for p in path:
		var c: Vector2i = p
		if absi(c.x - prev.x) > 1 or absi(c.y - prev.y) > 1 or c == prev:
			return "Sprung %s → %s" % [str(prev), str(c)]
		if not walkable_k(c, k):
			return "nicht begehbar %s" % str(c)
		if not step_ok_k(prev, c, k):
			return "Stufe %s → %s" % [str(prev), str(c)]
		if c.x != prev.x and c.y != prev.y:
			var o1 := Vector2i(c.x, prev.y)
			var o2 := Vector2i(prev.x, c.y)
			if not walkable_k(o1, k) or not walkable_k(o2, k) or not step_ok_k(prev, o1, k) or not step_ok_k(prev, o2, k):
				return "Ecke abgekürzt %s → %s" % [str(prev), str(c)]
		prev = c
	return ""


## Begehbarkeit aller Spalten eines Rechtecks (lokaler Index (x − x0) + Breite · (z − z0)).
func walk_mask(r: Rect2i, k: Dictionary) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(r.size.x * r.size.y)
	for lz in r.size.y:
		for lx in r.size.x:
			m[lx + r.size.x * lz] = 1 if walkable_k(Vector2i(r.position.x + lx, r.position.y + lz), k) else 0
	return m


## Felder eines Rechtecks für lokale Suchen: Begehbarkeit, Standhöhe und Wassertiefe je Spalte.
func local_fields(r: Rect2i, k: Dictionary) -> Dictionary:
	var n := r.size.x * r.size.y
	var walk := walk_mask(r, k)
	var h := PackedInt32Array()
	h.resize(n)
	var wd := PackedFloat64Array()
	wd.resize(n)
	for lz in r.size.y:
		for lx in r.size.x:
			var li := lx + r.size.x * lz
			var c := Vector2i(r.position.x + lx, r.position.y + lz)
			if walk[li] == 1:
				h[li] = foot_ground(c, k)
				wd[li] = world.water.depth_m(c.x + w * c.y)
	return {"walk": walk, "h": h, "wd": wd}


const _DX := [-1, 0, 1, -1, 1, -1, 0, 1]
const _DZ := [-1, -1, -1, 0, 0, 1, 1, 1]

## Erlaubte Schritte je Spalte eines Rechtecks als Bitmuster (Bit q = Richtung _DX/_DZ[q]); reverse: Schritte zu dieser Spalte her.
## Gleiche Regeln wie step_ok_k auf den Feldern von local_fields; einmal je Rechteck, dann für alle Suchen darin (Plan 1.10 B23).
## Alpha 1.18: Leitern, Rampen und Fahrstühle gehören dazu – sonst findet die weite Suche nie in einen Schacht. Ihre Zusatzkosten stehen in
## f["via"] bzw. f["via_r"] (Schlüssel: lokaler Index · 8 + Richtung).
func step_mask(r: Rect2i, f: Dictionary, reverse: bool, k: Dictionary) -> PackedByteArray:
	var rw := r.size.x
	var rh := r.size.y
	var walk: PackedByteArray = f["walk"]
	var h: PackedInt32Array = f["h"]
	var up := int(k["max_step_up_cells"])
	var drop := int(k["max_drop_cells"])
	var out := PackedByteArray()
	out.resize(rw * rh)
	var by_link := not links.is_empty() and int(k["width_cols"]) <= 1
	var wheels := bool(k.get("wheels", false))
	var via := {}
	for lz in rh:
		for lx in rw:
			var cur := lx + rw * lz
			if walk[cur] == 0:
				continue
			var hc := h[cur]
			var gc := r.position.x + lx + w * (r.position.y + lz)
			var here := by_link and links.has(gc)          # Verbindungen stehen in beiden Spalten
			var m := 0
			for q in 8:
				var nx: int = lx + _DX[q]
				var nz: int = lz + _DZ[q]
				if nx < 0 or nz < 0 or nx >= rw or nz >= rh:
					continue
				var ni := nx + rw * nz
				if walk[ni] == 0:
					continue
				# vorwärts: cur → ni; rückwärts: ni → cur
				var ha := h[ni] if reverse else hc
				var hb := hc if reverse else h[ni]
				var dh := hb - ha
				if here and (nx == lx or nz == lz):
					var gn := r.position.x + nx + w * (r.position.y + nz)
					if _link_i(gn if reverse else gc, gc if reverse else gn, wheels):
						via[cur * 8 + q] = link_cost(Vector2i(r.position.x + lx, r.position.y + lz), Vector2i(r.position.x + nx, r.position.y + nz))
						m |= 1 << q
						continue
				if dh > up or -dh > drop:
					continue
				if nx != lx and nz != lz:
					var o1 := nx + rw * lz
					var o2 := lx + rw * nz
					if walk[o1] == 0 or walk[o2] == 0:
						continue
					var h1 := h[o1]
					var h2 := h[o2]
					if h1 - ha > up or ha - h1 > drop or h2 - ha > up or ha - h2 > drop:
						continue
					if symmetric_diag and (hb - h1 > up or h1 - hb > drop or hb - h2 > up or h2 - hb > drop):
						continue
				m |= 1 << q
			out[cur] = m
	f["via_r" if reverse else "via"] = via
	return out


## Kürzeste Wege innerhalb eines Rechtecks. sources: lokaler Index -> Anfangskosten. reverse: Kosten **zu** den Quellen. Ergebnis je lokalem Index.
## Gleiche Regeln und Kosten wie step_ok_k/step_cost_k. Alpha 1.10 (Plan B23): Fächer der Breite 1 statt einer Halde; jeder Schritt kostet mindestens 1,
## deshalb ist jede Spalte eines Fachs beim Öffnen endgültig (Denardo und Fox 1979). mask: Ergebnis von step_mask, falls schon da.
func dijkstra_local(r: Rect2i, f: Dictionary, sources: Dictionary, reverse: bool, k: Dictionary, mask := PackedByteArray()) -> PackedFloat64Array:
	var rw := r.size.x
	var n := rw * r.size.y
	var h: PackedInt32Array = f["h"]
	var wd: PackedFloat64Array = f["wd"]
	if mask.is_empty():
		mask = step_mask(r, f, reverse, k)
	var via: Dictionary = f.get("via_r" if reverse else "via", {})
	var linked := not via.is_empty()
	var off := PackedInt32Array([-1 - rw, -rw, 1 - rw, -1, 1, rw - 1, rw, rw + 1])
	var dist := PackedFloat64Array()
	dist.resize(n)
	dist.fill(INF)
	var bins: Array = [[]]
	for s in sources:
		var si := int(s)
		var sv := float(sources[s])
		if sv < dist[si]:
			dist[si] = sv
			var sb := int(sv)
			while bins.size() <= sb:
				bins.append([])
			bins[sb].append(si)
	var done := PackedByteArray()
	done.resize(n)
	var wet := water_cost > 0.0
	var b := 0
	while b < bins.size():
		for cur: int in bins[b]:
			if done[cur] == 1:
				continue
			done[cur] = 1
			var m := mask[cur]
			if m == 0:
				continue
			var dcur := dist[cur]
			var hc := h[cur]
			for q in 8:
				if m & (1 << q) == 0:
					continue
				var ni := cur + off[q]
				if done[ni] == 1:
					continue
				var t := dcur + (1.41421 if q in [0, 2, 5, 7] else 1.0) + slope_cost * absi(h[ni] - hc)
				if wet:
					t += water_cost * (wd[cur] if reverse else wd[ni])
				if linked:
					t += float(via.get(cur * 8 + q, 0.0))
				if t < dist[ni]:
					dist[ni] = t
					var tb := int(t)
					while bins.size() <= tb:
						bins.append([])
					bins[tb].append(ni)
		b += 1
	return dist


## A*-Suche für eine Klasse innerhalb eines Rechtecks (Zielregel wie die feine Suche). Alpha 1.10 (Plan B23): Begehbarkeit, Standhöhe und Wasser
## werden je Spalte nur einmal geholt; Regeln und Reihenfolge wie step_ok_k und step_cost_k.
func _astar(from: Vector2i, to: Vector2i, arrive_radius_m: float, k: Dictionary, r: Rect2i, max_exp: int) -> Dictionary:
	var radius := arrive_radius_m
	if not walkable_k(to, k):
		radius = maxf(radius, cell * 1.5)
	var goal_center := Vector2((to.x + 0.5) * cell, (to.y + 0.5) * cell)
	var ww := w
	var start_i := from.x + ww * from.y
	var to_i := to.x + ww * to.y
	var g_score := {start_i: 0.0}
	var came := {}
	var hf: Array = [octile(from, to)]
	var hn: Array = [start_i]
	var closed := {}
	var hh := {}          # Spalte -> Standhöhe, −1 = nicht begehbar (nur für diese Suche)
	var h_start := foot_ground(from, k)
	var expansions := 0
	var x0 := r.position.x
	var z0 := r.position.y
	var x1 := r.end.x
	var z1 := r.end.y
	var up := int(k["max_step_up_cells"])
	var drop := int(k["max_drop_cells"])
	var linked := not links.is_empty()
	var by_link := linked and int(k["width_cols"]) <= 1
	var wheels := bool(k.get("wheels", false))
	var fire := not hot.is_empty()
	var tx := to.x
	var tz := to.y
	while hn.size() > 0:
		var cur: int = _pop(hf, hn)
		if closed.has(cur):
			continue
		closed[cur] = true
		expansions += 1
		var cx := cur % ww
		var cz := cur / ww
		var reached := cur == to_i
		if not reached and radius > 0.0:
			reached = Vector2((cx + 0.5) * cell, (cz + 0.5) * cell).distance_to(goal_center) <= radius
		if reached:
			return {"ok": true, "path": _rebuild(came, cur, start_i), "code": "ok", "reason": "", "expansions": expansions}
		if expansions >= max_exp:
			return {"ok": false, "path": [], "code": "search_limit", "reason": "Wegsuche nach %d Knoten abgebrochen (Ziel zu weit oder unerreichbar)." % expansions, "expansions": expansions}
		var hcur: int = h_start if cur == start_i else int(hh[cur])
		var gcur: float = g_score[cur]
		for q in 8:
			var nx: int = cx + _DX[q]
			var nz: int = cz + _DZ[q]
			if nx < x0 or nz < z0 or nx >= x1 or nz >= z1:
				continue
			var ni := nx + ww * nz
			if closed.has(ni):
				continue
			var hb: int = hh.get(ni, -2)
			if hb == -2:
				hb = foot_ground(Vector2i(nx, nz), k) if walkable_k(Vector2i(nx, nz), k) else -1
				hh[ni] = hb
			if hb < 0:
				continue
			var dh := hb - hcur
			if (dh > up or -dh > drop) and not (by_link and _link_i(cur, ni, wheels)):
				continue
			var sc := 1.0
			if nx != cx and nz != cz:
				var o1 := nx + ww * cz
				var o2 := cx + ww * nz
				var h1: int = hh.get(o1, -2)
				if h1 == -2:
					h1 = foot_ground(Vector2i(nx, cz), k) if walkable_k(Vector2i(nx, cz), k) else -1
					hh[o1] = h1
				if h1 < 0:
					continue
				var h2: int = hh.get(o2, -2)
				if h2 == -2:
					h2 = foot_ground(Vector2i(cx, nz), k) if walkable_k(Vector2i(cx, nz), k) else -1
					hh[o2] = h2
				if h2 < 0:
					continue
				var d1 := h1 - hcur
				var d2 := h2 - hcur
				if ((d1 > up or -d1 > drop) and not (by_link and _link_i(cur, o1, wheels))) or ((d2 > up or -d2 > drop) and not (by_link and _link_i(cur, o2, wheels))):
					continue
				if symmetric_diag:
					var e1 := hb - h1
					var e2 := hb - h2
					if ((e1 > up or -e1 > drop) and not (by_link and _link_i(o1, ni, wheels))) or ((e2 > up or -e2 > drop) and not (by_link and _link_i(o2, ni, wheels))):
						continue
				sc = 1.41421
			sc += slope_cost * absi(dh)
			if linked:
				sc += link_cost(Vector2i(cx, cz), Vector2i(nx, nz))
			if water_cost > 0.0:
				sc += water_cost * world.water.depth_m(ni)
			if fire:
				sc += float(hot.get(ni, 0.0))
			var tentative: float = gcur + sc
			if tentative < float(g_score.get(ni, INF)):
				g_score[ni] = tentative
				came[ni] = cur
				var ox := absi(nx - tx)
				var oz := absi(nz - tz)
				_push(hf, hn, tentative + (float(maxi(ox, oz)) + 0.41421 * float(mini(ox, oz))), ni)
	return {"ok": false, "path": [], "code": "unreachable", "reason": "Kein begehbarer Weg zum Ziel (Hindernisse, Wasser, Stufen > %d Zelle)." % int(k["max_step_up_cells"]), "expansions": expansions}


## Suche für große Karten und andere Klassen: kurz → fein (mit Knotenlimit), sonst bzw. danach
## hierarchisch (NavClusters). Bei veraltetem Zwischenspeicher (z. B. Wasser) einmal neu.
func _find_path_h(from: Vector2i, to: Vector2i, arrive_radius_m: float, size_class: String, may_defer: bool = false) -> Dictionary:
	stats["requests"] += 1
	if not in_bounds(from) or not in_bounds(to):
		return _fail("out_of_world", "Start oder Ziel außerhalb der Welt.", 0)
	if not size_classes.has(size_class):
		return _fail("unknown_class", "Unbekannte Körpergrößenklasse „%s“." % size_class, 0)
	var k: Dictionary = size_classes[size_class]
	# Alpha 1.9 (Leistung): Liegt keine begehbare Spalte im Ankunftskreis (Ziel im Wasser, in einer Wand), steht das
	# Ergebnis fest. Bis 1.8 durchsuchte die feine Suche dafür erst tausende Spalten (über 100 ms je Anfrage).
	if not _goal_open(to, arrive_radius_m, k):
		return _fail("unreachable", "Ziel und seine Umgebung sind nicht begehbar.", 0)
	var full := Rect2i(0, 0, w, d)
	var exp := 0
	if not hierarchical or octile(from, to) <= local_search_cols:
		var r := _astar(from, to, arrive_radius_m, k, full, local_max if hierarchical else max_expansions)
		exp += int(r["expansions"])
		if r["ok"]:
			return _found(r["path"], exp)
		if str(r["code"]) != "search_limit" or not hierarchical:
			return _fail(str(r["code"]), str(r["reason"]), exp)
	stats["hier_requests"] += 1
	var last := {}
	_hier(size_class).may_defer = may_defer
	for attempt in 2:
		last = _hier_once(from, to, arrive_radius_m, k, size_class)
		exp += int(last["expansions"])
		if last["ok"]:
			stats["hier_found"] += 1
			return _found(last["path"], exp)
		if str(last["code"]) == "busy":
			stats["expansions"] += exp
			stats["deferred"] = int(stats.get("deferred", 0)) + 1
			return {"ok": false, "path": [], "code": "busy", "reason": "Wegdaten werden noch gebaut (nächster Takt).", "expansions": exp}
		if str(last["code"]) != "stale":
			break
	var code := str(last["code"])
	if code == "stale":
		code = "unreachable"
	return _fail(code, str(last["reason"]), exp)


## Gibt es eine begehbare Spalte, an der die Suche ankommen darf (Zielregel wie _astar und _hier_once)?
func _goal_open(to: Vector2i, arrive_radius_m: float, k: Dictionary) -> bool:
	if walkable_k(to, k):
		return true
	var radius := maxf(arrive_radius_m, cell * 1.5)
	var center := Vector2((to.x + 0.5) * cell, (to.y + 0.5) * cell)
	var n := ceili(radius / cell)
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var c := Vector2i(to.x + dx, to.y + dz)
			if in_bounds(c) and Vector2((c.x + 0.5) * cell, (c.y + 0.5) * cell).distance_to(center) <= radius and walkable_k(c, k):
				return true
	return false


func _found(path: Array, exp: int) -> Dictionary:
	stats["found"] += 1
	stats["expansions"] += exp
	return {"ok": true, "path": path, "code": "ok", "reason": "", "expansions": exp}


func _hier_once(from: Vector2i, to: Vector2i, arrive_radius_m: float, k: Dictionary, size_class: String) -> Dictionary:
	var hc := _hier(size_class)
	var radius := arrive_radius_m
	if not walkable_k(to, k):
		radius = maxf(radius, cell * 1.5)
	var from_i := from.x + w * from.y
	var to_i := to.x + w * to.y
	var sc := hc.cluster_of(from_i)
	var gc := hc.cluster_of(to_i)
	var rs := hc.cluster_rect(sc)
	var rg := hc.cluster_rect(gc)
	var exp := 0
	var fs: Dictionary = hc.fields_of(sc)
	var start_dist := dijkstra_local(rs, fs, {hc.local_of(rs, from_i): 0.0}, false, k, fs["mask"])
	var goal_center := Vector2((to.x + 0.5) * cell, (to.y + 0.5) * cell)
	var fg: Dictionary = hc.fields_of(gc)
	var mg: PackedByteArray = fg["walk"]
	var srcs := {}
	for lz in rg.size.y:
		for lx in rg.size.x:
			var li := lx + rg.size.x * lz
			if mg[li] == 0:
				continue
			var cc := Vector2i(rg.position.x + lx, rg.position.y + lz)
			if cc == to or (radius > 0.0 and Vector2((cc.x + 0.5) * cell, (cc.y + 0.5) * cell).distance_to(goal_center) <= radius):
				srcs[li] = 0.0
	if srcs.is_empty():
		return _stale(hc, [gc], 0)          # _goal_open hat eine offene Spalte gesehen: die gemerkten Felder sind veraltet
	var goal_dist := dijkstra_local(rg, fg, srcs, true, k)
	var a := hc.search(from_i, to, radius / cell, start_dist, goal_dist, max_abstract)
	exp += int(a["expansions"])
	stats["abstract_expansions"] += int(a["expansions"])
	if not a["ok"] and str(a["code"]) == "busy":
		return {"ok": false, "code": "busy", "reason": "", "expansions": exp, "path": []}
	if not a["ok"]:
		var why := "Hierarchische Wegsuche nach %d Portalknoten abgebrochen." % int(a["expansions"]) if str(a["code"]) == "search_limit" \
			else "Kein begehbarer Weg zum Ziel (Hindernisse, Wasser, Stufen > %d Zelle)." % int(k["max_step_up_cells"])
		return {"ok": false, "code": str(a["code"]), "reason": why, "expansions": exp, "path": []}
	# Verfeinerung: Start → Portale → Ziel
	var path: Array = []
	var prev := from
	var prev_node := NavClusters.N_START
	for nid in a["chain"]:
		var n := int(nid)
		var col := hc.n_col[n]
		var nc := Vector2i(col % w, col / w)
		var seg: Dictionary
		if prev_node != NavClusters.N_START and hc.n_cluster[prev_node] != hc.n_cluster[n]:
			if not step_ok_k(prev, nc, k) or not walkable_k(nc, k):
				return _stale(hc, [hc.n_cluster[prev_node], hc.n_cluster[n]], exp)
			path.append(nc)
		elif nc != prev:
			var rr := hc.cluster_rect(hc.n_cluster[n])
			seg = _astar(prev, nc, 0.0, k, rr, rr.size.x * rr.size.y + 1)
			exp += int(seg["expansions"])
			if not seg["ok"]:
				return _stale(hc, [hc.n_cluster[n]], exp)
			path.append_array(seg["path"])
		prev = nc
		prev_node = n
	var last := _astar(prev, to, arrive_radius_m, k, rg, rg.size.x * rg.size.y + 1)
	exp += int(last["expansions"])
	if not last["ok"]:
		return _stale(hc, [gc, sc], exp)
	path.append_array(last["path"])
	return {"ok": true, "code": "ok", "reason": "", "expansions": exp, "path": path}


func _stale(hc: NavClusters, clusters: Array, exp: int) -> Dictionary:
	for c in clusters:
		hc.invalidate_cluster(int(c))
	return {"ok": false, "code": "stale", "reason": "Zwischengespeicherte Wegdaten veraltet.", "expansions": exp, "path": []}


func _fail(code: String, reason: String, expansions: int) -> Dictionary:
	stats["failed"] += 1
	stats["expansions"] += expansions
	return {"ok": false, "path": [], "code": code, "reason": reason, "expansions": expansions}


func _h(a: Vector2i, b: Vector2i) -> float:
	var dx := absi(a.x - b.x)
	var dz := absi(a.y - b.y)
	return float(maxi(dx, dz)) + 0.41421 * float(mini(dx, dz))


func _rebuild(came: Dictionary, cur: int, start_i: int) -> Array:
	var path: Array = []
	while cur != start_i:
		path.push_front(Vector2i(cur % w, cur / w))
		cur = came[cur]
	return path


# Binärer Min-Heap auf zwei parallelen Arrays
static func _push(hf: Array, hn: Array, f: float, n: int) -> void:
	hf.append(f)
	hn.append(n)
	var i := hf.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if hf[p] <= hf[i]:
			break
		var tf = hf[p]; hf[p] = hf[i]; hf[i] = tf
		var tn = hn[p]; hn[p] = hn[i]; hn[i] = tn
		i = p


static func _pop(hf: Array, hn: Array) -> int:
	var top: int = hn[0]
	var last := hf.size() - 1
	hf[0] = hf[last]
	hn[0] = hn[last]
	hf.remove_at(last)
	hn.remove_at(last)
	var i := 0
	var n := hf.size()
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < n and hf[l] < hf[m]:
			m = l
		if r < n and hf[r] < hf[m]:
			m = r
		if m == i:
			break
		var tf = hf[m]; hf[m] = hf[i]; hf[i] = tf
		var tn = hn[m]; hn[m] = hn[i]; hn[i] = tn
		i = m
	return top
