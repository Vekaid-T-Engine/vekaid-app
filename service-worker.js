const NET_TIMEOUT=4000;
const CACHE='vekaid-shell-v23-release-23501-command-search-motion1-premium2-nav1-csp1-i18n2-perf2-net2-i18n3-refresh2-offline-abort1-dock1-gesture1-vek1-touch2-shellfirst1-navsync1-premium4-ai1-ollama1-liveauto1-pair3-brief3-academy-l10n1';
const SHELL=['./','./index.html','./manifest.webmanifest?v=official-icon-1','./v23.css?v=23.50.1-motion2','./v23-data.js?v=1','./briefing-refresh.js?v=3','./v23-core.js?v=23.50.1-brief3','./shell/legacy-workspace.js?v=2','./shell/motion-engine.js?v=1','./shell/intelligence-engine.js?v=2','./shell/intelligence-navigation.js?v=1','./shell/v20-field-engine.js?v=1','./shell/workspace-engine.js?v=1','./shell/display-mode.js?v=1','./shell/reviewed-lab-fr.js?v=1','./shell/touch-guard.js?v=2','./shell/keyboard-engine.js?v=1','./navigation-history.js?v=1','./security-center.js?v=3','./guardian-dashboard.js?v=4','./code-locales.js?v=1','./code-intelligence.js?v=3','./live-locales.js?v=4','./autonomy-engine.js','./autonomy-diagnostic.js?v=2','./live-intelligence.js?v=13','./accessibility.js?v=23.50.1','./locale-lessons.js?v=23.50.1','./locale-lab.js?v=23.50.1','./certifications.js?v=23.50.1','./playbook.js?v=23.50.1','./playbook.md','./assets/v20-field.jpg?v=1','./apple-touch-icon.png?v=official-icon-1','./icon-192.png?v=official-icon-1','./icon-512.png?v=official-icon-1','./icon-maskable-512.png?v=official-icon-1','./locales/en.json?v=23.50.1','./locales/de.json?v=23.50.1','./locales/zh-Hans.json?v=23.50.1','./locales/es.json?v=23.50.1','./locales/it.json?v=23.50.1','./locales/pt.json?v=23.50.1','./locales/ja.json?v=23.50.1','./locales/ko.json?v=23.50.1','./locales/ar.json?v=23.50.1','./locales/ru.json?v=23.50.1','./locales/hi.json?v=23.50.1','./locales/tr.json?v=23.50.1','./locales/vi.json?v=23.50.1','./locales/nl.json?v=23.50.1','./locales/id.json?v=23.50.1'];
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL.map(u=>new Request(u,{cache:'reload'})))).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('vekaid-shell-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{
  const r=e.request;if(r.method!=='GET')return;
  const u=new URL(r.url);if(u.origin!==self.location.origin)return;
  // Independent demos must never use the PWA shell cache or offline fallback.
  if(u.pathname.startsWith(new URL('./demos/',self.registration.scope).pathname))return;
  if(u.pathname.endsWith('/daily-briefing.json')||u.pathname.endsWith('/release.json'))return;
  const appAsset=u.pathname.endsWith('/index.html')||u.pathname.endsWith('/v23.css')||u.pathname.endsWith('/security-center.js')||u.pathname.endsWith('/guardian-dashboard.js')||u.pathname.endsWith('/v23-core.js')||u.pathname.endsWith('/v23-data.js')||u.pathname.endsWith('/briefing-refresh.js')||u.pathname.includes('/shell/')||u.pathname.endsWith('/navigation-history.js')||u.pathname.endsWith('/code-locales.js')||u.pathname.endsWith('/code-intelligence.js')||u.pathname.endsWith('/live-locales.js')||u.pathname.endsWith('/live-intelligence.js')||u.pathname.endsWith('/locale-lessons.js')||u.pathname.endsWith('/playbook.js')||u.pathname.endsWith('/playbook.md')||u.pathname.endsWith('/certifications.js')||u.pathname.endsWith('/manifest.webmanifest')||r.mode==='navigate';
  // The installed shell is an atomic release. Never block its navigation on a network
  // request, or mix a newer HTML document with older precached scripts.
  const scope=new URL(self.registration.scope);
  const shellNavigation=r.mode==='navigate'&&(u.pathname===scope.pathname||u.pathname===new URL('./index.html',scope).pathname);
  if(shellNavigation){
    const probe=async()=>{const controller=new AbortController();const timer=setTimeout(()=>controller.abort(),NET_TIMEOUT);try{const res=await fetch(r,{cache:'no-store',signal:controller.signal});if(res.ok)await res.arrayBuffer()}catch{}finally{clearTimeout(timer)}};
    if(self.navigator.onLine!==false)e.waitUntil(probe());
    e.respondWith(caches.open(CACHE).then(async c=>(await c.match('./index.html'))||(await c.match('./'))||fetch(r)));
    return;
  }
  // Serve the exact precached release assets without waiting for a stalled network.
  // New release files are installed together by the next service worker.
  const installedAsset=SHELL.some(p=>new URL(p,scope).href===u.href);
  if(installedAsset){e.respondWith(caches.open(CACHE).then(async c=>(await c.match(r))||fetch(r)));return;}
  if(appAsset){
    // Network-first with a timeout: on a network that hangs instead of failing ("lie-fi"), serve the
    // cached copy after NET_TIMEOUT ms; the stalled request is aborted when a cached fallback exists.
    // The timer covers the whole body (app assets are small), so headers followed by a stalled body
    // also fall back to the cache.
    const cached=()=>caches.match(r).then(x=>x||(r.mode==='navigate'?caches.match('./index.html'):undefined));
    // Serve cached navigation immediately when the browser reports offline.
    if(r.mode==='navigate'&&self.navigator.onLine===false){e.respondWith(cached().then(x=>x||Response.error()));return;}
    let timer;
    const controller=new AbortController();
    const net=fetch(r,{cache:'no-store',signal:controller.signal}).then(res=>!res||!res.ok?res:res.arrayBuffer().then(body=>{const full=new Response(body,{status:res.status,statusText:res.statusText,headers:res.headers});e.waitUntil(caches.open(CACHE).then(c=>c.put(r,full.clone())));return full}));
    net.finally(()=>clearTimeout(timer)).catch(()=>{});
    const onError=net.catch(()=>cached().then(x=>x||Response.error()));
    const onTimeout=new Promise(ok=>{timer=setTimeout(ok,NET_TIMEOUT)}).then(cached).then(x=>{if(x){controller.abort();return x}return onError});
    e.waitUntil(net.catch(()=>{}));
    e.respondWith(Promise.race([onError,onTimeout]));
    return;
  }
  e.respondWith(caches.match(r).then(c=>c||fetch(r).then(res=>{if(res&&res.ok)caches.open(CACHE).then(k=>k.put(r,res.clone()));return res})));
});