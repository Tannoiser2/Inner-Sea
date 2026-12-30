## Compone le frasi del gioco (richieste, registro) dalle chiavi del motore e dai loro argomenti.
class_name Testi
extends RefCounted

static var _tipi := {}

static func _t(k: String) -> String:
	return String(TranslationServer.translate(k))

static func _carica() -> void:
	if _tipi.is_empty():
		var t = JSON.parse_string(FileAccess.get_file_as_string("res://data/localization/tipi.json"))
		_tipi = t if t is Dictionary else {"_": ""}

## Nomi propri dello scenario in corso (es. Visigoti per la Gallia nella Caduta di Roma)
static var nomi := {}

static func civ(c: String) -> String:
	if c == "barb" or c == "":
		return _t("civ_barb")
	if nomi.has(c):
		return _t(str(nomi[c]))
	return _t("civ_" + c)

static func valore(tipo: String, x) -> String:
	match tipo:
		"c":
			return civ(str(x))
		"a":
			return Dati.nome_area(str(x))
		"k":
			return Dati.nome_carta(int(x)) if int(x) > 0 else "?"
		"w":
			return Dati.nome_meraviglia(int(x))
		"l":
			var r := []
			for y in x:
				r.append(civ(str(y)))
			return ", ".join(r)
	return str(x)

## Testo di una chiave con i suoi argomenti; i tipi vengono da tools/testi.py
static func frase(chiave: String, arg: Array = []) -> String:
	_carica()
	var modello := _t(chiave)
	var tipi: Array = str(_tipi.get(chiave, "")).split(",", false)
	if chiave.begins_with("log_cambio_epoca") and arg.size() > 1:
		arg = [arg[0], _t("ev_" + str(arg[1]))]
	for i in arg.size():
		var t: String = tipi[i] if i < tipi.size() else ""
		if t == "" and arg[i] is String and Dati.CIVILTA.has(arg[i]):
			t = "c"
		if t == "s" and chiave == "msg_usa_fonte":
			modello = modello.replace("{%d}" % i, _t("fonte_" + str(arg[i])))
			continue
		modello = modello.replace("{%d}" % i, valore(t, arg[i]))
	return modello

## Etichetta leggibile per un'opzione di una decisione
const MSG_MERAVIGLIE := ["msg_dei_sorridono", "msg_sabbie", "msg_oracolo_merav"]

static func opzione(o, msg := "") -> String:
	if MSG_MERAVIGLIE.has(msg) and str(o).is_valid_int():
		return Dati.nome_meraviglia(int(o))
	if o is int or o is float:
		return Dati.nome_carta(int(o)) if int(o) > 0 else _t("nessuna")
	var s := str(o)
	if s == "":
		return _t("basta")
	if Dati.CIVILTA.has(s) or s == "barb":
		return civ(s)
	if Dati.aree.has(s):
		return Dati.nome_area(s)
	if s.begins_with("carta:"):
		return Dati.nome_carta(int(s.substr(6)))
	if s.begins_with("merav:"):
		return _t("costruisci_x") % Dati.nome_meraviglia(int(s.substr(6)))
	if s == "passa":
		return _t("opz_passa")
	if s.is_valid_int():
		return s
	var k := "opz_" + s
	if _t(k) != k:
		return _t(k)
	if _t(s) != s:
		return _t(s)
	return s.capitalize()
