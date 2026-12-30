## Regolamento digitale illustrato: capitoli a sinistra, testo a destra, con le immagini dei componenti.
## Il testo sta in data/regolamento/<lingua>.txt: "# Titolo" apre un capitolo, "## " un paragrafo,
## "[img res://...]" inserisce un'immagine, "[carta N]" la carta Fato N.
class_name Regolamento
extends Control

var regia
var capitoli: Array = []          # [{id, titolo, righe}]
var elenco: VBoxContainer
var testo: RichTextLabel
var iniziale := ""

func _init(r, cap := "") -> void:
	regia = r
	iniziale = cap

func _ready() -> void:
	_carica()
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.06, 0.09, 0.94)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + k, 24)
	add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	mc.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := Tema.titolo(tr("menu_regolamento"), 36)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	var chiudi := Tema.pulsante(tr("chiudi"), 20)
	chiudi.pressed.connect(queue_free)
	h.add_child(chiudi)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 16)
	v.add_child(corpo)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = 420
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(sc)
	elenco = VBoxContainer.new()
	elenco.add_theme_constant_override("separation", 4)
	elenco.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(elenco)
	for i in capitoli.size():
		var b := Button.new()
		b.text = capitoli[i]["titolo"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size.y = 40
		b.pressed.connect(func(): _apri(i))
		elenco.add_child(b)
	var pagina := PanelContainer.new()
	pagina.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 3, 10, 10, 30))
	pagina.size_flags_horizontal = SIZE_EXPAND_FILL
	corpo.add_child(pagina)
	testo = RichTextLabel.new()
	testo.bbcode_enabled = true
	testo.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	testo.add_theme_font_override("normal_font", Tema.testo)
	testo.add_theme_font_override("bold_font", Tema.testo_bold)
	testo.add_theme_font_override("italics_font", Tema.corsivo)
	var fs := int(21 * float(regia.impostazioni.get("testo", 1.0)))
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		testo.add_theme_font_size_override(k, fs)
	testo.meta_clicked.connect(func(meta): _vai(str(meta)))
	pagina.add_child(testo)
	var inizio := 0
	for i in capitoli.size():
		if capitoli[i]["id"] == iniziale:
			inizio = i
	_apri(inizio)

func _carica() -> void:
	var lingua := "en" if TranslationServer.get_locale().begins_with("en") else "it"
	var f := "res://data/regolamento/%s.txt" % lingua
	var righe: PackedStringArray = FileAccess.get_file_as_string(f).split("\n")
	var cur: Dictionary = {}
	for r in righe:
		if r.begins_with("# "):
			var tit := r.substr(2).strip_edges()
			var id := ""
			if tit.contains("{") and tit.ends_with("}"):
				id = tit.substr(tit.find("{") + 1, tit.length() - tit.find("{") - 2)
				tit = tit.substr(0, tit.find("{")).strip_edges()
			cur = {"id": id, "titolo": tit, "righe": []}
			capitoli.append(cur)
		elif not cur.is_empty():
			cur["righe"].append(r)

func _vai(id: String) -> void:
	for i in capitoli.size():
		if capitoli[i]["id"] == id:
			_apri(i)

func _apri(i: int) -> void:
	for k in elenco.get_child_count():
		(elenco.get_child(k) as Button).button_pressed = k == i
	testo.clear()
	var c: Dictionary = capitoli[i]
	testo.push_font(Tema.titoli, 34)
	testo.push_color(Tema.TERRACOTTA)
	testo.add_text(c["titolo"] + "\n")
	testo.pop()
	testo.pop()
	for r in c["righe"]:
		var s: String = r
		if s.begins_with("## "):
			testo.push_font(Tema.titoli, 25)
			testo.push_color(Tema.BRONZO)
			testo.add_text("\n" + s.substr(3) + "\n")
			testo.pop()
			testo.pop()
		elif s.begins_with("[img ") and s.ends_with("]"):
			var p := s.substr(5, s.length() - 6).strip_edges()
			var parti := p.split(" ")
			var tex = load(parti[0]) if ResourceLoader.exists(parti[0]) else null
			if tex:
				var larg := int(parti[1]) if parti.size() > 1 else 900
				testo.add_text("\n")
				testo.add_image(tex, larg)
				testo.add_text("\n")
		elif s.begins_with("[carta ") and s.ends_with("]"):
			var ids := s.substr(7, s.length() - 8).split(",")
			testo.add_text("\n")
			for x in ids:
				var tex = load(Dati.carte[int(x)]["immagine"]) if Dati.carte.has(int(x)) else null
				if tex:
					testo.add_image(tex, 220)
					testo.add_text("  ")
			testo.add_text("\n")
		else:
			testo.append_text(s + "\n")
	testo.scroll_to_line(0)
