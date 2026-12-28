class_name DocumentSystem
extends RefCounted
## Alpha 1.16 (Prompt 11 §3, §7–9, §13, §18): Aufzeichnungen. Eine Aufzeichnung hängt an wirklichen Stücken (Trägern); ihr
## Inhalt sind die geschriebenen Zeichen (tokens: Zeichen-IDs eines Systems) an festen Plätzen der Trägerfläche.
## Getrennt gehalten: Weltzustand (nirgends hier) – Aussage des Autors (statement, nur Spielerdiagnose und Abschrift) –
## physische Zeichen (tokens, legible) – Verständnis des Lesers (LiteracySystem) – Überzeugung und Fähigkeit des Lesers (Geist).
## docs: id → {id, sys, author, t, kind, label, carriers: [{piece, cap, method, snap}], sections: [Abschnitt], origin {doc, author, t},
##             chain: [{doc, by, t}], version_of, lost_t, merged_into}
## Abschnitt: {type, fmt, tokens, legible, carrier, at (erster Platz), statement, ref, author, t, src {doc, author, t}, adh, errors}
## Platz k von cap Plätzen liegt bei (k + 0,5) ÷ cap der Länge des Trägers: Wird er geteilt, gehen die Zeichen mit ihrem Stück.

var ctx: LifeContext
var docs: Dictionary = {}
var by_piece: Dictionary = {}        # Träger-Stück → Aufzeichnung (abgeleitet)
var next_id: int = 1
var stats := {"written": 0, "copied": 0, "read": 0, "lost": 0, "signs_damaged": 0, "erased": 0}


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func dcfg() -> Dictionary:
	return ctx.writing.cfg.get("damage", {}) if ctx.writing != null else {}


# ── Träger ────────────────────────────────────────

## Beschreibbare Fläche eines Stücks [m²]: seine größte Seite (runde Stäbe: Länge × Durchmesser).
static func face_area_m2(mp: MaterialPiece) -> float:
	var d := [mp.dims_m.x, mp.dims_m.y, mp.dims_m.z]
	d.sort()
	return float(d[1]) * float(d[2]) * (0.6 if mp.shape in ["lump", "flake"] else 1.0)


## Aufzeichnung auf einem Gegenstand (Stück oder Verbund: Wachstafel, Buch) oder {}.
func doc_on(object_id: int) -> Dictionary:
	if by_piece.has(object_id):
		return docs[by_piece[object_id]]
	var a: Assembly = ctx.assemblies.get(object_id, null)
	if a != null:
		for pid in a.part_ids:
			if by_piece.has(int(pid)):
				return docs[by_piece[int(pid)]]
	return {}


func used(doc: Dictionary, carrier: int) -> int:
	var n := 0
	for s in doc["sections"]:
		if int(s["carrier"]) == carrier:
			n = maxi(n, int(s["at"]) + (s["tokens"] as Array).size())
	return n


func free_places(doc: Dictionary, carrier: int) -> int:
	var c: Dictionary = doc["carriers"][carrier]
	return maxi(0, int(c["cap"]) - used(doc, carrier)) if int(c["piece"]) != 0 else 0


## Neue leere Aufzeichnung auf einem Träger.
func create(sys: int, author: int, piece: MaterialPiece, cap: int, method: String, kind: String, label: String) -> Dictionary:
	var id := next_id
	next_id += 1
	var doc := {"id": id, "sys": sys, "author": author, "t": ctx.now(), "kind": kind, "label": label, "carriers": [], "sections": [],
		"origin": {"doc": id, "author": author, "t": ctx.now()}, "chain": [], "version_of": 0, "lost_t": -1.0, "merged_into": 0}
	docs[id] = doc
	add_carrier(doc, piece, cap, method)
	return doc


func add_carrier(doc: Dictionary, piece: MaterialPiece, cap: int, method: String) -> int:
	(doc["carriers"] as Array).append({"piece": piece.id, "cap": cap, "method": method, "snap": _snap(piece)})
	by_piece[piece.id] = int(doc["id"])
	piece.lithic["doc"] = int(doc["id"])
	piece.visual_version += 1
	return (doc["carriers"] as Array).size() - 1


func _snap(piece: MaterialPiece) -> Dictionary:
	return {"kg": piece.mass_kg, "wear": piece.wear, "scraped": float(piece.lithic.get("scraped_kg", 0.0)), "t": ctx.now()}


func add_section(doc: Dictionary, carrier: int, type: String, fmt: String, tokens: Array, statement: Dictionary, author: int, src: Dictionary, adh: float, ref: Dictionary = {}, errors: Array = []) -> Dictionary:
	var leg: Array = []
	for _i in tokens.size():
		leg.append(1.0)
	var s := {"type": type, "fmt": fmt, "tokens": tokens.duplicate(), "legible": leg, "carrier": carrier, "at": used(doc, carrier), "statement": statement.duplicate(true),
		"author": author, "t": ctx.now(), "src": src.duplicate(true), "adh": adh, "ref": ref.duplicate(true), "errors": errors.duplicate(true)}
	(doc["sections"] as Array).append(s)
	var mp: MaterialPiece = ctx.material_pieces.get(int(doc["carriers"][carrier]["piece"]), null)
	if mp != null:
		touch(mp)
	return s


## Darstellung auffrischen: das Stück und, wenn es verbaut ist, sein Verbund (Wachstafel, Buch).
func touch(mp: MaterialPiece) -> void:
	mp.visual_version += 1
	if mp.assembly_id != 0 and ctx.assemblies.has(mp.assembly_id):
		(ctx.assemblies[mp.assembly_id] as Assembly).visual_version += 1


# ── Lesbarkeit ────────────────────────────────────

static func token_legible(p_ctx: LifeContext, s: Dictionary, i: int) -> bool:
	return int(s["tokens"][i]) != 0 and float(s["legible"][i]) >= float(p_ctx.writing.cfg.get("read", {}).get("legible_min", 0.4))


## Anteil lesbarer Zeichen der ganzen Aufzeichnung (0..1); eine leere Aufzeichnung hat keinen (1).
func legibility(doc: Dictionary) -> float:
	var n := 0
	var ok := 0
	for s in doc["sections"]:
		for i in (s["tokens"] as Array).size():
			n += 1
			if token_legible(ctx, s, i):
				ok += 1
	return float(ok) / float(n) if n > 0 else 1.0


func _hurt(doc: Dictionary, carrier: int, amount: float, from_k: float = 0.0, to_k: float = 1.0) -> int:
	if amount <= 0.0:
		return 0
	var cap := float(maxi(1, int(doc["carriers"][carrier]["cap"])))
	var lm := float(ctx.writing.cfg.get("read", {}).get("legible_min", 0.4))
	var n := 0
	for s in doc["sections"]:
		if int(s["carrier"]) != carrier:
			continue
		var leg: Array = s["legible"]
		for i in leg.size():
			var at := (float(int(s["at"]) + i) + 0.5) / cap
			if at < from_k or at > to_k:
				continue
			var was := float(leg[i])
			leg[i] = snappedf(maxf(0.0, was - amount), 1e-6)
			if was >= lm and float(leg[i]) < lm:
				n += 1
	if n > 0:
		stats["signs_damaged"] = int(stats["signs_damaged"]) + n
		var mp: MaterialPiece = ctx.material_pieces.get(int(doc["carriers"][carrier]["piece"]), null)
		if mp != null:
			touch(mp)
	return n


## Schäden aus dem tatsächlichen Zustand der Träger (alle check_s Sekunden): Abtrag der Oberfläche gegen die Rillentiefe,
## Verschleiß, Verbrennen, Hitze (Verkohlen, verlaufendes Wachs), Nässe bei Tinte, wieder weich gewordener Ton, Abrieb ohne Bindemittel.
func damage_step(dt: float) -> void:
	var c := dcfg()
	var hour_s := float(ctx.c("day_night").get("day_length_s", 600.0)) / 24.0
	for id in SaveManager.sorted_keys(docs):
		var doc: Dictionary = docs[id]
		if float(doc["lost_t"]) >= 0.0 or int(doc["merged_into"]) != 0:
			continue
		var alive := false
		for k in (doc["carriers"] as Array).size():
			var ca: Dictionary = doc["carriers"][k]
			var pid := int(ca["piece"])
			if pid == 0:
				continue
			var mp: MaterialPiece = ctx.material_pieces.get(pid, null)
			if mp == null:
				_carrier_gone(doc, k, "Träger #%d gibt es nicht mehr" % pid)
				continue
			alive = true
			var snap: Dictionary = ca["snap"]
			var hurt := 0.0
			var kg0 := maxf(1e-9, float(snap["kg"]))
			var scraped := float(mp.lithic.get("scraped_kg", 0.0)) - float(snap["scraped"])
			if scraped > 0.0:
				# abgeschabte Schicht gegen die Tiefe der Zeichen (Tinte: dünner Film)
				var depth := scraped / maxf(1.0, mp.material().density) / maxf(1e-6, face_area_m2(mp))
				hurt += depth / maxf(5e-5, float(ctx.writing.cfg.get("carriers", {}).get(str(ca.get("mat", mp.material_id)), {}).get("depth_m", 5e-5)))
			elif mp.mass_kg < kg0 * 0.999 and (mp.material().combustible or ctx.fire != null and ctx.fire.burning.has(pid)):
				hurt += (1.0 - mp.mass_kg / kg0) * 2.0      # brennt ab
			if mp.wear > float(snap["wear"]):
				hurt += (mp.wear - float(snap["wear"])) * float(c.get("wear_factor", 1.0))
			var t_k := mp.temperature_k()
			var method := str(ca["method"])
			if method == "wachs":
				if t_k >= float(c.get("wax_melt_k", 336.0)):
					hurt += 1.0
				elif t_k >= float(c.get("wax_soft_k", 318.0)):
					hurt += float(c.get("wax_smear_per_s", 0.02)) * dt
			elif t_k >= float(c.get("char_k", 480.0)) and mp.material().combustible:
				hurt += float(c.get("char_per_s", 0.05)) * dt
			if method == "eindruecken" and mp.material_id == "clay" and float(mp.lithic.get("fired", 0.0)) <= 0.0 \
					and bool(mp.lithic.get("sign_dry", false)) and float(mp.lithic.get("water", 0.0)) > float(c.get("clay_soft_w", 0.16)):
				hurt += float(c.get("clay_smear_per_s", 0.01)) * dt
			if method == "eindruecken" and mp.material_id == "clay" and float(mp.lithic.get("water", 0.0)) < float(c.get("clay_soft_w", 0.16)) * 0.6:
				mp.lithic["sign_dry"] = true
			snap["kg"] = mp.mass_kg
			snap["wear"] = mp.wear
			snap["scraped"] = float(mp.lithic.get("scraped_kg", 0.0))
			if hurt > 0.0:
				_hurt(doc, k, hurt)
			if method == "tinte":
				_ink_step(doc, k, mp, dt / hour_s, c)
		if not alive:
			_lose(doc, "kein Träger mehr")


func _ink_step(doc: Dictionary, k: int, mp: MaterialPiece, hours: float, c: Dictionary) -> void:
	var wet := PaperSystem.wetness(ctx, mp) > 0.5
	for s in doc["sections"]:
		if int(s["carrier"]) != k:
			continue
		var loose := 1.0 - float(s.get("adh", 0.9))
		var loss := loose * float(c.get("rub_per_day", 0.01)) * hours / 24.0
		if wet:
			loss += loose * float(c.get("ink_wet_per_h", 0.25)) * hours
		if loss <= 0.0:
			continue
		var leg: Array = s["legible"]
		for i in leg.size():
			leg[i] = maxf(0.0, float(leg[i]) - loss)


func _carrier_gone(doc: Dictionary, k: int, why: String) -> void:
	var pid := int(doc["carriers"][k]["piece"])
	doc["carriers"][k]["piece"] = 0
	doc["carriers"][k]["gone"] = why
	by_piece.erase(pid)
	for i in range((doc["sections"] as Array).size() - 1, -1, -1):
		if int(doc["sections"][i]["carrier"]) == k:
			(doc["sections"] as Array).remove_at(i)          # der Inhalt ist mit dem Träger fort – nichts bleibt zum Wiederherstellen
	ctx.log_event("record_page_lost", [int(doc["author"])], {"doc": int(doc["id"]), "page": k, "why": why})


func _lose(doc: Dictionary, why: String) -> void:
	doc["lost_t"] = ctx.now()
	doc["sections"] = []
	stats["lost"] = int(stats["lost"]) + 1
	ctx.log_event("record_lost", [int(doc["author"])], {"doc": int(doc["id"]), "why": why})


## Ein Träger wurde geteilt (Schnitt, Bruch): shares = Anteile der Teile entlang seiner Länge (Summe 1). Jedes Zeichen bleibt auf dem
## Teil, auf dem es stand; ein Abschnitt über einer Trennstelle zerfällt in Bruchstücke. Nichts steht danach doppelt da.
func on_split(old_id: int, ids: Array, shares: Array) -> void:
	if not by_piece.has(old_id) or ids.is_empty():
		return
	var doc: Dictionary = docs[by_piece[old_id]]
	var k := -1
	for i in (doc["carriers"] as Array).size():
		if int(doc["carriers"][i]["piece"]) == old_id:
			k = i
	by_piece.erase(old_id)
	if k < 0:
		return
	var old: Dictionary = doc["carriers"][k]
	var cap := int(old["cap"])
	var bounds: Array = [0]
	var sum := 0.0
	for i in ids.size():
		sum += float(shares[i])
		bounds.append(clampi(int(floorf(sum * float(cap) + 1e-6)), int(bounds[-1]), cap) if i < ids.size() - 1 else cap)
	var idx: Array = []                    # Teil → Träger-Nummer
	for i in ids.size():
		var mp: MaterialPiece = ctx.material_pieces.get(int(ids[i]), null)
		var e := {"piece": mp.id if mp != null else 0, "cap": int(bounds[i + 1]) - int(bounds[i]), "method": str(old["method"]), "mat": str(old.get("mat", "")), "snap": _snap(mp) if mp != null else {}}
		if i == 0:
			doc["carriers"][k] = e
			idx.append(k)
		else:
			(doc["carriers"] as Array).append(e)
			idx.append((doc["carriers"] as Array).size() - 1)
		if mp != null:
			by_piece[mp.id] = int(doc["id"])
			mp.lithic["doc"] = int(doc["id"])
	var out: Array = []
	for s in doc["sections"]:
		if int(s["carrier"]) != k:
			out.append(s)
			continue
		var at := int(s["at"])
		var n: int = (s["tokens"] as Array).size()
		var part := 0
		for i in ids.size():
			var lo := maxi(at, int(bounds[i]))
			var hi := mini(at + n, int(bounds[i + 1]))
			if hi <= lo:
				continue
			var t: Dictionary = (s as Dictionary).duplicate(true)
			t["tokens"] = (s["tokens"] as Array).slice(lo - at, hi - at)
			t["legible"] = (s["legible"] as Array).slice(lo - at, hi - at)
			t["carrier"] = int(idx[i])
			t["at"] = lo - int(bounds[i])
			if hi - lo < n:
				part += 1
				t["broken"] = "Bruchstück %d" % part
			out.append(t)
	doc["sections"] = out
	ctx.log_event("record_split", [int(doc["author"])], {"doc": int(doc["id"]), "pieces": ids.duplicate()})


## Alles auf einem Träger löschen (Wachs glätten, Ton neu kneten, Oberfläche abschaben): Die Zeichen sind weg, der Platz ist wieder frei.
func erase_carrier(doc: Dictionary, k: int) -> int:
	var n := 0
	for i in range((doc["sections"] as Array).size() - 1, -1, -1):
		if int(doc["sections"][i]["carrier"]) == k:
			n += (doc["sections"][i]["tokens"] as Array).size()
			(doc["sections"] as Array).remove_at(i)
	stats["erased"] = int(stats["erased"]) + n
	var mp: MaterialPiece = ctx.material_pieces.get(int(doc["carriers"][k]["piece"]), null)
	if mp != null:
		touch(mp)
	return n


## Kette der Abschriften bis zur Ursprungsaufzeichnung: [{doc, author, t}, …] (erste = diese).
func source_chain(doc: Dictionary) -> Array:
	var out: Array = [{"doc": int(doc["id"]), "author": int(doc["author"]), "t": float(doc["t"])}]
	for c in doc["chain"]:
		out.append({"doc": int(c["doc"]), "author": int(c["by"]), "t": float(c["t"])})
	return out


func open_docs() -> Array:
	var out: Array = []
	for id in SaveManager.sorted_keys(docs):
		if float(docs[id]["lost_t"]) < 0.0 and int(docs[id]["merged_into"]) == 0:
			out.append(docs[id])
	return out


# ── Prüfung und Speichern ─────────────────────────

func audit() -> Array:
	var errs: Array = []
	for id in SaveManager.sorted_keys(docs):
		var doc: Dictionary = docs[id]
		if not ctx.writing.symbols.systems.has(int(doc["sys"])):
			errs.append("Aufzeichnung #%d: Zeichensystem #%d fehlt" % [int(id), int(doc["sys"])])
			continue
		var places := {}
		for s in doc["sections"]:
			var k := int(s["carrier"])
			if k < 0 or k >= (doc["carriers"] as Array).size():
				errs.append("Aufzeichnung #%d: Abschnitt ohne Träger" % int(id))
				continue
			if (s["tokens"] as Array).size() != (s["legible"] as Array).size():
				errs.append("Aufzeichnung #%d: Zeichen und Lesbarkeit passen nicht" % int(id))
			for i in (s["tokens"] as Array).size():
				var p := "%d:%d" % [k, int(s["at"]) + i]
				if places.has(p):
					errs.append("Aufzeichnung #%d: Platz %s doppelt beschrieben" % [int(id), p])
				places[p] = true
				if int(s["at"]) + i >= int(doc["carriers"][k]["cap"]):
					errs.append("Aufzeichnung #%d: mehr Zeichen als Fläche" % int(id))
		for k in (doc["carriers"] as Array).size():
			var pid := int(doc["carriers"][k]["piece"])
			if pid != 0 and int(doc["merged_into"]) == 0 and int(by_piece.get(pid, 0)) != int(id):
				errs.append("Aufzeichnung #%d: Träger #%d gehört zu #%d" % [int(id), pid, int(by_piece.get(pid, 0))])
	return errs


func to_dict() -> Dictionary:
	var out := {}
	for id in SaveManager.sorted_keys(docs):
		out[str(id)] = (docs[id] as Dictionary).duplicate(true)
	return {"docs": out, "next_id": next_id, "stats": stats.duplicate()}


func from_dict(d: Dictionary) -> Array:
	docs.clear()
	by_piece.clear()
	var errs: Array = []
	for key in d.get("docs", {}):
		var src: Dictionary = (d["docs"][key] as Dictionary).duplicate(true)
		for f in ["id", "sys", "author", "version_of", "merged_into"]:
			src[f] = int(src.get(f, 0))
		for f in ["t", "lost_t"]:
			src[f] = float(src.get(f, -1.0))
		src["origin"] = {"doc": int(src["origin"].get("doc", 0)), "author": int(src["origin"].get("author", 0)), "t": float(src["origin"].get("t", 0.0))}
		var ch: Array = []
		for c in src.get("chain", []):
			ch.append({"doc": int(c["doc"]), "by": int(c["by"]), "t": float(c["t"])})
		src["chain"] = ch
		for c in src["carriers"]:
			c["piece"] = int(c["piece"])
			c["cap"] = int(c["cap"])
			for f in c.get("snap", {}):
				c["snap"][f] = float(c["snap"][f])
		for s in src["sections"]:
			s["carrier"] = int(s["carrier"])
			s["at"] = int(s["at"])
			s["author"] = int(s["author"])
			s["t"] = float(s["t"])
			var tk: Array = []
			for v in s["tokens"]:
				tk.append(int(v))
			s["tokens"] = tk
			var lg: Array = []
			for v in s["legible"]:
				lg.append(float(v))
			s["legible"] = lg
			for f in s.get("ref", {}):
				s["ref"][f] = int(s["ref"][f])
			s["src"] = {"doc": int(s["src"].get("doc", 0)), "author": int(s["src"].get("author", 0)), "t": float(s["src"].get("t", 0.0))}
			DocumentSystem.normalize_statement(s["statement"])
			for e in s.get("errors", []):
				if (e as Dictionary).has("at"):
					e["at"] = int(e["at"])
		docs[int(src["id"])] = src
		if float(src["lost_t"]) < 0.0 and int(src["merged_into"]) == 0:
			for c in src["carriers"]:
				if int(c["piece"]) == 0:
					continue
				if not ctx.material_pieces.has(int(c["piece"])):
					errs.append("Aufzeichnung #%d: Träger #%d fehlt – die Seite gilt als verloren" % [int(src["id"]), int(c["piece"])])
				by_piece[int(c["piece"])] = int(src["id"])
	next_id = int(d.get("next_id", docs.size() + 1))
	for k in d.get("stats", {}):
		stats[k] = int(d["stats"][k])
	return errs


## Zahlen einer Aussage nach JSON wieder als ganze Zahlen.
static func normalize_statement(st: Dictionary) -> void:
	for f in ["n", "days", "nid", "iid", "who", "at"]:
		if st.has(f):
			st[f] = int(st[f])
