# LOCALIZATION

Lingua principale italiano, seconda lingua inglese. Si cambia da Opzioni (anche a partita in corso dal menu principale).

## Dove stanno i testi
| Cosa | File | Note |
|---|---|---|
| Interfaccia, richieste del motore, cronaca, abilità, scenari, tutorial | `tools/testi.py` → `data/localization/testi.csv` (481 chiavi it/en) e `tipi.json` | rigenerare con `python3 tools/testi.py` |
| Carte Fato (103) e Meraviglie (7): nome e testo | `data/carte.json` (`nome`/`testo` italiani, `nome_en`/`testo_en` originali) | generato da `tools/carte_db.py` |
| Nomi delle 108 aree | `data/mappa.json` (`nome`, `nome_en`) | |
| Regolamento | `data/regolamento/it.txt`, `en.txt` | formato: `# Capitolo {id}`, `## Paragrafo`, `[img ...]`, `[carta N]` |
| Pagina dei telefoni | `web/js/telefono.js` (dizionario `T`) | segue la lingua dello schermo che ospita |

## Glossario
| Inglese | Italiano |
|---|---|
| Epoch | Epoca |
| Growth / Card / Competition / Reckoning Phase | Fase di Crescita / delle carte / di Competizione / Resa dei conti |
| Retirement, Acquisition, Resettlement, Deployment | Ritiro, Acquisizione, Reinsediamento, Schieramento |
| Sea Domination, Victory Tally, Turn Order Reset, Aeneas, Sudden Death, Draw | Dominio dei mari, Punti vittoria, Ordine di turno, Passo di Enea, Morte improvvisa, Pesca |
| Camp / Settlement / City | Accampamento / Insediamento / Città |
| Occupy / Control / Contested / Dominate | Occupare / Controllare / Conteso / Dominare |
| Ready box, supply, Treasury, Loot | Pronti, riserva, Tesoro, Bottino |
| Talent | talento |
| Fate card, Wonder | carta Fato, Meraviglia |
| Negation, Competition, Investment, Event, Great Person | Negazione, Competizione, Investimento, Evento, Grande personaggio |
| Shuffle / Set aside / Remove / Discard when empty | Rimescola / Accantonala / Rimuovila / Scartala quando non ha più dischi |
| Alternate Loss | Perdita alternativa |
| Barbarians | Barbari |
| Change of Epoch Table | Tabella di Cambio d'Epoca |
| Conquered Homeland | Patria conquistata |
| NPC | civiltà automatica |

Civiltà: Roma, Cartagine, Celtiberia, Gallia, Mauretania, Micene, Troia, Fenicia, Minosse, Egitto.
Meraviglie: Grandi Giardini, Grande Tempio, Grande Biblioteca, Grande Faro, Grande Piramide, Mausoleo, Scala verso Dio.

## Carte italiane
Le carte sono le immagini originali del modulo ripulite dalle scritte inglesi (`tools/carte_vuote.py`: il riquadro del testo
si trova con l'OCR, poi inpainting) con titolo e testo italiani disegnati in Cinzel ed EB Garamond, che si rimpiccioliscono
per stare nel riquadro. Le etichette di categoria delle carte 25, 90 e 91 sono ridisegnate in italiano.

## Glifi
`python3 tools/controlla_glifi.py` controlla che ogni carattere usato (script, testi, carte, mappa, regolamento, telefoni)
esista in tutti i caratteri: ultimo controllo, 101 caratteri, nessuno mancante. Nell'interfaccia non ci sono emoji né simboli
Unicode speciali.
