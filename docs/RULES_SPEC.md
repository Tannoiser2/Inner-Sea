# RULES_SPEC — Specifica delle regole implementate

Fonti consultate (aperte e lette integralmente durante il lavoro): *Rules of Play* (24 pagine), *Playbook* (60 pagine),
*Player Aid* (riassunto del turno e tabella di Cambio d'Epoca, 2 pagine), *Summary of Civilizations' Special Abilities* e
*Summary of Wonders' Abilities* (aiuti grafici del modulo TTS ufficiale). Tutti i PDF stanno nel modulo TTS in
`LUDOTECA/Inner Sea` (originali intatti).

Ogni regola ha un codice; la colonna «Codice» indica dove vive nel motore (`scripts/core`). Lo stato di copertura e i test
sono in [RULES_COVERAGE.md](RULES_COVERAGE.md).

## 1. Componenti e definizioni

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R1.1 | 108 aree: terra, mare basso, mare profondo; adiacenza per confine comune; il Nilo non è un confine | Rules p.4 | `data/mappa.json`, `Dati.adiacente` |
| R1.2 | Isole: ogni area dell'isola è adiacente a tutti i mari che toccano il bordo giallo | Rules p.4 | `tools/mappa/adj.py` (anelli delle isole) |
| R1.3 | Mari profondi (Mediterraneo centrale e orientale): civiltà solo dall'Epoca IV, max 1 disco, mai competizione | Rules p.4 | `Motore.puo_mare_profondo`, `limite`, `contesa` |
| R1.4 | Atlantico è un mare basso (errata) | Rules p.4 | `data/mappa.json` |
| R1.5 | Accampamento 1 disco, Insediamento esattamente 2, Città 3+ in terra (non Barbari) | Rules p.3 | `e_insediamento`, `e_citta` |
| R1.6 | Occupare / Controllare / Conteso (più fazioni e almeno una con 2+ dischi) / Dominare | Rules p.3 | `occupa`, `controlla`, `contesa`, `dominatore` |
| R1.7 | Dischi bianchi: talenti e alleati; non contano per i limiti | Rules p.16, 20 | `bianchi`, `metti_bianco` |
| R1.8 | PV mai sotto 0 | Rules p.4 | `Motore.pv` |
| R1.9 | Mano massima 6, l'eccesso si scarta dopo gli Eventi | Rules p.5 | `_p_limite_mano` |
| R1.10 | Mazzo finito: si rimescolano gli scarti | Rules p.5 | `pesca_una` |
| R1.11 | Rivelare la prima carta: se Evento si risolve prima | Rules p.5 | `_p_evento`, morte improvvisa |
| R1.12 | Regola d'oro: la carta vince sul regolamento | Rules p.5, 18 | effetti per carta |

## 2. Preparazione

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R2.1 | Disposizioni fisse per 2-6 giocatori (mappe ridotte per 2 e 3) | Rules p.6-15 | `Dati.SCHIERAMENTI`, `Scenari.ELENCO` |
| R2.2 | Ordine iniziale casuale; ogni posto sceglie la civiltà nell'ordine | Playbook p.3 | `_p_preparazione` |
| R2.3 | Preparazione libera: 12 dischi (2 casa, 2 terre adiacenti, 1 mari adiacenti, poi espansione), mai dentro/accanto ad altre case | Playbook p.3 | `_p_schieramento_libero` |
| R2.4 | Mazzo: tolti gli Eventi, 5×n carte da parte, Eventi rimescolati nel resto, carte da parte sopra; 5 carte a testa | Playbook p.3 | `_p_preparazione` pc 6-7 |
| R2.5 | Mappe ridotte: aree segnate e oltre bloccate | Playbook p.4 | `Dati.aree_bloccate`, `bloccata` |

## 3. Impilamento

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R3.1 | Crescita e Carte: 4 terra, 2 mare basso, 1 profondo; eccesso rimosso subito | Rules p.16 | `limite`, `piazzabile`, `elimina_eccessi` |
| R3.2 | Competizione: nessun limite tranne i profondi | Rules p.16 | `limite` |
| R3.3 | Resa dei conti: 3 terra; all'inizio si tolgono gli eccessi | Rules p.16 | `_p_fase_resa` |

## 4. Crescita (per civiltà, nell'ordine)

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R4.1 | Ritiro di dischi non di Città | Rules p.16 | `_p_crescita_civ` |
| R4.2 | Acquisizione: Insediamenti, mari bassi/2, commercio per civiltà avversaria vicina, abilità, Meraviglie; minimo 3 | Rules p.16-17 | `acquisizione_base`, `abilita_acquisizione`, `merav_crescita` |
| R4.3 | Reinsediamento: 1 disco da ogni Città ai Pronti | Rules p.17 | `_p_crescita_civ` |
| R4.4 | Schieramento: area Controllata o Contesa occupata; adiacente a Controllata; adiacente a Contesa se almeno pari; casa se nessun disco; catena | Rules p.17 | `aree_schieramento`, `_p_schiera` |
| R4.5 | Pronti non usati tornano in riserva | Rules p.17 | `_p_schiera` |

## 5. Carte

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R5.1 | A turno: gioca, costruisci (1/turno) o passa; chi passa resta passato | Rules p.18 | `_p_fase_carte` |
| R5.2 | Negazione: annulla tutto, la carta annullata si scarta; catena di negazioni; si può negare dopo aver passato | Rules p.18 | `_p_negazione`, `valida_negazione` |
| R5.3 | Il giocatore dichiara scelte prima della finestra di negazione | Rules p.18 | `Effetti.confine` |
| R5.4 | Investimenti: dischi dalla riserva sulla carta, scartata vuota | Rules p.18-19 | `Effetti._investi` |
| R5.5 | Eventi: si giocano appena pescati e si sostituiscono; più Eventi dal numero più alto | Rules p.18 | `_p_pesca`, `_p_evento` |
| R5.6 | Perdita alternativa: 1 talento o 1 carta per disco, in ordine di turno | Rules p.19, 20 | `_p_rimuovi`, `puo_sostituire` |
| R5.7 | Limite dei Barbari: presi da altre aree | Rules p.19 | `_prendi_nero_altrove` |
| R5.8 | Legende S/A/R/D | Rules p.4 | `_p_gioca` |
| R5.9 | 103 effetti delle carte Fato (testi in `data/carte.json`) | carte | `Effetti.c1`…`c103` |

## 6. Meraviglie

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R6.1 | Costo 5 (almeno 2 dischi dalla mappa), Architetto 3 | Rules p.19, carta 95 | `valida_pagamento` |
| R6.2 | Dischi sulla carta dalla riserva; blocco in terra Controllata senza Meraviglia; altrimenti non si costruisce | Rules p.19 | `costruisci`, `merav_costruibili` |
| R6.3 | Funziona solo occupando l'area del blocco | Rules p.5 | `merav_attive` |
| R6.4 | Sette abilità (Faro, Giardini, Scala, Biblioteca, Mausoleo, Tempio, Piramide) | Wonders summary | `merav_crescita`, `tempio`, `passo_pesca`, `passo_enea` |
| R6.5 | Stato sepolta (Sabbie del tempo) | carta | `c` relativa, `merav.stato` |

## 7. Competizione

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R7.1 | Aree Contese risolte una alla volta da nord-est a sud-ovest | Rules p.20 | `chiave_ne`, `_prossima_contesa` |
| R7.2 | Passo 1: carte Competizione coperte, abilità e Meraviglie annunciate in ordine di turno | Rules p.21 | `_p_competizione` |
| R7.3 | Passo 2: rivelazione e negazioni | Rules p.21 | `_p_competizione` |
| R7.4 | Passo 3: risolve Meraviglie, abilità, carte | Rules p.21 | `_p_competizione` |
| R7.5 | Round: perdono prima le fazioni con 1 disco, poi 2, poi 3...; bianchi per primi; arresti a/b/c | Rules p.21 | `_p_round`, `_arresto` |
| R7.6 | Ripetere finché Contesa | Rules p.21 | `_p_competizione` |
| R7.7 | Bottino: Controllo + 3 dischi di una civiltà rimossi → 1 talento e 1 PV (max 1); talenti al Tesoro a fine fase | Rules p.21 | `_p_competizione` |
| R7.8 | Bianchi sopravvissuti rimossi a fine fase | Rules p.20 | `_p_fase_competizione` |
| R7.9 | Traditore all'inizio della fase | carta 45 | `_p_fase_competizione` |

## 8. Resa dei conti

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R8.1 | Dominio dei mari bassi: via i dischi avversari | Rules p.22 | `_p_dominio` |
| R8.2 | PV: 1 per Città e per Meraviglia attiva con un disco nell'area; Minosse e Fenicia | Rules p.22 | `_p_fase_resa` |
| R8.3 | Ordine: più Città prima; parità scelta da chi ha meno PV; poi a caso | Rules p.22 | `_p_riordina` |
| R8.4 | Regola di Enea (condizioni, 16+2/Epoca dischi, area non casa attiva, dischi in Barbari) | Rules p.22 | `passo_enea`, `e_enea`, `_cambia_civilta` |
| R8.5 | Morte improvvisa: turno 2 cifra 2, turno 3 cifra 2 o 3, turno 4 fine | Rules p.23 | `_p_morte_improvvisa`, `_p_fase_resa` |
| R8.6 | Pesca 3 + 1/4 Città + talenti spesi; abilità e Meraviglie all'inizio | Rules p.23 | `passo_pesca` |

## 9. Fine dell'Epoca e della partita

| Id | Regola | Fonte | Codice |
|---|---|---|---|
| R9.1 | Scarto delle mani, rimescolamento con le accantonate | Rules p.23 | `_p_fine_epoca` |
| R9.2 | Tabella di Cambio d'Epoca (15 eventi, 98-101 risolti) | Player Aid | `evento_tabella`, `cambio_epoca` |
| R9.3 | Punti d'Epoca: più Città, più Meraviglie occupate, mari Dominati/3, talenti/3; Tesoro svuotato | Rules p.23 | `_punti_epoca` |
| R9.4 | 5 carte (salvo eventi) e Epoca successiva | Rules p.23 | `_p_fine_epoca` |
| R9.5 | Spareggi: Meraviglie occupate, Città, dischi, aree, pareggio | Rules p.24 | `_classifica_finale` |
| R9.6 | Evento finale facoltativo (carta < 69) | Rules p.24 | `evento_epoca_finale` |

## 10. Abilità delle civiltà
Le dieci abilità del riassunto ufficiale sono in `Effetti.abilita_comp`, `abilita_acquisizione`, `abilita_schieramento`,
`passo_pesca` (Alfabeto) e nel conteggio dei PV (Minosse, Fenicia). Testi italiani in `tools/testi.py` (`abil_*`).

## 11. Scenari del Playbook
Situazioni libere e storiche come da Playbook p.6-9; regole speciali applicate: mappe ridotte, Epoche di inizio e fine,
Barbari iniziali, doppia serie di dischi, niente morte improvvisa, carta 62 tolta, Patria conquistata. Vedi KNOWN_ISSUES per
le regole speciali non ancora presenti (controllo di Roma in Cesare e Pompeo, sfere d'influenza in Antonio e Cleopatra,
adattamenti per il solitario).

## 12. Regole non implementate (dichiarate)
- Regole del solitario con civiltà automatiche (NPC), Playbook p.20-25.
- Scenari nominati: Caduta di Roma I e II, Annibale, Greci e Persiani, Alessandro, Dario III, Dio-re d'Egitto.
- Squadre, una civiltà contro due, creazione di scenari ed esplorazione (Playbook p.4-5, 54-58).
- Orde barbariche facoltative (dischi di un colore non usato): non serve, il motore prende i neri da altre aree.
