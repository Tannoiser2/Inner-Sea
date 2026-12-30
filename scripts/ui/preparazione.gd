## Preparazione della partita: scenario a sinistra, menu dei posti a destra.
## Per ogni posto: nome (modificabile), Umano / Telefono / IA (forza e carattere) / Nessuno, colore, civiltà.
class_name Preparazione
extends Control

var regia
var scenario := "base_4"
var posti: Array = []          # [{nome, tipo, livello, personalita, colore, civ}]
var lista_scen: VBoxContainer
var griglia: VBoxContainer
var descrizione: Label
var titolo_scen: Label
var seme_campo: LineEdit
var avvia_btn: Button
var avviso: Label
const FILE := "user://ultima_preparazione.json"
const TIPI := ["umano", "telefono", "ia", "bot", "nessuno"]
const LIVELLI := ["facile", "normale", "difficile", "esperto"]

func _init(r) -> void:
	regia = r

func _ready() -> void:
	Main.sfondo(self, 0.6)
	_ricorda()
	var fuori := MarginContainer.new()
	fuori.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		fuori.add_theme_constant_override("margin_" + k, 28)
	add_child(fuori)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	fuori.add_child(v)
	var testa := HBoxContainer.new()
	v.add_child(testa)
	var ind := Tema.pulsante(tr("indietro"), 22)
	ind.pressed.connect(func(): regia.mostra_menu())
	testa.add_child(ind)
	var tt := Tema.titolo(tr("prep_titolo"), 40)
	tt.size_flags_horizontal = SIZE_EXPAND_FILL
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testa.add_child(tt)
	var guida := Tema.pulsante(tr("menu_regolamento"), 20)
	guida.pressed.connect(func(): regia.mostra_regolamento("preparazione"))
	testa.add_child(guida)
	var corpo := BoxContainer.new()
	corpo.vertical = get_viewport_rect().size.x < 1300
	corpo.size_flags_vertical = SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 20)
	v.add_child(corpo)
	# --- scenari
	var ps := _carta_pergamena()
	ps.custom_minimum_size.x = 0 if corpo.vertical else (440 if get_viewport_rect().size.x < 1700 else 560)
	corpo.add_child(ps)
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 6)
	ps.add_child(vs)
	vs.add_child(Tema.titolo(tr("prep_scenario"), 28, Tema.INCHIOSTRO))
	lista_scen = VBoxContainer.new()
	lista_scen.add_theme_constant_override("separation", 3)
	lista_scen.size_flags_vertical = SIZE_EXPAND_FILL
	vs.add_child(lista_scen)
	_lista_scenari()
	# --- dettagli e posti
	var pd := _carta_pergamena()
	pd.size_flags_horizontal = SIZE_EXPAND_FILL
	corpo.add_child(pd)
	var vd := VBoxContainer.new()
	vd.add_theme_constant_override("separation", 10)
	pd.add_child(vd)
	titolo_scen = Tema.titolo("", 30, Tema.INCHIOSTRO)
	titolo_scen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titolo_scen.custom_minimum_size.x = 200
	vd.add_child(titolo_scen)
	descrizione = Tema.etichetta("", 19, Tema.INCHIOSTRO)
	descrizione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descrizione.custom_minimum_size.x = 400
	vd.add_child(descrizione)
	vd.add_child(HSeparator.new())
	vd.add_child(Tema.titolo(tr("prep_posti"), 26, Tema.INCHIOSTRO))
	griglia = VBoxContainer.new()
	griglia.add_theme_constant_override("separation", 8)
	griglia.size_flags_vertical = SIZE_EXPAND_FILL
	vd.add_child(griglia)
	var piede := HBoxContainer.new()
	piede.add_theme_constant_override("separation", 14)
	vd.add_child(piede)
	var solo_ia := Tema.pulsante(tr("prep_tutte_ia"), 20)
	solo_ia.pressed.connect(func():
		for p in posti:
			p["tipo"] = "ia"
		_posti())
	piede.add_child(solo_ia)
	piede.add_child(Tema.etichetta(tr("prep_seme"), 19, Tema.INCHIOSTRO))
	seme_campo = LineEdit.new()
	seme_campo.placeholder_text = tr("prep_seme_casuale")
	seme_campo.custom_minimum_size.x = 200
	piede.add_child(seme_campo)
	avviso = Tema.etichetta("", 18, Tema.ROSSO_ALLARME)
	avviso.size_flags_horizontal = SIZE_EXPAND_FILL
	avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	piede.add_child(avviso)
	avvia_btn = Tema.pulsante(tr("prep_inizia"), 28, 300)
	avvia_btn.add_theme_stylebox_override("normal", Tema.scatola(Tema.ORO, Tema.BRONZO, 2, 8))
	avvia_btn.pressed.connect(_avvia)
	piede.add_child(avvia_btn)
	_scegli(scenario)

func _carta_pergamena() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Color(Tema.PERGAMENA, 0.96), Tema.BRONZO, 3, 10, 10, 20))
	return p

func _lista_scenari() -> void:
	var gruppo := ""
	for id in Scenari.ELENCO:
		var sc: Dictionary = Scenari.ELENCO[id]
		if sc.get("gruppo", "") != gruppo:
			gruppo = sc.get("gruppo", "")
			var g := Tema.etichetta(tr("gruppo_" + gruppo).to_upper(), 16, Tema.BRONZO, true)
			lista_scen.add_child(g)
		var b := Button.new()
		b.text = "%s  (%s)" % [tr(sc["titolo"]), _giocatori_testo(sc)]
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size.y = 34
		b.set_meta("id", id)
		b.pressed.connect(func(): _scegli(id))
		lista_scen.add_child(b)

func _giocatori_testo(sc: Dictionary) -> String:
	var g: Array = sc["giocatori"]
	return tr("n_giocatori") % (str(g[0]) if g[0] == g[1] else "%d-%d" % [g[0], g[1]])

func _scegli(id: String) -> void:
	scenario = id
	for b in lista_scen.get_children():
		if b is Button:
			b.button_pressed = b.get_meta("id") == id
	var sc: Dictionary = Scenari.ELENCO[id]
	titolo_scen.text = tr(sc["titolo"])
	descrizione.text = tr(sc["titolo"] + "_desc")
	var g: Array = sc["giocatori"]
	var n: int = clamp(posti.size(), g[0], g[1])
	if posti.size() != n:
		_ridimensiona(n)
	# scenari con i posti stabiliti (solitario): civiltà, nome e tipo proposti dallo scenario
	if sc.has("posti"):
		for i in min(posti.size(), sc["posti"].size()):
			var d: Array = sc["posti"][i]
			posti[i]["civ"] = d[0]
			posti[i]["tipo"] = d[1]
			posti[i]["nome"] = tr(d[2])
			if sc.has("colori") and sc["colori"].has(d[0]):
				posti[i]["colore"] = sc["colori"][d[0]]
	_posti()

func _ridimensiona(n: int) -> void:
	while posti.size() < n:
		var i := posti.size()
		posti.append({"nome": tr("giocatore") + " %d" % (i + 1), "tipo": "ia" if i > 0 else "umano", "livello": "normale",
			"personalita": IA.PERSONALITA[i % IA.PERSONALITA.size()], "colore": Dati.COLORI[i], "civ": ""})
	while posti.size() > n:
		posti.pop_back()

func _civ_scenario() -> Array:
	var sc: Dictionary = Scenari.ELENCO[scenario]
	if sc.has("civ"):
		return sc["civ"]
	var r := []
	for gr in sc.get("gruppi_civ", []):
		for c in gr[0]:
			if not r.has(c):
				r.append(c)
	return r

func _posti() -> void:
	for c in griglia.get_children():
		c.queue_free()
	var sc: Dictionary = Scenari.ELENCO[scenario]
	var g: Array = sc["giocatori"]
	for i in posti.size():
		griglia.add_child(_riga_posto(i))
	if g[0] != g[1]:
		var h := HBoxContainer.new()
		var meno := Tema.pulsante(tr("prep_meno_posti"), 18)
		meno.disabled = posti.size() <= g[0]
		meno.pressed.connect(func():
			_ridimensiona(posti.size() - 1)
			_posti())
		var piu := Tema.pulsante(tr("prep_piu_posti"), 18)
		piu.disabled = posti.size() >= g[1]
		piu.pressed.connect(func():
			_ridimensiona(posti.size() + 1)
			_posti())
		h.add_child(meno)
		h.add_child(piu)
		griglia.add_child(h)

func _riga_posto(i: int) -> Control:
	return _riga_posto_vera(i)

func _riga_posto_vera(i: int) -> Control:
	var p: Dictionary = posti[i]
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 6)
	var colore := ColorRect.new()
	colore.color = Dati.COLORE_RGB[p["colore"]]
	colore.custom_minimum_size = Vector2(28, 40)
	h.add_child(colore)
	var nome := LineEdit.new()
	nome.text = p["nome"]
	nome.max_length = 16
	nome.custom_minimum_size.x = 210
	nome.text_changed.connect(func(t): p["nome"] = t)
	h.add_child(nome)
	var tipo := OptionButton.new()
	for t in TIPI:
		tipo.add_item(tr("posto_" + t))
	tipo.selected = TIPI.find(p["tipo"])
	tipo.custom_minimum_size.x = 170
	tipo.item_selected.connect(func(k):
		p["tipo"] = TIPI[k]
		_posti())
	h.add_child(tipo)
	if p["tipo"] == "ia":
		var liv := OptionButton.new()
		for l in LIVELLI:
			liv.add_item(tr("livello_" + l))
		liv.selected = LIVELLI.find(p["livello"])
		liv.custom_minimum_size.x = 150
		liv.item_selected.connect(func(k): p["livello"] = LIVELLI[k])
		h.add_child(liv)
		var pers := OptionButton.new()
		for x in IA.PERSONALITA:
			pers.add_item(tr("pers_" + x))
		pers.selected = IA.PERSONALITA.find(p["personalita"])
		pers.custom_minimum_size.x = 170
		pers.item_selected.connect(func(k): p["personalita"] = IA.PERSONALITA[k])
		h.add_child(pers)
	var col := OptionButton.new()
	for c in Dati.COLORI.slice(0, 6):
		col.add_item(tr("colore_" + c))
	col.selected = Dati.COLORI.find(p["colore"])
	col.item_selected.connect(func(k):
		p["colore"] = Dati.COLORI[k]
		colore.color = Dati.COLORE_RGB[p["colore"]])
	h.add_child(col)
	var civ := OptionButton.new()
	civ.add_item(tr("civ_in_partita"))
	var elenco := _civ_scenario()
	for c in elenco:
		civ.add_item(tr("civ_" + c))
	civ.selected = elenco.find(p["civ"]) + 1
	civ.item_selected.connect(func(k): p["civ"] = "" if k == 0 else elenco[k - 1])
	h.add_child(civ)
	if p["tipo"] == "nessuno":
		for c in h.get_children():
			if c != tipo:
				c.modulate.a = 0.45
	return h

func _avvia() -> void:
	var attivi := []
	for p in posti:
		if p["tipo"] != "nessuno":
			attivi.append(p.duplicate())
	var g: Array = Scenari.ELENCO[scenario]["giocatori"]
	if attivi.size() < g[0]:
		avviso.text = tr("prep_pochi") % g[0]
		return
	var colori := {}
	var civ := {}
	for p in attivi:
		if colori.has(p["colore"]):
			avviso.text = tr("prep_colori_doppi")
			return
		colori[p["colore"]] = true
		if p["civ"] != "":
			if civ.has(p["civ"]):
				avviso.text = tr("prep_civ_doppie")
				return
			civ[p["civ"]] = true
		if p["nome"].strip_edges() == "":
			p["nome"] = tr("giocatore")
	var seme := randi() % 1000000000
	if seme_campo.text.strip_edges().is_valid_int():
		seme = int(seme_campo.text.strip_edges())
	var cfg := {"scenario": scenario, "giocatori": attivi, "seme": seme}
	var fa := FileAccess.open(FILE, FileAccess.WRITE)
	if fa:
		fa.store_string(JSON.stringify({"scenario": scenario, "posti": posti}))
	regia.avvia_partita(cfg)

func _ricorda() -> void:
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary and Scenari.ELENCO.has(d.get("scenario", "")):
			scenario = d["scenario"]
			posti = d.get("posti", [])
	if posti.is_empty():
		_ridimensiona(4)
