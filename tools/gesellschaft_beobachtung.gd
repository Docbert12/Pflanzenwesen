extends SceneTree
## Alpha 1.14: Beobachtungslauf Gesellschaft (Messwerkzeug, keine Prüfung). Spontanes Verhalten – kein garantiertes Ergebnis.
## godot --headless --path . -s res://tools/gesellschaft_beobachtung.gd -- [karte=seenland] [tage=3] [wesen=10] [startwert=12345]
## Gibt je halbem Spieltag aus: Gemeinschaften, Mitglieder, Regeln, Konflikte, Wunden, Pflegevorgänge, Deutungen, Zustände
## der Wesen mit sozialen Optionen; am Ende die Ereignisse der Gemeinschaftsprotokolle.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var map_id := str(a[0]) if a.size() > 0 else "seenland"
	var days := float(a[1]) if a.size() > 1 else 3.0
	var pop := int(a[2]) if a.size() > 2 else 10
	var seed := int(a[3]) if a.size() > 3 else 12345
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
	sim.settings["initial_population"] = pop
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs)
	life.start_choice = pop
	var r := life.new_game(seed, map_id)
	if not r.get("ok", false):
		print("FEHLER ", r)
		quit(1)
		return
	var soc = life.ctx.society
	var day_s := life.ctx.day_night.day_length_s
	var states := {}
	var next := 0.0
	var t0 := Time.get_ticks_msec()
	print("Karte %s, Startwert %d, Wesen %d, Verhalten sozial: %s" % [map_id, seed, life.ctx.creatures.size(), str(soc.behavior_enabled())])
	while life.ctx.now() < days * day_s:
		life.step(1.0 / 60.0)
		for k in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[k]
			var st := str(cr.behavior_state)
			if st.begins_with("konflikt") or st in ["pflegt", "gründet", "lädt_ein", "antwortet", "flieht", "drückt_tor", "geht_zum_verletzten"] or st.begins_with("zwang"):
				states[st] = int(states.get(st, 0)) + 1
		if life.ctx.now() >= next:
			next += day_s * 0.5
			var alive := 0
			for k in life.ctx.creatures:
				if (life.ctx.creatures[k] as Creature).alive:
					alive += 1
			var mem := 0
			for g in soc.groups.groups.values():
				mem += (g["members"] as Dictionary).size()
			print("Tag %.1f · lebend %d · Gemeinschaften %d (Mitglieder %d) · Regeln %d · Konflikte %d · Wunden %d · Pflege %d · Deutungen %d · Zustände %s · %.0f s" % [
				life.ctx.now() / day_s, alive, soc.groups.groups.size(), mem, soc.norms.norms.size(), soc.conflicts.conflicts.size(), soc.care.wounds.size(),
				soc.care.history.size(), soc.religion.interpretations.size(), str(states), float(Time.get_ticks_msec() - t0) / 1000.0])
	print("Todesursachen:")
	for k in life.ctx.creatures:
		var cd: Creature = life.ctx.creatures[k]
		if not cd.alive:
			print("  #%d: %s" % [cd.id, str(cd.death)])
	if soc == null:
		print("ENDE (ohne Gesellschaftsmodul)")
		quit(0)
		return
	print("Protokoll Gemeinschaften (letzte 20):")
	for e in soc.groups.history.slice(maxi(0, soc.groups.history.size() - 20)):
		print("  ", e)
	print("Audit: ", soc.audit())
	print("ENDE")
	quit(0)
