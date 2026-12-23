class_name ReputationSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §6, §10, §11): Ruf als Sicht eines einzelnen Wesens auf ein anderes – nur aus eigener Wahrnehmung
## (gesehener Verstoß, gesehene Einhaltung) oder geprüfter Aussage. Wirkt über das Vertrauen der vorhandenen Beziehung
## (RelationshipStore.trust_update); keine zweite Beziehungsverwaltung.
## Dazu Einstellungen zu sichtbaren Merkmalen (Vorurteile, §10): eine Erfahrung mit einem Einzelnen wirkt nur zum Teil
## (generalize) auf die Merkmalsgruppe; widersprechende Erfahrungen korrigieren sie; persönliches Vertrauen bleibt getrennt.

var ctx: LifeContext
var cfg: Dictionary = {}
var views: Dictionary = {}            # Beobachter-ID → {Ziel-ID: {violations, compliance, last_t}}
var attitudes: Dictionary = {}        # Beobachter-ID → {Merkmalsschlüssel: Wert −max_abs … +max_abs}


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not views.is_empty() or not attitudes.is_empty()


## Ruf aus Sicht von cr: −1 … +1 (nur eigene Beobachtungen).
func view(cr: Creature, target: int) -> float:
	var v: Dictionary = views.get(cr.id, {}).get(target, {})
	if v.is_empty():
		return 0.0
	var vi := float(v.get("violations", 0))
	var co := float(v.get("compliance", 0))
	return clampf((co * float(cfg.get("reputation", {}).get("compliance_weight", 0.1)) - vi * float(cfg.get("reputation", {}).get("violation_weight", 0.4))), -1.0, 1.0)


func _rec(obs: int, target: int) -> Dictionary:
	if not views.has(obs):
		views[obs] = {}
	if not views[obs].has(target):
		views[obs][target] = {"violations": 0, "compliance": 0, "last_t": 0.0}
	return views[obs][target]


func violation_seen(obs: Creature, target: int, nid: int) -> void:
	var r := _rec(obs.id, target)
	r["violations"] = int(r["violations"]) + 1
	r["last_t"] = snappedf(ctx.now(), 0.1)
	obs.relations.trust_update(target, false, float(cfg.get("norms", {}).get("sanction_trust_weight", 0.3)), ctx.mind_cfg)
	experience(obs, target, -1.0)


func compliance_seen(obs: Creature, target: int) -> void:
	var r := _rec(obs.id, target)
	r["compliance"] = int(r["compliance"]) + 1
	r["last_t"] = snappedf(ctx.now(), 0.1)
	experience(obs, target, 1.0)


## Merkmalsschlüssel eines Wesens aus sichtbaren Merkmalen (Farbton-Stufe, Größenklasse) – RelationshipStore.visible_traits.
static func trait_key(cr: Creature) -> String:
	var vt := RelationshipStore.visible_traits(cr)
	var col := Color.html(str(vt.get("skin", "#2e7d32")))
	var hue := int(floor(col.h * 6.0)) % 6
	var h := float(vt.get("height_m", 0.85))
	var size := "groß" if h > 1.0 else ("klein" if h < 0.7 else "mittel")
	return "farbe%d_%s_%s" % [hue, size, str(vt.get("leaf_shape", ""))]


## Merkmalsgruppen des anderen aus Sicht von obs: Farbe und Größe wie bisher, dazu jedes Körpermal (Kupfer, Hörner …; D23). Für ein
## Wesen mit eigenem Mal ist auch „unverändert“ eine Gruppe – für Unveränderte ist das einfach ihresgleichen.
const PLAIN := "unveraendert"

func keys_of(obs: Creature, other: Creature) -> Array:
	var ks: Array = [trait_key(other)]
	if not AppearanceSystem.active(ctx):
		return ks
	var mk := AppearanceSystem.marks(AppearanceSystem.look(other, ctx))
	ks.append_array(mk)
	if mk.is_empty() and not AppearanceSystem.marks(AppearanceSystem.look(obs, ctx)).is_empty():
		ks.append(PLAIN)
	return ks


## Erfahrung mit einem Einzelnen (+1 gut, −1 schlecht): wirkt mit generalize auf die Merkmalsgruppen des anderen.
func experience(obs: Creature, other_id: int, sign: float) -> void:
	var other: Creature = ctx.creatures.get(other_id, null)
	if other == null:
		return
	var pc: Dictionary = cfg.get("prejudice", {})
	if not attitudes.has(obs.id):
		attitudes[obs.id] = {}
	var mx := float(pc.get("max_abs", 0.8))
	for key in keys_of(obs, other):
		var a := float(attitudes[obs.id].get(key, 0.0))
		a = clampf(a + float(pc.get("generalize", 0.25)) * sign * (1.0 - absf(a) / mx * 0.5), -mx, mx)
		attitudes[obs.id][key] = snappedf(a, 0.0001)


## Einstellung zu den Merkmalsgruppen eines anderen (Mittel der bekannten Gruppen).
func attitude(obs: Creature, other: Creature) -> float:
	var mine: Dictionary = attitudes.get(obs.id, {})
	if mine.is_empty():
		return 0.0
	var s := 0.0
	var n := 0
	for key in keys_of(obs, other):
		if mine.has(key):
			s += float(mine[key])
			n += 1
	return s / float(n) if n > 0 else 0.0


func to_dict() -> Dictionary:
	var vs := {}
	for o in SaveManager.sorted_keys(views):
		var inner := {}
		for t in SaveManager.sorted_keys(views[o]):
			inner[str(t)] = views[o][t]
		vs[str(o)] = inner
	var at := {}
	for o in SaveManager.sorted_keys(attitudes):
		at[str(o)] = (attitudes[o] as Dictionary).duplicate()
	return {"views": vs, "attitudes": at}


func from_dict(d: Dictionary) -> Array:
	views.clear()
	attitudes.clear()
	for o in d.get("views", {}):
		views[int(o)] = {}
		for t in d["views"][o]:
			views[int(o)][int(t)] = (d["views"][o][t] as Dictionary).duplicate()
	for o in d.get("attitudes", {}):
		attitudes[int(o)] = (d["attitudes"][o] as Dictionary).duplicate()
	return []
