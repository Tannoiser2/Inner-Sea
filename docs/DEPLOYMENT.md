# DEPLOYMENT

## Costruire
```
tools/costruisci_web.sh [godot]
```
Esporta con il preset «Web» (Godot 4.7, modello senza thread) in `build/web`, copia la pagina dei telefoni, caratteri,
carte, emblemi, mappa leggera e dati, e numera la versione per non far usare al browser file vecchi.
Pacchetto: `index.pck` circa 18 MB (texture WebP con perdita, mappa degli id senza perdita), `index.wasm` 39 MB.

## Pubblicare (solo su richiesta)
`.github/workflows/pages.yml` costruisce e pubblica su GitHub Pages quando lo si avvia a mano (Actions → Pubblica →
Run workflow) oppure con un commit che contiene `[pubblica]` nel messaggio. Finora **non è stato pubblicato**.

## Ludoteca
- `ludoteca/scheda.json` e `ludoteca/copertina.webp` (dal dorso ufficiale del mazzo Fato) sono pronti: la costruzione
  notturna della ludoteca scopre da sola i repository pubblici con la scheda.
- Per la copertina BGG (gioco 220558) c'è il workflow «Copertina da BGG» del repository della ludoteca.
- ludoteca-digitale.com si pubblica dal repository della ludoteca (Cloudflare), su tua richiesta.

## Prova locale
```
cd build/web && python3 -m http.server 8765
```
poi `http://localhost:8765/index.html` (aggiungere `?rete=locale` per provare i telefoni in altre schede).
