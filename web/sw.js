// Offline support: the app shell is precached; everything else is cached as it's fetched.
// Bump VERSION whenever a shipped file changes so phones pick up the new build.
const VERSION = 'bab-v1';
const SHELL = ['./', 'index.html', 'app.css', 'app.js', 'engine.js', 'game-data.json', 'manifest.webmanifest',
  'icons/icon-192.png', 'icons/icon-512.png', 'icons/icon-maskable-512.png', 'icons/apple-touch-icon.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(VERSION).then(c => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== VERSION).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});

// Stale-while-revalidate: answer from cache at once, refresh the cache in the background.
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  const sameOrigin = url.origin === location.origin;
  const font = url.hostname === 'fonts.googleapis.com' || url.hostname === 'fonts.gstatic.com';
  if (!sameOrigin && !font) return;
  e.respondWith(caches.open(VERSION).then(async cache => {
    const hit = await cache.match(sameOrigin ? new Request(url.origin + url.pathname) : req);
    const fresh = fetch(req).then(res => {
      if (res.ok || res.type === 'opaque') cache.put(sameOrigin ? new Request(url.origin + url.pathname) : req, res.clone());
      return res;
    }).catch(() => hit || (req.mode === 'navigate' ? cache.match('index.html') : Response.error()));
    return hit || fresh;
  }));
});
