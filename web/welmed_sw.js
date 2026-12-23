// ============================================================
// WelMed Service Worker  (welmed_sw.js)
// Placed in /web/welmed_sw.js  → served at https://localhost/welmed_sw.js
//
// Responsibilities:
//   1. Receive showNotification requests from the Flutter app
//      (via ServiceWorkerRegistration.showNotification).
//   2. Show native browser/OS Toast Notifications even when the
//      WelMed tab is in the background or minimised.
//   3. On notification click, focus the WelMed tab and route to
//      the correct screen by appending the payload as a hash.
// ============================================================

const CACHE_NAME = 'welmed-sw-v1';

// ── Install & Activate ──────────────────────────────────────────────────────
self.addEventListener('install', (event) => {
  self.skipWaiting(); // activate immediately
});

self.addEventListener('activate', (event) => {
  event.waitUntil(clients.claim()); // take control of all tabs
});

// ── Notification click handler ──────────────────────────────────────────────
// When the user clicks a WelMed notification, focus the app tab
// and post a message so the Flutter app can navigate to the right screen.
self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  const data    = event.notification.data || {};
  const payload = data.payload || 'checklist';

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true })
      .then((clientList) => {
        // If a WelMed tab is already open, focus it and send a message
        for (const client of clientList) {
          if (client.url.includes(self.registration.scope)) {
            client.focus();
            client.postMessage({ type: 'NOTIFICATION_TAP', payload });
            return;
          }
        }
        // Otherwise open a new tab
        return clients.openWindow(`/?notif=${payload}`);
      })
  );
});

// ── Push event (for future server-sent push notifications) ──────────────────
// This handler fires when the server sends a Web Push message.
// Currently unused (WelMed is offline-first), but wired up for future use.
self.addEventListener('push', (event) => {
  if (!event.data) return;

  let data = {};
  try { data = event.data.json(); } catch (_) { return; }

  const title   = data.title   || 'WelMed';
  const body    = data.body    || '';
  const payload = data.payload || 'checklist';
  const isAlarm = data.isAlarm || false;

  const options = {
    body,
    icon:             '/icons/Icon-192.png',
    badge:            '/icons/Icon-192.png',
    tag:              `welmed-${payload}`,
    renotify:         true,
    data:             { payload, isAlarm },
    vibrate:          isAlarm ? [200, 100, 200, 100, 200] : [200],
    requireInteraction: isAlarm,
  };

  event.waitUntil(
    self.registration.showNotification(title, options)
  );
});

// ── Message handler (from Flutter app via postMessage) ──────────────────────
// The Flutter app can post { type: 'SHOW_NOTIFICATION', ... } to trigger
// a notification from the Service Worker context (background-tab-safe).
self.addEventListener('message', (event) => {
  const msg = event.data || {};

  if (msg.type === 'SHOW_NOTIFICATION') {
    const { title, body, payload, isAlarm } = msg;

    const options = {
      body:               body    || '',
      icon:               '/icons/Icon-192.png',
      badge:              '/icons/Icon-192.png',
      tag:                `welmed-${payload || 'general'}`,
      renotify:           true,
      data:               { payload: payload || 'checklist', isAlarm: !!isAlarm },
      vibrate:            isAlarm ? [200, 100, 200, 100, 200] : [200],
      requireInteraction: !!isAlarm,
    };

    self.registration.showNotification(title || 'WelMed', options);
  }
});
