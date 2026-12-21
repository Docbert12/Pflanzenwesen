class_name FermentSystem
extends RefCounted
## Alpha 1.11 (D19 „Gären und Mikroben“): Mikroben als Population ohne Krankheit (Stufe B).
## Ein Gäransatz liegt in einem dichten Gefäß (genähter Hautbeutel oder abgedichteter Korb, ab 1.13 auch Tongefäß):
## Nahrung + Wasser aus dem Gefäß (+ Salz). Darin wachsen Hefen, Milchsäurebakterien, Essigbakterien (nur offen, mit Luft)
## und fremde Mikroben (Verderb). Die Keime kommen von der Oberfläche der Nahrung (Anteil der Masse, nichts aus dem Nichts).
## Wachstum: mu = mu_max · f(T) · S/(K+S) · Hemmung (Alkohol, Säure, Salz) · (1 − X/Xmax); Umsatz nach Stöchiometrie:
##   Hefe:   Glucose → 0,511 Ethanol + 0,489 CO₂ (entweicht)        – Bier (Korn), Wein (Frucht)
##   Milchsäurebakterien: Glucose → Milchsäure                       – Sauerkohl (Blätter), Sauerteig (Korn, wenig Wasser)
##   Essigbakterien: Ethanol + 0,6946 O₂ → 1,3035 Essigsäure + 0,3911 Wasser – Essig (offenes Gefäß)
##   fremde Mikroben: Atmung (Zucker, dann übrige Trockenmasse) → CO₂ + Wasser – Verderb
##   Stärke (Korn, Knolle) wird erst durch Enzyme verzuckert (Keimung/Maische, Temperatur).
## Bilanzen: Nahrungsbilanz (Wasser zu, Salz zu, O₂ zu, Gas ab, Ansätze im Bestand), Wasser der Gefäße (FarmSystem),
## Wärme der Umsetzung an die Umgebung (ThermalSystem.chem_energy_j). Temperatur: Luft am Ort (Klima).
## Wissen: wer eine gegorene Portion isst, kennt die Gärung (tech["ferment"]); einen Ansatz macht nur, wer sie kennt.

const COMP := ["sugar", "starch", "rest", "water", "ethanol", "lactic", "acetic", "salt", "yeast", "lab", "aceto", "spoil"]
const MICROBES := ["yeast", "lab", "aceto", "spoil"]
const PRODUCT_NAMES := {"F011": "Bier", "F012": "Wein", "F013": "Essig", "F014": "Sauerkohl", "F015": "Sauerteig"}

var ctx: LifeContext
var cfg: Dictionary = {}
var batches: Dictionary = {}          # Gefäß-ID → Ansatz {vessel, substrate, foods, c, e, open, t0, by, pos, product}
var book := {"food_in_kg": 0.0, "water_in_kg": 0.0, "salt_in_kg": 0.0, "gas_out_kg": 0.0, "o2_in_kg": 0.0,
	"taken_kg": 0.0, "heat_j": 0.0, "batches": 0, "free_gas_kg": 0.0}
var _acc_h: float = 0.0
var test_temp_c: float = NAN          # nur Prüfungen (Testaufbau): feste Temperatur statt der Luft am Ort; nicht gespeichert


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not batches.is_empty() or int(book["batches"]) > 0 or float(book["free_gas_kg"]) > 0.0


func c(section: String) -> Dictionary:
	return cfg.get(section, {})


## Masse aller Ansätze (für die Nahrungsbilanz).
func food_mass_kg() -> float:
	var s := 0.0
	for k in batches:
		s += batch_mass(batches[k])
	return s


static func batch_mass(b: Dictionary) -> float:
	var s := 0.0
	for k in COMP:
		s += float(b["c"].get(k, 0.0))
	return s


## Substrat-Klasse einer Nahrung ("" = vergärt nicht).
func substrate_of(food_id: String) -> String:
	var subs: Dictionary = c("substrates")
	for k in subs:
		if str(k).begins_with("_"):
			continue
		if food_id in subs[k].get("foods", []):
			return str(k)
	return ""


## Kardinaltemperatur-Modell (CTMI, Rosso 1993): 0 außerhalb (t_min, t_max), 1 bei t_opt.
static func ctmi(t: float, t_min: float, t_opt: float, t_max: float) -> float:
	if t <= t_min or t >= t_max:
		return 0.0
	var num := (t - t_max) * (t - t_min) * (t - t_min)
	var den := (t_opt - t_min) * ((t_opt - t_min) * (t - t_opt) - (t_opt - t_max) * (t_opt + t_min - 2.0 * t))
	return clampf(num / den, 0.0, 1.0) if absf(den) > 1e-9 else 0.0


func _air_c(pos: Vector3) -> float:
	if not is_nan(test_temp_c):
		return test_temp_c
	return float(ctx.climate.air_c(pos)) if ctx.climate != null and ctx.climate.enabled else 18.0


## Bio-Stunden für dt Spielsekunden (wie PreserveSystem: ein Spieltag = 24 Stunden).
func hours(dt: float) -> float:
	return dt / 3600.0 * (24.0 * 3600.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0


# ── Ansatz ───────────────────────────────────────

## Nahrung in ein dichtes Gefäß geben (neuer Ansatz oder dazu). Wasser kommt aus dem Gefäß (FarmSystem.water_in),
## so viel das Rezept je kg braucht und das Gefäß hat; Salz optional (Salzstück, params salt_kg).
func add_food(cr: Creature, vessel_id: int, item_id: int, salt_piece: int = 0, salt_kg: float = 0.0, open: bool = false) -> Dictionary:
	if ctx.farm == null or ctx.farm.capacity_l(vessel_id) <= 0.0:
		return {"ok": false, "message": "kein dichtes Gefäß"}
	var it: FoodItem = ctx.items.get(item_id, null)
	if it == null:
		return {"ok": false, "message": "keine Portion"}
	var sub := substrate_of(it.food_id)
	if sub == "":
		return {"ok": false, "message": "%s gärt nicht" % it.food_id}
	var b: Dictionary = batches.get(vessel_id, {})
	if not b.is_empty() and str(b["substrate"]) != sub:
		return {"ok": false, "message": "im Gefäß gärt schon %s" % str(b["substrate"])}
	var cap: float = ctx.farm.capacity_l(vessel_id)
	var have_l := float(ctx.farm.water_in.get(vessel_id, 0.0))
	var cur := batch_mass(b) if not b.is_empty() else 0.0
	var need_w := it.mass_kg * float(c("water_per_kg").get(sub, 0.0))
	if cur + it.mass_kg + minf(need_w, have_l) > cap * 1.05:
		return {"ok": false, "message": "das Gefäß ist zu klein (%.1f l)" % cap}
	if b.is_empty():
		b = {"vessel": vessel_id, "substrate": sub, "foods": {}, "c": {}, "e": 0.0, "open": open, "t0": ctx.now(), "by": cr.id if cr != null else 0}
		for k in COMP:
			b["c"][k] = 0.0
		book["batches"] = int(book["batches"]) + 1
	var sd: Dictionary = c("substrates")[sub]
	var m := it.mass_kg
	var w := PreserveSystem.food_water(ctx, it.food_id)
	var inoc := 0.0
	for o in MICROBES:
		var x := m * float(sd.get(o, 0.0))
		b["c"][o] = float(b["c"][o]) + x
		inoc += x
	var sugar := m * float(sd.get("sugar", 0.0))
	var starch := m * float(sd.get("starch", 0.0))
	b["c"]["sugar"] = float(b["c"]["sugar"]) + sugar
	b["c"]["starch"] = float(b["c"]["starch"]) + starch
	b["c"]["water"] = float(b["c"]["water"]) + m * w
	b["c"]["rest"] = float(b["c"]["rest"]) + maxf(0.0, m - sugar - starch - m * w - inoc)
	# Bestehende Anteile der Portion (gesalzen, gesäuert, alkoholisch) mitnehmen
	b["c"]["salt"] = float(b["c"]["salt"]) + m * it.salt
	b["c"]["lactic"] = float(b["c"]["lactic"]) + m * it.acid
	b["c"]["ethanol"] = float(b["c"]["ethanol"]) + m * it.alcohol
	b["c"]["rest"] = maxf(0.0, float(b["c"]["rest"]) - m * (it.salt + it.acid + it.alcohol))
	b["e"] = float(b["e"]) + it.energy_j_per_kg * m
	b["foods"][it.food_id] = float(b["foods"].get(it.food_id, 0.0)) + m
	b["pos"] = _vessel_pos(vessel_id)
	if cr != null and cr.carried_item_id == item_id:
		cr.carried_item_id = 0
	it.carrier_id = 0
	FoodStoreSystem.forget_item(ctx, item_id)
	ctx.remove_item(item_id, "in einen Gäransatz")
	book["food_in_kg"] = float(book["food_in_kg"]) + m
	# Wasser aus dem Gefäß
	var wl := minf(need_w, have_l)
	if wl > 1e-9:
		ctx.farm.water_in[vessel_id] = have_l - wl
		if float(ctx.farm.water_in[vessel_id]) <= 1e-9:
			ctx.farm.water_in.erase(vessel_id)
		ctx.farm.book["water_to_ferment_l"] = float(ctx.farm.book.get("water_to_ferment_l", 0.0)) + wl
		b["c"]["water"] = float(b["c"]["water"]) + wl
		ctx.ledger.ferment_water_kg += wl
		book["water_in_kg"] = float(book["water_in_kg"]) + wl
		# gelöstes Salz (Meerwasser) geht anteilig mit
		if ctx.farm.salt_in.has(vessel_id):
			var sk := float(ctx.farm.salt_in[vessel_id]) * wl / maxf(1e-9, have_l)
			ctx.farm.salt_in[vessel_id] = float(ctx.farm.salt_in[vessel_id]) - sk
			if not ctx.farm.water_in.has(vessel_id):
				sk += float(ctx.farm.salt_in[vessel_id])
				ctx.farm.salt_in.erase(vessel_id)
			ctx.farm.book["salt_to_ferment_kg"] = float(ctx.farm.book.get("salt_to_ferment_kg", 0.0)) + sk
			b["c"]["salt"] = float(b["c"]["salt"]) + sk
			ctx.ledger.salt_added_kg += sk
			book["salt_in_kg"] = float(book["salt_in_kg"]) + sk
	# Salz (Stück aus Salz; ganz oder salt_kg davon)
	if salt_piece != 0:
		var r := take_salt(salt_piece, salt_kg)
		if r > 0.0:
			b["c"]["salt"] = float(b["c"]["salt"]) + r
			ctx.ledger.salt_added_kg += r
			book["salt_in_kg"] = float(book["salt_in_kg"]) + r
	b["open"] = bool(b["open"]) or open
	batches[vessel_id] = b
	ctx.publish({"type": "ferment_started", "actor": cr.id if cr != null else 0, "target": vessel_id, "position": b["pos"],
		"consequences": {"substrate": sub, "kg": snappedf(batch_mass(b), 0.001), "water_l": snappedf(wl, 0.001)}, "visibility_m": 5.0})
	return {"ok": true, "message": "%.2f kg %s in den Gäransatz (Gefäß #%d, Wasser %.1f l, zusammen %.2f kg)" % [m, it.food_id, vessel_id, wl, batch_mass(b)]}


## Einsalzen: Salz (Stück, ganz oder kg) auf eine Portion; das Salz wird Teil ihrer Masse (Nahrungsbilanz „Salz“),
## der Salzanteil hemmt den Verderb (FoodItem.preserve_factor). Energie je kg sinkt entsprechend (Salz hat keine).
func salt_food(cr: Creature, item_id: int, salt_piece: int, kg: float = 0.0) -> Dictionary:
	var it: FoodItem = ctx.items.get(item_id, null)
	if it == null:
		return {"ok": false, "message": "keine Portion"}
	var want := kg if kg > 0.0 else it.mass_kg * float(cfg.get("salt_per_kg_food", 0.1))
	var got := take_salt(salt_piece, want)
	if got <= 0.0:
		return {"ok": false, "message": "kein Salz"}
	var m0 := it.mass_kg
	var e := it.energy_j_per_kg * m0
	var n := it.nutrients_g_per_kg * m0
	var salt0 := it.salt * m0
	it.mass_kg = m0 + got
	it.energy_j_per_kg = e / it.mass_kg
	it.nutrients_g_per_kg = n / it.mass_kg
	it.salt = (salt0 + got) / it.mass_kg
	it.acid = it.acid * m0 / it.mass_kg
	it.alcohol = it.alcohol * m0 / it.mass_kg
	ctx.ledger.salt_added_kg += got
	book["salted_kg"] = float(book.get("salted_kg", 0.0)) + got
	ctx.publish({"type": "food_salted", "actor": cr.id if cr != null else 0, "target": item_id, "position": it.position,
		"consequences": {"food": it.food_id, "salt_kg": snappedf(got, 0.0001), "salt_frac": snappedf(it.salt, 0.0001)}, "visibility_m": 3.0})
	return {"ok": true, "message": "%s mit %.0f g Salz eingesalzen (%.1f %% Salz)" % [it.food_id, got * 1000.0, it.salt * 100.0]}


## Salz von einem Salzstück nehmen (Masse sinkt, Wärme anteilig in die Umgebung); Rückgabe: genommene kg.
func take_salt(piece_id: int, kg: float) -> float:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or mp.material_id != "salt":
		return 0.0
	var take := mp.mass_kg if kg <= 0.0 or kg >= mp.mass_kg - 1e-6 else kg
	if take >= mp.mass_kg - 1e-6:
		ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j
		mp.thermal_energy_j = 0.0
		ConstructionSystem.remove_piece(ctx, piece_id)
	else:
		var e := mp.thermal_energy_j * take / mp.mass_kg
		mp.thermal_energy_j -= e
		ctx.sim.thermal.environment_energy_j += e
		mp.mass_kg -= take
	return take


func _vessel_pos(vid: int) -> Vector3:
	var p = ctx.position_of(ConstructionSystem.top_id(ctx, vid)) if ctx.assemblies.has(vid) or ctx.material_pieces.has(vid) else null
	if p == null:
		p = ctx.position_of(vid)
	return p if p is Vector3 else Vector3.ZERO


## Gefäß öffnen oder schließen (Luft für Essigbakterien; fremde Mikroben wachsen offen schneller).
func set_open(vessel_id: int, open: bool) -> bool:
	if not batches.has(vessel_id):
		return false
	batches[vessel_id]["open"] = open
	return true


# ── Zeitschritt ──────────────────────────────────

## Ein Schritt über dt Spielsekunden (vom Modul je Spielminute).
func step(dt: float) -> Dictionary:
	var out := {"batches": batches.size(), "free": 0}
	var h_total := hours(dt)
	free_step(h_total, out)
	if batches.is_empty():
		return out
	var sh := maxf(0.05, float(cfg.get("step_h", 0.5)))
	var n := maxi(1, ceili(h_total / sh))
	var h := h_total / float(n)
	for vid in SaveManager.sorted_keys(batches):
		var b: Dictionary = batches[vid]
		if ctx.farm == null or ctx.farm.capacity_l(int(vid)) <= 0.0:
			_spill(int(vid), "Gefäß nicht mehr dicht")
			continue
		b["pos"] = _vessel_pos(int(vid))
		var t_c := _air_c(b["pos"])
		for _i in n:
			_kinetics(b, h, t_c)
		var prod := product_of(b)
		if str(prod["food_id"]) != str(b.get("product", "")):
			b["product"] = prod["food_id"]
			ctx.publish({"type": "ferment_product", "actor": int(b.get("by", 0)), "target": int(vid), "position": b["pos"],
				"consequences": {"product": prod["food_id"], "name": prod["name"], "alcohol": snappedf(prod["alcohol"], 0.0001),
				"acid": snappedf(prod["acid"], 0.0001)}, "visibility_m": 3.0})
	return out


func _kinetics(b: Dictionary, h: float, t_c: float) -> void:
	var cc: Dictionary = b["c"]
	var mc: Dictionary = c("microbes")
	var total := batch_mass(b)
	if total <= 1e-9:
		return
	var liquid := float(cc["water"]) + float(cc["sugar"]) + float(cc["ethanol"]) + float(cc["lactic"]) + float(cc["acetic"]) + float(cc["salt"])
	var wfrac := float(cc["water"]) / total
	var eth := float(cc["ethanol"]) / maxf(1e-9, liquid)
	var acid := (float(cc["lactic"]) + float(cc["acetic"])) / maxf(1e-9, liquid)
	var salt := float(cc["salt"]) / maxf(1e-9, liquid)
	var xmax := float(cfg.get("biomass_max", 0.02)) * total
	var xsum := 0.0
	for o in MICROBES:
		xsum += float(cc[o])
	var ent: Dictionary = c("enthalpy_j_per_kg")
	var ret: Dictionary = c("energy_retention")
	var heat := 0.0
	# Verzuckerung der Stärke (Enzyme des Korns)
	var am: Dictionary = c("amylase")
	if float(cc["starch"]) > 1e-12 and wfrac >= float(am.get("min_water", 0.4)):
		var ds := float(cc["starch"]) * (1.0 - exp(-float(am.get("rate_per_h", 0.004)) * ctmi(t_c, float(am.get("t_min", 2.0)), float(am.get("t_opt", 60.0)), float(am.get("t_max", 78.0))) * h))
		var dw := minf(ds * 0.111, float(cc["water"]))          # Hydrolyse bindet Wasser (C₆H₁₀O₅ + H₂O → C₆H₁₂O₆)
		ds = dw / 0.111 if ds * 0.111 > dw else ds
		cc["starch"] = float(cc["starch"]) - ds
		cc["water"] = float(cc["water"]) - dw
		cc["sugar"] = float(cc["sugar"]) + ds + dw
		b["e"] = float(b["e"]) - (1.0 - float(ret.get("amylase", 0.99))) * _e_per_kg(b, "starch") * ds
	if wfrac < float(cfg.get("min_water", 0.55)):
		return
	var sugar_c := float(cc["sugar"]) / maxf(1e-9, liquid)
	for o in MICROBES:
		var m: Dictionary = mc.get(o, {})
		var x := float(cc[o])
		if x <= 0.0:
			continue
		var subst := "ethanol" if o == "aceto" else "sugar"
		if bool(m.get("needs_air", false)) and not bool(b.get("open", false)):
			cc[o] = x * exp(-float(m.get("death", 0.002)) * h)
			cc["rest"] = float(cc["rest"]) + x - float(cc[o])
			continue
		var s_c := (eth if o == "aceto" else sugar_c)
		var avail := float(cc[subst])
		if o == "spoil" and avail <= 1e-9:
			subst = "rest"
			avail = float(cc["rest"])
			s_c = avail / total
		var inhib := maxf(0.0, 1.0 - eth / float(m.get("ethanol_stop", 0.1))) * maxf(0.0, 1.0 - acid / float(m.get("acid_stop", 0.05))) * maxf(0.0, 1.0 - salt / float(m.get("salt_stop", 0.1)))
		if o == "aceto":
			inhib = maxf(0.0, 1.0 - acid / float(m.get("acid_stop", 0.08))) * maxf(0.0, 1.0 - salt / float(m.get("salt_stop", 0.06))) * (1.0 if eth < float(m.get("ethanol_stop", 0.14)) else 0.0)
		if o == "spoil" and not bool(b.get("open", false)):
			inhib *= float(m.get("sealed_factor", 0.3))
		var mu := float(m.get("mu_max", 0.2)) * ctmi(t_c, float(m.get("t_min", 5.0)), float(m.get("t_opt", 30.0)), float(m.get("t_max", 42.0))) * s_c / (float(m.get("k_s", 0.01)) + s_c) * inhib
		var dx := x * (exp(mu * h) - 1.0) * maxf(0.0, 1.0 - xsum / maxf(1e-12, xmax))
		var y := maxf(0.01, float(m.get("yield", 0.08)))
		var u := minf(dx / y, avail)
		dx = u * y
		var dead := x * (1.0 - exp(-float(m.get("death", 0.002)) * h))
		cc[o] = x + dx - dead
		cc["rest"] = float(cc["rest"]) + dead
		xsum += dx - dead
		if u <= 0.0:
			continue
		var e_sub := _e_per_kg(b, subst) * u
		cc[subst] = float(cc[subst]) - u
		var conv := u * (1.0 - y)
		match o:
			"yeast":
				cc["ethanol"] = float(cc["ethanol"]) + 0.511 * conv
				_gas(b, 0.489 * conv)
			"lab":
				cc["lactic"] = float(cc["lactic"]) + conv
			"aceto":
				var o2 := 0.6946 * conv              # C₂H₅OH (46,07) + O₂ (32,00) → CH₃COOH (60,05) + H₂O (18,02)
				cc["acetic"] = float(cc["acetic"]) + 1.3035 * conv
				cc["water"] = float(cc["water"]) + 0.3911 * conv
				_o2(b, o2)
			"spoil":
				# Atmung: C₆H₁₂O₆ + 6 O₂ → 6 CO₂ + 6 H₂O: je kg 1,0657 O₂ zu, 1,4657 CO₂ ab, 0,6 Wasser (übrige Trockenmasse gleich gerechnet)
				_o2(b, 1.0657 * conv)
				_gas(b, 1.4657 * conv)
				cc["water"] = float(cc["water"]) + 0.6 * conv
		# Nahrungsenergie: Anteil (1 − Rückhalt) des umgesetzten Substrats geht verloren; Biomasse behält ihren Anteil
		b["e"] = maxf(0.0, float(b["e"]) - (1.0 - float(ret.get(o, 0.97))) * e_sub * (1.0 - y))
		heat += float(ent.get(o, 0.0)) * conv
	if heat > 0.0:
		ctx.sim.thermal.environment_energy_j += heat
		ctx.sim.thermal.chem_energy_j += heat
		book["heat_j"] = float(book["heat_j"]) + heat


## Nahrungsenergie je kg eines Bestandteils (Spielskala): Anteil am Brennwert der Bestandteile.
func _e_per_kg(b: Dictionary, comp: String) -> float:
	var cc: Dictionary = b["c"]
	var kj := {"sugar": 15.6, "starch": 17.5, "rest": float(cfg.get("rest_kj_per_g", 10.0)), "ethanol": 29.7, "lactic": 15.1, "acetic": 14.5,
		"yeast": 20.0, "lab": 20.0, "aceto": 20.0, "spoil": 20.0}
	var tot := 0.0
	for k in kj:
		tot += float(cc.get(k, 0.0)) * float(kj[k])
	if tot <= 1e-12:
		return 0.0
	return float(b["e"]) * float(kj.get(comp, 0.0)) / tot


func _gas(b: Dictionary, kg: float) -> void:
	if kg <= 0.0:
		return
	ctx.ledger.ferment_gas_kg += kg
	book["gas_out_kg"] = float(book["gas_out_kg"]) + kg
	b["gas_kg"] = float(b.get("gas_kg", 0.0)) + kg


func _o2(b: Dictionary, kg: float) -> void:
	if kg <= 0.0:
		return
	ctx.ledger.ferment_o2_kg += kg
	book["o2_in_kg"] = float(book["o2_in_kg"]) + kg
	b["o2_kg"] = float(b.get("o2_kg", 0.0)) + kg


## Natürlicher Anlass: reife Früchte, die liegen, gären an der Schale (bis free_max Alkohol); kein Gefäß nötig.
func free_step(h: float, out: Dictionary) -> void:
	var fc: Dictionary = c("free")
	var fmax := float(fc.get("free_max", 0.03))
	var rate := float(fc.get("rate_per_h", 0.004))
	var ym: Dictionary = c("microbes").get("yeast", {})
	var subs: Dictionary = c("substrates").get("frucht", {})
	var foods: Array = subs.get("foods", [])
	if foods.is_empty() or rate <= 0.0:
		return
	for iid in SaveManager.sorted_keys(ctx.items):
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0 or not it.food_id in foods or it.alcohol >= fmax or it.dried > 0.3:
			continue
		var t_c := _air_c(it.position)
		if t_c < float(fc.get("t_min", 8.0)):
			continue
		var f := ctmi(t_c, float(ym.get("t_min", 2.0)), float(ym.get("t_opt", 30.0)), float(ym.get("t_max", 42.0)))
		var d_alc := rate * f * h
		if d_alc <= 0.0 or it.alcohol >= fmax:
			continue
		# Zucker → Ethanol + CO₂ (0,511 + 0,489); übriger Zucker = Anfangsanteil − schon vergorener
		var s0 := float(subs.get("sugar", 0.1))
		var sugar_left := maxf(0.0, it.mass_kg * s0 - it.alcohol * it.mass_kg / 0.511)
		# so viel Zucker, dass der Alkoholanteil nach dem Gasverlust höchstens free_max ist
		var s_cap := maxf(0.0, (fmax - it.alcohol) * it.mass_kg / (0.511 + 0.489 * fmax))
		var sugar_kg := minf(minf(d_alc * it.mass_kg / 0.511, sugar_left), s_cap)
		if sugar_kg <= 1e-12:
			continue
		var gas := 0.489 * sugar_kg
		var e_tot := it.energy_j_per_kg * it.mass_kg
		var dm_rest := maxf(0.0, 1.0 - s0 - PreserveSystem.food_water(ctx, it.food_id))
		var e_per_sugar := e_tot * 15.6 / maxf(1e-9, it.mass_kg * (s0 * 15.6 + dm_rest * float(cfg.get("rest_kj_per_g", 10.0))))
		var alc_kg := it.alcohol * it.mass_kg + 0.511 * sugar_kg
		e_tot -= (1.0 - float(c("energy_retention").get("yeast", 0.973))) * e_per_sugar * sugar_kg
		it.mass_kg -= gas
		it.energy_j_per_kg = e_tot / it.mass_kg
		it.nutrients_g_per_kg *= (it.mass_kg + gas) / it.mass_kg
		it.alcohol = alc_kg / it.mass_kg
		ctx.ledger.ferment_gas_kg += gas
		book["free_gas_kg"] = float(book["free_gas_kg"]) + gas
		var q := float(c("enthalpy_j_per_kg").get("yeast", 500000.0)) * sugar_kg
		ctx.sim.thermal.environment_energy_j += q
		ctx.sim.thermal.chem_energy_j += q
		book["heat_j"] = float(book["heat_j"]) + q
		out["free"] = int(out.get("free", 0)) + 1


# ── Produkt ──────────────────────────────────────

## Einordnung nach Masseanteilen: Essig, Bier/Wein, Sauerkohl/Sauerteig, verdorben oder Gärgut.
func product_of(b: Dictionary) -> Dictionary:
	var cc: Dictionary = b["c"]
	var total := maxf(1e-9, batch_mass(b))
	var pc: Dictionary = c("products")
	var alc := float(cc["ethanol"]) / total
	var acid := (float(cc["lactic"]) + float(cc["acetic"])) / total
	var vin := float(cc["acetic"]) / total
	var spoil := float(cc["spoil"]) / total
	var sub := str(b["substrate"])
	var fid := ""
	var sour := float(cc["lactic"]) / total >= float(pc.get("sour_min", 0.006))
	var solids := total - float(cc["water"]) - float(cc["salt"])
	var dough := sub == "korn" and float(cc["water"]) <= float(pc.get("dough_max_water", 1.6)) * solids
	if spoil >= float(pc.get("spoiled_min", 0.003)) and spoil > float(cc["yeast"]) / total and spoil > float(cc["lab"]) / total:
		fid = "verdorben"
	elif vin >= float(pc.get("vinegar_min", 0.02)):
		fid = "F013"
	elif dough and sour:
		fid = "F015"                     # Teig mit Milchsäure (und etwas Alkohol) – Sauerteig
	elif alc >= float(pc.get("alcohol_min", 0.02)):
		fid = "F011" if sub in ["korn", "knolle"] else "F012"
	elif sour and sub in ["blatt", "knolle"]:
		fid = "F014"
	return {"food_id": fid, "name": PRODUCT_NAMES.get(fid, "verdorben" if fid == "verdorben" else "Gärgut"), "alcohol": alc, "acid": acid}


## Eine Portion aus dem Ansatz nehmen (Masse anteilig aus allen Bestandteilen). Rückgabe mit item_id.
func take(cr: Creature, vessel_id: int, kg: float = -1.0) -> Dictionary:
	var b: Dictionary = batches.get(vessel_id, {})
	if b.is_empty():
		return {"ok": false, "message": "kein Gäransatz im Gefäß"}
	var total := batch_mass(b)
	if kg <= 0.0:
		kg = float(cfg.get("take_kg", 0.3))
	kg = minf(kg, total)
	if kg <= 1e-6:
		return {"ok": false, "message": "leer"}
	var prod := product_of(b)
	var f := kg / total
	var cc: Dictionary = b["c"]
	var part := {}
	for k in COMP:
		part[k] = float(cc[k]) * f
		cc[k] = float(cc[k]) - float(part[k])
	var e := float(b["e"]) * f
	b["e"] = float(b["e"]) - e
	var fid := str(prod["food_id"])
	if fid == "" or fid == "verdorben":
		fid = str(_main_food(b))
	var w := float(part["water"]) / kg
	var props := {"food_id": fid, "kind": "gaergut", "energy_j_per_kg": e / kg, "nutrients_g_per_kg": 1000.0 * (1.0 - w) * 0.1}
	var pos: Vector3 = cr.position if cr != null else b.get("pos", Vector3.ZERO)
	var it: FoodItem = ctx.create_item(props, kg, cr.id if cr != null else 0, pos, 0)
	it.salt = float(part["salt"]) / kg
	it.acid = (float(part["lactic"]) + float(part["acetic"])) / kg
	it.alcohol = float(part["ethanol"]) / kg
	if cr != null:
		cr.carried_item_id = it.id
	book["taken_kg"] = float(book["taken_kg"]) + kg
	if batch_mass(b) <= 1e-6:
		_close(vessel_id)
	ctx.publish({"type": "ferment_taken", "actor": cr.id if cr != null else 0, "target": vessel_id, "position": pos,
		"consequences": {"product": fid, "kg": snappedf(kg, 0.0001), "alcohol": snappedf(it.alcohol, 0.0001), "acid": snappedf(it.acid, 0.0001), "spoiled": str(prod["food_id"]) == "verdorben"}, "visibility_m": 3.0})
	return {"ok": true, "item_id": it.id, "product": fid, "name": PRODUCT_NAMES.get(fid, fid), "spoiled": str(prod["food_id"]) == "verdorben",
		"message": "%.2f kg %s aus dem Gefäß #%d genommen (Alkohol %.1f %%, Säure %.2f %%)" % [kg, PRODUCT_NAMES.get(fid, fid), vessel_id, it.alcohol * 100.0, it.acid * 100.0]}


func _main_food(b: Dictionary) -> String:
	var best := ""
	var bk := -1.0
	for k in SaveManager.sorted_keys(b["foods"]):
		if float(b["foods"][k]) > bk:
			bk = float(b["foods"][k])
			best = str(k)
	return best


func _close(vessel_id: int) -> void:
	var b: Dictionary = batches.get(vessel_id, {})
	if b.is_empty():
		return
	var rest := batch_mass(b)
	if rest > 1e-9:
		# Reste (Rundung) als verdorben verbucht
		ctx.ledger.spoiled_kg += rest
	batches.erase(vessel_id)


## Gefäß undicht oder entfernt: der Ansatz läuft aus (als verdorben gebucht, Wasser dabei).
func _spill(vessel_id: int, why: String) -> void:
	var b: Dictionary = batches.get(vessel_id, {})
	if b.is_empty():
		return
	ctx.ledger.spoiled_kg += batch_mass(b)
	ctx.log_event("ferment_spilled", [vessel_id], {"kg": batch_mass(b), "reason": why})
	batches.erase(vessel_id)


# ── Wissen ───────────────────────────────────────

## Nach dem Essen einer Portion: gegorene Nahrung (Alkohol oder Säure aus Gärung) lehrt die Gärung (tech["ferment"]).
func on_eaten(cr: Creature, it_props: Dictionary, alcohol: float, acid: float) -> void:
	if alcohol < 0.005 and acid < 0.003:
		return
	var know: Dictionary = cr.tech.get("ferment", {})
	var first := know.is_empty()
	know["tasted"] = int(know.get("tasted", 0)) + 1
	if alcohol >= 0.005:
		know["alcohol"] = true
	if acid >= 0.003:
		know["sour"] = true
	cr.tech["ferment"] = know
	if first:
		ctx.publish({"type": "ferment_tasted", "actor": cr.id, "target": 0, "position": cr.position,
			"consequences": {"food": str(it_props.get("food_id", "")), "alcohol": snappedf(alcohol, 0.0001), "acid": snappedf(acid, 0.0001)}, "visibility_m": 3.0})


static func knows(cr: Creature) -> bool:
	return not (cr.tech.get("ferment", {}) as Dictionary).is_empty()


# ── Prüfung und Spielstand ───────────────────────

func audit() -> Array:
	var p: Array = []
	for vid in batches:
		var b: Dictionary = batches[vid]
		for k in COMP:
			if float(b["c"].get(k, 0.0)) < -1e-9:
				p.append("Gäransatz #%d: %s negativ (%.6f)" % [int(vid), k, float(b["c"][k])])
		if float(b["e"]) < -1e-6:
			p.append("Gäransatz #%d: Energie negativ" % int(vid))
	return p


func to_dict() -> Dictionary:
	var bs := {}
	for k in SaveManager.sorted_keys(batches):
		var b: Dictionary = (batches[k] as Dictionary).duplicate(true)
		var pos: Vector3 = b.get("pos", Vector3.ZERO)
		b["pos"] = [pos.x, pos.y, pos.z]
		bs[str(k)] = b
	return {"batches": bs, "book": book.duplicate(true)}


func from_dict(d: Dictionary) -> Array:
	batches.clear()
	var errs: Array = []
	for k in d.get("batches", {}):
		var b: Dictionary = (d["batches"][k] as Dictionary).duplicate(true)
		var p: Array = b.get("pos", [0, 0, 0])
		b["pos"] = Vector3(p[0], p[1], p[2])
		b["vessel"] = int(b["vessel"])
		b["by"] = int(b.get("by", 0))
		for ck in COMP:
			b["c"][ck] = float(b["c"].get(ck, 0.0))
		b["e"] = float(b["e"])
		batches[int(k)] = b
	for k in d.get("book", {}):
		book[k] = d["book"][k]
	book["batches"] = int(book["batches"])
	return errs
