## Fine della partita: classifica con gli spareggi, andamento dei punti turno per turno, replay e log.
class_name Fine
extends Control

var tav

func _init(t) -> void:
	tav = t

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.06, 0.09, 0.82)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.ORO, 4, 12, 20, 28))
	p.set_anchors_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(minf(1500.0, get_viewport_rect().size.x - 40.0), 0)
	add_child(p)
	Tema.adatta(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var st: Dictionary = tav.m.st
	var cl: Array = st["classifica"]
	var vincitore: String = str(cl[0]["civ"]) if cl.size() > 0 else ""
	var sq0: Array = tav.m.risultato_squadre()
	var testo_t: String = tr("fine_vince") % [Testi.civ(vincitore), tav.nome_posto(int(st["civ"][vincitore]["posto"]))] if vincitore != "" else tr("tav_fine")
	if sq0.size() >= 2:
		# vince la squadra (o il giocatore) con più punti: si mostra il nome del giocatore che la guida
		var c0: String = str(sq0[0]["civ"][0])
		testo_t = tr("fine_vince_squadra") % tav.nome_posto(int(st["civ"][c0]["posto"]))
	var t := Tema.titolo(testo_t, 44, Tema.TERRACOTTA)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	v.add_child(h)
	var tab := GridContainer.new()
	tab.columns = 6
	tab.add_theme_constant_override("h_separation", 22)
	tab.add_theme_constant_override("v_separation", 8)
	h.add_child(tab)
	for k in ["fine_pos", "", "fine_civ", "pv", "fine_citta", "fine_merav"]:
		tab.add_child(Tema.etichetta(tr(k) if k != "" else "", 18, Tema.BRONZO, true))
	for i in cl.size():
		var c: String = cl[i]["civ"]
		var C: Dictionary = st["civ"][c]
		tab.add_child(Tema.etichetta(str(i + 1) + ".", 26, Tema.INCHIOSTRO, true))
		var em := TextureRect.new()
		em.texture = Tema.emblema(c)
		em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		em.custom_minimum_size = Vector2(48, 48)
		tab.add_child(em)
		tab.add_child(Tema.etichetta("%s\n%s" % [Testi.civ(c), tav.nome_posto(int(C["posto"]))], 19, Tema.colore_civ(st, c).darkened(0.25), true))
		tab.add_child(Tema.etichetta(str(C["pv"]), 30, Tema.INCHIOSTRO, true))
		tab.add_child(Tema.etichetta(str(cl[i]["citta"]), 22, Tema.INCHIOSTRO))
		tab.add_child(Tema.etichetta(str(cl[i]["merav"]), 22, Tema.INCHIOSTRO))
	var g := Grafico.new()
	g.st = st
	g.custom_minimum_size = Vector2(760, 380)
	h.add_child(g)
	var squadre: Array = tav.m.risultato_squadre()
	if squadre.size() >= 2:
		var parti_sq := []
		for sq in squadre:
			var nomi_c := []
			for c in sq["civ"]:
				nomi_c.append(Testi.civ(c))
			var pvs: String = str(int(sq["pv"])) if is_equal_approx(fmod(float(sq["pv"]), 1.0), 0.0) else ("%d,5" % int(sq["pv"]))
			parti_sq.append("%s %s PV" % [" e ".join(nomi_c), pvs])
		var ts := Tema.titolo(tr("fine_squadre_elenco") % "  ·  ".join(parti_sq), 26, Tema.INCHIOSTRO)
		ts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ts.custom_minimum_size.x = 600
		v.add_child(ts)
		v.move_child(ts, 1)
	var motivo := Tema.etichetta(tr("fine_motivo_" + str(st.get("fine_motivo", ""))) if str(st.get("fine_motivo", "")) != "" else "", 17, Tema.BRONZO)
	v.add_child(motivo)
	var b := HBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override("separation", 14)
	v.add_child(b)
	for x in [["fine_replay", func(): tav.avvia_replay()], ["tav_scarica_log", func(): tav._scarica_log()],
			["fine_guarda", func(): queue_free_e_libera()], ["fine_nuova", func(): tav.regia.mostra_preparazione()], ["fine_menu", func(): tav.regia.mostra_menu()]]:
		var bt := Tema.pulsante(tr(x[0]), 22)
		bt.pressed.connect(x[1])
		b.add_child(bt)

func queue_free_e_libera() -> void:
	tav.chiudi_finestre()

## Andamento dei punti vittoria
class Grafico extends Control:
	var st: Dictionary
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35))
		var righe: Array = st["statistiche"]["pv_per_turno"]
		if righe.size() < 2:
			return
		var mx := 10
		for r in righe:
			for c in r["pv"]:
				mx = max(mx, int(r["pv"][c]))
		var area := Rect2(Vector2(46, 20), size - Vector2(46 + 100, 40))
		var f := Tema.testo
		for k in 5:
			var y := area.end.y - area.size.y * k / 4.0
			draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(0, 0, 0, 0.12))
			draw_string(f, Vector2(4, y + 5), str(int(mx * k / 4.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.INCHIOSTRO)
		var epoca_prec := -1
		for i in righe.size():
			if int(righe[i]["e"]) != epoca_prec:
				epoca_prec = int(righe[i]["e"])
				var x := area.position.x + area.size.x * i / float(righe.size() - 1)
				draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(0.6, 0.4, 0.2, 0.35), 2)
				draw_string(Tema.titoli, Vector2(x + 4, area.position.y + 14), tr("epoca_n") % str(epoca_prec), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.BRONZO)
		var etichette := []
		for c in st["civ"]:
			var pts := PackedVector2Array()
			for i in righe.size():
				var val := int(righe[i]["pv"].get(c, 0))
				pts.append(Vector2(area.position.x + area.size.x * i / float(righe.size() - 1), area.end.y - area.size.y * val / float(mx)))
			draw_polyline(pts, Tema.colore_civ(st, c), 4.0, true)
			etichette.append([pts[-1].y, c])
		# nomi in fondo alle linee, distanziati per non sovrapporsi
		etichette.sort_custom(func(p, q): return p[0] < q[0])
		var ultimo := -999.0
		for e in etichette:
			var y: float = max(float(e[0]), ultimo + 18.0)
			ultimo = y
			draw_string(Tema.testo_bold, Vector2(area.end.x + 4, y + 5), Testi.civ(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Tema.colore_civ(st, e[1]).darkened(0.2))
