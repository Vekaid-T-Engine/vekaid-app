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
// The Academy uses generated lesson rows for most languages. UI-only glossary checks
// missed this corpus: code repositories became bank deposits and dependency inventory became addiction.
const repo={en:/code repository/i,de:/Code-Repository/i,es:/repositorio de código/i,it:/repository del codice/i,pt:/repositório de código/i,nl:/code-repository/i,id:/repositori kode/i,tr:/kod deposu/i,ru:/репозитори[ий] кода/i,ja:/コードリポジトリ/,ko:/코드 저장소/,'zh-Hans':/代码仓库/,hi:/कोड रिपॉज़िटरी/,vi:/kho mã nguồn/i,ar:/مستودع الشفرة/};
const inventory={en:/inventory dependencies/i,de:/Abhängigkeiten.*erfassen/i,es:/inventario de las dependencias/i,it:/inventario delle dipendenze/i,pt:/inventário das dependências/i,nl:/inventariseer de afhankelijkheden/i,id:/inventarisasi dependensi/i,tr:/bağımlılıkların envanterini/i,ru:/список зависимостей/i,ja:/依存関係を一覧/,ko:/의존성 목록/,'zh-Hans':/清点.*依赖项/,hi:/निर्भरताओं की सूची/,vi:/danh sách các phần phụ thuộc/i,ar:/احصر تبعيات/};
const logs={en:/logs free of secrets/i,de:/Protokolle frei von Geheimnissen/i,es:/registros libres de secretos/i,it:/log privi di segreti/i,pt:/logs livres de segredos/i,nl:/logbestanden vrij van geheimen/i,id:/log tidak memuat data rahasia/i,tr:/günlüklerde gizli bilgi bulunmamasını/i,ru:/не записывайте секреты в журналы/i,ja:/ログに機密情報を含めず/,ko:/로그에 비밀 정보가 남지 않도록/,'zh-Hans':/日志不包含机密信息/,hi:/लॉग में गोपनीय जानकारी न रखें/,vi:/không ghi thông tin bí mật vào nhật ký/i,ar:/خلو السجلات من الأسرار/};
const vm=require('node:vm');
const source={window:{}};
vm.runInNewContext(fs.readFileSync('v23-data.js','utf8'),source);
const fr=source.window.VEKAID_V23_DATA.academyLessons;
assert.match(fr[2][2],/journaux sans secrets/);
assert.match(fr[7][2],/Secrets hors frontend et dépôt/);
assert.match(fr[7][6],/Inventorier les dépendances/);
for(const f of fs.readdirSync('locales').filter(x=>x.endsWith('.json'))){
  const {locale,lessons}=JSON.parse(fs.readFileSync('locales/'+f,'utf8'));
  const [security,exercise,linux]=[lessons[7][2],lessons[7][6],lessons[2][2]];
  assert.match(security,repo[locale],locale+': code repository');
  assert.match(security,/TLS.*CI/,locale+': TLS and least-privilege CI');
  assert.match(exercise,inventory[locale],locale+': inventory dependencies');
  assert.match(linux,logs[locale],locale+': logs free of secrets');
}
console.log('Locale glossary OK: UI, Academy security and Linux in 15 generated locales');
