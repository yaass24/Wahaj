// WAHAJ day / night theme. Light (day) is the default; night only when the person chooses it. Saved per browser.
(function () {
  var KEY = 'wj_theme', root = document.documentElement;
  var get = function () { try { return localStorage.getItem(KEY) === 'dark' ? 'dark' : 'light'; } catch (e) { return 'light'; } };
  var SUN = '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>';
  var MOON = '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/>';
  function apply(t) {
    if (t === 'dark') root.setAttribute('data-theme', 'dark'); else root.removeAttribute('data-theme');
    var m = document.querySelector('meta[name=theme-color]'); if (m) m.setAttribute('content', t === 'dark' ? '#0A1424' : '#F8F7F4');
    paint();
  }
  function paint() {
    var dark = root.getAttribute('data-theme') === 'dark', ar = (root.lang || 'ar') === 'ar';
    var label = dark ? (ar ? 'الوضع النهاري' : 'Day mode') : (ar ? 'الوضع الليلي' : 'Night mode');
    document.querySelectorAll('[data-theme-toggle]').forEach(function (b) {
      b.setAttribute('aria-label', label); b.setAttribute('title', label); b.setAttribute('aria-pressed', String(dark));
      b.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true">' + (dark ? SUN : MOON) + '</svg>';
    });
  }
  apply(get());
  document.addEventListener('click', function (e) {
    var b = e.target.closest && e.target.closest('[data-theme-toggle]'); if (!b) return;
    var t = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem(KEY, t); } catch (err) {}
    apply(t);
  });
  // relabel after language switches and once the page is parsed
  new MutationObserver(paint).observe(root, { attributes: true, attributeFilter: ['lang'] });
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', paint); else paint();
})();
