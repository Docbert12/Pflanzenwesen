class_name ZonesModule
extends SimModule
## Simulationszonen A/B/C als Grundgerüst (Alpha 1.2, AP9; Roadmap Muss 9 und Abschnitt 8.6; Plan E17).
##
##   A aktiv – um die Kamera (bzw. Messpunkte) und um laufende kritische Vorgänge (heute: Arbeitsketten,
##             also Bau, Lagern, Schmelzen; ausdrückliche Anhebungen `raise_area` für spätere Vorgänge
##             wie Feuer, Geburt, Kampf): alles in voller Auflösung, jedes Simulationsbild.
##   B nah   – außerhalb von A bis `b_radius_m`: Akteure ohne Darstellung, Geist im Takt `actor_hz.B`.
##   C fern  – weiter weg: Geist im Takt `actor_hz.C` (Bestandsmodelle für Pflanzen/Tiere kommen mit 1.5/1.9).
##
## Was in B/C seltener läuft: nur die Akteur-Module, die das erklären (`tick_hz` des Zonenschlüssels > 0:
## Wahrnehmung, Technik-Wahrnehmung, Siedlung, Entscheidung). Körper und Stoffwechsel (`life`), laufende
## Handlungen, Bewegung, Wasser und alle Bilanzen laufen in JEDER Zone in jedem Simulationsbild mit
## denselben Formeln – deshalb ist die Zeit-, Stoff- und Energiebilanz in allen Zonen gleich, und nichts
## verschwindet außerhalb der Kamera. Die seltener laufenden Module bekommen die aufgelaufene Zeit (dt)
## übergeben; sie lesen die Zeit ohnehin über ctx.now().
##
## Übergänge: Die Zone hängt nur von Position, Fokuspunkten und kritischen Vorgängen ab (kein Zufall).
## Steigt ein Wesen auf (C→B, B→A, C→A), holt es im selben Bild nach (aufgelaufene Zeit sofort) – der
## Übergang ist so deterministisch rekonstruiert. Absteigen erst jenseits Radius + `hysteresis_m`.
## Fällige Takte liegen auf einem festen Raster je Wesen (Phase aus der ID), damit nicht alle Wesen im
## selben Bild nachdenken.
##
## Aktiv nur auf gestreamten Karten (`mode` „auto“) und nur, wenn es einen Fokus gibt (Kamera der
## Spielszene oder `set_focus`). Ohne Fokus – Simulationspfad, Tests, Werkzeuge – ist alles Zone A, und
## die Karte „Lichtung“ bleibt ohnehin verhaltensgleich zu Alpha 1.1 (E3).
## Zustand (Zone, aufgelaufene Zeit, nächster Takt, Anhebungen) im eigenen optionalen Speicherabschnitt.

const KEYS := ["A", "B", "C"]
const EPS := 1e-9

var active: bool = false                # Zonen wirken gerade (gestreamte Karte + Fokus)
var focus: Array = []                   # ausdrückliche Fokuspunkte (Vector3), z. B. Messszene, Tests
var use_scene_camera: bool = true
var zone: Dictionary = {}               # Wesen-ID -> 0/1/2 (fehlt = A)
var acc: Dictionary = {}                # Wesen-ID -> aufgelaufene Zeit der seltener laufenden Module
var next_due: Dictionary = {}           # Wesen-ID -> Simulationszeit des nächsten Takts (B/C)
var given_s: Dictionary = {}            # Wesen-ID -> an die seltener laufenden Module übergebene Zeit (Messwert)
var raises: Array = []                  # [{"pos": Vector3, "radius_m", "until_t", "reason"}]
var stats := {"up": 0, "down": 0, "catchups": 0, "reduced_ticks": 0, "skipped": 0, "critical": 0}
var _cfg: Dictionary = {}
var _hz := {"B": 4.0, "C": 1.0}
var _flush: Dictionary = {}             # Wesen-ID -> true: in diesem Bild nachholen (Aufstieg)
var _last_points: Array = []


func _init() -> void:
	id = "sim.zones"
	title = "Simulationszonen A/B/C"
	depends_on = ["core"]          # früh im Bild: Zonen stehen fest, bevor Akteure takten
	has_section = true
	section_optional = true        # Spielstände bis Alpha 1.1 und frühe 1.2-Stände haben den Abschnitt nicht
	load_order = 95
	tick_hz = {"A": 0.0, "B": 0.0, "C": 0.0}


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.zones = self
	_read_cfg()
	if life != null and life.modules != null:
		life.modules.zoning = self


func _read_cfg() -> void:
	_cfg = ctx.c("zones")
	var h: Dictionary = _cfg.get("actor_hz", {})
	_hz = {"B": maxf(0.01, float(h.get("B", 4.0))), "C": maxf(0.01, float(h.get("C", 1.0)))}
	use_scene_camera = bool(_cfg.get("use_scene_camera", true))
	# Erklärte Takte der seltener laufenden Akteur-Module an die Konfiguration angleichen (Anzeige, Messung)
	if life != null and life.modules != null:
		for mm in life.modules.modules:
			var m: SimModule = mm
			if m.per_actor and reduces(m, SimModule.ZONE_B):
				m.tick_hz = {"A": 0.0, "B": float(_hz["B"]), "C": float(_hz["C"])}


func dispose() -> void:
	if ctx != null and ctx.zones == self:
		ctx.zones = null
	if life != null and life.modules != null and life.modules.zoning == self:
		life.modules.zoning = null
	_clear()
	super.dispose()


func _clear() -> void:
	zone.clear()
	acc.clear()
	next_due.clear()
	given_s.clear()
	_flush.clear()
	raises.clear()
	active = false
	for k in stats:
		stats[k] = 0


func on_world_built() -> void:
	_read_cfg()
	_clear()


## Läuft das Akteur-Modul m in Zone z seltener? (tick_hz des Zonenschlüssels > 0)
static func reduces(m: SimModule, z: int) -> bool:
	if z == SimModule.ZONE_A:
		return false
	return float(m.tick_hz.get(KEYS[z], 0.0)) > 0.0


## Wirken Zonen auf dieser Karte überhaupt? auto = nur gestreamte Welten.
func enabled() -> bool:
	var mode := str(_cfg.get("mode", "auto"))
	if mode == "aus":
		return false
	if mode == "an":
		return true
	return ctx.world != null and ctx.world.streamer != null


func set_focus(points: Array) -> void:
	focus = points.duplicate()


func clear_focus() -> void:
	focus.clear()


## Kritischer Vorgang an einer Stelle: hebt alles im Umkreis bis until_t auf Zone A.
func raise_area(pos: Vector3, radius_m: float, until_t: float, reason: String) -> void:
	raises.append({"pos": pos, "radius_m": radius_m, "until_t": until_t, "reason": reason})


func period(z: int) -> float:
	return 1.0 / float(_hz[KEYS[z]]) if z != SimModule.ZONE_A else 0.0


func zone_of(aid: int) -> int:
	return int(zone.get(aid, SimModule.ZONE_A))


## Fokuspunkte dieses Bilds: Messpunkte + Kamera der Spielszene (Weltkoordinaten relativ zur Welt).
func focus_points() -> Array:
	var pts: Array = focus.duplicate()
	if use_scene_camera:
		var w: VoxelWorld = ctx.world
		if w != null and w.is_inside_tree() and w.get_viewport() != null and w.get_viewport().get_camera_3d() != null:
			pts.append(w.get_viewport().get_camera_3d().global_position - w.global_position)
	return pts


static func _hdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Jedes Simulationsbild vor den Akteuren: Zonen bestimmen.
func tick(_dt: float, _zone: int) -> void:
	var now := ctx.now()
	if not raises.is_empty():
		var keep: Array = []
		for r in raises:
			if float(r["until_t"]) > now:
				keep.append(r)
		raises = keep
	var pts := focus_points() if enabled() else []
	_last_points = pts
	if pts.is_empty():
		if active:
			# Fokus weg (oder Karte ohne Zonen): alle zurück nach A, Aufgelaufenes im nächsten Takt nachholen
			for aid in zone.keys():
				if int(zone[aid]) != SimModule.ZONE_A:
					_flush[aid] = true
					stats["up"] += 1
			zone.clear()
			next_due.clear()
		active = false
		return
	active = true
	var ar := float(_cfg.get("a_radius_m", 48.0))
	var br := float(_cfg.get("b_radius_m", 96.0))
	var hy := float(_cfg.get("hysteresis_m", 4.0))
	var crit_work := bool(_cfg.get("critical_work_chains", true))
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for aid in ids:
		var cr: Creature = ctx.creatures[aid]
		if not cr.alive:
			zone.erase(aid)
			acc.erase(aid)
			next_due.erase(aid)
			continue
		var d := INF
		for p in pts:
			d = minf(d, _hdist(cr.position, p))
		var old := zone_of(aid)
		var nz := SimModule.ZONE_A
		if _critical(cr, crit_work, now):
			nz = SimModule.ZONE_A
			stats["critical"] += 1
		else:
			# Hysterese: in einer genaueren Zone bleiben, solange der Abstand die Grenze + hy nicht überschreitet
			var a_lim := ar + (hy if old == SimModule.ZONE_A else 0.0)
			var b_lim := br + (hy if old <= SimModule.ZONE_B else 0.0)
			if d <= a_lim:
				nz = SimModule.ZONE_A
			elif d <= b_lim:
				nz = SimModule.ZONE_B
			else:
				nz = SimModule.ZONE_C
		if nz == old:
			continue
		if nz < old:
			_flush[aid] = true          # Aufstieg: im selben Bild nachholen
			stats["up"] += 1
		else:
			stats["down"] += 1
		if nz == SimModule.ZONE_A:
			zone.erase(aid)
			next_due.erase(aid)
		else:
			zone[aid] = nz
			next_due[aid] = _grid_next(aid, nz, now)


func _critical(cr: Creature, crit_work: bool, now: float) -> bool:
	if crit_work and ctx.work != null and ctx.work.by_actor.has(cr.id):
		return true
	for r in raises:
		if float(r["until_t"]) > now and _hdist(cr.position, r["pos"]) <= float(r["radius_m"]):
			return true
	return false


## Nächster fester Takt nach `now` (Raster je Wesen, Phase aus der ID).
func _grid_next(aid: int, z: int, now: float) -> float:
	var per := period(z)
	var phase := fposmod(float(aid) * 0.6180339887498949, 1.0) * per
	var k := floorf((now - phase) / per + EPS) + 1.0
	return phase + k * per


## Vom Register je Akteur und Bild gefragt: Zeit für die seltener laufenden Module.
## dt (Zone A, auch ohne Zonen), aufgelaufene Zeit (Takt fällig bzw. Nachholen) oder 0 (nicht fällig).
func actor_dt(aid: int, dt: float) -> float:
	var z := zone_of(aid)
	if z == SimModule.ZONE_A:
		if _flush.has(aid):
			_flush.erase(aid)
			var r: float = float(acc.get(aid, 0.0)) + dt
			acc.erase(aid)
			stats["catchups"] += 1
			given_s[aid] = float(given_s.get(aid, 0.0)) + r
			return r
		if active:
			given_s[aid] = float(given_s.get(aid, 0.0)) + dt
		return dt
	var a: float = float(acc.get(aid, 0.0)) + dt
	var now := ctx.now()
	if _flush.has(aid) or now >= float(next_due.get(aid, 0.0)) - EPS:
		if _flush.has(aid):
			_flush.erase(aid)
			stats["catchups"] += 1
		acc[aid] = 0.0
		next_due[aid] = _grid_next(aid, z, now)
		stats["reduced_ticks"] += 1
		given_s[aid] = float(given_s.get(aid, 0.0)) + a
		return a
	acc[aid] = a
	stats["skipped"] += 1
	return 0.0


## Noch nicht übergebene Zeit eines Wesens (für die Zeitbilanz).
func pending(aid: int) -> float:
	return float(acc.get(aid, 0.0))


func counts() -> Dictionary:
	var c := {"A": 0, "B": 0, "C": 0}
	for aid in ctx.creatures:
		if (ctx.creatures[aid] as Creature).alive:
			c[KEYS[zone_of(aid)]] += 1
	return c


func save_section() -> Dictionary:
	var crs := {}
	var ids: Array = []
	for aid in zone.keys() + acc.keys():
		if not ids.has(aid):
			ids.append(aid)
	ids.sort()
	for aid in ids:
		crs[str(aid)] = {"zone": zone_of(aid), "acc": float(acc.get(aid, 0.0)), "next_due": float(next_due.get(aid, 0.0)), "flush": _flush.has(aid)}
	var rs: Array = []
	for r in raises:
		var p: Vector3 = r["pos"]
		rs.append({"pos": [p.x, p.y, p.z], "radius_m": float(r["radius_m"]), "until_t": float(r["until_t"]), "reason": str(r["reason"])})
	return {"zones": {"active": active, "creatures": crs, "raises": rs}}


func load_section(sec: Dictionary) -> Dictionary:
	_clear()
	var d: Dictionary = sec.get("zones", {})
	var crs: Dictionary = d.get("creatures", {})
	for k in crs:
		var e: Dictionary = crs[k]
		var aid := int(k)
		var z := int(e.get("zone", 0))
		var a := float(e.get("acc", 0.0))
		if z < SimModule.ZONE_A or z > SimModule.ZONE_C or a < 0.0 or not is_finite(a):
			return {"ok": false, "code": "invalid", "message": "Simulationszonen: ungültiger Eintrag für Wesen %s." % str(k)}
		if z != SimModule.ZONE_A:
			zone[aid] = z
			next_due[aid] = float(e.get("next_due", 0.0))
		if a > 0.0:
			acc[aid] = a
		if bool(e.get("flush", false)):
			_flush[aid] = true
	for r in d.get("raises", []):
		var p: Array = r.get("pos", [0, 0, 0])
		raises.append({"pos": Vector3(float(p[0]), float(p[1]), float(p[2])), "radius_m": float(r.get("radius_m", 0.0)), "until_t": float(r.get("until_t", 0.0)), "reason": str(r.get("reason", ""))})
	active = bool(d.get("active", false))
	return {"ok": true}


func metrics() -> Dictionary:
	var c := counts()
	return {"aktiv": active, "zone_a": c["A"], "zone_b": c["B"], "zone_c": c["C"], "fokuspunkte": _last_points.size(),
		"takt_b_hz": float(_hz["B"]), "takt_c_hz": float(_hz["C"]), "aufstiege": int(stats["up"]), "abstiege": int(stats["down"]),
		"nachgeholt": int(stats["catchups"]), "seltene_takte": int(stats["reduced_ticks"]), "ausgelassen": int(stats["skipped"]),
		"anhebungen": raises.size()}


func audit() -> Array:
	var p: Array = []
	var maxp := period(SimModule.ZONE_C) + 1.0
	for aid in acc:
		var a := float(acc[aid])
		if a < 0.0 or not is_finite(a) or a > maxp + 1e-6:
			p.append("Simulationszonen: Wesen %d mit aufgelaufener Zeit %s s" % [aid, str(a)])
	for aid in zone:
		var z := int(zone[aid])
		if z < SimModule.ZONE_B or z > SimModule.ZONE_C:
			p.append("Simulationszonen: Wesen %d mit ungültiger Zone %d" % [aid, z])
		if not next_due.has(aid):
			p.append("Simulationszonen: Wesen %d in Zone %s ohne nächsten Takt" % [aid, KEYS[z]])
	return p
