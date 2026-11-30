// Browser regression: animations must really run (not just exist in CSS), never leave a blank
// screen, and be suppressed when reduced motion is requested. Chromium only (Playwright).
const {chromium}=require('playwright'),fs=require('node:fs'),http=require('node:http'),path=require('node:path'),assert=require('node:assert/strict');
const root=process.cwd();
const types={'.js':'application/javascript','.css':'text/css','.html':'text/html','.json':'application/json','.png':'image/png','.jpg':'image/jpeg','.md':'text/markdown','.webmanifest':'application/manifest+json'};
const server=http.createServer((req,res)=>{const p=path.resolve(root,'.'+new URL(req.url,'http://localhost').pathname.replace(/^\/vekaid-app/,'').replace(/\/$/,'/index.html'));if(!p.startsWith(root+path.sep)||!fs.existsSync(p)||!fs.statSync(p).isFile()){res.writeHead(404);return res.end()}res.setHeader('Content-Type',types[path.extname(p)]||'application/octet-stream');res.end(fs.readFileSync(p))});
const sampler=()=>{window.__frames=[];const tick=()=>{const L=document.querySelector('#vekaidLaunch');const app=document.querySelector('.app');window.__frames.push({t:performance.now(),launch:!!L,vOpacity:L?+getComputedStyle(L.querySelector('svg')).opacity:null,app:app?+getComputedStyle(app).opacity:null,running:document.getAnimations().filter(a=>a.playState==='running').length});if(performance.now()<7000)requestAnimationFrame(tick)};requestAnimationFrame(tick)};
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port+'/vekaid-app/';let b;const out=[];
try{b=await chromium.launch();
  for(const motion of ['no-preference','reduce']){const p=await b.newPage({viewport:{width:390,height:844},reducedMotion:motion});await p.addInitScript(sampler);
    await p.goto(base);await p.locator('#vekaidLaunch').waitFor({state:'detached',timeout:10000});await p.waitForTimeout(300);
    const f=await p.evaluate(()=>window.__frames);const launchFrames=f.filter(x=>x.launch),after=f.filter(x=>!x.launch);
    assert(launchFrames.length>1,motion+': launch frames sampled ('+launchFrames.length+')');const launchMs=launchFrames.at(-1).t-launchFrames[0].t,maxRunning=Math.max(...launchFrames.map(x=>x.running));
    assert(launchFrames.every(x=>x.vOpacity===1),motion+': V mark visible during the launch');
    assert(after.length&&after.every(x=>x.app===null||x.app>0.05),motion+': no blank frame after the launch');
    assert.equal(await p.evaluate(()=>document.body.classList.contains('vekaid-ready')),true,motion+': shell reaches ready state');
    await p.locator('.v23-dock button').nth(2).click();await p.locator('.v23-layer:not([hidden]) .v23-panel').waitFor();
    const panel=await p.evaluate(()=>[...document.querySelector('.v23-layer:not([hidden])').getAnimations({subtree:true})].filter(a=>a.playState==='running').map(a=>a.animationName));
    if(motion==='no-preference'){
      assert(launchMs>=800,'launch animation actually plays ('+Math.round(launchMs)+' ms)');assert(maxRunning>=5,'launch runs several animations ('+maxRunning+')');
      assert(panel.includes('vekPanelEnter'),'panel entrance animation runs: '+panel.join(','));
    }else{
      assert(launchMs<1500,'reduced motion: short static launch ('+Math.round(launchMs)+' ms)');assert.equal(maxRunning,0,'reduced motion: no running animation during launch');
      assert.deepEqual(panel,[],'reduced motion: no panel animation');
    }
    out.push(motion+': launch '+Math.round(launchMs)+' ms, max '+maxRunning+' running animations, panel ['+panel.join(',')+']');await p.close()}
  console.log(out.map(x=>'PASS '+x).join('\n'));
}finally{await b?.close();server.close()}})().catch(e=>{console.error(e);process.exitCode=1});
