class_name TestIron
extends TestMetallurgy
## Abnahmetests Alpha 1.19 – Eisen und Stahl (Plan: docs/plan_alpha_1_19.md).
##   Fe1  Stoffe: Eisen, Stahl, Gusseisen als Legierungen mit Kohlenstoff; Härte, Schmelzbereich, Sprödigkeit
##   Fe2  Funde: Brauneisenstein und Raseneisenerz; bestehende Funde bleiben, wo sie sind
##   Fe3  Rösten: Wasser geht ab, Bilanz geschlossen
##   Fe4  Rennofen: Bauwerk, Höchsttemperatur; Töpferofen reicht nicht
##   Fe5  Luppe: Eisen bleibt fest, die Schlacke bindet einen Teil; armes Erz gibt nichts, Waschen lohnt sich
##   Fe6  Kohlenstoff nach Zeit und Hitze: weiches Eisen, Stahl, Gusseisen
##   Fe7  Gusseisen im Tiegel, Frischen im Luftstrom

func _tests() -> Array:
	return [_fe01_materials, _fe02_finds, _fe03_roasting, _fe04_furnace, _fe05_bloom, _fe06_carbon, _fe07_cast_iron]


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Eisen] " + name, "ok": ok, "detail": detail})


# ── Hilfen ─────────────────────────────────────

## Rennofen aus getrockneten Lehmwänden; Rückgabe Brennstelle.
func _shaft(life: LifeSimulation, cr: Creature, p: Vector3) -> int:
	var ctx := life.ctx
	var s := BuildingSystem.create_site(ctx, "rennofen", p, 0.0, cr.id, "test")
	for i in s.slots.size():
		var w := _clay(life, 1.2, p + Vector3(-1.0, 0, 0), 0.22)
		ClaySystem.form(ctx, cr, w.id, "ofenwand", "kugel")
		_set_water(life, w, 0.03)
		StructureSystem.place(ctx, s, i, w, cr.id)
	ctx.kilns.sync_structures()
	for kid in ctx.kilns.kilns:
		if int(ctx.kilns.kilns[kid]["structure_id"]) == s.id:
			return int(kid)
	return 0


## Eisenerz (kg) mit dem Mineralanteil g, geröstet und zerkleinert, wenn roasted.
func _ore(life: LifeSimulation, kg: float, g: float, pos: Vector3, roasted: bool = true) -> MaterialPiece:
	var mp := _kg(life, "iron_ore", kg, pos, "Eisenerz")
	OreSystem.set_ore(mp, "iron_ore", g)
	mp.lithic["grain_mm"] = 3.0
	if roasted:
		var ox := g * 0.89863
		var tot := ox + 1.0 - g
		var t := mp.temperature_k()
		mp.material_id = "iron_oxide"
		mp.bind_material(life.ctx.sim.materials.get_material("iron_oxide"))
		_set_energy(life, mp, kg * mp.material().enthalpy_from_temperature(t, 0.0))
		mp.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": ox / tot, "met": 0.0, "gan": (1.0 - g) / tot}
	return mp


## Legt Stücke in die Brennstelle (ohne Weg und Handlung) und eine glühende Holzkohle dazu; Rückgabe Holzkohle.
func _in_glow(life: LifeSimulation, kid: int, list: Array, coal_kg: float = 1.0) -> MaterialPiece:
	var ctx := life.ctx
	var cen: Vector3 = ctx.kilns.center(kid)
	var coal := _kg(life, "charcoal", coal_kg, cen + Vector3(0.1, 0, 0))
	_temp(life, coal, 900.0)
	ctx.fire.ignite_piece(coal, "Test")
	for mp in list:
		(mp as MaterialPiece).position = cen
		ctx.kilns.shield_last[(mp as MaterialPiece).id] = kid
	return coal


## Hält die Stücke auf t und rechnet nur den Metallschritt (Spielstunden); bis zu hours, Abbruch wenn done erfüllt ist.
func _smelt(life: LifeSimulation, list: Array, t: float, hours: float, done: Callable = Callable()) -> float:
	var ctx := life.ctx
	var step := 0.5
	var h_step := OreSystem.hours(ctx, step)
	var h := 0.0
	while h < hours:
		for id in list:
			var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
			if mp != null and absf(mp.temperature_k() - t) > 0.5:
				_temp(life, mp, t)
		ctx.metallurgy._acc = 1.0
		ctx.metallurgy.tick(step)
		ctx.metallurgy._acc = 0.0
		h += h_step + OreSystem.hours(ctx, 1.0)
		if done.is_valid() and done.call():
			break
	return h


## Eisen in allen Stücken [kg]: Metall, Oxid, Mineral, Legierung (Schlacke hält gebundenes Oxid als taubes Gestein, eigens gebucht).
func _fe(mp: MaterialPiece) -> float:
	if IronSystem.is_iron(mp):
		return mp.mass_kg * (1.0 - IronSystem.carbon(mp))
	if not mp.lithic.has("ore") or OreSystem.kind_of(mp) != "iron_ore":
		return 0.0
	return mp.mass_kg * (OreSystem.frac(mp, "met") * (1.0 - IronSystem.carbon(mp)) + 0.69942 * (OreSystem.frac(mp, "ox") + 0.89863 * OreSystem.frac(mp, "min")))


## Stoffbilanz: Stücke + Gase + Trübe + Zunder + ausgepresste Schlacke − Sauerstoff.
func _iron_balance(life: LifeSimulation) -> float:
	var b: Dictionary = life.ctx.metallurgy.book
	return _balance(life) + float(b.get("scale_kg", 0.0)) + float(b.get("forge_slag_kg", 0.0)) + float(b.get("c_burned_kg", 0.0))


# ── Fe1 ────────────────────────────────────────

func _fe01_materials() -> void:
	var reg: MaterialRegistry = MaterialRegistry.new()
	var ok := reg.load_directory("res://data/materials")
	var miss: Array = []
	for m in ["iron_ore", "iron_oxide", "bloom", "iron", "steel", "cast_iron"]:
		if not reg.has_material(m):
			miss.append(m)
	_check("Fe1 Sechs neue Stoffe gültig geladen", ok and miss.is_empty(), "fehlt %s; Fehler %s" % [str(miss), str(reg.errors)])
	var ids: Array = []
	for x in [0.0, 0.0005, 0.002, 0.008, 0.02, 0.025, 0.043]:
		ids.append(str(AlloySystem.classify({"fe": 1.0 - x, "c": x})["id"]))
	_check("Fe1 Zuordnung nach Kohlenstoff: 0 und 0,05 % Eisen, 0,2 bis 2 % Stahl, 2,5 und 4,3 % Gusseisen", ids == ["iron", "iron", "steel", "steel", "steel", "cast_iron", "cast_iron"], str(ids))
	var fe := reg.get_material("iron")
	var br := AlloySystem.definition(reg, "bronze", {"cu": 0.9, "sn": 0.1})
	var last_h := fe.w("hardness")
	var last_t := fe.melting_point
	var mono := true
	var row: Array = []
	for x2 in [0.002, 0.004, 0.0076, 0.012, 0.02]:
		var d := AlloySystem.definition(reg, "steel", {"fe": 1.0 - x2, "c": x2})
		mono = mono and d.w("hardness") > last_h and d.liquidus_k() < last_t and d.melting_point < d.liquidus_k()
		last_h = d.w("hardness")
		last_t = d.liquidus_k()
		row.append("%.2f %% → %.2f, %.0f °C" % [x2 * 100.0, last_h, last_t - 273.15])
	_check("Fe1 Mehr Kohlenstoff: härter und niedriger schmelzend (%s)" % "; ".join(row), mono)
	_check("Fe1 Weiches Eisen (Härte %.2f) ist härter als Kupfer (%.2f), aber weicher als gegossene Bronze mit 10 %% Zinn (%.2f)" % [fe.w("hardness"), reg.get_material("copper").w("hardness"), br.w("hardness")],
		fe.w("hardness") > reg.get_material("copper").w("hardness") and fe.w("hardness") < br.w("hardness"))
	var gi := AlloySystem.definition(reg, "cast_iron", {"fe": 0.957, "c": 0.043})
	_check("Fe1 Gusseisen mit 4,3 %% Kohlenstoff: Schmelzpunkt %.0f °C (Eisen %.0f °C), spröde, nicht schmiedbar, Dichte %.0f kg/m³" % [gi.melting_point - 273.15, fe.melting_point - 273.15, gi.density],
		absf(gi.liquidus_k() - 1420.0) < 1e-6 and not gi.is_plastic() and gi.fracture_behavior == "brittle" and gi.density > 7500.0 and gi.density < 7750.0)
	var mp := MaterialPiece.new()
	mp.id = 5
	mp.material_id = "steel"
	mp.lithic = {"alloy": {"fe": 0.9923, "c": 0.0077}, "ht": {"m": 0.9, "p": 11000.0}}
	mp.mass_kg = 0.2
	AlloySystem.bind(mp, reg)
	mp.thermal_energy_j = 0.2 * mp.material().enthalpy_from_temperature(300.0)
	var back := MaterialPiece.from_dict(JSON.parse_string(JSON.stringify(mp.to_dict())), reg)
	_check("Fe1 Gespeichertes Stahlstück behält Kohlenstoff, Härtung und Eigenschaften", back.material() == mp.material() and absf(back.work_hardness() - mp.work_hardness()) < 1e-9 and absf(IronSystem.carbon(back) - 0.0077) < 1e-12, IronSystem.text(back))


# ── Fe2 ────────────────────────────────────────

func _fe02_finds() -> void:
	var fk := GeologyModel.find_kinds()
	_check("Fe2 Zwei Eisenerze: Brauneisenstein im Erzgestein, Raseneisenerz im Ton", str(fk.get("iron_ore", {}).get("model_material", "")) == "iron_ore" and str(fk.get("bog_iron", {}).get("ore", "")) == "iron_ore")
	var finds: Dictionary = GeologyModel.config()["profiles"]["schichten"]["finds"]
	var old := finds.duplicate(true)
	for h in ["ore_rock", "clay"]:
		old[h] = (old[h] as Array).filter(func(e): return not str(e["id"]) in ["iron_ore", "bog_iron"])
	var same := true
	var n_new := {"ore_rock": 0, "clay": 0}
	var n := 0
	for host in ["ore_rock", "clay", "limestone"]:
		for i in 6000:
			var a := GeologyModel.find_at(old, 4711, i % 97, i % 13, i / 97, host, false)
			var b := GeologyModel.find_at(finds, 4711, i % 97, i % 13, i / 97, host, false)
			if a != "" and a != b:
				same = false
			if a == "" and b != "":
				n_new[host] = int(n_new.get(host, 0)) + 1
			n += 1
	_check("Fe2 Alle bisherigen Funde liegen unverändert (18.000 Zellen); neu: Eisen in %.1f %% des Erzgesteins und %.1f %% des Tons" % [float(n_new["ore_rock"]) / 60.0, float(n_new["clay"]) / 60.0],
		same and int(n_new["ore_rock"]) > 900 and int(n_new["clay"]) > 200 and int(n_new.get("limestone", 0)) == 0)
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ew: EarthworksSystem = life.ctx.earthworks
	var mp: MaterialPiece = ew._make_find("bog_iron", Vector3i(10, 5, 12), s[2], 300.0, 285.0)
	_check("Fe2 Raseneisenerz: eigenes Material mit Mineralanteil (%s)" % OreSystem.text(mp), mp.material_id == "iron_ore" and OreSystem.frac(mp, "min") >= 0.55 and OreSystem.frac(mp, "min") <= 0.9)


# ── Fe3 ────────────────────────────────────────

func _fe03_roasting() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var mp := _ore(life, 0.5, 0.8, s[2], false)
	var b0 := _iron_balance(life)
	var th0 := _thermal_bal(life)
	var fe0 := _fe(mp)
	_temp(life, mp, 520.0)
	for i in 60:
		OreSystem.calcine_step(ctx, mp, 1.0)
	var cold := mp.material_id
	for i in 3000:
		if absf(mp.temperature_k() - 750.0) > 5.0:
			_temp(life, mp, 750.0)
		OreSystem.calcine_step(ctx, mp, 1.0)
		if mp.material_id == "iron_oxide":
			break
	_check("Fe3 Rösten: unter 300 °C geschieht nichts (%s), bei 480 °C wird das Erz rot und verliert %.0f g Wasser von 500 g" % [cold, float(ctx.metallurgy.book["h2o_kg"]) * 1000.0],
		cold == "iron_ore" and mp.material_id == "iron_oxide" and absf(float(ctx.metallurgy.book["h2o_kg"]) - 0.4 * 0.10137) < 1e-4)
	_check("Fe3 Eisen, Stoff- und Wärmebilanz geschlossen", absf(_fe(mp) - fe0) < 1e-5 and absf(_iron_balance(life) - b0) < 1e-8 and absf(_thermal_bal(life) - th0) < 1e-2,
		"%.9f kg, %.6f J" % [_iron_balance(life) - b0, _thermal_bal(life) - th0])


# ── Fe4 ────────────────────────────────────────

func _fe04_furnace() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var kid := _shaft(life, a, p + Vector3(0.6, 0, 0))
	var kid2 := _kiln(life, a, p + Vector3(0.6, 0, 3.0))
	var t0: float = ctx.kilns.t_max(kid)
	var o0: float = ctx.kilns.t_max(kid2)
	ctx.kilns.blow(a, kid, "blasebalg", 60.0)
	ctx.kilns.blow(a, kid2, "blasebalg", 60.0)
	_check("Fe4 Rennofen aus elf Lehmwänden: %s" % ctx.kilns.describe(kid), kid != 0 and str(ctx.kilns.kilns[kid]["kind"]) == "rennofen")
	_check("Fe4 Höchste Kammertemperatur: Rennofen %.0f °C, mit Blasebalg %.0f °C; Töpferofen %.0f und %.0f °C – zu wenig für flüssige Eisenschlacke (1.200 °C)" % [t0 - 273.15, ctx.kilns.t_max(kid) - 273.15, o0 - 273.15, ctx.kilns.t_max(kid2) - 273.15],
		ctx.kilns.t_max(kid) > 1473.0 and ctx.kilns.t_max(kid2) < 1473.0 and t0 < 1473.0)
	# wirklich brennen: Holzkohle und Blasebalg bringen die Kammer über 1.200 °C
	var cen: Vector3 = ctx.kilns.center(kid)
	for i in 4:
		var c := _kg(life, "charcoal", 0.25, cen + Vector3(0.12 * cos(i * 1.57), 0.02, 0.12 * sin(i * 1.57)))
		_temp(life, c, 900.0)
		ctx.fire.ignite_piece(c, "Test")
	a.position = p + Vector3(0, 0, -6.0)          # weg vom Feuer
	var peak := 0.0
	var t := 0.0
	while t < 300.0 and peak < 1480.0:
		ctx.kilns.kilns[kid]["air"] = "blasebalg"
		ctx.kilns.kilns[kid]["air_until"] = ctx.now() + 5.0
		_run(life, 2.0, 0.1)
		t += 2.0
		peak = maxf(peak, ctx.kilns.chamber_k(kid))
		if int(t) % 40 == 0:
			notes.append("Rennofen %3.0f s: %.0f °C, Feuer %.1f kW, Holzkohle %.2f kg" % [t, ctx.kilns.chamber_k(kid) - 273.15, float(ctx.fire.power_near(cen, ctx.kilns.radius(kid))["power_w"]) / 1000.0, SmeltWork.fuel_kg(ctx, kid)])
	_check("Fe4 Mit 1 kg Holzkohle und Blasebalg erreicht die Kammer nach %.0f s %.0f °C" % [t, peak - 273.15], peak >= 1473.0)


# ── Fe5 ────────────────────────────────────────

func _fe05_bloom() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var kid := _shaft(life, a, p + Vector3(0.6, 0, 0))
	var out := {}
	for v in [["arm", 0.55, 1550.0], ["roh", 0.72, 1550.0], ["gewaschen", 0.88, 1550.0], ["zu kalt", 0.88, 1440.0]]:
		var ore := _ore(life, 1.0, float(v[1]), p)
		var fe0 := _fe(ore)
		var coal := _in_glow(life, kid, [ore], 1.2)
		var b0 := _iron_balance(life)
		var th0 := _thermal_bal(life)
		var h := _smelt(life, [ore.id], float(v[2]), 16.0, func(): return not OreSystem.is_ore(ore) or IronSystem.is_bloom(ore))
		var slag := 0.0
		for mid in ctx.material_pieces:
			var q: MaterialPiece = ctx.material_pieces[mid]
			if q.material_id == "slag" and q != ore:
				slag += q.mass_kg
		out[v[0]] = {"mat": ore.material_id, "fe": OreSystem.frac(ore, "met") * ore.mass_kg, "fe0": fe0, "h": h, "db": _iron_balance(life) - b0, "dth": _thermal_bal(life) - th0, "slag": slag,
			"liquid": ore.liquid_fraction(), "text": IronSystem.text(ore), "coal": 1.2 - coal.mass_kg}
		for mid2 in ctx.material_pieces.keys():
			var q2: MaterialPiece = ctx.material_pieces[mid2]
			if q2.material_id in ["slag", "bloom", "charcoal", "iron_oxide"]:
				ctx.fire.burning.erase(q2.id)
				ctx.sim.thermal.environment_energy_j += q2.thermal_energy_j
				ConstructionSystem.remove_piece(ctx, q2.id)
	var w: Dictionary = out["gewaschen"]
	var r: Dictionary = out["roh"]
	_check("Fe5 Aus 1 kg gewaschenem Erz (88 %% Mineral) wird nach %.1f Spielstunden eine feste Luppe mit %.0f g Eisen (%.0f %% des Eisens im Erz) – %s" % [float(w["h"]), float(w["fe"]) * 1000.0, float(w["fe"]) / float(w["fe0"]) * 100.0, str(w["text"])],
		str(w["mat"]) == "bloom" and float(w["liquid"]) == 0.0 and float(w["fe"]) / float(w["fe0"]) > 0.5 and float(w["h"]) > 2.0 and float(w["h"]) < 12.0)
	_check("Fe5 Rohes Erz (72 %%): nur %.0f %% des Eisens, der Rest steckt in %.2f kg Schlacke; armes Erz (55 %%) gibt keine Luppe (%s)" % [float(r["fe"]) / float(r["fe0"]) * 100.0, float(r["slag"]), str(out["arm"]["mat"])],
		str(r["mat"]) == "bloom" and float(r["fe"]) / float(r["fe0"]) < 0.45 and float(r["fe"]) / float(r["fe0"]) > 0.1 and str(out["arm"]["mat"]) == "slag")
	_check("Fe5 Bei 1.170 °C bleibt alles ein Erzklumpen mit Eisenkörnern (%s, %.0f g Eisen darin)" % [str(out["zu kalt"]["mat"]), float(out["zu kalt"]["fe"]) * 1000.0], str(out["zu kalt"]["mat"]) == "iron_oxide" and float(out["zu kalt"]["fe"]) > 0.1)
	var ok := true
	var row: Array = []
	for k in out:
		ok = ok and absf(float(out[k]["db"])) < 1e-7 and absf(float(out[k]["dth"])) < 0.5
		row.append("%s %.9f kg, %.4f J" % [k, float(out[k]["db"]), float(out[k]["dth"])])
	_check("Fe5 Stoff- und Wärmebilanz in allen vier Fällen geschlossen", ok, "; ".join(row))


# ── Fe6 ────────────────────────────────────────

func _bloom(life: LifeSimulation, fe_kg: float, slag: float, c: float, pos: Vector3, t: float = 293.15) -> MaterialPiece:
	var mp := _kg(life, "bloom", fe_kg / (1.0 - slag), pos, "Luppe")
	mp.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": 0.0, "met": 1.0 - slag, "gan": slag}
	mp.lithic["c"] = c
	if t > 300.0:
		_temp(life, mp, t)
	return mp


func _fe06_carbon() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var kid := _shaft(life, a, p + Vector3(0.6, 0, 0))
	_check("Fe6 Diffusion von Kohlenstoff: %s m²/s bei 1.200 K (Quelle 1,5 · 10⁻¹¹), %.0f-mal so schnell bei 1.550 K" % [String.num_scientific(IronSystem.diffusion(1200.0)), IronSystem.diffusion(1550.0) / IronSystem.diffusion(1200.0)],
		absf(IronSystem.diffusion(1200.0) - 1.5e-11) < 1e-15 and IronSystem.diffusion(1550.0) > 20.0 * IronSystem.diffusion(1200.0))
	var bl := _bloom(life, 0.3, 0.25, 0.0, p)
	var coal := _in_glow(life, kid, [bl], 1.0)
	var c0 := coal.mass_kg
	var fe0 := _fe(bl)
	var row: Array = []
	var cs: Array = []
	var mats: Array = []
	for i in 5:
		_smelt(life, [bl.id], 1550.0, 1.5)
		cs.append(IronSystem.carbon(bl))
		mats.append(bl.material_id)
		row.append("%.1f h: %.2f %%" % [1.5 * (i + 1), IronSystem.carbon(bl) * 100.0])
	_check("Fe6 Weiterblasen nach der fertigen Luppe: der Kohlenstoff steigt (%s), am Ende ist es flüssiges Gusseisen (%s)" % ["; ".join(row), bl.material_id],
		cs[0] > 0.001 and cs[0] < 0.0214 and cs[1] > cs[0] and cs[4] >= 0.0214 and mats[0] == "bloom" and bl.material_id == "cast_iron" and bl.liquid_fraction() > 0.9)
	var dc := IronSystem.carbon(bl) * bl.mass_kg
	_check("Fe6 Der Kohlenstoff kommt aus der Holzkohle (%.2f g weg, %.2f g im Eisen), das Eisen bleibt (%.2f g)" % [(c0 - coal.mass_kg) * 1000.0, dc * 1000.0, _fe(bl) * 1000.0], absf(c0 - coal.mass_kg - dc) < 1e-6 and absf(_fe(bl) - fe0) < 1e-6)


# ── Fe7 ────────────────────────────────────────

func _fe07_cast_iron() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var cup := _crucible(life, a, p)
	var ore := _ore(life, 0.4, 0.88, cup.position)
	_into(life, cup, ore)
	var coal := _kg(life, "charcoal", 0.12, cup.position)
	_into(life, cup, coal)
	var b0 := _iron_balance(life)
	var h := _smelt(life, [ore.id, coal.id], 1560.0, 60.0, func(): return ore.material_id == "cast_iron" and IronSystem.carbon(ore) > 0.042)
	_check("Fe7 Eisenerz und reichlich Holzkohle im Tiegel: nach %.0f Spielstunden bei 1.290 °C fließt Gusseisen (%.0f g, %.1f %% Kohlenstoff)" % [h, ore.mass_kg * 1000.0, IronSystem.carbon(ore) * 100.0],
		ore.material_id == "cast_iron" and ore.liquid_fraction() > 0.9 and ore.container_id == cup.id and absf(_iron_balance(life) - b0) < 1e-7, "%s; Bilanz %.9f kg" % [IronSystem.text(ore), _iron_balance(life) - b0])
	var mold := _piece(life, "earthenware", "mold", Vector3(0.12, 0.05, 0.08), p + Vector3(0.2, 0, 0.6), "Form")
	mold.lithic = {"product": "gussform2", "cast": "pickel", "fired": 1.0, "dry_kg": mold.mass_kg, "casts": 0}
	mold.cavity_m3 = 4.2e-05
	_temp(life, ore, 1445.0)          # die gebrannte Form hält höchstens 1.177 °C
	var r := MaterialProcessSystem.pour(ctx, ore, mold)
	var cast: MaterialPiece = r.get("cast", null)
	if cast != null:
		MetalCraft.on_cast(ctx, cast, mold, a.id)
	var brk := {}
	if cast != null:
		_temp(life, cast, 293.15)
		cast.container_id = 0
		cast.position = p + Vector3(0.3, 0, 0.3)
		for i in 60:
			brk = MaterialProcessSystem.work_piece(ctx, cast, 3.0)
			if str(brk.get("kind", "")) == "fractured":
				break
	_check("Fe7 Es füllt eine Form (%s) und zerspringt unter dem Hammer, statt sich zu formen (%s)" % [cast.label if cast != null else str(r.get("message", "")), str(brk.get("kind", ""))], cast != null and cast.material_id == "cast_iron" and str(brk.get("kind", "")) == "fractured")
	# Frischen: Luft über der Schmelze verbrennt den Kohlenstoff
	var kid := _shaft(life, a, p + Vector3(0.6, 0, 3.0))
	var gi := _kg(life, "cast_iron", 0.3, ctx.kilns.center(kid))
	gi.lithic["alloy"] = {"fe": 0.957, "c": 0.043}
	AlloySystem.bind(gi, ctx.sim.materials)
	_temp(life, gi, 1580.0)
	ctx.kilns.shield_last[gi.id] = kid
	ctx.kilns.kilns[kid]["air"] = "blasebalg"
	ctx.kilns.kilns[kid]["air_until"] = ctx.now() + 1.0e6
	var fe0 := _fe(gi)
	var h2 := _smelt(life, [gi.id], 1580.0, 30.0, func(): return gi.material_id == "steel" and gi.liquid_fraction() <= 0.05)
	_check("Fe7 Frischen: ohne Holzkohle im Luftstrom verbrennt der Kohlenstoff; nach %.1f Spielstunden ist es Stahl mit %.2f %%, %.0f %% des Eisens sind Zunder" % [h2, IronSystem.carbon(gi) * 100.0, (1.0 - _fe(gi) / fe0) * 100.0],
		gi.material_id == "steel" and IronSystem.carbon(gi) < 0.015 and _fe(gi) > 0.6 * fe0 and h2 < 20.0)
