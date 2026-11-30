// Browser regression: back navigation, mission import protection and launch layout stability.
// Chromium only (Playwright). WebKit / physical iPhone remain separate evidence.
const {chromium}=require('playwright'),fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.cwd();
const types={'.js':'application/javascript','.css':'text/css','.html':'text/html','.json':'application/json','.png':'image/png','.jpg':'image/jpeg','.md':'text/markdown','.webmanifest':'application/manifest+json'};
const server=http.createServer((req,res)=>{const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname.replace(/^\/vekaid-app/,'').replace(/\/$/,'/index.html'));if(!p.startsWith(root+path.sep)||!fs.existsSync(p)||!fs.statSync(p).isFile()){res.writeHead(404);return res.end()}res.setHeader('Content-Type',types[path.extname(p)]||'application/octet-stream');res.end(fs.readFileSync(p))});
const layers=p=>p.evaluate(()=>document.querySelectorAll('body > .v23-layer').length);
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port+'/vekaid-app/';let b;const results=[];
try{b=await chromium.launch();
  // 1. Back gesture closes panels one by one and never leaves the app.
  {const p=await b.newPage({viewport:{width:390,height:844},reducedMotion:'reduce'});const errors=[];p.on('pageerror',e=>errors.push(e.message));
   await p.goto('about:blank');await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
   const dock=p.locator('.v23-dock button');
   await dock.nth(2).click();await p.locator('#academy-open').click();await p.locator('#aclist').waitFor();
   assert.equal(await layers(p),2,'Learn + Academy open');
   await p.goBack();await p.waitForTimeout(250);
   assert(p.url().startsWith(base),'first back stays in VEKAID');assert.equal(await layers(p),1,'first back closes Academy only');
   await p.locator('#academy-open').waitFor();
   assert(await p.evaluate(()=>document.activeElement?.id==='academy-open'),'focus returns to the opener');
   await p.goBack();await p.waitForTimeout(250);
   assert(p.url().startsWith(base),'second back stays in VEKAID');assert.equal(await layers(p),0,'second back closes Learn');
   results.push('back closes stacked panels in order');
   // 2. Closing in the UI consumes the history entry (next back is not swallowed).
   await dock.nth(3).click();await p.waitForTimeout(150);assert.equal(await layers(p),1);
   await p.locator('.v23-layer:not([hidden]) .v23-close').click();await p.waitForTimeout(250);
   assert.equal(await layers(p),0);assert.equal(await p.evaluate(()=>window.VEKAID_NAVIGATION.depth()),0);
   assert.equal(await p.evaluate(()=>history.state?.vekaidLayer||0),0,'history entry consumed after UI close');
   await dock.nth(1).click();await p.waitForTimeout(150);await p.keyboard.press('Escape');await p.waitForTimeout(250);
   assert.equal(await p.evaluate(()=>history.state?.vekaidLayer||0),0,'history entry consumed after Escape');
   results.push('UI close and Escape keep history in sync');
   // 3. Switching dock tabs never accumulates history entries.
   for(const i of [0,1,2,3,4,0])await dock.nth(i).click();await p.waitForTimeout(300);
   assert.equal(await layers(p),1);assert.equal(await p.evaluate(()=>window.VEKAID_NAVIGATION.depth()),1,'dock switches keep a single panel entry');
   await p.goBack();await p.waitForTimeout(250);assert.equal(await layers(p),0);assert(p.url().startsWith(base));
   results.push('dock switches do not pile up entries');
   // 4. Reload with panels open, then forward: no back press is wasted.
   await dock.nth(2).click();await p.locator('#academy-open').click();await p.locator('#aclist').waitFor();
   await p.reload();await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);await p.waitForTimeout(400);
   assert.equal(await p.evaluate(()=>history.state?.vekaidLayer||0),0,'reload returns to the base entry');
   await p.locator('.v23-dock button').nth(2).click();await p.waitForTimeout(200);assert.equal(await layers(p),1);
   await p.goBack();await p.waitForTimeout(300);assert.equal(await layers(p),0,'one back closes the panel after reload');
   await p.goForward().catch(()=>{});await p.waitForTimeout(400);
   assert.equal(await p.evaluate(()=>history.state?.vekaidLayer||0),0,'forward onto a panel entry without panel is skipped');
   results.push('reload and forward leave no dead back presses');
   assert.deepEqual(errors,[],'no page errors');await p.close()}
  // 5. Importing missions asks before replacing and keeps a local backup.
  {const p=await b.newPage({viewport:{width:1280,height:900},reducedMotion:'reduce'});await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
   await p.evaluate(()=>document.querySelector('[data-tab="missions"]').click());
   await p.fill('#taskTitle','Mission existante de test');await p.locator('#taskTitle').press('Enter');
   const stored=()=>p.evaluate(()=>JSON.parse(localStorage.getItem('vekaid.atlas.v5.offline')||'{}').tasks||[]);
   const before=await stored();assert(before.some(t=>t.title==='Mission existante de test'),'fixture mission saved');
   const file={name:'import.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({schema:'vekaid.atlas.tasks.v1',tasks:[{id:'imp-1',title:'Mission importée',status:'todo',created:'2026-11-29T00:00:00.000Z'}]}))};
   p.once('dialog',d=>d.dismiss());await p.setInputFiles('#importTasks',file);await p.waitForTimeout(300);
   assert.deepEqual(await stored(),before,'dismissed confirmation keeps existing missions');
   assert.match(await p.textContent('#taskMessage'),/annulé/);
   p.once('dialog',d=>d.accept());await p.setInputFiles('#importTasks',file);await p.waitForTimeout(300);
   const after=await stored();assert.equal(after.length,1);assert.equal(after[0].title,'Mission importée');
   const backup=await p.evaluate(()=>JSON.parse(localStorage.getItem('vekaid.atlas.v5.offline.before-import')));
   assert.deepEqual(backup.backups[0].tasks,before,'previous missions kept as backup');
   for(let i=0;i<3;i++){p.once('dialog',d=>d.accept());await p.setInputFiles('#importTasks',file);await p.waitForTimeout(250)}
   const rotated=await p.evaluate(()=>JSON.parse(localStorage.getItem('vekaid.atlas.v5.offline.before-import')).backups);
   assert.equal(rotated.length,1,'identical re-imports create no extra backup');assert.deepEqual(rotated[0].tasks,before,'original list still recoverable after repeated imports');
   assert.match(await p.textContent('#taskMessage'),/identique/);
   results.push('mission import confirms and keeps a backup');await p.close()}
  // 6. Launch layout stability: late body styles must not shift the shell (was CLS 1.27 on mobile).
  {const p=await b.newPage({viewport:{width:390,height:844}});await p.addInitScript(()=>{window.__cls=0;new PerformanceObserver(l=>{for(const e of l.getEntries())if(!e.hadRecentInput)window.__cls+=e.value}).observe({type:'layout-shift',buffered:true})});
   await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);await p.waitForTimeout(1500);
   const cls=await p.evaluate(()=>window.__cls);assert(cls<0.15,'mobile launch CLS '+cls.toFixed(3)+' must stay below 0.15');
   results.push('mobile launch CLS '+cls.toFixed(3));await p.close()}
  console.log(results.map(x=>'PASS '+x).join('\n'));
}finally{await b?.close();server.close()}})().catch(e=>{console.error(e);process.exitCode=1});
