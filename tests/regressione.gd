## Regressione: ogni scenario, partite brevi con i tipi di posto dello scenario (BOT dove previsto, altrimenti IA Facile)
## godot --headless --path . -s tests/regressione.gd -- partite=2
extends SceneTree
func _init():
	var partite := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("partite="):
			partite = int(a.substr(8))
	var tot := 0
	var err := 0
	for id in Scenari.ELENCO:
		var sc: Dictionary = Scenari.ELENCO[id]
		var n: int = int(sc["giocatori"][1])
		var liv := []
		for i in n:
			var tipo := "facile"
			if sc.has("posti") and i < sc["posti"].size() and sc["posti"][i][1] == "bot":
				tipo = "bot"
			liv.append(tipo)
		var e_sc := 0
		for k in partite:
			var cfg := Simulatore.cfg_ia(id, n, liv, 100 + k)
			var r := Simulatore.partita(cfg)
			tot += 1
			e_sc += int(r.get("errori", []).size()) if r.get("errori", []) is Array else int(r.get("errori", 0))
			if not r.get("finita", true):
				e_sc += 1
		err += e_sc
		print("%-24s %d partite, errori %d" % [id, partite, e_sc])
	print("TOTALE ", tot, " partite, errori ", err)
	quit()
