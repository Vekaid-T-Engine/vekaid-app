// Glossary guard: "dépôt" in VEKAID means a code repository, never a bank deposit.
// Machine translation had produced "deposit" equivalents in every locale (85 values fixed 2026-11-30).
const fs=require('node:fs'),assert=require('node:assert/strict');
const bad={en:/\bdeposit/i,de:/Einlage/i,es:/depósito/i,it:/deposit[oi]/i,pt:/depósito/i,nl:/deposito/i,id:/deposito/i,tr:/depozito/i,ru:/депозит/i,ja:/預金/,ko:/예금|입금/,'zh-Hans':/存款/,hi:/जमा/,vi:/tiền gửi/i,ar:/وديع|ودائع|الإيداع/};
const problems=[];
for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){const p=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));const re=bad[p.locale];assert(re,'glossary missing for '+p.locale);
  for(const [k,v] of Object.entries(p.ui))if(/dépôt/i.test(k)&&re.test(v))problems.push(p.locale+': '+k.slice(0,60)+' => '+v.slice(0,60));}
assert.deepEqual(problems,[],'repository mistranslated as bank deposit:\n'+problems.join('\n'));
// Brand and identifier labels must keep the VEKAID name (machine translation had produced e.g. "Vanuatu").
const brand=['Vekaid System','Vekaid System / CORE','Vekaid-T-Engine/Private Workspace','VEKAID / INTELLIGENCE','VEKAID','Vekaid CORE','VEKAID / 21','VEKAID INDEX','VEKAID /','VEKAID / CLAUDE VIEW V11'];
for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){const p=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));for(const k of brand)if(k in p.ui&&!/vekaid/i.test(p.ui[k]))problems.push(p.locale+': brand lost in '+k+' => '+p.ui[k])}
assert.deepEqual(problems,[],'brand name lost:\n'+problems.join('\n'));
// "Édition du <date>" is a briefing issue, not the verb "to edit" (machine translation had "Editing", 編集する, 编辑...).
const editVerb={en:/edit(ing)?$/i,de:/bearbeit/i,'zh-Hans':/编辑/,es:/^edición$/i,it:/modifica/i,pt:/^edição$/i,ja:/編集/,ko:/관련 기사/,ar:/التحرير/,ru:/редактир/i,hi:/संपादन/,tr:/editing/i,vi:/^sửa$/i,nl:/bewerk/i,id:/menyunting/i};
for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){const p=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));const v=p.ui['Édition du'];if(!v||editVerb[p.locale].test(v))problems.push(p.locale+': "Édition du" => '+v)}
// {n} templates: every translation keeps exactly the placeholders of its source, otherwise numbers vanish.
const count=x=>(x.match(/\{n\}/g)||[]).length;for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){const p=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));for(const [k,v] of Object.entries(p.ui))if(k.includes('{n}')&&count(k)!==count(v))problems.push(p.locale+': placeholder count '+k.slice(0,40)+' => '+v)}
assert.deepEqual(problems,[],'template placeholders:\n'+problems.join('\n'));
console.log('Locale glossary OK (dépôt = repository; VEKAID brand kept) in 15 locales');
