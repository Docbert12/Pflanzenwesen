class_name LifeTree
extends RefCounted
## Alpha 1.6 (Plan L2, docs/reproduction_and_trees.md): ein Lebensbaum als Datensatz – biologischer Ursprung der Wesen.
## Vorräte: Biomasse [kg Trockenmasse] und Stickstoff [kg] für den Nachwuchs. Herkunft, alles gebucht:
##   - Licht: die Krone bindet Kohlenstoff (Lichtnutzung × Strahlung × Kronenfläche × Temperatur- und Wasserfaktor); nur
##     der Anteil alloc_to_pool geht in den Vorrat (der Rest erhält den Baum selbst und gilt als veratmet);
##   - Wurzelbeet: Stickstoff aus den Rasterzellen des Bodens unter der Krone (Abfuhr in der Stickstoffbilanz des
##     Ökosystems) und eingebrachte Biomasse (RootBed);
##   - Erhaltung: der Vorrat veratmet je Biotag rm_per_bioday.
## Entwicklungsplätze (slots) tragen Keimlinge; ihr Gewebe zählt zur Bilanz des Baums, bis das Wesen freigegeben wird.
## Bilanz Trockenmasse: Vorrat + Gewebe in Plätzen + Beet = Anfang + gebunden − veratmet + eingebracht − Verlust − freigegeben
## Bilanz Stickstoff:   Vorrat + Gewebe in Plätzen + Beet = Anfang + Boden + eingebracht − Verlust − freigegeben

const BOOK_KEYS := ["fixed", "respired", "n_soil", "bed_dm", "bed_n", "bed_loss_dm", "bed_loss_n", "released_dm", "released_n",
	"to_slots_dm", "to_slots_n", "seedlings", "released", "paused_h", "nonviable"]

var id: int = 1
var label: String = "Lebensbaum"
var position := Vector3.ZERO
var crown_m2: float = 20.0
var crown_cells: PackedInt32Array = PackedInt32Array()   # Rasterzellen des Ökosystems unter der Krone
var root_cells: PackedInt32Array = PackedInt32Array()    # Wurzelraum (LifeTreeModule.root_cells, nicht im Spielstand)
var bio_dm: float = 0.0
var n_kg: float = 0.0
var slots: Array = []          # je Platz {} (frei) oder Keimling-Datensatz (DevelopmentSystem)
var bed: Array = []            # laufende Aufnahmevorgänge (RootBed)
var book: Dictionary = {}
var start_dm: float = 0.0
var start_n: float = 0.0
var created_t: float = 0.0
var founded_by: int = 0        # Gründungsprojekt (0 = Baum der Karte)
var status_text: String = ""   # letzter Grund, warum kein Keim startet (Anzeige)
var base_genes: Dictionary = {}  # Alpha 1.7: Grundbauplan des Baums (Gene)
var traits: Array = []           # Alpha 1.7: aufgenommene Merkmale [{trait, value, source, part, t}]; Tiermerkmale (1.9) auch origin, strength, used
var minerals: Dictionary = {}    # Alpha 1.9 (D23 a): Vorrat an Metall und Stein {Material: kg} – nie Biomasse (TreeMinerals)
var mineral_in: Dictionary = {}  # insgesamt aufgenommen {Material: kg}
var mineral_out: Dictionary = {} # insgesamt in Jungwesen eingebaut {Material: kg}


func _init() -> void:
	for k in BOOK_KEYS:
		book[k] = 0.0


func slots_dm() -> float:
	var s := 0.0
	for sl in slots:
		s += float((sl as Dictionary).get("dm", 0.0))
	return s


func slots_n() -> float:
	var s := 0.0
	for sl in slots:
		s += float((sl as Dictionary).get("n", 0.0))
	return s


func bed_dm() -> float:
	var s := 0.0
	for b in bed:
		s += float(b["dm"])
	return s


func bed_n() -> float:
	var s := 0.0
	for b in bed:
		s += float(b["n"])
	return s


func balance() -> Dictionary:
	var dm := bio_dm + slots_dm() + bed_dm()
	var n := n_kg + slots_n() + bed_n()
	var exp_dm := start_dm + float(book["fixed"]) - float(book["respired"]) + float(book["bed_dm"]) - float(book["bed_loss_dm"]) - float(book["released_dm"])
	var exp_n := start_n + float(book["n_soil"]) + float(book["bed_n"]) - float(book["bed_loss_n"]) - float(book["released_n"])
	return {"dm": dm, "n": n, "dm_err": dm - exp_dm, "n_err": n - exp_n}


func busy_slots() -> int:
	var k := 0
	for sl in slots:
		if not (sl as Dictionary).is_empty():
			k += 1
	return k


func to_dict() -> Dictionary:
	var d := {"id": id, "label": label, "pos": [position.x, position.y, position.z], "crown_m2": crown_m2, "crown_cells": Array(crown_cells),
		"bio_dm": bio_dm, "n_kg": n_kg, "slots": slots.duplicate(true), "bed": bed.duplicate(true), "book": book.duplicate(),
		"start_dm": start_dm, "start_n": start_n, "created_t": created_t, "founded_by": founded_by,
		"base_genes": base_genes.duplicate(true), "traits": traits.duplicate(true)}
	if not mineral_in.is_empty():
		d["minerals"] = {"stock": minerals.duplicate(), "in": mineral_in.duplicate(), "out": mineral_out.duplicate()}
	return d


static func from_dict(d: Dictionary) -> LifeTree:
	var t := LifeTree.new()
	t.id = int(d.get("id", 1))
	t.label = str(d.get("label", "Lebensbaum"))
	var p: Array = d.get("pos", [0, 0, 0])
	t.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	t.crown_m2 = float(d.get("crown_m2", 20.0))
	t.crown_cells = PackedInt32Array(d.get("crown_cells", []))
	t.bio_dm = float(d.get("bio_dm", 0.0))
	t.n_kg = float(d.get("n_kg", 0.0))
	t.slots = (d.get("slots", []) as Array).duplicate(true)
	t.bed = (d.get("bed", []) as Array).duplicate(true)
	var bk: Dictionary = d.get("book", {})
	for k in BOOK_KEYS:
		t.book[k] = float(bk.get(k, 0.0))
	t.start_dm = float(d.get("start_dm", 0.0))
	t.start_n = float(d.get("start_n", 0.0))
	t.created_t = float(d.get("created_t", 0.0))
	t.founded_by = int(d.get("founded_by", 0))
	t.base_genes = Genome.normalize((d.get("base_genes", {}) as Dictionary).duplicate(true))
	for sl in t.slots:
		if (sl as Dictionary).has("genes"):
			Genome.normalize(sl["genes"])
			for k in ["seed", "paused_h"]:
				if sl.has(k):
					sl[k] = int(sl[k])
	t.traits = (d.get("traits", []) as Array).duplicate(true)
	var md: Dictionary = d.get("minerals", {})
	for e in [["stock", t.minerals], ["in", t.mineral_in], ["out", t.mineral_out]]:
		for m in md.get(e[0], {}):
			(e[1] as Dictionary)[str(m)] = float(md[e[0]][m])
	return t
