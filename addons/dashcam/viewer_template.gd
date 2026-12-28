extends RefCounted
## Generated from viewer/viewer.html by scripts/build-viewer.mjs. Edit that file instead.

const HTML := r"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
<title>Dashcam</title>
<style>
:root{color-scheme:light;--bg:#eef0f3;--panel:#fff;--line:#d5d9e0;--text:#1b2028;--dim:#626c7a;--accent:#0b6bcb;--red:#cf2233;--amber:#9a6200;--green:#1c7c45;--violet:#7a3fc4;--hot:#fff1c2;--errbg:#fdebed;--film:#15181d;--bar:#4a8fdc}
:root[data-theme=dark]{color-scheme:dark;--bg:#101318;--panel:#191d24;--line:#2c323c;--text:#e6e9ee;--dim:#97a1b0;--accent:#6ab0ff;--red:#ff6272;--amber:#f0b14a;--green:#5fd08e;--violet:#c39bff;--hot:#4a3c12;--errbg:#3a1b21;--film:#07090c;--bar:#3f78b8}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--text);font:14px/1.45 system-ui,"Segoe UI",sans-serif;min-height:100vh;display:flex;flex-direction:column;gap:10px;padding:12px 14px}
button,select,input{font:inherit;color:inherit;background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:4px 10px}
button{cursor:pointer}button:hover{border-color:var(--accent)}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
header{display:flex;flex-wrap:wrap;gap:6px 14px;align-items:baseline}
h1{font-size:17px;margin:0}h2{font-size:12px;font-weight:600;margin:0;color:var(--dim)}
#reason{color:var(--dim);overflow-wrap:anywhere;flex:1 1 300px}
#reason.bad{color:var(--red);font-weight:600}
.panel{background:var(--panel);border:1px solid var(--line);border-radius:8px;min-width:0}
main{display:grid;grid-template-columns:minmax(320px,5fr) minmax(250px,3fr) minmax(280px,4fr);gap:10px;flex:1 0 auto}
main>.panel{display:flex;flex-direction:column;overflow:hidden;height:max(430px,calc(100vh - 390px))}
#screen{background:var(--film);flex:1;min-height:0;display:flex;align-items:center;justify-content:center;container-type:size;overflow:hidden}
#pic{position:relative;flex:none;aspect-ratio:var(--ar,1.7778);width:min(100cqw,100cqh*var(--ar,1.7778))}
#pic img{display:block;width:100%;height:100%}
#nopic{color:#aab3c0;padding:24px;text-align:center;max-width:380px}
#mouse{position:absolute;width:18px;height:18px;margin:-9px 0 0 -9px;border:2px solid #fff;border-radius:50%;box-shadow:0 0 0 2px #000a;pointer-events:none}
#mouse.down{background:#ffd34dcc}
#under{display:flex;gap:10px;align-items:center;min-height:50px;padding:8px 10px;border-top:1px solid var(--line)}
#keys{flex:1;display:flex;flex-wrap:wrap;gap:6px;align-items:center}
#clock{font:600 17px ui-monospace,Consolas,monospace;white-space:nowrap}
#age{color:var(--dim);font-size:12px;text-align:right}
kbd{font:600 13px system-ui,sans-serif;border:1px solid var(--line);border-bottom-width:3px;border-radius:6px;padding:2px 9px;background:var(--bg)}
kbd small{font-weight:400;color:var(--dim);margin-left:5px}
.none{color:var(--dim)}
.head{display:flex;gap:8px;align-items:center;padding:7px 10px;border-bottom:1px solid var(--line)}
.head input{flex:1;min-width:60px;padding:2px 8px}
[role=tab]{border:0;background:none;padding:2px 6px;color:var(--dim)}
[role=tab][aria-selected=true]{color:var(--text);font-weight:600;box-shadow:0 2px 0 var(--accent);border-radius:0}
.scroll{overflow:auto;flex:1;min-height:0}
.node{padding:7px 10px;border-bottom:1px solid var(--line)}
.node b{overflow-wrap:anywhere}.node .cls{color:var(--dim);font-size:12px;margin-left:6px}
.node.gone{opacity:.45}
.row{display:grid;grid-template-columns:minmax(80px,1fr) minmax(90px,1.3fr) 74px;gap:8px;align-items:center;font:12.5px/1.5 ui-monospace,Consolas,monospace;border-radius:3px;padding:0 3px}
.row span{overflow-wrap:anywhere}.row .n{color:var(--dim)}
.row.changed .v{background:var(--hot)}
.row svg{width:74px;height:15px;display:block}
.tree{font:12.5px/1.55 ui-monospace,Consolas,monospace;padding:6px 10px;white-space:nowrap}
.tree .c{color:var(--dim)}.tree .new{background:var(--hot)}
.log{font:12.5px/1.5 ui-monospace,Consolas,monospace}
.log button{display:grid;grid-template-columns:58px 1fr;gap:8px;width:100%;text-align:left;border:0;border-left:3px solid transparent;border-radius:0;padding:2px 8px 2px 6px;background:none;font:inherit}
.log button.future{opacity:.38}
.log button.now{border-left-color:var(--accent);background:var(--bg)}
.log .t{color:var(--dim);text-align:right}
.log .m{white-space:pre-wrap;overflow-wrap:anywhere}
.log .warn .m{color:var(--amber)}.log .mark .m,.log .scene .m{color:var(--violet)}
.log .bad{background:var(--errbg)}.log .bad .m{color:var(--red);font-weight:600}
.log .at{display:block;color:var(--dim);font-weight:400}
.log .x{color:var(--dim);font-weight:400}
#transport{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:8px 10px}
#play{min-width:74px;font-weight:600}
#jump{color:var(--red);border-color:currentColor;font-weight:600}
#help{color:var(--dim);font-size:12.5px;margin-left:auto}
#timeline{display:block;width:100%;cursor:ew-resize;touch-action:none;user-select:none;-webkit-user-select:none}
#timeline text{font:11px system-ui,"Segoe UI",sans-serif;fill:var(--dim)}
#timeline .film{fill:var(--film)}
#timeline .lane{stroke:var(--line);stroke-width:1}
#timeline .fps{fill:var(--bar);opacity:.35}
#timeline .key{fill:var(--bar)}
#timeline .err{stroke:var(--red);stroke-width:2}
#timeline .errflag{fill:var(--red)}
#timeline .markline{stroke:var(--violet);stroke-width:1;stroke-dasharray:3 3}
#timeline text.marktext{fill:var(--violet)}
#timeline text.errtext{fill:var(--red);font-weight:600}
#timeline .logtick{fill:var(--dim)}#timeline .logtick.warn{fill:var(--amber)}
#timeline .head-line{stroke:var(--text);stroke-width:2}
#timeline .head-grip{fill:var(--text)}
details{padding:7px 12px}summary{cursor:pointer;color:var(--dim)}
dl{display:grid;grid-template-columns:max-content 1fr;gap:2px 16px;margin:8px 0 2px}dt{color:var(--dim)}dd{margin:0;overflow-wrap:anywhere}
@media(max-width:980px){main{grid-template-columns:1fr}main>.panel{height:360px}#help{margin-left:0}}
</style>
</head>
<body>
<header>
  <h1 id="game"></h1>
  <span id="reason"></span>
  <span class="none" id="when"></span>
  <button id="theme" type="button">Dark</button>
</header>
<main>
  <section class="panel" aria-label="Picture and input">
    <div id="screen">
      <div id="pic"><img id="shot" alt="The game at this moment"><i id="mouse" hidden></i></div>
      <div id="nopic" hidden></div>
    </div>
    <div id="under"><div id="keys" aria-label="Pressed now"></div><span id="age"></span><span id="clock"></span></div>
  </section>
  <section class="panel">
    <div class="head" role="tablist">
      <button role="tab" type="button" id="tab-values" aria-controls="values" aria-selected="true">Values</button>
      <button role="tab" type="button" id="tab-tree" aria-controls="tree" aria-selected="false">Scene tree</button>
    </div>
    <div class="scroll" id="values" role="tabpanel" aria-labelledby="tab-values"></div>
    <div class="scroll tree" id="tree" role="tabpanel" aria-labelledby="tab-tree" hidden></div>
  </section>
  <section class="panel">
    <div class="head"><h2>Log</h2><input id="filter" type="search" placeholder="Filter" aria-label="Filter the log"></div>
    <div class="scroll log" id="log"></div>
  </section>
</main>
<section class="panel" aria-label="Timeline">
  <div id="transport">
    <button id="play" type="button">Play</button>
    <select id="speed" aria-label="Speed"><option value="0.25">0.25x</option><option value="0.5">0.5x</option><option value="1" selected>1x</option><option value="2">2x</option></select>
    <button id="jump" type="button" hidden></button>
    <span id="stats" class="none"></span>
    <span id="help">Drag the timeline. Arrow keys step, Shift + arrow 1 s, Space plays, E next error.</span>
  </div>
  <svg id="timeline" role="slider" tabindex="0" aria-label="Moment" aria-valuemin="0"></svg>
</section>
<section class="panel"><details><summary id="sysline">System</summary><dl id="info"></dl></details></section>
<script type="application/json" id="data">/*DASHCAM_DATA*/</script>
<script>
(function () {
  'use strict';
  // Everything from the game is set with textContent or setAttribute. No innerHTML here, please.
  var D = JSON.parse(document.getElementById('data').textContent);
  var $ = function (id) { return document.getElementById(id); };
  var NS = 'http://www.w3.org/2000/svg';
  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    return e;
  }
  function svg(tag, attrs, parent, text) {
    var e = document.createElementNS(NS, tag);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (text !== undefined) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }
  // Last entry with time <= t, or -1.
  function at(times, t) {
    var lo = 0, hi = times.length;
    while (lo < hi) { var mid = (lo + hi) >> 1; if (times[mid] <= t) lo = mid + 1; else hi = mid; }
    return lo - 1;
  }
  function first(x) { return x[0]; }
  var LEN = D.length, S = D.samples, now = 0;
  function rel(t) { var s = (LEN - t) / 1000; return s < 0.05 ? '0.0 s' : '\u2212' + s.toFixed(1) + ' s'; }
  function isBad(k) { return k === 'script' || k === 'error' || k === 'shader'; }

  // ---- one list for the log panel: log lines, marks and scene changes; repeats folded
  var lines = [];
  D.log.forEach(function (e) {
    var last = lines[lines.length - 1];
    if (last && last.k === e.k && last.m === e.m && last.at === e.at) { last.times.push(e.t); return; }
    lines.push({ t: e.t, times: [e.t], k: e.k, m: e.m, at: e.at, bt: e.bt });
  });
  D.marks.forEach(function (m) { lines.push({ t: m[0], times: [m[0]], k: 'mark', m: '\u25c6 ' + m[1] }); });
  D.scenes.forEach(function (s) { lines.push({ t: s[0], times: [s[0]], k: 'scene', m: 'Scene: ' + (s[1] || '(none)') }); });
  lines.forEach(function (l, i) { l.i = l.k === 'scene' ? -1 : i; });
  lines.sort(function (a, b) { return a.t - b.t || a.i - b.i; });
  lines.forEach(function (l, i) { l.i = i; });
  var errors = lines.filter(function (l) { return isBad(l.k); });

  // ---- header
  document.title = (D.info.Game || 'Game') + ' - Dashcam';
  $('game').textContent = D.info.Game || 'Game';
  $('reason').textContent = D.reason;
  if (errors.length) $('reason').classList.toggle('bad', /error/i.test(D.reason));
  $('when').textContent = D.savedAt;
  $('sysline').textContent = 'System: ' + ['Build', 'Godot', 'System', 'Graphics'].map(function (k) { return D.info[k]; }).filter(Boolean).join(', ');
  Object.keys(D.info).concat(['Dashcam']).forEach(function (k) {
    $('info').appendChild(el('dt', '', k));
    $('info').appendChild(el('dd', '', k === 'Dashcam' ? D.dashcam : D.info[k]));
  });

  // ---- theme
  var root = document.documentElement;
  var dark = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)').matches : false;
  function theme() { root.setAttribute('data-theme', dark ? 'dark' : 'light'); $('theme').textContent = dark ? 'Light' : 'Dark'; }
  $('theme').onclick = function () { dark = !dark; theme(); };
  theme();

  // ---- picture
  var shotTimes = D.shots.map(first), shotShown = -2;
  if (!D.shots.length) {
    $('pic').hidden = true; $('pic').style.display = 'none'; $('nopic').hidden = false;
    $('nopic').textContent = D.picturesOn ? 'No picture was taken in this time.' : 'No pictures: they are switched off in the project settings, or the game ran without a window.';
  }
  function uri(i) { return 'data:image/jpeg;base64,' + D.shots[i][1]; }
  function showPicture(t, s) {
    if (!D.shots.length) return;
    var i = Math.max(0, at(shotTimes, t));
    if (i !== shotShown) { $('shot').src = uri(i); $('pic').style.setProperty('--ar', D.shots[i][2] / D.shots[i][3]); shotShown = i; }
    // Pictures come less often than values, so say when this one is older than the rest.
    var age = Math.round((t - shotTimes[i]) / 100) / 10;
    $('age').textContent = age >= 0.1 ? 'picture ' + age.toFixed(1) + ' s older' : age <= -0.1 ? 'picture ' + (-age).toFixed(1) + ' s newer' : '';
    var m = s < 0 ? [-1, -1] : S.mouse[s], on = m[0] >= 0 && m[0] <= 1 && m[1] >= 0 && m[1] <= 1;
    $('mouse').hidden = !on;
    if (on) { $('mouse').style.left = m[0] * 100 + '%'; $('mouse').style.top = m[1] * 100 + '%'; }
  }

  // ---- input: turn press and release into bars, once
  var bars = [], open = Object.create(null);
  D.held.forEach(function (h) { open[h[0]] = { id: h[0], label: h[1], act: h[2], a: 0, b: LEN }; });
  D.inputs.forEach(function (e) {
    var id = e[1], o = open[id];
    if (e[3]) { open[id] = { id: id, label: e[2], act: e[4], a: e[0], b: LEN }; }
    else if (o) { o.b = Math.max(e[0], o.a); bars.push(o); delete open[id]; }
  });
  Object.keys(open).forEach(function (id) { bars.push(open[id]); });
  bars.sort(function (a, b) { return a.a - b.a; });
  // Actions that some key stands for are shown with that key. The rest came from code, a bot or a touch button.
  var keyed = Object.create(null);
  bars.forEach(function (b) { if (b.act) b.act.split(', ').forEach(function (a) { keyed[a] = 1; }); });
  function showKeys(t, s) {
    var box = $('keys'), seen = {};
    box.textContent = '';
    bars.forEach(function (b) {
      // A tap shorter than a blink still shows for 150 ms.
      if (b.a > t || Math.max(b.b, b.a + 150) < t || seen[b.id] || (b.b < t && b.b - b.a > 150)) return;
      seen[b.id] = 1;
      var k = el('kbd', '', b.label);
      if (b.act) k.appendChild(el('small', '', b.act));
      box.appendChild(k);
    });
    if (s >= 0) S.actions[s].forEach(function (a) {
      if (!keyed[a]) { var k = el('kbd', '', a); k.appendChild(el('small', '', 'action')); box.appendChild(k); }
    });
    if (!box.firstChild) box.appendChild(el('span', 'none', 'Nothing pressed'));
    $('mouse').classList.toggle('down', !!seen.m1);
  }

  // ---- values
  var rows = [];
  D.tracks.forEach(function (tr) {
    var box = el('div', 'node'), h = el('div');
    var parts = tr.path.split('/');
    h.appendChild(el('b', '', parts[parts.length - 1])); h.appendChild(el('span', 'cls', tr.cls)); h.title = tr.path;
    box.appendChild(h);
    var list = tr.props.map(function (p) {
      var row = el('div', 'row'), v = el('span', 'v'), times = p[1].map(first);
      row.appendChild(el('span', 'n', p[0])); row.appendChild(v);
      row.appendChild(spark(p[1], tr));
      box.appendChild(row);
      return { row: row, v: v, times: times, vals: p[1] };
    });
    $('values').appendChild(box);
    rows.push({ box: box, tr: tr, list: list });
  });
  if (!rows.length) $('values').appendChild(el('p', 'none', 'No nodes were recorded. Add nodes to the group "dashcam", or call Dashcam.watch(node, ["hp"]).')).style.padding = '0 10px';
  function spark(changes, tr) {
    var nums = changes.filter(function (c) { return typeof c[1] === 'number'; });
    var box = document.createElementNS(NS, 'svg');
    if (nums.length < 2 || nums.length !== changes.length) return box;
    var lo = Infinity, hi = -Infinity, n = Math.max(1, S.t.length - 1), end = tr.to < 0 ? n : tr.to;
    nums.forEach(function (c) { lo = Math.min(lo, c[1]); hi = Math.max(hi, c[1]); });
    var X = function (i) { return (i / n * 72 + 1).toFixed(1); }, Y = function (v) { return (13 - (v - lo) / (hi - lo || 1) * 11).toFixed(1); };
    var d = '';
    nums.forEach(function (c, i) { d += (i ? 'H' + X(c[0]) + 'V' : 'M' + X(c[0]) + ' ') + Y(c[1]); });
    box.setAttribute('viewBox', '0 0 74 15');
    svg('path', { d: d + 'H' + X(end), fill: 'none', stroke: 'var(--bar)', 'stroke-width': 1.4 }, box);
    return box;
  }
  function show(v) { return v === true ? 'true' : v === false ? 'false' : String(v); }
  function showValues(s) {
    rows.forEach(function (r) {
      var gone = s < r.tr.from || (r.tr.to >= 0 && s > r.tr.to);
      r.box.classList.toggle('gone', gone);
      r.list.forEach(function (p) {
        var i = at(p.times, s);
        var text = i < 0 ? '' : show(p.vals[i][1]);
        if (p.v.textContent !== text) p.v.textContent = text;
        p.row.classList.toggle('changed', !gone && i > 0 && p.times[i] === s);
      });
    });
  }

  // ---- scene tree
  var treeTimes = D.trees.map(first), treeShown = -2;
  function keysOf(list) {
    var stack = [];
    return list.map(function (r) {
      stack.length = r[0]; stack.push(r[1]);
      return stack.join('/');
    });
  }
  function showTree(t) {
    if ($('tree').hidden) return;
    var i = D.trees.length ? Math.max(0, at(treeTimes, t)) : -1;
    if (i === treeShown) return;
    treeShown = i;
    var box = $('tree'), before = null;
    box.textContent = '';
    if (i < 0) { box.appendChild(el('span', 'none', 'The scene tree was not recorded.')); return; }
    if (i > 0) { before = {}; keysOf(D.trees[i - 1][1]).forEach(function (k) { before[k] = 1; }); }
    var keys = keysOf(D.trees[i][1]);
    D.trees[i][1].forEach(function (r, n) {
      var line = el('div'), name = el('span', before && !before[keys[n]] ? 'new' : '', r[1]);
      line.style.paddingLeft = r[0] * 14 + 'px';
      line.appendChild(name);
      line.appendChild(el('span', 'c', ' ' + r[2] + (r[3] ? ' \u00b7 ' + r[3] : '')));
      box.appendChild(line);
      if (r[4]) { var more = el('div', 'c', '\u2026 ' + r[4] + ' more'); more.style.paddingLeft = (r[0] + 1) * 14 + 'px'; box.appendChild(more); }
    });
  }
  function tab(which) {
    ['values', 'tree'].forEach(function (id) {
      $(id).hidden = id !== which;
      $('tab-' + id).setAttribute('aria-selected', String(id === which));
    });
    showTree(now);
  }
  $('tab-values').onclick = function () { tab('values'); };
  $('tab-tree').onclick = function () { tab('tree'); };

  // ---- log
  var lineTimes = lines.map(function (l) { return l.t; });
  lines.forEach(function (l) {
    var b = el('button', 'future ' + (isBad(l.k) ? 'bad' : l.k)), m = el('span', 'm', l.m);
    b.type = 'button';
    b.appendChild(el('span', 't', rel(l.t).replace(' s', ''))); b.appendChild(m);
    if (l.times.length > 1) m.appendChild(el('span', 'x', '  (' + l.times.length + ' times)'));
    var trace = l.bt && l.bt.length ? l.bt : l.at && l.k !== 'print' ? [l.at] : [];
    trace.forEach(function (f, i) { m.appendChild(el('span', 'at', (i ? 'called by ' : 'at ') + f)); });
    b.onclick = function () { stop(); go(l.t, l); };
    $('log').appendChild(b); l.b = b;
  });
  if (D.dropped) $('log').insertBefore(el('div', 'none', D.dropped + ' lines were left out: too many at once.'), $('log').firstChild);
  var logShown = -1;
  function showLog(t, line) {
    // Many lines can share a millisecond. When one was picked, it is the current one.
    var n = line ? line.i : at(lineTimes, t), i;
    if (n === logShown) return;
    for (i = Math.min(n, logShown) + 1; i <= Math.max(n, logShown); i++) lines[i].b.classList.toggle('future', i > n);
    if (logShown >= 0) lines[logShown].b.classList.remove('now');
    logShown = n;
    if (n < 0) return;
    lines[n].b.classList.add('now');
    var box = $('log'), b = lines[n].b;
    box.scrollTop = b.offsetTop - box.offsetTop - box.clientHeight * 0.6;
  }
  $('filter').oninput = function () {
    var q = this.value.toLowerCase();
    lines.forEach(function (l) { l.b.style.display = (l.m + ' ' + (l.at || '')).toLowerCase().indexOf(q) < 0 ? 'none' : ''; });
  };

  // ---- timeline
  var T = $('timeline'), PAD = 14, LEFT = 104, W = 1200, headG;
  function x(t) { return LEFT + t / LEN * (W - LEFT - PAD); }
  function short(s, n) { return s.length > n ? s.slice(0, n - 1) + '\u2026' : s; }
  function draw() {
    W = Math.max(480, T.getBoundingClientRect().width || 1200);
    T.textContent = '';
    var y = 20, i;
    var under = svg('g', {}, T);
    // axis
    var stepS = [1, 2, 5, 10, 30, 60].filter(function (s) { return s * 1000 / LEN * (W - LEFT) > 55; })[0] || 60;
    for (var s = 0; s * 1000 <= LEN; s += stepS) svg('text', { x: x(LEN - s * 1000), y: 13, 'text-anchor': s ? 'middle' : 'end' }, T, s ? '\u2212' + s + ' s' : 'saved');
    // film
    if (D.shots.length) {
      var h = 54, wPic = 96, n = Math.max(1, Math.floor((W - LEFT - PAD) / wPic));
      wPic = (W - LEFT - PAD) / n;
      svg('text', { x: 10, y: y + h / 2 + 4 }, T, 'Picture');
      svg('rect', { x: LEFT, y: y, width: W - LEFT - PAD, height: h, 'class': 'film' }, T);
      for (i = 0; i < n; i++) {
        var j = at(shotTimes, (i + 0.5) / n * LEN);
        if (j >= 0) svg('image', { x: LEFT + i * wPic + 1, y: y + 2, width: wPic - 2, height: h - 4, preserveAspectRatio: 'xMidYMid slice', href: uri(j) }, T);
      }
      y += h + 8;
    }
    // frame time: the longest frame of each sample. Tall means slow.
    if (S.t.length > 1) {
      var fh = 26, top = Math.max(34, Math.min(250, Math.max.apply(null, S.ms))), d = 'M' + x(S.t[0]).toFixed(1) + ' ' + (y + fh);
      S.ms.forEach(function (ms, k) { d += 'L' + x(S.t[k]).toFixed(1) + ' ' + (y + fh - Math.min(1, ms / top) * fh).toFixed(1); });
      svg('text', { x: 10, y: y + 17 }, T, 'Slowest frame');
      svg('path', { d: d + 'L' + x(S.t[S.t.length - 1]).toFixed(1) + ' ' + (y + fh) + 'Z', 'class': 'fps' }, T);
      svg('line', { x1: LEFT, x2: W - PAD, y1: y + fh, y2: y + fh, 'class': 'lane' }, T);
      y += fh + 8;
    }
    // keys: one lane each, the most used ones
    var lanes = {}, order = [];
    bars.forEach(function (b) { if (!lanes[b.id]) { lanes[b.id] = []; order.push(b.id); } lanes[b.id].push(b); });
    var keep = order.slice().sort(function (a, b) { return lanes[b].length - lanes[a].length; }).slice(0, 8);
    order.filter(function (id) { return keep.indexOf(id) >= 0; }).forEach(function (id) {
      var b0 = lanes[id][0];
      svg('text', { x: 10, y: y + 11 }, T, short(b0.act ? b0.label + ' ' + b0.act : b0.label, 16));
      svg('line', { x1: LEFT, x2: W - PAD, y1: y + 7, y2: y + 7, 'class': 'lane' }, T);
      lanes[id].forEach(function (b) { svg('rect', { x: x(b.a).toFixed(1), y: y + 1, width: Math.max(2.5, x(b.b) - x(b.a)).toFixed(1), height: 12, rx: 3, 'class': 'key' }, T); });
      y += 16;
    });
    if (order.length > 8) { svg('text', { x: 10, y: y + 10 }, T, '+ ' + (order.length - 8) + ' more keys'); y += 14; }
    // log ticks
    y += 4;
    svg('text', { x: 10, y: y + 9 }, T, 'Log');
    svg('line', { x1: LEFT, x2: W - PAD, y1: y + 5, y2: y + 5, 'class': 'lane' }, T);
    var lastX = {};
    lines.forEach(function (l) {
      if (l.k === 'mark' || l.k === 'scene' || isBad(l.k)) return;
      l.times.forEach(function (t) {
        var px = Math.round(x(t)), k = l.k === 'warn' ? 'warn' : '';
        if (lastX[k] === px) return; lastX[k] = px;
        svg('rect', { x: px - 1, y: y, width: 2, height: 10, 'class': 'logtick ' + k }, T);
      });
    });
    y += 18;
    // marks and scenes, then errors, with labels that don't run into each other
    var ends = [-1, -1];
    function label(px, text, cls) {
      var row = ends[0] < px ? 0 : ends[1] < px ? 1 : -1;
      if (row < 0) return;
      var room = Math.max(8, Math.floor((W - PAD - px) / 6)), flip = room < 14;
      text = short(text, flip ? 40 : Math.min(60, room));
      ends[row] = flip ? W : px + text.length * 6.2 + 10;
      svg('text', { x: flip ? px - 5 : px + 5, y: y + 9 + row * 14, 'text-anchor': flip ? 'end' : 'start', 'class': cls }, T, text);
    }
    lines.forEach(function (l) {
      var bad = isBad(l.k);
      if (!bad && l.k !== 'mark' && l.k !== 'scene') return;
      var lastPx = -9;
      l.times.forEach(function (t) {
        var px = x(t);
        if (px - lastPx < 2) return; lastPx = px;
        svg('line', { x1: px.toFixed(1), x2: px.toFixed(1), y1: 18, y2: y + 26, 'class': bad ? 'err' : 'markline' }, bad ? T : under);
        if (bad) svg('path', { d: 'M' + (px - 6).toFixed(1) + ' 16h12l-6 8z', 'class': 'errflag' }, T);
      });
      label(x(l.t), l.m.replace(/^\u25c6 /, ''), bad ? 'errtext' : 'marktext');
    });
    y += 32;
    T.setAttribute('viewBox', '0 0 ' + W + ' ' + y);
    T.style.height = y + 'px';
    headG = svg('g', { id: 'playhead' }, T);
    svg('line', { x1: 0, x2: 0, y1: 16, y2: y - 4, 'class': 'head-line' }, headG);
    svg('path', { d: 'M-6 4h12v8l-6 6l-6-6z', 'class': 'head-grip' }, headG);
    headG.setAttribute('transform', 'translate(' + x(now).toFixed(1) + ' 0)');
  }

  function go(t, line) {
    now = Math.max(0, Math.min(LEN, t));
    var s = at(S.t, now);
    if (s < 0 && S.t.length) s = 0;
    showPicture(now, s); showKeys(now, s); showValues(s); showTree(now); showLog(now, line);
    $('clock').textContent = rel(now);
    $('stats').textContent = s < 0 ? '' : S.fps[s] + ' fps, slowest frame ' + S.ms[s] + ' ms, ' + S.nodes[s] + ' nodes' + (S.mem[s] ? ', ' + Math.round(S.mem[s] / 1048576) + ' MB' : '') + (S.paused[s] ? ', paused' : '');
    headG.setAttribute('transform', 'translate(' + x(now).toFixed(1) + ' 0)');
    T.setAttribute('aria-valuemax', LEN); T.setAttribute('aria-valuenow', Math.round(now)); T.setAttribute('aria-valuetext', rel(now));
  }

  // ---- moving around
  var playing = false, last = 0;
  function stop() { playing = false; $('play').textContent = 'Play'; }
  function tick(ts) {
    if (!playing) return;
    var next = now + (ts - last) * Number($('speed').value);
    last = ts;
    go(next);
    if (now >= LEN) return stop();
    requestAnimationFrame(tick);
  }
  function toggle() {
    if (playing) return stop();
    if (now >= LEN) go(0);
    playing = true; $('play').textContent = 'Pause';
    requestAnimationFrame(function (ts) { last = ts; tick(ts); });
  }
  $('play').onclick = toggle;
  function step(dir) {
    var s = at(S.t, now) + dir;
    go(s < 0 ? 0 : s >= S.t.length ? LEN : S.t[s]);
  }
  function nextError(dir) {
    if (!errors.length) return;
    var here = Math.max(logShown, 0), onIt = logShown >= 0 && lines[logShown].t === now;
    var to = dir > 0 ? errors.filter(function (l) { return l.t > now || (l.t === now && onIt && l.i > here); })[0]
      : errors.filter(function (l) { return l.i < here; }).pop();
    to = to || errors[dir > 0 ? 0 : errors.length - 1];
    go(to.t, to);
  }
  if (errors.length) {
    $('jump').hidden = false;
    $('jump').textContent = errors.length === 1 ? 'Go to the error' : errors.length + ' errors, go to the next';
    $('jump').onclick = function () { stop(); nextError(1); };
  }
  document.addEventListener('keydown', function (e) {
    if (e.ctrlKey || e.metaKey || e.altKey || /^(INPUT|SELECT)$/.test(e.target.tagName)) return;
    if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
      var dir = e.key === 'ArrowLeft' ? -1 : 1;
      stop();
      if (e.shiftKey) go(now + dir * 1000); else step(dir);
    } else if (e.key === 'Home') { stop(); go(0); } else if (e.key === 'End') { stop(); go(LEN); }
    else if (e.key === ' ' && e.target.tagName !== 'BUTTON' && e.target.tagName !== 'SUMMARY') toggle();
    else if (e.key === 'e' || e.key === 'E') { stop(); nextError(e.shiftKey ? -1 : 1); }
    else return;
    e.preventDefault();
  });
  var dragging = false;
  function fromMouse(e) {
    var r = T.getBoundingClientRect(), w = r.width || W;
    go(((e.clientX - r.left) * W / w - LEFT) / (W - LEFT - PAD) * LEN);
  }
  T.addEventListener('pointerdown', function (e) {
    dragging = true; stop(); fromMouse(e);
    if (T.setPointerCapture && e.pointerId !== undefined) try { T.setPointerCapture(e.pointerId); } catch (x) { /* a synthetic event */ }
  });
  T.addEventListener('pointermove', function (e) { if (dragging) fromMouse(e); });
  ['pointerup', 'pointercancel'].forEach(function (n) { T.addEventListener(n, function () { dragging = false; }); });

  draw();
  if (errors.length) go(errors[errors.length - 1].t, errors[errors.length - 1]); else go(LEN);
  var wait;
  window.addEventListener('resize', function () { clearTimeout(wait); wait = setTimeout(draw, 80); });
})();
</script>
</body>
</html>
"""
