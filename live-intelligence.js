(()=>{'use strict';
 function validate(v,now=Date.now()){
 if(!v||typeof v.observed_at!=='string'||v.format!=='vekaid.live.v1'||!Number.isFinite(Date.parse(v.observed_at))||Date.parse(v.observed_at)>now+60000||!Array.isArray(v.providers)||v.providers.length>5)throw Error('Invalid snapshot');
 const providers=['claude','codex','chatgpt-images','ollama','wangp'];const seen=new Set();const rows=v.providers.map(p=>{if(!p||!providers.includes(p.id)||seen.has(p.id)||!['unknown','process-present','process-absent','limited','available','busy'].includes(p.state))throw Error('Invalid provider');seen.add(p.id);const q=p.used_percent;if(q!=null&&(!Number.isFinite(q)||q<0||q>100))throw Error('Invalid percentage');return {id:p.id,state:p.state,used_percent:q??null,reset_at:typeof p.reset_at==='string'&&Number.isFinite(Date.parse(p.reset_at))?p.reset_at:null}});
 const h=v.hardware||{},hardware={};for(const k of ['cpu_percent','ram_percent','gpu_percent','gpu_temperature_c','vram_percent','storage_percent'])if(Number.isFinite(h[k])&&h[k]>=0&&h[k]<= (k==='gpu_temperature_c'?150:100))hardware[k]=h[k];for(const [k,part,total,invert] of [['vram_percent','vram_used_mib','vram_total_mib',false],['storage_percent','storage_free_bytes','storage_total_bytes',true]]){const a=h[part],b=h[total];if(Number.isFinite(a)&&Number.isFinite(b)&&b>0&&b<=Number.MAX_SAFE_INTEGER&&a>=0&&a<=b)hardware[k]=Math.round(1000*(invert?1-a/b:a/b))/10}return {format:v.format,observed_at:v.observed_at,providers:rows,hardware};
 }

const {languages,labels}=window.VEKAID_LIVE_LOCALES;
function translate(a,b,locale){const row=labels.find(x=>x[0]===a);return row?.[languages.indexOf(locale)]||(locale==='fr'?a:b||a)}
function isStale(snapshot,now=Date.now()){return !snapshot||now-Date.parse(snapshot.observed_at)>=120000}
function acceptSnapshot(previous,input,now=Date.now()){const next=validate(input,now);if(previous&&Date.parse(next.observed_at)<Date.parse(previous.observed_at))throw Error('Older snapshot');return next}

function bridgeURL(raw){const u=new URL(raw);if(u.protocol!=='https:'||u.username||u.password||u.port||!u.hostname.endsWith('.ts.net')||!['/','/v1/snapshot'].includes(u.pathname)||u.search||u.hash)throw Error('Private HTTPS address required');return u.origin+'/v1/snapshot'}
class BridgeError extends Error {
 constructor(code){super(code);this.code=code}
}
async function fetchSnapshot(endpoint,token,signal){
 const response=await fetch(endpoint,{headers:{Authorization:'Bearer '+token},cache:'no-store',credentials:'omit',redirect:'error',referrerPolicy:'no-referrer',signal});
 if(!response.ok)throw new BridgeError(response.status===401?'auth':response.status===403?'origin':response.status===503?'snapshot':'http');
 const length=(response.headers?.get?.('Content-Length')??null);
 if(length!==null&&(!/^\d+$/.test(length)||Number(length)>65536))throw new BridgeError('snapshot');
 const reader=response.body?.getReader?.();
 if(!reader){
  if(length===null)throw new BridgeError('snapshot');
  const bytes=new Uint8Array(await response.arrayBuffer());
  return decodeSnapshot(bytes);
 }
 const bytes=new Uint8Array(65536);
 let offset=0;
 try{
  for(;;){
   const chunk=await reader.read();
   if(chunk.done)break;
   if(offset+chunk.value.byteLength>bytes.length)throw new BridgeError('snapshot');
   bytes.set(chunk.value,offset);
   offset+=chunk.value.byteLength;
  }
 }finally{await reader.cancel().catch(()=>{})}
 return decodeSnapshot(bytes.subarray(0,offset));
}
function decodeSnapshot(bytes){
 if(bytes.byteLength>65536)throw new BridgeError('snapshot');
 try{return JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes))}
 catch{throw new BridgeError('snapshot')}
}
function rememberSnapshot(storage,snapshot,key){
 try{storage().setItem(key,JSON.stringify(snapshot))}catch{}
}
function retryDelay(failures){return Math.min(60000,3000*2**Math.min(failures-1,5))}
const importedMissionStates = Object.freeze({"queued":["En attente","Queued"],"approved":["Approuvée","Approved"],"running":["En cours","Running"],"completed":["Terminée","Completed"],"failed":["En échec","Failed"],"expired":["Expirée","Expired"],"interrupted":["Interrompue","Interrupted"]});
const deviceKey='vekaid.live.device.v1';
let sessionPairing=null,pendingInvite=null;
try{
 const fragment=new URLSearchParams(location.hash.slice(1));
 if(fragment.has('pair')){
  const code=fragment.get('pair'),endpoint=bridgeURL(fragment.get('pc'));
  if(/^[A-Za-z0-9_-]{43}$/.test(code))pendingInvite={code,endpoint};
  history.replaceState(null,'',location.pathname+location.search);
 }
 const saved=JSON.parse(localStorage.getItem(deviceKey));
 if(saved&&/^[A-Za-z0-9_-]{43}$/.test(saved.token))sessionPairing={endpoint:bridgeURL(saved.endpoint),token:saved.token};
}catch{}

function liveIntelligence({locale,layer,$}){
 const t=(a,b)=>translate(a,b,locale);
 const body=layer('Live Intelligence',t('Supervision locale · aucune donnée inventée','Local monitoring · no invented data'),'<div id="live-monitor"></div>');
 const root=$('#live-monitor',body),key='vekaid.live.snapshot.v1',providers=['claude','codex','chatgpt-images','ollama','wangp'];
 const make=(tag,txt,parent,cls)=>{const n=document.createElement(tag);n.textContent=txt;if(cls)n.className=cls;parent.append(n);return n};
 const button=(txt,parent,fn)=>{const n=make('button',txt,parent,'v23-btn');n.type='button';n.onclick=fn;return n};
 let snapshot=null,wasStale=true,revision=0,bridge=null,requestController=null,source='saved';
 try{snapshot=validate(JSON.parse(localStorage.getItem(key)))}catch{}
 const status=make('section','',root,'live-card live-status');status.setAttribute('role','status');
 const connection=make('section','',root,'live-card');make('h3',t('Connexion privée','Private connection'),connection);make('p',t('Lecture seule · aucune commande distante','Read only · no remote command'),connection,'live-muted');
 const addrLabel=make('label',t('Adresse HTTPS du PC','PC HTTPS address'),connection,'live-label');const address=make('input','',addrLabel);address.type='url';address.autocomplete='off';address.placeholder='https://…ts.net';make('p',t('Utilise l’adresse HTTPS réelle fournie par Tailscale Serve et le jeton privé du pont Windows. Le PC doit être allumé.','Use the actual HTTPS address from Tailscale Serve and the private Windows bridge token. The PC must be on.'),connection,'live-muted');
 const tokenLabel=make('label',t('Jeton de connexion','Connection token'),connection,'live-label');const secret=make('input','',tokenLabel);secret.type='password';secret.autocomplete='off';secret.spellcheck=false;
 const linkStatus=make('p','',connection,'live-feedback');linkStatus.setAttribute('role','status');
 const connect=button(t('Connecter','Connect'),connection,()=>{let endpoint;try{endpoint=bridgeURL(address.value.trim());if(!/^[A-Za-z0-9_-]{32,256}$/.test(secret.value.trim()))throw Error('token')}catch{linkStatus.textContent=t('Adresse ou jeton invalide','Invalid address or token');return}stopBridge();bridge={endpoint,token:secret.value.trim(),next:0};sessionPairing={endpoint,token:secret.value.trim()};secret.value='';connect.disabled=true;disconnect.disabled=false;poll()});
 let resetPairingControls=()=>{};
 {
  const inviteLabel=make('label',t('Lien d’invitation privé','Private invitation link'),connection,'live-label');
  const inviteInput=make('input','',inviteLabel);inviteInput.type='password';inviteInput.autocomplete='off';inviteInput.spellcheck=false;
  inviteInput.placeholder=t('Coller une nouvelle invitation','Paste a new invitation');
  inviteLabel.hidden=!!sessionPairing;
  const scan=button(t('Scanner une invitation','Scan invitation'),connection,()=>cameraInput.click());
  const cameraInput=make('input','',connection);cameraInput.type='file';cameraInput.accept='image/*';cameraInput.setAttribute('capture','environment');cameraInput.hidden=true;
  scan.hidden=typeof window.BarcodeDetector!=='function'||!!sessionPairing;
  cameraInput.onchange=async()=>{try{const file=cameraInput.files[0];if(!file||file.size>15000000)return;const bmp=await createImageBitmap(file);try{const codes=await new window.BarcodeDetector({formats:['qr_code']}).detect(bmp);if(codes.length!==1)throw Error('QR');inviteInput.value=codes[0].rawValue;linkStatus.textContent=t('Invitation détectée. Confirmez l’association.','Invitation detected. Confirm pairing.')}finally{bmp.close()}}catch{linkStatus.textContent=t('QR non lisible. Collez le lien privé.','QR unreadable. Paste the private link.')}finally{cameraInput.value=''}};
  make('p',t('Invitation reçue. Associez uniquement votre propre PC. La clé de lecture sera mémorisée dans ce navigateur pour 30 jours maximum.','Invitation received. Pair only your own PC. The read-only credential will be stored in this browser for up to 30 days.'),connection,'live-muted');
  const pair=button(t('Associer cet appareil','Pair this device'),connection,async()=>{
   let invite=pendingInvite;
   try{if(inviteInput.value.trim()){const u=new URL(inviteInput.value.trim());if(u.origin!==location.origin||u.pathname!=='/vekaid-app/'||u.search)throw Error('invite');const p=new URLSearchParams(u.hash.slice(1));const code=p.get('pair');if(!/^[A-Za-z0-9_-]{43}$/.test(code))throw Error('invite');invite={code,endpoint:bridgeURL(p.get('pc'))};}if(!invite)throw Error('invite')}catch{linkStatus.textContent=t('Collez une invitation privée valide.','Paste a valid private invitation.');return}
   inviteInput.value='';
   pair.disabled=true;
   const ctl=new AbortController(),timeout=setTimeout(()=>ctl.abort(),10000);
   try{
    const response=await fetch(new URL('/v1/pair',invite.endpoint),{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({code:invite.code}),credentials:'omit',cache:'no-store',redirect:'error',referrerPolicy:'no-referrer',signal:ctl.signal});
    if(!response.ok)throw Error('pairing');
    const data=await response.json();
    if(!/^[A-Za-z0-9_-]{43}$/.test(data.credential))throw Error('credential');
    if(!root.isConnected)return;
    stopBridge();pendingInvite=null;sessionPairing={endpoint:invite.endpoint,token:data.credential};
    try{localStorage.setItem(deviceKey,JSON.stringify(sessionPairing))}catch{make('p',t('Stockage indisponible : connexion pour cette session seulement.','Storage unavailable: connected for this session only.'),connection,'live-muted')}
    bridge={...sessionPairing,next:0};address.value=new URL(bridge.endpoint).origin;connect.disabled=true;disconnect.disabled=false;pair.hidden=true;inviteLabel.hidden=true;scan.hidden=true;poll();
   }catch{linkStatus.textContent=t('Invitation expirée, déjà utilisée ou connexion impossible.','Invitation expired, already used or connection failed.');pair.disabled=false}
   finally{clearTimeout(timeout)}
  });
  pair.hidden=!!sessionPairing;
  resetPairingControls=()=>{inviteInput.value='';inviteLabel.hidden=false;scan.hidden=typeof window.BarcodeDetector!=='function';pair.hidden=false;pair.disabled=false};
 }
 const disconnect=button(t('Déconnecter','Disconnect'),connection,()=>{stopBridge();linkStatus.textContent='';secret.value='';resetPairingControls()});disconnect.disabled=true;
 function stopBridge(forget=true){if(forget){sessionPairing=null;try{localStorage.removeItem(deviceKey)}catch{}}bridge=null;requestController?.abort();requestController=null;connect.disabled=false;disconnect.disabled=true}
 async function poll(){
  const current=bridge;
  if(!current||requestController||!root.isConnected||document.hidden)return;
  const controller=new AbortController();
  requestController=controller;
  const timeout=setTimeout(()=>controller.abort(),15000);
  try{
   const raw=await fetchSnapshot(current.endpoint,current.token,controller.signal);
   if(bridge!==current||!root.isConnected)return;
   let next;
   try{next=acceptSnapshot(snapshot,raw)}catch{throw new BridgeError('snapshot')}
   snapshot=next;
   source='private';
   rememberSnapshot(()=>localStorage,next,key);
   current.failures=0;
   current.next=Date.now()+15000;
   render();
   linkStatus.textContent=t('Dernier relevé reçu','Last snapshot received');
  }catch(error){
   if(bridge!==current||!root.isConnected)return;
   if(error.code==='auth'){
    stopBridge();
    linkStatus.textContent=t('Connexion refusée. Associez de nouveau cet appareil ou saisissez le jeton du pont.','Connection rejected. Pair this device again or enter the bridge token.');
    return;
   }
   current.failures=(current.failures||0)+1;
   current.next=Date.now()+retryDelay(current.failures);
   if(controller.signal.aborted)linkStatus.textContent=t('Délai dépassé. Nouvelle tentative automatique.','Timed out. Retrying automatically.');
   else if(error.code==='snapshot')linkStatus.textContent=t('Relevé Windows indisponible ou invalide. Nouvelle tentative automatique.','Windows snapshot unavailable or invalid. Retrying automatically.');
   else if(error.code==='origin')linkStatus.textContent=t('Origine refusée. Ouvrez le site VEKAID officiel directement.','Origin rejected. Open the official VEKAID site directly.');
   else linkStatus.textContent=t('Connexion privée impossible. Vérifiez Tailscale et ouvrez VEKAID dans un onglet.','Private connection failed. Check Tailscale and open VEKAID in a browser tab.');
  }finally{
   clearTimeout(timeout);
   if(requestController===controller)requestController=null;
  }
 }
 const resume=()=>{
  if(!bridge||document.hidden||!root.isConnected)return;
  bridge.next=0;
  poll();
 };
 window.addEventListener?.('online',resume);
 document.addEventListener?.('visibilitychange',resume);
 const agents=make('section','',root,'live-card');make('h3',t('IA / Agents','AI / Agents'),agents);
 const rows=make('div','',agents,'live-providers');
 const routing=make('p','',agents,'live-muted');
 const hardware=make('section','',root,'live-card');make('h3',t('Matériel','Hardware'),hardware);
 const metrics=make('div','',hardware,'live-metrics');
 const imports=make('section','',root,'live-card');
 const label=make('label',t('Importer un rapport JSON local','Import local JSON report'),imports,'live-label');
 const input=make('input','',label,'live-file');input.type='file';input.accept='.json,application/json';input.id='live-report-file';
 const feedback=make('p','',imports,'live-feedback');feedback.setAttribute('role','status');
 const clear=button(t('Effacer le rapport local','Clear local report'),imports,()=>{revision++;try{localStorage.removeItem(key)}catch{feedback.textContent=t('Rapport refusé. Dernière observation conservée.','Report rejected. Previous observation retained.');return}stopBridge();linkStatus.textContent='';snapshot=null;source='local';input.value='';feedback.textContent='';render()});
 const deck=make('section','',root,'live-card');make('h3','Command Deck',deck);
 make('p',t('Brouillon uniquement · aucune commande envoyée','Draft only · no command sent'),deck,'live-muted');
 const prepare=button(t('Préparer un diagnostic','Prepare a diagnostic'),deck,()=>{if(!draft.hidden){draft.querySelector('textarea').focus();return}draft.hidden=false;prepare.setAttribute('aria-expanded','true');draft.querySelector('textarea').focus()});
 prepare.setAttribute('aria-expanded','false');prepare.setAttribute('aria-controls','live-draft');
 const draft=make('div','',deck,'live-draft');draft.id='live-draft';draft.hidden=true;
 const field=make('label',t('Demander un nouveau relevé Windows','Request a new Windows snapshot'),draft,'live-label');
 const request=make('textarea','',field);request.readOnly=true;request.rows=2;request.value=t('Demander un nouveau relevé Windows','Request a new Windows snapshot');
 button(t('Copier la demande locale','Copy local request'),draft,async()=>{try{await navigator.clipboard.writeText(request.value)}catch{request.focus();request.select()}});
 make('p',t('Lecture seule · aucune commande distante','Read only · no remote command'),root,'live-muted');
 function render(){
 const stale=isStale(snapshot);wasStale=stale;
 status.textContent=snapshot?t('Dernière observation : ','Last observation: ')+new Date(snapshot.observed_at).toLocaleString(locale)+(stale?t(' · périmée',' · stale'):(source==='private'?t(' · récente, connexion privée',' · recent, private connection'):source==='saved'?t(' · relevé enregistré',' · saved snapshot'):t(' · récente, import local',' · recent, local import'))):t('Aucune source connectée','No source connected');
 const engine=window.VEKAID_AUTONOMY;
 const diagnostic=engine&&window.VEKAID_AUTONOMY_DIAGNOSTIC?.inspect(engine,snapshot,source);
 routing.hidden=!diagnostic?.observedAt;
 routing.textContent=diagnostic&&diagnostic.eligibleAgents.length===0
   ? t('Aucun agent vérifié pour une mission','No agents verified for mission routing') : '';
 rows.replaceChildren();metrics.replaceChildren();
 for(const id of providers){const row=make('div','',rows,'live-provider');make('strong',({'claude':'Claude Code','codex':'Codex','chatgpt-images':'ChatGPT Images','ollama':'Ollama','wangp':'WanGP'})[id],row);const p=snapshot?.providers.find(x=>x.id===id),states={'unknown':t('Inconnu','Unknown'),'process-present':t('Processus détecté, activité inconnue','Process detected, activity unknown'),'process-absent':t('Processus non détecté','Process not detected'),'limited':t('Limité','Limited'),'available':t('Disponible selon la source','Available according to source'),'busy':t('Occupé selon la source','Busy according to source')};make('small',stale?t('État actuel inconnu','Current state unknown'):states[p?.state||'unknown'],row);if(p?.used_percent!=null)make('small',t('Dernière utilisation : ','Last usage: ')+p.used_percent+'%',row);if(p?.reset_at)make('small',t('Renouvellement annoncé : ','Reported reset: ')+new Date(p.reset_at).toLocaleString(locale),row)}
 for(const [k,name] of Object.entries({cpu_percent:'CPU',ram_percent:'RAM',gpu_percent:'GPU',gpu_temperature_c:t('Température GPU','GPU temperature'),vram_percent:'VRAM',storage_percent:t('Stockage','Storage')})){const card=make('div','',metrics,'live-metric');make('small',name,card);make('strong',(snapshot?.hardware[k]??'—')+(snapshot?.hardware[k]!=null?(k==='gpu_temperature_c'?' °C':' %'):''),card);if(stale&&snapshot)make('small',t(' (ancien)',' (stale)'),card)}
 clear.disabled=!snapshot;
 }
 input.onchange=async()=>{const ticket=++revision;const file=input.files[0];if(!file)return;try{if(file.size>65536)throw Error('Size');const raw=await file.text();if(ticket!==revision||!root.isConnected)return;const incoming=JSON.parse(raw);if(incoming?.format==='vekaid.diagnostic.mission.v1'){const mission=window.VEKAID_AUTONOMY_DIAGNOSTIC.readMissionStatus(incoming);feedback.textContent=t('Mission importée','Imported mission')+' · '+mission.id+' · '+t(...importedMissionStates[mission.state]);return}const next=acceptSnapshot(snapshot,incoming);localStorage.setItem(key,JSON.stringify(next));snapshot=next;source='local';feedback.textContent='';render()}catch{if(ticket===revision&&root.isConnected)feedback.textContent=t('Rapport refusé. Dernière observation conservée.','Report rejected. Previous observation retained.')}finally{if(ticket===revision)input.value=''}};
 render();if(sessionPairing){bridge={...sessionPairing,next:0};address.value=new URL(bridge.endpoint).origin;connect.disabled=true;disconnect.disabled=false;poll()}const timer=setInterval(()=>{if(!root.isConnected){stopBridge(false);window.removeEventListener?.('online',resume);document.removeEventListener?.('visibilitychange',resume);clearInterval(timer);return}if(isStale(snapshot)!==wasStale)render();if(bridge&&Date.now()>=bridge.next)poll()},1000);
}
window.VEKAID_LIVE=Object.freeze({open:liveIntelligence,validate,isStale,acceptSnapshot,bridgeURL,fetchSnapshot,rememberSnapshot,retryDelay,translate,languages:Object.freeze(languages.slice())});
})();
