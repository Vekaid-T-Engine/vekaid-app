const test=require('node:test');const assert=require('node:assert/strict');const fs=require('node:fs');const vm=require('node:vm');const path=require('node:path');const context={window:{}};vm.runInNewContext(['live-locales.js','live-intelligence.js'].map(file=>fs.readFileSync(path.join(__dirname,'../'+file),'utf8')).join('\n'),context);const {validate,isStale}=context.window.VEKAID_LIVE;const now=Date.parse('2026-11-25T20:00:00Z');const sample=()=>({format:'vekaid.live.v1',observed_at:new Date(now).toISOString(),providers:[{id:'codex',state:'process-present',used_percent:null}],hardware:{cpu_percent:25,ram_percent:40}});test('accept existing collector contract without assuming readiness',()=>{const x=validate(sample(),now);assert.equal(x.providers[0].state,'process-present');assert.equal(x.providers[0].used_percent,null);assert.equal(x.hardware.cpu_percent,25)});test('reject invalid percentage',()=>{const x=sample();x.providers[0].used_percent=101;assert.throws(()=>validate(x,now))});test('reject duplicate provider',()=>{const x=sample();x.providers.push(x.providers[0]);assert.throws(()=>validate(x,now))});test('reject unknown provider',()=>{const x=sample();x.providers[0].id='invalid';assert.throws(()=>validate(x,now))});test('reject future observation',()=>{const x=sample();x.observed_at=new Date(now+61000).toISOString();assert.throws(()=>validate(x,now))});test('stale boundary and missing observation',()=>{assert.equal(isStale(sample(),now+119999),false);assert.equal(isStale(sample(),now+120000),true);assert.equal(isStale(null,now),true)});test('discard unapproved hardware fields',()=>{const x=sample();x.hardware.private='secret';assert.equal(validate(x,now).hardware.private,undefined)});

test('all sixteen locales have localized status and import labels',()=>{const {languages,translate}=context.window.VEKAID_LIVE;assert.equal(languages.length,16);for(const lang of languages){for(const [fr,en] of [['Inconnu','Unknown'],['Importer un rapport JSON local','Import local JSON report'],['État actuel inconnu','Current state unknown']]){const value=translate(fr,en,lang);assert.ok(value);if(lang!=='en')assert.notEqual(value,en);if(lang!=='fr')assert.notEqual(value,fr)}}});

test('older observation cannot replace newer snapshot',()=>{const {acceptSnapshot}=context.window.VEKAID_LIVE;const old=sample();old.observed_at=new Date(now-1000).toISOString();assert.throws(()=>acceptSnapshot(sample(),old,now));assert.equal(acceptSnapshot(old,sample(),now).observed_at,sample().observed_at)});

test('mobile controls persist across stale transition and import',async()=>{
 class El{constructor(tag){this.tagName=tag;this.children=[];this.attrs={};this.isConnected=true;this.hidden=false;this.value='';this.files=[];}append(n){this.children.push(n)}replaceChildren(){this.children=[]}setAttribute(k,v){this.attrs[k]=v}focus(){}select(){}querySelector(q){return this.children.flatMap(c=>[c,...c.descendants()]).find(c=>c.tagName===q)||null}descendants(){return this.children.flatMap(c=>[c,...c.descendants()])}}
 const root=new El('div'),memory=new Map();let tick;let clock=now;const FakeDate=class extends Date{static now(){return clock}};
 const ctx={window:{},document:{createElement:t=>new El(t)},localStorage:{getItem:k=>memory.get(k)||null,setItem:(k,v)=>memory.set(k,v),removeItem:k=>memory.delete(k)},Date:FakeDate,setInterval:f=>{tick=f;return 1},clearInterval:()=>{}};
 vm.runInNewContext(['live-locales.js','live-intelligence.js'].map(file=>fs.readFileSync(path.join(__dirname,'../'+file),'utf8')).join('\n'),ctx);
 ctx.window.VEKAID_LIVE.open({locale:'fr',layer:()=>root,$:()=>root});
 const find=t=>root.descendants().find(e=>e.textContent===t);
 const input=root.descendants().find(e=>e.tagName==='input'&&e.id==='live-report-file'),clear=find('Effacer le rapport local'),prepare=find('Préparer un diagnostic');
 assert.equal(clear.disabled,true);prepare.onclick();const draft=root.descendants().find(e=>e.id==='live-draft');assert.equal(draft.hidden,false);
 input.files=[{size:20,text:async()=>JSON.stringify(sample())}];await input.onchange();assert.equal(clear.disabled,false);clock+=120000;tick();assert.equal(draft.hidden,false);assert.equal(root.descendants().find(e=>e.tagName==='input'&&e.id==='live-report-file'),input);assert.ok(find('État actuel inconnu'));clear.onclick();assert.equal(clear.disabled,true);
});

test('bridge URL is private HTTPS only',()=>{const ctx={window:{},URL};vm.runInNewContext(['live-locales.js','live-intelligence.js'].map(file=>fs.readFileSync(path.join(__dirname,'../'+file),'utf8')).join('\n'),ctx);const fn=ctx.window.VEKAID_LIVE.bridgeURL;assert.equal(fn('https://pc.example.ts.net'),'https://pc.example.ts.net/v1/snapshot');for(const u of ['http://pc.example.ts.net','https://example.com','https://pc.example.ts.net.evil.com','https://user@pc.example.ts.net','https://pc.example.ts.net/path','https://pc.example.ts.net?token=x'])assert.throws(()=>fn(u))});
test('optional VRAM and storage preserve compatible values',()=>{const x=sample();x.hardware.vram_percent=45;x.hardware.storage_percent=72;const out=validate(x,now);assert.equal(out.hardware.vram_percent,45);assert.equal(out.hardware.storage_percent,72);x.hardware.vram_percent=101;assert.equal(validate(x,now).hardware.vram_percent,undefined)});
test('authenticated polling rejects redirects and oversized responses',async()=>{let options;const ctx={window:{},URL,TextDecoder,Uint8Array,fetch:async(url,opts)=>{options=opts;return new Response(JSON.stringify(sample()))}};vm.runInNewContext(['live-locales.js','live-intelligence.js'].map(file=>fs.readFileSync(path.join(__dirname,'../'+file),'utf8')).join('\n'),ctx);const fn=ctx.window.VEKAID_LIVE.fetchSnapshot;const x=await fn('https://pc.example.ts.net/v1/snapshot','testtoken');assert.equal(x.format,'vekaid.live.v1');assert.equal(options.redirect,'error');assert.equal(options.credentials,'omit');assert.equal(options.headers.Authorization,'Bearer testtoken');ctx.fetch=async()=>new Response('x'.repeat(65537));await assert.rejects(fn('https://pc.example.ts.net/v1/snapshot','testtoken'))});

test('canonical Windows raw metrics normalize without fabricated measurements',()=>{const x=sample();x.hardware={vram_used_mib:1536,vram_total_mib:6144,storage_free_bytes:250,storage_total_bytes:1000};const h=validate(x,now).hardware;assert.equal(h.vram_percent,25);assert.equal(h.storage_percent,75);x.hardware.vram_total_mib=0;assert.equal(validate(x,now).hardware.vram_percent,undefined)});

test('all live locale rows have sixteen nonempty entries',()=>{const {languages,labels}=context.window.VEKAID_LIVE_LOCALES;assert.equal(languages.length,16);for(const row of labels){assert.equal(row.length,16);assert.ok(row.every(x=>typeof x==='string'&&x.trim()));}});

test('French private pairing restores QR and paste controls after disconnect',async()=>{
 class El{constructor(tag){this.tagName=tag;this.children=[];this.isConnected=true;this.hidden=false;this.value='';}append(n){this.children.push(n)}replaceChildren(){this.children=[]}setAttribute(){}descendants(){return this.children.flatMap(c=>[c,...c.descendants()])}}
 const run=async supportsQR=>{
  const root=new El('div'),store=new Map(),code='A'.repeat(43),credential='B'.repeat(43);
  const localStorage={getItem:k=>store.get(k)??null,setItem:(k,v)=>store.set(k,v),removeItem:k=>store.delete(k)};
  const window=supportsQR?{BarcodeDetector:class{}}:{};
  const ctx={window,URL,URLSearchParams,AbortController,document:{createElement:t=>new El(t),hidden:true},location:{origin:'https://app.example',pathname:'/vekaid-app/',search:'',hash:''},localStorage,setTimeout,clearTimeout,setInterval:()=>1,fetch:async()=>({ok:true,json:async()=>({credential})})};
  vm.runInNewContext(['live-locales.js','live-intelligence.js'].map(file=>fs.readFileSync(path.join(__dirname,'../'+file),'utf8')).join('\n'),ctx);
  ctx.window.VEKAID_LIVE.open({locale:'fr',layer:()=>root,$:()=>root});
  const find=t=>root.descendants().find(e=>e.textContent===t);
  const qr=find('Scanner une invitation'),pair=find('Associer cet appareil'),disconnect=find('Déconnecter');
  const label=find('Lien d’invitation privé');
  assert.ok(label&&pair&&qr,'pairing controls use French in the French locale');
  const invite=label.children[0];
  assert.equal(qr.hidden,!supportsQR);
  assert.equal(invite.placeholder,'Coller une nouvelle invitation');
  invite.value='https://app.example/vekaid-app/#pair='+code+'&pc=https://fixture.example.ts.net';
  await pair.onclick();
  assert.equal(disconnect.disabled,false);
  assert.equal(qr.hidden,true);
  assert.equal(pair.hidden,true);
  assert.equal(label.hidden,true);
  assert.ok(store.has('vekaid.live.device.v1'));
  disconnect.onclick();
  assert.equal(qr.hidden,!supportsQR);
  assert.equal(pair.hidden,false);
  assert.equal(label.hidden,false);
  assert.equal(invite.value,'');
  assert.equal(store.has('vekaid.live.device.v1'),false);
 };
 await run(true);
 await run(false);
});
