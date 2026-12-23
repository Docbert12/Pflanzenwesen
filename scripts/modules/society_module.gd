class_name SocietyModule
extends SimModule
## Alpha 1.14 (Prompt 10, Fürsorge, D19 „einfache Eingriffe“): Gemeinschaften, Regeln, Ruf, Führung, Religion, Rituale,
## Weitergabe, Ehrlichkeit, Konflikte, Gefangenschaft, Zwang, Abspaltungen und Fürsorge als Modul „society“ (optionaler
## Speicherabschnitt). Läuft auf jeder Karte, tut aber nichts, solange es keinen Vorgang gibt; einzig außergewöhnliche
## Ereignisse (göttliche Eingriffe, Blitzfeuer) werden immer gedeutet, weil Deutungen genau dort entstehen.
## Karte „Lichtung“ ohne Eingriffe: {"society_on": false}, keine Wirkung auf Wesen (Gleichheitsnachweis).
## Die Systeme sind getrennt (eine Quelle je Zustand); ctx.society gibt Handlungen, Verhalten und Oberfläche Zugriff.

var groups := GroupSystem.new()
var norms := NormSystem.new()
var reputation := ReputationSystem.new()
var leadership := LeadershipSystem.new()
var religion := ReligionSystem.new()
var rituals := RitualSystem.new()
var conflicts := ConflictSystem.new()
var confinement := ConfinementSystem.new()
var coercion := CoercionSystem.new()
var honesty := HonestySystem.new()
var care := CareSystem.new()
var ideals := IdealSystem.new()            # D23 b, c: eigene Linie einer Gemeinschaft
var sacrifices := SacrificeSystem.new()    # D23 d: Opferung am Lebensbaum
var cfg: Dictionary = {}
var _pending: Dictionary = {}
var _acc: float = 0.0
var _review_acc: float = 0.0


func _init() -> void:
	id = "society"
	title = "Gemeinschaften, Regeln, Religion, Konflikte, Fürsorge"
	depends_on = ["settlement.community", "life"]
	has_section = true
	section_optional = true
	load_order = 49
	after_load_order = 120


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	cfg = p_life.db.config("society") if p_life != null and p_life.db != null else {}
	_build()
	ctx.society = self


func _build() -> void:
	groups = GroupSystem.new()
	norms = NormSystem.new()
	reputation = ReputationSystem.new()
	leadership = LeadershipSystem.new()
	religion = ReligionSystem.new()
	rituals = RitualSystem.new()
	conflicts = ConflictSystem.new()
	confinement = ConfinementSystem.new()
	coercion = CoercionSystem.new()
	honesty = HonestySystem.new()
	care = CareSystem.new()
	ideals = IdealSystem.new()
	sacrifices = SacrificeSystem.new()
	for s in _systems():
		s.setup(ctx, cfg)


func _systems() -> Array:
	return [groups, norms, reputation, leadership, religion, rituals, conflicts, confinement, coercion, honesty, care, ideals, sacrifices]


## Gibt es irgendeinen sozialen Vorgang?
func any() -> bool:
	for s in _systems():
		if s.active():
			return true
	return false


## Verhalten (Optionen der Wesen) nur auf Karten mit Ökokreislauf oder sobald ein Vorgang existiert, an dem Wesen handeln
## können (Gemeinschaft, Konflikt, Gefangenschaft, Zwang, Wunde). Eine Deutung allein schaltet kein Verhalten ein
## (Werkstatt-Vergleichslauf mit Eingriffen bleibt gleich).
func behavior_enabled() -> bool:
	return (ctx.ecology != null and ctx.ecology.enabled()) or groups.active() or conflicts.active() or confinement.active() or coercion.active() or care.active()


func on_world_built() -> void:
	_build()
	_pending = {}
	_acc = 0.0


func tick(dt: float, _zone: int) -> void:
	care.tick(dt)
	if not any():
		return
	confinement.tick(dt)
	if sacrifices.active():
		sacrifices.tick(dt)
	_acc += dt
	if _acc >= float(cfg.get("step_s", 1.0)) * 30.0:
		_acc = 0.0
		for gid in SaveManager.sorted_keys(groups.groups):
			if (groups.groups[gid] as Dictionary).has("split"):
				groups.split_check(int(gid))
		_review(float(cfg.get("step_s", 1.0)) * 30.0)


## Alle review_s: Mitglieder überdenken, wen sie anerkennen (nur wo es genug Mitglieder gibt), Einfluss schwindet, Linien werden geprüft.
func _review(dt: float) -> void:
	_review_acc += dt
	var every := float(cfg.get("leadership", {}).get("review_s", 120.0))
	if _review_acc < every:
		return
	_review_acc = 0.0
	leadership.decay(every / (ctx.day_night.day_length_s if ctx.day_night != null else 600.0))
	for gid in SaveManager.sorted_keys(groups.groups):
		var g: Dictionary = groups.groups[gid]
		if str(g["status"]) != "aktiv" or (g["members"] as Dictionary).size() < int(cfg.get("leadership", {}).get("review_min_members", 3)):
			continue
		for cid in SaveManager.sorted_keys(g["members"]):
			var cr: Creature = ctx.creatures.get(int(cid), null)
			if cr != null and cr.alive:
				leadership.reconsider(cr, int(gid))
	if ideals.active():
		ideals.review()


## Verteilung wahrgenommener Ereignisse (Perception.broadcast → hier). Ohne Vorgang nur Deutung außergewöhnlicher Ereignisse.
func on_event(ev: Dictionary, perceivers: Array) -> void:
	if not any():
		if religion.extraordinary(ev) != "":
			religion.on_event(ev, perceivers)
		return
	groups.on_event(ev, perceivers)
	norms.on_event(ev, perceivers)
	religion.on_event(ev, perceivers)
	coercion.on_event(ev, perceivers)
	if sacrifices.active():
		sacrifices.on_event(ev, perceivers)
	if ideals.active():
		ideals.on_event(ev, perceivers)


## Prompt 10 §16: Vorschlag einer Baumgründung an die Gemeinschaft. Nur Vorschlag und Antworten – Opfer zählt allein
## das Lebensbaum-Modul (TreeFounding.register über einen gültigen Vorgang).
func propose_founding(by: Creature, gid: int, site: Vector3) -> int:
	return leadership.propose(by, gid, "baumgruendung", {"site": [snappedf(site.x, 0.01), snappedf(site.y, 0.01), snappedf(site.z, 0.01)]})


func save_section() -> Dictionary:
	if not any():
		return {"society_on": false}
	var d := {"society_on": true}
	d["groups"] = groups.to_dict()
	d["norms"] = norms.to_dict()
	d["reputation"] = reputation.to_dict()
	d["leadership"] = leadership.to_dict()
	d["religion"] = religion.to_dict()
	d["rituals"] = rituals.to_dict()
	d["conflicts"] = conflicts.to_dict()
	d["confinement"] = confinement.to_dict()
	d["coercion"] = coercion.to_dict()
	d["honesty"] = honesty.to_dict()
	d["care"] = care.to_dict()
	if ideals.active():
		d["ideals"] = ideals.to_dict()
	if sacrifices.active():
		d["sacrifices"] = sacrifices.to_dict()
	return d


func load_section(d: Dictionary) -> Dictionary:
	_build()
	_pending = d if bool(d.get("society_on", false)) else {}
	return {"ok": true}


## Erst nach allen Abschnitten (Wesen, Projekte, Stücke existieren): Zustand übernehmen, Tore neu sperren.
func after_load() -> Array:
	if _pending.is_empty():
		return []
	var errs: Array = []
	errs.append_array(groups.from_dict(_pending.get("groups", {})))
	errs.append_array(norms.from_dict(_pending.get("norms", {})))
	errs.append_array(reputation.from_dict(_pending.get("reputation", {})))
	errs.append_array(leadership.from_dict(_pending.get("leadership", {})))
	errs.append_array(religion.from_dict(_pending.get("religion", {})))
	errs.append_array(rituals.from_dict(_pending.get("rituals", {})))
	errs.append_array(conflicts.from_dict(_pending.get("conflicts", {})))
	errs.append_array(confinement.from_dict(_pending.get("confinement", {})))
	errs.append_array(coercion.from_dict(_pending.get("coercion", {})))
	errs.append_array(honesty.from_dict(_pending.get("honesty", {})))
	errs.append_array(care.from_dict(_pending.get("care", {})))
	errs.append_array(ideals.from_dict(_pending.get("ideals", {})))
	errs.append_array(sacrifices.from_dict(_pending.get("sacrifices", {})))
	errs.append_array(confinement.after_load())
	_pending = {}
	return errs


func metrics() -> Dictionary:
	return {"groups": groups.groups.size(), "norms": norms.norms.size(), "interpretations": religion.interpretations.size(), "rituals": rituals.rituals.size(),
		"conflicts": conflicts.conflicts.size(), "gates": confinement.gates.size(), "captivity": confinement.cases.size(), "coercion": coercion.relations.size(),
		"wounds": care.wounds.size(), "deceptions": honesty.deceptions.size(), "lines": ideals.ideals.size(), "sacrifices": sacrifices.cases.size()}


func audit() -> Array:
	var out: Array = []
	out.append_array(groups.audit())
	out.append_array(norms.audit())
	out.append_array(confinement.audit())
	out.append_array(care.audit())
	out.append_array(ideals.audit())
	out.append_array(sacrifices.audit())
	return out


func dispose() -> void:
	if ctx != null and ctx.society == self:
		ctx.society = null
	super.dispose()
