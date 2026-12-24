// Rifinitura in LibreSprite, chiamata da tools/rifinisci_ase.sh: su ogni fotogramma del disegno aperto toglie i pixel
// rimasti soli fuori dalla figura e chiude i forellini di un pixel dentro, col colore che li circonda.
var file = "@ASE@";
var disegno = app.open(file).sprite;
var pc = app.pixelColor;
var tolti = 0, chiusi = 0;
var livello = disegno.layer(0);
for (var f = 0; f < @N@; f++) {
	var im = livello.cel(f).image;
	var w = im.width, h = im.height;
	var pieno = function (x, y) { return x >= 0 && y >= 0 && x < w && y < h && pc.rgbaA(im.getPixel(x, y)) > 127; };
	var da_fare = [];
	for (var y = 0; y < h; y++) for (var x = 0; x < w; x++) {
		var lati = [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]].filter(function (p) { return pieno(p[0], p[1]); });
		if (pieno(x, y)) {
			var angoli = [[x - 1, y - 1], [x + 1, y - 1], [x - 1, y + 1], [x + 1, y + 1]].filter(function (p) { return pieno(p[0], p[1]); });
			if (lati.length === 0 && angoli.length < 2) { da_fare.push([x, y, 0]); tolti++; }
		} else if (lati.length === 4) {
			da_fare.push([x, y, im.getPixel(x - 1, y)]);
			chiusi++;
		}
	}
	da_fare.forEach(function (p) { im.putPixel(p[0], p[1], p[2]); });
}
disegno.commit();
disegno.saveAs(file, false);
console.log("rifiniti: tolti " + tolti + ", chiusi " + chiusi);
