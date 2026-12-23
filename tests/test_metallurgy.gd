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
##   E13 Löten: Weichlot am Feuer, Hartlot nur in heißer Brennstelle; die Verbindung löst sich über dem Schmelzbeginn des Lots
##   E14 Metallrohr aus dünnem Blech, damit Glas blasen
##   E17 Göttermenü: Gießerei hinstellen, Erze und Metalle platzieren; die Bilanz bleibt geschlossen
##   E18 Erz im Verhalten: zerschlagen, ins Feuer legen, Metallkörner lesen, Kopf schäften
##   E19 Neue Metalle im Körper (D22) und im Lebensbaum (D23)
##   E20 Speichern und Laden mitten im Verhütten; Legierung, Erzgehalt und Form bleiben erhalten
##   E21 „Lichtung“: kein Erz, leerer Abschnitt, keine Optionen
##   E16 Aus eigenem Bedarf: ein Wesen verhüttet Erz von sich aus, gießt und öffnet die Form; wer zusieht, lernt davon
##   E15 Ganze Kette mit Handlungen: Erz zerschlagen, Tiegel beschicken, im Ofen mit Blasebalg verhütten, Bronze gießen, Form öffnen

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
		_e10_casting, _e11_edge, _e12_pick, _e13_solder, _e14_pipe, _e15_chain, _e16_autonomous, _e17_god, _e18_behavior, _e19_bodies, _e20_save, _e21_lichtung]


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


# ── E13 ────────────────────────────────────────

func _e13_solder() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var x := _piece(life, "copper", "ingot", Vector3(0.12, 0.003, 0.03), p + Vector3(0.15, 0, 0.2), "Kupferstreifen")
	var y := _piece(life, "copper", "ingot", Vector3(0.12, 0.003, 0.03), p + Vector3(0.2, 0, 0.3), "Kupferstreifen")
	var lot := _kg(life, "solder", 0.02, p + Vector3(0.1, 0, 0.3), "Weichlot")
	ctx.executor.request(a.id, "solder_parts", x.id, null, {"other": y.id, "lot": lot.id})
	_run(life, 40.0, DT2)
	var cold := _last(ctx, a.id)
	var none: bool = x.assembly_id == 0
	# Feuer daneben
	for k in 3:
		var w := _wood(life, 0.4, 0.05, p + Vector3(0.65, 0.0, 0.1 * k))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	_run(life, 40.0, DT2)
	_feed(a)
	a.position = p
	ctx.executor.request(a.id, "solder_parts", x.id, null, {"other": y.id, "lot": lot.id})
	_run(life, 40.0, DT2)
	var hot := _last(ctx, a.id)
	var asm: Assembly = ctx.assemblies.get(x.assembly_id, null)
	_check("E13 Löten mit Weichlot (%.0f °C): ohne Feuer nicht (%s), am Feuer verbunden, %.0f g Lot verbraucht" % [lot.material().liquidus_k() - 273.15, cold.substr(0, 60), (0.02 - lot.mass_kg) * 1000.0],
		none and asm != null and y.assembly_id == asm.id and str(asm.connections[0]["method"]) == "loetung" and absf(lot.mass_kg - 0.01) < 1e-6, hot)
	if asm == null:
		return
	var soft_j := float(asm.connections[0]["capacity_j"])
	# Hartlot (Messing): in der Flamme eines Lagerfeuers zu kalt, in der heißen Brennstelle geht es
	var u := _piece(life, "copper", "ingot", Vector3(0.12, 0.003, 0.03), p, "Kupferstreifen")
	var v := _piece(life, "copper", "ingot", Vector3(0.12, 0.003, 0.03), p, "Kupferstreifen")
	var br := _kg(life, "brass", 0.02, p, "Hartlot")
	AlloySystem.rebind(ctx, br, {"cu": 0.62, "zn": 0.38})
	var h1 := MetalCraft.solder(ctx, a, u.id, v.id, br.id, 1000.0)
	var h2 := MetalCraft.solder(ctx, a, u.id, v.id, br.id, br.material().liquidus_k() + 30.0)
	var hard_j := float((ctx.assemblies[int(h2["id"])] as Assembly).connections[0]["capacity_j"]) if h2["ok"] else 0.0
	_check("E13 Hartlot Messing (%.0f °C): in der Flamme (727 °C) zu kalt, heiß genug hält es mehr (%.1f J je Schlag statt %.1f J)" % [br.material().liquidus_k() - 273.15, hard_j, soft_j], not h1["ok"] and h2["ok"] and hard_j > soft_j * 1.5, "%s / %s" % [str(h1["message"]), str(h2["message"])])
	var tin := _kg(life, "tin", 0.05, p)
	var tin2 := _kg(life, "tin", 0.05, p)
	var br2 := _kg(life, "brass", 0.02, p)
	_check("E13 Teile, die vor dem Lot schmelzen würden, lassen sich nicht löten", not MetalCraft.solder(ctx, a, tin.id, tin2.id, br2.id, 1400.0)["ok"])
	# zu heiß: die weiche Lötung löst sich, die harte hält
	var hid := int(h2.get("id", 0))
	for q in [x, y, u, v]:
		_temp(life, q, 520.0)
	MetalCraft.check_solder(ctx)
	_check("E13 Auf 247 °C erhitzt: die weiche Lötung löst sich (%d Teile frei), die harte hält" % [x, y].filter(func(q): return q.assembly_id == 0).size(), x.assembly_id == 0 and y.assembly_id == 0 and u.assembly_id == hid)
	var probs := ConstructionSystem.audit(ctx)
	_check("E13 Konsistenzprüfung ohne Befund", probs.is_empty(), "; ".join(probs).substr(0, 300))


# ── E14 ────────────────────────────────────────

func _e14_pipe() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var rod := _wood(life, 0.4, 0.012, p + Vector3(0.1, 0, 0.3))
	var thick := _piece(life, "copper", "ingot", Vector3(0.25, 0.006, 0.05), p + Vector3(0.2, 0, 0.2), "dickes Blech")
	ctx.executor.request(a.id, "roll_pipe", thick.id, null, {"rod": rod.id})
	_run(life, 60.0, DT2)
	var no := _last(ctx, a.id)
	var sheet := _piece(life, "copper", "ingot", Vector3(0.4, 0.0015, 0.05), p + Vector3(0.2, 0, 0.25), "Kupferblech")
	var kg0 := sheet.mass_kg
	ctx.executor.request(a.id, "roll_pipe", sheet.id, null, {"rod": rod.id})
	_run(life, 60.0, DT2)
	_check("E14 Rohr aus dünnem Kupferblech gebogen: %s, %.0f cm lang, %.0f mm weit; dickes Blech geht nicht" % [sheet.label, sheet.dims_m.x * 100.0, float(sheet.lithic.get("bore_m", 0.0)) * 1000.0],
		not MetalCraft.is_pipe(thick) and MetalCraft.is_pipe(sheet) and absf(sheet.mass_kg - kg0) < 1e-9 and sheet.dims_m.x > 0.25, "%s / %s" % [no, _last(ctx, a.id)])
	var g := _kg(life, "glass", 0.3, p + Vector3(0.25, 0, 0), "Glas")
	g.lithic = {"kind": "glas", "k2o": 0.2, "cao": 0.09, "liquidus_k": 1200.0, "durable": true}
	_temp(life, g, 1300.0)
	var without := GlassSystem.shape(ctx, a, g.id, "blasen")
	ToolUseSystem.hold(ctx, a, sheet.id, "one")
	var blown := GlassSystem.shape(ctx, a, g.id, "blasen")
	var gl: MaterialPiece = ctx.material_pieces.get(int(blown.get("id", 0)), null)
	var core := _clay(life, 0.3, p + Vector3(0.3, 0, 0.1), 0.05)
	var over := GlassSystem.shape(ctx, a, g.id, "kern", core.id)
	var cv: MaterialPiece = ctx.material_pieces.get(int(over.get("id", 0)), null)
	var per_blown := gl.cavity_m3 / gl.mass_kg if gl != null else 0.0
	var per_core := cv.cavity_m3 / cv.mass_kg if cv != null else 0.0
	_check("E14 Glasblasen nur mit Metallrohr; das geblasene Gefäß fasst je Gramm Glas mehr (%.1f statt %.1f cm³ über Tonkern)" % [per_blown * 1000.0, per_core * 1000.0],
		not without["ok"] and blown["ok"] and gl != null and per_blown > per_core * 2.0, "%s / %s / %s" % [str(without["message"]), str(blown["message"]), str(over.get("message", ""))])


# ── E15 ────────────────────────────────────────

## Handlung anfordern und bis zum Ende rechnen; Rückgabe: letzte Meldung.
func _do(life: LifeSimulation, a: Creature, type: String, target: int, params: Dictionary = {}, secs: float = 60.0) -> String:
	_feed(a)
	var rq := life.ctx.executor.request(a.id, type, target, null, params)
	if not (rq["result"] as ActionResult).ok:
		return "%s abgelehnt: %s" % [type, (rq["result"] as ActionResult).message]
	for i in int(secs / DT2):
		life.step(DT2)
		if not life.ctx.executor.running.has(a.id):
			break
	return _last(life.ctx, a.id)


func _e15_chain() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p + Vector3(1.1, 0, 0.5)
	_feed(a)
	var steps: Array = []
	var kid := _kiln(life, a, p)
	var cen: Vector3 = ctx.kilns.center(kid)
	var spot := a.position
	var cup := _fired(life, a, "tiegel", "wulst", 1.3, spot + Vector3(0.3, 0, 0))
	# 1. Erz mit dem Klopfstein zerschlagen
	var ore := _kg(life, "malachite", 0.45, spot + Vector3(0.35, 0, 0.3), "Malachit")
	ore.lithic["ore"] = {"m": "malachite", "min": 0.75, "ox": 0.0, "met": 0.0, "gan": 0.25}
	var ham := _piece(life, "stone", "lump", Vector3(0.09, 0.08, 0.08), spot + Vector3(0.1, 0, 0.3), "Klopfstein")
	steps.append(_do(life, a, "equip_tool", ham.id))
	for i in 12:
		steps.append(_do(life, a, "deform_material", ore.id, {"strikes": 30}, 90.0))
		if float(ore.lithic["grain_mm"]) <= 6.0:
			break
	var grain := float(ore.lithic["grain_mm"])
	steps.append(_do(life, a, "drop", 0, {"object": true}))
	# 2. Tiegel beschicken: Kupfererz, Zinnstein, Holzkohle, Sand
	var tin := _kg(life, "tin_ore", 0.03, spot + Vector3(0.2, 0, 0.35), "Zinnstein")
	tin.lithic["ore"] = {"m": "tin_ore", "min": 0.0, "ox": 0.8, "met": 0.0, "gan": 0.2}
	var coal := _kg(life, "charcoal", 0.08, spot + Vector3(0.1, 0, 0.4), "Holzkohle")
	var sand := _kg(life, "sand", 0.04, spot + Vector3(0.0, 0, 0.35), "Sand")
	for q in [ore, tin, coal, sand]:
		steps.append(_do(life, a, "equip_tool", q.id))
		steps.append(_do(life, a, "put_into_container", cup.id, {"purpose": "beschicken"}))
	var n_in := ConstructionSystem.contents_of(ctx, cup.id).size()
	# 3. in den Ofen, Feuer, Blasebalg
	steps.append(_do(life, a, "equip_tool", cup.id, {"carry": true}))
	a.position = cen + Vector3(0.8, 0, 0.3)
	steps.append(_do(life, a, "load_kiln", 0, {"kiln": kid}))
	var in_kiln := ctx.distance_xz(cup.position, cen) < 0.5
	for k in 4:
		var w := _wood(life, 0.6, 0.045, cen + Vector3(-0.15 + 0.1 * k, 0.05, -0.15))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.6, 0.004), a.position, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(life, a, "duese", "wulst", 0.15, a.position)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	ClaySystem.make_bellows(ctx, a, hide.id, du.id, cord.id)
	_bellows_aside(life, a, kid)
	var t_air := 0.0
	var melt: MaterialPiece = null
	for round in 60:
		_feed(a)
		ctx.executor.request(a.id, "blow_air", 0, null, {"kiln": kid, "seconds": 60.0})
		_run(life, 60.0, DT2)
		t_air += 60.0
		if round % 3 == 2:
			for k in 2:
				_wood(life, 0.6, 0.045, cen + Vector3(-0.1 + 0.2 * k, 0.05, -0.2))
		melt = _contents(life, cup, "bronze")
		if melt != null and melt.liquid_fraction() >= 0.99 and _contents(life, cup, "malachite") == null and _contents(life, cup, "copper_oxide") == null:
			break
	var sn := float((AlloySystem.comp_of(melt) as Dictionary).get("sn", 0.0)) if melt != null else 0.0
	var peak := float(ctx.kilns.kilns[kid]["peak_k"])
	var conts: Array = ConstructionSystem.contents_of(ctx, cup.id).map(func(q): return "%s %.1f g" % [q.material_id, q.mass_kg * 1000.0])
	_check("E15 Vom Erz zur Bronze mit Handlungen: Korn %.1f mm, Tiegel mit %d Zutaten beschickt, im Ofen mit Blasebalg (%.0f s Luft, höchstens %.0f °C) %.0f g Bronze mit %.1f %% Zinn" % [grain, n_in, t_air, peak - 273.15, (melt.mass_kg if melt != null else 0.0) * 1000.0, sn * 100.0],
		n_in == 4 and in_kiln and melt != null and melt.mass_kg > 0.08 and sn > 0.02, "%s | %s" % [", ".join(conts), "; ".join(steps).right(500)])
	if melt == null:
		return
	# 4. zweiteilige Form, Schlacke abziehen, gießen
	var h1 := _half(life, a, "meissel", cen + Vector3(0.85, 0, 0.2))
	var h2 := _half(life, a, "meissel", cen + Vector3(0.9, 0, 0.35))
	a.position = cen + Vector3(0.75, 0, 0.25)
	var js := _do(life, a, "join_mold", h1.id, {"other": h2.id})
	var mold: MaterialPiece = null
	for id in ctx.material_pieces:
		if MetalCraft.is_mold2(ctx.material_pieces[id]):
			mold = ctx.material_pieces[id]
	var sk := _do(life, a, "skim_slag", cup.id)
	var rod := _wood(life, 0.7, 0.03, a.position)
	ToolUseSystem.hold(ctx, a, rod.id, "one")
	var hs := _do(life, a, "insert_handle", cup.id, {}, 6.0)
	var ps := _do(life, a, "pour_into_mold", ConstructionSystem.top_id(ctx, cup.id), {"mold": mold.id if mold != null else 0}, 10.0)
	var kg_cast := 0.0
	if mold != null:
		for c in ConstructionSystem.contents_of(ctx, mold.id):
			kg_cast += (c as MaterialPiece).mass_kg
	# 5. abkühlen lassen, Form öffnen
	var os := ""
	for i in 40:
		_run(life, 30.0, DT2)
		os = _do(life, a, "open_mold", mold.id if mold != null else 0, {}, 10.0)
		if os.contains("succeeded"):
			break
	var tool: MaterialPiece = null
	for id in ctx.material_pieces:
		var q2: MaterialPiece = ctx.material_pieces[id]
		if str(q2.lithic.get("tool", "")) == "meissel":
			tool = q2
	_check("E15 In die zweiteilige Form gegossen und geöffnet: %s, %.0f g, Funktionen %s" % [tool.label if tool != null else "–", kg_cast * 1000.0, LithicForm.summary(tool, ctx) if tool != null else "–"],
		tool != null and tool.material_id == "bronze" and LithicForm.can(tool, "stechen", ctx), "%s | %s | %s | %s | %s" % [js, sk, hs, ps, os])
	_check("E15 Stoff- und Wärmebilanz der ganzen Kette ohne Befund", (ctx.metallurgy.audit() as Array).is_empty() and _thermal_ok(life) < 1.0, "%s; Wärme %.4f J" % [str(ctx.metallurgy.audit()), _thermal_ok(life)])


# ── E16 ────────────────────────────────────────

func _know_near(ctx: LifeContext, a: Creature, r: float) -> void:
	if a.tech.is_empty():
		a.tech = ProceduralKnowledge.default_tech()
	for id in ctx.material_pieces:
		var q: MaterialPiece = ctx.material_pieces[id]
		var d := ctx.distance_xz(q.position, a.position)
		if d < r:
			ProceduralKnowledge.see_object(ctx, a, int(id), d)


func _e16_autonomous() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var p := _flat(life, 2.0, 2.0)
	a.position = p + Vector3(1.6, 0, 0.8)
	b.position = p + Vector3(2.4, 0, 1.6)
	var kid := _kiln(life, a, p)
	var cen: Vector3 = ctx.kilns.center(kid)
	var side := cen + Vector3(1.6, 0, 0.9)
	var cup := _fired(life, a, "tiegel", "wulst", 1.3, side)
	var ore := _kg(life, "malachite", 0.35, side + Vector3(0.4, 0, 0.0), "Malachit")
	ore.lithic["ore"] = {"m": "malachite", "min": 0.75, "ox": 0.0, "met": 0.0, "gan": 0.25}
	var tin := _kg(life, "tin_ore", 0.06, side + Vector3(0.4, 0, 0.3), "Zinnstein")
	tin.lithic["ore"] = {"m": "tin_ore", "min": 0.0, "ox": 0.8, "met": 0.0, "gan": 0.2}
	_kg(life, "charcoal", 0.15, side + Vector3(0.1, 0, 0.35), "Holzkohle")
	_piece(life, "stone", "lump", Vector3(0.09, 0.08, 0.08), side + Vector3(0.2, 0, -0.3), "Klopfstein")
	var h1 := _half(life, a, "meissel", side + Vector3(-0.3, 0, 0.5))
	var h2 := _half(life, a, "meissel", side + Vector3(-0.3, 0, 0.5))
	MetalCraft.join_mold(ctx, a, h1.id, h2.id)
	for k in 8:
		_wood(life, 0.6, 0.06, side + Vector3(0.8 + 0.07 * k, 0, 0.8))
	_wood(life, 0.75, 0.03, side + Vector3(0.5, 0, 0.9))
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.6, 0.004), a.position, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(life, a, "duese", "wulst", 0.15, a.position)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	ClaySystem.make_bellows(ctx, a, hide.id, du.id, cord.id)
	_bellows_aside(life, a, kid)
	# Lagerfeuer in Sicht (für die Glut)
	for k in 5:
		var w := _wood(life, 0.6, 0.06, cen + Vector3(-3.0, 0.02, 0.1 * k))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	a.position = side + Vector3(0.2, 0, 0.2)
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 7.0)
	a.personality.values["neugier"] = 0.85
	a.personality.values["beharrlichkeit"] = 0.8
	_run(life, 2.0, DT2)
	var need := SmeltWork.need(a, ctx, ctx.work)
	_check("E16 Anlass aus dem, was das Wesen kennt: %s" % str(need.get("why", "–")), not need.is_empty(), str(SmeltWork.setup_of(a, ctx)))
	var far: Creature = ctx.creatures[int(ids[2])]
	far.position = p + Vector3(20, 0, 20)
	far.tech["objects"] = {}
	var ow: Dictionary = SmeltWork.setup_of(far, ctx)
	_check("E16 Wer Erz und Tiegel nicht kennt, hat keinen Anlass", ow.is_empty())
	a.behavior_enabled = true
	var w: WorkChain = null
	var t0 := ctx.now()
	for i in int(3600.0 / DT2):
		_feed(a)
		a.metabolism.nutrients_g = a.metabolism.nutrient_capacity_g
		life.step(DT2)
		var act: WorkChain = ctx.work.active(a)
		if act != null and act.goal == "verhuetten":
			w = act
		if w != null and not w.is_open():
			break
	var tool: MaterialPiece = null
	for id in ctx.material_pieces:
		var q2: MaterialPiece = ctx.material_pieces[id]
		if str(q2.lithic.get("tool", "")) == "meissel" and q2.shape != "mold":
			tool = q2
	_check("E16 Von sich aus verhüttet und gegossen (Kette „%s“, %s nach %.0f s): %s" % [w.goal_text if w != null else "–", w.status if w != null else "keine", ctx.now() - t0, str(w.result.get("ergebnis", "–")) if w != null else "–"],
		w != null and w.autonomous and w.status == "abgeschlossen" and tool != null, str(w.log.slice(-6)) if w != null else str(a.decision.get("reason", "")))
	_check("E16 Eigenes Wissen „verhütten“ und „Formguss“ (%s)" % ", ".join((a.tech["procedures"] as Dictionary).keys().filter(func(k): return str(k).split(":")[0] in ["verhuetten", "legieren", "formguss"])),
		WorkSystem.knows_procedure(a, "verhuetten:", "erfolgreich") and WorkSystem.knows_procedure(a, "formguss:", "erfolgreich"))
	_check("E16 Wer zusieht, lernt davon (%s)" % ", ".join((b.tech.get("procedures", {}) as Dictionary).keys()), WorkSystem.knows_procedure(b, "verhuetten:", "zugesehen") and not WorkSystem.knows_procedure(b, "verhuetten:", "versucht"))
	var chron := {}
	for e in ctx.chronicle.entries:
		chron[str(e["invention"])] = str(e["leitlinie_id"])
	var want := ["Erz zerkleinern", "Kupferverhüttung", "Zinngewinnung", "Zinnbronze", "Schlacke abtrennen", "Bronzeguss", "Bronzemeißel"]
	var miss := want.filter(func(n): return not chron.has(n))
	var ohne := chron.keys().filter(func(n): return chron[n] == "")
	_check("E16 Chronik erkennt die Ergebnisse: %s" % ", ".join(want), miss.is_empty() and ohne.is_empty(), "fehlt %s; ohne Leitlinien-Nummer %s" % [str(miss), str(ohne)])
	_check("E16 Bilanz ohne Befund", (ctx.metallurgy.audit() as Array).is_empty() and _thermal_ok(life) < 1.0, "%s; %.4f J" % [str(ctx.metallurgy.audit()), _thermal_ok(life)])


# ── E17 ────────────────────────────────────────

func _e17_god() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var spot := Vector3.ZERO
	for i in ctx.nav.w * ctx.nav.d:   # erster Platz, der den Regeln der Gießerei genügt
		var c := Vector2i(i % ctx.nav.w, i / ctx.nav.w)
		if ctx.nav.is_walkable(c) and FoundryKit.check(ctx, ctx.nav.col_center(c))["ok"]:
			spot = ctx.nav.col_center(c)
			break
	a.position = spot + Vector3(0, 0, -3.0)
	var r := ctx.interventions.execute({"kind": "gift_foundry", "position": spot})
	var kid := int(r.get("record", {}).get("result", {}).get("kiln", 0)) if r["ok"] else 0
	_run(life, 2.0, DT2)
	a.position = spot + Vector3(1.4, 0, 1.6)
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 4.0)
	var su := SmeltWork.setup_of(a, ctx) if r["ok"] else {}
	var probs: Array = ConstructionSystem.audit(ctx) + ctx.kilns.audit() + ctx.metallurgy.audit()
	_check("E17 Gießerei hingestellt (%s): Ofen #%d, ein Wesen davor hat damit alles zum Verhütten und Gießen" % [str(r.get("message", "")).substr(0, 60), kid],
		r["ok"] and kid != 0 and not su.is_empty() and int(su["mold"]) != 0 and int(su["rod"]) != 0 and int(su["hammer"]) != 0 and int(su["sand"]) != 0, str(su))
	_check("E17 Bilanzen ohne Befund", probs.is_empty(), "; ".join(probs).substr(0, 400))
	# Chronik sagt, wenn das Gerät geschenkt war – und nur dann
	var near_gift := InventionChronicle._gift_note(ctx, a)
	var pa := a.position
	a.position = pa + Vector3(6.0, 0, 6.0)
	var far_gift := InventionChronicle._gift_note(ctx, a)
	a.position = pa
	_check("E17 Chronik nennt geschenktes Gerät („%s“), abseits davon nicht" % near_gift.strip_edges(), near_gift != "" and far_gift == "")
	var again := ctx.interventions.execute({"kind": "gift_foundry", "position": spot + Vector3(0.5, 0, 0)})
	_check("E17 Kein zweiter Ofen an derselben Stelle: %s" % str(again["message"]).substr(0, 80), not again["ok"])
	var ok := true
	var txt: Array = []
	for m in GodMenu.MATERIALS:
		var sh := GodCommands.shapes_of(m)
		var pr := ctx.interventions.execute({"kind": "place_material", "material_id": m, "shape": sh[0], "position": spot + Vector3(-2.0, 0, -1.5)}) if not sh.is_empty() else {"ok": false, "message": "keine Form"}
		ok = ok and bool(pr["ok"])
		if not pr["ok"]:
			txt.append("%s: %s" % [m, str(pr["message"])])
	var bronze: MaterialPiece = null
	var mal: MaterialPiece = null
	for id in ctx.material_pieces:
		var q: MaterialPiece = ctx.material_pieces[id]
		if q.material_id == "bronze":
			bronze = q
		elif q.material_id == "malachite" and q.origin.begins_with("eingriff"):
			mal = q
	_check("E17 Alle %d Stoffe des Göttermenüs lassen sich platzieren; Bronze mit Zusammensetzung (%s), Malachit mit Mineralanteil (%s)" % [GodMenu.MATERIALS.size(), AlloySystem.comp_text(AlloySystem.comp_of(bronze)) if bronze != null else "–", OreSystem.text(mal) if mal != null else "–"],
		ok and bronze != null and bronze.lithic.has("alloy") and mal != null and mal.lithic.has("ore"), "; ".join(txt))


# ── E18 ────────────────────────────────────────

## Nur diese Option ausführen, bis sie erledigt ist (die Wahl zwischen Optionen prüft E16).
func _follow(life: LifeSimulation, a: Creature, id: String, secs: float, done: Callable) -> bool:
	for i in int(secs / DT2):
		_feed(a)
		if not life.ctx.executor.running.has(a.id):
			if done.call():
				return true
			for o in MetalBehavior.options(a, life.ctx, 1.0, false):
				if str(o["id"]) == id:
					MetalBehavior.execute(a, o, life.ctx)
					break
		life.step(DT2)
	return done.call()


func _e18_behavior() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 2.5, 2.5)
	a.position = p
	a.personality.values["neugier"] = 0.8
	var lead := _kg(life, "galena", 0.3, p + Vector3(1.0, 0, 0.5), "Bleiglanz")
	_piece(life, "stone", "lump", Vector3(0.09, 0.08, 0.08), p + Vector3(0.6, 0, -0.4), "Klopfstein")
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 5.0)
	_run(life, 2.0, DT2)
	var crushed := _follow(life, a, "crush_ore", 200.0, func(): return float(lead.lithic["grain_mm"]) <= 6.0)
	_check("E18 Zerschlägt aus Neugier einen bunten Stein (Korn %.0f mm)" % float(lead.lithic["grain_mm"]), crushed)
	# Brenngrube mit Feuer und Holzkohle: das Erz kommt hinein, es entsteht Blei
	var pit := p + Vector3(-1.5, 0, 0)
	for k in 2:
		var pc := ctx.terrain.world_to_cell(pit)
		ctx.terrain.set_material(Vector3i(pc.x, ctx.terrain.surface_height(pc.x, pc.z) - 1, pc.z), 0, "test")
	var mk: Dictionary = ctx.kilns.make_pit(a, pit)
	var kid := int(mk.get("id", ctx.kilns.kiln_at(pit, 2.0)))
	var cen: Vector3 = ctx.kilns.center(kid)
	for k2 in 4:
		var w := _wood(life, 0.35, 0.05, cen + Vector3(-0.08 + 0.05 * k2, 0.05, -0.05))
		if k2 == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	for k3 in 3:
		_kg(life, "charcoal", 0.15, cen + Vector3(0.05 * k3, 0.03, 0.08), "Holzkohle")
	_run(life, 30.0, DT2)
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 5.0)
	var inside := _follow(life, a, "ore_in_fire", 200.0, func(): return lead.carrier_id == 0 and ctx.distance_xz(lead.position, cen) < 0.7)
	_check("E18 Legt den Stein ins Feuer, um zu sehen, was geschieht (%.1f m von der Mitte)" % ctx.distance_xz(lead.position, cen), inside, _last(ctx, a.id))
	# Schlacke mit eingeschlossenem Metall: lesen; gegossenen Kopf schäften
	var b: Creature = ctx.creatures[int(_ids(life)[1])]
	b.position = p + Vector3(1.5, 0, 2.0)
	var slag := _kg(life, "slag", 0.2, b.position + Vector3(0.3, 0, 0), "Schlacke")
	slag.lithic = {"ore": {"m": "malachite", "min": 0.0, "ox": 0.01, "met": 0.1, "gan": 0.89}, "grain_mm": 3.0}
	var pick := _cast(life, a, "pickel", "bronze", {"cu": 0.9, "sn": 0.1}, 0.4, b.position + Vector3(-0.3, 0, 0.2))
	pick.position = b.position + Vector3(-0.3, 0, 0.2)
	var rod := _wood(life, 0.5, 0.025, b.position + Vector3(-0.2, 0, -0.4))
	ctx.rebuild_spatial_hash()
	_know_near(ctx, b, 3.0)
	_run(life, 2.0, DT2)
	var n0 := float(ctx.metallurgy.book["prills_kg"])
	var picked := _follow(life, b, "pick_prills", 120.0, func(): return float(ctx.metallurgy.book["prills_kg"]) > n0 + 0.005)
	_check("E18 Liest Metallkörner aus zerschlagener Schlacke (%.1f g)" % ((float(ctx.metallurgy.book["prills_kg"]) - n0) * 1000.0), picked, _last(ctx, b.id))
	var hafted := _follow(life, b, "haft_head", 120.0, func(): return pick.assembly_id != 0)
	var names: Array = ctx.chronicle.entries.map(func(e): return str(e["invention"]))
	_check("E18 Setzt den gegossenen Pickel auf einen Stab; Chronik „Bronzepickel“", hafted and rod.assembly_id == pick.assembly_id and "Bronzepickel" in names, "%s | %s" % [_last(ctx, b.id), ", ".join(names)])


# ── E19 ────────────────────────────────────────

func _e19_bodies() -> void:
	var life := _game("lichtung_jahreslauf")
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var ok := true
	var txt: Array = []
	var heavy := BodyInlay.preview(ctx, a, "brust", "gold")
	for m in ["bronze", "brass", "tin", "lead", "gold", "silver"]:
		var pv := BodyInlay.preview(ctx, a, "stirn", m)
		ok = ok and bool(pv["ok"])
		txt.append("%s Schutz %.0f %%, %.2f kg" % [MetalLore.name_of(m), float(pv.get("shield", 0.0)) * 100.0, float(pv.get("kg", pv.get("mass_kg", 0.0)))])
		ok = ok and TreeMinerals.accepts(m, life.db.config("life_tree"))
	_check("E19 Bronze, Messing, Zinn, Blei, Gold und Silber lassen sich an der Stirn einbauen und in den Lebensbaum geben; eine Goldplatte an der Brust ist zu schwer (%s)" % str(heavy.get("message", "")).substr(0, 60), ok and not heavy["ok"], "; ".join(txt))
	var r := ctx.interventions.execute({"kind": "build_in", "target_id": a.id, "slot": "brust", "material_id": "bronze"})
	var pid := BodyInlay.part_at(ctx, a, "brust")
	_check("E19 Bronze an der Brust: %s" % str(r["message"]).substr(0, 80), r["ok"] and pid != "" and str(a.plan.parts[pid]["material_id"]) == "bronze")
	var hb := float(BodyInlay.preview(ctx, ctx.creatures[int(ids[1])], "brust", "bronze").get("shield", 0.0))
	var hl := float(BodyInlay.preview(ctx, ctx.creatures[int(ids[1])], "brust", "lead").get("shield", 0.0))
	_check("E19 Schutz folgt der Härte des Metalls: Bronze %.0f %%, Blei %.0f %%" % [hb * 100.0, hl * 100.0], hb > hl)


# ── E20 ────────────────────────────────────────

func _e20_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p
	var cup := _crucible(life, a, p)
	var ore := _kg(life, "malachite", 0.25, cup.position)
	ore.lithic["grain_mm"] = 3.0
	_into(life, cup, ore)
	_into(life, cup, _kg(life, "charcoal", 0.05, cup.position))
	_hold_hot(life, cup, HOT, 6.0)            # mitten in der Reduktion
	var br := _kg(life, "bronze", 0.2, p + Vector3(0.5, 0, 0))
	AlloySystem.rebind(ctx, br, {"cu": 0.87, "sn": 0.13})
	var axe := _cast(life, a, "beil", "bronze", {"cu": 0.9, "sn": 0.1}, 0.3, p + Vector3(0.5, 0, 0.4))
	MetalCraft.hammer_edge(axe, 30.0)
	var path := "user://saves/_test_metall.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var br2: MaterialPiece = c2.material_pieces.get(br.id, null)
	var axe2: MaterialPiece = c2.material_pieces.get(axe.id, null)
	var ok: bool = sv["ok"] and lr["ok"] and br2 != null and axe2 != null
	_check("E20 Nach dem Laden dieselbe Legierung (%s, Härte %.3f = %.3f, Schmelzbeginn %.1f = %.1f K)" % [AlloySystem.comp_text(AlloySystem.comp_of(br2)) if br2 != null else "–", br.material().w("hardness"), br2.material().w("hardness") if br2 != null else 0.0, br.material().melting_point, br2.material().melting_point if br2 != null else 0.0],
		ok and absf(br.material().w("hardness") - br2.material().w("hardness")) < 1e-9 and absf(br.material().melting_point - br2.material().melting_point) < 1e-9, str(lr.get("message", "")))
	_check("E20 Gedengelte Schneide und Schaftloch bleiben erhalten (%s)" % (LithicForm.summary(axe2, c2) if axe2 != null else "–"), ok and LithicForm.summary(axe, ctx) == LithicForm.summary(axe2, c2) and absf(axe.strain - axe2.strain) < 1e-9 and bool(axe2.lithic["socket"]))
	# beide Läufe verhütten gleich weiter
	var cup2: MaterialPiece = c2.material_pieces.get(cup.id, null)
	_hold_hot(life, cup, HOT, 24.0)
	if cup2 != null:
		_hold_hot(life2, cup2, HOT, 24.0)
	var m1 := _contents(life, cup, "copper")
	var m2 := _contents(life2, cup2, "copper") if cup2 != null else null
	_check("E20 Beide Läufe verhütten gleich weiter: %.3f g = %.3f g Kupfer" % [m1.mass_kg * 1000.0 if m1 != null else -1.0, m2.mass_kg * 1000.0 if m2 != null else -1.0],
		m1 != null and m2 != null and absf(m1.mass_kg - m2.mass_kg) < 1e-9 and (c2.metallurgy.audit() as Array).is_empty(), str(c2.metallurgy.audit()))
	TestClimate._remove_with_backups(path)


# ── E21 ────────────────────────────────────────

func _e21_lichtung() -> void:
	var life := _env()
	life.new_game(12345, "lichtung")
	for i in 120:
		life.step(DT2)
	var a: Creature = life.ctx.creatures[int(_ids(life)[0])]
	_check("E21 „Lichtung“: Modul speichert nur {metallurgy_on: false}, keine Optionen, kein Erz", life.modules.get_module("technology.metallurgy").save_section() == {"metallurgy_on": false}
		and not life.ctx.metallurgy.has_ore_or_metal() and MetalBehavior.options(a, life.ctx, 1.0, false).is_empty() and SmeltWork.setup_of(a, life.ctx).is_empty())
