# VISUAL_QA

Schermate prese dal gioco vero (Godot con xvfb, OpenGL) e dalla versione web (Chrome senza schermo, WebGL 2), con i test
`tests/schermate.gd` (partita completa a 4: apertura, menu, opzioni, preparazione, tavolo, schieramento, carte, Meraviglie,
scheda della civiltà, carta ingrandita, cronaca, competizione, perdita, pagamento di una Meraviglia, fine partita,
enciclopedia, regolamento) e `tests/schermate2.gd` (tutorial, tavolo, regolamento a una risoluzione data).

| Controllo | Esito |
|---|---|
| 1920×1080 | tutte le schermate leggibili, nessuna sovrapposizione; mano adattata alla larghezza |
| 1024×768 e 1366×1024 (iPad orizzontale) | base 1440×1080: testi grandi, barra delle civiltà che va a capo |
| 820×1180 (tablet verticale) | base 1080 di larghezza: richiesta sopra la mano, mappa più grande da spostare col dito |
| Telefono 430×900 (pagina dei telefoni) | mano, decisioni, mappa con pan e zoom col tocco, cronaca |
| Carte italiane | testo nel riquadro della carta senza resti del testo inglese (riquadro trovato con l'OCR); testo lungo rimpicciolito |
| Glifi | 101 caratteri usati, tutti presenti in Cinzel ed EB Garamond (`tools/controlla_glifi.py`) |
| Testo verticale / lettere in colonna | non riscontrato: etichette con larghezze minime e contenitori che vanno a capo |
| Barre di scorrimento | nessuna nel tavolo; solo le liste lunghe di enciclopedia e regolamento scorrono |

Difetti trovati e corretti durante la verifica: mano che allargava la finestra spostando la mappa; carte stirate in
altezza; resti di testo inglese su alcune carte (es. 74); etichette «Card Draw»/«Growth» rimaste in inglese; caratteri che
non entravano nel pacchetto web; pannello dei telefoni che fermava la partita; tutorial fuori centro; Meraviglie che non
entravano nella mano (ora una tessera apre la scelta).
