# AI_RESEARCH

## Scelte
- Gioco a informazione nascosta (mani, mazzo) con molti giocatori e lunghi effetti a catena: si è scelta una **ricerca per
  campionamento** («Perfect Information Monte Carlo», determinizzazione) sulle decisioni chiave, con una politica euristica
  rapida per proseguire le simulazioni, invece di un albero completo o di reti neurali, che richiederebbero milioni di
  partite di allenamento.
- La politica rapida rende ogni simulazione economica (alcuni millisecondi), così il livello Normale resta giocabile anche
  nel browser senza thread.

## Limiti noti della determinizzazione
- Può sopravvalutare informazioni che poi non avrà (effetto «strategy fusion»); con 1-4 campioni l'effetto è contenuto.
- L'orizzonte breve non vede bene gli effetti di fine Epoca: la valutazione aggiunge un peso a talenti, Città e Meraviglie.

## Strade per rafforzarla
1. Tarare i pesi di `valuta` con i LOG delle partite (regressione sull'esito finale).
2. Aumentare campioni e orizzonte nel livello Esperto quando il dispositivo è veloce.
3. Modello dell'avversario: stimare le carte probabili nelle mani dalle carte già viste.
