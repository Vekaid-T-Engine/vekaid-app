// Browser regression: a service-worker update must keep user data and retire the previous shell cache.
// Simulates the installed "previous release" by serving the same tree with the previous cache name,
// then serves the current service worker to the same persistent profile (Chromium only).
const {chromium}=require('playwright'),fs=require('node:fs'),os=require('node:os'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.cwd();const sw=fs.readFileSync(path.join(root,'service-worker.js'),'utf8');
const current=sw.match(/const CACHE='([^']+)'/)[1];const previous='vekaid-shell-v23-migration-previous';
let phase='old',hung=0;const downHits=[];
const types={'.js':'application/javascript','.css':'text/css','.html':'text/html','.json':'application/json','.png':'image/png','.jpg':'image/jpeg','.md':'text/markdown','.webmanifest':'application/manifest+json'};
const server=http.createServer((req,res)=>{if(phase==='down'){downHits.push(req.url);req.socket.destroy();return} // offline: every connection is cut (network error, as in airplane mode)
const u=new URL(req.url,'http://localhost');const p=path.resolve(root,'.'+u.pathname.replace(/^\/vekaid-app/,'').replace(/\/$/,'/index.html'));if(!p.startsWith(root+path.sep)||!fs.existsSync(p)||!fs.statSync(p).isFile()){res.writeHead(404);return res.end()}res.setHeader('Content-Type',types[path.extname(p)]||'application/octet-stream');res.setHeader('Cache-Control','no-store');
  if(phase==='liefi'&&/^\/vekaid-app\/(index\.html)?$/.test(u.pathname)){hung++;return} // accept the request, never answer
  if(phase==='liefi-body'&&/^\/vekaid-app\/(index\.html)?$/.test(u.pathname)){hung++;res.writeHead(200,{'Content-Type':'text/html'});res.write('<!doctype html><html><head>');return} // headers, then a stalled body
  if(path.basename(p)==='service-worker.js'&&phase==='old')return res.end(sw.replace(current,previous));res.end(fs.readFileSync(p))});
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port+'/vekaid-app/';const dir=fs.mkdtempSync(path.join(os.tmpdir(),'vekaid-pwa-'));let ctx;
try{ctx=await chromium.launchPersistentContext(dir,{viewport:{width:390,height:844},reducedMotion:'reduce'});let p=ctx.pages()[0]||await ctx.newPage();
  await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
  await p.evaluate(()=>navigator.serviceWorker.ready);await p.reload();await p.waitForFunction(()=>navigator.serviceWorker.controller);
  assert(await p.evaluate(k=>caches.has(k),previous),'previous shell cache installed');
  // User data written under the previous release.
  await p.evaluate(()=>{localStorage.setItem('vekaid.atlas.v5.offline',JSON.stringify({version:5,tasks:[{id:'mig-1',title:'Mission avant mise à jour',status:'todo',created:'2026-11-29T00:00:00.000Z'}],cooldowns:{}}));localStorage.setItem('vekaid.locale','ja')});
  await p.evaluate(()=>new Promise((ok,ko)=>{const r=indexedDB.open('vekaid-v23',2);r.onsuccess=()=>{const db=r.result;if(!db.objectStoreNames.contains('meta')){db.close();return ko(Error('meta store missing'))}const tx=db.transaction('meta','readwrite');tx.objectStore('meta').put({id:'migration-probe',data:{ok:true}});tx.oncomplete=()=>{db.close();ok()};tx.onerror=()=>ko(tx.error)};r.onerror=()=>ko(r.error)}));
  await p.close();
  // Release update.
  phase='new';p=await ctx.newPage();await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
  await p.evaluate(async()=>{const r=await navigator.serviceWorker.getRegistration();await r.update()});
  await p.waitForFunction(k=>caches.keys().then(x=>x.includes(k)),current,{timeout:20000});
  await p.waitForFunction(k=>caches.keys().then(x=>!x.includes(k)),previous,{timeout:20000});
  await p.reload();await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
  const tasks=await p.evaluate(()=>JSON.parse(localStorage.getItem('vekaid.atlas.v5.offline')).tasks);
  assert.equal(tasks[0].title,'Mission avant mise à jour','localStorage missions survive the update');
  assert.equal(await p.evaluate(()=>localStorage.getItem('vekaid.locale')),'ja','language preference survives');
  const probe=await p.evaluate(()=>new Promise((ok,ko)=>{const r=indexedDB.open('vekaid-v23',2);r.onsuccess=()=>{const g=r.result.transaction('meta').objectStore('meta').get('migration-probe');g.onsuccess=()=>{r.result.close();ok(g.result)};g.onerror=()=>ko(g.error)}}));
  assert.deepEqual(probe?.data,{ok:true},'IndexedDB records survive the update');
  const shell=await p.evaluate(k=>caches.open(k).then(c=>c.keys()).then(k=>k.map(r=>new URL(r.url).pathname+new URL(r.url).search)),current);
  assert(shell.some(u=>u.includes('navigation-history.js')),'new module precached');
  // Offline start from the updated shell.
  // Offline start: wait until the updated worker is fully activated and controls the page, then require
  // the app to boot from the cache. Pending requests are printed if the offline start hangs (diagnosis).
  await p.waitForFunction(()=>navigator.serviceWorker.controller?.state==='activated',null,{timeout:15000});
  const pending=new Set;p.on('request',r=>pending.add(r.url()));p.on('requestfinished',r=>pending.delete(r.url()));p.on('requestfailed',r=>pending.delete(r.url()));
  // Server-side offline rather than ctx.setOffline: Playwright 1.56 / Chromium 141 offline emulation
  // intermittently stalled the navigation before the worker answered (seen in CI, not reproducible locally).
  // Cold start in a new tab, as when the installed app is opened offline; it must be answered by the
  // worker. CI diagnosis (headless shell 141): with an accept-then-reset outage the navigation could stay
  // pending although the worker was alive with the shell cached and one request reached the server.
  // Airplane mode: stop listening and drop every open connection, so each request fails with a refused
  // connection (no accept-then-reset, which Chromium may silently retry on reused keep-alive sockets).
  const port=server.address().port;await new Promise(r=>{server.close(()=>r());server.closeAllConnections?.()});
  phase='down';let cold;
  const started=Date.now(),offlineEvents=[];
  const record=(event,detail={})=>{if(offlineEvents.length<32)offlineEvents.push({ms:Date.now()-started,event,...detail})};
  try{cold=await ctx.newPage();
    cold.on('request',r=>{pending.add(r.url());if(r.url()===base&&r.isNavigationRequest())record('document-request')});
    cold.on('response',r=>{if(r.url()===base&&r.request().isNavigationRequest())record('document-response',{status:r.status(),fromServiceWorker:r.fromServiceWorker()})});
    cold.on('requestfinished',r=>{pending.delete(r.url());if(r.url()===base&&r.isNavigationRequest())record('document-finished')});
    cold.on('requestfailed',r=>{pending.delete(r.url());if(r.url()===base&&r.isNavigationRequest())record('document-failed',{error:r.failure()?.errorText})});
    cold.on('framenavigated',frame=>{if(frame===cold.mainFrame()&&frame.url()===base)record('document-committed')});
    cold.on('domcontentloaded',()=>record('domcontentloaded'));
    cold.on('load',()=>record('load'));
    const res=await cold.goto(base,{waitUntil:'domcontentloaded',timeout:20000});
    assert(res&&res.fromServiceWorker(),'offline start served by the service worker');
    await cold.waitForFunction(()=>document.documentElement.dataset.vekaidVersion,null,{timeout:15000})}
  catch(e){
    // Diagnosis for the intermittent CI stall: is the worker alive, can it reach its caches, what hit the server?
    console.error('offline start document timeline:',JSON.stringify(offlineEvents));
    console.error('offline start pending requests:',[...pending]);console.error('server hits during the outage:',downHits);
    const workers=ctx.serviceWorkers();console.error('service workers:',workers.map(w=>w.url()));
    for(const w of workers){const probe=await Promise.race([w.evaluate(async()=>({caches:await caches.keys(),index:!!(await caches.match('./index.html')),root:!!(await caches.match(new Request(self.registration.scope)))})).catch(x=>'evaluate failed: '+x.message),new Promise(r=>setTimeout(()=>r('worker did not answer within 5 s'),5000))]);console.error('worker probe:',JSON.stringify(probe))}
    throw e}
  assert.equal(await cold.evaluate(()=>typeof window.VEKAID_NAVIGATION),'object','updated shell works offline');await cold.close();
  await new Promise((ok,ko)=>{server.once('error',ko);server.listen(port,'127.0.0.1',ok)});phase='new';
  // Lie-fi: the network accepts the navigation but never answers. The worker must serve the cached
  // shell after its timeout instead of leaving a blank page.
  phase='liefi';
  const t0=Date.now();await p.reload({waitUntil:'domcontentloaded',timeout:15000});await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion,null,{timeout:15000});
  const liefiMs=Date.now()-t0;assert(hung>0,'the navigation request reached the hanging network ('+hung+')');assert(liefiMs<12000,'cached shell served after the network timeout ('+liefiMs+' ms)');
  // Lie-fi variant: headers arrive, then the body stalls.
  phase='liefi-body';const hungBefore=hung;const t1=Date.now();await p.reload({waitUntil:'domcontentloaded',timeout:15000});await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion,null,{timeout:15000});
  const stallMs=Date.now()-t1;assert(hung>hungBefore,'the stalled-body request was made');assert(stallMs<12000,'cached shell served when the body stalls ('+stallMs+' ms)');
  phase='new';
  console.log('PASS service-worker update keeps localStorage, IndexedDB and preferences; previous cache retired; offline start OK; lie-fi start '+liefiMs+' ms, stalled body '+stallMs+' ms');
}finally{await ctx?.close();server.closeAllConnections?.();server.close();fs.rmSync(dir,{recursive:true,force:true})}})().catch(e=>{console.error(e);process.exitCode=1});
