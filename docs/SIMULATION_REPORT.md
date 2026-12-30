# SIMULATION_REPORT

Partite giocate davvero dal simulatore senza grafica (`tests/simula.gd`, `tests/copertura.gd`) il 30 dicembre 2026, sul
server di lavoro (2 processori). Ogni partita controlla gli invarianti del motore a ogni cambio di fase (totali dei dischi,
nessun valore negativo, mari profondi, aree bloccate, 50 Barbari, carte uniche) e conta le risposte illegali dell'IA.

## Riepilogo
| Serie | Partite | Errori | Mosse illegali | Tempo medio |
|---|---|---|---|---|
| 23 scenari × 10, IA facile | 230 | 0 | 0 | 0,1-0,9 s |
| Base a 4, IA facile | 1000 | 0 | 0 | 0,6 s |
| Base a 4, IA normale | 100 | 0 | 0 | 6,5 s |
| Base a 4, Facile/Normale/Difficile/Esperto | 24 | 0 | 0 | 35 s |
| Base a 6, Normale contro Facile (3 e 3) | 30 | 0 | 0 | 6,9 s |
| Copertura delle carte (6 scenari, facile e normale) | 78 | 0 | 0 | |

In totale **1462 partite senza errori**, tutte concluse alla fine dell'ultima Epoca (o per Patria conquistata).
Una partita a 4 dura in media 12,3 turni e circa 1300 decisioni.

## 1000 partite base a 4 (IA facile)
- Vittorie per civiltà: Gallia 311, Egitto 233, Cartagine 228, Troia 224 (più 4 vittorie di civiltà rinate con la regola
  di Enea: Roma 2, Mauretania 1, Minosse 1).
- PV medi: Gallia 94,8, Cartagine 91,6, Egitto 89,4, Troia 88,1. PV minimo 21, massimo 172.
- Vittorie per posto (il posto decide solo il carattere): Equilibrata 288, Aggressiva 189, Prudente 282, Mercante 241.
  Il carattere aggressivo rende meno al livello facile.

## 100 partite base a 4 (IA normale)
Vittorie: Gallia 45, Cartagine 25, Troia 20, Egitto 10. PV 47-173. La Gallia è nettamente favorita fra le IA (oro a ogni
competizione e dischi gallici in più nelle aree Contese); l'Egitto rende meno.

## Torneo dei livelli (24 partite base a 4)
| Livello (carattere) | Vittorie | PV medi | Posizione media |
|---|---|---|---|
| Facile (Equilibrata) | 5 | 106,1 | 2,92 |
| Normale (Aggressiva) | 3 | 115,4 | 2,50 |
| Difficile (Prudente) | 7 | 116,1 | 2,29 |
| Esperto (Mercante) | 9 | 118,5 | 2,29 |

PV medi e posizione migliorano con il livello. Il campione è piccolo e livello e carattere sono abbinati per posto, quindi i
numeri sono indicativi.

## Normale contro Facile a 6 (30 partite)
Facile 19 vittorie (PV medi 95,4), Normale 11 (90,7). Con sei civiltà la simulazione del livello Normale (orizzonte di 40
decisioni, una sola prova) non basta a battere la politica rapida: è il primo punto da sistemare nella taratura dell'IA
(vedi NEXT_STEPS). Anche qui livello e carattere sono abbinati per posto.

## Scenari (10 partite ciascuno, IA facile)
| Scenario | Partite | Errori | ms medi | Turni medi | PV min-max | Vittorie |
|---|---|---|---|---|---|---|
| antonio_cleopatra | 10 | 0 | 129 | 8.0 | 47-130 | egitto 5, roma 5 |
| base_2 | 10 | 0 | 150 | 12.7 | 32-150 | troia 8, egitto 1, roma 1 |
| base_3 | 10 | 0 | 289 | 12.8 | 49-155 | celtiberia 7, micene 2, cartagine 1 |
| base_4 | 10 | 0 | 542 | 11.2 | 27-118 | gallia 5, troia 3, cartagine 1, egitto 1 |
| base_5 | 10 | 0 | 611 | 12.9 | 61-133 | mauretania 6, gallia 2, roma 1, troia 1 |
| base_6 | 10 | 0 | 884 | 11.3 | 51-106 | egitto 3, mauretania 2, roma 2, cartagine 1, gallia 1, troia 1 |
| cesare_pompeo | 10 | 0 | 103 | 8.0 | 53-97 | roma 7, gallia 3 |
| due_est | 10 | 0 | 139 | 12.1 | 35-143 | egitto 6, fenicia 2, micene 1, troia 1 |
| due_est_mare | 10 | 0 | 155 | 12.3 | 36-158 | fenicia 5, minosse 5 |
| due_ovest | 10 | 0 | 171 | 13.2 | 54-166 | roma 6, gallia 3, celtiberia 1 |
| est_ovest_4 | 10 | 0 | 493 | 12.3 | 59-136 | cartagine 4, egitto 3, troia 3 |
| guerre_puniche | 10 | 0 | 124 | 8.6 | 25-123 | roma 7, cartagine 3 |
| libero | 10 | 0 | 183 | 11.9 | 17-202 | egitto 5, cartagine 3, roma 2 |
| quattro_angoli | 10 | 0 | 406 | 12.4 | 64-142 | egitto 3, gallia 3, fenicia 2, mauretania 2 |
| quattro_est | 10 | 0 | 376 | 11.9 | 40-122 | micene 4, fenicia 3, troia 2, egitto 1 |
| quattro_mezzo | 10 | 0 | 615 | 11.9 | 27-159 | roma 3, micene 2, minosse 2, troia 2, cartagine 1 |
| quattro_ovest | 10 | 0 | 378 | 11.3 | 45-128 | gallia 3, cartagine 2, mauretania 2, micene 2, roma 1 |
| quattro_pilastri | 10 | 0 | 515 | 12.2 | 55-150 | egitto 5, mauretania 2, roma 2, cartagine 1 |
| roma_cartagine | 10 | 0 | 192 | 12.3 | 62-196 | roma 6, cartagine 4 |
| seconda_punica | 10 | 0 | 119 | 5.9 | 17-66 | micene 5, roma 5 |
| sei_civilta | 10 | 0 | 945 | 12.7 | 49-131 | mauretania 3, celtiberia 2, roma 2, troia 2, cartagine 1 |
| tre_est | 10 | 0 | 325 | 12.4 | 30-139 | egitto 4, fenicia 2, micene 2, minosse 1, troia 1 |
| tre_ovest | 10 | 0 | 291 | 12.6 | 53-147 | roma 4, mauretania 3, gallia 2, cartagine 1 |
## Solitario (0.4)
Partite reali eseguite con `tests/simula.gd`, BOT nel posto 1 e IA Facile negli altri posti dello scenario:

| Scenario | Partite | Errori |
|---|---|---|
| base_4 (BOT contro Facile) | 16 | 0 |
| caduta_roma_2_i | 4 + 10 + 6 | 0 (dopo la correzione delle invarianti) |
| caduta_roma_2_ii | 4 + 10 + 6 | 0 |
| caduta_roma_2_iii | 4 + 10 + 6 | 0 |
| caduta_roma_1_* (7 versioni, IA Facile) | 4 ciascuna + 5 su 4 versioni | 0 |
| regressione dopo le modifiche (base_4, tre_est, caduta_roma_2_i) | 5 ciascuna | 0 |

## Regressione su tutti gli scenari (0.6)
`tests/regressione.gd -- partite=1`: 44 scenari, una partita ciascuno con BOT dove lo scenario li prevede e IA Facile
negli altri posti: 44 partite, 0 errori. Prove mirate con più semi: Greci e Persiani 4+12, Alessandro 6, Dario III 6,
Dio-re 4+3, Annibale 4+8, tutte senza errori di invarianti.
