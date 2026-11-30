// Unit: a briefing edition is "current" only on its publication day (device local time) and for at
// most 24 h; anything else (yesterday, future, invalid) is labelled as an old edition.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const ctx=vm.createContext({window:{},console});ctx.window.window=ctx.window;vm.runInContext(fs.readFileSync('security-center.js','utf8'),ctx);
const S=ctx.window.VEKAID_SECURITY||vm.runInContext('typeof VEKAID_SECURITY!=="undefined"?VEKAID_SECURITY:undefined',ctx);assert(S&&S.current,'VEKAID_SECURITY.current exported');
const at=(day,h)=>new Date(2026,10,day,h,0,0).getTime(); // local time
const now=at(30,9);
assert.equal(S.current({generatedAt:new Date(at(30,7)).toISOString()},now),true,'same day, 2 h old');
assert.equal(S.current({generatedAt:new Date(at(29,22)).toISOString()},now),false,'previous evening is not today');
assert.equal(S.current({generatedAt:new Date(at(28,9)).toISOString()},now),false,'two days old');
assert.equal(S.current({generatedAt:new Date(at(30,20)).toISOString()},now),false,'future edition');
assert.equal(S.current({generatedAt:'not a date'},now),false,'invalid date');
assert.equal(S.freshness({generatedAt:new Date(at(29,22)).toISOString()},true,now),'Édition ancienne');
assert.equal(S.freshness({generatedAt:new Date(at(30,7)).toISOString()},true,now),'Synchronisée');
assert.equal(S.freshness({generatedAt:new Date(at(30,7)).toISOString()},false,now),'Copie locale');
const core=fs.readFileSync('v23-core.js','utf8');assert(core.includes('VEKAID_SECURITY.current(data)'),'"new edition" button uses the same rule');
console.log('Briefing freshness rule OK');
