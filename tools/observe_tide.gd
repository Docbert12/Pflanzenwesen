extends SceneTree
## Beobachtungslauf der Gezeiten (Alpha 1.3, AP9): Karte mit Meer, je Spielstunde eine Zeile mit Pegel (Modell und
## gemessen), überflutetem Strand, Austausch mit dem offenen Meer und Rechenzeit. Misst – stellt nichts ein.
## godot --headless --path . -s res://tools/observe_tide.gd -- [--map=insel] [--hours=28] [--start-day=0] [--side=0] [--out=user://gezeiten_report.txt]
## --side=METER: Karte für den Lauf auf diese Seitenlänge verkleinern (nur im Speicher), 0 = Größe der Vorlage.

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	var map_id := _arg("map", "insel")
	var hours := int(_arg("hours", "28"))
	var out := _arg("out", "user://gezeiten_report.txt")
	var db := DefinitionDB.new()
	db.load_all()
	var base := MapTemplate.load_id(map_id)
	var tpl := MapTemplate.new()
	tpl.id = base.id
	tpl.raw = base.raw.duplicate(true)
	var cl: Dictionary = (tpl.raw.get("climate", {}) as Dictionary).duplicate(true)
	var cal: Dictionary = (cl.get("calendar", {}) as Dictionary).duplicate(true)
	cal["start_day_of_year"] = int(_arg("start-day", "0"))
	cl["calendar"] = cal
	tpl.raw["climate"] = cl
	var side := float(_arg("side", "0"))
	if side > 0.0:
		tpl.raw["size_m"] = [side, base.size_m.y, side]
	tpl.sha256 = base.sha256
	tpl._read()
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
	if not life.setup(sim, db, world, objs, AIService.disabled()):
		printerr("FEHLER: ", "; ".join(life.errors))
		quit(2)
		return
	var t0 := Time.get_ticks_msec()
	var r := life.new_game(base.default_seed, "", tpl)
	if not r.get("ok", false):
		printerr("FEHLER: ", str(r.get("message", "")))
		quit(2)
		return
	var cm: ClimateModule = life.modules.get_module("world.climate")
	var wa: WaterSystem = world.water
	var dn: DayNightSystem = life.ctx.day_night
	var lines: Array = []
	lines.append("Gezeiten – Karte %s (%s), %d × %d Spalten, neues Spiel %d ms" % [tpl.id, tpl.name, wa.w, wa.d, Time.get_ticks_msec() - t0])
	lines.append("Meer: %s · Gezeitengebiet %d Spalten (%.0f %% der Karte): tiefes Meer %d, Uferband %d, davon in Tümpeln %d · Mittelwasser %.2f m · Amplitude höchstens %.2f m" % [
		"ja" if cm.tide.enabled else "nein", cm.tide.domain_count, 100.0 * cm.tide.domain_count / float(wa.w * wa.d), cm.tide.deep_count, cm.tide.cols.size(), cm.tide.pools, cm.tide.mean_level_m, cm.tide.max_amplitude_m()])
	var tree_pos: Vector3 = life.tree_node.position
	lines.append("Lebensbaum bei x %.0f m, z %.0f m, Höhe %.1f m über Mittelwasser" % [tree_pos.x, tree_pos.z, tree_pos.y - cm.tide.mean_level_m])
	lines.append("")
	lines.append("Stunde | Uhr   | Mond            | Pegel Modell | Pegel Meer | Gezeitengebiet unter Wasser | aktive Wasserspalten | Meer netto m³ | Wasser gesamt m³ | Bilanzrest m³ | Takt Ø ms | Takt längster ms")
	var hour_s := dn.day_length_s / 24.0
	var start_total := wa.total()
	for h in hours + 1:
		if h > 0:
			var n := int(round(hour_s / DT))
			var sum_us := 0
			var max_us := 0
			for i in n:
				var t1 := Time.get_ticks_usec()
				life.step(DT)
				var us := Time.get_ticks_usec() - t1
				sum_us += us
				max_us = maxi(max_us, us)
			_line(lines, life, cm, wa, h, start_total, float(sum_us) / 1000.0 / float(n), float(max_us) / 1000.0)
		else:
			_line(lines, life, cm, wa, 0, start_total, 0.0, 0.0)
	# Kosten der Gezeiten je Simulationsschritt allein (Messung über 600 Schritte)
	if cm.tide.enabled:
		var tm := Time.get_ticks_usec()
		for i in 600:
			cm.tide.tick(DT, dn.time_of_day(life.ctx.now()) + 0.0001 * float(i), dn.moon_phase(life.ctx.now()), wa)
		lines.append("")
		lines.append("Gezeiten je Simulationsschritt (Uferband %d Spalten, reihum): %.3f ms" % [cm.tide.cols.size(), float(Time.get_ticks_usec() - tm) / 1000.0 / 600.0])
	lines.append("")
	lines.append("Lebende Wesen am Ende: %d" % life.population_summary()["alive"])
	var txt := "\n".join(lines)
	print(txt)
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(txt + "\n")
	quit(0)


func _line(lines: Array, life: LifeSimulation, cm: ClimateModule, wa: WaterSystem, h: int, start_total: float, ms: float, max_ms: float) -> void:
	var dn: DayNightSystem = life.ctx.day_night
	var now := life.ctx.now()
	var wet := 0
	for i in cm.tide.cols:
		if wa.amount[i] / wa.area >= 0.01:
			wet += 1
	var sea_level := 0.0
	if cm.tide.enabled:
		sea_level = wa.level_m(cm.tide.cols[0]) - cm.tide.mean_level_m      # tiefste Spalte des Uferbands
	var rest := (wa.total() - start_total) - float(cm.hydro.totals["water_net_m3"]) - cm.tide.net_m3()
	lines.append("%6d | %s | %-15s | %+12.3f | %+10.3f | %27d | %20d | %13.1f | %16.1f | %13.6f | %9.2f | %16.1f" % [h, dn.clock_text(now), dn.moon_phase_name(now),
		cm.tide.offset_m(dn.time_of_day(now), dn.moon_phase(now)), sea_level, wet, wa.active.size(), cm.tide.net_m3(), wa.total(), rest, ms, max_ms])
