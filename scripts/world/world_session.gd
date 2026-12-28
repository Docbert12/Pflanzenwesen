class_name WorldSession
extends RefCounted
## Alpha 1.17 (Plan W3–W5, AP6): eine laufende Inselwelt in der Spielszene. Öffnet die bespielte Insel (laden oder neu beginnen), hält das
## Verzeichnis der Welt aktuell, startet den Fernrechner für die übrigen Inseln, gibt ihm die Weltzeit und wechselt auf Wunsch die Insel.
## Weltzeit = Zeit der bespielten Insel. Geht der eigene Prozess nicht, laufen die anderen Inseln erst beim Wechsel nach (hier, mit Anzeige).

static var use_process: bool = true          # Tests schalten den eigenen Prozess aus

var life: LifeSimulation
var index: Dictionary = {}
var slug: String = ""
var nr: int = 0
var far_pid: int = -1
var far_state: Dictionary = {}
var far_note: String = ""
var switching: Dictionary = {}               # {} oder {"to", "phase", "t", "since", "behind0"}
var started_new: bool = false
var _seq: int = 0
var _runner: FarRunner = null
var _acc_order: float = 0.0
var _acc_index: float = 0.0
var _far_started: float = 0.0


# ── Öffnen und schließen ──────────────────────────

## Rückgabe {"ok", "message"}. start_population: Startzahl einer neuen Insel (−1 = üblich, 0 = leer).
func open(p_life: LifeSimulation, p_slug: String, p_nr: int, start_population: int = -1) -> Dictionary:
	life = p_life
	slug = p_slug
	nr = p_nr
	index = WorldStore.load_index(slug)
	if index.is_empty():
		return {"ok": false, "message": "Die Welt „%s“ gibt es nicht." % slug}
	if WorldStore.map_of(index).island(nr).is_empty():
		return {"ok": false, "message": "Insel %d gibt es in dieser Welt nicht." % nr}
	_wait_for_old_runner()
	var msg := ""
	if WorldStore.has_island(slug, nr):
		var path := WorldStore.island_path(slug, nr)
		var r := SaveManager.load_into(life, path)
		if not r.get("ok", false):
			return {"ok": false, "message": str(r.get("message", "")), "code": r.get("code", ""), "path": path}
		msg = str(r["message"])
	else:
		var r2 := Archipelago.begin_island(life, index, nr, float(index.get("time_s", 0.0)), start_population)
		if not r2.get("ok", false):
			return {"ok": false, "message": str(r2.get("message", ""))}
		(index["islands"] as Dictionary)[str(nr)] = {"started_t": life.ctx.now(), "by": "spieler"}
		WorldStore.save_index(index)
		Archipelago.save_island(life)
		started_new = true
		msg = "Neue Insel „%s“ (%s): %s" % [island_name(nr), str(WorldMap.zone_at_lat(float(WorldStore.map_of(index).island(nr)["lat"]))["name"]), str(r2["message"])]
	index["played"] = nr
	index["time_s"] = life.ctx.now()
	WorldStore.save_index(index)
	start_far()
	return {"ok": true, "message": msg}


## Läuft noch ein Fernrechner einer früheren Sitzung (er speichert gerade), kurz warten: zwei dürfen nie dieselbe Insel rechnen.
func _wait_for_old_runner() -> void:
	for i in 600:
		var s := WorldStore.read_json(FarRunner.state_path(slug))
		if s.is_empty() or str(s.get("status", "")) in ["fertig", "fehler"] or Time.get_unix_time_from_system() - float(s.get("real", 0.0)) > 15.0:
			return
		if i == 0:
			var o := WorldStore.read_json(FarRunner.order_path(slug))
			FarRunner.write_order(slug, float(o.get("t", 0.0)), int(o.get("played", 0)), 0, true, int(o.get("seq", 0)) + 1)
		OS.delay_msec(100)


## Begonnene Inseln außer der bespielten. Eine Insel beginnt auch, wenn ein Boot dort ankommt (FarRunner) – dann steht sie noch nicht im Verzeichnis.
func others() -> Array:
	var out: Array = []
	for e in WorldStore.map_of(index).islands:
		var n := int(e["nr"])
		if n == nr or not WorldStore.has_island(slug, n):
			continue
		out.append(n)
		if not (index["islands"] as Dictionary).has(str(n)):
			var s := WorldStore.read_json(Archipelago.summary_path(slug, n))
			(index["islands"] as Dictionary)[str(n)] = {"started_t": float(s.get("started_t", 0.0)), "by": "siedler"}
	return out


## Gibt es für den Fernrechner etwas zu tun? Andere Inseln oder ein Boot, das unterwegs zu einer unberührten ist.
func _far_needed() -> bool:
	if not others().is_empty():
		return true
	for v in WorldStore.voyages(slug):
		if int(v["to"]) != nr:
			return true
	return false


func start_far() -> void:
	far_pid = -1
	_seq = int(WorldStore.read_json(FarRunner.order_path(slug)).get("seq", 0)) + 1
	if not _far_needed():
		far_note = "keine andere Insel begonnen"
		return
	if not use_process:
		far_note = "werden beim Wechsel nachgerechnet"
		return
	FarRunner.write_order(slug, life.ctx.now(), nr, 0, false, _seq)
	far_pid = FarMain.launch(slug)
	_far_started = Time.get_unix_time_from_system()
	far_note = "rechnet mit" if far_pid > 0 else "eigener Prozess nicht möglich – werden beim Wechsel nachgerechnet"


func save() -> Dictionary:
	index["time_s"] = life.ctx.now()
	WorldStore.save_index(index)
	return Archipelago.save_island(life)


## Szene verlassen: der Fernrechner speichert und endet von selbst.
func close() -> void:
	if life != null and life.ctx != null and life.game_ready:
		FarRunner.write_order(slug, life.ctx.now(), nr, 0, true, _seq + 1)


# ── Laufend ───────────────────────────────────────

## Je Bild. Rückgabe true = die Szene muss neu geöffnet werden (Wechsel fertig, Ziel in switching.to).
func process(delta: float) -> bool:
	if not switching.is_empty():
		return _switch_step()
	if life.ctx.archipelago.want_save:
		save()
		if far_pid <= 0 and use_process:
			start_far()          # ein Boot ist unterwegs: jetzt gibt es dort etwas zu rechnen
	_acc_order += delta
	_acc_index += delta
	if _acc_order >= 1.5 and far_pid > 0:
		_acc_order = 0.0
		FarRunner.write_order(slug, life.ctx.now(), nr, 0, false, _seq)
		far_state = WorldStore.read_json(FarRunner.state_path(slug))
		var age := Time.get_unix_time_from_system() - float(far_state.get("real", 0.0))
		if age > 60.0 and Time.get_unix_time_from_system() - _far_started > 60.0:
			far_note = "Fernrechner antwortet nicht – andere Inseln werden beim Wechsel nachgerechnet"
			far_pid = -1
		else:
			far_note = "rechnet mit" if float(far_state.get("behind_s", 0.0)) < life.ctx.day_night.day_length_s else "liegt %.1f Tage zurück" % (float(far_state["behind_s"]) / life.ctx.day_night.day_length_s)
	if _acc_index >= 20.0:
		_acc_index = 0.0
		others()
		index["time_s"] = life.ctx.now()
		WorldStore.save_index(index)
	return false


func request_switch(to: int) -> Dictionary:
	if to == nr or not switching.is_empty():
		return {"ok": false, "message": "Diese Insel wird schon bespielt."}
	if WorldStore.map_of(index).island(to).is_empty():
		return {"ok": false, "message": "Diese Insel gibt es nicht."}
	switching = {"to": to, "phase": "speichern", "t": life.ctx.now(), "since": Time.get_unix_time_from_system(), "seen": Time.get_unix_time_from_system()}
	return {"ok": true, "message": "Wechsel nach „%s“ …" % island_name(to)}


func _switch_step() -> bool:
	var to := int(switching["to"])
	var t := float(switching["t"])
	var now := Time.get_unix_time_from_system()
	match str(switching["phase"]):
		"speichern":
			var r := save()
			if not r.get("ok", false):
				switching = {}
				far_note = "Wechsel abgebrochen: " + str(r.get("message", ""))
				return false
			_seq += 1
			FarRunner.write_order(slug, t, nr, to, true, _seq)
			switching["phase"] = "warten" if far_pid > 0 else "selbst"
		"warten":
			far_state = WorldStore.read_json(FarRunner.state_path(slug))
			if now - float(switching.get("beat", 0.0)) > 5.0:
				switching["beat"] = now
				FarRunner.write_order(slug, t, nr, to, true, _seq)          # der Auftrag bleibt frisch, solange nachgerechnet wird
			if int(far_state.get("seq", 0)) == _seq and str(far_state.get("status", "")) == "fertig":
				switching["phase"] = "fertig"
			elif now - maxf(float(far_state.get("real", 0.0)), float(switching["since"])) > 90.0:
				if far_pid > 0 and OS.is_process_running(far_pid):
					OS.kill(far_pid)          # eigener, hängender Fernrechner; seine letzten Spielstände liegen vor
				far_pid = -1
				switching["phase"] = "selbst"
		"selbst":
			if _runner == null:
				_runner = FarRunner.new()
				_runner.max_loaded = 1
				_runner.setup(slug, life.db, nr)
			if not _runner.times.has(to) or _runner.advance_one(to, t, 60.0):
				_runner.dispose()
				_runner = null
				switching["phase"] = "fertig"
		"fertig":
			return true
	return false


func switch_text() -> String:
	if switching.is_empty():
		return ""
	var to := int(switching["to"])
	var rest := 0.0
	var ts: Dictionary = far_state.get("times", {}) if _runner == null else {str(to): _runner.times.get(to, float(switching["t"]))}
	if ts.has(str(to)):
		rest = maxf(0.0, float(switching["t"]) - float(ts[str(to)]))
	var s := "Wechsel nach „%s“" % island_name(to)
	match str(switching["phase"]):
		"speichern": return s + ": Insel wird gespeichert …"
		"warten", "selbst": return s + (": noch %.1f Tage nachzurechnen …" % (rest / life.ctx.day_night.day_length_s) if rest > 1.0 else ": die anderen Inseln werden gespeichert …")
	return s + " …"


# ── Auskunft ──────────────────────────────────────

func island_name(p_nr: int) -> String:
	return str(WorldStore.map_of(index).island(p_nr).get("name", "Insel %d" % p_nr))


## Stand jeder Insel für das Fenster: [{"nr", "name", "lat", "zone", "state" (bespielt|begonnen|unberührt), "alive", "t", "development", "dist_m"}].
func overview() -> Array:
	var out: Array = []
	var m := WorldStore.map_of(index)
	for e in m.islands:
		var n := int(e["nr"])
		var o := {"nr": n, "name": e["name"], "lat": e["lat"], "zone": str(WorldMap.zone_at_lat(float(e["lat"]))["name"]), "size_m": e["size_m"], "dist_m": m.distance_m(nr, n), "state": "unberührt", "alive": 0, "t": 0.0, "development": 0, "date": ""}
		if n == nr:
			o["state"] = "bespielt"
			o.merge(life.ctx.archipelago.summary(), true)
		elif (index["islands"] as Dictionary).has(str(n)):
			o["state"] = "begonnen"
			var s := WorldStore.read_json(Archipelago.summary_path(slug, n))
			for k in ["alive", "t", "development", "date"]:
				if s.has(k):
					o[k] = s[k]
			var live := float((far_state.get("times", {}) as Dictionary).get(str(n), 0.0))
			o["t"] = maxf(float(o["t"]), live)
		out.append(o)
	return out


## Boote auf See: [{"id", "from", "to", "crew", "t1", "why"}] – gemeldete Reisen; der Ausgang einer verlorenen Fahrt bleibt bis dahin offen.
func at_sea() -> Array:
	var out: Array = []
	for v in WorldStore.voyages(slug) + life.ctx.archipelago.outbox:
		out.append({"id": v["id"], "from": int(v["from"]), "to": int(v.get("meant", v["to"])), "crew": (v["crew"] as Array).size(), "t1": float(v["t1"]), "t0": float(v["t0"]), "why": str(v["why"])})
	return out
