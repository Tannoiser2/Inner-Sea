## Il tabellone: zoom e panoramica con mouse, rotella, trackpad e dita (pizzico), aree evidenziate e dischi.
class_name MappaUI
extends Control

signal area_premuta(a: String)
signal area_sopra(a: String)

var tex: Texture2D
var mappa_id: Image
var mat: ShaderMaterial
var luce_img: Image
var luce_tex: ImageTexture
var st: Dictionary = {}
var evidenziate := {}      # area -> intensità
var ultima_mossa := {}     # area -> tempo (lampeggio breve dopo un cambiamento)
var scala := 0.4
var spost := Vector2.ZERO
var _trascina := false
var _mosso := 0.0
var _ultimo := Vector2.ZERO
var _tocchi := {}
var _dist0 := 0.0
var _scala0 := 0.0
var _centro0 := Vector2.ZERO
var _sopra := ""
var _tempo := 0.0
var _adattata := false
var blocchi := {}
var mostra_nomi := false
var animazioni := []       # [{a, f, tipo:"+"|"-", t}]
var tavola: TextureRect
var strato: Control

const SHADER := """
shader_type canvas_item;
uniform sampler2D aree : filter_nearest;
uniform sampler2D luce : filter_nearest;
uniform float tempo;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float id = floor(texture(aree, UV).r * 255.0 + 0.5);
	vec4 l = texture(luce, vec2((id + 0.5) / 128.0, 0.5));
	if (l.r > 0.0) {
		float onda = 0.55 + 0.45 * sin(tempo * 3.5);
		c.rgb = mix(c.rgb, vec3(1.0, 0.86, 0.38), l.r * (0.22 + 0.2 * onda));
	}
	if (l.g > 0.0) {
		c.rgb = mix(c.rgb, vec3(1.0, 1.0, 1.0), l.g * 0.35);
	}
	if (l.b > 0.0) {
		c.rgb = c.rgb * (1.0 - 0.45 * l.b);
	}
	COLOR = c;
}
"""

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tex = load("res://assets/boards/mappa.webp")
	var idt: Texture2D = load("res://assets/boards/aree.png")
	mappa_id = idt.get_image()
	luce_img = Image.create(128, 1, false, Image.FORMAT_RGBA8)
	luce_img.fill(Color(0, 0, 0, 0))
	luce_tex = ImageTexture.create_from_image(luce_img)
	var sh := Shader.new()
	sh.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("aree", idt)
	mat.set_shader_parameter("luce", luce_tex)
	for w in Dati.meraviglie:
		blocchi[w] = load(Dati.meraviglie[w]["blocco"])
	tavola = TextureRect.new()
	tavola.texture = tex
	tavola.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tavola.stretch_mode = TextureRect.STRETCH_SCALE
	tavola.material = mat
	tavola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tavola)
	strato = Control.new()
	strato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(strato)
	strato.draw.connect(_disegna_strato)
	resized.connect(_adatta)

var mosso_da_utente := false

func _adatta() -> void:
	if size.x < 10 or tex == null:
		return
	# la mappa intera sta sempre nello spazio a disposizione (poi si ingrandisce con la rotella o pizzicando)
	var s: float = min(size.x / tex.get_width(), size.y / tex.get_height())
	if not _adattata or not mosso_da_utente or scala < s:
		scala = s
		spost = (size - Vector2(tex.get_size()) * scala) * 0.5
		_adattata = true
	_limita()
	queue_redraw()

func centra_tutto() -> void:
	_adattata = false
	mosso_da_utente = false
	_adatta()

func aggiorna(stato: Dictionary) -> void:
	st = stato
	_aggiorna_luce()
	queue_redraw()

func evidenzia(aree: Array) -> void:
	evidenziate = {}
	for a in aree:
		if a is String and Dati.aree.has(a):
			evidenziate[a] = 1.0
	_aggiorna_luce()

func segnala(a: String) -> void:
	ultima_mossa[a] = _tempo
	_aggiorna_luce()

func _aggiorna_luce() -> void:
	if luce_img == null:
		return
	luce_img.fill(Color(0, 0, 0, 0))
	var bloccate: Array = st.get("bloccate", [])
	for a in Dati.elenco_aree:
		var k: int = int(Dati.aree[a]["colore"])
		var r := float(evidenziate.get(a, 0.0))
		var g := 1.0 if a == _sopra and (evidenziate.is_empty() or evidenziate.has(a)) else 0.0
		var b := 1.0 if bloccate.has(a) else 0.0
		if ultima_mossa.has(a) and _tempo - float(ultima_mossa[a]) < 1.2:
			g = max(g, 1.0 - (_tempo - float(ultima_mossa[a])) / 1.2)
		luce_img.set_pixel(k, 0, Color(r, g, b, 1.0))
	luce_tex.update(luce_img)

func _process(d: float) -> void:
	_tempo += d
	if mat:
		mat.set_shader_parameter("tempo", _tempo)
	if not evidenziate.is_empty() or not ultima_mossa.is_empty() or not animazioni.is_empty():
		if not ultima_mossa.is_empty():
			for a in ultima_mossa.keys():
				if _tempo - float(ultima_mossa[a]) > 1.3:
					ultima_mossa.erase(a)
			_aggiorna_luce()
		queue_redraw()

# ------------------------------------------------------------------ coordinate

func a_schermo(p: Vector2) -> Vector2:
	return spost + p * scala

func a_mappa(p: Vector2) -> Vector2:
	return (p - spost) / scala

func area_in(p_schermo: Vector2) -> String:
	var p := a_mappa(p_schermo)
	if p.x < 0 or p.y < 0 or p.x >= tex.get_width() or p.y >= tex.get_height():
		return ""
	var px := int(p.x * mappa_id.get_width() / tex.get_width())
	var py := int(p.y * mappa_id.get_height() / tex.get_height())
	var k := int(round(mappa_id.get_pixel(px, py).r * 255.0))
	return Dati.per_colore.get(k, "")

func _limita() -> void:
	var dim := Vector2(tex.get_size()) * scala
	var margine := size * 0.35
	spost.x = clamp(spost.x, min(size.x - dim.x - margine.x, (size.x - dim.x) * 0.5), max(margine.x, (size.x - dim.x) * 0.5))
	spost.y = clamp(spost.y, min(size.y - dim.y - margine.y, (size.y - dim.y) * 0.5), max(margine.y, (size.y - dim.y) * 0.5))

func zoom_su(centro: Vector2, fattore: float) -> void:
	mosso_da_utente = true
	var minimo: float = min(size.x / tex.get_width(), size.y / tex.get_height()) * 0.9
	var nuova: float = clamp(scala * fattore, minimo, 1.6)
	var pm := a_mappa(centro)
	scala = nuova
	spost = centro - pm * scala
	_limita()
	queue_redraw()

func porta_a(a: String, zoom := 0.0) -> void:
	if zoom > 0.0:
		scala = zoom
	spost = size * 0.5 - Dati.centro(a) * scala
	_limita()
	queue_redraw()

# ------------------------------------------------------------------ ingresso

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_su(e.position, 1.12)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_su(e.position, 1.0 / 1.12)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if e.double_click:
					centra_tutto()
					return
				_trascina = true
				_mosso = 0.0
				_ultimo = e.position
			else:
				if _trascina and _mosso < 12.0 and _tocchi.size() <= 1:
					var a := area_in(e.position)
					if a != "":
						area_premuta.emit(a)
				_trascina = false
			accept_event()
	elif e is InputEventMouseMotion:
		if _trascina and _tocchi.size() < 2:
			if _mosso > 6.0:
				mosso_da_utente = true
			spost += e.relative
			_mosso += e.relative.length()
			_limita()
			queue_redraw()
		var a := area_in(e.position)
		if a != _sopra:
			_sopra = a
			area_sopra.emit(a)
			tooltip_text = _descrivi(a)
			_aggiorna_luce()
	elif e is InputEventMagnifyGesture:
		zoom_su(e.position, e.factor)
		accept_event()
	elif e is InputEventPanGesture:
		spost -= e.delta * 18.0
		_limita()
		queue_redraw()
		accept_event()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_tocchi[e.index] = e.position
		else:
			_tocchi.erase(e.index)
		if _tocchi.size() == 2:
			var p: Array = _tocchi.values()
			_dist0 = (p[0] - p[1]).length()
			_scala0 = scala
			_centro0 = (p[0] + p[1]) * 0.5
			_mosso = 99.0
		accept_event()
	elif e is InputEventScreenDrag:
		_tocchi[e.index] = e.position
		if _tocchi.size() == 2 and _dist0 > 10.0:
			var p: Array = _tocchi.values()
			var dist: float = (p[0] - p[1]).length()
			var centro: Vector2 = (p[0] + p[1]) * 0.5
			var pm := a_mappa(_centro0)
			var minimo: float = min(size.x / tex.get_width(), size.y / tex.get_height()) * 0.9
			mosso_da_utente = true
			scala = clamp(_scala0 * dist / _dist0, minimo, 1.6)
			spost = centro - pm * scala
			_centro0 = centro
			_dist0 = dist
			_scala0 = scala
			_limita()
			queue_redraw()
		accept_event()

func _descrivi(a: String) -> String:
	if a == "":
		return ""
	var righe := [Dati.nome_area(a)]
	var tipo: String = Dati.aree[a]["tipo"]
	righe[0] += "  (" + tr("tipo_" + tipo) + ")"
	if Dati.casa_di(a) != "":
		righe.append(tr("area_origine_di") % Testi.civ(Dati.casa_di(a)))
	var aree: Dictionary = st.get("area", {}).get(a, {})
	for f in aree:
		righe.append("%s: %d" % [Testi.civ(f) if f != "barb" else tr("barbari"), int(aree[f])])
	return "\n".join(righe)

# ------------------------------------------------------------------ disegno

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b1622"))
	if tavola:
		tavola.position = spost
		tavola.size = Vector2(tex.get_size()) * scala
	if strato:
		strato.queue_redraw()

func _disegna_strato() -> void:
	if mostra_nomi:
		var dim := int(clamp(34.0 * scala, 11.0, 22.0))
		for a in Dati.elenco_aree:
			var p := a_schermo(Dati.centro(a) + Vector2(0, -34))
			var t := Dati.nome_area(a)
			var lw := Tema.testo_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x
			strato.draw_string_outline(Tema.testo_bold, p - Vector2(lw * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, 5, Color(0.98, 0.94, 0.84, 0.95))
			strato.draw_string(Tema.testo_bold, p - Vector2(lw * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, Tema.INCHIOSTRO)
	if st.is_empty():
		return
	_disegna_merav()
	_disegna_cilindri()
	_disegna_dischi()

func _disegna_merav() -> void:
	for w in st.get("merav", {}):
		var M: Dictionary = st["merav"][w]
		if M["area"] == "" or M["stato"] == "disponibile":
			continue
		var t: Texture2D = blocchi.get(int(w))
		if t == null:
			continue
		var p := a_schermo(Dati.centro(M["area"]) + Vector2(0, -58))
		var d := Vector2(70, 70) * scala
		var rr := Rect2(p - d * 0.5, d)
		strato.draw_rect(Rect2(rr.position + Vector2(3, 4) * scala, rr.size), Color(0, 0, 0, 0.45))
		strato.draw_texture_rect(t, rr, false, Color(1, 1, 1, 1) if M["stato"] == "costruita" else Color(0.4, 0.35, 0.3, 1))
		strato.draw_rect(rr, Tema.colore_civ(st, M["civ"]), false, max(2.0, 5.0 * scala))

func _disegna_cilindri() -> void:
	for a in st.get("cilindri", {}):
		var p := a_schermo(Dati.centro(a) + Vector2(46, -40))
		var w := 26.0 * scala
		strato.draw_rect(Rect2(p - Vector2(w * 0.5, w), Vector2(w, w * 1.6)), Color("d8d2c4"))
		strato.draw_circle(p - Vector2(0, w), w * 0.5, Color("f2ede2"))
	for a in st.get("comando", {}):
		var p := a_schermo(Dati.centro(a) + Vector2(-50, -40))
		var w := 22.0 * scala
		strato.draw_rect(Rect2(p - Vector2(w * 0.5, w), Vector2(w, w * 1.6)), Tema.colore_civ(st, st["comando"][a]))

func _disegna_dischi() -> void:
	var raggio: float = max(7.0, 26.0 * scala)
	var passo: float = raggio / scala * 2.3
	for a in st.get("area", {}):
		var f_area: Dictionary = st["area"][a]
		var bianchi: Dictionary = st.get("bianchi", {}).get(a, {})
		var gruppi := []
		for f in f_area:
			gruppi.append([f, int(f_area[f]), int(bianchi.get(f, 0))])
		for c in bianchi:
			if not f_area.has(c):
				gruppi.append([c, 0, int(bianchi[c])])
		gruppi.sort_custom(func(p, q): return p[0] < q[0])
		var n := gruppi.size()
		var centro := Dati.centro(a)
		for i in n:
			var off := (float(i) - (n - 1) * 0.5) * passo
			var p := a_schermo(centro + Vector2(off, 10))
			_pila(p, raggio, gruppi[i][0], gruppi[i][1], gruppi[i][2])
	for a in st.get("bianchi", {}):
		if st.get("area", {}).has(a):
			continue
		var bianchi: Dictionary = st["bianchi"][a]
		var i := 0
		for c in bianchi:
			_pila(a_schermo(Dati.centro(a) + Vector2(i * passo, 10)), raggio, c, 0, int(bianchi[c]))
			i += 1

func _pila(p: Vector2, r: float, f: String, k: int, bianchi: int) -> void:
	var col := Tema.colore_civ(st, f)
	var alt := r * 0.42
	var visibili: int = min(k, 6)
	var y := 0.0
	for j in visibili:
		_disco(p + Vector2(0, -y), r, col)
		y += alt
	for j in min(bianchi, 4):
		_disco(p + Vector2(0, -y), r, Color("f4f1e8"), col)
		y += alt
	var tot := k + bianchi
	if tot >= 3 or k > 6:
		var font := Tema.titoli
		var dim := int(max(12.0, r * 1.15))
		var testo := str(k) if bianchi == 0 else "%d+%d" % [k, bianchi]
		var tp := p + Vector2(r * 0.95, -y + r * 0.2)
		strato.draw_string_outline(font, tp, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, 4, Color(0, 0, 0, 0.85))
		strato.draw_string(font, tp, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, Color.WHITE)
	if k >= 3 and f != "barb":
		# corona di Città
		strato.draw_arc(p + Vector2(0, -y + alt * 0.5), r * 1.25, PI * 1.1, PI * 1.9, 12, Tema.ORO, max(1.5, r * 0.18))

func _disco(p: Vector2, r: float, col: Color, bordo := Color(0, 0, 0, 0)) -> void:
	var lato := col.darkened(0.4)
	strato.draw_set_transform(p, 0, Vector2(1, 0.55))
	strato.draw_circle(Vector2(0, r * 0.55), r, Color(0, 0, 0, 0.35))
	strato.draw_circle(Vector2(0, r * 0.32), r, lato)
	strato.draw_circle(Vector2.ZERO, r, col)
	strato.draw_circle(Vector2(-r * 0.25, -r * 0.25), r * 0.55, col.lightened(0.18))
	strato.draw_circle(Vector2.ZERO, r * 0.6, col)
	if bordo.a > 0:
		strato.draw_arc(Vector2.ZERO, r * 0.92, 0, TAU, 20, bordo, max(1.5, r * 0.22))
	strato.draw_arc(Vector2.ZERO, r, 0, TAU, 24, col.darkened(0.55), max(1.0, r * 0.08))
	strato.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
