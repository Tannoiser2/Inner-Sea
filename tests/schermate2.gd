## Schermate rapide: tutorial, regolamento e tavolo a una risoluzione data (per i controlli a più risoluzioni).
## xvfb-run -s "-screen 0 2048x1536x24" godot --path . --rendering-driver opengl3 -s tests/schermate2.gd -- dim=1024x768 uscita=/tmp/s2 prefisso=ipad_
extends SceneTree

var uscita := "/tmp/s2"
var prefisso := ""
var main: Control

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
	DisplayServer.window_set_size(dim)
	root.size = dim
	main = load("res://scenes/avvio.tscn").instantiate()
	root.add_child(main)
	_sequenza.call_deferred()

func foto(nome: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s%s.png" % [uscita, prefisso, nome])
	print("foto ", nome)

func _sequenza() -> void:
	await create_timer(0.5).timeout
	main.mostra_menu()
	await create_timer(0.3).timeout
	await foto("menu")
	main.mostra_preparazione()
	await create_timer(0.3).timeout
	await foto("preparazione")
	main.avvia_partita(Tutorial.cfg(), {"tutorial": true})
	await create_timer(1.5).timeout
	await foto("tutorial")
	var t = main.corrente
	t.tutorial._nascondi()
	t.tutorial.visible = false
	var ia := IA.new("facile", "bilanciata", 3)
	var giri := 0
	while giri < 600 and not (t.m.in_attesa() and t.m.st["attesa"]["msg"] == "msg_turno_carte" and t.tipo_posto(t.posto_di(t.m.st["attesa"]["chi"])) == "umano"):
		giri += 1
		t.tutorial.visible = false
		t.pausa = false
		if t.m.in_attesa() and t.tipo_posto(t.posto_di(t.m.st["attesa"]["chi"])) == "umano":
			t._applica(ia.decidi(t.m), int(t.m.st["attesa"]["id"]))
		await process_frame
	t.tutorial.visible = false
	t.id_mostrato = -1
	t._decisione()
	await create_timer(0.8).timeout
	await foto("tavolo_carte")
	main.mostra_regolamento("competizione")
	await create_timer(0.4).timeout
	await foto("regolamento")
	quit()
