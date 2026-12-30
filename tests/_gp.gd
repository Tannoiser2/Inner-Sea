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
				print("ERR ", e); break
		var blu := m.dischi_mappa("fenicia") if m.st["civ"].has("fenicia") else -1
		print(seme, " ", m.st["fine_motivo"], " E", m.st["epoca"], "T", m.st["turno"], " ", m.risultato_squadre(), " blu=", blu, " egizi=", m.dischi_mappa("egitto"), " inv=", m.invarianti())
		m.libera()
	quit()
