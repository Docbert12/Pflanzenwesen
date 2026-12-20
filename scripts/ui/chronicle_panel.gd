class_name ChroniclePanel
extends PanelContainer
## Alpha 1.8 (D4): Erfindungs-Chronik (Taste J) – Spielerwissen, die Wesen sehen sie nicht. Oben die Chronik (erkannt an
## tatsächlichen Ergebnissen; Herkunft selbst entdeckt / gelernt / Modellvorschlag; eigene Erfindungen mit Ablauf), darunter
## der Ideenkatalog als Nachschlagewerk (Leitlinie: im Spiel möglich vs. noch nicht). Nichts wird freigeschaltet.
## Text in statischen Funktionen (chronicle_text, catalog_text), damit er ohne Oberfläche prüfbar ist.

var text: RichTextLabel
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.04, 0.93)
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
	text.text = chronicle_text(life) + "\n\n" + catalog_text(life, 12)


static func chronicle_text(life: LifeSimulation) -> String:
	var ch: InventionChronicle = life.ctx.chronicle
	var L: Array = ["[b]Erfindungs-Chronik[/b] (Taste J) – erkannt an tatsächlichen Ergebnissen, nie an Namen"]
	if ch == null or ch.entries.is_empty():
		L.append("Noch keine Erfindung beobachtet.")
		return "\n".join(L)
	var day := life.ctx.day_night.day_length_s
	for e in ch.entries:
		var title := str(e["named"]) if str(e.get("named", "")) != "" else str(e["invention"])
		var cr: Creature = life.ctx.creatures.get(int(e["creature"]), null)
		L.append("• [b]%s[/b]%s – zuerst %s (#%d), Tag %.1f, %s" % [title, (" (Leitlinie %s)" % str(e["leitlinie_id"])) if str(e.get("leitlinie_id", "")) != "" else (" [i]eigene Erfindung[/i]" if bool(e.get("own", false)) else ""),
			cr.display_name if cr != null else "?", int(e["creature"]), float(e["t"]) / day, str(e["origin"])])
		L.append("    %s" % str(e["text"]))
		if not (e.get("also", []) as Array).is_empty():
			var a: Array = []
			for x in e["also"]:
				a.append("#%d (%s)" % [int(x["creature"]), str(x["origin"])])
			L.append("    auch: " + ", ".join(a))
	return "\n".join(L)


static func catalog_text(_life: LifeSimulation, n: int) -> String:
	var all := IdeaCatalog.all()
	var pos := IdeaCatalog.possible()
	var L: Array = ["[b]Ideenkatalog[/b] (Leitlinie, Nachschlagewerk): %d Erfindungen, davon %d im Spiel physikalisch möglich – nichts wird freigeschaltet" % [all.size(), pos.size()]]
	for e in pos.slice(0, n):
		L.append("  %s – %s" % [str(e["name"]), str(e.get("funktion", ""))])
	if pos.size() > n:
		L.append("  … (%d weitere)" % (pos.size() - n))
	return "\n".join(L)
