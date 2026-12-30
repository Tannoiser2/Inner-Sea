## Menu principale: continua, nuova partita, entra in una stanza, tutorial, regolamento, enciclopedia, opzioni.
class_name Menu
extends Control

var regia
var colonna: VBoxContainer
var compatto := false
var pannello: Control

func _init(r) -> void:
	regia = r

func _ready() -> void:
	Main.sfondo(self, 0.5)
	# poca altezza (finestra bassa o testo ingrandito): tasti e titolo più compatti, così il menu sta tutto nello schermo
	var n_voci := 8 if not regia.partita_salvata().is_empty() else 7
	compatto = get_viewport_rect().size.y < 280.0 + n_voci * 70.0 + 80.0
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 0)
	add_child(h)
	var sinistra := PanelContainer.new()
	sinistra.add_theme_stylebox_override("panel", Tema.scatola(Color(0.06, 0.11, 0.16, 0.86), Tema.BRONZO, 0, 0, 0, 24 if compatto else 40))
	sinistra.custom_minimum_size.x = 620 if get_viewport_rect().size.x >= 1300 else get_viewport_rect().size.x
	h.add_child(sinistra)
	colonna = VBoxContainer.new()
	colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	colonna.add_theme_constant_override("separation", 8 if compatto else 14)
	sinistra.add_child(colonna)
	var t := Tema.titolo("Ancient Civilizations\nof the Inner Sea", 34 if compatto else 46)
	colonna.add_child(t)
	var s := Tema.etichetta(tr("sottotitolo"), 22, Tema.PERGAMENA_SCURA)
	colonna.add_child(s)
	var spazio := Control.new()
	spazio.custom_minimum_size.y = 8 if compatto else 24
	colonna.add_child(spazio)
	var salvata: Dictionary = regia.partita_salvata()
	if not salvata.is_empty():
		_voce(tr("menu_continua"), func(): regia.avvia_partita(salvata["cfg"], salvata), true)
	_voce(tr("menu_nuova"), func(): regia.mostra_preparazione(), salvata.is_empty())
	_voce(tr("menu_tutorial"), func(): regia.avvia_partita(Tutorial.cfg(), {"tutorial": true}))
	_voce(tr("menu_entra"), _entra)
	_voce(tr("menu_regolamento"), func(): regia.mostra_regolamento())
	_voce(tr("menu_enciclopedia"), func(): regia.mostra_enciclopedia())
	_voce(tr("menu_opzioni"), _opzioni)
	_voce(tr("menu_ludoteca"), func(): regia.torna_ludoteca())
	var piede := Tema.etichetta(tr("crediti_breve"), 15, Tema.PERGAMENA_SCURA)
	piede.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	piede.custom_minimum_size.x = 520
	colonna.add_child(piede)
	pannello = Control.new()
	pannello.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(pannello)
	# cambiando orientamento o dimensione della finestra il menu si ricompone
	classe = _classe()
	get_viewport().size_changed.connect(_ridimensionato)

var classe := ""

func _classe() -> String:
	var vp := get_viewport_rect().size
	return "%s|%s" % [vp.x < 1300.0, vp.x - 620.0 < 760.0]

## si ricompone solo se cambia la disposizione (non, per esempio, quando compare la tastiera dell'iPad)
func _ridimensionato() -> void:
	if is_inside_tree() and regia.corrente == self and _classe() != classe:
		regia.call_deferred("mostra_menu")

func _voce(testo: String, azione: Callable, principale := false) -> void:
	var b := Tema.pulsante(testo, (24 if principale else 20) if compatto else (28 if principale else 24), 480)
	b.custom_minimum_size.y = (50 if principale else 42) if compatto else (64 if principale else 54)
	if principale:
		b.add_theme_stylebox_override("normal", Tema.scatola(Tema.ORO, Tema.BRONZO, 2, 8))
	b.pressed.connect(func():
		Audio.suona("clic")
		azione.call())
	colonna.add_child(b)

var sovrapposto: Control

func _svuota() -> void:
	for c in pannello.get_children():
		c.queue_free()
	if sovrapposto != null and is_instance_valid(sovrapposto):
		sovrapposto.queue_free()
	sovrapposto = null

## Larghezza utile dei riquadri: nel pannello a destra, oppure sopra tutto lo schermo se lo spazio non basta
func _larghezza_riquadro() -> float:
	var vp := get_viewport_rect().size
	var libero: float = vp.x - 620.0
	if libero >= 760.0:
		return min(720.0, libero - 40.0)
	return min(720.0, vp.x - 60.0)

func _riquadro(titolo_: String) -> VBoxContainer:
	_svuota()
	var vp := get_viewport_rect().size
	var larg := _larghezza_riquadro()
	var sopra: bool = vp.x - 620.0 < 760.0
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 3, 10, 12, 30))
	p.set_anchors_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(larg, 0)
	if sopra:
		# schermo stretto o verticale: il riquadro si apre sopra il menu, con un velo e il tasto Chiudi
		sovrapposto = Control.new()
		sovrapposto.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var velo := ColorRect.new()
		velo.color = Color(0.03, 0.06, 0.09, 0.8)
		velo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		velo.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed:
				_svuota())
		sovrapposto.add_child(velo)
		sovrapposto.add_child(p)
		add_child(sovrapposto)
	else:
		pannello.add_child(p)
	Tema.adatta(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var testa := HBoxContainer.new()
	var tt := Tema.titolo(titolo_, 34, Tema.INCHIOSTRO)
	tt.size_flags_horizontal = SIZE_EXPAND_FILL
	testa.add_child(tt)
	var chiudi := Tema.pulsante(tr("chiudi"), 20)
	chiudi.pressed.connect(_svuota)
	testa.add_child(chiudi)
	v.add_child(testa)
	return v

func _entra() -> void:
	var v := _riquadro(tr("menu_entra"))
	var spiega := Tema.etichetta(tr("entra_spiega"), 20, Tema.INCHIOSTRO)
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spiega.custom_minimum_size.x = _larghezza_riquadro() - 80.0
	v.add_child(spiega)
	var codice := LineEdit.new()
	codice.placeholder_text = tr("entra_codice")
	codice.max_length = 4
	codice.custom_minimum_size = Vector2(300, 60)
	codice.add_theme_font_size_override("font_size", 34)
	v.add_child(codice)
	var nome := LineEdit.new()
	nome.placeholder_text = tr("entra_nome")
	nome.max_length = 16
	nome.custom_minimum_size = Vector2(300, 52)
	v.add_child(nome)
	var esito := Tema.etichetta("", 18, Tema.ROSSO_ALLARME)
	v.add_child(esito)
	var b := Tema.pulsante(tr("entra_vai"), 24)
	v.add_child(b)
	b.pressed.connect(func():
		if not regia.rete.web:
			esito.text = tr("entra_solo_web")
			return
		var c := codice.text.strip_edges().to_upper()
		if c.length() != 4:
			esito.text = tr("entra_codice_errato")
			return
		regia.avvia_partita({"ospite": c, "nome": nome.text.strip_edges() if nome.text.strip_edges() != "" else tr("giocatore")}, {}))

func _opzioni() -> void:
	var v := _riquadro(tr("menu_opzioni"))
	var imp: Dictionary = regia.impostazioni
	var lingua := OptionButton.new()
	lingua.add_item("Italiano")
	lingua.add_item("English")
	lingua.selected = 0 if imp["lingua"] == "it" else 1
	lingua.item_selected.connect(func(i):
		imp["lingua"] = "it" if i == 0 else "en"
		regia.salva_impostazioni()
		regia.mostra_menu())
	v.add_child(_riga(tr("opz_lingua"), lingua))
	for k in ["volume", "musica", "effetti"]:
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 1
		s.step = 0.05
		s.value = float(imp[k])
		s.custom_minimum_size.x = min(320.0, _larghezza_riquadro() - 300.0)
		s.value_changed.connect(func(x):
			imp[k] = x
			regia.salva_impostazioni())
		v.add_child(_riga(tr("opz_" + k), s))
	var vel := OptionButton.new()
	for k in ["vel_lenta", "vel_normale", "vel_veloce", "vel_istantanea"]:
		vel.add_item(tr(k))
	vel.selected = int(imp["velocita"])
	vel.item_selected.connect(func(i):
		imp["velocita"] = i
		regia.salva_impostazioni())
	v.add_child(_riga(tr("opz_velocita"), vel))
	var testo := OptionButton.new()
	for k in ["testo_normale", "testo_grande", "testo_molto_grande"]:
		testo.add_item(tr(k))
	testo.selected = [1.0, 1.15, 1.3].find(float(imp["testo"])) if [1.0, 1.15, 1.3].has(float(imp["testo"])) else 0
	testo.item_selected.connect(func(i):
		imp["testo"] = [1.0, 1.15, 1.3][i]
		regia.salva_impostazioni())
	v.add_child(_riga(tr("opz_testo"), testo))
	var anim := CheckButton.new()
	anim.button_pressed = bool(imp["animazioni"])
	anim.toggled.connect(func(x):
		imp["animazioni"] = x
		regia.salva_impostazioni())
	v.add_child(_riga(tr("opz_animazioni"), anim))
	if regia.rete.web:
		var sch := Tema.pulsante(tr("opz_schermo_intero"), 20)
		sch.pressed.connect(func(): regia.rete.schermo_intero())
		v.add_child(sch)

func _riga(nome: String, c: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var l := Tema.etichetta(nome, 22, Tema.INCHIOSTRO)
	l.custom_minimum_size.x = 260 if _larghezza_riquadro() >= 640.0 else 200
	h.add_child(l)
	h.add_child(c)
	return h
