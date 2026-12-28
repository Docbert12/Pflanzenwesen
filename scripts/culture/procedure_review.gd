class_name ProcedureReview
extends RefCounted
## Alpha 1.16 (Prompt 11 §17): Fassungen eines Verfahrens an den EIGENEN Ergebnissen messen, nicht an der Beschreibung. Zwei Verfahren sind
## Fassungen voneinander, wenn sie sich in genau einem Teil unterscheiden (z. B. Abschläge lösen mit Stein oder mit Geweih). Verglichen werden
## der Anteil geglückter Versuche und, wenn der gleich ist, die mittlere Dauer der eigenen protokollierten Versuche. Zu wenige Versuche: kein Urteil.

const DELIMS := ":>+"


static func rcfg(ctx: LifeContext) -> Dictionary:
	return ctx.writing.cfg.get("review", {}) if ctx.writing != null else {}


static func parts(key: String) -> Array:
	var out: Array = []
	var p := ""
	for i in key.length():
		if DELIMS.contains(key[i]):
			out.append(p)
			p = ""
		else:
			p += key[i]
	out.append(p)
	return out


static func shape(key: String) -> String:
	var f := ""
	for i in key.length():
		if DELIMS.contains(key[i]):
			f += key[i]
	return f


## Stelle, an der sich zwei Fassungen unterscheiden (≥ 1), 0 = keine Fassungen voneinander.
static func variant_at(a: String, b: String) -> int:
	if a == b or shape(a) != shape(b):
		return 0
	var pa := parts(a)
	var pb := parts(b)
	var at := 0
	for i in pa.size():
		if str(pa[i]) != str(pb[i]):
			if at != 0 or i == 0:
				return 0
			at = i
	return at


## Eigene Ergebnisse: Versuche, geglückt, Anteil, mittlere Dauer (−1 = kein Protokoll mehr da).
static func stats(ctx: LifeContext, cr: Creature, key: String) -> Dictionary:
	var e: Dictionary = cr.tech["procedures"].get(key, {})
	if e.is_empty():
		return {}
	var own: Dictionary = e["own"]
	var n := int(own["attempts"])
	var s := 0.0
	var m := 0
	for xid in e.get("experiments", []):
		var r: ExperimentRecord = ctx.experiments.records.get(int(xid), null) if ctx.experiments != null else null
		if r != null and not r.is_running() and float(r.effort["duration_s"]) > 0.0:
			s += float(r.effort["duration_s"])
			m += 1
	return {"n": n, "k": int(own["successes"]), "rate": float(own["successes"]) / float(maxi(n, 1)), "mean_s": s / float(m) if m > 0 else -1.0}


## Urteil über zwei Fassungen: {} oder {"key" (besser), "over" (schlechter), "at", "by": "sicher"|"schnell"}.
static func compare(ctx: LifeContext, cr: Creature, a: String, b: String) -> Dictionary:
	var at := variant_at(a, b)
	if at == 0:
		return {}
	var c := rcfg(ctx)
	var sa := stats(ctx, cr, a)
	var sb := stats(ctx, cr, b)
	var need := int(c.get("min_attempts", 3))
	if sa.is_empty() or sb.is_empty() or int(sa["n"]) < need or int(sb["n"]) < need:
		return {}
	var gap := float(sa["rate"]) - float(sb["rate"])
	if absf(gap) >= float(c.get("rate_gap", 0.25)):
		return {"key": a if gap > 0.0 else b, "over": b if gap > 0.0 else a, "at": at, "by": "sicher"}
	if float(sa["mean_s"]) > 0.0 and float(sb["mean_s"]) > 0.0:
		var q := float(sa["mean_s"]) / float(sb["mean_s"])
		var tr := float(c.get("time_ratio", 0.75))
		if q <= tr or q >= 1.0 / tr:
			return {"key": a if q < 1.0 else b, "over": b if q < 1.0 else a, "at": at, "by": "schnell"}
	return {}


## Alle Urteile, die ein Wesen aus eigener Erfahrung fällen kann (feste Reihenfolge).
static func all(ctx: LifeContext, cr: Creature) -> Array:
	var out: Array = []
	var keys: Array = SaveManager.sorted_keys(cr.tech["procedures"])
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var r := compare(ctx, cr, str(keys[i]), str(keys[j]))
			if not r.is_empty():
				out.append(r)
	return out


## Anderer Verfahrensschlüssel, bei dem Teil at durch part ersetzt ist.
static func with_part(key: String, at: int, part: String) -> String:
	var ps := parts(key)
	var f := shape(key)
	if at <= 0 or at >= ps.size():
		return key
	ps[at] = part
	var out := str(ps[0])
	for i in f.length():
		out += f[i] + str(ps[i + 1])
	return out
