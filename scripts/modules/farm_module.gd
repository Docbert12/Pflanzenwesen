class_name FarmModule
extends SimModule
## Alpha 1.11 (Plan 1.11): Landwirtschaft, Haltbarmachen und Wissen über Anbau als Modul „ecology.farm“ (optionaler
## Speicherabschnitt). Nur im Ökosystem-Profil „kreislauf“ wirksam; auf der „Lichtung“ (statisch) tut es nichts und
## speichert {"farm_on": false} (Gleichheitsnachweis).

var farm := FarmSystem.new()
var ferment := FermentSystem.new()    # Alpha 1.11 (D19): Gären und Mikroben, Einsalzen
var bees := BeeSystem.new()           # Alpha 1.11 (D19): Wildbienen und Imkerei (Honig, Wachs)
var spread: Dictionary = {}           # zum Trocknen ausgebreitete Portionen: Portion-ID → Faktor (1, mit Gestell rack_bonus)
var placed_by: Dictionary = {}        # Portion-ID → Wesen, das sie zum Trocknen/Räuchern/Auslassen hingelegt hat (Chronik)
var _acc: float = 0.0
var _day_acc: float = 0.0
var _pending: Dictionary = {}


func _init() -> void:
	id = "ecology.farm"
	title = "Landwirtschaft und Haltbarmachen"
	depends_on = ["ecology.plants", "technology.fire"]
	has_section = true
	section_optional = true
	load_order = 46


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.farm = farm
	ctx.ferment = ferment
	farm.setup(ctx, {})
	ferment.setup(ctx, {})
	bees.setup(ctx, {})


func on_world_built() -> void:
	farm.setup(ctx, life.db.config("agriculture"))
	ferment.setup(ctx, life.db.config("agriculture").get("ferment", {}))
	bees.setup(ctx, life.db.config("agriculture").get("bees", {}))
	ferment.batches.clear()
	bees.colonies.clear()
	bees.free_cavities.clear()


## Alpha 1.11 (D19): beim neuen Spiel im Profil „kreislauf“ wilde Bienenvölker an Strauchstandorten.
func on_new_game() -> void:
	if not _on() or ctx.world == null:
		return
	var cs := ctx.terrain.cell_size()
	var area := float(ctx.world.data.size.x * ctx.world.data.size.z) * cs * cs
	var n := bees.populate(int(ctx.world.world_seed), ctx.world.generated.get("plant_spots", []), area)
	if n > 0:
		ctx.log_event("bees_placed", [], {"colonies": n, "free_cavities": bees.free_cavities.size()})


func _on() -> bool:
	return ctx.ecology != null and ctx.ecology.enabled()


func tick(dt: float, _zone: int) -> void:
	if not _on():
		return
	farm.scan(dt)
	_acc += dt
	if _acc >= 60.0:
		var step := _acc
		_acc = 0.0
		for iid in spread.keys():
			var it: FoodItem = ctx.items.get(int(iid), null)
			if it == null or it.carrier_id != 0:
				spread.erase(iid)
		for iid in placed_by.keys():
			var it2: FoodItem = ctx.items.get(int(iid), null)
			if it2 == null or it2.carrier_id != 0:
				placed_by.erase(iid)
		PreserveSystem.step(ctx, step, spread, placed_by)
		ferment.step(step)          # Alpha 1.11 (D19)
		farm.salt_step(step)
		bees.step(step)
	_day_acc += dt
	if _day_acc >= (ctx.day_night.day_length_s if ctx.day_night != null else 900.0) * 0.25:
		_day_acc = 0.0
		farm.refresh_boosts()


func lay_out(item_id: int, rack: bool, actor: int = 0) -> void:
	spread[item_id] = float(farm.c("preserve").get("rack_bonus", 1.5)) if rack else 1.0
	if actor != 0:
		placed_by[item_id] = actor


func place(item_id: int, actor: int) -> void:
	if actor != 0:
		placed_by[item_id] = actor


func save_section() -> Dictionary:
	if not farm.active() and spread.is_empty() and placed_by.is_empty() and not ferment.active() and not bees.active():
		return {"farm_on": false}
	var d := farm.to_dict()
	if ferment.active():
		d["ferment"] = ferment.to_dict()
	if bees.active():
		d["bees"] = bees.to_dict()
	var sp := {}
	for k in SaveManager.sorted_keys(spread):
		sp[str(k)] = spread[k]
	d["spread"] = sp
	var pb := {}
	for k in SaveManager.sorted_keys(placed_by):
		pb[str(k)] = placed_by[k]
	d["placed_by"] = pb
	return d


func load_section(d: Dictionary) -> Dictionary:
	farm.setup(ctx, life.db.config("agriculture"))
	farm.fields.clear()
	farm.water_in.clear()
	farm.salt_in.clear()
	farm.salt_solid.clear()
	ferment.setup(ctx, life.db.config("agriculture").get("ferment", {}))
	bees.setup(ctx, life.db.config("agriculture").get("bees", {}))
	ferment.batches.clear()
	bees.colonies.clear()
	bees.free_cavities.clear()
	spread.clear()
	placed_by.clear()
	if not bool(d.get("farm_on", false)):
		return {"ok": true}
	_pending = d
	return {"ok": true}


func after_load() -> Array:
	if _pending.is_empty():
		return []
	var errs := farm.from_dict(_pending)
	if _pending.has("ferment"):
		errs.append_array(ferment.from_dict(_pending["ferment"]))
	if _pending.has("bees"):
		errs.append_array(bees.from_dict(_pending["bees"]))
	for k in _pending.get("spread", {}):
		spread[int(k)] = float(_pending["spread"][k])
	for k in _pending.get("placed_by", {}):
		placed_by[int(k)] = int(_pending["placed_by"][k])
	_pending = {}
	return errs


func metrics() -> Dictionary:
	return {"felder": farm.fields.size(), "gesaet_g": float(farm.book["sown_dm"]) * 1000.0, "wasser_l": float(farm.book["water_poured_l"]),
		"ernten": int(farm.book["harvests"]), "trocknend": spread.size(), "gaeransaetze": ferment.batches.size(), "bienenvoelker": bees.colonies.size()}


func audit() -> Array:
	return farm.audit() + PackAnimal.audit(ctx) + ferment.audit() + bees.audit()


func dispose() -> void:
	if ctx != null and ctx.farm == farm:
		ctx.farm = null
	if ctx != null and ctx.ferment == ferment:
		ctx.ferment = null
