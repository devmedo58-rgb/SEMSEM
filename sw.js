// SemsemA Chat - offline app cache + push notifications
const CACHE_VERSION = "semsema-shell-v1";
const CORE_FILES = [
  "/SEMSEM/",
  "/SEMSEM/index.html",
  "/SEMSEM/room.html",
  "/SEMSEM/fishing.js",
  "/SEMSEM/friends.js",
  "/SEMSEM/ludo.js",
  "/SEMSEM/messages.js",
  "/SEMSEM/push.js",
  "/SEMSEM/firebase-init.js"
];

self.addEventListener("install", (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_VERSION);
    await Promise.all(CORE_FILES.map(async (url) => {
      try {
        const response = await fetch(url, { cache: "reload" });
        if (response.ok) await cache.put(url, response);
      } catch (error) {
        // A single optional file must not prevent the service worker installing.
        console.warn("SemsemA pre-cache skipped:", url, error);
      }
    }));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys
      .filter((key) => key.startsWith("semsema-shell-") &&
        key !== CACHE_VERSION && key !== CACHE_VERSION + "-images")
      .map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

async function trimImageCache(cache, maxItems = 100) {
  const keys = await cache.keys();
  if (keys.length <= maxItems) return;
  for (const request of keys.slice(0, keys.length - maxItems)) {
    await cache.delete(request);
  }
}

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.method !== "GET") return;

  const url = new URL(request.url);
  const isNavigation = request.mode === "navigate";
  const isAppAsset = url.origin === self.location.origin &&
    (request.destination === "script" ||
     request.destination === "style" ||
     request.destination === "font" ||
     /\.(?:js|css|woff2?|ttf|otf)$/i.test(url.pathname));

  // App pages: always try the newest page first; use the saved shell if offline.
  if (isNavigation) {
    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response && response.ok) {
          const cache = await caches.open(CACHE_VERSION);
          const key = url.pathname.endsWith("/room.html")
            ? "/SEMSEM/room.html"
            : "/SEMSEM/index.html";
          await cache.put(key, response.clone());
        }
        return response;
      } catch (_) {
        const cache = await caches.open(CACHE_VERSION);
        const key = url.pathname.endsWith("/room.html")
          ? "/SEMSEM/room.html"
          : "/SEMSEM/index.html";
        return (await cache.match(key)) ||
          (await cache.match("/SEMSEM/")) ||
          new Response("SemsemA Chat محفوظ على الجهاز، لكن يلزم الاتصال بالإنترنت لتحديث الصفحة.", {
            status: 503,
            headers: { "Content-Type": "text/plain; charset=utf-8" }
          });
      }
    })());
    return;
  }

  // Same-origin application scripts: use saved copies instantly, refresh in background.
  if (isAppAsset) {
    event.respondWith((async () => {
      const cache = await caches.open(CACHE_VERSION);
      const cached = await cache.match(request);
      const network = fetch(request).then((response) => {
        if (response && response.ok) cache.put(request, response.clone());
        return response;
      }).catch(() => null);
      return cached || await network || new Response("", { status: 504 });
    })());
    return;
  }

  // Public Supabase images (avatars, frames and artwork): cache successful images only.
  const isPublicSupabaseImage =
    url.hostname.endsWith(".supabase.co") &&
    url.pathname.includes("/storage/v1/object/public/") &&
    (request.destination === "image" || /\.(?:png|jpe?g|webp|gif|avif)(?:$|\?)/i.test(url.href));

  if (isPublicSupabaseImage) {
    event.respondWith((async () => {
      const cache = await caches.open(CACHE_VERSION + "-images");
      const cached = await cache.match(request);
      const network = fetch(request).then(async (response) => {
        if (response && response.ok && response.type !== "opaque") {
          await cache.put(request, response.clone());
          await trimImageCache(cache, 100);
        }
        return response;
      }).catch(() => null);
      return cached || await network || new Response("", { status: 504 });
    })());
  }
});

// Keep the existing push-notification behavior intact.
self.addEventListener("push", (event) => {
  let data = {};
  try { data = event.data ? event.data.json() : {}; } catch (_) {}
  const title = data.title || "SemsemA Chat 💜";
  const options = {
    body: data.body || "وصلك إشعار جديد",
    data: { url: data.url || "/SEMSEM/room.html" },
    tag: data.tag || "semsema-notification",
    renotify: true
  };
  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  const target = new URL(event.notification.data?.url || "/SEMSEM/room.html", self.location.origin).href;
  event.waitUntil((async () => {
    const windows = await clients.matchAll({ type: "window", includeUncontrolled: true });
    for (const client of windows) {
      if ("focus" in client) {
        await client.focus();
        if ("navigate" in client) await client.navigate(target);
        return;
      }
    }
    await clients.openWindow(target);
  })());
});
