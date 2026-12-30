# FIREBASE_SETUP

Progetto condiviso della ludoteca `flammerouge-f8669`, Realtime Database europe-west1, accesso anonimo.
Inner Sea usa la **regola comune** (`$game`) del file `firebase/database.rules.json` del repository della ludoteca, senza
sezioni proprie: nessuna modifica alla console è stata fatta, come scelto all'inizio.

## Percorsi usati
| Percorso | Chi scrive | Contenuto |
|---|---|---|
| `innersea/rooms/<CODICE>/host`, `created`, `status` | chi ospita | stanza |
| `innersea/rooms/<CODICE>/game` | chi ospita | `{n, t: [pezzi da 15000 caratteri]}`: stato del motore senza cronaca e pila, più la vista per i telefoni |
| `innersea/rooms/<CODICE>/seats/<uid>` | telefono o ospite | `{uid, name}` |
| `innersea/rooms/<CODICE>/acts/<push>` | telefono o ospite | `{s: uid, k: "r", v: "{\"id\": N, \"v\": ...}"}` |
| `innersea/salvataggi/<uid>` | ognuno il suo | (previsto per i salvataggi remoti) |

Le stanze più vecchie di 30 giorni vengono cancellate ogni notte dalla pulizia della ludoteca.

## Limite noto
Con la regola comune la stanza è leggibile da chiunque abbia fatto l'accesso anonimo e conosca il codice: le mani dei
giocatori ai telefoni sono nascoste dall'interfaccia, **non dal database**. Per mani davvero segrete serve una sezione
propria sul modello «arena» (mani in nodi leggibili solo dal proprietario e dall'host), da aggiungere alle regole con il tuo
permesso.

## Prove senza Firebase
`index.html?rete=locale` e `telefono.html?rete=locale` collegano schede dello stesso browser (BroadcastChannel).
`index.html?rete=locale&prova=telefono` apre subito una partita con un posto al telefono e due IA (usata dai test).
