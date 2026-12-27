// التطبيق انتقل: امسح النسخة القديمة المحفوظة في الجهاز وألغ عملها بدون إنترنت. ملفات المستخدم ما تتأثر.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('ijaz-')).map(k => caches.delete(k)))).then(() => self.registration.unregister())));
