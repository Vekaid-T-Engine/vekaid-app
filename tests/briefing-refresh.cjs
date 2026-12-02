// Browser test of the on-demand briefing button. GitHub is replaced by a scripted fake of the public API
// (runs, jobs, data branch) so every real state and failure mode is reproducible; the real end-to-end run
// is verified separately after deployment. Chromium only (Playwright); delays shortened with
// window.VEKAID_BRIEFING_TIMING (the production code path is otherwise identical).
const {chromium}=require('playwright'),fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.cwd();
const types={'.js':'application/javascript','.css':'text/css','.html':'text/html','.json':'application/json','.png':'image/png','.jpg':'image/jpeg','.md':'text/markdown','.webmanifest':'application/manifest+json'};
const server=http.createServer((req,res)=>{const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname.replace(/^\/vekaid-app/,'').replace(/\/$/,'/index.html'));if(!p.startsWith(root+path.sep)||!fs.existsSync(p)||!fs.statSync(p).isFile()){res.writeHead(404);return res.end()}res.setHeader('Content-Type',types[path.extname(p)]||'application/octet-stream');res.end(fs.readFileSync(p))});
const pages=JSON.parse(fs.readFileSync(path.join(root,'daily-briefing.json'),'utf8'));
const liveEdition={...pages,generatedAt:new Date().toISOString(),items:[{...pages.items[0],title:'Édition à la demande — test',url:'https://example.org/advisory-test',ids:['CVE-2026-000001'],translations:{}}]};
const status=(s,extra={})=>({status:s,conclusion:null,...extra});
function fakeGitHub(ctx,scenario){
  const S={phase:'none',runCreated:0,calls:[],...scenario};
  const json=(route,body,code=200,headers={})=>route.fulfill({status:code,contentType:'application/json',headers:{'access-control-allow-origin':'*','access-control-expose-headers':'x-ratelimit-remaining,x-ratelimit-reset',...headers},body:JSON.stringify(body)});
  ctx.route('https://github.com/**',r=>r.fulfill({status:200,contentType:'text/html',body:'<title>GitHub</title>'}));
  ctx.route('https://api.github.com/**',async route=>{
    const u=new URL(route.request().url());S.calls.push(u.pathname+u.search);
    if(S.offline)return route.abort('internetdisconnected');
    if(S.limited)return json(route,{message:'API rate limit exceeded'},403,{'x-ratelimit-remaining':'0','x-ratelimit-reset':String(Math.floor(Date.now()/1000))});
    if(u.pathname.endsWith('/contents/daily-briefing.json')){if(S.liveDelay)await new Promise(r=>setTimeout(r,S.liveDelay));return S.published?route.fulfill({status:200,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:JSON.stringify(liveEdition)}):json(route,{message:'Not Found'},404);}
    if(u.pathname.endsWith('/contents/refresh-status.json'))return S.outcome?route.fulfill({status:200,contentType:'application/json',headers:{'access-control-allow-origin':'*'},body:JSON.stringify({outcome:S.outcome,runId:4242})}):json(route,{message:'Not Found'},404);
    const run={id:4242,event:'issues',display_title:'[veille] Actualiser la veille mondiale',html_url:'https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/4242',created_at:new Date(S.runCreated).toISOString(),triggering_actor:{login:'Vekaid-T-Engine'}};
    const other={...run,id:999,display_title:'Unrelated issue'};
    if(/\/workflows\/briefing-refresh\.yml\/runs$/.test(u.pathname)){const body={workflow_runs:S.phase==='none'?[other]:[other,run]};const tag='"'+S.phase+'"';S.full=(S.full||0)+1;if(route.request().headers()['if-none-match']===tag){S.notModified=(S.notModified||0)+1;S.full--;return route.fulfill({status:304,headers:{'access-control-allow-origin':'*',etag:tag}})}return json(route,body,200,{etag:tag,'access-control-expose-headers':'etag,x-ratelimit-remaining,x-ratelimit-reset'})}
    if(/\/actions\/runs\/4242$/.test(u.pathname)){const st=S.phase==='queued'?'queued':S.phase==='done'?'completed':'in_progress';return json(route,{...run,status:st,conclusion:S.phase==='done'?S.conclusion:null})}
    if(/\/actions\/runs\/4242\/jobs/.test(u.pathname)){
      const jobs={queued:[],research:[{name:'Demande reçue',status:'completed',conclusion:'success'},{name:'Recherche et vérification',...status('in_progress'),steps:[{name:'research-sources',status:'in_progress'}]}],
        verify:[{name:'Recherche et vérification',...status('in_progress'),steps:[{name:'research-sources',status:'completed'},{name:'verify-sources',status:'in_progress'}]}],
        translate:[{name:'Recherche et vérification',status:'completed',conclusion:'success'},{name:'Traduction (ja)',...status('in_progress')}],
        publish:[{name:'Recherche et vérification',status:'completed',conclusion:'success'},{name:'Publication',...status('in_progress')}],
        done:[{name:'Demande reçue',status:'completed',conclusion:'success'},{name:'Recherche et vérification',status:'completed',conclusion:S.researchSkipped?'skipped':'success'}]}[S.phase]||[];
      return json(route,{jobs})}
    return json(route,{message:'Not Found'},404);
  });
  return S;
}
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port+'/vekaid-app/';let b;const results=[];
try{b=await chromium.launch();
  async function open(scenario,locale='fr',desktop=false){
    const ctx=await b.newContext({viewport:desktop?{width:1440,height:900}:{width:390,height:844},reducedMotion:'reduce'});const S=fakeGitHub(ctx,scenario);const p=await ctx.newPage();const errors=[];
    p.on('pageerror',e=>errors.push(e.message));const popups=[];ctx.on('page',x=>{if(x!==p)popups.push(x)});
    await p.addInitScript(l=>{localStorage.setItem('vekaid.locale',l);window.__marker='same-page';window.VEKAID_BRIEFING_TIMING={poll:400,confirm:3000,max:600000,retry:900,liveTtl:0}},locale);
    if(scenario.blockBriefingWrites)await p.addInitScript(()=>{const original=IDBObjectStore.prototype.put;IDBObjectStore.prototype.put=function(value,...args){if(this.name==='meta'&&value?.id==='daily-briefing'){window.__briefingWriteRejected=true;throw new DOMException('fixture','QuotaExceededError')}return original.call(this,value,...args)}});
    await p.goto(base);await p.waitForFunction(()=>document.documentElement.dataset.vekaidVersion);
    if(desktop)await p.locator('#desktop-briefing').click();else await p.locator('.v23-dock button').nth(3).click();await p.locator('#daily-feed .v23-briefing-refresh button').waitFor();
    const msg=()=>p.locator('#daily-feed .v23-briefing-refresh [role="status"]').getAttribute('data-state');
    const tick=async(ms=600)=>{await p.waitForTimeout(ms)};
    return {ctx,p,S,errors,popups,msg,tick}}
  // Desktop uses the same real briefing panel, not the legacy learning screen.
  {const {ctx,p,errors}=await open({},'fr',true);
   assert.equal(await p.locator('.railnav button').nth(1).getAttribute('id'),'desktop-briefing');
   assert.equal(await p.locator('#daily-feed .v23-briefing-refresh button').textContent(),'Actualiser la veille mondiale');
   await p.locator('.v23-layer .v23-close').click();
   assert.equal(await p.evaluate(()=>document.activeElement.id),'desktop-briefing');
   assert.deepEqual(errors,[]);await ctx.close();}
  {const {ctx,p,errors}=await open({published:true,liveDelay:4500,blockBriefingWrites:true});
   assert.equal(await p.locator('#daily-feed article strong').first().textContent(),liveEdition.items[0].title);
   assert.match(await p.locator('#daily-feed > .v23-note').first().textContent(),/Synchronisée/);
   assert.equal(await p.evaluate(()=>window.__briefingWriteRejected),true);
   assert.deepEqual(errors,[]);results.push('4.5s live edition renders despite IndexedDB storage rejection');await ctx.close();}
  // 1. Placement, translation, full real pipeline, new edition without reload.
  {const {ctx,p,S,errors,popups,msg,tick}=await open({});
   const order=await p.evaluate(()=>{const f=document.querySelector('#daily-feed');const k=[...f.children];return [k[0].className,k[1].className]});
   assert.deepEqual(order,['v23-note','v23-briefing-refresh'],'button directly under the publication date');
   assert.equal(await p.locator('#daily-feed .v23-briefing-refresh button').textContent(),'Actualiser la veille mondiale');
   const before=await p.locator('#daily-feed article strong').first().textContent();
   await p.locator('#daily-feed .v23-briefing-refresh button').click();await p.waitForTimeout(300);
   assert.equal(popups.length,1,'GitHub opened once');const u=new URL(popups[0].url());assert.equal(u.pathname,'/Vekaid-T-Engine/vekaid-app/issues/new');assert(u.searchParams.get('title').startsWith('[veille]'));
   assert.equal(await msg(),'confirm');
   await tick(1200);assert.equal(await msg(),'confirm','an unrelated issue run of the owner is ignored');assert((S.notModified||0)>0,'unchanged run list answered 304 (conditional request)');
   await p.locator('#daily-feed .v23-briefing-refresh button').click({force:true}).catch(()=>{});await p.waitForTimeout(200);assert.equal(popups.length,1,'double click: no second request');
   S.runCreated=Date.now();const seen=[];
   for(const ph of ['queued','research','verify','translate','publish']){S.phase=ph;await tick();seen.push(await msg())}
   assert.deepEqual(seen,['received','research','verify','translate','publish'],'states follow the real run');
   S.phase='done';S.conclusion='success';S.outcome='published';S.published=true;await tick();await p.waitForTimeout(800);
   assert.equal(await p.locator('#daily-feed .v23-briefing-refresh [role="status"]').first().getAttribute('data-state'),'published');
   assert.equal(await p.locator('#daily-feed article strong').first().textContent(),'Édition à la demande — test','new edition rendered');
   assert.notEqual(before,'Édition à la demande — test');assert.equal(await p.evaluate(()=>window.__marker),'same-page','no page reload');
   assert.match(await p.locator('#daily-feed > .v23-note').first().textContent(),/Synchronisée/,'fresh edition labelled as synchronised');
   assert(!S.calls.some(c=>/token|access_token/i.test(c)),'no token sent');assert.deepEqual(errors,[]);
   results.push('placement, popup, real stages, new edition without reload');await ctx.close()}
  // 2. Failure keeps the last valid edition. 3. Nothing new. 4. Refused (cooldown).
  for(const [name,set,expect] of [['failure',S=>{S.conclusion='failure';S.outcome='failed'},'failed'],['nothing new',S=>{S.conclusion='success';S.outcome='no-new-items'},'nothing'],['refused',S=>{S.conclusion='success';S.researchSkipped=true},'refused']]){
    const {ctx,p,S,errors,msg,tick}=await open({});const before=await p.locator('#daily-feed article strong').first().textContent();
    await p.locator('#daily-feed .v23-briefing-refresh button').click();S.runCreated=Date.now();S.phase='done';set(S);await tick();
    assert.equal(await msg(),expect,name);assert.equal(await p.locator('#daily-feed article strong').first().textContent(),before,name+': last edition kept');
    assert.equal(await p.locator('#daily-feed .v23-briefing-refresh button').isDisabled(),false,name+': can request again');assert.deepEqual(errors,[]);results.push(name+' handled');await ctx.close()}
  // 5. Rate limit and 6. lost connection: honest message, edition kept, tracking resumes.
  {const {ctx,p,S,msg,tick}=await open({});await p.locator('#daily-feed .v23-briefing-refresh button').click();
   S.limited=true;await tick();assert.equal(await msg(),'limited');S.limited=false;S.offline=true;await tick(1500);assert.equal(await msg(),'offline');
   S.offline=false;S.runCreated=Date.now();S.phase='research';await tick(1500);assert.equal(await msg(),'research','tracking resumes after the outage');
   assert(await p.locator('#daily-feed article').count()>0,'edition still displayed');results.push('rate limit and outage handled, tracking resumes');await ctx.close()}
  // 7. Unconfirmed request expires honestly. 8. Japanese and Arabic labels.
  {const {ctx,p,msg,tick}=await open({});await p.locator('#daily-feed .v23-briefing-refresh button').click();await tick(3800);assert.equal(await msg(),'noreq');results.push('unconfirmed request reported');await ctx.close()}
  for(const [loc,label] of [['ja','世界のブリーフィングを更新'],['ar','تحديث الرصد العالمي']]){const {ctx,p}=await open({},loc);assert.equal(await p.locator('#daily-feed .v23-briefing-refresh button').textContent(),label);results.push(loc+' label');await ctx.close()}
  console.log(results.map(x=>'PASS '+x).join('\n'));
}finally{await b?.close();server.close()}})().catch(e=>{console.error(e);process.exitCode=1});
