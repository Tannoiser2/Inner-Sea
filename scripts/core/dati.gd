## Dati statici del gioco: mappa, carte, civiltà, preparazioni. Caricati una volta sola.
class_name Dati
extends RefCounted

static var _pronto := false
static var aree := {}          # id -> dizionario dell'area (vedi data/mappa.json)
static var elenco_aree: Array = []
static var per_colore := {}    # indice colore della mappa degli id -> id area
static var carte := {}         # id (int) -> carta Fato
static var meraviglie := {}    # id (int) -> Meraviglia
static var larghezza := 4400
static var altezza := 1700

const CIVILTA := ["roma", "cartagine", "celtiberia", "gallia", "mauretania", "micene", "troia", "fenicia", "minosse", "egitto"]
const CASA := {"roma": "rome", "cartagine": "carthage", "celtiberia": "celt_iberia", "gallia": "gaul", "mauretania": "mauretania",
	"micene": "mycenae", "troia": "troy", "fenicia": "phoenicia", "minosse": "minos", "egitto": "egypt"}
const COLORI := ["rosso", "verde", "blu", "viola", "giallo", "marrone", "arancio", "azzurro"]
const COLORE_RGB := {"rosso": Color(0.72, 0.12, 0.10), "verde": Color(0.16, 0.48, 0.18), "blu": Color(0.13, 0.27, 0.62),
	"viola": Color(0.50, 0.20, 0.58), "giallo": Color(0.93, 0.76, 0.12), "marrone": Color(0.47, 0.29, 0.14),
	"arancio": Color(0.90, 0.45, 0.10), "azzurro": Color(0.30, 0.66, 0.85), "nero": Color(0.08, 0.08, 0.08), "bianco": Color(0.96, 0.95, 0.90)}
## Civiltà che possono stare nei mari profondi in qualsiasi Epoca
const MARINARE := ["minosse", "fenicia"]

## Linee che delimitano le mappe ridotte: aree segnate e lato tagliato
const LINEE := {
	"ovest_l1": ["dalmatia", "adriatic_sea", "gulf_of_taranto", "central_mediterranean", "bay_of_sirt", "sirt"],
	"est_l2": ["phrygia", "lydia", "minoan_sea", "eastern_mediterranean", "libyan_sea", "marmarica"],
	"est_l3": ["macedon", "illyria", "ionian_sea", "central_mediterranean", "bay_of_sirt", "sirt"],
	"est_l4": ["umbria", "rome", "tyrrhenian_sea", "carthaginian_sea", "carthage", "thapsus"],
	"dio_re": ["leptis", "gulf_of_leptis", "sea_of_sicily", "gulf_of_taranto", "ionian_sea", "laconia", "mycenae", "aegean_sea", "thracian_sea"],
	"alessandro": ["dalmatia", "adriatic_sea", "gulf_of_taranto", "sea_of_sicily", "gulf_of_leptis", "leptis"],
}

## Preparazioni del regolamento base: dischi iniziali (2 = Insediamento, 1 = Accampamento)
const SCHIERAMENTI := {
	"egitto": {"egypt": 2, "kush": 2, "libya": 2, "nile_delta": 2, "sinai": 2, "red_sea": 1, "egyptian_sea": 1},
	"troia": {"troy": 2, "phrygia": 2, "ionia": 2, "lydia": 2, "cilicia": 2, "icarian_sea": 1, "trojan_sea": 1},
	"celtiberia": {"celt_iberia": 2, "tarraconensis": 2, "idubeda": 2, "saguntum": 2, "novo_carthago": 2, "gades": 2},
	"cartagine_3": {"carthage": 2, "saldae": 2, "thapsus": 2, "melite": 2, "saldic_sea": 1, "carthaginian_sea": 1, "african_sea": 1, "gulf_of_leptis": 1},
	"cartagine": {"carthage": 2, "saldae": 2, "thapsus": 2, "tripolitania": 2, "saldic_sea": 1, "carthaginian_sea": 1, "african_sea": 1, "gulf_of_leptis": 1},
	"micene": {"mycenae": 2, "laconia": 2, "illyria": 2, "thessaly": 2, "thracian_sea": 1, "aegean_sea": 1, "ionian_sea": 1, "adriatic_sea": 1},
	"gallia": {"gaul": 2, "aquitania": 2, "tarraco": 2, "massilia": 2, "liguria": 2, "gulf_of_tarraco": 1, "ligurian_sea": 1},
	"mauretania": {"mauretania": 2, "tingitana": 2, "numidia": 2, "baleares": 2, "pillars_of_hercules": 1, "iberian_sea": 1, "numidian_sea": 1, "western_mediterranean": 1},
	"roma": {"rome": 2, "etruria": 2, "umbria": 2, "apulia": 2, "samnium": 2, "bay_of_capua": 1, "tyrrhenian_sea": 1},
}

static func carica() -> void:
	if _pronto:
		return
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mappa.json"))
	larghezza = int(m["larghezza"])
	altezza = int(m["altezza"])
	for a in m["aree"]:
		a["adiacenti"] = Array(a["adiacenti"])
		aree[a["id"]] = a
		elenco_aree.append(a["id"])
		per_colore[int(a["colore"])] = a["id"]
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/carte.json"))
	for x in c["fato"]:
		carte[int(x["id"])] = x
	for x in c["meraviglie"]:
		meraviglie[int(x["id"])] = x
	_pronto = true

static func terra(a: String) -> bool:
	return aree[a]["tipo"] == "terra"

static func mare(a: String) -> bool:
	return aree[a]["tipo"] != "terra"

static func basso(a: String) -> bool:
	return aree[a]["tipo"] == "mare"

static func profondo(a: String) -> bool:
	return aree[a]["tipo"] == "profondo"

static func adiacenti(a: String) -> Array:
	return aree[a]["adiacenti"]

static func adiacente(a: String, b: String) -> bool:
	return aree[a]["adiacenti"].has(b)

static func bordi(a: String) -> Array:
	return aree[a]["bordi"]

static func isola(a: String) -> String:
	return aree[a]["isola"]

static func casa_di(a: String) -> String:
	return aree[a]["casa"]

static func centro(a: String) -> Vector2:
	var c: Array = aree[a]["centro"]
	return Vector2(c[0], c[1])

static func nome_area(a: String) -> String:
	if TranslationServer.get_locale().begins_with("en"):
		return aree[a]["nome_en"]
	return aree[a]["nome"]

static func nome_carta(id: int) -> String:
	if TranslationServer.get_locale().begins_with("en"):
		return carte[id]["nome_en"]
	return carte[id]["nome"]

static func testo_carta(id: int) -> String:
	if TranslationServer.get_locale().begins_with("en"):
		return carte[id]["testo_en"]
	return carte[id]["testo"]

static func nome_meraviglia(id: int) -> String:
	if TranslationServer.get_locale().begins_with("en"):
		return meraviglie[id]["nome_en"]
	return meraviglie[id]["nome"]

## Distanza (numero di passi) tra aree, entro un limite
static func entro(a: String, passi: int) -> Array:
	var visti := {a: 0}
	var coda := [a]
	while coda.size() > 0:
		var x: String = coda.pop_front()
		if visti[x] >= passi:
			continue
		for y in adiacenti(x):
			if not visti.has(y):
				visti[y] = visti[x] + 1
				coda.append(y)
	return visti.keys()

## Aree escluse da una mappa ridotta: le aree della linea e tutto ciò che sta oltre
static func aree_bloccate(linea: String, lato_vivo: String) -> Array:
	if linea == "":
		return []
	var segnate: Array = LINEE[linea]
	var partenza: String = lato_vivo  # un'area sicuramente giocabile
	var vivi := {partenza: true}
	var coda := [partenza]
	while coda.size() > 0:
		var x: String = coda.pop_front()
		for y in adiacenti(x):
			if not vivi.has(y) and not segnate.has(y):
				vivi[y] = true
				coda.append(y)
	var fuori := []
	for a in elenco_aree:
		if not vivi.has(a):
			fuori.append(a)
	return fuori
