// Exporta el texto de un episodio para la narración: node tools/script.js <episodio>
const fs = require('fs'), path = require('path');
const ep = process.argv[2], EP = require(path.join(__dirname, '..', 'episodes', ep + '.js'));
const dir = path.join(__dirname, '..', 'out', ep); fs.mkdirSync(dir, { recursive: true });
fs.writeFileSync(path.join(dir, 'script.json'), JSON.stringify({ id: EP.id, tail: EP.tail || 3, scenes: EP.scenes.map(s => ({ id: s.id, text: s.text, say: Object.entries(EP.say || {}).reduce((t, [k, v]) => t.split(k).join(v), s.text), pad: s.pad || 0 })) }, null, 1));
console.log('script.json', EP.scenes.length, 'escenas,', EP.scenes.reduce((a, s) => a + s.text.split(/\s+/).length, 0), 'palabras');
