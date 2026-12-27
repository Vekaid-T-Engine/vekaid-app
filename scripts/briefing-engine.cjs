#!/usr/bin/env node
// VEKAID on-demand world briefing engine (runs in GitHub Actions, no paid service, no secret in the app).
//   node scripts/briefing-engine.cjs research <previous.json> <candidates.json>   fetch primary sources
//   node scripts/briefing-engine.cjs verify   <candidates.json> <edition.json>    check links, select, write
// Sources (primary, free): CISA Known Exploited Vulnerabilities catalogue (cisa.gov, official GitHub mirror as
// fallback), GitHub Advisory Database (reviewed advisories), and an allowlist of first-party stable releases.
// Source-specific facts come from source fields; definitions and professional exercises are clearly general guidance.
// When nothing new is verified, no edition is written.
'use strict';
const fs=require('node:fs');
const {CWE,TERMS}=require('./briefing-glossary.cjs');

const KEV_URLS=['https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json','https://raw.githubusercontent.com/cisagov/kev-data/main/known_exploited_vulnerabilities.json'];
const KEV_PAGE='https://www.cisa.gov/known-exploited-vulnerabilities-catalog';
const GHSA_API='https://api.github.com/advisories';
// Bounded edition, not a required article quota. Never fill with invented or unverified items.
const MAX_ITEMS=15,MAX_PER_DOMAIN=4;
// First-party stable release metadata only; no arbitrary feeds or release-body instructions.
const RELEASE_PROJECTS=[
  {repo:'ollama/ollama',label:'Ollama',domain:'Technologies IA'},
  {repo:'huggingface/transformers',label:'Hugging Face Transformers',domain:'Technologies IA'},
  {repo:'microsoft/vscode',label:'Visual Studio Code',domain:'Développement'},
  {repo:'kubernetes/kubernetes',label:'Kubernetes',domain:'Plateformes cloud'}
];

const DOMAINS=[
  ['IA',/\b(torch|pytorch|tensorflow|keras|transformers|langchain|llama|vllm|openai|anthropic|onnx|diffusers|gradio|mlflow|huggingface|litellm|ollama|comfyui|sentence-transformers|nvidia triton|mcp|jupyter|llm)\b|mcp-server/i],
  ['Cloud',/\b(aws|amazon|azure|gcp|google cloud|kubernetes|k8s|helm|terraform|docker|containerd|minio|openstack|vmware|vcenter|esxi|oracle cloud)\b/i],
  ['DevSecOps',/\b(jenkins|gitlab|github|actions|argo|tekton|sonarqube|trivy|teamcity|bamboo|circleci|npm|webpack|vite|eslint|maven|gradle)\b/i],
  ['Infrastructures',/\b(cisco|fortinet|fortios|fortigate|palo alto|pan-os|ivanti|juniper|citrix|netscaler|f5|big-ip|sonicwall|zyxel|netgear|d-link|tp-link|hikvision|checkpoint|check point|sophos|router|firewall|vpn|exchange|windows server|active directory)\b/i]
];
const domainOf=(text,fallback)=>{for(const [d,re] of DOMAINS)if(re.test(text))return d;return fallback};
const iso=d=>new Date(d).toISOString().slice(0,10);
const httpsUrl=u=>{try{const x=new URL(u);return x.protocol==='https:'&&!x.username&&!x.password?x.href:null}catch{return null}};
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

function fromReleases(repo,list,now,windowHours){
  const project=RELEASE_PROJECTS.find(p=>p.repo===repo);
  if(!project||!Array.isArray(list))return [];
  const since=now-windowHours*3600e3;
  return list.flatMap(r=>{
    const published=Date.parse(r?.published_at),tag=r?.tag_name;
    if(!r||r.draft!==false||r.prerelease!==false||!Number.isSafeInteger(r.id)||r.id<=0||
       !(published>=since&&published<=now)||typeof tag!=='string'||!/^[a-zA-Z0-9][a-zA-Z0-9._+-]{0,79}$/.test(tag))return [];
    const expected='https://github.com/'+repo+'/releases/tag/'+tag;
    if(httpsUrl(r.html_url)!==expected)return [];
    return [{kind:'release',repo,label:project.label,domain:project.domain,tag,date:iso(published),
      ids:['release:'+repo+':'+r.id],source:project.label+' · GitHub Releases',urls:[expected],priority:4}];
  });
}
function releaseItem(c){
  const version=c.label+' '+c.tag;
  return {title:cut(version+' : version stable publiée',140),category:c.domain,source:c.source,date:c.date,
    summary:version+' a été publiée le '+c.date+' dans le dépôt officiel '+c.repo+'. La source donne accès aux notes de version ; aucune fonctionnalité ou amélioration de sécurité n’est déduite du numéro.',
    url:c.url,ids:c.ids,sections:[
      {heading:'Contexte et fonctionnement',body:'La page de version officielle identifie '+version+' comme une publication non marquée brouillon ni préversion. La date provient du champ de publication GitHub.'},
      {heading:'Termes techniques expliqués',body:'Une version est un état identifié d’un logiciel. Un tag est un repère de version dans le dépôt ; il ne signifie pas à lui seul que le logiciel a été audité.'},
      {heading:'Impact mondial et en entreprise',body:'Les équipes qui utilisent '+c.label+' peuvent examiner cette publication. Son impact fonctionnel, ses exigences et ses éventuelles corrections ne sont pas établis par les seules métadonnées.'},
      {heading:'Exemple professionnel',body:'Dans un environnement de test, relève la version installée, compare-la à '+c.tag+' et consigne les différences documentées par le projet.'},
      {heading:'Prévention et actions',body:'Lire les notes officielles, vérifier la compatibilité et l’intégrité des artefacts. Ne pas mettre automatiquement à jour une production sur la seule annonce.'},
      {heading:'À retenir',body:version+' : publication officielle datée du '+c.date+'. Le lien source permet de vérifier ses changements réels.'}]};
}

// ---------- writing (facts only) ----------
function cweTerms(cwes){const known=cwes.filter(c=>CWE[c]);return known.slice(0,3).map(c=>c+' — '+CWE[c].name+' : '+CWE[c].def)}
function buildItem(c){
  if(c.kind==='release')return releaseItem(c);
  const first=c.cwes.find(x=>CWE[x]);const g=first?CWE[first]:null;
  const ids=c.ids.join(', ');
  if(c.kind==='kev'){
    const what=c.ids.length>1?c.ids.length+' vulnérabilités activement exploitées':(g?g.name:'vulnérabilité activement exploitée');
    const title=cut(`${named(c.vendor,c.product)} : ${what}`,140);
    const summary=`La CISA a ajouté le ${c.date} ${c.ids.length>1?'les vulnérabilités '+ids:'la vulnérabilité '+ids} (${named(c.vendor,c.product)}) à son catalogue des vulnérabilités dont l’exploitation est confirmée.${c.due?' Date limite de correction fixée par la directive : '+c.due+'.':''}${c.ransomware?' Utilisation connue dans des campagnes de rançongiciel.':''}`;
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
  const summary=`GitHub a publié le ${c.date} l’avis ${ids}, de niveau ${sev[c.severity]}, pour le paquet ${c.package} (${c.ecosystem}).${versions}`;
  return {title,category:c.domain,source:c.source,date:c.date,summary,url:c.url,ids:c.ids,sections:[
    {heading:'Contexte et fonctionnement',body:`${c.package} est un paquet de l’écosystème ${c.ecosystem}, utilisé comme dépendance par d’autres logiciels. Résumé officiel (en anglais) : ${c.summary}${c.description&&c.description!==c.summary?' — '+cut(c.description,450):''}`},
    {heading:'Termes techniques expliqués',body:[TERMS.GHSA,TERMS.CVSS,...cweTerms(c.cwes)].join(' ')},
    {heading:'Impact mondial et en entreprise',body:`Une dépendance vulnérable touche toutes les applications qui l’intègrent, souvent sans que leurs équipes le sachent. Le niveau ${sev[c.severity]} indiqué par l’avis justifie une vérification rapide des projets qui utilisent ${c.package}.`},
    {heading:'Exemple professionnel',body:g?`Exemple du type de faiblesse (${first}) : ${g.ex} Une équipe DevSecOps détecte la dépendance avec son outil d’analyse (SCA), met à jour la version et relance les tests.`:`Une équipe DevSecOps détecte la dépendance avec son outil d’analyse (SCA), met à jour la version et relance les tests.`},
    {heading:'Prévention et actions',body:`${c.branches?'Mettre à jour '+c.package+' vers la version corrigée de sa branche : '+c.branches+'.':c.patched?'Mettre à jour '+c.package+' vers la version '+c.patched+' ou ultérieure.':'Aucune version corrigée n’est encore indiquée : limiter l’exposition et suivre l’avis.'} ${g?g.prev:'Surveiller les dépendances avec des alertes automatiques.'}`},
    {heading:'À retenir',body:`${ids} : mettre à jour ${c.package} dans les projets ${c.ecosystem} concernés.`}]};
}

// ---------- verification and selection ----------
async function verifyLinks(candidates,check){
  const out=[];for(const c of candidates){for(const u of c.urls){const url=httpsUrl(u);if(url&&await check(url)){out.push({...c,url});break}}}return out;
}
function select(candidates,previousIds,previousUrls){
  const seenIds=new Set(previousIds),seenUrls=new Set(previousUrls),perDomain={},picked=[],dropped=[];
  const sorted=[...candidates].sort((a,b)=>a.priority-b.priority||b.date.localeCompare(a.date));
  const urgent=sorted.filter(c=>c.kind!=='release'&&c.priority<=2);
  const routine=sorted.filter(c=>c.kind!=='release'&&c.priority>2);
  const releases=sorted.filter(c=>c.kind==='release');
  // Never displace confirmed exploitation or critical advisories for general product releases.
  // Reserve up to three early opportunities for technology news, then fill from verified candidates.
  for(const c of [...urgent,...releases.slice(0,3),...routine,...releases.slice(3)]){
    if(c.ids.some(i=>seenIds.has(i))){dropped.push([c.ids[0],'already published']);continue}
    if(seenUrls.has(c.url)){dropped.push([c.ids[0],'source URL already used']);continue}
    if((perDomain[c.domain]||0)>=MAX_PER_DOMAIN){dropped.push([c.ids[0],'domain balance']);continue}
    if(picked.length>=MAX_ITEMS)break;
    picked.push(c);c.ids.forEach(i=>seenIds.add(i));seenUrls.add(c.url);perDomain[c.domain]=(perDomain[c.domain]||0)+1;
  }
  return {picked,dropped};
}
function carryForward(prev,now,windowHours){const live=(prev||[]).filter(p=>p&&p.engine&&p.engine.mode==='on-demand').sort((a,b)=>Date.parse(b.generatedAt)-Date.parse(a.generatedAt))[0];if(!live)return [];const since=now-windowHours*3600e3-864e5;return (live.items||[]).filter(i=>Array.isArray(i.ids)&&i.ids.length&&Date.parse(i.date+'T00:00:00Z')>=since)}
function previousKeys(prev){const items=[].concat(...(prev||[]).map(p=>p?.items||[]));return {ids:items.flatMap(i=>Array.isArray(i.ids)?i.ids:[]).concat(items.flatMap(i=>String(i.summary||'').match(/\b(CVE-\d{4}-\d{4,}|GHSA-[\w-]+)\b/g)||[])),urls:items.map(i=>i.url).filter(Boolean)}}
// A new edition exists only when at least one new item is verified. Items of the previous on-demand edition
// that are still inside the window are carried after the new ones (with their translations), so a second
// refresh never replaces important items with lower-priority leftovers.
function buildEdition(picked,now,meta,carried=[]){
  if(!picked.length)return null;
  const fresh=picked.map(buildItem),ids=new Set(fresh.flatMap(i=>i.ids)),urls=new Set(fresh.map(i=>i.url));
  const kept=carried.filter(i=>!i.ids.some(x=>ids.has(x))&&!urls.has(i.url)).slice(0,Math.max(0,MAX_ITEMS-fresh.length));
  return {version:1,generatedAt:new Date(now).toISOString(),items:[...fresh,...kept],engine:{mode:'on-demand',sources:[KEV_PAGE,'https://github.com/advisories',...new Set(picked.filter(c=>c.kind==='release').map(c=>'https://github.com/'+c.repo+'/releases'))],newItems:fresh.length,carriedItems:kept.length,...meta}};
}
function validEdition(d,now){
  if(!d||d.version!==1||!Array.isArray(d.items)||!d.items.length||d.items.length>MAX_ITEMS)return 'structure';
  const t=Date.parse(d.generatedAt);if(!(t<=now+3e5&&now-t<864e5))return 'generatedAt';
  const urls=new Set;
  for(const i of d.items){
    if(!['title','category','source','date','summary','url'].every(k=>typeof i[k]==='string'&&i[k].trim()&&i[k].length<=(k==='summary'?6000:2048)))return 'fields';
    if(!httpsUrl(i.url)||urls.has(i.url))return 'url';urls.add(i.url);
    if(!/^\d{4}-\d{2}-\d{2}$/.test(i.date)||Date.parse(i.date)>t)return 'date';
    if(!Array.isArray(i.sections)||i.sections.length<6||!i.sections.every(s=>s.heading.trim()&&s.body.trim()&&s.body.length<=6000))return 'sections';
    if(!Array.isArray(i.ids)||!i.ids.length)return 'ids';
  }
  return null;
}

// ---------- CLI (network only here) ----------
async function getJson(url,headers={}){const r=await fetch(url,{headers:{'User-Agent':'vekaid-briefing-engine',...headers},signal:AbortSignal.timeout(30000)});if(!r.ok)throw Error(url+' HTTP '+r.status);return r.json()}
async function linkOk(url){for(const method of ['HEAD','GET']){try{const r=await fetch(url,{method,redirect:'follow',headers:{'User-Agent':'Mozilla/5.0 (compatible; vekaid-briefing-engine)'},signal:AbortSignal.timeout(15000)});if(r.status<400)return true;if(r.status!==405&&r.status!==403)return false}catch{}}return false}
async function main(){
  const [cmd,a,b]=process.argv.slice(2);const now=Date.now();const windowHours=Number(process.env.BRIEFING_WINDOW_HOURS||96);
  if(cmd==='research'){
    const prev=a&&fs.existsSync(a)?JSON.parse(fs.readFileSync(a,'utf8')):[];
    let kev=null,kevFrom=null;for(const u of KEV_URLS){try{kev=await getJson(u);kevFrom=u;break}catch(e){console.log('::warning::KEV source unavailable: '+e.message)}}
    let ghsa=[];try{ghsa=await getJson(GHSA_API+'?type=reviewed&per_page=100&sort=published&direction=desc',process.env.GITHUB_TOKEN?{Authorization:'Bearer '+process.env.GITHUB_TOKEN,'X-GitHub-Api-Version':'2022-11-28'}:{})}catch(e){console.log('::warning::GitHub Advisory Database unavailable: '+e.message)}
    if(!kev&&!ghsa.length)throw Error('No primary source reachable: nothing published, last valid edition kept');
    const releaseGroups=await Promise.all(RELEASE_PROJECTS.map(async p=>{
      try{
        const list=await getJson('https://api.github.com/repos/'+p.repo+'/releases?per_page=5',process.env.GITHUB_TOKEN?{Authorization:'Bearer '+process.env.GITHUB_TOKEN,'X-GitHub-Api-Version':'2022-11-28'}:{});
        return fromReleases(p.repo,list,now,windowHours);
      }catch{console.log('::warning::Official release source unavailable: '+p.repo);return []}
    }));
    const candidates=[...fromKev(kev,now,windowHours),...fromGhsa(ghsa,now,windowHours),...releaseGroups.flat()];
    fs.writeFileSync(b,JSON.stringify({researchedAt:new Date(now).toISOString(),windowHours,kevFrom,ghsaCount:ghsa.length,previous:previousKeys(prev),carried:carryForward(prev,now,windowHours),candidates},null,1));
    console.log(`research: ${candidates.length} candidate(s) from ${kevFrom?'CISA KEV':'no KEV'} and ${ghsa.length} GitHub advisories (window ${windowHours} h)`);
  }else if(cmd==='verify'){
    const r=JSON.parse(fs.readFileSync(a,'utf8'));
    const checked=await verifyLinks(r.candidates,linkOk);
    const {picked,dropped}=select(checked,r.previous.ids,r.previous.urls);
    for(const c of r.candidates)if(!checked.some(x=>x.ids[0]===c.ids[0]))dropped.push([c.ids[0],'no reachable primary link']);
    const edition=buildEdition(picked,now,{windowHours:r.windowHours,researchedAt:r.researchedAt,kevFrom:r.kevFrom,dropped:dropped.length},r.carried||[]);
    for(const [id,why] of dropped)console.log('dropped '+id+': '+why);
    if(!edition){fs.writeFileSync(b,'null');console.log('verify: no new verified item; nothing will be published');return}
    const bad=validEdition(edition,now);if(bad)throw Error('edition invalid: '+bad);
    fs.writeFileSync(b,JSON.stringify(edition,null,2)+'\n');console.log('verify: '+edition.items.length+' verified item(s): '+edition.items.map(i=>i.ids[0]).join(', '));
  }else{console.error('usage: briefing-engine.cjs research|verify <in> <out>');process.exitCode=2}
}
if(require.main===module)main().catch(e=>{console.error(e.message);process.exitCode=1});
module.exports={fromKev,fromGhsa,fromReleases,buildItem,verifyLinks,select,previousKeys,carryForward,buildEdition,validEdition,domainOf};
