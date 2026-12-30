extends SceneTree
func _init():
	var sc: String = OS.get_cmdline_user_args()[0]
	var liv: Array = Array(OS.get_cmdline_user_args()[1].split(","))
	for seme in [3, 4, 5, 6]:
		var cfg := Simulatore.cfg_ia(sc, 3, liv, seme)
		var m := Motore.new()
		m.nuova_partita(cfg)
		var ia := {}
		while not m.st["fine"] and m.in_attesa():
			var p := Simulatore._posto_di(m, m.st["attesa"]["chi"])
			if not ia.has(p):
				ia[p] = Npc.new(p + 1) if cfg["giocatori"][p]["tipo"] == "bot" else IA.new("facile", "bilanciata", p + 1)
			var e := m.rispondi(ia[p].decidi(m))
			if e != "":
				print("ERR ", e, m.st["attesa"]); break
		var ev := {}
		for e in m.st["registro"]:
			if e["k"] in ["log_marcia", "log_stati_minori", "log_siracusa_esce", "log_siracusa_ribelle", "log_proroga", "log_oro_saccheggiato"]:
				ev[e["k"]] = ev.get(e["k"], 0) + 1
		print(seme, " ", m.st["fine_motivo"], " E", m.st["epoca"], "T", m.st["turno"], " ", m.risultato_squadre(), " mac=", m.dischi_mappa("micene"), " ", ev, " inv=", m.invarianti())
		m.libera()
	quit()
