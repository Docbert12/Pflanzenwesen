class_name ExplorationModule
extends SimModule
## Geist: Erkundungswissen (Alpha 1.2, AP8; Roadmap 1.2 Muss 8, Abschnitt 8.7; Weltarchitektur §13).
## Jedes Wesen kennt nur Gebiete und Orte, die es selbst gesehen hat oder die ihm mitgeteilt wurden.
##
## Gebiete: Raster von `area_m` (8 m = ein Navigationscluster bei 0,5 m) über die Karte. Zustand je Wesen
## und Gebiet: 0 unbekannt, 1 mitgeteilt, 2 gesehen. „Gesehen“ = das Gebiet schneidet den Wahrnehmungs-
## kreis (perception.radius_m × Fähigkeit „perception“) um das Wesen; abgetastet im Takt `interval_s`
## (geometrisch, ohne Zufall und ohne Sichtstrahlen). „Mitgeteilt“ = Ort einer gehörten Aussage
## (Hörensagen über vorhandene Gespräche: Nahrungsquelle, Erlebnis) – nie als „gesehen“.
## Orte: Nahrungsquellen (gesehen bzw. mitgeteilt; bleiben über das kurze Nahrungsgedächtnis hinaus, bis
## das Wesen sie leer oder verschwunden sieht), Wasser (eigene Spalte bzw. Spalten im halben Radius mit
## Wasser), Lebensbaum (in Sichtweite), Erlebnisse (mitgeteilt). Höchstens `max_places` je Wesen.
##
## Planung nur über Bekanntes (nur auf großen bzw. gestreamten Karten, `restrict` „auto“ = wenn die
## Navigation hierarchisch sucht; Karte „Lichtung“ bleibt verhaltensgleich zu Alpha 1.1, Plan E3/E16):
##   - Ziel einer Bewegung muss in einem bekannten Gebiet oder am Rand des Bekannten liegen (Nachbar eines
##     bekannten Gebiets: dort wird Unbekanntes erkundet). Sonst „unknown_area“.
##   - Ein Weg darf höchstens `max_unknown_route_areas` Gebiete queren, die weder bekannt noch Rand sind.
##   - Erkunden (BasicBehavior.explore) geht auf großen Karten zum Rand des Bekannten bzw. bei Nahrungs-
##     suche zuerst zu einem erinnerten Nahrungsort.
## Zustand im eigenen Speicherabschnitt (optional: ältere Spielstände laden mit leerem Wissen).

const UNKNOWN := 0
const TOLD := 1
const SEEN := 2

var area_m: float = 8.0
var nx: int = 0
var nz: int = 0
var know: Dictionary = {}       # Wesen-ID (int) -> {"areas": PackedByteArray, "places": {key: Ort}, "told_upto": int, "next_t": float}
var stats := {"rejected_target": 0, "rejected_route": 0, "frontier_walks": 0, "food_place_walks": 0, "told_marks": 0, "places_dropped": 0}
var _cfg: Dictionary = {}
var _built: bool = false


func _init() -> void:
	id = "mind.exploration"
	title = "Geist: Erkundungswissen"
	depends_on = ["ecology.food"]   # nach der Lebenssimulation, vor dem Wasser (world.water bleibt zuletzt)
	has_section = true
	section_optional = true          # Spielstände bis Alpha 1.1 haben den Abschnitt nicht
	load_order = 90


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.exploration = self


func dispose() -> void:
	if ctx != null and ctx.exploration == self:
		ctx.exploration = null     # Zyklus Kontext ↔ Modul auflösen
	know.clear()
	super.dispose()


## Neue Welt (neues Spiel oder Laden): Raster neu, kein Wissen.
func on_world_built() -> void:
	_cfg = ctx.c("exploration")
	area_m = maxf(1.0, float(_cfg.get("area_m", 8.0)))
	var nav := ctx.nav
	nx = maxi(1, ceili(nav.w * nav.cell / area_m - 1e-6)) if nav != null and nav.w > 0 else 1
	nz = maxi(1, ceili(nav.d * nav.cell / area_m - 1e-6)) if nav != null and nav.d > 0 else 1
	know.clear()
	for k in stats:
		stats[k] = 0
	_built = true


## Gilt „Planung nur über Bekanntes“? auto = wenn die Navigation hierarchisch sucht (große/gestreamte Karten).
func restricting() -> bool:
	var mode := str(_cfg.get("restrict", "auto"))
	if mode == "an":
		return true
	if mode == "aus":
		return false
	return ctx.nav != null and ctx.nav.hierarchical


func area_of(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori(p.x / area_m), 0, nx - 1), clampi(floori(p.z / area_m), 0, nz - 1))


func area_of_col(c: Vector2i) -> Vector2i:
	var cs := ctx.nav.cell
	return Vector2i(clampi(floori((c.x + 0.5) * cs / area_m), 0, nx - 1), clampi(floori((c.y + 0.5) * cs / area_m), 0, nz - 1))


func _entry(cid: int) -> Dictionary:
	if not know.has(cid):
		var a := PackedByteArray()
		a.resize(nx * nz)
		know[cid] = {"areas": a, "places": {}, "told_upto": 0, "next_t": 0.0}
	return know[cid]


## Wissen eines Wesens sicherstellen (erste Abfrage vor dem ersten Takt: Umgebung gilt als gesehen).
func ensure(cr: Creature) -> Dictionary:
	if not _built:
		on_world_built()
	if not know.has(cr.id):
		_entry(cr.id)
		_observe(cr, ctx.now())
	return know[cr.id]


func status(cid: int, a: Vector2i) -> int:
	if not know.has(cid) or a.x < 0 or a.y < 0 or a.x >= nx or a.y >= nz:
		return UNKNOWN
	var arr: PackedByteArray = know[cid]["areas"]
	return arr[a.x + nx * a.y]


func is_frontier(cid: int, a: Vector2i) -> bool:
	if status(cid, a) != UNKNOWN:
		return false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dz != 0) and status(cid, a + Vector2i(dx, dz)) != UNKNOWN:
				return true
	return false


func plannable(cid: int, a: Vector2i) -> bool:
	return status(cid, a) != UNKNOWN or is_frontier(cid, a)


func known_count(cid: int, min_status: int = TOLD) -> int:
	if not know.has(cid):
		return 0
	var n := 0
	for v in (know[cid]["areas"] as PackedByteArray):
		if v >= min_status:
			n += 1
	return n


func places(cid: int) -> Dictionary:
	return know[cid]["places"] if know.has(cid) else {}


## Zielprüfung für Bewegungen (nur wenn restricting()). {"ok", "code", "reason"}
func check_target(cr: Creature, p: Vector3) -> Dictionary:
	ensure(cr)
	var a := area_of(p)
	if plannable(cr.id, a):
		return {"ok": true, "code": "", "reason": ""}
	stats["rejected_target"] += 1
	return {"ok": false, "code": "unknown_area", "reason": "Ziel liegt in unbekanntem Gebiet (%d, %d) – das Wesen plant nur über Bekanntes." % [a.x, a.y]}


## Wegprüfung: zu viele unbekannte Gebiete (weder bekannt noch Rand) auf dem Weg → abgewiesen.
func check_route(cr: Creature, path: Array) -> Dictionary:
	ensure(cr)
	var limit := int(_cfg.get("max_unknown_route_areas", 2))
	var seen := {}
	var unknown := 0
	for c in path:
		var a := area_of_col(c)
		var k := a.x + nx * a.y
		if seen.has(k):
			continue
		seen[k] = true
		if not plannable(cr.id, a):
			unknown += 1
	if unknown > limit:
		stats["rejected_route"] += 1
		return {"ok": false, "code": "unknown_route", "reason": "Weg quert %d unbekannte Gebiete (höchstens %d) – das Wesen plant nur über Bekanntes." % [unknown, limit]}
	return {"ok": true, "code": "", "reason": ""}


func mark(cid: int, a: Vector2i, st: int) -> void:
	if a.x < 0 or a.y < 0 or a.x >= nx or a.y >= nz:
		return
	var e := _entry(cid)
	var arr: PackedByteArray = e["areas"]
	var i := a.x + nx * a.y
	if arr[i] < st:
		arr[i] = st
		e["areas"] = arr


## Alle Gebiete, die den Kreis (p, r) schneiden, als gesehen markieren.
func mark_seen_disk(cid: int, p: Vector3, r: float) -> void:
	var a0 := area_of(p - Vector3(r, 0, r))
	var a1 := area_of(p + Vector3(r, 0, r))
	for az in range(a0.y, a1.y + 1):
		for ax in range(a0.x, a1.x + 1):
			var qx := clampf(p.x, ax * area_m, (ax + 1) * area_m)
			var qz := clampf(p.z, az * area_m, (az + 1) * area_m)
			if Vector2(qx - p.x, qz - p.z).length() <= r:
				mark(cid, Vector2i(ax, az), SEEN)


func _add_place(e: Dictionary, key: String, place: Dictionary) -> void:
	var pl: Dictionary = e["places"]
	if pl.has(key) and str(pl[key].get("src", "")) == "gesehen" and str(place.get("src", "")) == "mitgeteilt":
		return   # Mitgeteiltes überschreibt Gesehenes nicht
	pl[key] = place
	var cap := int(_cfg.get("max_places", 48))
	while pl.size() > cap:
		var worst := ""
		var wt := INF
		for k in pl:
			if str(pl[k]["kind"]) == "lebensbaum":
				continue
			if float(pl[k]["t"]) < wt or (float(pl[k]["t"]) == wt and str(k) < worst):
				wt = float(pl[k]["t"])
				worst = str(k)
		if worst == "":
			break
		pl.erase(worst)
		stats["places_dropped"] += 1


static func _pos(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]


## Ein Wesen nimmt seine Umgebung als Gebiete und Orte auf.
func _observe(cr: Creature, now: float) -> void:
	var e := _entry(cr.id)
	var r := float(ctx.c("perception").get("radius_m", 10.0)) * float(cr.caps.get("perception", 1.0))
	mark_seen_disk(cr.id, cr.position, r)
	# Nahrungsorte: was die Wahrnehmung gerade sieht
	for fid in cr.visible_food:
		if not ctx.foods.has(fid):
			continue
		var key := "nahrung:%d" % int(fid)
		if cr.food_memory.has(fid):
			var f: FoodSource = ctx.foods[fid]
			_add_place(e, key, {"kind": "nahrung", "id": int(fid), "pos": _pos(f.position), "t": now, "src": "gesehen", "food_kind": str(f.kind)})
		elif (e["places"] as Dictionary).has(key):
			(e["places"] as Dictionary).erase(key)       # gesehen: leer
			stats["places_dropped"] += 1
	# Erinnerte Nahrungsorte in nächster Nähe, die nicht (mehr) zu sehen sind: verschwunden
	var gone: Array = []
	for k in e["places"]:
		var pl: Dictionary = e["places"][k]
		if str(pl["kind"]) != "nahrung" or int(pl["id"]) in cr.visible_food:
			continue
		var pp: Array = pl["pos"]
		if Vector2(float(pp[0]) - cr.position.x, float(pp[2]) - cr.position.z).length() <= float(_cfg.get("place_check_radius_m", 3.0)):
			gone.append(k)
	for k in gone:
		(e["places"] as Dictionary).erase(k)
		stats["places_dropped"] += 1
	# Wasser: eigene Spalte und vier Punkte im halben Wahrnehmungsradius
	if ctx.terrain != null and ctx.nav != null:
		for off in [Vector3.ZERO, Vector3(r * 0.5, 0, 0), Vector3(-r * 0.5, 0, 0), Vector3(0, 0, r * 0.5), Vector3(0, 0, -r * 0.5)]:
			var q: Vector3 = cr.position + off
			var col := ctx.nav.world_to_col(q)
			if not ctx.nav.in_bounds(col):
				continue
			if ctx.terrain.water_depth_m(col.x, col.y) > float(_cfg.get("water_min_depth_m", 0.05)):
				var a := area_of(q)
				_add_place(e, "wasser:%d,%d" % [a.x, a.y], {"kind": "wasser", "id": 0, "pos": _pos(Vector3((col.x + 0.5) * ctx.nav.cell, ctx.nav.ground_y(col), (col.y + 0.5) * ctx.nav.cell)), "t": now, "src": "gesehen"})
	# Lebensbaum in Sichtweite
	if life != null and life.tree_node != null and is_instance_valid(life.tree_node):
		var tp: Vector3 = life.tree_node.position
		if Vector2(tp.x - cr.position.x, tp.z - cr.position.z).length() <= r + 2.0:
			_add_place(e, "lebensbaum", {"kind": "lebensbaum", "id": 0, "pos": _pos(tp), "t": now, "src": "gesehen"})
	# Mitgeteiltes: neue Einträge im Hörensagen (über vorhandene Gespräche)
	var upto := int(e["told_upto"])
	var hs: Array = cr.ai.get("hearsay", [])
	for c in hs:
		var cid := int(c.get("id", 0))
		if cid <= upto:
			continue
		e["told_upto"] = maxi(int(e["told_upto"]), cid)
		var sub: Dictionary = c.get("subject", {})
		var sp = sub.get("pos", null)
		if not (sp is Array) or (sp as Array).size() < 3:
			continue
		var p := Vector3(float(sp[0]), float(sp[1]), float(sp[2]))
		mark(cr.id, area_of(p), TOLD)
		stats["told_marks"] += 1
		if str(sub.get("type", "")) == "food_source":
			_add_place(e, "nahrung:%d" % int(sub.get("id", 0)), {"kind": "nahrung", "id": int(sub.get("id", 0)), "pos": _pos(p), "t": now, "src": "mitgeteilt", "speaker": int(c.get("speaker", 0))})
		else:
			_add_place(e, "erlebnis:%d:%d" % [int(c.get("speaker", 0)), int(sub.get("id", 0))], {"kind": "erlebnis", "id": int(sub.get("id", 0)), "pos": _pos(p), "t": now, "src": "mitgeteilt", "speaker": int(c.get("speaker", 0))})


func tick(_dt: float, _zone: int) -> void:
	if not _built or ctx.nav == null:
		return
	var now := ctx.now()
	var iv := float(_cfg.get("interval_s", 1.0))
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for cid in ids:
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			continue
		var e := _entry(cr.id)
		if now < float(e["next_t"]):
			continue
		_observe(cr, now)
		e["next_t"] = now + iv


# ── Erkunden (nur bei restricting()) ───────────

## Ziel für Erkunden: bei Nahrungssuche zuerst ein erinnerter Nahrungsort (nicht im kurzen Gedächtnis,
## also nicht gerade bekannt), sonst ein Gebiet am Rand des Bekannten. null = keines (dann wie bisher).
## Rückgabe {"pos": Vector3, "kind": "nahrungsort"|"rand", "area": Vector2i}
func explore_target(cr: Creature, purpose: String) -> Dictionary:
	var e := ensure(cr)
	if purpose == "food":
		var best := {}
		var maxd := float(_cfg.get("food_place_max_m", 64.0))
		for k in e["places"]:
			var pl: Dictionary = e["places"][k]
			if str(pl["kind"]) != "nahrung" or cr.food_memory.has(int(pl["id"])) or cr.unreachable.has(int(pl["id"])):
				continue
			var pp: Array = pl["pos"]
			var d := Vector2(float(pp[0]) - cr.position.x, float(pp[2]) - cr.position.z).length()
			if d <= maxd and d > float(_cfg.get("place_check_radius_m", 3.0)) and (best.is_empty() or d < float(best["d"]) or (d == float(best["d"]) and str(k) < str(best["k"]))):
				best = {"d": d, "k": k, "pos": Vector3(float(pp[0]), float(pp[1]), float(pp[2]))}
		if not best.is_empty():
			return {"pos": best["pos"], "kind": "nahrungsort", "area": area_of(best["pos"])}
	var fr := float(_cfg.get("frontier_radius_m", 32.0))
	var a0 := area_of(cr.position - Vector3(fr, 0, fr))
	var a1 := area_of(cr.position + Vector3(fr, 0, fr))
	var cands: Array = []
	for az in range(a0.y, a1.y + 1):
		for ax in range(a0.x, a1.x + 1):
			var a := Vector2i(ax, az)
			if not is_frontier(cr.id, a):
				continue
			var c := Vector2((ax + 0.5) * area_m, (az + 0.5) * area_m)
			var d2 := c.distance_to(Vector2(cr.position.x, cr.position.z))
			if d2 <= fr and not (ctx.writing != null and ctx.writing.warned_at(cr, c.x, c.y)):      # Alpha 1.16: gelesene Warnungen
				cands.append({"a": a, "d": d2})
	if cands.is_empty():
		return {}
	cands.sort_custom(func(x, y): return float(x["d"]) < float(y["d"]) or (float(x["d"]) == float(y["d"]) and (x["a"].y * nx + x["a"].x) < (y["a"].y * nx + y["a"].x)))
	var pick: Dictionary = cands[cr.rng.randi_range(0, mini(2, cands.size() - 1))]
	var p = _walkable_in_area(pick["a"], cr.position)
	if p == null:
		return {}
	return {"pos": p, "kind": "rand", "area": pick["a"]}


## Wahrscheinlichkeit, beim freien Erkunden an den Rand des Bekannten zu gehen (sonst Umgebung).
func frontier_chance(cr: Creature) -> float:
	return clampf(float(_cfg.get("frontier_chance_base", 0.3)) + float(_cfg.get("frontier_chance_curiosity", 0.5)) * cr.personality.v("neugier"), 0.0, 1.0)


## Begehbare Spalte eines Gebiets, die dem Punkt am nächsten liegt (Raster 2 Spalten).
func _walkable_in_area(a: Vector2i, near: Vector3):
	var nav := ctx.nav
	var cs := nav.cell
	var c0 := Vector2i(floori(a.x * area_m / cs), floori(a.y * area_m / cs))
	var c1 := Vector2i(mini(nav.w - 1, floori((a.x + 1) * area_m / cs) - 1), mini(nav.d - 1, floori((a.y + 1) * area_m / cs) - 1))
	var best = null
	var bd := INF
	for z in range(c0.y, c1.y + 1, 2):
		for x in range(c0.x, c1.x + 1, 2):
			var col := Vector2i(x, z)
			if not nav.is_walkable(col):
				continue
			var d := Vector2((x + 0.5) * cs - near.x, (z + 0.5) * cs - near.z).length()
			if d < bd:
				bd = d
				best = Vector3((x + 0.5) * cs, nav.ground_y(col), (z + 0.5) * cs)
	return best


# ── Speichern, Messwerte, Prüfung ───────────

func save_section() -> Dictionary:
	var cr_out := {}
	var ids: Array = know.keys()
	ids.sort()
	for cid in ids:
		var e: Dictionary = know[cid]
		var pl: Array = []
		var keys: Array = (e["places"] as Dictionary).keys()
		keys.sort()
		for k in keys:
			var p: Dictionary = (e["places"][k] as Dictionary).duplicate(true)
			p["key"] = k
			pl.append(p)
		cr_out[str(cid)] = {"areas": Marshalls.raw_to_base64(e["areas"]), "places": pl, "told_upto": int(e["told_upto"]), "next_t": float(e["next_t"])}
	# Ein einziger Schlüssel: die flache Sicht (SaveManager.flat) legt die Schlüssel aller Abschnitte zusammen.
	return {"exploration": {"area_m": area_m, "nx": nx, "nz": nz, "creatures": cr_out,
		"note": "Erkundungswissen je Wesen: Gebiete 0 unbekannt / 1 mitgeteilt / 2 gesehen; Orte (Nahrung, Wasser, Lebensbaum, Erlebnis)."}}


func load_section(sec: Dictionary) -> Dictionary:
	know.clear()
	var d: Dictionary = sec.get("exploration", {})
	if int(d.get("nx", -1)) != nx or int(d.get("nz", -1)) != nz or absf(float(d.get("area_m", -1.0)) - area_m) > 1e-9:
		return {"ok": false, "code": "invalid", "message": "Erkundungswissen passt nicht zur Karte (%d × %d Gebiete à %s m, erwartet %d × %d à %s m)." % [int(d.get("nx", -1)), int(d.get("nz", -1)), str(d.get("area_m")), nx, nz, str(area_m)]}
	var crs: Dictionary = d.get("creatures", {})
	for k in crs:
		var src: Dictionary = crs[k]
		var arr := Marshalls.base64_to_raw(str(src.get("areas", "")))
		if arr.size() != nx * nz:
			return {"ok": false, "code": "invalid", "message": "Erkundungswissen von Wesen %s: %d statt %d Gebiete." % [str(k), arr.size(), nx * nz]}
		for v in arr:
			if v > SEEN:
				return {"ok": false, "code": "invalid", "message": "Erkundungswissen von Wesen %s: ungültiger Gebietszustand %d." % [str(k), v]}
		var pl := {}
		for p in src.get("places", []):
			var q: Dictionary = (p as Dictionary).duplicate(true)
			var key := str(q.get("key", ""))
			q.erase("key")
			q["id"] = int(q.get("id", 0))
			if q.has("speaker"):
				q["speaker"] = int(q["speaker"])
			q["t"] = float(q.get("t", 0.0))
			pl[key] = q
		know[int(k)] = {"areas": arr, "places": pl, "told_upto": int(src.get("told_upto", 0)), "next_t": float(src.get("next_t", 0.0))}
	return {"ok": true}


func metrics() -> Dictionary:
	var n := know.size()
	var seen := 0
	var told := 0
	var pl := 0
	for cid in know:
		seen += known_count(cid, SEEN)
		told += known_count(cid, TOLD)
		pl += (know[cid]["places"] as Dictionary).size()
	return {"wesen": n, "gebiete": nx * nz, "gebiet_m": area_m, "gesehen_avg": float(seen) / maxf(1.0, n), "bekannt_avg": float(told) / maxf(1.0, n),
		"orte_avg": float(pl) / maxf(1.0, n), "planung_nur_bekanntes": restricting(), "abgewiesen_ziel": int(stats["rejected_target"]),
		"abgewiesen_weg": int(stats["rejected_route"]), "randgaenge": int(stats["frontier_walks"]), "nahrungsort_gaenge": int(stats["food_place_walks"])}


func audit() -> Array:
	var p: Array = []
	for cid in know:
		var arr: PackedByteArray = know[cid]["areas"]
		if arr.size() != nx * nz:
			p.append("Erkundungswissen Wesen %d: %d statt %d Gebiete" % [cid, arr.size(), nx * nz])
		for v in arr:
			if v > SEEN:
				p.append("Erkundungswissen Wesen %d: ungültiger Zustand %d" % [cid, v])
				break
	return p
