class_name SeaLeg
extends RefCounted
## Alpha 1.17 (Plan W6): eine Überfahrt über das offene Meer, in Schritten gerechnet, sobald das Boot die Insel verlässt.
## Dieselben Regeln wie auf der Insel: Fahrt aus Paddelleistung, Wind und Widerstand (BoatSystem), Wetter der Klimazone (WeatherSystem mit
## eigenem Zufall aus Startwert und Reisenummer), Stoffwechsel mit Licht und Arbeit (Metabolism), Essen aus der Ladung, Seegang gegen Freibord.
## Vereinfachung: Lufttemperatur ohne Ortseinfluss; gepaddelt wird bei Licht; wer hungert, isst aus der Ladung, solange etwas da ist.

## Rückgabe {"t_s", "lost", "dead": {Wesen → Ursache}, "eaten_kg", "log": [Texte]}. Ändert Stoffwechsel und Gesundheit der Besatzung und die
## Nahrungsportionen der Ladung (sie reisen danach mit dem verbliebenen Rest).
static func run(ar: Archipelago, boat_id: int, to: int, vid: String) -> Dictionary:
	var ctx := ar.ctx
	var bs: BoatSystem = ctx.boats
	var b: Dictionary = bs.boats[boat_id]
	var sc: Dictionary = ar.cfg.get("sea", {})
	var dt := float(sc.get("step_s", 30.0))
	var crew: Array = (b["crew"] as Array).map(func(c): return ctx.creatures[int(c)])
	var left := ar.map().distance_m(ar.nr, to)
	var dir := ar.dir_to(to)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([ar.world_seed, vid, "see"])
	var we := WeatherSystem.new()
	var cl = ctx.climate
	var wet: bool = cl != null and cl.enabled
	if wet:
		we.from_dict(cl.weather.to_dict())
	var dn := ctx.day_night
	var out := {"t_s": 0.0, "lost": false, "dead": {}, "eaten_kg": 0.0, "log": []}
	var mcfg: Dictionary = ctx.c("metabolism")
	var max_s := float(sc.get("max_days", 40.0)) * dn.day_length_s
	var work := float(sc.get("work_share", 0.6))
	var t := 0.0
	var storms := 0
	var was_storm := false
	var sea_ledger := ResourceLedger.new()
	sea_ledger.digest_efficiency = ctx.ledger.digest_efficiency
	while left > 0.0:
		t += dt
		var now := ctx.now() + t
		var yf := dn.calendar.year_fraction(now)
		var tod := dn.time_of_day(now)
		var air := 15.0
		var light := 0.5
		var wind := 3.0
		var from := Vector2(0, -1)
		if wet:
			air = cl.model.air_base_c(dn.sky, yf, tod, we.cloud)
			we.tick(rng, now, dt, dn.day_length_s / 24.0, dn.calendar.season_index(now), air, Vector3(1000, 0, 1000))
			light = dn.sky.light(yf, tod) * (1.0 - float(we.p.get("cloud_light_loss", 0.5)) * we.cloud)
			wind = we.wind_m_s
			from = -we.blows_to()
			if we.kind == "gewitter" and not was_storm:
				storms += 1
			was_storm = we.kind == "gewitter"
		# Seegang: läuft das Boot voll?
		var h := bs.hull(boat_id)
		var st := BoatPhysics.float_state(h, bs.load_kg(b), float(bs.cfg.get("water", {}).get("rho_sea", 1025.0)), bs.cfg, float(bs.cfg.get("hull", {}).get("wave_m_per_ms", 0.012)) * wind)
		if not st["ok"]:
			out["lost"] = true
			(out["log"] as Array).append("Nach %.1f Tagen: %s (Wind %.0f m/s)" % [t / dn.day_length_s, str(st["why"]), wind])
			for cr in crew:
				if not (out["dead"] as Dictionary).has(cr.id):
					out["dead"][cr.id] = "ertrunken"
			break
		# Fahrt
		var fit: Array = []
		if light > 0.12:
			for cr in crew:
				if not (out["dead"] as Dictionary).has(cr.id) and cr.metabolism.energy_fraction() > 0.12:
					fit.append(cr)
		if rng.randf() >= work:
			fit = []          # Pause
		var v := float(bs.speed_with(boat_id, dir, fit, from, wind, 50.0)["v"])
		left -= v * dt
		# Körper
		for cr in crew:
			if (out["dead"] as Dictionary).has(cr.id):
				continue
			var lw := Photosynthesis.power_w(float(cr.caps.get("leaf_area_m2", 0.0)), light, 0.0, ctx.cfg)
			if wet:
				lw *= float(cl.photosynthesis_factor_c(air))
				cr.metabolism.rate_factor = float(cl.metabolic_factor_c(air))
			var aw: float = float(bs.cfg.get("paddle", {}).get("w_per_kg", 1.8)) * cr.mass_kg if cr in fit else 0.0
			var r: Dictionary = cr.metabolism.step(dt, cr.living_kg(), int(cr.caps.get("leaf_count", 0)), 0.0, aw, lw, ctx.cfg, cr.foreign_kg)
			if cr.metabolism.hunger() > 0.5:
				out["eaten_kg"] = float(out["eaten_kg"]) + _eat(ctx, b, cr, sea_ledger)
			if r["energy_empty"]:
				cr.health.starvation = minf(1.0, cr.health.starvation + float(mcfg.get("starvation_damage_per_s", 0.004)) * dt)
			if r["nutrients_empty"]:
				cr.health.starvation = minf(1.0, cr.health.starvation + float(mcfg.get("nutrient_starvation_damage_per_s", 0.002)) * dt)
			if cr.health.is_dead():
				out["dead"][cr.id] = "verhungert"
				(out["log"] as Array).append("Nach %.1f Tagen: #%d ist verhungert" % [t / dn.day_length_s, cr.id])
		if (out["dead"] as Dictionary).size() >= crew.size() or t > max_s:
			out["lost"] = true
			(out["log"] as Array).append("Nach %.1f Tagen treibt das Boot ohne lebende Besatzung ab" % (t / dn.day_length_s) if t <= max_s else "Nach %.0f Tagen verschollen" % (t / dn.day_length_s))
			break
	out["t_s"] = t
	if storms > 0:
		(out["log"] as Array).append("%d Gewitter überstanden" % storms if not out["lost"] else "%d Gewitter" % storms)
	return out


## Aus der Ladung essen, bis der Hunger klein ist. Die Menge ist auf der Insel als Ausfuhr gebucht (die Portion verlässt sie ganz).
static func _eat(ctx: LifeContext, b: Dictionary, cr: Creature, sea: ResourceLedger) -> float:
	var eaten := 0.0
	for oid in b["load"]:
		var it: FoodItem = ctx.items.get(int(oid), null)
		if it == null or it.mass_kg <= 1e-6 or it.energy_j_per_kg <= 0.0:
			continue
		var want := maxf(0.0, (0.95 - cr.metabolism.energy_fraction()) * cr.metabolism.energy_capacity_j) / (it.energy_j_per_kg * sea.digest_efficiency)
		var kg := minf(it.mass_kg, want)
		if kg <= 0.0:
			break
		cr.metabolism.ingest(kg, it.props(), sea)
		it.mass_kg -= kg
		ctx.ledger.exported_kg += kg          # verlässt die Insel mit dem Boot, wird unterwegs gegessen
		eaten += kg
		if cr.metabolism.energy_fraction() > 0.94:
			break
	return eaten
