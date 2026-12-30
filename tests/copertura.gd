## Copertura delle carte: gioca partite fra IA e conta quante volte ogni carta Fato e ogni Meraviglia entra in gioco.
## godot --headless --path . -s tests/copertura.gd -- partite=60 uscita=/tmp/copertura.json
extends SceneTree

func _init() -> void:
	var arg := {}
	for x in OS.get_cmdline_user_args():
		var p := x.split("=")
		if p.size() == 2:
			arg[p[0]] = p[1]
	var partite := int(arg.get("partite", "40"))
	var scenari := ["base_4", "base_6", "libero", "base_3", "sei_civilta", "quattro_angoli"]
	var conta := {}
	var merav := {}
	var eventi_epoca := {}
	var errori := 0
	for i in partite:
		var sc: String = scenari[i % scenari.size()]
		var n: int = Scenari.ELENCO[sc]["giocatori"][1] if sc != "libero" else 4
		var cfg := Simulatore.cfg_ia(sc, n, ["facile", "normale"], 9000 + i)
		var m := Motore.new()
		m.nuova_partita(cfg)
		var ias := {}
		var giri := 0
		while not m.st["fine"] and m.in_attesa() and giri < 60000:
			giri += 1
			var posto := Simulatore._posto_di(m, m.st["attesa"]["chi"])
			if not ias.has(posto):
				ias[posto] = IA.new(cfg["giocatori"][posto]["livello"], cfg["giocatori"][posto]["personalita"], i * 7 + posto)
			if m.rispondi(ias[posto].decidi(m)) != "":
				errori += 1
				break
		for e in m.st["registro"]:
			match str(e["k"]):
				"log_gioca", "log_evento_pescato", "log_rivela_comp":
					var id := int(e["a"][1])
					conta[id] = int(conta.get(id, 0)) + 1
				"log_nega":
					var idn := int(e["a"][1])
					conta[idn] = int(conta.get(idn, 0)) + 1
				"log_merav":
					var w := int(e["a"][1])
					merav[w] = int(merav.get(w, 0)) + 1
				"log_cambio_epoca":
					var ev := str(e["a"][1])
					eventi_epoca[ev] = int(eventi_epoca.get(ev, 0)) + 1
		print("partita %d (%s) finita: %s" % [i, sc, str(m.st["fine"])])
		m.libera()
	var mai := []
	for id in Dati.carte:
		if not conta.has(id):
			mai.append(id)
	var r := {"partite": partite, "errori": errori, "carte": conta, "meraviglie": merav, "eventi_epoca": eventi_epoca, "mai_giocate": mai}
	print(JSON.stringify({"errori": errori, "mai_giocate": mai, "meraviglie": merav, "eventi_epoca": eventi_epoca}))
	if arg.has("uscita"):
		FileAccess.open(arg["uscita"], FileAccess.WRITE).store_string(JSON.stringify(r, " "))
	quit()
