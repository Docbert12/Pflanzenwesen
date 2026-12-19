extends SceneTree
## Beobachtungslauf über Spieltage im Jahreslauf (Alpha 1.3, Plan Q6): fester Startwert, je Spieltag eine Zeile
## mit Bevölkerung, Energie, Temperatur, Wetter und Wasserkreislauf. Misst – es wird nichts eingestellt.
## godot --headless --path . -s res://tools/observe_year.gd -- [--map=lichtung_jahreslauf] [--days=32] [--start-day=0] [--seed=N] [--out=user://jahreslauf_report.txt]
## --start-day: Tag des Jahres, an dem das Spiel beginnt (0 Frühling, 8 Sommer, 16 Herbst, 24 Winter).
## --set=bereich.name=zahl (mehrfach): überschreibt für diesen Lauf einen Klimawert der Vorlage, z. B.
##   --set=sky.axial_tilt_deg=12 --set=organisms.photo_zero_c=-5   (Bereiche: sky, temperature, weather, hydrology, organisms)

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	var map_id := _arg("map", "lichtung_jahreslauf")
	var days := int(_arg("days", "32"))
	var start_day := int(_arg("start-day", "0"))
	var out := _arg("out", "user://jahreslauf_report.txt")
	var db := DefinitionDB.new()
	db.load_all()
	var base := MapTemplate.load_id(map_id)
	var tpl := MapTemplate.new()
	tpl.id = base.id
	tpl.raw = base.raw.duplicate(true)
	var cl: Dictionary = (tpl.raw.get("climate", {}) as Dictionary).duplicate(true)
	var cal: Dictionary = (cl.get("calendar", {}) as Dictionary).duplicate(true)
	cal["start_day_of_year"] = start_day
	cl["calendar"] = cal
	var sets: Array = []
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--set="):
			var kv := str(a).substr(6).split("=")
			var path := kv[0].split(".")
			if kv.size() == 2 and path.size() == 2:
				var sec: Dictionary = (cl.get(path[0], {}) as Dictionary).duplicate(true)
				sec[path[1]] = float(kv[1])
				cl[path[0]] = sec
				sets.append("%s.%s = %s" % [path[0], path[1], kv[1]])
	tpl.raw["climate"] = cl
	tpl.sha256 = base.sha256
	tpl._read()
	var seed_v := int(_arg("seed", str(base.default_seed)))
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
		printerr(life.errors)
		quit(1)
		return
	var r := life.new_game(seed_v, "", tpl)
	if not r.get("ok", false):
		printerr(r)
		quit(1)
		return
	var ctx := life.ctx
	var dn := ctx.day_night
	var cm: ClimateModule = life.modules.get_module("world.climate")
	var lines: Array = ["Pflanzenwesen – Beobachtungslauf Jahreslauf", "Karte %s, Startwert %d, Beginn am Tag %d des Jahres, %d Spieltage, Profil %s, Breite %.0f°, Achsneigung %.2f°" % [map_id, seed_v, start_day, days, dn.profile, dn.sky.latitude_deg, dn.sky.axial_tilt_deg],
		"Überschrieben: %s" % (", ".join(sets) if not sets.is_empty() else "nichts"),
		"Tag | Datum | lebend | tot | Energie Ø % | Energie min % | hungrig (<15 %) | Luft min…max °C | Regenzeit % | Bodenfeuchte mm | Schnee mm | Wasser m³"]
	for l in lines:
		print(l)
	var t0 := Time.get_ticks_msec()
	var ticks_per_day := int(round(dn.day_length_s / DT))
	var water0 := world.water.total()
	for d in days:
		var tmin := 999.0
		var tmax := -999.0
		var rain_ticks := 0
		for i in ticks_per_day:
			life.step(DT)
			if i % 60 == 0 and cm.enabled:
				tmin = minf(tmin, cm.base_air_c())
				tmax = maxf(tmax, cm.base_air_c())
				if cm.weather.rain_mm_h > 0.5:
					rain_ticks += 1
		var alive := 0
		var dead := 0
		var e_sum := 0.0
		var e_min := 1.0
		var hungry := 0
		for cid in ctx.creatures:
			var cr: Creature = ctx.creatures[cid]
			if not cr.alive:
				dead += 1
				continue
			alive += 1
			var f := cr.metabolism.energy_j / maxf(cr.metabolism.energy_capacity_j, 1e-9)
			e_sum += f
			e_min = minf(e_min, f)
			if f < 0.15:
				hungry += 1
		var line := "%d | %s | %d | %d | %.0f | %.0f | %d | %.1f…%.1f | %.0f | %.1f | %.1f | %.1f" % [d + 1, dn.date_text(ctx.now() - 1.0), alive, dead, e_sum / maxf(alive, 1) * 100.0, e_min * 100.0, hungry,
			tmin, tmax, float(rain_ticks) / float(ticks_per_day / 60) * 100.0, cm.hydro.soil_mean_mm(), cm.hydro.snow_mm, world.water.total()]
		lines.append(line)
		print(line)
	var causes := {}
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			var cause := str(cr.death.get("cause", "?"))
			causes[cause] = int(causes.get(cause, 0)) + 1
	var ht: Dictionary = cm.hydro.totals
	var area := ctx.terrain.size_m().x * ctx.terrain.size_m().z
	lines.append("Todesursachen: %s" % str(causes))
	lines.append("Wetter: %d Wetterlagen, %d Blitze, Regen %.0f mm, Schnee %.0f mm" % [cm.weather.spells, cm.weather.flashes, float(cm.weather.totals["rain_mm"]), float(cm.weather.totals["snow_mm"])])
	lines.append("Wasserkreislauf: Niederschlag %.1f m³ (%.0f mm), Verdunstung Gewässer %.1f m³, Boden %.1f m³, Grundwasser +%.1f / −%.1f m³, Gewässer netto %+.1f m³ (Wasser %.1f → %.1f m³), Buchungsfehler %s m³" % [
		float(ht["precip_m3"]), float(ht["precip_m3"]) / area * 1000.0, float(ht["evap_m3"]), float(ht["et_m3"]), float(ht["ground_in_m3"]), float(ht["ground_out_m3"]), float(ht["water_net_m3"]), water0, world.water.total(), str(cm.hydro.balance_error_m3())])
	lines.append("Konsistenzprüfung: %s" % ("ohne Befund" if life.audit().is_empty() else "; ".join(life.audit())))
	lines.append("Rechenzeit %.0f s für %.0f s Simulationszeit" % [(Time.get_ticks_msec() - t0) / 1000.0, ctx.now()])
	for i in range(lines.size() - 5, lines.size()):
		print(lines[i])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	life.dispose()
	quit(0)
