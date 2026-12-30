## Schermata d'apertura: il Mare Interno che si schiarisce, il titolo inciso, poi il menu.
class_name Avvio
extends Control

var regia
var _t := 0.0
var _fatto := false
var _mappa: TextureRect
var _titolo: Label
var _sotto: Label
var _crediti: Label

func _init(r) -> void:
	regia = r

func _ready() -> void:
	var nero := ColorRect.new()
	nero.color = Tema.BLU_NOTTE
	nero.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(nero)
	_mappa = Main.sfondo(self, 0.35)
	_mappa.modulate.a = 0.0
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_CENTER)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.grow_vertical = GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	_sotto = Tema.etichetta(tr("sottotitolo").to_upper(), 26, Tema.PERGAMENA_SCURA)
	_sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titolo = Tema.titolo("Ancient Civilizations\nof the Inner Sea", 84)
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titolo)
	v.add_child(_sotto)
	_crediti = Tema.etichetta(tr("crediti_breve"), 20, Tema.PERGAMENA_SCURA)
	_crediti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crediti.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_crediti.grow_horizontal = GROW_DIRECTION_BOTH
	_crediti.position.y -= 70
	add_child(_crediti)
	for n in [_titolo, _sotto, _crediti]:
		n.modulate.a = 0.0
	Audio.suona("corno", 0.9)

func _process(d: float) -> void:
	_t += d
	_mappa.modulate.a = clamp(_t / 1.5, 0.0, 1.0)
	_mappa.scale = Vector2.ONE * (1.06 - 0.06 * clamp(_t / 4.0, 0.0, 1.0))
	_mappa.pivot_offset = size / 2
	_titolo.modulate.a = clamp((_t - 0.6) / 1.0, 0.0, 1.0)
	_sotto.modulate.a = clamp((_t - 1.3) / 0.8, 0.0, 1.0)
	_crediti.modulate.a = clamp((_t - 1.8) / 0.8, 0.0, 1.0)
	if _t > 4.2:
		_vai()

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _t > 0.5:
		_vai()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed:
		_vai()

func _vai() -> void:
	if _fatto:
		return
	_fatto = true
	regia.mostra_menu()
