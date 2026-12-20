class_name EcologyPanel
extends PanelContainer
## Alpha 1.5 (AP10, Muss 10): Ökosystem-Übersicht für den Spieler (Bestände, Biomasse, Bodenzustand, Flüsse, Bilanz)
## und Pflanzeninspektor (die angeklickte Pflanze). Taste P. Spielerwissen – nicht Wissen der Wesen.
## Die Texte entstehen in statischen Funktionen (overview_text, plant_text), damit sie ohne Oberfläche prüfbar sind.

var text: RichTextLabel
var plant_id: int = 0
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.06, 0.93)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = false
	text.scroll_active = true
	text.custom_minimum_size = Vector2(430, 460)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_font_size_override("bold_font_size", 12)
	add_child(text)


## Höchstens einmal je Sekunde neu (die Übersicht summiert über alle Pflanzen und Bodenzellen); force = sofort.
func refresh(life: LifeSimulation, force: bool = false) -> void:
	if text == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 1000:
		return
	_last_ms = Time.get_ticks_msec()
	var t := overview_text(life)
	if plant_id != 0:
		t += "\n\n" + plant_text(life, plant_id)
	text.text = t


static func _eco(life: LifeSimulation) -> EcologySystem:
	var pm = life.modules.get_module("ecology.plants")
	return pm.eco if pm != null else null


static func _num(v: float, d: int = 1) -> String:
	return (("%." + str(d) + "f") % v).replace(".", ",")


static func _plant_name(life: LifeSimulation, sid: String) -> String:
	return str(life.db.get_def("plants", sid).get("name", sid)).replace("_", " ")


## Übersicht: Profil, Bestände je Art und Stufe, Biomasse, Boden, Flüsse, Vermehrung, Bilanz.
static func overview_text(life: LifeSimulation) -> String:
	var eco := _eco(life)
	var ctx := life.ctx
	var L: Array = []
	if eco == null or not eco.enabled():
		L.append("[b]Ökosystem[/b] – Profil „statisch“")
		L.append("Auf dieser Karte wachsen Pflanzen nicht nach: die Nahrung ist endlich wie bis Alpha 1.4 (Gleichheitsnachweis).")
		return "\n".join(L)
	var dn: DayNightSystem = ctx.day_night
	L.append("[b]Ökosystem[/b] – Profil „Kreislauf“ · %s" % dn.date_text(ctx.now()))
	var by := {}
	for id in eco.plants:
		var pl: Plant = eco.plants[id]
		if not pl.alive():
			continue
		if not by.has(pl.species):
			by[pl.species] = {}
		var st := pl.state_label()
		by[pl.species][st] = int(by[pl.species].get(st, 0)) + 1
	var keys := by.keys()
	keys.sort()
	var parts: Array = []
	for sid in keys:
		var n := 0
		var sub: Array = []
		for st in by[sid]:
			n += int(by[sid][st])
			sub.append("%s %d" % [st, int(by[sid][st])])
		parts.append("%s %d (%s)" % [_plant_name(life, sid), n, ", ".join(sub)])
	L.append("[b]Bestände[/b]: " + ("; ".join(parts) if not parts.is_empty() else "keine lebenden Pflanzen"))
	var b := eco.balance(ctx.foods)
	var t: Dictionary = b["totals"]
	L.append("[b]Biomasse[/b] (Trockenmasse): Pflanzen und Pilze %s kg · Ernteteile %s kg · Streu %s kg · Samen und Sporen %s kg" % [
		_num(float(t["plants_dm"])), _num(float(t["fruit_dm"]), 2), _num(float(t["litter_dm"])), _num(float(t["seeds_dm"]), 2)])
	var land := 0.0
	for i in eco.gw * eco.gh:
		land += eco._cell_area_at(i % eco.gw, i / eco.gw) * eco.land_of(i)
	land = maxf(land, 1.0)
	var moist := 0.0
	var nm := 0
	for gz in range(0, eco.gh, maxi(1, eco.gh / 8)):
		for gx in range(0, eco.gw, maxi(1, eco.gw / 8)):
			var pos := Vector3((float(gx) + 0.5) * eco.grid_m, 0.0, (float(gz) + 0.5) * eco.grid_m)
			if eco.env_moist.is_valid() and eco.land_of(gx + gz * eco.gw) >= 0.5:
				moist += float(eco.env_moist.call(pos))
				nm += 1
	L.append("[b]Boden[/b]: Stickstoff Ø %s g/m² · Streu Ø %s kg/m² · Bodenfeuchte Ø %s %% des Speichers · Raster %d × %d Zellen zu %s m" % [
		_num(1000.0 * float(t["soil_n"]) / land), _num(float(t["litter_dm"]) / land, 2), _num(100.0 * moist / float(maxi(1, nm)), 0), eco.gw, eco.gh, _num(eco.grid_m, 0)])
	var bk := eco.book
	L.append("[b]Flüsse seit Spielbeginn[/b] (kg TM): aus der Luft gebunden %s · veratmet %s · Streu zersetzt %s · Pilzatmung %s · geerntet %s · Stickstoff gebunden (Klee) %s g" % [
		_num(float(bk["fixed"])), _num(float(bk["respired"])), _num(float(bk["decomposed"])), _num(float(bk["respired_fungi"])), _num(float(bk["harvested_dm"]), 2), _num(1000.0 * float(bk["n_fix"]))])
	var died: Array = []
	for c in eco.died_by:
		died.append("%s %d" % [str(c), int(eco.died_by[c])])
	L.append("[b]Vermehrung[/b]: gekeimt %d · Ausläufer %d · gestorben %d%s" % [int(bk["germinated"]), int(bk["runners"]), int(bk["died"]), (" (" + ", ".join(died) + ")") if not died.is_empty() else ""])
	var far := 0
	for id in eco.plants:
		var pl2: Plant = eco.plants[id]
		if pl2.alive() and not eco.is_near(pl2.position):
			far += 1
	L.append("[b]Bilanz[/b]: Trockenmasse %s kg, Stickstoff %s kg Abweichung · %d Spielstunden gerechnet, %d Pflanzen fern (alle %d Stunden ein Schritt)" % [
		str(snappedf(float(b["dm_err"]), 1e-9)), str(snappedf(float(b["n_err"]), 1e-12)), eco.steps, far, int(eco.p.get("far_step_h", 6))])
	if eco.sandbox or not eco.sandbox_log.is_empty():
		var st := eco.sandbox_totals()
		L.append("[color=#f2a600][b]Sandbox %s[/b][/color]: %d Ergänzungen (Trockenmasse %s kg, Stickstoff %s g, als Zufuhr gebucht)%s" % [
			"EIN" if eco.sandbox else "aus", int(st["count"]), _num(float(st["dm"]), 3), _num(1000.0 * float(st["n"]), 1),
			(" · zuletzt: " + str(st["last"])) if str(st["last"]) != "" else ""])
	L.append("[i]Pflanze anklicken: Pflanzeninspektor. Taste P: Übersicht schließen.[/i]")
	return "\n".join(L)


## Pflanzeninspektor: eine Pflanze oder ein Pilz.
static func plant_text(life: LifeSimulation, pid: int) -> String:
	var eco := _eco(life)
	if eco == null or not eco.plants.has(pid):
		return "[b]Pflanze #%d[/b] gibt es nicht mehr (abgestorben und zerfallen)." % pid
	var pl: Plant = eco.plants[pid]
	var sp := eco.species(pl.species)
	var ctx := life.ctx
	var L: Array = []
	var phase := str(EcologySystem.PHASES.get(pl.phase, pl.phase))
	L.append("[b]%s #%d[/b] – %s%s · Alter %s Jahre" % [_plant_name(life, pl.species), pl.id, pl.state_label(), (" · " + phase) if phase != "" else "", _num(pl.age_d / 365.0, 1)])
	if not pl.alive():
		L.append("abgestorben: %s" % pl.cause)
	if str(sp.get("kind", "")) == EcologySystem.KIND_FUNGUS:
		L.append("Myzel %s kg (Trockenmasse) · Stickstoff %s g" % [_num(pl.root, 3), _num(1000.0 * pl.n, 1)])
	else:
		L.append("Blätter %s kg · Holz %s kg · Wurzel %s kg · Reserve %s kg (Trockenmasse) · Stickstoff %s g" % [_num(pl.leaf, 3), _num(pl.wood, 3), _num(pl.root, 3), _num(pl.reserve, 3), _num(1000.0 * pl.n, 1)])
		L.append("Höhe %s m · Größe %s %% von ausgewachsen · Licht im Bestand %s %%" % [_num(eco.plant_height(pl), 2), _num(100.0 * eco.size_fraction(pl, sp), 0), _num(100.0 * eco.shade_of(pl), 0)])
	var hl := str(sp.get("harvest_label", ""))
	if pl.food_id != 0 and ctx.foods.has(pl.food_id):
		var f: FoodSource = ctx.foods[pl.food_id]
		L.append("%s: %s kg frisch (Nahrungsquelle #%d, Excel %s)" % [hl if hl != "" else "Ernteteil", _num(f.amount_kg, 3), f.id, f.food_id])
	elif hl != "":
		L.append("%s: noch keine (die Nahrungsquelle entsteht mit dem ersten Ernteteil)" % hl)
	L.append("Schaden %s %%" % _num(100.0 * pl.damage, 0))
	var eff: Dictionary = eco.p.get("effects", {}).get(pl.species, {})
	if not eff.is_empty():
		L.append("Wirkstoff: %s" % ("heilt %s Schaden je kg" % _num(float(eff["heal_per_kg"]), 1) if eff.has("heal_per_kg") else "giftig (%s Schaden am Rumpf je kg%s)" % [_num(float(eff.get("poison_per_kg", 0.0)), 1), ", nur ein Teil der Pilze" if eff.has("poison_chance") else ""]))
	var c := pl.cell
	var area := maxf(0.01, eco._cell_area_at(c % eco.gw, c / eco.gw))
	var m: float = eco.env_moist.call(pl.position) if eco.env_moist.is_valid() else 0.0
	L.append("Boden der Rasterzelle: Stickstoff %s g/m² · Streu %s kg/m² · Feuchte %s %%" % [_num(1000.0 * eco.soil_n[c] / area, 1), _num(eco.litter[c] / area, 2), _num(100.0 * m, 0)])
	L.append("Rechnung: %s" % ("nah (stündlich)" if eco.is_near(pl.position) else "fern (alle %d Stunden; %d gesammelt)" % [int(eco.p.get("far_step_h", 6)), pl.pend_h]))
	return "\n".join(L)
