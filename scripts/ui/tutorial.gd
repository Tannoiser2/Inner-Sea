## Tutorial interattivo: una vera partita a due (Egitto contro Troia, IA facile) con un maestro che spiega
## ogni passo quando si presenta: la mappa, la Crescita, lo Schieramento, le carte, la Competizione, la Resa dei conti.
class_name Tutorial
extends PanelContainer

var tav
var visti := {}
var testo: Label
var titolo: Label
var avanti: Button
var coda: Array = []

static func cfg() -> Dictionary:
	return {"scenario": "base_2", "seme": 2019, "giocatori": [
		{"nome": TranslationServer.translate("tut_tu"), "tipo": "umano", "civ": "egitto", "colore": "giallo", "livello": "facile", "personalita": "bilanciata"},
		{"nome": TranslationServer.translate("civ_troia") + " (IA)", "tipo": "ia", "civ": "troia", "colore": "rosso", "livello": "facile", "personalita": "bilanciata"}]}

func _init(t) -> void:
	tav = t

func _ready() -> void:
	add_theme_stylebox_override("panel", Tema.scatola(Color(0.98, 0.94, 0.83, 0.97), Tema.TERRACOTTA, 3, 10, 14, 18))
	custom_minimum_size = Vector2(900, 0)
	mouse_filter = MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	titolo = Tema.etichetta("", 24, Tema.TERRACOTTA, true)
	v.add_child(titolo)
	testo = Tema.etichetta("", 20, Tema.INCHIOSTRO)
	testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testo.custom_minimum_size.x = 860
	v.add_child(testo)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	var salta := Tema.pulsante(tr("tut_salta"), 17)
	salta.pressed.connect(func():
		coda.clear()
		visti["_finito"] = true
		_nascondi())
	h.add_child(salta)
	avanti = Tema.pulsante(tr("avanti"), 20)
	avanti.pressed.connect(_prossima)
	h.add_child(avanti)
	_metti("intro")
	_metti("mappa")
	_metti("civilta")
	dopo_mossa()

func _process(_d: float) -> void:
	# sempre centrato in alto, sopra la mappa
	var p := get_parent() as Control
	if p:
		position = Vector2((p.size.x - size.x) * 0.5, 96)

func _metti(k: String) -> void:
	if visti.has(k) or visti.has("_finito"):
		return
	visti[k] = true
	coda.append(k)
	if not visible or testo.text == "":
		_prossima()

func _prossima() -> void:
	if coda.is_empty():
		_nascondi()
		return
	var k: String = coda.pop_front()
	titolo.text = tr("tut_t_" + k)
	testo.text = tr("tut_" + k)
	visible = true
	tav.pausa = true
	avanti.text = tr("avanti") if coda.size() > 0 else tr("tut_capito")

func _nascondi() -> void:
	visible = false
	testo.text = ""
	tav.pausa = false

## Chiamato dal tavolo dopo ogni mossa: sceglie la lezione adatta a ciò che sta succedendo
func dopo_mossa() -> void:
	var m: Motore = tav.m
	if m == null:
		return
	var st: Dictionary = m.st
	if st["fine"]:
		_metti("fine")
		return
	if m.in_attesa():
		match str(st["attesa"]["msg"]):
			"msg_ritiro":
				_metti("ritiro")
			"msg_reinsediamento":
				_metti("reinsediamento")
			"msg_schiera":
				_metti("crescita")
				_metti("schiera")
			"msg_turno_carte":
				_metti("carte")
				if st["civ"]["egitto"]["mano"].size() > 0:
					_metti("carte_comandi")
			"msg_nega":
				_metti("negazione")
			"msg_perdita":
				_metti("perdita")
			"msg_comp_carte":
				_metti("competizione")
			"msg_paga_merav":
				_metti("meraviglie")
	match str(st["fase"]):
		"competizione":
			_metti("competizione")
		"resa":
			_metti("resa")
		"fine_epoca":
			_metti("epoca")
	if int(st["turno"]) >= 2:
		_metti("turno2")
