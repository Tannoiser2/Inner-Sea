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
var gruppo_sel: OptionButton
var scen_sel: OptionButton
var gruppi: Array = []
var gruppo_attivo := ""
var verticale := false
const FILE := "user://ultima_preparazione.json"
static var in_corso := {}   # scelte non ancora confermate, conservate se lo schermo cambia orientamento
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
	# il tasto per iniziare sta sempre in alto, visibile su qualsiasi schermo
	avvia_btn = Tema.pulsante(tr("prep_inizia"), 26, 260)
	avvia_btn.add_theme_stylebox_override("normal", Tema.scatola(Tema.ORO, Tema.BRONZO, 2, 8))
	avvia_btn.pressed.connect(_avvia)
	testa.add_child(avvia_btn)
	var corpo := BoxContainer.new()
	verticale = get_viewport_rect().size.x < 1300
	corpo.vertical = verticale
	corpo.size_flags_vertical = SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 20)
	v.add_child(corpo)
	# --- scenari
	var ps := _carta_pergamena()
	ps.custom_minimum_size.x = 0 if corpo.vertical else (420 if get_viewport_rect().size.x < 1700 else 520)
	ps.clip_contents = true
	corpo.add_child(ps)
	var vs := VBoxContainer.new()
	vs.add_theme_constant_override("separation", 6)
	ps.add_child(vs)
	vs.add_child(Tema.titolo(tr("prep_scenario"), 28, Tema.INCHIOSTRO))
	# gruppi di scenari: si sceglie il gruppo, poi lo scenario (così l'elenco sta sempre nello schermo)
	for id in Scenari.ELENCO:
		var gr: String = Scenari.ELENCO[id].get("gruppo", "")
		if not gruppi.has(gr):
			gruppi.append(gr)
	gruppo_sel = OptionButton.new()
	_stringi(gruppo_sel)
	gruppo_sel.add_theme_font_size_override("font_size", 20)
	for gr in gruppi:
		gruppo_sel.add_item(tr("gruppo_" + gr))
	gruppo_sel.item_selected.connect(func(k):
		gruppo_attivo = gruppi[k]
		_lista_scenari()
		for id in Scenari.ELENCO:
			if Scenari.ELENCO[id].get("gruppo", "") == gruppo_attivo:
				_scegli(id)
				break)
	vs.add_child(gruppo_sel)
	lista_scen = VBoxContainer.new()
	lista_scen.add_theme_constant_override("separation", 3)
	vs.add_child(lista_scen)
	scen_sel = OptionButton.new()
	_stringi(scen_sel)
	scen_sel.add_theme_font_size_override("font_size", 20)
	scen_sel.item_selected.connect(func(k): _scegli(str(scen_sel.get_item_metadata(k))))
	vs.add_child(scen_sel)
	scen_sel.visible = verticale
	lista_scen.visible = not verticale
	# --- dettagli e posti
	var pd := _carta_pergamena()
	pd.size_flags_horizontal = SIZE_EXPAND_FILL
	pd.size_flags_vertical = SIZE_EXPAND_FILL
	pd.clip_contents = true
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
	descrizione.custom_minimum_size.x = 200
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
	seme_campo.custom_minimum_size.x = 160
	piede.add_child(seme_campo)
	avviso = Tema.etichetta("", 18, Tema.ROSSO_ALLARME)
	avviso.custom_minimum_size.x = 200
	avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(avviso)
	gruppo_attivo = Scenari.ELENCO[scenario].get("gruppo", gruppi[0])
	gruppo_sel.selected = gruppi.find(gruppo_attivo)
	_lista_scenari()
	_scegli(scenario)
	get_viewport().size_changed.connect(_ridimensionato)

func _ridimensionato() -> void:
	if is_inside_tree() and regia.corrente == self and (get_viewport_rect().size.x < 1300) != verticale:
		in_corso = {"scenario": scenario, "posti": posti}
		regia.call_deferred("mostra_preparazione")

## Menu a tendina che non si allarga fino alla voce più lunga (testo tagliato con i puntini)
func _stringi(o: OptionButton) -> void:
	o.fit_to_longest_item = false
	o.clip_text = true
	o.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	o.size_flags_horizontal = SIZE_EXPAND_FILL
	o.custom_minimum_size.x = 0

func _carta_pergamena() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.scatola(Color(Tema.PERGAMENA, 0.96), Tema.BRONZO, 3, 10, 10, 20))
	return p

func _lista_scenari() -> void:
	for c in lista_scen.get_children():
		lista_scen.remove_child(c)
		c.queue_free()
	scen_sel.clear()
	# se tutti gli scenari del gruppo cominciano con lo stesso nome («La caduta di Roma I · ...») nell'elenco lo si toglie
	var ids := []
	for id in Scenari.ELENCO:
		if Scenari.ELENCO[id].get("gruppo", "") == gruppo_attivo:
			ids.append(id)
	var prefisso := ""
	if ids.size() > 1:
		var t0: String = tr(Scenari.ELENCO[ids[0]]["titolo"])
		if t0.contains(" · "):
			prefisso = t0.substr(0, t0.find(" · ") + 3)
			for id in ids:
				if not tr(Scenari.ELENCO[id]["titolo"]).begins_with(prefisso):
					prefisso = ""
	for id in ids:
		var sc: Dictionary = Scenari.ELENCO[id]
		var tit: String = tr(sc["titolo"]).trim_prefix(prefisso)
		scen_sel.add_item("%s  (%s)" % [tit, _giocatori_testo(sc)])
		scen_sel.set_item_metadata(scen_sel.item_count - 1, id)
		var b := Button.new()
		b.text = "%s  (%s)" % [tit, _giocatori_testo(sc)]
		b.tooltip_text = b.text
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size.x = 0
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
	for k in scen_sel.item_count:
		if str(scen_sel.get_item_metadata(k)) == id:
			scen_sel.selected = k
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
	# due righe a larghezza piena: nome e tipo sopra, forza/carattere, colore e civiltà sotto
	var blocco := VBoxContainer.new()
	blocco.add_theme_constant_override("separation", 4)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 8)
	blocco.add_child(r1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	blocco.add_child(r2)
	var colore := ColorRect.new()
	colore.color = Dati.COLORE_RGB[p["colore"]]
	colore.custom_minimum_size = Vector2(22, 36)
	r1.add_child(colore)
	var nome := LineEdit.new()
	nome.text = p["nome"]
	nome.max_length = 28
	nome.custom_minimum_size.x = 120
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	nome.size_flags_stretch_ratio = 1.4
	nome.text_changed.connect(func(t): p["nome"] = t)
	r1.add_child(nome)
	var tipo := OptionButton.new()
	_stringi(tipo)
	for t in TIPI:
		tipo.add_item(tr("posto_" + t))
	tipo.selected = TIPI.find(p["tipo"])
	tipo.item_selected.connect(func(k):
		p["tipo"] = TIPI[k]
		_posti())
	r1.add_child(tipo)
	var rientro := Control.new()
	rientro.custom_minimum_size.x = 22
	r2.add_child(rientro)
	if p["tipo"] == "ia":
		var liv := OptionButton.new()
		_stringi(liv)
		for l in LIVELLI:
			liv.add_item(tr("livello_" + l))
		liv.selected = LIVELLI.find(p["livello"])
		liv.item_selected.connect(func(k): p["livello"] = LIVELLI[k])
		r2.add_child(liv)
		var pers := OptionButton.new()
		_stringi(pers)
		for x in IA.PERSONALITA:
			pers.add_item(tr("pers_" + x))
		pers.selected = IA.PERSONALITA.find(p["personalita"])
		pers.item_selected.connect(func(k): p["personalita"] = IA.PERSONALITA[k])
		r2.add_child(pers)
	var col := OptionButton.new()
	_stringi(col)
	for c in Dati.COLORI.slice(0, 6):
		col.add_item(tr("colore_" + c))
	col.selected = Dati.COLORI.find(p["colore"])
	col.item_selected.connect(func(k):
		p["colore"] = Dati.COLORI[k]
		colore.color = Dati.COLORE_RGB[p["colore"]])
	r2.add_child(col)
	var civ := OptionButton.new()
	_stringi(civ)
	civ.add_item(tr("civ_in_partita"))
	var elenco := _civ_scenario()
	var nomi_sc: Dictionary = Scenari.ELENCO[scenario].get("nomi", {})
	for c in elenco:
		civ.add_item(tr(nomi_sc[c]) if nomi_sc.has(c) else tr("civ_" + c))
	civ.selected = elenco.find(p["civ"]) + 1
	civ.item_selected.connect(func(k): p["civ"] = "" if k == 0 else elenco[k - 1])
	r2.add_child(civ)
	if p["tipo"] == "nessuno":
		for row in [r1, r2]:
			for c in row.get_children():
				if c != tipo:
					c.modulate.a = 0.45
	return blocco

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
	if not in_corso.is_empty():
		scenario = in_corso["scenario"]
		posti = in_corso["posti"]
		in_corso = {}
		return
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary and Scenari.ELENCO.has(d.get("scenario", "")):
			scenario = d["scenario"]
			posti = d.get("posti", [])
	if posti.is_empty():
		_ridimensiona(4)
