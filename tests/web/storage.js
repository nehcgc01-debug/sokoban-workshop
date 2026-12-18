// Read the same user:// mirror as this build. Pass a prefix after the output
// directory to test an older export with its own storage namespace.
const fs = require('fs');
const path = require('path');
const mirror = fs.readFileSync(path.join(__dirname, '../../web_mirror.gd'), 'utf8');
const prefix = process.argv[4] || mirror.match(/^const PREFIX\s*=\s*"([^"]+)"/m)?.[1];
if (!prefix) throw new Error('Cannot find the Web storage prefix in web_mirror.gd');

function readUserFile(page, filename) {
  return page.evaluate(key => localStorage.getItem(key), prefix + 'user://' + filename);
}

module.exports = { readUserFile };
