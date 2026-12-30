## Motore autorevole di Ancient Civilizations of the Inner Sea.
## Tutto lo stato è un Dictionary serializzabile in JSON (st): si salva, si clona per l'IA e si spedisce in rete.
## Il flusso è una pila di procedure (st.pila); quando serve una decisione il motore si ferma con st.attesa valorizzato.
class_name Motore
extends RefCounted

const VERSIONE_SALVATAGGIO := 1
const FAZ_BARB := "barb"
const LIMITE_MANO := 6

var st: Dictionary = {}
var rng := RandomNumberGenerator.new()
var eff: Effetti
var silenzioso := false   # niente registro dettagliato (simulazioni dell'IA)
var passi := 0

func _init() -> void:
	Dati.carica()
	eff = Effetti.new(self)

# =====================================================================================
# CREAZIONE E SALVATAGGIO
# =====================================================================================

## cfg: {scenario, giocatori:[{nome, tipo, livello, personalita, civ (facoltativa)}], seme, regole_opzionali{}}
func nuova_partita(cfg: Dictionary) -> void:
	var seme: int = int(cfg.get("seme", randi()))
	rng.seed = seme
	var sc: Dictionary = Scenari.prepara(cfg)
	st = {
		"versione": VERSIONE_SALVATAGGIO, "seme": seme, "rng": 0, "cfg": cfg, "scenario": sc,
		"civ": {}, "ordine": [], "posti": cfg["giocatori"].duplicate(true),
		"area": {}, "bianchi": {}, "cilindri": {}, "comando": {}, "neri": 50,
		"merav": {}, "mazzo": [], "scarti": [], "accantonate": [], "rimosse": [],
		"epoca": int(sc.get("epoca_inizio", 1)), "turno": 1, "fase": "preparazione", "passo": "",
		"pila": [], "attesa": {}, "id_attesa": 0, "registro": [], "storia": [], "fine": false, "classifica": [],
		"tempo_avanza": false, "bloccate": sc.get("bloccate", []), "comp_fatte": [], "comp_area": "",
		"statistiche": {"pv_per_turno": [], "azioni": 0}, "fine_motivo": "",
	}
	for w in Dati.meraviglie:
		st["merav"][str(w)] = {"stato": "disponibile", "civ": "", "area": "", "dischi": 0, "bianchi": 0}
	_spingi("partita", {})
	avanza()

func salva() -> Dictionary:
	st["rng"] = rng.state
	return st.duplicate(true)

func carica(dati: Dictionary) -> void:
	st = dati.duplicate(true)
	rng.seed = int(st["seme"])
	rng.state = int(st["rng"])

## Rompe il riferimento circolare Motore <-> Effetti, così la memoria si libera (copie dell'IA, partite simulate)
func libera() -> void:
	if eff:
		eff.m = null
	eff = null

func clona() -> Motore:
	var m := Motore.new()
	st["rng"] = rng.state
	# la cronaca e la cronologia non servono alle copie dell'IA: non si copiano (sono le parti più grandi)
	var reg = st["registro"]
	var sto = st["storia"]
	st["registro"] = []
	st["storia"] = []
	m.st = st.duplicate(true)
	st["registro"] = reg
	st["storia"] = sto
	m.rng.seed = int(st["seme"])
	m.rng.state = rng.state
	m.silenzioso = true
	return m

# =====================================================================================
# CASUALITÀ CONTROLLATA
# =====================================================================================

func casuale(n: int) -> int:
	if n <= 1:
		return 0
	return rng.randi_range(0, n - 1)

func mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := casuale(i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

# =====================================================================================
# PILA DELLE PROCEDURE
# =====================================================================================

func _spingi(proc: String, v: Dictionary, ritorno: String = "") -> void:
	st["pila"].append({"p": proc, "pc": 0, "v": v, "r": ritorno})

## Chiama una sottoprocedura: la procedura corrente riprenderà dal suo pc attuale (già aggiornato).
func chiama(proc: String, v: Dictionary = {}, ritorno: String = "") -> void:
	_spingi(proc, v, ritorno)

func fine_proc(f: Dictionary, risultato = null) -> void:
	st["pila"].pop_back()
	if f["r"] != "" and st["pila"].size() > 0:
		st["pila"][-1]["v"][f["r"]] = risultato

## Mette il motore in attesa di una decisione.
func chiedi(chi: String, tipo: String, opz: Array, chiave: String, msg: String, arg: Array = [], extra: Dictionary = {}) -> void:
	st["id_attesa"] += 1
	st["attesa"] = {"chi": chi, "tipo": tipo, "opz": opz, "k": chiave, "msg": msg, "arg": arg, "extra": extra, "id": st["id_attesa"]}

func in_attesa() -> bool:
	return not st["attesa"].is_empty()

func avanza() -> void:
	var guardia := 0
	while not st["fine"] and st["attesa"].is_empty() and st["pila"].size() > 0:
		guardia += 1
		passi += 1
		if guardia > 200000:
			push_error("Motore: ciclo infinito evitato")
			st["fine"] = true
			st["fine_motivo"] = "errore_ciclo"
			return
		var f: Dictionary = st["pila"][-1]
		var p: String = f["p"]
		if p.begins_with("c") and p.substr(1).is_valid_int():
			eff.esegui(f)
		elif p.begins_with("e_"):
			eff.call(p, f)
		else:
			call("_p_" + p, f)

## Applica la risposta alla decisione in corso. Restituisce "" se valida, altrimenti il motivo del rifiuto.
func rispondi(valore, id_attesa: int = -1) -> String:
	if st["attesa"].is_empty():
		return "nessuna_attesa"
	var a: Dictionary = st["attesa"]
	if id_attesa >= 0 and id_attesa != int(a["id"]):
		return "decisione_scaduta"
	var err := valida(a, valore)
	if err != "":
		return err
	st["pila"][-1]["v"][a["k"]] = valore
	st["storia"].append([a["chi"], a["tipo"], valore])
	st["statistiche"]["azioni"] += 1
	st["attesa"] = {}
	avanza()
	return ""

func valida(a: Dictionary, valore) -> String:
	match a["tipo"]:
		"carte":
			if not (valore is Array):
				return "formato"
			var e: Dictionary = a["extra"]
			if valore.size() < int(e.get("min", 0)) or valore.size() > int(e.get("max", 99)):
				return "quantita"
			var resto: Array = a["opz"].duplicate()
			for x in valore:
				if not resto.has(x):
					return "non_disponibile"
				resto.erase(x)
			return ""
		"perdita":
			if not (valore is Dictionary):
				return "formato"
			var e: Dictionary = a["extra"]
			var t: int = int(valore.get("t", 0))
			var c: Array = valore.get("c", [])
			if t < 0 or t > int(e["tesoro"]) or t + c.size() > int(e["n"]):
				return "quantita"
			var mano: Array = e["mano"].duplicate()
			for x in c:
				if not mano.has(x):
					return "non_disponibile"
				mano.erase(x)
			return ""
		"paga_merav":
			return eff.valida_pagamento(a, valore)
		"numero":
			if not (valore is int or valore is float):
				return "formato"
			if int(valore) < int(a["extra"]["min"]) or int(valore) > int(a["extra"]["max"]):
				return "quantita"
			return ""
		_:
			for o in a["opz"]:
				if typeof(o) == typeof(valore) and o == valore:
					return ""
				if (o is int or o is float) and (valore is int or valore is float) and int(o) == int(valore):
					return ""
			return "non_consentita"

# =====================================================================================
# REGISTRO
# =====================================================================================

func log_ev(chiave: String, arg: Array = []) -> void:
	if silenzioso:
		return
	st["registro"].append({"k": chiave, "a": arg, "e": st["epoca"], "t": st["turno"]})
	if st["registro"].size() > 4000:
		st["registro"] = st["registro"].slice(-3000)

# =====================================================================================
# INTERROGAZIONI SULLO STATO
# =====================================================================================

func civ(c: String) -> Dictionary:
	return st["civ"][c]

func attive() -> Array:
	var r := []
	for c in st["ordine"]:
		if st["civ"][c]["attiva"]:
			r.append(c)
	return r

func n(a: String, f: String) -> int:
	return int(st["area"].get(a, {}).get(f, 0))

func bianchi_di(a: String, c: String) -> int:
	return int(st["bianchi"].get(a, {}).get(c, 0))

func forza(a: String, f: String) -> int:
	return n(a, f) + bianchi_di(a, f)

func fazioni(a: String) -> Array:
	var r := []
	for f in st["area"].get(a, {}):
		if int(st["area"][a][f]) > 0:
			r.append(f)
	for c in st["bianchi"].get(a, {}):
		if int(st["bianchi"][a][c]) > 0 and not r.has(c):
			r.append(c)
	return r

func totale(a: String) -> int:
	var t := 0
	for f in st["area"].get(a, {}):
		t += int(st["area"][a][f])
	return t

func occupa(a: String, c: String) -> bool:
	return n(a, c) > 0

func controlla(a: String, c: String) -> bool:
	if n(a, c) <= 0:
		return false
	for f in st["area"].get(a, {}):
		if f != c and int(st["area"][a][f]) > 0:
			return false
	return true

func controllore(a: String) -> String:
	var fs := []
	for f in st["area"].get(a, {}):
		if int(st["area"][a][f]) > 0:
			fs.append(f)
	return fs[0] if fs.size() == 1 else ""

func e_citta(a: String, c: String) -> bool:
	return c != FAZ_BARB and Dati.terra(a) and n(a, c) >= 3

func e_insediamento(a: String, c: String) -> bool:
	return n(a, c) == 2

func contesa(a: String) -> bool:
	if Dati.profondo(a):
		return false
	var fs := fazioni(a)
	if fs.size() < 2:
		return false
	for f in fs:
		if forza(a, f) >= 2:
			return true
	return false

func citta_di(c: String) -> Array:
	var r := []
	for a in st["area"]:
		if e_citta(a, c):
			r.append(a)
	return r

func n_citta(c: String) -> int:
	return citta_di(c).size()

func aree_di(c: String) -> Array:
	var r := []
	for a in st["area"]:
		if n(a, c) > 0:
			r.append(a)
	return r

func dischi_mappa(c: String) -> int:
	var t := 0
	for a in st["area"]:
		t += n(a, c)
	return t

func bloccata(a: String) -> bool:
	return st["bloccate"].has(a)

func limite(a: String) -> int:
	if Dati.profondo(a):
		return 1
	if Dati.basso(a):
		return 2
	if st["fase"] == "competizione":
		return 999
	if st["fase"] == "resa":
		return 3
	return 4

func puo_mare_profondo(c: String) -> bool:
	return Dati.MARINARE.has(c) or st["epoca"] >= 4 or st["civ"][c].get("navigatore", false)

## Può la fazione f piazzare un disco in a (limiti di impilamento, mari profondi, cilindri, mappa ridotta)?
func piazzabile(a: String, f: String, ignora_limite := false) -> bool:
	if _regole("caduta_roma") and (f == "roma" or f == "troia") and st["civ"].has("roma") and st["civ"].has("troia"):
		if n(a, "troia" if f == "roma" else "roma") > 0:
			return false
	if bloccata(a):
		return false
	if persiani_divisi() and (f == "egitto" or f == "fenicia"):
		var compagno := "fenicia" if f == "egitto" else "egitto"
		if _regole("dario") and n(a, compagno) > 0 and n(a, f) == 0:
			return false   # Dario III: le due fazioni persiane non entrano mai l'una nell'area dell'altra
		# primo turno di Alessandro e Dario III: nessun disco persiano nelle aree con Oro greco
		if int(st.get("turno", 0)) == 1 and int(st.get("epoca", 0)) == 3 and (_regole("alessandro") or _regole("dario")):
			var oro_g: Dictionary = st.get("oro", {})
			if oro_g.has(a) and oro_g[a]["civ"] == "micene" and int(oro_g[a]["n"]) > 0 and st["fase"] != "preparazione":
				return false
		if n(a, compagno) > 0 and n(a, f) == 0:
			for g in fazioni(a):
				if g != compagno:
					return false   # renderebbe Contesa l'area dell'altra fazione persiana
	var al_f := alleato_di(f) if f != FAZ_BARB and st["scenario"].get("alleati_rinforzabili", false) else ""
	if al_f != "" and n(a, al_f) > 0:
		return piazzabile(a, al_f, ignora_limite)
	if f != FAZ_BARB and st["civ"].has(f) and str(st["civ"][f].get("alleato_di", "")) != "" and n(a, f) <= 0 and st["fase"] != "preparazione":
		return false
	if _regole("annibale") and st["fase"] != "preparazione":
		# Siracusa cliente di Roma: gli avversari non entrano a Siracusa né nel Mare di Sicilia
		if (f == "cartagine" or f == "micene") and (a == "syracuse" or a == "sea_of_sicily") and st.get("siracusa_cliente", false):
			return false
		if f == "micene":
			if n(a, "cartagine") > 0:
				return false   # la Macedonia non entra mai dove c'è Cartagine
			if st.get("disposizione_macedonia", "") == "bianco" and a != "dalmatia" and a != "noricum" and n(a, "micene") <= 0:
				return false
	if f != FAZ_BARB:
		if st["cilindri"].get(a, "") == "superstizione":
			return false
		if Dati.profondo(a) and not puo_mare_profondo(f):
			return false
		if st["civ"][f]["riserva"] <= 0:
			return false
	if Dati.profondo(a) and n(a, f) >= 1:
		return false
	if not ignora_limite and not st.get("ignora_limite_aree", []).has(a) and n(a, f) >= limite(a):
		return false
	return true

func _neri_sulla_mappa() -> int:
	var t := 0
	for a in st["area"]:
		t += n(a, FAZ_BARB)
	return t

func avversari(c: String) -> Array:
	var r := []
	for x in attive():
		if x != c:
			r.append(x)
	return r

func pos_ordine(c: String) -> int:
	return st["ordine"].find(c)

## Ordine di risoluzione delle competizioni: da nord-est a sud-ovest (distanza dall'angolo in alto a destra)
func chiave_ne(a: String) -> float:
	var p := Dati.centro(a)
	return Vector2(Dati.larghezza - p.x, p.y).length()

# =====================================================================================
# MODIFICHE ELEMENTARI
# =====================================================================================

func metti(a: String, f: String, k: int = 1, ignora_limite := false) -> int:
	var contesa_prima := contesa(a)
	var fatti := _metti(a, f, k, ignora_limite)
	if fatti > 0 and persiani_divisi() and (f == "egitto" or f == "fenicia"):
		coabitazione_persiana(a)
	# civiltà automatiche (BOT): chi rende Contesa un'area occupata da un BOT ne diventa nemico
	if fatti > 0 and f != FAZ_BARB and not contesa_prima and contesa(a) and (st["fase"] == "crescita" or st["fase"] == "carte"):
		for g in fazioni(a):
			if g != f and g != FAZ_BARB and e_npc(g):
				segna_nemico(g, f)
	return fatti

func _metti(a: String, f: String, k: int = 1, ignora_limite := false) -> int:
	var fatti := 0
	for i in k:
		if f == FAZ_BARB and st["neri"] <= 0:
			if _neri_sulla_mappa() > 0 and not bloccata(a):
				_prendi_nero_altrove(a)
			if st["neri"] <= 0:
				break
		if not piazzabile(a, f, ignora_limite):
			break
		var al_m := alleato_di(f) if f != FAZ_BARB and st["scenario"].get("alleati_rinforzabili", false) else ""
		if al_m != "" and n(a, al_m) > 0:
			fatti += _metti(a, al_m, 1, ignora_limite)   # rinforzo alle Città-stato tributarie
			continue
		if f == FAZ_BARB:
			st["neri"] -= 1
		else:
			st["civ"][f]["riserva"] -= 1
		if not st["area"].has(a):
			st["area"][a] = {}
		st["area"][a][f] = n(a, f) + 1
		fatti += 1
	return fatti

## Regola «limiti dei Barbari»: se mancano dischi neri si prendono da altre aree
func _prendi_nero_altrove(escludi: String) -> void:
	var best := ""
	var bestn := 0
	for a in st["area"]:
		if a != escludi and n(a, FAZ_BARB) > bestn:
			best = a
			bestn = n(a, FAZ_BARB)
	if best != "":
		_togli(best, FAZ_BARB, 1)

func _togli(a: String, f: String, k: int = 1) -> int:
	if k > 0 and f != FAZ_BARB and n(a, f) > 0:
		danno_npc(f)
	k = _limite_oro(a, f, k)
	var tolti := 0
	for i in k:
		if n(a, f) <= 0:
			break
		st["area"][a][f] = n(a, f) - 1
		if st["area"][a][f] == 0:
			st["area"][a].erase(f)
			if st["area"][a].is_empty():
				st["area"].erase(a)
		if f == FAZ_BARB:
			st["neri"] += 1
		else:
			st["civ"][f]["riserva"] += 1
			# La caduta di Roma II: il primo disco tolto di ciascun Impero va sul segnapunti, non in riserva
			if _regole("caduta_roma") and (f == "roma" or f == "troia") and not st.get("primo_tolto", {}).get(f, false) and not st.get("no_primo", false):
				st["primo_tolto"][f] = true
				st["civ"][f]["riserva"] -= 1
		tolti += 1
	return tolti

func metti_bianco(a: String, c: String, k: int = 1) -> void:
	if bloccata(a) or Dati.profondo(a):
		return
	if not st["bianchi"].has(a):
		st["bianchi"][a] = {}
	st["bianchi"][a][c] = bianchi_di(a, c) + k
	log_ev("log_bianco", [c, a, k])

func togli_bianco(a: String, c: String) -> void:
	if bianchi_di(a, c) > 0:
		st["bianchi"][a][c] -= 1
		if st["bianchi"][a][c] == 0:
			st["bianchi"][a].erase(c)

func guadagna(c: String, talenti: int) -> void:
	if talenti == 0:
		return
	if talenti < 0:
		danno_npc(c)
	st["civ"][c]["tesoro"] = max(0, st["civ"][c]["tesoro"] + talenti)
	log_ev("log_talenti", [c, talenti])

func pv(c: String, k: int) -> void:
	if k == 0:
		return
	if k < 0:
		danno_npc(c)
	if st["civ"][c].get("eliminata_oro", false) or st["civ"][c].get("alleato_di", "") != "" or st["scenario"].get("senza_pv", []).has(c):
		return
	st["civ"][c]["pv"] = max(0, st["civ"][c]["pv"] + k)
	log_ev("log_pv", [c, k])

func elimina_eccessi() -> void:
	for a in st["area"].keys():
		for f in st["area"].get(a, {}).keys():
			var l := limite(a)
			if st.get("ignora_limite_aree", []).has(a):
				continue
			if n(a, f) > l:
				_togli(a, f, n(a, f) - l)

# =====================================================================================
# MAZZO E CARTE
# =====================================================================================

func pesca_una() -> int:
	if st["mazzo"].is_empty():
		if st["scarti"].is_empty():
			return 0
		st["mazzo"] = st["scarti"].duplicate()
		st["scarti"] = []
		mescola(st["mazzo"])
		log_ev("log_rimescola")
	return int(st["mazzo"].pop_back())

func scarta(id: int) -> void:
	if st.get("dischi_su_carte", {}).has(str(id)):
		var cd: String = st["dischi_su_carte"][str(id)]
		st["dischi_su_carte"].erase(str(id))
		st["civ"][cd]["riserva"] += 1
	# carte che restano sul tavolo di una civiltà (non si scartano mai)
	for c in st["scenario"].get("carte_tavolo", {}):
		if st["scenario"]["carte_tavolo"][c].has(id):
			return
	# Greci e Persiani: Strategos e Triremi restano coperti davanti ai Greci invece di andare negli scarti
	for c in st["scenario"].get("carte_custodite", {}):
		if st["scenario"]["carte_custodite"][c].has(id) and st["civ"].has(c) and st["civ"][c]["attiva"]:
			if not st.has("custodite"):
				st["custodite"] = {}
			if not st["custodite"].has(c):
				st["custodite"][c] = []
			if not st["custodite"][c].has(id):
				st["custodite"][c].append(id)
			return
	st["scarti"].append(id)

func carta_evento(id: int) -> bool:
	return Dati.carte[id]["evento"]

# =====================================================================================
# PROCEDURE DI PARTITA
# =====================================================================================

func _p_partita(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			f["pc"] = 1
			chiama("preparazione")
		1:
			f["pc"] = 2
			st["fase"] = "crescita"
		2:
			# ciclo dei turni
			if st["fine"]:
				fine_proc(f)
				return
			st["comp_usate"] = {}
			for c in st["civ"]:
				st["civ"][c]["primario"] = ""
				st["civ"][c]["danni_turno"] = []
				st["civ"][c]["imperiale_usata"] = false
			for c in st["civ"]:
				st["civ"][c]["merav_turno"] = false
				st["civ"][c]["abil_usata"] = false
				st["civ"][c]["primo_bottino"] = false
			f["pc"] = 3
			st["fase"] = "crescita"
			log_ev("log_turno", [st["epoca"], st["turno"]])
			if _regole("annibale"):
				f["pc"] = 40
				chiama("stati_minori")
				return
			if _regole("greci_persiani") and int(st["epoca"]) == 3 and int(st["turno"]) == 1 and not st.get("accademia_rinnovata", false):
				st["accademia_rinnovata"] = true
				var G: Dictionary = st["civ"].get("micene", {})
				if not G.is_empty() and G["attiva"] and G["invest"].has("91") and int(G["invest"]["91"]) < 3 and int(G["riserva"]) > 0:
					f["pc"] = 30
					chiedi("micene", "numero", [], "accademia", "msg_accademia_atene", [], {"min": 0, "max": min(3 - int(G["invest"]["91"]), int(G["riserva"]))})
					return
			chiama("fase_crescita")
		40:
			f["pc"] = 3
			chiama("fase_crescita")
		30:
			var G: Dictionary = st["civ"]["micene"]
			var q: int = int(f["v"].get("accademia", 0))
			G["invest"]["91"] = int(G["invest"]["91"]) + q
			G["riserva"] -= q
			if q > 0:
				log_ev("log_accademia_atene", ["micene", q])
			f["pc"] = 3
			chiama("fase_crescita")
		3:
			if _verifiche_scenario():
				fine_proc(f)
				return
			f["pc"] = 4
			st["fase"] = "carte"
			chiama("fase_carte")
		4:
			if _verifiche_scenario():
				fine_proc(f)
				return
			f["pc"] = 5
			st["fase"] = "competizione"
			chiama("fase_competizione")
		5:
			if _verifiche_scenario():
				fine_proc(f)
				return
			if int(st["scenario"].get("fine_turno", 0)) > 0 and int(st["turno"]) >= int(st["scenario"]["fine_turno"]) and int(st["epoca"]) >= int(st["scenario"].get("epoca_fine", 4)):
				_fine_caduta_roma()
				fine_proc(f)
				return
			f["pc"] = 6
			st["fase"] = "resa"
			chiama("fase_resa")
		6:
			_registra_pv()
			_verifiche_scenario()
			if st["fine"]:
				fine_proc(f)
				return
			if v.get("fine_epoca", false) or st["passo"] == "fine_epoca":
				v["fine_epoca"] = false
				st["passo"] = ""
				f["pc"] = 7
				st["fase"] = "fine_epoca"
				chiama("fine_epoca")
			else:
				st["turno"] += 1
				f["pc"] = 2
		7:
			if st["fine"]:
				fine_proc(f)
				return
			f["pc"] = 2

func _registra_pv() -> void:
	var riga := {}
	for c in st["civ"]:
		# alleati senza turno e civiltà che non tengono i PV non compaiono nel grafico
		if str(st["civ"][c].get("alleato_di", "")) != "" or st["scenario"].get("senza_pv", []).has(c):
			continue
		riga[c] = st["civ"][c]["pv"]
	st["statistiche"]["pv_per_turno"].append({"e": st["epoca"], "t": st["turno"], "pv": riga})

# ------------------------------------------------------------------ preparazione

func _p_preparazione(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var sc: Dictionary = st["scenario"]
	match f["pc"]:
		0:
			# ordine di turno casuale fra i posti; ogni posto sceglie la civiltà in ordine
			var posti := []
			for i in st["posti"].size():
				posti.append(i)
			if not sc.get("ordine_fisso", false):
				mescola(posti)
			v["ordine_posti"] = posti
			v["i"] = 0
			v["prese"] = []
			for a in sc.get("barbari", {}):
				metti(a, FAZ_BARB, int(sc["barbari"][a]), true)
			f["pc"] = 1
		1:
			if v["i"] >= v["ordine_posti"].size():
				f["pc"] = 3
				return
			var posto: int = v["ordine_posti"][v["i"]]
			var scelta: String = st["posti"][posto].get("civ", "")
			if sc.get("ordine_fisso", false) and sc.has("posti") and posto < sc["posti"].size():
				scelta = sc["posti"][posto][0]
			var riservate: Array = v["prese"].duplicate()
			for q in st["posti"].size():
				var cq: String = st["posti"][q].get("civ", "")
				if q != posto and cq != "" and not riservate.has(cq):
					riservate.append(cq)
			var disponibili := Scenari.civilta_disponibili(sc, v["prese"])
			var libere := Scenari.civilta_disponibili(sc, riservate)
			if scelta == "" and libere.size() > 0:
				disponibili = libere
			if scelta != "" and disponibili.has(scelta):
				v["civ_scelta"] = scelta
				f["pc"] = 2
				return
			if disponibili.size() == 1:
				v["civ_scelta"] = disponibili[0]
				f["pc"] = 2
				return
			f["pc"] = 2
			chiedi("posto:" + str(posto), "opzione", disponibili, "civ_scelta", "msg_scegli_civ", [st["posti"][posto]["nome"]])
		2:
			var posto: int = v["ordine_posti"][v["i"]]
			var c: String = v["civ_scelta"]
			v["prese"].append(c)
			_crea_civ(c, posto)
			st["ordine"].append(c)
			v["i"] += 1
			f["pc"] = 1
		3:
			# alleati senza turno (Città-stato tributarie dell'Egitto): stesso posto della civiltà che li guida
			for al in sc.get("alleati", {}):
				var capo: String = sc["alleati"][al]
				if st["civ"].has(capo) and not st["civ"].has(al):
					_crea_civ(al, int(st["civ"][capo]["posto"]))
					st["civ"][al]["alleato_di"] = capo
					st["civ"][al]["npc"] = false
					st["civ"][al]["colore"] = sc.get("colori", {}).get(al, "blu")
			# schieramento iniziale: anche gli alleati
			v["ordine_schier"] = st["ordine"].duplicate()
			for al in sc.get("alleati", {}):
				if st["civ"].has(al):
					v["ordine_schier"].append(al)
			v["j"] = 0
			f["pc"] = 4
		4:
			var elenco_s: Array = v.get("ordine_schier", st["ordine"])
			if v["j"] >= elenco_s.size():
				f["pc"] = 6
				return
			var c: String = elenco_s[v["j"]]
			var schema = Scenari.schieramento(sc, c, st["ordine"].size())
			if schema is Dictionary:
				for a in schema:
					metti(a, c, int(schema[a]), true)
				v["j"] += 1
			else:
				f["pc"] = 5
				chiama("schieramento_libero", {"civ": c, "n": int(sc.get("dischi_iniziali", 12))})
		5:
			v["j"] += 1
			f["pc"] = 4
		6:
			# meraviglie iniziali facoltative degli scenari storici
			# mazzo: tolti gli Eventi, 5 carte per civiltà messe da parte, Eventi rimescolati nel resto, poi le 5×n sopra
			var normali := []
			var eventi := []
			var tolte: Array = sc.get("senza_carte", []).duplicate()
			for c in sc.get("carte_in_mano", {}):
				tolte.append_array(sc["carte_in_mano"][c])
			for c in sc.get("carte_tavolo", {}):
				tolte.append_array(sc["carte_tavolo"][c])
			for c in sc.get("invest_iniziale", {}):
				for k in sc["invest_iniziale"][c]:
					tolte.append(int(k))
			for c in sc.get("carte_in_mano", {}):
				if st["civ"].has(c):
					for id in sc["carte_in_mano"][c]:
						st["civ"][c]["mano"].append(int(id))
			for c in sc.get("invest_iniziale", {}):
				if st["civ"].has(c):
					for k in sc["invest_iniziale"][c]:
						var q: int = int(sc["invest_iniziale"][c][k])
						st["civ"][c]["invest"][str(k)] = q
						st["civ"][c]["riserva"] -= q
			for id in Dati.carte:
				if tolte.has(id):
					continue
				if carta_evento(id):
					eventi.append(id)
				else:
					normali.append(id)
			mescola(normali)
			var k = int(sc.get("carte_sopra", 5 * st["ordine"].size()))
			var sopra: Array = normali.slice(normali.size() - k)
			var sotto: Array = normali.slice(0, normali.size() - k)
			sotto.append_array(eventi)
			mescola(sotto)
			st["mazzo"] = sotto + sopra
			v["j"] = 0
			f["pc"] = 7
		7:
			if v["j"] >= st["ordine"].size():
				f["pc"] = 8
				return
			var c: String = st["ordine"][v["j"]]
			v["j"] += 1
			chiama("pesca", {"civ": c, "n": int(st["scenario"].get("mano_iniziale_civ", {}).get(c, st["scenario"].get("mano_iniziale", 5)))})
		8:
			if sc.get("senza_merav", false):
				for w in st["merav"]:
					st["merav"][w]["stato"] = "fuori"
			for w in sc.get("merav_costruite", {}):
				var d: Array = sc["merav_costruite"][w]
				if st["merav"].has(w) and st["civ"].has(d[0]):
					st["merav"][w]["stato"] = "costruita"
					st["merav"][w]["civ"] = d[0]
					st["merav"][w]["area"] = d[1]
					st["merav"][w]["dischi"] = int(d[2])
					st["civ"][d[0]]["riserva"] -= int(d[2])
			st["dischi_su_carte"] = {}
			for c in sc.get("carte_con_disco", {}):
				if st["civ"].has(c):
					for id in sc["carte_con_disco"][c]:
						st["dischi_su_carte"][str(id)] = c
						st["civ"][c]["riserva"] -= 1
			st["oro"] = {}
			for a in sc.get("oro", {}):
				if not bloccata(a) and (st["civ"].has(sc["oro"][a][0]) or sc["oro"][a][0] == FAZ_BARB):
					st["oro"][a] = {"civ": sc["oro"][a][0], "n": int(sc["oro"][a][1])}
			st["primo_tolto"] = {}
			if ["storico", "solitario", "caduta_roma_1"].has(st["scenario"].get("gruppo", "")):
				for c in st["civ"]:
					if e_npc(c):
						var fissi: Array = st["scenario"].get("nemici_fissi", {}).get(c, [])
						for x in st["civ"]:
							if (fissi.is_empty() and not e_npc(x)) or fissi.has(x):
								segna_nemico(c, x, true)
			if _regole("annibale"):
				_marcia_annibale()
				st["pool_minori"] = ["bianco", "nero", "nero", "giallo", "giallo"]
				st["siracusa_cliente"] = st["civ"].has("fenicia")
			log_ev("log_inizio", [st["ordine"]])
			fine_proc(f)

func _crea_civ(c: String, posto: int) -> void:
	var sc: Dictionary = st["scenario"]
	var dischi: int = 100 if sc.get("doppi_dischi", false) else 50
	dischi = int(sc.get("dischi_civ", {}).get(c, dischi))
	if sc.get("regole", "") == "caduta_roma" and (c == "roma" or c == "troia"):
		dischi += 1   # nessun segnapunti all'inizio: il primo disco tolto ci andrà (regola speciale 3b)
	var colore: String = st["posti"][posto].get("colore", Dati.COLORI[posto % 6])
	if not st["posti"][posto].has("colore") and st["scenario"].get("colori", {}).has(c):
		colore = st["scenario"]["colori"][c]
	st["civ"][c] = {"id": c, "posto": posto, "attiva": true, "colore": colore,
		"riserva": dischi - 2, "pronti": 0, "tesoro": 0, "bottino": 0, "pv": 0, "mano": [], "invest": {},
		"enea": false, "passato": false, "merav_turno": false, "abil_usata": false, "primo_bottino": false,
		"pesca_meno": 0, "navigatore": false,
		"npc": st["posti"][posto].get("tipo", "") == "bot", "nemici": [], "primario": "", "danni_turno": []}
	var pr: int = int(sc.get("pronti_iniziali", {}).get(c, 0))
	st["civ"][c]["riserva"] -= pr
	st["civ"][c]["pronti"] += pr
	st["civ"][c]["tesoro"] += int(sc.get("tesoro_iniziale", {}).get(c, 0))
	log_ev("log_sceglie_civ", [st["posti"][posto]["nome"], c])

## Schieramento libero (preparazione standard del Playbook): 12 dischi attorno all'area d'origine
func _p_schieramento_libero(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var casa: String = Dati.CASA[c]
	var resto: int = v["n"]
	var altre_case := []
	for x in st["civ"]:
		if x != c:
			altre_case.append(Dati.CASA[x])
	var vietata := func(a: String) -> bool:
		if bloccata(a) or altre_case.has(a):
			return true
		for h in altre_case:
			if Dati.adiacente(a, h):
				return true
		return false
	resto -= metti(casa, c, min(2, resto), true)
	for a in Dati.adiacenti(casa):
		if resto > 0 and Dati.terra(a) and not vietata.call(a):
			resto -= metti(a, c, min(2, resto), true)
	for a in Dati.adiacenti(casa):
		if resto > 0 and Dati.basso(a) and not vietata.call(a):
			resto -= metti(a, c, 1, true)
	var giri := 0
	while resto > 0 and giri < 6:
		giri += 1
		for a in aree_di(c):
			for b in Dati.adiacenti(a):
				if resto <= 0:
					break
				if totale(b) == 0 and not vietata.call(b) and (Dati.terra(b) or Dati.basso(b) or puo_mare_profondo(c)):
					resto -= metti(b, c, min(2 if Dati.terra(b) else 1, resto), true)
		for a in aree_di(c):
			if resto > 0 and n(a, c) < (3 if Dati.terra(a) else 2):
				resto -= metti(a, c, 1, true)
	fine_proc(f)

# ------------------------------------------------------------------ pesca

## Pesca n carte; gli Eventi pescati si giocano subito (dal numero più alto) e si rimpiazzano.
func _p_pesca(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["eventi"] = []
			for i in int(v["n"]):
				var id := pesca_una()
				if id == 0:
					break
				if carta_evento(id):
					v["eventi"].append(id)
				else:
					st["civ"][c]["mano"].append(id)
			f["pc"] = 1
		1:
			if v["eventi"].is_empty():
				f["pc"] = 3
				return
			v["eventi"].sort()
			var id: int = v["eventi"].pop_back()
			v["sostituisci"] = int(v.get("sostituisci", 0)) + 1
			f["pc"] = 2
			log_ev("log_evento_pescato", [c, id])
			chiama("evento", {"id": id, "civ": c})
		2:
			if st.get("soffio_di_dio", false):
				# Il soffio di Dio: niente sostituzione, eventi in sospeso scartati
				for e in v["eventi"]:
					scarta(e)
				v["eventi"] = []
				fine_proc(f)
				return
			var id := pesca_una()
			if id != 0:
				if carta_evento(id):
					v["eventi"].append(id)
				else:
					st["civ"][c]["mano"].append(id)
			f["pc"] = 1
		3:
			f["pc"] = 4
			chiama("limite_mano", {"civ": c})
		4:
			fine_proc(f)

func _p_limite_mano(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var mano: Array = st["civ"][c]["mano"]
	var lim: int = int(st["scenario"].get("limite_mano", {}).get(c, LIMITE_MANO))
	match f["pc"]:
		0:
			if mano.size() <= lim:
				fine_proc(f)
				return
			f["pc"] = 1
			var k := mano.size() - lim
			chiedi(c, "carte", mano.duplicate(), "via", "msg_scarta_eccesso", [k], {"min": k, "max": k})
		1:
			for id in v["via"]:
				mano.erase(id)
				scarta(id)
			log_ev("log_scarta", [c, v["via"].size()])
			fine_proc(f)

# ------------------------------------------------------------------ eventi

func _p_evento(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			f["pc"] = 1
			chiama("c" + str(v["id"]), {"civ": v.get("civ", ""), "id": v["id"], "evento": true}, "esito")
		1:
			var id: int = v["id"]
			var leg: String = Dati.carte[id]["legenda"]
			if v.get("esito", "") == "rimossa":
				st["rimosse"].append(id)
			elif leg == "A":
				st["accantonate"].append(id)
			else:
				scarta(id)
			fine_proc(f)

# ------------------------------------------------------------------ fase di crescita

func _p_fase_crescita(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["i"] = 0
			f["pc"] = 1
		1:
			var att := attive()
			if v["i"] >= att.size():
				fine_proc(f)
				return
			var c: String = att[v["i"]]
			v["i"] += 1
			st["civ_corrente"] = c
			if _regole("dario") and c == "micene" and int(st["turno"]) == 1 and int(st["epoca"]) == 3:
				log_ev("log_salta_crescita", [c])
				return
			chiama("crescita_civ", {"civ": c})

func _p_crescita_civ(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var C: Dictionary = st["civ"][c]
	match f["pc"]:
		0:
			st["passo"] = "ritiro"
			v["supply_iniziale"] = C["riserva"]
			f["pc"] = 1
			if (_regole("alessandro") or _regole("dario")) and c == "micene":
				# l'Impero greco: 1 talento e 2 dischi ai Pronti all'inizio di ogni Fase di Crescita
				guadagna(c, 1)
				var q: int = min(2, int(C["riserva"]))
				C["riserva"] -= q
				C["pronti"] += q
			if (_regole("alessandro") or _regole("dario")) and (c == "egitto" or c == "fenicia") and int(st["turno"]) == 1 and int(st["epoca"]) == 3:
				f["pc"] = 8   # primo turno persiano: si passa direttamente allo Schieramento
		1:
			# Ritiro: togli dischi non di Città
			var opz := [""]
			var gia: Array = v.get("ritirate", [])
			for a in aree_di(c):
				if not e_citta(a, c):
					if _regole("caduta_roma") and gia.has(a):
						continue
					opz.append(a)
			if opz.size() == 1:
				f["pc"] = 3
				return
			f["pc"] = 2
			chiedi(c, "area", opz, "rit", "msg_ritiro")
		2:
			if v["rit"] == "":
				f["pc"] = 3
				return
			_togli(v["rit"], c, 1)
			if not v.has("ritirate"):
				v["ritirate"] = []
			v["ritirate"].append(v["rit"])
			log_ev("log_ritiro", [c, v["rit"]])
			f["pc"] = 1
		3:
			st["passo"] = "acquisizione"
			var k := acquisizione_base(c)
			var minimo: int = int(st["scenario"].get("crescita_minima", {}).get(c, 3))
			v["supply_iniziale"] = C["riserva"]
			if e_invasore(c) and dischi_mappa(c) == 0:
				# La caduta di Roma II: un invasore senza dischi sulla mappa riceve esattamente 12 Pronti
				k = 12
				minimo = 12
				st["ingresso"] = st.get("ingresso", {})
				st["ingresso"][c] = _ingresso_invasore(c)
			if v["supply_iniziale"] <= 2:
				k = min(k, C["riserva"])
			else:
				k = max(k, minimo)
			k = min(k, C["riserva"])
			C["riserva"] -= k
			C["pronti"] += k
			log_ev("log_acquisizione", [c, k])
			f["pc"] = 4
			if senza_abilita(c):
				return
			chiama("abilita_acquisizione", {"civ": c})
		4:
			f["pc"] = 5
			chiama("merav_crescita", {"civ": c})
		5:
			# Reinsediamento: 1 disco da qualsiasi Città ai Pronti
			st["passo"] = "reinsediamento"
			v["citta"] = citta_di(c)
			f["pc"] = 6
		6:
			var opz := [""]
			for a in v["citta"]:
				opz.append(a)
			if opz.size() == 1:
				f["pc"] = 8
				return
			f["pc"] = 7
			chiedi(c, "area", opz, "reins", "msg_reinsediamento")
		7:
			if v["reins"] == "":
				f["pc"] = 8
				return
			st["no_primo"] = true
			_togli(v["reins"], c, 1)
			st["no_primo"] = false
			C["riserva"] -= 1
			C["pronti"] += 1
			v["citta"].erase(v["reins"])
			log_ev("log_reinsediamento", [c, v["reins"]])
			f["pc"] = 6
		8:
			st["passo"] = "schieramento"
			f["pc"] = 9
			if senza_abilita(c):
				return
			chiama("abilita_schieramento", {"civ": c})
		9:
			f["pc"] = 10
			chiama("schiera", {"civ": c})
		10:
			# fine della Fase di Crescita: Saga eroica
			f["pc"] = 11
			if C["invest"].has("25") and C["attiva"]:
				chiama("c25", {"civ": c, "id": 25, "fine_crescita": true})
		11:
			st["passo"] = ""
			fine_proc(f)

func acquisizione_base(c: String) -> int:
	var k := 0
	var mari := 0
	var vicini := {}
	for a in aree_di(c):
		if Dati.terra(a) and n(a, c) == 2:
			k += 1
		if Dati.basso(a) and not st["scenario"].get("senza_mari", false):
			mari += 1
		if Dati.terra(a) or Dati.basso(a):
			var zona: Array = [a] + Dati.adiacenti(a)
			for b in zona:
				for x in st["area"].get(b, {}):
					if x != c and x != FAZ_BARB and st["civ"].has(x) and st["civ"][x]["attiva"]:
						vicini[x] = true
	k += mari / 2
	k += vicini.size()
	return k

## Dove può schierare un disco Pronto
func aree_schieramento(c: String) -> Array:
	var r := {}
	if dischi_mappa(c) == 0 and st.get("ingresso", {}).has(c):
		var ing: String = st["ingresso"][c]
		return [ing] if piazzabile(ing, c) else []
	if dischi_mappa(c) == 0 and casa_di(c) == "":
		return []
	if dischi_mappa(c) == 0:
		var casa: String = Dati.CASA[c]
		for a in [casa] + Dati.adiacenti(casa):
			if piazzabile(a, c):
				r[a] = true
		return r.keys()
	var sorgenti: Array = aree_di(c)
	var al_s := alleato_di(c) if st["scenario"].get("alleati_rinforzabili", false) else ""
	if al_s != "":
		for a in aree_di(al_s):
			if not sorgenti.has(a):
				sorgenti.append(a)
	for a in sorgenti:
		var chi_a := c if n(a, c) > 0 else al_s
		var ctrl := controlla(a, chi_a)
		var cont := contesa(a)
		if ctrl or cont:
			if piazzabile(a, c):
				r[a] = true
		var espande := ctrl
		if cont:
			espande = true
			for x in fazioni(a):
				if x != chi_a and n(a, x) > n(a, chi_a):
					espande = false
		if espande:
			for b in Dati.adiacenti(a):
				if not r.has(b) and piazzabile(b, c):
					r[b] = true
	return r.keys()

func _p_schiera(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var C: Dictionary = st["civ"][c]
	match f["pc"]:
		0:
			if C["pronti"] <= 0:
				f["pc"] = 2
				return
			var opz := aree_schieramento(c)
			if opz.is_empty():
				f["pc"] = 2
				return
			opz.append("")
			f["pc"] = 1
			chiedi(c, "area", opz, "dove", "msg_schiera", [C["pronti"]])
		1:
			if v["dove"] == "":
				f["pc"] = 2
				return
			C["pronti"] -= 1
			C["riserva"] += 1
			metti(v["dove"], c, 1)
			log_ev("log_schiera", [c, v["dove"]])
			f["pc"] = 0
		2:
			if C["pronti"] > 0:
				C["riserva"] += C["pronti"]
				C["pronti"] = 0
			fine_proc(f)

# ------------------------------------------------------------------ fase delle carte

func carte_giocabili(c: String) -> Array:
	var r := []
	for id in st["civ"][c]["mano"]:
		var k: Dictionary = Dati.carte[id]
		if k["competizione"] or k["negazione"] or k["evento"]:
			continue
		if id == 38:
			continue
		if id == 95 and merav_attive().is_empty():
			continue
		if not r.has(id):
			r.append(id)
	return r

func merav_attive() -> Array:
	var r := []
	for w in st["merav"]:
		if st["merav"][w]["stato"] == "costruita":
			r.append(int(w))
	return r

func _p_fase_carte(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			for c in st["civ"]:
				st["civ"][c]["passato"] = false
			v["i"] = 0
			f["pc"] = 1
		1:
			var att := attive()
			var tutti := true
			for c in att:
				if not st["civ"][c]["passato"]:
					tutti = false
			if tutti or att.is_empty():
				fine_proc(f)
				return
			var c: String = att[v["i"] % att.size()]
			v["i"] += 1
			if st["civ"][c]["passato"]:
				return
			st["civ_corrente"] = c
			var opz := ["passa"]
			for id in carte_giocabili(c):
				opz.append("carta:" + str(id))
			if not st["civ"][c]["merav_turno"]:
				for w in eff.merav_costruibili(c):
					opz.append("merav:" + str(w))
			v["chi"] = c
			f["pc"] = 2
			chiedi(c, "opzione", opz, "mossa", "msg_turno_carte")
		2:
			var c: String = v["chi"]
			var m: String = v["mossa"]
			f["pc"] = 1
			if m == "passa":
				st["civ"][c]["passato"] = true
				log_ev("log_passa", [c])
			elif m.begins_with("carta:"):
				chiama("gioca", {"civ": c, "id": int(m.substr(6))})
			elif m.begins_with("merav:"):
				chiama("costruisci", {"civ": c, "w": int(m.substr(6))})

## Gioca una carta Fato dalla mano (non Competizione)
func _p_gioca(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var id: int = v["id"]
	match f["pc"]:
		0:
			st["civ"][c]["mano"].erase(id)
			st["autore"] = c
			st["autore_comp"] = false
			st["carta_corrente"] = id
			log_ev("log_gioca", [c, id])
			f["pc"] = 1
			chiama("c" + str(id), {"civ": c, "id": id}, "esito")
		1:
			var esito = v.get("esito", "")
			var leg: String = Dati.carte[id]["legenda"]
			st["autore"] = ""
			if esito == "investita":
				pass
			elif esito == "rimossa":
				st["rimosse"].append(id)
			elif esito == "mazzo":
				pass
			elif esito == "annullata" or esito == "":
				if esito == "annullata" or leg == "" or leg == "X":
					scarta(id)
				elif leg == "S":
					st["mazzo"].append(id)
					mescola(st["mazzo"])
				elif leg == "A":
					st["accantonate"].append(id)
				elif leg == "R":
					st["rimosse"].append(id)
				else:
					scarta(id)
			fine_proc(f)

## Costruzione di una Meraviglia
func _p_costruisci(f: Dictionary) -> void:
	eff.costruisci(f)

# ------------------------------------------------------------------ negazione

func valida_negazione(neg: int, bersaglio: Dictionary) -> bool:
	var tipo: String = bersaglio.get("tipo", "carta")
	var id: int = int(bersaglio.get("id", 0))
	if tipo == "merav":
		return neg == 19
	if id == 103:
		return false
	var k: Dictionary = Dati.carte[id]
	match neg:
		8, 15:
			return k["grande_personaggio"]
		50:
			return not k["evento"]
		54:
			return not k["investimento"]
		65:
			return Effetti.PIAZZA_RIMUOVE.has(id)
		66:
			return Effetti.DUE_O_PIU.has(id)
		68:
			return true
		96:
			return Effetti.RIMUOVE_DUE.has(id) and not bersaglio.get("guaritore", false)
	return false

func negazioni_valide(c: String, bersaglio: Dictionary) -> Array:
	var r := []
	for id in st["civ"][c]["mano"]:
		if Dati.carte[id]["negazione"] and valida_negazione(id, bersaglio) and not r.has(id):
			r.append(id)
	return r

## Finestra di risposta: v.bersaglio = {tipo, id, civ}. Ritorna true se il bersaglio è annullato.
func _p_negazione(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var b: Dictionary = v["bersaglio"]
	match f["pc"]:
		0:
			v["coda"] = []
			var att := attive()
			var p := att.find(b.get("civ", ""))
			for i in att.size():
				var c: String = att[(p + 1 + i) % att.size()] if p >= 0 else att[i]
				if c != b.get("civ", ""):
					v["coda"].append(c)
			v["annullata"] = false
			f["pc"] = 1
		1:
			if v["coda"].is_empty() or v["annullata"]:
				fine_proc(f, v["annullata"])
				return
			var c: String = v["coda"][0]
			var valide := negazioni_valide(c, b)
			if valide.is_empty():
				v["coda"].pop_front()
				return
			v["chi"] = c
			f["pc"] = 2
			chiedi(c, "carta", [0] + valide, "neg", "msg_nega", [b.get("civ", ""), b.get("id", 0), b.get("tipo", "carta")])
		2:
			var c: String = v["chi"]
			var neg: int = int(v["neg"])
			if neg == 0:
				v["coda"].pop_front()
				f["pc"] = 1
				return
			st["civ"][c]["mano"].erase(neg)
			log_ev("log_nega", [c, neg, b.get("id", 0)])
			v["carta_neg"] = neg
			f["pc"] = 3
			chiama("negazione", {"bersaglio": {"tipo": "carta", "id": neg, "civ": c}}, "neg_annullata")
		3:
			var c: String = v["chi"]
			var neg: int = v["carta_neg"]
			if v["neg_annullata"]:
				scarta(neg)
				log_ev("log_negazione_annullata", [neg])
				v["coda"].pop_front()
				f["pc"] = 1
				return
			# la carta di risposta ha effetto
			if neg == 96:
				b["guaritore"] = true
				st["riduzione_rimozioni"] = int(st.get("riduzione_rimozioni", 0)) + 2
				scarta(96)
				v["coda"].pop_front()
				f["pc"] = 1
				return
			v["annullata"] = true
			if neg == 68:
				st["mazzo"].append(68)
				st["mazzo"].append_array(st["scarti"])
				st["scarti"] = []
				mescola(st["mazzo"])
				v["sign"] = true
			else:
				scarta(neg)
			if neg == 50:
				guadagna(c, 1)
			if neg == 65:
				f["pc"] = 4
				chiama("piazza", {"civ": c, "n": 1, "filtro": "occupate", "msg": "msg_profeta"})
				return
			fine_proc(f, true)
		4:
			fine_proc(f, true)

# ------------------------------------------------------------------ rimozioni con perdita alternativa

## v.voci = [[area, fazione, quanti], ...]; v.sostituzione (bool, default true); v.causa
func _p_rimuovi(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			# Guaritore: la carta rimuove 2 dischi in meno
			var rid: int = int(st.get("riduzione_rimozioni", 0))
			var voci := []
			for x in v["voci"]:
				var q: int = min(int(x[2]), n(x[0], x[1]))
				if rid > 0 and q > 0:
					var t: int = min(rid, q)
					q -= t
					rid -= t
				if q > 0:
					voci.append([x[0], x[1], q])
			st["riduzione_rimozioni"] = rid
			# in ordine di turno; i Barbari non sostituiscono
			voci.sort_custom(func(p, q): return _ordine_faz(p[1]) < _ordine_faz(q[1]))
			v["coda"] = voci
			v["tolti"] = {}
			f["pc"] = 1
		1:
			if v["coda"].is_empty():
				fine_proc(f, v["tolti"])
				return
			var x: Array = v["coda"][0]
			var a: String = x[0]
			var fz: String = x[1]
			var q: int = min(int(x[2]), n(a, fz))
			if q <= 0:
				v["coda"].pop_front()
				return
			if fz != FAZ_BARB and v.get("sostituzione", true) and puo_sostituire(fz, a):
				var C: Dictionary = st["civ"][fz]
				f["pc"] = 2
				chiedi(fz, "perdita", [], "sost", "msg_perdita", [a, q],
					{"n": q, "tesoro": C["tesoro"], "mano": C["mano"].duplicate(), "area": a})
				return
			v["sost"] = {"t": 0, "c": []}
			f["pc"] = 2
		2:
			var x: Array = v["coda"].pop_front()
			var a: String = x[0]
			var fz: String = x[1]
			var q: int = min(int(x[2]), n(a, fz))
			var s: Dictionary = v["sost"]
			var salvati := 0
			if fz != FAZ_BARB:
				var t: int = int(s.get("t", 0))
				if t > 0:
					st["civ"][fz]["tesoro"] -= t
					salvati += t
				for id in s.get("c", []):
					st["civ"][fz]["mano"].erase(id)
					scarta(id)
					salvati += 1
				if salvati > 0:
					log_ev("log_sostituisce", [fz, salvati, t])
			var via: int = max(0, q - salvati)
			var tolti := _togli(a, fz, via)
			if tolti > 0:
				log_ev("log_rimossi", [fz, a, tolti])
			v["tolti"][fz] = int(v["tolti"].get(fz, 0)) + tolti
			f["pc"] = 1

func _ordine_faz(fz: String) -> int:
	if fz == FAZ_BARB:
		return 99
	var p := pos_ordine(fz)
	return p if p >= 0 else 50

func puo_sostituire(c: String, a: String) -> bool:
	var C: Dictionary = st["civ"][c]
	if C["tesoro"] <= 0 and C["mano"].is_empty():
		return false
	if st.get("blocco_sostituzione", {}).get(c, false):
		return false
	if st["comando"].get(a, "") == c:
		return false
	return true

# ------------------------------------------------------------------ piazzamenti generici

## v.civ, v.n (quanti), v.filtro, v.fazione (chi piazza: default civ), v.facoltativo, v.distinte, v.stessa_area, v.msg
func _p_piazza(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var fz: String = v.get("fazione", c)
	match f["pc"]:
		0:
			v["fatti"] = 0
			v["usate"] = []
			f["pc"] = 1
		1:
			if v["fatti"] >= int(v["n"]):
				fine_proc(f, v["usate"])
				return
			var opz := eff.aree_filtro(c, fz, v.get("filtro", "ovunque"), v)
			if v.get("distinte", false):
				for u in v["usate"]:
					opz.erase(u)
			if v.get("stessa_area", false) and v["usate"].size() > 0:
				opz = [v["usate"][0]] if piazzabile(v["usate"][0], fz, v.get("ignora_limite", false)) else []
			if opz.is_empty():
				fine_proc(f, v["usate"])
				return
			if v.get("facoltativo", true):
				opz.append("")
			f["pc"] = 2
			chiedi(c, "area", opz, "dove", v.get("msg", "msg_piazza"), [int(v["n"]) - v["fatti"], fz])
		2:
			if v["dove"] == "":
				fine_proc(f, v["usate"])
				return
			var a: String = v["dove"]
			if metti(a, fz, 1, v.get("ignora_limite", false)) > 0:
				log_ev("log_piazza", [fz, a])
				if not v["usate"].has(a):
					v["usate"].append(a)
			v["fatti"] += 1
			f["pc"] = 1

# ------------------------------------------------------------------ fase di competizione

func _p_fase_competizione(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			if persiani_divisi():
				_limiti_persiani_competizione()
			st["comp_fatte"] = []
			st["blocco_sostituzione"] = {}
			st["corazzati"] = {}
			st["triremi"] = {}
			st["speronamento"] = {}
			v["i"] = 0
			f["pc"] = 1
		1:
			# Traditore: solo all'inizio della Fase di Competizione, in ordine di turno
			var att := attive()
			if v["i"] >= att.size():
				f["pc"] = 3
				return
			var c: String = att[v["i"]]
			v["i"] += 1
			if st["civ"][c]["mano"].has(45) and not eff.aree_traditore(c).is_empty():
				v["chi"] = c
				f["pc"] = 2
				chiedi(c, "carta", [0, 45], "trad", "msg_traditore")
		2:
			f["pc"] = 1
			if int(v["trad"]) == 45:
				chiama("gioca_comp", {"civ": v["chi"], "id": 45, "area": ""})
		3:
			var prossima := _prossima_contesa()
			if prossima == "":
				f["pc"] = 4
				return
			st["comp_fatte"].append(prossima)
			st["comp_area"] = prossima
			chiama("competizione", {"a": prossima})
		4:
			saccheggio_oro()
			# fine fase: bottino al tesoro, via i bianchi, cilindri di Superstizione e di Dominio dei mari
			for c in st["civ"]:
				st["civ"][c]["tesoro"] += st["civ"][c]["bottino"]
				st["civ"][c]["bottino"] = 0
			st["bianchi"] = {}
			for a in st["cilindri"].keys():
				if st["cilindri"][a] == "superstizione_attiva":
					st["cilindri"].erase(a)
				elif st["cilindri"][a] == "superstizione":
					st["cilindri"][a] = "superstizione_attiva"
			for a in st["cilindri"].keys():
				if st["cilindri"][a] == "superstizione_attiva":
					st["cilindri"].erase(a)
			st["comando"] = {}
			st["blocco_sostituzione"] = {}
			st["comp_area"] = ""
			fine_proc(f)

func _chiave_ordine(a: String) -> float:
	var g: String = st.get("scenario", {}).get("gruppo", "")
	if ["storico", "solitario", "caduta_roma_1"].has(g) and ci_sono_npc():
		return categoria_solitario(a) * 100000.0 + chiave_ne(a)
	return chiave_ne(a)

func _prossima_contesa() -> String:
	var best := ""
	var bk := INF
	for a in st["area"]:
		if st["comp_fatte"].has(a) or not contesa(a):
			continue
		var k := _chiave_ordine(a)
		if k < bk:
			bk = k
			best = a
	for a in st["bianchi"]:
		if best == a or st["comp_fatte"].has(a) or not contesa(a):
			continue
		var k := _chiave_ordine(a)
		if k < bk:
			bk = k
			best = a
	return best

## Una competizione in un'area
func _p_competizione(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v["a"]
	match f["pc"]:
		0:
			log_ev("log_competizione", [a])
			# supremazia navale persiana (Alessandro, Dario III): 1 disco bianco ai Persiani del mare in ogni competizione in mare
			if (_regole("alessandro") or _regole("dario")) and Dati.mare(a) and st["civ"].has("fenicia") and st["civ"]["fenicia"]["attiva"] and n(a, "fenicia") > 0:
				metti_bianco(a, "fenicia", 1)
			v["giocate"] = []     # [[civ, id], ...]
			v["annunci"] = []     # [[civ, "abilita"|"tempio"], ...]
			v["i"] = 0
			v["tolti_tot"] = {}
			st["blocco_sostituzione"] = {}
			f["pc"] = 1
		1:
			# passo 1: in ordine di turno carte Competizione coperte e annunci
			var att := attive()
			if v["i"] >= att.size():
				f["pc"] = 5
				return
			var c: String = att[v["i"]]
			v["chi"] = c
			v["i"] += 1
			var giocabili := eff.comp_giocabili(c, a) if forza(a, c) > 0 else []
			if giocabili.is_empty():
				f["pc"] = 3
				return
			f["pc"] = 2
			chiedi(c, "carte", giocabili, "scelte", "msg_comp_carte", [a], {"min": 0, "max": giocabili.size()})
		2:
			var c: String = v["chi"]
			for id in v["scelte"]:
				st["civ"][c]["mano"].erase(id)
				v["giocate"].append([c, id])
			f["pc"] = 3
		3:
			var c: String = v["chi"]
			if eff.abilita_comp_disponibile(c, a):
				f["pc"] = 4
				chiedi(c, "opzione", ["si", "no"], "abil", "msg_abilita_comp", [c, a])
				return
			v["abil"] = "no"
			f["pc"] = 4
		4:
			var c: String = v["chi"]
			if v["abil"] == "si":
				v["annunci"].append([c, "abilita"])
				st["civ"][c]["abil_usata"] = true
			if eff.tempio_disponibile(c, a):
				v["tempio_chi"] = c
				f["pc"] = 41
				chiedi(c, "opzione", ["si", "no"], "tempio", "msg_tempio", [a])
				return
			f["pc"] = 1
		41:
			if v["tempio"] == "si":
				v["annunci"].append([v["tempio_chi"], "tempio"])
				st["comp_usate"]["tempio"] = true
			f["pc"] = 1
		5:
			# passo 2: rivelazione e risposte
			for g in v["giocate"]:
				log_ev("log_rivela_comp", [g[0], g[1], a])
			v["j"] = 0
			v["valide"] = []
			f["pc"] = 6
		6:
			if v["j"] >= v["giocate"].size():
				f["pc"] = 8
				return
			var g: Array = v["giocate"][v["j"]]
			v["j"] += 1
			f["pc"] = 7
			chiama("negazione", {"bersaglio": {"tipo": "comp", "id": g[1], "civ": g[0]}}, "neg_esito")
		7:
			var g: Array = v["giocate"][v["j"] - 1]
			if v["neg_esito"]:
				scarta(g[1])
			else:
				v["valide"].append(g)
			f["pc"] = 6
		8:
			# Capitano: chi non è coinvolto, dopo la rivelazione
			v["k"] = 0
			f["pc"] = 9
		9:
			var att := attive()
			if v["k"] >= att.size():
				f["pc"] = 11
				return
			var c: String = att[v["k"]]
			v["k"] += 1
			if forza(a, c) == 0 and st["civ"][c]["mano"].has(61):
				v["cap_chi"] = c
				f["pc"] = 10
				chiedi(c, "carta", [0, 61], "cap", "msg_capitano", [a])
		10:
			f["pc"] = 9
			if int(v["cap"]) == 61:
				chiama("gioca_comp", {"civ": v["cap_chi"], "id": 61, "area": a})
		11:
			# passo 3: risoluzione in ordine di turno: Meraviglie, abilità, carte
			v["coda"] = []
			for c in attive():
				for x in v["annunci"]:
					if x[0] == c and x[1] == "tempio":
						v["coda"].append(["tempio", c])
			for c in attive():
				for x in v["annunci"]:
					if x[0] == c and x[1] == "abilita":
						v["coda"].append(["abilita", c])
			for c in attive():
				for g in v["valide"]:
					if g[0] == c:
						v["coda"].append(["carta", c, g[1]])
			f["pc"] = 12
		12:
			if v["coda"].is_empty():
				f["pc"] = 14
				return
			var x: Array = v["coda"].pop_front()
			f["pc"] = 13
			match x[0]:
				"tempio":
					chiama("tempio", {"civ": x[1], "a": a})
				"abilita":
					if x[1] == "troia" and _regole("caduta_roma") and not st["civ"]["troia"].get("imperiale_usata", false):
						# l'Impero d'Oriente ha anche l'abilità di Roma imperiale (alla prima competizione del turno)
						st["civ"]["troia"]["imperiale_usata"] = true
						v["coda"].push_front(["abilita_imp", "troia"])
					chiama("abilita_comp", {"civ": x[1], "a": a})
				"abilita_imp":
					chiama("abilita_comp", {"civ": x[1], "a": a, "imperiale_troia": true})
				"carta":
					st["autore"] = x[1]
					st["autore_comp"] = true
					st["carta_corrente"] = int(x[2])
					chiama("c" + str(x[2]), {"civ": x[1], "id": x[2], "area": a, "comp": true}, "esito")
					v["ultima_carta"] = x[2]
					v["carta_in_corso"] = true
		13:
			st["autore"] = ""
			if v.get("carta_in_corso", false):
				v["carta_in_corso"] = false
				var id: int = v["ultima_carta"]
				if v.get("esito", "") != "rimossa":
					scarta(id)
			f["pc"] = 12
		14:
			# passi 4-5: round di perdite
			v["round"] = 0
			f["pc"] = 15
		15:
			if not contesa(a):
				f["pc"] = 20
				return
			v["round"] += 1
			if v["round"] > 60:
				f["pc"] = 20
				return
			f["pc"] = 16
			chiama("round", {"a": a, "round": v["round"]}, "esito_round")
		16:
			var tolti: Dictionary = v.get("esito_round", {})
			for fz in tolti:
				v["tolti_tot"][fz] = int(v["tolti_tot"].get(fz, 0)) + int(tolti[fz])
			f["pc"] = 15
		20:
			# passo 6: bottino
			if Dati.terra(a):
				var padrone := controllore(a)
				if padrone != "" and padrone != FAZ_BARB:
					var saccheggio := false
					for fz in v["tolti_tot"]:
						if fz != padrone and fz != FAZ_BARB and int(v["tolti_tot"][fz]) >= 3:
							saccheggio = true
					if saccheggio:
						var t := 1
						if padrone == "micene" and not st["civ"]["micene"]["primo_bottino"]:
							t = 2
						st["civ"][padrone]["primo_bottino"] = true
						st["civ"][padrone]["bottino"] += t
						pv(padrone, 1)
						log_ev("log_bottino", [padrone, a, t])
			st["blocco_sostituzione"] = {}
			fine_proc(f)

## Un round di perdite: ogni fazione perde 1 disco, dalle più piccole alle più grandi.
func _p_round(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v["a"]
	match f["pc"]:
		0:
			var fs := fazioni(a)
			var gruppi := {}
			for fz in fs:
				var k := forza(a, fz)
				if not gruppi.has(k):
					gruppi[k] = []
				gruppi[k].append(fz)
			var chiavi := gruppi.keys()
			chiavi.sort()
			v["gruppi"] = []
			for k in chiavi:
				var g: Array = gruppi[k]
				g.sort_custom(func(p, q): return _ordine_faz(p) < _ordine_faz(q))
				v["gruppi"].append(g)
			v["tolti"] = {}
			v["g"] = 0
			v["m"] = 0
			# Velocità di speronamento: estrazione all'inizio del round
			v["salvi"] = {}
			for fz in fs:
				if st["corazzati"].get(a + ":" + fz, 0) >= int(v["round"]):
					v["salvi"][fz] = true
				if int(v["round"]) == 1 and st["triremi"].get(a + ":" + fz, false):
					v["salvi"][fz] = true
				if Dati.mare(a) and st["speronamento"].get(fz, false):
					if casuale(2) == 0:
						v["salvi"][fz] = true
						log_ev("log_speronamento_salvo", [fz, a])
			f["pc"] = 1
		1:
			if v["g"] >= v["gruppi"].size():
				fine_proc(f, v["tolti"])
				return
			var g: Array = v["gruppi"][v["g"]]
			if v["m"] >= g.size():
				v["g"] += 1
				v["m"] = 0
				# condizioni di arresto immediato
				if _arresto(a):
					fine_proc(f, v["tolti"])
				return
			var fz: String = g[v["m"]]
			v["m"] += 1
			if forza(a, fz) <= 0 or v["salvi"].has(fz):
				return
			if fz != FAZ_BARB and bianchi_di(a, fz) > 0:
				togli_bianco(a, fz)
				log_ev("log_perde_bianco", [fz, a])
				return
			v["corrente"] = fz
			f["pc"] = 2
			chiama("rimuovi", {"voci": [[a, fz, 1]], "causa": "competizione"}, "r")
		2:
			var r: Dictionary = v.get("r", {})
			for fz in r:
				v["tolti"][fz] = int(v["tolti"].get(fz, 0)) + int(r[fz])
			f["pc"] = 1

func _arresto(a: String) -> bool:
	var fs := fazioni(a)
	if fs.size() <= 1:
		return true
	for fz in fs:
		if forza(a, fz) > 1:
			return false
	return true

## Carta Competizione giocata fuori dalla procedura normale (Traditore, Capitano)
func _p_gioca_comp(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			st["civ"][v["civ"]]["mano"].erase(int(v["id"]))
			log_ev("log_gioca", [v["civ"], v["id"]])
			f["pc"] = 1
			chiama("negazione", {"bersaglio": {"tipo": "comp", "id": v["id"], "civ": v["civ"]}}, "neg")
		1:
			if v["neg"]:
				scarta(int(v["id"]))
				fine_proc(f)
				return
			f["pc"] = 2
			st["autore"] = v["civ"]
			st["autore_comp"] = true
			st["carta_corrente"] = int(v["id"])
			chiama("c" + str(v["id"]), {"civ": v["civ"], "id": v["id"], "area": v["area"], "comp": true, "senza_negazione": true})
		2:
			st["autore"] = ""
			scarta(int(v["id"]))
			fine_proc(f)

func _p_tempio(f: Dictionary) -> void:
	eff.tempio(f)

func _p_abilita_comp(f: Dictionary) -> void:
	eff.abilita_comp(f)

func _p_abilita_acquisizione(f: Dictionary) -> void:
	eff.abilita_acquisizione(f)

func _p_abilita_schieramento(f: Dictionary) -> void:
	eff.abilita_schieramento(f)

func _p_merav_crescita(f: Dictionary) -> void:
	eff.merav_crescita(f)

# ------------------------------------------------------------------ fase di resa dei conti

func _p_fase_resa(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			st["ignora_limite_aree"] = []
			elimina_eccessi()
			st["passo"] = "dominio"
			f["pc"] = 1
			chiama("dominio")
		1:
			st["passo"] = "vittoria"
			for c in attive():
				if _regole("caduta_roma"):
					pv(c, punti_caduta_roma(c))
					continue
				var k := n_citta(c)
				for w in st["merav"]:
					var m: Dictionary = st["merav"][w]
					if m["stato"] == "costruita" and m["civ"] == c and occupa(m["area"], c):
						k += 1
				if c == "minosse":
					var mc := 0
					for a in aree_di(c):
						if Dati.basso(a) and controlla(a, c):
							mc += 1
					k += mc / 3
				if _regole("annibale") and c == "roma" and st.get("siracusa_cliente", false):
					k += 1
					guadagna(c, 1)
				if _regole("dio_re") and c == "egitto":
					var og := _oro_dio_re(false)
					k += og
					guadagna(c, og)
				if c == "fenicia" and not senza_abilita(c):
					var mo := 0
					for a in aree_di(c):
						if Dati.basso(a):
							mo += 1
					k += mo / 4
				pv(c, k)
			f["pc"] = 2
			if ci_sono_npc() and not ["storico", "solitario", "caduta_roma_1"].has(st["scenario"].get("gruppo", "")):
				chiama("ostilita_npc")
		2:
			st["passo"] = "ordine"
			f["pc"] = 3
			chiama("riordina")
		3:
			st["passo"] = "enea"
			f["pc"] = 4
			chiama("enea")
		4:
			st["passo"] = "morte_improvvisa"
			var minimo_turni: int = int(st["scenario"].get("morte_da_turno", 2))
			if st["tempo_avanza"] and int(st["turno"]) < minimo_turni:
				st["tempo_avanza"] = false   # nessuna carta chiude l'Epoca prima dei turni minimi dello scenario
			var proroga: Dictionary = st["scenario"].get("proroga", {})
			if not proroga.is_empty() and int(st["turno"]) >= 4:
				st["tempo_avanza"] = false
				if int(st["turno"]) >= int(st["scenario"].get("turni_max", 4)) or not proroga.has(str(st["turno"])):
					st["passo"] = "fine_epoca"
					fine_proc(f)
					return
				var idp := pesca_una()
				var finisce_p := true
				if idp != 0:
					var regola: String = str(proroga[str(st["turno"])])
					var sid := str(idp)
					if regola == "pari":
						finisce_p = idp % 2 == 1
					else:
						finisce_p = false
						for ch in regola:
							if sid.contains(ch):
								finisce_p = true
					log_ev("log_proroga", [idp, st["turno"]])
					if not carta_evento(idp):
						st["mazzo"].append(idp)
						mescola(st["mazzo"])
					else:
						scarta(idp)
				if finisce_p:
					st["passo"] = "fine_epoca"
					fine_proc(f)
					return
				f["pc"] = 6
				return
			if st["tempo_avanza"] or (int(st["turno"]) >= 4):
				st["tempo_avanza"] = false
				st["passo"] = "fine_epoca"
				fine_proc(f)
				return
			if int(st["turno"]) < minimo_turni or st["scenario"].get("senza_morte_improvvisa", false):
				f["pc"] = 6
				return
			f["pc"] = 5
			chiama("morte_improvvisa", {}, "finisce")
		5:
			if v.get("finisce", false):
				st["passo"] = "fine_epoca"
				fine_proc(f)
				return
			f["pc"] = 6
		6:
			st["passo"] = "pesca"
			f["pc"] = 7
			chiama("passo_pesca")
		7:
			if st.get("soffio_di_dio", false):
				st["soffio_di_dio"] = false
			st["passo"] = ""
			fine_proc(f)

func _p_dominio(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["voci"] = []
			for a in Dati.elenco_aree:
				if not Dati.basso(a):
					continue
				var c := dominatore(a)
				if c == "":
					continue
				for fz in fazioni(a):
					if fz != c and capo_di(fz) != c and n(a, fz) > 0:
						v["voci"].append([a, fz, n(a, fz)])
				log_ev("log_dominio", [c, a])
			f["pc"] = 1
			if not v["voci"].is_empty():
				chiama("rimuovi", {"voci": v["voci"], "causa": "dominio"})
		1:
			fine_proc(f)

## Civiltà che domina un mare basso (lo occupa e controlla tutte le terre adiacenti), oppure ""
func dominatore(a: String) -> String:
	var cand := []
	for fz in fazioni(a):
		if fz != FAZ_BARB and n(a, fz) > 0:
			var capo := capo_di(fz)
			if not cand.has(capo):
				cand.append(capo)
	for c in cand:
		var ok := true
		var terre := 0
		for b in Dati.adiacenti(a):
			if Dati.terra(b) and not bloccata(b):
				terre += 1
				var al_d := alleato_di(c)
				if not controlla(b, c) and not (al_d != "" and controlla(b, al_d)):
					ok = false
					break
		if ok and terre > 0:
			return c
	return ""

func _p_riordina(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			var att := attive()
			var gruppi := {}
			for c in att:
				var k := n_citta(c)
				if not gruppi.has(k):
					gruppi[k] = []
				gruppi[k].append(c)
			var chiavi := gruppi.keys()
			chiavi.sort()
			chiavi.reverse()
			v["gruppi"] = []
			for k in chiavi:
				v["gruppi"].append(gruppi[k])
			v["nuovo"] = []
			v["g"] = 0
			f["pc"] = 1
		1:
			if v["g"] >= v["gruppi"].size():
				var resto := []
				for c in st["ordine"]:
					if not v["nuovo"].has(c):
						resto.append(c)
				st["ordine"] = v["nuovo"] + resto
				log_ev("log_ordine", [st["ordine"]])
				fine_proc(f)
				return
			var g: Array = v["gruppi"][v["g"]]
			if g.size() == 1:
				v["nuovo"].append(g[0])
				v["g"] += 1
				return
			# parità: la civiltà con meno PV sceglie la posizione; a parità di PV a caso
			g.sort_custom(func(p, q): return st["civ"][p]["pv"] < st["civ"][q]["pv"] or (st["civ"][p]["pv"] == st["civ"][q]["pv"] and p < q))
			var minimi := []
			for c in g:
				if st["civ"][c]["pv"] == st["civ"][g[0]]["pv"]:
					minimi.append(c)
			if minimi.size() > 1:
				var c0: String = minimi[casuale(minimi.size())]
				g.erase(c0)
				g.push_front(c0)
			v["chi"] = g[0]
			v["gruppo"] = g
			var opz := []
			for i in g.size():
				opz.append(str(i + 1))
			f["pc"] = 2
			chiedi(g[0], "opzione", opz, "pos", "msg_posizione_ordine", [g.size()])
		2:
			var g: Array = v["gruppo"]
			var c: String = g.pop_front()
			var pos: int = int(v["pos"]) - 1
			var lista: Array = g.duplicate()
			mescola(lista)
			lista.insert(min(pos, lista.size()), c)
			v["nuovo"].append_array(lista)
			v["g"] += 1
			f["pc"] = 1

func _p_enea(f: Dictionary) -> void:
	eff.passo_enea(f)

func _p_morte_improvvisa(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			var id := pesca_una()
			v["id"] = id
			if id == 0:
				fine_proc(f, false)
				return
			log_ev("log_morte_improvvisa", [id])
			if carta_evento(id):
				f["pc"] = 1
				chiama("evento", {"id": id, "civ": ""})
				return
			f["pc"] = 1
		1:
			var id: int = v["id"]
			var s := str(id)
			var finisce := s.contains("2") or (int(st["turno"]) == 3 and s.contains("3"))
			if not carta_evento(id):
				st["mazzo"].append(id)
				mescola(st["mazzo"])
			if finisce:
				log_ev("log_epoca_finisce", [st["epoca"]])
			fine_proc(f, finisce)

func _p_passo_pesca(f: Dictionary) -> void:
	eff.passo_pesca(f)

# ------------------------------------------------------------------ fine dell'epoca

func _p_fine_epoca(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var ultima: bool = int(st["epoca"]) >= int(st["scenario"].get("epoca_fine", 4))
	match f["pc"]:
		0:
			if ultima:
				if st["cfg"].get("regole_opzionali", {}).get("evento_finale", false):
					f["pc"] = 5
					chiama("evento_epoca_finale")
					return
				f["pc"] = 5
				return
			for c in attive():
				for id in st["civ"][c]["mano"]:
					scarta(id)
				st["civ"][c]["mano"] = []
			st["mazzo"].append_array(st["scarti"])
			st["mazzo"].append_array(st["accantonate"])
			st["scarti"] = []
			st["accantonate"] = []
			mescola(st["mazzo"])
			v["pesca_epoca"] = {}
			f["pc"] = 1
			chiama("cambio_epoca", {}, "pesca_epoca")
		1:
			_punti_epoca()
			for c in attive():
				st["civ"][c]["tesoro"] = 0
			v["i"] = 0
			f["pc"] = 2
		2:
			var att := attive()
			if v["i"] >= att.size():
				f["pc"] = 3
				return
			var c: String = att[v["i"]]
			v["i"] += 1
			var quante := 5
			var tabella = v.get("pesca_epoca", {})
			if tabella is Dictionary and tabella.has(c):
				quante = int(tabella[c])
			if _regole("dio_re") and c == "egitto":
				var ot := _oro_dio_re(false)
				quante += ot
				guadagna(c, ot)
			chiama("pesca", {"civ": c, "n": quante})
		3:
			st["epoca"] += 1
			st["turno"] = 1
			log_ev("log_nuova_epoca", [st["epoca"]])
			fine_proc(f)
		5:
			_punti_epoca()
			_classifica_finale()
			fine_proc(f)

func _punti_epoca() -> void:
	if _regole("dio_re") and st["civ"].has("egitto"):
		pv("egitto", _oro_dio_re(true))
	var att := attive()
	var maxc := -1
	var chi_c := []
	var maxw := -1
	var chi_w := []
	for c in att:
		var k := n_citta(c)
		if k > maxc:
			maxc = k
			chi_c = [c]
		elif k == maxc:
			chi_c.append(c)
		var w := 0
		for x in st["merav"]:
			var m: Dictionary = st["merav"][x]
			if m["stato"] == "costruita" and m["civ"] == c and occupa(m["area"], c):
				w += 1
		if w > maxw:
			maxw = w
			chi_w = [c]
		elif w == maxw:
			chi_w.append(c)
	if chi_c.size() == 1 and maxc > 0:
		pv(chi_c[0], 1)
		log_ev("log_punti_citta", [chi_c[0]])
	if chi_w.size() == 1 and maxw > 0:
		pv(chi_w[0], 1)
		log_ev("log_punti_merav", [chi_w[0]])
	for c in att:
		var dom := 0
		for a in Dati.elenco_aree:
			if Dati.basso(a) and dominatore(a) == c:
				dom += 1
		pv(c, dom / 3)
		pv(c, int(st["civ"][c]["tesoro"]) / 3)

func _p_cambio_epoca(f: Dictionary) -> void:
	eff.cambio_epoca(f)

func _p_evento_epoca_finale(f: Dictionary) -> void:
	eff.evento_epoca_finale(f)

func _classifica_finale() -> void:
	if _regole("greci_persiani") and not st.get("bonus_greci", false) and st.get("fine_motivo", "") == "":
		_bonus_finali_greci()
	if _regole("alessandro") and st.get("fine_motivo", "") == "":
		st["vincitore_squadra"] = "egitto"   # Alessandro non ha fatto in tempo: vincono i Persiani
		st["fine_motivo"] = "alessandro_tempo"
	if _regole("dario") and st.get("fine_motivo", "") == "":
		var persiani := 0
		for c in ["egitto", "fenicia"]:
			if st["civ"].has(c):
				persiani += int(st["civ"][c]["pv"])
		var oro_persiano := false
		for a in ["phrygia", "cilicia", "tarsus", "nile_delta", "egypt", "al_mina", "phoenicia", "tyre"]:
			var ct := controllore(a)
			if ct == "egitto" or ct == "fenicia":
				oro_persiano = true
		var greci: int = int(st["civ"]["micene"]["pv"]) if st["civ"].has("micene") else 0
		st["vincitore_squadra"] = "egitto" if persiani >= greci and oro_persiano else "micene"
		st["fine_motivo"] = "dario_tempo"
	var att := attive()
	for c in st["ordine"]:
		if not att.has(c) and st["civ"][c].get("eliminata_oro", false):
			att.append(c)
	var dati := []
	for c in att:
		var w := 0
		for x in st["merav"]:
			var m: Dictionary = st["merav"][x]
			if m["stato"] == "costruita" and m["civ"] == c and occupa(m["area"], c):
				w += 1
		dati.append({"civ": c, "pv": st["civ"][c]["pv"], "merav": w, "citta": n_citta(c), "dischi": dischi_mappa(c), "aree": aree_di(c).size(), "posto": st["civ"][c]["posto"]})
	# spareggio della Caduta di Roma I: a parità di PV vince chi Controlla Roma (o Troia nella versione orientale)
	var sp: String = st["scenario"].get("spareggio_controllo", "")
	var ctrl_sp := controllore(sp) if sp != "" else ""
	for d in dati:
		d["ctrl"] = 1 if d["civ"] == ctrl_sp else 0
	dati.sort_custom(func(p, q):
		for k in ["pv", "ctrl", "merav", "citta", "dischi", "aree"]:
			if p[k] != q[k]:
				return p[k] > q[k]
		return false)
	st["classifica"] = dati
	st["fine"] = true
	st["fine_motivo"] = st.get("fine_motivo", "") if st.get("fine_motivo", "") != "" else "epoche"
	log_ev("log_fine_partita", [dati[0]["civ"] if dati.size() > 0 else ""])

## Vittoria immediata degli scenari (Patria conquistata)
func controlla_vittoria_scenario() -> void:
	var cond = st["scenario"].get("patria_conquistata", null)
	if cond == null:
		return
	if cond.get("da_epoca", 1) > st["epoca"]:
		return
	for c in attive():
		var tutte := true
		for a in cond["aree"]:
			if not controlla(a, c):
				tutte = false
		if tutte:
			st["fine_motivo"] = "patria_conquistata"
			_classifica_finale()
			var vinc := []
			var resto := []
			for d in st["classifica"]:
				if d["civ"] == c:
					vinc.append(d)
				else:
					resto.append(d)
			st["classifica"] = vinc + resto
			return

## Verifiche di fine partita degli scenari, dopo ogni fase: Patria conquistata, Oro di Greci e Persiani
func _verifiche_scenario() -> bool:
	if st["fine"]:
		return true
	controlla_vittoria_scenario()
	if not st["fine"] and persiani_divisi():
		_eliminazioni_oro()
	if not st["fine"] and _regole("annibale") and (st["fase"] == "competizione" or st["fase"] == "resa"):
		var r := controllore("rome")
		var k := controllore("carthage")
		if r == "roma" and k == "roma":
			st["vincitore_squadra"] = "roma"
			st["fine_motivo"] = "roma_e_cartagine_romane"
			_classifica_finale()
		elif k == "cartagine" and (r == "cartagine" or r == "micene"):
			st["vincitore_squadra"] = "cartagine"
			st["fine_motivo"] = "roma_e_cartagine_puniche"
			_classifica_finale()
	if not st["fine"] and _regole("dio_re"):
		if st["civ"].has("egitto") and dischi_mappa("egitto") == 0:
			st["vincitore_squadra"] = "troia"
			st["fine_motivo"] = "egitto_caduto"
			_classifica_finale()
		elif st["fase"] == "competizione" or st["fase"] == "resa":
			var aree_m := 0
			for w in st["merav"]:
				var M: Dictionary = st["merav"][w]
				if M["stato"] == "costruita" and n(str(M["area"]), "egitto") > 0:
					aree_m += 1
			if aree_m >= 7:
				st["vincitore_squadra"] = "egitto"
				st["fine_motivo"] = "sette_meraviglie"
				_classifica_finale()
	return st["fine"]

## Fase degli Stati minori (Annibale, regola speciale 3): disposizione della Macedonia ed eventuale rivolta di Siracusa
func _p_stati_minori(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["chi_m"] = "mac"
			f["pc"] = 1
		1:
			var pool: Array = st.get("pool_minori", ["bianco", "nero", "nero", "giallo", "giallo"])
			var disco: String = pool[casuale(pool.size())]
			if v["chi_m"] == "mac" and st.get("prossimo_nero", false):
				disco = "nero"   # Impero mesopotamico come «Gli Stati greci attaccano»
				st["prossimo_nero"] = false
			log_ev("log_stati_minori", [v["chi_m"], disco])
			v["disco"] = disco
			if disco == "giallo" and st["civ"].has("roma") and st["civ"]["roma"]["attiva"]:
				var opz := []
				if int(st["civ"]["roma"]["tesoro"]) > 0:
					opz.append("talento")
				if not st["civ"]["roma"]["mano"].is_empty():
					opz.append("carta")
				opz.append("no")
				f["pc"] = 2
				chiedi("roma", "opzione", opz, "giallo", "msg_stati_minori_giallo", [v["chi_m"]])
				return
			f["pc"] = 4
		2:
			match str(v["giallo"]):
				"talento":
					st["civ"]["roma"]["tesoro"] -= 1
					v["disco"] = "bianco"
					f["pc"] = 4
				"carta":
					f["pc"] = 3
					chiedi("roma", "carta", st["civ"]["roma"]["mano"].duplicate(), "carta_g", "msg_scarta_una")
					return
				_:
					v["disco"] = "nero"
					f["pc"] = 4
		3:
			st["civ"]["roma"]["mano"].erase(int(v["carta_g"]))
			scarta(int(v["carta_g"]))
			v["disco"] = "bianco"
			f["pc"] = 4
		4:
			if v["chi_m"] == "mac":
				st["disposizione_macedonia"] = v["disco"]
				if v["disco"] == "nero" and st.get("siracusa_cliente", false):
					v["chi_m"] = "sir"
					f["pc"] = 1
					return
			elif v["disco"] == "nero":
				_siracusa_ribelle()
			fine_proc(f)

## La marcia di Annibale prima del primo turno (Playbook p.16): quattro carte rivelate, senza risolvere gli Eventi
func _marcia_annibale() -> void:
	var carte := []
	for id in Dati.carte:
		carte.append(id)
	mescola(carte)
	var tappe := [["edetani", 99], ["tarraco", 89], ["gaul", 79]]
	for t in tappe:
		var id: int = carte.pop_back()
		log_ev("log_marcia", [t[0], id])
		if id <= int(t[1]):
			_togli(t[0], FAZ_BARB, 1)
			_metti(t[0], "cartagine", 1, true)
		else:
			_metti(t[0], FAZ_BARB, 1, true)
			return
	var ul: int = carte.pop_back()
	log_ev("log_marcia", ["liguria", ul])
	if ul <= 59:
		_metti("liguria", "cartagine", 1, true)
	else:
		_metti("gaul", FAZ_BARB, 1, true)

## Siracusa esce dalla partita (Oro saccheggiato da Roma o dai Barbari)
func _siracusa_esce() -> void:
	if not st["civ"].has("fenicia"):
		return
	for a in st["area"].keys():
		if n(a, "fenicia") > 0:
			st["area"][a].erase("fenicia")
			if st["area"][a].is_empty():
				st["area"].erase(a)
	st["civ"]["fenicia"]["eliminata_oro"] = true
	st["siracusa_cliente"] = false
	log_ev("log_siracusa_esce", [])

## Siracusa si ribella: i suoi dischi diventano cartaginesi e l'Oro passa a Cartagine
func _siracusa_ribelle() -> void:
	for a in st["area"].keys():
		var q := n(a, "fenicia")
		if q > 0:
			st["area"][a].erase("fenicia")
			if st["area"][a].is_empty():
				st["area"].erase(a)
			var posto: int = min(q, int(st["civ"]["cartagine"]["riserva"]))
			for i in posto:
				_metti(a, "cartagine", 1, true)
	for a in st.get("oro", {}):
		if st["oro"][a]["civ"] == "fenicia":
			st["oro"][a]["civ"] = "cartagine"
	st["civ"]["fenicia"]["eliminata_oro"] = true
	st["siracusa_cliente"] = false
	log_ev("log_siracusa_ribelle", [])

## Alleato senza turno di una civiltà (o "")
func alleato_di(c: String) -> String:
	for al in st.get("scenario", {}).get("alleati", {}):
		if st["scenario"]["alleati"][al] == c and st["civ"].has(al):
			return al
	return ""

## La civiltà che guida un alleato (o la civiltà stessa)
func capo_di(c: String) -> String:
	if st["civ"].has(c):
		var capo: String = str(st["civ"][c].get("alleato_di", ""))
		if capo != "":
			return capo
	return c

## Ori del Dio-re: con un disco tributario (oppure anche egiziano, a fine Epoca)
func _oro_dio_re(anche_egizi: bool) -> int:
	var k := 0
	for a in st.get("oro", {}):
		if int(st["oro"][a]["n"]) <= 0:
			continue
		if n(a, "fenicia") > 0 or (anche_egizi and n(a, "egitto") > 0):
			k += int(st["oro"][a]["n"])
	return k

## Scenari con l'Impero persiano diviso in Persiani di terra (Egitto) e del mare (Fenicia)
func persiani_divisi() -> bool:
	return ["greci_persiani", "alessandro", "dario"].has(str(st.get("scenario", {}).get("regole", "")))

## L'abilità speciale della scheda non vale (i Persiani del mare usano la scheda della Fenicia senza abilità)
func senza_abilita(c: String) -> bool:
	return st.get("scenario", {}).get("senza_abilita", []).has(c)

## La Scuola di Atene: l'Accademia delle Scienze resta sul tavolo anche senza dischi finché c'è l'Oro a Micene
func accademia_atene(c: String, k: String) -> bool:
	return _regole("greci_persiani") and c == "micene" and k == "91" and _oro_con(c).has("mycenae")

## Aree con Oro (ancora presente) in cui la fazione ha dischi
func _oro_con(c: String) -> Array:
	var r := []
	for a in st.get("oro", {}):
		if int(st["oro"][a]["n"]) > 0 and n(a, c) > 0:
			r.append(a)
	return r

## Coabitazione persiana: in mare restano i Persiani del mare, in terra quelli di terra (finché c'è riserva)
func coabitazione_persiana(a: String) -> void:
	if not st["civ"].has("egitto") or not st["civ"].has("fenicia"):
		return
	var da := "egitto" if Dati.mare(a) else "fenicia"
	var verso := "fenicia" if da == "egitto" else "egitto"
	if n(a, da) <= 0 or n(a, verso) <= 0 or not st["civ"][verso]["attiva"]:
		return
	var q: int = min(n(a, da), int(st["civ"][verso]["riserva"]), max(0, limite(a) - n(a, verso)))
	if Dati.profondo(a):
		q = min(q, max(0, 1 - n(a, verso)))
	for i in q:
		st["area"][a][da] = n(a, da) - 1
		if st["area"][a][da] == 0:
			st["area"][a].erase(da)
		if not st["civ"][da].get("eliminata_oro", false):
			st["civ"][da]["riserva"] += 1
		st["area"][a][verso] = n(a, verso) + 1
		st["civ"][verso]["riserva"] -= 1

## Limiti persiani all'inizio della Competizione: 4 dischi in terra, 3 in un mare basso (le due fazioni insieme)
func _limiti_persiani_competizione() -> void:
	for a in st["area"].keys():
		var lim := 4 if Dati.terra(a) else (3 if Dati.basso(a) else 99)
		var tot := n(a, "egitto") + n(a, "fenicia")
		if tot <= lim:
			continue
		var ordine_tolti := ["fenicia", "egitto"] if Dati.terra(a) else ["egitto", "fenicia"]
		for c in ordine_tolti:
			while tot > lim and n(a, c) > 0:
				st["area"][a][c] = n(a, c) - 1
				if st["area"][a][c] == 0:
					st["area"][a].erase(c)
				if not st["civ"][c].get("eliminata_oro", false):
					st["civ"][c]["riserva"] += 1
				tot -= 1
		if st["area"].has(a) and st["area"][a].is_empty():
			st["area"].erase(a)
		log_ev("log_limite_persiano", [a])

## Eliminazione per l'Oro (regola speciale 9) e vittorie automatiche
func _eliminazioni_oro() -> void:
	# l'Accademia se ne va se Micene perde l'Oro mentre è senza dischi
	var G: Dictionary = st["civ"].get("micene", {})
	if not G.is_empty() and G["invest"].has("91") and int(G["invest"]["91"]) <= 0 and not _oro_con("micene").has("mycenae"):
		G["invest"].erase("91")
		scarta(91)
	for c in ["egitto", "fenicia"]:
		if not st["civ"].has(c) or not st["civ"][c]["attiva"]:
			continue
		if _oro_con(c).is_empty():
			var C: Dictionary = st["civ"][c]
			C["attiva"] = false
			C["eliminata_oro"] = true
			for id in C["mano"]:
				st["scarti"].append(id)
			C["mano"] = []
			C["tesoro"] = 0
			C["riserva"] = 0
			C["pronti"] = 0
			log_ev("log_eliminata_oro", [c])
	var persiani_vivi := false
	for c in ["egitto", "fenicia"]:
		if st["civ"].has(c) and not _oro_con(c).is_empty():
			persiani_vivi = true
	if not persiani_vivi:
		st["vincitore_squadra"] = "micene"
		st["fine_motivo"] = "oro_persiano"
		_classifica_finale()
	elif _oro_con("micene").is_empty():
		st["vincitore_squadra"] = "egitto"
		st["fine_motivo"] = "oro_greco"
		_classifica_finale()

## Fine di Greci e Persiani dopo l'ultimo turno dell'Epoca III: 10 PV per Micene, 5 per Tessaglia, Laconia e Siracusa
func _bonus_finali_greci() -> void:
	st["bonus_greci"] = true
	if not st["civ"].has("micene"):
		return
	var con := _oro_con("micene")
	if con.has("mycenae"):
		pv("micene", 10)
	for a in ["thessaly", "laconia", "syracuse"]:
		if con.has(a):
			pv("micene", 5)

# =====================================================================================
# DIAGNOSTICA E INVARIANTI
# =====================================================================================

func invarianti() -> Array:
	var errori := []
	var dischi: int = 100 if st["scenario"].get("doppi_dischi", false) else 50
	for c in st["civ"]:
		var C: Dictionary = st["civ"][c]
		if C.get("eliminata_oro", false):
			continue
		var dischi_c: int = int(st["scenario"].get("dischi_civ", {}).get(c, dischi))
		var segnalini := 2
		if _regole("caduta_roma") and (c == "roma" or c == "troia"):
			segnalini = 1 + (1 if st.get("primo_tolto", {}).get(c, false) else 0)
		var t: int = C["riserva"] + C["pronti"] + dischi_mappa(c) + segnalini
		for idc in st.get("dischi_su_carte", {}):
			if st["dischi_su_carte"][idc] == c:
				t += 1
		for k in C["invest"]:
			t += int(C["invest"][k])
		for w in st["merav"]:
			if st["merav"][w]["civ"] == c and st["merav"][w]["stato"] == "costruita":
				t += int(st["merav"][w]["dischi"])
		if t != dischi_c:
			errori.append("dischi %s: %d invece di %d" % [c, t, dischi_c])
		if C["riserva"] < 0 or C["tesoro"] < 0 or C["pv"] < 0:
			errori.append("valori negativi %s" % c)
	var nb := 0
	for a in st["area"]:
		nb += n(a, FAZ_BARB)
		for f in st["area"][a]:
			if int(st["area"][a][f]) <= 0:
				errori.append("conteggio nullo in %s" % a)
			if Dati.profondo(a) and int(st["area"][a][f]) > 1:
				errori.append("mare profondo oltre il limite %s" % a)
		if bloccata(a):
			errori.append("dischi in area bloccata %s" % a)
	if nb + st["neri"] != 50:
		errori.append("dischi barbari %d" % (nb + st["neri"]))
	# ogni carta in una sola zona
	var viste := {}
	var zone := [st["mazzo"], st["scarti"], st["accantonate"], st["rimosse"]]
	for c in st["civ"]:
		zone.append(st["civ"][c]["mano"])
		var inv := []
		for k in st["civ"][c]["invest"]:
			inv.append(int(k))
		zone.append(inv)
	for z in zone:
		for id in z:
			if viste.has(int(id)):
				errori.append("carta duplicata %d" % id)
			viste[int(id)] = true
	return errori


# =====================================================================================
# CIVILTÀ AUTOMATICHE (BOT, Playbook p.20-25 e «NPC Hostility» p.55)
# =====================================================================================

func e_npc(c: String) -> bool:
	return st["civ"].has(c) and st["civ"][c].get("npc", false)

func ci_sono_npc() -> bool:
	for c in st["civ"]:
		if e_npc(c) and st["civ"][c]["attiva"]:
			return true
	return false

func nemici_di(c: String) -> Array:
	return st["civ"][c].get("nemici", []) if st["civ"].has(c) else []

func segna_nemico(npc: String, x: String, silenzioso_ := false) -> void:
	if not e_npc(npc) or x == npc or x == FAZ_BARB or not st["civ"].has(x):
		return
	# gli invasori della Caduta di Roma non sono mai nemici fra loro
	if e_invasore(npc) and e_invasore(x):
		return
	var l: Array = st["civ"][npc]["nemici"]
	if not l.has(x):
		l.append(x)
		if not silenzioso_:
			log_ev("log_npc_nemico", [npc, x])

func togli_nemico(npc: String, x: String) -> void:
	var l: Array = st["civ"][npc]["nemici"]
	if l.has(x):
		l.erase(x)
		if st["civ"][npc]["primario"] == x:
			st["civ"][npc]["primario"] = ""
		log_ev("log_npc_pace", [npc, x])

## Una carta giocata da un'altra civiltà fa perdere qualcosa a un BOT: ne diventa nemica
func danno_npc(vittima: String) -> void:
	var autore: String = st.get("autore", "")
	if autore == "" or autore == vittima or not e_npc(vittima):
		return
	segna_nemico(vittima, autore)
	var d: Array = st["civ"][vittima]["danni_turno"]
	if not d.has(autore):
		d.append(autore)

## Nemico primario (Playbook p.21): scelto all'inizio di Crescita, Carte o Competizione e valido fino a fine turno
func primario(c: String) -> String:
	var C: Dictionary = st["civ"][c]
	var l: Array = []
	for x in C["nemici"]:
		if st["civ"].has(x) and st["civ"][x]["attiva"]:
			l.append(x)
	if l.is_empty():
		return ""
	if l.size() == 1:
		return l[0]
	if C["primario"] != "" and l.has(C["primario"]):
		return C["primario"]
	var casa: String = casa_di(c)
	var mie_merav := []
	for w in st["merav"]:
		if st["merav"][w]["civ"] == c and st["merav"][w]["area"] != "":
			mie_merav.append(st["merav"][w]["area"])
	var mie_citta := citta_di(c)
	var criteri := [
		func(x): return n(casa, x) if casa != "" else 0,
		func(x):
			var t := 0
			for a in mie_merav:
				t += n(a, x)
			return t,
		func(x):
			var t := 0
			for a in mie_citta:
				t += n(a, x)
			return t,
		func(x):
			var t := 0
			for a in (Dati.adiacenti(casa) if casa != "" else []):
				t += n(a, x)
			return t,
		func(x): return int(st["civ"][x]["pv"]),
		func(x): return n_citta(x),
		func(x): return dischi_mappa(x),
	]
	var rimasti := l.duplicate()
	for cr in criteri:
		var mx := -1
		var migliori := []
		for x in rimasti:
			var val: int = cr.call(x)
			if val > mx:
				mx = val
				migliori = [x]
			elif val == mx:
				migliori.append(x)
		rimasti = migliori
		if rimasti.size() == 1:
			break
	C["primario"] = rimasti[casuale(rimasti.size())] if rimasti.size() > 1 else rimasti[0]
	return C["primario"]

## Estrazione dalla «Civilization Pool» (6 dischi bianchi, 4 neri): pesca k dischi senza rimpiazzo
func estrai_pool(k: int) -> Dictionary:
	var pool := ["b", "b", "b", "b", "b", "b", "n", "n", "n", "n"]
	mescola(pool)
	var r := {"bianco": false, "nero": false}
	for i in clamp(k, 0, 10):
		if pool[i] == "b":
			r["bianco"] = true
		else:
			r["nero"] = true
	return r

func _vicini(c: String, x: String) -> bool:
	## un disco di c dentro o accanto a un'area occupata da x
	for a in aree_di(x):
		if n(a, c) > 0:
			return true
		for b in Dati.adiacenti(a):
			if n(b, c) > 0:
				return true
	return false

func _presso_casa(x: String, npc: String) -> bool:
	var casa: String = casa_di(npc)
	if casa == "":
		return false
	if n(casa, x) > 0:
		return true
	for b in Dati.adiacenti(casa):
		if n(b, x) > 0:
			return true
	return false

func _p_ostilita_npc(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			# 1. offerte di pace dei giocatori ai BOT nemici
			v["offerte"] = []
			for x in st["ordine"]:
				if e_npc(x) or not st["civ"][x]["attiva"]:
					continue
				for g in st["ordine"]:
					if e_npc(g) and st["civ"][g]["attiva"] and nemici_di(g).has(x):
						v["offerte"].append([x, g])
			v["i"] = 0
			v["pace_fatta"] = []
			f["pc"] = 1
		1:
			if v["i"] >= v["offerte"].size():
				f["pc"] = 3
				return
			var x: String = v["offerte"][v["i"]][0]
			var g: String = v["offerte"][v["i"]][1]
			var opz := ["no", "senza_dono"]
			if int(st["civ"][x]["tesoro"]) > 0:
				opz.append("dono_talento")
			if st["civ"][x]["mano"].size() > 0:
				opz.append("dono_carta")
			f["pc"] = 2
			chiedi(x, "opzione", opz, "pace", "msg_pace_offerta", [g])
		2:
			var x: String = v["offerte"][v["i"]][0]
			var g: String = v["offerte"][v["i"]][1]
			v["i"] += 1
			f["pc"] = 1
			var sc: String = v["pace"]
			if sc == "no":
				return
			var k := 0
			if sc == "dono_talento":
				guadagna(x, -1)
				guadagna(g, 1)
				k += 1
			elif sc == "dono_carta":
				var id: int = st["civ"][x]["mano"].pop_back()
				st["civ"][g]["mano"].append(id)
				k += 1
			if not _vicini(g, x):
				k += 1
			if int(st["civ"][g]["pv"]) > int(st["civ"][x]["pv"]):
				k += 1
			if n_citta(g) > n_citta(x):
				k += 1
			if primario(g) == x and _giocatori_umani() >= 2:
				k -= 1
			if estrai_pool(k)["bianco"]:
				togli_nemico(g, x)
				v["pace_fatta"].append(g)
			else:
				log_ev("log_npc_rifiuta", [g, x])
		3:
			# 2. dichiarazioni di guerra dei BOT verso i giocatori (dal BOT con più PV)
			var npcs := []
			for g in st["ordine"]:
				if e_npc(g) and st["civ"][g]["attiva"] and not v["pace_fatta"].has(g):
					npcs.append(g)
			npcs.sort_custom(func(p, q): return int(st["civ"][p]["pv"]) > int(st["civ"][q]["pv"]))
			for g in npcs:
				for x in st["ordine"]:
					if e_npc(x) or not st["civ"][x]["attiva"] or nemici_di(g).has(x):
						continue
					var k := 0
					if _vicini(g, x):
						k += 1
					if _presso_casa(x, g):
						k += 1
					if int(st["civ"][x]["pv"]) > int(st["civ"][g]["pv"]):
						k += 1
					if n_citta(x) > n_citta(g):
						k += 1
					if st["civ"][g]["danni_turno"].has(x):
						k += 1
					if g == "minosse":
						for a in aree_di(g):
							if Dati.mare(a) and n(a, x) > 0:
								k += 1
								break
					if estrai_pool(min(k, 5))["nero"]:
						segna_nemico(g, x)
						# chi diventa nemico di un giocatore non è più nemico degli altri BOT
						for h in st["civ"]:
							if e_npc(h) and h != g:
								togli_nemico(g, h)
								togli_nemico(h, g)
			# 3. pace fra i BOT
			for g in st["ordine"]:
				if not e_npc(g):
					continue
				for h in nemici_di(g).duplicate():
					if not e_npc(h):
						continue
					var k := 0
					if not _vicini(g, h):
						k += 1
					if int(st["civ"][g]["pv"]) > int(st["civ"][h]["pv"]):
						k += 1
					if n_citta(g) > n_citta(h):
						k += 1
					if estrai_pool(k)["bianco"]:
						togli_nemico(g, h)
			# 4. guerra fra i BOT: solo quelli senza nemici e senza pace fatta in questo turno
			var liberi := []
			for g in st["ordine"]:
				if e_npc(g) and st["civ"][g]["attiva"] and nemici_di(g).is_empty() and not v["pace_fatta"].has(g):
					liberi.append(g)
			for g in liberi:
				var altri := liberi.duplicate()
				altri.erase(g)
				altri.sort_custom(func(p, q): return int(st["civ"][p]["pv"]) < int(st["civ"][q]["pv"]))
				for h in altri:
					if not nemici_di(g).is_empty():
						break
					var k := 0
					if _vicini(g, h):
						k += 1
					if _presso_casa(h, g):
						k += 1
					if int(st["civ"][h]["pv"]) > int(st["civ"][g]["pv"]):
						k += 1
					if n_citta(h) > n_citta(g):
						k += 1
					if st["civ"][g]["danni_turno"].has(h):
						k += 1
					if estrai_pool(min(k, 5))["nero"]:
						segna_nemico(g, h)
			fine_proc(f)

func _giocatori_umani() -> int:
	var k := 0
	for c in st["civ"]:
		if not e_npc(c) and st["civ"][c]["attiva"]:
			k += 1
	return k


# =====================================================================================
# SCENARI DEL SOLITARIO: ORO, INVASORI, LA CADUTA DI ROMA II (Playbook p.23, 26-31)
# =====================================================================================

func _regole(nome: String) -> bool:
	return str(st.get("scenario", {}).get("regole", "")) == nome

func e_invasore(c: String) -> bool:
	return st.get("scenario", {}).get("invasori", []).has(c)

## Area d'origine della civiltà ("" per gli invasori, che non ne hanno)
func casa_di(c: String) -> String:
	if st.get("scenario", {}).get("senza_casa", []).has(c):
		return ""
	return Dati.CASA.get(c, "")

## Primo disco degli invasori: i Visigoti in Aquitania o Gallia, i Persiani in una delle cinque terre orientali (p.29)
func _ingresso_invasore(c: String) -> String:
	var fisso: String = str(st.get("scenario", {}).get("ingresso_invasori", {}).get(c, ""))
	if fisso != "":
		return fisso
	var id := pesca_una()
	if id == 0:
		id = casuale(103) + 1
	if not carta_evento(id):
		st["mazzo"].append(id)
		mescola(st["mazzo"])
	else:
		scarta(id)
	if c == "gallia":
		return "aquitania" if id % 2 == 1 else "gaul"
	var prima := int(str(id)[0])
	if prima <= 2:
		return "carchemish"
	if prima <= 4:
		return "hamath"
	if prima <= 6:
		return "palmyra"
	if prima <= 8:
		return "canaan"
	return "petra"

## Protezione dell'Oro: una carta (non Competizione) toglie al più 1 disco del proprietario e mai l'ultimo;
## nella Caduta di Roma II, con entrambi gli Ori in Roma o Troia, nessuna carta (nemmeno il Traditore) toglie dischi
func _limite_oro(a: String, f: String, k: int) -> int:
	var oro: Dictionary = st.get("oro", {})
	if not oro.has(a) or oro[a]["civ"] != f or str(st.get("autore", "")) == "":
		return k
	var comp: bool = st.get("autore_comp", false)
	var traditore: bool = int(st.get("carta_corrente", 0)) == 45
	if _regole("caduta_roma") and (a == "rome" or a == "troy") and int(oro[a]["n"]) >= 2 and (not comp or traditore):
		return 0
	if comp:
		return k
	var chiave := "%s|%s" % [a, str(st.get("carta_corrente", 0))]
	var gia: Dictionary = st.get("oro_tolti", {})
	if gia.has(chiave):
		return 0
	var possibili: int = min(k, 1, n(a, f) - 1)
	if possibili > 0:
		gia[chiave] = true
		st["oro_tolti"] = gia
	return max(0, possibili)

## Saccheggio dell'Oro a fine Competizione: chi lo Controlla, se BOT o Barbari, lo porta via (BOT: 4 PV e 1 talento)
func saccheggio_oro() -> void:
	var oro: Dictionary = st.get("oro", {})
	for a in oro.keys():
		if int(oro[a]["n"]) <= 0:
			continue
		var ctrl := controllore(a)
		if ctrl == "" or ctrl == oro[a]["civ"] or capo_di(str(oro[a]["civ"])) == ctrl:
			continue   # nessuno saccheggia l'Oro di un proprio alleato
		if ctrl == FAZ_BARB or e_npc(ctrl) or e_invasore(ctrl):
			oro[a]["n"] = int(oro[a]["n"]) - 1
			log_ev("log_oro_saccheggiato", [ctrl, a])
			if ctrl != FAZ_BARB:
				pv(ctrl, 4)
				guadagna(ctrl, 1)
			if _regole("annibale") and oro[a]["civ"] == "fenicia" and (ctrl == "roma" or ctrl == FAZ_BARB):
				_siracusa_esce()
			if (_regole("alessandro") or _regole("dario")) and oro[a]["civ"] == "micene" and not st["fine"]:
				var idr := pesca_una()
				if idr != 0:
					log_ev("log_ritorno_alessandro", [idr])
					if not carta_evento(idr):
						st["mazzo"].append(idr)
						mescola(st["mazzo"])
					if idr % 2 == 1:
						st["vincitore_squadra"] = "egitto"
						st["fine_motivo"] = "ritorno_alessandro"
						_classifica_finale()

## Punti della Caduta di Roma II al conteggio dei PV (regola speciale 5)
func punti_caduta_roma(c: String) -> int:
	var k := 0
	var mezzi := 0
	for a in citta_di(c):
		if a == "rome" or a == "troy" or st.get("oro", {}).has(a) and int(st["oro"][a]["n"]) > 0:
			k += 1
		else:
			mezzi += 1
	if c == "roma" or c == "troia":
		for capitale in ["rome", "troy"]:
			if n(capitale, c) > 0:
				k += 1
				if st.get("oro", {}).has(capitale):
					k += int(st["oro"][capitale]["n"])
	# mezzo punto per le altre Città: i mezzi punti si accumulano da un turno all'altro
	var resto: int = int(st.get("mezzi_pv", {}).get(c, 0)) + mezzi
	k += resto / 2
	if not st.has("mezzi_pv"):
		st["mezzi_pv"] = {}
	st["mezzi_pv"][c] = resto % 2
	return k

func _fine_caduta_roma() -> void:
	for capitale in ["rome", "troy"]:
		var ctrl := controllore(capitale)
		if ctrl != "" and ctrl != FAZ_BARB and st["civ"].has(ctrl):
			pv(ctrl, 5)
	# l'ultima riga del grafico riporta i punti finali (con il bonus di Roma e Troia)
	var righe: Array = st["statistiche"]["pv_per_turno"]
	if righe.size() > 0 and int(righe[-1]["t"]) == st["turno"]:
		righe.pop_back()
	_registra_pv()
	st["fine_motivo"] = "fine_scenario"
	_classifica_finale()

## Totali delle squadre (versione I: i due Imperi contro i due Invasori)
func risultato_squadre() -> Array:
	var r := []
	for sq in st.get("scenario", {}).get("squadre", []):
		var t := 0
		for c in sq:
			if st["civ"].has(c):
				t += int(st["civ"][c]["pv"])
		if st["scenario"].get("media_squadre", false) and sq.size() > 1:
			r.append({"civ": sq, "pv": float(t) / sq.size()})   # metà della somma delle due fazioni (anche ,5)
			continue
		r.append({"civ": sq, "pv": float(t)})
	var pref: String = st.get("scenario", {}).get("pareggio_squadra", "")
	var vinc: String = st.get("vincitore_squadra", "")
	r.sort_custom(func(p, q):
		if vinc != "" and (p["civ"].has(vinc) != q["civ"].has(vinc)):
			return p["civ"].has(vinc)
		if p["pv"] != q["pv"]:
			return p["pv"] > q["pv"]
		return pref != "" and p["civ"].has(pref) and not q["civ"].has(pref))
	return r

## Ordine delle competizioni negli scenari storici giocati con i BOT (Playbook p.22)
func categoria_solitario(a: String) -> int:
	var bot := []
	var giocatori := []
	for c in st["civ"]:
		if e_npc(c):
			bot.append(c)
		else:
			giocatori.append(c)
	var oro: Dictionary = st.get("oro", {})
	for c in bot:
		if casa_di(c) == a:
			return 1
	for c in bot:
		if oro.has(a) and oro[a]["civ"] == c or e_citta(a, c):
			return 2
	for c in giocatori:
		if casa_di(c) == a:
			return 3
	for c in giocatori:
		if oro.has(a) and oro[a]["civ"] == c or e_citta(a, c):
			return 4
	for c in giocatori:
		var casa := casa_di(c)
		if casa != "" and Dati.adiacente(a, casa):
			return 5
	for c in giocatori:
		for b in Dati.adiacenti(a):
			if oro.has(b) and oro[b]["civ"] == c or e_citta(b, c):
				return 6
	return 7
