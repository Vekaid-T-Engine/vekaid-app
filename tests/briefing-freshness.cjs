// Unit: a briefing edition is "current" only on its publication day in Europe/Paris (the project's
// reference day, as in .github/workflows/briefing-freshness.yml) and for at most 24 h. The verdict is
// the same for every viewer whatever their time zone; yesterday, future or invalid => old edition.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const ctx=vm.createContext({window:{},console});ctx.window.window=ctx.window;vm.runInContext(fs.readFileSync('security-center.js','utf8'),ctx);
const S=ctx.window.VEKAID_SECURITY;assert(S&&S.current,'VEKAID_SECURITY.current exported');
const utc=s=>Date.parse(s);
const ed={generatedAt:'2026-11-29T17:35:00Z'}; // 18:35 in Paris
assert.equal(S.current(ed,utc('2026-11-29T22:00:00Z')),true,'same Paris day');
assert.equal(S.current(ed,utc('2026-11-29T23:30:00Z')),false,'00:30 Paris next day: previous edition');
assert.equal(S.current(ed,utc('2026-11-30T07:00:00Z')),false,'next morning in Paris');
assert.equal(S.current({generatedAt:'2026-11-30T05:00:00Z'},utc('2026-11-30T21:00:00Z')),true,'06:00-22:00 Paris same day');
assert.equal(S.current({generatedAt:'2026-11-30T05:00:00Z'},utc('2026-11-30T04:00:00Z')),false,'future edition');
assert.equal(S.current({generatedAt:'not a date'},utc('2026-11-30T05:00:00Z')),false,'invalid date');
assert.equal(S.freshness(ed,true,utc('2026-11-30T07:00:00Z')),'Édition ancienne');
assert.equal(S.freshness(ed,true,utc('2026-11-29T20:00:00Z')),'Synchronisée');
assert.equal(S.freshness(ed,false,utc('2026-11-29T20:00:00Z')),'Copie locale');
const core=fs.readFileSync('v23-core.js','utf8');assert(core.includes('VEKAID_SECURITY.current(data)'),'"new edition" button uses the same rule');
console.log('Briefing freshness rule OK (Europe/Paris day, viewer time zone independent)');
