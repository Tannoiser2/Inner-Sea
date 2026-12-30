## Effetti delle carte Fato, delle Meraviglie e delle abilità delle civiltà.
## Ogni carta è una procedura a passi (pc): prima le scelte di chi gioca, poi la finestra di risposta, poi l'applicazione.
class_name Effetti
extends RefCounted

const B := "barb"
## Carte che piazzano o rimuovono dischi (Profeta)
const PIAZZA_RIMUOVE := [1, 2, 3, 4, 5, 6, 7, 10, 11, 12, 13, 14, 16, 17, 18, 20, 21, 22, 23, 24, 25, 26, 27, 30, 31, 32, 33, 34, 35,
	36, 37, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 51, 52, 55, 57, 59, 60, 61, 63, 64, 69, 70, 72, 73, 75, 76, 77, 78, 79, 80, 81,
	89, 93, 94, 97, 98, 99, 100, 101, 102]
## Carte che danno 2 o più talenti o fanno piazzare 2 o più dischi (Falso profeta)
const DUE_O_PIU := [6, 7, 14, 16, 18, 26, 27, 34, 35, 36, 37, 46, 51, 52, 59, 63, 64, 75, 76, 77, 78, 80, 81, 82, 83, 84, 88, 90, 91, 93,
	94, 97, 102]
## Carte che rimuoverebbero 2 o più dischi (Guaritore)
const RIMUOVE_DUE := [1, 2, 4, 5, 10, 11, 13, 21, 22, 23, 24, 30, 33, 37, 39, 40, 41, 42, 43, 44, 45, 47, 48, 55, 57, 70, 73, 89]

var m  # Motore (non tipizzato per evitare il riferimento circolare)

func _init(motore) -> void:
	m = motore

func st() -> Dictionary:
	return m.st

func esegui(f: Dictionary) -> void:
	var id := int(f["p"].substr(1))
	if has_method("c%d" % id):
		call("c%d" % id, f)
	else:
		fine(f, "")

## Fine di una carta: azzera le riduzioni del Guaritore
func fine(f: Dictionary, esito = "") -> void:
	m.st["riduzione_rimozioni"] = 0
	m.fine_proc(f, esito)

## Finestra di risposta prima dell'applicazione. Imposta pc al passo successivo.
func confine(f: Dictionary, prossimo: int) -> void:
	var v: Dictionary = f["v"]
	f["pc"] = prossimo
	v["_annullata"] = false
	m.st["riduzione_rimozioni"] = 0
	if v.get("comp", false) or v.get("senza_negazione", false) or int(v["id"]) == 103:
		return
	m.chiama("negazione", {"bersaglio": {"tipo": "carta", "id": int(v["id"]), "civ": v.get("civ", "")}}, "_annullata")

func annullata(f: Dictionary) -> bool:
	if f["v"].get("_annullata", false):
		m.log_ev("log_annullata", [int(f["v"]["id"])])
		fine(f, "annullata")
		return true
	return false

# =====================================================================================
# FILTRI DI AREE
# =====================================================================================

func aree_filtro(c: String, fz: String, filtro: String, v: Dictionary = {}) -> Array:
	var r := []
	var ign: bool = v.get("ignora_limite", false)
	for a in Dati.elenco_aree:
		if not m.piazzabile(a, fz, ign):
			continue
		var ok := false
		match filtro:
			"ovunque":
				ok = true
			"terra":
				ok = Dati.terra(a)
			"mare_basso":
				ok = Dati.basso(a)
			"mare_profondo":
				ok = Dati.profondo(a)
			"occupate":
				ok = m.occupa(a, c)
			"terra_occupate":
				ok = Dati.terra(a) and m.occupa(a, c)
			"mare_occupate":
				ok = Dati.mare(a) and m.occupa(a, c)
			"adiacenti_occupate":
				for b in Dati.adiacenti(a):
					if m.occupa(b, c):
						ok = true
						break
			"lista":
				ok = v.get("lista", []).has(a)
		if ok:
			r.append(a)
	return r

## Aree con almeno un disco (rimovibile) del tipo richiesto
func aree_con_dischi(tipo: String = "tutte", escludi_fz: Array = []) -> Array:
	var r := []
	for a in m.st["area"]:
		if tipo == "terra" and not Dati.terra(a):
			continue
		if tipo == "mare" and not Dati.mare(a):
			continue
		if tipo == "basso" and not Dati.basso(a):
			continue
		for fz in m.st["area"][a]:
			if not escludi_fz.has(fz) and m.n(a, fz) > 0:
				r.append(a)
				break
	return r

func fazioni_in(a: String, escludi: Array = []) -> Array:
	var r := []
	for fz in m.st["area"].get(a, {}):
		if m.n(a, fz) > 0 and not escludi.has(fz):
			r.append(fz)
	return r

func citta_tutte() -> Array:
	var r := []
	for a in m.st["area"]:
		for fz in m.st["area"][a]:
			if m.e_citta(a, fz):
				r.append(a + "|" + fz)
	return r

func adiacente_a_insieme(a: String, insieme: Array) -> bool:
	for b in insieme:
		if Dati.adiacente(a, b):
			return true
	return false

func occupa_qualche_adiacente(c: String, a: String) -> bool:
	for b in Dati.adiacenti(a):
		if m.occupa(b, c):
			return true
	return false

func civ_attiva(c: String) -> bool:
	return m.st["civ"].has(c) and m.st["civ"][c]["attiva"]

# =====================================================================================
# PROCEDURE DI SUPPORTO
# =====================================================================================

## Scelta delle fazioni da colpire in un'area: v = {civ, a, k, escludi[], solo[]} -> ritorna [[a, fz, q], ...]
func e_bersagli(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v["a"]
	match f["pc"]:
		0:
			v["scelti"] = {}
			v["resto"] = int(v["k"])
			f["pc"] = 1
		1:
			if v["resto"] <= 0:
				_fine_bersagli(f)
				return
			var opz := []
			for fz in fazioni_in(a, v.get("escludi", [])):
				if v.get("solo", []).size() > 0 and not v["solo"].has(fz):
					continue
				if m.n(a, fz) - int(v["scelti"].get(fz, 0)) > 0:
					opz.append(fz)
			if opz.is_empty():
				_fine_bersagli(f)
				return
			if opz.size() == 1:
				v["scelti"][opz[0]] = int(v["scelti"].get(opz[0], 0)) + 1
				v["resto"] -= 1
				return
			f["pc"] = 2
			m.chiedi(v["civ"], "opzione", opz, "fz", "msg_scegli_fazione", [a, v["resto"]])
		2:
			v["scelti"][v["fz"]] = int(v["scelti"].get(v["fz"], 0)) + 1
			v["resto"] -= 1
			f["pc"] = 1

func _fine_bersagli(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var r := []
	for fz in v["scelti"]:
		r.append([v["a"], fz, int(v["scelti"][fz])])
	m.fine_proc(f, r)

## Scelta di aree contigue in sequenza: v = {civ, min, max, tipo, con_dischi, filtro_extra, msg} -> ritorna [aree]
func e_contigue(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["scelte"] = []
			f["pc"] = 1
		1:
			if v["scelte"].size() >= int(v["max"]):
				m.fine_proc(f, v["scelte"])
				return
			var opz := []
			for a in Dati.elenco_aree:
				if m.bloccata(a) or v["scelte"].has(a):
					continue
				var t: String = v.get("tipo", "tutte")
				if t == "terra" and not Dati.terra(a):
					continue
				if t == "mare" and not Dati.mare(a):
					continue
				if v.get("con_dischi", true) and m.totale(a) == 0:
					continue
				if v.get("lista", []).size() > 0 and not v["lista"].has(a):
					continue
				if v["scelte"].size() > 0 and not adiacente_a_insieme(a, v["scelte"]):
					continue
				opz.append(a)
			if opz.is_empty():
				m.fine_proc(f, v["scelte"])
				return
			if v["scelte"].size() >= int(v["min"]):
				opz.append("")
			f["pc"] = 2
			m.chiedi(v["civ"], "area", opz, "a", v.get("msg", "msg_area_contigua"), [v["scelte"].size() + 1, v["max"]])
		2:
			if v["a"] == "":
				m.fine_proc(f, v["scelte"])
				return
			v["scelte"].append(v["a"])
			f["pc"] = 1

## Sostituzione di dischi con altri (Oratore, Crociata, Poeta, Scisma...): v = {voci:[[a, fz, q]], con: fazione o "barb", ignora_limite}
func e_sostituisci(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["prima"] = {}
			for x in v["voci"]:
				v["prima"][x[0] + "|" + x[1]] = int(x[2])
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": v["voci"], "causa": "sostituzione"}, "tolti")
		1:
			# chi sostituisce aggiunge comunque un disco per ogni disco che sarebbe stato rimosso
			for x in v["voci"]:
				var q: int = int(x[2])
				var k: int = m.metti(x[0], v["con"], q, v.get("ignora_limite", false))
				if k > 0:
					m.log_ev("log_piazza", [v["con"], x[0]])
			m.fine_proc(f)

# =====================================================================================
# CARTE FATO
# =====================================================================================

## Rimuovi 1 disco da ciascuna di 2 aree contigue
func c1(f: Dictionary) -> void:
	_rimuovi_contigue(f, 2, 2, "tutte", 1)

func c23(f: Dictionary) -> void:
	_rimuovi_contigue(f, 3, 3, "terra", 1)

func c24(f: Dictionary) -> void:
	_rimuovi_contigue(f, 1, 4, "terra", 1)

## Schema comune: scegli aree contigue, poi in ognuna togli k dischi
func _rimuovi_contigue(f: Dictionary, mn: int, mx: int, tipo: String, k: int) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			f["pc"] = 1
			m.chiama("e_contigue", {"civ": v["civ"], "min": mn, "max": mx, "tipo": tipo}, "aree")
		1:
			v["voci"] = []
			v["i"] = 0
			f["pc"] = 2
		2:
			if v["i"] >= v["aree"].size():
				confine(f, 4)
				return
			var a: String = v["aree"][v["i"]]
			v["i"] += 1
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": v["civ"], "a": a, "k": k}, "b")
		3:
			v["voci"].append_array(v["b"])
			f["pc"] = 2
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": v["voci"]})
		5:
			fine(f)

## Eruzione vulcanica
func c2(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_con_dischi()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_area_colpita")
		1:
			f["pc"] = 2
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 2}, "b0")
		2:
			v["voci"] = v["b0"].duplicate()
			v["adj"] = []
			f["pc"] = 3
		3:
			if v["adj"].size() >= 2:
				confine(f, 6)
				return
			var opz := []
			for b in Dati.adiacenti(v["a"]):
				if m.totale(b) > 0 and not v["adj"].has(b):
					opz.append(b)
			if opz.is_empty():
				confine(f, 6)
				return
			f["pc"] = 4
			m.chiedi(c, "area", opz, "b", "msg_scegli_area_adiacente")
		4:
			v["adj"].append(v["b"])
			f["pc"] = 5
			m.chiama("e_bersagli", {"civ": c, "a": v["b"], "k": 1}, "bb")
		5:
			v["voci"].append_array(v["bb"])
			f["pc"] = 3
		6:
			if annullata(f):
				return
			f["pc"] = 7
			m.chiama("rimuovi", {"voci": v["voci"]})
		7:
			fine(f)

## Carestia locale
func c3(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := citta_tutte()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "cit", "msg_scegli_citta")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var p: PackedStringArray = v["cit"].split("|")
			v["a"] = p[0]
			v["vit"] = p[1]
			f["pc"] = 3
			m.chiama("rimuovi", {"voci": [[p[0], p[1], 1]]})
		3:
			var vit: String = v["vit"]
			if m.n(v["a"], vit) <= 0 and m.st["civ"][vit]["mano"].is_empty():
				fine(f)
				return
			var opz := []
			if m.n(v["a"], vit) > 0:
				opz.append("disco")
			if not m.st["civ"][vit]["mano"].is_empty():
				opz.append("carta")
			f["pc"] = 4
			m.chiedi(vit, "opzione", opz, "sc", "msg_carestia", [v["a"]])
		4:
			var vit: String = v["vit"]
			if v["sc"] == "disco":
				f["pc"] = 6
				m.chiama("rimuovi", {"voci": [[v["a"], vit, 1]]})
			else:
				f["pc"] = 5
				m.chiedi(vit, "carta", m.st["civ"][vit]["mano"].duplicate(), "via", "msg_scarta_una")
		5:
			m.st["civ"][v["vit"]]["mano"].erase(int(v["via"]))
			m.scarta(int(v["via"]))
			fine(f)
		6:
			fine(f)

## Rimuovi 2 dischi da una Città (Pestilenza locale, Nepotismo)
func c4(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			var opz := citta_tutte()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(v["civ"], "opzione", opz, "cit", "msg_scegli_citta")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var p: PackedStringArray = v["cit"].split("|")
			f["pc"] = 3
			m.chiama("rimuovi", {"voci": [[p[0], p[1], 2]]})
		3:
			fine(f)

func c10(f: Dictionary) -> void:
	c4(f)

## Tempesta in mare
func c5(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.mare(a) and not m.bloccata(a):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_mare")
		1:
			v["altre"] = []
			f["pc"] = 2
		2:
			if v["altre"].size() >= 2:
				confine(f, 4)
				return
			var opz := [""]
			for b in Dati.adiacenti(v["a"]):
				if Dati.mare(b) and not v["altre"].has(b) and not m.bloccata(b):
					opz.append(b)
			f["pc"] = 3
			m.chiedi(c, "area", opz, "b", "msg_scegli_mare_adiacente")
		3:
			if v["b"] == "":
				confine(f, 4)
				return
			v["altre"].append(v["b"])
			f["pc"] = 2
		4:
			if annullata(f):
				return
			var voci := []
			for a in [v["a"]] + v["altre"]:
				for fz in fazioni_in(a):
					voci.append([a, fz, m.n(a, fz)])
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": voci})
		5:
			fine(f)

## Stratega (Competizione)
func c6(f: Dictionary) -> void:
	_bianchi_comp(f, 3, false)

## Forgia: armature (Competizione, solo terra)
func c26(f: Dictionary) -> void:
	_bianchi_comp(f, 4, true)

func _bianchi_comp(f: Dictionary, altre: int, solo_terra: bool) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a != "" and (not solo_terra or Dati.terra(a)):
				m.metti_bianco(a, c, 1)
			v["usate"] = [a]
			f["pc"] = 1
		1:
			if v["usate"].size() > altre:
				fine(f)
				return
			var opz := [""]
			for b in m.st["area"]:
				if v["usate"].has(b) or m.st["comp_fatte"].has(b):
					continue
				if solo_terra and not Dati.terra(b):
					continue
				if m.contesa(b) and m.occupa(b, c):
					opz.append(b)
			if opz.size() == 1:
				fine(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_bianco_altra")
		2:
			if v["b"] == "":
				fine(f)
				return
			m.metti_bianco(v["b"], c, 1)
			v["usate"].append(v["b"])
			f["pc"] = 1

## Bonifica
func c7(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := [""]
			for a in m.aree_di(c):
				if Dati.terra(a) and m.controlla(a, c) and m.piazzabile(a, c):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_bonifica")
		1:
			if v["a"] == "":
				confine(f, 3)
				return
			var opz := [""]
			for b in Dati.adiacenti(v["a"]):
				if Dati.terra(b) and m.controlla(b, c) and m.piazzabile(b, c):
					opz.append(b)
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_bonifica")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			for a in [v.get("a", ""), v.get("b", "")]:
				if a != "" and m.metti(a, c, 1) > 0:
					m.log_ev("log_piazza", [c, a])
			fine(f)

## Assassino, Corruzione: risposte (non si giocano da sole)
func c8(f: Dictionary) -> void:
	fine(f)

func c15(f: Dictionary) -> void:
	fine(f)

## Spia
func c9(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.avversari(c):
				if not m.st["civ"][x]["mano"].is_empty():
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var mano: Array = m.st["civ"][v["chi"]]["mano"]
			if not mano.is_empty():
				var id: int = mano[m.casuale(mano.size())]
				mano.erase(id)
				m.st["civ"][c]["mano"].append(id)
				m.log_ev("log_ruba", [c, v["chi"]])
			f["pc"] = 3
			m.chiama("limite_mano", {"civ": c})
		3:
			fine(f)

## Pirati
func c11(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.mare(a) and not m.bloccata(a):
					for b in Dati.adiacenti(a):
						if Dati.mare(b) and not m.bloccata(b):
							opz.append(a)
							break
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_mare")
		1:
			var opz := []
			for b in Dati.adiacenti(v["a"]):
				if Dati.mare(b) and not m.bloccata(b):
					opz.append(b)
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_scegli_mare_adiacente")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			var voci := []
			for a in [v["a"], v["b"]]:
				for fz in fazioni_in(a):
					voci.append([a, fz, m.n(a, fz)])
			f["pc"] = 4
			m.chiama("rimuovi", {"voci": voci})
		4:
			for a in [v["a"], v["b"]]:
				m.metti(a, B, 1)
			fine(f)

## Profughi
func c12(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.terra(a) and not m.bloccata(a) and (not Dati.bordi(a).is_empty() or _vicino_linea(a)):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_profughi")
		1:
			f["pc"] = 2
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1}, "b")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			f["pc"] = 4
			m.chiama("rimuovi", {"voci": v["b"]})
		4:
			m.metti(v["a"], B, 2)
			fine(f)

## Nelle mappe ridotte la linea di dischi bianchi è un bordo
func _vicino_linea(a: String) -> bool:
	for b in Dati.adiacenti(a):
		if m.bloccata(b):
			return true
	return false

## Eresia
func c13(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := citta_tutte()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "cit", "msg_scegli_citta")
		1:
			var p: PackedStringArray = v["cit"].split("|")
			v["a"] = p[0]
			v["pad"] = p[1]
			v["voci"] = [[p[0], p[1], 1]]
			v["adj"] = []
			for b in Dati.adiacenti(p[0]):
				if Dati.terra(b) and m.occupa(b, p[1]):
					v["adj"].append(b)
			v["i"] = 0
			f["pc"] = 2
		2:
			if v["i"] >= v["adj"].size():
				confine(f, 4)
				return
			var b: String = v["adj"][v["i"]]
			v["i"] += 1
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": b, "k": 1}, "bb")
		3:
			v["voci"].append_array(v["bb"])
			f["pc"] = 2
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": v["voci"]})
		5:
			fine(f)

## Fervore religioso
func c14(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_con_dischi("terra")
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_fervore")
		1:
			var opz := fazioni_in(v["a"])
			if opz.size() == 1:
				v["col"] = opz[0]
				confine(f, 3)
				return
			f["pc"] = 2
			m.chiedi(c, "opzione", opz, "col", "msg_scegli_colore")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			for b in [v["a"]] + Dati.adiacenti(v["a"]):
				if Dati.terra(b) and m.metti(b, v["col"], 1) > 0:
					m.log_ev("log_piazza", [v["col"], b])
			fine(f)

## Commercio locale
func c16(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var colori := {}
			for a in m.st["area"]:
				if not Dati.terra(a):
					continue
				for fz in fazioni_in(a):
					for b in Dati.adiacenti(a):
						if Dati.terra(b) and m.occupa(b, fz):
							colori[fz] = true
			if colori.is_empty():
				confine(f, 5)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", colori.keys(), "col", "msg_scegli_colore")
		1:
			var opz := []
			for a in m.aree_di(v["col"]):
				if Dati.terra(a):
					for b in Dati.adiacenti(a):
						if Dati.terra(b) and m.occupa(b, v["col"]):
							opz.append(a)
							break
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_commercio")
		2:
			var opz := []
			for b in Dati.adiacenti(v["a"]):
				if Dati.terra(b) and m.occupa(b, v["col"]):
					opz.append(b)
			f["pc"] = 3
			m.chiedi(c, "area", opz, "b", "msg_commercio")
		3:
			confine(f, 4)
		4:
			if annullata(f):
				return
			m.guadagna(c, 1)
			for a in [v["a"], v["b"]]:
				if m.metti(a, v["col"], 1) > 0:
					m.log_ev("log_piazza", [v["col"], a])
			fine(f)
		5:
			if annullata(f):
				return
			m.guadagna(c, 1)
			fine(f)

## Oratore
func c17(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in m.st["area"]:
				if Dati.terra(a) and fazioni_in(a, [B]).size() >= 2:
					opz.append(a)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_oratore")
		1:
			f["pc"] = 2
			m.chiedi(c, "opzione", fazioni_in(v["a"], [B]), "via", "msg_oratore_togli")
		2:
			var opz := fazioni_in(v["a"], [B, v["via"]])
			f["pc"] = 3
			m.chiedi(c, "opzione", opz, "con", "msg_oratore_metti")
		3:
			var mx: int = min(2, m.n(v["a"], v["via"]))
			var opz := []
			for i in range(1, mx + 1):
				opz.append(str(i))
			f["pc"] = 4
			m.chiedi(c, "opzione", opz, "q", "msg_quanti")
		4:
			confine(f, 5)
		5:
			if annullata(f):
				return
			f["pc"] = 6
			m.chiama("e_sostituisci", {"voci": [[v["a"], v["via"], int(v["q"])]], "con": v["con"]})
		6:
			fine(f)

## Età dell'oro
func c18(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			m.guadagna(c, 1)
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 2, "filtro": "adiacenti_occupate", "stessa_area": true})
		2:
			fine(f)

## Cattivi presagi: si usa solo in risposta alle Meraviglie
func c19(f: Dictionary) -> void:
	fine(f)

## Superstizione dilagante
func c20(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.terra(a) and not m.bloccata(a):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_superstizione")
		1:
			f["pc"] = 2
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1}, "b")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			f["pc"] = 4
			m.chiama("rimuovi", {"voci": v["b"]})
		4:
			m.st["cilindri"][v["a"]] = "superstizione"
			m.log_ev("log_cilindro", [v["a"]])
			fine(f)

## Grande terremoto
func c21(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_con_dischi()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_area_colpita")
		1:
			var opz := []
			for b in Dati.adiacenti(v["a"]):
				if not m.bloccata(b):
					opz.append(b)
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_scegli_area_adiacente")
		2:
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 2}, "x")
		3:
			v["voci"] = v["x"].duplicate()
			f["pc"] = 4
			m.chiama("e_bersagli", {"civ": c, "a": v["b"], "k": 2}, "y")
		4:
			v["voci"].append_array(v["y"])
			confine(f, 5)
		5:
			if annullata(f):
				return
			f["pc"] = 6
			m.chiama("rimuovi", {"voci": v["voci"]})
		6:
			fine(f)

## Grandi vulcani
func c22(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var case_attive := []
			for x in m.attive():
				case_attive.append(Dati.CASA[x])
			var opz := []
			for a in Dati.elenco_aree:
				if not m.bloccata(a) and not case_attive.has(a):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_area_colpita")
		1:
			v["voci"] = []
			for fz in fazioni_in(v["a"]):
				v["voci"].append([v["a"], fz, m.n(v["a"], fz)])
			v["adj"] = []
			for b in Dati.adiacenti(v["a"]):
				if m.totale(b) > 0:
					v["adj"].append(b)
			v["i"] = 0
			f["pc"] = 2
		2:
			if v["i"] >= v["adj"].size():
				confine(f, 4)
				return
			var b: String = v["adj"][v["i"]]
			v["i"] += 1
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": b, "k": 1}, "bb")
		3:
			v["voci"].append_array(v["bb"])
			f["pc"] = 2
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": v["voci"]})
		5:
			fine(f)

## Saga eroica (Investimento)
func c25(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var C: Dictionary = m.st["civ"][c]
	if v.get("fine_crescita", false):
		match f["pc"]:
			0:
				if int(C["invest"].get("25", 0)) < 1:
					fine(f)
					return
				f["pc"] = 1
				m.chiedi(c, "opzione", ["no", "piazza", "talento"], "sc", "msg_saga")
			1:
				if v["sc"] == "no":
					fine(f)
					return
				var q: int = min(2, int(C["invest"]["25"]))
				C["invest"]["25"] = int(C["invest"]["25"]) - q
				C["riserva"] += q
				v["q"] = q
				if int(C["invest"]["25"]) <= 0:
					C["invest"].erase("25")
					m.scarta(25)
				if v["sc"] == "talento":
					m.guadagna(c, 1)
					m.pv(c, 1)
					fine(f)
					return
				f["pc"] = 2
				m.chiama("piazza", {"civ": c, "n": q, "filtro": "ovunque", "stessa_area": true, "facoltativo": false})
			2:
				fine(f)
		return
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			_investi(c, 25, 4)
			fine(f, "investita")

func _investi(c: String, id: int, k: int) -> void:
	var C: Dictionary = m.st["civ"][c]
	var q: int = min(k, C["riserva"])
	C["riserva"] -= q
	C["invest"][str(id)] = q
	m.log_ev("log_investe", [c, id, q])
	if q == 0:
		C["invest"].erase(str(id))
		m.scarta(id)

## Aratro migliorato / Raccolto abbondante
func c27(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			m.guadagna(c, 1)
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 3, "filtro": "terra_occupate", "distinte": true})
		2:
			fine(f)

func c64(f: Dictionary) -> void:
	c27(f)

## Le sabbie del tempo
func c28(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for w in m.merav_attive():
				opz.append(str(w))
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "w", "msg_sabbie")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var w: Dictionary = m.st["merav"][v["w"]]
			if w["civ"] != "" and m.st["civ"].has(w["civ"]):
				m.st["civ"][w["civ"]]["riserva"] += int(w["dischi"])
			w["dischi"] = 0
			w["bianchi"] = 0
			w["stato"] = "sepolta"
			m.log_ev("log_sepolta", [int(v["w"])])
			fine(f)

## Mercante
func c29(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.avversari(c):
				if m.st["civ"][x]["mano"].size() >= 2:
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var mano: Array = m.st["civ"][v["chi"]]["mano"]
			v["prese"] = []
			for i in 2:
				if mano.is_empty():
					break
				var id: int = mano[m.casuale(mano.size())]
				mano.erase(id)
				v["prese"].append(id)
			if v["prese"].size() < 2:
				m.st["civ"][c]["mano"].append_array(v["prese"])
				f["pc"] = 4
				return
			f["pc"] = 3
			m.chiedi(c, "carta", v["prese"].duplicate(), "tieni", "msg_mercante")
		3:
			var t: int = int(v["tieni"])
			m.st["civ"][c]["mano"].append(t)
			v["prese"].erase(t)
			m.st["civ"][v["chi"]]["mano"].append_array(v["prese"])
			f["pc"] = 4
		4:
			m.guadagna(c, 1)
			m.guadagna(v["chi"], 1)
			f["pc"] = 5
			m.chiama("limite_mano", {"civ": c})
		5:
			fine(f)

## Malcostume
func c30(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := citta_tutte()
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "x", "msg_scegli_citta")
		1:
			var p: PackedStringArray = v["x"].split("|")
			v["voci"] = [[p[0], p[1], 2]]
			var opz := [""]
			for a in m.citta_di(p[1]):
				if a != p[0]:
					opz.append(a)
			v["pad"] = p[1]
			f["pc"] = 2
			m.chiedi(c, "area", opz, "y", "msg_seconda_citta")
		2:
			if v["y"] != "":
				v["voci"].append([v["y"], v["pad"], 2])
			confine(f, 3)
		3:
			if annullata(f):
				return
			f["pc"] = 4
			m.chiama("rimuovi", {"voci": v["voci"]})
		4:
			fine(f)

## Covo di pirati
func c31(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.terra(a) and Dati.isola(a) != "" and not m.bloccata(a):
					if a == "minos" and civ_attiva("minosse"):
						continue
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_covo")
		1:
			var opz := []
			for b in Dati.adiacenti(v["a"]):
				if Dati.basso(b) and not m.bloccata(b):
					opz.append(b)
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_scegli_mare_adiacente")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			m.metti(v["a"], B, 2)
			m.metti(v["b"], B, 2)
			m.elimina_eccessi()
			fine(f)

## Regina prigioniera
func c32(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in m.st["area"]:
				if Dati.basso(a) and fazioni_in(a, [c]).size() > 0 and m.piazzabile(a, c):
					opz.append(a)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_mare")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			m.metti(v["a"], c, 2)
			m.log_ev("log_piazza", [c, v["a"]])
			fine(f)

## Scisma
func c33(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_con_dischi("terra", [B])
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scisma")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			if not m.st.has("ignora_limite_aree"):
				m.st["ignora_limite_aree"] = []
			m.st["ignora_limite_aree"].append(v["a"])
			var voci := []
			for fz in fazioni_in(v["a"], [B]):
				voci.append([v["a"], fz, m.n(v["a"], fz)])
			f["pc"] = 3
			m.chiama("e_sostituisci", {"voci": voci, "con": B, "ignora_limite": true})
		3:
			fine(f)

## Crociata
func c34(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in m.st["area"]:
				if Dati.terra(a) and fazioni_in(a, [c]).size() > 0 and occupa_qualche_adiacente(c, a):
					opz.append(a)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_crociata")
		1:
			f["pc"] = 2
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 2, "escludi": [c]}, "b")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			f["pc"] = 4
			m.chiama("e_sostituisci", {"voci": v["b"], "con": c})
		4:
			fine(f)

## Flotta mercantile
func c35(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var lista := aree_filtro(c, c, "ovunque")
			var mari := []
			for a in lista:
				if Dati.mare(a):
					mari.append(a)
			f["pc"] = 1
			m.chiama("e_contigue", {"civ": c, "min": 1, "max": 3, "tipo": "mare", "con_dischi": false, "lista": mari}, "aree")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			for a in v["aree"]:
				if m.metti(a, c, 1) > 0:
					m.log_ev("log_piazza", [c, a])
			fine(f)

## Legislatore
func c36(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 3, "filtro": "terra_occupate", "distinte": true})
		2:
			v["pescate"] = []
			for i in 2:
				var id: int = m.pesca_una()
				if id != 0:
					v["pescate"].append(id)
			v["ev"] = []
			for id in v["pescate"]:
				if m.carta_evento(id):
					v["ev"].append(id)
			for id in v["ev"]:
				v["pescate"].erase(id)
			f["pc"] = 3
		3:
			if not v["ev"].is_empty():
				var id: int = v["ev"].pop_back()
				f["pc"] = 31
				m.chiama("evento", {"id": id, "civ": c})
				return
			f["pc"] = 4
		31:
			var id: int = m.pesca_una()
			if id != 0:
				if m.carta_evento(id):
					v["ev"].append(id)
				else:
					v["pescate"].append(id)
			f["pc"] = 3
		4:
			if v["pescate"].is_empty():
				fine(f)
				return
			if v["pescate"].size() == 1:
				m.st["civ"][c]["mano"].append(v["pescate"][0])
				f["pc"] = 6
				m.chiama("limite_mano", {"civ": c})
				return
			f["pc"] = 5
			m.chiedi(c, "carta", v["pescate"].duplicate(), "tieni", "msg_tieni_una")
		5:
			var t: int = int(v["tieni"])
			m.st["civ"][c]["mano"].append(t)
			for id in v["pescate"]:
				if id != t:
					m.scarta(id)
			f["pc"] = 6
			m.chiama("limite_mano", {"civ": c})
		6:
			fine(f)

## Poeta
func c37(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["aree"] = []
			v["voci"] = []
			f["pc"] = 1
		1:
			if v["aree"].size() >= 3:
				confine(f, 4)
				return
			var opz := []
			for a in m.st["area"]:
				if Dati.terra(a) and not v["aree"].has(a) and fazioni_in(a, [c]).size() > 0:
					opz.append(a)
			if opz.is_empty():
				confine(f, 4)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_poeta")
		2:
			v["aree"].append(v["a"])
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1, "escludi": [c]}, "b")
		3:
			v["voci"].append_array(v["b"])
			f["pc"] = 1
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("e_sostituisci", {"voci": v["voci"], "con": c})
		5:
			fine(f)

## Oracolo di Delfi: giocato all'inizio del Passo di Enea
func c38(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := ["scambia"]
			if not m.merav_attive().is_empty() and m.st["civ"][c]["riserva"] > 0:
				opz.append("meraviglia")
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "sc", "msg_oracolo")
		1:
			if v["sc"] == "scambia":
				f["pc"] = 2
				m.chiedi(c, "opzione", m.avversari(c), "chi", "msg_scegli_avversario")
			else:
				var opz := []
				for w in m.merav_attive():
					opz.append(str(w))
				f["pc"] = 2
				m.chiedi(c, "opzione", opz, "w", "msg_oracolo_merav")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			if v["sc"] == "scambia":
				_scambia_ordine(c, v["chi"])
			else:
				if m.st["civ"][c]["riserva"] > 0:
					m.st["civ"][c]["riserva"] -= 1
					var w: Dictionary = m.st["merav"][v["w"]]
					# il disco aggiunto è di chi gioca la carta: va sulla carta del proprietario e torna a lui
					if w["civ"] == c:
						w["dischi"] = int(w["dischi"]) + 1
					else:
						m.st["civ"][c]["riserva"] += 1
						if m.st["civ"][w["civ"]]["riserva"] > 0:
							m.st["civ"][w["civ"]]["riserva"] -= 1
							w["dischi"] = int(w["dischi"]) + 1
			fine(f)

func _scambia_ordine(a: String, b: String) -> void:
	var o: Array = m.st["ordine"]
	var i := o.find(a)
	var j := o.find(b)
	if i >= 0 and j >= 0:
		o[i] = b
		o[j] = a
		m.log_ev("log_scambia_ordine", [a, b])

## Disordini civili
func c39(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["voci"] = []
			v["aree"] = []
			f["pc"] = 1
		1:
			if v["aree"].size() >= 4:
				confine(f, 4)
				return
			var opz := []
			for a in m.st["area"]:
				if not Dati.terra(a) or v["aree"].has(a):
					continue
				for fz in fazioni_in(a, [B]):
					if m.n(a, fz) >= 2:
						opz.append(a)
						break
			if opz.is_empty():
				confine(f, 4)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_disordini")
		2:
			v["aree"].append(v["a"])
			var opz := []
			for fz in fazioni_in(v["a"], [B]):
				if m.n(v["a"], fz) >= 2:
					opz.append(fz)
			if opz.size() == 1:
				v["voci"].append([v["a"], opz[0], 1])
				f["pc"] = 1
				return
			f["pc"] = 3
			m.chiedi(c, "opzione", opz, "fz", "msg_scegli_fazione", [v["a"], 1])
		3:
			v["voci"].append([v["a"], v["fz"], 1])
			f["pc"] = 1
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("e_sostituisci", {"voci": v["voci"], "con": B})
		5:
			fine(f)

## Terremoti millenari
func c40(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if not m.bloccata(a):
					opz.append(a)
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_area_colpita")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var voci := []
			for b in Dati.entro(v["a"], 2):
				for fz in fazioni_in(b, [B]):
					if m.e_citta(b, fz):
						voci.append([b, fz, 1])
			f["pc"] = 3
			m.chiama("rimuovi", {"voci": voci})
		3:
			fine(f)

## Vulcani millenari, Diluvio biblico, Morte nera: un totale di dischi da almeno 3 aree contigue
func c41(f: Dictionary) -> void:
	_totale_contigue(f, 4, "tutte", false)

func c42(f: Dictionary) -> void:
	_totale_contigue(f, 4, "terra", false)

func c43(f: Dictionary) -> void:
	_totale_contigue(f, 5, "terra", true)

func _totale_contigue(f: Dictionary, tot: int, tipo: String, lascia_uno: bool) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var lista := []
			for a in m.st["area"]:
				if tipo == "terra" and not Dati.terra(a):
					continue
				if lascia_uno and m.totale(a) < 2:
					continue
				lista.append(a)
			f["pc"] = 1
			m.chiama("e_contigue", {"civ": c, "min": 3, "max": tot, "tipo": tipo, "lista": lista}, "aree")
		1:
			v["voci"] = []
			v["conta"] = {}
			v["i"] = 0
			v["resto"] = tot
			f["pc"] = 2
		2:
			# almeno un disco per area scelta
			if v["i"] >= v["aree"].size():
				f["pc"] = 4
				return
			var a: String = v["aree"][v["i"]]
			v["i"] += 1
			v["resto"] -= 1
			v["conta"][a] = 1
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": a, "k": 1}, "b")
		3:
			v["voci"].append_array(v["b"])
			f["pc"] = 2
		4:
			# il resto, a scelta, nelle aree scelte
			if v["resto"] <= 0:
				confine(f, 7)
				return
			var opz := []
			for a in v["aree"]:
				var gia: int = int(v["conta"].get(a, 0))
				var max_qui: int = m.totale(a) - (1 if lascia_uno else 0)
				if gia < max_qui:
					opz.append(a)
			if opz.is_empty():
				confine(f, 7)
				return
			f["pc"] = 5
			m.chiedi(c, "area", opz, "a", "msg_altro_disco")
		5:
			v["conta"][v["a"]] = int(v["conta"].get(v["a"], 0)) + 1
			v["resto"] -= 1
			f["pc"] = 6
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1}, "b")
		6:
			v["voci"].append_array(v["b"])
			f["pc"] = 4
		7:
			if annullata(f):
				return
			f["pc"] = 8
			m.chiama("rimuovi", {"voci": _unisci_voci(v["voci"])})
		8:
			fine(f)

func _unisci_voci(voci: Array) -> Array:
	var d := {}
	var ordine := []
	for x in voci:
		var k: String = x[0] + "|" + x[1]
		if not d.has(k):
			d[k] = 0
			ordine.append(k)
		d[k] += int(x[2])
	var r := []
	for k in ordine:
		var p: PackedStringArray = k.split("|")
		r.append([p[0], p[1], d[k]])
	return r

## Venti di Eolo
func c44(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["aree"] = []
			v["voci"] = []
			f["pc"] = 1
		1:
			if v["aree"].size() >= 4:
				confine(f, 4)
				return
			var opz := []
			for a in aree_con_dischi("mare"):
				if not v["aree"].has(a):
					opz.append(a)
			if opz.is_empty():
				confine(f, 4)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_scegli_mare")
		2:
			v["aree"].append(v["a"])
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1}, "b")
		3:
			v["voci"].append_array(v["b"])
			f["pc"] = 1
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": v["voci"]})
		5:
			fine(f)

## Traditore
func aree_traditore(c: String) -> Array:
	var r := []
	for a in m.st["area"]:
		if Dati.terra(a) and m.contesa(a) and m.occupa(a, c):
			for x in fazioni_in(a, [c, B]):
				if Dati.casa_di(a) != x or a == "troy":
					r.append(a)
					break
	return r

func c45(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_traditore(c)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_traditore_area")
		1:
			var opz := []
			for x in fazioni_in(v["a"], [c, B]):
				if Dati.casa_di(v["a"]) != x or v["a"] == "troy":
					opz.append(x)
			f["pc"] = 2
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		2:
			f["pc"] = 3
			m.chiama("rimuovi", {"voci": [[v["a"], v["chi"], m.n(v["a"], v["chi"])]]})
		3:
			fine(f)

## Monetazione
func c46(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			v["usate"] = []
			v["fatti"] = 0
			f["pc"] = 2
		2:
			if v["fatti"] >= 4:
				fine(f)
				return
			var nuove_servono: int = max(0, 3 - v["usate"].size())
			var resto: int = 4 - v["fatti"]
			var opz := aree_filtro(c, c, "ovunque")
			if nuove_servono >= resto:
				for u in v["usate"]:
					opz.erase(u)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 3
			m.chiedi(c, "area", opz, "a", "msg_piazza", [resto, c])
		3:
			if m.metti(v["a"], c, 1) > 0:
				m.log_ev("log_piazza", [c, v["a"]])
			if not v["usate"].has(v["a"]):
				v["usate"].append(v["a"])
			v["fatti"] += 1
			f["pc"] = 2

## Demagogo
func c47(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.attive():
				if m.dischi_mappa(x) > 0:
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_civilta")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			v["voci"] = []
			v["resto"] = min(4, m.dischi_mappa(v["chi"]))
			v["conta"] = {}
			f["pc"] = 3
		3:
			if v["resto"] <= 0:
				f["pc"] = 5
				m.chiama("rimuovi", {"voci": _unisci_voci(v["voci"])})
				return
			var opz := []
			for a in m.aree_di(v["chi"]):
				if m.n(a, v["chi"]) > int(v["conta"].get(a, 0)):
					opz.append(a)
			if opz.is_empty():
				v["resto"] = 0
				return
			f["pc"] = 4
			m.chiedi(v["chi"], "area", opz, "a", "msg_demagogo", [v["resto"]])
		4:
			v["voci"].append([v["a"], v["chi"], 1])
			v["conta"][v["a"]] = int(v["conta"].get(v["a"], 0)) + 1
			v["resto"] -= 1
			f["pc"] = 3
		5:
			fine(f)

## Blasfemia
func c48(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := aree_con_dischi("terra")
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_scegli_area_colpita")
		1:
			f["pc"] = 2
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 2}, "b")
		2:
			confine(f, 3)
		3:
			if annullata(f):
				return
			f["pc"] = 4
			m.chiama("rimuovi", {"voci": v["b"]})
		4:
			fine(f)

## Popoli del mare
func c49(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.terra(a) and not m.bloccata(a):
					for b in Dati.adiacenti(a):
						if Dati.mare(b):
							opz.append(a)
							break
			f["pc"] = 1
			m.chiedi(c, "area", opz, "a", "msg_barbari_dove")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			m.metti(v["a"], B, 3)
			m.log_ev("log_barbari", [v["a"], 3])
			fine(f)

## Gran sacerdotessa, Pontefice, Profeta, Falso profeta, Segno dal cielo, Guaritore: solo risposte
func c50(f: Dictionary) -> void:
	fine(f)

func c54(f: Dictionary) -> void:
	fine(f)

func c65(f: Dictionary) -> void:
	fine(f)

func c66(f: Dictionary) -> void:
	fine(f)

func c68(f: Dictionary) -> void:
	fine(f)

func c96(f: Dictionary) -> void:
	fine(f)

## Altare sacrificale
func c51(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			v["k"] = 0
			f["pc"] = 2
		2:
			if v["k"] >= 3:
				fine(f)
				return
			var opz := [""]
			for a in m.aree_di(c):
				opz.append(a)
			f["pc"] = 3
			m.chiedi(c, "area", opz, "a", "msg_altare", [3 - v["k"]])
		3:
			if v["a"] == "":
				fine(f)
				return
			m._togli(v["a"], c, 1)
			m.guadagna(c, 1)
			v["k"] += 1
			f["pc"] = 2

## Re filosofo
func c52(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 4, "filtro": "ovunque", "distinte": true})
		2:
			m.guadagna(c, 1)
			fine(f)

## Vello d'oro truffaldino
func c53(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			f["pc"] = 1
			m.chiedi(c, "opzione", m.avversari(c), "chi", "msg_scegli_avversario")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var x: String = v["chi"]
			if m.st["civ"][x]["tesoro"] > 0:
				m.guadagna(x, -1)
				m.pv(x, -2)
			else:
				m.pv(x, -3)
			fine(f)

## Guerra civile
func c55(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.avversari(c):
				if m.dischi_mappa(x) > 0:
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			f["pc"] = 2
			m.chiama("e_contigue", {"civ": c, "min": 1, "max": 5, "lista": m.aree_di(v["chi"])}, "aree")
		2:
			v["conta"] = {}
			v["resto"] = 5
			f["pc"] = 3
		3:
			if v["resto"] <= 0:
				confine(f, 5)
				return
			var opz := [""]
			for a in v["aree"]:
				if m.n(a, v["chi"]) > int(v["conta"].get(a, 0)):
					opz.append(a)
			if opz.size() == 1:
				confine(f, 5)
				return
			f["pc"] = 4
			m.chiedi(c, "area", opz, "a", "msg_guerra_civile", [v["resto"]])
		4:
			if v["a"] == "":
				confine(f, 5)
				return
			v["conta"][v["a"]] = int(v["conta"].get(v["a"], 0)) + 1
			v["resto"] -= 1
			f["pc"] = 3
		5:
			if annullata(f):
				return
			var voci := []
			for a in v["conta"]:
				voci.append([a, v["chi"], int(v["conta"][a])])
			f["pc"] = 6
			m.chiama("e_sostituisci", {"voci": voci, "con": B})
		6:
			fine(f)

## Maestro di spie
func c56(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.avversari(c):
				if not m.st["civ"][x]["mano"].is_empty():
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var mano: Array = m.st["civ"][v["chi"]]["mano"]
			if mano.is_empty():
				fine(f)
				return
			f["pc"] = 3
			m.chiedi(c, "carta", mano.duplicate(), "presa", "msg_maestro_spie", [v["chi"]])
		3:
			m.st["civ"][v["chi"]]["mano"].erase(int(v["presa"]))
			m.st["civ"][c]["mano"].append(int(v["presa"]))
			m.log_ev("log_ruba", [c, v["chi"]])
			f["pc"] = 4
			m.chiama("limite_mano", {"civ": c})
		4:
			fine(f)

## Razzie dei pirati
func c57(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["aree"] = []
			v["voci"] = []
			f["pc"] = 1
		1:
			if v["aree"].size() >= 3:
				confine(f, 4)
				return
			var opz := []
			for a in aree_con_dischi("mare", [B]):
				if not v["aree"].has(a):
					opz.append(a)
			if opz.is_empty():
				confine(f, 4)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_scegli_mare")
		2:
			v["aree"].append(v["a"])
			f["pc"] = 3
			m.chiama("e_bersagli", {"civ": c, "a": v["a"], "k": 1, "escludi": [B]}, "b")
		3:
			v["voci"].append_array(v["b"])
			f["pc"] = 1
		4:
			if annullata(f):
				return
			f["pc"] = 5
			m.chiama("e_sostituisci", {"voci": v["voci"], "con": B})
		5:
			fine(f)

## Ideologie radicali
func c58(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			for x in m.attive():
				for id in m.st["civ"][x]["mano"]:
					m.scarta(id)
				m.st["civ"][x]["mano"] = []
			m.st["mazzo"].append_array(m.st["scarti"])
			m.st["scarti"] = []
			m.mescola(m.st["mazzo"])
			v["i"] = 0
			f["pc"] = 2
		2:
			var att: Array = m.attive()
			if v["i"] >= att.size():
				fine(f, "rimossa")
				return
			var x: String = att[v["i"]]
			v["i"] += 1
			m.chiama("pesca", {"civ": x, "n": 2})

## Re mercante
func c59(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.avversari(c):
				for a in m.aree_di(x):
					if Dati.mare(a):
						opz.append(x)
						break
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			v["aree"] = []
			f["pc"] = 2
		2:
			if v["aree"].size() >= 3:
				confine(f, 4)
				return
			var opz := [""]
			for a in m.aree_di(v["chi"]):
				if Dati.mare(a) and not v["aree"].has(a):
					opz.append(a)
			if opz.size() == 1:
				confine(f, 4)
				return
			f["pc"] = 3
			m.chiedi(c, "area", opz, "a", "msg_re_mercante")
		3:
			if v["a"] == "":
				confine(f, 4)
				return
			v["aree"].append(v["a"])
			f["pc"] = 2
		4:
			if annullata(f):
				return
			var voci := []
			for a in v["aree"]:
				voci.append([a, v["chi"], 1])
			f["pc"] = 5
			m.chiama("e_sostituisci", {"voci": voci, "con": c})
		5:
			fine(f)

## Nube di cenere
func c60(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			v["coda"] = m.avversari(c)
			f["pc"] = 2
		2:
			if v["coda"].is_empty():
				fine(f)
				return
			var x: String = v["coda"][0]
			var mano: Array = m.st["civ"][x]["mano"]
			if not mano.is_empty():
				var id: int = mano[m.casuale(mano.size())]
				mano.erase(id)
				m.scarta(id)
				m.log_ev("log_scarta", [x, 1])
				v["coda"].pop_front()
				return
			var opz := []
			if m.dischi_mappa(x) > 0:
				opz.append("disco")
			if m.st["civ"][x]["tesoro"] > 0:
				opz.append("talento")
			if opz.is_empty():
				v["coda"].pop_front()
				return
			v["chi"] = x
			f["pc"] = 3
			m.chiedi(x, "opzione", opz, "sc", "msg_nube")
		3:
			var x: String = v["chi"]
			v["coda"].pop_front()
			if v["sc"] == "talento":
				m.guadagna(x, -1)
				f["pc"] = 2
				return
			f["pc"] = 4
			m.chiedi(x, "area", m.aree_di(x), "a", "msg_togli_tuo")
		4:
			f["pc"] = 5
			m.chiama("rimuovi", {"voci": [[v["a"], v["chi"], 1]], "sostituzione": false})
		5:
			f["pc"] = 2

## Capitano
func c61(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			m.guadagna(c, 1)
			var opz := []
			for x in m.fazioni(a):
				if x != B and m.st["civ"].has(x):
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_capitano_chi")
		1:
			var x: String = v["chi"]
			m.metti_bianco(a, x, 1)
			var opz := [""]
			for fz in fazioni_in(a):
				opz.append(fz)
			f["pc"] = 2
			m.chiedi(x, "opzione", opz, "via", "msg_capitano_togli", [a])
		2:
			if v["via"] == "":
				fine(f)
				return
			f["pc"] = 3
			m.chiama("rimuovi", {"voci": [[a, v["via"], 1]]})
		3:
			fine(f)

## Il tempo avanza (Evento)
func c62(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			if int(m.st["epoca"]) == 1 or int(m.st["turno"]) == 4:
				m.log_ev("log_nessun_effetto", [62])
				fine(f)
				return
			m.st["tempo_avanza"] = true
			m.log_ev("log_tempo_avanza")
			fine(f, "rimossa")

## Casa di commercio
func c63(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := ["piazza"]
			if m.dischi_mappa(c) >= 1:
				opz.append("talenti")
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "sc", "msg_casa_commercio")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			if v["sc"] == "piazza":
				f["pc"] = 5
				m.chiama("piazza", {"civ": c, "n": 2, "filtro": "ovunque"})
				return
			v["k"] = 0
			f["pc"] = 3
		3:
			if v["k"] >= 2 or m.dischi_mappa(c) == 0:
				m.guadagna(c, 2)
				fine(f)
				return
			f["pc"] = 4
			m.chiedi(c, "area", m.aree_di(c), "a", "msg_togli_tuo")
		4:
			m._togli(v["a"], c, 1)
			v["k"] += 1
			f["pc"] = 3
		5:
			fine(f)

## Gli dèi esigono un sacrificio
func c67(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.attive():
				if not m.st["civ"][x]["mano"].is_empty():
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_civilta")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var mano: Array = m.st["civ"][v["chi"]]["mano"]
			if mano.is_empty():
				fine(f)
				return
			f["pc"] = 3
			m.chiedi(v["chi"], "carta", mano.duplicate(), "via", "msg_scarta_una")
		3:
			m.st["civ"][v["chi"]]["mano"].erase(int(v["via"]))
			m.scarta(int(v["via"]))
			fine(f)

## Carte Competizione che tolgono dischi alle fazioni avversarie
func c69(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.terra(a):
				fine(f)
				return
			m.metti(a, v["civ"], 1, true)
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": _ogni_avversario(a, v["civ"], 1)})
		1:
			fine(f)

func c70(f: Dictionary) -> void:
	_comp_rimuovi_ogni(f, 2)

func c79(f: Dictionary) -> void:
	_comp_rimuovi_ogni(f, 1)

func c89(f: Dictionary) -> void:
	_comp_rimuovi_ogni(f, 2)

func _comp_rimuovi_ogni(f: Dictionary, k: int) -> void:
	var v: Dictionary = f["v"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.terra(a):
				fine(f)
				return
			f["pc"] = 1
			m.chiama("e_bianchi_poi", {"a": a, "civ": v["civ"], "k": k})
		1:
			fine(f)

## Rimozione nelle competizioni: i dischi bianchi alleati si tolgono per primi
func e_bianchi_poi(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v["a"]
	match f["pc"]:
		0:
			var voci := []
			for x in m.fazioni(a):
				if x == v["civ"]:
					continue
				var resto: int = int(v["k"])
				while resto > 0 and x != B and m.bianchi_di(a, x) > 0:
					m.togli_bianco(a, x)
					resto -= 1
				if resto > 0 and m.n(a, x) > 0:
					voci.append([a, x, resto])
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": voci})
		1:
			m.fine_proc(f)

func _ogni_avversario(a: String, c: String, k: int) -> Array:
	var voci := []
	for x in fazioni_in(a, [c]):
		voci.append([a, x, k])
	return voci

## Fanteria corazzata
func c71(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	m.st["corazzati"][v.get("area", "") + ":" + v["civ"]] = 2
	fine(f)

## Mercenari infidi
func c72(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.terra(a) or fazioni_in(a, [c]).is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiama("e_bersagli", {"civ": c, "a": a, "k": 1, "escludi": [c]}, "b")
		1:
			f["pc"] = 2
			m.chiama("e_sostituisci", {"voci": v["b"], "con": c, "ignora_limite": true})
		2:
			fine(f)

## Macchine da guerra
func c73(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.terra(a):
				fine(f)
				return
			var voci := []
			if m.n(a, B) > 0:
				voci.append([a, B, min(2, m.n(a, B))])
			v["voci"] = voci
			var opz := [""]
			for x in fazioni_in(a, [c, B]):
				opz.append(x)
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			if v["chi"] != "":
				v["voci"].append([a, v["chi"], 2])
			f["pc"] = 2
			m.chiama("rimuovi", {"voci": v["voci"]})
		2:
			fine(f)

## Velocità di speronamento
func c74(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	if Dati.mare(v.get("area", "")):
		m.st["speronamento"][v["civ"]] = true
	fine(f)

## Triremi
func c75(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.mare(a):
				fine(f)
				return
			m.metti(a, c, 1, true)
			m.st["triremi"][a + ":" + c] = true
			v["usate"] = [a]
			f["pc"] = 1
		1:
			if v["usate"].size() >= 3:
				fine(f)
				return
			var opz := [""]
			for b in m.st["area"]:
				if Dati.mare(b) and not v["usate"].has(b) and m.contesa(b) and not m.st["comp_fatte"].has(b) and m.piazzabile(b, c, true):
					opz.append(b)
			if opz.size() == 1:
				fine(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "b", "msg_triremi")
		2:
			if v["b"] == "":
				fine(f)
				return
			m.metti(v["b"], c, 1, true)
			m.st["triremi"][v["b"] + ":" + c] = true
			v["usate"].append(v["b"])
			f["pc"] = 1

## Navigatore
func c76(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			m.st["civ"][c]["navigatore"] = true
			var bassi := []
			for a in ["central_mediterranean", "eastern_mediterranean"]:
				if not m.bloccata(a) and m.metti(a, c, 1) > 0:
					m.log_ev("log_piazza", [c, a])
				for b in Dati.adiacenti(a):
					if Dati.basso(b) and not bassi.has(b):
						bassi.append(b)
			m.st["civ"][c]["navigatore"] = false
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 2, "filtro": "lista", "lista": bassi})
		2:
			fine(f)

## Ippodromo
func c77(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			v["riv"] = {}
			v["i"] = 0
			f["pc"] = 2
		2:
			var att: Array = m.attive()
			if v["i"] >= att.size():
				f["pc"] = 4
				return
			var x: String = att[v["i"]]
			var id: int = m.pesca_una()
			if id == 0:
				v["i"] += 1
				return
			if m.carta_evento(id):
				f["pc"] = 3
				m.chiama("evento", {"id": id, "civ": x})
				return
			v["riv"][x] = id
			m.log_ev("log_rivela", [x, id])
			v["i"] += 1
		3:
			f["pc"] = 2
		4:
			var best := ""
			var bid := -1
			for x in v["riv"]:
				if int(v["riv"][x]) > bid:
					bid = int(v["riv"][x])
					best = x
			for x in v["riv"]:
				if x == best:
					m.st["civ"][x]["mano"].append(int(v["riv"][x]))
				else:
					m.scarta(int(v["riv"][x]))
			v["best"] = best
			f["pc"] = 5
			if best != "":
				m.chiama("limite_mano", {"civ": best})
		5:
			f["pc"] = 6
			m.chiama("piazza", {"civ": c, "n": 2, "filtro": "terra", "stessa_area": true})
		6:
			fine(f)

## Via Appia
func c78(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var lista := []
			for a in m.aree_di(c):
				if Dati.terra(a) and m.piazzabile(a, c):
					lista.append(a)
			f["pc"] = 1
			m.chiama("e_contigue", {"civ": c, "min": 1, "max": 3, "tipo": "terra", "lista": lista}, "aree")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			for a in v["aree"]:
				if m.metti(a, c, 1) > 0:
					m.log_ev("log_piazza", [c, a])
			fine(f)

## Miniera di ferro
func c80(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.terra(a):
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", ["0", "1", "2"], "q", "msg_quanti")
		1:
			m.metti(a, c, int(v["q"]), true)
			f["pc"] = 2
			m.chiama("e_bianchi_poi", {"a": a, "civ": c, "k": 1})
		2:
			fine(f)

## Miniera d'oro
func c81(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			f["pc"] = 1
			m.chiedi(c, "opzione", ["piazza", "talenti"], "sc", "msg_miniera_oro")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			if v["sc"] == "talenti":
				m.guadagna(c, 2)
				fine(f)
				return
			f["pc"] = 3
			m.chiama("piazza", {"civ": c, "n": 4, "filtro": "ovunque"})
		3:
			fine(f)

## Rotte commerciali: +2 talenti, +1 a chi occupa un'area sul bordo
func c82(f: Dictionary) -> void:
	_rotta(f, "E")

func c83(f: Dictionary) -> void:
	_rotta(f, "W")

func c84(f: Dictionary) -> void:
	_rotta(f, "S")

func c88(f: Dictionary) -> void:
	_rotta(f, "N")

func _rotta(f: Dictionary, bordo: String) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			m.guadagna(c, 2)
			for x in m.attive():
				var ok := false
				for a in m.aree_di(x):
					if Dati.bordi(a).has(bordo) or _vicino_linea_lato(a, bordo):
						ok = true
					if bordo == "W" and (a == "atlantic" or Dati.adiacente(a, "atlantic")):
						ok = true
				if ok:
					m.guadagna(x, 1)
			fine(f)

## Nelle mappe ridotte la linea di dischi bianchi fa da bordo sul suo lato
func _vicino_linea_lato(a: String, bordo: String) -> bool:
	var lin: String = m.st["scenario"].get("linea", "")
	if lin == "" or not _vicino_linea(a):
		return false
	var lato := "E" if lin.begins_with("est") else "W"
	return lato == bordo

## Blocco navale, Assedio
func c85(f: Dictionary) -> void:
	_blocco(f, false)

func c86(f: Dictionary) -> void:
	_blocco(f, true)

func _blocco(f: Dictionary, solo_terra: bool) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or (solo_terra and not Dati.terra(a)):
				fine(f)
				return
			var opz := []
			for x in m.fazioni(a):
				if x != c and x != B:
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		1:
			m.st["blocco_sostituzione"][v["chi"]] = true
			fine(f)

## Dominio dei mari
func c87(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v.get("area", "")
	match f["pc"]:
		0:
			if a == "" or not Dati.mare(a):
				fine(f)
				return
			var opz := []
			for x in m.fazioni(a):
				if x != B:
					opz.append(x)
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_civilta")
		1:
			m.st["comando"][a] = v["chi"]
			v["usate"] = [a]
			f["pc"] = 2
		2:
			if v["usate"].size() >= 3:
				fine(f)
				return
			var opz := [""]
			for b in m.st["area"]:
				if Dati.basso(b) and not v["usate"].has(b) and m.contesa(b) and m.occupa(b, v["chi"]) and not m.st["comp_fatte"].has(b):
					opz.append(b)
			if opz.size() == 1:
				fine(f)
				return
			f["pc"] = 3
			m.chiedi(c, "area", opz, "b", "msg_dominio_mari")
		3:
			if v["b"] == "":
				fine(f)
				return
			m.st["comando"][v["b"]] = v["chi"]
			v["usate"].append(v["b"])
			f["pc"] = 2

## Caravanserraglio, Accademia (Investimenti)
func c90(f: Dictionary) -> void:
	_carta_investimento(f, 90, 3)

func c91(f: Dictionary) -> void:
	_carta_investimento(f, 91, 3)

func _carta_investimento(f: Dictionary, id: int, k: int) -> void:
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			_investi(f["v"]["civ"], id, k)
			fine(f, "investita")

## Panem et circenses
func c92(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for x in m.attive():
				if m.n_citta(x) > 0:
					opz.append(x)
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_civilta")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			v["resto"] = m.n_citta(v["chi"])
			f["pc"] = 3
		3:
			var x: String = v["chi"]
			if v["resto"] <= 0:
				fine(f)
				return
			var opz := ["pv"]
			if not m.st["civ"][x]["mano"].is_empty():
				opz.append("carta")
			if m.st["civ"][x]["tesoro"] > 0:
				opz.append("talento")
			f["pc"] = 4
			m.chiedi(x, "opzione", opz, "sc", "msg_panem", [v["resto"]])
		4:
			var x: String = v["chi"]
			v["resto"] -= 1
			match v["sc"]:
				"pv":
					m.pv(x, -1)
					f["pc"] = 3
				"talento":
					m.guadagna(x, -1)
					f["pc"] = 3
				"carta":
					f["pc"] = 5
					m.chiedi(x, "carta", m.st["civ"][x]["mano"].duplicate(), "via", "msg_scarta_una")
		5:
			var x: String = v["chi"]
			m.st["civ"][x]["mano"].erase(int(v["via"]))
			m.scarta(int(v["via"]))
			f["pc"] = 3

## Città sommersa
func c93(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := ["basso"]
			if not aree_filtro(c, c, "mare_profondo").is_empty():
				opz.append("profondo")
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "sc", "msg_citta_sommersa")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			m.pv(c, 1)
			m.guadagna(c, 1)
			f["pc"] = 3
			if v["sc"] == "profondo":
				m.chiama("piazza", {"civ": c, "n": 1, "filtro": "mare_profondo", "facoltativo": false})
			else:
				m.chiama("piazza", {"civ": c, "n": 2, "filtro": "mare_basso", "stessa_area": true})
		3:
			fine(f)

## Regina guerriera
func c94(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var a: String = v.get("area", "")
	if a != "":
		m.metti(a, v["civ"], 1, true)
		m.metti_bianco(a, v["civ"], 1)
	fine(f)

## Architetto (fuori dalla costruzione: aggiungi 1 disco a una Meraviglia attiva)
func c95(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for w in m.merav_attive():
				opz.append(str(w))
			if opz.is_empty():
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "w", "msg_oracolo_merav")
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			var w: Dictionary = m.st["merav"][v["w"]]
			var padrone: String = w["civ"]
			if padrone != "" and m.st["civ"][padrone]["riserva"] > 0:
				m.st["civ"][padrone]["riserva"] -= 1
				w["dischi"] = int(w["dischi"]) + 1
			fine(f)

## Tesoro sepolto
func c97(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			f["pc"] = 2
			m.chiama("piazza", {"civ": c, "n": 2, "filtro": "terra", "stessa_area": true})
		2:
			m.pv(c, 1)
			m.guadagna(c, 1)
			fine(f)

## Invasioni barbariche (Eventi 98-101): sceglie la civiltà con meno PV
func scegli_invasore() -> String:
	var att: Array = m.attive()
	if att.is_empty():
		return ""
	var minpv := 99999
	for x in att:
		minpv = min(minpv, m.st["civ"][x]["pv"])
	var cand := []
	for x in att:
		if m.st["civ"][x]["pv"] == minpv:
			cand.append(x)
	if cand.size() > 1:
		var minc := 999
		for x in cand:
			minc = min(minc, m.n_citta(x))
		var c2 := []
		for x in cand:
			if m.n_citta(x) == minc:
				c2.append(x)
		cand = c2
	return cand[m.casuale(cand.size())]

func c98(f: Dictionary) -> void:
	_invasione(f, "mare")

func c99(f: Dictionary) -> void:
	_invasione(f, "E")

func c100(f: Dictionary) -> void:
	_invasione(f, "N")

func c101(f: Dictionary) -> void:
	_invasione(f, "S")

func _invasione(f: Dictionary, dove: String) -> void:
	var v: Dictionary = f["v"]
	# Greci e Persiani: gli Eventi 98-100 sono rinforzi persiani (regola speciale 8)
	if m.persiani_divisi() and int(v["id"]) <= 100 and f["pc"] < 100:
		var terra_p: bool = m.st["civ"].has("egitto") and m.st["civ"]["egitto"]["attiva"]
		var mare_p: bool = m.st["civ"].has("fenicia") and m.st["civ"]["fenicia"]["attiva"]
		if (dove == "mare" and (mare_p or terra_p)) or (dove != "mare" and (terra_p or mare_p)):
			f["pc"] = 100 + f["pc"]
	match f["pc"]:
		100:
			if dove != "mare":
				var chi := "egitto" if m.st["civ"].has("egitto") and m.st["civ"]["egitto"]["attiva"] else "fenicia"
				var altro := "fenicia" if chi == "egitto" else "egitto"
				var resto := _rinforzi_pronti(chi, 4)
				if resto > 0 and m.st["civ"].has(altro) and m.st["civ"][altro]["attiva"]:
					_rinforzi_pronti(altro, resto)
				m.log_ev("log_rinforzi_persiani", [chi, 4])
				fine(f)
				return
			v["chi"] = scegli_invasore()
			var opz := []
			for a in Dati.elenco_aree:
				if not m.bloccata(a) and Dati.basso(a):
					opz.append(a)
			if opz.is_empty() or v["chi"] == "":
				fine(f)
				return
			f["pc"] = 101
			m.chiedi(v["chi"], "area", opz, "a", "msg_invasione", [int(v["id"])])
		101:
			confine(f, 102)
		102:
			if annullata(f):
				return
			v["resto"] = _rinforzi_mappa(v["a"], 4)
			var terre := []
			for b in Dati.adiacenti(v["a"]):
				if Dati.terra(b) and not m.bloccata(b):
					terre.append(b)
			if terre.is_empty():
				m.elimina_eccessi()
				fine(f)
				return
			f["pc"] = 103
			m.chiedi(v["chi"], "area", terre, "b", "msg_rinforzi_terra")
		103:
			_rinforzi_mappa(v["b"], 4)
			m.log_ev("log_rinforzi_persiani", ["fenicia", 8])
			m.elimina_eccessi()
			fine(f)
		0:
			v["chi"] = scegli_invasore()
			var opz := []
			for a in Dati.elenco_aree:
				if m.bloccata(a):
					continue
				if dove == "mare":
					if Dati.basso(a):
						opz.append(a)
				elif Dati.terra(a) and (Dati.bordi(a).has(dove) or _vicino_linea_lato(a, dove)):
					opz.append(a)
			if opz.is_empty() or v["chi"] == "":
				fine(f)
				return
			f["pc"] = 1
			m.chiedi(v["chi"], "area", opz, "a", "msg_invasione", [int(v["id"])])
		1:
			confine(f, 2)
		2:
			if annullata(f):
				return
			m.metti(v["a"], B, 4, true)
			for b in Dati.adiacenti(v["a"]):
				if Dati.terra(b) and not m.bloccata(b):
					m.metti(b, B, 4, true)
			m.log_ev("log_invasione", [int(v["id"]), v["a"]])
			# i Barbari oltre il limite vengono tolti subito (fuori dalla Fase di Competizione)
			m.elimina_eccessi()
			fine(f)

## Rinforzi persiani: dischi ai Pronti (ritorna quanti non sono entrati)
func _rinforzi_pronti(c: String, k: int) -> int:
	var C: Dictionary = m.st["civ"][c]
	var q: int = min(k, int(C["riserva"]))
	C["riserva"] -= q
	C["pronti"] += q
	return k - q

## Rinforzi persiani sulla mappa: prima i Persiani del mare, poi quelli di terra con i dischi che mancano
func _rinforzi_mappa(a: String, k: int) -> int:
	var resto := k
	for c in ["fenicia", "egitto"]:
		if resto <= 0 or not m.st["civ"].has(c) or not m.st["civ"][c]["attiva"]:
			continue
		var q: int = min(resto, int(m.st["civ"][c]["riserva"]))
		if q > 0:
			m.metti(a, c, q, true)
			resto -= q
	return resto

## Atlantide riemerge
func c102(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			confine(f, 1)
		1:
			if annullata(f):
				return
			var profondi := ["central_mediterranean", "eastern_mediterranean"]
			for a in profondi:
				if not m.bloccata(a):
					m.metti(a, B, 1)
			for x in m.attive():
				var ok := false
				for a in m.aree_di(x):
					if profondi.has(a):
						ok = true
					for p in profondi:
						if Dati.adiacente(a, p):
							ok = true
				if ok:
					m.guadagna(x, 2)
			fine(f)

## Il soffio di Dio
func c103(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			for x in m.attive():
				for id in m.st["civ"][x]["mano"]:
					m.scarta(id)
				m.st["civ"][x]["mano"] = []
			m.st["mazzo"].append_array(m.st["scarti"])
			m.st["scarti"] = []
			m.mescola(m.st["mazzo"])
			m.log_ev("log_soffio")
			v["i"] = 0
			f["pc"] = 1
		1:
			var att: Array = m.attive()
			if v["i"] >= att.size():
				if m.st["passo"] == "pesca":
					m.st["soffio_di_dio"] = true
				fine(f)
				return
			var x: String = att[v["i"]]
			v["i"] += 1
			m.chiama("pesca", {"civ": x, "n": 4})

# =====================================================================================
# MERAVIGLIE
# =====================================================================================

func merav_costruibili(c: String) -> Array:
	var r := []
	if m._regole("dio_re") and m.e_invasore(c):
		return r   # gli Invasori del Dio-re non costruiscono Meraviglie
	var C: Dictionary = m.st["civ"][c]
	var dischi_mappa: int = m.dischi_mappa(c)
	var ha_architetto: bool = C["mano"].has(95)
	var costo := 3 if ha_architetto else 5
	var min_mappa := 1 if ha_architetto else 2
	if dischi_mappa < min_mappa:
		return r
	if dischi_mappa + C["tesoro"] + C["mano"].size() < costo:
		return r
	# serve un'area terrestre controllata senza blocco
	var con_blocco := []
	for w in m.st["merav"]:
		if m.st["merav"][w]["area"] != "":
			con_blocco.append(m.st["merav"][w]["area"])
	var area_ok := false
	for a in m.aree_di(c):
		if Dati.terra(a) and m.controlla(a, c) and not con_blocco.has(a):
			area_ok = true
	if not area_ok:
		return r
	for w in m.st["merav"]:
		if m.st["merav"][w]["stato"] == "disponibile":
			# 5 dischi dalla riserva sulla carta (dopo aver pagato, i dischi tolti dalla mappa tornano in riserva)
			if C["riserva"] + min_mappa >= 5:
				r.append(int(w))
	return r

func valida_pagamento(a: Dictionary, val) -> String:
	if not (val is Dictionary):
		return "formato"
	var e: Dictionary = a["extra"]
	var c: String = a["chi"]
	var C: Dictionary = m.st["civ"][c]
	var dischi: Array = val.get("dischi", [])
	var t: int = int(val.get("t", 0))
	var carte: Array = val.get("c", [])
	var arch: bool = val.get("architetto", false)
	if arch and not C["mano"].has(95):
		return "architetto"
	var costo := 3 if arch else 5
	var min_mappa := 1 if arch else 2
	if dischi.size() < min_mappa:
		return "dischi_minimi"
	if dischi.size() + t + carte.size() != costo:
		return "costo"
	if t > C["tesoro"]:
		return "talenti"
	var conta := {}
	for x in dischi:
		conta[x] = int(conta.get(x, 0)) + 1
	for x in conta:
		if m.n(x, c) < int(conta[x]):
			return "dischi"
	var mano: Array = C["mano"].duplicate()
	if arch:
		mano.erase(95)
	for id in carte:
		if not mano.has(id):
			return "carte"
		mano.erase(id)
	return ""

func costruisci(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var w: String = str(v["w"])
	var C: Dictionary = m.st["civ"][c]
	match f["pc"]:
		0:
			f["pc"] = 1
			m.chiedi(c, "paga_merav", [], "pag", "msg_paga_merav", [int(v["w"])], {"w": int(v["w"])})
		1:
			var p: Dictionary = v["pag"]
			if p.get("architetto", false):
				C["mano"].erase(95)
				m.scarta(95)
			for x in p.get("dischi", []):
				m._togli(x, c, 1)
			C["tesoro"] -= int(p.get("t", 0))
			for id in p.get("c", []):
				C["mano"].erase(id)
				m.scarta(id)
			if C["riserva"] < 5:
				m.log_ev("log_merav_fallita", [c, int(v["w"])])
				m.fine_proc(f)
				return
			var opz := []
			var con_blocco := []
			for x in m.st["merav"]:
				if m.st["merav"][x]["area"] != "":
					con_blocco.append(m.st["merav"][x]["area"])
			for a in m.aree_di(c):
				if Dati.terra(a) and m.controlla(a, c) and not con_blocco.has(a):
					opz.append(a)
			if opz.is_empty():
				m.log_ev("log_merav_fallita", [c, int(v["w"])])
				m.fine_proc(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "dove", "msg_dove_blocco", [int(v["w"])])
		2:
			var M: Dictionary = m.st["merav"][w]
			C["riserva"] -= 5
			M["stato"] = "costruita"
			M["civ"] = c
			M["area"] = v["dove"]
			M["dischi"] = 5
			M["bianchi"] = 5 if w == "2" else 0
			C["merav_turno"] = true
			m.log_ev("log_merav", [c, int(w), v["dove"]])
			m.fine_proc(f)

func merav_di(c: String, w: int) -> bool:
	var M: Dictionary = m.st["merav"][str(w)]
	return M["stato"] == "costruita" and M["civ"] == c and m.occupa(M["area"], c) and int(M["dischi"]) > 0

## Attivazione di una Meraviglia con finestra per Cattivi presagi. v.w, v.civ -> ritorna true se annullata
func e_attiva_merav(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			var M: Dictionary = m.st["merav"][str(v["w"])]
			M["dischi"] = int(M["dischi"]) - 1
			if v.get("ritorna", true):
				m.st["civ"][v["civ"]]["riserva"] += 1
			m.log_ev("log_attiva_merav", [v["civ"], int(v["w"])])
			f["pc"] = 1
			m.chiama("negazione", {"bersaglio": {"tipo": "merav", "id": int(v["w"]), "civ": v["civ"]}}, "neg")
		1:
			m.fine_proc(f, v["neg"])

## Meraviglie di crescita: Grandi Giardini (1), Grande Faro (4), Scala verso Dio (7)
func merav_crescita(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["coda"] = []
			for w in [1, 4, 7]:
				if merav_di(c, w):
					v["coda"].append(w)
			f["pc"] = 1
		1:
			if v["coda"].is_empty():
				m.fine_proc(f)
				return
			v["w"] = v["coda"].pop_front()
			f["pc"] = 2
			m.chiedi(c, "opzione", ["si", "no"], "usa", "msg_usa_merav", [v["w"]])
		2:
			if v["usa"] == "no":
				f["pc"] = 1
				return
			f["pc"] = 3
			m.chiama("e_attiva_merav", {"civ": c, "w": v["w"], "ritorna": true}, "neg")
		3:
			if v["neg"]:
				f["pc"] = 1
				return
			f["pc"] = 4
			match int(v["w"]):
				1:
					m.chiama("piazza", {"civ": c, "n": 2, "filtro": "occupate"})
				4:
					m.chiama("piazza", {"civ": c, "n": 2, "filtro": "adiacenti_occupate", "stessa_area": true})
				7:
					m.chiama("piazza", {"civ": c, "n": 1, "filtro": "occupate"})
		4:
			if int(v["w"]) in [4, 7]:
				m.guadagna(c, 1)
			f["pc"] = 1

## Grande Tempio (2): all'inizio di una competizione
func tempio_disponibile(c: String, a: String) -> bool:
	if m.st.get("comp_usate", {}).get("tempio", false):
		return false
	var M: Dictionary = m.st["merav"]["2"]
	return merav_di(c, 2) and int(M["bianchi"]) > 0

func tempio(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var a: String = v["a"]
	match f["pc"]:
		0:
			var M: Dictionary = m.st["merav"]["2"]
			M["bianchi"] = int(M["bianchi"]) - 1
			f["pc"] = 1
			m.chiama("e_attiva_merav", {"civ": c, "w": 2, "ritorna": false}, "neg")
		1:
			if v["neg"]:
				m.st["civ"][c]["riserva"] += 1
				m.fine_proc(f)
				return
			m.st["civ"][c]["riserva"] += 1
			m.metti(a, c, 1, true)
			m.metti_bianco(a, c, 1)
			var opz := fazioni_in(a, [c])
			if opz.is_empty():
				m.fine_proc(f)
				return
			f["pc"] = 2
			if opz.size() == 1:
				v["chi"] = opz[0]
				return
			m.chiedi(c, "opzione", opz, "chi", "msg_scegli_avversario")
		2:
			f["pc"] = 3
			m.chiama("e_bianchi_poi_una", {"a": a, "fz": v["chi"]})
		3:
			m.fine_proc(f)

func e_bianchi_poi_una(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			if v["fz"] != B and m.bianchi_di(v["a"], v["fz"]) > 0:
				m.togli_bianco(v["a"], v["fz"])
				m.fine_proc(f)
				return
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": [[v["a"], v["fz"], 1]]})
		1:
			m.fine_proc(f)

# =====================================================================================
# CARTE COMPETIZIONE E ABILITÀ ALL'INIZIO DELLE COMPETIZIONI
# =====================================================================================

func comp_giocabili(c: String, a: String) -> Array:
	var r := []
	for id in m.st["civ"][c]["mano"]:
		var k: Dictionary = Dati.carte[id]
		if not k["competizione"] or id == 45 or id == 61:
			continue
		if [26, 69, 70, 72, 73, 79, 80, 86, 89].has(id) and not Dati.terra(a):
			continue
		if [74, 75, 87].has(id) and not Dati.mare(a):
			continue
		if not r.has(id):
			r.append(id)
	# carte Competizione sul tavolo (Greci e Persiani: la Fanteria corazzata spartana a Micene e in Laconia)
	var tav: Dictionary = m.st["scenario"].get("carte_tavolo", {})
	for id in tav.get(c, []):
		var aree: Array = m.st["scenario"].get("carte_tavolo_aree", {}).get(str(id), [])
		if (aree.is_empty() or aree.has(a)) and not r.has(int(id)):
			r.append(int(id))
	return r

func abilita_comp_disponibile(c: String, a: String) -> bool:
	var C: Dictionary = m.st["civ"][c]
	if C["abil_usata"] or m.senza_abilita(c):
		return false
	match c:
		"roma":
			return not m.bloccata("rome")
		"cartagine", "gallia", "mauretania", "micene", "troia":
			return true
		"minosse":
			return true
	return false

func abilita_comp(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match c:
		"cartagine":
			_ab_cartagine(f)
		"gallia":
			_ab_gallia(f)
		"mauretania":
			_ab_lista_bianchi(f, _contese_terra_occupate(c), 1)
		"micene":
			_ab_lista_bianchi(f, _contese_terra_occupate(c), 2)
		"troia":
			if m._regole("caduta_roma") and v.get("imperiale_troia", false):
				_ab_roma(f)
			else:
				_ab_troia(f)
		"roma":
			_ab_roma(f)
		"minosse":
			_ab_minosse(f)
		_:
			m.fine_proc(f)

func _contese_terra_occupate(c: String) -> Array:
	var r := []
	for a in m.st["area"]:
		if Dati.terra(a) and m.contesa(a) and m.occupa(a, c) and not m.st["comp_fatte"].has(a) or a == m.st["comp_area"] and Dati.terra(a) and m.occupa(a, c) and m.contesa(a):
			if not r.has(a):
				r.append(a)
	return r

func _ab_lista_bianchi(f: Dictionary, lista: Array, quante: int) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["usate"] = []
			f["pc"] = 1
		1:
			if v["usate"].size() >= quante:
				m.fine_proc(f)
				return
			var opz := [""]
			for a in lista:
				if not v["usate"].has(a):
					opz.append(a)
			if opz.size() == 1:
				m.fine_proc(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_bianco_altra")
		2:
			if v["a"] == "":
				m.fine_proc(f)
				return
			m.metti_bianco(v["a"], c, 1)
			v["usate"].append(v["a"])
			f["pc"] = 1

func _ab_cartagine(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			if not m.bloccata("carthage"):
				m.metti_bianco("carthage", c, 1)
			var opz := [""]
			for a in _contese_terra_occupate(c):
				opz.append(a)
			f["pc"] = 1
			if opz.size() == 1:
				v["a"] = ""
				return
			m.chiedi(c, "area", opz, "a", "msg_bianco_altra")
		1:
			if v["a"] != "":
				m.metti_bianco(v["a"], c, 1)
			var opz := [""]
			for a in m.st["area"]:
				if Dati.basso(a) and m.contesa(a) and m.occupa(a, c):
					opz.append(a)
			f["pc"] = 2
			if opz.size() == 1:
				v["b"] = ""
				return
			m.chiedi(c, "area", opz, "b", "msg_bianco_mare")
		2:
			if v["b"] != "":
				m.metti_bianco(v["b"], c, 1)
			m.fine_proc(f)

func _ab_gallia(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			m.guadagna(c, 1)
			var opz := [""]
			for a in m.st["area"]:
				if Dati.terra(a) and m.contesa(a) and m.n(a, c) >= 2:
					opz.append(a)
			v["lista"] = opz
			f["pc"] = 1
			if opz.size() == 1:
				v["a"] = ""
				return
			m.chiedi(c, "area", opz, "a", "msg_gallia_disco")
		1:
			if v["a"] != "":
				m.metti(v["a"], c, 1, true)
			var opz := [""]
			for a in v["lista"]:
				if a != "" and a != v["a"]:
					opz.append(a)
			f["pc"] = 2
			if opz.size() == 1:
				v["b"] = ""
				return
			m.chiedi(c, "area", opz, "b", "msg_bianco_altra")
		2:
			if v["b"] != "":
				m.metti_bianco(v["b"], c, 1)
			m.fine_proc(f)

func _ab_troia(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			m.metti_bianco("troy", c, 1)
			var opz := [""]
			for a in _contese_terra_occupate(c):
				opz.append(a)
			f["pc"] = 1
			if opz.size() == 1:
				v["a"] = ""
				return
			m.chiedi(c, "area", opz, "a", "msg_bianco_altra")
		1:
			if v["a"] != "":
				m.metti_bianco(v["a"], c, 1)
			m.fine_proc(f)

func _ab_roma(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	var imperiale: bool = int(m.st["epoca"]) >= 4
	var capitale := "troy" if c == "troia" else "rome"
	match f["pc"]:
		0:
			if not imperiale:
				m.metti_bianco(capitale, c, 1)
				v["lista"] = []
				for b in Dati.adiacenti(capitale):
					if Dati.terra(b) and m.contesa(b):
						v["lista"].append(b)
				v["k"] = 0
				f["pc"] = 1
				return
			var opz := []
			for b in [capitale] + Dati.adiacenti(capitale):
				if Dati.terra(b) and not m.bloccata(b):
					opz.append(b)
			if opz.is_empty():
				m.fine_proc(f)
				return
			f["pc"] = 3
			m.chiedi(c, "area", opz, "a", "msg_roma_imperiale")
		1:
			if v["k"] >= 2:
				m.fine_proc(f)
				return
			var opz := [""]
			for b in v["lista"]:
				opz.append(b)
			if opz.size() == 1:
				m.fine_proc(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_bianco_altra")
		2:
			if v["a"] == "":
				m.fine_proc(f)
				return
			m.metti_bianco(v["a"], c, 1)
			v["lista"].erase(v["a"])
			v["k"] += 1
			f["pc"] = 1
		3:
			m.metti_bianco(v["a"], c, 1)
			v["lista"] = []
			for b in m.aree_di(c):
				if Dati.terra(b) and b != v["a"]:
					v["lista"].append(b)
			v["k"] = 0
			f["pc"] = 1

func _ab_minosse(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			for b in Dati.adiacenti("minos"):
				if Dati.mare(b) and m.occupa(b, c) and not Dati.profondo(b):
					m.metti_bianco(b, c, 1)
			v["lista"] = []
			for b in m.aree_di(c):
				if Dati.basso(b):
					v["lista"].append(b)
			v["k"] = 0
			f["pc"] = 1
		1:
			if v["k"] >= 2:
				m.fine_proc(f)
				return
			var opz := [""]
			for b in v["lista"]:
				opz.append(b)
			if opz.size() == 1:
				m.fine_proc(f)
				return
			f["pc"] = 2
			m.chiedi(c, "area", opz, "a", "msg_bianco_altra")
		2:
			if v["a"] == "":
				m.fine_proc(f)
				return
			m.metti_bianco(v["a"], c, 1)
			v["lista"].erase(v["a"])
			v["k"] += 1
			f["pc"] = 1

# =====================================================================================
# ABILITÀ DELLA FASE DI CRESCITA
# =====================================================================================

func _citta_vicino(c: String, casa: String) -> bool:
	for a in [casa] + Dati.adiacenti(casa):
		if m.e_citta(a, c):
			return true
	return false

func _presente_vicino(c: String, casa: String) -> bool:
	for a in [casa] + Dati.adiacenti(casa):
		if m.occupa(a, c):
			return true
	return false

func _pronti(c: String, k: int) -> void:
	var C: Dictionary = m.st["civ"][c]
	var q: int = min(k, C["riserva"])
	C["riserva"] -= q
	C["pronti"] += q

func abilita_acquisizione(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match c:
		"celtiberia":
			_pronti(c, 1)
			if _presente_vicino(c, "celt_iberia"):
				m.guadagna(c, 1)
			if _citta_vicino(c, "celt_iberia"):
				m.guadagna(c, 1)
		"mauretania":
			_pronti(c, 1)
			if _citta_vicino(c, "mauretania"):
				m.guadagna(c, 1)
		"egitto":
			var nilo := ["egypt", "nile_delta", "kush"]
			var disco := false
			var citta := false
			for a in nilo:
				if m.occupa(a, c):
					disco = true
				if m.e_citta(a, c):
					citta = true
			if disco:
				_pronti(c, 1)
			if citta:
				_pronti(c, 1)
				m.guadagna(c, 1)
		"troia":
			if _citta_vicino(c, "troy"):
				m.guadagna(c, 1)
	m.fine_proc(f)

func abilita_schieramento(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match c:
		"roma":
			match f["pc"]:
				0:
					if _citta_vicino(c, "rome"):
						f["pc"] = 1
						m.chiedi(c, "opzione", ["carta", "dischi"], "sc", "msg_roma_spqr")
						return
					var opz := [""]
					for a in ["rome"] + Dati.adiacenti("rome"):
						if Dati.terra(a) and m.piazzabile(a, c):
							opz.append(a)
					f["pc"] = 3
					m.chiedi(c, "area", opz, "a", "msg_roma_senza_citta")
				1:
					if v["sc"] == "dischi":
						_pronti(c, 2)
						m.fine_proc(f)
						return
					f["pc"] = 2
					m.chiama("pesca", {"civ": c, "n": 1})
				2:
					m.fine_proc(f)
				3:
					if v["a"] != "":
						m.metti(v["a"], c, 1)
						m.log_ev("log_piazza", [c, v["a"]])
					m.fine_proc(f)
		"fenicia":
			match f["pc"]:
				0:
					var opz := [""]
					var visti := {}
					for a in m.aree_di(c):
						if Dati.mare(a):
							for b in [a] + Dati.adiacenti(a):
								if not visti.has(b) and m.piazzabile(b, c):
									visti[b] = true
									opz.append(b)
					f["pc"] = 1
					if opz.size() == 1:
						v["a"] = ""
						return
					m.chiedi(c, "area", opz, "a", "msg_fenicia_mare")
				1:
					if v["a"] != "":
						m.metti(v["a"], c, 1)
						m.log_ev("log_piazza", [c, v["a"]])
					m.fine_proc(f)
		_:
			m.fine_proc(f)

# =====================================================================================
# PASSO DI ENEA
# =====================================================================================

func passo_enea(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			# Grande Piramide e Oracolo di Delfi all'inizio del passo
			v["coda"] = m.attive().duplicate()
			f["pc"] = 1
		1:
			if v["coda"].is_empty():
				v["coda"] = m.attive().duplicate()
				f["pc"] = 6
				return
			var c: String = v["coda"][0]
			v["chi"] = c
			if merav_di(c, 5) and not v.get("piramide_fatta", {}).has(c):
				if not v.has("piramide_fatta"):
					v["piramide_fatta"] = {}
				v["piramide_fatta"][c] = true
				f["pc"] = 2
				m.chiedi(c, "opzione", ["si", "no"], "usa", "msg_usa_merav", [5])
				return
			f["pc"] = 4
		2:
			if v["usa"] == "no":
				f["pc"] = 4
				return
			f["pc"] = 3
			m.chiama("e_attiva_merav", {"civ": v["chi"], "w": 5, "ritorna": true}, "neg")
		3:
			if not v["neg"]:
				m.guadagna(v["chi"], 1)
				f["pc"] = 31
				m.chiedi(v["chi"], "opzione", [""] + m.avversari(v["chi"]), "scambio", "msg_piramide_scambio")
				return
			f["pc"] = 4
		31:
			if v["scambio"] != "":
				_scambia_ordine(v["chi"], v["scambio"])
			f["pc"] = 4
		4:
			var c: String = v["chi"]
			if m.st["civ"][c]["mano"].has(38):
				f["pc"] = 5
				m.chiedi(c, "carta", [0, 38], "ora", "msg_oracolo_gioca")
				return
			v["coda"].pop_front()
			f["pc"] = 1
		5:
			v["coda"].pop_front()
			f["pc"] = 1
			if int(v["ora"]) == 38:
				m.chiama("gioca", {"civ": v["chi"], "id": 38})
		6:
			# la Regola di Enea vera e propria
			if v["coda"].is_empty():
				m.fine_proc(f)
				return
			var c: String = v["coda"].pop_front()
			if _enea_possibile(c):
				v["chi"] = c
				f["pc"] = 7
				m.chiedi(c, "opzione", ["no", "si"], "enea", "msg_enea")
		7:
			if v["enea"] == "si":
				f["pc"] = 6
				m.chiama("e_enea", {"civ": v["chi"]})
				return
			f["pc"] = 6

func _enea_possibile(c: String) -> bool:
	if m.st["civ"][c]["enea"] or m.st["scenario"].get("senza_enea", false):
		return false
	if int(m.st["epoca"]) >= int(m.st["scenario"].get("epoca_fine", 4)):
		return false
	if m.dischi_mappa(c) == 0:
		return true
	for x in m.avversari(c):
		if m.st["civ"][x]["pv"] - m.st["civ"][c]["pv"] < 5:
			return false
	return m.avversari(c).size() > 0

func e_enea(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var C: Dictionary = m.st["civ"][c]
			C["enea"] = true
			m.log_ev("log_enea", [c])
			# 1. dischi da Meraviglie e Investimenti tornano in riserva
			for w in m.st["merav"]:
				var M: Dictionary = m.st["merav"][w]
				if M["civ"] == c:
					C["riserva"] += int(M["dischi"])
					M["dischi"] = 0
			for k in C["invest"].keys():
				C["riserva"] += int(C["invest"][k])
				m.scarta(int(k))
			C["invest"] = {}
			# 2. i suoi dischi diventano Barbari
			for a in m.aree_di(c):
				var q: int = m.n(a, c)
				m._togli(a, c, q)
				m.metti(a, B, q, true)
			var libere := []
			var attive_ora: Array = m.attive()
			for x in Dati.CIVILTA:
				if not attive_ora.has(x) or x == c:
					libere.append(x)
			f["pc"] = 1
			m.chiedi(c, "opzione", libere, "nuova", "msg_enea_civ")
		1:
			var nuova: String = v["nuova"]
			if nuova != c:
				_cambia_civilta(c, nuova)
			var C: Dictionary = m.st["civ"][nuova]
			v["civ"] = nuova
			var k: int = 16 + 2 * (int(m.st["epoca"]) - int(m.st["scenario"].get("epoca_inizio", 1)))
			k = min(k, C["riserva"])
			C["riserva"] -= k
			C["pronti"] += k
			var case_avv := []
			for x in m.avversari(nuova):
				case_avv.append(Dati.CASA[x])
			var opz := []
			for a in Dati.elenco_aree:
				if Dati.terra(a) and not case_avv.has(a) and m.piazzabile(a, nuova):
					opz.append(a)
			f["pc"] = 2
			m.chiedi(nuova, "area", opz, "a", "msg_enea_area")
		2:
			var c2: String = v["civ"]
			m.st["civ"][c2]["pronti"] -= 1
			m.st["civ"][c2]["riserva"] += 1
			m.metti(v["a"], c2, 1)
			f["pc"] = 3
			m.chiama("schiera", {"civ": c2})
		3:
			m.fine_proc(f)

## Il giocatore passa a una nuova civiltà (Regola di Enea): mantiene mano, talenti, PV e posizione
func _cambia_civilta(vecchia: String, nuova: String) -> void:
	var S: Dictionary = m.st
	var C: Dictionary = S["civ"][vecchia]
	var N: Dictionary = C.duplicate(true)
	N["id"] = nuova
	N["attiva"] = true
	S["civ"][nuova] = N
	C["attiva"] = false
	C["mano"] = []
	C["tesoro"] = 0
	var i: int = S["ordine"].find(vecchia)
	S["ordine"][i] = nuova
	for w in S["merav"]:
		if S["merav"][w]["civ"] == vecchia:
			S["merav"][w]["civ"] = nuova
	# la vecchia civiltà non ha più dischi: la riserva resta per coerenza del conteggio
	C["pv"] = 0
	m.log_ev("log_nuova_civilta", [vecchia, nuova])

# =====================================================================================
# PASSO DI PESCA
# =====================================================================================

func passo_pesca(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["coda"] = m.attive().duplicate()
			f["pc"] = 1
		1:
			if v["coda"].is_empty() or m.st.get("soffio_di_dio", false):
				m.fine_proc(f)
				return
			v["chi"] = v["coda"][0]
			v["fonti"] = []
			var c: String = v["chi"]
			var C: Dictionary = m.st["civ"][c]
			for w in [3, 6]:
				if merav_di(c, w):
					v["fonti"].append("m" + str(w))
			for k in ["90", "91"]:
				if int(C["invest"].get(k, 0)) > 0:
					v["fonti"].append("i" + k)
			f["pc"] = 2
		2:
			# fonti all'inizio del passo, una alla volta
			if v["fonti"].is_empty():
				f["pc"] = 5
				return
			var x: String = v["fonti"].pop_front()
			v["fonte"] = x
			f["pc"] = 3
			m.chiedi(v["chi"], "opzione", ["si", "no"], "usa", "msg_usa_fonte", [x])
		3:
			if v["usa"] == "no":
				f["pc"] = 2
				return
			var c: String = v["chi"]
			var x: String = v["fonte"]
			if x.begins_with("m"):
				f["pc"] = 4
				m.chiama("e_attiva_merav", {"civ": c, "w": int(x.substr(1)), "ritorna": true}, "neg")
			else:
				var C: Dictionary = m.st["civ"][c]
				var k: String = x.substr(1)
				C["invest"][k] = int(C["invest"][k]) - 1
				C["riserva"] += 1
				if int(C["invest"][k]) <= 0 and not m.accademia_atene(c, k):
					C["invest"].erase(k)
					m.scarta(int(k))
				v["neg"] = false
				f["pc"] = 4
		4:
			f["pc"] = 2
			if v["neg"]:
				return
			match v["fonte"]:
				"m3":
					m.chiama("e_pesca_scegli", {"civ": v["chi"], "n": 3, "tieni": 1})
				"m6":
					m.chiama("e_pesca_scegli", {"civ": v["chi"], "n": 3, "tieni": 1, "dagli_scarti": true})
				"i90":
					m.chiama("e_pesca_scegli", {"civ": v["chi"], "n": 2, "tieni": 1, "scarta_dalla_mano": true})
				"i91":
					m.chiama("e_pesca_scegli", {"civ": v["chi"], "n": 3, "tieni": 1})
		5:
			# acquisto di carte con i talenti
			var c: String = v["chi"]
			var t: int = m.st["civ"][c]["tesoro"]
			if t <= 0:
				v["compra"] = 0
				f["pc"] = 6
				return
			f["pc"] = 6
			m.chiedi(c, "numero", [], "compra", "msg_compra_carte", [t], {"min": 0, "max": t})
		6:
			var c: String = v["chi"]
			var C: Dictionary = m.st["civ"][c]
			var k: int = int(v["compra"])
			C["tesoro"] -= k
			var base: int = int(m.st["scenario"].get("pesca_base", {}).get(c, 3))
			var tot: int = max(0, base + m.n_citta(c) / 4 + k - int(C["pesca_meno"]))
			# La caduta di Roma II: un invasore che non pescherebbe più delle 3 carte di base ne pesca una in più
			if m.e_invasore(c) and base + m.n_citta(c) / 4 <= 3:
				tot += 1
			C["pesca_meno"] = 0
			v["tot"] = tot
			# carte custodite che tornano in mano gratis (Strategos di Alessandro, il Capitano Memnone)
			var gratis: Array = m.st["scenario"].get("custodite_gratis", [])
			for id in m.st.get("custodite", {}).get(c, []).duplicate():
				if gratis.has(int(id)):
					m.st["custodite"][c].erase(id)
					C["mano"].append(int(id))
					m.log_ev("log_riprende_custodita", [c, int(id)])
			v["custodite"] = m.st.get("custodite", {}).get(c, []).duplicate()
			# Dario III: i Greci (BOT) riprendono per prime Fanteria corazzata e Forgia, poi una carta in più se ne hanno meno di 6
			if m.st["scenario"].get("custodite_obbligate", []).has(c):
				for id in v["custodite"]:
					if int(v["tot"]) > 0:
						m.st["custodite"][c].erase(id)
						C["mano"].append(int(id))
						v["tot"] = int(v["tot"]) - 1
						m.log_ev("log_riprende_custodita", [c, int(id)])
				if not v["custodite"].is_empty() and C["mano"].size() < 6:
					v["tot"] = int(v["tot"]) + 1
				v["custodite"] = []
			f["pc"] = 20
		20:
			var c: String = v["chi"]
			if v["custodite"].is_empty() or int(v["tot"]) <= 0:
				m.log_ev("log_pesca", [c, int(v["tot"])])
				f["pc"] = 7
				m.chiama("pesca", {"civ": c, "n": int(v["tot"])})
				return
			v["carta_c"] = int(v["custodite"].pop_front())
			f["pc"] = 21
			m.chiedi(c, "opzione", ["si", "no"], "riprendi", "msg_riprendi_custodita", [v["carta_c"]])
		21:
			var c: String = v["chi"]
			if v["riprendi"] == "si":
				m.st["custodite"][c].erase(int(v["carta_c"]))
				m.st["civ"][c]["mano"].append(int(v["carta_c"]))
				v["tot"] = int(v["tot"]) - 1
				m.log_ev("log_riprende_custodita", [c, int(v["carta_c"])])
			f["pc"] = 20
		7:
			# Alfabeto (Fenicia) alla fine del passo
			var c: String = v["chi"]
			if c == "fenicia" and not m.senza_abilita(c) and not m.st["civ"][c]["mano"].is_empty():
				f["pc"] = 8
				m.chiedi(c, "carta", [0] + m.st["civ"][c]["mano"], "alf", "msg_alfabeto")
				return
			v["coda"].pop_front()
			f["pc"] = 1
		8:
			v["coda"].pop_front()
			f["pc"] = 1
			if int(v["alf"]) != 0:
				var c: String = v["chi"]
				m.st["civ"][c]["mano"].erase(int(v["alf"]))
				m.scarta(int(v["alf"]))
				m.chiama("e_pesca_scegli", {"civ": c, "n": 2, "tieni": 1})

## Pesca n carte e tienine 'tieni' (Biblioteca, Mausoleo, Accademia, Caravanserraglio)
func e_pesca_scegli(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			v["pescate"] = []
			v["ev"] = []
			if v.get("dagli_scarti", false):
				var pila: Array = m.st["scarti"].duplicate()
				m.mescola(pila)
				for i in min(int(v["n"]), pila.size()):
					var id: int = pila[i]
					m.st["scarti"].erase(id)
					v["pescate"].append(id)
			else:
				for i in int(v["n"]):
					var id: int = m.pesca_una()
					if id == 0:
						break
					if m.carta_evento(id):
						v["ev"].append(id)
					else:
						v["pescate"].append(id)
			f["pc"] = 1
		1:
			if not v["ev"].is_empty():
				v["ev"].sort()
				var id: int = v["ev"].pop_back()
				f["pc"] = 2
				m.chiama("evento", {"id": id, "civ": c})
				return
			f["pc"] = 3
		2:
			var id: int = m.pesca_una()
			if id != 0:
				if m.carta_evento(id):
					v["ev"].append(id)
				else:
					v["pescate"].append(id)
			f["pc"] = 1
		3:
			if v.get("scarta_dalla_mano", false):
				# Caravanserraglio: pesca 2 carte poi scarta una carta (anche dalla mano)
				m.st["civ"][c]["mano"].append_array(v["pescate"])
				if m.st["civ"][c]["mano"].is_empty():
					m.fine_proc(f)
					return
				f["pc"] = 5
				m.chiedi(c, "carta", m.st["civ"][c]["mano"].duplicate(), "via", "msg_scarta_una")
				return
			if v["pescate"].is_empty():
				m.fine_proc(f)
				return
			f["pc"] = 4
			m.chiedi(c, "carta", v["pescate"].duplicate(), "tieni", "msg_tieni_una")
		4:
			var t: int = int(v["tieni"])
			m.st["civ"][c]["mano"].append(t)
			for id in v["pescate"]:
				if id != t:
					m.scarta(id)
			f["pc"] = 6
			m.chiama("limite_mano", {"civ": c})
		5:
			m.st["civ"][c]["mano"].erase(int(v["via"]))
			m.scarta(int(v["via"]))
			f["pc"] = 6
			m.chiama("limite_mano", {"civ": c})
		6:
			m.fine_proc(f)

# =====================================================================================
# TABELLA DEL CAMBIO D'EPOCA
# =====================================================================================

func evento_tabella(id: int) -> String:
	if id <= 6: return "peste"
	if id <= 12: return "irrazionalismo"
	if id <= 19: return "tsunami"
	if id <= 26: return "tradizionalisti"
	if id <= 33: return "ira_di_dio"
	if id <= 40: return "decadenza"
	if id <= 47: return "crisi_dinastica"
	if id <= 54: return "foreste"
	if id <= 61: return "siccita"
	if id <= 68: return "clima"
	if id <= 75: return "svalutazione"
	if id <= 82: return "sollievo"
	if id <= 89: return "dei_sorridono"
	if id <= 97: return "economie"
	return "barbari_alle_porte"

func cambio_epoca(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			v["ripeti"] = 1
			v["pesca"] = {}
			f["pc"] = 1
		1:
			if v["ripeti"] <= 0:
				m.fine_proc(f, v["pesca"])
				return
			v["ripeti"] -= 1
			# scenari con l'evento di cambio d'Epoca stabilito (Greci e Persiani: Svalutazione della moneta)
			var fisso: String = str(m.st["scenario"].get("cambio_epoca_fisso", ""))
			if fisso != "":
				v["id"] = 0
				v["ev"] = fisso
				m.log_ev("log_cambio_epoca_fisso", [fisso])
				f["pc"] = 3
				_applica_cambio(f)
				return
			var id: int = m.pesca_una()
			v["id"] = id
			v["ev"] = evento_tabella(id)
			m.log_ev("log_cambio_epoca", [id, v["ev"]])
			f["pc"] = 2
			if id >= 98 and id <= 101:
				m.chiama("c" + str(id), {"civ": "", "id": id, "evento": true})
		2:
			var id: int = v["id"]
			if not (id >= 98 and id <= 101):
				m.st["mazzo"].append(id)
				m.mescola(m.st["mazzo"])
			else:
				m.scarta(id)
			f["pc"] = 3
			_applica_cambio(f)
		3:
			f["pc"] = 1
		10:
			if v["coda_clima"].is_empty():
				f["pc"] = 1
				return
			m.chiama("e_clima_civ", {"civ": v["coda_clima"].pop_front()})
		20:
			if v["coda_dei"].is_empty():
				f["pc"] = 1
				return
			m.chiama("e_dei_civ", {"civ": v["coda_dei"].pop_front()})
		30:
			if v["da_risolvere"].is_empty():
				for id in v["rivelate"]:
					m.st["mazzo"].append(id)
				m.mescola(m.st["mazzo"])
				f["pc"] = 1
				return
			var id: int = v["da_risolvere"].pop_front()
			v["rivelate"].erase(id)
			v["in_corso"] = id
			f["pc"] = 31
			m.chiama("c" + str(id), {"civ": "", "id": id, "evento": true})
		31:
			m.scarta(int(v["in_corso"]))
			f["pc"] = 30

func _piu(chiave: Callable) -> Array:
	var best := -1
	var r := []
	for c in m.attive():
		var k: int = chiave.call(c)
		if k > best:
			best = k
			r = [c]
		elif k == best:
			r.append(c)
	return r if best > 0 else []

func _applica_cambio(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var ev: String = v["ev"]
	var att: Array = m.attive()
	match ev:
		"peste":
			var voci := []
			for a in m.st["area"].keys():
				for fz in fazioni_in(a, [B]):
					if m.e_citta(a, fz):
						for b in Dati.adiacenti(a):
							if Dati.mare(b) and m.totale(b) > 0:
								voci.append([a, fz, 2])
								break
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": voci})
			return
		"irrazionalismo":
			for c in att:
				m.pv(c, -m.n_citta(c))
		"tsunami":
			var voci := []
			for a in m.st["area"].keys():
				if Dati.mare(a):
					for fz in fazioni_in(a):
						voci.append([a, fz, 1])
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": voci})
			return
		"tradizionalisti":
			var mpv := _piu(func(c): return m.st["civ"][c]["pv"])
			var mci := _piu(func(c): return m.n_citta(c))
			for c in att:
				var perde := 0
				if mpv.has(c):
					perde += 3
				if mci.has(c):
					perde += 3
				if perde == 6:
					perde = 5
				m.pv(c, -perde)
		"ira_di_dio":
			_ira_di_dio()
		"decadenza":
			for c in _piu(func(c): return m.n_citta(c)):
				m.st["civ"][c]["tesoro"] = 0
				m.pv(c, -(m.n_citta(c) / 2))
		"crisi_dinastica":
			for c in _piu(func(c): return m.st["civ"][c]["pv"]):
				m.pv(c, -(int(m.st["civ"][c]["pv"]) / 10))
				m.st["civ"][c]["pesca_meno"] = 1
		"foreste":
			var mare_di := func(c):
				var t := 0
				for a in m.aree_di(c):
					if Dati.mare(a):
						t += m.n(a, c)
				return t
			for c in _piu(mare_di):
				m.pv(c, -(int(mare_di.call(c)) / 3))
		"siccita":
			var voci := []
			for a in m.st["area"].keys():
				if not Dati.terra(a):
					continue
				var campo := false
				for fz in fazioni_in(a):
					if m.n(a, fz) == 1:
						campo = true
				if campo:
					for fz in fazioni_in(a):
						voci.append([a, fz, m.n(a, fz)])
			f["pc"] = 1
			m.chiama("rimuovi", {"voci": voci})
			return
		"clima":
			v["ripeti"] += 1
			v["coda_clima"] = att.duplicate()
			f["pc"] = 10
			return
		"svalutazione":
			var ordinate: Array = att.duplicate()
			ordinate.sort_custom(func(p, q): return m.st["civ"][p]["pv"] > m.st["civ"][q]["pv"])
			var ranghi := {}
			for c in ordinate:
				var rango := 1
				for x in ordinate:
					if m.st["civ"][x]["pv"] > m.st["civ"][c]["pv"]:
						rango += 1
				ranghi[c] = rango
			for c in att:
				var r: int = ranghi[c]
				v["pesca"][c] = 2 if r <= 2 else (3 if r <= 4 else 4)
		"sollievo":
			for c in att:
				v["pesca"][c] = 6
		"dei_sorridono":
			var qualcuno := false
			for c in att:
				for w in m.st["merav"]:
					var M: Dictionary = m.st["merav"][w]
					if M["civ"] == c and M["stato"] != "disponibile" and int(M["dischi"]) < 5:
						qualcuno = true
			if not qualcuno:
				_ira_di_dio()
			else:
				v["coda_dei"] = att.duplicate()
				f["pc"] = 20
				return
		"economie":
			for c in att:
				m.guadagna(c, (m.n_citta(c) + 1) / 2)
		"barbari_alle_porte":
			v["rivelate"] = []
			v["da_risolvere"] = []
			var vista := 0
			while m.st["mazzo"].size() > 0 and v["da_risolvere"].size() < 2:
				var id: int = m.st["mazzo"].pop_back()
				v["rivelate"].append(id)
				vista += 1
				if id >= 98 and id <= 101:
					v["da_risolvere"].append(id)
			f["pc"] = 30
			return
	f["pc"] = 1

func _ira_di_dio() -> void:
	for c in _piu(func(c): return m.st["civ"][c]["pv"]):
		m.pv(c, -(m.n_citta(c) / 2))

func e_clima_civ(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			f["pc"] = 1
			m.chiama("piazza", {"civ": v["civ"], "n": 5, "filtro": "occupate"})
		1:
			m.fine_proc(f)

func e_dei_civ(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	var c: String = v["civ"]
	match f["pc"]:
		0:
			var opz := []
			for w in m.st["merav"]:
				var M: Dictionary = m.st["merav"][w]
				if M["civ"] == c and M["stato"] != "disponibile" and int(M["dischi"]) < 5:
					opz.append(w)
			if opz.is_empty():
				m.fine_proc(f)
				return
			f["pc"] = 1
			m.chiedi(c, "opzione", opz, "w", "msg_dei_sorridono")
		1:
			var M: Dictionary = m.st["merav"][v["w"]]
			var C: Dictionary = m.st["civ"][c]
			C["riserva"] += int(M["dischi"])
			M["dischi"] = 0
			M["stato"] = "costruita"
			var q: int = min(5, C["riserva"])
			C["riserva"] -= q
			M["dischi"] = q
			if v["w"] == "2":
				M["bianchi"] = 5
			m.log_ev("log_dei_sorridono", [c, int(v["w"])])
			m.fine_proc(f)

func evento_epoca_finale(f: Dictionary) -> void:
	var v: Dictionary = f["v"]
	match f["pc"]:
		0:
			var id := 0
			var giri := 0
			while giri < 120:
				giri += 1
				id = m.pesca_una()
				if id == 0 or id < 69:
					break
				m.scarta(id)
			if id == 0:
				m.fine_proc(f)
				return
			v["ev"] = evento_tabella(id)
			v["id"] = id
			v["ripeti"] = 0
			v["pesca"] = {}
			m.log_ev("log_cambio_epoca", [id, v["ev"]])
			f["pc"] = 3
			_applica_cambio(f)
		_:
			m.fine_proc(f)
