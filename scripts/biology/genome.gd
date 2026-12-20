class_name Genome
extends RefCounted
## Alpha 1.7 (Prompt 7 §3, §9–11): der vererbbare Bauplan eines Wesens = seine Gene (Creature.base_genes) mit den
## Merkmalen aus genetics.json. Getrennt davon (§3): individuelle Entwicklung (Jugendzeit), aktueller Körper (BodyPlan),
## Verletzungen (Health), Prothesen (Teile vom Typ „prosthesis“) und Wissen – nichts davon fließt in die Gene zurück.
## Funktionale Folgen der neuen Gene (fehlen bei der Startbevölkerung → Vorgabe 1, Verhalten unverändert):
##   basal_factor → Grundumsatz × Faktor, Geschwindigkeit × √Faktor; toughness → Schaden ÷ Faktor, Grundumsatz × Faktor;
##   leaf_size_mut → Blattlänge × Faktor (im Bauplan), Blattpflege × Faktor²; growth_rate → Entwicklung im Baum × Faktor.

static func basal_factor(genes: Dictionary) -> float:
	return float(genes.get("basal_factor", 1.0)) * float(genes.get("toughness", 1.0))


static func upkeep_factor(genes: Dictionary) -> float:
	var f := float(genes.get("leaf_size_mut", 1.0))
	return f * f


static func toughness(genes: Dictionary) -> float:
	return float(genes.get("toughness", 1.0))


static func speed_factor(genes: Dictionary) -> float:
	return sqrt(float(genes.get("basal_factor", 1.0)))


static func growth_rate(genes: Dictionary) -> float:
	return float(genes.get("growth_rate", 1.0))


## Gene für den Körpergenerator: die Mutation der Blattgröße wirkt auf leaf_size.
static func generator_genes(genes: Dictionary) -> Dictionary:
	var g := genes.duplicate(true)
	if g.has("leaf_size_mut"):
		g["leaf_size"] = float(g.get("leaf_size", 1.0)) * float(g["leaf_size_mut"])
	return g


## Bauplan aus Genen (mit den Wirkungen der neuen Gene).
static func build_plan(genes: Dictionary, seed_v: int, db: DefinitionDB) -> BodyPlan:
	return CreatureGenerator.build_plan(generator_genes(genes), seed_v, db)


## Ganzzahlige Gene nach dem Laden wieder als Ganzzahl (JSON kennt nur Zahlen): gleiche Werte vor und nach dem Laden,
## gleiche Anzeige im Vergleich. Ändert keine Werte.
const INT_GENES := ["leaf_count", "generator_version", "traits_v"]


static func normalize(genes: Dictionary) -> Dictionary:
	for k in INT_GENES:
		if genes.has(k) and genes[k] is float:
			genes[k] = int(genes[k])
	return genes
