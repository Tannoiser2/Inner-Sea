## Schermate di controllo: avvia il gioco vero e fotografa menu, preparazione, tavolo, finestre, fine partita.
## xvfb-run -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 -s tests/schermate.gd -- dim=1920x1080 uscita=/tmp/schermate
extends SceneTree

var uscita := "/tmp/schermate"
var main: Control
var passo := 0
var attesa := 0.0
var prefisso := ""

func _initialize() -> void:
	var dim := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("uscita="):
			uscita = a.substr(7)
		elif a.begins_with("dim="):
			var p := a.substr(4).split("x")
			dim = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("prefisso="):
			prefisso = a.substr(9)
	DirAccess.make_dir_recursive_absolute(uscita)
	root.size = dim
	DisplayServer.window_set_size(dim)
	main = load("res://scenes/avvio.tscn").instantiate()
	root.add_child(main)

func foto(nome: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s%s.png" % [uscita, prefisso, nome])
	print("foto ", nome)

func aspetta(s: float) -> void:
	await create_timer(s).timeout

func _process(_d: float) -> bool:
	if passo == 0:
		passo = 1
		_sequenza()
	return false

func _sequenza() -> void:
	await aspetta(1.5)
	await foto("01_avvio")
	await aspetta(3.5)
	await foto("02_menu")
	main.corrente._opzioni()
	await foto("03_opzioni")
	main.mostra_preparazione()
	await aspetta(0.5)
	await foto("04_preparazione")
	# partita a 4 con un umano: il tavolo nella Fase di Crescita
	main.impostazioni["velocita"] = 3
	var cfg := {"scenario": "base_4", "seme": 11, "giocatori": [
		{"nome": "Stefano", "tipo": "umano", "colore": "rosso", "civ": "egitto", "livello": "normale", "personalita": "bilanciata"},
		{"nome": "Ottavia", "tipo": "ia", "colore": "verde", "livello": "facile", "personalita": "aggressiva"},
		{"nome": "Annibale", "tipo": "ia", "colore": "blu", "livello": "facile", "personalita": "economica"},
		{"nome": "Vercingetorige", "tipo": "ia", "colore": "giallo", "livello": "facile", "personalita": "difensiva"}]}
	main.avvia_partita(cfg)
	await aspetta(2.0)
	await foto("05_tavolo_inizio")
	var t = main.corrente
	# l'umano gioca da solo con l'IA al suo posto fino alla Fase delle carte
	var ia := IA.new("facile", "bilanciata", 5)
	var giri := 0
	while giri < 400 and not (t.m.in_attesa() and t.m.st["attesa"]["msg"] == "msg_turno_carte" and t.tipo_posto(t.posto_di(t.m.st["attesa"]["chi"])) == "umano"):
		giri += 1
		if t.m.in_attesa() and t.tipo_posto(t.posto_di(t.m.st["attesa"]["chi"])) == "umano":
			if t.m.st["attesa"]["msg"] == "msg_schiera" and giri > 3 and not FileAccess.file_exists(uscita + "/" + prefisso + "06_schieramento.png"):
				await foto("06_schieramento")
			t._applica(ia.decidi(t.m), int(t.m.st["attesa"]["id"]))
		await process_frame
	await aspetta(1.0)
	await foto("07_carte")
	t._mostra_meraviglie()
	await foto("08_meraviglie")
	t.chiudi_finestre()
	t._mostra_civ("egitto")
	await foto("09_civilta")
	t.chiudi_finestre()
	t._ingrandisci(t.m.st["civ"]["egitto"]["mano"][0], false)
	await foto("10_carta_grande")
	t.chiudi_finestre()
	t._apri_registro()
	await foto("11_registro")
	t._apri_registro()
	# il resto della partita con le IA al posto dell'umano
	giri = 0
	while not t.m.st["fine"] and giri < 60000:
		giri += 1
		if t.m.in_attesa() and t.tipo_posto(t.posto_di(t.m.st["attesa"]["chi"])) == "umano":
			var msg: String = t.m.st["attesa"]["msg"]
			if msg == "msg_comp_carte" and not FileAccess.file_exists(uscita + "/" + prefisso + "12_competizione.png"):
				t.id_mostrato = -1
				t._decisione()
				await foto("12_competizione")
			if msg == "msg_perdita" and not FileAccess.file_exists(uscita + "/" + prefisso + "13_perdita.png"):
				t.id_mostrato = -1
				t._decisione()
				await foto("13_perdita")
			if msg == "msg_paga_merav" and not FileAccess.file_exists(uscita + "/" + prefisso + "14_meraviglia.png"):
				t.id_mostrato = -1
				t._decisione()
				await foto("14_meraviglia")
			t._applica(ia.decidi(t.m), int(t.m.st["attesa"]["id"]))
		await process_frame
	await aspetta(1.5)
	await foto("15_fine")
	main.mostra_enciclopedia()
	await aspetta(0.3)
	await foto("16_enciclopedia")
	main.get_child(main.get_child_count() - 1).queue_free()
	main.mostra_regolamento()
	await aspetta(0.3)
	await foto("17_regolamento")
	quit()
