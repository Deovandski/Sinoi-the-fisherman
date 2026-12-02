/*
 * SharePage: a "Share this page" button. It opens the device's share sheet with the page's title and address
 * (navigator.share); where there is none (most desktop browsers) it copies the address instead and says so, and if
 * the clipboard is refused too it shows the address. Closing the share sheet says nothing.
 * Ported from Deovandski/Deovandski src/components/reusable/SharePage.astro (#452/#453 there) for issue #36 here:
 * in Settings › App, inside the installed app, where there's no address bar to copy from. The address is the page as
 * it is now, query and hash included.
 *
 * Usage (the markup is tools/site_parts/share-page.html, written into Settings on every page by tools/sync_site.py):
 *   <link rel="stylesheet" href="share-page.css">
 *   <script src="share-page.js" defer></script>
 *   <div class="share-page" data-share-page data-when="installed" hidden>
 *     <span class="share-page__strings" hidden><span data-k="copied">Link copied. …</span><span data-k="failed">… {url}</span></span>
 *     <button type="button" class="share-page__btn"><svg …></svg><span>Share this page</span></button>
 *     <p class="share-page__note" aria-live="polite"></p>
 *   </div>
 *
 * Options (data attributes on [data-share-page]):
 *   data-when  "always" (default) or "installed": only inside the installed app (display-mode: standalone, or iOS's
 *              home-screen app). Start it `hidden` when "installed" so it never flashes in a browser tab.
 * Words: the button's label and the hidden strings block (copied, failed with a {url} slot) are in the page, so the
 * site's translations reach them. Nothing is saved or sent: the share sheet and clipboard are the browser's own, and
 * only when the button is pressed. Works several times on a page. Theming in share-page.css.
 */
(function () {
  'use strict';
  function standalone() {
    return matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
  }
  document.querySelectorAll('[data-share-page]').forEach(function (root) {
    if (root.dataset.ready) return;
    root.dataset.ready = '1';
    var btn = root.querySelector('.share-page__btn');
    var note = root.querySelector('.share-page__note');
    function msg(k) {
      var el = root.querySelector('.share-page__strings [data-k="' + k + '"]');
      return el ? el.textContent : '';
    }
    if (root.dataset.when === 'installed') {
      root.hidden = !standalone();
      var mq = matchMedia('(display-mode: standalone)');
      if (mq.addEventListener) mq.addEventListener('change', function () { root.hidden = !standalone(); });
    } else {
      root.hidden = false;
    }
    btn.addEventListener('click', async function () {
      note.textContent = '';
      var url = location.href;
      var data = { title: document.title, url: url };
      if (navigator.share && (!navigator.canShare || navigator.canShare(data))) {
        try {
          await navigator.share(data);
          return;
        } catch (e) {
          if (e && e.name === 'AbortError') return; // closed the share sheet: nothing to say
        }
      }
      try {
        await navigator.clipboard.writeText(url);
        note.textContent = msg('copied');
      } catch (e) {
        note.textContent = msg('failed').replace('{url}', url);
      }
    });
  });
})();
