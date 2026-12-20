class_name FishModule
extends SimModule
## Alpha 1.5.1 (Plan F4/F5, docs/ecology.md Abschnitt 12): Fische als gebuchter Bestand je Gewässer und Fang durch die
## Wesen. Nur im Ökosystem-Profil „kreislauf“ (Karte „Lichtung“ = Profil „statisch“: das Modul tut nichts und schreibt
## nur {"fish_on": false} – Gleichheitsnachweis). Ein Spielstand ohne diesen Abschnitt lädt ohne Fische.
## Fang: Handlung „fish“ (FishAction) am Ufer; die Option wählt der DecisionSystem; ein Fang wird eine getragene Portion
## (FoodItem, Nahrung F004) und steht in der Nahrungsbilanz als „gefangen“.

var fish := FishSystem.new()
var _cfg: Dictionary = {}
var _armed: bool = false
var _food: Dictionary = {}       # Nahrungsdefinition F004 (ecology.json → foods)


func _init() -> void:
	id = "ecology.fish"
	title = "Ökologie: Fische"
	depends_on = ["ecology.plants"]
	has_section = true
	section_optional = true
	load_order = 13


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.fish = fish
	ctx.fish_module = self


func on_world_built() -> void:
	var eco_cfg: Dictionary = life.db.config("ecology")
	_cfg = eco_cfg.get("fish", {})
	_food = eco_cfg.get("foods", {}).get(str(_cfg.get("food_id", "F004")), {})
	_setup()
	_armed = true


func _setup() -> void:
	var size: Vector3i = ctx.terrain.size_cells()
	var dn: DayNightSystem = ctx.day_night
	var dpy := maxi(1, dn.calendar.days_per_year())
	fish.setup(_cfg, size.x, size.z, ctx.terrain.cell_size(), dn.day_length_s / 24.0, 365.0 / float(dpy))


func _build() -> void:
	var g: Dictionary = life.world.generated
	var area := ctx.terrain.cell_size() * ctx.terrain.cell_size()
	var water: PackedFloat64Array = g.get("water", PackedFloat64Array())
	var depth_at := func(i: int) -> float: return water[i] / area if i < water.size() else 0.0
	var walk_at := func(x: int, z: int) -> bool: return ctx.nav.is_walkable(Vector2i(x, z))
	fish.build_bodies(depth_at, walk_at, life.map != null and life.map.sea)


func on_new_game() -> void:
	if not _armed:
		return
	_armed = false
	if ctx.ecology == null or not ctx.ecology.enabled() or _cfg.is_empty():
		return
	_build()
	fish.init_stock()
	fish.done_h = int(floor(ctx.now() / fish.hour_s))
	ctx.log_event("fish_start", [], {"bodies": fish.bodies.size(), "kg": fish.start_kg})


func tick(_dt: float, _zone: int) -> void:
	if fish.enabled:
		fish.run_due(ctx.now())


## Fang gelungen: Portion als getragener Gegenstand (Nahrungsbilanz „gefangen“).
func make_catch(cr: Creature, kg: float) -> FoodItem:
	var fc: Dictionary = ctx.c("food")
	var props := {"food_id": str(_cfg.get("food_id", "F004")), "kind": "fisch",
		"energy_j_per_kg": float(_food.get("nutrition", 20.0)) * float(fc.get("energy_j_per_kg_per_nutrition_point", 3000.0)),
		"nutrients_g_per_kg": (1.0 - float(_food.get("water_content", 0.75))) * float(fc.get("nutrient_g_per_kg_dry_matter", 100.0))}
	var it := ctx.create_item(props, kg, cr.id, cr.position, 0)
	cr.carried_item_id = it.id
	ctx.ledger.caught_kg += kg
	return it


func save_section() -> Dictionary:
	if not fish.enabled:
		return {"fish_on": false}
	return fish.to_dict()


func load_section(d: Dictionary) -> Dictionary:
	_armed = false
	_setup()
	if not bool(d.get("fish_on", false)):
		return {"ok": true}
	_build()
	var errs := fish.from_dict(d)
	if not errs.is_empty():
		return {"ok": false, "code": "invalid", "message": "Abschnitt ecology.fish: " + "; ".join(errs)}
	return {"ok": true}


func after_load() -> Array:
	_armed = false
	return []


func metrics() -> Dictionary:
	if not fish.enabled:
		return {"aktiv": false}
	return {"aktiv": true, "gewaesser": fish.bodies.size(), "bestand_kg": fish.total_kg(), "zuwachs_kg": fish.book["produced"],
		"gestorben_kg": fish.book["died"], "gefangen_kg": fish.book["caught"], "bilanzfehler_kg": fish.balance_error()}


func audit() -> Array:
	var problems: Array = []
	if not fish.enabled:
		return problems
	var scale := maxf(1.0, fish.start_kg + float(fish.book["produced"]))
	if absf(fish.balance_error()) > 1e-9 * scale:
		problems.append("Fische: Buchungsfehler %s kg" % str(fish.balance_error()))
	for b in fish.bodies:
		if float(b["stock_kg"]) < 0.0:
			problems.append("Fische: negativer Bestand im Gewässer %d" % int(b["id"]))
	return problems


func dispose() -> void:
	if ctx != null and ctx.fish == fish:
		ctx.fish = null
		ctx.fish_module = null
