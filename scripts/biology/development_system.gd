class_name DevelopmentSystem
extends RefCounted
## Alpha 1.6 (Plan L4, Prompt 7 §8): Entwicklung eines Keimlings im Entwicklungsplatz eines Lebensbaums.
## Je Spielstunde baut der Baum bis zu grow_dm_per_bioday × Biotage Trockenmasse (mit Stickstoff n_frac_of_dm) aus seinem
## Vorrat in den Keimling ein. Fehlt Vorrat, wächst er weniger bzw. pausiert (gezählte Pausenstunden, Grund sichtbar);
## aufgebautes Gewebe bleibt erhalten, nichts wird negativ. Phasen nach dem Anteil an der Zielmasse (Keim → Spross →
## Jungwesen). Ist die Zielmasse erreicht, ist der Keimling bereit zur Freigabe (ReproductionSystem.release).

static func phase_of(frac: float, cfg: Dictionary) -> Dictionary:
	for ph in cfg.get("phases", []):
		if frac < float(ph["until"]) - 1e-12:
			return ph
	var arr: Array = cfg.get("phases", [])
	return arr[arr.size() - 1] if not arr.is_empty() else {"id": "jungwesen", "label": "Jungwesen"}


## Ein Stundenschritt für alle belegten Plätze. Rückgabe: Liste der Platznummern, die bereit zur Freigabe sind.
static func step(tree: LifeTree, bio: float, cfg: Dictionary) -> Array:
	var ready: Array = []
	var nf := float(cfg.get("body", {}).get("n_frac_of_dm", 0.03))
	var rate := float(cfg.get("grow_dm_per_bioday", 0.12))
	for i in tree.slots.size():
		var s: Dictionary = tree.slots[i]
		if s.is_empty():
			continue
		var need_dm := maxf(0.0, float(s["target_dm"]) - float(s["dm"]))
		if need_dm <= 1e-12:
			ready.append(i)
			continue
		var gr := float(s.get("growth_rate", 1.0))           # Alpha 1.7: Merkmal „Wachstum“ (schneller, mehr Stickstoff je kg)
		var nfs := nf * gr
		var want := minf(rate * gr * bio, need_dm)
		var by_n := tree.n_kg / maxf(1e-12, nfs)
		var amt := minf(want, minf(tree.bio_dm, by_n))
		if amt > 0.0:
			tree.bio_dm -= amt
			tree.n_kg -= amt * nfs
			s["dm"] = float(s["dm"]) + amt
			s["n"] = float(s["n"]) + amt * nfs
			tree.book["to_slots_dm"] += amt
			tree.book["to_slots_n"] += amt * nfs
		if amt < want * 0.5:
			s["paused_h"] = int(s.get("paused_h", 0)) + 1
			tree.book["paused_h"] += 1.0
			s["status"] = "pausiert: " + ("Stickstoff fehlt" if by_n < tree.bio_dm else "Biomasse fehlt")
		else:
			s["status"] = "wächst"
		var frac := float(s["dm"]) / maxf(1e-12, float(s["target_dm"]))
		var ph := phase_of(frac, cfg)
		s["stage"] = str(ph["id"])
		s["stage_label"] = str(ph["label"])
		if float(s["target_dm"]) - float(s["dm"]) <= 1e-12:
			ready.append(i)
	return ready
