## Simulatore di partite fra IA (senza grafica): usato dai test, dal bilanciamento e dalla modalità spettatore veloce.
class_name Simulatore
extends RefCounted

static func cfg_ia(scenario: String, n: int, livelli: Array, seme: int) -> Dictionary:
	var giocatori := []
	for i in n:
		giocatori.append({"nome": "IA %d" % (i + 1), "tipo": "bot" if livelli[i % livelli.size()] == "bot" else "ia", "livello": livelli[i % livelli.size()],
			"personalita": IA.PERSONALITA[i % IA.PERSONALITA.size()], "colore": Dati.COLORI[i]})
	# scenari con civiltà e colori stabiliti dal Playbook
	var sc: Dictionary = Scenari.ELENCO.get(scenario, {})
	if sc.has("posti") and sc.has("colori"):
		for i in min(n, sc["posti"].size()):
			var c: String = sc["posti"][i][0]
			if sc["colori"].has(c):
				giocatori[i]["colore"] = sc["colori"][c]
	return {"scenario": scenario, "giocatori": giocatori, "seme": seme}

## Gioca una partita completa. Ritorna un riassunto.
static func partita(cfg: Dictionary, controlla := true, limite_decisioni := 60000) -> Dictionary:
	var m := Motore.new()
	m.silenzioso = not controlla
	var t0 := Time.get_ticks_msec()
	m.nuova_partita(cfg)
	var ias := {}
	var errori := []
	var decisioni := 0
	var illegali := 0
	var fase_prec := ""
	while not m.st["fine"] and m.in_attesa():
		decisioni += 1
		if decisioni > limite_decisioni:
			errori.append("troppe decisioni (stallo?)")
			break
		var a: Dictionary = m.st["attesa"]
		var posto := _posto_di(m, a["chi"])
		if not ias.has(posto):
			var g: Dictionary = cfg["giocatori"][posto]
			if g.get("tipo", "ia") == "bot":
				ias[posto] = Npc.new(int(cfg["seme"]) * 31 + posto)
			else:
				ias[posto] = IA.new(g.get("livello", "normale"), g.get("personalita", "bilanciata"), int(cfg["seme"]) * 31 + posto)
		var r = ias[posto].decidi(m)
		var err := m.rispondi(r)
		if err != "":
			illegali += 1
			errori.append("risposta illegale %s a %s (%s)" % [str(r), a["msg"], err])
			# risposta di riserva per non bloccare la partita
			var r2 = _riserva(a)
			if m.rispondi(r2) != "":
				errori.append("bloccata su %s" % a["msg"])
				break
		if controlla and m.st["fase"] != fase_prec:
			fase_prec = m.st["fase"]
			for e in m.invarianti():
				if not errori.has(e):
					errori.append(e)
	if not m.st["fine"] and errori.is_empty():
		errori.append("partita non conclusa: pila vuota senza fine")
	var ris := {"seme": cfg["seme"], "decisioni": decisioni, "ms": Time.get_ticks_msec() - t0, "errori": errori,
		"classifica": m.st.get("classifica", []), "epoca": m.st["epoca"], "turno": m.st["turno"], "ordine_iniziale": [],
		"motivo": m.st.get("fine_motivo", ""), "illegali": illegali}
	if m.st["statistiche"]["pv_per_turno"].size() > 0:
		ris["turni_giocati"] = m.st["statistiche"]["pv_per_turno"].size()
	ris["posti"] = {}
	for c in m.st["civ"]:
		ris["posti"][c] = m.st["civ"][c]["posto"]
	m.libera()
	return ris

static func _posto_di(m: Motore, chi: String) -> int:
	if chi.begins_with("posto:"):
		return int(chi.substr(6))
	if m.st["civ"].has(chi):
		return int(m.st["civ"][chi]["posto"])
	return 0

static func _riserva(a: Dictionary):
	match a["tipo"]:
		"perdita":
			return {"t": 0, "c": []}
		"carte":
			return a["opz"].slice(0, int(a["extra"].get("min", 0)))
		"numero":
			return int(a["extra"]["min"])
		"paga_merav":
			return {}
	return a["opz"][0] if a["opz"].size() > 0 else ""

static func serie(n: int, scenario: String, livelli: Array, seme0: int, verboso := false) -> Dictionary:
	Dati.carica()
	var sc: Dictionary = Scenari.scenario(scenario)
	var giocatori: int = sc["giocatori"][0]
	var elenco := []
	var vittorie_civ := {}
	var vittorie_posto := {}
	var vittorie_livello := {}
	var pv_tot := {}
	var errori := 0
	var durata := 0
	var turni := 0
	var pv_min := 99999
	var pv_max := 0
	for i in n:
		var cfg := cfg_ia(scenario, giocatori, livelli, seme0 + i)
		var r := partita(cfg)
		elenco.append(r)
		durata += r["ms"]
		turni += int(r.get("turni_giocati", 0))
		if not r["errori"].is_empty():
			errori += 1
			if verboso:
				print("partita %d: %s" % [seme0 + i, str(r["errori"].slice(0, 5))])
		if r["classifica"].size() > 0:
			var w: Dictionary = r["classifica"][0]
			vittorie_civ[w["civ"]] = int(vittorie_civ.get(w["civ"], 0)) + 1
			var pos: int = int(w["posto"])
			vittorie_posto[pos] = int(vittorie_posto.get(pos, 0)) + 1
			var liv: String = cfg["giocatori"][pos]["livello"]
			vittorie_livello[liv] = int(vittorie_livello.get(liv, 0)) + 1
			for x in r["classifica"]:
				pv_tot[x["civ"]] = int(pv_tot.get(x["civ"], 0)) + int(x["pv"])
				pv_min = min(pv_min, int(x["pv"]))
				pv_max = max(pv_max, int(x["pv"]))
		if verboso:
			print("partita %d: %d decisioni, %d ms, vince %s" % [seme0 + i, r["decisioni"], r["ms"], r["classifica"][0]["civ"] if r["classifica"].size() > 0 else "-"])
	var pv_medi := {}
	for c in pv_tot:
		pv_medi[c] = float(pv_tot[c]) / n
	return {"sintesi": {"partite": n, "scenario": scenario, "livelli": livelli, "errori": errori, "vittorie_civ": vittorie_civ,
		"vittorie_posto": vittorie_posto, "vittorie_livello": vittorie_livello, "pv_medi": pv_medi, "pv_min": pv_min, "pv_max": pv_max,
		"ms_medi": durata / max(1, n), "turni_medi": float(turni) / max(1, n)}, "partite": elenco}
