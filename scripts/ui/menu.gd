## Menu principale: continua, nuova partita, entra in una stanza, tutorial, regolamento, enciclopedia, opzioni.
class_name Menu
extends Control

var regia
var colonna: VBoxContainer
var pannello: Control

func _init(r) -> void:
	regia = r

func _ready() -> void:
	Main.sfondo(self, 0.5)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 0)
	add_child(h)
	var sinistra := PanelContainer.new()
	sinistra.add_theme_stylebox_override("panel", Tema.scatola(Color(0.06, 0.11, 0.16, 0.86), Tema.BRONZO, 0, 0, 0, 40))
	sinistra.custom_minimum_size.x = 620 if get_viewport_rect().size.x >= 1300 else get_viewport_rect().size.x
	h.add_child(sinistra)
	colonna = VBoxContainer.new()
	colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	colonna.add_theme_constant_override("separation", 14)
	sinistra.add_child(colonna)
	var t := Tema.titolo("Ancient Civilizations\nof the Inner Sea", 46)
	colonna.add_child(t)
	var s := Tema.etichetta(tr("sottotitolo"), 22, Tema.PERGAMENA_SCURA)
	colonna.add_child(s)
	var spazio := Control.new()
	spazio.custom_minimum_size.y = 24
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

func _voce(testo: String, azione: Callable, principale := false) -> void:
	var b := Tema.pulsante(testo, 28 if principale else 24, 480)
	b.custom_minimum_size.y = 64 if principale else 54
	if principale:
		b.add_theme_stylebox_override("normal", Tema.scatola(Tema.ORO, Tema.BRONZO, 2, 8))
	b.pressed.connect(func():
		Audio.suona("clic")
		azione.call())
	colonna.add_child(b)

func _svuota() -> void:
	for c in pannello.get_children():
		c.queue_free()

func _riquadro(titolo_: String) -> VBoxContainer:
	_svuota()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 3, 10, 12, 30))
	p.set_anchors_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(720, 0)
	pannello.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(Tema.titolo(titolo_, 34, Tema.INCHIOSTRO))
	return v

func _entra() -> void:
	var v := _riquadro(tr("menu_entra"))
	var spiega := Tema.etichetta(tr("entra_spiega"), 20, Tema.INCHIOSTRO)
	spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spiega.custom_minimum_size.x = 640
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
		s.custom_minimum_size.x = 320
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
	l.custom_minimum_size.x = 260
	h.add_child(l)
	h.add_child(c)
	return h
