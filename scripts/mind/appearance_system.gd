class_name AppearanceSystem
extends RefCounted
## Alpha 1.7 (Entscheidung D22 des Nutzers): Anderssein fällt auf – und wird zu Bewunderung, Abscheu oder Gewöhnung.
##
## Grundsätze (Prompt 4 §4 und §8, Prompt 7 §11, Prompt 10 §2 und §10):
## - KEINE eingebaute Bewertung: keine Farbe, Form und kein Material ist gut oder schlecht. Ob jemand Ungewohntes anziehend oder
##   abstoßend findet, hängt vom BETRACHTER ab (Neugier gegen Vorsicht, Hunger beim ersten Anblick), dann von Erfahrungen.
## - „Anders“ ist kein fester Wert: Verglichen wird mit dem, was dieses Wesen bisher gesehen hat (looks). Was häufig wird, ist normal.
## - Erfahrungen mit dem Wesen (Vertrauen) überwiegen mit der Zeit; an jeden Einzelnen gewöhnt man sich.
## - Eine Haltung führt nie zu Gewalt: hingehen und zeigen, Abstand halten, mehr oder weniger helfen.
## - Nur Sichtbares zählt (Körperplan der vorhandenen Teile), nie Gene. Fehlende Gliedmaßen gelten nicht als Aussehen: das sind
##   Verletzungen (eigene Ereignisse).
## Haltung zu EINEM Wesen; Einstellungen zu Merkmalsgruppen (Prompt 10 §10) gehören zu Alpha 1.14 (ReputationSystem).
##
## Speicher: Creature.looks (was es gewohnt ist, Selbstbild) und RelationshipStore.rel[id]["regard"] – beides nur, wenn belegt.
## Karten im Profil „statisch“ (Lichtung): nur Fremdteile und Bemalung fallen auf; ohne Fremdteile tut das System nichts (Gleichheitsnachweis).

const ADMIRE := "bewunderung"
const AVERSE := "abscheu"
const WONDER := "staunen"             # bemerkt, noch ohne Haltung (neutral)
const SHOWN := [ADMIRE, AVERSE, WONDER]
const VERB := {ADMIRE: ["bewundert", "Bewundert"], AVERSE: ["schaudert", "Schaudert vor"], WONDER: ["staunt", "Staunt über"]}
const NUM := ["groesse", "beine", "blattzahl", "blattgroesse"]
const PAINT := "farbe:"
const WRAP := "huelle"
const HEAD_SLOTS := ["stirn", "hoerner"]          # am eigenen Kopf sieht man nichts


static func active(ctx: LifeContext) -> bool:
	return natural(ctx) or not ctx.foreign_bodies.is_empty()


static func natural(ctx: LifeContext) -> bool:
	return ctx.ecology != null and ctx.ecology.enabled()


# ── Aussehen ───────────────────────────────────────

## Sichtbares Aussehen eines Wesens (gemerkt, bis sich der Körper ändert).
static func look(cr: Creature, ctx: LifeContext) -> Dictionary:
	if cr.look_version == cr.body_version and not cr.look_cache.is_empty():
		return cr.look_cache
	var vt := RelationshipStore.visible_traits(cr)
	var h := maxf(0.1, float(vt["height_m"]))
	var num := {"groesse": h, "blattzahl": float(vt["leaves"])}
	var leg := 0.0
	var sides := 0
	for s in ["l", "r"]:
		if cr.plan.is_present("leg_%s_lower" % s):
			sides += 1
			leg += float(cr.plan.parts["leg_%s_upper" % s]["size"][1]) + float(cr.plan.parts["leg_%s_lower" % s]["size"][1])
	if sides > 0:
		num["beine"] = leg / sides / h
	var leaves := cr.plan.leaf_ids()
	if not leaves.is_empty():
		var ll := 0.0
		for pid in leaves:
			ll += float(cr.plan.parts[pid]["size"][1])
		num["blattgroesse"] = ll / leaves.size() / h
	var horn := 0.0          # Alpha 1.9: gewachsene Hörner (Länge ÷ Körperhöhe)
	for s in ["l", "r"]:
		if cr.plan.is_present("horn_%s" % s):
			horn = maxf(horn, float(cr.plan.parts["horn_%s" % s]["size"][1]) / h)
	num["hoerner"] = horn
	var area := 0.0
	for pid in cr.plan.present_ids():
		area += float(cr.plan.parts[pid]["size"][0]) * float(cr.plan.parts[pid]["size"][1])
	var mat := {}
	var where := {}
	for pid in cr.plan.foreign_ids():
		var p: Dictionary = cr.plan.parts[pid]
		var m := str(p["material_id"])
		mat[m] = float(mat.get(m, 0.0)) + float(p["size"][0]) * float(p["size"][1]) / maxf(1e-6, area)
		if not where.has(m):
			where[m] = []
		(where[m] as Array).append(str(p.get("slot", "unterarm_%s" % str(p.get("side", "")))))
	if cr.plan.paint != "":          # Alpha 1.8: Körperbemalung fällt auf wie ein Fremdmaterial (keine Bedeutung vorgegeben)
		mat[PAINT + cr.plan.paint] = 1.0
		where[PAINT + cr.plan.paint] = ["koerper"]
	if cr.plan.wrap != "":           # Alpha 1.9: Kleidung aus Haut
		mat[WRAP] = 1.0
		where[WRAP] = ["koerper"]
	var out := {"num": num, "skin": _lab(str(vt["skin"])), "mat": mat, "where": where}
	if not leaves.is_empty():
		out["leaf"] = _lab(str(vt["leaf_color"]))
		out["shape"] = str(vt["leaf_shape"])
	var ks: Array = []
	for m in where:
		ks.append("%s:%s" % [m, ",".join(where[m])])
	ks.sort()
	out["sig"] = ("%.2f|" % horn if horn > 0.0 else "") + "%.2f|%.2f|%d|%.2f|%s|%s|%s|%s" % [h, float(num.get("beine", 0.0)), leaves.size(), float(num.get("blattgroesse", 0.0)), str(vt["skin"]),
		str(vt["leaf_color"]) if not leaves.is_empty() else "", str(vt["leaf_shape"]) if not leaves.is_empty() else "", ";".join(ks)]
	cr.look_cache = out
	cr.look_version = cr.body_version
	return out


## Alpha 1.14 (D23): Körpermale, an denen eine Gruppe erkennbar ist – Fremdmaterialien und Hörner (nicht Kleidung, nicht Bemalung).
static func marks(lk: Dictionary) -> Array:
	var out: Array = []
	for m in lk["mat"]:
		if str(m) != WRAP and not str(m).begins_with(PAINT):
			out.append("stoff:" + str(m))
	if float(lk["num"].get("hoerner", 0.0)) > 0.0:
		out.append("hoerner")
	out.sort()
	return out


## Farbe als [L, a, b] (OKLab) – Abstände entsprechen ungefähr dem Farbeindruck.
static func _lab(html: String) -> Array:
	var c := Color.html(html).srgb_to_linear()
	var l := pow(maxf(0.0, 0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b), 1.0 / 3.0)
	var m := pow(maxf(0.0, 0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b), 1.0 / 3.0)
	var s := pow(maxf(0.0, 0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b), 1.0 / 3.0)
	return [0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s]


# ── Was ein Wesen gewohnt ist ───────────────────────

## Leeres Gewohnheitsbild. prior_s: so lange kennt das Wesen schon seinesgleichen (ohne Fremdteile) – Startwesen einen Tag, Neugeborene nichts.
static func new_looks(prior_s: float) -> Dictionary:
	return {"w": 0.0, "prior": prior_s, "num": {}, "skin": [], "leaf": [], "shape": {}, "mat": {}, "next_t": 0.0}


## Einen Anblick (dt Sekunden) in das Gewohnheitsbild aufnehmen: gleitendes Mittel über die letzten horizon_s Sekunden Anblick.
static func learn(k: Dictionary, lk: Dictionary, dt: float, nat: bool, c: Dictionary) -> void:
	var w := float(k["w"])
	var a := dt / (w + dt)
	k["w"] = minf(w + dt, float(c.get("horizon_s", 1200.0)))
	if nat:
		for d in lk["num"]:
			var x := float(lk["num"][d])
			var mv: Array = k["num"].get(d, [])
			if mv.is_empty():
				k["num"][d] = [x, 0.0]
			else:
				var e := x - float(mv[0])
				k["num"][d] = [float(mv[0]) + a * e, (1.0 - a) * (float(mv[1]) + a * e * e)]
		for ch in ["skin", "leaf"]:
			if not lk.has(ch):
				continue
			var x3: Array = lk[ch]
			var m3: Array = k[ch]
			if m3.is_empty():
				k[ch] = [x3[0], x3[1], x3[2], 0.0]
			else:
				var e2 := _d2(x3, m3)
				k[ch] = [lerpf(m3[0], x3[0], a), lerpf(m3[1], x3[1], a), lerpf(m3[2], x3[2], a), (1.0 - a) * (float(m3[3]) + a * e2)]
		if lk.has("shape"):
			_share(k["shape"], str(lk["shape"]), a)
	_share_many(k["mat"], (lk["mat"] as Dictionary).keys(), a)


static func _d2(x: Array, m: Array) -> float:
	var s := 0.0
	for i in 3:
		s += (float(x[i]) - float(m[i])) * (float(x[i]) - float(m[i]))
	return s


static func _share(d: Dictionary, key: String, a: float) -> void:
	_share_many(d, [key], a)


## Anteile: für jeden Schlüssel, wie oft er in den gesehenen Aussehen vorkam (unabhängig voneinander).
static func _share_many(d: Dictionary, keys: Array, a: float) -> void:
	for q in d.keys():
		if not q in keys:
			d[q] = float(d[q]) * (1.0 - a)
			if float(d[q]) < 0.001:
				d.erase(q)
	for q in keys:
		d[q] = float(d.get(q, 0.0)) * (1.0 - a) + a


## Wie ungewohnt ist dieses Aussehen für jemanden mit diesem Gewohnheitsbild? {"d": 0…1, "why": [Texte, wichtigstes zuerst]}
static func distinct(k: Dictionary, lk: Dictionary, nat: bool, c: Dictionary, materials: MaterialRegistry, skip_head: bool = false) -> Dictionary:
	var found: Array = []
	var fc: Dictionary = c.get("features", {})
	var z0 := float(c.get("z_low", 1.5))
	var z1 := float(c.get("z_high", 4.0))
	var w := float(k["w"])
	if nat:
		var sure := clampf((w - float(c.get("sure_from_s", 30.0))) / maxf(1.0, float(c.get("sure_full_s", 180.0)) - float(c.get("sure_from_s", 30.0))), 0.0, 1.0)
		if sure > 0.0:
			for d in lk["num"]:
				if skip_head and (str(d).begins_with("blatt") or str(d) == "hoerner"):
					continue
				var mv: Array = k["num"].get(d, [])
				var f: Dictionary = fc.get(d, {})
				if mv.is_empty() or f.is_empty():
					continue
				var e := float(lk["num"][d]) - float(mv[0])
				var z := absf(e) / sqrt(float(mv[1]) + pow(float(f["min_dev"]), 2.0))
				_add(found, sure * float(f["weight"]) * smoothstep(z0, z1, z), str(f["high"] if e > 0.0 else f["low"]))
			for ch in ["skin", "leaf"]:
				if not lk.has(ch) or (k[ch] as Array).is_empty() or (skip_head and ch == "leaf"):
					continue
				var f2: Dictionary = fc.get(ch, {})
				var zc := sqrt(_d2(lk[ch], k[ch])) / sqrt(float(k[ch][3]) + pow(float(f2["min_dev"]), 2.0))
				_add(found, sure * float(f2["weight"]) * smoothstep(z0, z1, zc), str(f2["high"]))
			if lk.has("shape") and not skip_head and not (k["shape"] as Dictionary).is_empty():
				var f3: Dictionary = fc.get("shape", {})
				_add(found, sure * float(f3["weight"]) * _rare(float(k["shape"].get(str(lk["shape"]), 0.0)), c), str(f3["high"]))
	# Fremdteile: seltenes Material am Körper; das eigene Vorleben (prior, ohne Fremdteile) zählt mit
	var known := w + float(k["prior"])
	var sure_f := clampf(known / maxf(1.0, float(c.get("sure_full_s", 180.0))), 0.0, 1.0)
	for m in lk["mat"]:
		var places: Array = lk["where"][m]
		if skip_head:
			places = places.filter(func(x): return not str(x) in HEAD_SLOTS)
			if places.is_empty():
				continue
		var sal := clampf(float(lk["mat"][m]) / float(c.get("foreign_full_area", 0.06)), float(c.get("foreign_min", 0.5)), 1.0)
		var q := float(k["mat"].get(m, 0.0)) * w / maxf(1.0, known)
		_add(found, sure_f * sal * _rare(q, c), "%s (%s)" % [material_name(materials, str(m)), ", ".join(places.map(func(x): return str(c.get("places", {}).get(x, x))))])
	# Alpha 1.9 (D23): Wo ein Fremdmaterial üblich geworden ist, fällt auf, wer es NICHT trägt (Kleidung und Bemalung zählen nicht)
	for m in k["mat"]:
		if (lk["mat"] as Dictionary).has(m) or str(m) == WRAP or str(m).begins_with(PAINT):
			continue
		var usual := float(k["mat"][m]) * w / maxf(1.0, known)
		_add(found, sure_f * float(c.get("missing_weight", 0.6)) * smoothstep(float(c.get("missing_from", 0.35)), float(c.get("missing_full", 0.6)), usual),
			"ohne %s" % material_name(materials, str(m)))
	var keep := 1.0
	for x in found:
		keep *= 1.0 - float(x[0])
	found.sort_custom(func(p, r): return float(p[0]) > float(r[0]))
	var why: Array = []
	for x in found:
		if float(x[0]) >= 0.2 and why.size() < 3:
			why.append(x[1])
	return {"d": 1.0 - keep, "why": why}


static func _add(found: Array, d: float, text: String) -> void:
	if d > 0.0:
		found.append([minf(d, 1.0), text])


## 1 = nie gesehen … 0 = üblich (Anteil an allen Anblicken ab rare_high).
static func _rare(share: float, c: Dictionary) -> float:
	return 1.0 - smoothstep(float(c.get("rare_low", 0.05)), float(c.get("rare_high", 0.4)), share)


static func material_name(materials: MaterialRegistry, id: String) -> String:
	if id.begins_with(PAINT):
		return "Bemalung"
	if id == WRAP:
		return "Kleidung aus Haut"
	if materials == null or not materials.has_material(id):
		return id
	return materials.get_material(id).display_name.get_slice(" (", 0)


# ── Takt je Wesen (aus Perception.scan) ─────────────

static func update(cr: Creature, ctx: LifeContext) -> void:
	if not active(ctx):
		return
	var c := ctx.m("appearance")
	if c.is_empty():
		return
	var now := ctx.now()
	if cr.looks.is_empty():
		cr.looks = new_looks(_prior(cr, ctx, c))
	elif now < float(cr.looks["next_t"]):
		return
	var dt := float(c.get("interval_s", 3.0))
	cr.looks["next_t"] = snappedf(now + dt, 0.001)
	var nat := natural(ctx)
	for v in cr.visible_creatures:
		if not v["alive"]:
			continue
		var o: Creature = ctx.creatures[v["id"]]
		var r: Dictionary = cr.relations.rel.get(o.id, {})
		if r.is_empty():
			continue
		var lk := look(o, ctx)
		var ds := distinct(cr.looks, lk, nat, c, ctx.sim.materials)       # erst vergleichen, dann daran gewöhnen
		learn(cr.looks, lk, dt, nat, c)
		_regard(cr, o, r, str(lk["sig"]), ds, dt, c, ctx)
	_self(cr, dt, nat, c, ctx)


## Vorleben: Startwesen kennen seinesgleichen einen Spieltag lang, Neugeborene so lange, wie sie leben.
static func _prior(cr: Creature, ctx: LifeContext, c: Dictionary) -> float:
	var full := float(c.get("prior_s", 600.0))
	var born := -1.0
	if ctx.life_trees != null and ctx.life_trees.enabled:
		born = ctx.life_trees.born_t(cr.id)
	return full if born < 0.0 else clampf(ctx.now() - born, 0.0, full)


## Erster Eindruck (bleibt als Neigung gemerkt): Neugier zieht hin, Vorsicht weg; wer hungrig ist, reagiert gereizter.
## Alpha 1.14 (D22 d, D23): dazu die Einstellung zur Merkmalsgruppe aus eigenen Erfahrungen (Vorurteil, ReputationSystem.attitude) und
## Verbundenheit: Wer für sein eigenes Körpermal bewundert oder gemieden wurde, fühlt sich anderen mit demselben Mal nah.
static func first_impression(cr: Creature, c: Dictionary, o: Creature = null, ctx: LifeContext = null) -> Dictionary:
	var open := float(c.get("open_weight", 1.2)) * (cr.personality.v("neugier") - cr.personality.v("vorsicht"))
	var mood := float(c.get("mood_weight", 0.4)) * (0.5 - cr.metabolism.hunger())
	var out := {"open": snappedf(open, 0.001), "mood": snappedf(mood, 0.001), "t0": snappedf(clampf(open + mood, -1.0, 1.0), 0.001)}
	if o == null or ctx == null or ctx.society == null:
		return out
	var group := float(c.get("group_weight", 0.6)) * float(ctx.society.reputation.attitude(cr, o))
	var kin := 0.0
	if IdealSystem.shares(marks(look(cr, ctx)), marks(look(o, ctx))):
		kin = float(c.get("kin_weight", 0.6)) * absf(esteem(cr))
	if group != 0.0:
		out["group"] = snappedf(group, 0.001)
	if kin != 0.0:
		out["kin"] = snappedf(kin, 0.001)
	out["t0"] = snappedf(clampf(open + mood + group + kin, -1.0, 1.0), 0.001)
	return out


## Erfahrung mit dem Wesen selbst (Vertrauen aus RelationshipStore): −1 … +1, wächst mit der Zahl der Erfahrungen.
static func experience(cr: Creature, id: int, c: Dictionary) -> float:
	var n := cr.relations.trust_evidence(id)
	return float(c.get("experience_weight", 1.2)) * (2.0 * cr.relations.trust(id) - 1.0) * n / (n + float(c.get("experience_k", 2.0)))


static func habit(seen_s: float, c: Dictionary) -> float:
	var fl := float(c.get("habit_floor", 0.2))
	return fl + (1.0 - fl) * exp(-seen_s / float(c.get("habit_s", 900.0)))


static func _regard(cr: Creature, o: Creature, r: Dictionary, sig: String, ds: Dictionary, dt: float, c: Dictionary, ctx: LifeContext) -> void:
	var g: Dictionary = r.get("regard", {})
	var fresh := g.is_empty()
	if fresh and float(ds["d"]) < float(c.get("notice", 0.3)):
		return
	if fresh or (str(g["sig"]) != sig and float(ds["d"]) >= float(c.get("notice", 0.3))):
		# neu bemerkt oder verändert: neuer erster Eindruck; was andere gezeigt haben, bleibt
		var fi := first_impression(cr, c, o, ctx)
		g = {"r": float(g.get("r", 0.0)), "t0": fi["t0"], "open": fi["open"], "mood": fi["mood"], "d": 0.0, "why": [], "sig": sig, "seen": 0.0,
			"social": float(g.get("social", 0.0)), "cat": str(g.get("cat", "")), "shown_t": -1.0e9, "wondered": false, "t": snappedf(ctx.now(), 0.1)}
		for k in ["group", "kin"]:
			if fi.has(k):
				g[k] = fi[k]
		r["regard"] = g
		ctx.log_event("difference_noticed", [cr.id, o.id], {"an": ds["why"].duplicate(), "stärke": snappedf(float(ds["d"]), 0.01), "neigung": g["t0"]})
	g["sig"] = sig
	g["seen"] = float(g["seen"]) + dt
	g["d"] = snappedf(float(ds["d"]), 0.001)
	if not (ds["why"] as Array).is_empty():
		g["why"] = ds["why"]
	g["social"] = snappedf(float(g["social"]) * exp(-dt / float(c.get("habit_s", 900.0))), 0.0001)
	var ex := experience(cr, o.id, c)
	g["exp"] = snappedf(ex, 0.001)
	var novelty := clampf(float(c.get("gain", 1.5)) * float(g["t0"]), -1.0, 1.0) * float(g["d"]) * habit(float(g["seen"]), c)
	g["nov"] = snappedf(novelty, 0.001)
	var target := clampf(novelty + float(g["social"]) + ex, -1.0, 1.0)
	g["r"] = snappedf(float(g["r"]) + (target - float(g["r"])) * (1.0 - exp(-dt / float(c.get("settle_s", 15.0)))), 0.0001)
	var cat := category(float(g["r"]), c, str(g["cat"]))
	if cat != str(g["cat"]):
		ctx.log_event("regard_changed", [cr.id, o.id], {"haltung": cat if cat != "" else "gewohnt", "vorher": str(g["cat"]) if str(g["cat"]) != "" else "gewohnt",
			"wert": snappedf(float(g["r"]), 0.01), "an": (g["why"] as Array).duplicate()})
		if ctx.society != null and cat != "":      # Alpha 1.14: eine Haltung zu Einzelnen färbt zum kleinen Teil auf die Merkmalsgruppe ab
			ctx.society.reputation.experience(cr, o.id, float(c.get("generalize_regard", 0.5)) * (1.0 if cat == ADMIRE else -1.0))
		g["cat"] = cat
	elif cat == "" and absf(float(g["r"])) < 0.05 and float(g["d"]) < 0.5 * float(c.get("notice", 0.3)):
		r.erase("regard")          # fällt nicht mehr auf


## Haltung mit Trägheit: Wer schon bewundert oder schaudert, hört erst bei category_until auf (kein Flackern an der Schwelle).
static func category(v: float, c: Dictionary, was: String = "") -> String:
	var lim := float(c.get("category_from", 0.25))
	var until := float(c.get("category_until", 0.18))
	if (was == ADMIRE and v >= until) or (was == AVERSE and v <= -until):
		return was
	return ADMIRE if v >= lim else (AVERSE if v <= -lim else "")


## Selbstbild: Unterschied des eigenen (sichtbaren) Körpers zum Gewohnten; dazu, was andere einem gezeigt haben (esteem).
static func _self(cr: Creature, dt: float, nat: bool, c: Dictionary, ctx: LifeContext) -> void:
	var ds := distinct(cr.looks, look(cr, ctx), nat, c, ctx.sim.materials, true)
	var s: Dictionary = cr.looks.get("self", {})
	var d := float(ds["d"])
	if s.is_empty():
		if d < float(c.get("notice", 0.3)):
			return
		s = {"d": 0.0, "why": [], "esteem": 0.0, "bewundert": 0, "gemieden": 0}
		cr.looks["self"] = s
	if d >= float(c.get("notice", 0.3)) and float(s["d"]) < float(c.get("notice", 0.3)):
		ctx.log_event("feels_different", [cr.id], {"an": ds["why"].duplicate(), "stärke": snappedf(d, 0.01)})
	s["d"] = snappedf(d, 0.001)
	s["why"] = ds["why"]
	s["esteem"] = snappedf(float(s["esteem"]) * exp(-dt / float(c.get("esteem_s", 1800.0))), 0.0001)
	if d < 0.5 * float(c.get("notice", 0.3)) and absf(float(s["esteem"])) < 0.02:
		cr.looks.erase("self")


static func esteem(cr: Creature) -> float:
	return float((cr.looks["self"] as Dictionary)["esteem"]) if cr.looks.has("self") else 0.0


## Jemand zeigt sichtbar Bewunderung oder Abscheu (Ereignis „regard_shown“, aus LearningSystem.on_observation).
static func on_shown(cr: Creature, obs: Observation, ctx: LifeContext) -> void:
	var c := ctx.m("appearance")
	if c.is_empty() or obs.actor_id == cr.id or obs.actor_id == 0 or str(obs.consequences.get("haltung", "")) == WONDER:
		return          # Staunen ist neutral: es färbt nicht ab und ändert kein Selbstbild
	var sg := 1.0 if str(obs.consequences.get("haltung", "")) == ADMIRE else -1.0
	var st := clampf(float(obs.consequences.get("stärke", 0.5)), 0.0, 1.0) * obs.quality
	if obs.target_id == cr.id:
		if cr.looks.is_empty():
			cr.looks = new_looks(_prior(cr, ctx, c))
		var s: Dictionary = cr.looks.get("self", {"d": 0.0, "why": [], "esteem": 0.0, "bewundert": 0, "gemieden": 0})
		s["esteem"] = snappedf(clampf(float(s["esteem"]) + float(c.get("esteem_gain", 0.3)) * sg * st, -1.0, 1.0), 0.0001)
		var ck := "bewundert" if sg > 0.0 else "gemieden"
		s[ck] = int(s[ck]) + 1
		cr.looks["self"] = s
		var ra: Dictionary = cr.relations.rel.get(obs.actor_id, {})
		if not ra.is_empty():
			ra["shown_me"] = snappedf(clampf(0.5 * float(ra.get("shown_me", 0.0)) + sg * st, -1.0, 1.0), 0.001)
		return
	# Einfluss anderer: nur wer selbst schon etwas Auffälliges bemerkt hat, lässt sich davon beeinflussen – nach Vertrauen
	var rt: Dictionary = cr.relations.rel.get(obs.target_id, {})
	if not rt.has("regard"):
		return
	var g: Dictionary = rt["regard"]
	var lim := float(c.get("social_max", 0.35))
	var tr := clampf((cr.relations.trust(obs.actor_id) - 0.3) / 0.5, 0.0, 1.0)
	g["social"] = snappedf(clampf(float(g["social"]) + float(c.get("social_weight", 0.15)) * tr * sg * st, -lim, lim), 0.0001)


# ── Verhalten (Optionen des EINEN Entscheiders) ─────

## Zeigen (Bewunderung/Abscheu) und Abstand halten. free = Spielraum neben dem Hunger.
static func options(cr: Creature, ctx: LifeContext, free: float) -> Array:
	var out: Array = []
	if cr.looks.is_empty():
		return out
	var c := ctx.m("appearance")
	var now := ctx.now()
	var best := {}
	var near := {}
	var wonder := {}
	for v in cr.visible_creatures:
		if not v["alive"]:
			continue
		var r: Dictionary = cr.relations.rel.get(v["id"], {})
		if not r.has("regard"):
			continue
		var g: Dictionary = r["regard"]
		var x := float(g["r"])
		if str(g["cat"]) == "":
			if not bool(g["wondered"]) and wonder.is_empty() and float(v["d"]) <= float(c.get("show_range_m", 6.0)):
				wonder = {"id": v["id"], "d": float(g["d"])}
			continue
		if float(v["d"]) <= float(c.get("show_range_m", 6.0)) and now >= float(cr.looks.get("show_t", 0.0)) and now >= float(g["shown_t"]) + float(c.get("show_pair_cooldown_s", 300.0)):
			if best.is_empty() or absf(x) > absf(float(best["x"])):
				best = {"id": v["id"], "x": x}
		if x < 0.0 and float(v["d"]) < float(c.get("avoid_range_m", 3.0)) and now >= float(cr.looks.get("avoid_t", 0.0)):
			if near.is_empty() or x < float(near["x"]):
				near = {"id": v["id"], "x": x}
	if best.is_empty() and not wonder.is_empty():        # gerade erst bemerkt: einmal stehen bleiben und hinsehen
		out.append({"id": "show_regard", "goal": "show_regard", "target": wonder["id"], "x": 0.0, "parts": {
			"staunen": float(c.get("wonder_utility", 0.45)) * float(wonder["d"]) * free}})
	if not best.is_empty():
		out.append({"id": "show_regard", "goal": "show_regard", "target": best["id"], "x": best["x"], "parts": {
			("bewunderung" if float(best["x"]) > 0.0 else "abscheu"): float(c.get("show_utility", 0.6)) * absf(float(best["x"])) * free,
			"geselligkeit": 0.15 * cr.personality.v("geselligkeit") * free}})
	if not near.is_empty():
		out.append({"id": "keep_distance", "goal": "keep_distance", "target": near["id"], "x": near["x"], "parts": {
			"abscheu": float(c.get("avoid_utility", 0.5)) * absf(float(near["x"])) * free, "vorsicht": 0.1 * cr.personality.v("vorsicht") * free}})
	return out


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext, why: String) -> Dictionary:
	var c := ctx.m("appearance")
	var t := ctx.creature(int(o["target"]))
	var g: Dictionary = cr.relations.rel.get(int(o["target"]), {}).get("regard", {})
	if t == null or g.is_empty():
		return {"ok": false, "state": "", "reason": "Gegenüber nicht mehr da"}
	var an: String = ", ".join(g["why"]) if not (g["why"] as Array).is_empty() else "ungewohntes Aussehen"
	if str(o["id"]) == "show_regard":
		var what := WONDER if float(o["x"]) == 0.0 else (ADMIRE if float(o["x"]) > 0.0 else AVERSE)
		var r := ctx.executor.request(cr.id, "show_regard", t.id, null, {"haltung": what, "stärke": snappedf(absf(float(o["x"])), 0.01), "an": g["why"].duplicate()})
		if not r["result"].ok:
			return {"ok": false, "state": "", "reason": r["result"].message}
		return {"ok": true, "state": VERB[what][0], "reason": "%s #%d: %s. %s" % [VERB[what][1], t.id, an, why]}
	# Abstand halten: vom anderen weg, solange dort Boden ist
	cr.looks["avoid_t"] = snappedf(ctx.now() + float(c.get("avoid_cooldown_s", 30.0)), 0.001)
	var away := cr.position - t.position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var p := cr.position + away.rotated(Vector3.UP, turn) * float(c.get("avoid_step_m", 3.5))
		if not ctx.nav.in_bounds(ctx.nav.world_to_col(p)) or not ctx.nav.is_walkable(ctx.nav.world_to_col(p)):
			continue
		var m := ctx.executor.request(cr.id, "move_to", 0, Vector3(p.x, cr.position.y, p.z), {"arrive_radius_m": 0.8})
		if m["result"].ok:
			return {"ok": true, "state": "hält_abstand", "reason": "Hält Abstand zu #%d: %s. %s" % [t.id, an, why]}
	return {"ok": false, "state": "", "reason": "kein freier Weg vom Gegenüber weg"}


# ── Texte für Fenster und Modellkontext ─────────────

static func label(cat: String) -> String:
	return {ADMIRE: "Bewunderung", AVERSE: "Abscheu", WONDER: "Staunen"}.get(cat, "keine Haltung")


## „Bewunderung +0,42 – Kupfer (Brust); Neigung +0,30, Gewöhnung 80 %, andere +0,05, Erfahrung +0,10“
static func text(g: Dictionary, c: Dictionary) -> String:
	return ("%s %+.2f – %s (Neigung %+.2f: Neugier/Vorsicht %+.2f, Stimmung %+.2f; ungewohnt %.0f %%, noch %.0f %% neu; andere %+.2f; Erfahrung %+.2f)" % [
		label(str(g["cat"])), float(g["r"]), ", ".join(g["why"]) if not (g["why"] as Array).is_empty() else "Aussehen", float(g["t0"]), float(g["open"]), float(g["mood"]),
		float(g["d"]) * 100.0, habit(float(g["seen"]), c) * 100.0, float(g["social"]), float(g.get("exp", 0.0))]).replace(".", ",")


static func self_text(cr: Creature) -> String:
	if not cr.looks.has("self"):
		return ""
	var s: Dictionary = cr.looks["self"]
	var e := float(s["esteem"])
	var mood := "unberührt" if absf(e) < 0.1 else ("fühlt sich bewundert" if e > 0.0 else "fühlt sich gemieden")
	return "%s%s · Bewunderung gesehen %d, Abscheu gesehen %d (Selbstbild %s)" % [
		"Merkt: ich bin anders – %s; " % ", ".join(s["why"]) if not (s["why"] as Array).is_empty() else "", mood, int(s["bewundert"]), int(s["gemieden"]), ("%+.2f" % e).replace(".", ",")]
