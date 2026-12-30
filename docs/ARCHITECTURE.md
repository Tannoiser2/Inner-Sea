# ARCHITECTURE

## Strati
```
scripts/core   motore indipendente dall'interfaccia (nessun nodo, nessuna grafica)
  dati.gd       mappa, carte, civiltà, preparazioni (data/mappa.json, data/carte.json)
  scenari.gd    scenari del regolamento e del Playbook
  motore.gd     stato serializzabile + pila di procedure + decisioni
  effetti.gd    103 carte Fato, 7 Meraviglie, abilità delle civiltà, eventi d'Epoca
scripts/ai      IA (ia.gd) e simulatore senza grafica (simulatore.gd)
scripts/net     ponte verso la pagina web (rete.gd ↔ web/js/ponte.js ↔ Firebase)
scripts/ui      schermate Godot: main, avvio, menu, preparazione, tavolo, fine, enciclopedia, regolamento, tutorial
web/            shell HTML, pagina dei telefoni e schermo leggero per TV, collegamento Firebase
tests/          simula.gd (serie di partite), copertura.gd (carte), schermate.gd (foto dell'interfaccia vera)
tools/          estrazione degli asset dal modulo TTS, mappa, carte vuote (OCR), testi, controllo glifi, build web
```

## Motore
- Lo stato `st` è un `Dictionary` JSON: civiltà, aree, dischi bianchi, cilindri, Meraviglie, mazzo, scarti, registro,
  cronologia delle risposte (`storia`), statistiche. `salva()`/`carica()` lo copiano; il seme e lo stato del generatore
  casuale sono nello stato, quindi una partita si rigioca identica (replay).
- Le regole sono procedure riprendibili sulla pila `st.pila` (frame `{p, pc, v, r}`): `avanza()` esegue finché serve una
  decisione. Ogni decisione è `st.attesa = {chi, tipo, opz, k, msg, arg, extra, id}`; `rispondi(valore, id)` la valida
  (`valida`) e riprende. Tipi: `opzione`, `area`, `carta`, `carte`, `perdita`, `paga_merav`, `numero`.
- `invarianti()` controlla a ogni cambio di fase: totali dei dischi, niente negativi, profondi, aree bloccate, Barbari = 50,
  carte uniche.

## Interfaccia
- `Tavolo` legge solo lo stato e risponde con `Motore.rispondi`; le decisioni diventano mappa illuminata (shader con la
  mappa degli id `aree.png`), carte cliccabili, pulsanti e contatori. Le IA giocano nel `_process` con un ritmo regolabile.
- Le carte italiane sono immagini originali ripulite (`tools/carte_vuote.py`, OCR per trovare il riquadro) con testo
  disegnato da `CartaUI` in Cinzel ed EB Garamond. In inglese si usano le immagini originali.
- Testi: `tools/testi.py` genera `data/localization/testi.csv` (it/en) e i tipi degli argomenti; `Testi.frase` compone
  richieste e registro.

## Rete
- Chi ospita apre una stanza `innersea/rooms/<CODICE>` (regola comune della ludoteca), pubblica lo stato del motore
  (senza registro e pila) più una «vista» per i telefoni, in pezzi da 15000 caratteri (`game`).
- Telefoni e ospiti entrano in `seats/<uid>` e mandano le mosse in `acts` (`k: "r"`, `v: {id, v}`). L'host applica solo
  risposte del posto giusto e della decisione corrente.
- `?rete=locale` usa `BroadcastChannel` fra schede dello stesso browser per le prove.
