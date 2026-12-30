# AI_STRATEGY

L'IA (`scripts/ai/ia.gd`) decide ogni richiesta del motore con le stesse informazioni di un giocatore: la propria mano, lo
stato pubblico della mappa, le carte scartate. **Non bara**: prima di provare le mosse su una copia della partita
rimescola fra le carte che non può conoscere le mani avversarie e il mazzo, e cambia il seme del generatore casuale
(determinizzazione).

## Livelli
| Livello | Come decide |
|---|---|
| Facile | solo la politica rapida: regole euristiche per ogni tipo di richiesta, con un po' di rumore |
| Normale | politica rapida + simulazione delle decisioni chiave (turno delle carte, negazioni, carte Competizione, Enea): 1 prova per alternativa, orizzonte di 40 decisioni |
| Difficile | 2 prove per alternativa, orizzonte di 90; simula anche le scelte dei bersagli delle carte |
| Esperto | 4 prove per alternativa, orizzonte di 160 |

Le simulazioni proseguono con la politica rapida fino a fine fase (Carte → Resa dei conti, Competizione → Resa dei conti,
Crescita → Competizione) e valutano la posizione.

## Valutazione di una posizione (`valuta`, `forza_civ`)
PV, Città (pesate), Insediamenti (crescita futura), aree e mari occupati, Meraviglie attive, talenti, carte in mano
(valore stimato per carta), pericolo delle aree Contese, confrontati con la civiltà avversaria più forte (si cerca di
frenare chi è in testa).

## Politica rapida (`rapida`)
- **Schieramento**: valore di ogni area (`valore_piazzamento`): fare Insediamenti e Città, difendere aree Contese, mari per
  la crescita, commercio con i vicini, niente sprechi oltre i limiti, aggressione in base al carattere.
- **Ritiro e Reinsediamento**: libera dischi solo se la riserva è scarsa o un'area è persa.
- **Carte**: stima del valore della giocata (`_valore_giocata`) secondo il tipo di carta e il momento; Meraviglie quando il
  costo in dischi è sopportabile.
- **Bersagli**: aree e civiltà che fanno più danno al leader e meno a sé.
- **Perdite**: paga con talenti o carte solo per salvare Città o aree preziose (`_perdita`).
- **Pagamento delle Meraviglie**: prima i dischi meno utili (`_costo_disco`), poi carte di poco valore, poi talenti.

## Caratteri
Equilibrata, Aggressiva (più competizione e carte che tolgono dischi), Prudente (difesa e Città), Mercante (talenti, mari,
Meraviglie), Marinara (mari), Opportunista (colpisce chi è debole o in testa), Imprevedibile (più rumore).

## LOG per l'allenamento
A fine partita si scarica un file JSON con configurazione, seme, tutte le risposte (`storia`), PV turno per turno, cronaca e
classifica: con seme e risposte la partita si rigioca identica e può servire per tarare i pesi della valutazione.
