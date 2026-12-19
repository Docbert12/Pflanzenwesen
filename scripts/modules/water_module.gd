class_name WaterModule
extends SimModule
## Welt: Wasser (Alpha 1.2, AP7). Holt das mengenbasierte Wassermodell (WaterSystem) in den
## Simulationspfad: Spielszene, Werkzeuge und Tests sehen dasselbe Wasser. Bis Alpha 1.1 lief es nur in
## VoxelWorld._physics_process, also nur in der Spielszene.
##
## Takt: feste Wasserschritte von `tick_s` (world.json, 0,1 s) – abgeleitet aus der SIMULATIONSZEIT:
## bis zum Ende dieses Simulationsbilds sind floor(Zeit / tick_s) Schritte fällig. Dadurch braucht das
## Modul keinen eigenen Speicherabschnitt: nach dem Laden ergibt dieselbe Zeit dieselbe Schrittzahl wie
## im ununterbrochenen Lauf. Höchstens `MAX_STEPS_PER_TICK` Schritte je Bild (Zeitraffer); was darüber
## liegt, entfällt (deterministisch, weil es nur von der Folge der Zeitschritte abhängt).
## Die Wassermengen selbst speichert weiter die Region (`regions.main.water_b64`, unverändert seit Format 6).
## Rechnet nur aktive Spalten (WaterSystem.step) und meldet der Navigation Spalten, deren Tiefe eine
## Grenze der Körpergrößenklassen kreuzt (NavigationService.on_water_changed).

const MAX_STEPS_PER_TICK := 10

var tick_s: float = 0.1
var done: int = -1          # bereits gerechnete Schritte (Index aus der Simulationszeit)
var seen_setup: int = -1    # WaterSystem.setup_count beim letzten Takt (neues Spiel / Laden → neu einordnen)
var stats := {"steps": 0, "skipped": 0, "moved_m3": 0.0, "nav_updates": 0, "max_active": 0}


func _init() -> void:
	id = "world.water"
	title = "Welt: Wasser"
	depends_on = ["ecology.food"]   # läuft wie bisher NACH der Lebenssimulation (bis 1.1: eigene Physikphase danach)


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	var w: VoxelWorld = life.world
	if w != null:
		w.water_sim_driven = true      # VoxelWorld rechnet das Wasser nicht mehr selbst


## Index des letzten fälligen Schritts zur Simulationszeit t.
func due(t: float) -> int:
	return floori(t / tick_s + 1e-6)


func tick(dt: float, _zone: int) -> void:
	var w: VoxelWorld = life.world
	if w == null or w.data == null or w.water.amount.is_empty():
		return
	var wa: WaterSystem = w.water
	var now := ctx.now()
	if done < 0 or seen_setup != wa.setup_count:
		seen_setup = wa.setup_count
		tick_s = float(w.cfg.get("water", {}).get("tick_s", 0.1))
		done = due(maxf(now - dt, 0.0))
		_set_marks(wa)
	var target := due(now)
	if target - done > MAX_STEPS_PER_TICK:
		stats["skipped"] += target - done - MAX_STEPS_PER_TICK
		done = target - MAX_STEPS_PER_TICK
	var moved := 0.0
	var draw := w.is_inside_tree()   # AP11: Wassernetz nur in Kacheln mit sichtbarer Änderung neu (nur mit Darstellung)
	while done < target:
		done += 1
		var pre: Dictionary = wa.active      # step() legt ein neues Wörterbuch an; dieses bleibt, wie es vor dem Schritt war
		moved += wa.step(tick_s)
		if draw:
			w.water_changed_cols(pre)
			w.water_changed_cols(wa.active)
		stats["steps"] += 1
		stats["max_active"] = maxi(int(stats["max_active"]), wa.last_active)
		if not wa.last_crossed.is_empty() and ctx.nav != null:
			ctx.nav.on_water_changed(Array(wa.last_crossed))
			stats["nav_updates"] += wa.last_crossed.size()
	if moved > 1e-9:
		stats["moved_m3"] += moved


## Tiefengrenzen der Navigation: Körpergrößenklassen und Grenze der feinen Suche.
func _set_marks(wa: WaterSystem) -> void:
	var m := {}
	if ctx.nav != null:
		m[snappedf(ctx.nav.max_water, 1e-9)] = true
		for cname in ctx.nav.size_classes:
			m[snappedf(float(ctx.nav.size_classes[cname].get("max_water_depth_m", 0.25)), 1e-9)] = true
	var arr: Array = m.keys()
	arr.sort()
	wa.depth_marks = PackedFloat64Array(arr)


func metrics() -> Dictionary:
	var w: VoxelWorld = life.world
	if w == null or w.data == null:
		return {}
	return {"wasser_m3": w.water.total(), "aktive_spalten": w.water.active.size(), "spalten": w.water.amount.size(),
		"paare_letzter_schritt": w.water.last_pairs, "schritte": int(stats["steps"]), "max_aktiv": int(stats["max_active"])}


func audit() -> Array:
	var p: Array = []
	var w: VoxelWorld = life.world
	if w == null or w.data == null:
		return p
	for i in w.water.amount.size():
		var a := w.water.amount[i]
		if a < -1e-12 or is_nan(a):
			p.append("Wasser: Spalte %d hat ungültige Menge %s" % [i, str(a)])
			break
	return p
