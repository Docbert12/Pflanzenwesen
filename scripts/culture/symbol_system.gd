class_name SymbolSystem
extends RefCounted
## Alpha 1.16 (Prompt 11 §5–6): Zeichensysteme. Ein Zeichen hat eine ID, eine sichtbare Form (Strichmuster), eine Bedeutung
## NUR innerhalb seines Systems, einen Ursprung und Nutzer. Zwei Systeme dürfen dieselbe Form mit verschiedener Bedeutung
## haben; eine globale Zuordnung „dieses Bild bedeutet überall dasselbe“ gibt es nicht.
## Bedeutungen sind strukturierte Texte (Spielmodell, keine Simulation natürlicher Sprache):
##   tun:<Vorgang>  teil:<Stoff oder Form>  stoff:<Material>  nahrung:<Sorte>  ort:<Spalte x>,<z>  wer:<Wesen>  zahl:<1|5|10|50|100>
##   gut  schlecht  warnung  regel  r:<Inhalt>  deutung  d:<Inhalt>  mond:voll  tag  dok:<Art>
## Ein Wesen prägt ein Zeichen, wenn es eine Bedeutung festhalten will, für die es in seinem System keins kennt (coin). Kennt
## es das Zeichen eines anderen dafür nicht, entsteht eine Variante – zwei Formen für dieselbe Bedeutung.

const GRID := 12                     # mögliche Striche einer Form

var systems: Dictionary = {}         # id → {id, founder, t, name, parent, signs: {sid → {form, meaning, by, t, uses}}, next_sign}
var next_id: int = 1


func create(founder: int, t: float, p_name: String = "", parent: int = 0) -> int:
	var id := next_id
	next_id += 1
	systems[id] = {"id": id, "founder": founder, "t": t, "name": p_name if p_name != "" else "Zeichen von #%d" % founder, "parent": parent, "signs": {}, "next_sign": 1}
	return id


func sign_of(sys: int, sid: int) -> Dictionary:
	if not systems.has(sys):
		return {}
	return (systems[sys]["signs"] as Dictionary).get(sid, {})


func meaning(sys: int, sid: int) -> String:
	return str(sign_of(sys, sid).get("meaning", ""))


## Alle Zeichen eines Systems mit dieser Bedeutung (mehrere = Varianten), aufsteigend.
func find(sys: int, p_meaning: String) -> Array:
	var out: Array = []
	if not systems.has(sys):
		return out
	for sid in SaveManager.sorted_keys(systems[sys]["signs"]):
		if str(systems[sys]["signs"][sid]["meaning"]) == p_meaning:
			out.append(int(sid))
	return out


static func bits(v: int) -> int:
	var n := 0
	while v != 0:
		n += v & 1
		v >>= 1
	return n


static func similar(a: int, b: int, max_bits: int) -> bool:
	return a != b and bits(a ^ b) <= max_bits


## Neues Zeichen prägen. Zahlen bekommen feste, abzählbare Formen (n Striche), alles andere ein Strichmuster aus dem
## Zufallsstrom des Wesens, das im eigenen System noch nicht vorkommt. Rückgabe Zeichen-ID (0 = kein Platz mehr).
func coin(sys: int, p_meaning: String, by: Creature, t: float, sc: Dictionary) -> int:
	if not systems.has(sys):
		return 0
	var s: Dictionary = systems[sys]
	var signs: Dictionary = s["signs"]
	if signs.size() >= int(sc.get("max_signs", 160)):
		return 0
	var used := {}
	for k in signs:
		used[int(signs[k]["form"])] = true
	var form := 0
	if p_meaning == "zahl:1":
		form = 1                         # ein Strich
	else:
		var lo := int(sc.get("strokes_min", 3))
		var hi := int(sc.get("strokes_max", 5))
		for _k in 200:
			form = 0
			var want := by.rng.randi_range(lo, hi)
			while bits(form) < want:
				form |= 1 << by.rng.randi_range(0, GRID - 1)
			if not used.has(form):
				break
	if used.has(form):
		return 0
	var sid := int(s["next_sign"])
	s["next_sign"] = sid + 1
	signs[sid] = {"form": form, "meaning": p_meaning, "by": by.id, "t": t, "uses": 0}
	return sid


## Zahl n als Folge von Bedeutungen aus den Zahlzeichen, die das Wesen kennt (Einerstrich immer): additive Schreibweise.
static func number_meanings(n: int, known_bundles: Array) -> Array:
	var out: Array = []
	var b: Array = known_bundles.duplicate()
	b.sort()
	b.reverse()
	var rest := maxi(0, n)
	for v in b:
		if int(v) <= 1:
			continue
		while rest >= int(v):
			out.append("zahl:%d" % int(v))
			rest -= int(v)
	for _i in rest:
		out.append("zahl:1")
	return out


static func number_value(meanings: Array) -> int:
	var n := 0
	for m in meanings:
		if str(m).begins_with("zahl:"):
			n += int(str(m).substr(5))
	return n


## Lesbare Bedeutung für den Spieler.
const TOKEN_NAME := {"gut": "gelungen", "schlecht": "misslungen", "warnung": "Warnung", "regel": "Regel", "deutung": "Deutung", "tag": "Tag", "wasser": "Wasser", "stab": "Maßeinheit",
	"verbinden": "Verbinden", "schlagen": "Schlagen", "giessen": "Gießen", "abschlagen": "Abschlagen", "anspitzen": "Anspitzen", "flechten": "Flechten",
	"besser_als": "besser als mit", "sicher": "gelingt öfter", "schnell": "geht schneller", "lashing": "Umwickeln", "korb": "Korb", "matte": "Matte", "netz": "Netz"}
const CAUSE_NAME := {"handlung_vorher": "eigene Handlung davor", "baum": "Lebensbaum", "ort": "dieser Ort", "zufall": "Zufall", "jemand_anderes": "ein anderes Wesen"}


static func label(m: String, ctx: LifeContext = null) -> String:
	var p := m.split(":", true, 1)
	var rest := p[1] if p.size() > 1 else ""
	match p[0]:
		"tun":
			return str(TOKEN_NAME.get(rest, rest))
		"teil", "stoff":
			return str(TOKEN_NAME.get(rest, ProceduralKnowledge._mat(rest)))
		"tier":
			return str(ctx.animals_sys.species(rest).get("name", rest)) if ctx != null and ctx.animals_sys != null else rest
		"nahrung":
			return "Nahrung: %s" % PlantEffects._name(ctx, rest)
		"ort":
			return "Ort (%s)" % rest
		"wer":
			return "Wesen #%s" % rest
		"zahl":
			return rest
		"r":
			return "„%s“" % NormSystem._expected(rest)
		"d":
			return "„%s“" % str(CAUSE_NAME.get(rest, rest))
		"mond":
			return "voller Mond"
		"dok":
			return "Aufzeichnung (%s)" % rest
	return str(TOKEN_NAME.get(m, m))


func to_dict() -> Dictionary:
	var out := {}
	for id in SaveManager.sorted_keys(systems):
		var s: Dictionary = (systems[id] as Dictionary).duplicate(true)
		var sg := {}
		for k in SaveManager.sorted_keys(s["signs"]):
			sg[str(k)] = s["signs"][k]
		s["signs"] = sg
		out[str(id)] = s
	return {"systems": out, "next_id": next_id}


func from_dict(d: Dictionary) -> void:
	systems.clear()
	for k in d.get("systems", {}):
		var s: Dictionary = (d["systems"][k] as Dictionary).duplicate(true)
		s["id"] = int(s["id"])
		s["founder"] = int(s.get("founder", 0))
		s["parent"] = int(s.get("parent", 0))
		s["next_sign"] = int(s.get("next_sign", 1))
		var sg := {}
		for x in s.get("signs", {}):
			var e: Dictionary = s["signs"][x]
			sg[int(str(x))] = {"form": int(e["form"]), "meaning": str(e["meaning"]), "by": int(e.get("by", 0)), "t": float(e.get("t", 0.0)), "uses": int(e.get("uses", 0))}
		s["signs"] = sg
		systems[int(str(k))] = s
	next_id = int(d.get("next_id", systems.size() + 1))
