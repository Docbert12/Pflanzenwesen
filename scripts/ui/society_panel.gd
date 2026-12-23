class_name SocietyPanel
extends PanelContainer
## Alpha 1.14 (Prompt 10 §18): Gemeinschaftsfenster (Taste U). Getrennt dargestellt:
##  Weltfakten        – Gemeinschaften, Mitglieder, Regeln mit Befürwortern/Gegnern, Führung, Rituale mit Ausführungen,
##                      Konfliktverlauf, Gefangenschaft mit Ursache und Zustand aus der Welt, Zwang, Abspaltungen, Wunden;
##  Überzeugungen     – was das ausgewählte Wesen kennt (Regeln mit Quelle, Sicherheit, ob richtig verstanden; Deutungen);
##  Gerüchte          – Gehörtes des ausgewählten Wesens (ClaimEvaluator) mit Status;
##  Spielerdiagnose   – Täuschungen (Weltfakt), missverstandene Regeln, unbemerkte Vorgänge.
## Namen und kurze Texte zur Lesbarkeit; Grundlage bleibt der strukturierte Zustand. Keine Befehle an Wesen.

var text: RichTextLabel
var creature_id: int = 0
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.08, 0.93)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = true
	text.custom_minimum_size = Vector2(480, 480)
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_font_size_override("bold_font_size", 12)
	add_child(text)


func refresh(life: LifeSimulation, force: bool = false) -> void:
	if text == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 800:
		return
	_last_ms = Time.get_ticks_msec()
	text.text = world_text(life) + "\n\n" + belief_text(life, creature_id) + "\n\n" + diagnosis_text(life)


static func _name(ctx: LifeContext, cid: int) -> String:
	var c: Creature = ctx.creatures.get(cid, null)
	return ("%s (#%d)" % [c.display_name, cid]) if c != null and "display_name" in c and str(c.display_name) != "" else "#%d" % cid


static func _ids(a: Array) -> String:
	return ", ".join(a.map(func(x): return "#%d" % int(x))) if not a.is_empty() else "niemand"


static func world_text(life: LifeSimulation) -> String:
	var ctx := life.ctx
	var soc = ctx.society
	var L: Array = ["[b]Gemeinschaften[/b] (Taste U) – [i]Weltfakten[/i]; die Wesen wissen nur, was sie wahrgenommen oder gehört haben."]
	if soc == null:
		L.append("Modul nicht aktiv.")
		return "\n".join(L)
	if not soc.any():
		L.append("Noch kein sozialer Vorgang.")
	for gid in SaveManager.sorted_keys(soc.groups.groups):
		var g: Dictionary = soc.groups.groups[gid]
		var lead: Dictionary = soc.leadership.leader(int(gid))
		var ms: Array = []
		for m in SaveManager.sorted_keys(g["members"]):
			ms.append("#%d" % int(m))
		var sp := ""
		if g.has("split"):
			sp = " · Abspaltung von #%d (%s)%s" % [int(g["split"]["from"]), str(g["split"]["reason"]), ", fortgezogen" if bool(g["split"].get("moved", false)) else ""]
		L.append("  [b]%s[/b] (#%d, %s): Mitglieder %s · Führung %s%s" % [str(g["name"]), int(gid), str(g["status"]), ", ".join(ms),
			("#%d (%d Unterstützer)" % [int(lead["id"]), int(lead["supporters"])]) if int(lead.get("id", 0)) != 0 else "keine anerkannt", sp])
		var inf: Array = []
		for m in SaveManager.sorted_keys(soc.leadership.influence.get(int(gid), {})):
			if soc.leadership.influence_of(int(m), int(gid)) >= 0.05:
				inf.append("#%d %.0f %%" % [int(m), 100.0 * soc.leadership.influence_of(int(m), int(gid))])
		if not inf.is_empty():
			L.append("    Wessen Wort zählt (Einfluss): %s" % ", ".join(inf))
	if not soc.ideals.ideals.is_empty():
		L.append("[b]Eigene Linie[/b] (wer dazugehören soll; jedes Mitglied nimmt selbst Stellung)")
		for did in SaveManager.sorted_keys(soc.ideals.ideals):
			var d: Dictionary = soc.ideals.ideals[did]
			L.append("  #%d „%s“ von #%d in Gemeinschaft #%d: [b]%s[/b] · dafür %s · dagegen %s · geopfert %d" % [int(did), soc.ideals.title(d), int(d["by"]), int(d["group"]), str(d["status"]),
				_ids(soc.ideals.supporters(d)), _ids(soc.ideals.supporters(d, IdealSystem.AGAINST)), (d["sacrificed"] as Array).size()])
	if not soc.sacrifices.cases.is_empty():
		L.append("[b]Opferungen[/b] (Kräfte und Wege rechnet das Spiel; jeder entscheidet selbst)")
		for sid in SaveManager.sorted_keys(soc.sacrifices.cases):
			var s: Dictionary = soc.sacrifices.cases[sid]
			L.append("  #%d #%d fordert %s: [b]%s[/b] · macht mit %s · steht bei %s · %s" % [int(sid), int(s["by"]), _name(ctx, int(s["target"])), str(s["phase"]),
				_ids(s["captors"]), _ids(s["helpers"]), str((s["history"] as Array).back()["text"]) if not (s["history"] as Array).is_empty() else ""])
	if not soc.norms.norms.is_empty():
		L.append("[b]Regeln[/b]")
		for nid in SaveManager.sorted_keys(soc.norms.norms):
			var n: Dictionary = soc.norms.norms[nid]
			L.append("  #%d „%s“ (%s) · bekannt bei %d · dafür %s · dagegen %s · Reaktion: %s" % [int(nid), str(n["expected"]), str(n["status"]),
				(n["known_by"] as Dictionary).size(), str(n["supporters"]), str(n["opponents"]), str(n["sanction"])])
		L.append("  wahrgenommene Verstöße: %d" % soc.norms.violations.size())
	if not soc.religion.interpretations.is_empty():
		L.append("[b]Deutungen[/b] (wer sie vertritt, Quellen)")
		for iid in SaveManager.sorted_keys(soc.religion.interpretations):
			var it: Dictionary = soc.religion.interpretations[iid]
			L.append("  #%d %s · vertreten von %d, bezweifelt von %d · %d eigene Beobachtungen%s" % [int(iid), ReligionSystem.describe(it), (it["supporters"] as Array).size(),
				(it["doubters"] as Array).size(), (it["sources"] as Array).size(), " · geteilt" if soc.religion.shared(int(iid)) else ""])
	if not soc.rituals.rituals.is_empty():
		L.append("[b]Rituale[/b]")
		for rid in SaveManager.sorted_keys(soc.rituals.rituals):
			var r: Dictionary = soc.rituals.rituals[rid]
			var st: Array = []
			for s in r["steps"]:
				st.append(str(s["do"]))
			L.append("  #%d (%s): %s · Erwartung „%s“ · %d Ausführungen, %d gescheitert · Teilnehmer %s" % [int(rid), str(r["status"]), " → ".join(st), str(r["expected"]),
				int(r["runs"]), int(r["failures"]), str(r["participants"])])
	if not soc.conflicts.conflicts.is_empty():
		L.append("[b]Konflikte[/b]")
		for cid in SaveManager.sorted_keys(soc.conflicts.conflicts):
			var c: Dictionary = soc.conflicts.conflicts[cid]
			var steps: Array = []
			for s in (c["steps"] as Array).slice(maxi(0, (c["steps"] as Array).size() - 6)):
				steps.append("#%d %s" % [int(s["by"]), str(s["step"])])
			L.append("  #%d #%d ↔ #%d um „%s“ (%s%s): %s" % [int(cid), int(c["a"]), int(c["b"]), str(c["cause"]), str(c["status"]),
				(", " + str(c["end"]["how"])) if c.has("end") else "", " · ".join(steps)])
	if not soc.confinement.cases.is_empty():
		L.append("[b]Gefangenschaft[/b] (Zustand aus der Welt: Weg, Tor, Wache)")
		for kid in SaveManager.sorted_keys(soc.confinement.cases):
			var k: Dictionary = soc.confinement.cases[kid]
			var g2: Dictionary = soc.confinement.gates.get(int(k["gate"]), {})
			L.append("  #%d %s · Ursache: %s · Zustand: [b]%s[/b] · Tor #%d %s%s · Wache %s" % [int(kid), _name(ctx, int(k["captive"])), str(k["cause"]), soc.confinement.state(int(kid)),
				int(k["gate"]), "zu" if bool(g2.get("closed", false)) else "offen", (", Riegel Schnur #%d" % int(g2["latch"])) if int(g2.get("latch", 0)) != 0 else "",
				("#%d" % int(k["guard"])) if int(k["guard"]) != 0 else "keine"])
	if not soc.coercion.relations.is_empty():
		L.append("[b]Zwang[/b] (Forderung, eigene Entscheidung des Betroffenen)")
		for rid2 in SaveManager.sorted_keys(soc.coercion.relations):
			var z: Dictionary = soc.coercion.relations[rid2]
			var last: String = str((z["decisions"] as Array).back()["choice"]) if not (z["decisions"] as Array).is_empty() else "–"
			L.append("  #%d #%d fordert von #%d Projekt #%d · Drohung wahrgenommen: %s · Status %s · zuletzt „%s“" % [int(rid2), int(z["by"]), int(z["target"]), int(z["project"]),
				"ja" if bool(z["threat_seen"]) else "nein", str(z["status"]), last])
	if not soc.care.wounds.is_empty():
		L.append("[b]Wunden[/b] (Heilung im Gesundheitsmodell)")
		for pid in SaveManager.sorted_keys(soc.care.wounds):
			var ws: Dictionary = soc.care.wounds[pid]
			var parts: Array = []
			for part in SaveManager.sorted_keys(ws):
				var w: Dictionary = ws[part]
				var flags: Array = []
				for f in ["clean", "covered", "sutured", "foreign", "relieved", "rested"]:
					if bool(w.get(f, false)):
						flags.append({"clean": "gereinigt", "covered": "abgedeckt", "sutured": "genäht", "foreign": "Fremdkörper", "relieved": "entlastet", "rested": "geschont"}[f])
				var cr: Creature = ctx.creatures.get(int(pid), null)
				parts.append("%s %.2f (%s)" % [str(part), cr.health.damage_of(str(part)) if cr != null else 0.0, ", ".join(flags) if not flags.is_empty() else "unversorgt"])
			L.append("  %s: %s" % [_name(ctx, int(pid)), "; ".join(parts)])
	return "\n".join(L)


static func belief_text(life: LifeSimulation, cid: int) -> String:
	var ctx := life.ctx
	var soc = ctx.society
	if cid == 0 or not ctx.creatures.has(cid) or soc == null:
		return "[b]Überzeugungen[/b]: ein Wesen auswählen, um zu sehen, was es kennt."
	var cr: Creature = ctx.creatures[cid]
	var L: Array = ["[b]Überzeugungen von %s[/b] [i](individuell)[/i]" % _name(ctx, cid)]
	var gs: Array = soc.groups.groups_of(cid)
	L.append("  Gemeinschaften: %s" % (", ".join(gs.map(func(g): return "#%d" % int(g))) if not gs.is_empty() else "keine"))
	var line: Dictionary = soc.ideals.of_creature(cid)
	if not line.is_empty():
		var st: Dictionary = line["stances"].get(cid, {})
		L.append("  Linie „%s“: %s%s · gehört selbst %s" % [soc.ideals.title(line), str(st.get("a", "hat sie nicht gehört")),
			" (%s, %.2f)" % [str(st["why"]), float(st["u"])] if not st.is_empty() else "", "dazu" if soc.ideals.fits(line, cr) else "nicht dazu"])
	else:
		var w: Dictionary = soc.ideals.wish(cr)
		if not w.is_empty():
			L.append("  wünscht sich: %s (%s)" % ["zurück zum Ursprung" if str(w["kind"]) == IdealSystem.ORIGIN else "nur seinesgleichen", str(w["why"])])
	for nid in SaveManager.sorted_keys(soc.norms.norms):
		var kb: Dictionary = soc.norms.norms[nid]["known_by"].get(cid, {})
		if kb.is_empty():
			continue
		L.append("  Regel #%d: aus „%s“, Sicherheit %.2f%s" % [int(nid), str(kb["source"]), float(kb["certainty"]), "" if bool(kb.get("correct", true)) else " – [color=orange]missverstanden[/color]"])
	for iid in SaveManager.sorted_keys(soc.religion.personal.get(cid, {})):
		L.append("  Deutung #%d %s (Sicherheit %.2f)" % [int(iid), ReligionSystem.describe(soc.religion.interpretations.get(int(iid), {"claim": {"event": "?", "cause": "?", "detail": ""}})),
			float(soc.religion.personal[cid][iid])])
	L.append("[b]Gerüchte[/b] (Gehörtes von %s)" % _name(ctx, cid))
	var hs: Array = cr.ai.get("hearsay", []) if not cr.ai.is_empty() else []
	if hs.is_empty():
		L.append("  nichts Gehörtes")
	for c in hs.slice(maxi(0, hs.size() - 6)):
		L.append("  von #%d: „%s“ – %s" % [int(c["speaker"]), str(c["statement"]), ClaimEvaluator.label(str(c["status"]))])
	return "\n".join(L)


static func diagnosis_text(life: LifeSimulation) -> String:
	var ctx := life.ctx
	var soc = ctx.society
	if soc == null:
		return ""
	var L: Array = ["[b]Spielerdiagnose[/b] [i](den Wesen unbekannt)[/i]"]
	var mis := 0
	for nid in soc.norms.norms:
		for k in soc.norms.norms[nid]["known_by"]:
			if not bool(soc.norms.norms[nid]["known_by"][k].get("correct", true)):
				mis += 1
	L.append("  missverstandene Regelkenntnisse: %d" % mis)
	L.append("  Täuschungen (Weltfakt): %d" % soc.honesty.deceptions.size())
	for d in soc.honesty.deceptions.slice(maxi(0, soc.honesty.deceptions.size() - 4)):
		L.append("    #%d täuschte #%d (Ort %s statt Quelle #%d)" % [int(d["speaker"]), int(d["listener"]), str(d["said_pos"]), int(d["true_food"])])
	L.append("  Eingriffe (Fürsorge): %d Vorgänge" % soc.care.history.size())
	for e in soc.care.history.slice(maxi(0, soc.care.history.size() - 4)):
		L.append("    #%d → #%d %s an %s: %s" % [int(e["by"]), int(e["patient"]), str(e["what"]), str(e["part"]), str(e["note"])])
	L.append("  Behaupteter Besitz an Wesen (ohne Wirkung): %d" % soc.coercion.ownership_claims.size())
	return "\n".join(L)
