// Synthetic metadata only; no network or publication.
const test=require('node:test'),assert=require('node:assert/strict');
const E=require('../scripts/briefing-engine.cjs');
const now=Date.parse('2026-12-27T18:00:00Z');
const base={id:123,draft:false,prerelease:false,tag_name:'v99.1.0',published_at:'2026-12-27T09:00:00Z',html_url:'https://github.com/ollama/ollama/releases/tag/v99.1.0',body:'UNTRUSTED_BODY_NOT_COPIED'};
test('official release metadata is bounded, dated, stable and attributed',()=>{
 const rows=E.fromReleases('ollama/ollama',[base,{...base,id:124,prerelease:true},{...base,id:125,draft:true},{...base,id:126,published_at:'2026-12-20T09:00:00Z'},{...base,id:127,published_at:'2026-12-28T09:00:00Z'},{...base,id:128,html_url:'https://untrusted.example/releases/tag/v99.1.0'}],now,96);
 assert.equal(rows.length,1);
 assert.equal(E.fromReleases('untrusted/project',[base],now,96).length,0);
 const selected={...rows[0],url:rows[0].urls[0]};
 const edition=E.buildEdition([selected],now,{});
 assert.equal(E.validEdition(edition,now),null);
 assert.equal(edition.items[0].date,'2026-12-27');
 assert.equal(edition.items[0].sections.length,6);
 assert(!JSON.stringify(edition).includes('UNTRUSTED_BODY_NOT_COPIED'));
 assert(edition.engine.sources.includes('https://github.com/ollama/ollama/releases'));
});
test('confirmed exploitation and critical advisories rank before product news',()=>{
 const r=E.fromReleases('ollama/ollama',[base],now,96)[0];
 const release={...r,url:r.urls[0]};
 const critical={kind:'ghsa',domain:'IA',ids:['fixture-critical'],url:'https://github.com/advisories/fixture-critical',priority:2,date:'2026-12-26'};
 const picked=E.select([release,critical],[],[]).picked;
 assert.equal(picked[0],critical);
 assert.equal(picked[1],release);
});
