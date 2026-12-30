class_name Main
## Regia delle schermate: avvio, menu, preparazione della partita, tavolo, regolamento, enciclopedia.
extends Control

var rete: Rete
var corrente: Control
var impostazioni := {"lingua": "it", "velocita": 1, "testo": 1.0, "volume": 0.7, "musica": 0.5, "effetti": 0.8, "animazioni": true}
const FILE_IMPOSTAZIONI := "user://impostazioni.json"
const FILE_PARTITA := "user://partita.json"

func _ready() -> void:
	Dati.carica()
	Tema.carica()
	theme = Tema.tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_carica_impostazioni()
	get_tree().root.size_changed.connect(_adatta_scala)
	_adatta_scala()
	rete = Rete.new()
	rete.name = "Rete"
	add_child(rete)
	var par := rete.parametri()
	if par.has("lingua"):
		impostazioni["lingua"] = par["lingua"]
	TranslationServer.set_locale(impostazioni["lingua"])
	Audio.avvia(self, impostazioni)
	if str(par.get("ospite", "")).length() == 4:
		# collegamento diretto come ospite con il gioco completo: index.html?ospite=CODICE&nome=...
		avvia_partita({"ospite": str(par["ospite"]).to_upper(), "nome": str(par.get("nome", tr("giocatore")))})
	elif par.get("prova", "") == "telefono":
		# prova della stanza: un posto al telefono e due IA (usata dai test automatici con ?rete=locale)
		impostazioni["velocita"] = 2
		avvia_partita({"scenario": "base_3", "seme": 5, "giocatori": [
			{"nome": "Tel", "tipo": "telefono", "colore": "rosso", "livello": "normale", "personalita": "bilanciata"},
			{"nome": "IA 1", "tipo": "ia", "colore": "verde", "livello": "facile", "personalita": "bilanciata"},
			{"nome": "IA 2", "tipo": "ia", "colore": "blu", "livello": "facile", "personalita": "bilanciata"}]})
	elif OS.get_cmdline_user_args().has("--senza-avvio"):
		mostra_menu()
	else:
		mostra(Avvio.new(self))

## La base di disegno segue la forma dello schermo: 16:9 = 1920x1080, 4:3 (iPad) = 1440x1080,
## verticale (telefono, tablet in piedi) = 1080 di larghezza. Così testi e pulsanti restano grandi.
func _adatta_scala() -> void:
	var w := get_tree().root.size
	if w.x <= 0 or w.y <= 0:
		return
	var r := float(w.x) / float(w.y)
	var base := Vector2i(1920, 1080)
	if r < 0.9:
		base = Vector2i(1080, 1500)
	elif r < 1.25:
		base = Vector2i(1280, 1080)
	elif r < 1.62:
		base = Vector2i(1440, 1080)
	var scala_testo := float(impostazioni.get("testo", 1.0))
	base = Vector2i(int(base.x / scala_testo), int(base.y / scala_testo))
	if get_tree().root.content_scale_size != base:
		get_tree().root.content_scale_size = base

static func stretto(c: Control) -> bool:
	return c.get_viewport_rect().size.x < 1300

func _carica_impostazioni() -> void:
	if FileAccess.file_exists(FILE_IMPOSTAZIONI):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE_IMPOSTAZIONI))
		if d is Dictionary:
			impostazioni.merge(d, true)

func salva_impostazioni() -> void:
	var fa := FileAccess.open(FILE_IMPOSTAZIONI, FileAccess.WRITE)
	if fa:
		fa.store_string(JSON.stringify(impostazioni))
	TranslationServer.set_locale(impostazioni["lingua"])
	Audio.applica(impostazioni)
	_adatta_scala()

func mostra(c: Control) -> void:
	if corrente:
		corrente.queue_free()
	corrente = c
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)

func mostra_menu() -> void:
	mostra(Menu.new(self))

func mostra_preparazione() -> void:
	mostra(Preparazione.new(self))

func avvia_partita(cfg: Dictionary, salvata: Dictionary = {}) -> void:
	var t := Tavolo.new(self, cfg, salvata)
	mostra(t)

func mostra_regolamento(capitolo := "") -> void:
	var r := Regolamento.new(self, capitolo)
	add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func mostra_enciclopedia() -> void:
	var e := Enciclopedia.new(self)
	add_child(e)
	e.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func partita_salvata() -> Dictionary:
	var testo := ""
	if rete.web:
		testo = rete.carica("innersea_partita")
	elif FileAccess.file_exists(FILE_PARTITA):
		testo = FileAccess.get_file_as_string(FILE_PARTITA)
	if testo == "":
		return {}
	var d = JSON.parse_string(testo)
	return d if d is Dictionary and d.has("motore") else {}

func salva_partita(d: Dictionary) -> void:
	var testo := JSON.stringify(d)
	if rete.web:
		rete.salva("innersea_partita", testo)
	else:
		var fa := FileAccess.open(FILE_PARTITA, FileAccess.WRITE)
		if fa:
			fa.store_string(testo)

func cancella_partita() -> void:
	if rete.web:
		rete.salva("innersea_partita", "")
	elif FileAccess.file_exists(FILE_PARTITA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PARTITA))

func torna_ludoteca() -> void:
	if rete.web:
		JavaScriptBridge.eval("location.href = (document.referrer && document.referrer.indexOf(location.host) < 0) ? document.referrer : (location.hostname.indexOf('ludoteca-digitale') >= 0 ? 'https://ludoteca-digitale.com/' : 'https://tannoiser2.github.io/');")
	else:
		OS.shell_open("https://tannoiser2.github.io/")

## Sfondo comune delle schermate: il Mare Interno scurito, con una lenta deriva
static func sfondo(padre: Control, scuro := 0.55) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/boards/mappa.webp")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.modulate = Color(1, 1, 1).darkened(scuro)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(t)
	var v := ColorRect.new()
	v.color = Color(0.03, 0.07, 0.11, 0.35)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(v)
	return t
