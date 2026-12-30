## Intelligenza artificiale di Inner Sea.
## Livelli: facile (regole semplici con errori plausibili), normale (regole + simulazione delle mosse chiave),
## difficile (simulazioni più ampie con risposte avversarie), esperto (più simulazioni, determinizzazione delle mani nascoste).
## Personalità: bilanciata, aggressiva, difensiva, economica, marinara, opportunista, imprevedibile.
## L'IA non bara: prima di simulare rimescola le mani avversarie e il mazzo fra le carte che non può conoscere.
class_name IA
extends RefCounted

const LIVELLI := ["facile", "normale", "difficile", "esperto"]
const PERSONALITA := ["bilanciata", "aggressiva", "difensiva", "economica", "marinara", "opportunista", "imprevedibile"]

## Valore indicativo delle carte in mano (0-10) per scarti e scelte rapide
const VALORE_CARTA := {1: 4, 2: 5, 3: 4, 4: 5, 5: 4, 6: 6, 7: 4, 8: 6, 9: 4, 10: 5, 11: 3, 12: 3, 13: 5, 14: 4, 15: 6, 16: 4, 17: 5,
	18: 5, 19: 3, 20: 3, 21: 5, 22: 5, 23: 5, 24: 5, 25: 6, 26: 6, 27: 5, 28: 4, 29: 5, 30: 6, 31: 3, 32: 4, 33: 6, 34: 6, 35: 4,
	36: 6, 37: 6, 38: 4, 39: 5, 40: 6, 41: 5, 42: 5, 43: 6, 44: 3, 45: 7, 46: 5, 47: 5, 48: 4, 49: 3, 50: 8, 51: 3, 52: 6, 53: 6,
	54: 7, 55: 6, 56: 5, 57: 3, 58: 3, 59: 4, 60: 4, 61: 4, 63: 5, 64: 5, 65: 6, 66: 5, 67: 3, 68: 7, 69: 6, 70: 7, 71: 6, 72: 5,
	73: 6, 74: 4, 75: 5, 76: 4, 77: 5, 78: 5, 79: 5, 80: 6, 81: 6, 82: 5, 83: 5, 84: 5, 85: 5, 86: 5, 87: 4, 88: 5, 89: 7, 90: 5,
	91: 5, 92: 5, 93: 6, 94: 6, 95: 5, 96: 5, 97: 6}

var rng := RandomNumberGenerator.new()
var livello := "normale"
var personalita := "bilanciata"
var profondo := false      # in simulazione: niente nuove simulazioni annidate

func _init(liv: String = "normale", pers: String = "bilanciata", seme: int = 0) -> void:
	livello = liv
	personalita = pers
	rng.seed = seme if seme != 0 else randi()

# =====================================================================================
# INGRESSO
# =====================================================================================

func decidi(m: Motore):
	var a: Dictionary = m.st["attesa"]
	var c: String = a["chi"]
	if c.begins_with("posto:"):
		return _scegli_civ(a)
	if not profondo and livello != "facile" and _merita_simulazione(m, a):
		var r = _decidi_simulando(m, a)
		if r != null:
			return r
	return rapida(m, a)

func _merita_simulazione(m: Motore, a: Dictionary) -> bool:
	if a["tipo"] in ["perdita", "paga_merav", "numero", "carte"]:
		return a["tipo"] == "carte" and a["msg"] == "msg_comp_carte"
	var n: int = a["opz"].size()
	if n <= 1:
		return false
	if a["msg"] in ["msg_turno_carte", "msg_nega", "msg_comp_carte", "msg_enea"]:
		return true
	if livello == "facile" or livello == "normale":
		return false
	# difficile/esperto: anche le scelte di bersaglio delle carte
	return n <= 14 and a["msg"] in ["msg_scegli_citta", "msg_scegli_area_colpita", "msg_scegli_avversario", "msg_scegli_civilta",
		"msg_scegli_fazione", "msg_invasione", "msg_scegli_colore", "msg_oratore_togli", "msg_oratore_metti", "msg_casa_commercio", "msg_miniera_oro", "msg_oracolo", "msg_crociata", "msg_scisma", "msg_poeta", "msg_traditore_area"]

# =====================================================================================
# SIMULAZIONE DELLE ALTERNATIVE
# =====================================================================================

func _decidi_simulando(m: Motore, a: Dictionary):
	var c: String = a["chi"]
	var opz: Array = _candidate(m, a)
	if opz.size() <= 1:
		return opz[0] if opz.size() == 1 else null
	var prove: int = {"normale": 1, "difficile": 2, "esperto": 4}.get(livello, 1)
	var orizzonte: int = {"normale": 40, "difficile": 90, "esperto": 160}.get(livello, 40)
	var best = null
	var bestv := -INF
	for o in opz:
		var tot := 0.0
		for k in prove:
			var s := m.clona()
			_determinizza(s, c)
			var err := s.rispondi(o)
			if err != "":
				s.libera()
				tot = -INF
				break
			_prosegui(s, orizzonte, a)
			tot += valuta(s, c)
			s.libera()
		var val := tot / prove + _bonus_personalita(m, a, o) + rng.randf() * 0.05
		if val > bestv:
			bestv = val
			best = o
	return best

func _candidate(m: Motore, a: Dictionary) -> Array:
	if a["tipo"] == "carte" and a["msg"] == "msg_comp_carte":
		var tutte: Array = a["opz"]
		var r := [[]]
		if tutte.size() > 0:
			r.append(tutte.duplicate())
			for x in tutte:
				if not r.has([x]):
					r.append([x])
		return r
	var r: Array = a["opz"].duplicate()
	if a["msg"] == "msg_turno_carte":
		# le mosse con carta vengono tutte provate; per le Meraviglie basta la migliore stimata
		pass
	return r

## Fa proseguire una copia del motore con la politica rapida per un certo numero di decisioni
func _prosegui(s: Motore, quante: int, partenza: Dictionary) -> void:
	var guida := IA.new("facile", personalita, rng.randi())
	guida.profondo = true
	var fase0: String = s.st["fase"]
	var k := 0
	while s.in_attesa() and not s.st["fine"] and k < quante:
		k += 1
		var a: Dictionary = s.st["attesa"]
		if a["chi"].begins_with("posto:"):
			break
		var r = guida.rapida(s, a)
		if s.rispondi(r) != "":
			break
		# fine dell'orizzonte: chiusa la competizione o cambiata la fase oltre la successiva
		if fase0 == "carte" and s.st["fase"] == "resa":
			break
		if fase0 == "competizione" and s.st["fase"] == "resa":
			break
		if fase0 == "crescita" and s.st["fase"] == "competizione":
			break

## Rimescola le informazioni che il giocatore c non può conoscere: mani avversarie e mazzo
func _determinizza(s: Motore, c: String) -> void:
	var pool: Array = s.st["mazzo"].duplicate()
	var conte := {}
	for x in s.st["civ"]:
		if x != c:
			conte[x] = s.st["civ"][x]["mano"].size()
			pool.append_array(s.st["civ"][x]["mano"])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	for x in conte:
		s.st["civ"][x]["mano"] = pool.slice(0, conte[x])
		pool = pool.slice(conte[x])
	s.st["mazzo"] = pool
	s.rng.seed = rng.randi()

# =====================================================================================
# VALUTAZIONE DI UNA POSIZIONE
# =====================================================================================

func valuta(m: Motore, c: String) -> float:
	if not m.st["civ"].has(c):
		return 0.0
	var mio := forza_civ(m, c)
	var altri := []
	for x in m.attive():
		if x != c:
			altri.append(forza_civ(m, x))
	if altri.is_empty():
		return mio
	altri.sort()
	var top: float = altri[-1]
	var media := 0.0
	for x in altri:
		media += x
	media /= altri.size()
	var peso_top := 0.6 if personalita != "opportunista" else 0.8
	return mio - peso_top * top - (1.0 - peso_top) * media

func forza_civ(m: Motore, c: String) -> float:
	var C: Dictionary = m.st["civ"][c]
	if not C["attiva"]:
		return 0.0
	var epoca: int = m.st["epoca"]
	var fine: int = m.st["scenario"].get("epoca_fine", 4)
	var turni_rimasti := float((fine - epoca) * 3 + max(1, 4 - int(m.st["turno"])))
	var v := float(C["pv"]) * 10.0
	var citta := 0
	var insed := 0
	var campi := 0
	var mari := 0
	for a in m.st["area"]:
		var k := m.n(a, c)
		if k <= 0:
			continue
		if Dati.terra(a):
			if k >= 3:
				citta += 1
			elif k == 2:
				insed += 1
			else:
				campi += 1
		else:
			mari += 1
	var w_citta = 4.0 + min(6.0, turni_rimasti * 0.6)
	var w_insed = 1.5 + min(3.0, turni_rimasti * 0.3)
	if personalita == "economica":
		w_insed += 0.6
	if personalita == "marinara":
		v += mari * 0.8
	v += citta * w_citta + insed * w_insed + campi * 0.7 + mari * 1.1
	v += float(C["tesoro"]) * (3.3 if int(m.st["turno"]) >= 3 else 2.4)
	var mano_val := 0.0
	for id in C["mano"]:
		mano_val += float(VALORE_CARTA.get(int(id), 4))
	v += mano_val * 0.6
	for w in m.st["merav"]:
		var M: Dictionary = m.st["merav"][w]
		if M["civ"] == c and M["stato"] == "costruita":
			v += 4.0 + float(M["dischi"]) * 0.8 if m.occupa(M["area"], c) else 1.5
	for k in C["invest"]:
		v += float(C["invest"][k]) * 1.2
	v += float(C["riserva"]) * 0.05
	# minaccia: aree contese in cui siamo in inferiorità
	if personalita == "difensiva":
		for a in m.aree_di(c):
			for x in m.fazioni(a):
				if x != c and m.forza(a, x) > m.forza(a, c):
					v -= 1.5
	return v

func _bonus_personalita(m: Motore, a: Dictionary, o) -> float:
	if personalita == "imprevedibile":
		return rng.randf() * 3.0
	if personalita == "aggressiva" and a["msg"] == "msg_turno_carte" and str(o).begins_with("carta:"):
		var id := int(str(o).substr(6))
		if Effetti.RIMUOVE_DUE.has(id):
			return 1.5
	if personalita == "economica" and a["msg"] == "msg_turno_carte" and str(o).begins_with("merav:"):
		return 2.0
	return 0.0

# =====================================================================================
# POLITICA RAPIDA (regole)
# =====================================================================================

func _scegli_civ(a: Dictionary):
	var pref := ["egitto", "roma", "cartagine", "troia", "gallia", "micene", "fenicia", "mauretania", "celtiberia", "minosse"]
	for p in pref:
		if a["opz"].has(p) and rng.randf() < 0.75:
			return p
	return a["opz"][rng.randi_range(0, a["opz"].size() - 1)]

func rapida(m: Motore, a: Dictionary):
	var c: String = a["chi"]
	if c.begins_with("posto:"):
		return _scegli_civ(a)
	var msg: String = a["msg"]
	var opz: Array = a["opz"]
	var errore := 0.0
	if livello == "facile" and not profondo:
		errore = 0.25
	match a["tipo"]:
		"perdita":
			return _perdita(m, a)
		"paga_merav":
			return _paga_merav(m, a)
		"numero":
			return _numero(m, a)
		"carte":
			return _carte(m, a)
	if opz.size() == 1:
		return opz[0]
	if errore > 0.0 and rng.randf() < errore:
		return opz[rng.randi_range(0, opz.size() - 1)]
	match msg:
		"msg_turno_carte":
			return _turno_carte(m, c, opz)
		"msg_ritiro":
			return ""
		"msg_reinsediamento":
			return _reinsediamento(m, c, opz)
		"msg_schiera", "msg_piazza", "msg_bonifica", "msg_profeta", "msg_triremi", "msg_roma_senza_citta", "msg_fenicia_mare", "msg_enea_area", "msg_dove_blocco", "msg_bianco_altra", "msg_bianco_mare", "msg_gallia_disco", "msg_roma_imperiale":
			return _miglior_piazzamento(m, c, opz, msg)
		"msg_nega":
			return _nega(m, c, a)
		"msg_abilita_comp", "msg_tempio", "msg_usa_merav", "msg_usa_fonte":
			return "si" if opz.has("si") else opz[0]
		"msg_enea":
			return "si" if m.dischi_mappa(c) <= 3 else "no"
		"msg_traditore", "msg_capitano", "msg_oracolo_gioca":
			return opz[-1]
		"msg_scegli_citta":
			return _miglior_citta(m, c, opz)
		"msg_invasione", "msg_scegli_area_colpita", "msg_superstizione", "msg_scisma", "msg_crociata", "msg_poeta", "msg_disordini", "msg_profughi", "msg_covo", "msg_barbari_dove", "msg_area_contigua", "msg_altro_disco", "msg_scegli_mare", "msg_scegli_mare_adiacente", "msg_scegli_area_adiacente", "msg_traditore_area", "msg_oratore", "msg_re_mercante", "msg_seconda_citta", "msg_guerra_civile":
			return _miglior_bersaglio_area(m, c, opz, msg)
		"msg_scegli_fazione", "msg_scegli_avversario", "msg_scegli_civilta", "msg_oratore_togli", "msg_capitano_togli", "msg_capitano_chi":
			return _miglior_fazione(m, c, opz, msg)
		"msg_oratore_metti", "msg_scegli_colore":
			return c if opz.has(c) else _miglior_fazione_amica(m, c, opz)
		"msg_demagogo", "msg_togli_tuo", "msg_altare":
			return _meno_prezioso(m, c, opz)
		"msg_scarta_una", "msg_alfabeto":
			return _carta_peggiore(c, opz, m)
		"msg_tieni_una", "msg_mercante", "msg_maestro_spie":
			return _carta_migliore(opz)
		"msg_posizione_ordine":
			return opz[0]
		"msg_saga":
			return "talento"
		"msg_carestia":
			return "carta" if opz.has("carta") and m.st["civ"][c]["mano"].size() > 3 else opz[0]
		"msg_nube":
			return "talento" if opz.has("talento") else opz[0]
		"msg_panem":
			if opz.has("talento"):
				return "talento"
			if opz.has("carta") and m.st["civ"][c]["mano"].size() > 2:
				return "carta"
			return "pv"
		"msg_miniera_oro", "msg_casa_commercio":
			return opz[0] if m.st["civ"][c]["riserva"] >= 4 and m.st["turno"] < 4 else opz[-1]
		"msg_scegli_civ":
			return _scegli_civ(a)
		"msg_roma_spqr":
			return "dischi" if m.st["civ"][c]["mano"].size() >= 4 else "carta"
		"msg_piramide_scambio", "msg_enea_civ":
			return opz[0]
		"msg_quanti":
			return opz[-1]
	# scelta generica: la prima diversa dalla rinuncia, se esiste
	for o in opz:
		if str(o) != "" and str(o) != "0" and str(o) != "no":
			return o
	return opz[0]

# ------------------------------------------------------------------ fase delle carte

func _turno_carte(m: Motore, c: String, opz: Array):
	var best := "passa"
	var bestv := 0.4
	for o in opz:
		if o == "passa":
			continue
		var v := 0.0
		if o.begins_with("carta:"):
			v = _valore_giocata(m, c, int(o.substr(6)))
		elif o.begins_with("merav:"):
			v = 5.5 if m.st["civ"][c]["tesoro"] + m.st["civ"][c]["mano"].size() >= 3 else 2.5
		v += rng.randf() * 0.8
		if v > bestv:
			bestv = v
			best = o
	return best

func _valore_giocata(m: Motore, c: String, id: int) -> float:
	var k: Dictionary = Dati.carte[id]
	if k["investimento"]:
		return 4.0 if m.st["civ"][c]["riserva"] > 8 else 1.0
	if [82, 83, 84, 88, 81, 93, 97, 51, 53, 27, 64, 18, 52].has(id):
		return 5.0
	if Effetti.RIMUOVE_DUE.has(id) or [3, 13, 17, 34, 37, 59].has(id):
		# serve un bersaglio avversario degno
		for x in m.avversari(m.st["attesa"].get("chi", c)):
			if m.n_citta(x) > 0:
				return 4.5
		return 1.0
	if Effetti.DUE_O_PIU.has(id):
		return 4.0
	return 2.0

# ------------------------------------------------------------------ piazzamenti

func valore_piazzamento(m: Motore, c: String, a: String) -> float:
	if a == "":
		return 0.15
	var k := m.n(a, c)
	var v := 0.0
	var turno: int = m.st["turno"]
	var opp := 0
	var opp_max := 0
	for x in m.fazioni(a):
		if x != c:
			opp += m.forza(a, x)
			opp_max = max(opp_max, m.forza(a, x))
	if Dati.terra(a):
		match k:
			0:
				v = 1.6
			1:
				v = 3.0
			2:
				v = 2.4 + turno * 0.6
			3:
				v = 0.3
			_:
				v = -0.5
		if opp > 0:
			if k + 1 > opp_max:
				v += 1.5 + (2.5 if opp_max >= 3 else 0.0)
			else:
				v -= 1.0
	else:
		v = 1.4 if k == 0 else 0.5
		if personalita == "marinara":
			v += 0.7
		if Dati.profondo(a):
			v -= 0.6
	# difesa delle Città minacciate e dell'area d'origine
	if k >= 2 and Dati.terra(a):
		for b in Dati.adiacenti(a):
			for x in m.fazioni(b):
				if x != c and x != "barb" and m.n(b, x) >= 3:
					v += 0.6
	if a == Dati.CASA.get(c, ""):
		v += 0.8
	if personalita == "aggressiva" and opp > 0:
		v += 0.8
	if personalita == "difensiva" and k >= 2:
		v += 0.5
	return v

func _miglior_piazzamento(m: Motore, c: String, opz: Array, msg: String):
	var best = opz[0]
	var bestv := -INF
	for o in opz:
		var v := valore_piazzamento(m, c, o) if not msg.begins_with("msg_bianco") else _valore_bianco(m, c, o)
		v += rng.randf() * 0.3
		if v > bestv:
			bestv = v
			best = o
	if msg in ["msg_schiera", "msg_piazza"] and bestv < 0.2 and opz.has(""):
		return ""
	return best

func _valore_bianco(m: Motore, c: String, a: String) -> float:
	if a == "":
		return 0.0
	var v := 1.0
	for x in m.fazioni(a):
		if x != c:
			v += 0.5
	if m.e_citta(a, c):
		v += 2.0
	return v

func _reinsediamento(m: Motore, c: String, opz: Array):
	for a in opz:
		if a == "":
			continue
		for x in m.fazioni(a):
			if x != c and m.forza(a, x) >= 4:
				return a
	return ""

# ------------------------------------------------------------------ bersagli

func _peso_civ(m: Motore, c: String, x: String) -> float:
	if x == c:
		return -3.0
	if x == "barb":
		return 0.2
	# colpisci di più chi è in testa
	var pv_x: int = m.st["civ"][x]["pv"]
	var pv_c: int = m.st["civ"][c]["pv"]
	return 1.0 + max(0, pv_x - pv_c) * 0.08

func _danno_area(m: Motore, c: String, a: String) -> float:
	var v := 0.0
	for x in m.fazioni(a):
		var k := m.n(a, x)
		var w := _peso_civ(m, c, x)
		var base := 1.0 if k == 1 else (2.0 if k == 2 else 4.0)
		if not Dati.terra(a):
			base *= 0.6
		v += w * base
	return v

func _miglior_bersaglio_area(m: Motore, c: String, opz: Array, msg: String):
	var best = opz[0]
	var bestv := -INF
	for o in opz:
		if o == "":
			var z := 0.0
			if bestv < z:
				best = o
				bestv = z
			continue
		var v := _danno_area(m, c, o)
		if msg == "msg_invasione":
			for b in Dati.adiacenti(o):
				if Dati.terra(b):
					v += _danno_area(m, c, b)
		if msg in ["msg_crociata", "msg_poeta"]:
			v += valore_piazzamento(m, c, o) * 0.5
		v += rng.randf() * 0.2
		if v > bestv:
			bestv = v
			best = o
	return best

func _miglior_citta(m: Motore, c: String, opz: Array):
	var best = opz[0]
	var bestv := -INF
	for o in opz:
		var p: PackedStringArray = str(o).split("|")
		var v := _peso_civ(m, c, p[1]) * 4.0 + rng.randf() * 0.3
		if v > bestv:
			bestv = v
			best = o
	return best

func _miglior_fazione(m: Motore, c: String, opz: Array, msg: String):
	var best = opz[0]
	var bestv := -INF
	for o in opz:
		var v := 0.0
		if o == "":
			v = -0.1
		elif o == c:
			v = -5.0
		elif o == "barb":
			v = 0.2
		elif m.st["civ"].has(o):
			v = _peso_civ(m, c, o) + float(m.st["civ"][o]["pv"]) * 0.05
		v += rng.randf() * 0.2
		if v > bestv:
			bestv = v
			best = o
	return best

func _miglior_fazione_amica(m: Motore, c: String, opz: Array):
	var best = opz[0]
	var bestv := INF
	for o in opz:
		if o == "barb" or not m.st["civ"].has(o):
			continue
		var v: float = m.st["civ"][o]["pv"]
		if v < bestv:
			bestv = v
			best = o
	return best

func _meno_prezioso(m: Motore, c: String, opz: Array):
	var best = opz[0]
	var bestv := INF
	for o in opz:
		if o == "":
			continue
		var k := m.n(o, c)
		var v := float(k)
		if Dati.terra(o) and k == 3:
			v += 4.0
		if Dati.terra(o) and k == 2:
			v += 1.5
		if v < bestv:
			bestv = v
			best = o
	if opz.has("") and bestv > 2.0:
		return ""
	return best

# ------------------------------------------------------------------ carte

func _carta_peggiore(c: String, opz: Array, m: Motore):
	var best = opz[0]
	var bestv := INF
	for o in opz:
		if int(o) == 0:
			continue
		var v: float = VALORE_CARTA.get(int(o), 4)
		if v < bestv:
			bestv = v
			best = o
	if opz.has(0) and bestv >= 4:
		return 0
	return best

func _carta_migliore(opz: Array):
	var best = opz[0]
	var bestv := -INF
	for o in opz:
		var v: float = VALORE_CARTA.get(int(o), 4)
		if v > bestv:
			bestv = v
			best = o
	return best

func _carte(m: Motore, a: Dictionary) -> Array:
	var c: String = a["chi"]
	var e: Dictionary = a["extra"]
	var opz: Array = a["opz"].duplicate()
	if a["msg"] == "msg_comp_carte":
		var area: String = a["arg"][0] if a["arg"].size() > 0 else ""
		var importante := m.e_citta(area, c) or m.n(area, c) >= 2
		for x in m.fazioni(area):
			if x != c and x != "barb" and m.e_citta(area, x):
				importante = true
		if importante or personalita == "aggressiva":
			return opz
		return []
	# scarto: le meno preziose
	opz.sort_custom(func(p, q): return VALORE_CARTA.get(int(p), 4) < VALORE_CARTA.get(int(q), 4))
	return opz.slice(0, int(e.get("min", 0)))

func _nega(m: Motore, c: String, a: Dictionary):
	var opz: Array = a["opz"]
	var chi: String = a["arg"][0] if a["arg"].size() > 0 else ""
	var id: int = int(a["arg"][1]) if a["arg"].size() > 1 else 0
	if chi == c:
		return 0
	var dannosa := Effetti.RIMUOVE_DUE.has(id) or [3, 9, 17, 29, 33, 37, 47, 53, 55, 56, 59, 60, 67, 92].has(id)
	var leader := true
	for x in m.attive():
		if x != c and m.st["civ"][x]["pv"] > m.st["civ"][c]["pv"]:
			leader = false
	if dannosa and (leader or rng.randf() < 0.45):
		return opz[-1]
	if chi != "" and m.st["civ"].has(chi) and m.st["civ"][chi]["pv"] > m.st["civ"][c]["pv"] + 5 and rng.randf() < 0.4:
		return opz[-1]
	return 0

# ------------------------------------------------------------------ perdite e pagamenti

func _perdita(m: Motore, a: Dictionary) -> Dictionary:
	var c: String = a["chi"]
	var e: Dictionary = a["extra"]
	var area: String = e.get("area", "")
	var q: int = int(e["n"])
	var C: Dictionary = m.st["civ"][c]
	var importante := m.e_citta(area, c) or (m.n(area, c) == 2 and Dati.terra(area))
	if area == Dati.CASA.get(c, ""):
		importante = true
	var t := 0
	var carte := []
	if importante:
		var riserva_talenti := 1 if int(m.st["turno"]) < 3 else 0
		t = min(q, max(0, int(e["tesoro"]) - riserva_talenti))
		var resto := q - t
		if resto > 0:
			var mano: Array = e["mano"].duplicate()
			mano.sort_custom(func(p, x): return VALORE_CARTA.get(int(p), 4) < VALORE_CARTA.get(int(x), 4))
			for id in mano:
				if resto <= 0:
					break
				if VALORE_CARTA.get(int(id), 4) <= 4 or mano.size() > 4:
					carte.append(id)
					resto -= 1
	return {"t": t, "c": carte}

func _paga_merav(m: Motore, a: Dictionary) -> Dictionary:
	var c: String = a["chi"]
	var C: Dictionary = m.st["civ"][c]
	var arch: bool = C["mano"].has(95)
	var costo := 3 if arch else 5
	var min_mappa := 1 if arch else 2
	# dischi meno preziosi dalla mappa (prima gli Accampamenti, poi le aree più piccole, le Città per ultime)
	var aree: Array = m.aree_di(c)
	aree.sort_custom(func(p, q): return _costo_disco(m, c, p) < _costo_disco(m, c, q))
	var dischi := []
	var usati := {}
	for x in aree:
		while dischi.size() < min_mappa and m.n(x, c) > int(usati.get(x, 0)):
			dischi.append(x)
			usati[x] = int(usati.get(x, 0)) + 1
	var resto := costo - dischi.size()
	var t: int = min(resto, C["tesoro"])
	resto -= t
	var carte := []
	var mano: Array = C["mano"].duplicate()
	if arch:
		mano.erase(95)
	mano.sort_custom(func(p, q): return VALORE_CARTA.get(int(p), 4) < VALORE_CARTA.get(int(q), 4))
	for id in mano:
		if resto <= 0:
			break
		carte.append(id)
		resto -= 1
	for x in aree:
		while resto > 0 and m.n(x, c) > int(usati.get(x, 0)):
			dischi.append(x)
			usati[x] = int(usati.get(x, 0)) + 1
			resto -= 1
	return {"dischi": dischi, "t": t, "c": carte, "architetto": arch}

func _costo_disco(m: Motore, c: String, a: String) -> float:
	var k := m.n(a, c)
	var v := float(k)
	if Dati.terra(a) and k == 3:
		v += 5.0
	if Dati.terra(a) and k == 2:
		v += 2.0
	for w in m.st["merav"]:
		if m.st["merav"][w]["area"] == a and k == 1:
			v += 6.0
	return v

func _numero(m: Motore, a: Dictionary) -> int:
	var e: Dictionary = a["extra"]
	var mx: int = int(e["max"])
	if a["msg"] == "msg_compra_carte":
		var c: String = a["chi"]
		var t: int = m.st["civ"][c]["tesoro"]
		var turno: int = m.st["turno"]
		var mano: int = m.st["civ"][c]["mano"].size()
		var spazio: int = max(0, 6 - mano - 3)
		if personalita == "economica":
			return min(mx, min(spazio, t % 3))
		if turno >= 3:
			return min(mx, min(spazio, t % 3))
		return min(mx, min(spazio, max(0, t - 2)))
	return int(e["min"])
