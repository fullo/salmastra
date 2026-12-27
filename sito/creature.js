// Scritto da tools/prepara_sito.py: storie da scripts/schede/bestiario.gd; SPRITE = [larghezza, altezza, fotogrammi, al secondo]
const CREATURE = [
  {"id": "scarabeo", "nome": "Scarabeo di sale", "storia": "I minatori lo tenevano in tasca come portafortuna. Poi il mare se ne andò e lui, che mangia sale, ebbe un intero fondale da finire. Non ha più smesso di crescere."},
  {"id": "falena", "nome": "Falena lanterna", "storia": "Quando il faro si spense, le falene si divisero la sua luce. Era fatta per riempire l'orizzonte: per farcela stare sono dovute crescere."},
  {"id": "cannoniere", "nome": "Cristallo cannoniere", "storia": "Cresce dove una nave è affondata coi cannoni carichi. Il sale ha imparato a sparare al posto loro."},
  {"id": "verme", "nome": "Verme delle dune", "storia": "Scavava il fondale quando era fango, ed era lungo un dito. La sabbia pesa di più: per spostarla si è dovuto allungare, un'onda dopo l'altra."},
  {"id": "rondine", "nome": "Rondine di polvere", "storia": "Ogni autunno questi uccelli cercano ancora il mare. Sono fatti della polvere che ne è rimasta."},
  {"id": "corazza", "nome": "Corazza vuota", "storia": "L'armatura di un guardiano del porto. Dentro non c'è più nessuno, ma il turno non è mai finito."},
  {"id": "tessitore", "nome": "Tessitore", "storia": "Riparava le reti dei pescatori in cambio di avanzi. Sparite le reti, fila il sale: un filo più pesante, che vuole zampe più grandi."},
  {"id": "velaio", "nome": "Velaio", "storia": "Abita sotto un brandello di vela maestra. Più il vento è forte, più si crede ancora una nave."}
];
const SPRITE = {"nives-corsa": [66, 60, 12, 18], "nives-corsa_spara": [98, 60, 12, 18], "nives-rotola": [42, 38, 8, 16], "nives-vittoria": [96, 74, 9, 9], "scarabeo": [38, 25, 6, 10], "falena": [35, 34, 6, 12], "cannoniere": [40, 40, 4, 6], "verme": [94, 80, 5, 6], "rondine": [15, 14, 6, 12], "corazza": [58, 62, 8, 6], "tessitore": [28, 35, 4, 6], "velaio": [47, 45, 6, 10]};
