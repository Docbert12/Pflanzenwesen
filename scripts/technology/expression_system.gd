class_name ExpressionSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 5): Farbe und Klang als Ausdruck – ohne vorgegebene Bedeutung.
## Farbe: Ocker (Fund „ochre“ aus Lehm und Ton, Alpha 1.4) auf Stein oder Sand schleifen (AbrasionSystem, Vorgang grind)
##   gibt Farbpulver; mit „paint“ wird ein kleiner Teil davon auf einen Gegenstand oder einen Körper aufgetragen
##   (Masse wandert vom Pulver zum Gegenstand bzw. als Farbschicht ans Wesen). Andere sehen die Farbe (Wahrnehmung).
## Klang: mit einem gehaltenen Gegenstand auf Holz schlagen („drum“) – ein Ereignis, das ohne Sichtlinie in der Hörweite
##   ankommt; Hörweite wächst mit der Schlagenergie (hearing_m_per_sqrt_j · √E), Holz klingt weiter als Stein.
## Bedeutung gibt das Spiel nicht vor: die Beobachter speichern nur, was sie gesehen oder gehört haben.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("expression")


## Ist dieses Stück eine Farbquelle (Pigment)? Rückgabe die Farbe ("" = nein).
static func pigment_color(ctx: LifeContext, mp: MaterialPiece) -> String:
	if mp == null:
		return ""
	if str(mp.lithic.get("kind", "")) == "pigment":
		return str(mp.lithic.get("color", ""))
	var src: Dictionary = cfg(ctx).get("pigments", {})
	for key in src:
		if mp.origin.begins_with(str(src[key].get("origin", "~"))):
			return str(src[key].get("color", ""))
	return ""


## Farbschicht auftragen: kg Pulver vom Stück powder auf Gegenstand target_piece (oder Wesen target_cr).
static func paint(ctx: LifeContext, cr: Creature, powder: MaterialPiece, target_piece: MaterialPiece, target_cr: Creature, kg: float) -> Dictionary:
	var color := pigment_color(ctx, powder)
	if color == "" or str(powder.lithic.get("kind", "")) != "pigment":
		return {"ok": false, "message": "kein Farbpulver"}
	kg = minf(kg, powder.mass_kg)
	if kg <= 0.0:
		return {"ok": false, "message": "Farbpulver aufgebraucht"}
	var e := powder.thermal_energy_j * kg / powder.mass_kg
	powder.mass_kg -= kg
	powder.thermal_energy_j -= e
	var where := ""
	if target_piece != null:
		target_piece.mass_kg += kg
		target_piece.thermal_energy_j += e
		var p: Dictionary = target_piece.lithic.get("paint", {})
		p[color] = float(p.get(color, 0.0)) + kg
		target_piece.lithic["paint"] = p
		target_piece.visual_version += 1
		where = "Gegenstand #%d" % target_piece.id
	elif target_cr != null:
		var pl: Dictionary = target_cr.social.get("paint", {})
		pl[color] = float(pl.get(color, 0.0)) + kg
		target_cr.social["paint"] = pl
		target_cr.refresh_body(ctx)          # Bemalung ist sichtbar (Darstellung) und fällt anderen auf (AppearanceSystem, D22)
		where = "Körper von #%d" % target_cr.id
	else:
		return {"ok": false, "message": "kein Ziel"}
	if powder.mass_kg <= 1e-9:
		ConstructionSystem.remove_piece(ctx, powder.id)
	ctx.publish({"type": "painted", "actor": cr.id, "target": target_piece.id if target_piece != null else target_cr.id,
		"position": target_piece.position if target_piece != null else target_cr.position,
		"consequences": {"color": color, "kg": kg, "where": where}, "visibility_m": float(cfg(ctx).get("paint_visibility_m", 8.0))})
	return {"ok": true, "message": "Farbe %s auf %s aufgetragen (%.1f g)" % [color, where, kg * 1000.0], "color": color}


## Trommeln: Schlag mit dem gehaltenen Gegenstand auf ein Stück (Holz klingt). Rückgabe {"ok", "hearing_m", ...}.
static func drum(ctx: LifeContext, cr: Creature, target: MaterialPiece) -> Dictionary:
	if target == null:
		return {"ok": false, "message": "nichts zum Daraufschlagen"}
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	if not sw["ok"]:
		return {"ok": false, "message": str(sw["message"])}
	var c := cfg(ctx)
	var e := float(sw["energy_j"]) * float(c.get("drum_energy_frac", 0.6))
	var res_f := float(c.get("resonance", {}).get(target.material_id, c.get("resonance", {}).get("default", 0.3)))
	var hear := float(c.get("hearing_m_per_sqrt_j", 12.0)) * sqrt(e) * res_f
	ctx.publish({"type": "drumming", "actor": cr.id, "target": target.id, "position": target.position,
		"consequences": {"material": target.material_id, "energy_j": snappedf(e, 0.01), "hearing_m": snappedf(hear, 0.1)},
		"visibility_m": hear, "audible": true})
	return {"ok": true, "hearing_m": hear, "energy_j": e, "message": "Trommelschlag auf %s – hörbar bis %.0f m" % [target.material().display_name, hear]}
