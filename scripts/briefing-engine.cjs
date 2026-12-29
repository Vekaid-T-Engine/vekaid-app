#!/usr/bin/env node
// VEKAID on-demand world briefing engine (runs in GitHub Actions, no paid service, no secret in the app).
//   node scripts/briefing-engine.cjs research <previous.json> <candidates.json>   fetch primary sources
//   node scripts/briefing-engine.cjs verify   <candidates.json> <edition.json>    check links, select, write
// Optional Dot contributions and official public metadata complement the existing security feeds.
'use strict';
const fs=require('node:fs');
const {CWE,TERMS}=require('./briefing-glossary.cjs');

const KEV_URLS=['https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json','https://raw.githubusercontent.com/cisagov/kev-data/main/known_exploited_vulnerabilities.json'];
const KEV_PAGE='https://www.cisa.gov/known-exploited-vulnerabilities-catalog';
const GHSA_API='https://api.github.com/advisories';
const MAX_ITEMS=15,MAX_PER_DOMAIN=2;

const DOMAINS=[
  ['IA',/\b(torch|pytorch|tensorflow|keras|transformers|langchain|llama|vllm|openai|anthropic|onnx|diffusers|gradio|mlflow|huggingface|litellm|ollama|comfyui|sentence-transformers|nvidia triton|mcp|jupyter|llm)\b|mcp-server/i],
  ['Cloud',/\b(aws|amazon|azure|gcp|google cloud|kubernetes|k8s|helm|terraform|docker|containerd|minio|openstack|vmware|vcenter|esxi|oracle cloud)\b/i],
  ['DevSecOps',/\b(jenkins|gitlab|github|actions|argo|tekton|sonarqube|trivy|teamcity|bamboo|circleci|npm|webpack|vite|eslint|maven|gradle)\b/i],
  ['Infrastructures',/\b(cisco|fortinet|fortios|fortigate|palo alto|pan-os|ivanti|juniper|citrix|netscaler|f5|big-ip|sonicwall|zyxel|netgear|d-link|tp-link|hikvision|checkpoint|check point|sophos|router|firewall|vpn|exchange|windows server|active directory)\b/i]
];
const domainOf=(text,fallback)=>{for(const [d,re] of DOMAINS)if(re.test(text))return d;return fallback};
const iso=d=>new Date(d).toISOString().slice(0,10);
function httpsUrl(value) {
  try {
    if (typeof value !== 'string' || !value.startsWith('https://') || /[\s\\]/.test(value)) return null;
    const url = new URL(value), labels = url.hostname.split('.'), tld = labels.at(-1);
    if (url.protocol!=='https:' || url.username || url.password || url.port || labels.length<2 ||
        !/^[a-z][a-z0-9-]*$/.test(tld) || /^(localhost|local|lan|home|internal|test|example|invalid|onion)$/.test(tld) ||
        labels.some(s=>!/^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/.test(s)) || url.href.length>2048) return null;
    return url.href;
  } catch { return null; }
}
const clean=s=>String(s||'').replace(/\s+/g,' ').trim();
const cut=(s,n)=>{s=clean(s);return s.length>n?s.slice(0,n-1).replace(/\s+\S*$/,'')+'…':s};
const sev={critical:'critique',high:'élevée',medium:'moyenne',low:'faible'};
// Ecosystems under their registry names: machine translation keeps proper nouns ("composer" became "作曲").
const ECO={pip:'PyPI',npm:'npm',composer:'Packagist',go:'Go',maven:'Maven',nuget:'NuGet',rubygems:'RubyGems',rust:'crates.io',actions:'GitHub Actions',pub:'pub.dev',swift:'Swift',erlang:'Hex'};
const eco=x=>ECO[x]||x;
// "Vendor Product" without repeating the vendor when the product already starts with it ("TYPO3 TYPO3 CMS").
const named=(v,p)=>p.toLowerCase().startsWith(v.toLowerCase())?p:v+' '+p;

// ---------- research ----------
function fromKev(kev,now,windowHours){
  const since=now-windowHours*3600e3;const groups=new Map();
  for(const v of kev?.vulnerabilities||[]){
    if(!/^CVE-\d{4}-\d{4,}$/.test(v.cveID||'')||!/^\d{4}-\d{2}-\d{2}$/.test(v.dateAdded||''))continue;
    const added=Date.parse(v.dateAdded+'T00:00:00Z');if(!(added>=since-864e5&&added<=now))continue;
    const key=[v.vendorProject,v.product,v.dateAdded].join('|');
    const g=groups.get(key)||{kind:'kev',vendor:clean(v.vendorProject),product:clean(v.product),date:v.dateAdded,ids:[],cwes:new Set(),descriptions:[],names:[],due:v.dueDate,ransomware:v.knownRansomwareCampaignUse==='Known',notes:new Set()};
    g.ids.push(v.cveID);(v.cwes||[]).forEach(c=>g.cwes.add(c));g.descriptions.push(clean(v.shortDescription));g.names.push(clean(v.vulnerabilityName));
    if(v.dueDate&&(!g.due||v.dueDate<g.due))g.due=v.dueDate;if(v.knownRansomwareCampaignUse==='Known')g.ransomware=true;
    for(const u of String(v.notes||'').split(/\s*;\s*/))if(httpsUrl(u.replace(/^.*?(https:)/,'$1')))g.notes.add(u.replace(/^.*?(https:)/,'$1'));
    groups.set(key,g);
  }
  return [...groups.values()].map(g=>{
    const vendorLinks=[...g.notes].filter(u=>!/cisa\.gov|nvd\.nist\.gov/.test(u));
    const urls=[...vendorLinks,...g.ids.map(id=>'https://nvd.nist.gov/vuln/detail/'+id)];
    return {...g,cwes:[...g.cwes],notes:undefined,urls,source:'CISA KEV',domain:domainOf(g.vendor+' '+g.product,'Cybersécurité'),priority:g.ransomware?0:1};
  });
}
function fromGhsa(list,now,windowHours){
  const since=now-windowHours*3600e3;
  return (Array.isArray(list)?list:[]).filter(a=>a&&/^GHSA-[\w-]+$/.test(a.ghsa_id||'')&&['critical','high'].includes(a.severity)&&!a.withdrawn_at&&Date.parse(a.published_at)>=since&&Date.parse(a.published_at)<=now&&httpsUrl(a.html_url)).map(a=>{
    // Package, affected range and fixed version always come from the same vulnerability entry.
    const entries=(a.vulnerabilities||[]).filter(v=>v&&v.package&&v.package.name).map(v=>({name:clean(v.package.name),ecosystem:clean(v.package.ecosystem),range:clean(v.vulnerable_version_range)||null,patched:typeof v.first_patched_version==='string'?clean(v.first_patched_version):(v.first_patched_version?.identifier?clean(v.first_patched_version.identifier):null)}));
    const p=entries[0]?{name:entries[0].name,ecosystem:entries[0].ecosystem}:{};
    const same=entries.filter(x=>x.name===p.name);
    const patched=same.length===1?same[0].patched:null,range=same.length===1?same[0].range:null;
    const branches=same.length>1?same.slice(0,4).map(x=>(x.range||'?')+' → '+(x.patched||'aucun correctif indiqué')).join(' ; '):null;
    const names=entries.map(x=>x.name).join(' ');
    return {kind:'ghsa',ids:[a.ghsa_id,...(a.cve_id?[a.cve_id]:[])],package:clean(p.name),ecosystem:eco(clean(p.ecosystem)),date:iso(a.published_at),summary:cut(a.summary,300),description:cut(a.description,700),severity:a.severity,cwes:(a.cwes||[]).map(c=>c.cwe_id).filter(Boolean),patched,range,branches,
      urls:[a.html_url],source:'GitHub Advisory Database',domain:domainOf(names+' '+p.ecosystem,p.ecosystem==='actions'?'DevSecOps':'Informatique'),priority:a.severity==='critical'?2:3};
  });
}

// ---------- writing (facts only) ----------
function cweTerms(cwes){const known=cwes.filter(c=>CWE[c]);return known.slice(0,3).map(c=>c+' — '+CWE[c].name+' : '+CWE[c].def)}
function buildItem(c){
  if (c.kind === 'dot' || c.kind === 'world') return {...c.item, url:c.url, publishedAt:c.publishedAt};
  const first=c.cwes.find(x=>CWE[x]);const g=first?CWE[first]:null;
  const ids=c.ids.join(', ');
  if(c.kind==='kev'){
    const what=c.ids.length>1?c.ids.length+' vulnérabilités activement exploitées':(g?g.name:'vulnérabilité activement exploitée');
    const title=cut(`${named(c.vendor,c.product)} : ${what}`,140);
    const summary=`${named(c.vendor,c.product)} est concerné par ${c.ids.length>1?'plusieurs failles de sécurité':'une faille de sécurité'}. La CISA, l’agence américaine chargée notamment de la cybersécurité, a inscrit cette alerte le ${c.date} dans son catalogue des failles dont l’exploitation est confirmée. Cela signifie qu’un utilisateur ou une organisation qui utilise ce produit doit vérifier si sa version est concernée. Référence : ${ids}.${c.due?' Date limite de correction fixée par la directive : '+c.due+'.':''}${c.ransomware?' Utilisation connue dans des campagnes de rançongiciel.':''}`;
    return {title,category:c.domain,source:c.source,date:c.date,summary,url:c.url,ids:c.ids,sections:[
      {heading:'Contexte et fonctionnement',body:`${named(c.vendor,c.product)} est concerné par ${c.ids.length>1?c.ids.length+' vulnérabilités':'une vulnérabilité'} que la CISA considère comme activement exploitée${c.ids.length>1?'s':''}. Description officielle${c.ids.length>1?' de '+c.ids[0]:''} (en anglais) : ${cut(c.descriptions[0],600)}`},
      {heading:'Termes techniques expliqués',body:[TERMS.CVE,TERMS.KEV,...cweTerms(c.cwes)].join(' ')},
      {heading:'Impact mondial et en entreprise',body:`L’exploitation n’est pas théorique : elle est confirmée par la CISA. Toute organisation qui utilise ${named(c.vendor,c.product)}, en particulier si le service est exposé sur Internet, doit traiter ce point en priorité.${c.ransomware?' Des groupes de rançongiciel l’utilisent : le risque inclut l’arrêt de l’activité.':' Aucune utilisation par des rançongiciels n’est connue à ce jour selon la CISA.'}`},
      {heading:'Exemple professionnel',body:g?`Exemple du type de faiblesse (${first}) : ${g.ex} Une équipe d’exploitation commence par recenser les instances de ${c.product}, vérifie lesquelles sont accessibles depuis Internet, puis applique le correctif ou les mesures d’atténuation de l’éditeur.`:`Une équipe d’exploitation recense les instances de ${c.product}, vérifie lesquelles sont accessibles depuis Internet, puis applique le correctif ou les mesures d’atténuation de l’éditeur.`},
      {heading:'Prévention et actions',body:`Appliquer les mesures publiées par l’éditeur (lien source)${c.due?' avant le '+c.due:''}, ou retirer le service d’Internet si aucun correctif n’existe. ${g?g.prev:'Vérifier ensuite les journaux pour détecter une exploitation antérieure.'} ${TERMS.BOD}`},
      {heading:'À retenir',body:`${ids} : exploitation confirmée, correction prioritaire pour ${named(c.vendor,c.product)}.`}]};
  }
  const what=g?g.name:(c.severity==='critical'?'vulnérabilité critique':'vulnérabilité importante');
  const title=cut(`${c.package} (${c.ecosystem}) : ${what}`,140);
  const versions=c.branches?' Plusieurs branches sont concernées (versions → correctif) : '+c.branches+'.':(c.range?' Versions concernées : '+c.range+'.':'')+(c.patched?' Version corrigée : '+c.patched+'.':' Aucune version corrigée n’est indiquée dans l’avis.');
  const summary=`${c.package} est une bibliothèque ou un composant logiciel distribué dans l’écosystème ${c.ecosystem}. Une faille de niveau ${sev[c.severity]} a été signalée le ${c.date} dans un avis de sécurité GitHub. Elle concerne les projets utilisant une version affectée de cette dépendance, pas automatiquement tous les projets. Référence : ${ids}.${versions}`;
  return {title,category:c.domain,source:c.source,date:c.date,summary,url:c.url,ids:c.ids,sections:[
    {heading:'Contexte et fonctionnement',body:`${c.package} est un paquet de l’écosystème ${c.ecosystem}, utilisé comme dépendance par d’autres logiciels. Résumé officiel (en anglais) : ${c.summary}${c.description&&c.description!==c.summary?' — '+cut(c.description,450):''}`},
    {heading:'Termes techniques expliqués',body:[TERMS.GHSA,TERMS.CVSS,...cweTerms(c.cwes)].join(' ')},
    {heading:'Impact mondial et en entreprise',body:`Une dépendance vulnérable peut exposer les applications qui utilisent une version affectée et réunissent les conditions d’exploitation. Le niveau de gravité seul ne prouve pas que chaque application est vulnérable. Le niveau ${sev[c.severity]} indiqué par l’avis justifie une vérification rapide des projets qui utilisent ${c.package}.`},
    {heading:'Exemple professionnel',body:g?`Exemple du type de faiblesse (${first}) : ${g.ex} Une équipe DevSecOps détecte la dépendance avec son outil d’analyse (SCA), met à jour la version et relance les tests.`:`Une équipe DevSecOps détecte la dépendance avec son outil d’analyse (SCA), met à jour la version et relance les tests.`},
    {heading:'Prévention et actions',body:`${c.branches?'Mettre à jour '+c.package+' vers la version corrigée de sa branche : '+c.branches+'.':c.patched?'Mettre à jour '+c.package+' vers la version '+c.patched+' ou ultérieure.':'Aucune version corrigée n’est encore indiquée : limiter l’exposition et suivre l’avis.'} ${g?g.prev:'Surveiller les dépendances avec des alertes automatiques.'}`},
    {heading:'À retenir',body:`${ids} : mettre à jour ${c.package} dans les projets ${c.ecosystem} concernés.`}]};
}

// ---------- verification and selection ----------
function canonical(url) {
  const u = new URL(url);
  u.hash = '';
  for (const key of [...u.searchParams.keys()]) if (/^(utm_|fbclid$|gclid$)/i.test(key)) u.searchParams.delete(key);
  u.searchParams.sort();
  u.pathname = u.pathname.replace(/\/+$/, '');
  return u.href;
}
const normalizeTitle = title => clean(title).toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim();

async function verifyLinks(candidates, check) {
  // Bound requests, sharing one result for repeated sources (e.g. Dot and upstream).
  const checks = new Map(), pending = candidates.entries(), out = [];
  const worker = async () => {
    for (const [index, c] of pending) {
      for (const u of c.urls) {
        const url = httpsUrl(u);
        if (!url) continue;
        if (!checks.has(url)) checks.set(url, check(url));
        if (await checks.get(url)) { out[index] = {...c,url};break; }
      }
    }
  };
  await Promise.all(Array.from({ length: 5 }, worker));
  return out.filter(Boolean);
}

function select(candidates, previousIds, previousUrls, previousTitles=[]) {
  const seenIds = new Set(previousIds), seenUrls = new Set(previousUrls.filter(httpsUrl).map(canonical));
  const titles = new Set(previousTitles), counts = new Map(), picked = [], dropped = [];
  const sorted = [...candidates].sort((a,b) => a.priority-b.priority || b.date.localeCompare(a.date));
  // Give each topic one place before adding a second item. Verified Dot items come first.
  const ordered = [], extra = [], domains = new Set();
  for (const c of sorted) {
    (domains.has(c.domain) && c.kind !== 'dot' ? extra : ordered).push(c);
    domains.add(c.domain);
  }
  for (const c of [...ordered, ...extra]) {
    const url = canonical(c.url), title = normalizeTitle(c.item?.title);
    if (c.ids.some(i=>seenIds.has(i))) { dropped.push([c.ids[0],'already published']); continue; }
    if (seenUrls.has(url)) { dropped.push([c.ids[0],'source URL already used']); continue; }
    if (title && titles.has(title)) { dropped.push([c.ids[0],'same event']); continue; }
    const count = counts.get(c.domain) || 0;
    if (count >= MAX_PER_DOMAIN && c.kind !== 'dot') { dropped.push([c.ids[0],'domain balance']); continue; }
    if (picked.length >= MAX_ITEMS) break;
    picked.push(c);
    c.ids.forEach(i => seenIds.add(i));
    seenUrls.add(url);
    if (title) titles.add(title);
    counts.set(c.domain, count+1);
  }
  return {picked,dropped};
}
function carryForward(prev, now, windowHours) {
  const live = (prev||[]).filter(p => p?.engine?.mode === 'on-demand')
    .sort((a,b) => Date.parse(b.generatedAt)-Date.parse(a.generatedAt))[0];
  const since = now-windowHours*3600e3-864e5;
  return (live?.items||[]).filter(i => Array.isArray(i.ids) && i.ids.length && Date.parse(i.date+'T00:00:00Z') >= since);
}
function previousKeys(prev) {
  const items = (prev||[]).flatMap(p => p?.items||[]);
  const ids = items.flatMap(i => Array.isArray(i.ids) ? i.ids : [])
    .concat(items.flatMap(i => String(i.summary||'').match(/\b(CVE-\d{4}-\d{4,}|GHSA-[\w-]+)\b/g)||[]));
  return {ids, urls:items.map(i=>i.url).filter(Boolean), titles:items.map(i=>normalizeTitle(i.title)).filter(Boolean)};
}
function buildEdition(picked, now, meta, carried=[]) {
  if (!picked.length) return null;
  const fresh = picked.map(buildItem), ids = new Set(fresh.flatMap(i=>i.ids));
  const urls = new Set(fresh.map(i=>canonical(i.url)));
  const kept = carried.filter(i=>!i.ids.some(x=>ids.has(x)) && !urls.has(canonical(i.url)))
    .slice(0, Math.max(0, MAX_ITEMS-fresh.length));
  const sources = [...new Set(picked.map(c => c.api || (c.kind === 'kev' ? KEV_PAGE :
    c.kind === 'ghsa' ? 'https://github.com/advisories' : c.url)))];
  return {version:1, generatedAt:new Date(now).toISOString(), items:[...fresh,...kept],
    engine:{mode:'on-demand',sources,newItems:fresh.length,carriedItems:kept.length,...meta}};
}

// Keep the wire limits in sync with NativeBriefingEdition.decode(.live).
const locales = ['en','de','zh-Hans','es','it','pt','ja','ko','ar','ru','hi','tr','vi','nl','id'];
const validText = (s,max=2048) => typeof s === 'string' && !!s.trim() && s.length <= max &&
  !/[\x00-\x08\x0b\x0c\x0e-\x1f\u202a\u202b\u202d\u202e]/.test(s);
const validDay = day => typeof day==='string' && /^\d{4}-\d{2}-\d{2}$/.test(day) &&
  Number.isFinite(Date.parse(day)) && iso(day)===day;
const validFields = x => validText(x?.title) && validText(x.category) && validText(x.summary,6000);
const validSections = sections => Array.isArray(sections) && sections.length>=6 && sections.length<=16 &&
  sections.every(s=>validText(s?.heading,200) && validText(s.body,6000));
function completeTranslations(i) {
  return locales.every(l => {
    const t = i.translations?.[l];
    return validFields(t) && validSections(t.sections) && t.sections.length===i.sections.length &&
      !/&(quot|#39|amp|lt|gt|apos);/.test(JSON.stringify(t));
  });
}
function validEdition(d, now, translated=false, maxAge=864e5) {
  if (d?.version!==1 || !Array.isArray(d.items) || !d.items.length || d.items.length>MAX_ITEMS) return 'structure';
  if (Buffer.byteLength(JSON.stringify(d)+'\n')>1048576) return 'size';
  const t = Date.parse(d.generatedAt);
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,9})?(Z|[+-]\d{2}:\d{2})$/.test(d.generatedAt) ||
      !validDay(d.generatedAt.slice(0,10)) || !(t<=now+3e5 && now-t<maxAge)) return 'generatedAt';
  const urls = new Set(), ids = new Set();
  for (const i of d.items) {
    if (!validFields(i) || !validText(i.source)) return 'fields';
    if (!httpsUrl(i.url) || urls.has(canonical(i.url))) return 'url';
    urls.add(canonical(i.url));
    if (!validDay(i.date) || Date.parse(i.date)>t) return 'date';
    if (!validSections(i.sections)) return 'sections';
    if (!Array.isArray(i.ids) || !i.ids.length || i.ids.length>32) return 'ids';
    for (const id of i.ids) {
      if (!validText(id,128) || ids.has(id)) return 'ids';
      ids.add(id);
    }
    if (translated && !completeTranslations(i)) return 'translations';
  }
  return null;
}

// Dot is an optional editorial input on the protected data branch, not a second publisher.
// No arbitrary metadata from an incoming document is passed on to clients.
function fromDot(data, now) {
  const bad = validEdition(data, now, false, 36*3600e3);
  if (bad || data.items.length>MAX_ITEMS) return {state:bad||'too-many',candidates:[]};
  const candidates = [];
  const content = ({title,category,summary,sections}) => ({title,category,summary,
    sections:sections.map(({heading,body})=>({heading,body}))});
  for (const row of data.items) {
    // New editorial submissions need substantive sections; older wire files remain readable.
    if (data.editorialVersion === 2 && (row.summary.trim().split(/\s+/).length < 35 || row.sections.some(section => section.body.trim().split(/\s+/).length < 20))) return {state:'insufficient-context',candidates:[]};
    if (Date.parse(row.date)<Date.parse(data.generatedAt)-2*864e5 ||
        !row.ids.every(id=>/^[\w.:-]+$/.test(id))) return {state:'invalid-item',candidates:[]};
    const {source,date,url,ids} = row;
    const item = {...content(row),source,date,url,ids,contributor:'Dot'};
    if (completeTranslations(row)) item.translations = Object.fromEntries(locales.map(l=>[l,content(row.translations[l])]));
    candidates.push({kind:'dot',ids,urls:[url],date,domain:item.category,priority:-1,item});
  }
  return {state:'received',generatedAt:data.generatedAt,candidates};
}
function readDot(path, now) {
  if (!path || !fs.existsSync(path)) return {state:'absent',candidates:[]};
  try {
    if (fs.statSync(path).size <= 1048576) return fromDot(JSON.parse(fs.readFileSync(path,'utf8')), now);
  } catch { /* malformed input must not stop unrelated collectors */ }
  return {state:'invalid-file',candidates:[]};
}

// ---------- CLI (network only here) ----------
async function getJson(url,headers={},timeout=30000) {
  const r = await fetch(url,{headers:{'User-Agent':'vekaid-briefing-engine',...headers},
    redirect:'error',signal:AbortSignal.timeout(timeout)});
  if (!r.ok) throw Error(url+' HTTP '+r.status);
  return r.json();
}
// Verify external links without credentials. Resolve at connection time, including on redirects.
const privateRanges = new (require('node:net').BlockList)();
for (const [prefix, bits] of [['0.0.0.0',8],['10.0.0.0',8],['100.64.0.0',10],['127.0.0.0',8],
  ['169.254.0.0',16],['172.16.0.0',12],['192.0.0.0',24],['192.0.2.0',24],['192.168.0.0',16],
  ['198.18.0.0',15],['198.51.100.0',24],['203.0.113.0',24],['224.0.0.0',3]]) privateRanges.addSubnet(prefix,bits);
function lookup(host, options, callback) {
  require('node:dns').lookup(host, {family:4}, (err, ip) => {
    if (err || privateRanges.check(ip)) return callback(err||Error('private address'));
    callback(null,ip,4);
  });
}
async function linkOk(url) {
  const signal = AbortSignal.timeout(8000);
  let method = 'HEAD';
  try {
    for (let hop=0; hop<5 && httpsUrl(url); hop++) {
      const {statusCode,headers} = await new Promise((resolve,reject) => {
        require('node:https').request(url,{method,signal,family:4,lookup,agent:false,
          headers:{'User-Agent':'Mozilla/5.0 (compatible; vekaid-briefing-engine)'}}, response => {
          response.destroy();
          resolve(response);
        }).on('error',reject).end();
      });
      if (statusCode>=200 && statusCode<300) return true;
      if (statusCode>=300 && statusCode<400 && headers.location) url = new URL(headers.location,url).href;
      else if (method==='HEAD' && [403,405].includes(statusCode)) method='GET';
      else return false;
    }
  } catch { /* unreachable, refused, or timed out */ }
  return false;
}
async function main() {
  const [cmd,a,b,dotPath] = process.argv.slice(2);
  const now=Date.now(), windowHours=Number(process.env.BRIEFING_WINDOW_HOURS||96);
  if (cmd==='research') {
    const prev = a && fs.existsSync(a) ? JSON.parse(fs.readFileSync(a,'utf8')) : [];
    const dot = readDot(dotPath, now);
    const headers = process.env.GITHUB_TOKEN ? {Authorization:'Bearer '+process.env.GITHUB_TOKEN} : {};
    let kev = null, kevFrom = null;
    for (const u of KEV_URLS) {
      try { kev=await getJson(u);kevFrom=u;break; }
      catch(e) { console.log('::warning::KEV source unavailable: '+e.message); }
    }
    let ghsa = [];
    try { ghsa=await getJson(GHSA_API+'?type=reviewed&per_page=100&sort=published&direction=desc',headers); }
    catch(e) { console.log('::warning::GitHub Advisory Database unavailable: '+e.message); }
    const world = await require('./briefing-world.cjs').collect(getJson, now, windowHours, headers);
    if (!kev && !ghsa.length && !dot.candidates.length && world.checked===world.unavailable.length)
      throw Error('No primary source reachable: nothing published, last valid edition kept');
    const candidates = [...dot.candidates,...world.candidates,...fromKev(kev,now,windowHours),...fromGhsa(ghsa,now,windowHours)];
    const {state, generatedAt} = dot;
    fs.writeFileSync(b,JSON.stringify({researchedAt:new Date(now).toISOString(),windowHours,kevFrom,
      ghsaCount:ghsa.length,previous:previousKeys(prev),carried:carryForward(prev,now,windowHours),
      dot:{state,generatedAt},world:{checked:world.checked,unavailable:world.unavailable},candidates}));
    console.log(`research: ${candidates.length} candidates, Dot: ${state}, ${world.candidates.length} world items, ${world.unavailable.length} feeds unavailable`);
  } else if (cmd==='verify') {
    const r = JSON.parse(fs.readFileSync(a,'utf8'));
    const checked = await verifyLinks(r.candidates,linkOk);
    if (r.candidates.length && !checked.length) throw Error('No reachable primary link');
    const {picked,dropped} = select(checked,r.previous.ids,r.previous.urls,r.previous.titles);
    const dot = {...r.dot, verified:checked.filter(c=>c.kind==='dot').length, selected:picked.filter(c=>c.kind==='dot').length};
    const edition = buildEdition(picked,Date.now(),{windowHours:r.windowHours,researchedAt:r.researchedAt,
      kevFrom:r.kevFrom,world:r.world,dot,dropped:dropped.length+r.candidates.length-checked.length},r.carried||[]);
    console.log('Dot:',dot);
    if (!edition) { fs.writeFileSync(b,'null');console.log('verify: no new verified item');return; }
    const bad=validEdition(edition,Date.now());if (bad) throw Error('edition invalid: '+bad);
    fs.writeFileSync(b,JSON.stringify(edition)+'\n');
    console.log('verify: '+edition.items.length+' verified items');
  } else { throw Error('usage: briefing-engine.cjs research|verify <in> <out> [dot.json]'); }
}
if(require.main===module)main().catch(e=>{console.error(e.message);process.exitCode=1});
module.exports={fromKev,fromGhsa,fromDot,buildItem,verifyLinks,select,previousKeys,carryForward,buildEdition,validEdition,domainOf};
