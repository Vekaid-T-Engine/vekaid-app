// Synthetic selection only; no external requests and no fixture can be published.
const test=require('node:test'), assert=require('node:assert/strict');
const E=require('../scripts/briefing-engine.cjs');
test('expanded edition: up to 15 unique verified candidates across domains; no artificial filling',()=>{
 const domains=['IA','Cloud','DevSecOps','Infrastructures','Cybersécurité'];
 const candidates=domains.flatMap((domain,d)=>Array.from({length:6},(_,i)=>({domain,ids:[`fixture-${d}-${i}`],url:`https://github.com/advisories/fixture-${d}-${i}`,date:'2026-12-27',priority:0})));
 const picked=E.select(candidates,[],[]).picked;
 assert.equal(picked.length,15);
 assert.equal(new Set(picked.map(c=>c.url)).size,15);
 for(const domain of domains)assert(picked.filter(c=>c.domain===domain).length<=4);
 assert.equal(E.select(candidates.slice(0,2),[],[]).picked.length,2);
 assert.equal(E.select(candidates,candidates.flatMap(c=>c.ids),[]).picked.length,0);
});
