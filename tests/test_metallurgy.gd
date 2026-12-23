class_name TestMetallurgy
extends TestCeramics
## Abnahmetests Alpha 1.15 – Erz, Verhüttung, Legierungen, Metallwerkzeuge (Plan: docs/plan_alpha_1_15.md; Roadmap Abschnitt 1.15).
##   E1 Stoffe: neue Materialien gültig; Legierungen als berechnete Definition (Schmelzbereich, Härte, Sprödigkeit nach Anteil)
##   E2 Enthalpiemodell mit Schmelzbereich: Umkehrung Temperatur ↔ Enthalpie, Flüssiganteil
##   E3 Erze: Funde mit eigenem Material und Mineralanteil; Altbestände werden angehoben
##   E4 Aufbereitung: Zerkleinern (Arbeit), Waschen (Dichte, Korn), Bilanz
##   E5 Rösten/Glühen: Malachit, Bleiglanz, Galmei – Stoff- und Wärmebilanz
##   E6 Verhütten im Tiegel: kein Metall ohne Erz, Holzkohle und Temperatur; Bilanz; Ausbeute mit Zuschlag
##   E7 Zinn, Blei; offenes Verhütten in der Glut (Schlackenkuchen, Metallkörner)
##   E8 Legieren: Kupfer + Zinn → Bronze; Kupfer + Blei mischt sich nicht; Zinn + Blei → Weichlot
##   E9 Messing durch Zementation, offen und verschlossen
##   E10 Zweiteilige Form: Beil, Pickel; Gussfehler; Form öffnen; schäften
##   E11 Dengeln und Weichglühen
##   E12 Pickel löst Gestein schneller als eine Geweihpicke

const HOT := 1420.0


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in _tests():
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Metall-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _tests() -> Array:
	return [_e01_alloys, _e02_enthalpy, _e03_finds, _e04_dressing, _e05_roasting, _e06_smelting, _e07_tin_lead_open, _e08_alloying, _e09_brass,
		_e10_casting, _e11_edge, _e12_pick]


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Metall] " + name, "ok": ok, "detail": detail})


# ── Hilfen ─────────────────────────────────────

func _setup() -> Array:
	var life := _game()
	var a: Creature = life.ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	_feed(a)
	return [life, a, p]


## Stück mit genau kg Masse; Wärmeinhalt aus der Umgebung.
func _kg(life: LifeSimulation, mat: String, kg: float, pos: Vector3, label: String = "") -> MaterialPiece:
	var rho: float = life.ctx.sim.materials.get_material(mat).density
	var d := pow(6.0 * kg / rho / PI, 1.0 / 3.0)
	var mp := _piece(life, mat, "lump", Vector3(d, d, d), pos, label if label != "" else mat)
	var e := kg * mp.material().enthalpy_from_temperature(293.15, 0.0)
	life.ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - e
	mp.mass_kg = kg
	mp.thermal_energy_j = e
	return mp


func _temp(life: LifeSimulation, mp: MaterialPiece, t: float) -> void:
	var lf := 1.0 if mp.material().has_melting() and t > mp.material().liquidus_k() else 0.0
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(minf(t, mp.material().valid_max_k), lf))


## Tiegel (gebrannt) mit Inhalt; alles auf Temperatur t halten und den Schmelzschritt rechnen lassen.
func _crucible(life: LifeSimulation, a: Creature, p: Vector3, kg: float = 1.2) -> MaterialPiece:
	return _fired(life, a, "tiegel", "wulst", kg, p + Vector3(0.4, 0, 0))


func _into(life: LifeSimulation, cup: MaterialPiece, mp: MaterialPiece) -> void:
	mp.container_id = cup.id
	mp.position = cup.position + Vector3(0, cup.inner_floor_m() + 0.001, 0)


## Hält den Tiegel und seinen Inhalt auf t und ruft den Schritt des Moduls (Spielstunden).
func _hold_hot(life: LifeSimulation, cup: MaterialPiece, t: float, hours: float) -> void:
	var ctx := life.ctx
	var step_s := 1.0
	var n := int(hours * 3600.0 / (step_s / 3600.0 * 3600.0) * (ctx.day_night.day_length_s / 86400.0))
	for i in n:
		_temp(life, cup, minf(t, 1440.0))
		for c in ConstructionSystem.contents_of(ctx, cup.id):
			var mp := c as MaterialPiece
			if absf(mp.temperature_k() - t) > 0.5:
				_temp(life, mp, t)
		ctx.metallurgy.tick(step_s)


func _contents(life: LifeSimulation, cup: MaterialPiece, mat: String) -> MaterialPiece:
	for c in ConstructionSystem.contents_of(life.ctx, cup.id):
		if (c as MaterialPiece).material_id == mat:
			return c
	return null


func _world_kg(life: LifeSimulation) -> float:
	var s := 0.0
	for mid in life.ctx.material_pieces:
		s += (life.ctx.material_pieces[mid] as MaterialPiece).mass_kg
	return s


## Stoffbilanz der Metallurgie: Stücke + Gase + Trübe + Zinkverlust − Sauerstoff aus der Luft.
func _balance(life: LifeSimulation) -> float:
	var b: Dictionary = life.ctx.metallurgy.book
	return _world_kg(life) + float(b["co2_kg"]) + float(b["h2o_kg"]) + float(b["so2_kg"]) + float(b["tailings_kg"]) + float(b["zn_lost_kg"]) - float(b["o2_kg"])


# ── E1 ─────────────────────────────────────────

func _e01_alloys() -> void:
	var reg: MaterialRegistry = MaterialRegistry.new()
	var ok := reg.load_directory("res://data/materials")
	var need := ["tin", "lead", "gold", "silver", "bronze", "brass", "solder", "malachite", "copper_oxide", "tin_ore", "galena", "lead_oxide", "calamine", "zinc_oxide", "slag"]
	var miss: Array = []
	for m in need:
		if not reg.has_material(m):
			miss.append(m)
	_check("E1 15 neue Stoffe gültig geladen", ok and miss.is_empty(), "fehlt %s; Fehler %s" % [str(miss), str(reg.errors)])
	var hs: Array = []
	var tl: Array = []
	var last_h := reg.get_material("copper").w("hardness")
	var last_t := reg.get_material("copper").melting_point
	var mono := true
	for x in [0.02, 0.05, 0.1, 0.14]:
		var d := AlloySystem.definition(reg, "bronze", {"cu": 1.0 - x, "sn": x})
		mono = mono and d.w("hardness") > last_h and d.liquidus_k() < last_t and d.melting_point < d.liquidus_k()
		last_h = d.w("hardness")
		last_t = d.liquidus_k()
		hs.append("%.2f" % last_h)
		tl.append("%.0f" % (last_t - 273.15))
	_check("E1 Bronze: mehr Zinn → härter (%s) und niedriger schmelzend (%s °C)" % [" < ".join(hs), " > ".join(tl)], mono)
	var b10 := AlloySystem.definition(reg, "bronze", {"cu": 0.9, "sn": 0.1})
	_check("E1 Bronze mit 10 %% Zinn: 1.000 °C / 830 °C (Getty), %.1f HV gegossen (Tanaka 106,5)" % b10.w("hv"),
		absf(b10.liquidus_k() - 1273.15) < 0.01 and absf(b10.melting_point - 1103.15) < 0.01 and absf(b10.w("hv") - 106.5) < 0.01)
	var b22 := AlloySystem.definition(reg, "bronze", {"cu": 0.78, "sn": 0.22})
	_check("E1 Bronze mit 22 % Zinn ist spröde und nicht mehr kalt zu treiben", b22.fracture_behavior == "brittle" and not b22.is_plastic() and b10.is_plastic())
	_check("E1 Zuordnung: Cu+Sn Bronze, Cu+Zn Messing, Sn+Pb Weichlot, Cu+Pb nichts, 99,8 % Cu Kupfer",
		str(AlloySystem.classify({"cu": 0.9, "sn": 0.1})["id"]) == "bronze" and str(AlloySystem.classify({"cu": 0.7, "zn": 0.3})["id"]) == "brass"
		and str(AlloySystem.classify({"sn": 0.6, "pb": 0.4})["id"]) == "solder" and str(AlloySystem.classify({"cu": 0.7, "pb": 0.3})["id"]) == "" and str(AlloySystem.classify({"cu": 0.998, "sn": 0.002})["id"]) == "copper")
	var mp := MaterialPiece.new()
	mp.material_id = "bronze"
	mp.lithic = {"alloy": {"cu": 0.92, "sn": 0.08}}
	mp.mass_kg = 0.3
	AlloySystem.bind(mp, reg)
	mp.thermal_energy_j = 0.3 * mp.material().enthalpy_from_temperature(300.0)
	mp.id = 7
	var back := MaterialPiece.from_dict(JSON.parse_string(JSON.stringify(mp.to_dict())), reg)
	_check("E1 Gespeichertes Bronzestück hat nach dem Laden dieselben Eigenschaften", back.material() == mp.material() and absf(back.temperature_k() - 300.0) < 1e-3, "%s, %.3f K" % [back.material().display_name, back.temperature_k()])


# ── E2 ─────────────────────────────────────────

func _e02_enthalpy() -> void:
	var reg: MaterialRegistry = MaterialRegistry.new()
	reg.load_directory("res://data/materials")
	var d := AlloySystem.definition(reg, "bronze", {"cu": 0.9, "sn": 0.1})
	var worst := 0.0
	var mono := true
	var last := -1.0
	for i in 300:
		var t := 300.0 + 5.0 * i
		var h := d.enthalpy_from_temperature(t, 1.0 if t > d.liquidus_k() else 0.0)
		worst = maxf(worst, absf(d.temperature_from_enthalpy(h) - t))
		mono = mono and h > last
		last = h
	var tm := 0.5 * (d.melting_point + d.liquidus_k())
	_check("E2 Schmelzbereich: Temperatur ↔ Enthalpie umkehrbar (größter Fehler %.6f K), stetig steigend, Mitte halb flüssig (%.2f)" % [worst, d.liquid_fraction_from_enthalpy(d.enthalpy_from_temperature(tm))],
		worst < 1e-6 and mono and absf(d.liquid_fraction_from_enthalpy(d.enthalpy_from_temperature(tm)) - 0.5) < 1e-6)
	var cu := reg.get_material("copper")
	_check("E2 Reinmetall unverändert: Kupfer schmilzt bei einem Punkt (%.2f K)" % cu.melting_point, cu.melting_range_k == 0.0 and absf(cu.temperature_from_enthalpy(cu.melt_start_h() + 100000.0) - cu.melting_point) < 1e-9 and absf(cu.melt_end_h() - cu.melt_start_h() - cu.latent_heat_fusion) < 1e-6)


# ── E3 ─────────────────────────────────────────

func _e03_finds() -> void:
	var fk := GeologyModel.find_kinds()
	_check("E3 Neue Lagerstätten im Kalkstein: Galmei und Bleiglanz; gediegenes Silber im Erzgestein", fk.has("calamine") and fk.has("galena") and fk.has("native_silver")
		and str(fk["calamine"]["model_material"]) == "calamine" and str(fk["gold"]["model_material"]) == "gold")
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var mp: MaterialPiece = ew._make_find("malachite", Vector3i(10, 5, 12), s[2], 300.0, 285.0)
	var mp2: MaterialPiece = ew._make_find("malachite", Vector3i(10, 5, 12), s[2], 300.0, 285.0)
	_check("E3 Malachitfund: eigenes Material mit Mineralanteil (%s), dieselbe Zelle gibt dasselbe" % OreSystem.text(mp),
		mp.material_id == "malachite" and OreSystem.frac(mp, "min") >= 0.35 and OreSystem.frac(mp, "min") <= 0.75 and absf(OreSystem.frac(mp, "min") - OreSystem.frac(mp2, "min")) < 1e-12 and absf(mp.mass_kg - mp2.mass_kg) < 1e-12)
	# Altbestand aus 1.4–1.14: Erzgestein als Modellmaterial
	var old := _kg(life, "ore_rock", 0.4, s[2], "Zinnerz")
	old.origin = "find:tin_ore"
	_temp(life, old, 288.0)
	var b0 := _thermal_ok(life)
	var ok := OreSystem.upgrade_find(ctx, old)
	_check("E3 Fund aus einem alten Spielstand angehoben: Zinnstein, gleiche Masse und Temperatur, Wärmebilanz geschlossen", ok and old.material_id == "tin_ore" and absf(old.mass_kg - 0.4) < 1e-12 and absf(old.temperature_k() - 288.0) < 1e-6
		and OreSystem.frac(old, "ox") > 0.4 and absf(_thermal_ok(life) - b0) < 1e-3, "%s, %.6f J" % [OreSystem.text(old), _thermal_ok(life) - b0])


# ── E4 ─────────────────────────────────────────

func _e04_dressing() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var ore := _kg(life, "tin_ore", 0.4, p + Vector3(0.4, 0, 0))
	ore.lithic["grain_mm"] = 40.0
	var w1 := OreSystem.crush_work_j(ore, 5.0)
	OreSystem.crush(ctx, ore, w1)
	_check("E4 Zerkleinern: %.0f J bringen 0,4 kg von 40 auf %.2f mm (Vorhersage 5 mm), feiner kostet mehr (%.0f J bis 1 mm)" % [w1, float(ore.lithic["grain_mm"]), OreSystem.crush_work_j(ore, 1.0)],
		absf(float(ore.lithic["grain_mm"]) - 5.0) < 0.01 and OreSystem.crush_work_j(ore, 1.0) > w1)
	# Schläge des Wesens zerkleinern (dieselbe Handlung wie jede Bearbeitung)
	var ore2 := _kg(life, "malachite", 0.3, p + Vector3(0.45, 0, 0.1))
	var ham := _piece(life, "stone", "lump", Vector3(0.09, 0.08, 0.08), p + Vector3(0.2, 0, 0), "Klopfstein")
	ToolUseSystem.hold(ctx, a, ham.id, "one")
	var g0 := float(ore2.lithic["grain_mm"])
	ctx.executor.request(a.id, "deform_material", ore2.id, null, {"strikes": 12})
	_run(life, 24.0, 0.05)
	_check("E4 Zwölf Schläge mit dem Klopfstein: Malachit von %.0f auf %.1f mm, Masse unverändert" % [g0, float(ore2.lithic["grain_mm"])], float(ore2.lithic["grain_mm"]) < g0 * 0.7 and absf(ore2.mass_kg - 0.3) < 1e-9, _last(ctx, a.id))
	# Waschen
	var b0 := _balance(life)
	var gr0 := 1.0 - OreSystem.frac(ore, "gan")
	var tin0 := OreSystem.frac(ore, "ox") * ore.mass_kg
	for i in 4:
		OreSystem.wash(ctx, ore)
	var gr1 := 1.0 - OreSystem.frac(ore, "gan")
	var tin1 := OreSystem.frac(ore, "ox") * ore.mass_kg
	var mal := _kg(life, "malachite", 0.4, p)
	mal.lithic["grain_mm"] = 5.0
	var mg0 := 1.0 - OreSystem.frac(mal, "gan")
	for i in 4:
		OreSystem.wash(ctx, mal)
	var mg1 := 1.0 - OreSystem.frac(mal, "gan")
	_check("E4 Waschen: Zinnstein %.0f → %.0f %% Mineral, Verlust %.1f %%; leichterer Malachit trennt sich schlechter (%.0f → %.0f %%)" % [gr0 * 100.0, gr1 * 100.0, (1.0 - tin1 / tin0) * 100.0, mg0 * 100.0, mg1 * 100.0],
		gr1 > gr0 + 0.05 and tin1 / tin0 > 0.85 and (1.0 - gr1) / (1.0 - gr0) < (1.0 - mg1) / (1.0 - mg0))
	_check("E4 Stoffbilanz beim Waschen geschlossen (Trübe gebucht %.4f kg)" % float(ctx.metallurgy.book["tailings_kg"]), absf(_balance(life) - b0 - 0.4) < 1e-9, "%.9f kg" % (_balance(life) - b0 - 0.4))


# ── E5 ─────────────────────────────────────────

func _e05_roasting() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var p: Vector3 = s[2]
	var rows: Array = []
	var ok := true
	var b0 := _balance(life)
	var th0 := _thermal_ok(life)
	var added := 0.0
	for k in [["malachite", "copper_oxide", 900.0, 0.71949], ["galena", "lead_oxide", 1000.0, 0.93288], ["calamine", "zinc_oxide", 900.0, 0.64902]]:
		var mp := _kg(life, k[0], 0.5, p)
		added += 0.5
		var m0 := OreSystem.frac(mp, "min") * mp.mass_kg
		var g0 := OreSystem.frac(mp, "gan") * mp.mass_kg
		_temp(life, mp, 500.0)
		for i in 60:
			OreSystem.calcine_step(ctx, mp, 1.0)
		var cold_ok: bool = mp.material_id == str(k[0])
		for i in 4000:
			if mp.temperature_k() < float(k[2]) or mp.temperature_k() > float(k[2]) + 5.0:
				_temp(life, mp, float(k[2]))
			OreSystem.calcine_step(ctx, mp, 1.0)
			if mp.material_id == k[1]:
				break
		var ox := OreSystem.frac(mp, "ox") * mp.mass_kg
		ok = ok and cold_ok and mp.material_id == k[1] and absf(ox - m0 * float(k[3])) < 2e-4 and absf(OreSystem.frac(mp, "gan") * mp.mass_kg - g0) < 1e-6
		rows.append("%s %.3f kg → Oxid %.4f kg (Stöchiometrie %.4f)" % [k[0], m0, ox, m0 * float(k[3])])
	_check("E5 Rösten und Glühen: kalt geschieht nichts, heiß nach der Stöchiometrie – %s" % "; ".join(rows), ok)
	_check("E5 Stoffbilanz mit CO₂, Wasserdampf, SO₂ und Sauerstoff geschlossen; Wärmebilanz geschlossen", absf(_balance(life) - b0 - added) < 1e-8 and absf(_thermal_bal(life) - th0) < 1e-2,
		"%.10f kg, %.6f J" % [_balance(life) - b0 - added, _thermal_bal(life) - th0])


func _thermal_bal(life: LifeSimulation) -> float:
	life.ctx.kilns._sync_store()
	return _thermal_ok(life)


# ── E6 ─────────────────────────────────────────

func _e06_smelting() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	# a) ohne Kohle, b) zu kalt, c) ohne Erz, d) richtig
	var out := {}
	for v in ["ohne Kohle", "zu kalt", "richtig", "mit Zuschlag"]:
		var cup := _crucible(life, a, p)
		var ore := _kg(life, "malachite", 0.25, cup.position)
		ore.lithic["grain_mm"] = 3.0
		_into(life, cup, ore)
		if v != "ohne Kohle":
			_into(life, cup, _kg(life, "charcoal", 0.05, cup.position))
		if v == "mit Zuschlag":
			_into(life, cup, _kg(life, "sand", 0.05, cup.position))
		var b0 := _balance(life)
		var th0 := _thermal_bal(life)
		var cu0 := OreSystem.frac(ore, "min") * ore.mass_kg * 0.71949 * 0.79887
		_hold_hot(life, cup, 900.0 if v == "zu kalt" else HOT, 30.0)
		var cu := _contents(life, cup, "copper")
		var slag := _contents(life, cup, "slag")
		var in_slag := OreSystem.frac(slag, "met") * slag.mass_kg if slag != null else 0.0
		out[v] = {"cu": cu.mass_kg if cu != null else 0.0, "cu0": cu0, "slag": slag != null, "in_slag": in_slag, "db": _balance(life) - b0, "dth": _thermal_bal(life) - th0, "liquid": cu != null and cu.liquid_fraction() >= 1.0}
		for c in ConstructionSystem.contents_of(ctx, cup.id):
			(c as MaterialPiece).container_id = 0
	var r: Dictionary = out["richtig"]
	var z: Dictionary = out["mit Zuschlag"]
	_check("E6 Kein Metall ohne Holzkohle (%.4f kg) und keines unter der Reduktions- und Schmelztemperatur (%.4f kg)" % [out["ohne Kohle"]["cu"], out["zu kalt"]["cu"]], float(out["ohne Kohle"]["cu"]) == 0.0 and float(out["zu kalt"]["cu"]) == 0.0)
	_check("E6 Malachit + Holzkohle bei %.0f °C: %.1f g flüssiges Kupfer von %.1f g im Erz, %.1f g in der Schlacke; mit Sand als Zuschlag %.1f g" % [HOT - 273.15, float(r["cu"]) * 1000.0, float(r["cu0"]) * 1000.0, float(r["in_slag"]) * 1000.0, float(z["cu"]) * 1000.0],
		bool(r["liquid"]) and bool(r["slag"]) and float(r["cu"]) > 0.5 * float(r["cu0"]) and float(r["cu"]) + float(r["in_slag"]) <= float(r["cu0"]) * 1.0001 and float(r["cu"]) + float(r["in_slag"]) > 0.95 * float(r["cu0"]) and float(z["cu"]) > float(r["cu"]))
	_check("E6 Stoff- und Wärmebilanz der Verhüttung geschlossen (%.10f kg, %.6f J)" % [float(r["db"]) + float(z["db"]), absf(float(r["dth"])) + absf(float(z["dth"]))], absf(float(r["db"])) < 1e-8 and absf(float(z["db"])) < 1e-8 and absf(float(r["dth"])) < 1e-2 and absf(float(z["dth"])) < 1e-2)
	_check("E6 Prüfung des Moduls ohne Befund", (ctx.metallurgy.audit() as Array).is_empty(), str(ctx.metallurgy.audit()))


# ── E7 ─────────────────────────────────────────

func _e07_tin_lead_open() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var res := {}
	for v in [["tin_ore", "tin", 1290.0, "tin_ore"], ["galena", "lead", 950.0, "galena"]]:
		var cup := _crucible(life, a, p)
		var ore := _kg(life, v[0], 0.3, cup.position)
		ore.lithic["grain_mm"] = 3.0
		if v[0] == "galena":   # erst rösten (an der Luft)
			for i in 4000:
				_temp(life, ore, 1000.0)
				OreSystem.calcine_step(ctx, ore, 1.0)
				if ore.material_id == "lead_oxide":
					break
		_into(life, cup, ore)
		_into(life, cup, _kg(life, "charcoal", 0.05, cup.position))
		_hold_hot(life, cup, float(v[2]), 40.0)
		var m := _contents(life, cup, v[1])
		res[v[1]] = m.mass_kg if m != null else 0.0
		for c in ConstructionSystem.contents_of(ctx, cup.id):
			(c as MaterialPiece).container_id = 0
	_check("E7 Zinn aus Zinnstein bei 1.017 °C (%.0f g), Blei aus geröstetem Bleiglanz schon bei 677 °C (%.0f g)" % [float(res["tin"]) * 1000.0, float(res["lead"]) * 1000.0], float(res["tin"]) > 0.05 and float(res["lead"]) > 0.05)
	# offen in der Glut: Schlackenkuchen mit Kupferkörnern
	var kid := _kiln(life, a, p + Vector3(3.0, 0, 0))
	var cen: Vector3 = ctx.kilns.center(kid)
	var ore2 := _kg(life, "malachite", 0.3, cen)
	ore2.lithic["grain_mm"] = 5.0
	var coal := _kg(life, "charcoal", 0.6, cen + Vector3(0.1, 0, 0))
	ctx.fire.ignite_piece(coal, "Testfeuer", 0)
	ctx.kilns.shield_last[ore2.id] = kid
	var i2 := 0
	while i2 < 4000 and ore2.material_id != "slag":
		_temp(life, ore2, HOT)
		if not ctx.fire.burning.has(coal.id):
			break
		ctx.metallurgy.tick(1.0)
		i2 += 1
	var met := OreSystem.frac(ore2, "met") * ore2.mass_kg
	_check("E7 Offen in der Glut verhüttet: Schlackenkuchen mit %.1f g Kupferkörnern (kein Tiegel nötig)" % (met * 1000.0), ore2.material_id == "slag" and met > 0.03, "%s nach %d s" % [OreSystem.text(ore2), i2])
	_temp(life, ore2, 293.15)
	var r0 := OreSystem.pick_prills(ctx, a, ore2)
	OreSystem.crush(ctx, ore2, OreSystem.crush_work_j(ore2, 1.0))
	var r1 := OreSystem.pick_prills(ctx, a, ore2)
	_check("E7 Körner lesen geht erst nach dem Zerschlagen (vorher %s, danach %.1f g)" % ["wenig" if r0.get("ok", false) else "nichts", float(r1.get("kg", 0.0)) * 1000.0], r1.get("ok", false) and float(r1["kg"]) > float(r0.get("kg", 0.0)) * 2.0, str(r1.get("message", "")))


# ── E8 ─────────────────────────────────────────

func _e08_alloying() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var cup := _crucible(life, a, p, 1.3)
	var cu := _kg(life, "copper", 0.36, p)
	var sn := _kg(life, "tin", 0.04, p)
	_into(life, cup, cu)
	_into(life, cup, sn)
	# Zinn flüssig, Kupfer noch fest: nichts mischt sich
	_temp(life, sn, 700.0)
	_temp(life, cu, 700.0)
	ctx.metallurgy._mix_step(cup.id)
	var still := cu.material_id == "copper" and ctx.material_pieces.has(sn.id)
	_temp(life, cu, 1380.0)
	_temp(life, sn, 1380.0)
	var th0 := _thermal_bal(life)
	var e0 := cu.thermal_energy_j + sn.thermal_energy_j
	ctx.metallurgy._mix_step(cup.id)
	var br := _contents(life, cup, "bronze")
	_check("E8 Erst wenn beide flüssig sind, entsteht Bronze: %s" % (br.material().display_name if br != null else "nichts"), still and br != null and absf(br.mass_kg - 0.4) < 1e-9 and absf(float(br.lithic["alloy"]["sn"]) - 0.1) < 1e-6)
	_check("E8 Masse und Wärme der Mischung erhalten (%.6f J), Temperatur %.1f K" % [_thermal_bal(life) - th0, br.temperature_k() if br != null else 0.0], br != null and absf(br.thermal_energy_j - e0) < 1e-6 and absf(br.temperature_k() - 1380.0) < 0.5 and absf(_thermal_bal(life) - th0) < 1e-3)
	# Nachlegen verändert den Anteil
	var sn2 := _kg(life, "tin", 0.04, p)
	_into(life, cup, sn2)
	_temp(life, sn2, 1380.0)
	ctx.metallurgy._mix_step(cup.id)
	_check("E8 Mehr Zinn in dieselbe Schmelze: %.1f %% Zinn" % (float(br.lithic["alloy"]["sn"]) * 100.0), absf(float(br.lithic["alloy"]["sn"]) - 0.08 / 0.44) < 1e-6 and br.material().w("hardness") > 4.0)
	# Kupfer und Blei
	var cup2 := _crucible(life, a, p + Vector3(0, 0, 0.5))
	var c2 := _kg(life, "copper", 0.2, p)
	var pb := _kg(life, "lead", 0.1, p)
	for m in [c2, pb]:
		_into(life, cup2, m)
		_temp(life, m, 1380.0)
	ctx.metallurgy._mix_step(cup2.id)
	_check("E8 Kupfer und Blei bleiben getrennt", c2.material_id == "copper" and pb.material_id == "lead" and ctx.material_pieces.has(pb.id))
	var cup3 := _crucible(life, a, p + Vector3(0, 0, 0.8))
	var t3 := _kg(life, "tin", 0.12, p)
	var p3 := _kg(life, "lead", 0.08, p)
	for m2 in [t3, p3]:
		_into(life, cup3, m2)
		_temp(life, m2, 650.0)
	ctx.metallurgy._mix_step(cup3.id)
	var lot := _contents(life, cup3, "solder")
	_check("E8 Zinn und Blei ergeben Weichlot, Schmelzbeginn %.0f °C" % (lot.material().melting_point - 273.15 if lot != null else 0.0), lot != null and absf(lot.material().melting_point - 455.35) < 0.1)
	_check("E8 Prüfung des Moduls ohne Befund", (ctx.metallurgy.audit() as Array).is_empty(), str(ctx.metallurgy.audit()))


# ── E9 ─────────────────────────────────────────

func _e09_brass() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var zn := {}
	for v in ["offen", "verschlossen"]:
		var cup := _crucible(life, a, p, 1.3)
		var cu := _kg(life, "copper", 0.15, p)
		var ore := _kg(life, "zinc_oxide", 0.35, p)
		ore.lithic["grain_mm"] = 2.0
		var b0 := 0.0
		for m in [cu, ore, _kg(life, "charcoal", 0.05, p)]:
			_into(life, cup, m)
		if v == "verschlossen":
			var lid := _fired(life, a, "deckel", "platte", 0.2, p)
			var rl := SmeltSystem.cover(ctx, a, cup, lid)
			_check("E9 Deckel aufgesetzt, Fuge verstrichen: %s" % str(rl["message"]), rl["ok"] and cup.lithic.has("lid") and not ctx.material_pieces.has(lid.id))
		b0 = _balance(life)
		var th0 := _thermal_bal(life)
		_hold_hot(life, cup, 1270.0, 60.0)
		var br := _contents(life, cup, "brass")
		zn[v] = float(br.lithic["alloy"]["zn"]) if br != null else 0.0
		_check("E9 Zementation %s bei 997 °C: Kupfer bleibt fest und wird Messing mit %.1f %% Zink; Bilanz %.10f kg, %.6f J" % [v, float(zn[v]) * 100.0, _balance(life) - b0, _thermal_bal(life) - th0],
			br != null and absf(_balance(life) - b0) < 1e-8 and absf(_thermal_bal(life) - th0) < 1e-2)
		if v == "verschlossen":
			var ru := SmeltSystem.uncover(ctx, a, cup)
			_check("E9 Deckel wieder abgenommen, Masse erhalten", ru["ok"] and not cup.lithic.has("lid") and absf(_balance(life) - b0) < 1e-8)
		for c in ConstructionSystem.contents_of(ctx, cup.id):
			(c as MaterialPiece).container_id = 0
	_check("E9 Der verschlossene Tiegel gibt mehr Zink ins Kupfer (%.1f gegen %.1f %%), nie über 32 %%" % [float(zn["verschlossen"]) * 100.0, float(zn["offen"]) * 100.0], float(zn["verschlossen"]) > float(zn["offen"]) and float(zn["verschlossen"]) <= 0.32 and float(zn["offen"]) <= 0.28)
	_check("E9 Tonbilanz ohne Befund", (ctx.kilns.audit() as Array).is_empty(), str(ctx.kilns.audit()))


# ── E10 ────────────────────────────────────────

func _half(life: LifeSimulation, a: Creature, cast: String, p: Vector3) -> MaterialPiece:
	var mp := _clay(life, 0.61, p, 0.22)
	var r := ClaySystem.form(life.ctx, a, mp.id, "formhaelfte", "platte", 0, cast)
	if not r["ok"]:
		return null
	_set_water(life, mp, 0.0)
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(1000.0, 0.0))
	for i in 400:
		ClaySystem.fire_step(life.ctx, mp, 1100.0, 10.0)
		if float(mp.lithic["fired"]) >= 1.0:
			break
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(293.15, 0.0))
	return mp


## Gießt kg der Schmelze comp in eine neue zweiteilige Form cast und öffnet sie nach dem Abkühlen.
func _cast(life: LifeSimulation, a: Creature, cast: String, mat: String, comp: Dictionary, kg: float, p: Vector3) -> MaterialPiece:
	var ctx := life.ctx
	var h1 := _half(life, a, cast, p)
	var h2 := _half(life, a, cast, p)
	var j := MetalCraft.join_mold(ctx, a, h1.id, h2.id)
	if not j["ok"]:
		return null
	var mold: MaterialPiece = ctx.material_pieces[int(j["id"])]
	var melt := _kg(life, mat, kg, p)
	if not comp.is_empty():
		AlloySystem.rebind(ctx, melt, comp)
	_temp(life, melt, melt.material().liquidus_k() + 60.0)
	var r := MaterialProcessSystem.pour(ctx, melt, mold)
	if not r["ok"]:
		return null
	var c: MaterialPiece = r["cast"]
	MetalCraft.on_cast(ctx, c, mold, a.id)
	_temp(life, c, 293.15)
	MetalCraft.open_mold(ctx, a, mold.id)
	return c


func _e10_casting() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var x := _half(life, a, "beil", p)
	var y := _half(life, a, "pickel", p)
	var bad := MetalCraft.join_mold(ctx, a, x.id, y.id)
	_check("E10 Hälften verschiedener Formen passen nicht zusammen", not bad["ok"], str(bad["message"]))
	var axe := _cast(life, a, "beil", "bronze", {"cu": 0.9, "sn": 0.1}, 0.40, p)
	var cu_axe := _cast(life, a, "beil", "copper", {}, 0.40, p)
	_check("E10 Beil aus Bronze gegossen: %s, %.0f g" % [LithicForm.summary(axe, ctx), axe.mass_kg * 1000.0], axe != null and LithicForm.can(axe, "hacken", ctx) and bool(axe.lithic["socket"]))
	_check("E10 Gießbarkeit nach der Zusammensetzung: Gussfehler Bronze %.0f %%, reines Kupfer %.0f %%" % [axe.damage * 100.0, cu_axe.damage * 100.0], axe.damage < cu_axe.damage)
	var short: MaterialPiece = _cast(life, a, "beil", "bronze", {"cu": 0.9, "sn": 0.1}, 0.12, p)
	_check("E10 Zu wenig Metall: unvollständiger Guss ohne Schneide", short != null and not LithicForm.can(short, "hacken", ctx) and short.label.contains("unvollständig"), short.label if short != null else "")
	var rod := _wood(life, 0.45, 0.025, p)
	var h := MetalCraft.haft(ctx, a, axe.id, rod.id)
	var asm: Assembly = ctx.assemblies.get(int(h.get("id", 0)), null)
	_check("E10 Geschäftet im Schaftloch, ohne Faserwicklung: %s" % str(h.get("message", "")), h["ok"] and asm != null and asm.head_part_id == axe.id and str(asm.connections[0]["method"]) == "schaftloch")
	var probs := ConstructionSystem.audit(ctx)
	_check("E10 Konsistenzprüfung der Gegenstände ohne Befund", probs.is_empty(), "; ".join(probs).substr(0, 300))
	# mehrfach gießen, bis die Form reißt
	var hm1 := _half(life, a, "stab", p)
	var hm2 := _half(life, a, "stab", p)
	var mj := MetalCraft.join_mold(ctx, a, hm1.id, hm2.id)
	var mold: MaterialPiece = ctx.material_pieces[int(mj["id"])]
	var n := 0
	while not bool(mold.lithic.get("cracked", false)) and n < 20:
		var m := _kg(life, "tin", 0.1, p)
		_temp(life, m, 560.0)
		var pr := MaterialProcessSystem.pour(ctx, m, mold)
		MetalCraft.on_cast(ctx, pr["cast"], mold, a.id)
		_temp(life, pr["cast"], 293.15)
		MetalCraft.open_mold(ctx, a, mold.id)
		n += 1
	_check("E10 Dieselbe Form hält %d Güsse, dann reißt sie" % n, n == 6)


# ── E11 ────────────────────────────────────────

func _e11_edge() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var axe := _cast(life, a, "beil", "bronze", {"cu": 0.9, "sn": 0.1}, 0.40, p)
	var h0 := axe.work_hardness()
	var w0 := float(axe.lithic["edges"][0]["angle_deg"])
	var hammer := _piece(life, "stone", "lump", Vector3(0.08, 0.075, 0.075), p, "Klopfstein")
	a.position = axe.position + Vector3(0.35, 0, 0)
	ToolUseSystem.hold(ctx, a, hammer.id, "one")
	_feed(a)
	ctx.executor.request(a.id, "deform_material", axe.id, null, {"strikes": 20})
	_run(life, 40.0, 0.05)
	_check("E11 Dengeln: Schneide %.1f → %.1f°, Härte %.2f → %.2f, Stauchung %.2f" % [w0, float(axe.lithic["edges"][0]["angle_deg"]), h0, axe.work_hardness(), axe.strain], axe.strain > 0.02 and axe.work_hardness() > h0 and float(axe.lithic["edges"][0]["angle_deg"]) < w0, _last(ctx, a.id))
	for i in 400:
		MetalCraft.hammer_edge(axe, 40.0)
		if axe.strain > 0.9:
			break
	_check("E11 Über der Kaltverformbarkeit reißt die Schneide (Stauchung %.2f, Risse %.0f %%)" % [axe.strain, axe.damage * 100.0], axe.damage > 0.05)
	var dmg := axe.damage
	var hh := axe.work_hardness()
	for i in 400:
		_temp(life, axe, 900.0)
		ctx.metallurgy.anneal_step(axe, 1.0)
		if axe.strain <= 0.0:
			break
	_temp(life, axe, 293.15)
	_check("E11 Weichglühen bei 627 °C: Härte %.2f → %.2f, wieder treibbar, Risse bleiben" % [hh, axe.work_hardness()], axe.strain == 0.0 and absf(axe.work_hardness() - h0) < 1e-6 and absf(axe.damage - dmg) < 1e-9)


# ── E12 ────────────────────────────────────────

func _e12_pick() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var ew: EarthworksSystem = ctx.earthworks
	var stone: int = ctx.world.palette.id_of("stone")
	var pick := _cast(life, a, "pickel", "bronze", {"cu": 0.9, "sn": 0.1}, 0.5, p)
	var rod := _wood(life, 0.45, 0.025, p)
	var h := MetalCraft.haft(ctx, a, pick.id, rod.id)
	var ant := _piece(life, "antler", "rod", Vector3(0.3, 0.03, 0.03), p, "Geweihpicke")
	ant.lithic = {"kind": "worked", "tip_deg": 30.0}
	var sw1 := ToolUseSystem.swing(ctx, a, int(h["id"]))
	var sw2 := ToolUseSystem.swing(ctx, a, ant.id)
	var e1 := ew.tool_efficiency(sw1, stone)
	var e2 := ew.tool_efficiency(sw2, stone)
	var t1 := ew.required_j(stone) / maxf(1e-9, float(sw1["energy_j"]) * float(e1["eff"])) * float(sw1["duration_s"])
	var t2 := ew.required_j(stone) / maxf(1e-9, float(sw2["energy_j"]) * float(e2["eff"])) * float(sw2["duration_s"])
	_check("E12 Funktion picken aus der Geometrie: Bronzepickel und Geweih", LithicForm.can(pick, "picken", ctx) and LithicForm.can(ant, "picken", ctx))
	_check("E12 Ein Block Stein: Bronzepickel %.0f s (Wirkungsgrad %.2f), Geweihpicke %.0f s (%.2f)" % [t1, float(e1["eff"]), t2, float(e2["eff"])], float(e1["eff"]) > float(e2["eff"]) and t1 < t2, "%s / %s" % [str(e1), str(e2)])
