## Schermate della Caduta di Roma: preparazione con i posti fissi, tavolo all'inizio e fine partita a squadre.
extends SceneTree
var uscita := "/tmp/s3"
var main: Control
var scen := "caduta_roma_1_3a"
func _initialize() -> void:
	var dim := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scenario="):
			scen = a.substr(9)
		if a.begins_with("dim="):
			var p := a.substr(4).split("x")
			dim = Vector2i(int(p[0]), int(p[1]))
	DirAccess.make_dir_recursive_absolute(uscita)
	DisplayServer.window_set_size(dim)
	root.size = dim
	main = load("res://scenes/avvio.tscn").instantiate()
	root.add_child(main)
	_seq.call_deferred(dim)
func foto(nome: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [uscita, nome])
	print("foto ", nome)
func _seq(dim: Vector2i) -> void:
	var pre := "%s_%dx%d_" % [scen, dim.x, dim.y]
	await create_timer(0.5).timeout
	main.mostra_preparazione()
	await create_timer(0.3).timeout
	var prep = main.corrente
	prep._scegli(scen)
	await create_timer(0.3).timeout
	await foto(pre + "prep")
	var cfg := Simulatore.cfg_ia(scen, int(Scenari.ELENCO[scen]["giocatori"][1]), ["facile"], 4)
	main.avvia_partita(cfg, {})
	await create_timer(1.5).timeout
	await foto(pre + "tavolo")
	var t = main.corrente
	var ia := IA.new("facile", "bilanciata", 1)
	var g := 0
	while not t.m.st["fine"] and g < 3000:
		g += 1
		if t.m.in_attesa():
			t.m.rispondi(ia.decidi(t.m))
		else:
			break
	t._fine_partita()
	await create_timer(1.0).timeout
	await foto(pre + "fine")
	quit()
