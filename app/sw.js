/* Changeable: shows alerts sent by the relay. It stores nothing and does not touch how the page loads */
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('push', e => {
  let m = {}; try { m = e.data.json() } catch (x) {}
  e.waitUntil(self.registration.showNotification(m.title || 'Changeable', { body: m.body || 'Open the app for the latest forecast.', icon: 'icon-192.png', tag: m.tag || 'alert', data: { url: m.url || './' } }));
});
self.addEventListener('notificationclick', e => {
  e.notification.close();
  const u = new URL(e.notification.data?.url || './', self.registration.scope), url = u.href.startsWith(self.registration.scope) ? u.href : self.registration.scope;
  e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(async L => {
    const c = L.find(q => q.url.startsWith(self.registration.scope)); if (!c) return self.clients.openWindow(url);
    await c.focus(); try { c.postMessage({ hash: u.hash }) } catch (x) {}
  }));
});
