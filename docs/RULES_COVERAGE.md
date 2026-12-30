# RULES_COVERAGE

Matrice di tracciabilità: regola (codici di [RULES_SPEC.md](RULES_SPEC.md)) → implementazione → verifica.
«Sim» = verificata dalle partite simulate con il controllo degli invarianti a ogni cambio di fase (vedi SIMULATION_REPORT);
«UI» = provata nell'interfaccia vera (schermate); «Web» = provata nella versione per browser.

| Regole | Stato | Verifica |
|---|---|---|
| R1.1-R1.4 mappa, isole, profondi | implementate | mappa degli id costruita e corretta confrontandola con il tabellone (adiacenze dei mari e delle coste sistemate a mano); Sim: invariante «profondi max 1» |
| R1.5-R1.6 pile, Controllo, Conteso, Dominio | implementate | Sim, UI (corone delle Città, aree Contese in competizione) |
| R1.7-R1.12 bianchi, PV ≥ 0, mano 6, mazzo, rivelazioni, regola d'oro | implementate | Sim (invarianti: totali dei dischi, Barbari = 50, carte uniche) |
| R2.1-R2.5 preparazioni | implementate | Sim su 23 scenari (230 partite), UI |
| R3.1-R3.3 impilamento | implementate | Sim |
| R4.1-R4.5 Crescita | implementate | Sim, UI (ritiro, schieramento con aree illuminate) |
| R5.1-R5.9 Carte, Negazione, Investimenti, Eventi, perdita alternativa, Barbari | implementate (103 carte) | Sim (copertura delle carte in CARD_COVERAGE), UI (pagamento della perdita) |
| R6.1-R6.5 Meraviglie | implementate | Sim, UI (pagamento con dischi dalla mappa, talenti, carte) |
| R7.1-R7.9 Competizione e bottino | implementate | Sim, UI (scelta delle carte Competizione) |
| R8.1-R8.6 Resa dei conti, Enea, morte improvvisa, pesca | implementate | Sim (Enea usata dalle IA: compaiono civiltà rinate) |
| R9.1-R9.6 Fine dell'Epoca, tabella, spareggi | implementate | Sim (1000 partite arrivate alla fine dell'Epoca IV), UI (schermata finale) |
| Abilità delle 10 civiltà | implementate | Sim |
| Scenari storici: regole speciali | parziali | vedi KNOWN_ISSUES |
| Solitario: BOT (priorità, categorie, nemici, pace, rivale) | implementato | Sim BOT contro IA, 0 errori |
| La caduta di Roma I (7 versioni) | implementata in parte (vedi KNOWN_ISSUES) | Sim 7 versioni, 0 errori; schermate |
| La caduta di Roma II (I, II, III) | implementata in parte (vedi KNOWN_ISSUES) | Sim 3 versioni, 0 errori |
| Greci e Persiani (solitario, 2 giocatori) | implementato in parte (vedi KNOWN_ISSUES) | Sim, regressione, schermate |
| Alessandro Magno, Dario III (solitario, 2 giocatori) | implementati in parte (vedi KNOWN_ISSUES) | Sim, regressione |
| Il Dio-re d'Egitto (solitario, 3 giocatori) | implementato in parte (vedi KNOWN_ISSUES) | Sim, regressione, schermate |
| Annibale (2 giocatori, solitario con Cartagine o Roma) | implementato in parte (vedi KNOWN_ISSUES) | Sim, regressione, schermate |
| Creazione di scenari, esplorazione | non implementati | KNOWN_ISSUES, NEXT_STEPS |
