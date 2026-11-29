/*
 * NavMenu (nav-menu.css): closes a menu's phone drop-down on Esc (focus goes back to its button), on a press outside
 * it, and when a link inside is followed (so the Back button doesn't come back to an open menu). The drop-down itself
 * is a <details>, so it opens and closes without this script. Works for every [data-navmenu] on the page.
 * One pointerdown listener per menu; no scroll or resize listeners (the 640px switch is in CSS).
 * Ported from the <script> in Deovandski/Deovandski src/components/reusable/NavMenu.astro.
 * Usage: <script src="nav-menu.js" defer></script>
 */
(function () {
  'use strict';
  document.querySelectorAll('[data-navmenu]').forEach(function (nav) {
    var drop = nav.querySelector('.navmenu__drop');
    if (!drop) return;
    function close() { drop.open = false; }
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
