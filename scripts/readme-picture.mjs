// Draws the README pictures from a real Dashcam file. The page runs in jsdom, gets moved to a
// moment, and what it shows then is laid out again as SVG. It is not a browser screenshot.
//   node scripts/readme-picture.mjs report.html out-folder [--from ms] [--to ms] [--frames n] [--light]
// Needs jsdom (cd test && npm install). Turn the SVGs into PNG or GIF with rsvg-convert and ffmpeg.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { join } from 'node:path';

const { JSDOM } = createRequire(new URL('../test/package.json', import.meta.url))('jsdom');
const [file, out, ...rest] = process.argv.slice(2);
const option = (name, fallback) => (rest.includes(name) ? Number(rest[rest.indexOf(name) + 1]) : fallback);

const { window } = new JSDOM(readFileSync(file, 'utf8'), { runScripts: 'dangerously', pretendToBeVisual: true });
const $ = (id) => window.document.getElementById(id);
const data = JSON.parse($('data').textContent);
const light = rest.includes('--light');
if (($('theme').textContent === 'Dark') !== light) $('theme').onclick();

const css = [...window.document.querySelectorAll('style')].map((s) => s.textContent).join('');
const theme = Object.fromEntries([...css.match(light ? /:root\{([^}]*)\}/ : /\[data-theme=dark\]\{([^}]*)\}/)[1].matchAll(/--(\w+):([^;]+)/g)].map((m) => [m[1], m[2]]));
const colour = (text) => text.replace(/var\(--(\w+)\)/g, (_, n) => theme[n]);
const timelineCss = colour([...css.matchAll(/#timeline [^{]+\{[^}]*\}/g)].map((m) => m[0]).join(''));
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const MONO = 'DejaVu Sans Mono, Consolas, monospace', SANS = 'Liberation Sans, Arial, sans-serif';
const text = (x, y, s, fill = theme.text, size = 13, more = '') =>
  `<text x="${x}" y="${y}" fill="${fill}" font-size="${size}" font-family="${more.includes('mono') ? MONO : SANS}" ${more.replace('mono', '')} xml:space="preserve">${esc(s)}</text>`;
const wrap = (s, n) => { const lines = []; while (s.length > n) { let cut = s.lastIndexOf(' ', n); if (cut < n / 3) cut = n; lines.push(s.slice(0, cut)); s = s.slice(cut).trimStart(); } return [...lines, s]; };

function seek(t) {
  $('timeline').getBoundingClientRect = () => ({ left: 0, width: 1200 });
  $('timeline').dispatchEvent(new window.MouseEvent('pointerdown', { bubbles: true, clientX: 104 + t / data.length * (1200 - 118) }));
  $('timeline').dispatchEvent(new window.MouseEvent('pointerup', { bubbles: true }));
}

function draw() {
  const [, , , tlH] = $('timeline').getAttribute('viewBox').split(' ').map(Number);
  const top = 52, panelH = 404, H = top + panelH + 14 + tlH + 14, pic = 344 * 16 / 9;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1228" height="${H}" viewBox="0 0 1228 ${H}"><style>${timelineCss}</style><rect width="1228" height="${H}" fill="${theme.bg}"/>`;
  s += text(16, 32, $('game').textContent, theme.text, 17, 'font-weight="700"');
  s += text(300, 32, $('reason').textContent.slice(0, 118), theme.red, 13.5, 'font-weight="600"');
  const panel = (x, w) => `<rect x="${x}" y="${top}" width="${w}" height="${panelH}" rx="8" fill="${theme.panel}" stroke="${theme.line}"/>`;
  // Picture, pressed keys and time.
  s += panel(14, pic) + `<image x="15" y="${top + 1}" width="${pic - 2}" height="342" preserveAspectRatio="xMidYMid slice" href="${$('shot').src}"/>`;
  s += text(pic + 2, top + 380, $('clock').textContent, theme.text, 16, 'mono font-weight="700" text-anchor="end"');
  s += text(pic - 84, top + 380, $('age').textContent, theme.dim, 11.5, 'text-anchor="end"');
  let x = 26;
  for (const k of $('keys').children) {
    if (k.tagName !== 'KBD') { s += text(x, top + 380, k.textContent, theme.dim); continue; }
    const small = k.querySelector('small')?.textContent ?? '', name = k.firstChild.textContent;
    const w = name.length * 8.5 + small.length * 6.6 + (small ? 26 : 20);
    s += `<rect x="${x}" y="${top + 361}" width="${w}" height="27" rx="6" fill="${theme.bg}" stroke="${theme.dim}"/>` + text(x + 10, top + 379, name, theme.text, 13, 'font-weight="700"') + text(x + 14 + name.length * 8.5, top + 379, small, theme.dim, 12.5);
    x += w + 8;
  }
  // Values.
  const vx = 14 + pic + 10, vw = 268;
  s += panel(vx, vw);
  let y = top + 22;
  for (const node of window.document.querySelectorAll('.node')) {
    const list = [...node.querySelectorAll('.row')].filter((r) => !['rotation', 'visible', 'mood', 'speed', 'dash_left', 'safe_for'].includes(r.querySelector('.n').textContent));
    if (y + list.length * 18 + 20 > top + panelH) break;
    s += text(vx + 12, y, node.querySelector('b').textContent, theme.text, 13.5, 'font-weight="700"') + text(vx + 80, y, node.querySelector('.cls').textContent, theme.dim, 12);
    y += 19;
    for (const r of list) {
      const v = r.querySelector('.v').textContent.replace(/ \(\w+\)$/, '');
      if (r.classList.contains('changed')) s += `<rect x="${vx + 128}" y="${y - 12}" width="${v.length * 7.05 + 6}" height="16" rx="3" fill="${theme.hot}"/>`;
      s += text(vx + 12, y, r.querySelector('.n').textContent, theme.dim, 11.7, 'mono') + text(vx + 131, y, v, v === '<freed>' ? theme.red : theme.text, 11.7, 'mono');
      y += 18;
    }
    y += 12;
  }
  // Log.
  const lx = vx + vw + 10, lw = 1214 - lx;
  s += panel(lx, lw);
  const rows = [...$('log').querySelectorAll('button')], blocks = rows.map((b) => {
    const parts = [...b.querySelector('.m').childNodes], own = parts.filter((p) => !p.className?.includes?.('at')).map((p) => p.textContent).join('');
    return { b, lines: wrap(own, 35).map((l) => [l, 0]).concat(parts.filter((p) => p.className === 'at').flatMap((p) => wrap(p.textContent, 35).map((l) => [l, 1]))) };
  });
  y = top + 22;
  for (const { b, lines } of blocks) {
    if (y + lines.length * 16 > top + panelH) break;
    const bad = b.classList.contains('bad'), fade = b.classList.contains('future') ? 'opacity=".38"' : '';
    if (bad) s += `<rect x="${lx + 2}" y="${y - 13}" width="${lw - 4}" height="${lines.length * 16 + 4}" fill="${theme.errbg}" ${fade}/>`;
    if (b.classList.contains('now')) s += `<rect x="${lx + 1}" y="${y - 13}" width="3" height="${lines.length * 16 + 4}" fill="${theme.accent}"/>`;
    s += text(lx + 44, y, b.querySelector('.t').textContent, theme.dim, 11.7, `mono text-anchor="end" ${fade}`);
    for (const [l, dim] of lines) { s += text(lx + 52, y, l, dim ? theme.dim : bad ? theme.red : b.classList.contains('mark') || b.classList.contains('scene') ? theme.violet : theme.text, 11.7, `mono ${fade}`); y += 16; }
    y += 5;
  }
  // Timeline: this is the page's own SVG.
  const ty = top + panelH + 14;
  s += `<rect x="14" y="${ty}" width="1200" height="${tlH}" rx="8" fill="${theme.panel}" stroke="${theme.line}"/>`;
  return s + `<svg id="timeline" x="14" y="${ty}" width="1200" height="${tlH}" viewBox="0 0 1200 ${tlH}">${$('timeline').innerHTML}</svg></svg>`;
}

mkdirSync(out, { recursive: true });
const frames = option('--frames', 1), from = option('--from', 0), to = option('--to', data.length);
for (let i = 0; i < frames; i++) {
  if (frames === 1 && !rest.includes('--from')) { $('jump').onclick(); } else seek(frames === 1 ? from : from + (to - from) * i / (frames - 1));
  writeFileSync(join(out, `frame-${String(i).padStart(3, '0')}.svg`), draw());
}
