class_name ActionPoses
extends RefCounted
## Alpha 1.9: Arbeitsbewegungen für Handlungen, die selbst keine Pose liefern (a.state["anim"], WorkMotion). Reine Darstellung: gelesen werden
## nur Art, Dauer und Ziel der laufenden Handlung, die Simulation merkt nichts davon. Ohne diese Zuordnung stünden die Wesen beim Schlagen,
## Drehen, Schaben oder Malen still da.
##
## TABLE: Handlung oder „Handlung:op“ (Unterart aus params.op) → [Pose, Dauer einer Wiederholung in s]. Posen wie im CreatureAnimator: strike (schlagen), dig (in den Boden arbeiten),
## assemble (beide Hände), assemble_one (eine Hand reibt, schabt, streicht), place (einsetzen), pour, grasp.
const TABLE := {
	"knap": ["strike", 1.0], "drum": ["strike", 0.6], "attack_animal": ["strike", 0.9], "throw": ["strike", 0.9],
	"abrade": ["assemble_one", 0.8], "paint": ["assemble_one", 1.0], "butcher": ["assemble_one", 0.9],
	"hide_work": ["assemble", 1.0], "fiber_work": ["assemble", 1.0], "bow": ["assemble", 1.0], "build_ladder": ["assemble", 1.0],
	"place_ladder": ["place_two", 1.6], "fish": ["place", 1.8], "take_bulk": ["dig", 1.2], "deposit_biological_part": ["place", 1.6],
	"deposit_food": ["place", 1.4], "bring_biomass_to_bed": ["place", 1.4], "contribute_to_founding": ["place", 1.4],
	# Alpha 1.9
	"fiber_work:gather": ["place", 1.2], "hide_work:split": ["strike", 1.0], "hide_work:scrape": ["assemble_one", 0.8],
	"bow:shoot": ["assemble", 1.4],
	# Alpha 1.10
	"fire:drill": ["assemble", 0.5], "fire:strike": ["strike", 0.9], "fire:light": ["place", 1.6], "fire:feed": ["place", 1.4],
	# Alpha 1.11
	"feed_animal": ["place", 1.4], "attach_carrying_gear": ["place_two", 1.6], "load_animal": ["place_two", 1.6],
	"unload_animal": ["place_two", 1.6], "coat_tablet": ["assemble_one", 1.0], "collect_seed": ["place", 1.2], "dry_food": ["place", 1.6],
	"ferment_food": ["assemble", 1.0], "harvest_hive": ["place", 1.4], "harvest_part": ["place", 1.2], "make_candle": ["assemble", 1.2],
	"place_hive": ["place_two", 1.6], "prepare_soil": ["dig", 1.1], "press_oil": ["strike", 0.9], "render_fat": ["place", 1.6],
	"salt_food": ["assemble_one", 1.0], "scrape_salt": ["assemble_one", 0.9], "seal_container": ["assemble_one", 1.0],
	"smoke_food": ["place", 1.6], "sow_seed": ["place", 1.2], "take_ferment": ["place", 1.4], "tan_hide": ["assemble", 1.0],
	"water_plant": ["pour", 2.0],
	# Alpha 1.12
	"collect_for_project": ["place", 1.4], "connect_building_parts": ["assemble", 1.0], "repair_connection": ["assemble", 1.0],
	"put_on_shelf": ["place", 1.4], "withdraw_from_storage": ["place", 1.4], "spin": ["assemble", 0.8], "weave": ["assemble", 1.0],
	"lever_lift": ["dig", 1.4], "exchange_items": ["place", 1.4],
	# Alpha 1.13
	"apply_glaze": ["assemble_one", 1.0], "blow_air": ["compact", 1.2], "coat_poison": ["assemble_one", 1.0], "dye": ["assemble", 1.2],
	"extract_add": ["place", 1.4], "extract_take": ["place", 1.4], "form_clay": ["assemble", 0.8], "insert_handle": ["place", 1.6],
	"load_kiln": ["place", 1.6], "make_bellows": ["assemble", 1.0], "make_pit_kiln": ["dig", 1.2], "mix_glass_batch": ["assemble", 0.9],
	"mix_mortar": ["assemble", 0.9], "scrape_potash": ["assemble_one", 0.9], "shape_glass": ["assemble", 1.0], "slake_lime": ["pour", 2.0],
	"tan_bark": ["assemble", 1.0], "wet_clay": ["assemble", 1.0],
	# Alpha 1.14
	"care_procedure": ["assemble_one", 1.0], "clean_wound": ["assemble_one", 1.0], "cover_wound": ["assemble_one", 1.0],
	"open_gate": ["place", 1.4], "close_gate": ["place", 1.4], "latch_gate": ["place", 1.4], "push_gate": ["strike", 1.0],
	"release_captive": ["assemble", 1.0],
	# Alpha 1.15
	"cover_crucible": ["place", 1.4], "uncover_crucible": ["place", 1.4], "haft_tool": ["assemble", 1.0], "join_mold": ["assemble", 1.2],
	"open_mold": ["assemble", 1.2], "pick_prills": ["place", 0.9], "roll_pipe": ["assemble", 1.0], "skim_slag": ["assemble_one", 1.0],
	"solder_parts": ["assemble_one", 1.0], "wash_ore": ["assemble", 1.0],
	# Alpha 1.19
	"make_tongs": ["assemble", 1.0], "grip_tongs": ["place", 1.4], "release_tongs": ["place", 1.4], "cut_iron": ["strike", 0.8], "quench": ["place", 1.6],
	"temper_iron": ["place", 1.8], "draw_wire": ["place_two", 1.2], "strand_wire": ["assemble", 0.9], "make_mail": ["assemble", 0.8],
	# Alpha 1.16
	"write_record": ["assemble_one", 0.6], "mark_surface": ["assemble_one", 0.8], "copy_record": ["assemble_one", 0.6], "read_record": ["place_two", 3.0],
	"organize_collection": ["place", 1.4], "make_ruler": ["assemble_one", 0.7], "build_raft": ["assemble", 0.9], "slice_log": ["strike", 0.9], "bore_wheel": ["assemble_one", 0.7], "build_cart": ["assemble", 0.9], "hitch_cart": ["place_two", 1.4], "unhitch_cart": ["place_two", 1.4], "push_cart": ["place_two", 0.8], "load_cart": ["place", 1.4], "unload_cart": ["place", 1.4], "grease_cart": ["assemble_one", 0.9], "place_ramp": ["place_two", 1.4], "load_lift": ["place", 1.4], "unload_lift": ["place", 1.4], "crank_lift": ["place_two", 0.8], "hollow_log": ["strike", 0.9], "launch_boat": ["place_two", 1.4], "rig_sail": ["assemble", 0.9], "fit_keel": ["assemble", 0.9], "stow_cargo": ["place", 1.4], "unload_cargo": ["place", 1.4], "sail_boat": ["place_two", 0.8], "measure_length": ["place_two", 1.8], "build_balance": ["assemble", 1.2],
	"weigh_items": ["place", 1.6], "notch_day": ["assemble_one", 0.7], "mix_ink": ["assemble", 0.9], "soak_fibers": ["place_two", 1.6], "beat_pulp": ["strike", 0.8],
	"form_sheet": ["place_two", 1.8], "press_sheet": ["compact", 1.2], "make_papyrus": ["strike", 0.9], "stretch_parchment": ["assemble", 1.2], "bind_book": ["assemble", 1.0],
}
const NEAR_M := 1.6            # weiter entfernte Ziele: Bewegung vor dem Körper


## Eintrag zur laufenden Handlung: erst Handlung mit Unterart, dann Handlung; [] = keine Zuordnung.
static func entry(a: GameAction) -> Array:
	if a == null:
		return []
	return TABLE.get("%s:%s" % [a.type, str(a.params.get("op", ""))], TABLE.get(a.type, []))


## Antriebsdaten für den Animator {pose, phase, u, contacts, target} oder {} (keine Zuordnung).
static func drive(a: GameAction, cr: Creature, ctx: LifeContext) -> Dictionary:
	var en := entry(a)
	if en.is_empty():
		return {}
	var pose := str(en[0])
	var period := maxf(0.2, float(en[1]))
	if pose in CreatureAnimator.TWO_HAND_ANIMS and ToolUseSystem.grasp_hands(cr) < 2:
		pose = "assemble_one" if pose == "assemble" else "place"
	var n := int(a.elapsed_s / period)
	var f := fmod(a.elapsed_s, period) / period
	var phase := "work"
	var u := f
	match pose:
		"strike", "dig", "compact":
			phase = "work" if f < 0.8 else "contact"
			u = minf(1.0, f / 0.8)
		"assemble", "assemble_one":
			phase = "prepare" if a.elapsed_s < 0.3 else "work"
			u = minf(1.0, a.elapsed_s / 0.3)
		_:
			phase = "prepare" if f < 0.35 else ("work" if f < 0.65 else "recover")
			u = f / 0.35 if f < 0.35 else ((f - 0.35) / 0.3 if f < 0.65 else (f - 0.65) / 0.35)
	var p := target_point(a, cr, ctx)
	return {"pose": pose, "phase": phase, "u": u, "contacts": n, "target": [p.x, p.y, p.z]}


## Punkt, an dem gearbeitet wird: das Ziel in Reichweite, sonst eine Stelle vor dem Wesen.
static func target_point(a: GameAction, cr: Creature, ctx: LifeContext) -> Vector3:
	var fwd := Vector3(sin(cr.heading), 0, cos(cr.heading))
	var front := cr.position + fwd * 0.35 + Vector3(0, 0.12, 0)
	var t = null
	if a.target_id != 0 and a.target_id != cr.id and a.target_id != cr.held_object_id:
		t = ctx.position_of(a.target_id)
	if t == null and typeof(a.target_pos) == TYPE_VECTOR3 and (a.target_pos as Vector3) != Vector3.ZERO:
		t = a.target_pos
	if t == null:
		return front
	var d := ctx.distance_xz(cr.position, t)
	if d < 0.05 or d > NEAR_M:
		return front
	return (t as Vector3) + Vector3(0, 0.05, 0)


## Blickrichtung beim Arbeiten (nur Darstellung): zum Ziel in Reichweite, sonst wie das Wesen steht.
static func view_heading(a: GameAction, cr: Creature, ctx: LifeContext) -> float:
	if entry(a).is_empty():
		return cr.heading
	var p := target_point(a, cr, ctx)
	var v := Vector2(p.x - cr.position.x, p.z - cr.position.z)
	return atan2(v.x, v.y) if v.length() > 0.08 else cr.heading
