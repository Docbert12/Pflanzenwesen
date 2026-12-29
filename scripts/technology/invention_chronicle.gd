class_name InventionChronicle
extends RefCounted
## Alpha 1.8 (Roadmap Muss 7, D4): Erfindungs-Chronik – Spielerwissen, nicht Wissen der Wesen.
## Erkenner prüfen TATSÄCHLICHE Ergebnisse (Geometrie, Messwerte des Produkts, Ereignis), nie Namen. Ein Treffer
## wird mit der Leitlinien-Erfindung (data/generated/leitlinie/erfindungen.json, Name) verknüpft, wenn es sie gibt.
## Eintrag: Erfindung, Wesen, Zeitpunkt, Herkunft (selbst entdeckt / gelernt / Modellvorschlag), Beschreibung.
## Neue, unbekannte Verfahren (ein Verfahrensschlüssel ohne Erkenner) werden als „eigene Erfindung“ mit dem Ablauf
## (Material → Schritte → Ergebnis) festgehalten; der Spieler darf sie benennen (name_entry).
## Regeln: data/config/chronicle.json. Jede Erfindung wird einmal als „zuerst“ vermerkt, weitere Wesen in „auch“.

var entries: Array = []          # [{id, invention, leitlinie_id, creature, t, origin, text, own (bool), named, also: [{creature, t, origin}]}]
var next_id: int = 1
var catalog: Dictionary = {}     # Name → Leitlinien-Eintrag (Ideenkatalog), nicht gespeichert


func load_catalog(path: String = "res://data/generated/leitlinie/erfindungen.json") -> void:
	catalog.clear()
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		for e in d.get("erfindungen", []):
			catalog[str(e.get("name", ""))] = e


## Ereignis aus LifeContext.publish prüfen.
## Alpha 1.15 (V27): Stand das Gerät (Ofen, Tiegel, Form) als Geschenk des Spielers da? Dann sagt es der Eintrag.
const KILN_EVENTS := ["metal_poured", "metal_smelted", "slag_skimmed", "alloy_made", "metal_cast"]
var _note: String = ""


static func _gift_note(ctx: LifeContext, cr: Creature) -> String:
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.origin.begins_with("eingriff:") and ClaySystem.is_body(mp) and ctx.distance_xz(mp.position, cr.position) < 2.5:
			return " – mit geschenktem Gerät (Göttermenü)"
	return ""


func on_event(ctx: LifeContext, ev: Dictionary) -> void:
	var t := str(ev.get("type", ""))
	var cs: Dictionary = ev.get("consequences", {})
	var actor := int(ev.get("actor", 0))
	if actor == 0 or not ctx.creatures.has(actor):
		return
	_note = _gift_note(ctx, ctx.creatures[actor]) if t in KILN_EVENTS else ""
	var rules: Dictionary = ctx.db.config("chronicle").get("rules", {})
	match t:
		"flake_struck":
			var core: MaterialPiece = ctx.material_pieces.get(int(cs.get("core", 0)), null)
			var fl: MaterialPiece = ctx.material_pieces.get(int(cs.get("flake", 0)), null)
			if core != null and int(core.lithic.get("scars", 0)) >= int(rules.get("kernstein_min_scars", 3)):
				_add(ctx, "Kernstein", actor, "Kern #%d mit %d gezielten Abschlägen" % [core.id, int(core.lithic["scars"])], "abschlagen:")
			if fl != null and LithicForm.can(fl, "schneiden", ctx):
				_add(ctx, "Abschlag als Messer", actor, "Abschlag #%d: %s" % [fl.id, LithicForm.summary(fl, ctx)], "abschlagen:")
		"edge_retouched":
			var p: MaterialPiece = ctx.material_pieces.get(int(cs.get("piece", 0)), null)
			if p == null:
				return
			if LithicForm.can(p, "schaben", ctx):
				_add(ctx, "Einfacher Schaber", actor, "Stück #%d: %s" % [p.id, LithicForm.summary(p, ctx)], "abschlagen:")
			var le := LithicForm.longest_edge(p)
			var fk: Array = rules.get("faustkeil_kg", [0.15, 1.5])
			if LithicForm.bifacial_edges(p) >= int(rules.get("faustkeil_min_bifacial_edges", 2)) and p.mass_kg >= float(fk[0]) and p.mass_kg <= float(fk[1]) and float(le["len_m"]) >= float(rules.get("faustkeil_min_edge_m", 0.08)):
				_add(ctx, "Faustkeil", actor, "beidseitig retuschiert (%d Kanten), %.2f kg, Kante %.1f cm" % [LithicForm.bifacial_edges(p), p.mass_kg, float(le["len_m"]) * 100.0], "abschlagen:")
		"material_worked":
			var w: MaterialPiece = ctx.material_pieces.get(int(cs.get("piece", 0)), null)
			if w != null and w.material_id == "wood" and w.shape == "rod" and LithicForm.can(w, "stechen", ctx):
				var name := "Holzspeer" if w.dims_m.x >= float(rules.get("speer_min_len_m", 1.0)) else "Angespitzter Stock"
				_add(ctx, name, actor, "Holzstab #%d, %.2f m, Spitze %.0f°" % [w.id, w.dims_m.x, float(w.lithic.get("tip_deg", 0.0))], "anspitzen:")
			if str(cs.get("op", "")) == "drill" and w != null and int(w.lithic.get("holes", 0)) > 0:
				_add(ctx, "Steinbohrer", actor, "Loch durch #%d (%s)" % [w.id, w.material().display_name], "")
			# Alpha 1.9: Knochenspitze = Ahle, mit Öhr = Knochennadel (Funktion aus der Geometrie)
			if w != null and w.material_id == "bone" and LithicForm.can(w, "nähen", ctx):
				_add(ctx, "Knochennadel mit Öhr", actor, "Nadel #%d: %s" % [w.id, LithicForm.summary(w, ctx)], "anspitzen:")
			elif w != null and w.material_id == "bone" and LithicForm.can(w, "stechen", ctx):
				_add(ctx, "Ahle", actor, "Knochenspitze #%d: %s" % [w.id, LithicForm.summary(w, ctx)], "anspitzen:")
		"cord_twisted":
			if float(cs.get("break_n", 0.0)) >= float(rules.get("schnur_min_n", 20.0)):
				_add(ctx, "Schnur aus Pflanzenfasern", actor, "Schnur %.2f m, hält %.0f N" % [float(cs.get("length_m", 0.0)), float(cs.get("break_n", 0.0))], "")
		"woven":
			match str(cs.get("kind", "")):
				"basket":
					_add(ctx, "Tragekorb", actor, "Korb #%d aus %.0f g Fasern" % [int(cs.get("piece", 0)), float(cs.get("kg", 0.0)) * 1000.0], "flechten:korb")
				"net":
					_add(ctx, "Netz", actor, "Netz #%d" % int(cs.get("piece", 0)), "")
				"mat":
					_add(ctx, "Matte", actor, "Matte #%d" % int(cs.get("piece", 0)), "")
		"painted":
			_add(ctx, "Ockerfarbe", actor, "Farbe %s auf %s" % [str(cs.get("color", "")), str(cs.get("where", ""))], "")
		"drumming":
			if str(cs.get("material", "")) == "wood":
				_add(ctx, "Trommeln auf Holz", actor, "hörbar bis %.0f m" % float(cs.get("hearing_m", 0.0)), "")
		# ── Alpha 1.9: tierische Werkstoffe, Nähen, Körperhülle, Bogen, Jagd ──
		"garment_sewn":
			_add(ctx, "Genähte Kleidung", actor, "Körperhülle #%d aus %d Häuten (deckt %.0f %%)" % [int(ev.get("target", 0)), int(cs.get("hides", 0)), float(cs.get("coverage", 0.0)) * 100.0], "naehen:")
		"garment_worn":
			_add(ctx, "Fellkleidung", actor, "Körperhülle #%d getragen: Dämmung %.3f K·m²/W" % [int(ev.get("target", 0)), float(cs.get("insulation", 0.0))], "naehen:")
		# ── Alpha 1.10: Feuer ──
		"fire_started":
			var why := str(cs.get("why", ""))
			if why.contains("Feuerbohrer"):
				_add(ctx, "Feuerbohren", actor, "Glut durch Reibung, Zunder #%d brennt" % int(cs.get("piece", 0)), "feuer:")
			elif why.contains("Schlagfeuer"):
				_add(ctx, "Schlagfeuer", actor, "Funke aus Feuerstein und Pyrit entzündet Zunder #%d" % int(cs.get("piece", 0)), "feuer:")
			elif why.contains("am Feuer"):
				var tp: MaterialPiece = ctx.material_pieces.get(int(cs.get("piece", 0)), null)
				if tp != null and tp.shape == "rod":
					_add(ctx, "Fackel", actor, "Holzstab #%d am Feuer entzündet (%.2f m)" % [tp.id, tp.dims_m.x], "feuer:")
		"fire_fed":
			_add(ctx, "Feuer nutzen", actor, "Brennstoff #%d ins Feuer gelegt" % int(cs.get("piece", 0)), "feuer:")
		"hearth_made":
			_add(ctx, "Glut tragen", actor, "brennende Fackel #%d zum Lebensbaum getragen" % int(cs.get("piece", 0)), "feuer:")
			_add(ctx, "Feuerstelle", actor, "Feuer an festem Ort beim Lebensbaum", "feuer:")
		# ── Alpha 1.12: Hebel, Bauwerke ──
		"lever_used":
			_add(ctx, "Wippe zum Heben", actor, "%.0f kg über einen Stein als Drehpunkt bewegt (Übersetzung %.1f : 1)" % [float(cs.get("load_kg", 0.0)), float(cs.get("ratio", 0.0))], "hebel:")
		"parts_bound", "part_built_in":
			var stc: Structure = ctx.structures.get(int(cs.get("structure", 0)), null)
			if stc != null and stc.blueprint == "unterstand" and stc.status == "fertig":
				_add(ctx, "Stangenhütte", actor, "Pfosten, Balken und Dach gebunden: %.2f m² überdacht" % BuildingSystem.roof_area(ctx, stc), "bauen:")
			# ── Alpha 1.18: Hebewerke ──
			if stc != null and stc.blueprint in ["aufzug", "winde"] and stc.status == "fertig" and ctx.mechanics != null and ctx.mechanics.lift_spec(stc.id).get("ok", false):
				_add(ctx, "Flaschenzug" if stc.blueprint == "aufzug" else "Haspel", actor, str(ctx.mechanics.lift_spec(stc.id)["why"]), "bauen:")
		# ── Alpha 1.18: Rollen, Rad, Karren, Rampe ──
		"rollers_used":
			_add(ctx, "Rollen unter Lasten", actor, "%.0f kg auf %d runden Stäben gerollt (%.0f N)" % [float(cs.get("load_kg", 0.0)), int(cs.get("rollers", 0)), float(cs.get("force_n", 0.0))], "")
		"wheel_made":
			if float(cs.get("d_m", 0.0)) < 0.14:
				_add(ctx, "Seilrolle", actor, "Scheibe #%d von %.0f cm mit einem Loch von %.0f mm" % [int(ev.get("target", 0)), float(cs.get("d_m", 0.0)) * 100.0, float(cs.get("bore_m", 0.0)) * 1000.0], "")
		"cart_built":
			_add(ctx, "Wagen mit Scheibenrädern", actor, "Karren #%d mit %d Rädern von %.0f cm, trägt %.0f kg" % [int(cs.get("assembly", 0)), int(cs.get("wheels", 0)), float(cs.get("d_m", 0.0)) * 100.0, float(cs.get("cap_kg", 0.0))], "")
		"ramp_placed":
			_add(ctx, "Rampe zum Steintransport", actor, "Rampe von %.2f m für %.2f m Höhe" % [float(cs.get("len_m", 0.0)), float(cs.get("height_m", 0.0))], "")
		# ── Alpha 1.17: Boote (nur eigene, kein Geschenk) ──
		"raft_built":
			if bool(cs.get("afloat", false)):
				_add(ctx, "Floß", actor, "%d Stämme mit Schnur verbunden, es schwimmt" % int(cs.get("logs", 0)), "")
		"dugout_made":
			_add(ctx, "Einbaum", actor, "Stamm #%d ausgehöhlt (%.0f kg)" % [int(ev.get("target", 0)), float(cs.get("kg", 0.0))], "")
		"sail_rigged":
			_add(ctx, "Segelboot", actor, "Stange und %.2f m² Tuch auf ein Boot gesetzt" % float(cs.get("area_m2", 0.0)), "")
		"boat_landed":
			if int(cs.get("paddle", 0)) != 0 and not bool(cs.get("gift", false)):
				_add(ctx, "Paddel", actor, "%.0f m mit #%d in der Hand gepaddelt" % [float(cs.get("m", 0.0)), int(cs.get("paddle", 0))], "")
		# ── Alpha 1.13: Ton, Keramik, Öfen, Kalk ──
		"clay_formed":
			if str(cs.get("technique", "")) == "drehen":
				_add(ctx, "Langsame Töpferscheibe", actor, "%s auf der Scheibe gedreht (Wand %.0f mm)" % [str(cs.get("product", "")), float(cs.get("wall_mm", 0.0))], "toepfern:")
		"clay_dried":
			if str(cs.get("product", "")) == "ziegel" and not bool(cs.get("cracked", false)):
				_add(ctx, "Lehmziegel", actor, "Ziegel #%d geformt und an der Luft getrocknet" % int(ev.get("target", 0)), "toepfern:")
		"clay_fired":
			if bool(cs.get("cracked", false)):
				return
			match str(cs.get("product", "")):
				"gefaess":
					_add(ctx, "Tongefäß", actor, "Gefäß #%d gebrannt – hält Wasser" % int(ev.get("target", 0)), "toepfern:")
				"ziegel":
					_add(ctx, "Gebrannter Ziegel", actor, "Ziegel #%d gebrannt" % int(ev.get("target", 0)), "toepfern:")
				"duese":
					_add(ctx, "Tondüse", actor, "Blasdüse #%d gebrannt" % int(ev.get("target", 0)), "toepfern:")
			match str(cs.get("kiln", "")):
				"grube":
					_add(ctx, "Grubenbrand", actor, "Ton in einer gegrabenen Grube gebrannt (#%d)" % int(ev.get("target", 0)), "toepfern:")
				"ofen":
					_add(ctx, "Töpferofen", actor, "Ton im Ofen mit getrennter Brennkammer gebrannt (#%d)" % int(ev.get("target", 0)), "toepfern:")
		"bellows_made":
			_add(ctx, "Blasebalg", actor, "Hautbalg %.2f m² an einer Tondüse" % float(cs.get("hide_m2", 0.0)), "toepfern:")
		"lime_burnt":
			_add(ctx, "Kalkbrennofen", actor, "%.2f kg Branntkalk gebrannt (%.2f kg CO₂ entwichen)" % [float(cs.get("kg", 0.0)), float(cs.get("co2_kg", 0.0))], "toepfern:")
		"pot_cooked":
			_add(ctx, "Kochgefäß über dem Feuer", actor, "Portion %s im Wasser eines Tongefäßes gegart" % str(cs.get("food", "")), "toepfern:")
		"metal_poured":
			var mold: MaterialPiece = ctx.material_pieces.get(int(cs.get("mold", 0)), null)
			if mold != null and ClaySystem.is_body(mold):
				_add(ctx, "Kupferguss", actor, "Kupfer im eigenen Ofen geschmolzen und in eine gebrannte Tonform gegossen (Guss #%d)" % int(cs.get("cast", 0)), "toepfern:")
		# ── Alpha 1.15: Erz, Verhüttung, Legierungen, Metallwerkzeuge, Bergbau ──
		"ore_crushed":
			_add(ctx, "Erz zerkleinern", actor, "%s auf %.0f mm zerschlagen" % [MetalLore.name_of(str(cs.get("ore", ""))), float(cs.get("grain_mm", 0.0))], "verhuetten:")
		"ore_washed":
			_add(ctx, "Erzwäsche", actor, "%s auf %.0f %% Mineral ausgewaschen" % [MetalLore.name_of(str(cs.get("ore", ""))), float(cs.get("grade", 0.0)) * 100.0], "waschen:")
		"ore_roasted":
			if str(cs.get("ore", "")) == "galena":
				_add(ctx, "Erz rösten", actor, "Bleiglanz an der Luft geröstet, der Schwefel ist ausgetrieben (%.0f g)" % (float(cs.get("kg", 0.0)) * 1000.0), "roesten:")
		# ── Alpha 1.19: Eisen und Stahl ──
		"bloom_made":
			_add(ctx, "Rennofen", actor, "%.0f g Eisen in einer Luppe aus dem Schachtofen" % (float(cs.get("iron_kg", 0.0)) * 1000.0), "rennen:")
		"bloom_forged":
			_add(ctx, "Luppe ausschmieden", actor, "Schlacke aus der Luppe gehämmert: %.0f g %s" % [float(cs.get("kg", 0.0)) * 1000.0, MetalLore.name_of(str(cs.get("material", "")))], "ausschmieden:")
			if str(cs.get("material", "")) == "iron":
				_add(ctx, "Schmiedeeisen", actor, "zähes Eisen mit %.2f %% Kohlenstoff" % (float(cs.get("c", 0.0)) * 100.0), "ausschmieden:")
		"iron_forged":
			var fn: String = {"messer": "Eisenmesser", "sichel": "Eisensichel", "nagel": "Eisennagel", "pflugschar": "Eisenpflugschar"}.get(str(cs.get("tool", "")), "")
			if fn != "" and str(cs.get("material", "")) in IronSystem.FAMILY:
				_add(ctx, fn, actor, "aus %.0f g %s geschmiedet" % [float(cs.get("kg", 0.0)) * 1000.0, MetalLore.name_of(str(cs["material"]))], "schmieden:")
		"iron_welded":
			_add(ctx, "Feuerschweißen", actor, "zwei glühende Stücke zusammengeschlagen (%d Lagen)" % int(cs.get("layers", 2)), "schweissen:")
		"iron_carburized":
			_add(ctx, "Aufkohlen", actor, "Eisen in der Glut zu Stahl geworden (%.2f %% Kohlenstoff)" % (float(cs.get("c", 0.0)) * 100.0), "aufkohlen:")
		"iron_quenched":
			if float(cs.get("hard", 0.0)) >= 0.2 and not bool(cs.get("cracked", false)):
				_add(ctx, "Abschrecken", actor, "glühender Stahl im Wasser gehärtet (%.0f HV)" % float(cs.get("hv", 0.0)), "haerten:")
		"tongs_made":
			if str(cs.get("material", "")) in ["iron", "steel"]:
				_add(ctx, "Schmiedezange", actor, "Zange aus zwei Eisenstäben #%d" % int(ev.get("target", 0)), "")
		"wire_drawn":
			if str(cs.get("material", "")) == "copper":
				_add(ctx, "Kupferdraht", actor, "Draht von %.1f mm durch ein Zieheisen gezogen" % float(cs.get("d_mm", 0.0)), "draht:")
		"wire_rope_made":
			_add(ctx, "Drahtseil", actor, "%d Drähte verseilt, hält %.0f N" % [int(cs.get("strands", 0)), float(cs.get("break_n", 0.0))], "draht:")
		"mail_made":
			_add(ctx, "Kettenhemd", actor, "Ringe aus Draht verflochten (%.1f kg, deckt %.0f %%)" % [float(cs.get("kg", 0.0)), float(cs.get("coverage", 0.0)) * 100.0], "kettenhemd:")
		"metal_smelted":
			if str(cs.get("metal", "")) == "cast_iron":
				_add(ctx, "Gusseisen", actor, "Eisen mit so viel Kohlenstoff, dass es schmolz (%.0f g)" % (float(cs.get("kg", 0.0)) * 1000.0), "verhuetten:")
			var sm: String = {"copper": "Kupferverhüttung", "tin": "Zinngewinnung", "lead": "Bleigewinnung"}.get(str(cs.get("metal", "")), "")
			if sm != "":
				_add(ctx, sm, actor, "%.0f g %s aus %s%s" % [float(cs.get("kg", 0.0)) * 1000.0, MetalLore.name_of(str(cs["metal"])), MetalLore.name_of(str(cs.get("ore", ""))), " offen in der Glut" if bool(cs.get("open", false)) else " im Tiegel"], "verhuetten:")
		"slag_skimmed", "prills_picked":
			_add(ctx, "Schlacke abtrennen", actor, "%.0f g %s" % [float(cs.get("kg", 0.0)) * 1000.0, "Schlacke vom Metall gezogen" if str(ev["type"]) == "slag_skimmed" else "Metallkörner aus zerschlagener Schlacke gelesen"], "verhuetten:")
		"alloy_made":
			match str(cs.get("alloy", "")):
				"bronze":
					_add(ctx, "Zinnbronze", actor, "Kupfer und Zinn zusammengeschmolzen: %s" % str(cs.get("text", "")), "legieren:")
				"brass":
					_add(ctx, "Messingherstellung mit Galmei", actor, "Kupfer hat im Tiegel Zink aus Galmei aufgenommen (%.0f %%)" % (float(cs.get("zn", 0.0)) * 100.0), "legieren:")
		# ── Alpha 1.16: Zeichen, Schrift, Bücher, Maße, Papier ──
		"script_founded":
			_add(ctx, "Frühe Zeichen", actor, "eigene Zeichen, um etwas außerhalb des Gedächtnisses festzuhalten", "")
		"record_written":
			match str(cs.get("mat", "")):
				"clay":
					_add(ctx, "Tontafel", actor, "%s in weichen Ton gedrückt (%d Zeichen)" % [DocumentContent.TYPE_LABEL.get(str(cs.get("type", "")), "Aufzeichnung"), int(cs.get("signs", 0))], "")
				"stone", "limestone", "blackstone":
					_add(ctx, "Felsgravur", actor, "%s in Stein geritzt (%d Zeichen)" % [DocumentContent.TYPE_LABEL.get(str(cs.get("type", "")), "Aufzeichnung"), int(cs.get("signs", 0))], "")
				"wood", "bone", "antler":
					if str(cs.get("type", "")) == "zahl":
						_add(ctx, "Kerbholz", actor, "eine Zählung in Holz oder Knochen gekerbt", "")
		"tally_notched":
			_add(ctx, "Kerbholz", actor, "eine Kerbe für jeden Tag", "")
		"number_sign_coined":
			_add(ctx, "Zahlzeichen", actor, "ein eigenes Zeichen für %d statt vieler Striche" % int(cs.get("value", 0)), "")
		"seal_pressed":
			_add(ctx, "Stempelsiegel", actor, "Zeichen mit einem Stempel in Ton gedrückt", "")
		"ink_made":
			if str(cs.get("color", "")) == "schwarz":
				_add(ctx, "Tinte aus Ruß", actor, "Holzkohlepulver mit Wasser%s angerührt" % (" und Bindemittel" if bool(cs.get("bound", false)) else ""), "")
		"paper_made":
			_add(ctx, "Papier", actor, "ein Blatt aus zerstampften Fasern geschöpft (%.0f g/m²)" % float(cs.get("gsm", 0.0)), "")
		"papyrus_made":
			_add(ctx, "Papyrus", actor, "Schilfstreifen kreuzweise zu einem Blatt geklopft", "")
		"parchment_made":
			_add(ctx, "Pergament", actor, "geschabte Haut gespannt getrocknet", "")
		"book_bound":
			_add(ctx, "Kodex" if str(cs.get("label", "")) == "Kodex" else "Tafelbuch", actor, "%d Seiten mit einer Schnur verbunden" % int(cs.get("pages", 0)), "")
		"ruler_made":
			if not bool(cs.get("copy", false)):
				_add(ctx, "Längenmaß Elle", actor, "Stab mit gleich weiten Kerben, Einheit %.0f cm" % (float(cs.get("unit_m", 0.0)) * 100.0), "")
		"balance_built":
			_add(ctx, "Balkenwaage", actor, "Balken mit zwei Schalen", "")
		"weighed":
			if cs.has("n"):
				_add(ctx, "Gewichtssteine", actor, "ein Ding mit %d gleichen Steinen aufgewogen" % int(cs["n"]), "")
		"calendar_found":
			_add(ctx, "Mondphasen verfolgen", actor, "aus eigenen Tageskerben: voller Mond alle %d Tage" % int(cs.get("days", 0)), "")
		"collection_organized":
			if bool(cs.get("new", false)):
				_add(ctx, "Wissenssammlung", actor, "%d Aufzeichnungen an einem Ort geordnet" % int(cs.get("docs", 0)), "")
		"mold_joined":
			_add(ctx, "Zweischalige Gussform", actor, "zwei gebrannte Hälften (%s) zusammengesetzt" % str(MetalCraft.kind_cfg(str(cs.get("cast", ""))).get("name", cs.get("cast", ""))), "toepfern:")
		"metal_cast":
			var br := str(cs.get("material", "")) == "bronze"
			if br:
				_add(ctx, "Bronzeguss", actor, "Guss #%d aus der zweiteiligen Form" % int(cs.get("cast", 0)), "formguss:")
			if bool(cs.get("full", false)):
				match str(cs.get("tool", "")):
					"meissel":
						_add(ctx, "Bronzemeißel" if br else "Kupfermeißel", actor, "Meißel #%d gegossen" % int(cs.get("cast", 0)), "formguss:")
					"messer":
						if br:
							_add(ctx, "Bronzemesser", actor, "Messer #%d gegossen" % int(cs.get("cast", 0)), "formguss:")
			if str(cs.get("tool", "")) == "stab":
				_add(ctx, "Barren", actor, "Rohling #%d (%s) gegossen" % [int(cs.get("cast", 0)), MetalLore.name_of(str(cs.get("material", "")))], "formguss:")
		"tool_hafted":
			if str(cs.get("tool", "")) == "pickel" and str(cs.get("material", "")) == "bronze":
				_add(ctx, "Bronzepickel", actor, "Pickel #%d mit Stiel im Schaftloch" % int(cs.get("assembly", 0)), "schaeften:")
			if str(cs.get("material", "")) in IronSystem.FAMILY:          # Alpha 1.19
				var hn: String = {"pickel": "Spitzhacke aus Eisen", "beil": "Eisenaxt", "hammer": "Schmiedehammer"}.get(str(cs.get("tool", "")), "")
				if hn != "":
					_add(ctx, hn, actor, "geschmiedeter Kopf #%d mit Stiel" % int(cs.get("assembly", 0)), "schaeften:")
			if str(cs.get("tool", "")) == "beil" and str(cs.get("material", "")) == "copper":
				_add(ctx, "Kupferaxt mit Schaftloch", actor, "Beil #%d mit eingegossenem Schaftloch" % int(cs.get("assembly", 0)), "schaeften:")
		"metal_annealed":
			if str(cs.get("material", "")) == "copper":
				_add(ctx, "Glühen von Kupfer", actor, "verfestigtes Kupfer bei %.0f °C wieder weich geglüht" % float(cs.get("t_c", 0.0)), "gluehen:")
		"parts_soldered":
			if "gold" in [str(cs.get("a", "")), str(cs.get("b", ""))]:
				_add(ctx, "Löten von Gold", actor, "Teile mit %s verbunden" % MetalLore.name_of(str(cs.get("lot", ""))), "loeten:")
		"prop_set":
			_add(ctx, "Bergbau mit Holzausbau", actor, "Stütze unter eine Decke gestellt", "graben:")
		"ore_mined":
			_add(ctx, "Kupferbergbau", actor, "Erzgestein im Stollen gelöst (%.0f kg)" % float(cs.get("kg", 0.0)), "graben:")
		# ── Alpha 1.11: Landwirtschaft und Haltbarmachen ──
		"own_harvest":
			_add(ctx, "Ackerbau", actor, "selbst gesät und auf dem eigenen Feld geerntet (%s, Zelle %d)" % [str(cs.get("species", "")), int(cs.get("cell", 0))], "anbau:")
		"field_watered":
			_add(ctx, "Einfache Bewässerung", actor, "%.1f l Wasser auf ein eigenes Feld gegossen (Zelle %d)" % [float(cs.get("l", 0.0)), int(cs.get("cell", 0))], "anbau:")
		"food_dried":
			_add(ctx, "Trocknen von Nahrung", actor, "Portion %s an Luft und Sonne getrocknet" % str(cs.get("food", "")), "haltbar:")
			if bool(cs.get("rack", false)):
				_add(ctx, "Trockengestell", actor, "auf einer Matte schneller getrocknet", "haltbar:")
		"food_smoked":
			_add(ctx, "Räuchern", actor, "Portion %s im Rauch eines Feuers geräuchert" % str(cs.get("food", "")), "haltbar:")
		# ── Alpha 1.11 (D19): Gären, Bienen, Öl, Wachs ──
		"ferment_taken":
			match str(cs.get("product", "")):
				"F011":
					_add(ctx, "Bier", actor, "%.2f kg gegorener Korntrank (Alkohol %.1f %%) aus Gefäß #%d" % [float(cs.get("kg", 0.0)), float(cs.get("alcohol", 0.0)) * 100.0, int(ev.get("target", 0))], "gaeren:")
				"F012":
					_add(ctx, "Wein", actor, "%.2f kg gegorener Fruchttrank (Alkohol %.1f %%) aus Gefäß #%d" % [float(cs.get("kg", 0.0)), float(cs.get("alcohol", 0.0)) * 100.0, int(ev.get("target", 0))], "gaeren:")
		"food_cooked":
			if str(cs.get("food", "")) == "F015":
				_add(ctx, "Sauerteigbrot", actor, "Sauerteig #%d am Feuer gebacken" % int(ev.get("target", 0)), "gaeren:")
		"hive_harvested":
			if float(cs.get("wax_kg", 0.0)) > 0.0:
				_add(ctx, "Bienenwachs sammeln", actor, "%.0f g Waben und %.2f kg Honig aus einem Bienenvolk%s" % [float(cs.get("wax_kg", 0.0)) * 1000.0, float(cs.get("honey_kg", 0.0)), " (im Rauch)" if bool(cs.get("smoke", false)) else ""], "bienen:")
		"bee_swarm":
			if bool(cs.get("found", false)) and str(cs.get("cavity", "")) == "korb" and actor != 0:
				_add(ctx, "Bienenhaltung", actor, "ein Schwarm zog in den hingestellten Korb #%d" % int(ev.get("target", 0)), "bienen:")
		"oil_pressed":
			_add(ctx, "Öl pressen", actor, "%.1f g Öl aus Samen (%s)%s" % [float(cs.get("oil_kg", 0.0)) * 1000.0, str(cs.get("species", "")), " mit Stein" if bool(cs.get("stone", false)) else ""], "")
		"candle_lit":
			_add(ctx, "Wachskerze", actor, "Kerze aus Bienenwachs entzündet (Wachsstück #%d)" % int(cs.get("piece", 0)), "")
		"wax_tablet_made":
			_add(ctx, "Wachstafel", actor, "warmes Wachs auf Holz gestrichen (%.0f cm²)" % (float(cs.get("area_m2", 0.0)) * 10000.0), "")
		# ── Alpha 1.13 (D19): Glas, Auszüge, Salzsieden ──
		"glass_shaped":
			match str(cs.get("product", "")):
				"perle":
					_add(ctx, "Glasperle", actor, "Perle aus heißem Glas (%.0f °C) um einen Stab gewickelt" % float(cs.get("t_c", 0.0)), "")
				"kern":
					_add(ctx, "Kerngeformtes Glasgefäß", actor, "Glas über einen Tonkern geformt (%.0f g)" % (float(cs.get("kg", 0.0)) * 1000.0), "")
				"form":
					_add(ctx, "Glasgefäß aus der Form", actor, "Glas in eine gebrannte Gussform gegossen (%.0f g)" % (float(cs.get("kg", 0.0)) * 1000.0), "")
				"blasen":
					_add(ctx, "Glasblasen", actor, "Glas an der Pfeife aufgeblasen (%.0f g)" % (float(cs.get("kg", 0.0)) * 1000.0), "")
		"glaze_fired":
			if str(cs.get("product", "")) == "ziegel":
				_add(ctx, "Glasierte Ziegel", actor, "Glasur auf einem Ziegel bei %.0f °C verschmolzen" % float(cs.get("t_c", 0.0)), "")
		"dyed":
			_add(ctx, "Färben mit Pflanzen", actor, "%s %s mit Pflanzenfarbe gefärbt" % [str(cs.get("kind", cs.get("material", ""))), str(cs.get("color", ""))], "")
		"poison_hit":
			_add(ctx, "Pfeilgift", actor, "vergiftete Spitze traf ein Tier (%s, Schaden %.2f)" % [str(cs.get("species", "")), float(cs.get("damage", 0.0))], "")
		"salt_boiled":
			_add(ctx, "Salzsieden", actor, "Meerwasser im Tongefäß am Feuer eingekocht: %.0f g Salz auskristallisiert" % (float(cs.get("kg", 0.0)) * 1000.0), "")
		# ── Alpha 1.14: Gemeinschaften, Konflikte, Fürsorge ──
		"creature_cared":
			var tgt := int(ev.get("target", 0))
			match str(cs.get("what", "")):
				"reinigen":
					_add(ctx, "Wunden auswaschen", actor, "Wunde (%s) mit sauberem Wasser ausgewaschen" % str(cs.get("part", "")), "")
					if tgt != actor:
						_add(ctx, "Gegenseitige Pflege", actor, "Wunde von #%d versorgt" % tgt, "")
				"naht":
					_add(ctx, "Wundnaht", actor, "Wunde von #%d mit Nadel und Faden genäht" % tgt, "")
				"trepanation":
					_add(ctx, "Trepanation", actor, "Schädel von #%d mit einer Bohrspitze geöffnet (Druckentlastung)" % tgt, "")
				"zahn":
					_add(ctx, "Zahnbohrung", actor, "Zahn von #%d mit einer Bohrspitze aufgebohrt" % tgt, "")
		"leader_recognized":
			if ctx.society != null and int(ctx.society.leadership.leader(int(cs.get("group", 0))).get("supporters", 0)) >= 2:
				_add(ctx, "Rangordnung", int(ev.get("target", actor)) if ctx.creatures.has(int(ev.get("target", 0))) else actor,
					"von %d Mitgliedern als Führung anerkannt" % int(ctx.society.leadership.leader(int(cs.get("group", 0)))["supporters"]), "")
		"threat":
			_add(ctx, "Drohgebärde", actor, "drohte #%d im Konflikt" % int(ev.get("target", 0)), "")
		"ritual_performed":
			if bool(cs.get("ok", false)) and ctx.fire != null and float(ctx.fire.power_near(ev.get("position", Vector3.ZERO), 3.0).get("power_w", 0.0)) >= 100.0:
				_add(ctx, "Rituale am Feuer", actor, "Ritual #%d mit %d Teilnehmenden an einem Feuer" % [int(cs.get("ritual", 0)), int(cs.get("participants", 0))], "")
		"bow_built":
			_add(ctx, "Pfeil und Bogen", actor, "Bogen #%d bespannt" % int(cs.get("assembly", 0)), "bogen:")
		"object_thrown":
			if int(cs.get("hit", 0)) != 0 and ctx.creatures.has(int(cs.get("hit", 0))):
				_add(ctx, "Steinwurf zur Abwehr", actor, "Treffer nach %.1f m, Wucht %.1f J" % [float(cs.get("distance_m", 0.0)), float(cs.get("impact_j", 0.0))], "")


## Eigene Erfindung: ein erfolgreiches Verfahren ohne Erkenner (von ExperimentSystem bzw. ProblemSolver gemeldet).
func on_procedure_success(ctx: LifeContext, cr: Creature, key: String, steps_text: String, result_text: String) -> void:
	var known: Array = ctx.db.config("chronicle").get("covered_prefixes", [])
	for pre in known:
		if key.begins_with(str(pre)):
			return
	for e in entries:
		if bool(e.get("own", false)) and str(e.get("key", "")) == key:
			_also(ctx, e, cr.id, key)
			return
	var e2 := {"id": next_id, "invention": "Eigene Erfindung %d" % next_id, "leitlinie_id": "", "creature": cr.id, "t": snappedf(ctx.now(), 0.1),
		"origin": _origin(cr, key), "text": "%s → %s → %s" % [ProceduralKnowledge.describe_key(key), steps_text, result_text], "own": true, "key": key, "named": "", "also": []}
	next_id += 1
	entries.append(e2)
	ctx.log_event("invention_recorded", [cr.id], {"invention": e2["invention"], "own": true}, "warning")


func name_entry(id: int, name: String) -> bool:
	for e in entries:
		if int(e["id"]) == id and bool(e.get("own", false)) and name.strip_edges() != "":
			e["named"] = name.strip_edges()
			return true
	return false


func _add(ctx: LifeContext, invention: String, cid: int, text: String, key_prefix: String) -> void:
	var cr: Creature = ctx.creatures[cid]
	var key := ""
	if key_prefix != "":
		for k in cr.tech["procedures"]:
			if str(k).begins_with(key_prefix):
				key = str(k)
	for e in entries:
		if str(e["invention"]) == invention:
			_also(ctx, e, cid, key)
			return
	var cat: Dictionary = catalog.get(invention, {})
	var e2 := {"id": next_id, "invention": invention, "leitlinie_id": str(cat.get("id", "")), "creature": cid, "t": snappedf(ctx.now(), 0.1),
		"origin": _origin(cr, key), "text": text + _note, "own": false, "key": key, "named": "", "also": []}
	next_id += 1
	entries.append(e2)
	ctx.log_event("invention_recorded", [cid], {"invention": invention, "leitlinie_id": e2["leitlinie_id"], "origin": e2["origin"]}, "warning")


func _also(ctx: LifeContext, e: Dictionary, cid: int, key: String) -> void:
	if int(e["creature"]) == cid:
		return
	for a in e["also"]:
		if int(a["creature"]) == cid:
			return
	(e["also"] as Array).append({"creature": cid, "t": snappedf(ctx.now(), 0.1), "origin": _origin(ctx.creatures[cid], key)})


## Herkunft aus dem Verfahrenswissen des Wesens: wer es vorher gesehen/gehört hat, hat es gelernt; ein Versuch aus
## einem Modellvorschlag zählt als Modellvorschlag; sonst selbst entdeckt.
static func _origin(cr: Creature, key: String) -> String:
	if key == "":
		return "selbst entdeckt"
	var e: Dictionary = cr.tech["procedures"].get(key, {})
	if e.is_empty():
		return "selbst entdeckt"
	var h := ProblemSolver.hypothesis_for_key(cr, key, false)
	if not h.is_empty() and str(h.get("source", "")).contains("Modell"):
		return "Modellvorschlag"
	if int(e.get("observed", {}).get("count", 0)) > 0 or int(e.get("heard", {}).get("count", 0)) > 0:
		return "gelernt"
	return "selbst entdeckt"


func to_dict() -> Dictionary:
	return {"entries": entries.duplicate(true), "next_id": next_id} if not entries.is_empty() else {}


static func from_dict(d: Dictionary) -> InventionChronicle:
	var c := InventionChronicle.new()
	c.entries = (d.get("entries", []) as Array).duplicate(true)
	for e in c.entries:
		e["id"] = int(e["id"])
		e["creature"] = int(e["creature"])
		for a in e.get("also", []):
			a["creature"] = int(a["creature"])
	c.next_id = int(d.get("next_id", 1))
	return c
