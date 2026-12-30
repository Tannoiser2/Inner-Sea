# TEST_REPORT

Tutti i test elencati qui sono stati eseguiti davvero durante il lavoro (30 dicembre 2026), sul server di lavoro con
Godot 4.7 stable.

## Controllo degli script
`godot --headless --check-only` su ogni script di `scripts/`: nessun errore.

## Partite simulate (motore + IA, controllo degli invarianti a ogni cambio di fase)
| Prova | Partite | Errori | Mosse illegali |
|---|---|---|---|
| Tutti i 23 scenari, IA facile, 10 partite ciascuno | 230 | 0 | 0 |
| Base a 4, IA facile | 1000 | 0 | 0 |
| Base a 4, torneo Facile/Normale/Difficile/Esperto | 24 | 0 | 0 |
| Base a 4, IA normale | 100 | 0 | 0 |
| Base a 6, Normale contro Facile | 30 | 0 | 0 |
| Copertura delle carte | 78 | 0 | 0 |

## Interfaccia (Godot vero, xvfb)
- `tests/schermate.gd`: una partita intera a 4 con un posto umano guidato da una IA attraverso l'interfaccia (decisioni
  applicate con `Tavolo._applica`), fino alla schermata finale; 17 schermate controllate.
- `tests/schermate2.gd` a 1920×1080, 1024×768, 1366×1024, 820×1180: menu, preparazione, tutorial, tavolo, regolamento.

## Versione web (Chrome senza schermo, WebGL 2 software)
- Esportazione completa con `tools/costruisci_web.sh`; il gioco si carica, menu e finestre funzionano.
- Stanza con `?rete=locale`: host con un posto al telefono e due IA, pagina del telefono che entra, sceglie la civiltà e
  gioca le sue decisioni per un minuto (si arriva al turno 2 della Fase delle carte); lo schermo comune non mostra mani.
- Ospite con il gioco completo (`index.html?ospite=CODICE`): entra, riceve il posto, sceglie la civiltà e vede la sua mano.
- Firebase vero non è stato provato da qui: il codice di rete è lo
  stesso della ludoteca (Castle Combo) con la radice `innersea`.

## Glifi
`python3 tools/controlla_glifi.py`: 101 caratteri, nessuno mancante.
