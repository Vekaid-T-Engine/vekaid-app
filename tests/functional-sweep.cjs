// Browser sweep: open every dock panel, activate every button/row one level deep, and every legacy
// desktop tab. Fails on page errors, console errors, CSP violations, horizontal overflow, or
// serious/critical axe-core violations in any reached state. Chromium only (Playwright).
const {chromium}=require('playwright'),axe=require('axe-core'),fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.cwd();
const types={'.js':'application/javascript','.css':'text/css','.html':'text/html','.json':'application/json','.png':'image/png','.jpg':'image/jpeg','.md':'text/markdown','.pdf':'application/pdf','.webmanifest':'application/manifest+json'};
const server=http.createServer((req,res)=>{const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname.replace(/^\/vekaid-app/,'').replace(/\/$/,'/index.html'));if(!p.startsWith(root+path.sep)||!fs.existsSync(p)||!fs.statSync(p).isFile()){res.writeHead(404);return res.end()}res.setHeader('Content-Type',types[path.extname(p)]||'application/octet-stream');res.end(fs.readFileSync(p))});
const AXE_TAGS=['wcag2a','wcag2aa','wcag21aa','wcag22aa'];
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port+'/vekaid-app/';let b;const problems=[];let states=0,actions=0;
try{b=await chromium.launch();
  const page=async vp=>{const ctx=await b.newContext({viewport:vp,reducedMotion:'reduce',acceptDownloads:true});await ctx.route(u=>!u.href.startsWith(base),r=>r.fulfill({status:503,body:''})); // deterministic: no live third-party calls (GitHub API rate limits); the app must show its unavailable state
    const p=await ctx.newPage();const where={now:'load'};
    await p.addInitScript(()=>document.addEventListener('securitypolicyviolation',e=>console.error('CSP violation: '+e.violatedDirective+' '+e.blockedURI)));
    p.on('pageerror',e=>problems.push(where.now+' pageerror: '+e.message));
    p.on('console',m=>{if(m.type()!=='error')return;const external=!(m.location()?.url||'').startsWith(base);if(external&&m.text().startsWith('Failed to load resource'))return;problems.push(where.now+' console: '+m.text().slice(0,200))});
    p.on('dialog',d=>d.dismiss());p.on('popup',w=>w.close().catch(()=>{}));
    await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);return {ctx,p,where}};
  const check=async(p,where,label,a11y=true)=>{states++;const o=await p.evaluate(()=>document.documentElement.scrollWidth-innerWidth);if(o>1)problems.push(label+': horizontal overflow '+o+'px');
    if(!a11y)return;await p.evaluate(axe.source);const r=await p.evaluate(async t=>(await axe.run(document,{runOnly:{type:'tag',values:t}})).violations.filter(v=>v.impact==='serious'||v.impact==='critical').map(v=>v.id+' ('+v.nodes.length+')'),AXE_TAGS);
    if(r.length)problems.push(label+': axe '+r.join(', '))};
  // Mobile: dock panels and one level of actions.
  {const {ctx,p,where}=await page({width:390,height:844});const dock=p.locator('.v23-dock button');const sel='.v23-layer:not([hidden]) .v23-body :is(button.v23-row,button.v23-btn)';
   for(let d=0;d<await dock.count();d++){where.now='dock'+d;await dock.nth(d).click();await p.waitForTimeout(150);await check(p,where,where.now);
     const n=await p.locator(sel).count();
     for(let i=0;i<n;i++){await dock.nth(d).click();await p.waitForTimeout(120);const btn=p.locator(sel).nth(i);if(!(await btn.isVisible().catch(()=>false)))continue;
       const text=((await btn.textContent())||'').trim().slice(0,40);if(/refresh|actualiser|recharger/i.test(text))continue; // reloads the page
       where.now='dock'+d+' > '+text;actions++;await btn.click({timeout:3000}).catch(e=>problems.push(where.now+': not clickable ('+e.message.split('\n')[0]+')'));await p.waitForTimeout(200);await check(p,where,where.now,i%3===0)}}
   await ctx.close()}
  // Desktop: legacy rail tabs.
  {const {ctx,p,where}=await page({width:1280,height:900});if(await p.locator('#iexit').isVisible()){where.now='intel.exit';await p.locator('#iexit').click();actions++}
   const tabs=await p.evaluate(()=>[...document.querySelectorAll('.railnav [data-tab]')].map(b=>b.dataset.tab));
   for(const t of tabs){where.now='legacy.'+t;actions++;await p.locator('.railnav [data-tab="'+t+'"]').click();await p.waitForTimeout(150);
     assert(await p.evaluate(t=>document.getElementById(t)?.classList.contains('active'),t),'legacy tab '+t+' did not activate');await check(p,where,where.now)}
   await ctx.close()}
  console.log(JSON.stringify({states,actions,problems},null,1));
  assert.deepEqual(problems,[],problems.length+' problem(s) found');
  console.log('PASS functional sweep: '+actions+' actions, '+states+' states, no errors, no CSP violation, no overflow, no serious axe violation');
}finally{await b?.close();server.close()}})().catch(e=>{console.error(e.message);process.exitCode=1});
