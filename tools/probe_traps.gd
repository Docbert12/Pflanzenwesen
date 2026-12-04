extends SceneTree
## Alpha 1.2 (AP12): Einbahn-Fallen der Navigation je Kartenvorlage zählen (Spalten, die vom Lebensbaum aus
## erreichbar sind, von denen aber kein Weg zurückführt – z. B. Bachbetten mit 1 m hohen Wänden).
## godot --headless --path . -s res://tools/probe_traps.gd -- [--maps=weite_landschaft,waldtal] [--seed=N] [--secs=N (vorher simulieren, Wasser fließt ab)]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = ["lichtung", "weite_landschaft", "waldtal", "seenland", "huegelland"]
	var seed := -1
	var secs := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			ids = Array(a.substr(7).split(","))
		elif a.begins_with("--seed="):
			seed = int(a.substr(7))
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
	var t := TestWorldLarge.new()
	t.db = DefinitionDB.new()
	t.db.load_all()
	t.sc = MindScenarios.new(t.db)
	for id in ids:
		var life: LifeSimulation = t._env()
		var tpl := MapTemplate.load_id(str(id))
		var r := life.new_game(seed if seed >= 0 else (tpl.default_seed if tpl.default_seed != 0 else 12345), str(id))
		if not r.get("ok", false):
			print(id, ": FEHLER ", r)
			continue
		for i in int(secs * 60.0):
			life.step(1.0 / 60.0)
		var nav: NavigationService = life.ctx.nav
		var cr: Creature = life.ctx.creatures.values()[0]
		var t0 := Time.get_ticks_msec()
		var res := TestWorldLarge.nav_traps(nav, nav.world_to_col(cr.position))
		print("%s: erreichbar %d, zurück %d, Fallen %d Spalten (%d ms) Beispiele %s" % [id, res["reach"], res["back"], res["traps"], Time.get_ticks_msec() - t0, str(res["examples"])])
		t.sc.cleanup()
	quit(0)
