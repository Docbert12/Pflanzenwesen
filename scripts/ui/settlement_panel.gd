class_name SettlementPanel
extends PanelContainer
## Alpha 1.12 (Prompt 9 §17): Siedlungsübersicht (Taste O) – Spielerwissen, getrennt vom Wissen eines Wesens.
## Räumliche Bereiche (SettlementRegistry), Lager mit tatsächlichen Beständen, Projekte mit Teilaufgaben, Beteiligten und
## fehlendem Material, Besitzansprüche mit Anerkennung und Widerspruch, laufende und abgeschlossene Tauschangebote.
## Mit einem ausgewählten Wesen: was DIESES Wesen davon kennt. Keine Befehle an die Wesen.

var text: RichTextLabel
var creature_id: int = 0
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.05, 0.93)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = true
	text.custom_minimum_size = Vector2(460, 460)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_font_size_override("bold_font_size", 12)
	add_child(text)


func refresh(life: LifeSimulation, force: bool = false) -> void:
	if text == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 700:
		return
	_last_ms = Time.get_ticks_msec()
	text.text = overview_text(life) + ("\n\n" + creature_text(life, creature_id) if creature_id != 0 else "")


static func overview_text(life: LifeSimulation) -> String:
	var ctx := life.ctx
	var L: Array = ["[b]Siedlung[/b] (Taste O) – Spielerüberblick; die Wesen wissen nur, was sie wahrgenommen haben."]
	var ar := SettlementRegistry.areas(ctx)
	L.append("[b]Bereiche[/b]: %d" % ar.size())
	for a in ar:
		var kinds: Array = []
		for it in a["items"]:
			kinds.append(str(it["kind"]))
		L.append("  bei (%.0f, %.0f): %s · Wesen %s" % [(a["center"] as Vector3).x, (a["center"] as Vector3).z, ", ".join(kinds), str(a["beings"])])
	L.append("[b]Lager[/b]: %d" % ctx.storages.size())
	for sid in SaveManager.sorted_keys(ctx.storages):
		var s: StoragePlace = ctx.storages[sid]
		L.append("  #%d %s: %s" % [s.id, s.label, str(StorageSystem.used(ctx, s))])
	if ctx.projects != null:
		L.append("[b]Projekte[/b]: %d" % ctx.projects.projects.size())
		for pid in SaveManager.sorted_keys(ctx.projects.projects):
			var p: Dictionary = ctx.projects.projects[pid]
			var s2: Structure = ctx.structures.get(int(p["site"]), null)
			var tasks: Array = []
			for k in p["tasks"]:
				tasks.append("%s→#%d (%s)" % [k, int(p["tasks"][k]["creature"]), str(p["tasks"][k]["state"])])
			L.append("  #%d %s (%s%s): %d/%d Teile, %d Verbindungen · Beteiligte %s · Aufgaben %s · fehlt %s" % [int(pid), str(p["goal"]), str(p["status"]),
				(", " + str(p["pause_reason"])) if str(p["pause_reason"]) != "" else "", s2.filled() if s2 != null else 0, s2.slots.size() if s2 != null else 0,
				s2.joints.size() if s2 != null else 0, str(p["participants"]), ", ".join(tasks) if not tasks.is_empty() else "–", str((p.get("missing", {}) as Dictionary).keys())])
	if ctx.claims != null:
		L.append("[b]Ansprüche[/b]: %d" % ctx.claims.claims.size())
		for cid in SaveManager.sorted_keys(ctx.claims.claims):
			var c: Dictionary = ctx.claims.claims[cid]
			L.append("  #%d: #%d beansprucht #%d (%s)%s · kennen %s · erkennen an %s · widersprechen %s" % [int(cid), int(c["claimant"]), int(c["object"]), str(c["reason"]), " (beendet)" if bool(c.get("ended", false)) else "", str(c["known_by"]), str(c["ack"]), str(c["disputed"])])
	if ctx.trades != null:
		L.append("[b]Tausch[/b]: %s" % str(ctx.trades.stats))
		for oid in SaveManager.sorted_keys(ctx.trades.offers):
			var o: Dictionary = ctx.trades.offers[oid]
			L.append("  #%d: #%d gibt %s für %s von #%d – %s" % [int(oid), int(o["from"]), str(o["give"]), str(o["want"]), int(o["to"]), str(o["status"])])
	return "\n".join(L)


static func creature_text(life: LifeSimulation, id: int) -> String:
	var ctx := life.ctx
	var cr: Creature = ctx.creatures.get(id, null)
	if cr == null:
		return ""
	var L: Array = ["[b]Wissen von Wesen #%d[/b] (Schwerpunkt: %s)" % [id, Practice.focus(ctx, cr) if Practice.focus(ctx, cr) != "" else "–"]]
	if ctx.projects != null:
		for pid in SaveManager.sorted_keys(ctx.projects.projects):
			var p: Dictionary = ctx.projects.projects[pid]
			if id in p["known_by"]:
				L.append("  kennt Projekt #%d (%s)%s" % [int(pid), str(p["goal"]), " – beteiligt" if id in p["participants"] else ""])
		var tk: Dictionary = ctx.projects.task_of(cr)
		if not tk.is_empty():
			L.append("  eigene Aufgabe: %s (%s)" % [str(tk["key"]), str(tk["task"]["state"])])
	if ctx.claims != null:
		for cid in SaveManager.sorted_keys(ctx.claims.claims):
			var c: Dictionary = ctx.claims.claims[cid]
			if id in c["known_by"]:
				L.append("  kennt Anspruch #%d von #%d auf #%d" % [int(cid), int(c["claimant"]), int(c["object"])])
	L.append("  Übung: %s" % str(cr.tech.get("practice", {})))
	return "\n".join(L)
