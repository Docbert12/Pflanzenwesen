class_name NutrientReturn
extends RefCounted
## Alpha 1.6 (Plan L11): Der Stickstoff der Nahrung bleibt im Kreislauf. Die Wesen bauen beim Essen keinen Körper auf (Wachstum
## bezahlt der Lebensbaum) – was sie essen, scheiden sie als Stickstoff wieder aus, und Verdorbenes zerfällt am Lagerort.
## Bis Alpha 1.5.1 verließ er mit der Ernte die Karte; der Boden verarmte, und der Lebensbaum fand keinen Stickstoff mehr.
##
## Buchung: Vorrat „Stickstoff in geernteter Nahrung“ (pool_n) = Σ n_harvested − ins Wurzelbeet gegeben − zurückgegeben. Je
## Spielstunde kehrt der Anteil zurück, der von der vorhandenen Menge gegessen wurde oder verdorben ist (gleicher Gehalt je kg,
## Vereinfachung). Es wird nie mehr zurückgegeben, als geerntet wurde. Fischstickstoff stammt nicht aus dem Boden und wird
## nicht gerechnet. Posten der Ökosystem-Bilanz: n_returned.

static func fresh(ctx: LifeContext, bed_kg_n: float) -> Dictionary:
	var eco: EcologySystem = ctx.ecology
	return {"pool_n": 0.0, "harvested": float(eco.book["n_harvested"]), "eaten": ctx.ledger.eaten_kg, "spoiled": ctx.ledger.spoiled_kg, "bed": bed_kg_n, "animals": ctx.ledger.animal_eaten_kg}


## Ein Schritt je Spielstunde. Rückgabe: zurückgegebener Stickstoff [kg].
static func step(ctx: LifeContext, s: Dictionary, bed_kg_n: float) -> float:
	var eco: EcologySystem = ctx.ecology
	s["pool_n"] = maxf(0.0, float(s["pool_n"]) + float(eco.book["n_harvested"]) - float(s["harvested"]) - (bed_kg_n - float(s["bed"])))
	var de := maxf(0.0, ctx.ledger.eaten_kg - float(s["eaten"]))
	var ds := maxf(0.0, ctx.ledger.spoiled_kg - float(s["spoiled"]))
	# Alpha 1.9: was Tiere von Pflanzen und Portionen fressen, geben sie selbst zurück (Kot, Kadaver: EcologySystem.add_organic).
	# Dieser Anteil verlässt den Vorrat hier ohne Rückgabe – sonst entstünde derselbe Stickstoff zweimal.
	var da := maxf(0.0, ctx.ledger.animal_eaten_kg - float(s.get("animals", ctx.ledger.animal_eaten_kg)))
	s["animals"] = ctx.ledger.animal_eaten_kg
	s["harvested"] = float(eco.book["n_harvested"])
	s["eaten"] = ctx.ledger.eaten_kg
	s["spoiled"] = ctx.ledger.spoiled_kg
	s["bed"] = bed_kg_n
	var pool := float(s["pool_n"])
	if de + ds + da <= 0.0 or pool <= 0.0:
		return 0.0
	var left := 0.0
	var lying: Array = []          # Rasterzellen der Portionen am Boden (Ort des Verderbs)
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		left += it.mass_kg
		if it.carrier_id == 0:
			lying.append(eco.cell_of(it.position))
	var per_kg := pool / (de + ds + da + left)
	var living: Array = []         # Ausscheidung: gleich verteilt auf die Orte der lebenden Wesen
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if cr.alive:
			living.append(eco.cell_of(cr.position))
	var back := _spread(eco, living, per_kg * de) + _spread(eco, lying if not lying.is_empty() else living, per_kg * ds)
	s["pool_n"] = maxf(0.0, pool - back - per_kg * da)
	eco.book["n_returned"] += back
	return back


static func _spread(eco: EcologySystem, cells: Array, n: float) -> float:
	if n <= 0.0 or cells.is_empty():
		return 0.0
	var each := n / float(cells.size())
	for c in cells:
		eco.soil_n[int(c)] += each
	return n
