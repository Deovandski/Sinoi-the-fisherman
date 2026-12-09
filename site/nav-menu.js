/*
 * NavMenu (nav-menu.css): a site's main menu. A row of links while they all fit; when they don't, one button with the
 * current page's name and a ▾ that drops down every link (44px rows). The menu measures itself (#441), so there's no
 * fixed breakpoint: it switches for a narrow window, a long language or one link too many, and switches back when
 * there's room again. Without JavaScript, 640px and narrower get the drop-down (nav-menu.css).
 * Ported from Deovandski/Deovandski (src/components/reusable/NavMenu.astro, #434 there), by way of HusbandOutWorld's
 * plain-JS copy (site/js/nav-menu.js, HusbandOutWorld#165); the class names are the same in all of them, so a fix
 * travels between them. Here tools/sync_site.py writes both copies of the links (from tools/site_parts/nav.json).
 *
 * What it does, for each [data-navmenu] on the page:
 * - Fits: adds .navmenu--js, then .navmenu--compact whenever the row's links are wider than the <nav>. A
 *   ResizeObserver re-checks when the <nav> or any link changes size (the window, fonts loading, a language); no
 *   scroll or resize listeners.
 * - Closes the drop-down on Esc (focus goes back to its button), on a press outside it, when one of its links is
 *   followed (so the Back button doesn't come back to an open menu), on a return from the back/forward cache, and when
 *   the row takes over again. It's a <details>, so the drop-down opens and closes without this script.
 * Give the <nav> the width it may use (in a flex row: flex: 1 1 0; min-width: 0), so its width doesn't depend on which
 * copy shows and the switch never flickers back and forth.
 * Usage: <script src="nav-menu.js" defer></script>
 */
(function () {
  'use strict';
  document.querySelectorAll('[data-navmenu]').forEach(function (nav) {
    var drop = nav.querySelector('.navmenu__drop');
    var row = nav.querySelector('.navmenu__row');
    if (!drop) return;
    function close() { drop.open = false; }

    // The links' own extent (first to last), so the row's clipping and padding don't count; works right to left too.
    function needed() {
      var items = row.children;
      if (!items.length) return 0;
      var a = items[0].getBoundingClientRect(), b = items[items.length - 1].getBoundingClientRect();
      return Math.max(a.right, b.right) - Math.min(a.left, b.left);
    }
    function fit() {
      var compact = needed() > nav.clientWidth + 0.5;
      if (compact !== nav.classList.contains('navmenu--compact')) {
        nav.classList.toggle('navmenu--compact', compact);
        if (!compact) close();
      }
    }
    if (row) {
      nav.classList.add('navmenu--js');
      fit();
      if ('ResizeObserver' in window) {
        var ro = new ResizeObserver(fit);
        ro.observe(nav);
        Array.prototype.forEach.call(row.children, function (li) { ro.observe(li); });
      }
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(fit);
    }

    document.addEventListener('pointerdown', function (e) {
      if (drop.open && !drop.contains(e.target)) close();
    });
    drop.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && drop.open) {
        close();
        var summary = drop.querySelector('summary');
        if (summary) summary.focus();
      }
    });
    drop.querySelectorAll('a').forEach(function (a) { a.addEventListener('click', close); });
    addEventListener('pageshow', close);
  });
})();
