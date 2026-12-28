// Copies viewer/viewer.html into addons/dashcam/viewer_template.gd. An exported game does not
// contain .html files unless the project asks for it, but it always contains its scripts.
//   node scripts/build-viewer.mjs           write
//   node scripts/build-viewer.mjs --check   exit 1 when the copy is out of date
import { readFileSync, writeFileSync } from 'node:fs';

const from = new URL('../viewer/viewer.html', import.meta.url);
const to = new URL('../addons/dashcam/viewer_template.gd', import.meta.url);
const html = readFileSync(from, 'utf8').replace(/\r\n/g, '\n');
if (html.includes('"""')) throw new Error('viewer.html must not contain three double quotes in a row');
const gd = 'extends RefCounted\n## Generated from viewer/viewer.html by scripts/build-viewer.mjs. Edit that file instead.\n\n'
  + `const HTML := r"""${html}"""\n`;

if (process.argv.includes('--check')) {
  if (readFileSync(to, 'utf8').replace(/\r\n/g, '\n') !== gd) {
    console.error('viewer_template.gd is out of date. Run: node scripts/build-viewer.mjs');
    process.exit(1);
  }
} else {
  writeFileSync(to, gd);
}
