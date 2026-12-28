class_name FarRunner
extends RefCounted
## Alpha 1.17 (Plan W5): rechnet die begonnenen Inseln einer Welt, die gerade niemand bespielt, bis zur Weltzeit nach – mit DEMSELBEN Modell
## wie das Spiel, aber in groben Schritten (0,25 s statt 1/60 s) und ohne Darstellung und Sprachmodell. Kein zweites, vereinfachtes Modell.
## Die Insel, die am weitesten zurückliegt, ist zuerst dran. Höchstens max_loaded Inseln stehen gleichzeitig im Speicher; andere liegen als
## Spielstand auf der Platte. Gespeichert wird, wenn ein Boot ablegt oder ankommt, nach save_every_s Weltzeit und am Ende.
## Eigener Prozess: FarMain. Ohne ihn rechnet das Spiel selbst nach, wenn der Spieler auf eine Insel wechselt.

const DT := 0.25

var slug: String = ""
var db: DefinitionDB
var played: int = 0                 # diese Insel rechnet das Spiel – hier nie anfassen
var first: int = 0                  # diese Insel zuerst (der Spieler will auf sie wechseln)
var max_loaded: int = 3
var save_every_s: float = 600.0
var loaded: Dictionary = {}         # Nr → {"life", "nodes", "saved_t", "used"}
var times: Dictionary = {}          # Nr → erreichte Zeit
var errors: Array = []
var due_new: Dictionary = {}        # unberührte Insel → Weltzeit, zu der das erste Boot dort ankommt
var steps: int = 0
var _use: int = 0


func setup(p_slug: String, p_db: DefinitionDB, p_played: int) -> bool:
	slug = p_slug
	db = p_db
	played = p_played
	return refresh()


## Verzeichnis neu lesen: welche Inseln gibt es, wie weit sind sie?
func refresh() -> bool:
	var idx := WorldStore.load_index(slug)
	if idx.is_empty():
		errors.append("Welt „%s“ nicht gefunden." % slug)
		return false
	for e in WorldStore.map_of(idx).islands:
		var n := int(e["nr"])
		if n == played or times.has(n) or not WorldStore.has_island(slug, n):
			continue
		var s := WorldStore.read_json(Archipelago.summary_path(slug, n))
		times[n] = float(s.get("t", 0.0))
	due_new.clear()
	for v in WorldStore.voyages(slug):
		var to := int(v["to"])
		if to != played and not times.has(to) and not WorldStore.has_island(slug, to):
			due_new[to] = minf(float(due_new.get(to, INF)), float(v["t1"]))
	return true


## Boote, die zu unberührten Inseln fahren: ist eines da, beginnt die Insel zur Weltzeit der Ankunft – leer, die Ankömmlinge sind die ersten.
func _found(target_t: float) -> void:
	for n in due_new.keys():
		if float(due_new[n]) > target_t:
			continue
		var t := float(due_new[n])
		due_new.erase(n)
		while loaded.size() >= max_loaded:
			release(int(loaded.keys()[0]))
		var e := make_env(db)
		var r := Archipelago.begin_island(e["life"], WorldStore.load_index(slug), int(n), t, 0)
		if not r.get("ok", false):
			errors.append("Insel %d beginnen: %s" % [int(n), str(r.get("message", ""))])
			free_env(e)
			continue
		_use += 1
		e["saved_t"] = t
		e["used"] = _use
		loaded[int(n)] = e
		times[int(n)] = t
		_save(int(n))


func behind_s(target_t: float) -> float:
	var b := 0.0
	for n in times:
		b = maxf(b, target_t - float(times[n]))
	return b


func _next(target_t: float) -> int:
	if first != 0 and times.has(first) and float(times[first]) < target_t - DT * 0.5:
		return first
	var best := 0
	var bt := target_t - DT * 0.5
	for n in times:
		var t := float(times[n])
		if loaded.has(n):
			t -= 120.0          # was schon im Speicher steht, bekommt etwas Vorrang (weniger Laden und Speichern)
		if float(times[n]) < target_t - DT * 0.5 and t < bt:
			bt = t
			best = n
	return best


## Rechnet höchstens budget_ms Millisekunden weiter (< 0 = bis zum Ziel). Rückgabe {"done", "behind_s"}.
func advance(target_t: float, budget_ms: float = -1.0) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	if not due_new.is_empty():
		_found(target_t)
	while true:
		var n := _next(target_t)
		if n == 0:
			return {"done": true, "behind_s": 0.0}
		var e := _load(n)
		if e.is_empty():
			times.erase(n)          # nicht ladbar: Fehler steht in errors, die übrigen laufen weiter
			continue
		var life: LifeSimulation = e["life"]
		var chunk := 0
		while life.ctx.now() < target_t - DT * 0.5 and chunk < 240:
			life.step(minf(DT, target_t - life.ctx.now()))
			steps += 1
			chunk += 1
			if life.ctx.archipelago.want_save:
				_save(n)
			if budget_ms >= 0.0 and float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
				times[n] = life.ctx.now()
				return {"done": false, "behind_s": behind_s(target_t)}
		times[n] = life.ctx.now()
		if life.ctx.now() - float(e["saved_t"]) >= save_every_s:
			_save(n)
	return {"done": true, "behind_s": 0.0}


## Nur eine bestimmte Insel weiterrechnen (Wechsel des Spielers).
func advance_one(n: int, target_t: float, budget_ms: float = -1.0) -> bool:
	var t0 := Time.get_ticks_usec()
	if not due_new.is_empty():
		_found(target_t)
	var e := _load(n)
	if e.is_empty():
		times.erase(n)
		return true
	var life: LifeSimulation = e["life"]
	while life.ctx.now() < target_t - DT * 0.5:
		life.step(minf(DT, target_t - life.ctx.now()))
		steps += 1
		if life.ctx.archipelago.want_save:
			_save(n)
		if budget_ms >= 0.0 and float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			break
	times[n] = life.ctx.now()
	return float(times[n]) >= target_t - DT * 0.5


func _load(n: int) -> Dictionary:
	_use += 1
	if loaded.has(n):
		loaded[n]["used"] = _use
		return loaded[n]
	while loaded.size() >= max_loaded:
		var old := 0
		var ou := 1 << 60
		for k in loaded:
			if int(loaded[k]["used"]) < ou:
				ou = int(loaded[k]["used"])
				old = k
		release(old)
	var e := make_env(db)
	var r := SaveManager.load_into(e["life"], WorldStore.island_path(slug, n))
	if not r.get("ok", false):
		errors.append("Insel %d: %s" % [n, str(r.get("message", ""))])
		free_env(e)
		return {}
	e["saved_t"] = (e["life"] as LifeSimulation).ctx.now()
	e["used"] = _use
	loaded[n] = e
	times[n] = e["saved_t"]
	return e


## Eine Insel ohne Darstellung: dieselben Bausteine wie die Spielszene, nur nicht im Szenenbaum.
static func make_env(p_db: DefinitionDB) -> Dictionary:
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	var life := LifeSimulation.new()
	life.setup(sim, p_db, world, objs, AIService.disabled())
	return {"life": life, "nodes": [sim, world, objs]}


static func free_env(e: Dictionary) -> void:
	(e["life"] as LifeSimulation).dispose()
	for n in e["nodes"]:
		if is_instance_valid(n):
			(n as Node).free()
	e.clear()


func _save(n: int) -> bool:
	var life: LifeSimulation = loaded[n]["life"]
	var r := Archipelago.save_island(life)
	if not r.get("ok", false):
		errors.append("Insel %d speichern: %s" % [n, str(r.get("message", ""))])
		return false
	loaded[n]["saved_t"] = life.ctx.now()
	return true


## Insel speichern und aus dem Speicher nehmen.
func release(n: int) -> void:
	if not loaded.has(n):
		return
	_save(n)
	var e: Dictionary = loaded[n]
	loaded.erase(n)
	free_env(e)


func save_all() -> void:
	for n in loaded:
		if (loaded[n]["life"] as LifeSimulation).ctx.now() > float(loaded[n]["saved_t"]) + 1e-6:
			_save(n)


func dispose() -> void:
	for n in loaded.keys():
		release(n)


# ── Verständigung zwischen Spiel und Fernrechner ──

static func order_path(p_slug: String) -> String:
	return WorldStore.far_dir(p_slug) + "/ziel.json"


static func state_path(p_slug: String) -> String:
	return WorldStore.far_dir(p_slug) + "/stand.json"


## Auftrag des Spiels: bis zu welcher Weltzeit, welche Insel spielt es selbst, welche zuerst, weiterlaufen oder Schluss.
static func write_order(p_slug: String, t: float, p_played: int, p_first: int = 0, stop: bool = false, seq: int = 0) -> void:
	WorldStore.write_json(order_path(p_slug), {"t": t, "played": p_played, "first": p_first, "stop": stop, "seq": seq, "real": Time.get_unix_time_from_system()})


func state(target_t: float, status: String, seq: int) -> Dictionary:
	var ts := {}
	for n in times:
		ts[str(n)] = times[n]
	return {"status": status, "seq": seq, "t": target_t, "times": ts, "behind_s": behind_s(target_t), "steps": steps, "errors": errors.slice(-5), "real": Time.get_unix_time_from_system(), "pid": OS.get_process_id()}
