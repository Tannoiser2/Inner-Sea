# KNOWN_ISSUES

## Regole e contenuti
- **BOT del solitario**: implementate priorità di piazzamento, categorie delle carte, nemici, pace/guerra e rivale primario.
  Semplificazioni dichiarate: le scelte di Enea e delle carte a bersaglio sono prese simulando l'effetto e tenendo la
  migliore secondo le priorità; il «50% di non negare» usa il generatore della partita.
- **La caduta di Roma II**: non ancora applicate la restrizione di metà mappa sulle carte di rimozione, i dettagli di
  negazione/scarto forzato per gli Imperi, lo spareggio degli Eventi e le regole facoltative 9.x.
- **La caduta di Roma I**: non ancora applicati gli Unni (regola 8, Enea per chi è ultimo), lo spareggio degli Eventi a
  favore degli invasori, il divieto di carte di piazzamento/rimozione contro l'Impero lontano (6d), lo spareggio fra squadre
  e le regole facoltative 10.x.
- **Greci e Persiani / Alessandro / Dario III**: l'eliminazione per l'Oro si controlla alla fine di ogni fase (non a ogni
  disco); il furto di Strategos e Triremi da parte di un avversario non li manda sul tavolo; il Capitano dei Persiani del
  mare non sceglie per forza i Persiani di terra; le priorità di carte Competizione dei Greci BOT in Dario III seguono la
  simulazione generale del BOT; le perdite non sono pagate con carte e talenti dell'altra fazione persiana.
- **Dio-re d'Egitto**: le perdite delle Città-stato tributarie non si pagano con carte e talenti egizi; se un BOT pesca
  Gran Sacerdotessa o Architetto non li passa all'Egitto; l'Enea degli Invasori scatta solo senza dischi sulla mappa
  (non con «meno dischi e meno PV»); varianti multigiocatore con Fenicia e Micene non presenti. Con l'IA Facile l'Egitto
  vince spesso: il bilanciamento contro i BOT non è stato confrontato con le partite di prova del Playbook.
- **Annibale**: con il disco bianco la Macedonia è limitata nel piazzamento, ma non ancora nel numero di carte dannose
  per Roma né nella sostituzione dei dischi romani con Barbari; Roma non può pagare per salvare i dischi di Siracusa;
  le basi dei BOT romano e cartaginese e le regole storiche facoltative (Consoli, Mura di Roma, Eventi alternativi,
  Carthago delenda est) non sono applicate.
- **Assenti**: creazione di scenari ed esplorazione (Playbook p.54-60), varianti multigiocatore del Dio-re,
  «uno contro due».

- **Cesare e Pompeo**: non ancora applicati il passaggio delle abilità di Roma a chi la Controlla, la carta in più a chi
  Controlla Roma e i 5/10 PV per il Controllo di Roma.
- **Antonio e Cleopatra**: non ancora applicate le sfere d'influenza della preparazione.
- **Seconda guerra punica**: l'opzione delle Meraviglie iniziali non è disponibile.
- L'evento finale facoltativo esiste nel motore ma non ha ancora un interruttore nella preparazione.

## Online
- Con la **regola comune** di Firebase le mani dei giocatori ai telefoni sono nascoste dall'interfaccia ma leggibili da chi
  legge direttamente il database conoscendo il codice della stanza (vedi FIREBASE_SETUP).
- La stanza pubblica lo stato dopo ogni decisione: con 6 civiltà al massimo circa 8 KB di stato più la vista per i telefoni (misurato su una partita intera a 6).
- I salvataggi remoti (`innersea/salvataggi`) non sono ancora usati: la partita si salva nel browser (localStorage) o nel
  file utente dell'app.

## Interfaccia
- Il tabellone ha i nomi stampati in inglese (è l'immagine originale): i nomi italiani compaiono nei suggerimenti,
  negli elenchi e, se attivati da Opzioni, sopra la mappa.
- Le plance delle civiltà mostrate nella scheda della civiltà sono le immagini originali in inglese, con accanto il testo
  italiano delle abilità.
- Sui televisori senza WebGL 2 il gioco completo non parte: si usa lo schermo leggero (`telefono.html?tv=1`), che mostra
  mappa, civiltà e cronaca di una stanza aperta da un altro dispositivo.
- La copertina della ludoteca viene dal dorso ufficiale del mazzo Fato: per quella di BGG si può avviare il workflow
  «Copertina da BGG» della ludoteca (gioco 220558).

## IA
- I livelli Difficile ed Esperto pensano a lungo nelle decisioni chiave (fino ad alcuni secondi nel browser senza thread).
- Nelle partite fra IA facili la Gallia vince un po' più spesso della media (31% su 1000 partite a 4).
- Nelle partite a 6 il livello Normale non batte ancora il Facile (11 vittorie su 30, vedi SIMULATION_REPORT): la
  simulazione va tarata per le partite affollate.
- Fra le IA normali la Gallia vince il 45% delle partite a 4: va controllato se l'IA sfrutta troppo poco le altre civiltà.
