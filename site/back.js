// Static pages: "Back" returns to the previous WAHAJ page when there is one, otherwise home.
document.querySelectorAll('.backlink').forEach(a => a.addEventListener('click', e => {
  try { if (document.referrer && new URL(document.referrer).origin === location.origin && history.length > 1) { e.preventDefault(); history.back(); } } catch {}
}));
