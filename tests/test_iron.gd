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
##   Fe8  Zange: binden, heißes Stück fassen und ablegen; Holz verkohlt; heißes Eisen kühlt durch Abstrahlung schnell ab
##   Fe9  Ausschmieden: Schlacke fliegt heraus, kalt zerbröselt die Luppe; Amboss
##   Fe10 Schmieden in Form mit Handlungen: Messer in mehreren Hitzen; Funktion aus der Geometrie
##   Fe11 Abschroten, zu wenig Eisen, zu kalt, Gusseisen
##   Fe12 Feuerschweißen: Eisen und Stahl werden ein geschichtetes Stück
##   Fe13 Härten: Kohlenstoff, Hitze und Dicke entscheiden; Härterisse; Handlung mit Zange und Wassergefäß
##   Fe14 Anlassen: Härte sinkt unter 250 °C kaum, darüber rasch; Zähigkeit kehrt zurück; Glühen hebt die Härtung auf
##   Fe15 Aufkohlen: dünnes Eisen in ruhiger Glut wird Stahl, dickes braucht viel länger; im Luftstrom nicht
##   Fe16 Werkzeugleistung: weiches Eisen ist schlechter als Bronze, gehärteter Stahl besser; spröde Schneiden brechen aus
##   Fe17 Rost: im Regen und im Wasser, nicht im Trockenen; Bronze nicht
##   Fe18 Draht ziehen: Maße aus Volumen und Loch, Verfestigung, Zwischenglühen; Handlung mit Zieheisen
##   Fe19 Grenzen beim Ziehen: weiches Zieheisen, zu dick, zu viel Kraft (Winde hilft), überzogener Draht reißt; Bilanz
##   Fe20 Drahtseil: mindestens drei Drähte, hält mehr als die Pflanzenschnur gleicher Dicke, bindet wie eine Schnur
##   Fe22 Schmiede im Göttermenü; die Arbeitskette „rennen“ führt aus Erz und Holzkohle zur Luppe (echter Ofen, echte Wärme)
##   Fe23 Arbeitskette „schmieden“: Zange, Feuer, Amboss, Hammer, Wasser, Anlassen – aus der Luppe wird ein Werkzeug
##   Fe24 Von sich aus: Wer Eisenerz, Kohle und Rennofen sieht, fängt an; aus einem Stahlbarren wird ohne Anstoß ein Messer; Zuschauer lernen, die Chronik merkt es
##   Fe25 Göttermenü (Stoffe, Schmiede), Einbau in Wesen und Lebensbaum mit Eisen und Stahl (D22, D23); Stofflisten vollständig
##   Fe21 Kettenhemd: Fläche aus dem Drahtgewicht, fängt Hiebe ab (nicht am Kopf), wärmt kaum, nutzt sich ab

func _tests() -> Array:
	return [_fe01_materials, _fe02_finds, _fe03_roasting, _fe04_furnace, _fe05_bloom, _fe06_carbon, _fe07_cast_iron,
		_fe08_tongs, _fe09_bloom_forging, _fe10_forging, _fe11_limits, _fe12_weld,
		_fe13_quench, _fe14_temper, _fe15_carburize, _fe16_tools, _fe17_rust,
		_fe18_wire, _fe19_wire_limits, _fe20_wire_rope, _fe21_mail,
		_fe22_bloom_chain, _fe23_forge_chain, _fe24_own, _fe25_god]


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


# ── Fe8 ────────────────────────────────────────

func _iron(life: LifeSimulation, kg: float, x: float, pos: Vector3, t: float = 293.15) -> MaterialPiece:
	var mp := _kg(life, "iron", kg, pos, "Eisen")
	mp.shape = "ingot"
	mp.dims_m = Vector3(0.12, 0.012, 0.02)
	mp.rescale_to_mass()
	if x > 0.0:
		var e := mp.thermal_energy_j
		AlloySystem.rebind(life.ctx, mp, {"fe": 1.0 - x, "c": x})
		mp.thermal_energy_j = mp.mass_kg * mp.material().enthalpy_from_temperature(293.15, 0.0)
		life.ctx.sim.thermal.environment_energy_j += e - mp.thermal_energy_j
		mp.label = IronSystem.name_of(mp.material_id)
		mp.rescale_to_mass()
	if t > 300.0:
		_temp(life, mp, t)
	return mp


func _cord(life: LifeSimulation, pos: Vector3) -> MaterialPiece:
	var c := _piece(life, "plant_fiber", "cord", Vector3(0.6, 0.004, 0.004), pos, "Schnur")
	c.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 0.6, "diameter_m": 0.004}
	return c


func _tongs(life: LifeSimulation, a: Creature, pos: Vector3, mat: String = "wood") -> int:
	var r1 := _piece(life, mat, "rod", Vector3(0.36, 0.012, 0.012), pos, "Stab")
	var r2 := _piece(life, mat, "rod", Vector3(0.36, 0.012, 0.012), pos, "Stab")
	return int(IronCraft.make_tongs(life.ctx, a, r1.id, r2.id, _cord(life, pos).id).get("id", 0))


func _fe08_tongs() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var r1 := _piece(life, "wood", "rod", Vector3(0.36, 0.012, 0.012), p + Vector3(0.3, 0, 0), "Stab")
	var r2 := _piece(life, "wood", "rod", Vector3(0.36, 0.012, 0.012), p + Vector3(0.3, 0, 0.1), "Stab")
	var cord := _cord(life, p + Vector3(0.3, 0, 0.2))
	var hot := _iron(life, 0.25, 0.0, p + Vector3(0.5, 0, 0.3), 1200.0)
	var bare := ToolUseSystem.check_grasp(ctx, a, hot.id)
	var m1 := _do(life, a, "make_tongs", r1.id, {"other": r2.id, "cord": cord.id})
	var tid := a.held_object_id
	var m2 := _do(life, a, "grip_tongs", hot.id)
	var held := IronCraft.load_of(ctx, tid)
	_check("Fe8 Mit bloßer Hand geht es nicht (%s); eine Zange aus zwei Stäben und Schnur fasst das glühende Eisen (%.0f °C)" % [bare.message, hot.temperature_k() - 273.15],
		not bare.ok and IronCraft.is_tongs(ctx, tid) and held == hot.id and a.held_object_id == tid and hot.assembly_id == tid, m1 + " / " + m2)
	_run(life, 3.0)
	var still: bool = a.held_object_id == tid and a.health.vitality() > 0.99
	var stone := _piece(life, "stone", "block", Vector3(0.16, 0.1, 0.14), p + Vector3(0.5, 0, -0.4), "Amboss")
	var m3 := _do(life, a, "release_tongs", 0, {"on": stone.id})
	_check("Fe8 Das Wesen hält es drei Sekunden ohne Verbrennung und legt es auf den Stein", still and hot.assembly_id == 0 and hot.role == "" and ctx.distance_xz(hot.position, stone.position) < 0.05 and hot.position.y > stone.position.y + 0.05 and IronCraft.load_of(ctx, tid) == 0, m3)
	# Abstrahlung: 250 g Eisen von 1.200 K
	_temp(life, hot, 1300.0)
	var cu := _piece(life, "copper", "ingot", Vector3(hot.dims_m.x, hot.dims_m.y, hot.dims_m.z), p + Vector3(0.7, 0, -0.4), "Kupfer")
	_temp(life, cu, 1300.0)
	var th0 := _thermal_bal(life)
	_run(life, 20.0, 0.1)
	_check("Fe8 Glühendes Eisen strahlt ab: nach 20 s noch %.0f °C (vorher 1.027); Kupfer rechnet wie bisher ohne Abstrahlung (%.0f °C); Wärmebilanz geschlossen" % [hot.temperature_k() - 273.15, cu.temperature_k() - 273.15],
		hot.temperature_k() < 1170.0 and hot.temperature_k() > 600.0 and cu.temperature_k() > 1270.0 and absf(_thermal_bal(life) - th0) < 1.0, "%.4f J" % (_thermal_bal(life) - th0))
	# Verkohlen
	var secs := 0
	_temp(life, hot, 1300.0)
	IronCraft.grip(ctx, a, hot.id)
	while secs < 1200 and ctx.assemblies.has(tid):
		_temp(life, hot, 1300.0)
		IronCraft.char_tongs(ctx, hot, 1.0)
		secs += 1
	_check("Fe8 Eine Holzzange verkohlt an glühendem Eisen nach %d s, eine eiserne nicht" % secs, secs > 120 and secs < 500 and hot.assembly_id == 0)
	var tid2 := _tongs(life, a, p, "iron")
	IronCraft.grip(ctx, a, hot.id)
	for i in 1200:
		IronCraft.char_tongs(ctx, hot, 1.0)
	var au := life.audit().filter(func(x): return not str(x).contains("Energiebilanz"))          # das Futter der Testhilfe ist nicht gebucht
	var life3 := _game()          # frisches Spiel ohne die ungebuchte Fütterung der Testhilfe
	var a3: Creature = life3.ctx.creatures[int(_ids(life3)[0])]
	var hot3 := _iron(life3, 0.25, 0.006, a3.position, 1300.0)
	var tid3 := _tongs(life3, a3, a3.position)
	IronCraft.grip(life3.ctx, a3, hot3.id)
	var life2 := _reload(life3)
	var held2 := IronCraft.load_of(life2.ctx, tid3) if life2 != null else 0
	_check("Fe8 Zange und Last im Spielstand: Prüfung sauber, nach dem Laden hält sie weiter", IronCraft.load_of(ctx, tid2) == hot.id and au.is_empty() and held2 == hot3.id
		and absf((life2.ctx.material_pieces[held2] as MaterialPiece).temperature_k() - hot3.temperature_k()) < 0.01, str(au).left(200))


## Speichern und in ein neues Spiel laden (null = Laden fehlgeschlagen).
func _reload(life: LifeSimulation) -> LifeSimulation:
	var path := "user://saves/_eisen.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	TestClimate._remove_with_backups(path)
	if not bool(lr.get("ok", false)):
		notes.append("Laden fehlgeschlagen: %s | %s" % [str(sv.get("message", "")).left(200), str(lr).left(500)])
		return null
	return life2


# ── Fe9 ────────────────────────────────────────

func _anvil(life: LifeSimulation, pos: Vector3) -> MaterialPiece:
	return _piece(life, "stone", "block", Vector3(0.18, 0.1, 0.16), pos, "Ambossstein")


func _fe09_bloom_forging() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var st := _anvil(life, p + Vector3(0.5, 0, 0))
	var bl := _bloom(life, 0.3, 0.25, 0.004, st.position + Vector3(0, 0.1, 0), 1500.0)
	var b0 := _iron_balance(life)
	var th0 := _thermal_bal(life)
	var fe0 := _fe(bl)
	var n := 0
	var m0 := bl.mass_kg
	while n < 1500 and IronSystem.is_bloom(bl):
		if bl.temperature_k() < 1250.0:
			_temp(life, bl, 1500.0)
		MaterialProcessSystem.work_piece(ctx, bl, 5.0)
		n += 1
	_check("Fe9 Ausschmieden: %d Schläge zu 5 J auf dem Amboss machen aus %.0f g Luppe %.0f g %s (%.2f %% Kohlenstoff)" % [n, m0 * 1000.0, bl.mass_kg * 1000.0, bl.material().display_name, IronSystem.carbon(bl) * 100.0],
		bl.material_id == "steel" and n > 60 and n < 500 and absf(_fe(bl) - fe0) < 1e-9 and absf(IronSystem.carbon(bl) - 0.004) < 1e-9)
	_check("Fe9 Eisen bleibt, Schlacke ist gebucht (%.1f g); Stoff- und Wärmebilanz geschlossen" % (float(ctx.metallurgy.book["forge_slag_kg"]) * 1000.0), absf(_iron_balance(life) - b0) < 1e-9 and absf(_thermal_bal(life) - th0) < 1e-2,
		"%.10f kg, %.5f J" % [_iron_balance(life) - b0, _thermal_bal(life) - th0])
	var bl2 := _bloom(life, 0.3, 0.25, 0.0, st.position + Vector3(0, 0.1, 0), 1500.0)
	var bl3 := _bloom(life, 0.3, 0.25, 0.0, p + Vector3(0, 0, 2.0), 1500.0)
	for i in 30:
		MaterialProcessSystem.work_piece(ctx, bl2, 5.0)
		MaterialProcessSystem.work_piece(ctx, bl3, 5.0)
	_check("Fe9 Ohne Amboss verpufft ein Teil: nach 30 Schlägen auf dem Stein %.1f %% Schlacke, auf der Wiese %.1f %%" % [OreSystem.frac(bl2, "gan") * 100.0, OreSystem.frac(bl3, "gan") * 100.0], OreSystem.frac(bl2, "gan") < OreSystem.frac(bl3, "gan") - 0.01)
	var cold := _bloom(life, 0.3, 0.25, 0.0, st.position + Vector3(0, 0.1, 0), 700.0)
	var k := 0
	var kind := ""
	while k < 200 and kind != "fractured":
		kind = str(MaterialProcessSystem.work_piece(ctx, cold, 5.0).get("kind", ""))
		k += 1
	var frag := 0
	for mid in ctx.material_pieces:
		if (ctx.material_pieces[mid] as MaterialPiece).origin == "bruch:#%d" % cold.id:
			frag += 1
	_check("Fe9 Kalt zerbröselt die Luppe nach %d Schlägen in %d Brocken" % [k, frag], kind == "fractured" and frag >= 2 and k < 60)


# ── Fe10 ───────────────────────────────────────

func _fe10_forging() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var st := _anvil(life, p + Vector3(0.55, 0, 0))
	var bar := _iron(life, 0.075, 0.006, st.position + Vector3(0, 0.1, 0))
	var ham := _piece(life, "stone", "lump", Vector3(0.09, 0.08, 0.08), p + Vector3(0.2, 0, 0.3), "Klopfstein")
	ToolUseSystem.hold(ctx, a, ham.id, "one")
	var b0 := _iron_balance(life)
	var heats := 0
	var msg := ""
	var first_p := 0.0
	while heats < 14 and str(bar.lithic.get("tool", "")) != "messer":
		_temp(life, bar, 1350.0)
		heats += 1
		msg = _do(life, a, "deform_material", bar.id, {"strikes": 30, "forge": "messer"}, 60.0)
		if heats == 1:
			first_p = float((bar.lithic.get("forge", {}) as Dictionary).get("p", 0.0))
	var fn := LithicForm.functions(bar, ctx)
	_check("Fe10 Ein Wesen schmiedet aus 75 g Stahl in %d Hitzen ein Messer (%s); nach der ersten Hitze war es zu %.0f %% fertig" % [heats, bar.label, first_p * 100.0],
		str(bar.lithic.get("tool", "")) == "messer" and heats >= 2 and heats <= 12 and first_p > 0.03 and first_p < 0.95, msg)
	_check("Fe10 Schneide %.0f°, %.0f cm lang, Masse %.0f g (Rest ist Zunder), Bilanz geschlossen" % [float((bar.lithic["edges"] as Array)[0]["angle_deg"]) if bar.lithic.has("edges") else 0.0, bar.dims_m.x * 100.0, bar.mass_kg * 1000.0],
		bar.lithic.has("edges") and LithicForm.can(bar, "schneiden", ctx) and bar.dims_m.x > 0.1 and bar.mass_kg < 0.075 and bar.mass_kg > 0.05 and absf(_iron_balance(life) - b0) < 1e-8, "%.10f kg %s" % [_iron_balance(life) - b0, str(fn).left(200)])
	var tools: Array = []
	var ok := true
	for k in ["beil", "pickel", "hammer", "nagel", "sichel", "pflugschar", "barren", "stange", "zangenschenkel", "ziehstein", "meissel"]:
		var kc := IronCraft.shape_cfg(k)
		var q := _iron(life, maxf(float(kc["min_m3"]) * 1.3, IronCraft.nominal_m3(kc)) * 7874.0, 0.004, st.position + Vector3(0, 0.1, 0), 1350.0)
		var m := q.mass_kg
		var n := 0
		IronCraft.start(q, k)
		while n < 4000 and str(q.lithic.get("tool", "")) != k:
			if q.temperature_k() < 1200.0:
				_temp(life, q, 1350.0)
			MaterialProcessSystem.work_piece(ctx, q, 5.0)
			n += 1
		ok = ok and str(q.lithic.get("tool", "")) == k and absf(q.mass_kg - m) < 1e-12 and absf(q.volume_m3() - q.shape_volume_m3()) < 1e-9
		tools.append("%s %.0f g/%d Schläge" % [str(kc["name"]), m * 1000.0, n])
		ConstructionSystem.remove_piece(ctx, q.id)
	_check("Fe10 Alle Gestalten lassen sich schmieden, Masse bleibt: %s" % ", ".join(tools), ok)


# ── Fe11 ───────────────────────────────────────

func _fe11_limits() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var p: Vector3 = s[2]
	var st := _anvil(life, p + Vector3(0.55, 0, 0))
	var small := _iron(life, 0.02, 0.0, st.position, 1300.0)
	var cold := _iron(life, 0.4, 0.0, st.position, 900.0)
	var gi := _iron(life, 0.4, 0.03, st.position, 1300.0)
	var r1 := IronCraft.start(small, "beil")
	var r2 := IronCraft.start(cold, "beil")
	var r3 := IronCraft.start(gi, "beil")
	_check("Fe11 Abgewiesen mit Grund: „%s“, „%s“, „%s“" % [r1["message"], r2["message"], r3["message"]], str(r1["code"]) == "too_small" and str(r2["code"]) == "too_cold" and str(r3["code"]) == "no_iron")
	_temp(life, cold, 1300.0)
	IronCraft.start(cold, "beil")
	MaterialProcessSystem.work_piece(ctx, cold, 5.0)
	var p1 := float(cold.lithic["forge"]["p"])
	_temp(life, cold, 900.0)
	var e := MaterialProcessSystem.work_piece(ctx, cold, 5.0)
	_check("Fe11 Wird es beim Schmieden zu kalt, hilft kein Schlag mehr (%s); der Zwischenstand bleibt (%.1f %%)" % [str(e["message"]), p1 * 100.0], str(e["kind"]) == "cold" and p1 > 0.0 and float(cold.lithic["forge"]["p"]) == p1)
	_temp(life, cold, 1300.0)
	var m0 := cold.mass_kg
	var c := IronCraft.cut(ctx, cold, 0.15)
	var q: MaterialPiece = ctx.material_pieces.get(int(c.get("id", 0)), null)
	_check("Fe11 Abschroten: %s" % str(c["message"]), bool(c["ok"]) and q != null and absf(q.mass_kg - 0.15) < 1e-9 and absf(q.mass_kg + cold.mass_kg - m0) < 1e-12 and absf(q.temperature_k() - cold.temperature_k()) < 0.1)


# ── Fe12 ───────────────────────────────────────

func _fe12_weld() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var p: Vector3 = s[2]
	var st := _anvil(life, p + Vector3(0.55, 0, 0))
	var a := _iron(life, 0.12, 0.0, st.position + Vector3(0, 0.1, 0), 1300.0)
	var b := _iron(life, 0.12, 0.012, st.position + Vector3(0, 0.12, 0), 1300.0)
	var no := IronCraft.start_weld(ctx, a, b.id)
	_temp(life, a, 1560.0)
	_temp(life, b, 1560.0)
	var fe0 := _fe(a) + _fe(b)
	var c0 := a.mass_kg * IronSystem.carbon(a) + b.mass_kg * IronSystem.carbon(b)
	var yes := IronCraft.start_weld(ctx, a, b.id)
	var n := 0
	while n < 200 and ctx.material_pieces.has(b.id):
		_temp(life, a, 1540.0)
		_temp(life, b, 1540.0)
		MaterialProcessSystem.work_piece(ctx, a, 5.0)
		n += 1
	_check("Fe12 Feuerschweißen: unter Schweißhitze nicht (%s); bei 1.270 °C werden Eisen und Stahl nach %d Schlägen ein Stück (%s, %.2f %% Kohlenstoff)" % [str(no["message"]), n, a.label, IronSystem.carbon(a) * 100.0],
		not no["ok"] and yes["ok"] and not ctx.material_pieces.has(b.id) and int(a.lithic.get("layers", 0)) == 2 and bool(a.lithic.get("damast", false)) and n > 3 and n < 120)
	_check("Fe12 Eisen und Kohlenstoff bleiben beim Schweißen erhalten", absf(_fe(a) - fe0) < 1e-9 and absf(a.mass_kg * IronSystem.carbon(a) - c0) < 1e-9)


# ── Fe13 ───────────────────────────────────────

func _blade(life: LifeSimulation, x: float, pos: Vector3, t: float, thick: float = 0.003) -> MaterialPiece:
	var mp := _iron(life, 0.08, x, pos)
	mp.dims_m = Vector3(0.12, thick, 0.02)
	mp.mass_kg = mp.shape_volume_m3() * mp.material().density
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(293.15, 0.0))
	if t > 300.0:
		_temp(life, mp, t)
	return mp


func _fe13_quench() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var th0 := _thermal_bal(life)
	var row: Array = []
	var hvs := {}
	for v in [["Eisen", 0.0, 1150.0, 0.003], ["0,2 %", 0.002, 1160.0, 0.003], ["0,6 %", 0.006, 1100.0, 0.003], ["0,8 %", 0.008, 1080.0, 0.003], ["0,8 % zu kalt", 0.008, 950.0, 0.003], ["0,8 % 20 mm dick", 0.008, 1080.0, 0.02]]:
		var b := _blade(life, float(v[1]), p, float(v[2]), float(v[3]))
		var soft := IronSystem.hv(b)
		IronSystem.quench(ctx, b)
		hvs[v[0]] = IronSystem.hv(b)
		row.append("%s: %.0f → %.0f HV" % [v[0], soft, IronSystem.hv(b)])
		if absf(b.temperature_k() - ctx.sim.thermal.ambient_temperature_k) > 0.5:
			row.append("nicht kalt!")
	_check("Fe13 Abschrecken: %s" % "; ".join(row), float(hvs["Eisen"]) < 70.0 and float(hvs["0,2 %"]) > 300.0 and float(hvs["0,6 %"]) > 700.0 and float(hvs["0,8 %"]) > float(hvs["0,6 %"])
		and float(hvs["0,8 % zu kalt"]) < 280.0 and float(hvs["0,8 % 20 mm dick"]) < float(hvs["0,8 %"]) - 200.0 and not str(row).contains("nicht kalt"))
	_check("Fe13 Die Wärme geht ans Wasser, Wärmebilanz geschlossen", absf(_thermal_bal(life) - th0) < 1e-2 and float(ctx.metallurgy.book["quench_j"]) > 1000.0, "%.5f J" % (_thermal_bal(life) - th0))
	# Härterisse: viel Kohlenstoff, überhitzt
	var ok := _blade(life, 0.006, p, 1080.0)
	var bad := _blade(life, 0.018, p, 1400.0)
	IronSystem.quench(ctx, ok)
	var rb := IronSystem.quench(ctx, bad)
	_check("Fe13 Richtig gehärtet bleibt der Stahl heil (Schaden %.0f %%), mit 1,8 %% Kohlenstoff und überhitzt reißt er (%s)" % [ok.damage * 100.0, str(rb["message"])], ok.damage < 0.05 and (rb.has("cracked") or float(rb["damage"]) > 0.4))
	# Handlung: Zange und Wassergefäß
	var pot := _fired(life, a, "gefaess", "wulst", 1.5, p + Vector3(0.6, 0, 0.3))
	_water(life, pot.id, 1.0)
	var b2 := _blade(life, 0.007, p + Vector3(0.4, 0, 0), 1150.0)
	var tid := _tongs(life, a, p)
	IronCraft.grip(ctx, a, b2.id)
	_temp(life, b2, 1150.0)
	var m := _do(life, a, "quench", 0, {"vessel": pot.id})
	var left := float(ctx.farm.water_in.get(pot.id, 0.0))
	_check("Fe13 Ein Wesen taucht die Klinge mit der Zange in einen Topf Wasser: %.0f HV, %.0f g Wasser verdampft; danach steckt sie noch in der Zange" % [IronSystem.hv(b2), (1.0 - left) * 1000.0],
		IronSystem.hv(b2) > 700.0 and left < 1.0 and left > 0.95 and IronCraft.load_of(ctx, tid) == b2.id, m)
	var dry := _do(life, a, "quench", 0)
	ctx.farm.water_in.erase(pot.id)
	_check("Fe13 Kalt oder ohne Wasser geht es nicht (%s)" % dry, dry.contains("kalt") and _do(life, a, "quench", 0).contains("Wasser"))


# ── Fe14 ───────────────────────────────────────

func _fe14_temper() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var p: Vector3 = s[2]
	var row: Array = []
	var hs: Array = []
	var br: Array = []
	for tc2 in [20.0, 150.0, 250.0, 400.0, 600.0]:
		var b := _blade(life, 0.008, p, 1080.0)
		IronSystem.quench(ctx, b)
		if tc2 > 100.0:
			_smelt(life, [b.id], tc2 + 273.15, 1.0)
		hs.append(IronSystem.hv(b))
		br.append(IronSystem.brittle(b))
		row.append("%.0f °C: %.0f HV, Sprödigkeit %.0f %%" % [tc2, hs[-1], float(br[-1]) * 100.0])
	_check("Fe14 Eine Stunde Anlassen (0,8 %% Kohlenstoff): %s" % "; ".join(row), hs[2] > hs[0] * 0.9 and hs[3] < hs[2] * 0.85 and hs[4] < hs[3] * 0.75 and br[0] > 0.95 and br[2] < 0.5 and br[3] < 0.15)
	var c := _blade(life, 0.008, p, 1080.0)
	IronSystem.quench(ctx, c)
	var h1 := IronSystem.hv(c)
	_smelt(life, [c.id], 1040.0, 0.3)
	_check("Fe14 Glühen hebt die Härtung auf: %.0f → %.0f HV; danach lässt er sich wieder schmieden und härten" % [h1, IronSystem.hv(c)], not c.lithic.has("ht") and IronSystem.hv(c) < 300.0)
	# geteilte Zeit zählt gleich: 2 × 0,5 h = 1 h
	var d1 := _blade(life, 0.008, p, 1080.0)
	var d2 := _blade(life, 0.008, p, 1080.0)
	for d in [d1, d2]:
		IronSystem.quench(ctx, d)
	IronSystem._temper(ctx, d1, 600.0, 1.0)
	for i in 10:
		IronSystem._temper(ctx, d2, 600.0, 0.1)
	_check("Fe14 Zehnmal 0,1 h wirkt wie einmal 1 h (%.2f = %.2f)" % [float(d1.lithic["ht"]["p"]), float(d2.lithic["ht"]["p"])], absf(float(d1.lithic["ht"]["p"]) - float(d2.lithic["ht"]["p"])) < 1.0)


# ── Fe15 ───────────────────────────────────────

func _fe15_carburize() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var kid := _shaft(life, a, p + Vector3(0.6, 0, 0))
	var thin := _blade(life, 0.0, p, 1330.0, 0.003)
	var thick := _blade(life, 0.0, p, 1330.0, 0.012)
	var coal := _in_glow(life, kid, [thin, thick], 0.6)
	var b0 := _iron_balance(life)
	var h := _smelt(life, [thin.id, thick.id], 1330.0, 20.0, func(): return IronSystem.carbon(thin) >= 0.006)
	_check("Fe15 Aufkohlen in ruhiger Glut bei 1.060 °C: 3 mm dünnes Eisen hat nach %.1f Spielstunden %.2f %% Kohlenstoff (%s), 12 mm dickes erst %.2f %% (%s)" % [h, IronSystem.carbon(thin) * 100.0, thin.material().display_name, IronSystem.carbon(thick) * 100.0, IronSystem.name_of(thick.material_id)],
		thin.material_id == "steel" and h > 0.5 and h < 12.0 and IronSystem.carbon(thick) < IronSystem.carbon(thin) * 0.2 and int(ctx.metallurgy.book.get("steeled", 0)) == 1)
	_check("Fe15 Stoffbilanz: %.2f g Holzkohle stecken im Eisen" % (float(ctx.metallurgy.book["c_taken_kg"]) * 1000.0), absf(_iron_balance(life) - b0) < 1e-9 and coal.mass_kg < 0.6)
	ctx.kilns.kilns[kid]["air"] = "blasebalg"
	ctx.kilns.kilns[kid]["air_until"] = ctx.now() + 1.0e6
	var b := _blade(life, 0.0, p, 1330.0)
	b.position = ctx.kilns.center(kid)
	ctx.kilns.shield_last[b.id] = kid
	var c1 := IronSystem.carbon(thin)
	_smelt(life, [b.id, thin.id], 1330.0, 2.0)
	_check("Fe15 Mit Gebläse nimmt Eisen nichts auf, Stahl verliert Kohlenstoff (%.2f → %.2f %%) und beide verzundern (%.1f g)" % [c1 * 100.0, IronSystem.carbon(thin) * 100.0, float(ctx.metallurgy.book["scale_kg"]) * 1000.0],
		IronSystem.carbon(b) < 1e-6 and IronSystem.carbon(thin) < c1 and float(ctx.metallurgy.book["scale_kg"]) > 0.0 and absf(_iron_balance(life) - b0 - b.mass_kg - 0.0) < 0.01)


# ── Fe16 ───────────────────────────────────────

func _fe16_tools() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var ew: EarthworksSystem = ctx.earthworks
	var stone: int = ctx.world.palette.id_of("stone")
	var secs := {}
	var pieces := {}
	for v in [["Bronze", "bronze", -1.0], ["Eisen", "iron", 0.0], ["Stahl gehärtet", "iron", 0.007]]:
		var pick: MaterialPiece
		if v[1] == "bronze":
			pick = _cast(life, a, "pickel", "bronze", {"cu": 0.9, "sn": 0.1}, 0.42, p)
		else:
			pick = _iron(life, 0.42, float(v[2]), p, 1300.0)
			IronCraft.finish(ctx, pick, "pickel")
			if float(v[2]) > 0.0:
				_temp(life, pick, 1080.0)
				IronSystem.quench(ctx, pick)
				IronSystem._temper(ctx, pick, 523.0, 1.0)
			_temp(life, pick, 293.15)
		pieces[v[0]] = pick
		var rod := _wood(life, 0.45, 0.025, p)
		var h := MetalCraft.haft(ctx, a, pick.id, rod.id)
		var sw := ToolUseSystem.swing(ctx, a, int(h.get("id", 0)))
		var e := ew.tool_efficiency(sw, stone)
		secs[v[0]] = ew.required_j(stone) / maxf(1e-9, float(sw["energy_j"]) * float(e["eff"])) * float(sw["duration_s"])
	_check("Fe16 Ein Block Stein mit gleich schweren Pickeln: Bronze %.0f s, weiches Eisen %.0f s, gehärteter Stahl %.0f s" % [secs["Bronze"], secs["Eisen"], secs["Stahl gehärtet"]],
		float(secs["Eisen"]) > float(secs["Bronze"]) and float(secs["Stahl gehärtet"]) < float(secs["Bronze"]) * 0.7)
	# spröde Schneide: Verschleiß je Schlag
	var hard := _iron(life, 0.42, 0.007, p, 1300.0)
	IronCraft.finish(ctx, hard, "pickel")
	_temp(life, hard, 1080.0)
	IronSystem.quench(ctx, hard)
	var soft: MaterialPiece = pieces["Stahl gehärtet"]
	var bl := _piece(life, "stone", "block", Vector3(0.3, 0.2, 0.3), p + Vector3(0.6, 0, 0), "Fels")
	var w := {}
	for q in [["angelassen", soft], ["spröde", hard]]:
		var mp: MaterialPiece = q[1]
		if mp.assembly_id != 0:
			ConstructionSystem.dissolve(ctx, mp.assembly_id, "Test", false)
		for mid in [a.held_object_id]:
			a.held_object_id = 0
		mp.carrier_id = 0
		ToolUseSystem.hold(ctx, a, mp.id, "one")
		var w0 := mp.wear
		ToolUseSystem.strike(ctx, a, bl.id)
		w[q[0]] = mp.wear - w0
		ToolUseSystem.release(ctx, a, "Test")
	_check("Fe16 Nicht angelassener Stahl bricht aus: Verschleiß je Schlag auf Stein %.5f statt %.5f" % [w["spröde"], w["angelassen"]], float(w["spröde"]) > 1.5 * float(w["angelassen"]))          # 18 mm dick: nur zum Teil durchgehärtet
	# als Werkstück: spröder Stahl zerspringt unter dem Hammer, angelassener nicht
	var g1 := _blade(life, 0.008, p, 1080.0)
	var g2 := _blade(life, 0.008, p, 1080.0)
	IronSystem.quench(ctx, g1)
	IronSystem.quench(ctx, g2)
	IronSystem._temper(ctx, g2, 600.0, 1.0)
	var n1 := 0
	var k := ""
	while n1 < 60 and k != "fractured":
		k = str(MaterialProcessSystem.work_piece(ctx, g1, 4.0).get("kind", ""))
		n1 += 1
	var k2 := ""
	for i in n1:
		k2 = str(MaterialProcessSystem.work_piece(ctx, g2, 4.0).get("kind", ""))
	_check("Fe16 Ungeglühter harter Stahl zerspringt nach %d Schlägen, angelassener hält sie aus (%s)" % [n1, k2], k == "fractured" and n1 < 40 and k2 != "fractured")


# ── Fe17 ───────────────────────────────────────

func _fe17_rust() -> void:
	var life := _game("lichtung_jahreslauf")
	var ctx := life.ctx
	ctx.sim.thermal.calm_interval_s = ctx.sim.thermal.calm_interval_s
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := a.position
	var iron := _blade(life, 0.0, p, 293.0)
	var bronze := _kg(life, "bronze", 0.1, p)
	var knife := _iron(life, 0.075, 0.006, p, 1300.0)
	IronCraft.finish(ctx, knife, "messer")
	_temp(life, knife, 293.0)
	var year: float = ctx.day_night.calendar.year_length_s() if ctx.day_night.calendar.has_method("year_length_s") else ctx.day_night.day_length_s * 32.0
	ctx.climate.weather.rain_mm_h = 0.0
	var m0 := iron.mass_kg
	IronSystem.rust_step(ctx.metallurgy, year)
	var dry := m0 - iron.mass_kg
	ctx.climate.weather.rain_mm_h = 3.0
	var m1 := iron.mass_kg
	var bz := bronze.mass_kg
	var w0 := knife.wear
	for i in 12:
		IronSystem.rust_step(ctx.metallurgy, year / 12.0)
	var wet := m1 - iron.mass_kg
	_check("Fe17 Rost: ein Spieljahr im Trockenen %.2f g, im Dauerregen %.1f g von %.0f g; Bronze verliert nichts; ein Messer wird stumpf (Verschleiß %.2f)" % [dry * 1000.0, wet * 1000.0, m0 * 1000.0, knife.wear - w0],
		dry < wet * 0.2 and wet > 0.02 * m0 and wet < 0.4 * m0 and bronze.mass_kg == bz and knife.wear - w0 > 0.2 and absf(float(ctx.metallurgy.book["rust_kg"]) - dry - wet - (0.0)) < 0.02)


# ── Fe18 ───────────────────────────────────────

## Zieheisen: gehärteter und angelassener Stahl, oder weiches Eisen (c = 0).
func _plate(life: LifeSimulation, c: float, p: Vector3) -> MaterialPiece:
	var ctx := life.ctx
	var mp := _iron(life, 0.09, c, p, 1300.0)
	IronCraft.finish(ctx, mp, "ziehstein")
	if c > 0.0:
		_temp(life, mp, 1080.0)
		IronSystem.quench(ctx, mp)
		IronSystem._temper(ctx, mp, 480.0, 1.0)
	_temp(life, mp, 293.15)
	return mp


## Drahtstab aus einem Metall, d mm dick.
func _wire_rod(life: LifeSimulation, mat: String, kg: float, d_mm: float, p: Vector3) -> MaterialPiece:
	var mp := _kg(life, mat, kg, p)
	_temp(life, mp, 293.15)
	mp.shape = "rod"
	mp.strain = 0.0
	var d := d_mm * 0.001
	mp.dims_m = Vector3(mp.volume_m3() / (PI * 0.25 * d * d), d, d)
	mp.size_m = mp.dims_m.x
	return mp


func _fe18_wire() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	# schmieden: Drahtstab aus Kupfer (warm)
	var cu := _kg(life, "copper", 0.03, p)
	_temp(life, cu, 900.0)
	var st := IronCraft.start(cu, "drahtstab")
	IronCraft.finish(ctx, cu, "drahtstab")
	_check("Fe18 Aus 30 g Kupfer wird warm ein Drahtstab geschmiedet: %.1f mm dick, %.2f m lang" % [cu.dims_m.y * 1000.0, cu.dims_m.x], st["ok"] and cu.shape == "rod" and absf(cu.dims_m.x * PI * 0.25 * cu.dims_m.y * cu.dims_m.y - cu.volume_m3()) < 0.02 * cu.volume_m3(), str(st))
	var plate := _plate(life, 0.008, p + Vector3(0.2, 0, 0))
	_temp(life, cu, 293.15)
	var v0 := cu.volume_m3()
	var kg0 := cu.mass_kg
	var h0 := cu.work_hardness()
	var n := 0
	var anneals := 0
	var row: Array = []
	var fmax := 0.0
	while n < 60 and cu.dims_m.y > 0.00125:
		var ck := WireCraft.check(ctx, a, cu.id, plate.id)
		if not ck["ok"] and not (str(ck["code"]) == "too_strong" and cu.strain > 0.05):
			row.append(str(ck["message"]))
			break
		if not ck["ok"] or cu.strain + float(ck["pass"]["eps"]) > cu.material().w("max_cold_strain", 1.0) * 0.9:
			_smelt(life, [cu.id], 800.0, 1.5)
			_temp(life, cu, 293.15)
			anneals += 1
			continue
		var r := WireCraft.draw(ctx, a, cu.id, plate.id)
		n += 1
		fmax = maxf(fmax, float(r["force_n"]))
		if r.get("torn", false):
			row.append("gerissen bei %.1f mm" % float(r["d_mm"]))
			break
	_check("Fe18 Kupferdraht: %d Züge, %d-mal weichgeglüht → %.1f mm dick, %.2f m lang; größte Kraft %.0f N; Verfestigung hebt die Härte %.1f → %.1f" % [n, anneals, cu.dims_m.y * 1000.0, cu.dims_m.x, fmax, h0, cu.work_hardness()],
		cu.dims_m.y < 0.00125 and WireCraft.is_wire(cu) and cu.shape == "cord" and anneals >= 1 and absf(cu.volume_m3() - v0) < 1e-12 and absf(cu.mass_kg - kg0) < 1e-12 and absf(cu.dims_m.x * PI * 0.25 * cu.dims_m.y * cu.dims_m.y - v0) < 1e-9, ", ".join(row))
	_check("Fe18 Der Draht bindet als Schnur: hält %.0f N, %.2f m" % [float(cu.lithic["break_n"]), float(cu.lithic["length_m"])], str(cu.lithic["kind"]) == "cord" and float(cu.lithic["break_n"]) > 150.0 and absf(float(cu.lithic["length_m"]) - cu.dims_m.x) < 0.001)
	# als Handlung
	var iron := _wire_rod(life, "iron", 0.02, 2.8, p + Vector3(0.1, 0, 0.1))
	var acts := 0
	for i in 6:
		var r2 := _do(life, a, "draw_wire", iron.id, {"plate": plate.id}, 200.0)
		if not r2.contains("succeeded"):
			row.append(r2)
			break
		acts += 1
	_check("Fe18 Als Handlung: weiches Eisen (2,8 mm) in %d Zügen auf %.2f mm, %.2f m; dann ist es zu hart: „%s“" % [acts, iron.dims_m.y * 1000.0, iron.dims_m.x, ", ".join(row)], acts >= 3 and iron.dims_m.y < 0.0025 and WireCraft.is_wire(iron))


# ── Fe19 ───────────────────────────────────────

func _fe19_wire_limits() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var hard := _plate(life, 0.008, p + Vector3(0.2, 0, 0))
	var soft := _plate(life, 0.0, p + Vector3(0.2, 0, 0.1))
	var rod := _wire_rod(life, "iron", 0.02, 2.6, p)
	var c1 := WireCraft.check(ctx, a, rod.id, soft.id)
	var c2 := WireCraft.check(ctx, a, rod.id, hard.id)
	_check("Fe19 Ein Zieheisen aus weichem Eisen taugt nicht (%s), aus gehärtetem Stahl schon" % str(c1["message"]), str(c1["code"]) == "soft_plate" and c2["ok"], str(c2["message"]))
	var thick := _wire_rod(life, "copper", 0.1, 7.0, p)
	var c3 := WireCraft.check(ctx, a, thick.id, hard.id)
	var st := _wire_rod(life, "bronze", 0.05, 5.0, p)
	st.strain = 0.5
	var c4 := WireCraft.check(ctx, a, st.id, hard.id)
	_check("Fe19 Zu dick: „%s“; zu viel Kraft: „%s“" % [str(c3["message"]), str(c4["message"])], str(c3["code"]) == "too_thick" and str(c4["code"]) == "too_strong")
	# mit einer Winde (Alpha 1.18): Übersetzung aus Kurbel und Trommel
	var tm := TestMechanics.new()
	tm.db = db
	tm.sc = sc
	var e := tm._track(24, 7)
	var wctx: LifeContext = e["ctx"]
	var shaft: Vector2i = tm._shaft(e, 12, 4)
	var sid := tm._lift(e, "winde", shaft, shaft + Vector2i(-1, 0), 9.0, 1500.0, 0.06)
	var wa: Creature = e["a"]
	wa.position = wctx.nav.col_center(shaft + Vector2i(-2, 0))
	var hard2 := _plate(e["life"], 0.008, wa.position)
	var bz := _wire_rod(e["life"], "bronze", 0.05, 4.35, wa.position)
	bz.strain = 0.1
	var f1 := WireCraft.pull_n(wctx, wa)
	var c5 := WireCraft.check(wctx, wa, bz.id, hard2.id)
	wa.position = wctx.nav.col_center(shaft + Vector2i(-10, 0))
	var f0 := WireCraft.pull_n(wctx, wa)
	var c6 := WireCraft.check(wctx, wa, bz.id, hard2.id)
	_check("Fe19 4,35 mm dicke Bronze braucht %.0f N: von Hand (%.0f N) geht es nicht, an der Winde (%.0f N) schon" % [float((c5.get("pass", {}) as Dictionary).get("force_n", 0.0)), f0, f1], sid != 0 and c5["ok"] and str(c6.get("code", "")) == "too_strong" and f1 > 3.0 * f0, "%s; %s" % [str(c5["message"]), str(tm.notes)])
	# ohne Glühen reißt der Draht
	var cu := _wire_rod(life, "bronze", 0.02, 2.2, p)
	var kg0 := cu.mass_kg
	var ids0 := ctx.material_pieces.keys().size()
	var n := 0
	var torn := {}
	while n < 40 and torn.is_empty():
		var r := WireCraft.draw(ctx, a, cu.id, hard.id)
		if not r["ok"]:
			break
		n += 1
		if r["torn"]:
			torn = r
	var sum := 0.0
	var parts := 0
	for id in ctx.material_pieces:
		var q: MaterialPiece = ctx.material_pieces[id]
		if q.material_id == "bronze" and WireCraft.is_wire(q):
			sum += q.mass_kg
			parts += 1
	_check("Fe19 Ohne Weichglühen reißt Bronzedraht (verträgt weniger als Kupfer) nach %d Zügen (%s): %d Stücke, zusammen %.3f g von %.3f g" % [n, str(torn.get("message", "–")), parts, sum * 1000.0, kg0 * 1000.0], not torn.is_empty() and n >= 5 and parts == 2 and absf(sum - kg0) < 1e-9 and ctx.material_pieces.size() == ids0 + 1)
	_check("Fe19 Gehärteter Stahl lässt sich nicht ziehen", str(_hard_wire(life, hard, a, p)) == "brittle")


func _hard_wire(life: LifeSimulation, plate: MaterialPiece, a: Creature, p: Vector3) -> String:
	var ctx := life.ctx
	var mp := _iron(life, 0.02, 0.008, p, 1300.0)
	mp.shape = "rod"
	mp.dims_m = Vector3(mp.volume_m3() / (PI * 0.25 * 0.003 * 0.003), 0.003, 0.003)
	_temp(life, mp, 1080.0)
	IronSystem.quench(ctx, mp)
	_temp(life, mp, 293.15)
	return str(WireCraft.check(ctx, a, mp.id, plate.id).get("code", ""))


# ── Fe20 ───────────────────────────────────────

func _wire(life: LifeSimulation, mat: String, kg: float, d_mm: float, p: Vector3) -> MaterialPiece:
	var mp := _wire_rod(life, mat, kg, d_mm, p)
	WireCraft._as_wire(mp, d_mm * 0.001)
	return mp


func _fe20_wire_rope() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var ws: Array = []
	for i in 7:
		ws.append(_wire(life, "iron", 0.012, 1.0, p + Vector3(0.05 * i, 0, 0)))
	var one := float((ws[0] as MaterialPiece).lithic["break_n"])
	var m0 := _total_kg(life) + _rust(life)
	var r := _do(life, a, "strand_wire", (ws[0] as MaterialPiece).id, {"others": [(ws[1] as MaterialPiece).id]}, 200.0)
	_check("Fe20 Zwei Drähte geben kein Seil", not r.contains("succeeded"), r)
	var ids: Array = []
	for i in range(1, 7):
		ids.append((ws[i] as MaterialPiece).id)
	r = _do(life, a, "strand_wire", (ws[0] as MaterialPiece).id, {"others": ids}, 400.0)
	var rope: MaterialPiece = ws[0]
	var d := rope.dims_m.y
	var plant := 3.5e8 * 0.25 * PI * 0.25 * d * d
	_check("Fe20 Sieben Eisendrähte von 1 mm: ein Seil von %.1f mm und %.2f m hält %.0f N (ein Draht %.0f N)" % [d * 1000.0, rope.dims_m.x, float(rope.lithic["break_n"]), one], r.contains("succeeded") and float(rope.lithic["break_n"]) > 5.0 * one and str(rope.lithic["kind"]) == "cord", r)
	_check("Fe20 Masse bleibt gleich (bis auf %.4f g Rost)" % (_rust(life) * 1000.0), absf(_total_kg(life) + _rust(life) - m0) < 1e-9)
	notes.append("Fe20 Pflanzenschnur gleicher Dicke hielte grob %.0f N (Annahme)" % plant)


## Bisher zu Rost gewordenes Eisen [kg].
func _rust(life: LifeSimulation) -> float:
	return float(life.ctx.metallurgy.book.get("rust_kg", 0.0))


func _total_kg(life: LifeSimulation, mat: String = "iron") -> float:
	var s := 0.0
	for id in life.ctx.material_pieces:
		if (life.ctx.material_pieces[id] as MaterialPiece).material_id == mat:
			s += (life.ctx.material_pieces[id] as MaterialPiece).mass_kg
	return s


# ── Fe21 ───────────────────────────────────────

func _fe21_mail() -> void:
	var s := _setup()
	var life: LifeSimulation = s[0]
	var ctx := life.ctx
	var a: Creature = s[1]
	var p: Vector3 = s[2]
	var body := AnimalCraft.body_area_m2(a)
	var w1 := _wire(life, "iron", 0.02, 1.0, p)
	var r := _do(life, a, "make_mail", w1.id, {"others": []}, 900.0)
	_check("Fe21 20 g Draht sind zu wenig („%s“)" % r, not r.contains("succeeded"))
	var kg_m2 := WireCraft.mail_kg_m2(0.001, ctx.sim.materials.get_material("iron").density)
	var need := kg_m2 * body * 0.6
	var ws: Array = []
	for i in 4:
		ws.append(_wire(life, "iron", need / 4.0, 1.0, p + Vector3(0.05 * i, 0, 0)).id)
	var m0 := _total_kg(life) + _rust(life)
	r = _do(life, a, "make_mail", int(ws[0]), {"others": ws.slice(1)}, 3000.0)
	var aid := 0
	for id in ctx.assemblies:
		if (ctx.assemblies[id] as Assembly).label == "Kettenhemd":
			aid = int(id)
	var g := AnimalCraft.garment_info(ctx, aid, a)
	_check("Fe21 Kettenhemd aus %.0f g Eisendraht (1 mm; %.1f kg/m²): deckt %.0f %%, Schutz %.0f %%, Wärmewirkung %.3f" % [need * 1000.0, kg_m2, float(g.get("coverage", 0.0)) * 100.0, float(g.get("shield", 0.0)) * 100.0, float(g.get("insulation", 1.0))],
		r.contains("succeeded") and kg_m2 > 3.0 and kg_m2 < 14.0 and absf(float(g["coverage"]) - 0.6) < 0.02 and float(g["insulation"]) < 0.02 and absf(_total_kg(life) + _rust(life) - m0) < 1e-9, r)
	# anziehen und getroffen werden
	var wr := AnimalCraft.wear(ctx, a, aid)
	WireCraft.worn_tick(ctx, a)
	var b: Creature = ctx.creatures[_other(life, a)]
	var body_part := ""
	for pid in a.plan.present_ids():
		if str(a.plan.parts[pid].get("type", "")) != "leaf" and pid != "head":
			body_part = pid
			break
	var hit := {}
	for c in [a, b]:
		var cr: Creature = c
		var before := _part_health(cr, body_part)
		cr.health.damage_part(cr.plan, body_part, 0.3, "Hieb (Test)", ctx.now(), true)
		var head0 := _part_health(cr, "head")
		cr.health.damage_part(cr.plan, "head", 0.1, "Hieb (Test)", ctx.now(), true)
		hit[cr.id] = [before - _part_health(cr, body_part), head0 - _part_health(cr, "head")]
	_check("Fe21 Ein Hieb auf „%s“: mit Kettenhemd %.3f Schaden, ohne %.3f; am Kopf schützt es nicht (%.3f = %.3f)" % [body_part, float(hit[a.id][0]), float(hit[b.id][0]), float(hit[a.id][1]), float(hit[b.id][1])],
		wr["ok"] and float(hit[a.id][0]) < 0.75 * float(hit[b.id][0]) and absf(float(hit[a.id][1]) - float(hit[b.id][1])) < 1e-6, str(wr))
	var mail: MaterialPiece = null
	for pid2 in (ctx.assemblies[aid] as Assembly).part_ids:
		mail = ctx.material_pieces[pid2]
	WireCraft.worn_tick(ctx, a)
	var w0 := mail.wear
	var hits := 0
	while hits < 400 and a.tech.has("worn"):
		a.health.armor_taken = 0.1
		WireCraft.worn_tick(ctx, a)
		hits += 1
	WireCraft.worn_tick(ctx, b)
	_check("Fe21 Das Geflecht nutzt sich ab (%.3f nach dem ersten Hieb) und reißt nach %d weiteren schweren Hieben; das Metall bleibt (%.0f g)" % [w0, hits, mail.mass_kg * 1000.0], w0 > 0.0 and hits > 20 and hits < 400 and not ctx.assemblies.has(aid) and a.health.armor == 0.0 and absf(_total_kg(life) + _rust(life) - m0) < 1e-9)


func _other(life: LifeSimulation, a: Creature) -> int:
	for id in _ids(life):
		if int(id) != a.id:
			return int(id)
	return 0


func _part_health(cr: Creature, pid: String) -> float:
	return 1.0 - cr.health.damage_of(pid)


# ── Fe22, Fe23 ─────────────────────────────────

## Schmiede aus dem Göttermenü, ein Lagerfeuer in Sicht, ein Wesen davor, das alles kennt. {"life", "ctx", "a", "b", "kid", "spot"}
func _forge_place(map: String = "lichtung") -> Dictionary:
	var life := _game(map)
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var spot := Vector3.ZERO
	for i in ctx.nav.w * ctx.nav.d:
		var c := Vector2i(i % ctx.nav.w, i / ctx.nav.w)
		if ctx.nav.is_walkable(c) and ForgeKit.check(ctx, ctx.nav.col_center(c))["ok"] and ctx.nav.in_bounds(c + Vector2i(-8, -8)) and ctx.nav.in_bounds(c + Vector2i(8, 8)):
			spot = ctx.nav.col_center(c)
			break
	for id in ids:          # alle anderen aus dem Weg
		(ctx.creatures[int(id)] as Creature).position = spot + Vector3(14.0 + float(int(id) % 7), 0, 14.0 + float(int(id) % 5)) if int(id) != a.id else spot
	a.position = spot + Vector3(0, 0, -3.0)
	b.position = spot + Vector3(-1.8, 0, 2.8)
	var r := ctx.interventions.execute({"kind": "gift_forge", "position": spot})
	var kid := int(r.get("record", {}).get("result", {}).get("kiln", 0)) if r["ok"] else 0
	for k in 5:
		var w := _wood(life, 0.6, 0.06, spot + Vector3(-2.0, 0.02, -1.9 + 0.1 * k))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	a.position = spot + Vector3(-0.4, 0, 2.2)
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 7.0)
	a.personality.values["neugier"] = 0.85
	a.personality.values["beharrlichkeit"] = 0.8
	_run(life, 1.0, DT2)
	return {"life": life, "ctx": ctx, "a": a, "b": b, "kid": kid, "spot": spot, "msg": str(r.get("message", "")), "bal": _thermal_bal(life)}          # Geschenktes bringt Wärmeinhalt mit: Bilanz ab hier


## Führt eine gezielt gestartete Kette aus, bis sie endet oder secs um sind.
func _chain(life: LifeSimulation, a: Creature, w: WorkChain, secs: float) -> float:
	var t0 := life.ctx.now()
	for i in int(secs / DT2):
		_feed(a)
		a.metabolism.nutrients_g = a.metabolism.nutrient_capacity_g
		life.step(DT2)
		if not w.is_open():
			break
	return life.ctx.now() - t0


func _fe22_bloom_chain() -> void:
	var e := _forge_place()
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var a: Creature = e["a"]
	_check("Fe22 Schmiede aus dem Göttermenü: %s" % str(e["msg"]).left(140), int(e["kid"]) != 0 and (ctx.kilns.audit() as Array).is_empty() and (ConstructionSystem.audit(ctx) as Array).is_empty() and (ctx.farm.audit() as Array).is_empty(), str(ctx.kilns.audit()) + str(ConstructionSystem.audit(ctx)) + str(ctx.farm.audit()))
	var su := IronWork.setup_bloom(a, ctx)
	var p := ctx.work.plan("rennen", a, ctx, {"iron": su})
	var st := ctx.work.start(a, "rennen", p, "Test", false, ctx, "Test") if p["ok"] else {"ok": false, "message": str(p["message"])}
	var w: WorkChain = st.get("chain", null)
	var secs := _chain(life, a, w, 2400.0) if w != null else 0.0
	_check("Fe22 Arbeitskette „rennen“ (%s) nach %.0f s: %s" % [w.status if w != null else str(st["message"]), secs, str(w.result.get("ergebnis", "–")) if w != null else "–"], w != null and w.status == "abgeschlossen" and str(w.result.get("stoff", "")) in ["bloom", "iron", "steel"], "\n".join((w.log.slice(-12) as Array).map(func(x): return str(x).left(220))) if w != null else "")
	_check("Fe22 Bilanz ohne Befund, der Schmied ist unverletzt (%.0f %%)" % (a.health.vitality() * 100.0), (ctx.metallurgy.audit() as Array).is_empty() and absf(_thermal_bal(life) - float(e["bal"])) < 1.0 and a.health.vitality() > 0.9, "%s; %.4f J" % [str(ctx.metallurgy.audit()), _thermal_bal(life) - float(e["bal"])])


func _fe23_forge_chain() -> void:
	var e := _forge_place()
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var a: Creature = e["a"]
	var bl := _bloom(life, 0.3, 0.12, 0.003, ctx.kilns.center(int(e["kid"])) + Vector3(0.1, 0.02, 0), 293.15)
	var bal := _thermal_bal(life)
	ctx.rebuild_spatial_hash()
	_know_near(ctx, a, 7.0)
	var su := IronWork.setup_forge(a, ctx)
	var p := ctx.work.plan("schmieden", a, ctx, {"iron": su})
	var st := ctx.work.start(a, "schmieden", p, "Test", false, ctx, "Test") if p["ok"] else {"ok": false, "message": str(p["message"])}
	var w: WorkChain = st.get("chain", null)
	var secs := _chain(life, a, w, 3600.0) if w != null else 0.0
	_check("Fe23 Arbeitskette „schmieden“ (%s) nach %.0f s: %s" % [w.status if w != null else str(st["message"]), secs, str(w.result.get("ergebnis", "–")) if w != null else "–"], w != null and w.status == "abgeschlossen" and str(bl.lithic.get("tool", "")) != "", str(su) + "\n" + "\n".join((w.log.slice(-14) as Array).map(func(x): return str(x).left(220))) if w != null else str(su))
	_check("Fe23 abgeschrotet, gehärtet und angelassen: %.0f g, %.2f %% Kohlenstoff, %.0f HV, Sprödigkeit %.0f %%" % [bl.mass_kg * 1000.0, IronSystem.carbon(bl) * 100.0, IronSystem.hv(bl), IronSystem.brittle(bl) * 100.0], bl.mass_kg < 0.08 and bl.lithic.has("ht") and IronSystem.hv(bl) > 350.0 and IronSystem.brittle(bl) <= 0.45, str(bl.lithic))
	_check("Fe23 Bilanz ohne Befund, der Schmied ist unverletzt (%.0f %%)" % (a.health.vitality() * 100.0), (ctx.metallurgy.audit() as Array).is_empty() and absf(_thermal_bal(life) - bal) < 1.0 and a.health.vitality() > 0.9, "%s; %.4f J" % [str(ctx.metallurgy.audit()), _thermal_bal(life) - bal])


# ── Fe24 ───────────────────────────────────────

func _fe24_own() -> void:
	var e := _forge_place()
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var nd := IronWork.needs(a, ctx, ctx.work)
	_check("Fe24 Anlass aus dem, was das Wesen sieht: %s" % (str(nd[0]["why"]) if not nd.is_empty() else "–"), nd.size() == 1 and str(nd[0]["goal"]) == "rennen", str(nd))
	var far: Creature = ctx.creatures[int(_ids(life)[2])]
	far.tech["objects"] = {}
	_check("Fe24 Wer nichts davon sieht, hat keinen Anlass", IronWork.needs(far, ctx, ctx.work).is_empty())
	a.behavior_enabled = true
	var w: WorkChain = null
	for i in int(240.0 / DT2):
		_feed(a)
		a.metabolism.nutrients_g = a.metabolism.nutrient_capacity_g
		life.step(DT2)
		w = ctx.work.active(a)
		if w != null and w.goal == "rennen" and w.step_i >= 3:
			break
	_check("Fe24 Von sich aus: %s, Schritt „%s“" % [w.goal_text if w != null else "–", WorkSystem.op_label(str(w.current_step().get("op", ""))) if w != null else "–"], w != null and w.autonomous and w.goal == "rennen" and w.step_i >= 3, str(a.decision.get("reason", "")))
	# zweites Spiel: ein Stahlbarren liegt da, kein Erz
	var e2 := _forge_place()
	var life2: LifeSimulation = e2["life"]
	var c2: LifeContext = e2["ctx"]
	var s2: Creature = e2["a"]
	var z: Creature = e2["b"]
	for id in c2.material_pieces.keys():
		if (c2.material_pieces[id] as MaterialPiece).material_id == "iron_ore":
			ConstructionSystem.remove_piece(c2, int(id))
	var bar := _iron(life2, 0.07, 0.006, (e2["spot"] as Vector3) + Vector3(0.2, 0, 1.4))
	c2.rebuild_spatial_hash()
	_know_near(c2, s2, 7.0)
	s2.behavior_enabled = true
	z.position = (e2["spot"] as Vector3) + Vector3(2.6, 0, 2.6)
	var w2: WorkChain = null
	var t0 := c2.now()
	for i in int(1500.0 / DT2):
		_feed(s2)
		s2.metabolism.nutrients_g = s2.metabolism.nutrient_capacity_g
		life2.step(DT2)
		var act: WorkChain = c2.work.active(s2)
		if act != null and act.goal == "schmieden":
			w2 = act
		if w2 != null and not w2.is_open():
			break
	_check("Fe24 Aus 70 g Stahl schmiedet es ohne Anstoß in %.0f s: %s" % [c2.now() - t0, str(w2.result.get("ergebnis", "–")) if w2 != null else "–"], w2 != null and w2.autonomous and w2.status == "abgeschlossen" and str(bar.lithic.get("tool", "")) == "messer" and bar.lithic.has("ht"), "\n".join((w2.log.slice(-10) as Array).map(func(x): return str(x).left(200))) if w2 != null else str(s2.decision.get("reason", "")))
	var ks: Array = (s2.tech["procedures"] as Dictionary).keys().filter(func(k): return str(k).split(":")[0] in ["schmieden", "haerten", "anlassen"])
	var zs: Array = (z.tech.get("procedures", {}) as Dictionary).keys().filter(func(k): return str(k).split(":")[0] in ["schmieden", "haerten", "anlassen"])
	_check("Fe24 Eigenes Wissen %s; wer zusieht, kennt %s" % [", ".join(ks), ", ".join(zs)], WorkSystem.knows_procedure(s2, "schmieden:", "erfolgreich") and WorkSystem.knows_procedure(s2, "haerten:", "erfolgreich") and WorkSystem.knows_procedure(z, "schmieden:", "zugesehen") and not WorkSystem.knows_procedure(z, "schmieden:", "versucht"))
	var chron := {}
	for x in c2.chronicle.entries:
		chron[str(x["invention"])] = str(x["leitlinie_id"])
	var want := ["Eisenmesser", "Abschrecken"]
	_check("Fe24 Chronik: %s" % ", ".join(chron.keys()), want.all(func(n): return chron.has(n) and chron[n] != ""), str(chron))


# ── Fe25 ───────────────────────────────────────

func _fe25_god() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var miss: Array = []
	for m in ["iron", "steel", "iron_ore"]:
		if not GodMenu.MATERIALS.has(m) or not m in (ctx.m("god").get("materials", []) as Array) or GodCommands.shapes_of(m).is_empty():
			miss.append(m)
	for m2 in ["iron", "steel", "cast_iron", "bloom", "iron_ore", "iron_oxide"]:
		if not ProceduralKnowledge.MAT_NAME.has(m2):
			miss.append("Name " + m2)
	_check("Fe25 Göttermenü und Namen kennen die neuen Stoffe", miss.is_empty(), str(miss))
	var inl := ctx.interventions.execute({"kind": "build_in", "target_id": a.id, "slot": "brust", "material_id": "steel"})
	var gu := a.plan.guard_on("torso")
	_check("Fe25 Stahlplatte in die Brust eingebaut (D22): %s" % str(inl["message"]).left(90), inl["ok"] and gu != "" and str(a.plan.parts[gu].get("material_id", "")) == "steel", str(a.plan.parts.get(gu, {})).left(200))
	var life2 := _game("lichtung_jahreslauf")
	var c2 := life2.ctx
	var tr := c2.interventions.execute({"kind": "tree_material", "material_id": "iron", "amount_kg": 5.0, "position": (c2.creatures[int(_ids(life2)[0])] as Creature).position})
	_check("Fe25 Der Lebensbaum nimmt Eisen als Vorrat für neue Keime (D23): %s" % str(tr["message"]).left(110), tr["ok"], str(tr["message"]))
