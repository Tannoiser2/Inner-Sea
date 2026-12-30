# CARD_COVERAGE

Tutte le 103 carte Fato e le 7 Meraviglie hanno il loro effetto nel motore (`scripts/core/effetti.gd`) e il testo
italiano in `data/carte.json`. La colonna «Giocate» conta quante volte la carta è entrata in gioco (giocata, pescata come
Evento, rivelata in Competizione o usata per negare) in 78 partite fra IA facili e normali su sei scenari
(`tests/copertura.gd`, 60 + 18 partite, nessun errore).

Carte mai entrate in gioco in queste partite: nessuna.

Eventi della tabella di Cambio d'Epoca usciti: barbari_alle_porte 19, clima 17, crisi_dinastica 18, decadenza 18, dei_sorridono 12, economie 16, foreste 23, ira_di_dio 14, irrazionalismo 8, peste 14, siccita 19, sollievo 16, svalutazione 21, tradizionalisti 15, tsunami 21.

## Carte Fato
| Id | Nome | Originale | Tipo | Codice | Giocate |
|---|---|---|---|---|---|
| 1 | Terremoto | Earthquake |  | `Effetti.c1` | 107 |
| 2 | Eruzione vulcanica | Volcanic Eruption |  | `Effetti.c2` | 151 |
| 3 | Carestia locale | Local Famine |  | `Effetti.c3` | 87 |
| 4 | Pestilenza locale | Local Plague |  | `Effetti.c4` | 156 |
| 5 | Tempesta in mare | Storm at Sea |  | `Effetti.c5` | 75 |
| 6 | Stratega | Strategos | C GP | `Effetti.c6` | 144 |
| 7 | Bonifica | Land Improvement |  | `Effetti.c7` | 85 |
| 8 | Assassino | Assassin | N GP | `Effetti.c8` | 34 |
| 9 | Spia | Spy | GP | `Effetti.c9` | 83 |
| 10 | Nepotismo | Nepotism |  | `Effetti.c10` | 160 |
| 11 | Pirati | Pirates |  | `Effetti.c11` | 58 |
| 12 | Profughi | Refugees |  | `Effetti.c12` | 69 |
| 13 | Eresia | Heresy |  | `Effetti.c13` | 158 |
| 14 | Fervore religioso | Religious Fervor |  | `Effetti.c14` | 66 |
| 15 | Corruzione | Bribery | N | `Effetti.c15` | 25 |
| 16 | Commercio locale | Local Trade |  | `Effetti.c16` | 90 |
| 17 | Oratore | Orator | GP | `Effetti.c17` | 142 |
| 18 | Età dell'oro | Golden Age |  | `Effetti.c18` | 153 |
| 19 | Cattivi presagi | Bad Omens | N | `Effetti.c19` | 19 |
| 20 | Superstizione dilagante | Superstition Strikes |  | `Effetti.c20` | 80 |
| 21 | Grande terremoto | Massive Earthquake |  | `Effetti.c21` | 171 |
| 22 | Grandi vulcani | Massive Volcanoes |  | `Effetti.c22` | 127 |
| 23 | Raccolto perduto | Crop Failure |  | `Effetti.c23` | 150 |
| 24 | Pestilenza dilagante | Widespread Plague |  | `Effetti.c24` | 163 |
| 25 | Saga eroica | Heroic Saga | I | `Effetti.c25` | 129 |
| 26 | Forgia: armature | Metal Forge: Armor | C | `Effetti.c26` | 120 |
| 27 | Aratro migliorato | Improved Plow |  | `Effetti.c27` | 160 |
| 28 | Le sabbie del tempo | Sands of Time |  | `Effetti.c28` | 75 |
| 29 | Mercante | Trader | GP | `Effetti.c29` | 136 |
| 30 | Malcostume | Corruption |  | `Effetti.c30` | 188 |
| 31 | Covo di pirati | Pirate Haven |  | `Effetti.c31` | 61 |
| 32 | Regina prigioniera | Captive Queen | GP | `Effetti.c32` | 78 |
| 33 | Scisma | Schism |  | `Effetti.c33` | 192 |
| 34 | Crociata | Crusade |  | `Effetti.c34` | 192 |
| 35 | Flotta mercantile | Trade Fleet |  | `Effetti.c35` | 115 |
| 36 | Legislatore | Law Giver | GP | `Effetti.c36` | 170 |
| 37 | Poeta | Poet | GP | `Effetti.c37` | 169 |
| 38 | Oracolo di Delfi | Oracle at Delphi |  | `Effetti.c38` | 83 |
| 39 | Disordini civili | Civil Disorder |  | `Effetti.c39` | 168 |
| 40 | Terremoti millenari | Millennial Earthquakes |  | `Effetti.c40` | 148 |
| 41 | Vulcani millenari | Millennial Volcanoes |  | `Effetti.c41` | 153 |
| 42 | Diluvio biblico | Biblical Flood |  | `Effetti.c42` | 132 |
| 43 | Morte nera | Black Death |  | `Effetti.c43` | 155 |
| 44 | Venti di Eolo | Aeolian Winds |  | `Effetti.c44` | 95 |
| 45 | Traditore | Traitor | C GP | `Effetti.c45` | 78 |
| 46 | Monetazione | Coinage |  | `Effetti.c46` | 143 |
| 47 | Demagogo | Demagogue | GP | `Effetti.c47` | 141 |
| 48 | Blasfemia | Blasphemy |  | `Effetti.c48` | 101 |
| 49 | Popoli del mare | Sea Peoples |  | `Effetti.c49` | 76 |
| 50 | Gran sacerdotessa | High Priestess | N GP | `Effetti.c50` | 65 |
| 51 | Altare sacrificale | Sacrificial Altar |  | `Effetti.c51` | 86 |
| 52 | Re filosofo | Philosopher King | GP | `Effetti.c52` | 191 |
| 53 | Vello d'oro truffaldino | Golden Fleeced |  | `Effetti.c53` | 193 |
| 54 | Pontefice | Pontifex | N GP | `Effetti.c54` | 55 |
| 55 | Guerra civile | Civil War |  | `Effetti.c55` | 177 |
| 56 | Maestro di spie | Master Spy | GP | `Effetti.c56` | 160 |
| 57 | Razzie dei pirati | Pirate Raids |  | `Effetti.c57` | 63 |
| 58 | Ideologie radicali | Radical Ideologies |  | `Effetti.c58` | 42 |
| 59 | Re mercante | Merchant King | GP | `Effetti.c59` | 105 |
| 60 | Nube di cenere | Volcanic Ash Cloud |  | `Effetti.c60` | 89 |
| 61 | Capitano | Captain | C GP | `Effetti.c61` | 91 |
| 62 | Il tempo avanza | Time Marches On | E | `Effetti.c62` | 131 |
| 63 | Casa di commercio | Trading House |  | `Effetti.c63` | 151 |
| 64 | Raccolto abbondante | Bumper Crop |  | `Effetti.c64` | 176 |
| 65 | Profeta | Prophet | N GP | `Effetti.c65` | 56 |
| 66 | Falso profeta | False Prophet | N GP | `Effetti.c66` | 38 |
| 67 | Gli dèi esigono un sacrificio | Gods Demand Sacrifice |  | `Effetti.c67` | 72 |
| 68 | Segno dal cielo | Sign from Above | N | `Effetti.c68` | 69 |
| 69 | Carri da guerra | Chariots | C | `Effetti.c69` | 111 |
| 70 | Arco composito | Composite Bow | C | `Effetti.c70` | 140 |
| 71 | Fanteria corazzata | Armored Infantry | C | `Effetti.c71` | 132 |
| 72 | Mercenari infidi | Unreliable Mercenaries | C | `Effetti.c72` | 104 |
| 73 | Macchine da guerra | War Machines | C | `Effetti.c73` | 115 |
| 74 | Velocità di speronamento | Ramming Speed | C | `Effetti.c74` | 7 |
| 75 | Triremi | Triremes | C | `Effetti.c75` | 28 |
| 76 | Navigatore | Navigator | GP | `Effetti.c76` | 104 |
| 77 | Ippodromo | Hippodrome |  | `Effetti.c77` | 164 |
| 78 | Via Appia | Appian Way |  | `Effetti.c78` | 165 |
| 79 | Cava di ossidiana | Obsidian Quarry | C | `Effetti.c79` | 92 |
| 80 | Miniera di ferro | Iron Mine | C | `Effetti.c80` | 126 |
| 81 | Miniera d'oro | Gold Mine |  | `Effetti.c81` | 180 |
| 82 | Apertura della Via della Seta | Silk Road Opened |  | `Effetti.c82` | 161 |
| 83 | Rotta marittima per la Britannia | Sea Route to Britain |  | `Effetti.c83` | 157 |
| 84 | Via del sale subsahariana | Sub-Saharan Salt Route |  | `Effetti.c84` | 141 |
| 85 | Blocco navale | Blockade | C | `Effetti.c85` | 124 |
| 86 | Assedio | Siege | C | `Effetti.c86` | 94 |
| 87 | Dominio dei mari | Command of the Seas | C | `Effetti.c87` | 22 |
| 88 | Commercio con i barbari | Barbarian Trade |  | `Effetti.c88` | 156 |
| 89 | Macchine d'assedio | Siege Engines | C | `Effetti.c89` | 144 |
| 90 | Caravanserraglio | Caravansary | I | `Effetti.c90` | 87 |
| 91 | Accademia delle scienze | Academy of Science | I | `Effetti.c91` | 97 |
| 92 | Panem et circenses | Bread & Circuses |  | `Effetti.c92` | 183 |
| 93 | Città sommersa | Sunken City |  | `Effetti.c93` | 246 |
| 94 | Regina guerriera | Warrior Queen | C GP | `Effetti.c94` | 130 |
| 95 | Architetto | Architect | GP | `Effetti.c95` | 118 |
| 96 | Guaritore | Healer | N GP | `Effetti.c96` | 36 |
| 97 | Tesoro sepolto | Treasure Hoard |  | `Effetti.c97` | 207 |
| 98 | Invadono i Popoli del mare! | Sea Peoples Invade! | E | `Effetti.c98` | 231 |
| 99 | Impero mesopotamico | Mesopotamian Empire | E | `Effetti.c99` | 241 |
| 100 | Orde del Nord | Northern Hordes | E | `Effetti.c100` | 226 |
| 101 | Predoni del Sud | Southern Raiders | E | `Effetti.c101` | 244 |
| 102 | Atlantide riemerge | Atlantis Rises | E | `Effetti.c102` | 216 |
| 103 | Il soffio di Dio | The Breath of God | E | `Effetti.c103` | 178 |

## Meraviglie
| Id | Nome | Originale | Costruita (volte) |
|---|---|---|---|
| 1 | Grandi Giardini | Grand Gardens | 78 |
| 2 | Grande Tempio | Grand Temple | 78 |
| 3 | Grande Biblioteca | Great Library | 78 |
| 4 | Grande Faro | Great Lighthouse | 78 |
| 5 | Grande Piramide | Great Pyramid | 78 |
| 6 | Mausoleo | Mausoleum | 78 |
| 7 | Scala verso Dio | Stairway to God | 78 |
