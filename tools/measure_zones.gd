extends SceneTree
## Messung Simulationszonen (Alpha 1.2, AP9): Takt mit 50 Wesen, wenn alle Wesen in Zone A, B bzw. C sind.
## godot --headless --path . -s res://tools/measure_zones.gd -- [--map=weite_landschaft] [--secs=10]
## Fokus wird über ZonesModule.set_focus gesetzt (keine Kamera headless). Ergebnis: Konsole.

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _phase(life: LifeSimulation, secs: float) -> Dictionary:
	life.perf["sum_us"] = 0
	life.perf["ticks"] = 0
	life.perf["max_us"] = 0
	life.modules.reset_timing()
	for i in int(round(secs / DT)):
		life.step(DT)
	var rep: Dictionary = life.modules.timing_report()
	var mind := 0.0
	var body := 0.0
	for mid in ["mind.perception", "technology.perception", "settlement", "mind.decision"]:
		mind += float(rep["modules"][mid]["avg_ms"])
	body = float(rep["modules"]["life"]["avg_ms"])
	return {"takt_ms": float(life.perf["sum_us"]) / maxf(1.0, float(life.perf["ticks"])) / 1000.0, "max_ms": float(life.perf["max_us"]) / 1000.0,
		"geist_ms": mind, "koerper_ms": body, "handlungen_ms": float(rep["modules"]["actions"]["avg_ms"]), "zonen": (life.ctx.zones as ZonesModule).counts(),
		"audit": life.audit().size()}


func _run() -> void:
	var map_id := "weite_landschaft"
	var secs := 10.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_id = a.substr(6)
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	root.add_child(sim)
	root.add_child(world)
	root.add_child(objs)
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): Messung mit 50 Wesen wie bisher
	var r := life.new_game(12345, map_id)
	if not r.get("ok", false):
		print("FEHLER: ", r.get("message", ""))
		quit(1)
		return
	var zm := life.ctx.zones as ZonesModule
	var c: Vector3 = life.tree_node.position
	for i in int(round(3.0 / DT)):
		life.step(DT)
	print("Karte %s, %d Wesen, je Phase %.0f s (Takt 1/60 s)" % [map_id, life.ctx.creatures.size(), secs])
	var res := {}
	res["ohne Fokus (A)"] = _phase(life, secs)
	zm.set_focus([c + Vector3(-70, 0, 0)])
	res["Fokus 70 m (B)"] = _phase(life, secs)
	zm.set_focus([c + Vector3(-200, 0, 0)])
	res["Fokus 200 m (C)"] = _phase(life, secs)
	zm.set_focus([c])
	res["Fokus Mitte (A)"] = _phase(life, secs)
	for k in res:
		var v: Dictionary = res[k]
		print("%-18s Takt Ø %.3f ms (max %.2f) | Geist Ø %.3f ms | Körper Ø %.3f ms | Handlungen Ø %.3f ms | Zonen %s | Befunde %d" % [k, float(v["takt_ms"]), float(v["max_ms"]),
			float(v["geist_ms"]), float(v["koerper_ms"]), float(v["handlungen_ms"]), str(v["zonen"]), int(v["audit"])])
	print("Messwerte Zonen: ", zm.metrics())
	life.dispose()
	quit(0)
