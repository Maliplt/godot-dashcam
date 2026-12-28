// Runs the Godot tests, then opens the file they made in jsdom and scrubs through it.
//   GODOT=/path/to/godot node --test        (from this folder, after npm install)
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync, execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { JSDOM, VirtualConsole } from 'jsdom';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const GODOT = process.env.GODOT || 'godot';
let run, html;

function open() {
  const problems = [];
  const virtualConsole = new VirtualConsole();
  virtualConsole.on('jsdomError', (e) => problems.push(e.message));
  virtualConsole.on('error', (e) => problems.push(String(e)));
  const dom = new JSDOM(html, { runScripts: 'dangerously', pretendToBeVisual: true, virtualConsole });
  const { window } = dom;
  const $ = (id) => window.document.getElementById(id);
  const press = (key, more = {}) => window.document.body.dispatchEvent(new window.KeyboardEvent('keydown', { key, bubbles: true, cancelable: true, ...more }));
  const data = JSON.parse($('data').textContent);
  // Click on the timeline at a moment, the way a mouse would.
  const seek = (t) => {
    const width = 1200, left = 104, pad = 14;
    $('timeline').getBoundingClientRect = () => ({ left: 0, width });
    const e = new window.MouseEvent('pointerdown', { bubbles: true, clientX: left + t / data.length * (width - left - pad) });
    $('timeline').dispatchEvent(e);
    $('timeline').dispatchEvent(new window.MouseEvent('pointerup', { bubbles: true }));
  };
  const value = (node, prop) => {
    const box = [...window.document.querySelectorAll('.node')].find((n) => n.querySelector('b').textContent === node);
    return [...box.querySelectorAll('.row')].find((r) => r.querySelector('.n').textContent === prop).querySelector('.v').textContent;
  };
  return { window, $, press, seek, data, value, problems };
}

before(() => {
  spawnSync(GODOT, ['--headless', '--import', '--path', ROOT], { encoding: 'utf8', timeout: 120_000 });
  // A Windows home folder with a space in it, to see that it is taken out of the paths too.
  const env = process.platform === 'win32' ? process.env : { ...process.env, USERPROFILE: 'C:\\Users\\Zeynep Su' };
  run = spawnSync(GODOT, ['--headless', '--path', ROOT, 'res://test/test_main.tscn'], { env, encoding: 'utf8', timeout: 120_000, maxBuffer: 1 << 26 });
  if (run.error) throw new Error(`Can't start Godot (${GODOT}). Set the variable GODOT to the 4.5+ editor. ${run.error.message}`);
  const path = /^DASHCAM_FILE=(.+?)\r?$/m.exec(run.stdout)?.[1];
  assert.ok(path, run.stdout + run.stderr);
  html = readFileSync(path, 'utf8');
});

test('the tests inside Godot pass', () => {
  const bad = run.stdout.split(/\r?\n/).filter((l) => l.startsWith('NOT OK'));
  assert.deepEqual(bad, []);
  assert.match(run.stdout, /^\d+ passed, 0 failed/m);
  assert.equal(run.status, 0);
});

test('viewer_template.gd is up to date', () => {
  execFileSync(process.execPath, [fileURLToPath(new URL('../scripts/build-viewer.mjs', import.meta.url)), '--check']);
});

test('the page runs without errors and asks for nothing from the network', () => {
  const { problems, window } = open();
  assert.deepEqual(problems, []);
  assert.match(html, /default-src 'none'/);
  const urls = [...html.matchAll(/(?:src|href)\s*=\s*["']?(\w+:[^"'\s>]+)/g)].map((m) => m[1]);
  assert.deepEqual(urls, []);
  for (const e of window.document.querySelectorAll('[src],[href]')) assert.match(e.getAttribute('src') || e.getAttribute('href'), /^data:image\/jpeg;base64,/);
});

// jsdom has no layout, so this only guards the rule: the row with the panels has to be as high
// as they are, or the timeline is drawn on top of them.
test('the panels make room for themselves', () => {
  assert.match(html, /\nmain\{[^}]*flex:1 0 auto/);
});

test('scrubbing moves picture, keys, values and log together', () => {
  const { $, seek, data, value } = open();
  const second = data.log.find((l) => l.m === 'second half').t;
  const happened = (text) => ![...$('log').children].find((l) => l.textContent.includes(text)).classList.contains('future');

  seek(second - 250);
  const red = $('shot').src;
  assert.equal(red, 'data:image/jpeg;base64,' + data.shots[0][1]);
  assert.match($('keys').textContent, /^A/);
  assert.equal(value('Işık kapısı', 'hp'), '5');
  assert.equal(value('Işık kapısı', 'position:x'), '0');
  assert.equal(value('Işık kapısı', 'friend'), 'Friend (Node2D)');
  assert.equal(value('Işık kapısı', 'steam_id'), '76561198000000123');
  assert.equal(value('Işık kapısı', 'scale:y'), '');
  assert.ok(happened('first half') && !happened('second half'));

  seek(second + 250);
  assert.notEqual($('shot').src, red);
  assert.ok(happened('second half'));
  assert.equal(value('Işık kapısı', 'hp'), '2');
  assert.equal(value('Işık kapısı', 'scale:y'), '1');
  assert.equal(value('Işık kapısı', 'position:x'), '12.5');
  assert.equal(value('Işık kapısı', 'bad_number'), 'inf');
  assert.match(value('Işık kapısı', 'big'), /100 items/);

  seek(data.length);
  assert.equal(value('Işık kapısı', 'friend'), '<freed>');
  assert.equal($('clock').textContent, '0.0 s');
});

test('text from the game stays text', () => {
  const { window, $, value, seek, data } = open();
  assert.equal(window.pwned, undefined);
  assert.equal(window.document.querySelectorAll('img').length, 1);
  assert.equal(window.document.querySelectorAll('.log b, .log script').length, 0);
  const log = $('log').textContent;
  assert.ok(log.includes('nasty: </script><script>window.pwned = 1</script> & "quotes" \\'));
  assert.ok(log.includes('red ışık 🎮'));
  assert.ok(log.includes('boss <b>spawned</b>'));
  assert.ok(log.includes('/*DASHCAM_DATA*/'));
  assert.ok(log.includes('again and again  (40 times)'));
  if (process.platform !== 'win32') {
    assert.ok(log.includes('profile: ~\\AppData\\save.dat and ~/AppData'));
    assert.ok(!html.includes('Zeynep'));
  }
  seek(data.length);
  assert.equal(value('Işık kapısı', 'title'), '</script><img src=x onerror=alert(1)>');
});

test('errors are red on the timeline, with a backtrace, and E jumps to them', () => {
  const { $, press, data } = open();
  const script = data.log.filter((l) => l.k === 'script');
  assert.ok(script.length >= 1);
  assert.match(script[0].bt[0], /^fail \(res:\/\/test\/dummy\.gd:\d+\)$/);
  assert.ok($('timeline').querySelectorAll('.err').length >= 2);
  press('Home');
  assert.ok($('log').querySelectorAll('.bad.future').length >= 2);
  press('e');
  assert.match($('log').querySelector('.now').textContent, /an engine style error/);
  press('e');
  assert.match($('log').querySelector('.now').textContent, /previously freed.*at fail \(res:\/\/test\/dummy\.gd/);
});

test('keyboard and play', async () => {
  const { window, $, press, data } = open();
  const now = () => Number($('timeline').getAttribute('aria-valuenow'));
  press('Home');
  assert.equal(now(), 0);
  press('ArrowRight'); press('ArrowRight');
  assert.ok(data.samples.t.includes(now()));
  const a = now();
  press('ArrowRight', { shiftKey: true });
  assert.equal(now(), Math.min(data.length, a + 1000));
  press('End');
  assert.equal(now(), data.length);
  press('Home');
  press(' ');
  assert.equal($('play').textContent, 'Pause');
  // a busy machine draws few frames, so give it time
  for (let i = 0; i < 100 && now() <= 50; i++) await new Promise((r) => setTimeout(r, 50));
  assert.ok(now() > 50, String(now()));
  press(' ');
  const stopped = now();
  await new Promise((r) => setTimeout(r, 60));
  assert.equal(now(), stopped);
  window.close();
});

test('the scene tree follows too', () => {
  const { window, $, press, data } = open();
  $('tab-tree').onclick();
  press('End');
  const after = $('tree').textContent;
  assert.match(after, /Işık kapısı/);
  press('Home');
  assert.notEqual($('tree').textContent, after);
  assert.ok(data.trees.length >= 2);
  window.close();
});
