/* GlowReel service worker: keeps the app working offline.
   Pages: network first (so updates arrive), falling back to the saved copy. Icons and manifest: saved copy first.
   Only same-site GET requests are handled; license checks to Gumroad pass straight through. */
const CACHE = 'glowreel-v2';
const CORE = ['./', 'index.html', 'manifest.webmanifest', 'icon-180.png', 'icon-192.png', 'icon-512.png'];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(CORE)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', (e) => {
  const req = e.request, url = new URL(req.url);
  if (req.method !== 'GET' || url.origin !== self.location.origin) return;
  if (url.pathname.endsWith('drops.json')) return;   // weekly drops always come straight from the network
  const isPage = req.mode === 'navigate' || url.pathname.endsWith('/') || url.pathname.endsWith('index.html');
  if (isPage) {
    e.respondWith((async () => {
      try {
        const net = await Promise.race([fetch(req, { cache: 'no-cache' }), new Promise((_, rej) => setTimeout(() => rej(new Error('slow')), 5000))]);
        if (net && net.ok) { const c = await caches.open(CACHE); c.put('index.html', net.clone()); }
        return net;
      } catch (err) {
        const hit = (await caches.match('index.html')) || (await caches.match('./'));
        return hit || new Response('GlowReel is offline and has not been saved yet. Open it once with internet.', { status: 503, headers: { 'Content-Type': 'text/plain' } });
      }
    })());
    return;
  }
  e.respondWith(caches.match(req).then(hit => hit || fetch(req).then(r => { if (r && r.ok) { const cp = r.clone(); caches.open(CACHE).then(c => c.put(req, cp)); } return r; })));
});
