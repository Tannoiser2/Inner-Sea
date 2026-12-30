# Ancient Civilizations of the Inner Sea — versione digitale

Versione digitale non ufficiale per la Ludoteca Digitale di *Ancient Civilizations of the Inner Sea*
(GMT Games, 2019, di Christopher Vorder Bruegge e Mark McLaughlin), in Godot 4.7, per browser, tablet, telefoni e TV.

- Da 2 a 6 civiltà fra le dieci del gioco, tutte le 103 carte Fato e le 7 Meraviglie in italiano sulla grafica originale.
- Scenari del regolamento base e situazioni libere e storiche del Playbook.
- IA con quattro livelli e sette caratteri, che non bara; partite di sole IA da guardare.
- Telefoni con QR code e TV, ospiti con il gioco completo, schermo leggero per i televisori più vecchi.
- Regolamento illustrato, enciclopedia, tutorial guidato, replay continuo, LOG della partita.

## Avvio
- Nell'editor: aprire il progetto con Godot 4.7 e premere Avvia.
- Web: `tools/costruisci_web.sh`, poi servire `build/web` (vedi [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)).
- Prove: `godot --headless --path . -s tests/simula.gd -- partite=100 livello=normale scenario=base_4`.

## Documentazione
[Stato del progetto](docs/PROJECT_STATUS.md) ·
[Inventario degli asset](docs/ASSET_INVENTORY.md) ·
[Specifica delle regole](docs/RULES_SPEC.md) ·
[Copertura delle regole](docs/RULES_COVERAGE.md) ·
[Copertura delle carte](docs/CARD_COVERAGE.md) ·
[Localizzazione](docs/LOCALIZATION.md) ·
[Direzione artistica](docs/ART_DIRECTION.md) ·
[Architettura](docs/ARCHITECTURE.md) ·
[Strategia dell'IA](docs/AI_STRATEGY.md) ·
[Ricerca sull'IA](docs/AI_RESEARCH.md) ·
[Simulazioni](docs/SIMULATION_REPORT.md) ·
[Firebase](docs/FIREBASE_SETUP.md) ·
[Test](docs/TEST_REPORT.md) ·
[Controllo visivo](docs/VISUAL_QA.md) ·
[Pubblicazione](docs/DEPLOYMENT.md) ·
[Novità](docs/CHANGELOG.md) ·
[Problemi noti](docs/KNOWN_ISSUES.md) ·
[Prossimi passi](docs/NEXT_STEPS.md)

## Diritti
Gioco, illustrazioni e testi originali sono di GMT Games e degli autori; questa versione è un progetto privato di
appassionati senza scopo di lucro. Caratteri Cinzel ed EB Garamond con licenza SIL OFL. Audio generato dal codice.
