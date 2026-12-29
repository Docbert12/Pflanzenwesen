class_name Practice
extends RefCounted
## Alpha 1.12 (Prompt 9 §11, Plan S13): begrenzte praktische Fertigkeit. Wiederholte Tätigkeiten werden etwas schneller:
## Zeitfaktor max(min_factor, 1 − gain × log2(1 + Wiederholungen)). Keine Fertigkeit erzeugt Masse oder Energie oder ersetzt
## ein Werkzeug. Tätigkeitsschwerpunkt = häufigste Tätigkeit ab focus_min Wiederholungen (Anzeige, keine Klasse).

const KINDS := {"place_building_part": "bauen", "connect_building_parts": "bauen", "repair_connection": "bauen", "lever_lift": "hebel",
	"drag": "ziehen", "slice_log": "bauen", "bore_wheel": "bauen", "build_cart": "bauen", "spin": "spinnen", "weave": "weben", "deposit_in_storage": "tragen", "deposit_food": "tragen", "sow_seed": "pflanzen",
	"prepare_soil": "pflanzen", "water_plant": "pflanzen", "harvest_part": "pflanzen", "knap": "herstellen", "fiber_work": "herstellen",
	"hide_work": "herstellen", "form_clay": "toepfern", "wet_clay": "toepfern", "make_bellows": "herstellen", "mix_mortar": "bauen", "blow_air": "brennen",
	"load_kiln": "brennen", "wash_ore": "schmelzen", "pick_prills": "schmelzen", "skim_slag": "schmelzen", "pour_into_mold": "schmelzen", "join_mold": "schmelzen",
	"haft_tool": "herstellen", "solder_parts": "herstellen", "roll_pipe": "herstellen", "make_tongs": "herstellen", "cut_iron": "schmieden", "quench": "schmieden", "temper_iron": "schmieden", "draw_wire": "herstellen", "strand_wire": "herstellen", "make_mail": "herstellen",
	"write_record": "schreiben", "copy_record": "schreiben", "mark_surface": "schreiben", "form_sheet": "papier", "press_sheet": "papier", "beat_pulp": "papier"}


static func kind_of(action_type: String) -> String:
	return str(KINDS.get(action_type, ""))


static func note(cr: Creature, kind: String) -> void:
	if cr == null or kind == "":
		return
	var pr: Dictionary = cr.tech.get("practice", {})
	pr[kind] = int(pr.get(kind, 0)) + 1
	cr.tech["practice"] = pr


static func factor(ctx: LifeContext, cr: Creature, kind: String) -> float:
	if cr == null or kind == "":
		return 1.0
	var n := int((cr.tech.get("practice", {}) as Dictionary).get(kind, 0))
	if n <= 0:
		return 1.0
	var sk: Dictionary = BuildingSystem.scfg(ctx).get("skill", {})
	return maxf(float(sk.get("min_factor", 0.65)), 1.0 - float(sk.get("gain", 0.06)) * log(1.0 + float(n)) / log(2.0))


static func focus(ctx: LifeContext, cr: Creature) -> String:
	var pr: Dictionary = cr.tech.get("practice", {})
	var best := ""
	var bn := int(BuildingSystem.scfg(ctx).get("skill", {}).get("focus_min", 5)) - 1
	for k in pr:
		if int(pr[k]) > bn:
			bn = int(pr[k])
			best = str(k)
	return best
