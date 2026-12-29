extends SceneTree
## Alpha 1.5: Ökosystem über ein Spieljahr beobachten (Messwerkzeug, keine Prüfung).
## godot --headless --path . -s res://tools/oekologie_jahr.gd -- [karte=lichtung_jahreslauf] [tage=32] [wesen=0] [dt=1.0] [csv=""]
## Mit wesen=0 laufen nur Welt, Klima und Pflanzen (schnell); dt > 1/60 nur für Beobachtungen ohne Wesen.
## Alpha 1.5.1: 7. Argument ernte=1 – Messung der nachwachsenden Nahrung ohne Wesen: alle 30 s Spielzeit wird jede
## verfügbare Menge vollständig „gegessen“ (in der Nahrungsbilanz als gegessen gebucht) und ihre Energie gezählt.
## Alpha 1.5.1, Zwischenstand für lange Läufe (an beliebiger Stelle hinter „--“):
##   stand=<Datei>    Spielstand über SaveManager alle `alle` Spieltage (Vorgabe 2); die vorige Datei bleibt als .bak
##   alle=<Tage>      Abstand der Zwischenstände
##   fortsetzen=1     vom Zwischenstand weiter: CSV-Zeilen nach dem Zwischenstand werden verworfen, danach wird angehängt.
##                    Fehlt der Zwischenstand, beginnt der Lauf von vorn. Mit denselben übrigen Argumenten aufrufen.
## Laden ist keine bitgleiche Fortsetzung: SaveManager bricht einzelne laufende Handlungen ab (Ladeverhalten seit v0.6.0).

const CSV_HEAD := "tag;jahreszeit;luft_c;feuchte;lebend;blatt_kg;holz_kg;wurzel_kg;reserve_kg;beeren_kg;streu_kg;boden_n_kg;gebunden_kg;veratmet_kg;zersetzt_kg;gewachsen_kg;zu_streu_kg;pilze;myzel_kg;pilze_kg;pilzatmung_kg;samen_kg;gekeimt;gestorben;straeucher;arten;wesen_lebend;wesen_tot;hunger;gegessen_kg;nahrung_frei_kg;todesursachen;nahrung_kj;ernteteile_kg;fische_kg;gefangen_kg;vorrat_kj;verdorben_kg;gegessen_kj;bewunderung;abscheu;selbst_anders;gemerkt;erfindungen;eigene_erfindungen;verfahren;tiere;tierarten;herden;tiere_geboren;tiere_gestorben;gerissen;bisse_wesen;wesen_gerissen;jaeger_nah_m;jaeger_meiden;tiere_zugezogen;tiere_fortgezogen;blitze;schwelbraende;blitzfeuer;bewuchs_verbrannt_kg;holz_verbrannt_kg;feuer_gesehen;feuerstellen;vertraute_tiere;zahme_tiere;folgende_tiere;fuetterungen;anbauwissen;saat_kg;gesaet_kg;beete;ernten;getrocknet_kg;verbraucht_kg"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: Array = []
	var opt := {}
	for arg in OS.get_cmdline_user_args():
		var eq := str(arg).find("=")
		if eq > 0 and str(arg).substr(0, eq) in ["stand", "alle", "fortsetzen"]:
			opt[str(arg).substr(0, eq)] = str(arg).substr(eq + 1)
		else:
			a.append(arg)
	var stand := str(opt.get("stand", ""))
	var stand_days := maxf(0.01, float(opt.get("alle", "2")))
	var resume := str(opt.get("fortsetzen", "0")) == "1"
	var map_id := str(a[0]) if a.size() > 0 else "lichtung_jahreslauf"
	var days := float(a[1]) if a.size() > 1 else 32.0
	var pop := int(a[2]) if a.size() > 2 else 0
	var dt := float(a[3]) if a.size() > 3 else 1.0
	var csv_path := str(a[4]) if a.size() > 4 else ""
	var dump_path := str(a[5]) if a.size() > 5 else ""
	var harvest := a.size() > 6 and str(a[6]) == "1"
	if resume and (stand == "" or harvest):
		print("FEHLER fortsetzen=1 braucht stand=<Datei> und geht nicht mit ernte=1")
		quit(2)
		return
	var load_path := _resume_path(stand) if resume else ""
	var harvest_kj := 0.0
	var harvest_next := 0.0
	var harvest_day := {}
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
	var r := SaveManager.load_into(life, load_path) if load_path != "" else life.new_game(int(db.config("world").get("seed", 12345)), map_id)
	if not r.get("ok", false):
		print("FEHLER ", r)
		quit(1)
		return
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var dn: DayNightSystem = life.ctx.day_night
	var day_s := dn.day_length_s
	print("Karte %s, Profil %s, Pflanzen %d, Raster %d, Biotage je Spieltag %.2f" % [map_id, pm.eco.profile, pm.eco.plants.size(), pm.eco.gw * pm.eco.gh, pm.eco.bio_per_day])
	var report_step := day_s * (0.25 if csv_path != "" else 0.5)
	var next_report := 0.0
	var next_stand := stand_days * day_s
	if load_path != "":
		if life.map.id != map_id:
			print("FEHLER Zwischenstand gehört zur Karte %s, nicht %s" % [life.map.id, map_id])
			quit(2)
			return
		next_report = (floorf(life.ctx.now() / report_step + 1e-6) + 1.0) * report_step
		next_stand = (floorf(life.ctx.now() / next_stand + 1e-6) + 1.0) * next_stand
		print("Fortgesetzt bei Tag %.3f aus %s: %s; abgebrochene Handlungen: %d" % [life.ctx.now() / day_s, load_path, str(r["message"]), (r["cancelled_actions"] as Array).size()])
	var csv := _open_csv(csv_path, life.ctx.now() / day_s if load_path != "" else -1.0)
	if csv_path != "" and csv == null:
		print("FEHLER CSV nicht schreibbar: ", csv_path)
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	var dead_seen := {}
	for id in life.ctx.creatures:
		if not life.ctx.creatures[id].alive:
			dead_seen[id] = true
	while life.ctx.now() < days * day_s:
		life.step(dt)
		for id in life.ctx.creatures:
			if not life.ctx.creatures[id].alive and not dead_seen.has(id):
				dead_seen[id] = true
				print("Tod Tag %.2f: %s" % [life.ctx.now() / day_s, _state_of(life, life.ctx.creatures[id])])
		if harvest and life.ctx.now() >= harvest_next:
			harvest_next += 30.0
			for fid in life.ctx.foods:
				var hf: FoodSource = life.ctx.foods[fid]
				var kg := hf.available_kg()
				if kg > 0.0:
					hf.amount_kg -= kg
					life.ctx.ledger.eaten_kg += kg
					harvest_kj += kg * hf.energy_j_per_kg / 1000.0
					var dk := int(floor(life.ctx.now() / day_s))
					harvest_day[dk] = float(harvest_day.get(dk, 0.0)) + kg * hf.energy_j_per_kg / 1000.0
		if life.ctx.now() >= next_report:
			next_report += report_step
			var m := pm.metrics()
			var leaf := 0.0
			var res := 0.0
			var wood := 0.0
			var dmg := 0.0
			var root_kg := 0.0
			var mycel := 0.0
			var fungi := 0
			var phases := {}
			for id in pm.eco.plants:
				var pl: Plant = pm.eco.plants[id]
				leaf += pl.leaf
				res += pl.reserve
				if str(pm.eco.species(pl.species).get("kind", "")) == EcologySystem.KIND_FUNGUS:
					if pl.alive():
						fungi += 1
					mycel += pl.root
					continue
				if pl.species != "P007":
					continue          # Kräuter und Gräser: nur in der Spalte „arten“
				wood += pl.wood
				root_kg += pl.root
				dmg = maxf(dmg, pl.damage)
				phases[pl.phase] = int(phases.get(pl.phase, 0)) + 1
			var food := 0.0
			var shrooms := 0.0
			for fid in life.ctx.foods:
				if (life.ctx.foods[fid] as FoodSource).kind == "P007":
					food += (life.ctx.foods[fid] as FoodSource).amount_kg
				else:
					shrooms += (life.ctx.foods[fid] as FoodSource).amount_kg
			for id in life.ctx.creatures:          # Alpha 1.11: wer hungert, mit Vorhaben und Nahrung ringsum (Ursachensuche)
				var hc: Creature = life.ctx.creatures[id]
				if hc.alive and hc.metabolism.energy_fraction() < 0.2:
					print("Hunger Tag %.2f: %s" % [life.ctx.now() / day_s, _state_of(life, hc)])
			if csv != null:
				csv.store_line(";".join([str(snappedf(life.ctx.now() / day_s, 0.01)), dn.season_name(life.ctx.now()), str(snappedf(life.ctx.climate.base_air_c(), 0.01)), str(snappedf(pm._moist(Vector3(10, 0, 10)), 0.001)),
					str(int(m.get("lebend", 0))), str(leaf), str(wood), str(root_kg), str(res), str(food), str(m.get("streu_tm_kg", 0.0)), str(m.get("boden_n_kg", 0.0)),
					str(m.get("gebunden_kg", 0.0)), str(m.get("veratmet_kg", 0.0)), str(m.get("zersetzt_kg", 0.0)), str(life.ctx.ledger.grown_kg), str(life.ctx.ledger.to_litter_kg), str(fungi), str(mycel), str(shrooms), str(pm.eco.book["respired_fungi"]), str(pm.eco.totals(life.ctx.foods)["seeds_dm"]), str(pm.eco.book["germinated"]), str(pm.eco.book["died"]), str(int(m.get("lebend", 0)) - fungi), _species_counts(pm)] + _creature_cols(life) + [str(snappedf(_food_kj(life), 0.1)), _harvest_by_species(life)] + _supply_cols(life) + _regard_cols(life) + _invention_cols(life) + _animal_cols(life) + _fire_cols(life) + _farm_cols(life)))
				csv.flush()
			print("Tag %5.1f %-9s %5.1f°C feucht %.2f | lebend %d Blatt %.2f Holz %.1f Res %.2f Beeren %.2f kg | Streu %.1f N %.3f | geb %.2f vera %.2f zers %.2f | Fehler TM %s N %s | Pilze %d Myzel %.2f Fruchtk. %.2f kg | Samen %.3f kg gekeimt %d tot %d | max Schaden %.2f %s | Nahrung %.0f kJ %s" % [
				life.ctx.now() / day_s, dn.season_name(life.ctx.now()), life.ctx.climate.base_air_c(), pm._moist(Vector3(10, 0, 10)), int(m.get("lebend", 0)), leaf, wood, res, food,
				float(m.get("streu_tm_kg", 0.0)), float(m.get("boden_n_kg", 0.0)), float(m.get("gebunden_kg", 0.0)), float(m.get("veratmet_kg", 0.0)), float(m.get("zersetzt_kg", 0.0)),
				str(snappedf(float(m.get("bilanzfehler_tm_kg", 0.0)), 1e-12)), str(snappedf(float(m.get("bilanzfehler_n_kg", 0.0)), 1e-14)), fungi, mycel, shrooms, float(pm.eco.totals(life.ctx.foods)["seeds_dm"]), int(pm.eco.book["germinated"]), int(pm.eco.book["died"]), dmg, str(phases), _food_kj(life), _harvest_by_species(life)])
		if stand != "" and life.ctx.now() >= next_stand:
			next_stand += stand_days * day_s
			var sr := SaveManager.save(life, stand)
			print("Zwischenstand Tag %.2f: %s" % [life.ctx.now() / day_s, str(sr["message"])])
	if csv != null:
		csv.close()
	if dump_path != "":
		var pls: Array = []
		for id in pm.eco.plants:
			var pl: Plant = pm.eco.plants[id]
			pls.append({"id": pl.id, "art": pl.species, "x": pl.position.x, "z": pl.position.z, "stufe": pl.stage, "lebend_kg": pl.living_dm(), "alter_d": pl.age_d, "phase": pl.phase})
		var bank: Array = []
		for c in pm.eco.seeds:
			for sid in pm.eco.seeds[c]:
				bank.append([int(c), str(sid), float(pm.eco.seeds[c][sid])])
		var df := FileAccess.open(dump_path, FileAccess.WRITE)
		df.store_string(JSON.stringify({"gw": pm.eco.gw, "gh": pm.eco.gh, "grid_m": pm.eco.grid_m, "pflanzen": pls, "samen": bank,
			"streu": Array(pm.eco.litter), "land": Array(pm.eco.land), "tag": life.ctx.now() / day_s, "gekeimt": pm.eco.book["germinated"], "gestorben": pm.eco.died_by}))
		df.close()
	if harvest:
		var line := ""
		for dk in range(int(days)):
			line += "%d:%.0f " % [dk, float(harvest_day.get(dk, 0.0))]
		print("Geerntet je Spieltag [kJ]: " + line)
		print("Geerntet gesamt: %.0f kJ" % harvest_kj)
	for e in life.ctx.chronicle.entries:
		print("Chronik Tag %.1f: %s – Wesen #%d, %s: %s%s" % [float(e["t"]) / day_s, str(e["invention"]), int(e["creature"]), str(e["origin"]), str(e["text"]), " (eigene Erfindung)" if bool(e.get("own", false)) else ""])
	print("Laufzeit %.1f s, Nahrungsbilanz %s, Prüfung %s" % [(Time.get_ticks_msec() - t0) / 1000.0, str(life.ctx.ledger.balance_error(life.ctx)), str(life.modules.audit_all())])
	life.dispose()
	quit(0)


## Alpha 1.9 (Plan B1, T21): Tiere je Art (mit Herden in der Ferne), Geburten, Todesfälle, gerissene Beute; Bisse auf Pflanzenwesen und dadurch getötete
## Wesen; Abstand des nächsten Jägers von Wesen zum nächsten lebenden Wesen [m] (leer = keiner); Jäger, die Wesen nach eigener Erfahrung meiden; über den Kartenrand zu- und fortgezogene Tiere (T32).
func _animal_cols(life: LifeSimulation) -> Array:
	var sys: AnimalSystem = life.ctx.animals_sys
	if sys == null or not sys.enabled:
		return ["", "", "", "", "", "", "", "", "", "", "", ""]
	var by := {}
	var near := INF
	var avoid := 0
	for id in life.ctx.animals:
		var a: Animal = life.ctx.animals[id]
		if not a.alive:
			continue
		by[a.species_id] = int(by.get(a.species_id, 0)) + 1
		if sys.hunts_creatures(a.species_id):
			avoid += int(AnimalBehavior.avoids_creatures(a, life.ctx))
			for cid in life.ctx.creatures:
				var cr: Creature = life.ctx.creatures[cid]
				if cr.alive:
					near = minf(near, life.ctx.distance_xz(cr.position, a.position))
	var keys := by.keys()
	keys.sort()
	return [str(sys.alive_count()), ",".join(keys.map(func(k): return "%s:%d" % [k, by[k]])), str(sys.herds.size()), str(sys.stats["born"]), str(sys.stats["died"]), str(sys.stats["kills"]),
		str(sys.stats["creature_bites"]), str(sys.stats["creature_kills"]), str(snappedf(near, 0.1)) if near < INF else "", str(avoid), str(int(sys.stats.get("arrived", 0))), str(int(sys.stats.get("left", 0)))]


## Alpha 1.10 (Plan B18): Blitze, davon glimmend im Holz, daraus und direkt entstandene Naturfeuer, verbrannter Bewuchs und verbrannte Stücke [kg],
## lebende Wesen, die schon ein Feuer gesehen haben, angelegte Feuerstellen.
func _fire_cols(life: LifeSimulation) -> Array:
	var fs: FireSystem = life.ctx.fire
	if fs == null:
		return ["", "", "", "", "", "", ""]
	var seen := 0
	for id in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[id]
		seen += int(cr.alive and int(cr.tech.get("fire", {}).get("seen_n", 0)) > 0)
	return [str(int(life.ctx.climate.weather.flashes)), str(int(fs.book["smolders"])), str(int(fs.book["lightning_fires"])), str(snappedf(float(fs.book["veg_burned_dm"]), 0.001)), str(snappedf(float(fs.book["burned_kg"]), 0.001)),
		str(seen), str(int(fs.book.get("hearths", 0)))]


## Alpha 1.11 (Plan B1): Tiere, die einem lebenden Wesen vertraut sind (Vertrautheit ab 0,3), zahm sind, auf sein Zeichen folgen; gute Kontakte (Füttern);
## Wesen mit eigenem Wissen vom Keimen einer Art; Saat gesammelt und gesät [kg Trockenmasse], vorbereitete Beete, Ernten; verdampftes Wasser beim
## Haltbarmachen und als Werkstoff verbrauchte Nahrung [kg].
func _farm_cols(life: LifeSimulation) -> Array:
	var fam := 0
	var tame := 0
	var fol := 0
	var fed := 0
	for id in life.ctx.animals:
		var a: Animal = life.ctx.animals[id]
		if not a.alive:
			continue
		var f := [false, false, false]
		for cid in a.known:
			if not a.known[cid] is Dictionary or not life.ctx.creatures.has(cid) or not life.ctx.creatures[cid].alive:
				continue
			f[0] = f[0] or AnimalRelation.value(a, cid, "fam") >= 0.3
			f[1] = f[1] or AnimalRelation.is_tame(life.ctx, a, cid)
			f[2] = f[2] or AnimalRelation.follows(life.ctx, a, cid)
			fed += int((a.known[cid] as Dictionary).get("pos", 0))
		fam += int(f[0])
		tame += int(f[1])
		fol += int(f[2])
	var agri := 0
	for id in life.ctx.creatures:
		var lv := -1
		var ag: Dictionary = life.ctx.creatures[id].tech.get("agri", {})
		for sid in ag:
			lv = maxi(lv, int(ag[sid]))
		agri += int(life.ctx.creatures[id].alive and lv >= 2)
	var bk: Dictionary = life.ctx.farm.book if life.ctx.farm != null else {}
	return [str(fam), str(tame), str(fol), str(fed), str(agri), str(snappedf(float(bk.get("seed_collected_dm", 0.0)), 1e-5)), str(snappedf(float(bk.get("sown_dm", 0.0)), 1e-5)),
		str(int(bk.get("prepared_cells", 0))), str(int(bk.get("harvests", 0))), str(snappedf(life.ctx.ledger.dried_loss_kg, 1e-4)), str(snappedf(life.ctx.ledger.used_kg, 1e-4))]


## Alpha 1.11: Zustand eines Wesens für die Ursachensuche (Hunger, Tod).
func _state_of(life: LifeSimulation, cr: Creature) -> String:
	var near := INF
	var kj20 := 0.0
	for fid in life.ctx.foods:
		var f: FoodSource = life.ctx.foods[fid]
		if f.available_kg() < 0.01:
			continue
		var d := life.ctx.distance_xz(cr.position, f.position)
		near = minf(near, d)
		if d <= 20.0:
			kj20 += f.available_kg() * f.energy_j_per_kg / 1000.0
	return "Wesen #%d (%.0f, %.0f) Energie %.0f %% %s | %s: %s | Ziel %s | kennt %d Nahrungsstellen, %d Vorhaben ruhen, nächste Nahrung %.1f m, im Umkreis 20 m %.0f kJ | %s" % [cr.id, cr.position.x, cr.position.z, 100.0 * cr.metabolism.energy_fraction(),
		"tot" if not cr.alive else "lebt", cr.behavior_state, cr.behavior_reason.left(120), str(cr.goal).left(80), cr.food_memory.size(), cr.no_way.size(), near, kj20, str(cr.decision.get("chosen", "")).left(60)]


## Alpha 1.8 (Plan B1): eigenständige Entdeckungen – Einträge der Erfindungs-Chronik, davon eigene (ohne Leitlinien-Eintrag),
## verschiedene Verfahren, die mindestens ein Wesen selbst erfolgreich ausgeführt hat.
func _invention_cols(life: LifeSimulation) -> Array:
	var own := 0
	for e in life.ctx.chronicle.entries:
		own += int(bool(e.get("own", false)))
	var procs := {}
	for id in life.ctx.creatures:
		var pr: Dictionary = life.ctx.creatures[id].tech.get("procedures", {})
		for k in pr:
			if str(pr[k].get("level", "")) == "erfolgreich":
				procs[k] = true
	return [str(life.ctx.chronicle.entries.size()), str(own), str(procs.size())]


## Alpha 1.7 (D22): Haltungen (gerichtete Paare lebender Wesen), Wesen, die sich selbst anders fühlen, Paare, bei denen etwas auffällt.
func _regard_cols(life: LifeSimulation) -> Array:
	var n := {AppearanceSystem.ADMIRE: 0, AppearanceSystem.AVERSE: 0, "": 0}
	var me := 0
	for id in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[id]
		if not cr.alive:
			continue
		if float((cr.looks.get("self", {}) as Dictionary).get("d", 0.0)) >= float(life.ctx.m("appearance").get("notice", 0.3)):
			me += 1
		for o in cr.relations.rel:
			if cr.relations.rel[o].has("regard") and life.ctx.creatures.has(o) and life.ctx.creatures[o].alive:
				n[str(cr.relations.rel[o]["regard"]["cat"])] += 1
	return [str(n[AppearanceSystem.ADMIRE]), str(n[AppearanceSystem.AVERSE]), str(me), str(n[AppearanceSystem.ADMIRE] + n[AppearanceSystem.AVERSE] + n[""])]


## Zwischenstand zum Fortsetzen: die Datei, sonst ihre Sicherung (Abbruch mitten im Schreiben), sonst "" (von vorn).
func _resume_path(stand: String) -> String:
	for p in [stand, SaveManager.backup_path(stand)]:
		var c := SaveManager.read_file(p)
		if c["ok"]:
			return p
		print("Kein brauchbarer Zwischenstand: ", c["message"])
	return ""


## CSV öffnen: neu mit Kopfzeile (day < 0) oder die Zeilen bis zum Zwischenstand behalten und anhängen.
func _open_csv(path: String, day: float) -> FileAccess:
	if path == "":
		return null
	var keep: Array = [CSV_HEAD]
	if day >= 0.0 and FileAccess.file_exists(path):
		for line in FileAccess.get_file_as_string(path).split("\n", false):
			if line != CSV_HEAD and line.contains(";") and float(line.get_slice(";", 0)) <= day + 0.01:
				keep.append(line)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		for line in keep:
			f.store_line(line)
		f.flush()
	return f


## Wesen (Ü1/Ü3, AP12): lebend, gestorben, mittlerer Hunger, gegessen [kg], freie Nahrung [kg], Todesursachen.
func _creature_cols(life: LifeSimulation) -> Array:
	var s := life.population_summary()
	var causes := {}
	for id in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[id]
		if not cr.alive:
			var c := str(cr.death.get("cause", "?"))
			causes[c] = int(causes.get(c, 0)) + 1
	var parts: Array = []
	for c in causes:
		parts.append("%s:%d" % [c, causes[c]])
	return [str(int(s["alive"])), str(int(s["dead"])), str(snappedf(float(s["avg_hunger"]), 0.001)), str(life.ctx.ledger.eaten_kg), str(float(s["food_free_kg"])), "|".join(parts)]


## Lebende Pflanzen je Art als „P007:27,P011:14,…“ (für die Bilder).
func _species_counts(pm: PlantsModule) -> String:
	var c := {}
	for id in pm.eco.plants:
		var pl: Plant = pm.eco.plants[id]
		if pl.alive():
			c[pl.species] = int(c.get(pl.species, 0)) + 1
	var keys := c.keys()
	keys.sort()
	var parts: Array = []
	for k in keys:
		parts.append("%s:%d" % [k, c[k]])
	return ",".join(parts)



## Alpha 1.5.1: verfügbare Nahrungsenergie aller Quellen [kJ] (Menge × Energie je kg; ohne Fische und Vorrat).
func _food_kj(life: LifeSimulation) -> float:
	var e := 0.0
	for fid in life.ctx.foods:
		var f: FoodSource = life.ctx.foods[fid]
		e += f.amount_kg * f.energy_j_per_kg / 1000.0
	return e


## Alpha 1.5.1: Ernteteile je Art (kg frisch) als „P007:1.2,W001:3.4,…“.
func _harvest_by_species(life: LifeSimulation) -> String:
	var c := {}
	for fid in life.ctx.foods:
		var f: FoodSource = life.ctx.foods[fid]
		c[f.kind] = float(c.get(f.kind, 0.0)) + f.amount_kg
	var keys := c.keys()
	keys.sort()
	var parts: Array = []
	for k in keys:
		parts.append("%s:%.1f" % [k, c[k]])
	return ",".join(parts)


## Alpha 1.5.1: Fischbestand, gefangen, Vorrat [kJ], verdorben, gegessene Nahrungsenergie [kJ].
func _supply_cols(life: LifeSimulation) -> Array:
	var fs = life.ctx.fish
	var fish_kg: float = fs.total_kg() if fs != null and fs.enabled else 0.0
	# gegessene Nahrungsenergie aller Wesen (aufgenommen ÷ Verdauungsanteil), lebende und tote
	var eff := float(life.ctx.cfg.get("metabolism", {}).get("digest_efficiency", 0.8))
	var food_j := 0.0
	for cid in life.ctx.creatures:
		food_j += float((life.ctx.creatures[cid] as Creature).metabolism.totals.get("food_energy_j", 0.0))
	return [str(snappedf(fish_kg, 0.001)), str(snappedf(life.ctx.ledger.caught_kg, 0.001)), str(snappedf(FoodStoreSystem.stock_kj(life.ctx), 0.1)), str(snappedf(life.ctx.ledger.spoiled_kg, 0.001)),
		str(snappedf(food_j / maxf(1e-9, eff) / 1000.0, 0.1))]
