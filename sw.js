/* Nexo Studio Space — service worker (offline básico) */
const CACHE = 'nexo-v125';
const ASSETS = ['./', './index.html', './manifest.json', './icon.svg','./logo-nexo.svg','./logo-symbol.svg'];
const ASSET_PATHS = new Set(['/', '/index.html', '/manifest.json', '/icon.svg','/logo-nexo.svg','/logo-symbol.svg']);

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) => cache.addAll(ASSETS)).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  // Nunca cachear chamadas de API/nuvem nem fontes externas.
  if (url.origin !== self.location.origin) return;
  const isNavigation = request.mode === 'navigate';
  const isAsset = ASSET_PATHS.has(url.pathname);
  // Qualquer outra rota same-origin (og, security.txt, api) vai direto à rede,
  // sem entrar no cache offline.
  if (!isNavigation && !isAsset) return;
  event.respondWith(
    fetch(request, { cache: 'reload' })
      .then((response) => {
        if (response.ok) {
          const copy = response.clone();
          // Chave normalizada: query/hash de campanha ou login nunca viram
          // entradas separadas nem guardam URL com token no cache.
          const key = isNavigation ? './index.html' : url.pathname;
          caches.open(CACHE).then((cache) => cache.put(key, copy)).catch(() => {});
        }
        return response;
      })
      .catch(() => caches.match(isNavigation ? './index.html' : url.pathname)
        .then((hit) => hit || caches.match('./index.html')))
  );
});
