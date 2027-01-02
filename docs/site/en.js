// Testi in inglese. Stesse regole di it.js: solo il primo bioma. I nomi sono quelli di assets/lingue/en.po.
const MOSSE = ["Run", "Roll into a ball", "Shoot on the run", "Raise the lantern"];
const TAPPE = [
  ["The Salina of Wrecks", "Salt dunes, stranded ships and, underneath, the old mines."],
  ["The Stranded Harbor", "Terraced salt pans, dry canals and cranes that stopped centuries ago."],
  ["The Fleet in the Storm", "Stranded sailing ships, bridges of chains and gales that change direction."],
  ["The lighthouse", "Who is up there? Reach it and find out."],
];
const ARMI = [
  { id: "rosa", nome: "Shard Spread", testo: "Fast shards that fly straight. Just one at first, then a whole fan." },
  { id: "dischi", nome: "Bouncing Discs", testo: "They bounce off walls, ceilings and floors until they hit somebody." },
  { id: "torcia", nome: "Torch", testo: "A steady beam of light you use along with the weapon in hand. It lies in pieces among the wrecks, waiting to be rebuilt." },
];
const SCHERMATE = [
  ["salina", "Down the dune as the storm rolls in"], ["stiva", "On the rotten deck of a wreck"], ["miniera", "In the salt mines, with the Torch"],
  ["dune", "A huge skull among the ships"], ["porto", "The Stranded Harbor"], ["carrello", "Along the dry canals on the salt cart"],
  ["fondale", "Under the harbor cranes"], ["bufera", "The stranded fleet"], ["catene", "The bridge of chains, among the sailing ships"],
];
const FILMATI = [
  ["approdo", "First steps on the dunes of the Salina"], ["tempesta", "The sandstorm hits without warning"],
  ["porto", "On the salt cart, in the Stranded Harbor"], ["flotta", "From chain to chain, among the ships of the fleet"],
];
const SISTEMI = [
  { id: "macos", nome: "Mac", serve: "macOS 11 or later, Apple silicon only (M1 or later)",
    note: "The game is not registered with Apple, so macOS blocks it the first time. The steps to open it are in readme.txt, inside the zip." },
  { id: "windows", nome: "Windows", serve: "64-bit Windows 10 or later, OpenGL 3.3",
    note: "Extract the zip before you start. If “Windows protected your PC” appears, choose “More info”, then “Run anyway”." },
  { id: "linux", nome: "Linux", serve: "64-bit, glibc 2.28 or later, OpenGL 3.3", note: "Extract the zip and start the game from its folder." },
  { id: "android", nome: "Android", serve: "Android 7 or later, arm64, experimental",
    note: "Open the file on your phone and, if asked, allow installation from this source." },
];
const COMANDI = [["", "Keyboard", "Gamepad"], ["Run", "A, D", "stick"], ["Aim", "W, S", "stick"], ["Jump, twice", "Space", "A"], ["Shoot", "J", "X"], ["Roll into a ball", "K", "B"],
  ["Drop a mine", "S + J", "down + X"], ["Hold aim", "L", "right bumper"], ["Switch weapon", "Q", "left bumper"], ["Torch, hold", "I", "left trigger"], ["Lighthouse Flash", "E", "Y"], ["Pause", "Esc", "Start"]];
const DIRE = {
  scaricaPer: "Download for", versione: "Version", manca: "not yet in version",
  visore: "Enlarged screenshot", prima: "Previous", dopo: "Next", chiudi: "Close", media: "en/",
};
