# ASSET_INVENTORY

Sorgente: modulo Tabletop Simulator ufficiale (Workshop 2752678566) nella cartella `LUDOTECA/Inner Sea` del disco SABRENT,
copiato e scompattato in una cartella di lavoro; **gli originali non sono stati toccati**.

| Materiale del modulo | Uso nel progetto | Tool |
|---|---|---|
| 2 fogli di carte Fato 5000×4200 (55 + 48) | `assets/cards/fate/001-103.webp` (500×700) | `tools/estrai_asset.py` |
| Foglio delle Meraviglie | `assets/cards/wonder/001-007.webp` (orizzontali) | idem |
| Dorsi Fato e Meraviglie | `assets/cards/dorso_*.webp`, `ludoteca/copertina.webp` | idem |
| Tabellone 8800×3400 | `assets/boards/mappa.webp` 4400×1700; originale ridotto in `sorgenti/mappa_hd.webp` (fuori dal pacchetto) | idem |
| Mappa degli id delle 108 aree | `assets/boards/aree.png` 2200×850 (canale rosso = indice dell'area, senza perdita) | `tools/mappa/*.py` |
| Plance delle civiltà (10) | `assets/civs/<civiltà>.webp` | `estrai_asset.py` |
| Emblemi delle civiltà | `assets/civs/emblema_<civiltà>.png` (dalla mappa) | `tools/emblemi.py` |
| Adesivi dei blocchi delle Meraviglie | `assets/tokens/blocco_*.webp` | `estrai_asset.py` |
| Carte ripulite per il testo italiano | `assets/cards/vuote/f001-f103.webp`, `m001-m007.webp` | `tools/carte_vuote.py` (OCR + inpainting) |
| PDF: Rules of Play, Playbook, Player Aid (2) | letti per regole, scenari, tabella d'Epoca e testi delle carte | `pdftotext`, rasterizzazione |
| Modelli 3D (cilindri), asset bundle Unity | non usati (gioco 2D) | |

Caratteri: Cinzel ed EB Garamond (OFL) da @fontsource. Audio: generato dal codice, nessun file esterno.
Dati: `data/mappa.json` (aree, nomi it/en, tipi, case, isole, adiacenze: 278 coppie), `data/carte.json` (103 Fato + 7
Meraviglie con testi it/en, tipi, legende, riquadro del testo).
