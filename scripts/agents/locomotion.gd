class_name Locomotion
extends RefCounted
## Bewegung entlang eines Spaltenwegs im festen Physiktakt.
## Kollisionsprüfung gegen die Voxeldaten: Vor dem Betreten jeder Spalte werden Begehbarkeit und
## Stufenhöhe erneut geprüft (Terrain kann sich geändert haben) → sonst „blockiert“.
## Die Höhe folgt dem Boden der aktuellen Spalte (geglättet). Animationen verändern die Position nie.
## Einfache Ausweichregel: Abstoßung von Wesen im Radius avoid_radius_m, nur in begehbare Spalten.

static func assign_path(cr: Actor, path: Array, final_target: Vector3, _ctx: LifeContext, floors: PackedInt32Array = PackedInt32Array()) -> void:
	cr.path = path
	cr.path_floors = floors   # Alpha 1.15: Standhöhen unter Tage (leer = Oberfläche)
	cr.path_i = 0
	cr.path_target = final_target
	cr.moving = path.size() > 0


static func stop(cr: Actor) -> void:
	cr.path = []
	cr.path_floors = PackedInt32Array()
	cr.path_i = 0
	cr.moving = false
	cr.speed_now = 0.0


## Rückgabe {"moved_m", "blocked", "reason", "arrived_path_end"}
static func step(cr: Actor, ctx: LifeContext, dt: float) -> Dictionary:
	var res := {"moved_m": 0.0, "blocked": false, "reason": "", "arrived_path_end": false}
	var nav := ctx.nav
	var speed := cr.speed_m_s(ctx)
	if speed <= 0.0:
		res["blocked"] = true
		res["reason"] = "keine Fortbewegung möglich"
		return res
	var remaining := speed * dt
	var moved := 0.0
	var deck := not cr.path_floors.is_empty()   # Alpha 1.15: Weg mit Standhöhen (Gang)
	var need := cr.body_cells(nav.cell) if deck else 0
	while remaining > 1e-6 and cr.path_i < cr.path.size():
		var col: Vector2i = cr.path[cr.path_i]
		var cur := nav.world_to_col(cr.position)
		# Alpha 1.18: wer noch an der Leiter oder auf dem Aufzug über dem Boden hängt, fährt oder klettert erst hinunter
		var lk := nav.link_of(cur, col) if not nav.links.is_empty() and col != cur else {}
		if col != cur and lk.is_empty() and not nav.links.is_empty() and nav.links.has(cur.x + nav.w * cur.y) and cr.position.y - nav.stand_y(cur, cr.position.y) > 0.3:
			break
		if str(lk.get("kind", "")) == "lift" and ctx.mechanics != null and cr is Creature:
			var goes_up := nav.ground_y(col) > nav.ground_y(cur)
			var rr := {"ok": true, "done": true}          # oben angekommen: nur noch hinübertreten
			if not goes_up or cr.position.y < nav.ground_y(col) - 0.02:
				rr = ctx.mechanics.ride(cr, int(lk["ladder"]), true, dt) if goes_up else ctx.mechanics.call_down(cr, int(lk["ladder"]), dt)
			if not rr["ok"]:
				res["blocked"] = true
				res["reason"] = str(rr["what"])
				break
			if not rr["done"]:
				res["climbing"] = true
				res["riding"] = str(rr["what"])
				remaining = 0.0
				break
		elif str(lk.get("kind", "")) == "lift":
			res["blocked"] = true          # Tiere fahren nicht Aufzug
			res["reason"] = "nur Wesen fahren mit dem Aufzug"
			break
		if col != cur and deck:
			if not nav.decks.can_pass(cur, nav.decks.floor_at(cur, cr.position.y), col, cr.path_floors[cr.path_i], need):
				res["blocked"] = true
				res["reason"] = "kein Durchgang zwischen %s und %s" % [str(cur), str(col)]
				break
		elif col != cur:
			if not nav.is_walkable(col):
				res["blocked"] = true
				res["reason"] = "Spalte %s: %s" % [str(col), nav.why_not_walkable(col)]
				break
			if not nav.can_step(cur, col):
				res["blocked"] = true
				res["reason"] = "Stufe zu hoch zwischen %s und %s" % [str(cur), str(col)]
				break
		# Alpha 1.8: über eine Leiter klettern – erst die Höhe überwinden (langsam), dann hinübertreten
		if col != cur and not nav.links.is_empty() and nav.has_link(cur, col) and str(nav.link_of(cur, col).get("kind", "leiter")) != "rampe" and (not deck or cr.path_floors[cr.path_i] == nav.ground[col.x + nav.w * col.y]):
			var gy2 := nav.ground_y(col)
			if gy2 > cr.position.y + 0.05:     # hinauf: erst klettern, dann hinübertreten (hinab: erst hinüber, dann langsam hinunter)
				var climb := float(ctx.c("locomotion").get("ladder_climb_m_s", 0.3)) * speed / maxf(0.01, float(ctx.c("locomotion").get("base_speed_m_s", 1.0)))
				var dy := minf(absf(gy2 - cr.position.y), climb * remaining / maxf(0.01, speed))
				cr.position.y += signf(gy2 - cr.position.y) * dy
				cr.stats["climbed_m"] = float(cr.stats.get("climbed_m", 0.0)) + dy
				cr.tick_moved_m += dy
				res["climbing"] = true
				remaining = 0.0
				break
		var tp := nav.col_center(col)
		if deck:
			tp.y = float(cr.path_floors[cr.path_i]) * nav.cell
		if cr.path_i == cr.path.size() - 1 and cr.path_target != null and nav.world_to_col(cr.path_target) == col:
			tp = Vector3(cr.path_target.x, tp.y, cr.path_target.z)
		var to := Vector2(tp.x - cr.position.x, tp.z - cr.position.z)
		var dist := to.length()
		if dist <= remaining:
			cr.position.x = tp.x
			cr.position.z = tp.z
			remaining -= dist
			moved += dist
			cr.path_i += 1
		else:
			var stepv := to / dist * remaining
			cr.position.x += stepv.x
			cr.position.z += stepv.y
			moved += remaining
			remaining = 0.0
		if dist > 1e-4:
			cr.heading = atan2(to.x, to.y)
	if cr.path_i >= cr.path.size():
		res["arrived_path_end"] = true
	if cr.pull_id == 0 and cr.lift_id == 0:          # Alpha 1.18: wer einen Karren zieht, bleibt in seiner Spur; auf der Plattform weicht niemand aus
		_avoid(cr, ctx, dt)
	if not res.has("climbing"):
		var here := nav.world_to_col(cr.position)
		var gy := nav.stand_y(here, cr.position.y)
		if cr.lift_id != 0 and ctx.mechanics != null and cr is Creature:
			# Alpha 1.18: auf der Plattform – hinübergetreten, oben am Rand oder hinunter
			res["climbing"] = true
			res["riding"] = ctx.mechanics.on_platform(cr, here, dt)
		elif not nav.links.is_empty() and nav.links.has(here.x + nav.w * here.y) and cr.position.y - gy > 0.3:
			# an einer Leiter hinunter: mit Klettergeschwindigkeit statt zu fallen
			cr.position.y = move_toward(cr.position.y, gy, float(ctx.c("locomotion").get("ladder_climb_m_s", 0.3)) * dt)
			res["climbing"] = true
		else:
			cr.position.y = move_toward(cr.position.y, gy, maxf(2.5 * dt, absf(gy - cr.position.y) * 0.25))
	res["moved_m"] = moved
	cr.tick_moved_m += moved
	cr.speed_now = moved / maxf(dt, 1e-9)
	cr.stats["distance_m"] = float(cr.stats.get("distance_m", 0.0)) + moved
	return res


## Alpha 1.18: Hängt der Akteur noch an einer Leiter oder auf einem Aufzug über dem Boden seiner Spalte? Dann ist er noch nicht angekommen.
static func hanging(cr: Actor, ctx: LifeContext) -> bool:
	var nav := ctx.nav
	if nav.links.is_empty():
		return false
	if cr.lift_id != 0:
		return true
	var c := nav.world_to_col(cr.position)
	return nav.in_bounds(c) and nav.links.has(c.x + nav.w * c.y) and cr.position.y - nav.stand_y(c, cr.position.y) > 0.05


static func _avoid(cr: Actor, ctx: LifeContext, dt: float) -> void:
	var r := float(ctx.c("locomotion").get("avoid_radius_m", 0.45))
	var push := Vector2.ZERO
	var levels := not ctx.nav.links.is_empty() or ctx.nav.decks != null and not ctx.nav.decks.floors.is_empty()          # Leiter, Aufzug oder Gang: Stockwerke
	for other_id in ctx.nearby_creatures(cr.position, r):
		if other_id == cr.id:
			continue
		var o: Creature = ctx.creatures[other_id]
		if not o.alive or levels and absf(o.position.y - cr.position.y) > 1.2:          # Alpha 1.18: am Grund des Schachts steht niemand im Weg, der oben geht
			continue
		var dv := Vector2(cr.position.x - o.position.x, cr.position.z - o.position.z)
		var dl := dv.length()
		if dl < r:
			push += (dv / maxf(dl, 0.01)) * (r - dl) if dl > 0.001 else Vector2(cos(cr.id), sin(cr.id)) * r
	if push == Vector2.ZERO:
		return
	var off := push.limit_length(0.6 * dt)
	var np := cr.position + Vector3(off.x, 0, off.y)
	var nc := ctx.nav.world_to_col(np)
	var hc := ctx.nav.world_to_col(cr.position)
	if ctx.nav.under_roof(hc, cr.position.y) or ctx.nav.under_roof(nc, cr.position.y):
		# Alpha 1.15: im Gang nur dorthin ausweichen, wo der Körper auf gleicher Höhe hinpasst
		var dk: NavDecks = ctx.nav.decks
		if nc == hc or dk.can_pass(hc, dk.floor_at(hc, cr.position.y), nc, dk.floor_at(nc, cr.position.y), cr.body_cells(ctx.nav.cell)):
			cr.position = np
		return
	if ctx.nav.is_walkable(nc) and ctx.nav.can_step(ctx.nav.world_to_col(cr.position), nc):
		cr.position = np
