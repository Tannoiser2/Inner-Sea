# KNOWN_ISSUES

## Regole e contenuti
- **Solitario con civiltà automatiche (NPC)** del Playbook (p.20-25) non ancora implementato: oggi il solitario si gioca
  contro le IA, che seguono le regole normali.
- **Scenari nominati** del Playbook non ancora presenti: Caduta di Roma I e II, Annibale, Greci e Persiani, Alessandro,
  Dario III, Dio-re d'Egitto. Mancano anche squadre, «uno contro due», creazione di scenari ed esplorazione.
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
