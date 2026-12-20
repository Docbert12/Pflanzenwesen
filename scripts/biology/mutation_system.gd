class_name MutationSystem
extends RefCounted
## Alpha 1.7 (Prompt 7 §10): Mutationen beim Erzeugen eines Nachwuchsbauplans – nicht an lebenden Körpern.
## Je unterstütztem Merkmal mit Mutationschance (Excel bzw. genetics.json) × rate_factor; Größe normalverteilt mit
## σ = sigma_frac × Wertebereich (symmetrische Standardverteilung, bis „20+ / 20−“ geklärt ist), innerhalb der Grenzen.
## Farben verschieben Farbton und Helligkeit, Aufzählungen wechseln den Wert. Ausdrücklich ausgelöste Mutationen
## (Entwicklermodus) sind gekennzeichnet. Keine Strahlung als Ursache (erst Alpha 1.20).

static func mutate(genes: Dictionary, defs: Dictionary, cfg: Dictionary, rng: RandomNumberGenerator, forced: String = "") -> Array:
	var mc: Dictionary = cfg.get("mutation", {})
	var rate := float(mc.get("rate_factor", 1.0))
	var sigma := float(mc.get("sigma_frac", 0.15))
	var out: Array = []
	for tid in TraitDefinition.supported(defs):
		var t: Dictionary = defs[tid]
		var p := float(t.get("mutation", 0.0)) * rate
		var hit := rng.randf() < p
		if tid == forced:
			hit = true
		if not hit:
			continue
		var g := str(t["gene"])
		var before = TraitDefinition.value_of(t, genes)
		var after = before
		match str(t.get("kind", "float")):
			"float":
				var r: Array = t.get("range", [0.8, 1.2])
				var b := float(before) if before != null else 1.0
				after = clampf(b + rng.randfn(0.0, sigma * (float(r[1]) - float(r[0]))), float(r[0]), float(r[1]))
			"int":
				var ri: Array = t.get("range", [0, 8])
				var bi := int(before) if before != null else 0
				after = clampi(bi + (1 if rng.randf() < 0.5 else -1), int(ri[0]), int(ri[1]))
			"color":
				var c := Color(str(before)) if before != null else Color("#2E7D32")
				after = Color.from_hsv(fposmod(c.h + rng.randfn(0.0, 0.04), 1.0), c.s, clampf(c.v * (1.0 + rng.randfn(0.0, 0.08)), 0.0, 1.0)).to_html(false)
			"enum":
				var vals: Array = t.get("values", [])
				var others := vals.filter(func(v): return v != before)
				if not others.is_empty():
					after = others[rng.randi_range(0, others.size() - 1)]
		if str(after) == str(before):
			continue
		genes[g] = after
		out.append({"trait": tid, "gene": g, "from": before, "to": after, "forced": tid == forced})
	return out
