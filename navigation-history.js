/* VEKAID navigation history — system back gesture / button closes the top panel.
 *
 * Before this module, opening panels (.v23-layer) never touched the browser
 * history, so one "back" press left VEKAID entirely (Android back button,
 * desktop back, Safari edge-swipe). This module mirrors the panel stack into
 * history entries without modifying v23-core.js (which is at its size budget):
 *  - a panel opens            -> one history entry is pushed;
 *  - back gesture / button    -> the top panel is closed through its own close
 *                                button, so focus restoration and cleanup stay
 *                                exactly those of v23-core.js;
 *  - a panel closes in the UI -> the matching history entries are consumed, so
 *                                the next back press is not swallowed.
 * The URL is never changed (state only), so deep links, PWA start_url and the
 * service worker scope are unaffected.
 */
(()=>{
  'use strict';
  if(!('pushState' in history)||typeof MutationObserver!=='function')return;
  const KEY='vekaidLayer';
  let depth=0;        // number of panel entries currently pushed by this module
  let ignorePops=0;   // popstate events caused by our own history.go()

  const openLayers=()=>[...document.querySelectorAll('body > .v23-layer')].filter(l=>l.isConnected);

  // A fresh load (reload, or a return that the bfcache did not keep) never brings panels
  // back. If the current entry is a panel entry, step back over the stale panel entries to
  // the base entry so that every later back press does something visible.
  try{const stale=Number(history.state&&history.state[KEY])||0;if(stale>0){history.replaceState(Object.assign({},history.state,{[KEY]:0}),'');ignorePops++;history.go(-stale)}}catch{}

  function sync(){
    const count=openLayers().length;
    if(count>depth){
      for(let i=depth+1;i<=count;i++){try{history.pushState(Object.assign({},history.state,{[KEY]:i}),'')}catch{depth=i-1;return}}
      depth=count;
    }else if(count<depth){
      const steps=depth-count;depth=count;ignorePops++;
      history.go(-steps);
    }
  }

  window.addEventListener('popstate',e=>{
    if(ignorePops>0){ignorePops--;return}
    const target=Math.max(0,Number(e.state&&e.state[KEY])||0);
    depth=Math.min(depth,target);
    // Close panels from the top until the stack matches the history entry.
    let guard=16;
    while(openLayers().length>target&&guard--){
      const top=openLayers().at(-1);
      const close=top&&top.querySelector('.v23-close');
      if(close)close.click();else top?.remove();
    }
    depth=openLayers().length;
    // Landing on a panel entry without its panel (forward button, entries left by an older
    // page load): skip it so the user never has to press back for nothing.
    if(depth<target)history.go(depth-target);
  });

  const start=()=>{new MutationObserver(sync).observe(document.body,{childList:true});sync()};
  if(document.body)start();else document.addEventListener('DOMContentLoaded',start,{once:true});
  window.VEKAID_NAVIGATION={depth:()=>depth};
})();
