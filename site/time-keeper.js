// Ported from Deovandski/HusbandOutWorld site/js/time-keeper.js (f913932) for Sinoi the Fisherman (issue #467), as it is
// but for one cut: this site writes the Time Keeper into every page (tools/sync_site.py, the footer piece), so the
// part that loads one from another file (load(), data-time-keeper-src) is left out and nothing is fetched. A fix
// goes to the lore repo first, then here.
// Time Keeper (reusable component): a pocket watch that sits in the bottom right corner of every page. Pressing it
// opens a small panel with the Time Keeper's dial, the half timehunk it is right now lit up (by the reader's own
// clock), and the list of all sixteen with the hours each compares to. Pressing one in the list lights that one
// instead and says what it compares to. Made for #202, from the series' own Time Keeper (Legacy/Public/time-calendar.md).
//
// Usage: time_keeper_html(hunks, picture, dial, start=…, more=…, words=…) in tools/time_keeper.py writes
//   <div class="time-keeper" data-time-keeper-root data-start="360" data-dial="795,1267,300,739">
//     <button class="time-keeper__btn" aria-expanded="false" aria-controls="time-keeper-panel"><img …></button>
//     <div class="time-keeper__panel" id="time-keeper-panel" role="dialog" hidden>
//       … <div class="time-keeper__face"><img …><svg class="time-keeper__glow">…</svg></div>
//       <p class="time-keeper__say"> … <strong data-tk-name></strong> <span data-tk-part></span> · <span data-tk-range></span></p>
//       <section class="time-keeper__part"><h3>Daytime</h3><ul>
//         <li><button class="time-keeper__pick" data-tk-pick="0"> … Sunnalow … ~6am - ~7:30am</button></li> …
//     </div></div>
// and the page loads this script and site/css/time-keeper.css. One per page.
//
// ON ANOTHER SITE (#216; no build step needed). The build publishes the finished Time Keeper as one piece of HTML, so a site
// copies three files (or reads them where they are) and writes one tag, anywhere in the page:
//
//   <link rel="stylesheet" href="time-keeper.css">
//   <div data-time-keeper-src="time-keeper.html"></div>
//   <script src="time-keeper.js"></script>
//
// The files: /data/time-keeper.html, /js/time-keeper.js and /css/time-keeper.css on www.husbandoutworld.com (the HTML
// carries full addresses for its picture and links, so it works from anywhere; /data/time-keeper-example.html shows it
// running). In another language: /data/time-keeper.<code>.html (ja, pt, …: every language of the website, with the
// words the website's own pages use). The same facts as data, for a game or a build: /data/time-keeper.json (the
// sixteen half timehunks, what each compares to, their colours, the minute each begins, the picture and its dial).
// Only load a Time Keeper from a site you trust: its HTML goes into the page as it is. Options on the tag:
//   data-place="inline"              the watch sits where the tag is, in the page's flow, not in the corner
// A page drawn by script calls TimeKeeper.mountAll(container) after adding the tag, or TimeKeeper.load(el, url), which
// returns a promise. When the Time Keeper is in, the tag gets the event "time-keeper:ready". A new need on another site
// is a new option here, never a second copy of the component there.
//
// Options (data attributes on the .time-keeper):
//   data-place="inline"              as above, for a Time Keeper the build writes into a page
//   data-start="360"                 minutes after midnight when the first half timehunk begins (6am). The sixteen
//                                    split the day evenly from there (an hour and a half each).
//   data-dial="cx,cy,inner,outer"    where the dial is in the picture, in the picture's own pixels: its centre and
//                                    the inner and outer edge of the coloured ring. On the dial the first half
//                                    timehunk starts at 6 o'clock and they run clockwise.
// From anywhere on the page:
//   <button data-time-keeper="Sunnilow">Sunnilow</button>   opens the panel on that half timehunk (matched by its
//                                    name in the list, in the page's language or in English via data-tk-en).
//   window.TimeKeeper.open('Sunnilow'), .open() for the time right now, .close(), .now() (the index right now).
//   A site with a clock of its own (a game's) lights its own time with TimeKeeper.open(<name>).
// Privacy: it reads the device's clock and nothing else. Nothing is saved and nothing is sent. (On another site, the
//   browser asks for the one HTML file and the picture, like any picture from another site.)
// Theme: --time-keeper-bg, --time-keeper-ink, --time-keeper-line, --time-keeper-accent, --time-keeper-muted,
//   --time-keeper-size (the watch's size), --time-keeper-gap (its distance from the corner). See time-keeper.css.
// Accessible: the watch is a button that says expanded or collapsed; the panel is a labelled dialog that takes
//   focus, closes with Escape or a press outside it and hands focus back; the half timehunk is announced when it
//   changes. Reduced motion: nothing animates.
(function () {
  'use strict';
  var current = null;   // the page's one Time Keeper, once it is set up
  var queued = null;    // an open() asked for before the page's Time Keeper was set up

  function setup(root) {
    if (root.timeKeeper) return root.timeKeeper;   // already set up
    if (current) return null;                      // one per page
    var btn = root.querySelector('.time-keeper__btn');
    var panel = root.querySelector('.time-keeper__panel');
    var picks = Array.prototype.slice.call(root.querySelectorAll('[data-tk-pick]'));
    if (!btn || !panel || !picks.length) return null;
    var n = picks.length;
    var start = parseInt(root.getAttribute('data-start') || '360', 10);
    var dial = (root.getAttribute('data-dial') || '').split(',').map(Number);
    var lit = root.querySelector('.time-keeper__lit');
    var dim = root.querySelector('.time-keeper__dim');
    var elName = root.querySelector('[data-tk-name]');
    var elPart = root.querySelector('[data-tk-part]');
    var elRange = root.querySelector('[data-tk-range]');
    var leads = Array.prototype.slice.call(root.querySelectorAll('[data-tk-lead]'));
    var back = root.querySelector('[data-tk-now]');
    var picked = null;   // null: follow the clock
    var timer = null;
    var opener = null;

    function now() {
      var d = new Date();
      var m = ((d.getHours() * 60 + d.getMinutes() - start) % 1440 + 1440) % 1440;
      return Math.min(n - 1, Math.floor(m / (1440 / n)));
    }
    function point(a, r) {
      var t = a * Math.PI / 180;
      return (dial[0] + r * Math.sin(t)).toFixed(1) + ' ' + (dial[1] - r * Math.cos(t)).toFixed(1);
    }
    function circle(r) {
      return 'M' + point(0, r) + 'A' + r + ' ' + r + ' 0 1 1 ' + point(180, r) + 'A' + r + ' ' + r + ' 0 1 1 ' + point(0, r) + 'Z';
    }
    function wedge(i) {
      var step = 360 / n, a0 = 180 + step * i, a1 = a0 + step, ri = dial[2], ro = dial[3];
      return 'M' + point(a0, ro) + 'A' + ro + ' ' + ro + ' 0 0 1 ' + point(a1, ro) + 'L' + point(a1, ri) +
        'A' + ri + ' ' + ri + ' 0 0 0 ' + point(a0, ri) + 'Z';
    }
    function text(el, sel) {
      var x = el && el.querySelector(sel);
      return x ? x.textContent.trim() : '';
    }
    function draw() {
      var i = picked === null ? now() : picked;
      var p = picks[i];
      picks.forEach(function (b, k) {
        if (k === i) b.setAttribute('aria-current', 'true'); else b.removeAttribute('aria-current');
        b.classList.toggle('is-now', k === now());
      });
      if (elName && elName.textContent !== text(p, '.time-keeper__name')) elName.textContent = text(p, '.time-keeper__name');
      if (elRange) elRange.textContent = text(p, '.time-keeper__range');
      if (elPart) elPart.textContent = text(p.closest('.time-keeper__part'), 'h3');
      leads.forEach(function (l) { l.hidden = l.getAttribute('data-tk-lead') !== (picked === null ? 'now' : 'picked'); });
      if (back) back.hidden = picked === null;
      if (dial.length === 4 && lit && dim) {
        lit.setAttribute('d', wedge(i));
        dim.setAttribute('d', circle(dial[3]) + circle(dial[2]) + wedge(i));
      }
    }
    function find(name) {
      var want = String(name || '').trim().toLowerCase();
      if (!want) return null;
      for (var k = 0; k < n; k++) {
        if (text(picks[k], '.time-keeper__name').toLowerCase() === want || (picks[k].getAttribute('data-tk-en') || '').toLowerCase() === want) return k;
      }
      return null;
    }
    function open(name, from) {
      picked = name === undefined || name === null ? null : find(name);
      opener = from || document.activeElement;
      panel.hidden = false;
      btn.setAttribute('aria-expanded', 'true');
      draw();
      clearInterval(timer);
      timer = setInterval(function () { if (picked === null) draw(); }, 20000);
      var c = panel.querySelector('.time-keeper__close');
      if (c) c.focus({ preventScroll: true });
    }
    function close(refocus) {
      if (panel.hidden) return;
      panel.hidden = true;
      btn.setAttribute('aria-expanded', 'false');
      clearInterval(timer);
      if (refocus !== false && opener && opener.focus && document.contains(opener)) opener.focus({ preventScroll: true });
      opener = null;
    }

    btn.addEventListener('click', function () { if (panel.hidden) open(null, btn); else close(); });
    var x = panel.querySelector('.time-keeper__close');
    if (x) x.addEventListener('click', function () { close(); });
    picks.forEach(function (b, k) {
      b.addEventListener('click', function () { picked = k; draw(); });
    });
    if (back) back.addEventListener('click', function () { picked = null; draw(); });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && !panel.hidden) { e.stopPropagation(); close(); }
    });
    document.addEventListener('click', function (e) {
      var t = e.target.closest ? e.target.closest('[data-time-keeper]') : null;
      if (t) { e.preventDefault(); open(t.getAttribute('data-time-keeper') || t.textContent, t); return; }
      if (!panel.hidden && !root.contains(e.target)) close(false);
    });

    if (root.getAttribute('data-place') === 'inline') root.classList.add('time-keeper--inline');
    root.classList.add('time-keeper--ready');
    current = root.timeKeeper = { open: function (name) { open(name); }, close: close, now: now };
    if (queued) { var q = queued; queued = null; q(current); }
    return current;
  }

  function mountAll(container) {
    var root = (container || document).querySelector('[data-time-keeper-root]');
    if (root) setup(root);
  }
  // open() before the Time Keeper is set up (it is still being loaded into its tag) waits for it
  function later(fn) { if (current) fn(current); else queued = fn; }
  window.TimeKeeper = {
    open: function (name) { later(function (k) { k.open(name); }); },
    close: function () { if (current) current.close(); },
    now: function () { return current ? current.now() : null; },
    setup: setup, mountAll: mountAll
  };

  function begin() { mountAll(document); }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', begin);
  else begin();
})();
