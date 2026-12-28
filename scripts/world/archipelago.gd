class_name Archipelago
extends RefCounted
## Alpha 1.17 (docs/plan_alpha_1_17.md W3–W8): eine Insel als Teil einer Welt (ctx.archipelago). Kennt ihre Nummer und die Weltkarte, sieht
## Nachbarinseln am Horizont, schickt Boote über das Meer und nimmt ankommende auf. Welche Insel gerade wer rechnet (Spiel oder
## Fernrechnung), ist hier gleich: beide benutzen diese Klasse und save_island(). Außerhalb einer Inselwelt ist sie aus (nr = 0).
##
## Genau einmal: Eine Abfahrt steht im Spielstand der Insel (outbox), bevor die Reisedatei entsteht. Eine Reisedatei verschwindet erst,
## nachdem die Ankunftsinsel mit Boot und Besatzung gespeichert ist. Bricht das Programm dazwischen ab, wird beim nächsten Mal nur
## nachgeholt, was fehlt; doppelte Ankünfte verhindert die Liste „received“.

var ctx: LifeContext
var cfg: Dictionary = {}
var slug: String = ""
var nr: int = 0                       # 0 = kein Teil einer Welt
var world_seed: int = 0
var small: bool = false
var started_t: float = 0.0            # Weltzeit, zu der diese Insel begann
var next_voyage: int = 1
var outbox: Array = []                # Reisen, deren Datei noch geschrieben werden muss
var received: Array = []              # Kennungen schon angekommener Reisen
var to_drop: Array = []               # Dateien, die nach dem nächsten Speichern weg können (nicht gespeichert)
var contacts: Dictionary = {}         # Insel → {"t", "boats", "crew"}: wer von dort kam
var want_save: bool = false
var stats := {"departed": 0, "arrived": 0, "lost": 0, "returned": 0}
var _scan_t: float = -1.0
var _files: Dictionary = {}           # Dateiname → {"id", "to", "t1"} (gelesen)


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func on() -> bool:
	return nr > 0


## Diese Insel gehört zur Welt slug und hat dort die Nummer p_nr.
func bind(index: Dictionary, p_nr: int) -> void:
	slug = str(index["slug"])
	nr = p_nr
	world_seed = int(index["seed"])
	small = bool(index.get("small", false))


func map() -> WorldMap:
	return WorldMap.of(world_seed, small)


## Eine noch unberührte Insel der Welt beginnen: neues Spiel auf ihrer Vorlage zur Weltzeit t, ohne Vergangenheit nachzuholen.
## start_population: −1 = übliche Startzahl, 0 = leer (Ankömmlinge aus einem Boot sind dann die ersten Wesen).
static func begin_island(life: LifeSimulation, index: Dictionary, p_nr: int, t: float, start_population: int) -> Dictionary:
	var tid := WorldMap.template_id(int(index["seed"]), p_nr, bool(index.get("small", false)))
	life.start_time_s = t
	life.start_choice = start_population
	life.start_empty = start_population == 0
	var r := life.new_game(MapTemplate.load_id(tid).default_seed, tid)
	if r.get("ok", false):
		life.ctx.archipelago.bind(index, p_nr)
		life.ctx.archipelago.started_t = life.ctx.now()
	return r


func name_of(p_nr: int) -> String:
	return str(map().island(p_nr).get("name", "Insel %d" % p_nr))


func _c(sec: String) -> Dictionary:
	return cfg.get(sec, {})


func tick(_dt: float) -> void:
	if nr == 0:
		return
	var now := ctx.now()
	if _scan_t >= 0.0 and now - _scan_t < 5.0 and now >= _scan_t:
		return
	_scan_t = now
	_inbox(now)


# ── Rand und Richtung ─────────────────────────────

func size_m() -> Vector2:
	return Vector2(float(ctx.nav.w), float(ctx.nav.d)) * ctx.nav.cell


## Richtung einer anderen Insel in Weltachsen (x, z) dieser Insel.
func dir_to(p_nr: int) -> Vector2:
	return WorldMap.to_world(map().direction(nr, p_nr))


func edge_distance(p: Vector3) -> float:
	var s := size_m()
	return minf(minf(p.x, s.x - p.x), minf(p.z, s.y - p.z))


func at_edge(p: Vector3) -> bool:
	return edge_distance(p) <= float(_c("edge").get("margin_m", 3.0)) + 0.8


## Stelle am Kartenrand in einer Richtung, die für einen Tiefgang tief genug ist. Vector3.INF = keine (kein Meer dort).
func edge_point(dir: Vector2, need: float) -> Vector3:
	var s := size_m()
	var m := float(_c("edge").get("margin_m", 3.0))
	var c := s * 0.5
	for k in 40:          # zuerst genau in der Richtung, dann abwechselnd links und rechts davon
		var a := deg_to_rad(4.5 * float((k + 1) / 2)) * (1.0 if k % 2 == 0 else -1.0)
		var d := dir.rotated(a)
		var t := minf((c.x - m) / maxf(1e-6, absf(d.x)), (c.y - m) / maxf(1e-6, absf(d.y)))
		var p := c + d * t
		var q := Vector3(p.x, 0, p.y)
		var col := ctx.nav.world_to_col(q)
		if ctx.nav.in_bounds(col) and ctx.nav.water_depth(col) >= need:
			q.y = ctx.boats.surface_y(q)
			return q
	return Vector3.INF


# ── Horizont ──────────────────────────────────────

func known(cr: Creature) -> Dictionary:
	return (cr.tech.get("islands", {}) as Dictionary).get("known", {})


func _known_of(cr: Creature) -> Dictionary:
	if not cr.tech.has("islands"):
		cr.tech["islands"] = {"home": nr, "ids": {}, "parked": {}, "known": {}}
	return cr.tech["islands"]["known"]


## Sichtweite aufs Meer [m] bei diesem Wetter und Licht.
func sight_m() -> float:
	var hc := _c("horizon")
	if ctx.climate == null or not ctx.climate.enabled or ctx.day_night.light(ctx.now()) < float(hc.get("min_light", 0.35)):
		return 0.0
	return float(hc.get("clear_m", 6000.0)) * float((hc.get("by_kind", {}) as Dictionary).get(ctx.climate.weather.kind, 0.5))


## Ein Wesen am Ufer schaut aufs Meer: sieht es eine Insel, merkt es sich Richtung und eine geschätzte Entfernung. Rückgabe: neu gesehene.
func look_out(cr: Creature) -> Array:
	var out: Array = []
	var r := sight_m()
	if nr == 0 or r <= 0.0 or not _near_sea(cr.position, float(_c("horizon").get("shore_m", 7.0))):
		return out
	var s := size_m() * 0.5
	var at := Vector2(cr.position.x - s.x, cr.position.z - s.y)
	for n in map().neighbours(nr, r):
		var d := dir_to(int(n["nr"]))
		if at.length() > 4.0 and absf(rad_to_deg(at.angle_to(d))) > float(_c("horizon").get("max_angle_deg", 70.0)):
			continue          # die eigene Insel ist im Weg
		var kn := _known_of(cr)
		var key := str(int(n["nr"]))
		if kn.has(key):
			kn[key]["t"] = snappedf(ctx.now(), 0.1)
			continue
		var g := float(_c("horizon").get("guess_error", 0.25))
		kn[key] = {"t": snappedf(ctx.now(), 0.1), "t0": snappedf(ctx.now(), 0.1), "dist_m": snappedf(float(n["dist_m"]) * cr.rng.randf_range(1.0 - g, 1.0 + g), 10.0), "dir": [snappedf(d.x, 0.001), snappedf(d.y, 0.001)], "visited": false, "src": "gesehen"}
		out.append(int(n["nr"]))
	return out


func _near_sea(p: Vector3, r: float) -> bool:
	var m: PackedByteArray = ctx.world.sea_mask
	if m.is_empty():
		return false
	var c0 := ctx.nav.world_to_col(p)
	var n := int(ceilf(r / ctx.nav.cell))
	for dz in range(-n, n + 1, 2):
		for dx in range(-n, n + 1, 2):
			var q := c0 + Vector2i(dx, dz)
			if ctx.nav.in_bounds(q) and m[q.x + ctx.nav.w * q.y] == 1 and Vector2(dx, dz).length() * ctx.nav.cell <= r:
				return true
	return false


# ── Abfahrt ───────────────────────────────────────

## Geschätzte Dauer [s] und Nahrungsbedarf [J] einer Überfahrt mit diesem Boot und dieser Besatzung: Rechnung mit dem Wind von jetzt und
## wechselnden Richtungen, gepaddelt wird nur bei Tag und mit Pausen (work_share), das Segel zieht auch nachts.
func estimate(boat_id: int, crew: Array, to: int) -> Dictionary:
	var dir := dir_to(to)
	var bs: BoatSystem = ctx.boats
	var day := clampf(float(ctx.day_night.day_length_h(ctx.now())) / 24.0 - 0.08, 0.1, 0.95)
	var work := float(_c("sea").get("work_share", 0.6)) * day
	# Der Wind dreht unterwegs: ein Teil der Fahrt mit dem Wind von jetzt, der Rest mit gleich starkem Wind aus allen Richtungen
	var now_part := float(_c("sea").get("wind_now_share", 0.35))
	var with := bs.speed_with(boat_id, dir, crew, bs.wind_from(), bs.wind_m_s(), 50.0)
	var sail := bs.speed_with(boat_id, dir, [], bs.wind_from(), bs.wind_m_s(), 50.0)
	var v := (float(with["v"]) * work + float(sail["v"]) * (1.0 - work)) * now_part
	for k in 4:
		var f := bs.wind_from().rotated(TAU / 4.0 * float(k))
		v += (float(bs.speed_with(boat_id, dir, crew, f, bs.wind_m_s(), 50.0)["v"]) * work + float(bs.speed_with(boat_id, dir, [], f, bs.wind_m_s(), 50.0)["v"]) * (1.0 - work)) * (1.0 - now_part) / 4.0
	if v < float(_c("sea").get("min_speed", 0.05)):
		return {"ok": false, "why": str(with.get("why", "")) if str(with.get("why", "")) != "" else "kommt nicht voran"}
	var t := map().distance_m(nr, to) / v
	var mc: Dictionary = ctx.c("metabolism")
	var need := 0.0
	for cr in crew:
		var p: float = float(mc.get("basal_w_per_kg", 1.0)) * cr.living_kg() + float(mc.get("leaf_upkeep_w", 0.25)) * float(cr.caps.get("leaf_count", 0))
		p += float(bs.cfg.get("paddle", {}).get("w_per_kg", 1.8)) * cr.mass_kg * work
		var lw: float = Photosynthesis.power_w(float(cr.caps.get("leaf_area_m2", 0.0)), 0.6, 0.0, ctx.cfg) * day * 0.7
		need += maxf(0.0, (p - lw) * t - cr.metabolism.energy_j * 0.6)
	return {"ok": true, "t_s": t, "v": v, "need_j": need, "by": str(with["by"])}


## Nahrungsenergie der Ladung [J], wie sie die Besatzung verwerten kann.
func food_j(boat_id: int) -> float:
	var e := 0.0
	for oid in ctx.boats.boats[boat_id]["load"]:
		if ctx.items.has(int(oid)):
			var it: FoodItem = ctx.items[int(oid)]
			e += it.mass_kg * it.energy_j_per_kg * ctx.ledger.digest_efficiency
	return e


## Ein Boot am Kartenrand verlässt die Insel: Besatzung, Boot und Ladung werden zu einer Reise; die Überfahrt ist damit gerechnet (SeaLeg).
func depart(boat_id: int, to: int, why: String) -> Dictionary:
	if nr == 0 or map().island(to).is_empty() or to == nr:
		return {"ok": false, "message": "dort liegt keine Insel"}
	var bs: BoatSystem = ctx.boats
	if not bs.boats.has(boat_id) or (bs.boats[boat_id]["crew"] as Array).is_empty():
		return {"ok": false, "message": "kein Boot mit Besatzung"}
	var b: Dictionary = bs.boats[boat_id]
	if not at_edge(bs.pos3(b)):
		return {"ok": false, "message": "das Boot ist noch nicht auf offener See"}
	var id := "%02d_%05d" % [nr, next_voyage]
	next_voyage += 1
	var leg := SeaLeg.run(self, boat_id, to, id)
	var v := {"id": id, "from": nr, "to": to, "why": why, "t0": ctx.now(), "t1": ctx.now() + float(leg["t_s"]), "dist_m": snappedf(map().distance_m(nr, to), 1.0),
		"lost": bool(leg["lost"]), "log": leg["log"], "eaten_kg": leg["eaten_kg"], "crew": [], "load": [], "boat": {}, "captain": int((b["crew"] as Array)[0])}
	var crew: Array = (b["crew"] as Array).duplicate()
	var load: Array = (b["load"] as Array).duplicate()
	bs.boats.erase(boat_id)
	for oid in load:
		if ctx.material_pieces.has(int(oid)) or ctx.assemblies.has(int(oid)) or ctx.items.has(int(oid)):
			(v["load"] as Array).append(CargoTransfer.take(ctx, int(oid)))
	for cid in crew:
		var cr: Creature = ctx.creatures[int(cid)]
		var e := CargoTransfer.take_creature(ctx, cr, nr)
		e["dead"] = (leg["dead"] as Dictionary).get(int(cid), "")
		(v["crew"] as Array).append(e)
		cr.alive = false
		cr.death = {"cause": "verreist nach %s" % name_of(to), "t": ctx.now(), "verreist": to, "reise": id}
		cr.behavior_state = "verreist"
		if ctx.life_trees != null:
			ctx.life_trees.lineage.note_change(cr.id, ctx.now(), "mit dem Boot nach %s aufgebrochen" % name_of(to))
	v["boat"] = CargoTransfer.take(ctx, boat_id)
	if v["lost"]:
		v["to"] = nr          # die Nachricht vom Untergang: das Boot kommt nie an; zu Hause gelten sie nach der Zeit als verschollen
		v["meant"] = to
	outbox.append(v)
	want_save = true
	stats["departed"] = int(stats["departed"]) + 1
	ctx.rebuild_spatial_hash()
	ctx.log_event("voyage_departed", crew, {"id": id, "to": to, "name": name_of(to), "why": why, "crew": crew.size(), "eta_s": snappedf(float(leg["t_s"]), 1.0)})
	return {"ok": true, "id": id, "t1": v["t1"], "message": "Boot nach %s aufgebrochen" % name_of(to)}


# ── Ankunft ───────────────────────────────────────

func _inbox(now: float) -> void:
	var da := DirAccess.open(WorldStore.post_dir(slug))
	if da == null:
		return
	var seen := {}
	for f in da.get_files():
		if not f.begins_with("reise_") or not f.ends_with(".json"):
			continue
		seen[f] = true
		if not _files.has(f):
			var h := WorldStore.read_json(WorldStore.post_dir(slug) + "/" + f)
			if h.is_empty():
				continue
			_files[f] = {"id": str(h["id"]), "to": int(h["to"]), "t1": float(h["t1"])}
	for f in _files.keys():
		if not seen.has(f):
			_files.erase(f)
	var due: Array = []
	for f in _files:
		if int(_files[f]["to"]) == nr and float(_files[f]["t1"]) <= now:
			due.append([float(_files[f]["t1"]), str(_files[f]["id"]), f])
	due.sort()
	for e in due:
		_files.erase(e[2])
		if str(e[1]) in received:
			WorldStore.drop_voyage(slug, str(e[1]))          # war schon da (Abbruch zwischen Speichern und Aufräumen)
			continue
		var v := WorldStore.read_json(WorldStore.voyage_path(slug, str(e[1])))
		if v.is_empty():
			continue
		if bool(v.get("lost", false)):
			_lost(v)
		else:
			arrive(v)
		received.append(str(e[1]))
		while received.size() > 200:
			received.pop_front()
		to_drop.append(str(e[1]))
		want_save = true


## Nächster begehbarer Boden um eine Stelle auf dem Wasser.
func landing(p: Vector3) -> Vector3:
	var c := Vector2i(-1, -1)
	for r in [6.0, 14.0, 30.0, 60.0, 120.0]:
		c = ctx.boats._land_near(p, minf(r, maxf(size_m().x, size_m().y)))
		if c.x >= 0:
			break
	return ctx.nav.col_center(c) if c.x >= 0 else p


func arrive(v: Dictionary) -> void:
	var from := int(v["from"])
	var bs: BoatSystem = ctx.boats
	var p := edge_point(dir_to(from), 0.35)
	if p == Vector3.INF:
		p = Vector3(size_m().x * 0.5, 0, 3.0)
	var ids := {}
	var boat := CargoTransfer.put(ctx, v["boat"], p, ids, from)
	var load: Array = []
	for e in v["load"]:
		if str(e["t"]) == "nahrung" and float(e["d"]["mass_kg"]) <= 1e-9:
			continue
		var nid := CargoTransfer.put(ctx, e, p, ids, from)
		if nid != 0:
			load.append(nid)
	var land := landing(p)
	var crew: Array = []
	for e in v["crew"]:
		if str(e.get("dead", "")) != "":
			continue
		var cr := CargoTransfer.put_creature(ctx, e, p, from, nr, ids)
		if cr == null:
			ctx.log_event("voyage_error", [], {"id": v["id"], "what": "Wesen konnte nicht übernommen werden"}, "warning")
			continue
		crew.append(cr.id)
		for slot in ["held", "worn", "carried"]:
			if (e.get(slot, {}) as Dictionary).is_empty():
				continue
			var oid := CargoTransfer.put(ctx, e[slot], p, ids, from)
			if oid == 0:
				continue
			match slot:
				"held":
					cr.held_object_id = oid
					cr.hold_mode = str(e["d"].get("hold_mode", "one")) if str(e["d"].get("hold_mode", "")) != "" else "one"
					ConstructionSystem.set_carrier(ctx, oid, cr.id)
				"worn":
					cr.tech["worn"] = oid
					ConstructionSystem.set_carrier(ctx, oid, cr.id)
					cr.refresh_look(ctx)
				"carried":
					cr.carried_item_id = oid
					(ctx.items[oid] as FoodItem).carrier_id = cr.id
		var known_here := _known_of(cr)
		known_here[str(from)] = {"t": ctx.now(), "dist_m": v["dist_m"], "dir": [dir_to(from).x, dir_to(from).y], "visited": true, "src": "dagewesen"}
		var home := int(cr.tech["islands"]["home"])
		if home == nr:
			cr.tech.erase("sea")
			cr.tech["sea_last_t"] = snappedf(ctx.now(), 0.1)
			stats["returned"] = int(stats["returned"]) + 1
		else:
			var sd: Array = _c("decision").get("stay_days", [2.0, 5.0])
			cr.tech["sea"] = {"stage": "gast", "why": str(v["why"]), "home": home, "boat": boat, "t": ctx.now(), "captain": crew[0],
				"until": ctx.now() + cr.rng.randf_range(float(sd[0]), float(sd[1])) * ctx.day_night.day_length_s}
		cr.tech["aboard"] = boat
		cr.tech["trip"] = {"to": [land.x, land.z], "from": [land.x, land.z], "there": false, "t": ctx.now(), "why": "ankunft"}
		var ob := Observation.new()
		ob.observer_id = cr.id
		ob.t = ctx.now()
		ob.event_type = "sea_arrival"
		ob.actor_id = cr.id
		ob.participants = [cr.id]
		ob.position = p
		ob.consequences = {"from": from, "why": str(v["why"])}
		cr.memory.remember(ob, 0.9, ctx.now(), ctx.mind_cfg)
	if boat != 0:
		bs.boats[boat] = {"pos": [p.x, p.z], "y": bs.surface_y(p), "heading": atan2(land.x - p.x, land.z - p.z), "v": 0.0, "crew": crew, "load": load, "path": [], "i": 0,
			"by": crew[0] if not crew.is_empty() else 0, "t": ctx.now()}
		bs._place(boat)
	stats["arrived"] = int(stats["arrived"]) + 1
	var ct: Dictionary = contacts.get(from, {"t": 0.0, "boats": 0, "crew": 0})
	ct["t"] = ctx.now()
	ct["boats"] = int(ct["boats"]) + 1
	ct["crew"] = int(ct["crew"]) + crew.size()
	contacts[from] = ct
	ctx.rebuild_spatial_hash()
	ctx.publish({"type": "boat_from_sea", "actor": crew[0] if not crew.is_empty() else 0, "target": boat, "position": p, "consequences": {"from": from, "crew": crew.size(), "why": str(v["why"])}, "visibility_m": 40.0})
	ctx.log_event("voyage_arrived", crew, {"id": v["id"], "from": from, "name": name_of(from), "why": v["why"], "crew": crew.size(), "days": snappedf((float(v["t1"]) - float(v["t0"])) / ctx.day_night.day_length_s, 0.1), "load": load.size()})


## Ein Boot der eigenen Insel ist auf See geblieben.
func _lost(v: Dictionary) -> void:
	var names: Array = []
	for e in v["crew"]:
		var cr: Creature = ctx.creatures.get(int(e["id"]), null)
		if cr == null:
			continue
		var why := str(e.get("dead", ""))
		cr.death = {"cause": "auf See verschollen%s" % (" (%s)" % why if why != "" else ""), "t": ctx.now(), "verreist": int(v.get("meant", 0)), "reise": v["id"], "verschollen": true}
		cr.behavior_state = "verschollen"
		names.append(cr.id)
		if ctx.life_trees != null:
			ctx.life_trees.lineage.note_change(cr.id, ctx.now(), cr.death["cause"])
	stats["lost"] = int(stats["lost"]) + 1
	ctx.log_event("voyage_lost", names, {"id": v["id"], "meant": v.get("meant", 0), "log": v["log"]}, "warning")


# ── Stand, Fairness ───────────────────────────────

## Entwicklungsstand: wie viele Erfindungen die Chronik dieser Insel kennt.
func development() -> int:
	return ctx.chronicle.entries.size() if ctx.chronicle != null else 0


func summary() -> Dictionary:
	var alive := 0
	for cid in ctx.creatures:
		if (ctx.creatures[cid] as Creature).alive:
			alive += 1
	return {"nr": nr, "t": ctx.now(), "started_t": started_t, "alive": alive, "development": development(), "date": ctx.day_night.date_text(ctx.now()), "contacts": contacts.size(), "boats": ctx.boats.boats.size() if ctx.boats != null else 0,
		"at_sea": outbox.size(), "stats": stats.duplicate()}


static func summary_path(p_slug: String, p_nr: int) -> String:
	return "%s/insel_%02d.stand.json" % [WorldStore.dir(p_slug), p_nr]


## Darf Insel nr die Insel to überfallen? (Vorschlag zur Fairness, einstellbar; besuchen und tauschen darf jeder.)
func may_raid(to: int) -> Dictionary:
	var fc := _c("fairness")
	if not bool(fc.get("enabled", true)):
		return {"ok": true, "why": ""}
	var o := WorldStore.read_json(summary_path(slug, to))
	if o.is_empty():
		return {"ok": false, "why": "dort lebt niemand"}
	if ctx.now() - float(o.get("started_t", 0.0)) < float(fc.get("protect_days", 32.0)) * ctx.day_night.day_length_s:
		return {"ok": false, "why": "die Insel ist noch jung"}
	if int(o["alive"]) < int(fc.get("protect_creatures", 8)):
		return {"ok": false, "why": "dort leben zu wenige"}
	if float(development() + 5) / float(int(o["development"]) + 5) > float(fc.get("max_ratio", 2.0)):
		return {"ok": false, "why": "dort ist man viel weniger weit"}
	return {"ok": true, "why": ""}


# ── Speichern ─────────────────────────────────────

func to_dict() -> Dictionary:
	var ct := {}
	for k in contacts:
		ct[str(k)] = (contacts[k] as Dictionary).duplicate()
	return {"slug": slug, "nr": nr, "seed": world_seed, "small": small, "next_voyage": next_voyage, "outbox": outbox.duplicate(true), "received": received.duplicate(), "contacts": ct, "stats": stats.duplicate(), "started_t": started_t}


func from_dict(d: Dictionary) -> void:
	slug = str(d.get("slug", ""))
	nr = int(d.get("nr", 0))
	world_seed = int(d.get("seed", 0))
	small = bool(d.get("small", false))
	started_t = float(d.get("started_t", 0.0))
	next_voyage = int(d.get("next_voyage", 1))
	outbox = (d.get("outbox", []) as Array).duplicate(true)
	received = (d.get("received", []) as Array).duplicate()
	contacts.clear()
	for k in d.get("contacts", {}):
		contacts[int(k)] = {"t": float(d["contacts"][k]["t"]), "boats": int(d["contacts"][k]["boats"]), "crew": int(d["contacts"][k]["crew"])}
	for k in d.get("stats", {}):
		stats[k] = int(d["stats"][k])
	want_save = not outbox.is_empty()


## Insel speichern und danach (nur wenn das gelang) Reisedateien schreiben bzw. löschen.
static func save_island(life: LifeSimulation, path: String = "") -> Dictionary:
	var a: Archipelago = life.ctx.archipelago
	if a == null or not a.on():
		return SaveManager.save(life, path)
	var r := SaveManager.save(life, WorldStore.island_path(a.slug, a.nr))
	if not r.get("ok", false):
		return r
	for v in a.outbox:
		if not WorldStore.put_voyage(a.slug, v):
			return {"ok": false, "message": "Reisedatei konnte nicht geschrieben werden."}
	a.outbox.clear()
	for id in a.to_drop:
		WorldStore.drop_voyage(a.slug, str(id))
	a.to_drop.clear()
	WorldStore.write_json(summary_path(a.slug, a.nr), a.summary())
	a.want_save = false
	return r


func audit() -> Array:
	var out: Array = []
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if cr.death.has("verreist") and cr.alive:
			out.append("Wesen #%d lebt und ist zugleich verreist" % int(cid))
	return out
