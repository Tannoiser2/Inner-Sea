## Enciclopedia dei componenti: civiltà, carte Fato, Meraviglie e aree della mappa, con ricerca.
class_name Enciclopedia
extends Control

var regia
var corpo: Control
var cerca: LineEdit
var sezione := "civilta"

static func testo_civilta(c: String) -> String:
	return TranslationServer.translate("abil_" + c)

func _init(r) -> void:
	regia = r

func _ready() -> void:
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
	v.add_theme_constant_override("separation", 12)
	mc.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	h.add_child(Tema.titolo(tr("menu_enciclopedia"), 36))
	for s in ["civilta", "carte", "meraviglie", "aree"]:
		var b := Tema.pulsante(tr("enc_" + s), 20)
		b.pressed.connect(func():
			sezione = s
			_mostra())
		h.add_child(b)
	cerca = LineEdit.new()
	cerca.placeholder_text = tr("enc_cerca")
	cerca.custom_minimum_size.x = 320
	cerca.size_flags_horizontal = SIZE_EXPAND_FILL
	cerca.text_changed.connect(func(_t): _mostra())
	h.add_child(cerca)
	var chiudi := Tema.pulsante(tr("chiudi"), 20)
	chiudi.pressed.connect(queue_free)
	h.add_child(chiudi)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	corpo = VBoxContainer.new()
	corpo.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(corpo)
	_mostra()

func _filtro(t: String) -> bool:
	var q := cerca.text.strip_edges().to_lower()
	return q == "" or t.to_lower().contains(q)

func _mostra() -> void:
	for c in corpo.get_children():
		c.queue_free()
	match sezione:
		"civilta":
			for c in Dati.CIVILTA:
				var t := tr("civ_" + c) + "\n" + testo_civilta(c)
				if not _filtro(t):
					continue
				var p := PanelContainer.new()
				p.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 2, 8, 0, 16))
				corpo.add_child(p)
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 18)
				p.add_child(h)
				var em := TextureRect.new()
				em.texture = Tema.emblema(c)
				em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				em.custom_minimum_size = Vector2(96, 96)
				h.add_child(em)
				var vv := VBoxContainer.new()
				vv.size_flags_horizontal = SIZE_EXPAND_FILL
				h.add_child(vv)
				vv.add_child(Tema.titolo(tr("civ_" + c), 28, Tema.INCHIOSTRO))
				var l := Tema.etichetta(testo_civilta(c) + "\n" + tr("area_origine_di") % Dati.nome_area(Dati.CASA[c]), 19, Tema.INCHIOSTRO)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = 1200
				vv.add_child(l)
		"carte":
			var g := HFlowContainer.new()
			g.add_theme_constant_override("h_separation", 12)
			g.add_theme_constant_override("v_separation", 12)
			corpo.add_child(g)
			for id in Dati.carte:
				if not _filtro(Dati.nome_carta(id) + " " + Dati.testo_carta(id) + " " + str(id)):
					continue
				var k := CartaUI.new(id)
				k.custom_minimum_size = Vector2(350, 250) if k.orizzontale() else Vector2(200, 280)
				k.premuta.connect(func(x): _grande(x.id, false))
				k.ingrandisci.connect(func(x): _grande(x.id, false))
				g.add_child(k)
		"meraviglie":
			var g := HFlowContainer.new()
			g.add_theme_constant_override("h_separation", 12)
			g.add_theme_constant_override("v_separation", 12)
			corpo.add_child(g)
			for w in Dati.meraviglie:
				if not _filtro(Dati.nome_meraviglia(w)):
					continue
				var k := CartaUI.new(w, true)
				k.custom_minimum_size = Vector2(440, 310) if k.orizzontale() else Vector2(220, 310)
				k.premuta.connect(func(x): _grande(x.id, true))
				g.add_child(k)
			var nota := Tema.etichetta(tr("enc_merav_nota"), 18, Tema.PERGAMENA)
			nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			corpo.add_child(nota)
		"aree":
			var g := GridContainer.new()
			g.columns = 3
			g.add_theme_constant_override("h_separation", 30)
			corpo.add_child(g)
			var nomi := Dati.elenco_aree.duplicate()
			nomi.sort_custom(func(a, b): return Dati.nome_area(a) < Dati.nome_area(b))
			for a in nomi:
				var A: Dictionary = Dati.aree[a]
				var desc := "%s · %s" % [Dati.nome_area(a), tr("tipo_" + str(A["tipo"]))]
				if str(A.get("casa", "")) != "":
					desc += " · " + tr("area_origine_di") % tr("civ_" + _civ_di_casa(a))
				if not _filtro(desc):
					continue
				g.add_child(Tema.etichetta(desc, 17, Tema.PERGAMENA))

func _civ_di_casa(a: String) -> String:
	for c in Dati.CASA:
		if Dati.CASA[c] == a:
			return c
	return ""

func _grande(id: int, merav: bool) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.8)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var k := CartaUI.new(id, merav)
	var h: float = size.y * 0.8
	k.size = Vector2(h * 1.4, h) if k.orizzontale() else Vector2(h * 5.0 / 7.0, h)
	k.position = (size - k.size) * 0.5
	k.mouse_filter = MOUSE_FILTER_IGNORE
	fondo.add_child(k)
	fondo.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			fondo.queue_free())
