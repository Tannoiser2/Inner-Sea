## Civiltà automatica (BOT) secondo le regole del solitario del Playbook (p.20-25).
## Segue le priorità scritte per lo schieramento dei dischi, il gioco delle carte, le Negazioni, la Competizione,
## i talenti, la pesca e la regola di Enea. Dove le regole lasciano «scelte equivalenti» usa il metodo A del Playbook
## («usa la testa»: ciò che giova di più al BOT o nuoce di più al suo nemico), provando le alternative su copie della
## partita in cui le mani avversarie e il mazzo sono rimescolati (non bara).
class_name Npc
extends RefCounted

var rng := RandomNumberGenerator.new()
var guida: IA
var profondo := false

## Categoria di gioco delle carte Fato (Playbook p.21): 1 pesca, 2 Meraviglie, 3 danneggia Meraviglie, 4 PV,
## 5 talenti, 6 fa perdere carte, 7 fa perdere PV, 8 fa perdere talenti, 9 toglie dischi, 10 mette Barbari,
## 11 mette dischi propri, 12 altro. 0 = il BOT non la gioca (gli costerebbe dischi, carte o talenti).
const CATEGORIA := {
	1: 9, 2: 9, 3: 9, 4: 9, 5: 9, 7: 11, 9: 1, 10: 9, 11: 9, 12: 10, 13: 9, 14: 11, 16: 5, 17: 9, 18: 5, 20: 9,
	21: 9, 22: 9, 23: 9, 24: 9, 25: 4, 27: 5, 28: 3, 29: 1, 30: 9, 31: 10, 32: 11, 33: 9, 34: 9, 35: 11, 36: 1,
	37: 9, 39: 9, 40: 9, 41: 9, 42: 9, 43: 9, 44: 9, 46: 11, 47: 9, 48: 9, 49: 10, 51: 0, 52: 5, 53: 7, 55: 9,
	56: 1, 57: 9, 58: 0, 59: 9, 60: 6, 63: 11, 64: 5, 67: 6, 76: 11, 77: 12, 78: 11, 81: 5, 82: 5, 83: 5, 84: 5,
	88: 5, 90: 1, 91: 1, 92: 6, 93: 4, 95: 2, 97: 4,
}

func _init(seme: int = 0) -> void:
	rng.seed = seme if seme != 0 else randi()
	guida = IA.new("facile", "bilanciata", rng.randi())
	guida.profondo = true

static func categoria(id: int) -> int:
	return int(CATEGORIA.get(id, 12))

# =====================================================================================
# INGRESSO
# =====================================================================================

func decidi(m: Motore):
	var a: Dictionary = m.st["attesa"]
	var c: String = a["chi"]
	if c.begins_with("posto:"):
		return guida.decidi(m)
	var msg: String = a["msg"]
	match msg:
		"msg_ritiro", "msg_reinsediamento":
			return ""   # i BOT saltano il Ritiro e non indeboliscono le loro Città
		"msg_schiera":
			return _schiera(m, c, a, int(a["arg"][0]))
		"msg_turno_carte":
			return _turno_carte(m, c, a)
		"msg_nega":
			return _nega(m, c, a)
		"msg_comp_carte":
			return _comp_carte(m, c, a)
		"msg_abilita_comp", "msg_tempio", "msg_gallia_disco", "msg_bianco_altra", "msg_bianco_mare":
			return _vince_o_pareggia(m, c, a)
		"msg_capitano":
			return 0 if a["opz"].has(0) else a["opz"][0]
		"msg_compra_carte":
			return _compra(m, c, a)
		"msg_usa_fonte":
			return "si" if m.st["civ"][c]["mano"].size() <= 5 and a["opz"].has("si") else a["opz"][-1]
		"msg_usa_merav", "msg_saga", "msg_oracolo_gioca":
			if msg == "msg_saga" and a["opz"].has("talento"):
				return "talento"
			return "si" if a["opz"].has("si") else a["opz"][0]
		"msg_enea":
			return _enea(m, c, a)
		"msg_enea_civ":
			return c if a["opz"].has(c) else a["opz"][0]
		"msg_enea_area":
			return _enea_area(m, c, a)
		"msg_scarta_eccesso", "msg_scarta_una", "msg_tieni_una", "msg_mercante", "msg_maestro_spie":
			pass
	match a["tipo"]:
		"perdita":
			return _perdita(m, c, a)
		"carte":
			if a["msg"] == "msg_scarta_eccesso":
				return _scarti(c, a["opz"], int(a["extra"]["min"]))
		"carta":
			if msg in ["msg_tieni_una", "msg_mercante", "msg_maestro_spie"]:
				return _carta_da_tenere(a["opz"])
			if msg == "msg_scarta_una":
				var s := _scarti(c, a["opz"].filter(func(x): return int(x) > 0), 1)
				return s[0] if s.size() > 0 else a["opz"][0]
		"area":
			if msg == "msg_piazza" and a["arg"].size() > 1 and str(a["arg"][1]) == c:
				return _schiera(m, c, a, int(a["arg"][0]))
		"paga_merav":
			return guida.decidi(m)
	# scelte dentro le carte e scelte equivalenti: «usa la testa», provando le alternative
	if not profondo and a["opz"].size() > 1 and a["opz"].size() <= 14 and a["tipo"] in ["opzione", "area", "carta"]:
		var r = _migliore_simulando(m, c, a)
		if r != null:
			return r
	return guida.decidi(m)

# =====================================================================================
# NEMICI E VALORI
# =====================================================================================

func _nemici_ordinati(m: Motore, c: String) -> Array:
	var p := m.primario(c)
	var r := []
	if p != "":
		r.append([p])
	var altri := []
	for x in m.nemici_di(c):
		if x != p and m.st["civ"].has(x) and m.st["civ"][x]["attiva"]:
			altri.append(x)
	if altri.size() > 0:
		r.append(altri)
	return r

func _e_nemico(m: Motore, c: String, f: String) -> bool:
	return f == Motore.FAZ_BARB or m.nemici_di(c).has(f)

func _bersaglio_senza_nemici(m: Motore, c: String) -> String:
	## senza nemici il BOT colpisce la civiltà con più PV (poi più Città, poi prima nell'ordine)
	var best := ""
	for x in m.st["ordine"]:
		if x == c or not m.st["civ"][x]["attiva"]:
			continue
		if best == "" or int(m.st["civ"][x]["pv"]) > int(m.st["civ"][best]["pv"]) or \
				(int(m.st["civ"][x]["pv"]) == int(m.st["civ"][best]["pv"]) and m.n_citta(x) > m.n_citta(best)):
			best = x
	return best

func _pesi(m: Motore, c: String) -> Dictionary:
	var w := {}
	var p := m.primario(c)
	var nem: Array = m.nemici_di(c)
	var leader := _bersaglio_senza_nemici(m, c) if nem.is_empty() else ""
	for x in m.st["civ"]:
		if x == c:
			continue
		if x == p:
			w[x] = 3.0
		elif nem.has(x):
			w[x] = 2.0
		elif x == leader:
			w[x] = 1.5
		else:
			w[x] = 0.3
	w[Motore.FAZ_BARB] = 1.0
	return w

func _valori(m: Motore) -> Dictionary:
	var r := {}
	for x in m.st["civ"]:
		var C: Dictionary = m.st["civ"][x]
		r[x] = m.dischi_mappa(x) + 2.0 * int(C["pv"]) + int(C["tesoro"]) + C["mano"].size() * 0.8
	var b := 0
	for ar in m.st["area"]:
		b += m.n(ar, Motore.FAZ_BARB)
	r[Motore.FAZ_BARB] = b
	return r

func _punteggio(m0: Dictionary, m1: Motore, c: String, pesi: Dictionary) -> float:
	var v1 := _valori(m1)
	var s := 3.0 * (float(v1.get(c, 0)) - float(m0.get(c, 0)))
	for x in pesi:
		s += float(pesi[x]) * (float(m0.get(x, 0)) - float(v1.get(x, 0)))
	return s

# =====================================================================================
# SCHIERAMENTO (priorità 1-29, p.24-25)
# =====================================================================================

func _distanze(da: Array) -> Dictionary:
	var d := {}
	var coda := []
	for a in da:
		d[a] = 0
		coda.append(a)
	while coda.size() > 0:
		var a: String = coda.pop_front()
		for b in Dati.adiacenti(a):
			if not d.has(b):
				d[b] = int(d[a]) + 1
				coda.append(b)
	return d

func _opp_max(m: Motore, a: String, c: String) -> int:
	var mx := 0
	for f in m.st["area"].get(a, {}):
		if f != c:
			mx = max(mx, m.n(a, f))
	return mx

func _ha_nemico(m: Motore, a: String, c: String, solo: Array = []) -> bool:
	for f in m.st["area"].get(a, {}):
		if f == c or m.n(a, f) <= 0:
			continue
		if solo.is_empty():
			if _e_nemico(m, c, f):
				return true
		elif solo.has(f):
			return true
	return false

func _aree_merav(m: Motore, chi: Array) -> Array:
	var r := []
	for w in m.st["merav"]:
		var M: Dictionary = m.st["merav"][w]
		if chi.has(M["civ"]) and M["area"] != "" and M["stato"] == "costruita":
			r.append(M["area"])
	return r

## Restrizioni di p.24: pile pari, niente nuove aree Contese senza nemici, niente orde barbariche
func _ammessa(m: Motore, a: String, c: String, rimasti: int) -> bool:
	if a == "":
		return false
	var mine := m.n(a, c)
	var opp := _opp_max(m, a, c)
	var spazio: int = min(rimasti, m.limite(a) - mine)
	if opp > 0 and mine + spazio < opp:
		return false
	if not m.contesa(a) and opp > 0 and (mine + 1 >= 2 or opp >= 2) and not _ha_nemico(m, a, c):
		return false
	if m.n(a, Motore.FAZ_BARB) >= 4 and mine == 0 and _ha_nemico(m, a, c):
		return false
	return true

func _obiettivo(m: Motore, a: String, c: String) -> int:
	if m._regole("dario") and c == "micene":
		return min(m.limite(a), max(1, _opp_max(m, a, c)))   # valentia militare greca: basta pareggiare
	return min(m.limite(a), _opp_max(m, a, c) + 1)

func _schiera(m: Motore, c: String, a: Dictionary, rimasti: int):
	var opz: Array = []
	for o in a["opz"]:
		if str(o) != "" and _ammessa(m, str(o), c, max(1, rimasti)):
			opz.append(str(o))
	if opz.is_empty():
		return "" if a["opz"].has("") else a["opz"][0]
	var casa: String = m.casa_di(c)
	var dcasa := _distanze([casa]) if casa != "" else {}
	var mie_merav := _aree_merav(m, [c])
	var best := ""
	var best_r := 999.0
	for ar in opz:
		var r := _rango(m, c, ar, rimasti, casa, mie_merav, dcasa)
		if r < best_r:
			best_r = r
			best = ar
	if best_r >= 99.0:
		return "" if a["opz"].has("") else best
	return best

## Rango di un'area: priorità più bassa soddisfatta + frazione di spareggio («usa la testa»)
func _rango(m: Motore, c: String, ar: String, rimasti: int, casa: String, mie_merav: Array, dcasa: Dictionary) -> float:
	if m._regole("dio_re") and (c == "troia" or c == "minosse"):
		return _rango_dio_re(m, c, ar, rimasti, casa, mie_merav, dcasa)
	if m.persiani_divisi() and (c == "egitto" or c == "fenicia"):
		return _rango_persiano(m, c, ar, rimasti, casa, mie_merav, dcasa)
	return _rango_base(m, c, ar, rimasti, casa, mie_merav, dcasa)

## Greci e Persiani (regola speciale 8): prima le basi persiane, poi le priorità normali con la via dell'invasione
func _rango_persiano(m: Motore, c: String, ar: String, rimasti: int, casa: String, mie_merav: Array, dcasa: Dictionary) -> float:
	var mine := m.n(ar, c)
	var greci := m.n(ar, "micene")
	var terra := Dati.terra(ar)
	var oro: Dictionary = m.st.get("oro", {})
	var oro_qui: bool = oro.has(ar) and int(oro[ar]["n"]) > 0
	var tetto := 4 if greci > 0 else 3
	# niente quarto disco se l'area non ha Oro o almeno 2 dischi greci
	if mine >= 3 and not oro_qui and greci < 2:
		return 99.0
	var alessandro: bool = m._regole("alessandro") or m._regole("dario")
	if alessandro:
		# i Greci in un'area con Oro persiano: quanti più dischi possibile, fino a 2 più dei Greci
		if oro_qui and (oro[ar]["civ"] == "egitto" or oro[ar]["civ"] == "fenicia") and greci > 0 and mine < greci + 2:
			return 0.05
	if c == "egitto" and mine < tetto and (ar == "egypt" or (alessandro and Dati.adiacente(ar, "egypt") and terra)):
		var vicino_egitto := m.n("egypt", "egitto")
		for b in Dati.adiacenti("egypt"):
			if Dati.terra(b):
				vicino_egitto = max(vicino_egitto, m.n(b, "egitto"))
		if ar == "egypt" or vicino_egitto < 3:
			return 0.1
	if c == "egitto" and terra and oro_qui and mine >= 1 and mine <= 2:
		return 0.2
	if c == "fenicia" and terra and oro_qui and mine >= 1 and mine <= 2:
		return 0.3
	if c == "fenicia" and Dati.mare(ar) and mine == 0:
		for b in Dati.adiacenti(ar):
			if oro.has(b) and oro[b]["civ"] == "fenicia" and int(oro[b]["n"]) > 0:
				return 0.4
	if c == "egitto" and mine < tetto:
		var basi := ["phrygia", "egypt"]
		for x in oro:
			if (oro[x]["civ"] == "egitto" or oro[x]["civ"] == "fenicia") and int(oro[x]["n"]) > 0:
				basi.append(x)
		if basi.has(ar):
			var minaccia := greci > 0
			for b in Dati.adiacenti(ar):
				if m.n(b, "micene") > 0:
					minaccia = true
			if minaccia:
				return 0.5 + (0.0 if m.e_citta(ar, "micene") else 0.01)
	# via dell'invasione: i Persiani di terra in mare (e quelli del mare in terra) solo per avvicinarsi a Oro o Città greche
	var mete := []
	for x in oro:
		if oro[x]["civ"] == "micene" and int(oro[x]["n"]) > 0:
			mete.append(x)
	mete.append_array(m.citta_di("micene"))
	if (c == "egitto" and Dati.mare(ar)) or (c == "fenicia" and terra):
		if mete.is_empty():
			return 99.0
		var d := _distanze(mete)
		var ora := 99
		for x in m.aree_di(c):
			ora = min(ora, int(d.get(x, 99)))
		var qui := int(d.get(ar, 99))
		if not (qui < ora or (c == "fenicia" and qui == 0)):
			return 99.0
	var r := _rango_base(m, c, ar, rimasti, casa, mie_merav, dcasa)
	# a parità i Persiani di terra preferiscono la terra, quelli del mare il mare
	if (c == "egitto" and Dati.mare(ar)) or (c == "fenicia" and terra):
		r += 0.004
	return r

## Dio-re d'Egitto (regola speciale 6): basi di Ittiti e Popoli del mare, preferenze terra/mare, Invasore contro Invasore
func _rango_dio_re(m: Motore, c: String, ar: String, rimasti: int, casa: String, mie_merav: Array, dcasa: Dictionary) -> float:
	var mine := m.n(ar, c)
	var terra := Dati.terra(ar)
	var mete := ["egypt"]
	mete.append_array(m.citta_di("egitto"))
	mete.append_array(m.citta_di("fenicia"))
	for x in m.st.get("oro", {}):
		if int(m.st["oro"][x]["n"]) > 0 and (m.st["oro"][x]["civ"] == "egitto" or m.st["oro"][x]["civ"] == "fenicia"):
			mete.append(x)
	var d := _distanze(mete)
	var ora := 99
	for x in m.aree_di(c):
		ora = min(ora, int(d.get(x, 99)))
	var qui := int(d.get(ar, 99))
	# preferenze: Ittiti in mare (e Popoli del mare in terra) solo per avvicinarsi all'Egitto
	if (c == "troia" and Dati.mare(ar)) or (c == "minosse" and terra and m.st["fase"] == "crescita"):
		if qui >= ora:
			return 99.0
	if c == "troia":
		if ar == "phrygia" and mine < 3:
			return 0.1
		if ar == "troy" and m.n("phrygia", c) >= 3 and mine < 3:
			return 0.2
		if terra and mine == 2 and m.fazioni(ar).size() == 1:
			return 0.3 + float(_distanze(["phrygia"]).get(ar, 30)) / 100.0
	else:
		if Dati.mare(ar) and m.fazioni(ar).size() > 1 and mine < _opp_max(m, ar, c):
			return 0.1 + float(_distanze(["minos"]).get(ar, 30)) / 100.0
		if terra and mine >= 1 and mine < 3 and m.fazioni(ar).size() == 1:
			return 0.3 + float(_distanze(["minos"]).get(ar, 30)) / 100.0
	# Invasore contro Invasore e Barbari: superare di uno la pila più alta
	var altro := "minosse" if c == "troia" else "troia"
	if (m.n(ar, altro) > 0 or m.n(ar, Motore.FAZ_BARB) > 0) and mine <= _opp_max(m, ar, c) and mine < m.limite(ar):
		var vicino := mine > 0
		for b in Dati.adiacenti(ar):
			if m.n(b, c) > 0:
				vicino = true
		if vicino:
			return 0.5
	var r := _rango_base(m, c, ar, rimasti, casa, mie_merav, dcasa)
	if (c == "troia" and Dati.mare(ar)) or (c == "minosse" and terra):
		r += 0.004
	return r

func _rango_base(m: Motore, c: String, ar: String, rimasti: int, casa: String, mie_merav: Array, dcasa: Dictionary) -> float:
	var mine := m.n(ar, c)
	var terra := Dati.terra(ar)
	var vicino_casa := float(dcasa.get(ar, 20)) / 100.0
	var nemico := _ha_nemico(m, ar, c)
	# 1-4: difesa
	if casa != "" and ar == casa and nemico and mine < _obiettivo(m, ar, c):
		return 1.0
	if mie_merav.has(ar) and nemico and mine < _obiettivo(m, ar, c):
		return 2.0 + vicino_casa
	var oro: Dictionary = m.st.get("oro", {})
	if oro.has(ar) and oro[ar]["civ"] == c and nemico and mine < _obiettivo(m, ar, c):
		return 3.0 + vicino_casa
	if terra and mine >= 3 and nemico and mine < _obiettivo(m, ar, c):
		return 4.0 + vicino_casa
	# 5-9: costruire
	if casa != "" and ar == casa and mine < 3:
		return 5.0
	if mie_merav.has(ar) and mine < 3:
		return 6.0 + vicino_casa
	if oro.has(ar) and oro[ar]["civ"] == c and terra and mine < 3:
		return 7.0 + vicino_casa
	var casa_ok := casa == ""
	for b in (Dati.adiacenti(casa) if casa != "" else []):
		if Dati.terra(b) and m.n(b, c) >= 3:
			casa_ok = true
	if not casa_ok and terra and casa != "" and Dati.adiacente(ar, casa) and mine < 3:
		return 8.0 + (1.0 - _lontananza_umani(m, c, ar) / 30.0) * 0.5
	var rif := _rivale(m, c)
	if rif != "" and (m.n_citta(c) < m.n_citta(rif) or int(m.st["civ"][c]["pv"]) < int(m.st["civ"][rif]["pv"])):
		if terra and mine >= 1 and mine < 3:
			return 9.0 + vicino_casa
	# 10-11: le potenze marinare
	if c == "fenicia" or c == "minosse":
		var passo := 4 if c == "fenicia" else 3
		var mari := 0
		for x in m.aree_di(c):
			if Dati.mare(x):
				mari += 1
		var traguardo := passo * (int(mari / passo) + 1)
		if Dati.mare(ar) and mine == 0 and _opp_max(m, ar, c) < 2 and (mari < passo or rimasti >= traguardo - mari):
			return (10.0 if c == "fenicia" else 11.0) + vicino_casa
	# 12-22: con nemici
	var gruppi := _nemici_ordinati(m, c)
	if gruppi.size() > 0:
		var best := 99.0
		for gi in gruppi.size():
			var g: Array = gruppi[gi]
			var r := _rango_ostile(m, c, ar, rimasti, g, mine, terra) + gi * 0.05
			best = min(best, r)
		return best
	# 23-29: senza nemici
	if terra and mine == 1 and m.fazioni(ar).size() == 1:
		return 23.0 + vicino_casa
	var accanto := false
	for b in Dati.adiacenti(ar):
		if m.n(b, c) > 0:
			accanto = true
	if Dati.mare(ar) and m.totale(ar) == 0 and accanto:
		var adiacente_terra := false
		for b in Dati.adiacenti(ar):
			if Dati.terra(b) and m.n(b, c) > 0:
				adiacente_terra = true
		if adiacente_terra:
			return 24.0 + vicino_casa
	if terra and m.fazioni(ar).size() <= 1 and mine < 2 and accanto and (mine > 0 or m.totale(ar) == 0):
		return 25.0 + vicino_casa
	if terra and mine == 2 and m.fazioni(ar).size() == 1 and not _ha_piu_pv(m, c):
		return 26.0 + vicino_casa
	var barb := m.n(ar, Motore.FAZ_BARB)
	if barb > 0 and m.controllore(ar) == Motore.FAZ_BARB or (barb > 0 and mine > 0 and mine <= barb):
		if accanto or mine > 0:
			return (27.0 if terra else 28.0) + barb * 0.01
	if Dati.mare(ar) and accanto and m.totale(ar) > 0 and not m.contesa(ar) and mine + 1 < 2:
		return 29.0 + vicino_casa
	return 99.0

func _rango_ostile(m: Motore, c: String, ar: String, rimasti: int, nem: Array, mine: int, terra: bool) -> float:
	var oro_nem := []
	for x in m.st.get("oro", {}):
		if nem.has(m.st["oro"][x]["civ"]) and int(m.st["oro"][x]["n"]) > 0:
			oro_nem.append(x)
	if oro_nem.has(ar):
		return 12.0
	for o in oro_nem:
		if Dati.adiacente(ar, o):
			var qui := 0
			for x in nem:
				qui += m.n(ar, x)
			return (14.0 if terra else 14.5) + qui * 0.01
	var merav_nem := _aree_merav(m, nem)
	if merav_nem.has(ar):
		return 13.0
	var nem_qui := 0
	for x in nem:
		nem_qui += m.n(ar, x)
	for w in merav_nem:
		if Dati.adiacente(ar, w):
			return (15.0 if terra else 15.5) + nem_qui * 0.01
	var citta_nem := false
	for x in nem:
		if terra and m.n(ar, x) >= 3:
			citta_nem = true
	if citta_nem:
		return 16.0
	if m.e_invasore(c):
		# via dell'invasione: verso Oro, Meraviglie e Città nemiche
		var mete := oro_nem + merav_nem
		for x in nem:
			mete.append_array(m.citta_di(x))
		if mete.size() > 0:
			var d := _distanze(mete)
			return 17.0 + float(d.get(ar, 30)) / 100.0
	for x in nem:
		for b in Dati.adiacenti(ar):
			if Dati.terra(b) and m.n(b, x) >= 3:
				return (18.0 if terra else 18.5) + nem_qui * 0.01
	var barb := m.n(ar, Motore.FAZ_BARB)
	for x in nem:
		if m.n(ar, x) == 2 and barb <= 2 and (rimasti >= 2 or mine >= 1):
			return 19.0
	for x in nem:
		if m.n(ar, x) == 1 and barb <= 1:
			return 20.0
	if terra and mine == 2 and nem_qui == 0:
		return 21.0
	if nem_qui == 0:
		var cn := m.casa_di(nem[0])
		var dn := _distanze([cn]) if cn != "" else {}
		return 22.0 + float(dn.get(ar, 30)) / 100.0
	return 99.0

func _rivale(m: Motore, c: String) -> String:
	## «tu» del Playbook: il nemico primario, altrimenti la civiltà non automatica con più PV
	var p := m.primario(c)
	if p != "":
		return p
	var best := ""
	for x in m.st["ordine"]:
		if x != c and not m.e_npc(x) and m.st["civ"][x]["attiva"]:
			if best == "" or int(m.st["civ"][x]["pv"]) > int(m.st["civ"][best]["pv"]):
				best = x
	return best

func _ha_piu_pv(m: Motore, c: String) -> bool:
	for x in m.st["civ"]:
		if x != c and m.st["civ"][x]["attiva"] and int(m.st["civ"][x]["pv"]) >= int(m.st["civ"][c]["pv"]):
			return false
	return true

func _lontananza_umani(m: Motore, c: String, ar: String) -> float:
	var aree := []
	for x in m.st["civ"]:
		if x != c and not m.e_npc(x):
			aree.append_array(m.aree_di(x))
	if aree.is_empty():
		return 30.0
	return float(_distanze(aree).get(ar, 30))

# =====================================================================================
# CARTE (p.21-22)
# =====================================================================================

func _turno_carte(m: Motore, c: String, a: Dictionary):
	var best := ""
	var best_k := 99
	var best_v := -1.0
	for o in a["opz"]:
		var s := str(o)
		if not s.begins_with("carta:"):
			continue
		var id := int(s.substr(6))
		var k := categoria(id)
		if k == 0:
			continue
		var val: float = float(IA.VALORE_CARTA.get(id, 4))
		if k < best_k or (k == best_k and val > best_v):
			best_k = k
			best_v = val
			best = s
	return best if best != "" else "passa"

func _scarti(c: String, opz: Array, quante: int) -> Array:
	## prima le Competizione, poi le altre (dalla priorità più bassa), le Negazioni per ultime
	var l := opz.duplicate()
	l.sort_custom(func(p, q): return _ordine_scarto(int(p)) > _ordine_scarto(int(q)))
	return l.slice(0, quante)

func _ordine_scarto(id: int) -> float:
	var k: Dictionary = Dati.carte.get(id, {})
	if k.get("competizione", false):
		return 300.0 + categoria(id)
	if k.get("negazione", false):
		return 0.0
	var cat := categoria(id)
	return 100.0 + (cat if cat > 0 else 50)

func _carta_da_tenere(opz: Array):
	var best = null
	var best_s := -1.0
	for o in opz:
		var id := int(o)
		if id <= 0:
			continue
		var k: Dictionary = Dati.carte.get(id, {})
		var s := 0.0
		if k.get("negazione", false):
			s = 300.0
		elif k.get("competizione", false):
			s = 200.0
		else:
			var cat := categoria(id)
			s = 100.0 - (cat if cat > 0 else 60)
		if s > best_s:
			best_s = s
			best = o
	return best if best != null else opz[0]

func _perdita(m: Motore, c: String, a: Dictionary) -> Dictionary:
	## sempre un talento al posto di un disco; carte solo quelle che il BOT non giocherebbe mai
	var e: Dictionary = a["extra"]
	var n := int(e["n"])
	var t: int = min(int(e["tesoro"]), n)
	var carte := []
	for id in e["mano"]:
		if t + carte.size() >= n:
			break
		var k: Dictionary = Dati.carte.get(int(id), {})
		if categoria(int(id)) == 0 and not k.get("negazione", false):
			carte.append(int(id))
	return {"t": t, "c": carte}

func _compra(m: Motore, c: String, a: Dictionary) -> int:
	var C: Dictionary = m.st["civ"][c]
	var base := 3 + m.n_citta(c) / 4
	var serve: int = 6 - C["mano"].size() - base
	return clamp(serve, int(a["extra"]["min"]), int(a["extra"]["max"]))

# =====================================================================================
# NEGAZIONE E COMPETIZIONE (p.22)
# =====================================================================================

func _nega(m: Motore, c: String, a: Dictionary):
	var carte: Array = a["opz"].filter(func(x): return int(x) > 0)
	if carte.is_empty():
		return 0
	# Evento che mette Barbari dove c'è un disco del BOT: si nega sempre
	var arg: Array = a["arg"]
	var bersaglio := int(arg[1]) if arg.size() > 1 else 0
	if bersaglio >= 98 and bersaglio <= 101:
		return carte[0]
	# negazione difensiva: solo se la carta fa perdere qualcosa al BOT
	if profondo:
		return 0
	var prima := _valori(m)
	var s := m.clona()
	guida._determinizza(s, c)
	if s.rispondi(0) != "":
		s.libera()
		return 0
	_prosegui(s, 30)
	var dopo := _valori(s)
	s.libera()
	if float(dopo.get(c, 0)) >= float(prima.get(c, 0)) - 0.01:
		return 0
	# se l'avversario ha altre carte da negare, metà delle volte il BOT si tiene la Negazione (p.22)
	var autore := str(arg[0]) if arg.size() > 0 else ""
	if m.st["civ"].has(autore) and m.st["civ"][autore]["mano"].size() > 0 and rng.randi() % 2 == 1:
		return 0
	return carte[0]

func _comp_carte(m: Motore, c: String, a: Dictionary):
	var tutte: Array = a["opz"]
	if tutte.is_empty() or profondo:
		return []
	var ar: String = str(a["arg"][0]) if a["arg"].size() > 0 else ""
	var esito_senza := _esito_competizione(m, c, a, [], ar)
	var esito_con := _esito_competizione(m, c, a, tutte.duplicate(), ar)
	# usa le carte solo se così vince o pareggia (o resta con almeno 3 dischi) e senza non ci riuscirebbe
	if esito_con["vince"] and not esito_senza["vince"]:
		return tutte.duplicate()
	if esito_con["dischi"] >= 3 and esito_senza["dischi"] < 3:
		return tutte.duplicate()
	return []

func _vince_o_pareggia(m: Motore, c: String, a: Dictionary):
	if profondo or not (a["opz"].has("si") and a["opz"].has("no")):
		return guida.decidi(m)
	var ar: String = str(a["arg"][1]) if a["arg"].size() > 1 else (str(a["arg"][0]) if a["arg"].size() > 0 else "")
	if not Dati.aree.has(ar):
		ar = m.st.get("comp_area", "")
	var con := _esito_competizione(m, c, a, "si", ar)
	var senza := _esito_competizione(m, c, a, "no", ar)
	if (con["vince"] and not senza["vince"]) or (con["dischi"] >= 3 and senza["dischi"] < 3):
		return "si"
	return "no"

func _esito_competizione(m: Motore, c: String, a: Dictionary, risposta, ar: String) -> Dictionary:
	var s := m.clona()
	guida._determinizza(s, c)
	var r := {"vince": false, "dischi": 0}
	if s.rispondi(risposta) != "":
		s.libera()
		return r
	var k := 0
	while s.in_attesa() and not s.st["fine"] and k < 120:
		k += 1
		if s.st.get("comp_area", "") != ar or s.st["fase"] != "competizione":
			break
		var nuova = guida.rapida(s, s.st["attesa"])
		if s.rispondi(nuova) != "":
			break
	if Dati.aree.has(ar):
		r["dischi"] = s.n(ar, c)
		var altri := 0
		for f in s.fazioni(ar):
			if f != c:
				altri = max(altri, s.n(ar, f))
		r["vince"] = s.n(ar, c) >= 1 and s.n(ar, c) >= altri
	s.libera()
	return r

# =====================================================================================
# ENEA (p.23)
# =====================================================================================

func _enea(m: Motore, c: String, a: Dictionary):
	if not a["opz"].has("si"):
		return a["opz"][0]
	if m.dischi_mappa(c) > 6:
		return "no"
	var meno := true
	for x in m.st["civ"]:
		if x != c and m.st["civ"][x]["attiva"] and int(m.st["civ"][x]["pv"]) <= int(m.st["civ"][c]["pv"]):
			meno = false
	if meno:
		return "si"
	return "si" if rng.randi() % 2 == 0 else "no"

func _enea_area(m: Motore, c: String, a: Dictionary):
	var opz: Array = a["opz"].filter(func(x): return str(x) != "")
	if opz.is_empty():
		return a["opz"][0]
	var bordo := opz.filter(func(x): return Dati.bordi(str(x)).size() > 0)
	if bordo.is_empty():
		bordo = opz
	var id := rng.randi_range(1, 103)
	if id <= 20:
		# l'area di bordo vuota con più terre vuote accanto (poi più mari vuoti)
		var best = bordo[0]
		var bv := -1.0
		for x in bordo:
			var t := 0.0
			for b in Dati.adiacenti(str(x)):
				if m.totale(b) == 0:
					t += 1.0 if Dati.terra(b) else 0.01
			if m.totale(str(x)) == 0:
				t += 10.0
			if t > bv:
				bv = t
				best = x
		return best
	# vicino all'area d'origine della civiltà con più PV (o del nemico più recente)
	var bersaglio := _bersaglio_senza_nemici(m, c)
	if id > 50 and m.nemici_di(c).size() > 0:
		bersaglio = m.nemici_di(c)[-1]
	if bersaglio == "":
		return bordo[0]
	var d := _distanze([Dati.CASA[bersaglio]])
	var best2 = bordo[0]
	for x in bordo:
		if int(d.get(str(x), 99)) < int(d.get(str(best2), 99)):
			best2 = x
	return best2

# =====================================================================================
# SCELTE EQUIVALENTI: PROVA DELLE ALTERNATIVE
# =====================================================================================

func _migliore_simulando(m: Motore, c: String, a: Dictionary):
	var pesi := _pesi(m, c)
	var prima := _valori(m)
	var best = null
	var best_v := -INF
	for o in a["opz"]:
		var s := m.clona()
		guida._determinizza(s, c)
		if s.rispondi(o) != "":
			s.libera()
			continue
		_prosegui(s, 25)
		var v := _punteggio(prima, s, c, pesi) + rng.randf() * 0.01
		s.libera()
		if v > best_v:
			best_v = v
			best = o
	return best

func _prosegui(s: Motore, quante: int) -> void:
	var sub := Npc.new(rng.randi())
	sub.profondo = true
	var fase0: String = s.st["fase"]
	var k := 0
	while s.in_attesa() and not s.st["fine"] and k < quante:
		k += 1
		var a: Dictionary = s.st["attesa"]
		if a["chi"].begins_with("posto:"):
			break
		var chi: String = a["chi"]
		var r = sub.decidi(s) if s.e_npc(chi) else guida.rapida(s, a)
		if s.rispondi(r) != "":
			break
		if s.st["fase"] != fase0:
			break
