## Una carta disegnata: grafica originale ripulita + testo italiano scritto dal gioco (o carta originale in inglese).
## È anche un pulsante: tocco = usa, pressione lunga o tasto destro = ingrandisci.
class_name CartaUI
extends Control

signal premuta(carta: CartaUI)
signal ingrandisci(carta: CartaUI)

var id := 0
var meraviglia := false
var coperta := false
var attiva := false        # si può giocare ora (bordo dorato pulsante)
var scelta := false        # selezionata in una scelta multipla
var spenta := false
var _tex: Texture2D
var _tempo := 0.0
var _giu_da := -1.0
var _sopra := false

const COLORE_CATEGORIA := {"crescita": Color("6f9a3b"), "competizione": Color("d27a22"), "pesca": Color("a8302a"), "ordine": Color("2f5f9e")}

func _init(id_: int = 0, merav := false, cop := false) -> void:
	id = id_
	meraviglia = merav
	coperta = cop
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(150, 210)
	_carica()

func imposta(id_: int, merav := false, cop := false) -> void:
	id = id_
	meraviglia = merav
	coperta = cop
	_carica()
	queue_redraw()

func orizzontale() -> bool:
	return meraviglia or (not coperta and id > 0 and Dati.carte.has(id) and Dati.carte[id]["evento"])

func rapporto() -> float:
	return 1.4 if orizzontale() else 0.714

func _italiano() -> bool:
	return not TranslationServer.get_locale().begins_with("en")

func _carica() -> void:
	if coperta or id <= 0:
		_tex = load("res://assets/cards/dorso_meraviglia.webp" if meraviglia else "res://assets/cards/dorso_fato.webp")
		return
	var p: String
	if _italiano():
		p = "res://assets/cards/vuote/%s%03d.webp" % ["m" if meraviglia else "f", id]
	else:
		p = "res://assets/cards/%s/%03d.webp" % ["wonder" if meraviglia else "fate", id]
	_tex = load(p)

func _process(d: float) -> void:
	if attiva or _sopra:
		_tempo += d
		queue_redraw()
	if _giu_da >= 0.0 and Time.get_ticks_msec() / 1000.0 - _giu_da > 0.55:
		_giu_da = -1.0
		ingrandisci.emit(self)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			ingrandisci.emit(self)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_giu_da = Time.get_ticks_msec() / 1000.0
			else:
				if _giu_da >= 0.0:
					_giu_da = -1.0
					premuta.emit(self)
				accept_event()
	elif e is InputEventScreenTouch:
		pass

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_sopra = true
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_sopra = false
		_giu_da = -1.0
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# ombra
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.35))
	var tr_ := r
	if orizzontale() and not meraviglia and _tex != null and _tex.get_width() < _tex.get_height():
		# carta Evento originale (verticale nel file): ruotata
		draw_set_transform(Vector2(size.x, 0), PI / 2, Vector2.ONE)
		draw_texture_rect(_tex, Rect2(0, 0, size.y, size.x), false)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		if _tex:
			draw_texture_rect(_tex, tr_, false)
	if spenta:
		draw_rect(r, Color(0, 0, 0, 0.45))
	if not coperta and id > 0 and _italiano():
		if meraviglia:
			_testo_meraviglia()
		elif Dati.carte[id]["evento"]:
			_testo_evento()
		else:
			_testo_fato()
	# bordi di stato
	if attiva:
		var a := 0.55 + 0.45 * sin(_tempo * 4.0)
		draw_rect(r.grow(2), Color(Tema.ORO, a), false, 5.0)
	if scelta:
		draw_rect(r.grow(3), Color(0.35, 0.85, 0.35), false, 6.0)
	if _sopra and not spenta:
		draw_rect(r, Color(1, 1, 1, 0.06))

# ------------------------------------------------------------------ testo italiano

func _dim_adatta(font: Font, testo: String, larg: float, alt: float, max_dim: int, min_dim: int = 8) -> int:
	var dim := max_dim
	while dim > min_dim:
		var s := font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_CENTER, larg, dim)
		if s.y <= alt and s.x <= larg + 1:
			return dim
		dim -= 1
	return min_dim

func _scrivi(testo: String, box: Rect2, font: Font, max_dim: int, colore: Color, allinea := HORIZONTAL_ALIGNMENT_CENTER, centra_v := true) -> void:
	var dim := _dim_adatta(font, testo, box.size.x, box.size.y, max_dim)
	var s := font.get_multiline_string_size(testo, allinea, box.size.x, dim)
	var y := box.position.y + (box.size.y - s.y) * 0.5 if centra_v else box.position.y
	draw_multiline_string(font, Vector2(box.position.x, y + font.get_ascent(dim)), testo, allinea, box.size.x, dim, -1, colore)

func _titolo_maiuscolo(t: String) -> String:
	return t.to_upper()

func _testo_fato() -> void:
	var k: Dictionary = Dati.carte[id]
	var W := size.x
	var H := size.y
	var ink := Color("2a1c10")
	var gp: bool = k["grande_personaggio"]
	var tb := Rect2(W * 0.05, H * 0.012, W * 0.9, H * (0.105 if gp else 0.15))
	_scrivi(_titolo_maiuscolo(k["nome"]), tb, Tema.titoli, int(H * 0.06), ink)
	if gp:
		_scrivi("[" + tr("grande_personaggio") + "]", Rect2(W * 0.08, H * 0.115, W * 0.84, H * 0.055), Tema.titoli_reg, int(H * 0.038), ink)
	var leg: String = k["legenda"]
	var bianca: bool = leg in ["S", "R"] and id != 78
	var basso := H * (0.86 if leg != "" and leg != "X" else 0.905)
	# etichetta della categoria sulle carte da mettere in gioco (Saga eroica, Caravanserraglio, Accademia)
	if id == 25 or id == 90 or id == 91:
		var er := Rect2(0.0, H * 0.195, W * 0.275, H * 0.06) if id == 25 else Rect2(W * 0.64, H * 0.15, W * 0.335, H * 0.062)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("78a83a") if id == 25 else Color("9e2420")
		sb.set_corner_radius_all(int(H * 0.025))
		sb.border_color = Color(1, 1, 1, 0.55)
		sb.set_border_width_all(max(1, int(H * 0.003)))
		draw_style_box(sb, er)
		_scrivi(tr("categoria_crescita" if id == 25 else "categoria_pesca").to_upper(), er.grow(-H * 0.006), Tema.titoli, int(H * 0.034), Color.WHITE)
	var ty: float = float(k.get("testo_y", 0.59)) + 0.008
	_scrivi(_testo_corpo(k), Rect2(W * 0.07, H * ty, W * 0.86, basso - H * ty), Tema.testo, int(H * 0.043), ink)
	if leg != "" and leg != "X":
		var lt := tr("legenda_" + leg)
		_scrivi(lt, Rect2(W * 0.17, H * 0.875, W * 0.78, H * 0.085), Tema.corsivo, int(H * 0.034), Color("2a1c10") if not bianca else Color("2a1c10"))

func _testo_corpo(k: Dictionary) -> String:
	return k["testo"]

func _testo_evento() -> void:
	var k: Dictionary = Dati.carte[id]
	var W := size.x
	var H := size.y
	var ink := Color("3a0c06")
	_scrivi(_titolo_maiuscolo(k["nome"]), Rect2(W * 0.11, H * 0.012, W * 0.86, H * 0.15), Tema.titoli, int(H * 0.085), ink)
	var corpo: String = k["testo"]
	var prima := tr("va_giocata_subito")
	if corpo.begins_with(prima):
		corpo = corpo.substr(prima.length()).strip_edges()
	_scrivi(prima, Rect2(W * 0.14, H * 0.19, W * 0.36, H * 0.08), Tema.testo_bold, int(H * 0.048), Color("2a1c10"))
	_scrivi(corpo, Rect2(W * 0.035, H * 0.29, W * 0.465, H * 0.68), Tema.testo, int(H * 0.05), Color("2a1c10"))

func _testo_meraviglia() -> void:
	var w: Dictionary = Dati.meraviglie[id]
	var W := size.x
	var H := size.y
	_scrivi(_titolo_maiuscolo(w["nome"]), Rect2(W * 0.03, H * 0.015, W * 0.6, H * 0.15), Tema.titoli, int(H * 0.085), Color("2a1c10"))
	# etichette: categoria e «Meraviglia»
	var cat: String = w["categoria"]
	var p1 := Rect2(W * 0.06, H * 0.195, W * 0.29, H * 0.07)
	var p2 := Rect2(W * 0.38, H * 0.195, W * 0.24, H * 0.07)
	draw_style_box(Tema.scatola(COLORE_CATEGORIA.get(cat, Color.GRAY), Color(1, 1, 1, 0.6), 1, int(H * 0.035), 0, 0), p1)
	draw_style_box(Tema.scatola(Color("c9a35a"), Color(1, 1, 1, 0.5), 1, int(H * 0.035), 0, 0), p2)
	_scrivi(tr("categoria_" + cat).to_upper(), p1.grow(-3), Tema.titoli, int(H * 0.04), Color.WHITE)
	_scrivi(tr("meraviglia").to_upper(), p2.grow(-3), Tema.titoli, int(H * 0.04), Color("2a1c10"))
	_scrivi(w["testo"], Rect2(W * 0.035, H * 0.3, W * 0.61, H * 0.66), Tema.testo, int(H * 0.05), Color("f4ecd9"))
