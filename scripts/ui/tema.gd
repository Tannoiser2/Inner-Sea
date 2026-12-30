## Tema grafico di Inner Sea: pergamena, bronzo e blu del Mediterraneo, caratteri romani (Cinzel) e Garamond.
class_name Tema
extends RefCounted

const BLU_NOTTE := Color("10202f")
const BLU := Color("1c3a55")
const MARE := Color("2f6d97")
const PERGAMENA := Color("efe2c2")
const PERGAMENA_SCURA := Color("d9c597")
const INCHIOSTRO := Color("2b1d12")
const BRONZO := Color("9c6a35")
const ORO := Color("d6aa4f")
const TERRACOTTA := Color("b4532f")
const MARMO := Color("ece7dd")
const VERDE_OK := Color("4f7f3a")
const ROSSO_ALLARME := Color("a3352a")

static var _tema: Theme
static var titoli: FontFile
static var titoli_reg: FontFile
static var testo: FontFile
static var testo_bold: FontFile
static var corsivo: FontFile
static var scala := 1.0

static func font(nome: String) -> FontFile:
	# il carattere importato da Godot (il file .ttf grezzo non finisce nel pacchetto esportato)
	var f: FontFile = load("res://assets/fonts/" + nome)
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_LIGHT
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return f

static func carica() -> void:
	if titoli != null:
		return
	titoli = font("Cinzel-Bold.ttf")
	titoli_reg = font("Cinzel-Regular.ttf")
	testo = font("EBGaramond-Medium.ttf")
	testo_bold = font("EBGaramond-Bold.ttf")
	corsivo = font("EBGaramond-Italic.ttf")

static func scatola(fondo: Color, bordo: Color, spessore := 2, raggio := 6, ombra := 0, margine := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = margine
	s.content_margin_right = margine
	s.content_margin_top = margine * 0.6
	s.content_margin_bottom = margine * 0.6
	if ombra > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = ombra
		s.shadow_offset = Vector2(0, ombra * 0.4)
	s.anti_aliasing = true
	return s

static func tema() -> Theme:
	if _tema != null:
		return _tema
	carica()
	var t := Theme.new()
	t.default_font = testo
	t.default_font_size = 24
	# pulsanti: tavolette di pergamena con bordo di bronzo
	t.set_font("font", "Button", titoli)
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Button", INCHIOSTRO)
	t.set_color("font_hover_color", "Button", INCHIOSTRO)
	t.set_color("font_pressed_color", "Button", INCHIOSTRO)
	t.set_color("font_focus_color", "Button", INCHIOSTRO)
	t.set_color("font_disabled_color", "Button", Color(INCHIOSTRO, 0.45))
	t.set_stylebox("normal", "Button", scatola(PERGAMENA, BRONZO, 2, 7, 4, 16))
	t.set_stylebox("hover", "Button", scatola(Color("f8eccd"), ORO, 3, 7, 6, 16))
	t.set_stylebox("pressed", "Button", scatola(PERGAMENA_SCURA, BRONZO.darkened(0.2), 3, 7, 2, 16))
	t.set_stylebox("disabled", "Button", scatola(Color(PERGAMENA, 0.55), Color(BRONZO, 0.4), 2, 7, 0, 16))
	t.set_stylebox("focus", "Button", scatola(Color(0, 0, 0, 0), ORO, 3, 7, 0, 16))
	# etichette
	t.set_color("font_color", "Label", PERGAMENA)
	t.set_font_size("font_size", "Label", 24)
	t.set_color("default_color", "RichTextLabel", PERGAMENA)
	t.set_font("normal_font", "RichTextLabel", testo)
	t.set_font("bold_font", "RichTextLabel", testo_bold)
	t.set_font("italics_font", "RichTextLabel", corsivo)
	t.set_font_size("normal_font_size", "RichTextLabel", 22)
	t.set_font_size("bold_font_size", "RichTextLabel", 22)
	t.set_font_size("italics_font_size", "RichTextLabel", 22)
	# pannelli
	t.set_stylebox("panel", "PanelContainer", scatola(Color(BLU_NOTTE, 0.92), Color(ORO, 0.8), 2, 10, 8, 14))
	t.set_stylebox("panel", "Panel", scatola(Color(BLU_NOTTE, 0.92), Color(ORO, 0.8), 2, 10, 8, 14))
	# campi di testo
	t.set_stylebox("normal", "LineEdit", scatola(Color("fbf3dd"), BRONZO, 2, 5, 0, 10))
	t.set_stylebox("focus", "LineEdit", scatola(Color("fffaf0"), ORO, 3, 5, 0, 10))
	t.set_color("font_color", "LineEdit", INCHIOSTRO)
	t.set_color("font_placeholder_color", "LineEdit", Color(INCHIOSTRO, 0.55))
	t.set_color("caret_color", "LineEdit", INCHIOSTRO)
	t.set_font_size("font_size", "LineEdit", 24)
	# menu a tendina e opzioni
	t.set_font("font", "OptionButton", testo_bold)
	t.set_font_size("font_size", "OptionButton", 22)
	t.set_color("font_color", "OptionButton", INCHIOSTRO)
	t.set_color("font_hover_color", "OptionButton", INCHIOSTRO)
	t.set_color("font_pressed_color", "OptionButton", INCHIOSTRO)
	t.set_color("font_focus_color", "OptionButton", INCHIOSTRO)
	t.set_stylebox("normal", "OptionButton", scatola(PERGAMENA, BRONZO, 2, 6, 2, 12))
	t.set_stylebox("hover", "OptionButton", scatola(Color("f8eccd"), ORO, 2, 6, 3, 12))
	t.set_stylebox("pressed", "OptionButton", scatola(PERGAMENA_SCURA, BRONZO, 2, 6, 0, 12))
	t.set_stylebox("focus", "OptionButton", scatola(Color(0, 0, 0, 0), ORO, 2, 6, 0, 12))
	t.set_stylebox("panel", "PopupMenu", scatola(PERGAMENA, BRONZO, 2, 6, 6, 8))
	t.set_color("font_color", "PopupMenu", INCHIOSTRO)
	t.set_color("font_hover_color", "PopupMenu", INCHIOSTRO)
	t.set_font("font", "PopupMenu", testo_bold)
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_stylebox("hover", "PopupMenu", scatola(Color(ORO, 0.5), Color(0, 0, 0, 0), 0, 4, 0, 6))
	t.set_font("font", "CheckBox", testo_bold)
	t.set_font_size("font_size", "CheckBox", 22)
	t.set_color("font_color", "CheckBox", PERGAMENA)
	t.set_color("font_hover_color", "CheckBox", ORO)
	t.set_color("font_pressed_color", "CheckBox", PERGAMENA)
	t.set_font("font", "TooltipLabel", testo)
	t.set_font_size("font_size", "TooltipLabel", 22)
	t.set_color("font_color", "TooltipLabel", INCHIOSTRO)
	t.set_stylebox("panel", "TooltipPanel", scatola(PERGAMENA, BRONZO, 2, 6, 6, 10))
	# niente barre di scorrimento visibili: si scorre con la rotella o col dito
	t.set_constant("scrollbar_h_separation", "ScrollContainer", 0)
	_tema = t
	return t

## Etichetta con titolo romano
static func titolo(testo_: String, dim := 40, colore := ORO) -> Label:
	carica()
	var l := Label.new()
	l.text = testo_
	l.add_theme_font_override("font", titoli)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func etichetta(testo_: String, dim := 24, colore := PERGAMENA, grassetto := false) -> Label:
	carica()
	var l := Label.new()
	l.text = testo_
	l.add_theme_font_override("font", testo_bold if grassetto else testo)
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	return l

static func pulsante(testo_: String, dim := 22, larghezza := 0) -> Button:
	var b := Button.new()
	b.text = testo_
	b.add_theme_font_size_override("font_size", dim)
	if larghezza > 0:
		b.custom_minimum_size.x = larghezza
	b.focus_mode = Control.FOCUS_ALL
	return b

static func colore_civ(m_st: Dictionary, c: String) -> Color:
	if c == "barb":
		return Dati.COLORE_RGB["nero"]
	if m_st.has("civ") and m_st["civ"].has(c):
		return Dati.COLORE_RGB.get(m_st["civ"][c]["colore"], Color.GRAY)
	return Color.GRAY

static func emblema(c: String) -> Texture2D:
	var p := "res://assets/civs/emblema_%s.png" % c
	if ResourceLoader.exists(p):
		return load(p)
	return null


## Fa stare una finestra centrata nello schermo: se è più grande della parte visibile la rimpicciolisce
## (resta centrata e tutti i tasti restano raggiungibili, senza barre di scorrimento)
static func adatta(p: Control, margine := 16.0) -> void:
	var f := func():
		if not is_instance_valid(p) or not p.is_inside_tree():
			return
		var vp := p.get_viewport_rect().size
		var dim := p.size
		if dim.x <= 0 or dim.y <= 0:
			return
		var k: float = min(1.0, (vp.x - 2.0 * margine) / dim.x, (vp.y - 2.0 * margine) / dim.y)
		p.pivot_offset = dim / 2.0
		p.scale = Vector2(k, k)
	p.resized.connect(f)
	if p.is_inside_tree():
		p.get_viewport().size_changed.connect(f)
	else:
		p.tree_entered.connect(func(): p.get_viewport().size_changed.connect(f), CONNECT_ONE_SHOT)
	f.call_deferred()

## Larghezza di una finestra limitata alla parte visibile
static func larghezza(c: Control, voluta: float, margine := 40.0) -> float:
	return min(voluta, c.get_viewport_rect().size.x - margine)
