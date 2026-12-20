extends SceneTree
## Alpha 1.5.1: Energiehaushalt der Wesen messen (Messwerkzeug, keine Prüfung).
## godot --headless --path . -s res://tools/energie_haushalt.gd -- [karte=lichtung_jahreslauf] [sekunden=120]
## Gibt je Wesen Mittelwerte aus: Masse, Blattfläche, Speicher, und die Summen der Energieflüsse (Licht, Nahrung,
## Grundumsatz, Blätter, Bewegung, Handlungen) über die Laufzeit, umgerechnet auf einen Spieltag.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var map_id := str(a[0]) if a.size() > 0 else "lichtung_jahreslauf"
	var secs := float(a[1]) if a.size() > 1 else 120.0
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
	life.setup(sim, db, world, objs)
	life.new_game(int(db.config("world").get("seed", 12345)), map_id)
	var ctx := life.ctx
	var t0 := {}
	for id in ctx.creatures:
		t0[id] = (ctx.creatures[id] as Creature).metabolism.totals.duplicate()
	for i in int(secs * 60.0):
		life.step(1.0 / 60.0)
	var day_s := ctx.day_night.day_length_s
	var sums := {}
	var mass := 0.0
	var cap := 0.0
	var la := 0.0
	var n := 0
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		n += 1
		mass += cr.mass_kg
		cap += cr.metabolism.energy_capacity_j
		la += float(cr.caps.get("leaf_area_m2", 0.0))
		for k in cr.metabolism.totals:
			sums[k] = float(sums.get(k, 0.0)) + float(cr.metabolism.totals[k]) - float(t0[id].get(k, 0.0))
	print("Karte %s, %d Wesen, %.0f s, Spieltag %.0f s" % [map_id, n, secs, day_s])
	print("je Wesen: Masse %.2f kg, Speicher %.0f J, Blattfläche %.3f m²" % [mass / n, cap / n, la / n])
	for k in sums:
		print("  %-18s %10.1f J je Wesen und Spieltag" % [k, float(sums[k]) / n * day_s / secs])
	life.dispose()
	quit(0)
