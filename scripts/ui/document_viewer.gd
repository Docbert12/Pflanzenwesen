class_name DocumentViewer
extends PanelContainer
## Alpha 1.16 (Prompt 11 §20): Fenster „Aufzeichnungen“ (Taste I). Zwei klar getrennte Ansichten derselben Fläche:
##   Spielerdiagnose  – Zeichen, Bedeutung, Aussage des Autors, Fehler der Abschrift, Quellenkette, Träger und Lesbarkeit;
##   Sicht des Wesens – nur, was das ausgewählte Wesen versteht; unbekannte Zeichen bleiben unbekannt.
## Darunter Lernstand, Vergleich mit einem zweiten Wesen und Sammlungen. Nur Anzeige, keine Befehle an Wesen.

const KIND_NAME := {"tafel": "Tafel", "tafelbuch": "Tafelbuch", "kodex": "Kodex", "blatt": "Blatt", "fels": "Felsgravur", "kerbholz": "Kerbholz", "siegel": "Siegelabdruck"}
const METHOD_NAME := {"ritzen": "geritzt", "gravieren": "in Stein graviert", "eindruecken": "in Ton gedrückt", "wachs": "in Wachs geritzt", "tinte": "mit Tinte", "kerben": "gekerbt"}

var life: LifeSimulation
var creature_id: int = 0
var compare_id: int = 0
var index: int = 0
var _title: Label
var _sheet: SignSheet
var _text: RichTextLabel
var _last_ms: int = -100000


## Fläche mit den gezeichneten Zeichen; unbekannte sind rot, unleserliche blass.
class SignSheet extends Control:
	var forms: Array = []            # [{form, known, leg}]

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.83, 0.74, 0.58))
		var s := 34.0
		var per := maxi(1, int(size.x / s))
		for i in forms.size():
			var f: Dictionary = forms[i]
			var c := Color(0.12, 0.08, 0.05) if bool(f["known"]) else Color(0.75, 0.12, 0.1)
			c.a = clampf(float(f["leg"]), 0.08, 1.0)
			for l in SignTexture.lines(int(f["form"]), float(i % per) * s, float(i / per) * s, s):
				draw_line(l[0], l[1], c, 2.0, true)


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.05, 0.985)
	sb.set_content_margin_all(8)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	for b in [["◀", -1], ["▶", 1]]:
		var bt := Button.new()
		bt.text = str(b[0])
		bt.pressed.connect(func(): index += int(b[1]); refresh(true))
		h.add_child(bt)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 13)
	h.add_child(_title)
	_sheet = SignSheet.new()
	_sheet.custom_minimum_size = Vector2(480, 110)
	v.add_child(_sheet)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.custom_minimum_size = Vector2(480, 380)
	_text.add_theme_font_size_override("normal_font_size", 11)
	_text.add_theme_font_size_override("bold_font_size", 12)
	v.add_child(_text)


func refresh(force: bool = false) -> void:
	if _text == null or life == null or life.ctx.writing == null:
		return
	if not force and Time.get_ticks_msec() - _last_ms < 800:
		return
	_last_ms = Time.get_ticks_msec()
	var w: WritingSystem = life.ctx.writing
	var ds := w.docs.open_docs()
	var cr: Creature = life.ctx.creatures.get(creature_id, null)
	if ds.is_empty():
		_title.text = "Aufzeichnungen (I): noch keine"
		_sheet.forms = []
		_text.text = "[i]Noch hat niemand etwas festgehalten.[/i] Ein Wesen schreibt, wenn ihm etwas gelungen ist und es ein hartes, spitzes Werkzeug und eine glatte Fläche hat (Holz, Stein, weicher Ton).\n\n" + LearningInspector.text(life, creature_id)
	else:
		index = posmod(index, ds.size())
		var doc: Dictionary = ds[index]
		_title.text = "Aufzeichnung %d von %d: #%d" % [index + 1, ds.size(), int(doc["id"])]
		_sheet.forms = forms_of(life, doc, cr)
		_text.text = "\n\n".join([player_text(life, doc), creature_text(life, doc, cr), LearningInspector.text(life, creature_id), LearningInspector.compare_text(life, creature_id, compare_id), KnowledgeCollectionViewer.text(life, creature_id)].filter(func(x): return x != ""))
	_sheet.queue_redraw()


static func forms_of(p_life: LifeSimulation, doc: Dictionary, cr: Creature) -> Array:
	var out: Array = []
	var w: WritingSystem = p_life.ctx.writing
	for s in doc["sections"]:
		for i in (s["tokens"] as Array).size():
			var sid := int(s["tokens"][i])
			out.append({"form": int(w.symbols.sign_of(int(doc["sys"]), sid).get("form", 0)), "leg": float(s["legible"][i]), "known": cr == null or LiteracySystem.knows(p_life.ctx, cr, int(doc["sys"]), sid)})
	return out


static func player_text(p_life: LifeSimulation, doc: Dictionary) -> String:
	var ctx := p_life.ctx
	var w: WritingSystem = ctx.writing
	var L: Array = ["[b]Spielerdiagnose[/b] – %s von #%d, Schrift #%d, Tag %.1f; lesbar %.0f %%" % [KIND_NAME.get(str(doc["kind"]), str(doc["kind"])), int(doc["author"]), int(doc["sys"]), float(doc["t"]) / 600.0, w.docs.legibility(doc) * 100.0]]
	for k in (doc["carriers"] as Array).size():
		var c: Dictionary = doc["carriers"][k]
		var mp: MaterialPiece = ctx.material_pieces.get(int(c["piece"]), null)
		L.append("  Seite %d: %s, %d von %d Plätzen beschrieben (%s)" % [k + 1, "%s #%d" % [ProceduralKnowledge._mat(mp.material_id), mp.id] if mp != null else "[color=#d86]verloren[/color] (%s)" % str(c.get("gone", "")), w.docs.used(doc, k), int(c["cap"]), METHOD_NAME.get(str(c["method"]), str(c["method"]))])
	for i in (doc["sections"] as Array).size():
		var s: Dictionary = doc["sections"][i]
		var m: Array = []
		for t in s["tokens"]:
			m.append(SymbolSystem.label(w.symbols.meaning(int(doc["sys"]), int(t)), ctx) if int(t) != 0 else "–")
		L.append("  Abschnitt %d (%s): %s%s" % [i + 1, DocumentContent.TYPE_LABEL.get(str(s["type"]), str(s["type"])), " · ".join(m), " [i](unfertig)[/i]" if s.has("open") else (" [i](%s)[/i]" % str(s["broken"]) if s.has("broken") else "")])
		if not (s["errors"] as Array).is_empty():
			L.append("    Abschreibfehler: %s" % ", ".join((s["errors"] as Array).map(func(e): return "%s an Stelle %d" % [str(e["kind"]), int(e["at"]) + 1])))
	var ch := w.docs.source_chain(doc)
	if ch.size() > 1:
		L.append("  Quellenkette: %s" % " ← ".join(ch.map(func(x): return "#%d (von #%d)" % [int(x["doc"]), int(x["author"])])))
	return "\n".join(L)


static func creature_text(p_life: LifeSimulation, doc: Dictionary, cr: Creature) -> String:
	if cr == null:
		return "[i]Wähle ein Wesen aus, um seine Sicht zu sehen.[/i]"
	var w: WritingSystem = p_life.ctx.writing
	var L: Array = ["[b]Sicht von Wesen #%d[/b] – nur, was es versteht" % cr.id]
	var author := w.known_author(cr, doc)
	L.append("  Autor: %s" % ("#%d" % author if author != 0 else "unbekannt"))
	for i in (doc["sections"] as Array).size():
		var u := w.understand(cr, doc, doc["sections"][i])
		var m: Array = (u["meanings"] as Array).map(func(x): return SymbolSystem.label(str(x), p_life.ctx) if str(x) != "" else "[color=#d66]?[/color]")
		L.append("  Abschnitt %d: %s%s" % [i + 1, " · ".join(m), "  → %s" % DocumentContent.text(u["statement"], p_life.ctx) if not (u["statement"] as Dictionary).is_empty() else ""])
	return "\n".join(L)
