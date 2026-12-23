class_name OreSystem
extends RefCounted
## Alpha 1.15 (Plan V1, V5–V7): Erze als Stücke mit Zusammensetzung und ihre Aufbereitung.
## lithic["ore"] = {"m": Erzart, "min": Mineral, "ox": Oxid, "met": schon reduziertes Metall, "gan": taubes Gestein} –
## Massenanteile, Summe 1. lithic["grain_mm"] = Korngröße. Teilen ändert die Anteile nicht (MaterialPiece.copy_substance).
## Zerkleinern (Arbeit nach dem Bondschen Gesetz), Waschen (Trennkriterium aus den Dichten, Verlust), Rösten bzw. Glühen
## (Mineral → Oxid, Gase und Reaktionswärme gebucht). Werte: data/config/metallurgy.json → ores, dressing.

const KEYS := ["min", "ox", "met", "gan"]


static func ores() -> Dictionary:
	return AlloySystem.section("ores")


static func ocfg(kind: String) -> Dictionary:
	var o = ores().get(kind, {})
	return o if typeof(o) == TYPE_DICTIONARY else {}


static func dcfg() -> Dictionary:
	return AlloySystem.section("dressing")


static func is_ore(mp: MaterialPiece) -> bool:
	return mp != null and mp.lithic.has("ore") and mp.material_id != "slag"


static func is_slag(mp: MaterialPiece) -> bool:
	return mp != null and mp.material_id == "slag" and mp.lithic.has("ore")


static func kind_of(mp: MaterialPiece) -> String:
	return str((mp.lithic.get("ore", {}) as Dictionary).get("m", "")) if mp != null else ""


static func frac(mp: MaterialPiece, k: String) -> float:
	return float((mp.lithic.get("ore", {}) as Dictionary).get(k, 0.0))


static func hours(ctx: LifeContext, dt: float) -> float:
	return dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0


static func bk(ctx: LifeContext, k: String, v: float) -> void:
	if ctx.metallurgy != null:
		ctx.metallurgy.book[k] = float(ctx.metallurgy.book.get(k, 0.0)) + v


## Macht aus einem Stück ein Erz der Art kind mit dem Mineralanteil grade (Rest taubes Gestein).
static func set_ore(mp: MaterialPiece, kind: String, grade: float) -> void:
	var oc := ocfg(kind)
	if oc.is_empty():
		return
	var g := clampf(grade, 0.0, 1.0)
	var direct := not oc.has("calc")   # das Mineral ist schon das Oxid (Zinnstein)
	mp.lithic["ore"] = {"m": kind, "min": 0.0 if direct else snappedf(g, 1e-6), "ox": snappedf(g, 1e-6) if direct else 0.0, "met": 0.0, "gan": 1.0 - snappedf(g, 1e-6)}
	mp.lithic["grain_mm"] = float(oc.get("grain_mm", 50.0))


## Stück ohne eigene Angaben (Göttermenü, Tests): Erz mit mittlerem Mineralanteil, Legierung mit der Zusammensetzung der
## Grunddatei. Andere Stoffe bleiben unberührt.
static func default_substance(ctx: LifeContext, mp: MaterialPiece) -> void:
	if mp.lithic.has("ore") or mp.lithic.has("alloy"):
		return
	if not AlloySystem.alloy_cfg(mp.material_id).is_empty():
		var t := mp.temperature_k()
		var lf := mp.liquid_fraction()
		mp.lithic["alloy"] = AlloySystem._norm(AlloySystem.comp_of(mp))
		AlloySystem.bind(mp, ctx.sim.materials)
		mp.thermal_energy_j = mp.mass_kg * mp.material().enthalpy_from_temperature(t, lf)
		return
	for kind in ores():
		var oc := ocfg(str(kind))
		if oc.is_empty() or (str(oc["material"]) != mp.material_id and str(oc["oxide_material"]) != mp.material_id):
			continue
		var r: Array = oc.get("grade", [0.5, 0.5])
		set_ore(mp, str(kind), 0.5 * (float(r[0]) + float(r[1])))
		if str(oc["material"]) != mp.material_id:   # geröstetes Erz
			var o: Dictionary = mp.lithic["ore"]
			o["ox"] = float(o["ox"]) + float(o["min"])
			o["min"] = 0.0
		return


## Mineralanteil eines Fundes: reine Funktion der Zelle.
static func grade_at(kind: String, seed: int, cell: Vector3i) -> float:
	var r: Array = ocfg(kind).get("grade", [0.5, 0.5])
	return lerpf(float(r[0]), float(r[1]), GeologyModel.mix01(seed, cell.x, cell.y, cell.z, 431))


## Funde aus Spielständen vor Alpha 1.15 lagen als Erzgestein vor (Modellmaterial): gleiche Masse und Temperatur, jetzt eigenes
## Material mit Mineralanteil (aus der Stück-ID bestimmt, kein Zufall). Der Unterschied der Wärmeinhalte geht an die Umgebung.
static func upgrade_find(ctx: LifeContext, mp: MaterialPiece) -> bool:
	if mp.material_id != "ore_rock" or not mp.origin.begins_with("find:"):
		return false
	var kind := mp.origin.substr(5)
	var info: Dictionary = GeologyModel.find_kinds().get(kind, {})
	var mat := ctx.sim.materials.get_material(str(info.get("model_material", "")))
	if mat == null or mat.id == "ore_rock":
		return false
	var t := mp.temperature_k()
	var e_old := mp.thermal_energy_j
	mp.bind_material(mat)
	mp.material_id = mat.id
	mp.thermal_energy_j = mp.mass_kg * mat.enthalpy_from_temperature(t, 0.0)
	ctx.sim.thermal.environment_energy_j += e_old - mp.thermal_energy_j
	if info.has("ore"):
		var r: Array = ocfg(str(info["ore"])).get("grade", [0.5, 0.5])
		set_ore(mp, str(info["ore"]), lerpf(float(r[0]), float(r[1]), GeologyModel.mix01(ctx.world.world_seed if ctx.world != null else 1, mp.id, 0, 0, 431)))
	mp.label = str(info.get("name", mp.label))
	mp.rescale_to_mass()
	return true


## Anteil des Minerals, der frei vom tauben Gestein liegt.
static func liberated(mp: MaterialPiece) -> float:
	return 1.0 / (1.0 + float(mp.lithic.get("grain_mm", 50.0)) / float(dcfg().get("lib_mm", 2.0)))


# ── Zerkleinern ──────────────────────────────────

## Arbeit [J], um das Stück von seiner Korngröße auf to_mm zu bringen.
static func crush_work_j(mp: MaterialPiece, to_mm: float) -> float:
	var k1 := float(mp.lithic.get("grain_mm", 50.0))
	if to_mm >= k1:
		return 0.0
	return mp.mass_kg * float(dcfg().get("crush_j", 600.0)) * (1.0 / sqrt(maxf(0.01, to_mm)) - 1.0 / sqrt(k1))


## Ein Schlag mit work_j wirksamer Arbeit: die Korngröße sinkt entsprechend. Schlacke gibt dabei ihre Metallkörner frei.
static func crush(ctx: LifeContext, mp: MaterialPiece, work_j: float) -> Dictionary:
	if not is_ore(mp) and not is_slag(mp):
		return {"ok": false, "message": "kein Erz und keine Schlacke"}
	if mp.liquid_fraction() > 0.0:
		return {"ok": false, "message": "flüssig"}
	var k1 := float(mp.lithic.get("grain_mm", 50.0))
	var kmin := float(dcfg().get("min_grain_mm", 0.3))
	var inv := 1.0 / sqrt(k1) + maxf(0.0, work_j) / (mp.mass_kg * float(dcfg().get("crush_j", 600.0)))
	var k2 := maxf(kmin, 1.0 / (inv * inv))
	mp.lithic["grain_mm"] = snappedf(k2, 1e-4)
	bk(ctx, "crush_j", work_j)
	mp.visual_version += 1
	return {"ok": true, "grain_mm": k2, "done": k2 <= kmin + 1e-6, "message": "Korn %.1f mm" % k2}


## Metallkörner aus zerkleinerter Schlacke lesen: ein neues Metallstück, die Schlacke behält den Rest.
static func pick_prills(ctx: LifeContext, cr: Creature, slag: MaterialPiece) -> Dictionary:
	if not is_slag(slag):
		return {"ok": false, "message": "keine Schlacke"}
	var met := frac(slag, "met") * slag.mass_kg
	var lam := liberated(slag)
	var kg := met * lam * float(dcfg().get("prill_yield", 0.9))
	if kg < 1e-4:
		return {"ok": false, "message": "keine Metallkörner zu finden (%.1f g eingeschlossen, Korn %.1f mm)" % [met * 1000.0, float(slag.lithic.get("grain_mm", 50.0))]}
	var el := str(ocfg(kind_of(slag)).get("metal", ""))
	var mat_id := str((AlloySystem.section("elements").get(el, {}) as Dictionary).get("material", ""))
	var mat := ctx.sim.materials.get_material(mat_id)
	if mat == null:
		return {"ok": false, "message": "kein Metall"}
	var t := slag.temperature_k()
	var o: Dictionary = slag.lithic["ore"]
	var m_old := slag.mass_kg
	var e_old := slag.thermal_energy_j
	var masses := {}
	for k in KEYS:
		masses[k] = float(o.get(k, 0.0)) * m_old
	masses["met"] = float(masses["met"]) - kg
	slag.mass_kg = m_old - kg
	slag.thermal_energy_j = e_old * slag.mass_kg / m_old
	for k2 in KEYS:
		o[k2] = float(masses[k2]) / slag.mass_kg
	var p := new_metal(ctx, mat_id, kg, t, (cr.position if cr != null else slag.position) + Vector3(0.1, 0.0, 0.1), "%skörner aus Schlacke" % mat.display_name, "schlacke:#%d" % slag.id)
	ctx.sim.thermal.environment_energy_j += e_old - slag.thermal_energy_j - p.thermal_energy_j
	slag.rescale_to_mass()
	bk(ctx, "prills_kg", kg)
	return {"ok": true, "id": p.id, "kg": kg, "message": "%.1f g %s aus der Schlacke gelesen" % [kg * 1000.0, mat.display_name]}


## Neues loses Metallstück (Klumpen) mit Masse und Temperatur.
static func new_metal(ctx: LifeContext, mat_id: String, kg: float, t_k: float, pos: Vector3, label: String, origin: String, liquid: float = 0.0) -> MaterialPiece:
	var mat := ctx.sim.materials.get_material(mat_id)
	var p := MaterialPiece.new()
	p.bind_material(mat)
	p.material_id = mat_id
	p.mass_kg = kg
	p.thermal_energy_j = kg * mat.enthalpy_from_temperature(minf(t_k, mat.valid_max_k), liquid)
	p.shape = "lump"
	p.dims_m = Vector3(0.03, 0.03, 0.03)
	p.position = pos
	p.label = label
	p.origin = origin
	p.rescale_to_mass()
	ConstructionSystem.add_piece(ctx, p)
	return p


# ── Waschen ──────────────────────────────────────

## Trennkriterium (ρ_Mineral − ρ_Wasser)/(ρ_Gestein − ρ_Wasser): über 2,5 leicht, unter 1,25 kaum zu trennen.
static func criterion(mp: MaterialPiece) -> float:
	var rho := float(ocfg(kind_of(mp)).get("density", 3000.0))
	return (rho - 1000.0) / maxf(1.0, float(dcfg().get("gangue_density", 2650.0)) - 1000.0)


## Ein Waschgang: leichtes taubes Gestein schwemmt fort, etwas Mineral geht verloren.
static func wash(ctx: LifeContext, mp: MaterialPiece) -> Dictionary:
	if not is_ore(mp):
		return {"ok": false, "message": "kein Erz"}
	var c := dcfg()
	var lam := liberated(mp)
	var cc := criterion(mp)
	var g_out := lam * float(c.get("wash_gangue", 0.75)) * clampf((cc - 1.0) / float(c.get("wash_cc_span", 1.5)), 0.0, 1.0)
	var m_out := lam * float(c.get("wash_loss", 0.12)) / maxf(0.5, cc)
	leave_earth(ctx, mp)
	var o: Dictionary = mp.lithic["ore"]
	var m := mp.mass_kg
	var parts := {}
	var lost := 0.0
	for k in KEYS:
		var kg := float(o.get(k, 0.0)) * m
		var out := kg * (g_out if k == "gan" else m_out)
		parts[k] = kg - out
		lost += out
	if m - lost < 1e-4:
		return {"ok": false, "message": "nichts mehr übrig"}
	ClaySystem.set_mass(ctx, mp, m - lost)
	for k2 in KEYS:
		o[k2] = float(parts[k2]) / mp.mass_kg
	mp.rescale_to_mass()
	mp.visual_version += 1
	bk(ctx, "tailings_kg", lost)
	return {"ok": true, "lost_kg": lost, "grade": 1.0 - frac(mp, "gan"), "message": "gewaschen: %.0f %% Mineral, %.3f kg (%.3f kg fortgeschwemmt)" % [(1.0 - frac(mp, "gan")) * 100.0, mp.mass_kg, lost]}


## Ein Fund bzw. Schüttgut wird verarbeitet: verlässt die Erdbilanz als „verarbeitet“ (wie Ton und Kalk).
static func leave_earth(ctx: LifeContext, mp: MaterialPiece) -> void:
	if (mp.origin == "schuettgut" or mp.origin.begins_with("find:")) and ctx.earthworks != null:
		ctx.earthworks.totals["kg_worked"] = float(ctx.earthworks.totals.get("kg_worked", 0.0)) + mp.mass_kg
		mp.origin = "erz:%s" % mp.origin


# ── Rösten und Glühen ────────────────────────────

## Mineral → Oxid nach der eigenen Temperatur. Endotherm: das Stück gibt die Reaktionswärme her (nie unter die
## Zerfallstemperatur); exotherm (Bleiglanz): es heizt sich auf. Gase entweichen, Sauerstoff kommt dazu – alles gebucht.
static func calcine_step(ctx: LifeContext, mp: MaterialPiece, dt: float) -> void:
	var oc := ocfg(kind_of(mp))
	var cc: Dictionary = oc.get("calc", {})
	var fmin := frac(mp, "min")
	if cc.is_empty() or fmin <= 1e-9:
		return
	var t := mp.temperature_k()
	var tk := float(cc["t_k"])
	if t < tk:
		return
	if float(cc.get("o2", 0.0)) > 0.0 and SmeltSystem.in_crucible(ctx, mp) and SmeltSystem.charcoal_of(ctx, mp.container_id) != null:
		return   # unter Holzkohle im Tiegel fehlt die Luft zum Rösten
	leave_earth(ctx, mp)
	var m := mp.mass_kg
	var have := fmin * m
	var dm := minf(have, have * float(cc["per_h"]) * hours(ctx, dt) * maxf(0.2, (t - tk) / 100.0) + 1e-7)
	var dh := float(cc["dh"])
	if dh > 0.0:
		var avail := maxf(0.0, mp.thermal_energy_j - m * mp.material().enthalpy_from_temperature(tk, 0.0))
		dm = minf(dm, avail / dh)
	if dm <= 1e-10:
		return
	var o: Dictionary = mp.lithic["ore"]
	var kg := {}
	for k in KEYS:
		kg[k] = float(o.get(k, 0.0)) * m
	kg["min"] = have - dm
	kg["ox"] = float(kg["ox"]) + dm * float(cc["ox"])
	_react(ctx, mp, kg, dm * dh)
	for gas in ["co2", "h2o", "so2", "o2"]:
		if float(cc.get(gas, 0.0)) > 0.0:
			bk(ctx, "%s_kg" % gas, dm * float(cc[gas]))
	if frac(mp, "min") <= 1e-4 and mp.material_id != str(oc["oxide_material"]):
		o = mp.lithic["ore"]
		o["ox"] = float(o["ox"]) + float(o["min"])
		o["min"] = 0.0
		LimeSystem._convert(ctx, mp, str(oc["oxide_material"]), ctx.sim.materials.get_material(str(oc["oxide_material"])).display_name)
		mp.add_history(ctx.now(), "geröstet: %s" % mp.label)
		var by := int(ctx.kilns.loaded_by.get(mp.id, 0)) if ctx.kilns != null else 0
		ctx.publish({"type": "ore_roasted", "actor": by, "target": mp.id, "position": mp.position,
			"consequences": {"ore": kind_of(mp), "kg": snappedf(mp.mass_kg, 0.001)}, "visibility_m": 6.0})


## Neue Mengen kg{min, ox, met, gan} in ein Erz schreiben; q_j Reaktionswärme (positiv = dem Stück entzogen) wird als gespeicherte
## Reaktionswärme gebucht, die Wärme fortgehender bzw. dazukommender Masse mit der Umgebung verrechnet.
static func _react(ctx: LifeContext, mp: MaterialPiece, kg: Dictionary, q_j: float) -> void:
	var tot := 0.0
	for k in KEYS:
		tot += float(kg.get(k, 0.0))
	mp.thermal_energy_j -= q_j
	bk(ctx, "reaction_j", q_j)
	ClaySystem.set_mass(ctx, mp, maxf(1e-9, tot))
	var cap := mp.mass_kg * mp.material().enthalpy_from_temperature(mp.material().valid_max_k, 0.0)
	if mp.thermal_energy_j > cap:   # über der Modellgrenze: Überschuss strahlt ab
		ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - cap
		mp.thermal_energy_j = cap
	var o: Dictionary = mp.lithic["ore"]
	for k2 in KEYS:
		o[k2] = float(kg.get(k2, 0.0)) / maxf(1e-12, tot)


static func text(mp: MaterialPiece) -> String:
	if not mp.lithic.has("ore"):
		return ""
	var oc := ocfg(kind_of(mp))
	var parts: Array = []
	if frac(mp, "min") > 0.001:
		parts.append("%s %.0f %%" % [str(oc.get("name", "Mineral")), frac(mp, "min") * 100.0])
	if frac(mp, "ox") > 0.001:
		parts.append(("%s %.0f %%" % [str(oc.get("name", "Mineral")), frac(mp, "ox") * 100.0]) if not oc.has("calc") else ("Oxid %.0f %%" % (frac(mp, "ox") * 100.0)))
	if frac(mp, "met") > 0.001:
		parts.append("Metallkörner %.1f %%" % (frac(mp, "met") * 100.0))
	parts.append("taubes Gestein %.0f %%" % (frac(mp, "gan") * 100.0))
	return "%s · Korn %s mm" % [", ".join(parts), ("%.1f" % float(mp.lithic.get("grain_mm", 0.0))).replace(".", ",")]
