class_name AnimalRelation
extends RefCounted
## Alpha 1.11 (Prompt 8 §11, Plan Z1–Z4): Beziehung eines Tieres zu einem einzelnen Pflanzenwesen – Gewöhnung und Zähmung
## als Lernvorgang. Gespeichert im Gedächtnis des Tieres (`Animal.known[id]`), das es seit Alpha 1.9 für Gefahr gibt:
##   threat 0..1 (Gefahr, Halbwertszeit), fam 0..1 (Vertrautheit), trust 0..1 (erwartete Sicherheit),
##   pos / neg (Zähler guter und bedrohlicher Kontakte), follow 0..1 (gelernte Antwort auf das Signal „folgen“).
## Füttern fördert Vertrauen, garantiert aber nichts: Art, Temperament (Mut, Gen „tameness“), Hunger, Verletzung,
## Vorgeschichte und aktuelle Gefahr wirken mit. Zahm ist ein Tier nur gegenüber einzelnen Wesen; es bleibt kein Eigentum,
## kann weiter fliehen, verliert Vertrauen bei schlechter Behandlung und vererbt die Beziehung nicht (Jungtiere beginnen leer).

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("husbandry") if ctx.db != null else {}


static func rcfg(ctx: LifeContext) -> Dictionary:
	return cfg(ctx).get("relation", {})


## Eintrag (wird angelegt). Felder, die es seit 1.9 nicht gab, fehlen in alten Spielständen → Vorgabe 0.
static func rel(a: Animal, cid: int) -> Dictionary:
	if not a.known.has(cid):
		a.known[cid] = {"threat": 0.0, "t": 0.0}
	return a.known[cid]


static func value(a: Animal, cid: int, key: String) -> float:
	var e = a.known.get(cid, null)
	return float(e.get(key, 0.0)) if e is Dictionary else 0.0


## Grundzahmheit der Art (husbandry.json; Annahme) × Gen „tameness“ des Tieres (Zucht über Generationen).
static func tameness(ctx: LifeContext, a: Animal) -> float:
	var rc := rcfg(ctx)
	var sp_over: Dictionary = rc.get("species", {})
	var base: float
	if sp_over.has(a.species_id):
		base = float(sp_over[a.species_id])
	else:
		var diet := str(ctx.animals_sys.species(a.species_id).get("diet", "herbivore")) if ctx.animals_sys != null else "herbivore"
		base = float(rc.get("species_tameness", {}).get(diet, 0.5))
	return base * float(a.genes.get("tameness", 1.0))


## Guter Kontakt (kind: approach | feed | follow_reward). strength 0..1 skaliert (z. B. Hunger beim Füttern).
## Vertrauen wächst nur mit Vertrautheit, langsamer bei Verletzung und aktueller Gefahr, schneller bei ruhigem Temperament.
static func positive(ctx: LifeContext, a: Animal, cid: int, kind: String, strength: float = 1.0) -> Dictionary:
	var rc := rcfg(ctx)
	var e := rel(a, cid)
	var k := float(rc.get("positive", {}).get(kind, 0.02)) * clampf(strength, 0.0, 2.0)
	var fam := float(e.get("fam", 0.0))
	fam = minf(1.0, fam + k * 0.5 * (1.0 - fam))
	var injured := clampf(1.0 - a.health.vitality(), 0.0, 1.0)
	var threat := float(e.get("threat", 0.0))
	var calm := 0.6 + 0.8 * a.boldness
	var gate := clampf(fam / maxf(0.01, float(rc.get("trust_needs_fam", 0.25))), 0.0, 1.0)
	var trust := float(e.get("trust", 0.0))
	trust = minf(1.0, trust + k * tameness(ctx, a) * calm * gate * (1.0 - 0.7 * injured) * (1.0 - threat) * (1.0 - trust))
	e["fam"] = snappedf(fam, 1e-6)
	e["trust"] = snappedf(trust, 1e-6)
	e["pos"] = int(e.get("pos", 0)) + 1
	e["t"] = snappedf(ctx.now(), 0.1)
	return e


## Bedrohlicher Kontakt (kind: attack | throw | chase | flee_trigger): Vertrauen sinkt stark, Gefahr steigt.
static func negative(ctx: LifeContext, a: Animal, cid: int, kind: String) -> Dictionary:
	var rc := rcfg(ctx)
	var e := rel(a, cid)
	var k := float(rc.get("negative", {}).get(kind, 0.2))
	e["trust"] = snappedf(maxf(0.0, float(e.get("trust", 0.0)) - k), 1e-6)
	e["follow"] = snappedf(maxf(0.0, float(e.get("follow", 0.0)) - k * 0.5), 1e-6)
	e["threat"] = minf(1.0, float(e.get("threat", 0.0)) + k)
	e["neg"] = int(e.get("neg", 0)) + 1
	e["t"] = snappedf(ctx.now(), 0.1)
	return e


## Gewöhnung je Wahrnehmung: ein Wesen in der Nähe, das nicht angreift, wird vertrauter (nicht vertrauenswürdiger).
static func habituate(ctx: LifeContext, a: Animal, cid: int, d: float, dt: float) -> void:
	var rc := rcfg(ctx)
	if d > float(rc.get("near_m", 6.0)):
		return
	var e := rel(a, cid)
	if float(e.get("threat", 0.0)) > 0.3:
		return
	var fam := float(e.get("fam", 0.0))
	e["fam"] = snappedf(minf(1.0, fam + float(rc.get("habituate_per_s", 0.0008)) * dt * (1.0 - fam)), 1e-6)


## Langsames Vergessen (je Wahrnehmungsschritt dt Sekunden): Vertrautheit, Vertrauen, Folgen. Rückgabe: Eintrag leer?
static func decay(ctx: LifeContext, e: Dictionary, dt: float) -> bool:
	var rc := rcfg(ctx)
	var day := ctx.day_night.day_length_s if ctx.day_night != null else 900.0
	for k in [["fam", "fam_decay_per_day"], ["trust", "trust_decay_per_day"], ["follow", "follow_decay_per_day"]]:
		if e.has(k[0]):
			var v := float(e[k[0]]) * pow(0.5, dt / day * float(rc.get(k[1], 0.02)) / 0.693)
			e[k[0]] = 0.0 if v < 1e-4 else v
	# vergessen erst, wenn alles unter der Nullschwelle liegt (sonst löschte das Vergessen jede frische Gewöhnung gleich wieder)
	return float(e.get("threat", 0.0)) < 0.02 and float(e.get("fam", 0.0)) < 1e-4 and float(e.get("trust", 0.0)) < 1e-4 and float(e.get("follow", 0.0)) < 1e-4


## Zahm gegenüber diesem Wesen (Vertrauen und Vertrautheit über der Schwelle).
static func is_tame(ctx: LifeContext, a: Animal, cid: int) -> bool:
	var rc := rcfg(ctx)
	return value(a, cid, "trust") >= float(rc.get("tame_trust", 0.6)) and value(a, cid, "fam") >= float(rc.get("tame_fam", 0.5))


## Folgt auf das Signal (gelernt, nur bei Zahmheit).
static func follows(ctx: LifeContext, a: Animal, cid: int) -> bool:
	return is_tame(ctx, a, cid) and value(a, cid, "follow") >= float(rcfg(ctx).get("follow_min", 0.5))


## Fluchtabstand vor diesem Wesen schrumpft mit dem Vertrauen (Faktor 1 … 1 − flee_tolerance).
static func flee_factor(ctx: LifeContext, a: Animal, cid: int) -> float:
	return 1.0 - float(rcfg(ctx).get("flee_tolerance", 0.9)) * value(a, cid, "trust")


## Signal „folgen“ gegeben und mit Futter belohnt: die Antwort wird gelernt (nur wenn das Tier zahm ist).
static func learn_follow(ctx: LifeContext, a: Animal, cid: int, rewarded: bool) -> float:
	if not is_tame(ctx, a, cid):
		return value(a, cid, "follow")
	var e := rel(a, cid)
	var f := float(e.get("follow", 0.0))
	var k := float(rcfg(ctx).get("follow_learn", 0.08)) * (1.0 if rewarded else 0.3)
	f = minf(1.0, f + k * (1.0 - f))
	e["follow"] = snappedf(f, 1e-6)
	return f


## Kurzbeschreibung für Inspektor und Ereignisse.
static func describe(ctx: LifeContext, a: Animal, cid: int) -> String:
	var e = a.known.get(cid, null)
	if not e is Dictionary:
		return "fremd"
	return "%s: Vertrautheit %.2f, Vertrauen %.2f, Folgen %.2f, Kontakte +%d/−%d" % [
		"zahm" if is_tame(ctx, a, cid) else ("vertraut" if float(e.get("fam", 0.0)) >= 0.3 else "scheu"),
		float(e.get("fam", 0.0)), float(e.get("trust", 0.0)), float(e.get("follow", 0.0)), int(e.get("pos", 0)), int(e.get("neg", 0))]
