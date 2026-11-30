// Static inventory: every literal translateLabel('...') key (and the freshness labels returned by
// security-center.js) must have a translation in every locale, through localeRows/extraKeys or the packs.
// Catches labels the runtime crawl misses because they are concatenated with dates or numbers.
const fs=require('node:fs'),assert=require('node:assert/strict');
const files=['v23-core.js','security-center.js','navigation-history.js',...fs.readdirSync('shell').map(f=>'shell/'+f)];
const src=files.map(f=>fs.readFileSync(f,'utf8')).join('\n');
const keys=new Set([...src.matchAll(/translateLabel\('([^']{2,200})'\)/g)].map(m=>m[1]));
// On-demand briefing module: button and every progress state.
const refresh=fs.readFileSync('briefing-refresh.js','utf8');for(const m of refresh.matchAll(/\bt\('([^']{2,200})'\)/g))keys.add(m[1]);
for(const m of refresh.slice(refresh.indexOf('const LABEL='),refresh.indexOf('const ACTIVE=')).matchAll(/:'([^']{2,200})'/g))keys.add(m[1]);
for(const m of fs.readFileSync('security-center.js','utf8').matchAll(/'(Édition ancienne|Synchronisée|Copie locale)'/g))keys.add(m[1]);
// Fallbacks used only when the Guardian module (which has its own per-locale subtitles) is absent.
const fallbacks=new Set(['Supervision des systèmes','Maintenance et contrôles']);
const data=fs.readFileSync('v23-data.js','utf8');const extra=new Set(JSON.parse(data.match(/const extraKeys=(\[[\s\S]*?\]);/)[1]));
const missing=[];
for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){const p=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));
  for(const k of keys)if(!fallbacks.has(k)&&!extra.has(k)&&!(typeof p.ui[k]==='string'&&p.ui[k].trim()))missing.push(p.locale+': '+k)}
assert.deepEqual(missing,[],'untranslated literal labels:\n'+missing.join('\n'));
assert(src.includes("guardian.onclick")&&fs.readFileSync('guardian-dashboard.js','utf8').includes('subtitle'),'Guardian subtitles still provided by guardian-dashboard.js');
console.log('Literal translateLabel keys translated in every locale ('+keys.size+' keys)');
