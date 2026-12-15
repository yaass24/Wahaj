// WAHAJ service worker — offline shell only. Never caches API/auth traffic (Supabase) or third-party requests.
const CACHE = 'wahaj-shell-v4';
const SHELL = ['/app.html', '/app.js', '/config.js', '/logo-navy.png', '/logo-white.png', '/wahaj.css', '/app.css', '/theme.js', '/vendor/fonts/fonts.css', '/favicon-192.png', '/icon-512.png', '/manifest.webmanifest', '/404.html', '/vendor/supabase-js.umd.js'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== self.location.origin) return; // Supabase, CDN, Google: always network
  // network-first so updates and security fixes apply immediately; cache is only an offline fallback
  e.respondWith(fetch(e.request).then(r => { if (r.ok && SHELL.includes(u.pathname)) { const cp = r.clone(); caches.open(CACHE).then(c => c.put(e.request, cp)); } return r; })
    .catch(() => caches.match(e.request).then(m => m || (e.request.mode === 'navigate' ? caches.match('/app.html') : Response.error()))));
});
