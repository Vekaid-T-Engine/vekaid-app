// Unit tests for scripts/briefing-engine.cjs. KEV records are real (tests/fixtures/kev-sample.json);
// the GitHub advisory below is a parser fixture shaped like the public API (never published).
const test=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs');
const E=require('../scripts/briefing-engine.cjs');
const kev=JSON.parse(fs.readFileSync(__dirname+'/fixtures/kev-sample.json','utf8'));
const NOW=Date.parse('2026-11-30T12:00:00Z');
const ghsa=[
  {ghsa_id:'GHSA-test-0001-aaaa',cve_id:'CVE-2026-990001',summary:'Path traversal in example-ai-loader',description:'A crafted archive can write outside the model directory.',severity:'critical',published_at:'2026-11-29T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0001-aaaa',cwes:[{cwe_id:'CWE-22'}],vulnerabilities:[{package:{ecosystem:'pip',name:'transformers'},vulnerable_version_range:'< 4.99.1',first_patched_version:'4.99.1'}]},
  {ghsa_id:'GHSA-test-0002-bbbb',cve_id:null,summary:'Low issue',description:'',severity:'low',published_at:'2026-11-29T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0002-bbbb',cwes:[],vulnerabilities:[{package:{ecosystem:'npm',name:'x'}}]},
  {ghsa_id:'GHSA-test-0003-cccc',summary:'Old',severity:'high',published_at:'2026-10-01T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0003-cccc',vulnerabilities:[]},
  {ghsa_id:'GHSA-test-0004-dddd',summary:'Withdrawn',severity:'critical',withdrawn_at:'2026-11-29T09:00:00Z',published_at:'2026-11-29T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0004-dddd',vulnerabilities:[]}
];
const all=()=>[...E.fromKev(kev,NOW,96),...E.fromGhsa(ghsa,NOW,96)];

test('research keeps only recent, primary, well-formed records',()=>{
  const k=E.fromKev(kev,NOW,96);
  assert(k.every(c=>c.date>='2026-11-25'),'old KEV entries excluded');
  assert(!k.some(c=>c.ids.includes('CVE-2026-59310')),'August entry outside the window');
  const geo=k.find(c=>c.product==='GeoServer');assert(geo.ids.length>=2,'same vendor/product/day grouped');
  assert(geo.urls[0].startsWith('https://geoserver.org/'),'vendor advisory first, NVD as fallback');
  const g=E.fromGhsa(ghsa,NOW,96);
  assert.deepEqual(g.map(c=>c.ids[0]),['GHSA-test-0001-aaaa'],'low severity, old and withdrawn advisories excluded');
  assert.equal(g[0].domain,'IA','AI package classified as IA');
});

test('every item is factual, pedagogical and complete',()=>{
  for(const c of all()){const i=E.buildItem({...c,url:c.urls[0]});
    assert.equal(i.sections.length,6);
    assert.deepEqual(i.sections.map(s=>s.heading),['Contexte et fonctionnement','Termes techniques expliqués','Impact mondial et en entreprise','Exemple professionnel','Prévention et actions','À retenir']);
    for(const id of c.ids)assert(i.summary.includes(id),'identifier quoted in the summary');
    assert(i.summary.includes(c.date),'publication date quoted');
    assert(!/undefined|null|NaN/.test(JSON.stringify(i)),'no empty field leaks into the text');
    assert(i.title.length<=140&&i.summary.length<=6000);
  }
  const g=E.buildItem({...E.fromGhsa(ghsa,NOW,96)[0],url:'https://github.com/advisories/GHSA-test-0001-aaaa'});
  assert.match(g.sections[4].body,/4\.99\.1/,'patched version from the advisory');
  assert.match(g.sections[1].body,/CWE-22 — Traversée de répertoire/,'CWE explained only because the source lists it');
});

test('verification drops unreachable links and falls back to the next primary URL',async()=>{
  const c=all();const reachable=new Set(['https://nvd.nist.gov/vuln/detail/CVE-2026-136716','https://github.com/advisories/GHSA-test-0001-aaaa']);
  const v=await E.verifyLinks(c,async u=>reachable.has(u));
  assert.deepEqual(v.map(x=>x.url).sort(),[...reachable].sort());
});

test('selection: no repeat, unique sources, at most 2 per domain and 15 items',()=>{
  const c=all().map(x=>({...x,url:x.urls[0]}));
  const {picked}=E.select(c,['CVE-2026-136716'],[]);
  assert(!picked.some(x=>x.ids.includes('CVE-2026-136716')),'already published id skipped');
  assert(picked.length<=15&&new Set(picked.map(x=>x.url)).size===picked.length);
  const per={};for(const p of picked)per[p.domain]=(per[p.domain]||0)+1;assert(Object.values(per).every(n=>n<=2));
  assert.equal(E.select(c,c.flatMap(x=>x.ids),[]).picked.length,0,'nothing new => nothing selected');
  assert.equal(E.buildEdition([],NOW,{}),null,'no edition is produced from nothing');
});

test('edition validation rejects incomplete or stale editions',()=>{
  const c=all().map(x=>({...x,url:x.urls[0]}));const ed=E.buildEdition(E.select(c,[],[]).picked,NOW,{});
  assert.equal(E.validEdition(ed,NOW),null);
  assert.equal(E.validEdition({...ed,generatedAt:'2026-11-27T00:00:00Z'},NOW),'generatedAt');
  const dup={...ed,items:[ed.items[0],{...ed.items[1]||ed.items[0],url:ed.items[0].url}]};assert.equal(E.validEdition(dup,NOW),'url');
  const thin={...ed,items:[{...ed.items[0],sections:ed.items[0].sections.slice(0,3)}]};assert.equal(E.validEdition(thin,NOW),'sections');
  const http={...ed,items:[{...ed.items[0],url:'http://example.com'}]};assert.equal(E.validEdition(http,NOW),'url');
});

test('previous keys come from both stored ids and identifiers in older summaries',()=>{
  const k=E.previousKeys([{items:[{url:'https://a',summary:'… CVE-2026-138377 …'}]},{items:[{url:'https://b',ids:['GHSA-x-y-z']}]}]);
  assert(k.ids.includes('CVE-2026-138377')&&k.ids.includes('GHSA-x-y-z'));assert.deepEqual(k.urls,['https://a','https://b']);
});

test('advisory versions: range and fix always from the same entry, per branch when several',()=>{
  const adv={ghsa_id:'GHSA-test-0005-eeee',severity:'high',published_at:'2026-11-29T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0005-eeee',summary:'Two branches',cwes:[],
    vulnerabilities:[{package:{ecosystem:'pip',name:'foo'},vulnerable_version_range:'>= 2.0, < 2.4.1',first_patched_version:null},{package:{ecosystem:'pip',name:'foo'},vulnerable_version_range:'< 1.9.7',first_patched_version:'1.9.7'}]};
  const c=E.fromGhsa([adv],NOW,96)[0];const i=E.buildItem({...c,url:adv.html_url});
  assert(!/Version corrigée : 1\.9\.7/.test(i.summary),'no single fixed version claimed for all branches');
  assert.match(i.summary,/>= 2\.0, < 2\.4\.1 → aucun correctif indiqué ; < 1\.9\.7 → 1\.9\.7/);
  assert.match(i.sections[4].body,/version corrigée de sa branche/);
  const one=E.fromGhsa([{...adv,vulnerabilities:[adv.vulnerabilities[1]]}],NOW,96)[0];
  assert.equal(one.range,'< 1.9.7');assert.equal(one.patched,'1.9.7');
});

test('a second refresh keeps the previous important items after the new ones',()=>{
  const c=all().map(x=>({...x,url:x.urls[0]}));
  const first=E.buildEdition(E.select(c,[],[]).picked.slice(0,2),NOW,{});
  const carried=E.carryForward([{items:[{url:'https://old',ids:['X'],date:'2026-11-29'}]},first],NOW+3600e3,96);
  assert.equal(carried.length,first.items.length,'only the on-demand edition is carried, not the daily one');
  const rest=E.select(c,first.items.flatMap(i=>i.ids),first.items.map(i=>i.url)).picked;
  const second=E.buildEdition(rest.slice(0,1),NOW+3600e3,{},carried);
  assert.equal(second.items[0].ids[0],rest[0].ids[0],'new item first');
  assert.deepEqual(second.items.slice(1).map(i=>i.ids[0]),first.items.map(i=>i.ids[0]),'previous items kept after it');
  assert.equal(second.engine.newItems,1);assert.equal(E.validEdition(second,NOW+3600e3),null);
  assert.equal(E.buildEdition([],NOW,{},carried),null,'carried items alone never make a new edition');
  assert.equal(E.carryForward([first],NOW+10*864e5,96).length,0,'items outside the window are not carried');
});

test('wording that machine translation does not betray (live check of run 46509596409)',()=>{
  const adv={ghsa_id:'GHSA-test-0006-ffff',severity:'critical',published_at:'2026-11-29T08:00:00Z',html_url:'https://github.com/advisories/GHSA-test-0006-ffff',summary:'x',cwes:[],vulnerabilities:[{package:{ecosystem:'composer',name:'jupyter-mcp-server'},vulnerable_version_range:'< 1',first_patched_version:'1'}]};
  const c=E.fromGhsa([adv],NOW,96)[0];const i=E.buildItem({...c,url:adv.html_url});
  assert(!/gravité/.test(JSON.stringify(i)),'"gravité" was translated as physical gravity (ja 重力)');
  assert.match(i.title,/\(Packagist\)/,'registry name instead of "composer" (ja 作曲)');
  assert.equal(c.domain,'IA','MCP / Jupyter tooling is classified as IA');
  const k=E.buildItem({kind:'kev',vendor:'TYPO3',product:'TYPO3 CMS',date:'2026-11-28',ids:['CVE-2026-1'],cwes:[],descriptions:['d'],due:'2026-12-01',ransomware:false,source:'CISA KEV',domain:'Cybersécurité',url:'https://example.org'});
  assert.equal(k.title,'TYPO3 CMS : vulnérabilité activement exploitée','vendor not repeated');
});

test('Dot is optional, cannot disclose arbitrary fields and takes precedence over tracked release URLs',async()=>{
  const base=E.buildItem({...all()[0],url:'https://example.org/release'});
  const data={version:1,generatedAt:new Date(NOW).toISOString(),items:[{...base,
    ids:['DOT-42'],date:new Date(NOW).toISOString().slice(0,10),privateNote:'never copy'}]};
  const dot=E.fromDot(data,NOW);
  assert.equal(dot.state,'received');
  const upstream={...dot.candidates[0],kind:'world',ids:['release-42'],priority:2,urls:[base.url+'?utm_source=x']};
  const verified=await E.verifyLinks([upstream,...dot.candidates],async()=>true);
  const selected=E.select(verified,[],[]).picked;
  assert.equal(selected.length,1);
  assert.equal(selected[0].kind,'dot');
  const fresh=E.buildEdition(selected,NOW,{});
  assert.equal(fresh.items[0].contributor,'Dot');
  assert(!JSON.stringify(fresh).includes('privateNote'));
  assert.equal(E.validEdition(fresh,NOW,true),'translations');
  assert.equal(E.fromDot(data,NOW+37*3600e3).candidates.length,0);
  assert.deepEqual(E.fromDot(null,NOW).candidates,[]);
  data.items[0].url='https://192.168.10.1/';
  assert.equal(E.fromDot(data,NOW).state,'url');
});

test('15 items maximum across domains, reject missing locales and malformed dates',()=>{
  const sample=E.buildItem({...all()[0],url:'https://example.org/news'});
  const candidates=Array.from({length:16},(_,i)=>({kind:'world',priority:2,date:sample.date,domain:'d'+i,
    ids:['id-'+i],url:'https://example.org/'+i,item:{...sample,title:'Item '+i,ids:['id-'+i]}}));
  const result=E.buildEdition(E.select(candidates,[],[]).picked,NOW,{});
  assert.equal(result.items.length,15);
  assert.equal(E.validEdition(result,NOW),null);
  assert.equal(E.validEdition(result,NOW,true),'translations');
  assert.equal(E.validEdition({...result,items:[...result.items,sample]},NOW),'structure');
  result.items[0].date='2026-02-31';
  assert.equal(E.validEdition(result,NOW),'date');
});

// The contributor may submit up to the edition quota; publication still deduplicates and verifies each URL.
test('editorial input accepts fifteen distinct articles, rejects sixteen',()=>{
  const sample=E.buildItem({...all()[0],url:'https://example.org/news'});
  const items=Array.from({length:15},(_,i)=>({...sample,title:'Independent article '+i,ids:['DOT-'+i],url:'https://example.org/story-'+i,date:new Date(NOW).toISOString().slice(0,10)}));
  const data={version:1,generatedAt:new Date(NOW).toISOString(),items};
  assert.equal(E.fromDot(data,NOW).candidates.length,15);
  assert.equal(E.fromDot({...data,items:[...items,items[0]]},NOW).state,'structure');
});

test('editorial v2 refuses context-free notes while keeping legacy input readable',()=>{
  const sample=E.buildItem({...all()[0],url:'https://example.org/news'});
  const row={...sample,title:'Example',ids:['DOT-context'],url:'https://example.org/story',date:new Date(NOW).toISOString().slice(0,10),
    summary:'Version 123',sections:sample.sections.map(s=>({...s,body:'Short label only'}))};
  const data={version:1,generatedAt:new Date(NOW).toISOString(),items:[row]};
  assert.equal(E.fromDot(data,NOW).state,'received');
  assert.equal(E.fromDot({...data,editorialVersion:2},NOW).state,'insufficient-context');
});
test('world release needs a technical fact and explains the terms',async()=>{
  const world=require('../scripts/briefing-world.cjs');
  const mk=body=>({draft:false,prerelease:false,id:42,tag_name:'b42',html_url:'https://github.com/ggml-org/llama.cpp/releases/tag/b42',published_at:new Date(NOW).toISOString(),body});
  const run=body=>world.collect(async url=>url.includes('ggml-org/llama.cpp/releases')?[mk(body)]:[],NOW,24,{});
  assert.equal((await run('Version 42')).candidates.length,0);
  const result=await run('sycl: fuse the convolution window when the state is read from the cache (#42)\nCo-authored-by: test <foo@example.org>');
  assert.equal(result.candidates.length,1);
  const item=result.candidates[0].item;
  assert(item.sections.some(s=>s.body.includes('SYCL est')));
  assert(item.sections.some(s=>s.body.includes('Un cache conserve')));
  assert(!JSON.stringify(item).includes('foo@example.org'));
});
