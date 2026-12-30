## Audio originale generato dal gioco (niente file esterni): un sottofondo modale di lira e bordone,
## e i rumori delle carte, dei dischi di legno e delle monete. Volumi separati, preferenze ricordate.
class_name Audio
extends RefCounted

static var _nodo: Node
static var _musica: AudioStreamPlayer
static var _effetti := {}
static var _giocatori: Array = []
static var _imp := {}
const SR := 22050

static func avvia(padre: Node, imp: Dictionary) -> void:
	_nodo = padre
	_imp = imp
	for b in ["Musica", "Effetti"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_effetti["carta"] = _wav(_carta())
	_effetti["disco"] = _wav(_disco(1.0))
	_effetti["disco_via"] = _wav(_disco(0.7))
	_effetti["moneta"] = _wav(_moneta())
	_effetti["corno"] = _wav(_corno())
	_effetti["errore"] = _wav(_errore())
	_effetti["vittoria"] = _wav(_fanfara())
	_effetti["clic"] = _wav(_clic())
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		padre.add_child(p)
		_giocatori.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica"
	padre.add_child(_musica)
	applica(imp)
	# il sottofondo si prepara un poco dopo l'avvio per non rallentare la prima schermata
	padre.get_tree().create_timer(1.5).timeout.connect(func(): _avvia_musica())

static func applica(imp: Dictionary) -> void:
	_imp = imp
	AudioServer.set_bus_volume_db(0, linear_to_db(max(0.0001, float(imp.get("volume", 0.7)))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(max(0.0001, float(imp.get("musica", 0.5)) * 0.6)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effetti"), linear_to_db(max(0.0001, float(imp.get("effetti", 0.8)))))

static func suona(nome: String, tono := 1.0) -> void:
	if not _effetti.has(nome) or _giocatori.is_empty():
		return
	for p in _giocatori:
		if not p.playing:
			p.stream = _effetti[nome]
			p.pitch_scale = tono
			p.play()
			return

static func _avvia_musica() -> void:
	if _musica == null:
		return
	var s := _wav(_brano(), true)
	_musica.stream = s
	_musica.play()

# ------------------------------------------------------------------ sintesi

static func _wav(campioni: PackedFloat32Array, ciclo := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	var b := PackedByteArray()
	b.resize(campioni.size() * 2)
	for i in campioni.size():
		var v := int(clamp(campioni[i], -1.0, 1.0) * 32000.0)
		b.encode_s16(i * 2, v)
	w.data = b
	if ciclo:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = campioni.size()
	return w

static func _carta() -> PackedFloat32Array:
	var n := int(SR * 0.16)
	var a := PackedFloat32Array()
	a.resize(n)
	var x := 0.0
	var seme := 12345
	for i in n:
		seme = (seme * 1103515245 + 12345) & 0x7fffffff
		var r := float(seme) / 0x7fffffff * 2.0 - 1.0
		x = x * 0.55 + r * 0.45
		var t := float(i) / n
		a[i] = x * 0.5 * (1.0 - t) * (1.0 - t) * min(1.0, t * 40.0)
	return a

static func _disco(tono: float) -> PackedFloat32Array:
	var n := int(SR * 0.12)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		var e := exp(-t * 45.0)
		a[i] = (sin(TAU * 620.0 * tono * t) * 0.6 + sin(TAU * 1310.0 * tono * t) * 0.25 + sin(TAU * 205.0 * tono * t) * 0.3) * e * 0.55
	return a

static func _moneta() -> PackedFloat32Array:
	var n := int(SR * 0.45)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		a[i] = (sin(TAU * 2093.0 * t) * 0.4 + sin(TAU * 3136.0 * t) * 0.25 + sin(TAU * 4186.0 * t) * 0.12) * exp(-t * 9.0) * 0.4
	return a

static func _clic() -> PackedFloat32Array:
	var n := int(SR * 0.05)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		a[i] = sin(TAU * 900.0 * t) * exp(-t * 120.0) * 0.4
	return a

static func _corno() -> PackedFloat32Array:
	var n := int(SR * 0.9)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		var f := 196.0 if t < 0.35 else 293.66
		var env: float = min(1.0, t * 12.0) * exp(-max(0.0, t - 0.6) * 6.0)
		var v := 0.0
		for h in 5:
			v += sin(TAU * f * (h + 1) * t) / (h + 1.5)
		a[i] = v * env * 0.22
	return a

static func _errore() -> PackedFloat32Array:
	var n := int(SR * 0.25)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		a[i] = (sin(TAU * 180.0 * t) + 0.5 * sin(TAU * 190.0 * t)) * exp(-t * 10.0) * 0.3
	return a

static func _fanfara() -> PackedFloat32Array:
	var note := [261.63, 329.63, 392.0, 523.25]
	var n := int(SR * 2.2)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		var v := 0.0
		for k in note.size():
			var t0 := k * 0.32
			if t > t0:
				var tt := t - t0
				var env: float = min(1.0, tt * 20.0) * exp(-tt * (2.0 if k == note.size() - 1 else 4.0))
				for h in 4:
					v += sin(TAU * note[k] * (h + 1) * tt) / (h + 1.3) * env
		a[i] = v * 0.16
	return a

## Brano modale (dorico su re): bordone di quinta e lira pizzicata (Karplus-Strong), 24 secondi in ciclo
static func _brano() -> PackedFloat32Array:
	var durata := 24.0
	var n := int(SR * durata)
	var a := PackedFloat32Array()
	a.resize(n)
	# bordone
	for i in n:
		var t := float(i) / SR
		var lfo := 0.5 + 0.5 * sin(TAU * t / durata * 2.0)
		a[i] = (sin(TAU * 73.42 * t) * 0.5 + sin(TAU * 110.0 * t) * 0.3 + sin(TAU * 146.83 * t) * 0.12) * (0.08 + 0.04 * lfo)
	# melodia
	var scala := [293.66, 329.63, 349.23, 392.0, 440.0, 493.88, 523.25, 587.33]
	var frase := [0, 2, 4, 3, 2, 1, 0, -1, 4, 5, 4, 2, 3, 2, 1, 0, 2, 4, 7, 5, 4, 3, 1, 0]
	var seme := 7
	for k in frase.size():
		var idx: int = frase[k]
		if idx < 0:
			continue
		var f: float = scala[idx] * 0.5
		var inizio := int(k * SR * 1.0)
		var lung := int(SR / f)
		var buf := PackedFloat32Array()
		buf.resize(lung)
		for j in lung:
			seme = (seme * 1103515245 + 12345) & 0x7fffffff
			buf[j] = float(seme) / 0x7fffffff * 2.0 - 1.0
		var p := 0
		var durata_nota := int(SR * 1.8)
		for j in durata_nota:
			var q := (p + 1) % lung
			var v := (buf[p] + buf[q]) * 0.4985
			buf[p] = v
			p = q
			var dove := (inizio + j) % n
			a[dove] += v * 0.22
	# morbidezza finale
	var y := 0.0
	for i in n:
		y = y * 0.6 + a[i] * 0.4
		a[i] = y
	return a
