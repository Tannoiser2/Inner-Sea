## Il tavolo di gioco: mappa del Mare Interno, civiltà in alto, mano e decisioni in basso.
## Gestisce i turni delle IA (con il loro ritmo), i giocatori umani sullo stesso schermo (con il sipario
## per le mani segrete), i telefoni e gli ospiti collegati via Firebase, il salvataggio e il replay.
class_name Tavolo
extends Control

var regia
var cfg: Dictionary
var salvata: Dictionary
var m: Motore
var ias := {}
var modalita := "partita"         # partita | ospite | replay
var tutorial: Tutorial

# interfaccia
var mappa: MappaUI
var barra_civ: HFlowContainer
var pannello_prompt: PanelContainer
var opzioni_scorri: ScrollContainer
var colonna_mano: VBoxContainer
var basso_box: BoxContainer
var info_turno: Label
var info_fase: Label
var info_mazzo: Label
var prompt_titolo: Label
var prompt_testo: Label
var opzioni: HFlowContainer
var conferma: Button
var mano_box: HBoxContainer
var mano_scorri: ScrollContainer
var mano_titolo: Label
var registro_breve: Label
var cassetto: PanelContainer
var registro_testo: RichTextLabel
var sipario: Control
var sipario_testo: Label
var striscione: Label
var overlay: Control
var pannello_basso: PanelContainer
var nota_attesa: Label

# stato della presentazione
var vista_civ := ""               # civiltà di cui si vede la mano
var umano_visibile := ""          # ultimo giocatore umano che ha visto lo schermo (sipario)
var id_mostrato := -1
var tempo_ia := 0.0
var pausa := false
var sel_carte: Array = []
var sel_talenti := 0
var sel_dischi := {}
var sel_architetto := false
var sel_numero := 0
var area_ok := []
var fase_vista := ""
var reg_visti := 0
var ultima_istantanea := {}
var salvataggi_da := 0
var fine_mostrata := false
var replay_storia: Array = []
var replay_i := 0
var replay_tempo := 0.0

# rete
var posti_uid := {}               # posto -> uid (telefoni o ospiti)
var mio_posto := -1               # ospite: il posto che mi è stato dato
var stanza_aperta := false
var pubblicato_id := -2
var ultimo_pubblicato := 0.0

const RITMO := [1.1, 0.55, 0.22, 0.0]

func _init(r, c: Dictionary, s: Dictionary = {}) -> void:
	regia = r
	cfg = c
	salvata = s

func _ready() -> void:
	theme = regia.theme
	_costruisci()
	_disposizione.call_deferred()
	if cfg.has("ospite"):
		modalita = "ospite"
		_avvia_ospite()
		return
	m = Motore.new()
	if salvata.has("motore"):
		m.carica(salvata["motore"])
		posti_uid = salvata.get("posti_uid", {})
	else:
		m.nuova_partita(cfg)
	Testi.nomi = m.st["scenario"].get("nomi", {})
	if salvata.get("tutorial", false):
		tutorial = Tutorial.new(self)
		add_child(tutorial)
	for i in cfg["giocatori"].size():
		var g: Dictionary = cfg["giocatori"][i]
		if g.get("tipo", "") == "ia":
			ias[i] = IA.new(g.get("livello", "normale"), g.get("personalita", "bilanciata"), int(cfg.get("seme", 0)) * 31 + i)
		elif g.get("tipo", "") == "bot":
			ias[i] = Npc.new(int(cfg.get("seme", 0)) * 31 + i)
	if _servono_telefoni():
		_apri_stanza()
	regia.rete.evento.connect(_evento_rete)
	_istantanea()
	_aggiorna_tutto()

# =====================================================================================
# COSTRUZIONE DELL'INTERFACCIA
# =====================================================================================

func _costruisci() -> void:
	var fondo := ColorRect.new()
	fondo.color = Tema.BLU_NOTTE
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fondo)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	# --- barra superiore
	var barra := PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.scatola(Color("0d1a26"), Tema.BRONZO, 0, 0, 6, 6))
	v.add_child(barra)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	barra.add_child(hb)
	var tempo := VBoxContainer.new()
	tempo.custom_minimum_size.x = 200
	tempo.add_theme_constant_override("separation", 0)
	hb.add_child(tempo)
	info_turno = Tema.etichetta("", 22, Tema.ORO, true)
	info_fase = Tema.etichetta("", 18, Tema.PERGAMENA)
	info_mazzo = Tema.etichetta("", 15, Tema.PERGAMENA_SCURA)
	tempo.add_child(info_turno)
	tempo.add_child(info_fase)
	tempo.add_child(info_mazzo)
	barra_civ = HFlowContainer.new()
	barra_civ.add_theme_constant_override("h_separation", 6)
	barra_civ.add_theme_constant_override("v_separation", 4)
	barra_civ.size_flags_horizontal = SIZE_EXPAND_FILL
	hb.add_child(barra_civ)
	var comandi := HBoxContainer.new()
	comandi.add_theme_constant_override("separation", 6)
	hb.add_child(comandi)
	for x in [["tav_meraviglie", _mostra_meraviglie], ["tav_registro", _apri_registro], ["tav_regole", func(): regia.mostra_regolamento()], ["tav_menu", _menu_partita]]:
		var b := Tema.pulsante(tr(x[0]), 17)
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(x[1])
		comandi.add_child(b)
	# --- mappa
	mappa = MappaUI.new()
	mappa.size_flags_vertical = SIZE_EXPAND_FILL
	mappa.area_premuta.connect(_area_premuta)
	v.add_child(mappa)
	# --- pannello inferiore
	pannello_basso = PanelContainer.new()
	pannello_basso.add_theme_stylebox_override("panel", Tema.scatola(Color("1a140d"), Tema.BRONZO, 0, 0, 0, 8))
	pannello_basso.custom_minimum_size.y = 290
	v.add_child(pannello_basso)
	var hbasso := BoxContainer.new()
	basso_box = hbasso
	hbasso.add_theme_constant_override("separation", 12)
	pannello_basso.add_child(hbasso)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 2, 8, 0, 12))
	pp.custom_minimum_size.x = 640
	pannello_prompt = pp
	hbasso.add_child(pp)
	var vp := VBoxContainer.new()
	vp.add_theme_constant_override("separation", 6)
	pp.add_child(vp)
	prompt_titolo = Tema.etichetta("", 22, Tema.TERRACOTTA, true)
	vp.add_child(prompt_titolo)
	prompt_testo = Tema.etichetta("", 20, Tema.INCHIOSTRO)
	prompt_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_testo.custom_minimum_size.x = 600
	vp.add_child(prompt_testo)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opzioni_scorri = sc
	vp.add_child(sc)
	opzioni = HFlowContainer.new()
	opzioni.size_flags_horizontal = SIZE_EXPAND_FILL
	opzioni.add_theme_constant_override("h_separation", 8)
	opzioni.add_theme_constant_override("v_separation", 8)
	sc.add_child(opzioni)
	conferma = Tema.pulsante(tr("conferma"), 22)
	conferma.visible = false
	conferma.pressed.connect(_conferma)
	vp.add_child(conferma)
	var vm := VBoxContainer.new()
	colonna_mano = vm
	vm.size_flags_horizontal = SIZE_EXPAND_FILL
	vm.add_theme_constant_override("separation", 4)
	hbasso.add_child(vm)
	var hm := HBoxContainer.new()
	vm.add_child(hm)
	mano_titolo = Tema.etichetta("", 18, Tema.ORO, true)
	hm.add_child(mano_titolo)
	registro_breve = Tema.etichetta("", 16, Tema.PERGAMENA_SCURA)
	registro_breve.size_flags_horizontal = SIZE_EXPAND_FILL
	registro_breve.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	registro_breve.clip_text = true
	registro_breve.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hm.add_child(registro_breve)
	mano_scorri = ScrollContainer.new()
	mano_scorri.size_flags_vertical = SIZE_EXPAND_FILL
	mano_scorri.size_flags_horizontal = SIZE_EXPAND_FILL
	mano_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	mano_scorri.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	vm.add_child(mano_scorri)
	mano_box = HBoxContainer.new()
	mano_box.size_flags_vertical = SIZE_EXPAND_FILL
	mano_box.size_flags_horizontal = SIZE_EXPAND_FILL
	mano_box.add_theme_constant_override("separation", 10)
	mano_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mano_scorri.add_child(mano_box)
	mano_scorri.resized.connect(_mano_ridimensionata)
	nota_attesa = Tema.etichetta("", 20, Tema.PERGAMENA)
	nota_attesa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota_attesa.visible = false
	vm.add_child(nota_attesa)
	# --- cassetto del registro
	cassetto = PanelContainer.new()
	cassetto.add_theme_stylebox_override("panel", Tema.scatola(Color(0.94, 0.89, 0.76, 0.97), Tema.BRONZO, 3, 8, 14, 16))
	cassetto.set_anchors_preset(PRESET_RIGHT_WIDE)
	cassetto.offset_left = -560
	cassetto.offset_top = 80
	cassetto.offset_bottom = -300
	cassetto.visible = false
	add_child(cassetto)
	var vc := VBoxContainer.new()
	cassetto.add_child(vc)
	var hc := HBoxContainer.new()
	vc.add_child(hc)
	var tc := Tema.titolo(tr("tav_registro"), 26, Tema.INCHIOSTRO)
	tc.size_flags_horizontal = SIZE_EXPAND_FILL
	hc.add_child(tc)
	var chiudi := Tema.pulsante(tr("chiudi"), 16)
	chiudi.pressed.connect(func(): cassetto.visible = false)
	hc.add_child(chiudi)
	registro_testo = RichTextLabel.new()
	registro_testo.size_flags_vertical = SIZE_EXPAND_FILL
	registro_testo.scroll_following = true
	registro_testo.bbcode_enabled = true
	registro_testo.add_theme_color_override("default_color", Tema.INCHIOSTRO)
	registro_testo.add_theme_font_override("normal_font", Tema.testo)
	registro_testo.add_theme_font_override("bold_font", Tema.testo_bold)
	registro_testo.add_theme_font_size_override("normal_font_size", 18)
	registro_testo.add_theme_font_size_override("bold_font_size", 18)
	vc.add_child(registro_testo)
	# --- striscione delle fasi
	striscione = Tema.titolo("", 64, Tema.ORO)
	striscione.set_anchors_preset(PRESET_CENTER)
	striscione.grow_horizontal = GROW_DIRECTION_BOTH
	striscione.grow_vertical = GROW_DIRECTION_BOTH
	striscione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	striscione.add_theme_constant_override("outline_size", 14)
	striscione.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.1, 0.9))
	striscione.modulate.a = 0.0
	striscione.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(striscione)
	# --- sipario per il gioco a più mani sullo stesso schermo
	sipario = ColorRect.new()
	(sipario as ColorRect).color = Color(0.04, 0.07, 0.1, 0.97)
	sipario.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sipario.visible = false
	add_child(sipario)
	var vs := VBoxContainer.new()
	vs.set_anchors_preset(PRESET_CENTER)
	vs.grow_horizontal = GROW_DIRECTION_BOTH
	vs.grow_vertical = GROW_DIRECTION_BOTH
	vs.add_theme_constant_override("separation", 30)
	sipario.add_child(vs)
	sipario_testo = Tema.titolo("", 48)
	sipario_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.add_child(sipario_testo)
	var pronto := Tema.pulsante(tr("sipario_pronto"), 30, 420)
	pronto.pressed.connect(_alza_sipario)
	vs.add_child(pronto)
	resized.connect(_disposizione)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(overlay)

## Schermi stretti (telefono o tablet in verticale): richiesta sopra la mano invece che a fianco
func _disposizione() -> void:
	if basso_box == null:
		return
	var verticale := size.x < 1300
	basso_box.vertical = verticale
	pannello_prompt.custom_minimum_size.x = 0 if verticale else (560 if size.x < 1700 else 640)
	prompt_testo.custom_minimum_size.x = (size.x - 60) if verticale else pannello_prompt.custom_minimum_size.x - 40
	pannello_basso.custom_minimum_size.y = 560 if verticale else 290
	if verticale and mappa != null and mappa.tex != null:
		# schermo verticale: la mappa intera occupa solo l'altezza che le serve, il resto va a carte e decisioni
		var alto_mappa: float = size.x * float(mappa.tex.get_height()) / float(mappa.tex.get_width()) + 24.0
		pannello_basso.custom_minimum_size.y = max(560.0, size.y - 100.0 - alto_mappa)
	pannello_prompt.size_flags_vertical = SIZE_SHRINK_BEGIN if verticale else SIZE_FILL
	opzioni_scorri.custom_minimum_size.y = 120 if verticale else 0
	colonna_mano.size_flags_vertical = SIZE_EXPAND_FILL

# =====================================================================================
# CICLO
# =====================================================================================

func _process(d: float) -> void:
	if modalita == "replay":
		_passo_replay(d)
		return
	if m == null or modalita == "ospite":
		return
	if m.st["fine"]:
		if not fine_mostrata:
			fine_mostrata = true
			_fine_partita()
		return
	if not m.in_attesa() or pausa or sipario.visible:
		return
	var a: Dictionary = m.st["attesa"]
	var posto := posto_di(a["chi"])
	var tipo := tipo_posto(posto)
	if tipo == "ia":
		tempo_ia += d
		var vel := int(regia.impostazioni.get("velocita", 1))
		var ritmo: float = RITMO[vel]
		if a["opz"].size() == 1 and a["tipo"] == "opzione":
			ritmo *= 0.3
		if tempo_ia >= ritmo:
			tempo_ia = 0.0
			var t0 := Time.get_ticks_msec()
			# al ritmo istantaneo le IA fanno più mosse nello stesso fotogramma (entro pochi millisecondi)
			while true:
				var r = ias[posto].decidi(m)
				_applica(r, int(a["id"]))
				if vel < 3 or m.st["fine"] or not m.in_attesa() or Time.get_ticks_msec() - t0 > 12:
					break
				a = m.st["attesa"]
				posto = posto_di(a["chi"])
				if tipo_posto(posto) != "ia":
					break
	elif tipo == "telefono" and not posti_uid.has(posto) and not stanza_aperta:
		_apri_stanza()

func posto_di(chi: String) -> int:
	if chi.begins_with("posto:"):
		return int(chi.substr(6))
	if m.st["civ"].has(chi):
		return int(m.st["civ"][chi]["posto"])
	return 0

func tipo_posto(p: int) -> String:
	var g: Array = cfg.get("giocatori", m.st["cfg"]["giocatori"] if m else [])
	if p < 0 or p >= g.size():
		return "ia"
	var t: String = g[p].get("tipo", "umano")
	if t == "bot":
		return "ia"
	if t == "telefono" and not posti_uid.has(p) and modalita != "ospite":
		return "telefono"
	return t

func civ_del_posto(p: int) -> String:
	for c in m.st["civ"]:
		if int(m.st["civ"][c]["posto"]) == p:
			return c
	return ""

func nome_posto(p: int) -> String:
	return str(m.st["posti"][p]["nome"])

## Applica una risposta e anima ciò che è cambiato
func _applica(r, id: int) -> String:
	var prima := _istantanea()
	var err := m.rispondi(r, id)
	if err != "":
		Audio.suona("errore")
		push_warning("risposta rifiutata: %s (%s)" % [str(r), err])
		return err
	_differenze(prima)
	salvataggi_da += 1
	if salvataggi_da >= 6 or tipo_posto(posto_di(m.st["attesa"].get("chi", "posto:0"))) != "ia":
		_salva()
	_aggiorna_tutto()
	if tutorial:
		tutorial.dopo_mossa()
	return ""

func _istantanea() -> Dictionary:
	var s := {}
	if m == null:
		return s
	for a in m.st["area"]:
		for f in m.st["area"][a]:
			s[a + "|" + f] = int(m.st["area"][a][f])
	for a in m.st["bianchi"]:
		for c in m.st["bianchi"][a]:
			s[a + "|w" + c] = int(m.st["bianchi"][a][c])
	ultima_istantanea = s
	return s

func _differenze(prima: Dictionary) -> void:
	var dopo := _istantanea()
	var aree := {}
	var piu := false
	var meno := false
	for k in dopo:
		if int(prima.get(k, 0)) != int(dopo[k]):
			aree[k.split("|")[0]] = true
			if int(dopo[k]) > int(prima.get(k, 0)):
				piu = true
			else:
				meno = true
	for k in prima:
		if not dopo.has(k) and int(prima[k]) > 0:
			aree[k.split("|")[0]] = true
			meno = true
	for a in aree:
		mappa.segnala(a)
	if regia.impostazioni.get("animazioni", true):
		if piu:
			Audio.suona("disco", randf_range(0.92, 1.08))
		elif meno:
			Audio.suona("disco_via", randf_range(0.9, 1.0))

# =====================================================================================
# AGGIORNAMENTO DELLA SCHERMATA
# =====================================================================================

func _aggiorna_tutto() -> void:
	if m == null:
		return
	var st: Dictionary = m.st
	mappa.aggiorna(st)
	info_turno.text = tr("epoca_n") % str(st["epoca"]) + " · " + tr("turno_n") % str(st["turno"])
	info_fase.text = tr("fase_" + str(st["fase"]))
	info_mazzo.text = tr("tav_mazzo") % [st["mazzo"].size(), st["scarti"].size()]
	if st["fase"] != fase_vista:
		fase_vista = st["fase"]
		if st["fase"] != "preparazione":
			_striscione(tr("fase_" + str(st["fase"])))
	_barra_civ()
	_registro()
	_decisione()
	if stanza_aperta:
		_pubblica()

func _striscione(t: String) -> void:
	if int(regia.impostazioni.get("velocita", 1)) >= 3:
		return
	striscione.text = t
	var tw := create_tween()
	striscione.modulate.a = 0.0
	tw.tween_property(striscione, "modulate:a", 1.0, 0.35)
	tw.tween_interval(0.9)
	tw.tween_property(striscione, "modulate:a", 0.0, 0.5)
	Audio.suona("corno", 1.0)

func _barra_civ() -> void:
	for c in barra_civ.get_children():
		c.queue_free()
	var st: Dictionary = m.st
	var chi_agisce := ""
	if m.in_attesa():
		chi_agisce = str(st["attesa"]["chi"])
	for c in st["ordine"]:
		var C: Dictionary = st["civ"][c]
		var p := PanelContainer.new()
		var attivo: bool = c == chi_agisce
		var col := Tema.colore_civ(st, c)
		p.add_theme_stylebox_override("panel", Tema.scatola(Color("1f2d3a") if not attivo else Color("3a2f18"), col if not attivo else Tema.ORO, 3 if attivo else 2, 6, 0, 6))
		p.custom_minimum_size.x = 176
		p.tooltip_text = _descrivi_civ(c)
		p.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_mostra_civ(c))
		barra_civ.add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(h)
		var em := TextureRect.new()
		em.texture = Tema.emblema(c)
		em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		em.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		em.custom_minimum_size = Vector2(52, 52)
		em.mouse_filter = MOUSE_FILTER_IGNORE
		if not C["attiva"]:
			em.modulate = Color(0.4, 0.4, 0.4)
		h.add_child(em)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(v)
		var nome := Tema.etichetta(Testi.civ(c), 18, col.lightened(0.35), true)
		nome.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(nome)
		var r1 := Tema.etichetta("%d %s · %d %s" % [C["pv"], tr("pv"), C["tesoro"], tr("tal_breve")], 16, Tema.PERGAMENA)
		r1.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(r1)
		var r2 := Tema.etichetta("%d %s · %d %s · %d %s" % [C["mano"].size(), tr("carte_breve"), m.n_citta(c), tr("citta_breve"), C["pronti"], tr("pronti_breve")], 14, Tema.PERGAMENA_SCURA)
		r2.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(r2)
		if C.get("passato", false) and st["fase"] == "carte":
			nome.text += " · " + tr("ha_passato")

func _descrivi_civ(c: String) -> String:
	var C: Dictionary = m.st["civ"][c]
	return "%s (%s)\n%s: %d · %s: %d\n%s: %d · %s: %d" % [Testi.civ(c), nome_posto(int(C["posto"])), tr("riserva"), C["riserva"], tr("pronti"), C["pronti"],
		tr("talenti"), C["tesoro"], tr("bottino"), C.get("bottino", 0)]

func _registro() -> void:
	var reg: Array = m.st["registro"]
	if reg_visti > reg.size():
		reg_visti = 0
		registro_testo.clear()
	for i in range(reg_visti, reg.size()):
		var e: Dictionary = reg[i]
		var t := Testi.frase(e["k"], e["a"])
		if e["k"] == "log_turno":
			registro_testo.append_text("\n[b]%s[/b]\n" % t)
		else:
			registro_testo.append_text(t + "\n")
		registro_breve.text = t
	reg_visti = reg.size()

func _apri_registro() -> void:
	cassetto.visible = not cassetto.visible

# =====================================================================================
# DECISIONI
# =====================================================================================

func _svuota_prompt() -> void:
	for c in opzioni.get_children():
		c.queue_free()
	conferma.visible = false
	area_ok = []
	mappa.evidenzia([])

func _decisione() -> void:
	if not m.in_attesa():
		_svuota_prompt()
		prompt_titolo.text = ""
		prompt_testo.text = tr("tav_fine") if m.st["fine"] else ""
		_mano(vista_civ)
		return
	var a: Dictionary = m.st["attesa"]
	var posto := posto_di(a["chi"])
	var tipo := tipo_posto(posto)
	var civ: String = a["chi"] if m.st["civ"].has(a["chi"]) else ""
	var locale := tipo == "umano" or (modalita == "ospite" and posto == mio_posto)
	if modalita == "ospite" and posto != mio_posto:
		locale = false
	# di chi si vede la mano
	var umani := _umani_locali()
	if locale:
		var solitario: bool = m.st["scenario"].get("gruppo", "") == "solitario"
		# lo stesso giocatore guida più fazioni (stesso nome nei posti): niente sipario fra le sue mani
		if umano_visibile != "" and int(umano_visibile) < cfg["giocatori"].size() and posto < cfg["giocatori"].size():
			if str(cfg["giocatori"][int(umano_visibile)].get("nome", "a")) == str(cfg["giocatori"][posto].get("nome", "b")):
				solitario = true
		if umani.size() > 1 and not solitario and modalita != "ospite" and umano_visibile != str(posto) and int(a["id"]) != id_mostrato:
			_abbassa_sipario(posto)
			return
		vista_civ = civ if civ != "" else civ_del_posto(posto)
	elif umani.size() == 1 and modalita != "ospite":
		vista_civ = civ_del_posto(umani[0])
	elif umani.is_empty() and modalita != "ospite" and not _servono_telefoni():
		# partita di sole IA: lo spettatore vede la mano di chi sta decidendo
		vista_civ = civ if civ != "" else vista_civ
	elif umani.is_empty() and modalita != "ospite":
		# ci sono giocatori ai telefoni: lo schermo comune non mostra nessuna mano
		vista_civ = ""
	if modalita == "ospite":
		vista_civ = civ_del_posto(mio_posto)
	if int(a["id"]) == id_mostrato and locale:
		return
	id_mostrato = int(a["id"])
	_svuota_prompt()
	var chi_nome := Testi.civ(civ) if civ != "" else nome_posto(posto)
	prompt_titolo.text = chi_nome + ("" if civ == "" else " · " + nome_posto(posto))
	prompt_testo.text = Testi.frase(a["msg"], a["arg"])
	nota_attesa.visible = false
	if not locale:
		var nota := ""
		match tipo:
			"ia":
				nota = tr("tav_pensa") % chi_nome
			"telefono":
				nota = tr("tav_attende_telefono") % nome_posto(posto)
			_:
				nota = tr("tav_attende") % nome_posto(posto)
		prompt_testo.text = nota
		_mano(vista_civ)
		if a["tipo"] in ["area"] or (a["tipo"] == "opzione" and _sono_aree(a["opz"])):
			mappa.evidenzia(a["opz"])
		return
	sel_carte = []
	sel_talenti = 0
	sel_dischi = {}
	sel_architetto = false
	sel_numero = int(a["extra"].get("min", 0)) if a["tipo"] == "numero" else 0
	Audio.suona("clic", 1.3)
	match a["tipo"]:
		"opzione":
			if a["msg"] == "msg_turno_carte":
				_turno_carte(a)
			elif _sono_aree(a["opz"]):
				_scelta_area(a)
			else:
				_scelta_pulsanti(a)
		"area":
			_scelta_area(a)
		"carta":
			_scelta_carta(a)
		"carte":
			_scelta_carte(a)
		"perdita":
			_scelta_perdita(a)
		"paga_merav":
			_scelta_pagamento(a)
		"numero":
			_scelta_numero(a)
		_:
			_scelta_pulsanti(a)

func _umani_locali() -> Array:
	var r := []
	var g: Array = cfg.get("giocatori", [])
	for i in g.size():
		if g[i].get("tipo", "") == "umano":
			r.append(i)
	return r

func _sono_aree(opz: Array) -> bool:
	var una := false
	for o in opz:
		if o is String and o == "":
			continue
		if not (o is String) or not Dati.aree.has(o):
			return false
		una = true
	return una

func _abbassa_sipario(posto: int) -> void:
	sipario_testo.text = tr("sipario_tocca") % nome_posto(posto)
	sipario.set_meta("posto", posto)
	sipario.visible = true
	_mano("")

func _alza_sipario() -> void:
	umano_visibile = str(sipario.get_meta("posto"))
	sipario.visible = false
	id_mostrato = -1
	_decisione()

func _rispondi(v) -> void:
	var a: Dictionary = m.st["attesa"] if m and m.in_attesa() else {}
	if a.is_empty():
		return
	if modalita == "ospite":
		regia.rete.azione("r", {"id": int(a["id"]), "v": v})
		_svuota_prompt()
		prompt_testo.text = tr("tav_inviata")
		return
	_applica(v, int(a["id"]))

# ---- turno delle carte: le carte sono i comandi
func _turno_carte(a: Dictionary) -> void:
	var giocabili := []
	var merav := []
	for o in a["opz"]:
		var s := str(o)
		if s.begins_with("carta:"):
			giocabili.append(int(s.substr(6)))
		elif s.begins_with("merav:"):
			merav.append(int(s.substr(6)))
	_mano(vista_civ, giocabili, func(id): _rispondi("carta:" + str(id)), merav, func(w): _rispondi("merav:" + str(w)))
	var passa := Tema.pulsante(tr("opz_passa"), 24, 200)
	passa.pressed.connect(func(): _rispondi("passa"))
	opzioni.add_child(passa)
	if giocabili.is_empty() and merav.is_empty():
		prompt_testo.text += "\n" + tr("tav_nessuna_giocabile")

func _scelta_area(a: Dictionary) -> void:
	area_ok = []
	for o in a["opz"]:
		if str(o) != "":
			area_ok.append(o)
	mappa.evidenzia(area_ok)
	if a["opz"].has(""):
		var b := Tema.pulsante(tr("basta"), 20)
		b.pressed.connect(func(): _rispondi(""))
		opzioni.add_child(b)
	# elenco anche a parole: utile su schermi piccoli e per l'accessibilità
	if area_ok.size() <= 14:
		for o in area_ok:
			var b := Button.new()
			b.text = Dati.nome_area(o)
			b.add_theme_font_size_override("font_size", 17)
			b.mouse_entered.connect(func(): mappa.segnala(o))
			b.pressed.connect(func(): _rispondi(o))
			opzioni.add_child(b)
	_mano(vista_civ)

func _area_premuta(ar: String) -> void:
	if not m or not m.in_attesa():
		return
	var a: Dictionary = m.st["attesa"]
	if a["tipo"] == "paga_merav" and _locale_ora():
		var c: String = a["chi"]
		var gia := int(sel_dischi.get(ar, 0))
		if m.n(ar, c) > gia:
			sel_dischi[ar] = gia + 1
			_aggiorna_pagamento(a)
		return
	if area_ok.has(ar) and _locale_ora():
		_rispondi(ar)

func _locale_ora() -> bool:
	if not m.in_attesa():
		return false
	var p := posto_di(m.st["attesa"]["chi"])
	if modalita == "ospite":
		return p == mio_posto
	return tipo_posto(p) == "umano" and not sipario.visible

func _scelta_pulsanti(a: Dictionary) -> void:
	for o in a["opz"]:
		var b := Tema.pulsante(Testi.opzione(o, a["msg"]), 20)
		b.pressed.connect(func(): _rispondi(o))
		opzioni.add_child(b)
	_mano(vista_civ)

func _scelta_carta(a: Dictionary) -> void:
	var ids := []
	for o in a["opz"]:
		if int(o) > 0:
			ids.append(int(o))
	if a["opz"].has(0):
		var b := Tema.pulsante(tr("nessuna"), 20)
		b.pressed.connect(func(): _rispondi(0))
		opzioni.add_child(b)
	var mano: Array = m.st["civ"][vista_civ]["mano"] if vista_civ != "" else []
	var tutte_in_mano := true
	for id in ids:
		if not mano.has(id):
			tutte_in_mano = false
	if tutte_in_mano:
		_mano(vista_civ, ids, func(id): _rispondi(id))
	else:
		_mano_scelta(ids, func(id): _rispondi(id))

func _scelta_carte(a: Dictionary) -> void:
	var ids: Array = a["opz"]
	var e: Dictionary = a["extra"]
	var cb := func(id):
		if sel_carte.has(id):
			sel_carte.erase(id)
		elif sel_carte.size() < int(e.get("max", 99)):
			sel_carte.append(id)
		_aggiorna_carte(a)
	var mano: Array = m.st["civ"][vista_civ]["mano"] if vista_civ != "" else []
	var tutte := true
	for id in ids:
		if not mano.has(id):
			tutte = false
	if tutte:
		_mano(vista_civ, ids, cb)
	else:
		_mano_scelta(ids, cb)
	conferma.visible = true
	_aggiorna_carte(a)

func _aggiorna_carte(a: Dictionary) -> void:
	var e: Dictionary = a["extra"]
	var mn := int(e.get("min", 0))
	var mx := int(e.get("max", 99))
	conferma.text = tr("conferma_n") % [sel_carte.size(), mx if mx < 99 else a["opz"].size()]
	conferma.disabled = sel_carte.size() < mn or sel_carte.size() > mx
	for c in mano_box.get_children():
		if c is CartaUI:
			c.scelta = sel_carte.has(c.id)
			c.queue_redraw()

func _scelta_perdita(a: Dictionary) -> void:
	var e: Dictionary = a["extra"]
	var n := int(e["n"])
	var tesoro := int(e["tesoro"])
	mappa.evidenzia([e.get("area", "")])
	if e.get("area", "") != "":
		mappa.porta_a(e["area"])
	if tesoro > 0:
		opzioni.add_child(_stepper(tr("tav_paga_talenti"), func(): return sel_talenti, func(k):
			sel_talenti = clamp(sel_talenti + k, 0, min(tesoro, n - sel_carte.size()))
			_aggiorna_perdita(a)))
	_mano(vista_civ, e["mano"], func(id):
		if sel_carte.has(id):
			sel_carte.erase(id)
		elif sel_carte.size() + sel_talenti < n:
			sel_carte.append(id)
		_aggiorna_perdita(a))
	conferma.visible = true
	_aggiorna_perdita(a)

func _aggiorna_perdita(a: Dictionary) -> void:
	var n := int(a["extra"]["n"])
	var salvati := sel_talenti + sel_carte.size()
	conferma.text = tr("tav_perdi_salvi") % [n - salvati, salvati]
	conferma.disabled = false
	for c in opzioni.get_children():
		if c.has_meta("aggiorna"):
			c.get_meta("aggiorna").call()
	for c in mano_box.get_children():
		if c is CartaUI:
			c.scelta = sel_carte.has(c.id)
			c.queue_redraw()

func _stepper(nome: String, leggi: Callable, cambia: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Tema.etichetta(nome, 19, Tema.INCHIOSTRO)
	h.add_child(l)
	var meno := Tema.pulsante("-", 22, 46)
	var val := Tema.etichetta(str(leggi.call()), 22, Tema.INCHIOSTRO, true)
	val.custom_minimum_size.x = 34
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var piu := Tema.pulsante("+", 22, 46)
	meno.pressed.connect(func(): cambia.call(-1))
	piu.pressed.connect(func(): cambia.call(1))
	h.add_child(meno)
	h.add_child(val)
	h.add_child(piu)
	h.set_meta("aggiorna", func(): val.text = str(leggi.call()))
	return h

func _scelta_pagamento(a: Dictionary) -> void:
	var c: String = a["chi"]
	var C: Dictionary = m.st["civ"][c]
	var mie := m.aree_di(c)
	mappa.evidenzia(mie)
	var aiuto := Tema.etichetta(tr("tav_paga_spiega"), 16, Tema.INCHIOSTRO)
	aiuto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aiuto.custom_minimum_size.x = 590
	opzioni.add_child(aiuto)
	if int(C["tesoro"]) > 0:
		opzioni.add_child(_stepper(tr("talenti"), func(): return sel_talenti, func(k):
			sel_talenti = clamp(sel_talenti + k, 0, int(C["tesoro"]))
			_aggiorna_pagamento(a)))
	if C["mano"].has(95):
		var arch := CheckButton.new()
		arch.text = tr("tav_architetto")
		arch.add_theme_color_override("font_color", Tema.INCHIOSTRO)
		arch.toggled.connect(func(x):
			sel_architetto = x
			_aggiorna_pagamento(a))
		opzioni.add_child(arch)
	var azzera := Tema.pulsante(tr("tav_azzera"), 17)
	azzera.pressed.connect(func():
		sel_dischi = {}
		sel_carte = []
		sel_talenti = 0
		_aggiorna_pagamento(a))
	opzioni.add_child(azzera)
	var riepilogo := Tema.etichetta("", 17, Tema.TERRACOTTA)
	riepilogo.name = "Riepilogo"
	riepilogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riepilogo.custom_minimum_size.x = 590
	opzioni.add_child(riepilogo)
	var carte: Array = C["mano"].duplicate()
	_mano(vista_civ, carte, func(id):
		if sel_architetto and id == 95:
			return
		if sel_carte.has(id):
			sel_carte.erase(id)
		else:
			sel_carte.append(id)
		_aggiorna_pagamento(a))
	conferma.visible = true
	_aggiorna_pagamento(a)

func _valore_pagamento() -> Dictionary:
	var dischi := []
	for ar in sel_dischi:
		for i in int(sel_dischi[ar]):
			dischi.append(ar)
	return {"dischi": dischi, "t": sel_talenti, "c": sel_carte.duplicate(), "architetto": sel_architetto}

func _aggiorna_pagamento(a: Dictionary) -> void:
	var v := _valore_pagamento()
	var costo := 3 if sel_architetto else 5
	var tot: int = v["dischi"].size() + int(v["t"]) + v["c"].size()
	var parti := []
	for ar in sel_dischi:
		parti.append("%s ×%d" % [Dati.nome_area(ar), sel_dischi[ar]])
	var r = opzioni.get_node_or_null("Riepilogo")
	if r:
		r.text = tr("tav_paga_totale") % [tot, costo] + ("  —  " + ", ".join(parti) if parti.size() > 0 else "")
	var err: String = m.eff.valida_pagamento(a, v)
	conferma.text = tr("conferma") if err == "" else tr("tav_paga_manca")
	conferma.disabled = err != ""
	for c in opzioni.get_children():
		if c.has_meta("aggiorna"):
			c.get_meta("aggiorna").call()
	for c in mano_box.get_children():
		if c is CartaUI:
			c.scelta = sel_carte.has(c.id)
			c.queue_redraw()

func _scelta_numero(a: Dictionary) -> void:
	var e: Dictionary = a["extra"]
	opzioni.add_child(_stepper(tr("msg_quanti"), func(): return sel_numero, func(k):
		sel_numero = clamp(sel_numero + k, int(e["min"]), int(e["max"]))
		for c in opzioni.get_children():
			if c.has_meta("aggiorna"):
				c.get_meta("aggiorna").call()))
	conferma.visible = true
	conferma.text = tr("conferma")
	conferma.disabled = false
	_mano(vista_civ)

func _conferma() -> void:
	var a: Dictionary = m.st["attesa"] if m.in_attesa() else {}
	if a.is_empty():
		return
	match a["tipo"]:
		"carte":
			_rispondi(sel_carte.duplicate())
		"perdita":
			_rispondi({"t": sel_talenti, "c": sel_carte.duplicate()})
		"paga_merav":
			_rispondi(_valore_pagamento())
		"numero":
			_rispondi(sel_numero)

# =====================================================================================
# MANO
# =====================================================================================

func _svuota_mano() -> void:
	for x in mano_box.get_children():
		mano_box.remove_child(x)
		x.queue_free()

func _dim_carta() -> Vector2:
	var h: float = mano_scorri.size.y - 6.0
	if h < 120.0:
		h = 230.0
	return Vector2(h * 5.0 / 7.0, h)

## Mostra la mano di una civiltà; attive: carte cliccabili; extra: Meraviglie costruibili in coda
var _ultima_mano: Array = []
var _rifai_mano := false

func _mano_ridimensionata() -> void:
	if _rifai_mano or _ultima_mano.is_empty():
		return
	_rifai_mano = true
	await get_tree().process_frame
	_rifai_mano = false
	if _ultima_mano.size() == 5:
		callv("_mano", _ultima_mano)
	elif _ultima_mano.size() == 2:
		callv("_mano_scelta", _ultima_mano)

func _mano(c: String, attive: Array = [], azione: Callable = Callable(), merav: Array = [], azione_m: Callable = Callable()) -> void:
	_ultima_mano = [c, attive, azione, merav, azione_m]
	_svuota_mano()
	if c == "" or not m.st["civ"].has(c):
		mano_titolo.text = ""
		return
	var C: Dictionary = m.st["civ"][c]
	mano_titolo.text = tr("tav_mano_di") % Testi.civ(c)
	var dim := _dim_carta()
	var larghezza: float = C["mano"].size() * (dim.x + 10) + (dim.y * 1.4 + 10 if merav.size() > 0 else 0.0) + C["invest"].size() * (dim.x * 0.8 + 10) + (20 if C["invest"].size() > 0 else 0)
	var disponibile: float = max(400.0, mano_scorri.size.x - 30.0) * 0.97
	if larghezza > disponibile:
		dim *= max(0.5, disponibile / larghezza)
	for id in C["mano"]:
		var k := CartaUI.new(int(id))
		k.custom_minimum_size = dim
		k.size_flags_vertical = SIZE_SHRINK_CENTER
		k.attiva = attive.has(int(id))
		k.spenta = not attive.is_empty() and not k.attiva
		if k.attiva and azione.is_valid():
			k.premuta.connect(func(_x): azione.call(int(id)))
		k.ingrandisci.connect(func(x): _ingrandisci(x.id, false))
		mano_box.add_child(k)
	if not merav.is_empty():
		# una sola tessera (il dorso delle Meraviglie): toccandola si scelgono le Meraviglie costruibili
		var k := CartaUI.new(0, true, true)
		k.custom_minimum_size = Vector2(dim.y * 1.4, dim.y)
		k.size_flags_vertical = SIZE_SHRINK_CENTER
		k.attiva = true
		k.tooltip_text = tr("tav_costruisci_merav") % merav.size()
		k.premuta.connect(func(_x): _scegli_meraviglia(merav, azione_m))
		var et := Tema.etichetta(tr("tav_costruisci_merav") % merav.size(), int(max(14.0, dim.y * 0.09)), Color.WHITE, true)
		et.add_theme_constant_override("outline_size", 8)
		et.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		et.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		et.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		et.mouse_filter = MOUSE_FILTER_IGNORE
		# fascia scura dietro la scritta, per coprire le parole stampate sul dorso
		var fascia := StyleBoxFlat.new()
		fascia.bg_color = Color(0.06, 0.1, 0.14, 0.82)
		et.add_theme_stylebox_override("normal", fascia)
		et.anchor_top = 0.36
		et.anchor_bottom = 0.64
		k.add_child(et)
		mano_box.add_child(k)
	if not C["invest"].is_empty():
		var sep := VSeparator.new()
		mano_box.add_child(sep)
		for id in C["invest"]:
			var k := CartaUI.new(int(id))
			k.custom_minimum_size = dim * 0.8
			k.size_flags_vertical = SIZE_SHRINK_CENTER
			k.set_meta("dischi", int(C["invest"][id]))
			k.tooltip_text = tr("tav_investita") % int(C["invest"][id])
			k.ingrandisci.connect(func(x): _ingrandisci(x.id, false))
			mano_box.add_child(k)
			var badge := Tema.etichetta(str(int(C["invest"][id])), 22, Color.WHITE, true)
			badge.add_theme_constant_override("outline_size", 6)
			badge.add_theme_color_override("font_outline_color", Tema.colore_civ(m.st, c).darkened(0.3))
			badge.position = Vector2(8, 4)
			k.add_child(badge)

## Finestra delle Meraviglie costruibili: toccare una carta la costruisce
func _scegli_meraviglia(merav: Array, azione_m: Callable) -> void:
	var v := _finestra(tr("tav_scegli_merav"), 1500)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 14)
	v.add_child(h)
	for w in merav:
		var k := CartaUI.new(int(w), true)
		k.custom_minimum_size = Vector2(340, 243)
		k.attiva = true
		k.premuta.connect(func(_x):
			chiudi_finestre()
			azione_m.call(int(w)))
		k.ingrandisci.connect(func(x): _ingrandisci(x.id, true))
		h.add_child(k)

## Carte da scegliere che non sono in mano (pescate, di un avversario...)
func _mano_scelta(ids: Array, azione: Callable) -> void:
	_ultima_mano = [ids, azione]
	_svuota_mano()
	mano_titolo.text = tr("tav_scegli_carta")
	var dim := _dim_carta()
	for id in ids:
		var k := CartaUI.new(int(id))
		k.custom_minimum_size = dim
		k.size_flags_vertical = SIZE_SHRINK_CENTER
		k.attiva = true
		k.premuta.connect(func(_x): azione.call(int(id)))
		k.ingrandisci.connect(func(x): _ingrandisci(x.id, false))
		mano_box.add_child(k)

func _ingrandisci(id: int, merav: bool) -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.add_child(fondo)
	overlay.mouse_filter = MOUSE_FILTER_STOP
	var k := CartaUI.new(id, merav)
	var h: float = size.y * 0.78
	k.custom_minimum_size = Vector2(h * 1.4, h) if k.orizzontale() else Vector2(h * 5.0 / 7.0, h)
	k.size = k.custom_minimum_size
	k.position = (size - k.size) * 0.5
	k.mouse_filter = MOUSE_FILTER_IGNORE
	fondo.add_child(k)
	fondo.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			fondo.queue_free()
			overlay.mouse_filter = MOUSE_FILTER_IGNORE)

# =====================================================================================
# FINESTRE: MERAVIGLIE, CIVILTÀ, MENU
# =====================================================================================

func _finestra(titolo_: String, larg := 1400.0) -> VBoxContainer:
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.add_child(fondo)
	overlay.mouse_filter = MOUSE_FILTER_STOP
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Tema.PERGAMENA, Tema.BRONZO, 3, 10, 14, 24))
	p.custom_minimum_size.x = Tema.larghezza(self, larg)
	p.set_anchors_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	fondo.add_child(p)
	Tema.adatta(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := Tema.titolo(titolo_, 32, Tema.INCHIOSTRO)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	var x := Tema.pulsante(tr("chiudi"), 18)
	x.pressed.connect(func(): chiudi_finestre())
	h.add_child(x)
	return v

func chiudi_finestre() -> void:
	for c in overlay.get_children():
		c.queue_free()
	overlay.mouse_filter = MOUSE_FILTER_IGNORE

func _mostra_meraviglie() -> void:
	var v := _finestra(tr("tav_meraviglie"), 1500)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 14)
	v.add_child(h)
	for w in Dati.meraviglie:
		var M: Dictionary = m.st["merav"][str(w)]
		var col := VBoxContainer.new()
		h.add_child(col)
		var k := CartaUI.new(int(w), true)
		k.custom_minimum_size = Vector2(320, 228) if k.orizzontale() else Vector2(164, 228)
		k.spenta = M["stato"] == "sepolta"
		k.ingrandisci.connect(func(x): _ingrandisci(x.id, true))
		k.premuta.connect(func(x): _ingrandisci(x.id, true))
		col.add_child(k)
		var stato := tr("merav_" + str(M["stato"]))
		if M["civ"] != "":
			stato += "\n" + Testi.civ(M["civ"]) + ((" · " + Dati.nome_area(M["area"])) if M["area"] != "" else "")
		var l := Tema.etichetta(stato, 17, Tema.INCHIOSTRO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 200
		col.add_child(l)

func _mostra_civ(c: String) -> void:
	var v := _finestra(Testi.civ(c) + " · " + nome_posto(int(m.st["civ"][c]["posto"])), 1300)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var img := TextureRect.new()
	img.texture = load("res://assets/civs/%s.webp" % c)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(560, 420)
	h.add_child(img)
	var t := Tema.etichetta(Enciclopedia.testo_civilta(c) + "\n\n" + _descrivi_civ(c), 19, Tema.INCHIOSTRO)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 640
	h.add_child(t)

func _menu_partita() -> void:
	pausa = true
	var v := _finestra(tr("tav_menu"), 620)
	var voci := [
		["tav_riprendi", func(): pass],
		["tav_salva_esci", func():
			_salva()
			_chiudi_stanza()
			regia.mostra_menu()],
		["tav_telefoni", func(): _pannello_telefoni()],
		["tav_scarica_log", func(): _scarica_log()],
		["menu_opzioni", func(): _opzioni_rapide()],
		["tav_abbandona", func():
			regia.cancella_partita()
			_chiudi_stanza()
			regia.mostra_menu()],
	]
	for x in voci:
		var b := Tema.pulsante(tr(x[0]), 24, 520)
		var az: Callable = x[1]
		b.pressed.connect(func():
			chiudi_finestre()
			pausa = false
			az.call())
		v.add_child(b)

func _opzioni_rapide() -> void:
	pausa = true
	var v := _finestra(tr("menu_opzioni"), 700)
	var imp: Dictionary = regia.impostazioni
	var vel := OptionButton.new()
	for k in ["vel_lenta", "vel_normale", "vel_veloce", "vel_istantanea"]:
		vel.add_item(tr(k))
	vel.selected = int(imp["velocita"])
	vel.item_selected.connect(func(i):
		imp["velocita"] = i
		regia.salva_impostazioni())
	v.add_child(Tema.etichetta(tr("opz_velocita"), 20, Tema.INCHIOSTRO))
	v.add_child(vel)
	var nomi := CheckButton.new()
	nomi.text = tr("opz_nomi_aree")
	nomi.add_theme_color_override("font_color", Tema.INCHIOSTRO)
	nomi.button_pressed = mappa.mostra_nomi
	nomi.toggled.connect(func(x):
		mappa.mostra_nomi = x
		mappa.queue_redraw())
	v.add_child(nomi)
	var ok := Tema.pulsante(tr("ok"), 22)
	ok.pressed.connect(func():
		chiudi_finestre()
		pausa = false)
	v.add_child(ok)

# =====================================================================================
# SALVATAGGIO, LOG, FINE PARTITA, REPLAY
# =====================================================================================

func _salva() -> void:
	salvataggi_da = 0
	if modalita != "partita" or m == null or tutorial != null:
		return
	if m.st["fine"]:
		regia.cancella_partita()
		return
	regia.salva_partita({"cfg": cfg, "motore": m.salva(), "posti_uid": posti_uid, "quando": Time.get_datetime_string_from_system()})

func _log_partita() -> Dictionary:
	return {
		"gioco": "Ancient Civilizations of the Inner Sea", "formato": "innersea-log-1", "versione_motore": Motore.VERSIONE_SALVATAGGIO,
		"cfg": m.st["cfg"], "seme": m.st["seme"], "storia": m.st["storia"], "classifica": m.st["classifica"],
		"pv_per_turno": m.st["statistiche"]["pv_per_turno"], "registro": m.st["registro"], "fine": m.st["fine"],
		"quando": Time.get_datetime_string_from_system(),
	}

func _scarica_log() -> void:
	var nome := "innersea_log_%s.json" % Time.get_datetime_string_from_system().replace(":", "-")
	var dove: String = regia.rete.scarica(nome, JSON.stringify(_log_partita(), " "))
	if dove != "":
		var v := _finestra(tr("tav_scarica_log"), 900)
		var l := Tema.etichetta(tr("log_salvato_in") % dove, 18, Tema.INCHIOSTRO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)

func _fine_partita() -> void:
	_salva()
	Audio.suona("vittoria")
	var f := Fine.new(self)
	overlay.add_child(f)
	overlay.mouse_filter = MOUSE_FILTER_STOP
	if stanza_aperta:
		_pubblica()

func avvia_replay() -> void:
	chiudi_finestre()
	replay_storia = m.st["storia"].duplicate()
	m.libera()
	m = Motore.new()
	m.nuova_partita(m_cfg_replay())
	modalita = "replay"
	replay_i = 0
	reg_visti = 0
	registro_testo.clear()
	_istantanea()
	_aggiorna_tutto()
	prompt_titolo.text = tr("replay_titolo")
	prompt_testo.text = tr("replay_spiega")
	var stop := Tema.pulsante(tr("replay_ferma"), 20)
	stop.pressed.connect(func():
		modalita = "partita"
		_fine_partita_da_replay())
	opzioni.add_child(stop)

var _cfg_replay: Dictionary = {}
func m_cfg_replay() -> Dictionary:
	if _cfg_replay.is_empty():
		_cfg_replay = cfg.duplicate(true)
	return _cfg_replay

## Replay continuo: le decisioni scorrono senza fermarsi, solo le mappe animano i cambiamenti
func _passo_replay(d: float) -> void:
	replay_tempo += d
	var ritmo := 0.12
	while replay_tempo >= ritmo:
		replay_tempo -= ritmo
		if replay_i >= replay_storia.size() or not m.in_attesa():
			modalita = "partita"
			fine_mostrata = false
			return
		var prima := _istantanea()
		m.rispondi(replay_storia[replay_i][2])
		replay_i += 1
		_differenze(prima)
		mappa.aggiorna(m.st)
		_barra_civ()
		_registro()
		info_turno.text = tr("epoca_n") % str(m.st["epoca"]) + " · " + tr("turno_n") % str(m.st["turno"])
		info_fase.text = tr("fase_" + str(m.st["fase"]))

func _fine_partita_da_replay() -> void:
	while replay_i < replay_storia.size() and m.in_attesa():
		m.rispondi(replay_storia[replay_i][2])
		replay_i += 1
	fine_mostrata = false
	_aggiorna_tutto()

# =====================================================================================
# RETE: TELEFONI, TV, OSPITI
# =====================================================================================

func _servono_telefoni() -> bool:
	for g in cfg.get("giocatori", []):
		if g.get("tipo", "") == "telefono":
			return true
	return false

func _apri_stanza() -> void:
	if stanza_aperta or not regia.rete.web:
		return
	stanza_aperta = true
	regia.rete.avvia(salvata.get("stanza", ""))

func _chiudi_stanza() -> void:
	if stanza_aperta:
		regia.rete.chiudi()
		stanza_aperta = false

func _evento_rete(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			salvata["stanza"] = e.get("codice", "")
			_pubblica(true)
			if _servono_telefoni():
				_pannello_telefoni()
		"entra":
			_assegna_posto(str(e.get("uid", "")), str(e.get("nome", "")))
		"azione":
			_azione_remota(str(e.get("uid", "")), e.get("k", ""), e.get("p", ""))
		"dentro":
			mio_posto = -1
		"stato":
			if modalita == "ospite":
				_stato_ospite(str(e.get("j", "")))

func _assegna_posto(uid: String, nome: String) -> void:
	for p in posti_uid:
		if posti_uid[p] == uid:
			_pubblica(true)
			return
	var g: Array = cfg["giocatori"]
	# prima il posto con lo stesso nome, poi il primo posto «telefono» libero
	var scelto := -1
	for i in g.size():
		if g[i].get("tipo", "") == "telefono" and not posti_uid.has(i) and str(g[i]["nome"]).to_lower() == nome.to_lower():
			scelto = i
	if scelto < 0:
		for i in g.size():
			if g[i].get("tipo", "") == "telefono" and not posti_uid.has(i):
				scelto = i
				break
	if scelto >= 0:
		posti_uid[scelto] = uid
		id_mostrato = -1
		_aggiorna_tutto()
		# il pannello dei telefoni si aggiorna, e si chiude da solo quando tutti i posti sono collegati
		var aperto := false
		for c in overlay.get_children():
			if c.has_meta("telefoni"):
				aperto = true
		if aperto:
			chiudi_finestre()
			if _telefoni_mancanti() > 0:
				_pannello_telefoni()
	_pubblica(true)

func _telefoni_mancanti() -> int:
	var k := 0
	var g: Array = cfg["giocatori"]
	for i in g.size():
		if g[i].get("tipo", "") == "telefono" and not posti_uid.has(i):
			k += 1
	return k

func _azione_remota(uid: String, k, p) -> void:
	if k != "r" or m == null or not m.in_attesa():
		return
	var d = JSON.parse_string(str(p)) if p is String else p
	if not (d is Dictionary):
		return
	var a: Dictionary = m.st["attesa"]
	var posto := posto_di(a["chi"])
	if posti_uid.get(posto, "") != uid:
		return
	var v = d.get("v")
	# i numeri arrivano dal JSON come decimali: le carte e le quantità sono interi
	v = _interi(v)
	var err := _applica(v, int(d.get("id", -1)))
	if err != "":
		_pubblica(true)

func _interi(v):
	if v is float and v == floor(v):
		return int(v)
	if v is Array:
		var r := []
		for x in v:
			r.append(_interi(x))
		return r
	if v is Dictionary:
		var r := {}
		for k in v:
			r[k] = _interi(v[k])
		return r
	return v

## Stato pubblicato nella stanza: quello del motore (senza la cronologia lunga) e una vista pronta per i telefoni
func _pubblica(forza := false) -> void:
	if not stanza_aperta or m == null:
		return
	var id := int(m.st["attesa"].get("id", -1)) if m.in_attesa() else -1
	if not forza and id == pubblicato_id:
		return
	pubblicato_id = id
	var s := m.st.duplicate(false)
	s.erase("registro")
	s.erase("storia")
	s.erase("statistiche")
	s.erase("pila")
	var vista := {"v": 1, "lingua": TranslationServer.get_locale(), "posti_uid": posti_uid, "registro": _ultime_righe(14),
		"attesa_testo": Testi.frase(m.st["attesa"]["msg"], m.st["attesa"]["arg"]) if m.in_attesa() else "",
		"etichette": _etichette_opzioni(), "classifica": m.st["classifica"], "fine": m.st["fine"]}
	regia.rete.stato({"st": s, "vista": vista})

func _ultime_righe(n: int) -> Array:
	var r := []
	var reg: Array = m.st["registro"]
	for i in range(max(0, reg.size() - n), reg.size()):
		r.append(Testi.frase(reg[i]["k"], reg[i]["a"]))
	return r

func _etichette_opzioni() -> Array:
	if not m.in_attesa():
		return []
	var a: Dictionary = m.st["attesa"]
	var r := []
	for o in a["opz"]:
		r.append(Testi.opzione(o, a["msg"]))
	return r

func _pannello_telefoni() -> void:
	if not regia.rete.web:
		var v0 := _finestra(tr("tav_telefoni"), 900)
		var l0 := Tema.etichetta(tr("tel_solo_web"), 19, Tema.INCHIOSTRO)
		l0.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v0.add_child(l0)
		return
	if not stanza_aperta:
		_apri_stanza()
		return
	var v := _finestra(tr("tav_telefoni"), 1100)
	overlay.get_child(overlay.get_child_count() - 1).set_meta("telefoni", true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	v.add_child(h)
	var q := QR.new()
	q.dati = regia.rete.qr(regia.rete.url)
	q.custom_minimum_size = Vector2(360, 360)
	h.add_child(q)
	var col := VBoxContainer.new()
	h.add_child(col)
	col.add_child(Tema.titolo(tr("tel_codice") % regia.rete.codice, 40, Tema.TERRACOTTA))
	var l := Tema.etichetta(tr("tel_spiega") % regia.rete.url + "\n" + tr("tel_tv") % regia.rete.url.replace("telefono.html?", "telefono.html?tv=1&"), 19, Tema.INCHIOSTRO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 620
	col.add_child(l)
	var g: Array = cfg["giocatori"]
	for i in g.size():
		if g[i].get("tipo", "") == "telefono":
			var stato := tr("tel_collegato") if posti_uid.has(i) else tr("tel_in_attesa")
			col.add_child(Tema.etichetta("%s: %s" % [g[i]["nome"], stato], 20, Tema.INCHIOSTRO))
	var avviso := Tema.etichetta(tr("tel_avviso_mani"), 15, Tema.BRONZO)
	avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	avviso.custom_minimum_size.x = 620
	col.add_child(avviso)

# ---- ospite: un altro schermo con il gioco completo, collegato alla stanza di chi ospita
func _avvia_ospite() -> void:
	regia.rete.evento.connect(_evento_rete)
	prompt_titolo.text = tr("ospite_collego") % cfg["ospite"]
	regia.rete.entra(cfg["ospite"], cfg.get("nome", tr("giocatore")), 0)

func _stato_ospite(j: String) -> void:
	var d = JSON.parse_string(j)
	if not (d is Dictionary) or not d.has("st"):
		return
	# i numeri arrivano dal JSON come decimali: epoche, turni, dischi e carte tornano interi
	var s: Dictionary = _interi(d["st"])
	s["registro"] = []
	s["storia"] = []
	s["statistiche"] = {"pv_per_turno": [], "azioni": 0}
	s["pila"] = []
	if m == null:
		m = Motore.new()
	m.st = s
	cfg = s["cfg"]
	Testi.nomi = s.get("scenario", {}).get("nomi", {})
	var vista: Dictionary = d.get("vista", {})
	mio_posto = -1
	var pu: Dictionary = vista.get("posti_uid", {})
	for p in pu:
		if str(pu[p]) == regia.rete.uid:
			mio_posto = int(p)
	id_mostrato = -1
	mappa.aggiorna(s)
	_barra_civ()
	info_turno.text = tr("epoca_n") % str(s["epoca"]) + " · " + tr("turno_n") % str(s["turno"])
	info_fase.text = tr("fase_" + str(s["fase"]))
	var righe: Array = vista.get("registro", [])
	registro_testo.clear()
	for r in righe:
		registro_testo.append_text(str(r) + "\n")
	if righe.size() > 0:
		registro_breve.text = str(righe[-1])
	if mio_posto < 0:
		prompt_titolo.text = tr("ospite_spettatore")
		prompt_testo.text = tr("ospite_nessun_posto")
		_svuota_prompt()
		return
	_decisione()


func _exit_tree() -> void:
	if m:
		m.libera()
