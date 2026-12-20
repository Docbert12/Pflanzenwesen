class_name RootBed
extends RefCounted
## Alpha 1.6 (Plan L3, Prompt 7 §6–7): Wurzelbeet eines Lebensbaums – kontrollierte Aufnahme eingebrachter Biomasse.
## Nur biologische Nahrung (Portionen aus Pflanzen, Pilzen, Fischen) wird angenommen; Stein, Kupfer, Holzstücke als Werkstoff
## und Prothesen werden abgewiesen (nicht jedes Material ist Nahrung). Die Portion wird dabei tatsächlich aus der
## Nahrungsbilanz entnommen (Posten „ins Beet“), ihre Trockenmasse und ihr Stickstoff kommen in die Verarbeitung.
## Nach process_s_per_kg je kg Frischmasse gehen (1 − loss_frac) der Trockenmasse in den Vorrat des Baums; der Rest ist
## Verlust (veratmet), sein Stickstoff geht in den Boden unter der Krone. Ressourcenaufnahme ≠ Merkmalsaufnahme (1.7).

const BIO_FOODS_PREFIX := ["N", "F"]          # Excel-Nahrung N…, eigene Nahrung F… (Plan 1.5.1 F2)


static func accepts_food(food_id: String) -> bool:
	for p in BIO_FOODS_PREFIX:
		if food_id.begins_with(p) and food_id != "N003":     # N003 = Wasser
			return true
	return false


## Prüft eine Portion fürs Beet. Rückgabe ActionResult (ohne Seiteneffekte).
static func check_item(tree: LifeTree, it: FoodItem, cfg: Dictionary) -> ActionResult:
	if it == null:
		return ActionResult.fail("nothing_held", "Trägt nichts.")
	if not accepts_food(it.food_id):
		return ActionResult.fail("not_biological", "„%s“ ist keine verwertbare Biomasse." % it.food_id)
	var bc: Dictionary = cfg.get("bed", {})
	if tree.bed.size() >= int(bc.get("max_queue", 8)):
		return ActionResult.fail("bed_full", "Das Wurzelbeet verarbeitet gerade genug.")
	return ActionResult.success()


## Nimmt eine Portion auf (Masse verlässt die Nahrungsbilanz als „ins Beet“). water = Wassergehalt der Nahrung,
## n_frac = Stickstoffanteil der Trockenmasse. Rückgabe: Eintrag der Verarbeitung.
static func take(tree: LifeTree, it: FoodItem, water: float, n_frac: float, cfg: Dictionary, ledger: ResourceLedger, now: float) -> Dictionary:
	var bc: Dictionary = cfg.get("bed", {})
	var dm := it.mass_kg * (1.0 - clampf(water, 0.0, 0.95))
	var e := {"food": it.food_id, "fresh_kg": it.mass_kg, "dm": dm, "n": dm * n_frac, "left_s": float(bc.get("process_s_per_kg", 60.0)) * it.mass_kg,
		"t": snappedf(now, 0.1)}
	tree.bed.append(e)
	tree.book["bed_dm"] += dm
	tree.book["bed_n"] += dm * n_frac
	ledger.to_tree_kg += it.mass_kg
	return e


## Verarbeitung um dt Sekunden. Rückgabe: Stickstoff, der als Verlust in den Boden geht [kg].
static func process(tree: LifeTree, dt: float, cfg: Dictionary) -> float:
	var bc: Dictionary = cfg.get("bed", {})
	var loss := float(bc.get("loss_frac", 0.2))
	var n_soil := 0.0
	var pmax := cfg.get("pool", {}) as Dictionary
	var keep: Array = []
	for e in tree.bed:
		e["left_s"] = float(e["left_s"]) - dt
		if float(e["left_s"]) > 0.0:
			keep.append(e)
			continue
		var dm := float(e["dm"])
		var n := float(e["n"])
		var to_pool := dm * (1.0 - loss)
		var n_pool := n * (1.0 - loss)
		# Obergrenze des Vorrats: Überschuss gilt als Verlust (kein unbegrenzter Speicher)
		var room_dm := maxf(0.0, float(pmax.get("dm_max_kg", 40.0)) - tree.bio_dm)
		var room_n := maxf(0.0, float(pmax.get("n_max_kg", 1.2)) - tree.n_kg)
		to_pool = minf(to_pool, room_dm)
		n_pool = minf(n_pool, room_n)
		tree.bio_dm += to_pool
		tree.n_kg += n_pool
		tree.book["bed_loss_dm"] += dm - to_pool
		tree.book["bed_loss_n"] += n - n_pool
		n_soil += n - n_pool
	tree.bed = keep
	return n_soil
