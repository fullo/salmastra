// Testi del sito. Raccontano solo il primo bioma: boss, biomi successivi, armi nascoste e finale si scoprono giocando.
const MOSSE = ["Corre", "Rotola a sfera", "Spara correndo", "Alza la lanterna"];
const TAPPE = [
  ["La Salina dei Relitti", "Dune di sale, navi in secca e, sotto, le vecchie miniere."],
  ["Il porto arenato", "Saline a terrazze, canali asciutti e gru ferme da secoli."],
  ["La flotta nella tempesta", "Velieri arenati, ponti di catene e bufere che cambiano verso."],
  ["Il faro", "Chi c'è lassù lo scopre chi ci arriva."],
];
const ARMI = [
  { id: "rosa", nome: "Rosa di schegge", testo: "Schegge dritte e veloci. All'inizio una sola, poi un ventaglio." },
  { id: "dischi", nome: "Dischi rimbalzanti", testo: "Rimbalzano su pareti, soffitti e pavimento finché non colpiscono qualcuno." },
  { id: "torcia", nome: "Torcia", testo: "Un raggio di luce continuo, che si usa insieme all'arma in mano. È in pezzi, nascosta fra i relitti: va ricomposta." },
];
const SCHERMATE = [
  ["salina", "Le dune del vento"], ["stiva", "Sul ponte marcio di un relitto"], ["miniera", "Nelle miniere di sale, con la Torcia"],
  ["dune", "Un teschio enorme fra le navi"], ["porto", "Il porto arenato"], ["carrello", "I canali asciutti, sul carrello delle saline"],
  ["fondale", "Sotto le gru del porto"], ["bufera", "La flotta arenata"], ["catene", "Il ponte di catene, fra i velieri"],
];
const FILMATI = [
  ["approdo", "I primi passi sulle dune della Salina"], ["tempesta", "La tempesta di sabbia arriva all'improvviso"],
  ["porto", "Sul carrello delle saline, nel porto arenato"], ["flotta", "Di catena in catena, fra i velieri della flotta"],
];
const SISTEMI = [
  { id: "macos", nome: "Mac", serve: "macOS 11 o successivo, solo Apple Silicon (M1 o successivo)",
    note: "Il gioco non è registrato presso Apple: la prima volta macOS lo blocca. I passi per aprirlo sono in readme.txt, dentro lo zip." },
  { id: "windows", nome: "Windows", serve: "Windows 10 o successivo a 64 bit, OpenGL 3.3",
    note: "Estrai lo zip prima di avviare. Se compare «PC protetto da Windows», scegli «Ulteriori informazioni» e poi «Esegui comunque»." },
  { id: "linux", nome: "Linux", serve: "64 bit, glibc 2.28 o successiva, OpenGL 3.3", note: "Estrai lo zip e avvia il gioco dalla cartella." },
  { id: "android", nome: "Android", serve: "Android 7 o successivo, arm64, in prova",
    note: "Apri il file sul telefono e, se richiesto, consenti l'installazione da questa fonte." },
];
const COMANDI = [["", "Tastiera", "Joypad"], ["Correre", "A, D", "levetta"], ["Mirare", "W, S", "levetta"], ["Saltare, due volte", "Spazio", "A"], ["Sparare", "J", "X"], ["Rotolare a sfera", "K", "B"],
  ["Posare una mina", "S + J", "giù + X"], ["Mira ferma", "L", "dorsale destro"], ["Cambiare arma", "Q", "dorsale sinistro"], ["Torcia, tenere premuto", "I", "grilletto sinistro"], ["Lampo del faro", "E", "Y"], ["Pausa", "Esc", "Start"]];
const DIRE = {
  scaricaPer: "Scarica per", versione: "Versione", manca: "non ancora nella versione",
  visore: "Schermata ingrandita", prima: "Precedente", dopo: "Successiva", chiudi: "Chiudi", media: "",
};
