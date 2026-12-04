class_name ChunkStreamer
extends RefCounted
## Alpha 1.2 (AP3a): Laden und Entladen von Chunk-Spalten nach Interessenpunkten (M1c, Roadmap 8.5).
##
## Interessenpunkte sind die Kamera (mit Blickrichtung → Vorladen) und aktive Akteure. Eine Chunk-Spalte
## (alle Speicher-Chunks einer x/z-Position, 16 × 16 Zellen) wird geladen, wenn sie einem Punkt näher als
## dessen Laderadius ist, und erst entladen, wenn sie von allen Punkten weiter als der Entladeradius entfernt
## ist (Hysterese, kein Flattern an der Grenze). Geladen wird nach Priorität: nah zuerst, vor der Kamera
## bevorzugt; je Aufruf höchstens `max_loads_per_update` Spalten (Budget).
##
## Entladen ist nie Luft (VoxelData, Säulenprofil) und verliert keine Änderungen: geänderte Chunks werden
## zurückgelegt und beim Laden über die Generatorausgabe gelegt (Abnahme A3, A9, A10).
## Die Generatorausgabe hängt nur von Startwert, Generatorversion, Region und Chunk ab – ein Chunk sieht nach
## Entladen und erneutem Laden gleich aus, in jeder Ladereihenfolge (A8).

const DEFAULTS := {
	"enabled": true,
	"load_radius_m": 48.0,         # Kamera: Spalten bis zu diesem Abstand laden
	"unload_radius_m": 64.0,       # erst jenseits dieses Abstands (zu allen Punkten) entladen
	"actor_radius_m": 12.0,        # Akteure: kleinerer Laderadius
	"prefetch_m": 24.0,            # Vorladen: zusätzlicher Punkt so weit in Blickrichtung
	"max_loads_per_update": 4,     # Budget je Aufruf (Spiel: je Bild)
	"max_unloads_per_update": 8,
	"sim_interval_s": 1.0,         # Simulationspfad: Akteure alle n Sekunden Simulationszeit
	# AP3b – Darstellung (VoxelWorld): Darstellungs-Chunks im Sichtbereich, Netze im Hintergrund
	"render_radius_m": 48.0,       # Darstellungs-Chunks bis zu diesem Abstand zur Kamera anlegen
	"render_release_m": 64.0,      # erst jenseits dieses Abstands freigeben (Hysterese)
	"max_jobs_in_flight": 4,       # gleichzeitige Netzaufträge im WorkerThreadPool
	"max_commits_per_frame": 2,    # Übergaben (Netz + Kollision) je Bild im Hauptthread
	"threaded": true,              # false: Aufträge im Hauptthread (Rückfall, gleiches Ergebnis)
	# AP3c – Generierung der Spalten im Hintergrund (nur Spielszene mit Kamera, update_async)
	"gen_threaded": true,          # false: Erzeugung im Hauptthread (Rückfall, gleiches Ergebnis)
	"max_gen_jobs_in_flight": 4,   # gleichzeitige Erzeugungsaufträge im WorkerThreadPool
}

var data: VoxelData
var plan: Dictionary
var p: Dictionary = DEFAULTS.duplicate(true)
var scratch: Dictionary
## Wird nach jedem Laden/Entladen aufgerufen: (cx, cz, geladen: bool, mit_änderungen: bool)
var on_column_changed: Callable
var stats := {"loads": 0, "unloads": 0, "stashed": 0, "restored": 0, "updates": 0, "load_ms": 0.0, "last_update_ms": 0.0, "max_load_ms": 0.0,
	"gen_submitted": 0, "gen_installed": 0, "gen_discarded": 0, "gen_job_ms": 0.0, "max_gen_job_ms": 0.0, "install_ms": 0.0, "max_install_ms": 0.0}
## AP3c: laufende Erzeugungsaufträge (Vector2i -> {"task": int, "out": Dictionary}) und fertige, noch nicht
## übergebene Ergebnisse (Vector2i -> out). Nur der Hauptthread liest und schreibt diese Felder.
var _gen_jobs: Dictionary = {}
var _gen_ready: Dictionary = {}


func setup(p_data: VoxelData, p_plan: Dictionary, cfg: Dictionary = {}) -> void:
	data = p_data
	plan = p_plan
	p = params(cfg)
	scratch = LandscapeGenerator.scratch_for(data.size)


static func params(cfg: Dictionary) -> Dictionary:
	var out: Dictionary = DEFAULTS.duplicate(true)
	var over: Dictionary = cfg.get("streaming", {})
	for k in over:
		out[k] = over[k]
	return out


## Interessenpunkt der Kamera bzw. eines Akteurs (Weltmeter). dir: Blickrichtung (leer = keine).
static func point(pos_m: Vector3, radius_m: float, dir: Vector3 = Vector3.ZERO) -> Dictionary:
	return {"pos": pos_m, "radius_m": radius_m, "dir": dir}


func column_center_m(cx: int, cz: int) -> Vector2:
	var cs := data.cell_size
	return Vector2((float(cx) + 0.5) * data.chunk_dims.x * cs, (float(cz) + 0.5) * data.chunk_dims.z * cs)


## Kürzester Abstand (x/z, Meter) eines Punkts zum Rechteck der Spalte.
func column_distance_m(cx: int, cz: int, pos: Vector2) -> float:
	var cs := data.cell_size
	var x0 := float(cx * data.chunk_dims.x) * cs
	var z0 := float(cz * data.chunk_dims.z) * cs
	var x1 := x0 + data.chunk_dims.x * cs
	var z1 := z0 + data.chunk_dims.z * cs
	var dx := maxf(0.0, maxf(x0 - pos.x, pos.x - x1))
	var dz := maxf(0.0, maxf(z0 - pos.y, pos.y - z1))
	return sqrt(dx * dx + dz * dz)


## Gewünschte Spalten: Vector2i -> Priorität (kleiner = früher). Vorladen in Blickrichtung über einen
## zusätzlichen Punkt; Spalten vor der Kamera bekommen eine bessere Priorität als solche dahinter.
func wanted(points: Array) -> Dictionary:
	var out := {}
	var cc := data.column_chunk_count()
	for pt in points:
		var pos3: Vector3 = pt["pos"]
		var r: float = float(pt.get("radius_m", p["load_radius_m"]))
		var dir3: Vector3 = pt.get("dir", Vector3.ZERO)
		var dir := Vector2(dir3.x, dir3.z)
		var centers := [[Vector2(pos3.x, pos3.z), 0.0]]
		if dir.length() > 1e-6:
			dir = dir.normalized()
			centers.append([Vector2(pos3.x, pos3.z) + dir * float(p["prefetch_m"]), float(p["prefetch_m"]) * 0.5])
		for c in centers:
			var cpos: Vector2 = c[0]
			var cw := data.chunk_dims.x * data.cell_size
			var ch := data.chunk_dims.z * data.cell_size
			var x_lo := maxi(0, floori((cpos.x - r) / cw))
			var x_hi := mini(cc.x - 1, floori((cpos.x + r) / cw))
			var z_lo := maxi(0, floori((cpos.y - r) / ch))
			var z_hi := mini(cc.y - 1, floori((cpos.y + r) / ch))
			for cz in range(z_lo, z_hi + 1):
				for cx in range(x_lo, x_hi + 1):
					var d := column_distance_m(cx, cz, cpos)
					if d > r:
						continue
					var prio := d + float(c[1])
					if dir.length() > 1e-6:
						var to := column_center_m(cx, cz) - Vector2(pos3.x, pos3.z)
						if to.length() > 1e-6:
							prio *= 1.0 - 0.5 * maxf(0.0, dir.dot(to.normalized()))
					var k := Vector2i(cx, cz)
					if not out.has(k) or float(out[k]) > prio:
						out[k] = prio
	return out


## Spalten, die entladen werden dürfen: geladen und von allen Punkten weiter als der Entladeradius
## (bei Akteuren: ihr Radius + Abstand Entlade- zu Laderadius). Weiteste zuerst.
func releasable(points: Array) -> Array:
	var cc := data.column_chunk_count()
	var margin := float(p["unload_radius_m"]) - float(p["load_radius_m"])
	var cand: Array = []
	for cz in cc.y:
		for cx in cc.x:
			if not data.is_column_loaded(cx, cz):
				continue
			var nearest := INF
			var keep := false
			for pt in points:
				var pos3: Vector3 = pt["pos"]
				var r: float = float(pt.get("radius_m", p["load_radius_m"])) + margin
				var d := column_distance_m(cx, cz, Vector2(pos3.x, pos3.z))
				var dir3: Vector3 = pt.get("dir", Vector3.ZERO)
				if Vector2(dir3.x, dir3.z).length() > 1e-6:
					d = minf(d, column_distance_m(cx, cz, Vector2(pos3.x, pos3.z) + Vector2(dir3.x, dir3.z).normalized() * float(p["prefetch_m"])))
				nearest = minf(nearest, d)
				if d <= r:
					keep = true
					break
			if not keep:
				cand.append([nearest, Vector2i(cx, cz)])
	cand.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and (a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))))
	var out: Array = []
	for c in cand:
		out.append(c[1])
	return out


## Ein Schritt: Spalten nach Priorität laden (Budget), ferne Spalten entladen.
## max_loads/max_unloads < 0: ohne Budget. Leere Punkteliste: nichts entladen (nichts zu verlieren).
## Rückgabe {"loaded": [Vector2i], "unloaded": [Vector2i], "pending": int (noch zu laden)}
func update(points: Array, max_loads: int = -2, max_unloads: int = -2) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	if max_loads == -2:
		max_loads = int(p["max_loads_per_update"])
	if max_unloads == -2:
		max_unloads = int(p["max_unloads_per_update"])
	var want := wanted(points)
	var todo: Array = []
	for k in want:
		var kk: Vector2i = k
		if not data.is_column_loaded(kk.x, kk.y):
			todo.append([float(want[k]), kk])
	todo.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and (a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))))
	var loaded: Array = []
	for t in todo:
		if max_loads >= 0 and loaded.size() >= max_loads:
			break
		var k: Vector2i = t[1]
		load_column(k.x, k.y)
		loaded.append(k)
	var unloaded: Array = []
	if not points.is_empty():
		for k in releasable(points):
			if max_unloads >= 0 and unloaded.size() >= max_unloads:
				break
			unload_column(k.x, k.y)
			unloaded.append(k)
	stats["updates"] += 1
	stats["last_update_ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	return {"loaded": loaded, "unloaded": unloaded, "pending": todo.size() - loaded.size()}


func load_column(cx: int, cz: int) -> int:
	var t0 := Time.get_ticks_usec()
	var had := data.column_has_stash(cx, cz)
	var r := LandscapeGenerator.load_column(plan, data, cx, cz, scratch)
	if r < 0:
		return r
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	stats["loads"] += 1
	stats["restored"] += r
	stats["load_ms"] += ms
	stats["max_load_ms"] = maxf(float(stats["max_load_ms"]), ms)
	if on_column_changed.is_valid():
		on_column_changed.call(cx, cz, true, had)
	return r


func unload_column(cx: int, cz: int) -> int:
	var r := data.unload_column(cx, cz)
	if r < 0:
		return r
	stats["unloads"] += 1
	stats["stashed"] += r
	if on_column_changed.is_valid():
		on_column_changed.call(cx, cz, false, r > 0)
	return r


# --- AP3c: Generierung im Hintergrund ---------------------------------------------------------------

## Ein Schritt wie update, aber die Spalten werden im WorkerThreadPool erzeugt (M6a) und im Hauptthread nur
## übergeben (M6b): fertige Ergebnisse nach Priorität, höchstens `max_loads_per_update` je Aufruf; danach
## neue Aufträge (nah und vor der Kamera zuerst), höchstens `max_gen_jobs_in_flight` gleichzeitig.
## Ein Ergebnis wird verworfen, wenn die Spalte inzwischen geladen ist (z. B. sofort vor einer Änderung,
## ensure_loaded_cell) oder nicht mehr gewünscht wird. Das Ergebnis hängt nicht vom Zeitpunkt ab: die
## Generatorausgabe ist fest, zurückgelegte Änderungen kommen erst bei der Übergabe dazu (A3, A8).
## Rückgabe wie update, zusätzlich "in_flight" und "ready".
func update_async(points: Array, max_loads: int = -2, max_unloads: int = -2) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	if max_loads == -2:
		max_loads = int(p["max_loads_per_update"])
	if max_unloads == -2:
		max_unloads = int(p["max_unloads_per_update"])
	var want := wanted(points)
	_collect_gen_jobs()
	# 1. fertige Ergebnisse übergeben (Budget, Priorität)
	var ready: Array = []
	for k in _gen_ready.keys():
		var kk: Vector2i = k
		if data.is_column_loaded(kk.x, kk.y) or not want.has(kk):
			_gen_ready.erase(kk)
			stats["gen_discarded"] += 1
			continue
		ready.append([float(want[kk]), kk])
	ready.sort_custom(_prio_less)
	var loaded: Array = []
	for rr in ready:
		if max_loads >= 0 and loaded.size() >= max_loads:
			break
		var k: Vector2i = rr[1]
		var out: Dictionary = _gen_ready[k]
		_gen_ready.erase(k)
		if install_column(k.x, k.y, out) >= 0:
			loaded.append(k)
	# 2. neue Aufträge
	var todo: Array = []
	for k in want:
		var kk: Vector2i = k
		if not data.is_column_loaded(kk.x, kk.y) and not _gen_jobs.has(kk) and not _gen_ready.has(kk):
			todo.append([float(want[k]), kk])
	todo.sort_custom(_prio_less)
	var limit := int(p["max_gen_jobs_in_flight"])
	var submitted := 0
	for tt in todo:
		if _gen_jobs.size() >= limit or (not bool(p["gen_threaded"]) and submitted >= limit):
			break
		_submit_gen(tt[1])
		submitted += 1
	if not bool(p["gen_threaded"]):
		_collect_gen_jobs()
	# 3. entladen wie update
	var unloaded: Array = []
	if not points.is_empty():
		for k in releasable(points):
			if max_unloads >= 0 and unloaded.size() >= max_unloads:
				break
			unload_column(k.x, k.y)
			unloaded.append(k)
	stats["updates"] += 1
	stats["last_update_ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
	var pending := 0
	for k in want:
		var kk: Vector2i = k
		if not data.is_column_loaded(kk.x, kk.y):
			pending += 1
	return {"loaded": loaded, "unloaded": unloaded, "pending": pending, "in_flight": _gen_jobs.size(), "ready": _gen_ready.size(), "submitted": submitted}


static func _prio_less(a: Array, b: Array) -> bool:
	var ka: Vector2i = a[1]
	var kb: Vector2i = b[1]
	return a[0] < b[0] or (a[0] == b[0] and (ka.y < kb.y or (ka.y == kb.y and ka.x < kb.x)))


func _submit_gen(k: Vector2i) -> void:
	var jp := LandscapeGenerator.job_plan(plan)
	var cdims := data.chunk_dims
	var ncy := data.chunk_count.y
	var out := {}
	stats["gen_submitted"] += 1
	if bool(p["gen_threaded"]):
		var task := WorkerThreadPool.add_task(func(): _gen_job_body(jp, cdims, ncy, k.x, k.y, out), false, "Chunk-Spalte erzeugen")
		_gen_jobs[k] = {"task": task, "out": out}
	else:
		_gen_job_body(jp, cdims, ncy, k.x, k.y, out)
		_gen_ready[k] = out


## Läuft im WorkerThreadPool: nur der eigene Plan und eigene Felder, kein Zugriff auf VoxelData.
static func _gen_job_body(jp: Dictionary, cdims: Vector3i, ncy: int, cx: int, cz: int, out: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	out["chunks"] = LandscapeGenerator.column_cells(jp, cdims, ncy, cx, cz)
	out["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0


func _collect_gen_jobs() -> void:
	for k in _gen_jobs.keys():
		var j: Dictionary = _gen_jobs[k]
		if not WorkerThreadPool.is_task_completed(int(j["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(j["task"]))
		_gen_jobs.erase(k)
		_gen_ready[k] = j["out"]


## Übergibt ein fertiges Ergebnis (Hauptthread). Rückgabe wie load_column; -1 = schon geladen (verworfen).
func install_column(cx: int, cz: int, out: Dictionary) -> int:
	var t0 := Time.get_ticks_usec()
	var had := data.column_has_stash(cx, cz)
	var r := data.install_column(cx, cz, out.get("chunks", []))
	if r < 0:
		stats["gen_discarded"] += 1
		return r
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var gms := float(out.get("ms", 0.0))
	stats["loads"] += 1
	stats["gen_installed"] += 1
	stats["restored"] += r
	stats["install_ms"] += ms
	stats["max_install_ms"] = maxf(float(stats["max_install_ms"]), ms)
	stats["gen_job_ms"] += gms
	stats["max_gen_job_ms"] = maxf(float(stats["max_gen_job_ms"]), gms)
	if on_column_changed.is_valid():
		on_column_changed.call(cx, cz, true, had)
	return r


## Wartet auf alle laufenden Erzeugungsaufträge. discard = true: Ergebnisse verwerfen (Neuerzeugung, Ende).
func wait_gen_jobs(discard: bool = false) -> void:
	for k in _gen_jobs.keys():
		WorkerThreadPool.wait_for_task_completion(int(_gen_jobs[k]["task"]))
		if discard:
			stats["gen_discarded"] += 1
		else:
			_gen_ready[k] = _gen_jobs[k]["out"]
	_gen_jobs.clear()
	if discard:
		stats["gen_discarded"] += _gen_ready.size()
		_gen_ready.clear()


## Bis alle gewünschten Spalten geladen sind (Tests, Bildschirmfotos). Rückgabe: Anzahl Runden.
func finish_async(points: Array, max_rounds: int = 100000) -> int:
	var rounds := 0
	while rounds < max_rounds:
		var r := update_async(points, -2, 0)
		rounds += 1
		if int(r["pending"]) == 0 and _gen_jobs.is_empty():
			break
		if not _gen_jobs.is_empty():
			OS.delay_usec(200)
	return rounds


func gen_in_flight() -> int:
	return _gen_jobs.size()


func gen_ready_count() -> int:
	return _gen_ready.size()


## Lädt die Spalte der Zelle sofort (z. B. vor einer Änderung). false außerhalb der Welt.
func ensure_loaded_cell(c: Vector3i) -> bool:
	if c.x < 0 or c.z < 0 or c.x >= data.size.x or c.z >= data.size.z:
		return false
	var cx := c.x >> data.chunk_shift.x
	var cz := c.z >> data.chunk_shift.z
	if not data.is_column_loaded(cx, cz):
		load_column(cx, cz)
	return true


## Lädt alle Spalten mit zurückgelegten Änderungen (vor dem Speichern: dann ist das Gelände zellgenau).
func load_stashed() -> int:
	var n := 0
	var cc := data.column_chunk_count()
	for cz in cc.y:
		for cx in cc.x:
			if not data.is_column_loaded(cx, cz) and data.column_has_stash(cx, cz):
				load_column(cx, cz)
				n += 1
	return n


func loaded_columns() -> int:
	var cc := data.column_chunk_count()
	return cc.x * cc.y - data.unloaded_column_count()


func summary() -> Dictionary:
	var cc := data.column_chunk_count()
	var st := stats.duplicate()
	st["columns"] = cc.x * cc.y
	st["loaded_columns"] = loaded_columns()
	st["stash"] = data.stashed_count()
	st["gen_in_flight"] = _gen_jobs.size()
	st["gen_ready"] = _gen_ready.size()
	return st
