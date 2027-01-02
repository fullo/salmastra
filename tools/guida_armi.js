// Disegni della guida alle armi: fotografa ogni scheda di docs/gameplay/armi/schema.html in docs/gameplay/armi/<arma>.png.
const { chromium } = require('playwright');
const cartella = require('path').resolve(__dirname, '../docs/gameplay/armi');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1000, height: 900 }, deviceScaleFactor: 1.5 });
  p.on('pageerror', e => { console.error(e.message); process.exitCode = 1; });
  await p.goto('file://' + cartella + '/schema.html');
  for (const a of await p.$$('article')) await a.screenshot({ path: `${cartella}/${await a.getAttribute('id')}.png` });
  await b.close();
})();
