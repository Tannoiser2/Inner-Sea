# CHANGELOG

## 0.6 (30-31 dicembre 2026)
- Greci e Persiani (solitario e 2 giocatori): mappa orientale estesa, Epoche II-III con almeno tre turni, Svalutazione
  della moneta al cambio d'Epoca, Persiani divisi in due fazioni (terra e mare) con coabitazione, cooperazione, limiti in
  competizione, rinforzi al posto delle invasioni, eliminazione per l'Oro, priorità di piazzamento dei BOT persiani,
  Fanteria spartana sul tavolo, Accademia di Atene, Strategos e Triremi custoditi, bonus finali e metà della somma persiana.
- Alessandro Magno e Dario III (solitario e 2 giocatori): mappa orientale ridotta, proroga dei turni con carta pari,
  98 dischi greci, Impero greco (+1 talento e 2 Pronti), primo turno persiano, supremazia navale, saccheggio dell'Oro greco
  con carta dispari, carte custodite gratuite o obbligate, valentia militare greca, finali dei due scenari.
- Il Dio-re d'Egitto (solitario e 3 giocatori): Città-stato tributarie come alleato senza turno (rinforzi, catena,
  dominio dei mari), Grande Piramide costruita, Gran Sacerdotessa e Architetto con il disco sopra, Oro egizio a ogni
  conteggio e a fine Epoca, Ittiti e Popoli del mare con basi e preferenze, rientro con 12 dischi, finali dello scenario.
- Annibale (2 giocatori e solitario con Cartagine o con Roma): marcia di Annibale, Fase degli Stati minori con la Macedonia
  BOT senza PV e la rivolta di Siracusa, Siracusa cliente di Roma, proroga dei turni, vittorie immediate per Roma e Cartagine.
- Motore: le condizioni di vittoria degli scenari (anche la Patria conquistata, prima mai controllata) si verificano
  dopo ogni fase; turni minimi d'Epoca, proroga, cambio d'Epoca stabilito, carte in mano/sul tavolo/custodite, dischi,
  Pronti e talenti iniziali per civiltà, alleati senza turno, civiltà senza PV, nemici fissi dei BOT.
- Test: `tests/regressione.gd` gioca ogni scenario con i tipi di posto previsti.

## 0.5 (30 dicembre 2026)
- Scenario storico La caduta di Roma I in sette versioni (4 giocatori; 3 giocatori Impero contro Invasori e Invasore
  contro Imperiali, con metà della somma; 2 giocatori Invasori contro Imperiali, Occidente e Persia contro Oriente e
  Visigoti, Roma contro i Visigoti, Bisanzio contro la Persia): crescita minima 8 per gli invasori, saccheggio dell'Oro
  anche per gli invasori guidati da giocatori, spareggio a favore di chi Controlla Roma (o Troia).
- Colori del Playbook per le fazioni della Caduta di Roma; posti dello stesso giocatore senza sipario.
- Fine partita: punteggi di tutte le squadre, vincitore indicato per giocatore, grafico con i punti finali, finestra che
  sta nello schermo anche su iPad. Titolo lungo dello scenario a capo nella preparazione.

## 0.4 (30 dicembre 2026)
- Posti BOT: civiltà automatiche secondo le regole del solitario del Playbook (priorità di piazzamento, categorie delle
  carte, negazioni simulate, nemici, offerte di pace e dichiarazioni di guerra, rivale primario, pool 6 bianchi/4 neri).
- Scenario La caduta di Roma II nelle tre versioni (I Difesa dell'Impero, II Occidente, III Oriente): ordine fisso,
  carte iniziali, niente Meraviglie, Oro romano protetto e saccheggiabile, primo disco perso sul segnapunti, invasori con 12
  dischi pronti e ingresso forzato, mezzo punto alle nuove Città, +5 PV per Roma e Troia, fine alla Competizione del
  quarto turno, risultato a squadre, nomi propri (Visigoti, Persiani, Impero d'Occidente/Oriente), posti precompilati.
- Correzioni: invarianti dei dischi con il segnapunti degli Imperi; invasori senza Patria nel calcolo del rivale.

## 0.3 (30 dicembre 2026)
- Interfaccia completa: apertura, menu, preparazione con il menu dei posti (Umano, Telefono/online, IA con forza e
  carattere, Nessuno), tavolo con mappa illuminata, carte come comandi, decisioni per ogni tipo di richiesta, sipario per il
  gioco a più mani, cronaca, Meraviglie, schede delle civiltà, fine partita con grafico dei PV, replay continuo, LOG.
- Regolamento illustrato in italiano e inglese, enciclopedia con ricerca, tutorial guidato.
- Audio generato (musica modale ed effetti) con volumi separati.
- Versione web: telefoni con QR code, ospiti con il gioco completo, schermo leggero per TV, stanza Firebase con la regola
  comune, build e workflow di pubblicazione manuale.
- Carte italiane ripulite con OCR; etichette di categoria tradotte.
- Interfaccia adattiva: 16:9, 4:3 (iPad), verticale.
- Motore: memoria liberata nelle simulazioni (riferimento circolare), copie dell'IA senza cronaca, civiltà prenotate dai
  posti rispettate nella scelta, classifica della Patria conquistata corretta.

## 0.2
- Motore completo del gioco base, 103 carte Fato, 7 Meraviglie, 10 civiltà, scenari base e del Playbook, IA e simulatore.

## 0.1
- Estrazione degli asset dal modulo TTS, mappa delle 108 aree e adiacenze, database delle carte in italiano.
