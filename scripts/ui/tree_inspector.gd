class_name TreeInspector
extends PanelContainer
## Alpha 1.6 (Prompt 7 §16, Plan M6): Baumfenster (Taste B) – Ressourcen, Erhaltung, Entwicklungsplätze, Keimlinge,
## Grundbauplan, Aufnahmevorgänge im Wurzelbeet, Nachwuchsbedingungen (mit Grund, warum gerade kein Keim startet),
## Gründungsprojekte und die letzten Jungwesen mit Abstammung. Spielerwissen – nicht Wissen der Wesen.
## Text in einer statischen Funktion (tree_text), damit er ohne Oberfläche prüfbar ist.

var text: RichTextLabel
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.04, 0.93)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = true
	text.custom_minimum_size = Vector2(430, 460)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_font_size_override("bold_font_size", 12)
	add_child(text)


func refresh(life: LifeSimulation, force: bool = false) -> void:
	if text == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 1000:
		return
	_last_ms = Time.get_ticks_msec()
	text.text = tree_text(life)


static func _num(v: float, d: int = 2) -> String:
	return (("%." + str(d) + "f") % v).replace(".", ",")


static func tree_text(life: LifeSimulation) -> String:
	var tm = life.ctx.life_trees
	var L: Array = []
	if tm == null or not tm.enabled:
		L.append("[b]Lebensbaum[/b] – Profil „statisch“")
		L.append("Auf dieser Karte ist der Lebensbaum ein Weltobjekt wie bis Alpha 1.5.1: kein Wurzelbeet, kein Nachwuchs (Gleichheitsnachweis).")
		return "\n".join(L)
	var cfg: Dictionary = life.db.config("life_tree")
	var alive := 0
	for cid in life.ctx.creatures:
		if (life.ctx.creatures[cid] as Creature).alive:
			alive += 1
	L.append("[b]Lebensbäume[/b] (Taste B) · %d lebende Wesen · Grenze %d · Nahrung der Karte %s kJ (%s kJ je Wesen)" % [alive, int(cfg.get("population_limit", 50)),
		_num(tm.available_food_kj(), 0), _num(tm.available_food_kj() / maxf(1.0, float(alive)), 0)])
	for t in tm.trees:
		var tr: LifeTree = t
		var b := tr.balance()
		L.append("")
		L.append("[b]%s[/b] (Nr. %d%s) – Krone %s m² über %d Bodenzellen" % [tr.label, tr.id, (", gegründet aus Projekt #%d" % tr.founded_by) if tr.founded_by != 0 else "", _num(tr.crown_m2, 0), tr.crown_cells.size()])
		L.append("  Vorrat: %s kg Biomasse (TM), %s kg Stickstoff · gebunden %s kg, veratmet %s kg, aus dem Boden %s kg N" % [_num(tr.bio_dm), _num(tr.n_kg, 3),
			_num(float(tr.book["fixed"])), _num(float(tr.book["respired"])), _num(float(tr.book["n_soil"]), 3)])
		L.append("  Erhaltung: %s %% des Vorrats je Biotag · Wurzelbeet: %d Vorgang/Vorgänge (%s kg TM), eingebracht %s kg TM, Verlust %s kg" % [
			_num(100.0 * float(cfg.get("pool", {}).get("rm_per_bioday", 0.002)), 1), tr.bed.size(), _num(tr.bed_dm(), 3), _num(float(tr.book["bed_dm"]), 3), _num(float(tr.book["bed_loss_dm"]), 3)])
		L.append("  Entwicklungsplätze %d/%d belegt · Keime gestartet %d, Jungwesen freigegeben %d · Bilanz TM %s, N %s" % [tr.busy_slots(), tr.slots.size(),
			int(tr.book["seedlings"]), int(tr.book["released"]), str(snappedf(float(b["dm_err"]), 1e-12)), str(snappedf(float(b["n_err"]), 1e-14))])
		for i in tr.slots.size():
			var s: Dictionary = tr.slots[i]
			if s.is_empty():
				L.append("    Platz %d: frei" % (i + 1))
			else:
				L.append("    Platz %d: %s – %s von %s kg TM (%s %%), %s; Körper %s kg; Pausen %d h" % [i + 1, str(s.get("stage_label", "Keim")), _num(float(s["dm"])), _num(float(s["target_dm"])),
					_num(100.0 * float(s["dm"]) / maxf(1e-9, float(s["target_dm"])), 0), str(s.get("status", "")), _num(float(s["mass_kg"]), 1), int(s.get("paused_h", 0))])
		L.append("  Nachwuchsbedingungen: %s" % ("erfüllt – ein Keim startet" if tr.status_text == "" else tr.status_text))
	L.append("")
	L.append("[b]Grundbauplan[/b]: Zweibeiner der Startbevölkerung (Körpergenerator, eigener Startwert je Keim). Vererbung und Mutation folgen mit Alpha 1.7.")
	if not tm.projects.is_empty():
		L.append("")
		L.append("[b]Gründungsprojekte[/b]")
		for p in tm.projects:
			L.append("  #%d%s: %s – Opfer %d/%d, Ressourcen %s kg TM / %s kg N%s" % [int(p["id"]), " (TEST)" if bool(p["test"]) else "", str(p["status"]), (p["victims"] as Array).size(),
				int(cfg.get("founding", {}).get("victims", 50)), _num(float(p["dm"]), 1), _num(float(p["n"]), 2), ("; fehlt: " + "; ".join(p["missing"])) if not (p["missing"] as Array).is_empty() else ""])
	var kids: Array = []
	for cid in tm.lineage.records:
		if int(tm.lineage.records[cid]["generation"]) > 0:
			kids.append(cid)
	if not kids.is_empty():
		L.append("")
		L.append("[b]Jungwesen[/b] (%d, neueste zuerst)" % kids.size())
		kids.sort()
		kids.reverse()
		for cid in kids.slice(0, 8):
			var r: Dictionary = tm.lineage.records[cid]
			var cr: Creature = life.ctx.creatures.get(int(cid), null)
			L.append("  %s (#%d): Baum %d, Generation %d, geboren Tag %s%s" % [str(r["name"]), int(cid), int(r["tree"]), int(r["generation"]),
				_num(float(r["born_t"]) / life.ctx.day_night.day_length_s, 1), "" if cr == null or cr.alive else " – tot (%s)" % str(cr.death.get("cause", ""))])
	return "\n".join(L)
