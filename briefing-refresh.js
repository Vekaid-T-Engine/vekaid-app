/* VEKAID — on-demand world briefing ("Actualiser la veille mondiale").
 *
 * The button opens a prefilled GitHub issue "[veille] …" that the repository owner confirms on GitHub.
 * GitHub authenticates the owner, and the "Veille mondiale à la demande" workflow (briefing-refresh.yml)
 * runs the real research. No token or secret is ever stored in or sent by the app.
 * Progress shown here comes only from the public GitHub Actions API (run, jobs and steps), and the
 * outcome from refresh-status.json on the `briefing-live` data branch. Nothing is simulated: when
 * GitHub cannot be reached the app says so and keeps the last valid edition.
 */
(()=>{
  'use strict';
  const REPO='Vekaid-T-Engine/vekaid-app',OWNER='Vekaid-T-Engine',WORKFLOW='briefing-refresh.yml',BRANCH='briefing-live';
  const API='https://api.github.com/repos/'+REPO;
  const KEY='vekaid.briefing.refresh.v1',LIVE_KEY='vekaid.briefing.live.v1';
  // Delays (ms). Tests may shorten them through window.VEKAID_BRIEFING_TIMING; production never sets it.
  const T=Object.assign({poll:45000,confirm:15*60000,max:45*60000,retry:60000,liveTtl:3*60000},window.VEKAID_BRIEFING_TIMING||{});
  const POLL_MS=T.poll,WAIT_CONFIRM_MS=T.confirm,TRACK_MAX_MS=T.max,LIVE_TTL_MS=T.liveTtl;
  const t=s=>(window.VEKAID_TRANSLATE||(x=>x))(s);
  const store={get(){try{return JSON.parse(localStorage.getItem(KEY)||'null')}catch{return null}},set(v){try{v?localStorage.setItem(KEY,JSON.stringify(v)):localStorage.removeItem(KEY)}catch{}}};

  function timeout(ms){if(typeof AbortSignal!=='undefined'&&AbortSignal.timeout)return AbortSignal.timeout(ms);const c=new AbortController();setTimeout(()=>c.abort(),ms);return c.signal}
  class RateLimited extends Error{constructor(reset){super('rate limited');this.reset=reset}}
  // Conditional requests: GitHub answers 304 (not counted in the 60 requests/hour quota) when unchanged.
  const etags=new Map();
  async function gh(path,accept='application/vnd.github+json'){
    const key=accept+' '+path,known=etags.get(key),headers={Accept:accept};if(known)headers['If-None-Match']=known.etag;
    const res=await fetch(API+path,{headers,cache:'no-store',signal:timeout(8000)});
    if(res.status===304&&known)return known.body;
    if((res.status===403||res.status===429)&&res.headers.get('x-ratelimit-remaining')==='0')throw new RateLimited(Number(res.headers.get('x-ratelimit-reset'))*1000||Date.now()+300000);
    if(res.status===404)return null;
    if(!res.ok)throw Error('GitHub HTTP '+res.status);
    const body=accept.includes('raw')?await res.text():await res.json();
    const etag=res.headers.get('etag');if(etag)etags.set(key,{etag,body});
    return body;
  }
  async function liveFile(name){const txt=await gh('/contents/'+name+'?ref='+BRANCH,'application/vnd.github.raw+json');if(txt==null)return null;if(txt.length>8e6)throw Error('size');return JSON.parse(txt)}

  // Latest on-demand edition (validated by the core before use). Cached briefly to save the 60 req/h quota.
  let pendingLive;
  async function live(force){
    if(!force){try{const c=JSON.parse(sessionStorage.getItem(LIVE_KEY)||'null');if(c?.data&&Date.now()-c.at<LIVE_TTL_MS)return c.data}catch{}}
    if(typeof navigator!=='undefined'&&navigator.onLine===false)return null;
    // The GitHub request has its own 8s abort deadline; do not drop a response at 4s.
    if(!force&&pendingLive)return pendingLive;
    const request=(async()=>{
      try{const data=await liveFile('daily-briefing.json');if(data)try{sessionStorage.setItem(LIVE_KEY,JSON.stringify({at:Date.now(),data}))}catch{}return data}catch{return null}
    })();
    pendingLive=request;
    try{return await request}finally{if(pendingLive===request)pendingLive=null}
  }

  // ---------- tracking state machine (one per page) ----------
  const ui={nodes:new Set()};let state={key:'idle'},timer=0,rerender=null;
  const LABEL={
    idle:null,
    confirm:'Confirmez la demande sur GitHub (onglet ouvert).',
    received:'Demande reçue',
    research:'Recherche internationale en cours',
    verify:'Vérification des sources',
    translate:'Traduction en cours',
    publish:'Publication',
    published:'Nouvelle édition publiée',
    nothing:'Aucune nouvelle information vérifiée : la dernière édition est conservée.',
    failed:'Échec : la dernière édition valide est conservée.',
    refused:'Demande refusée : une recherche récente a déjà abouti.',
    offline:'Suivi interrompu : connexion perdue. La dernière édition reste affichée.',
    limited:'Suivi limité par GitHub : nouvel essai dans quelques minutes.',
    noreq:'Aucune demande reçue sur GitHub.'
  };
  const ACTIVE=new Set(['confirm','received','research','verify','translate','publish','offline','limited']);
  function render(){
    for(const n of ui.nodes){if(!n.isConnected){ui.nodes.delete(n);continue}
      const btn=n.querySelector('button'),msg=n.querySelector('[role="status"]'),link=n.querySelector('a');
      btn.textContent=t('Actualiser la veille mondiale');btn.disabled=ACTIVE.has(state.key)&&state.key!=='offline'&&state.key!=='limited';btn.setAttribute('aria-busy',String(btn.disabled));
      msg.textContent=LABEL[state.key]?t(LABEL[state.key]):'';msg.dataset.state=state.key;
      if(state.runUrl){link.hidden=false;link.href=state.runUrl;link.textContent=t('Voir le détail sur GitHub')}else link.hidden=true;
    }
  }
  function set(key,extra={}){state={...state,...extra,key};render()}
  function stop(){clearTimeout(timer);timer=0}
  function schedule(ms=POLL_MS){stop();timer=setTimeout(poll,ms)}

  async function poll(){
    const req=store.get();if(!req){stop();return}
    if(document.hidden){schedule();return}
    if(navigator.onLine===false){set('offline');return}
    try{
      if(Date.now()-req.at>TRACK_MAX_MS){store.set(null);set(req.runId?'failed':'idle');return}
      if(!req.runId){
        const list=await gh('/actions/workflows/'+WORKFLOW+'/runs?per_page=10');
        const run=(list?.workflow_runs||[]).filter(r=>Date.parse(r.created_at)>=req.at-300000&&(r.triggering_actor?.login||r.actor?.login)===OWNER&&(r.event==='workflow_dispatch'||(r.event==='issues'&&/^\[veille\]/i.test(r.display_title||'')))).sort((a,b)=>Date.parse(a.created_at)-Date.parse(b.created_at))[0];
        if(!run){if(Date.now()-req.at>WAIT_CONFIRM_MS){store.set(null);set('noreq');return}set('confirm');schedule();return}
        req.runId=run.id;store.set(req);state.runUrl=run.html_url;
      }
      const run=await gh('/actions/runs/'+req.runId);
      if(!run){store.set(null);set('failed');return}
      state.runUrl=run.html_url;
      if(run.status!=='completed'){
        if(run.status==='queued'||run.status==='waiting'||run.status==='pending'){set('received');schedule();return}
        const jobs=(await gh('/actions/runs/'+req.runId+'/jobs?per_page=30'))?.jobs||[];
        set(stage(jobs));schedule();return;
      }
      const jobs=(await gh('/actions/runs/'+req.runId+'/jobs?per_page=30'))?.jobs||[];
      const research=jobs.find(j=>j.name==='Recherche et vérification');
      if(!research||research.conclusion==='skipped'){store.set(null);set(run.conclusion==='success'?'refused':'failed');return}
      const status=await liveFile('refresh-status.json').catch(()=>null);
      const mine=status&&Number(status.runId)===Number(req.runId);
      const outcome=mine?status.outcome:(run.conclusion==='success'?'unknown':'failed');
      store.set(null);
      if(outcome==='published'){const data=await live(true);set('published');if(data&&rerender)rerender();return}
      set(outcome==='no-new-items'?'nothing':'failed');
    }catch(e){
      if(e instanceof RateLimited){set('limited');schedule(Math.min(Math.max(e.reset-Date.now(),T.retry),600000));return}
      if(navigator.onLine===false||e?.name==='TypeError'||e?.name==='AbortError'||e?.name==='TimeoutError'){set('offline');schedule(T.retry);return}
      set('failed');store.set(null);
    }
  }
  // Current stage from the real job/step statuses of the run.
  function stage(jobs){
    const started=j=>j.status==='in_progress'||j.status==='completed';
    if(jobs.some(j=>j.name==='Publication'&&started(j)))return 'publish';
    if(jobs.some(j=>/^Traduction/.test(j.name)&&j.status==='in_progress'))return 'translate';
    const r=jobs.find(j=>j.name==='Recherche et vérification');
    if(r&&r.status==='in_progress'){const s=(r.steps||[]).find(x=>x.status==='in_progress');return s&&s.name==='verify-sources'?'verify':'research'}
    if(r&&r.conclusion==='success')return jobs.some(j=>/^Traduction/.test(j.name)&&j.status!=='completed')?'translate':'publish';
    return 'received';
  }


  function request(){
    const pending=store.get();if(pending&&ACTIVE.has(state.key)){set(state.key);return}
    const at=Date.now();store.set({at});
    const title='[veille] Actualiser la veille mondiale';
    const body='Demande envoyée depuis VEKAID le '+new Date(at).toISOString()+'.\n\nValidez cette demande pour lancer la recherche internationale (sources primaires, vérification, traduction, publication). Le résultat sera ajouté ici automatiquement.';
    const url='https://github.com/'+REPO+'/issues/new?title='+encodeURIComponent(title)+'&body='+encodeURIComponent(body);
    window.open(url,'_blank','noopener');
    state.runUrl=null;set('confirm');schedule(POLL_MS);
  }

  function mount(root,status,again){
    rerender=again;const box=document.createElement('div');box.className='v23-briefing-refresh';
    const btn=document.createElement('button');btn.type='button';btn.className='v23-btn';btn.addEventListener('click',request);
    const msg=document.createElement('p');msg.className='v23-note';msg.setAttribute('role','status');msg.setAttribute('aria-live','polite');
    const link=document.createElement('a');link.target='_blank';link.rel='noopener noreferrer';link.hidden=true;link.className='v23-note';
    box.append(btn,msg,link);status.after(box);ui.nodes.add(box);render();
    const pending=store.get();if(pending&&Date.now()-pending.at>TRACK_MAX_MS)store.set(null);else if(pending&&!timer)poll();
  }
  addEventListener('online',()=>{if(store.get())poll()});
  document.addEventListener('visibilitychange',()=>{if(!document.hidden&&store.get())poll()});
  window.VEKAID_BRIEFING_REFRESH=Object.freeze({live,mount,_stage:stage});
})();
