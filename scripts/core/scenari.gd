## Scenari e preparazioni: regolamento base (2-6 giocatori) e situazioni del Playbook.
class_name Scenari
extends RefCounted

## Ogni scenario: civ (elenco o gruppi), giocatori (min-max), mappa (linea + area viva), schieramento, epoche, regole speciali.
const ELENCO := {
	"base_2": {"titolo": "scen_base_2", "giocatori": [2, 2], "civ": ["egitto", "troia"],
		"linea": "ovest_l1", "viva": "egypt", "schieramento": "base", "gruppo": "base"},
	"base_3": {"titolo": "scen_base_3", "giocatori": [3, 3], "civ": ["celtiberia", "cartagine", "micene"],
		"linea": "est_l2", "viva": "carthage", "schieramento": "base", "gruppo": "base"},
	"base_4": {"titolo": "scen_base_4", "giocatori": [4, 4], "civ": ["gallia", "cartagine", "troia", "egitto"],
		"linea": "", "schieramento": "base", "gruppo": "base"},
	"base_5": {"titolo": "scen_base_5", "giocatori": [5, 5], "civ": ["gallia", "mauretania", "roma", "troia", "egitto"],
		"linea": "", "schieramento": "base", "gruppo": "base"},
	"base_6": {"titolo": "scen_base_6", "giocatori": [6, 6], "civ": ["gallia", "mauretania", "roma", "cartagine", "troia", "egitto"],
		"linea": "", "schieramento": "base", "gruppo": "base"},
	"libero": {"titolo": "scen_libero", "giocatori": [2, 6], "civ": ["roma", "cartagine", "celtiberia", "gallia", "mauretania", "micene", "troia", "fenicia", "minosse", "egitto"],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"quattro_mezzo": {"titolo": "scen_quattro_mezzo", "giocatori": [4, 4], "gruppi_civ": [[["roma"], 1], [["cartagine"], 1], [["micene", "minosse", "troia"], 2]],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"quattro_angoli": {"titolo": "scen_quattro_angoli", "giocatori": [4, 4], "civ": ["gallia", "mauretania", "fenicia", "egitto"],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"quattro_pilastri": {"titolo": "scen_quattro_pilastri", "giocatori": [4, 4], "gruppi_civ": [[["gallia", "celtiberia", "mauretania"], 1], [["roma", "cartagine"], 1], [["micene", "minosse", "troia"], 1], [["egitto", "fenicia"], 1]],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"est_ovest_4": {"titolo": "scen_est_ovest_4", "giocatori": [4, 4], "gruppi_civ": [[["gallia", "celtiberia", "mauretania", "roma", "cartagine"], 2], [["egitto", "fenicia", "minosse", "troia", "micene"], 2]],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"sei_civilta": {"titolo": "scen_sei_civilta", "giocatori": [6, 6], "gruppi_civ": [[["gallia", "celtiberia", "mauretania"], 2], [["roma", "cartagine", "micene", "minosse"], 2], [["egitto"], 1], [["fenicia", "troia"], 1]],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"quattro_est": {"titolo": "scen_quattro_est", "giocatori": [4, 4], "gruppi_civ": [[["micene"], 1], [["egitto"], 1], [["fenicia"], 1], [["minosse", "troia"], 1]],
		"linea": "est_l4", "viva": "egypt", "schieramento": "libero", "gruppo": "sandbox"},
	"tre_ovest": {"titolo": "scen_tre_ovest", "giocatori": [3, 3], "civ": ["celtiberia", "gallia", "mauretania", "roma", "cartagine"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "libero", "gruppo": "sandbox"},
	"tre_est": {"titolo": "scen_tre_est", "giocatori": [3, 3], "gruppi_civ": [[["egitto"], 1], [["fenicia"], 1], [["micene", "troia", "minosse"], 1]],
		"linea": "est_l3", "viva": "egypt", "schieramento": "libero", "gruppo": "sandbox"},
	"due_ovest": {"titolo": "scen_due_ovest", "giocatori": [2, 2], "gruppi_civ": [[["roma", "gallia", "mauretania", "cartagine", "celtiberia"], 2]], "esclusive": [["cartagine", "celtiberia"]],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "libero", "gruppo": "sandbox"},
	"due_est": {"titolo": "scen_due_est", "giocatori": [2, 2], "gruppi_civ": [[["egitto", "fenicia"], 1], [["micene", "troia", "minosse"], 1]],
		"linea": "est_l3", "viva": "egypt", "schieramento": "libero", "gruppo": "sandbox"},
	"due_est_mare": {"titolo": "scen_due_est_mare", "giocatori": [2, 2], "civ": ["minosse", "fenicia"],
		"linea": "est_l3", "viva": "egypt", "schieramento": "libero", "gruppo": "sandbox"},
	"quattro_ovest": {"titolo": "scen_quattro_ovest", "giocatori": [4, 4], "civ": ["celtiberia", "gallia", "mauretania", "roma", "cartagine", "micene"],
		"linea": "est_l2", "viva": "rome", "schieramento": "libero", "gruppo": "sandbox"},
	"roma_cartagine": {"titolo": "scen_roma_cartagine", "giocatori": [2, 2], "civ": ["roma", "cartagine"],
		"linea": "", "schieramento": "libero", "gruppo": "sandbox"},
	"guerre_puniche": {"titolo": "scen_guerre_puniche", "giocatori": [2, 2], "civ": ["roma", "cartagine"], "linea": "ovest_l1", "viva": "rome",
		"schieramento": "libero", "gruppo": "storico", "epoca_inizio": 2, "epoca_fine": 4,
		"barbari": {"syracuse": 3, "noricum": 3, "dalmatia": 3, "sicily": 2, "baetica": 2, "celt_iberia": 2, "tarraconensis": 2, "idubeda": 2,
			"aquitania": 2, "tarraco": 2, "gaul": 2, "massilia": 2, "sea_of_sicily": 1},
		"patria_conquistata": {"aree": ["rome", "carthage"]}},
	"seconda_punica": {"titolo": "scen_seconda_punica", "giocatori": [3, 3], "civ": ["roma", "micene", "cartagine"], "linea": "est_l2", "viva": "rome",
		"schieramento": "libero", "gruppo": "storico", "epoca_inizio": 2, "epoca_fine": 3,
		"barbari": {"syracuse": 3, "sicily": 2, "baetica": 2, "celt_iberia": 2, "tarraconensis": 2, "idubeda": 2, "aquitania": 2, "tarraco": 2,
			"gaul": 2, "massilia": 2, "sea_of_sicily": 1}},
	"cesare_pompeo": {"titolo": "scen_cesare_pompeo", "giocatori": [2, 2], "civ": ["roma", "gallia"], "linea": "est_l2", "viva": "rome",
		"schieramento": "libero", "gruppo": "storico", "epoca_inizio": 2, "epoca_fine": 3, "doppi_dischi": true,
		"senza_morte_improvvisa": true, "senza_carte": [62]},
	"antonio_cleopatra": {"titolo": "scen_antonio_cleopatra", "giocatori": [2, 2], "civ": ["roma", "egitto"], "linea": "",
		"schieramento": "libero", "gruppo": "storico", "epoca_inizio": 3, "epoca_fine": 4, "doppi_dischi": true, "dischi_iniziali": 20,
		"senza_morte_improvvisa": true, "senza_carte": [62], "patria_conquistata": {"aree": ["rome", "egypt"], "da_epoca": 4}},
	# ---- scenari del solitario (Playbook): La caduta di Roma II, tre versioni
	"caduta_roma_2_i": {"titolo": "scen_caduta_roma_2_i", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "solitario", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "bot", "nome_visigoti"], ["roma", "umano", "nome_occidente"], ["micene", "bot", "nome_persiani"], ["troia", "umano", "nome_oriente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 10, "micene": 10}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [["roma", "troia"], ["gallia", "micene"]],
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_2_ii": {"titolo": "scen_caduta_roma_2_ii", "giocatori": [2, 2], "civ": ["gallia", "roma"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "caduta_roma", "gruppo": "solitario", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "bot", "nome_visigoti"], ["roma", "umano", "nome_occidente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 5, "mano_iniziale_civ": {"roma": 2, "gallia": 3},
		"crescita_minima": {"gallia": 10}, "invasori": ["gallia"], "senza_casa": ["gallia"],
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1]}},
	"caduta_roma_2_iii": {"titolo": "scen_caduta_roma_2_iii", "giocatori": [2, 2], "civ": ["micene", "troia"],
		"linea": "est_l3", "viva": "egypt", "schieramento": "caduta_roma", "gruppo": "solitario", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["micene", "bot", "nome_persiani"], ["troia", "umano", "nome_oriente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 5, "mano_iniziale_civ": {"troia": 2, "micene": 3},
		"crescita_minima": {"micene": 10}, "invasori": ["micene"], "senza_casa": ["micene"],
		"nomi": {"micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"troy": ["troia", 2], "mycenae": ["troia", 1], "nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	# ---- La caduta di Roma I (Playbook p.10): scenario storico da 2 a 4 giocatori, sette versioni
	"caduta_roma_1_4": {"titolo": "scen_caduta_roma_1_4", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_visigoti"], ["roma", "umano", "nome_occidente"], ["micene", "umano", "nome_persiani"], ["troia", "umano", "nome_oriente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 8, "micene": 8}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [], "media_squadre": false, "spareggio_controllo": "rome",
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_1_3a": {"titolo": "scen_caduta_roma_1_3a", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_visigoti"], ["roma", "umano", "nome_impero"], ["micene", "umano", "nome_persiani"], ["troia", "umano", "nome_impero"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 8, "micene": 8}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [["roma", "troia"], ["gallia"], ["micene"]], "media_squadre": true, "spareggio_controllo": "rome",
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_1_3b": {"titolo": "scen_caduta_roma_1_3b", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_invasori"], ["roma", "umano", "nome_occidente"], ["micene", "umano", "nome_invasori"], ["troia", "umano", "nome_oriente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 8, "micene": 8}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [["gallia", "micene"], ["roma"], ["troia"]], "media_squadre": true, "spareggio_controllo": "rome",
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_1_2a": {"titolo": "scen_caduta_roma_1_2a", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_invasori"], ["roma", "umano", "nome_imperiali"], ["micene", "umano", "nome_invasori"], ["troia", "umano", "nome_imperiali"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 8, "micene": 8}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [["gallia", "micene"], ["roma", "troia"]], "media_squadre": false, "spareggio_controllo": "rome",
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_1_2b": {"titolo": "scen_caduta_roma_1_2b", "giocatori": [4, 4], "civ": ["gallia", "roma", "micene", "troia"],
		"linea": "", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_oriente_visigoti"], ["roma", "umano", "nome_occidente_persia"], ["micene", "umano", "nome_occidente_persia"], ["troia", "umano", "nome_oriente_visigoti"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "troia": 2, "gallia": 3, "micene": 3},
		"crescita_minima": {"gallia": 8, "micene": 8}, "invasori": ["gallia", "micene"], "senza_casa": ["gallia", "micene"],
		"squadre": [["roma", "micene"], ["troia", "gallia"]], "media_squadre": false, "spareggio_controllo": "rome",
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente", "micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1], "troy": ["troia", 2], "mycenae": ["troia", 1],
			"nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	"caduta_roma_1_2c": {"titolo": "scen_caduta_roma_1_2c", "giocatori": [2, 2], "civ": ["gallia", "roma"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["gallia", "umano", "nome_visigoti"], ["roma", "umano", "nome_occidente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"roma": 2, "gallia": 3}, "spareggio_controllo": "rome",
		"crescita_minima": {"gallia": 8}, "invasori": ["gallia"], "senza_casa": ["gallia"],
		"nomi": {"gallia": "nome_visigoti", "roma": "nome_occidente"},
		"oro": {"rome": ["roma", 2], "gades": ["roma", 1], "carthage": ["roma", 1]}},
	"caduta_roma_1_2d": {"titolo": "scen_caduta_roma_1_2d", "giocatori": [2, 2], "civ": ["micene", "troia"],
		"linea": "est_l3", "viva": "egypt", "schieramento": "caduta_roma", "gruppo": "caduta_roma_1", "regole": "caduta_roma", "ordine_fisso": true, "colori": {"gallia": "verde", "roma": "viola", "micene": "blu", "troia": "rosso"},
		"posti": [["micene", "umano", "nome_persiani"], ["troia", "umano", "nome_oriente"]],
		"epoca_inizio": 4, "epoca_fine": 4, "fine_turno": 4, "senza_morte_improvvisa": true, "senza_carte": [62], "senza_merav": true,
		"senza_enea": true, "senza_mari": true, "carte_sopra": 10, "mano_iniziale_civ": {"troia": 2, "micene": 3}, "spareggio_controllo": "troy",
		"crescita_minima": {"micene": 8}, "invasori": ["micene"], "senza_casa": ["micene"],
		"nomi": {"micene": "nome_persiani", "troia": "nome_oriente"},
		"oro": {"troy": ["troia", 2], "mycenae": ["troia", 1], "nile_delta": ["troia", 1], "al_mina": ["troia", 1], "tyre": ["troia", 1]}},
	# ---- Greci e Persiani (Playbook p.32): solitario contro le due fazioni persiane, o a 2 giocatori
	"greci_persiani": {"titolo": "scen_greci_persiani", "giocatori": [3, 3], "gruppo": "solitario",
		"posti": [["egitto", "bot", "nome_persiani_terra"], ["micene", "umano", "nome_greci"], ["fenicia", "bot", "nome_persiani_mare"]],
		"civ": ["egitto", "micene", "fenicia"],
		"linea": "est_l4", "viva": "egypt", "schieramento": "fisso", "regole": "greci_persiani", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 2, "epoca_fine": 3, "morte_da_turno": 3, "cambio_epoca_fisso": "svalutazione", "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [6, 75]}, "carte_custodite": {"micene": [6, 75]}, "invest_iniziale": {"micene": {"91": 3}},
		"carte_tavolo": {"micene": [71]}, "carte_tavolo_aree": {"71": ["mycenae", "laconia"]},
		"pesca_base": {"egitto": 2, "fenicia": 2}, "senza_abilita": ["fenicia"],
		"squadre": [["micene"], ["egitto", "fenicia"]], "media_squadre": true, "pareggio_squadra": "micene",
		"barbari": {"macedon": 3, "dalmatia": 2, "noricum": 2, "apulia": 2, "samnium": 2},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "syracuse": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1], "macedon": ["barb", 1]},
		"disposizione": {
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "carchemish": 1, "hamath": 1, "palmyra": 1,
				"canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "citium": 2, "salamis": 2, "gulf_of_sidon": 1, "levantine_sea": 1,
				"strait_of_al_mina": 1, "cilician_strait": 1},
			"micene": {"mycenae": 3, "laconia": 3, "syracuse": 3, "thessaly": 3, "melite": 1, "tripolitania": 1, "leptis": 1, "sirt": 1,
				"marmarica": 1, "troy": 1, "ionia": 1, "lydia": 1, "brutium": 1, "tarentum": 1, "illyria": 1, "sicily": 1, "cyrenaica": 1,
				"kydonia": 1, "minos": 1, "thracian_sea": 1, "trojan_sea": 1, "aegean_sea": 1, "icarian_sea": 1, "myrtoan_sea": 1,
				"minoan_sea": 1, "ionian_sea": 1, "gulf_of_taranto": 1}}},
	"greci_persiani_2": {"titolo": "scen_greci_persiani_2", "giocatori": [3, 3], "gruppo": "storico",
		"posti": [["egitto", "umano", "nome_persia"], ["micene", "umano", "nome_greci"], ["fenicia", "umano", "nome_persia"]],
		"civ": ["egitto", "micene", "fenicia"],
		"linea": "est_l4", "viva": "egypt", "schieramento": "fisso", "regole": "greci_persiani", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 2, "epoca_fine": 3, "morte_da_turno": 3, "cambio_epoca_fisso": "svalutazione", "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [6, 75]}, "carte_custodite": {"micene": [6, 75]}, "invest_iniziale": {"micene": {"91": 3}},
		"carte_tavolo": {"micene": [71]}, "carte_tavolo_aree": {"71": ["mycenae", "laconia"]},
		"pesca_base": {"egitto": 2, "fenicia": 2}, "senza_abilita": ["fenicia"],
		"squadre": [["micene"], ["egitto", "fenicia"]], "media_squadre": true, "pareggio_squadra": "micene",
		"barbari": {"macedon": 3, "dalmatia": 2, "noricum": 2, "apulia": 2, "samnium": 2},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "syracuse": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1], "macedon": ["barb", 1]},
		"disposizione": {
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "carchemish": 1, "hamath": 1, "palmyra": 1,
				"canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "citium": 2, "salamis": 2, "gulf_of_sidon": 1, "levantine_sea": 1,
				"strait_of_al_mina": 1, "cilician_strait": 1},
			"micene": {"mycenae": 3, "laconia": 3, "syracuse": 3, "thessaly": 3, "melite": 1, "tripolitania": 1, "leptis": 1, "sirt": 1,
				"marmarica": 1, "troy": 1, "ionia": 1, "lydia": 1, "brutium": 1, "tarentum": 1, "illyria": 1, "sicily": 1, "cyrenaica": 1,
				"kydonia": 1, "minos": 1, "thracian_sea": 1, "trojan_sea": 1, "aegean_sea": 1, "icarian_sea": 1, "myrtoan_sea": 1,
				"minoan_sea": 1, "ionian_sea": 1, "gulf_of_taranto": 1}}},
	# ---- Alessandro Magno e Dario III (Playbook p.35 e p.40)
	"alessandro": {"titolo": "scen_alessandro", "giocatori": [3, 3], "gruppo": "solitario", "regole": "alessandro",
		"posti": [["micene", "umano", "nome_greci"], ["egitto", "bot", "nome_persiani_terra"], ["fenicia", "bot", "nome_persiani_mare"]],
		"civ": ["micene", "egitto", "fenicia"],
		"linea": "alessandro", "viva": "egypt", "schieramento": "fisso", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "pari", "5": "pari"}, "turni_max": 6, "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [71, 26, 6], "fenicia": [61]}, "carte_custodite": {"micene": [71, 26, 6], "fenicia": [61]},
		"custodite_gratis": [6, 61], "dischi_civ": {"micene": 98}, "pronti_iniziali": {"egitto": 3, "fenicia": 3},
		"pesca_base": {"egitto": 2, "fenicia": 2},
		"squadre": [["micene"], ["egitto", "fenicia"]],
		"barbari": {"illyria": 2, "sirt": 1, "cyrenaica": 1, "marmarica": 1},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "macedon": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1]},
		"disposizione": {
			"micene": {"mycenae": 3, "laconia": 3, "macedon": 3, "thessaly": 3, "minos": 2, "kydonia": 2, "thracian_sea": 1, "trojan_sea": 1,
				"aegean_sea": 1, "myrtoan_sea": 1, "ionian_sea": 1},
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "troy": 1, "ionia": 1, "lydia": 1, "carchemish": 1,
				"hamath": 1, "palmyra": 1, "canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "gulf_of_sidon": 2, "levantine_sea": 2, "strait_of_al_mina": 2,
				"cilician_strait": 2, "icarian_sea": 2, "minoan_sea": 2, "citium": 2, "salamis": 2}}},
	"alessandro_2": {"titolo": "scen_alessandro_2", "giocatori": [3, 3], "gruppo": "storico", "regole": "alessandro",
		"posti": [["micene", "umano", "nome_greci"], ["egitto", "umano", "nome_persia"], ["fenicia", "umano", "nome_persia"]],
		"civ": ["micene", "egitto", "fenicia"],
		"linea": "alessandro", "viva": "egypt", "schieramento": "fisso", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "pari", "5": "pari"}, "turni_max": 6, "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [71, 26, 6], "fenicia": [61]}, "carte_custodite": {"micene": [71, 26, 6], "fenicia": [61]},
		"custodite_gratis": [6, 61], "dischi_civ": {"micene": 98}, "pronti_iniziali": {"egitto": 3, "fenicia": 3},
		"pesca_base": {"egitto": 2, "fenicia": 2},
		"squadre": [["micene"], ["egitto", "fenicia"]],
		"barbari": {"illyria": 2, "sirt": 1, "cyrenaica": 1, "marmarica": 1},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "macedon": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1]},
		"disposizione": {
			"micene": {"mycenae": 3, "laconia": 3, "macedon": 3, "thessaly": 3, "minos": 2, "kydonia": 2, "thracian_sea": 1, "trojan_sea": 1,
				"aegean_sea": 1, "myrtoan_sea": 1, "ionian_sea": 1},
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "troy": 1, "ionia": 1, "lydia": 1, "carchemish": 1,
				"hamath": 1, "palmyra": 1, "canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "gulf_of_sidon": 2, "levantine_sea": 2, "strait_of_al_mina": 2,
				"cilician_strait": 2, "icarian_sea": 2, "minoan_sea": 2, "citium": 2, "salamis": 2}}},
	"dario": {"titolo": "scen_dario", "giocatori": [3, 3], "gruppo": "solitario", "regole": "dario",
		"posti": [["micene", "bot", "nome_greci"], ["egitto", "umano", "nome_persia"], ["fenicia", "umano", "nome_persia"]],
		"civ": ["micene", "egitto", "fenicia"],
		"linea": "alessandro", "viva": "egypt", "schieramento": "fisso", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "pari", "5": "pari"}, "turni_max": 6, "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [71, 26, 6], "fenicia": [61]}, "carte_custodite": {"micene": [71, 26, 6], "fenicia": [61]},
		"custodite_gratis": [6, 61], "custodite_obbligate": ["micene"], "tesoro_iniziale": {"micene": 1}, "dischi_civ": {"micene": 98}, "pronti_iniziali": {"egitto": 3, "fenicia": 3},
		"pesca_base": {"egitto": 2, "fenicia": 2},
		"squadre": [["micene"], ["egitto", "fenicia"]],
		"barbari": {"illyria": 2, "sirt": 1, "cyrenaica": 1, "marmarica": 1},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "macedon": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1]},
		"disposizione": {
			"micene": {"mycenae": 3, "laconia": 3, "macedon": 3, "thessaly": 3, "cilicia": 3, "phrygia": 4, "minos": 2, "kydonia": 2, "troy": 1,
				"thracian_sea": 1, "trojan_sea": 1, "aegean_sea": 1, "myrtoan_sea": 1, "ionian_sea": 1},
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "troy": 1, "ionia": 1, "lydia": 1, "carchemish": 1,
				"hamath": 1, "palmyra": 1, "canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "gulf_of_sidon": 2, "levantine_sea": 2, "strait_of_al_mina": 2,
				"cilician_strait": 2, "icarian_sea": 2, "minoan_sea": 2, "citium": 2, "salamis": 2}}},
	"dario_2": {"titolo": "scen_dario_2", "giocatori": [3, 3], "gruppo": "storico", "regole": "dario",
		"posti": [["micene", "umano", "nome_greci"], ["egitto", "umano", "nome_persia"], ["fenicia", "umano", "nome_persia"]],
		"civ": ["micene", "egitto", "fenicia"],
		"linea": "alessandro", "viva": "egypt", "schieramento": "fisso", "ordine_fisso": true,
		"colori": {"egitto": "marrone", "micene": "blu", "fenicia": "rosso"},
		"nomi": {"egitto": "nome_persiani_terra", "micene": "nome_greci", "fenicia": "nome_persiani_mare"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "pari", "5": "pari"}, "turni_max": 6, "senza_merav": true,
		"senza_enea": true, "carte_sopra": 7, "mano_iniziale_civ": {"egitto": 2, "fenicia": 2, "micene": 3},
		"carte_in_mano": {"micene": [71, 26, 6], "fenicia": [61]}, "carte_custodite": {"micene": [71, 26, 6], "fenicia": [61]},
		"custodite_gratis": [6, 61], "tesoro_iniziale": {"micene": 1}, "dischi_civ": {"micene": 98}, "pronti_iniziali": {"egitto": 3, "fenicia": 3},
		"pesca_base": {"egitto": 2, "fenicia": 2},
		"squadre": [["micene"], ["egitto", "fenicia"]],
		"barbari": {"illyria": 2, "sirt": 1, "cyrenaica": 1, "marmarica": 1},
		"oro": {"mycenae": ["micene", 1], "laconia": ["micene", 1], "macedon": ["micene", 1], "thessaly": ["micene", 1],
			"phrygia": ["egitto", 1], "cilicia": ["egitto", 1], "tarsus": ["egitto", 1], "nile_delta": ["egitto", 1], "egypt": ["egitto", 1],
			"al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1], "tyre": ["fenicia", 1]},
		"disposizione": {
			"micene": {"mycenae": 3, "laconia": 3, "macedon": 3, "thessaly": 3, "cilicia": 3, "phrygia": 4, "minos": 2, "kydonia": 2, "troy": 1,
				"thracian_sea": 1, "trojan_sea": 1, "aegean_sea": 1, "myrtoan_sea": 1, "ionian_sea": 1},
			"egitto": {"phrygia": 3, "cilicia": 3, "tarsus": 3, "nile_delta": 3, "egypt": 3, "troy": 1, "ionia": 1, "lydia": 1, "carchemish": 1,
				"hamath": 1, "palmyra": 1, "canaan": 1, "petra": 1, "sinai": 1, "libya": 1, "kush": 1, "red_sea": 1},
			"fenicia": {"al_mina": 3, "phoenicia": 3, "tyre": 3, "gulf_of_sidon": 2, "levantine_sea": 2, "strait_of_al_mina": 2,
				"cilician_strait": 2, "icarian_sea": 2, "minoan_sea": 2, "citium": 2, "salamis": 2}}},
	# ---- Il Dio-re d'Egitto (Playbook p.44): Egitto e Città-stato tributarie contro Ittiti e Popoli del mare
	"dio_re": {"titolo": "scen_dio_re", "giocatori": [3, 3], "gruppo": "solitario",
		"posti": [["troia", "bot", "nome_ittiti"], ["minosse", "bot", "nome_popoli_mare"], ["egitto", "umano", "nome_egitto"]],
		"civ": ["troia", "minosse", "egitto"],
		"linea": "dio_re", "viva": "egypt", "schieramento": "fisso", "regole": "dio_re", "ordine_fisso": true,
		"alleati": {"fenicia": "egitto"}, "alleati_rinforzabili": true,
		"colori": {"troia": "verde", "minosse": "rosso", "egitto": "viola", "fenicia": "blu"},
		"nomi": {"troia": "nome_ittiti", "minosse": "nome_popoli_mare", "egitto": "nome_egitto", "fenicia": "nome_tributari"},
		"epoca_inizio": 1, "epoca_fine": 3, "carte_sopra": 9, "mano_iniziale": 3, "senza_enea": true,
		"invasori": ["troia", "minosse"], "crescita_minima": {"troia": 4, "minosse": 4},
		"ingresso_invasori": {"troia": "phrygia", "minosse": "central_mediterranean"},
		"merav_costruite": {"5": ["egitto", "egypt", 5]}, "carte_in_mano": {"egitto": [50, 95]}, "carte_con_disco": {"egitto": [50, 95]},
		"tesoro_iniziale": {"egitto": 3},
		"squadre": [["egitto"], ["troia", "minosse"]], "media_squadre": true, "pareggio_squadra": "troia",
		"barbari": {"ionia": 1, "lydia": 1, "cilicia": 1, "tarsus": 1, "libya": 2, "petra": 2, "palmyra": 2, "canaan": 2, "hamath": 2,
			"sirt": 1, "marmarica": 1, "cyrenaica": 1},
		"oro": {"egypt": ["egitto", 1], "kush": ["egitto", 1], "nile_delta": ["egitto", 1],
			"tyre": ["fenicia", 1], "al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1]},
		"disposizione": {
			"egitto": {"egypt": 3, "kush": 3, "nile_delta": 3, "sinai": 2, "egyptian_sea": 2, "red_sea": 2},
			"fenicia": {"tyre": 3, "al_mina": 3, "phoenicia": 3, "citium": 1, "salamis": 1, "gulf_of_sidon": 1, "strait_of_al_mina": 1,
				"levantine_sea": 1},
			"minosse": {"minos": 3, "kydonia": 3, "myrtoan_sea": 1, "minoan_sea": 1, "central_mediterranean": 1, "eastern_mediterranean": 1},
			"troia": {"troy": 3, "carchemish": 3, "phrygia": 3}}},
	"dio_re_3": {"titolo": "scen_dio_re_3", "giocatori": [3, 3], "gruppo": "storico",
		"posti": [["troia", "umano", "nome_ittiti"], ["minosse", "umano", "nome_popoli_mare"], ["egitto", "umano", "nome_egitto"]],
		"civ": ["troia", "minosse", "egitto"],
		"linea": "dio_re", "viva": "egypt", "schieramento": "fisso", "regole": "dio_re", "ordine_fisso": true,
		"alleati": {"fenicia": "egitto"}, "alleati_rinforzabili": true,
		"colori": {"troia": "verde", "minosse": "rosso", "egitto": "viola", "fenicia": "blu"},
		"nomi": {"troia": "nome_ittiti", "minosse": "nome_popoli_mare", "egitto": "nome_egitto", "fenicia": "nome_tributari"},
		"epoca_inizio": 1, "epoca_fine": 3, "carte_sopra": 9, "mano_iniziale": 3, "senza_enea": true,
		"invasori": ["troia", "minosse"], "crescita_minima": {"troia": 4, "minosse": 4},
		"ingresso_invasori": {"troia": "phrygia", "minosse": "central_mediterranean"},
		"merav_costruite": {"5": ["egitto", "egypt", 5]}, "carte_in_mano": {"egitto": [50, 95]}, "carte_con_disco": {"egitto": [50, 95]},
		"tesoro_iniziale": {"egitto": 3},
		"squadre": [["egitto"], ["troia", "minosse"]], "media_squadre": true, "pareggio_squadra": "troia",
		"barbari": {"ionia": 1, "lydia": 1, "cilicia": 1, "tarsus": 1, "libya": 2, "petra": 2, "palmyra": 2, "canaan": 2, "hamath": 2,
			"sirt": 1, "marmarica": 1, "cyrenaica": 1},
		"oro": {"egypt": ["egitto", 1], "kush": ["egitto", 1], "nile_delta": ["egitto", 1],
			"tyre": ["fenicia", 1], "al_mina": ["fenicia", 1], "phoenicia": ["fenicia", 1]},
		"disposizione": {
			"egitto": {"egypt": 3, "kush": 3, "nile_delta": 3, "sinai": 2, "egyptian_sea": 2, "red_sea": 2},
			"fenicia": {"tyre": 3, "al_mina": 3, "phoenicia": 3, "citium": 1, "salamis": 1, "gulf_of_sidon": 1, "strait_of_al_mina": 1,
				"levantine_sea": 1},
			"minosse": {"minos": 3, "kydonia": 3, "myrtoan_sea": 1, "minoan_sea": 1, "central_mediterranean": 1, "eastern_mediterranean": 1},
			"troia": {"troy": 3, "carchemish": 3, "phrygia": 3}}},
	# ---- Annibale (Playbook p.14): Roma con l'alleata Siracusa contro Cartagine con la Macedonia (BOT)
	"annibale": {"titolo": "scen_annibale", "giocatori": [3, 3], "gruppo": "storico",
		"posti": [["cartagine", "umano", "nome_cartagine"], ["roma", "umano", "nome_roma"], ["micene", "bot", "nome_macedonia"]],
		"civ": ["cartagine", "roma", "micene"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "fisso", "regole": "annibale", "ordine_fisso": true,
		"alleati": {"fenicia": "roma"}, "senza_pv": ["micene"], "nemici_fissi": {"micene": ["roma", "fenicia"]},
		"colori": {"cartagine": "blu", "roma": "rosso", "micene": "viola", "fenicia": "marrone"},
		"nomi": {"cartagine": "nome_cartagine", "roma": "nome_roma", "micene": "nome_macedonia", "fenicia": "nome_siracusa"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "1234", "5": "12345"}, "turni_max": 6,
		"senza_merav": true, "carte_sopra": 12, "mano_iniziale_civ": {"roma": 5, "cartagine": 5, "micene": 2},
		"dischi_civ": {"micene": 27}, "limite_mano": {"micene": 3}, "pesca_base": {"micene": 2}, "tesoro_iniziale": {"roma": 2},
		"squadre": [["roma"], ["cartagine"]], "pareggio_squadra": "cartagine",
		"barbari": {"baetica": 2, "celt_iberia": 2, "tarraconensis": 2, "idubeda": 2, "edetani": 2, "tarraco": 2, "aquitania": 2, "gaul": 2},
		"oro": {"rome": ["roma", 1], "samnium": ["roma", 1], "syracuse": ["fenicia", 1], "carthage": ["cartagine", 1],
			"saldae": ["cartagine", 1], "novo_carthago": ["cartagine", 1]},
		"disposizione": {
			"roma": {"rome": 3, "samnium": 3, "tarentum": 3, "massilia": 3, "apulia": 2, "umbria": 2, "etruria": 2, "liguria": 2,
				"sicily": 1, "brutium": 1, "nora": 1, "sardinia": 1, "corsica": 1, "bay_of_capua": 1, "tyrrhenian_sea": 1,
				"gulf_of_naples": 1, "ligurian_sea": 1, "gulf_of_tarraco": 1, "balearic_sea": 1},
			"fenicia": {"syracuse": 3, "sea_of_sicily": 2},
			"micene": {"noricum": 3, "dalmatia": 3, "adriatic_sea": 2, "gulf_of_dalmatia": 2},
			"cartagine": {"carthage": 3, "saldae": 3, "novo_carthago": 3, "gades": 3, "saguntum": 2, "thapsus": 2, "numidia": 2,
				"mauretania": 2, "tripolitania": 2, "tingitana": 2, "saldic_sea": 1, "carthaginian_sea": 1}}},
	"annibale_cartagine": {"titolo": "scen_annibale_cartagine", "giocatori": [3, 3], "gruppo": "solitario",
		"posti": [["cartagine", "umano", "nome_cartagine"], ["roma", "bot", "nome_roma"], ["micene", "bot", "nome_macedonia"]],
		"civ": ["cartagine", "roma", "micene"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "fisso", "regole": "annibale", "ordine_fisso": true,
		"alleati": {"fenicia": "roma"}, "senza_pv": ["micene"], "nemici_fissi": {"micene": ["roma", "fenicia"]},
		"colori": {"cartagine": "blu", "roma": "rosso", "micene": "viola", "fenicia": "marrone"},
		"nomi": {"cartagine": "nome_cartagine", "roma": "nome_roma", "micene": "nome_macedonia", "fenicia": "nome_siracusa"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "1234", "5": "12345"}, "turni_max": 6,
		"senza_merav": true, "carte_sopra": 12, "mano_iniziale_civ": {"roma": 5, "cartagine": 5, "micene": 2},
		"dischi_civ": {"micene": 27}, "limite_mano": {"micene": 3}, "pesca_base": {"micene": 2}, "tesoro_iniziale": {"roma": 2},
		"squadre": [["roma"], ["cartagine"]], "pareggio_squadra": "cartagine",
		"barbari": {"baetica": 2, "celt_iberia": 2, "tarraconensis": 2, "idubeda": 2, "edetani": 2, "tarraco": 2, "aquitania": 2, "gaul": 2},
		"oro": {"rome": ["roma", 1], "samnium": ["roma", 1], "syracuse": ["fenicia", 1], "carthage": ["cartagine", 1],
			"saldae": ["cartagine", 1], "novo_carthago": ["cartagine", 1]},
		"disposizione": {
			"roma": {"rome": 3, "samnium": 3, "tarentum": 3, "massilia": 3, "apulia": 2, "umbria": 2, "etruria": 2, "liguria": 2,
				"sicily": 1, "brutium": 1, "nora": 1, "sardinia": 1, "corsica": 1, "bay_of_capua": 1, "tyrrhenian_sea": 1,
				"gulf_of_naples": 1, "ligurian_sea": 1, "gulf_of_tarraco": 1, "balearic_sea": 1},
			"fenicia": {"syracuse": 3, "sea_of_sicily": 2},
			"micene": {"noricum": 3, "dalmatia": 3, "adriatic_sea": 2, "gulf_of_dalmatia": 2},
			"cartagine": {"carthage": 3, "saldae": 3, "novo_carthago": 3, "gades": 3, "saguntum": 2, "thapsus": 2, "numidia": 2,
				"mauretania": 2, "tripolitania": 2, "tingitana": 2, "saldic_sea": 1, "carthaginian_sea": 1}}},
	"annibale_roma": {"titolo": "scen_annibale_roma", "giocatori": [3, 3], "gruppo": "solitario",
		"posti": [["cartagine", "bot", "nome_cartagine"], ["roma", "umano", "nome_roma"], ["micene", "bot", "nome_macedonia"]],
		"civ": ["cartagine", "roma", "micene"],
		"linea": "ovest_l1", "viva": "rome", "schieramento": "fisso", "regole": "annibale", "ordine_fisso": true,
		"alleati": {"fenicia": "roma"}, "senza_pv": ["micene"], "nemici_fissi": {"micene": ["roma", "fenicia"]},
		"colori": {"cartagine": "blu", "roma": "rosso", "micene": "viola", "fenicia": "marrone"},
		"nomi": {"cartagine": "nome_cartagine", "roma": "nome_roma", "micene": "nome_macedonia", "fenicia": "nome_siracusa"},
		"epoca_inizio": 3, "epoca_fine": 3, "morte_da_turno": 4, "proroga": {"4": "1234", "5": "12345"}, "turni_max": 6,
		"senza_merav": true, "carte_sopra": 12, "mano_iniziale_civ": {"roma": 5, "cartagine": 5, "micene": 2},
		"dischi_civ": {"micene": 27}, "limite_mano": {"micene": 3}, "pesca_base": {"micene": 2}, "tesoro_iniziale": {"roma": 2},
		"squadre": [["roma"], ["cartagine"]], "pareggio_squadra": "cartagine",
		"barbari": {"baetica": 2, "celt_iberia": 2, "tarraconensis": 2, "idubeda": 2, "edetani": 2, "tarraco": 2, "aquitania": 2, "gaul": 2},
		"oro": {"rome": ["roma", 1], "samnium": ["roma", 1], "syracuse": ["fenicia", 1], "carthage": ["cartagine", 1],
			"saldae": ["cartagine", 1], "novo_carthago": ["cartagine", 1]},
		"disposizione": {
			"roma": {"rome": 3, "samnium": 3, "tarentum": 3, "massilia": 3, "apulia": 2, "umbria": 2, "etruria": 2, "liguria": 2,
				"sicily": 1, "brutium": 1, "nora": 1, "sardinia": 1, "corsica": 1, "bay_of_capua": 1, "tyrrhenian_sea": 1,
				"gulf_of_naples": 1, "ligurian_sea": 1, "gulf_of_tarraco": 1, "balearic_sea": 1},
			"fenicia": {"syracuse": 3, "sea_of_sicily": 2},
			"micene": {"noricum": 3, "dalmatia": 3, "adriatic_sea": 2, "gulf_of_dalmatia": 2},
			"cartagine": {"carthage": 3, "saldae": 3, "novo_carthago": 3, "gades": 3, "saguntum": 2, "thapsus": 2, "numidia": 2,
				"mauretania": 2, "tripolitania": 2, "tingitana": 2, "saldic_sea": 1, "carthaginian_sea": 1}}},
}

## La caduta di Roma II: dischi iniziali dei due Imperi (Accampamento in ogni terra oltre la linea, poi
## Insediamenti e Città indicati dal Playbook)
const CADUTA_OVEST := ["apulia", "aquitania", "atlas", "baetica", "baleares", "brutium", "carthage", "celt_iberia", "corsica", "edetani",
	"etruria", "gades", "gaul", "idubeda", "liguria", "massilia", "mauretania", "melite", "nora", "noricum", "novo_carthago", "numidia",
	"rome", "saguntum", "saldae", "samnium", "sardinia", "sicily", "syracuse", "tarentum", "tarraco", "tarraconensis", "thapsus",
	"tingitana", "tripolitania", "umbria"]
const CADUTA_EST := ["al_mina", "canaan", "carchemish", "cilicia", "citium", "cyrenaica", "egypt", "hamath", "ionia", "kush", "kydonia",
	"laconia", "libya", "lydia", "marmarica", "minos", "mycenae", "nile_delta", "palmyra", "petra", "phoenicia", "phrygia", "salamis",
	"sinai", "tarsus", "thessaly", "troy", "tyre"]

static func schieramento_caduta(c: String) -> Dictionary:
	var r := {}
	if c == "roma":
		for a in CADUTA_OVEST:
			r[a] = 1
		r["dalmatia"] = 2
		r["leptis"] = 1
		for a in ["aquitania", "gaul", "liguria", "umbria"]:
			r[a] = 2
		for a in ["rome", "gades", "carthage"]:
			r[a] = 3
	elif c == "troia":
		for a in CADUTA_EST:
			r[a] = 1
		r["macedon"] = 2
		r["illyria"] = 1
		r["sirt"] = 1
		r["trojan_sea"] = 1
		for a in ["thessaly", "carchemish", "hamath", "palmyra", "canaan", "petra"]:
			r[a] = 2
		for a in ["troy", "mycenae", "nile_delta", "al_mina", "tyre"]:
			r[a] = 3
	return r

static func scenario(id: String) -> Dictionary:
	return ELENCO.get(id, ELENCO["base_4"])

## Scenario adatto al numero di giocatori quando non si sceglie
static func predefinito(giocatori: int) -> String:
	return "base_%d" % clamp(giocatori, 2, 6)

static func prepara(cfg: Dictionary) -> Dictionary:
	var id: String = cfg.get("scenario", predefinito(cfg["giocatori"].size()))
	var sc: Dictionary = scenario(id).duplicate(true)
	sc["id"] = id
	sc["bloccate"] = Dati.aree_bloccate(sc.get("linea", ""), sc.get("viva", "egypt"))
	sc["epoca_inizio"] = int(sc.get("epoca_inizio", 1))
	sc["epoca_fine"] = int(cfg.get("epoca_fine", sc.get("epoca_fine", 4)))
	return sc

static func civilta_disponibili(sc: Dictionary, prese: Array) -> Array:
	var r := []
	if sc.has("gruppi_civ"):
		for g in sc["gruppi_civ"]:
			var usate := 0
			for c in g[0]:
				if prese.has(c):
					usate += 1
			if usate < int(g[1]):
				for c in g[0]:
					if not prese.has(c) and not r.has(c):
						r.append(c)
	else:
		for c in sc["civ"]:
			if not prese.has(c):
				r.append(c)
	for coppia in sc.get("esclusive", []):
		for c in coppia:
			if prese.has(c):
				for d in coppia:
					r.erase(d)
	return r

## Schieramento iniziale di una civiltà: Dictionary area->dischi, oppure null per lo schieramento libero
static func schieramento(sc: Dictionary, c: String, n_civ: int):
	if sc.get("schieramento", "libero") == "caduta_roma":
		return schieramento_caduta(c)
	if sc.get("schieramento", "libero") == "fisso":
		return sc["disposizione"].get(c, {})
	if sc.get("schieramento", "libero") != "base":
		return null
	if c == "cartagine" and n_civ == 3:
		return Dati.SCHIERAMENTI["cartagine_3"]
	if Dati.SCHIERAMENTI.has(c):
		return Dati.SCHIERAMENTI[c]
	return null
