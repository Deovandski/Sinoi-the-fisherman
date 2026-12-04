/* Night music on the landing page (issue #230).
 *
 * Plays one of the game's night tracks (Deovandski's, made with Suno) on a
 * loop at the volume in data-volume (0.3). Browsers only let a page start
 * sound by itself when the visitor has played sound on the site before, so
 * when that's refused it starts with the first tap, click or key instead.
 * The button turns it off (or on again); "off" is remembered on this device
 * in localStorage (sinoi-site-music, see PRIVACY.md) and nothing is sent.
 * It pauses while the tab is hidden and goes on when it's back.
 *
 *   <div class="site-music" data-site-music data-volume="0.3">
 *     <audio loop preload="none" src="audio/sincera.m4a"></audio>
 *     <button type="button" class="site-music__btn" aria-pressed="true">
 *       <span class="site-music__on">Music on</span><span class="site-music__off" hidden>Music off</span>
 *     </button>
 *   </div>
 */
(function () {
  'use strict';
  var KEY = 'sinoi-site-music';
  var root = document.querySelector('[data-site-music]');
  if (!root) return;
  var audio = root.querySelector('audio');
  var btn = root.querySelector('.site-music__btn');
  var on = root.querySelector('.site-music__on');
  var off = root.querySelector('.site-music__off');
  audio.volume = Math.min(1, Math.max(0, parseFloat(root.getAttribute('data-volume')) || 0.3));

  function wanted() {
    try { return localStorage.getItem(KEY) !== 'off'; } catch (e) { return true; }
  }
  function remember(yes) {
    try { if (yes) localStorage.removeItem(KEY); else localStorage.setItem(KEY, 'off'); } catch (e) { /* private mode */ }
  }
  function show(playing) {
    btn.setAttribute('aria-pressed', playing ? 'true' : 'false');
    on.hidden = !playing;
    off.hidden = playing;
    root.classList.toggle('is-off', !playing);
  }

  var waiting = false;
  function startOnGesture() {
    if (waiting) return;
    waiting = true;
    var go = function (e) {
      if (btn.contains(e.target)) return; // the button decides for itself
      stop();
      if (wanted()) play();
    };
    var stop = function () {
      waiting = false;
      ['pointerdown', 'keydown', 'touchend'].forEach(function (t) { document.removeEventListener(t, go, true); });
    };
    ['pointerdown', 'keydown', 'touchend'].forEach(function (t) { document.addEventListener(t, go, true); });
  }
  function play() {
    var p = audio.play();
    if (p && p.catch) p.catch(function () { startOnGesture(); });
  }

  btn.addEventListener('click', function () {
    var yes = audio.paused;
    remember(yes);
    show(yes);
    if (yes) play(); else audio.pause();
  });
  document.addEventListener('visibilitychange', function () {
    if (document.hidden) audio.pause();
    else if (wanted() && audio.currentTime > 0) play();
  });

  show(wanted());
  if (wanted()) play();
})();
