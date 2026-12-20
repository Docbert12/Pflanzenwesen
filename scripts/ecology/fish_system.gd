class_name FishSystem
extends RefCounted
## Alpha 1.5.1 (Plan F4, docs/ecology.md Abschnitt 12): Fische als gebuchter Bestand je Gewässer.
## Ein Gewässer = zusammenhängende Wasserspalten der Ausgangslage (Seen, Bäche, Meer) ab einer Mindesttiefe.
## Je Gewässer: Bestand B [kg Frischmasse], Tragfähigkeit K = Dichte × Fläche.
## Je Spielstunde (Biotage bio): Zuwachs P = (r·B·(1 − B/K) + m·B)·bio aus der (nicht einzeln modellierten) Produktion des
## Gewässers – als Zufuhr gebucht –, natürlicher Tod D = m·B·bio (verlässt das System, gebucht), Fang C (gebucht).
## Bilanz je Gewässer und gesamt: B = Anfang + Zuwachs − Tod − Fang. Keine heimliche Wiederherstellung: ein leeres
## Gewässer bleibt leer (logistischer Zuwachs aus 0 ist 0); unter min_kg bricht ein Bestand zusammen (als Tod gebucht).

const BOOK_KEYS := ["produced", "died", "caught", "collapsed"]

var p: Dictionary = {}                  # ecology.json → fish
var enabled: bool = false
var bodies: Array = []                  # [{id, cols: PackedInt32Array, area_m2, k_kg, stock_kg, shore: PackedInt32Array, kind}]
var col_body: Dictionary = {}           # Spaltenindex → Gewässer-Nr. (Wasserspalten)
var shore_grid: Dictionary = {}         # Raster 8 m → [[Uferspalte, Gewässer-Nr.], …] (Suche nach dem nächsten Ufer)
const SHORE_CELL_M := 8.0
var book: Dictionary = {}
var start_kg: float = 0.0
var done_h: int = -1                    # zuletzt gerechnete Spielstunde
var skill: Dictionary = {}              # Wesen-ID → [Versuche, Fänge] (eigene Erfahrung)
var size_x: int = 0
var size_z: int = 0
var cell_m: float = 0.5
var hour_s: float = 25.0
var bio_per_day: float = 11.4


func setup(cfg: Dictionary, sx: int, sz: int, p_cell_m: float, p_hour_s: float, p_bio_per_day: float) -> void:
	p = cfg
	size_x = sx
	size_z = sz
	cell_m = p_cell_m
	hour_s = p_hour_s
	bio_per_day = p_bio_per_day
	bodies.clear()
	col_body.clear()
	skill.clear()
	book.clear()
	for k in BOOK_KEYS:
		book[k] = 0.0
	start_kg = 0.0
	done_h = -1
	enabled = false


## Gewässer aus dem Wasser der Ausgangslage (Wassertiefe je Spalte in m) und der Begehbarkeit (Ufer) bestimmen.
## depth_at(i) → m, walkable_at(x, z) → bool. Reihenfolge fest: Spalten aufsteigend, Flutfüllung mit 4 Nachbarn.
func build_bodies(depth_at: Callable, walkable_at: Callable, sea: bool) -> void:
	var min_d := float(p.get("min_depth_m", 0.25))
	var n := size_x * size_z
	var seen := PackedByteArray()
	seen.resize(n)
	bodies.clear()
	col_body.clear()
	shore_grid.clear()
	for i in n:
		if seen[i] != 0 or float(depth_at.call(i)) < min_d:
			continue
		var cols := PackedInt32Array()
		var stack: Array = [i]
		seen[i] = 1
		while not stack.is_empty():
			var c: int = stack.pop_back()
			cols.append(c)
			var x := c % size_x
			var z := c / size_x
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var nz: int = z + d.y
				if nx < 0 or nz < 0 or nx >= size_x or nz >= size_z:
					continue
				var ni := nx + nz * size_x
				if seen[ni] == 0 and float(depth_at.call(ni)) >= min_d:
					seen[ni] = 1
					stack.append(ni)
		var area := float(cols.size()) * cell_m * cell_m
		if area < float(p.get("min_area_m2", 4.0)):
			continue
		cols.sort()
		var b := bodies.size()
		var touches_edge := false
		for c2 in cols:
			col_body[c2] = b
			var cx := c2 % size_x
			var cz := c2 / size_x
			if cx == 0 or cz == 0 or cx == size_x - 1 or cz == size_z - 1:
				touches_edge = true
		var kind := "meer" if sea and touches_edge else ("see" if area >= float(p.get("lake_min_area_m2", 30.0)) else "tuempel")
		var dens: Dictionary = p.get("k_kg_m2", {})
		# Ufer: begehbare Landspalten mit einer Wasserspalte dieses Gewässers als Nachbar (dort steht ein Wesen beim Fischen)
		var shore := PackedInt32Array()
		var sh := {}
		for c3 in cols:
			var x3 := c3 % size_x
			var z3 := c3 / size_x
			for d3 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var sx3: int = x3 + d3.x
				var sz3: int = z3 + d3.y
				if sx3 < 0 or sz3 < 0 or sx3 >= size_x or sz3 >= size_z:
					continue
				var si := sx3 + sz3 * size_x
				if col_body.has(si) or sh.has(si) or float(depth_at.call(si)) > 0.0:
					continue
				if bool(walkable_at.call(sx3, sz3)):
					sh[si] = true
		var keys := sh.keys()
		keys.sort()
		for k in keys:
			shore.append(int(k))
		var k_kg := float(dens.get(kind, 0.05)) * area
		k_kg = minf(k_kg, float(p.get("max_k_kg", 400.0)))
		bodies.append({"id": b, "cols": cols, "area_m2": area, "k_kg": k_kg, "stock_kg": 0.0, "shore": shore, "kind": kind})
		for si in shore:
			var g := Vector2i(int(floor((float(int(si) % size_x) + 0.5) * cell_m / SHORE_CELL_M)), int(floor((float(int(si) / size_x) + 0.5) * cell_m / SHORE_CELL_M)))
			if not shore_grid.has(g):
				shore_grid[g] = []
			(shore_grid[g] as Array).append([int(si), b])


## Startbestand: Anteil start_fraction der Tragfähigkeit (Anfangsbestand der Bilanz).
func init_stock() -> void:
	start_kg = 0.0
	for b in bodies:
		b["stock_kg"] = float(b["k_kg"]) * float(p.get("start_fraction", 0.8))
		start_kg += float(b["stock_kg"])
	enabled = true


func total_kg() -> float:
	var s := 0.0
	for b in bodies:
		s += float(b["stock_kg"])
	return s


func balance_error() -> float:
	return total_kg() - (start_kg + float(book["produced"]) - float(book["died"]) - float(book["caught"]) - float(book["collapsed"]))


## Rechnet alle fälligen Spielstunden bis now (fester Takt je Spielstunde, unabhängig von der Bildrate).
func run_due(now: float) -> int:
	if not enabled:
		return 0
	var h := int(floor(now / hour_s))
	var n := 0
	while done_h < h:
		done_h += 1
		step(1.0)
		n += 1
	return n


func step(hours: float) -> void:
	var bio := bio_per_day * hours / 24.0
	var r := float(p.get("r_per_bioday", 0.012))
	var m := float(p.get("m_per_bioday", 0.003))
	var min_kg := float(p.get("min_kg", 0.05))
	for b in bodies:
		var s := float(b["stock_kg"])
		if s <= 0.0:
			continue
		var k := maxf(1e-9, float(b["k_kg"]))
		var prod := maxf(0.0, (r * s * (1.0 - s / k) + m * s) * bio)
		var died := minf(s + prod, m * s * bio)
		s = s + prod - died
		book["produced"] += prod
		book["died"] += died
		if s < min_kg:
			book["collapsed"] += s
			s = 0.0
		b["stock_kg"] = s


## Gewässer an einer Wasserspalte (−1 = keins).
func body_at_col(i: int) -> int:
	return int(col_body.get(i, -1))


## Dichte [kg/m²] eines Gewässers.
func density(b: int) -> float:
	if b < 0 or b >= bodies.size():
		return 0.0
	return float(bodies[b]["stock_kg"]) / maxf(1e-9, float(bodies[b]["area_m2"]))


## Fangwahrscheinlichkeit eines Versuchs (Dauer d s): 1 − e^(−q · Dichte/K-Dichte · d · Geschick).
func catch_chance(b: int, d_s: float, skill_f: float = 1.0) -> float:
	if b < 0 or b >= bodies.size() or float(bodies[b]["stock_kg"]) <= 0.0:
		return 0.0
	var ref := maxf(1e-9, float(bodies[b]["k_kg"]) / maxf(1e-9, float(bodies[b]["area_m2"])))
	return 1.0 - exp(-float(p.get("q_per_s", 0.05)) * clampf(density(b) / ref, 0.0, 2.0) * d_s * skill_f)


## Fang: nimmt höchstens kg aus dem Bestand (gebucht). Rückgabe: gefangene Masse.
func take(b: int, kg: float) -> float:
	if b < 0 or b >= bodies.size():
		return 0.0
	var t := minf(kg, float(bodies[b]["stock_kg"]))
	if t <= 0.0:
		return 0.0
	bodies[b]["stock_kg"] = float(bodies[b]["stock_kg"]) - t
	book["caught"] += t
	return t


## Eigene Erfahrung eines Wesens (Versuche, Fänge) → geschätzte Erfolgsrate (Laplace: (Fänge + 1) / (Versuche + 2)).
func record(cid: int, success: bool) -> void:
	var s: Array = skill.get(cid, [0, 0])
	s[0] = int(s[0]) + 1
	if success:
		s[1] = int(s[1]) + 1
	skill[cid] = s


func expected_rate(cid: int) -> float:
	var s: Array = skill.get(cid, [0, 0])
	return (float(s[1]) + 1.0) / (float(s[0]) + 2.0)


## Nächster Uferplatz eines Gewässers zu pos (Spaltenindex der Uferspalte, der Wasserspalte daneben; −1 = keiner).
func nearest_shore(pos: Vector3, max_m: float = INF) -> Dictionary:
	var best := {}
	var bd := INF
	var reach := mini(int(ceil(minf(max_m, 4096.0) / SHORE_CELL_M)) + 1, 512)
	var gx0 := int(floor(pos.x / SHORE_CELL_M))
	var gz0 := int(floor(pos.z / SHORE_CELL_M))
	for ring in reach + 1:
		# Ringe nach außen; ein Ring weiter als der beste Fund kann nichts Näheres enthalten
		if not best.is_empty() and float(ring - 1) * SHORE_CELL_M > bd:
			break
		for gz in range(gz0 - ring, gz0 + ring + 1):
			for gx in range(gx0 - ring, gx0 + ring + 1):
				if maxi(absi(gx - gx0), absi(gz - gz0)) != ring:
					continue
				var cell = shore_grid.get(Vector2i(gx, gz), null)
				if cell == null:
					continue
				for e in cell:
					var si: int = e[0]
					var x := si % size_x
					var z := si / size_x
					var d := Vector2((float(x) + 0.5) * cell_m - pos.x, (float(z) + 0.5) * cell_m - pos.z).length()
					if d <= max_m and (d < bd or (d == bd and si < int(best.get("shore", 0)))):
						bd = d
						best = {"body": int(e[1]), "shore": si, "dist": d}
	if best.is_empty():
		return best
	# Wasserspalte daneben (erste in fester Reihenfolge)
	var sx := int(best["shore"]) % size_x
	var sz := int(best["shore"]) / size_x
	for d2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var wi: int = (sx + d2.x) + (sz + d2.y) * size_x
		if sx + d2.x >= 0 and sz + d2.y >= 0 and sx + d2.x < size_x and sz + d2.y < size_z and int(col_body.get(wi, -1)) == int(best["body"]):
			best["water"] = wi
			break
	return best


func to_dict() -> Dictionary:
	var bl: Array = []
	for b in bodies:
		bl.append([int(b["id"]), float(b["stock_kg"])])
	var sk: Array = []
	var ids := skill.keys()
	ids.sort()
	for cid in ids:
		sk.append([int(cid), int(skill[cid][0]), int(skill[cid][1])])
	return {"fish_on": enabled, "fish_stock": bl, "fish_book": book.duplicate(), "fish_start_kg": start_kg, "fish_done_h": done_h, "fish_skill": sk}


## Nach build_bodies: Bestände und Buchungen aus dem Spielstand. Rückgabe: Fehlertexte.
func from_dict(d: Dictionary) -> Array:
	var errs: Array = []
	enabled = bool(d.get("fish_on", false))
	var bl: Array = d.get("fish_stock", [])
	if enabled and bl.size() != bodies.size():
		errs.append("Fische: %d Gewässer im Spielstand, %d auf der Karte" % [bl.size(), bodies.size()])
		return errs
	for e in bl:
		var b := int(e[0])
		var s := float(e[1])
		if b < 0 or b >= bodies.size() or s < 0.0:
			errs.append("Fische: ungültiger Bestand %s" % str(e))
			continue
		bodies[b]["stock_kg"] = s
	var bk: Dictionary = d.get("fish_book", {})
	for k in BOOK_KEYS:
		book[k] = float(bk.get(k, 0.0))
	start_kg = float(d.get("fish_start_kg", 0.0))
	done_h = int(d.get("fish_done_h", -1))
	skill.clear()
	for e2 in d.get("fish_skill", []):
		skill[int(e2[0])] = [int(e2[1]), int(e2[2])]
	return errs
