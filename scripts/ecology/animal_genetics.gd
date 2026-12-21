class_name AnimalGenetics
extends RefCounted
## Alpha 1.9 (Plan T11): vererbbare Eigenschaften eines Jungtiers aus beiden Eltern (Mittelwert) mit kleiner Mutation.
## Nutzt die Verteilung des MutationSystem der Wesen (Alpha 1.7: normal, σ = mutation_sigma × Bereich). Eigene Gene der
## Tiere: size_factor, speed_factor (Bereich 0,8 … 1,2). Keine Veränderung der Eltern (Prompt 8 §21.11).

## Alpha 1.11: „tameness“ (Zahmheit, 0,5 … 1,5) – Domestikation über Generationen; Tiere ohne das Gen gelten als 1.
const GENES := {"size_factor": [0.8, 1.2], "speed_factor": [0.8, 1.2], "tameness": [0.5, 1.5]}


static func child_genes(mother: Dictionary, father: Dictionary, rng: RandomNumberGenerator, cfg: Dictionary) -> Dictionary:
	var g := {}
	var gc: Dictionary = cfg.get("genetics", {})
	var sigma := float(gc.get("mutation_sigma", 0.05))
	var chance := float(gc.get("mutation_chance", 0.3))
	for k in GENES:
		var r: Array = GENES[k]
		var v := 0.5 * (float(mother.get(k, 1.0)) + float(father.get(k, 1.0)))
		if rng.randf() < chance:
			v += rng.randfn(0.0, sigma * (float(r[1]) - float(r[0])))
		g[k] = snappedf(clampf(v, float(r[0]), float(r[1])), 0.001)
	return g
