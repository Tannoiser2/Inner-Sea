## Simulatore senza grafica: partite fra IA, controllo degli invarianti, statistiche.
## Uso: godot --headless --path . -s tests/simula.gd -- partite=100 livello=normale scenario=base_4 seme=1
extends SceneTree

func _init() -> void:
	var arg := {}
	for x in OS.get_cmdline_user_args():
		var p := x.split("=")
		if p.size() == 2:
			arg[p[0]] = p[1]
	var partite := int(arg.get("partite", "10"))
	var livelli: Array = arg.get("livello", "normale").split(",")
	var scenario: String = arg.get("scenario", "base_4")
	var seme0 := int(arg.get("seme", "1"))
	var uscita: String = arg.get("uscita", "")
	var risultati := Simulatore.serie(partite, scenario, livelli, seme0, arg.get("verboso", "0") == "1")
	print(JSON.stringify(risultati["sintesi"], "  "))
	if uscita != "":
		var fa := FileAccess.open(uscita, FileAccess.WRITE)
		fa.store_string(JSON.stringify(risultati, "  "))
	quit(0 if risultati["sintesi"]["errori"] == 0 else 1)
