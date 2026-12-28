class_name LiteracySystem
extends RefCounted
## Alpha 1.16 (Prompt 11 §3, §5–6, §14, §16): Zeichenkenntnis eines einzelnen Wesens. Liegt im Geist des Wesens
## (cr.tech["signs"]: System → Zeichen → {c Kenntnis 0..1, src Herkunft, from Wesen, t}); Zugehörigkeit zu einer Gruppe oder
## Nähe zu einem Buch gibt keine. Gelernt wird nur durch eigenes Prägen, Unterricht, gemeinsames Lesen, Vergleich zweier
## Aufzeichnungen und schrittweises Entschlüsseln aus eigenem Wissen. Ungeübt verblasst sie (Halbwertszeit).

static func lcfg(ctx: LifeContext) -> Dictionary:
	return ctx.writing.cfg.get("literacy", {}) if ctx.writing != null else {}


static func _rec(cr: Creature, sys: int) -> Dictionary:
	var all: Dictionary = cr.tech.get("signs", {})
	return all.get(str(sys), {})


## Jetzige Kenntnis eines Zeichens (mit Vergessen seit dem letzten Gebrauch).
static func conf(ctx: LifeContext, cr: Creature, sys: int, sid: int) -> float:
	var e: Dictionary = _rec(cr, sys).get(str(sid), {})
	if e.is_empty():
		return 0.0
	var day_s := float(ctx.c("day_night").get("day_length_s", 600.0))
	var hl := float(lcfg(ctx).get("half_life_days", 90.0)) * day_s
	return float(e["c"]) * pow(0.5, maxf(0.0, ctx.now() - float(e["t"])) / maxf(1.0, hl))


static func knows(ctx: LifeContext, cr: Creature, sys: int, sid: int) -> bool:
	return conf(ctx, cr, sys, sid) >= float(lcfg(ctx).get("understand", 0.5))


## Kenntnis erhöhen. Rückgabe die neue Kenntnis.
static func learn(ctx: LifeContext, cr: Creature, sys: int, sid: int, gain: float, src: String, from: int) -> float:
	var now_c := conf(ctx, cr, sys, sid)
	var all: Dictionary = cr.tech.get("signs", {})
	var rec: Dictionary = all.get(str(sys), {})
	var old: Dictionary = rec.get(str(sid), {})
	var c := clampf(now_c + gain, 0.0, 1.0)
	rec[str(sid)] = {"c": snappedf(c, 1e-6), "src": src if old.is_empty() else str(old["src"]), "from": from if old.is_empty() else int(old["from"]), "t": ctx.now()}
	all[str(sys)] = rec
	cr.tech["signs"] = all
	return c


## Gebrauch (Lesen, Schreiben) frischt auf.
static func use(ctx: LifeContext, cr: Creature, sys: int, sid: int) -> void:
	if conf(ctx, cr, sys, sid) > 0.0:
		learn(ctx, cr, sys, sid, float(lcfg(ctx).get("use_gain", 0.08)), "", 0)


static func known_signs(ctx: LifeContext, cr: Creature, sys: int) -> Array:
	var out: Array = []
	for k in _rec(cr, sys):
		if knows(ctx, cr, sys, int(str(k))):
			out.append(int(str(k)))
	out.sort()
	return out


## Anteil des Zeichensystems, den das Wesen versteht (0..1).
static func share(ctx: LifeContext, cr: Creature, sys: int) -> float:
	if ctx.writing == null or not ctx.writing.symbols.systems.has(sys):
		return 0.0
	var n: int = (ctx.writing.symbols.systems[sys]["signs"] as Dictionary).size()
	return float(known_signs(ctx, cr, sys).size()) / float(maxi(1, n))


## Zeichensystem, in dem das Wesen schreibt: das mit den meisten verstandenen Zeichen (0 = kennt keins).
static func main_system(ctx: LifeContext, cr: Creature) -> int:
	var best := 0
	var bn := 0
	for k in SaveManager.sorted_keys(cr.tech.get("signs", {})):
		var n := known_signs(ctx, cr, int(str(k))).size()
		if n > bn:
			bn = n
			best = int(str(k))
	return best


## Zeichen des Wesens für eine Bedeutung (0 = keins).
static func sign_for(ctx: LifeContext, cr: Creature, sys: int, meaning: String) -> int:
	for sid in ctx.writing.symbols.find(sys, meaning):
		if knows(ctx, cr, sys, int(sid)):
			return int(sid)
	return 0


## Zahlbündel, die das Wesen in diesem System schreiben kann.
static func bundles(ctx: LifeContext, cr: Creature, sys: int) -> Array:
	var out: Array = [1]
	for sid in known_signs(ctx, cr, sys):
		var m: String = ctx.writing.symbols.meaning(sys, int(sid))
		if m.begins_with("zahl:"):
			var v := int(m.substr(5))
			if not v in out:
				out.append(v)
	return out


## Unterrichtseinheit (§14): der Lehrer erklärt Zeichen, die er selbst versteht, einem Lernenden in Wahrnehmungsweite.
## Danach lässt er sie den Lernenden benennen: Die Rückmeldung ist das Einzige, was der Lehrer über den Lernerfolg weiß.
static func teach(ctx: LifeContext, teacher: Creature, learner: Creature, sys: int, sids: Array) -> Dictionary:
	var lc := lcfg(ctx)
	var taught: Array = []
	for s in sids.slice(0, int(lc.get("signs_per_lesson", 5))):
		var sid := int(s)
		var tc := conf(ctx, teacher, sys, sid)
		if tc < float(lc.get("understand", 0.5)):
			continue                     # nur, was der Lehrer tatsächlich kennt
		var gain := float(lc.get("teach_gain", 0.45)) * tc * (0.7 + 0.6 * learner.personality.v("neugier"))
		learn(ctx, learner, sys, sid, gain, "unterricht", teacher.id)
		use(ctx, teacher, sys, sid)
		taught.append(sid)
	if taught.is_empty():
		return {"ok": false, "message": "der Lehrer kennt diese Zeichen selbst nicht"}
	var right := 0
	for sid in taught:
		if learner.rng.randf() < conf(ctx, learner, sys, int(sid)):
			right += 1
	var lt: Dictionary = teacher.tech.get("sign_lessons", {})
	var e: Dictionary = lt.get(str(learner.id), {"asked": 0, "right": 0, "t": 0.0})
	e["asked"] = int(e["asked"]) + taught.size()
	e["right"] = int(e["right"]) + right
	e["t"] = ctx.now()
	lt[str(learner.id)] = e
	teacher.tech["sign_lessons"] = lt
	return {"ok": true, "taught": taught, "right": right, "message": "%d Zeichen erklärt, %d davon richtig benannt" % [taught.size(), right]}


## Schrittweises Entschlüsseln (§16): ein Abschnitt mit GENAU EINER unverstandenen Zeichenart. Kandidaten sind nur Inhalte,
## die das Wesen selbst kennt (Verfahren mit derselben Folge an allen verstandenen Stellen). Passt genau einer, gilt die
## Bedeutung als vermutet (unsicher, unter der Verstehensschwelle, bis ein zweiter Beleg kommt); sonst bleibt es offen.
static func decipher(ctx: LifeContext, cr: Creature, sys: int, sec: Dictionary) -> Dictionary:
	var lc := lcfg(ctx)
	var toks: Array = sec["tokens"]
	var unknown := 0
	var meanings: Array = []
	for i in toks.size():
		var sid := int(toks[i])
		if sid != 0 and knows(ctx, cr, sys, sid) and DocumentSystem.token_legible(ctx, sec, i):
			meanings.append(ctx.writing.symbols.meaning(sys, sid))
		else:
			if sid == 0 or not DocumentSystem.token_legible(ctx, sec, i):
				return {"ok": false, "message": "Stellen sind unleserlich"}
			if unknown != 0 and unknown != sid:
				return {"ok": false, "message": "zu viele unbekannte Zeichen"}
			unknown = sid
			meanings.append("")
	if unknown == 0:
		return {"ok": false, "message": "nichts zu entschlüsseln"}
	if meanings.count("") == meanings.size():
		return {"ok": false, "message": "kein bekanntes Zeichen als Anhalt"}
	var cand := {}
	for key in SaveManager.sorted_keys(cr.tech["procedures"]):
		var e: Dictionary = cr.tech["procedures"][key]
		if ProceduralKnowledge.level_index(str(e["level"])) < 1:
			continue
		var enc := DocumentContent.encode({"type": "verfahren", "key": key, "result": "gut"}, [1])
		var m: Array = enc["meanings"]
		if m.size() != meanings.size() or str(enc["fmt"]) != str(sec.get("fmt", "")):
			continue
		var fits := true
		var guess := ""
		for i in m.size():
			if meanings[i] == "":
				if guess != "" and guess != str(m[i]):
					fits = false
				guess = str(m[i])
			elif str(meanings[i]) != str(m[i]):
				fits = false
		if fits and guess != "":
			cand[guess] = true
	if cand.size() != 1:
		return {"ok": false, "message": "kein eindeutiger Schluss (%d Möglichkeiten)" % cand.size()}
	var g: String = cand.keys()[0]
	if ctx.writing.symbols.meaning(sys, unknown) != g:
		# Der Schluss ist falsch (ähnlicher Vorgang, anderer Inhalt) – das merkt das Wesen nicht; es behält eine Vermutung ohne
		# Wirkung auf das Verstehen (die Kenntnis eines Zeichens bezieht sich immer auf seine wirkliche Bedeutung)
		var wrong: Dictionary = cr.tech.get("sign_guesses", {})
		wrong["%d:%d" % [sys, unknown]] = g
		cr.tech["sign_guesses"] = wrong
		return {"ok": true, "sid": unknown, "guess": g, "right": false, "message": "vermutet „%s“" % SymbolSystem.label(g)}
	var first := conf(ctx, cr, sys, unknown) <= 0.0
	var c := learn(ctx, cr, sys, unknown, float(lc.get("decipher_conf", 0.35)) if first else float(lc.get("decipher_confirm", 0.25)), "erschlossen", 0)
	return {"ok": true, "sid": unknown, "guess": g, "right": true, "conf": c, "message": "vermutet „%s“ (%.0f %%)" % [SymbolSystem.label(g), c * 100.0]}


## Vergleich zweier Aufzeichnungen desselben Inhalts: ein Abschnitt in verstandener Schrift (a) und einer in fremder (b) mit
## gleicher Art und gleicher Zeichenzahl. Jedes Paar ist ein Anhalt; ob b wirklich dasselbe sagt, weiß das Wesen nicht.
static func compare(ctx: LifeContext, cr: Creature, sys_a: int, sec_a: Dictionary, sys_b: int, sec_b: Dictionary) -> Dictionary:
	var ta: Array = sec_a["tokens"]
	var tb: Array = sec_b["tokens"]
	if str(sec_a["type"]) != str(sec_b["type"]) or ta.size() != tb.size() or sys_a == sys_b:
		return {"ok": false, "message": "die Aufzeichnungen passen nicht zueinander"}
	var n := 0
	for i in ta.size():
		if int(ta[i]) == 0 or int(tb[i]) == 0 or not knows(ctx, cr, sys_a, int(ta[i])):
			continue
		if ctx.writing.symbols.meaning(sys_a, int(ta[i])) == ctx.writing.symbols.meaning(sys_b, int(tb[i])):
			learn(ctx, cr, sys_b, int(tb[i]), float(lcfg(ctx).get("compare_gain", 0.3)), "verglichen", 0)
			n += 1
	return {"ok": n > 0, "signs": n, "message": "%d Zeichen im Vergleich zugeordnet" % n}
